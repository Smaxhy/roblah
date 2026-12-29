--[[
	THE ARC ISLANDS FOR world_shots.py, by themselves: every part, lamp and sign, the light the
	game sets, and the cameras: from the sea, the beach, mid-island, the peak, from the air.

		lune run tools/blender/island_shots.luau -- <out.json> saltwind|jeju|kettlehorn|both
		<venv>/bin/python tools/blender/world_shots.py <out.json> <folder> [shot,...|all] [mood,...|all] [saltwind|jeju|kettlehorn]
	Set SHOT_KIT=0: the islands are parts only.
]]

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end

local workspace = I.new("Folder")
workspace.Name = "Workspace"
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = require("../../tests/cframe"), Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	Random = RandomStub, workspace = workspace,
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	warn = print,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
Loader.globals.game = { GetService = function(_, name)
	if name == "ReplicatedStorage" then
		return { WaitForChild = function()
			return shared
		end, FindFirstChild = function()
			return nil
		end }
	elseif name == "Workspace" then
		return workspace
	end
	return {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))

local args = {}
for _, a in process.args do
	if a ~= "--" then
		table.insert(args, a)
	end
end
local out = args[1] or "tools/blender/out/shots.json"
local what = args[2] or "city"
local askedRank = tonumber(args[3])

local function shapeOf(p): string
	if p:IsA("WedgePart") then
		return "Wedge"
	elseif p:IsA("CornerWedgePart") then
		return "Corner"
	end
	return if p:IsA("Part") then tostring(p.Shape.Name) else "Block"
end
-- (setting Position moves the CFrame in Roblox; @lune/roblox keeps the two apart)
local function cframeOf(p)
	local cf = p.CFrame
	local ok, pos = pcall(function()
		return p.Position
	end)
	if ok and typeof(pos) == "Vector3" and pos.Magnitude > 1e-6 and cf.Position.Magnitude < 1e-6 then
		return CF.new(pos) * (cf - cf.Position)
	end
	return cf
end
local function r2(x)
	return math.floor(x * 1000 + 0.5) / 1000
end
local GHOSTS = process.env.GHOSTS ~= nil
local function dump(root)
	local parts, lights, signs = {}, {}, {}
	local parents, nextId = {}, 0
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			local role = p:GetAttribute("WorldRole")
			-- (GHOSTS=1: a prop's unseen stand-in too, marked -1: whoever draws the kit's meshes shows it near by)
			local ghost = GHOSTS and role ~= nil and p.Transparency >= 0.97 and p:GetAttribute("WorldAlpha") ~= nil
			if p.Transparency < 0.97 or ghost then
				if parents[p.Parent] == nil then
					nextId += 1
					parents[p.Parent] = nextId
				end
				local c = { cframeOf(p):GetComponents() }
				for i, v in c do
					c[i] = r2(v)
				end
				table.insert(parts, {
					p.Name, { r2(p.Size.X), r2(p.Size.Y), r2(p.Size.Z) }, c,
					{ math.floor(p.Color.R * 255 + 0.5), math.floor(p.Color.G * 255 + 0.5), math.floor(p.Color.B * 255 + 0.5) },
					p.Material.Name, shapeOf(p), if ghost then -1 else r2(p.Transparency), parents[p.Parent], role or 0, p:GetAttribute("WorldTurn") or 0,
					if p:GetAttribute("WorldCover") then 1 else 0, if p:GetAttribute("WorldHost") then 1 else 0,
				})
			end
		elseif p:IsA("Light") then
			local host = p.Parent
			if host and host:IsA("BasePart") and p.Enabled and p.Brightness > 0.01 then
				local at = cframeOf(host).Position
				table.insert(lights, { at = { at.X, at.Y, at.Z }, color = { p.Color.R, p.Color.G, p.Color.B }, range = p.Range, brightness = p.Brightness, spot = p:IsA("SpotLight") or p:IsA("SurfaceLight"),
					angle = if p:IsA("PointLight") then 360 else p.Angle, lamp = p:GetAttribute("DungeonLamp") == true })
			end
		elseif p:IsA("SurfaceGui") and p.Parent and p.Parent:IsA("BasePart") then
			local label = nil
			for _, d in p:GetDescendants() do
				if d:IsA("TextLabel") and d.Text ~= "" then
					label = d
					break
				end
			end
			if label then
				local host = p.Parent
				local c = { cframeOf(host):GetComponents() }
				table.insert(signs, { text = label.Text, color = { label.TextColor3.R, label.TextColor3.G, label.TextColor3.B }, bg = { label.BackgroundColor3.R, label.BackgroundColor3.G, label.BackgroundColor3.B },
					clear = label.BackgroundTransparency, face = p.Face.Name, size = { host.Size.X, host.Size.Y, host.Size.Z }, cf = c, canvas = { p.CanvasSize.X, p.CanvasSize.Y } })
			end
		end
	end
	return parts, lights, signs
end

-- the light the game sets (nil in a source tree from before Hunter/WorldMoods: world_shots.py has the old numbers)
local Moods = nil
pcall(function()
	Moods = Loader.require(shared.Hunter.WorldMoods)
end)
local function rgb(c)
	return { c.R, c.G, c.B }
end
pcall(function()
	Loader.require(shared.Games.BitLeveling.IslandArcs).light(Moods)
end)
local function plain(m)
	local t = {}
	for k, v in m do
		t[k] = if typeof(v) == "Color3" then rgb(v) elseif type(v) == "table" then plain(v) else v
	end
	return t
end

local places = {}
local function shot(id, from, to, fov, o)
	local s = { id = id, from = { from.X, from.Y, from.Z }, to = { to.X, to.Y, to.Z }, fov = fov or 70 }
	for k, v in o or {} do
		s[k] = v
	end
	return s
end


local MOODS = { { "day", 13, "clear" }, { "evening", 17.6, "clear" }, { "night", 22.5, "clear" }, { "storm", 14, "clear", "storm" }, { "siege", 14, "clear", "siege" }, { "dread", 14, "clear", "dread" }, { "victory", 14, "clear", "victory" } }
for _, id in if what == "both" or what == "city" then { "saltwind", "jeju" } else { what } do
	local old = Loader.require(server.HunterLive[({ redforest = "RedForestLand", jeju = "Jeju", kettlehorn = "Kettlehorn" })[id] or "SaltwindIsland"])
	local root, city, shots
	if type(old) == "function" or not old.cameras then
		-- (the islands as they were before the arcs)
		if id == "jeju" then
			root, city = old.build(V3.zero, function() end)
			local function on(x, z, up)
				return V3.new(x, old.height(x, z) + up, z)
			end
			shots = { shot("sea", V3.new(380, 26, 1010), V3.new(0, 90, 0)), shot("beach", on(60, 440, 6), V3.new(-20, 60, 0)), shot("mid", on(-60, 230, 7), V3.new(40, 90, -80)), shot("peak", on(40, -30, 8), on(250, 330, -10)), shot("air", V3.new(820, 560, 1000), V3.new(0, 20, 0), 60, { far = true }) }
		else
			root, city = old(V3.zero)
			shots = { shot("sea", V3.new(300, 22, 820), V3.new(0, 20, 0)), shot("beach", V3.new(20, 10, 350), V3.new(-40, 20, 0)), shot("mid", V3.new(60, 11, 110), V3.new(0, 20, -199)), shot("peak", V3.new(0, 16, -199), V3.new(60, 8, 200)), shot("air", V3.new(700, 480, 860), V3.new(0, 0, 0), 60, { far = true }) }
		end
	else
		root, city, shots = old.cameras(shot, function(part, face, words, color, bg, canvas)
			local sg = I.new("SurfaceGui")
			sg.Face, sg.CanvasSize = face, canvas
			sg.Parent = part
			local l = I.new("TextLabel")
			l.Text, l.TextColor3, l.BackgroundColor3 = words, color, bg
			l.Parent = sg
		end)
	end
	-- (LATE=1: as the arc leaves it, the sea drained out of the town, the plug blown out of the mountain)
	if process.env.LATE and old.change then
		old.drain(root, 1)
		local Land = Loader.require(server.HunterLive.IslandLand)
		old.change(root, Land.builder(root, V3.zero))
	end
	local parts, lights, signs = dump(root)
	local moods = {}
	for name in if id == "redforest" then Moods.STAGES_RED else {} do
		moods[name] = plain(Moods.redForest(name))
	end
	for _, m in if id == "redforest" then {} else MOODS do
		moods[m[1]] = plain(Moods.outdoor(id, m[2], m[3], m[4]))
	end
	-- (STAGES=risen,finale: the light of those parts of its arc too, Games/BitLeveling/IslandArcs.light)
	for _, name in string.split(process.env.STAGES or "", ",") do
		if name ~= "" then
			moods[name] = plain(Moods.outdoor(id, 14, "clear", name))
		end
	end
	-- the ground's skin (Hunter/LandSkin, what client/IslandSkin lays over the blocks). SKIN=0: the blocks alone
	local skins = {}
	if process.env.SKIN ~= "0" and root:GetAttribute("SkinCell") then
		local LandSkin = Loader.require(shared.Hunter.LandSkin)
		local list = {}
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") and LandSkin.GROUND[p.Name] then
				table.insert(list, p)
			end
		end
		local t0 = os.clock()
		local land = LandSkin.read(list, V3.zero, root:GetAttribute("SkinCell"), root:GetAttribute("SkinShore"), root:GetAttribute("SkinStep"))
		land.scored = root:GetAttribute("SkinScored")
		-- (what the server packs for it: server/HunterLive/IslandArcs)
		local wild = LandSkin.pack(root, V3.zero)
		LandSkin.grow(land, LandSkin.unpack(wild))
		print(string.format("  wild: %d things, %.1f KB", #wild / LandSkin.EACH, #wild / 1024))
		local tris = { 0, 0 }
		for _, t in LandSkin.tiles(land) do
			local one = { at = { (t[1] + 0.5) * LandSkin.TILE * land.cell, (t[2] + 0.5) * LandSkin.TILE * land.cell }, half = LandSkin.TILE * land.cell / 2, high = LandSkin.high(land, t[1], t[2]) }
			for k, fine in { true, false } do
				local set = {}
				for mat, b in LandSkin.tile(land, t[1], t[2], fine) do
					local pos, col = table.create(#b.pos * 3), table.create(#b.pos * 3)
					for n, v in b.pos do
						pos[n * 3 - 2], pos[n * 3 - 1], pos[n * 3] = r2(v.X), r2(v.Y), r2(v.Z)
						local c = b.col[n]
						col[n * 3 - 2], col[n * 3 - 1], col[n * 3] = math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)
					end
					tris[k] += #b.tri / 3
					if #b.tri > 0 then
						table.insert(set, { mat = mat, pos = pos, col = col, tri = b.tri })
					end
				end
				one[if fine then "fine" else "far"] = set
			end
			table.insert(skins, one)
		end
		-- (and what client/LavaWorld lays on an island of lava: crust adrift, its plates, its falls and veins)
		if id == "kettlehorn" then
			local Laid = Loader.require(shared.Hunter.LavaLay)
			local Rules = Loader.require(shared.Games.BitLeveling.LavaRules)
			local list2 = {}
			for _, p in root:GetDescendants() do
				if p:IsA("BasePart") and Laid.HIDES[p.Name] then
					table.insert(list2, { name = p.Name, cf = cframeOf(p), size = p.Size, plate = p:GetAttribute("Plate"), tree = p:GetAttribute("Tree") })
				end
			end
			for k = #parts, 1, -1 do
				if Laid.HIDES[parts[k][1]] then
					table.remove(parts, k)
				end
			end
			-- (SWELL=1: the lava as high as it comes, -1 as low)
			local swell = tonumber(process.env.SWELL or "0")
			for _, q in parts do
				if q[1] == "LavaSheet" then
					local c = q[3]
					local f = Rules.field(c[1], c[3])
					if f then
						q[3][2] += Rules.offset(f, 0, if f.own then f.idle else swell) - f.rest
					end
				end
			end
			for _, m in Laid.all(Rules, land, list2, swell) do
				local pos, col = table.create(#m.b.pos * 3), table.create(#m.b.pos * 3)
				for n, v in m.b.pos do
					local w = m.cf:PointToWorldSpace(v * m.scale)
					pos[n * 3 - 2], pos[n * 3 - 1], pos[n * 3] = r2(w.X), r2(w.Y), r2(w.Z)
					local c = m.b.col[n]
					col[n * 3 - 2], col[n * 3 - 1], col[n * 3] = math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)
				end
				local set = { { mat = m.mat, pos = pos, col = col, tri = m.b.tri } }
				if #m.b.tri > 0 then
					table.insert(skins, { at = { 0, 0 }, half = 1e6, fine = set, far = set })
				end
			end
		end
		print(string.format("  skin: %d tiles, %d triangles near, %d far, %.2f s", #skins, tris[1], tris[2], os.clock() - t0))
	end
	table.insert(places, { id = id, kind = "city", parts = parts, lights = lights, signs = signs, shots = shots, moods = moods, skins = skins })
	print(id, #parts, "parts seen", #lights, "lights", #signs, "signs", #root:GetDescendants(), "instances")
end
fs.writeFile(out, serde.encode("json", { places = places }, false))
print("wrote " .. out)
