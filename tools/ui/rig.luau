--[[
	THE UI RIG: the real BitLeveling server and client UI (src/server, src/client/App.luau and
	src/client/UI/*) running inside Lune on @lune/roblox instances, on a virtual clock, at a
	chosen screen size. tools/ui/screens.luau drives it to every screen and takes pictures;
	tests/ui_check.luau builds every screen with it at desktop and phone sizes.

	It is the kit's harness (tests/harness.luau, loaded as it is) with four changes applied as
	it loads, because this Lune build hands back a NEW userdata every time an instance is looked
	up (a.Parent == b is true, rawequal(a.Parent, b) is not), so tables keyed by an instance
	missed and the harness never got past the server's first remote:
	  - proxyOf, vpCamera, avatarOf and userIds are keyed by a stable id stored on the instance
	    (an attribute, UiRigId), so every lookup of one instance gives back the same proxy
	  - a clone loses its ids (it is a new instance), so it gets proxies of its own
	  - the methods Lune lacks (Model:PivotTo, GetPivot, ParticleEmitter:Emit...) are added
	  - the live 3D city (server/HunterLive) is not installed: it isn't GUI, and it builds a
	    whole city of parts the pictures never show

		local Rig = require("./rig")   (from tools/ui) or require("../tools/ui/rig") (from tests)
		local h = Rig.boot("pc" | "phone" | "tablet" | { name, width, height, inset, touch... },
		                   { pack = "BitLeveling" | "Emberhold", seed = 7 })
		Rig.run(h, function(h) ... end)          drive the app (h.* helpers below)
		Rig.dump(h, name, note) -> json string   the PlayerGui as gui-snapshot/1

	Run from the repo root.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Loader = require("../../tests/loader")

local Rig = {}
-- (tools/ingame: more changes to the harness as it loads, { from, to }, and what they call, as __rig.<name>)
Rig.more = {} :: { { string } }
Rig.given = {} :: { [string]: any }
Rig.remoteWarnings = {} :: { string }
local warned = {}

Rig.DEVICES = {
	pc = { name = "pc", width = 1440, height = 900, inset = 58, touch = false, keyboard = true, mouse = true },
	wide = { name = "wide", width = 1920, height = 1080, inset = 58, touch = false, keyboard = true, mouse = true },
	phone = { name = "phone", width = 390, height = 844, inset = 58, touch = true, keyboard = false, mouse = false },
	tablet = { name = "tablet", width = 1024, height = 768, inset = 58, touch = true, keyboard = false, mouse = false },
	-- the common PC sizes the life screen must hold at (the play-test's was 1712 x 838)
	pc1280 = { name = "pc1280", width = 1280, height = 720, inset = 58, touch = false, keyboard = true, mouse = true },
	pc1366 = { name = "pc1366", width = 1366, height = 768, inset = 58, touch = false, keyboard = true, mouse = true },
	pc1712 = { name = "pc1712", width = 1712, height = 838, inset = 58, touch = false, keyboard = true, mouse = true },
	pc2560 = { name = "pc2560", width = 2560, height = 1440, inset = 58, touch = false, keyboard = true, mouse = true },
	phonesmall = { name = "phonesmall", width = 360, height = 640, inset = 58, touch = true, keyboard = false, mouse = false },
	-- (the smallest phone people still play on; client/App keeps every phone upright)
	phone667 = { name = "phone667", width = 375, height = 667, inset = 58, touch = true, keyboard = false, mouse = false },
	phoneland = { name = "phoneland", width = 844, height = 390, inset = 58, touch = true, keyboard = false, mouse = false },
}

-- ── what @lune/roblox doesn't have ──────────────────────────────────────────
local function pivotOf(model)
	local pp = model.PrimaryPart
	if pp then
		return pp.CFrame
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			return d.CFrame
		end
	end
	return roblox.CFrame.new()
end
roblox.implementMethod("Model", "GetPivot", pivotOf)
roblox.implementMethod("Model", "PivotTo", function(self, cf)
	local delta = cf * pivotOf(self):Inverse()
	for _, d in self:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = delta * d.CFrame
		end
	end
end)
roblox.implementMethod("Model", "ScaleTo", function() end)
roblox.implementMethod("Model", "GetScale", function()
	return 1
end)
roblox.implementMethod("BasePart", "GetPivot", function(self)
	return self.CFrame
end)
roblox.implementMethod("BasePart", "PivotTo", function(self, cf)
	self.CFrame = cf
end)
for _, cls in { "WorldModel", "Workspace" } do
	roblox.implementMethod(cls, "BulkMoveTo", function(_, parts, cfs)
		for i, p in parts do
			p.CFrame = cfs[i]
		end
	end)
end
-- Debris: the item goes when its time is up, on the virtual clock once a harness is loaded
local debrisDelay: ((number, () -> ()) -> any)? = nil
roblox.implementMethod("Debris", "AddItem", function(_, item, life)
	local function gone()
		pcall(function()
			item:Destroy()
		end)
	end
	if debrisDelay then
		debrisDelay(tonumber(life) or 10, gone)
	end
end)
roblox.implementMethod("ParticleEmitter", "Emit", function() end)
roblox.implementMethod("ParticleEmitter", "Clear", function() end)
roblox.implementMethod("Workspace", "Raycast", function()
	return nil
end)
roblox.implementMethod("Workspace", "GetPartBoundsInRadius", function()
	return {}
end)

-- ── stable identity ─────────────────────────────────────────────────────────
local ID = "UiRigId"
local nextId = 0
local function keyOf(v: any): any
	if typeof(v) ~= "Instance" then
		return v
	end
	local id = v:GetAttribute(ID)
	if not id then
		nextId += 1
		id = nextId
		v:SetAttribute(ID, id)
	end
	return "#" .. tostring(id)
end
local function byInstance()
	return setmetatable({}, {
		__index = function(t, k)
			return rawget(t, keyOf(k))
		end,
		__newindex = function(t, k, v)
			rawset(t, keyOf(k), v)
		end,
	})
end
local function fresh(inst)
	-- (a clone is a new instance: it keeps neither key, the rig's or the harness's, or it would
	-- answer as the original's proxy and a cached template would be moved instead of copied)
	pcall(function()
		inst:SetAttribute(ID, nil)
		inst:SetAttribute("__harnessKey", nil)
		for _, d in inst:GetDescendants() do
			d:SetAttribute(ID, nil)
			d:SetAttribute("__harnessKey", nil)
		end
	end)
	return inst
end

-- ── the kit's harness, patched as it loads ──────────────────────────────────
local Harness = nil
local function loadHarness()
	if Harness then
		return Harness
	end
	local src = fs.readFile("tests/harness.luau")
	-- (`done`: text that shows the harness already does this itself; then the patch is skipped)
	local function patch(from: string, to: string, done: string?)
		local a, b = string.find(src, from, 1, true)
		if not a and done and string.find(src, done, 1, true) then
			return
		end
		assert(a, "tools/ui/rig: the harness changed; can't find: " .. from)
		assert(not string.find(src, from, b + 1, true), "tools/ui/rig: more than one: " .. from)
		src = string.sub(src, 1, a - 1) .. to .. string.sub(src, b + 1)
	end
	patch('local Loader = require("./loader")', "local Loader = __rig.Loader")
	-- Random:NextUnitVector (the opening's bursts of sparks)
	patch(
		"\tfunction RandomStub:NextInteger(a, b)\n\t\treturn math.random(a, b)\n\tend",
		"\tfunction RandomStub:NextInteger(a, b)\n\t\treturn math.random(a, b)\n\tend\n\tfunction RandomStub:NextUnitVector()\n\t\tlocal z, t = math.random() * 2 - 1, math.random() * 2 * math.pi\n\t\tlocal r = math.sqrt(1 - z * z)\n\t\treturn roblox.Vector3.new(r * math.cos(t), r * math.sin(t), z)\n\tend",
		"RandomStub:NextUnitVector"
	)
	patch("local proxyOf = {}", "local proxyOf = __rig.byInstance()", "local proxyOf = byInstance()")
	patch("local vpCamera = {}", "local vpCamera = __rig.byInstance()", "local vpCamera = byInstance()")
	patch("local avatarOf = {}", "local avatarOf = __rig.byInstance()", "local avatarOf = byInstance()")
	patch("local userIds = {}", "local userIds = __rig.byInstance()", "local userIds = byInstance()")
	patch("local copy = realOf[p]:Clone()", "local copy = __rig.fresh(realOf[p]:Clone())")
	-- a mixed table over a remote: Roblox passes only its array part; so does the rig (and it
	-- says so in Rig.remoteWarnings, once per path)
	patch(
		'error("mixed table would lose data over a remote (at " .. path .. ")")',
		"__rig.mixed(path) local arr = {} for i = 1, #v do arr[i] = marshal(v[i], path .. '.' .. i) end do return arr end"
	)
	-- ReplicatedStorage is a real service (the live city parents its hair cache there) that
	-- still hands out the shared tree as LifeSim
	patch(
		'			s = {\n				WaitForChild = function(_, child)\n					assert(child == "LifeSim", "unexpected ReplicatedStorage child " .. tostring(child))',
		'			s = wrap(dm:GetService("ReplicatedStorage")) if false then s = {\n				WaitForChild = function(_, child)\n					assert(child == "LifeSim", "unexpected ReplicatedStorage child " .. tostring(child))',
		"local realRS = dm:GetService(\"ReplicatedStorage\")"
	)
	patch(
		"				FindFirstChild = function(_, child)\n					return if child == \"LifeSim\" then sharedRoot else nil\n				end,\n			}",
		"				FindFirstChild = function(_, child)\n					return if child == \"LifeSim\" then sharedRoot else nil\n				end,\n			} end",
		"local realRS = dm:GetService(\"ReplicatedStorage\")"
	)
	patch(
		'sharedRoot = Loader.preload(Loader.node("src/shared", "LifeSim", nil))',
		'sharedRoot = Loader.preload(Loader.node("src/shared", "LifeSim", nil)) __rig.shared = Loader.forPlayers(sharedRoot)'
	)
	patch(
		"function Methods.WaitForChild(p, name, limit)\n",
		"function Methods.WaitForChild(p, name, limit)\n\tif name == \"LifeSim\" and realOf[p].ClassName == \"ReplicatedStorage\" then return __rig.shared end\n"
	)
	patch(
		"	return wrap(realOf[p]:FindFirstChild(name, recursive == true))",
		"	if name == \"LifeSim\" and realOf[p].ClassName == \"ReplicatedStorage\" then return __rig.shared end\n	return wrap(realOf[p]:FindFirstChild(name, recursive == true))"
	)
	-- a BindableFunction's OnInvoke (the Studio plugin's hook, made in Studio) is kept like a remote's
	patch('	if key == "OnServerInvoke" then\n', '	if key == "OnInvoke" then callbacks[p] = value return end\n	if key == "OnServerInvoke" then\n')
	for _, p in Rig.more do
		patch(p[1], p[2], p[3])
	end
	local env = {
		__rig = { Loader = Loader, byInstance = byInstance, fresh = fresh, mixed = function(path: string)
			local generic = string.gsub(path, "%.%d+", ".*")
			if not warned[generic] then
				warned[generic] = true
				table.insert(Rig.remoteWarnings, "a mixed table went over a remote (only its array part arrives): " .. generic)
			end
		end },
		require = function(path)
			return require(path)
		end,
	}
	for k, v in Rig.given do
		env.__rig[k] = v
	end
	local chunk = luau.load(src, { debugName = "tests/harness.luau (via tools/ui/rig)", environment = env })
	Harness = chunk()
	return Harness
end

local REFUSED = require("@lune/process").env.MESHES == "refused"
-- MESHES=made: a device that makes meshes, as most do: AssetService answers, a frame later, and has
-- room for MESH_ROOM of them (then it gives nil, as Roblox does when its memory for them is spent).
-- Without it every try is an error, which is what a place says that doesn't allow them
local MADE = require("@lune/process").env.MESHES == "made"
local function meshes(H)
	local room = tonumber(require("@lune/process").env.MESH_ROOM) or math.huge
	local alive = 0
	roblox.implementMethod("AssetService", "CreateEditableMesh", function()
		if alive >= room then
			return nil
		end
		alive += 1
		local n, there = 0, true
		local function id()
			n += 1
			return n
		end
		local em = {}
		for _, k in { "AddVertex", "AddNormal", "AddColor", "AddTriangle", "AddUV", "SetFaceNormals", "SetFaceColors", "SetFaceUVs", "SetPosition", "SetColor" } do
			em[k] = id
		end
		function em.Destroy()
			alive -= if there then 1 else 0
			there = false
		end
		return em
	end)
	roblox.implementMethod("AssetService", "CreateDataModelContentAsync", function()
		H.task.wait()
		error("opaque content isn't made here", 0)
	end)
	roblox.implementMethod("AssetService", "CreateMeshPartAsync", function()
		H.task.wait()
		return roblox.Instance.new("MeshPart")
	end)
	Loader.globals.Content = { fromObject = function(em)
		return { em = em }
	end, fromUri = roblox.Content.fromUri, none = roblox.Content.none }
end

-- ── boot ────────────────────────────────────────────────────────────────────
function Rig.boot(device: any, opts: any?)
	opts = opts or {}
	local H = loadHarness()
	local dev = if type(device) == "string" then table.clone(assert(Rig.DEVICES[device], "unknown device " .. device)) else device
	-- (opts.liveCity = false: the server doesn't build the live city at all, nor answer its calls)
	Loader.overrides["src/server/HunterLive/init.luau"] = if opts.liveCity == false then { install = function() end } else nil
	local captured = {}
	local config = { pack = opts.pack or "BitLeveling" }
	for k, v in opts.config or {} do
		config[k] = v
	end
	local h = H.boot(dev, { seed = opts.seed or 7, verbose = opts.verbose == true, config = config, live = opts.liveCity ~= false })
	-- globals the live city's server uses that the harness doesn't give (a ray never hits here)
	Loader.globals.RaycastParams = { new = function()
		return { FilterType = roblox.Enum.RaycastFilterType.Exclude, FilterDescendantsInstances = {}, IgnoreWater = true }
	end }
	Loader.globals.OverlapParams = Loader.globals.RaycastParams
	if MADE then
		meshes(H)
	end
	-- MESHES=refused: what a device that can't make meshes shows (Hunter/GarbClient and KitFromData have
	-- given up: its plain parts, no modelled clothes, no weapon's own model)
	if REFUSED then
		h.require(h.sharedRoot.Hunter.GarbClient).failed = true
		h.require(h.sharedRoot.Hunter.KitFromData).state = function()
			return "failed"
		end
	end
	-- the live city's people stand still and its Gates wait (humanoids don't walk in Lune, and a
	-- Gate opening mid-picture would cover it with its toasts); a driver opens one with h.openGate
	if type(h.Config.hunterLive) == "table" and opts.liveCity ~= false then
		h.Config.hunterLive.firstDelay = 1e9
		h.Config.hunterLive.civilians = opts.civilians or 0
		local okN, Npcs = pcall(Loader.require, h.serverRoot.HunterLive.Npcs)
		if okN and type(Npcs) == "table" then
			Npcs.stepCivilians = function() end
			if not opts.monsters then -- (tools/ingame moves bodies itself)
				Npcs.stepMonsters = function() end
			end
		end
	end
	-- the server's own state (sessions, sim, handlers...) is handed to the live city as it installs:
	-- the rig keeps it as h.S, so a driver can put the life where a Gate is, as RESPOND does
	local okL, Live = pcall(Loader.require, h.serverRoot.HunterLive)
	if okL and type(Live) == "table" and type(Live.install) == "function" then
		local install = Live.install
		Live.install = function(S, ...)
			captured.S = S
			h.S = S
			return install(S, ...)
		end
	end
	h.Harness = H
	h.vtask = H.task
	debrisDelay = function(t, f)
		return H.task.delay(t, f)
	end
	Rig.helpers(h)
	return h
end

-- runs driver(h) as the main thread on the virtual clock; files are written between frames
function Rig.run(h, driver, onFrame, maxSeconds: number?)
	h.Harness.run(driver, h, onFrame, maxSeconds or 3600)
end

-- ── the dump (gui-snapshot/1, read by tools/gui_render) ─────────────────────
local function num(x: number): number?
	if x ~= x then
		return 0
	end
	if x == math.huge or x == -math.huge then
		return nil
	end
	return math.floor(x * 1000 + 0.5) / 1000
end
local function byte(x: number): number
	return math.clamp(math.floor(x * 255 + 0.5), 0, 255)
end
local ENCODE = {}
ENCODE.number = num
function ENCODE.string(v)
	return v
end
function ENCODE.boolean(v)
	return v
end
function ENCODE.UDim2(v)
	return { num(v.X.Scale), num(v.X.Offset), num(v.Y.Scale), num(v.Y.Offset) }
end
function ENCODE.UDim(v)
	return { num(v.Scale), num(v.Offset) }
end
function ENCODE.Vector2(v)
	return { num(v.X), num(v.Y) }
end
function ENCODE.Vector3(v)
	return { num(v.X), num(v.Y), num(v.Z) }
end
function ENCODE.Color3(c)
	return { byte(c.R), byte(c.G), byte(c.B) }
end
function ENCODE.EnumItem(e)
	return e.Name
end
function ENCODE.Font(f)
	return { family = f.Family, weight = f.Weight.Name, style = f.Style.Name }
end
function ENCODE.ColorSequence(s)
	local out = {}
	for _, k in s.Keypoints do
		table.insert(out, { num(k.Time), byte(k.Value.R), byte(k.Value.G), byte(k.Value.B) })
	end
	return out
end
function ENCODE.NumberSequence(s)
	local out = {}
	for _, k in s.Keypoints do
		table.insert(out, { num(k.Time), num(k.Value), num(k.Envelope) })
	end
	return out
end
function ENCODE.NumberRange(r)
	return { num(r.Min), num(r.Max) }
end
function ENCODE.Rect(r)
	return { num(r.Min.X), num(r.Min.Y), num(r.Max.X), num(r.Max.Y) }
end
function ENCODE.CFrame(cf)
	local out = {}
	for _, v in { cf:GetComponents() } do
		table.insert(out, num(v))
	end
	return out
end
Rig.ENCODE = ENCODE
local function encode(v)
	local e = ENCODE[typeof(v)]
	return if e then e(v) else nil
end

local GUI_PROPS = {
	"Visible", "Size", "Position", "AnchorPoint", "AutomaticSize", "Rotation", "ZIndex", "LayoutOrder",
	"BackgroundColor3", "BackgroundTransparency", "BorderSizePixel", "BorderColor3", "BorderMode",
	"ClipsDescendants", "SizeConstraint",
	"Active", -- (what takes a press and lets nothing under it have it: tools/gui_render, screensOver and buttonsCovered)
}
local TEXT_PROPS = {
	"Text", "RichText", "FontFace", "TextSize", "TextScaled", "TextWrapped", "TextColor3", "TextTransparency",
	"TextXAlignment", "TextYAlignment", "TextTruncate", "LineHeight", "TextStrokeColor3", "TextStrokeTransparency",
	"MaxVisibleGraphemes",
}
local IMAGE_PROPS = { "Image", "ImageColor3", "ImageTransparency", "ScaleType", "SliceCenter", "SliceScale", "TileSize", "ImageRectOffset", "ImageRectSize" }
local CLASS_PROPS = {
	TextLabel = TEXT_PROPS,
	TextButton = TEXT_PROPS,
	TextBox = table.move({ "PlaceholderText", "PlaceholderColor3", "MultiLine" }, 1, 3, #TEXT_PROPS + 1, table.clone(TEXT_PROPS)),
	ScrollingFrame = {
		"CanvasSize", "CanvasPosition", "AutomaticCanvasSize", "ScrollingDirection", "ScrollBarThickness",
		"ScrollBarImageColor3", "ScrollBarImageTransparency", "VerticalScrollBarInset", "HorizontalScrollBarInset",
		"VerticalScrollBarPosition", "ScrollingEnabled",
	},
	ImageLabel = IMAGE_PROPS,
	ImageButton = IMAGE_PROPS,
	ViewportFrame = { "Ambient", "LightColor", "LightDirection", "ImageColor3", "ImageTransparency" },
	CanvasGroup = { "GroupTransparency", "GroupColor3" },
}
local MOD_PROPS = {
	UICorner = { "CornerRadius" },
	UIStroke = { "Color", "Thickness", "Transparency", "ApplyStrokeMode", "LineJoinMode", "Enabled" },
	UIGradient = { "Color", "Transparency", "Rotation", "Offset", "Enabled" },
	UIPadding = { "PaddingTop", "PaddingRight", "PaddingBottom", "PaddingLeft" },
	UIListLayout = { "Padding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder", "Wraps", "HorizontalFlex", "VerticalFlex", "ItemLineAlignment" },
	UIGridLayout = { "CellSize", "CellPadding", "FillDirection", "FillDirectionMaxCells", "StartCorner", "HorizontalAlignment", "VerticalAlignment", "SortOrder" },
	UIPageLayout = { "Padding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder" },
	UITableLayout = { "Padding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder" },
	UIAspectRatioConstraint = { "AspectRatio", "AspectType", "DominantAxis" },
	UISizeConstraint = { "MinSize", "MaxSize" },
	UITextSizeConstraint = { "MinTextSize", "MaxTextSize" },
	UIScale = { "Scale" },
	UIFlexItem = { "FlexMode", "GrowRatio", "ShrinkRatio", "ItemLineAlignment" },
}
local SCREEN_PROPS = { "Enabled", "DisplayOrder", "IgnoreGuiInset", "ZIndexBehavior", "ScreenInsets", "ClipToDeviceSafeArea" }
local FALLBACK = { IgnoreGuiInset = false, CornerRadius = { 0, 8 } }

local function propsFor(real): { string }
	local cls = real.ClassName
	if MOD_PROPS[cls] then
		return MOD_PROPS[cls]
	end
	if real:IsA("LayerCollector") then
		return SCREEN_PROPS
	end
	local list = table.clone(GUI_PROPS)
	for _, k in CLASS_PROPS[cls] or {} do
		table.insert(list, k)
	end
	return list
end
-- (Lune keeps Font and FontFace apart: a label set with the legacy Font enum reads LegacyArial
-- as its FontFace. Roblox turns one into the other, so the dump does too.)
local LEGACY = "rbxasset://fonts/families/LegacyArial.json"
local function readAll(real, list)
	local out = {}
	for _, key in list do
		local ok, v = pcall(function()
			return real[key]
		end)
		if ok and v ~= nil then
			if key == "FontFace" and typeof(v) == "Font" and v.Family == LEGACY then
				local okF, legacy = pcall(function()
					return real.Font
				end)
				if okF and legacy and legacy ~= roblox.Enum.Font.Legacy then
					local okE, face = pcall(roblox.Font.fromEnum, legacy)
					if okE and face then
						v = face
					end
				end
			end
			out[key] = encode(v)
		elseif FALLBACK[key] ~= nil then
			out[key] = FALLBACK[key]
		end
	end
	return out
end
local function same(a, b): boolean
	if type(a) ~= type(b) then
		return false
	end
	if type(a) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not same(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end
local defaultsCache = {}
local function defaultsOf(real)
	local cls = real.ClassName
	if defaultsCache[cls] == nil then
		local ok, made = pcall(roblox.Instance.new, cls)
		defaultsCache[cls] = if ok then readAll(made, propsFor(made)) else false
	end
	return defaultsCache[cls]
end
-- (a part's SpecialMesh, when one shapes it: its built-in shape (a stretched sphere, the classic
-- head, a wedge, a cylinder) and its scale, so the renderer draws it as Roblox does)
local function meshOf(d)
	local sm = d:FindFirstChildOfClass("SpecialMesh")
	if not sm then
		return nil
	end
	local ok, m = pcall(function()
		return { type = sm.MeshType.Name, scale = ENCODE.Vector3(sm.Scale), offset = ENCODE.Vector3(sm.Offset) }
	end)
	return if ok then m else nil
end
-- THE MODELLED BODY AND CLOTHES (Hunter/Garb): in the game each unseen tagged part gets its mesh laid
-- on it by the client; offline nothing can build a mesh, so its shape goes along with the dump
-- (once for each mesh) and the renderer draws it. The square limb under a modelled one isn't drawn.
local garbShapes: { [string]: any } = {}
local function garbShape(h, key: string): any
	if REFUSED then
		return nil
	end
	if garbShapes[key] == nil then
		garbShapes[key] = false
		local ok, err = pcall(function()
			local s = h.require(h.sharedRoot.Hunter.Garb).shape(key)
			if not s then
				return
			end
			local p, n, c, t = {}, {}, {}, {}
			for i = 1, s.nv do
				local a, b, k = s.pos[i], s.nrm[i], s.col[i]
				for _, x in { a.X, a.Y, a.Z } do
					table.insert(p, math.floor(x * 1000 + 0.5) / 1000)
				end
				for _, x in { b.X, b.Y, b.Z } do
					table.insert(n, math.floor(x * 100 + 0.5) / 100)
				end
				for _, x in { k.R, k.G, k.B } do
					table.insert(c, math.floor(x * 100 + 0.5) / 100)
				end
			end
			for i = 0, s.nt - 1 do
				local a, b, k = buffer.readu32(s.tri, i * 12), buffer.readu32(s.tri, i * 12 + 4), buffer.readu32(s.tri, i * 12 + 8)
				if s.mirror then
					b, k = k, b
				end
				table.insert(t, a)
				table.insert(t, b)
				table.insert(t, k)
			end
			garbShapes[key] = { p = p, n = n, c = c, t = t }
		end)
		if not ok and not h.garbSaid then
			h.garbSaid = true
			print("  (no modeled clothes in the pictures: " .. tostring(err) .. ")")
		end
	end
	return garbShapes[key] or nil
end
-- THE WEAPONS' OWN MODELS (Hunter/WeaponPack) the same way: in the game each piece of a weapon gets its
-- mesh laid on it (client/KitDresser) and the plain blocks it covers go unseen; here the piece's shape
-- goes along and those blocks stay out. Each triangle has its own paint, so nothing is shared.
local armShapes: { [string]: any } = {}
local function armShape(h, role: string): any
	if REFUSED then
		return nil
	end
	if armShapes[role] == nil then
		armShapes[role] = false
		local ok, err = pcall(function()
			local K = h.require(h.sharedRoot.Hunter.KitCodec)
			local row = K.arms()[role]
			if not row then
				return
			end
			local mesh = K.load(row)
			local tb = K.triangles(mesh)
			local tones, which = K.paint(mesh)
			local p, n, c, t = {}, {}, {}, {}
			for k = 0, mesh.nt - 1 do
				local tone = tones and which and tones[buffer.readu8(which, k) + 1] or { 255, 255, 255 }
				for q = 0, 2 do
					local x, y, z = K.position(mesh, buffer.readu32(tb, k * 12 + q * 4))
					for _, v in { x, y, z } do
						table.insert(p, math.floor(v * 10000 + 0.5) / 10000)
						table.insert(n, 0)
					end
					for i = 1, 3 do
						table.insert(c, math.floor((tone[i] / 255) ^ 2.2 * 100 + 0.5) / 100)
					end
					table.insert(t, k * 3 + q)
				end
			end
			armShapes[role] = { p = p, n = n, c = c, t = t }
		end)
		if not ok then
			print("  (a weapon's model isn't in the pictures: " .. tostring(err) .. ")")
		end
	end
	return armShapes[role] or nil
end
local function partsOf(h, vp)
	local parts = {}
	if REFUSED then
		-- (as GarbClient does then: what a box can stand in for is one, the face and the hair are their plain ones)
		local GarbC, R6Rig = h.require(h.sharedRoot.Hunter.GarbClient), h.require(h.sharedRoot.Hunter.R6Rig)
		for _, m in vp:GetDescendants() do
			if m:IsA("Model") and m:GetAttribute("R6Look") ~= nil then
				pcall(R6Rig.plainFace, m)
				pcall(R6Rig.plainHair, m)
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p:GetAttribute("GarbMesh") then
						GarbC.plain(p)
						p:SetAttribute("StandIn", if p.Transparency < 1 then true else nil)
					end
				end
			end
		end
	end
	local under = {}
	local modelled: { [string]: boolean } = {}
	for _, d in vp:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("KitWeapon") and armShape(h, d:GetAttribute("MeshRole")) then
			modelled[d:GetAttribute("MeshId")] = true
		end
	end
	for _, d in vp:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("GarbBody") and garbShape(h, d:GetAttribute("GarbMesh")) then
			local fit = d:FindFirstChild("Fit")
			if fit and fit.Part0 then
				under[fit.Part0] = true
			end
		end
	end
	for _, d in vp:GetDescendants() do
		local garb = d:IsA("BasePart") and d:GetAttribute("GarbMesh")
		local arm = d:IsA("BasePart") and d:GetAttribute("KitWeapon") and d:GetAttribute("MeshRole")
		if d:IsA("BasePart") and modelled[d:GetAttribute("MeshCover") or ""] then
			continue
		end
		if type(arm) == "string" and armShapes[arm] then
			h.garbMeshes = h.garbMeshes or {}
			h.garbMeshes[arm] = armShapes[arm]
			table.insert(parts, {
				class = "Garb", garb = arm, size = ENCODE.Vector3(d.Size), cframe = ENCODE.CFrame(d.CFrame), color = ENCODE.Color3(d.Color),
				material = d.Material.Name, transparency = 0,
			})
		elseif type(garb) == "string" and not d:GetAttribute("StandIn") then
			if garbShape(h, garb) then
				h.garbMeshes = h.garbMeshes or {}
				h.garbMeshes[garb] = garbShapes[garb]
				table.insert(parts, {
					class = "Garb", garb = garb, size = ENCODE.Vector3(d.Size), cframe = ENCODE.CFrame(d.CFrame), color = ENCODE.Color3(d.Color),
					material = d.Material.Name, transparency = num(d:GetAttribute("GarbClear") or 0),
				})
			end
		elseif d:IsA("BasePart") and not under[d] then
			local ok, part = pcall(function()
				return {
					class = d.ClassName,
					shape = if d:IsA("Part") then d.Shape.Name else "Block",
					mesh = meshOf(d),
					size = ENCODE.Vector3(d.Size),
					cframe = ENCODE.CFrame(d.CFrame),
					color = ENCODE.Color3(d.Color),
					material = d.Material.Name,
					transparency = num(d.Transparency),
				}
			end)
			if ok then
				table.insert(parts, part)
			end
		end
	end
	local cam = h.vpCamera[vp] or vp:FindFirstChildOfClass("Camera")
	return { camera = if cam then { cframe = ENCODE.CFrame(cam.CFrame), fov = num(cam.FieldOfView) } else nil, parts = parts, avatar = h.avatarOf[vp] }
end

-- the PlayerGui as JSON-ready tables; only what's visible
function Rig.guis(h, root: any?)
	local defaults = {}
	local count = 0
	local function node(real)
		local cls = real.ClassName
		local isGui = real:IsA("GuiObject")
		local isMod = MOD_PROPS[cls] ~= nil
		local isLayer = real:IsA("LayerCollector")
		local isFolder = cls == "Folder"
		if not (isGui or isMod or isLayer or isFolder) then
			return nil
		end
		if isGui and not real.Visible then
			return nil
		end
		if isLayer and not real.Enabled then
			return nil
		end
		count += 1
		local out: any = { class = cls, name = real.Name }
		if not isFolder then
			local d = defaultsOf(real)
			local props = readAll(real, propsFor(real))
			if d then
				defaults[cls] = d
				for k, v in props do
					if same(v, d[k]) then
						props[k] = nil
					end
				end
			end
			-- (a window as tall as its content, UI/Kit.hug: the renderer does the sum the game does)
			if isGui then
				for _, k in { "Hug", "HugBody", "FillRoot" } do
					props[k] = real:GetAttribute(k)
				end
			end
			if next(props) then
				out.props = props
			end
		end
		if real:IsA("ViewportFrame") then
			out.viewport = partsOf(h, real)
		end
		if not isMod or cls == "UIStroke" then -- (an outline can have a gradient of its own)
			local kids = {}
			for _, c in real:GetChildren() do
				local n = node(c)
				if n then
					table.insert(kids, n)
				end
			end
			if #kids > 0 then
				out.children = kids
			end
		end
		return out
	end
	local guis = {}
	for _, g in (root or h.realPlayerGui):GetChildren() do
		local n = node(g)
		if n then
			table.insert(guis, n)
		end
	end
	return guis, defaults, count
end

-- the 3D world behind the GUI, when a state has one to show (h.world = { root = an Instance
-- holding parts, camera = CFrame, fov = number?, clock = hour? }): the renderer draws its parts
-- (blocks, balls, cylinders) from that camera, under the GUI
function Rig.world(spec: any): any
	if type(spec) ~= "table" or not spec.root or not spec.camera then
		return nil
	end
	local parts = {}
	for _, d in spec.root:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.98 then
			local ok, part = pcall(function()
				return {
					class = d.ClassName,
					shape = if d:IsA("Part") then d.Shape.Name else "Block",
					mesh = meshOf(d),
					size = ENCODE.Vector3(d.Size),
					cframe = ENCODE.CFrame(d.CFrame),
					color = ENCODE.Color3(d.Color),
					material = d.Material.Name,
					transparency = num(d.Transparency),
				}
			end)
			if ok then
				table.insert(parts, part)
			end
		end
	end
	return { camera = { cframe = ENCODE.CFrame(spec.camera), fov = spec.fov or 60 }, lighting = { clock = spec.clock or 21, ambient = spec.ambient }, parts = parts }
end

function Rig.dump(h, name: string, note: string?): (string, number)
	-- (the mod menu's own notes in the life's log: no player ever reads them)
	for _, d in h.realPlayerGui:GetDescendants() do
		if d:IsA("TextLabel") and (string.find(d.Text, "^Something changed%. %(") or string.find(d.Text, "^Flag [%w_]+ set%.$")) then
			d.Visible = false
		end
	end
	-- ViewportFrames: the sheet renderer draws a camera looking along an axis reliably
	h.garbMeshes = nil
	local guis, defaults, count = Rig.guis(h)
	local doc = {
		meshes = h.garbMeshes,
		format = "gui-snapshot/1",
		state = name,
		note = note,
		device = h.device.name,
		screen = { h.device.width, h.device.height },
		inset = h.device.inset,
		time = num(h.now()),
		defaults = defaults,
		guis = guis,
		world = Rig.world(h.world),
		-- the skyline's calls so far (tools/backdrop/scene --calls draws the 3D skyline for them)
		backdropCalls = if h.backdropCalls and #h.backdropCalls > 0 then h.backdropCalls else nil,
	}
	return serde.encode("json", doc, false), count
end

-- ── helpers for drivers ─────────────────────────────────────────────────────
function Rig.helpers(h)
	local realOf, signalsOf = h.realOf, h.signalsOf
	local vtask = h.vtask

	local function visible(real): boolean
		local r = real
		while r do
			if r:IsA("GuiObject") and not r.Visible then
				return false
			end
			if r:IsA("LayerCollector") then
				local ok, enabled = pcall(function()
					return r.Enabled
				end)
				return not ok or enabled ~= false
			end
			r = r.Parent
		end
		return false
	end
	h.visible = visible
	h.pixels = Harness.pixels
	local function plain(s: string): string
		s = string.gsub(s, "<[^>]*>", "")
		s = string.gsub(s, "&lt;", "<")
		s = string.gsub(s, "&gt;", ">")
		s = string.gsub(s, "&amp;", "&")
		return string.upper(s)
	end
	function h.assert(cond, message)
		if not cond then
			error(message or "assertion failed", 0)
		end
		return cond
	end
	function h.wait(seconds: number?)
		local t = math.max(0, seconds or 0)
		local stop = h.now() + t
		vtask.wait(t)
		while h.now() < stop - 1e-6 do
			vtask.wait(stop - h.now())
		end
	end
	function h.findAll(name: string)
		local out = {}
		for _, d in h.realPlayerGui:GetDescendants() do
			if d.Name == name and visible(d) then
				table.insert(out, h.wrap(d))
			end
		end
		return out
	end
	function h.find(name: string)
		return h.findAll(name)[1]
	end
	function h.has(name: string): boolean
		return h.find(name) ~= nil
	end
	function h.findText(text: string)
		local want = string.upper(text)
		for _, d in h.realPlayerGui:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and visible(d) then
				if string.find(plain(d.Text), want, 1, true) then
					return h.wrap(d)
				end
			end
		end
		return nil
	end
	local function fire(p, event: string, ...)
		local sig = signalsOf[p] and signalsOf[p][event]
		if sig then
			sig:Fire(...)
			return true
		end
		return false
	end
	h.fire = fire
	function h.press(target): boolean
		local p = target
		if type(target) == "string" then
			p = nil
			for _, cand in h.findAll(target) do
				if realOf[cand]:IsA("GuiButton") then
					p = cand
					break
				end
			end
		end
		if not p then
			return false
		end
		fire(p, "MouseButton1Down")
		fire(p, "MouseButton1Up")
		local a = fire(p, "Activated")
		local b = fire(p, "MouseButton1Click")
		return a or b
	end
	-- the visible button whose own text (or a label inside it) contains `text`
	function h.pressText(text: string): boolean
		local want = string.upper(text)
		for _, d in h.realPlayerGui:GetDescendants() do
			if d:IsA("GuiButton") and visible(d) then
				local hit = d:IsA("TextButton") and string.find(plain(d.Text), want, 1, true)
				if not hit then
					for _, l in d:GetDescendants() do
						if l:IsA("TextLabel") and string.find(plain(l.Text), want, 1, true) then
							hit = true
							break
						end
					end
				end
				if hit and h.press(h.wrap(d)) then
					return true
				end
			end
		end
		return false
	end
	function h.settle(maxSeconds: number?)
		local state = h.state
		local spins = 0
		while state and (state.busy or state.applying) and spins < (maxSeconds or 30) * 20 do
			spins += 1
			h.wait(0.05)
		end
		h.wait(0.1)
	end
	function h.startApp()
		local Server = h.require(h.serverRoot)
		Server.start()
		local App = h.require(h.clientRoot.App)
		App.start()
		h.App = App
		-- (the walked moments of a childhood come as their cards here; tests/childhood_check walks them)
		if not h.keepWalks then
			h.require(h.clientRoot.Childhood).reading = true
		end
		h.ctx = App.ctx
		h.state = App.ctx.state
		h.actions = App.ctx.actions
		h.assert(h.ctx and h.state.info, "the app didn't say hello to the server")
		-- the fight screens are caught as they open: the acted-out 3D intro would stand in front
		if not h.keepCutscenes then
			h.actions.setSetting("cutscenes", "off")
		end
		-- and the flat fight screens: the 3D stage is the workspace's, which a picture of the
		-- PlayerGui doesn't show; flat, the boss and the foes stand in their own boxes
		if not h.keep3d then
			h.actions.setSetting("vfx", "flat")
		end
		h.settle()
	end
	-- a server call as the local player (what the app's own call() does, without its UI)
	function h.call(action: string, payload: any?)
		local remotes = h.sharedRoot:FindFirstChild("Remotes")
		local req = remotes and remotes:FindFirstChild("Request")
		local cb = req and h.callbacks[req]
		h.assert(cb, "the server isn't listening")
		return h.Harness.marshal(cb(h.gui.Parent, action, h.Harness.marshal(payload, "args")), "response")
	end
	function h.ui(name: string)
		return h.require(h.clientRoot.UI[name])
	end
	function h.closeSheets()
		local Sheets = h.ui("Sheets")
		for _ = 1, 10 do
			local top = Sheets.stack and Sheets.stack[#Sheets.stack]
			if not top then
				break
			end
			top()
			h.wait(0.3)
		end
		h.tapMoment()
	end
	-- a new rank or class has the screen until it is tapped (one tap to settle it, one to close it), and every
	-- window and card that comes then waits behind it, as in play
	function h.tapMoment()
		h.wait(0.3)
		for _ = 1, 6 do
			local m = h.find("MomentStage")
			if not m then
				break
			end
			h.press(m)
			h.wait(0.4)
		end
	end
	function h.findPattern(pattern: string)
		for _, d in h.realPlayerGui:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and visible(d) and string.find(plain(d.Text), pattern) then
				return h.wrap(d)
			end
		end
		return nil
	end
	function h.lastWarning(): string
		for i = #h.errors, 1, -1 do
			local e = h.errors[i]
			if string.sub(e, 1, 9) == "warning: " then
				return " (" .. string.gsub(string.sub(e, 10), "^%[LifeSim%] ", "") .. ")"
			end
		end
		return ""
	end
	function h.waitFor(check, maxSeconds: number, message: string)
		for _ = 1, math.ceil(maxSeconds * 20) do
			if check() then
				return
			end
			h.wait(0.05)
		end
		error(message .. h.lastWarning(), 0)
	end
	-- toasts and celebration banners come and go on their own: wait them out
	function h.quiet(maxSeconds: number?)
		local toastGui = h.realPlayerGui:FindFirstChild("LifeSimToast")
		-- (an alert that waits for a tap, UI/Alerts danger: tapped away, as a player would)
		pcall(function()
			h.ui("Alerts").clear(true)
		end)
		for _ = 1, (maxSeconds or 60) * 10 do
			local busy = false
			if toastGui then
				for _, d in toastGui:GetDescendants() do
					if d.Name == "Celebration" or (d:IsA("TextLabel") and d.Text ~= "" and visible(d)) then
						busy = true
						break
					end
				end
			end
			if not busy then
				break
			end
			h.wait(0.1)
		end
	end
	-- the card's choice whose label contains `text`
	function h.choice(text: string): boolean
		local want = string.upper(text)
		for _, b in h.findAll("Choice") do
			local label = realOf[b]:GetAttribute("Label")
			if type(label) == "string" and string.find(string.upper(label), want, 1, true) then
				return h.press(b)
			end
		end
		return false
	end
	function h.approach(n: number?): boolean
		local list = h.findAll("Approach")
		local b = list[n or 1]
		return b ~= nil and h.press(b)
	end
	-- the first enabled choice without a fight or check, else the first enabled one
	function h.pickChoice(risky: boolean?): boolean
		local best, bestOrder, fallback, fallbackOrder = nil, math.huge, nil, math.huge
		for _, b in h.findAll("Choice") do
			local real = realOf[b]
			-- (a choice the life can't take, short of money or a licence, is drawn faded)
			if real.TextTransparency < 0.01 then
				local isRisky = real:GetAttribute("Clash") == true
				if (isRisky == (risky == true)) and real.LayoutOrder < bestOrder then
					best, bestOrder = b, real.LayoutOrder
				end
				if real.LayoutOrder < fallbackOrder then
					fallback, fallbackOrder = b, real.LayoutOrder
				end
			end
		end
		local pick = best or fallback
		if not pick then
			return false
		end
		h.press(pick)
		h.wait(0.05)
		if h.has("Approach") then
			h.approach(1)
		end
		return true
	end
	function h.continueFight()
		for _ = 1, 600 do
			if h.findPattern("^CONTINUE$") and h.pressText("CONTINUE") then
				h.wait(0.2)
				return true
			end
			if not (h.state.applying or h.state.busy) then
				return false
			end
			h.wait(0.1)
		end
		return false
	end
	function h.closeEvent()
		for _ = 1, 8 do
			if not h.state.life or not h.state.life.pending then
				return
			end
			if h.has("SkipDialogue") then
				h.press("SkipDialogue")
				h.wait(0.2)
			end
			h.pickChoice()
			h.settle()
			h.wait(0.3)
			h.continueFight()
		end
	end
	function h.clearPending()
		for _ = 1, 30 do
			local life = h.state.life
			if not (life and life.alive and life.pending) then
				break
			end
			if h.has("SkipDialogue") then
				h.press("SkipDialogue")
				h.wait(0.2)
			end
			if not h.pickChoice() then
				h.wait(0.3)
			end
			h.settle()
			h.continueFight()
		end
		h.closeEvent()
	end
	-- the mod menu, as the local player (target: you)
	function h.admin(payload)
		local res = nil
		local p = table.clone(payload)
		p.sure = true -- (the menu asks once before some things)
		if p.target == nil then
			p.target = 4242
		end
		h.actions.adminCall(p, function(r)
			res = r
		end)
		h.settle()
		h.assert(res and res.ok, "admin " .. tostring(p.op) .. " failed: " .. tostring(res and res.error))
		return res
	end
	-- the server's session and life for the local player (h.S is the server's state)
	function h.session()
		h.assert(h.S, "no server state (the live city didn't install)")
		for _, s in h.S.sessions do
			return s
		end
		return nil
	end
	function h.serverLife()
		local s = h.session()
		return s and s.profile.Data.life
	end
	-- push a server response to the app as if it were its own (a RESPOND, an admin's change)
	function h.pushLife(report)
		local s = h.session()
		local res = h.S.lifeResponse(s, report or h.S.sim.newReport())
		res.applyAll = true
		local player = nil
		for p in h.S.sessions do
			player = p
		end
		h.S.pushTo(player, res)
		h.wait(0.2)
		h.settle()
	end
	-- a Gate incident card in this life, the way RESPOND puts one there: situation "city" (a Gate
	-- in the street), "break", "raid", "red" or "double"; rank 1 (E) to 6 (S)
	function h.incident(situation: string, rank: number, extra: any?)
		local S = h.S
		local sim = S.sim
		local HW = S.Engine.HunterWorld
		local life = h.serverLife()
		h.assert(life and life.alive, "no life to put in front of a Gate")
		life.pending = nil
		local cfg = HW.config(S.Content)
		local _, mode = HW.modeOf(sim, life)
		local d = sim:districtDef(life)
		local kind = if situation == "red" or situation == "double" then situation else nil
		-- a Red Gate reads a rank under what it is, a Double Dungeon reads its outer dungeon
		local inc = HW.spawn(life, {
			cfg = cfg, mode = mode, year = life.year, district = d, districtId = life.district,
			rank = if kind == "red" then math.max(1, rank - 1) elseif kind == "double" then math.max(1, rank - 3) else rank,
			kind = kind, place = if situation == "city" or situation == "break" then "street" else nil,
		})
		inc.n = 900 + rank
		inc.city = d.city or d.name or inc.city
		if situation == "break" then
			inc.broke, inc.broken, inc.outcome, inc.casualties = true, true, "break_contained", 3
		end
		for k, v in extra or {} do
			inc[k] = v
		end
		local L = HW.rankLetter(if situation == "break" or kind then inc.rank else inc.readRank)
		local prank = HW.playerRank(sim, life)
		local id = nil
		for _, cand in { "hw_" .. situation .. "_" .. L .. (if prank > 0 then "_h" else ""), "hw_" .. situation .. "_" .. L, "hw_" .. situation .. "_" .. L .. "_c" } do
			if sim.eventsById[cand] then
				id = cand
				break
			end
		end
		h.assert(id, "no incident card for " .. situation .. " " .. L)
		HW.queueCard(sim, life, id, inc, if prank > 0 then "hunter" else "civilian")
		local report = sim.newReport()
		sim:advance(life, report)
		h.pushLife(report)
		h.tapMoment()
		return id
	end
	-- a party for the life (Engine/Party): { { name, rank 1-6, class, traits?, bond? } ... },
	-- the game's own original Hunters, the way asking someone to join adds them
	function h.party(list)
		local S = h.S
		local sim = S.sim
		local life = h.serverLife()
		h.assert(life and life.alive, "no life to give a party")
		local Party = h.require(h.sharedRoot.Engine.Party)
		local added = {}
		for _, p in list do
			local rel = sim:addRelation(life, { kind = "friend", name = p.name, bond = p.bond or 70, age = p.age or 27 })
			rel.rank = p.rank
			rel.class = p.class
			rel.traits = p.traits or { "honest" }
			rel.bond = p.bond or 70
			local m = Party.addMember(sim, life, rel, nil)
			h.assert(m ~= nil, "couldn't add " .. tostring(p.name) .. " to the party")
			table.insert(added, rel)
		end
		h.pushLife()
		return added
	end
	-- the daily streak popup (on a first join) waits over whatever is under it: collect it
	function h.dismissDaily()
		for _ = 1, 3 do
			local found = false
			for _, d in h.realPlayerGui:GetDescendants() do
				if d:IsA("TextButton") and visible(d) and plain(d.Text) == "COLLECT" then
					h.press(h.wrap(d))
					found = true
					break
				end
			end
			if not found then
				return
			end
			h.wait(0.3)
		end
	end
	-- live n years: safe choices, an activity now and then, then age up
	function h.liveYears(n: number)
		local startAge = h.state.life.age
		for _ = 1, 400 do
			h.settle()
			h.continueFight()
			local life = h.state.life
			if not life or not life.alive or life.age >= startAge + n then
				break
			end
			if life.pending then
				if h.has("SkipDialogue") then
					h.press("SkipDialogue")
				end
				if not h.pickChoice() then
					h.wait(0.5)
				end
			else
				if not h.state.life.pending and h.state.life.alive then
					h.actions.ageUp()
				end
			end
			h.wait(0.2)
		end
		h.settle()
		h.continueFight()
		h.clearPending()
	end
end

return Rig
