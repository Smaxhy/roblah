--[[
	CONTACT SHEETS OF THE FLASH LAYER (the anime beats over every move, blow, proc and death).
		lune run tools/vfx/flash_sheet.luau [page ...]      -> tools/vfx/shots/flash_<page>_dump.json
		python3 tools/vfx/render_fx.py flash_<page>         -> tools/vfx/shots/flash_<page>_sheet.png
	Pages:
		moves_a, moves_b   a row an element (fire, frost, lightning, wind, earth, water | holy, void,
		                   venom, life, arcane, sound): its move's wind-up, release and impact
		shapes             the impact of a dozen more moves, every element in another shape
		weapons            a sword's chain of four, a heavy greataxe, a spear's finisher, a bow, a
		                   staff, daggers, a shiny three-star katana, an enchanted odachi, a plunge
		hits               blows of each weight, a crit, a blow taken, deaths breaking into crystal,
		                   a boss's telegraphs filling, an S-rank ultimate, the combo's tenth hit
		packs              what several of a pack do together: the line, the volley, the rank, the breath
		procs              the eight weapon-buff procs (burst, chain, slash, mark, heal, shield,
		                   execute, echo), each in an element
		ground             the ground a Mage's big spell leaves charged, in four elements
		ultimate           your own S-rank ultimates through their beats, with the PC tier's
		                   post-processing (client/PostFx) as it stands at each instant
	Options (v-boost):
		--phone            a phone (touch, no keyboard): CombatFx's "low" tier
		--pc               a PC at a high graphics level: the "high" tier (the default: as the
		                   device reads, a PC at full graphics)
		--published        draw the particles with the generated textures as if their ids were
		                   published (Hunter/VfxAssets); without it, as the game ships today: Roblox's
		                   own particle textures, and the textures built at run time
		                   (client/FxTextures, with AssetService stubbed to allow EditableImage)
		--tag=NAME         write flash_<page>_<NAME>_dump.json (render: flash_<page>_<NAME>)
		--root=DIR         load src/ from another checkout (an older commit, for "before" sheets)
	The dump also carries the textured sprites and planes (client/FxSprites.live), the
	post-processing's state (client/PostFx.state) and CombatFx.counts() at the instant.
	Like tools/vfx/fx_sheet.luau (whose harness this is), it plays each moment through the real
	client code (CombatFx, SkillFx, WeaponFx, MonsterAnim, CombatWorld) on @lune/roblox instances,
	runs the clock to the chosen instant and dumps what is on screen; render_fx.py draws it.
	A moment that can't be drawn (an older build without the effect) is left as an empty panel.
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("../../tests/loader")

-- (v-boost) the options
local OPT = { phone = false, pc = false, published = false, tag = nil :: string?, root = "" }
local wantPages = {}
for _, a in process.args do
	if a == "--phone" then
		OPT.phone = true
	elseif a == "--pc" then
		OPT.pc = true
	elseif a == "--published" then
		OPT.published = true
	elseif string.sub(a, 1, 6) == "--tag=" then
		OPT.tag = string.sub(a, 7)
	elseif string.sub(a, 1, 7) == "--root=" then
		OPT.root = string.sub(a, 8)
		if OPT.root ~= "" and string.sub(OPT.root, -1) ~= "/" then
			OPT.root ..= "/"
		end
	elseif string.sub(a, 1, 2) ~= "--" then
		wantPages[a] = true
	end
end

local REAL = setmetatable({}, { __mode = "k" })
local function unwrap(v)
	return REAL[v] or v
end
local signal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
local bursts = {}
local scene = 0
local now = 0 -- (the scenes' own clock)
local function seq(s)
	local out = {}
	for _, k in s.Keypoints do
		table.insert(out, { k.Time, k.Value })
	end
	return out
end
local function cseq(s)
	local out = {}
	for _, k in s.Keypoints do
		table.insert(out, { k.Time, k.Value.R, k.Value.G, k.Value.B })
	end
	return out
end
local function worldOf(pe)
	local p = pe.Parent
	if p and p:IsA("Attachment") then
		local part = p.Parent
		return part.CFrame * p.CFrame, part.Size
	elseif p and p:IsA("BasePart") then
		return p.CFrame, p.Size
	end
	return roblox.CFrame.new(), roblox.Vector3.one
end
local STUB = {
	Emit = function(pe, n)
		local cf, size = worldOf(pe)
		local okF, flip = pcall(function()
			return pe.FlipbookLayout.Name
		end)
		table.insert(bursts, {
			scene = scene, n = n or 1, cf = { cf:GetComponents() }, box = { size.X, size.Y, size.Z },
			tex = pe.Texture, color = cseq(pe.Color), size = seq(pe.Size), transp = seq(pe.Transparency),
			life = { pe.Lifetime.Min, pe.Lifetime.Max }, speed = { pe.Speed.Min, pe.Speed.Max },
			spread = { pe.SpreadAngle.X, pe.SpreadAngle.Y }, accel = { pe.Acceleration.X, pe.Acceleration.Y, pe.Acceleration.Z },
			drag = pe.Drag, dir = pe.EmissionDirection.Name, orient = pe.Orientation.Name, light = pe.LightEmission,
			bright = pe.Brightness, shape = pe.Shape.Name, inout = pe.ShapeInOut.Name, squash = seq(pe.Squash),
			flip = if okF then flip else "OneByOne", emitted = now,
		})
	end,
	GetPlayingAnimationTracks = function()
		return {}
	end,
}
local wrap
local function wrapOut(v)
	if typeof(v) == "Instance" then
		return wrap(v)
	elseif type(v) == "table" and getmetatable(v) == nil then
		local out = {}
		for k, x in v do
			out[k] = if typeof(x) == "Instance" then wrap(x) else x
		end
		return out
	end
	return v
end
function wrap(real)
	local proxy = {}
	REAL[proxy] = real
	return setmetatable(proxy, {
		__eq = function(a, b)
			return unwrap(a) == unwrap(b)
		end,
		__index = function(_, k)
			if k == "Position" and real:IsA("BasePart") then
				return real.CFrame.Position
			end
			local ok, v = pcall(function()
				return real[k]
			end)
			if not ok then
				if STUB[k] then
					return function(_, ...)
						return STUB[k](real, ...)
					end
				end
				error(v, 2)
			end
			if type(v) == "function" then
				return function(_, ...)
					local args = table.pack(...)
					for i = 1, args.n do
						args[i] = unwrap(args[i])
					end
					return wrapOut(v(real, table.unpack(args, 1, args.n)))
				end
			end
			return wrapOut(v)
		end,
		__newindex = function(_, k, v)
			if k == "Position" and real:IsA("BasePart") then
				real.CFrame = roblox.CFrame.new(unwrap(v)) * (real.CFrame - real.CFrame.Position)
				return
			end
			-- (offline, an attachment's Position and CFrame don't follow each other: keep them so)
			if real:IsA("Attachment") then
				if k == "Position" then
					real.CFrame = roblox.CFrame.new(unwrap(v)) * (real.CFrame - real.CFrame.Position)
				elseif k == "CFrame" then
					real.Position = unwrap(v).Position
				end
			end
			real[k] = unwrap(v)
		end,
	})
end
local ProxyInstance = { new = function(className, parent)
	local r = roblox.Instance.new(className)
	if parent then
		r.Parent = unwrap(parent)
	end
	return wrap(r)
end }

-- a clock the scenes move by hand: delayed tasks and tweens land when it passes them
local queue = {}
local tweens = {}
local workspace = roblox.Instance.new("Folder")
workspace.Name = "Workspace"
local camera = roblox.Instance.new("Camera")
camera.Parent = workspace
local okL, lighting = pcall(roblox.Instance.new, "Lighting")
if not okL then
	lighting = roblox.Instance.new("Folder")
end
lighting.Name = "Lighting"
local shared = Loader.preload(Loader.node(OPT.root .. "src/shared", "LifeSim", nil))
-- (v-boost) EditableImage allowed, as on a place with the setting on: the textures build
local function editableImage(size)
	return { Size = size, WritePixelsBuffer = function() end, Destroy = function() end }
end
local AssetService = { CreateEditableImage = function(_, o)
	return editableImage(o.Size)
end }
Loader.globals = {
	Instance = ProxyInstance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	Content = { fromObject = function(o)
		return { object = o }
	end },
	TweenInfo = { new = function(t, _s, _d, _r, _rev, delay)
		return { t = t or 1, delay = delay or 0 }
	end },
	task = {
		delay = function(t, f, ...)
			table.insert(queue, { at = now + (t or 0), f = f, args = table.pack(...) })
		end,
		spawn = function(f, ...)
			f(...)
		end,
		defer = function(f, ...)
			f(...)
		end,
		wait = function()
			return 0
		end,
	},
	game = { GetService = function(_, name)
		if name == "Workspace" then
			local w = wrap(workspace)
			return setmetatable({}, { __index = function(_, k)
				if k == "CurrentCamera" then
					return wrap(camera)
				end
				return w[k]
			end })
		elseif name == "Lighting" then
			return wrap(lighting)
		elseif name == "AssetService" then
			return AssetService
		elseif name == "UserInputService" then
			return setmetatable({}, { __index = function(_, k)
				if k == "TouchEnabled" then
					return OPT.phone
				elseif k == "KeyboardEnabled" then
					return not OPT.phone
				end
				return nil
			end })
		elseif name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		elseif name == "RunService" then
			return { RenderStepped = signal, Heartbeat = signal, BindToRenderStep = function() end }
		elseif name == "Players" then
			return { LocalPlayer = nil, GetPlayers = function()
				return {}
			end }
		elseif name == "Debris" then
			return { AddItem = function() end }
		elseif name == "TweenService" then
			return { Create = function(_, inst, info, goals)
				local real = unwrap(inst)
				local from = {}
				for k in goals do
					from[k] = real[k]
				end
				local tw = { real = real, from = from, goals = goals, t0 = now + (info.delay or 0), d = math.max(1e-3, info.t or 1) }
				return { Play = function()
					table.insert(tweens, tw)
				end, Cancel = function() end, Completed = signal }
			end }
		end
		return {}
	end },
}
local client = Loader.preload(Loader.node(OPT.root .. "src/client", "Client", nil))
-- (a module an older checkout may not have)
local function optional(name: string): any
	local node = client:FindFirstChild(name)
	if not node then
		return nil
	end
	local ok, m = pcall(Loader.require, node)
	return if ok then m else nil
end
local CombatFx = Loader.require(client.CombatFx)
local WeaponFx = Loader.require(client.WeaponFx)
local SkillFx = Loader.require(client.SkillFx)
local CombatWorld = Loader.require(client.CombatWorld)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
local Abilities = Loader.require(shared.Hunter.Abilities)
local VfxAssets = Loader.require(shared.Hunter.VfxAssets)
-- (--published: drawn as they'll look once the textures are published)
local texmap = {}
if OPT.published then
	local names = {}
	for k in VfxAssets.textures do
		table.insert(names, k)
	end
	table.sort(names)
	for i, k in names do
		VfxAssets.textures[k] = 900000 + i
		texmap["rbxassetid://" .. (900000 + i)] = k
	end
end

local function lerpV(a, b, k)
	local ok, v = pcall(function()
		return a:Lerp(b, k)
	end)
	if ok then
		return v
	end
	if type(a) == "number" then
		return a + (b - a) * k
	end
	return if k >= 1 then b else a
end
-- move the clock to `t`: run what's due, step the animations, apply the tweens part-way
local function advance(t)
	while now < t do
		local dt = math.min(1 / 60, t - now)
		now += dt
		table.sort(queue, function(a, b)
			return a.at < b.at
		end)
		while #queue > 0 and queue[1].at <= now do
			local q = table.remove(queue, 1)
			pcall(q.f, table.unpack(q.args, 1, q.args.n))
		end
		CombatFx.stepJobs(dt)
		for _, tw in tweens do
			local k = math.clamp((now - tw.t0) / tw.d, 0, 1)
			if now >= tw.t0 then
				for key, goal in tw.goals do
					pcall(function()
						tw.real[key] = lerpV(tw.from[key], unwrap(goal), 1 - (1 - k) * (1 - k))
					end)
				end
			end
		end
	end
end

-- what's on screen now, in one scene's folders
local function dump(folders, tag)
	local parts, beams = {}, {}
	local function isFx(d)
		return d:IsA("BasePart") and d.Transparency < 0.99
	end
	for _, root in folders do
		for _, d in root:GetDescendants() do
			if isFx(d) then
				local shape = if d:IsA("Part") then d.Shape.Name else "Block"
				table.insert(parts, { cf = { d.CFrame:GetComponents() }, size = { d.Size.X, d.Size.Y, d.Size.Z }, color = { d.Color.R, d.Color.G, d.Color.B }, t = d.Transparency, mat = d.Material.Name, shape = shape, name = d.Name })
			elseif d:IsA("Beam") and d.Attachment0 and d.Attachment1 then
				local a0, a1 = d.Attachment0, d.Attachment1
				local p0 = a0.Parent.CFrame * a0.CFrame
				local p1 = a1.Parent.CFrame * a1.CFrame
				table.insert(beams, {
					p0 = { p0.Position.X, p0.Position.Y, p0.Position.Z }, x0 = { p0.XVector.X, p0.XVector.Y, p0.XVector.Z },
					p1 = { p1.Position.X, p1.Position.Y, p1.Position.Z }, x1 = { p1.XVector.X, p1.XVector.Y, p1.XVector.Z },
					c0 = d.CurveSize0, c1 = d.CurveSize1, w0 = d.Width0, w1 = d.Width1, color = cseq(d.Color), transp = seq(d.Transparency),
					light = d.LightEmission, bright = d.Brightness, tex = d.Texture,
				})
			end
		end
	end
	-- (v-boost) the textured layer, the picture's post-processing, the counts
	local out: any = { tag = tag, parts = parts, beams = beams, now = now }
	local FxSprites = optional("FxSprites")
	if FxSprites and FxSprites.live then
		local ok, live = pcall(FxSprites.live)
		out.sprites = if ok then live else nil
	end
	local PostFx = optional("PostFx")
	if PostFx and PostFx.state then
		local ok, st = pcall(PostFx.state)
		out.post = if ok then st else nil
	end
	local okC, c = pcall(CombatFx.counts)
	out.counts = if okC then c else nil
	return out
end

local fxRoot = roblox.Instance.new("Folder")
fxRoot.Name = "Fx"
fxRoot.Parent = workspace
-- (v-boost) the tier: a phone, or a PC at a high graphics level
if OPT.phone then
	CombatFx.forceTier = "low"
elseif OPT.pc then
	CombatFx.forceTier = "high"
end
pcall(CombatFx.refresh)
CombatFx.init({ root = wrap(fxRoot), me = 1 })
do
	local T = optional("FxTextures")
	if T and T.status then
		local st = T.status()
		print(string.format("textures built at run time: %s, %d (%d bytes)%s", st.state, st.built, st.bytes, if OPT.published then "; particles drawn as if published" else ""))
	end
	print(string.format("tier: %s", if CombatFx.tier then CombatFx.tier() else (if OPT.phone then "phone" else "pc")))
end
CombatWorld.init({ root = wrap(fxRoot) })
local casterModel: any = nil
SkillFx.init({ root = wrap(fxRoot), me = 1, shake = function() end, sound = function()
	return true
end, characterOf = function()
	return casterModel
end })
WeaponFx.parent = wrap(fxRoot)

-- (the monsters' specials: their own parts, stepped with the clock)
local okMA, MonsterAnim = pcall(Loader.require, client.MonsterAnim)
if okMA and MonsterAnim then
	MonsterAnim.fxParent = wrap(fxRoot)
end
local baseAdvance = advance
advance = function(t)
	-- (the monsters' specials step with the same clock, a frame at a time)
	while now < t do
		local step = math.min(1 / 60, t - now)
		baseAdvance(now + step)
		if okMA and MonsterAnim and MonsterAnim.stepFx then
			pcall(MonsterAnim.stepFx, step)
		end
	end
end

local Enum = roblox.Enum
local V = roblox.Vector3.new
local C3 = roblox.Color3.fromRGB
-- ── where things stand ──
local CASTER = V(0, 3, 10)
local TARGET = V(0, 3, -8)
local function P(v)
	return { v.X, v.Y, v.Z }
end
local function message(id: string): any
	local ab = Abilities.byId[id]
	return {
		fx = "ability", ability = id, element = ab.element, kind = ab.kind, shape = ab.shape, tier = ab.tier, slot = ab.slot,
		player = 1, rank = 6, at = P(CASTER), dir = { 0, 0, -1 }, floor = 0,
		radius = ab.radius, range = ab.range, duration = ab.duration,
		to = P(TARGET), from = P(CASTER), target = P(TARGET),
		targets = { P(TARGET), P(TARGET + V(4, 0, 2)), P(TARGET + V(-4, 0, -1)) },
		healed = { P(CASTER) }, allies = { P(CASTER) }, hits = ab.hits or 3, style = ab.construct and ab.construct.style,
	}
end
local SELF = { nova = true, shockwave = true, aura = true, haste = true, dome = true, ward = true, renew = true, cleanse = true, taunt = true, motes = true, orbit = true, field = false }
local function landsAt(id: string): (Vector3, number)
	local ab = Abilities.byId[id]
	local self = SELF[ab.shape] or ab.center == "self"
	local at = if self then CASTER else TARGET
	local wait = 0.1 + (ab.delay or 0)
	if ab.kind == "projectile" then
		wait += (TARGET - CASTER).Magnitude / (ab.speed or 130)
	end
	return at, wait
end
local function camOn(at: Vector3, far: number?)
	local f = far or 1
	return { { at.X + 10 * f, at.Y + 8 * f, at.Z + 11 * f }, { at.X, at.Y - 0.5, at.Z - 1 } }
end
-- (a step back for a wide move, so its ring is in the frame rather than round the camera)
local function farFor(ab: any): number
	local r = ab.radius or 6
	local f = if SELF[ab.shape] then 1.5 else 1.1
	return math.clamp(r / 7 + (if ab.tier >= 6 then 0.6 else 0), f, 2.1)
end
local CAST_CAM = { { CASTER.X + 9, CASTER.Y + 5.5, CASTER.Z + 10 }, { CASTER.X, CASTER.Y + 0.5, CASTER.Z - 3 } }
local RIG_CAM = { { 9, 7, 10 }, { 0, 2.5, -2.5 } }

local rig: (string, number?, boolean?, Vector3?) -> any
-- a move's three beats: { tag, t, fn, cam }
local function beats(id: string, label: string): { any }
	local ab = Abilities.byId[id]
	local cast = ab.cast or 0
	local castT = if cast > 0 then cast else 0
	local at, wait = landsAt(id)
	local function run()
		casterModel = rig(if ab.element == "holy" or ab.element == "life" then "deep_gate_staff" else "crystal_longsword", 2, false, CASTER)
		if cast > 0 then
			SkillFx.cast({ fx = "abilityCast", ability = id, element = ab.element, tier = ab.tier, player = 1, at = P(CASTER), cast = cast, floor = 0 })
		end
		-- (the move itself, when its wind-up is done: on the scenes' own clock)
		table.insert(queue, { at = now + castT, f = function()
			SkillFx.play(message(id))
		end, args = table.pack() })
	end
	local tierL = ({ "E", "D", "C", "B", "A", "S" })[ab.tier] or "?"
	local name = string.format("%s: %s (%s %s-rank, %s)", label, ab.name or id, ab.shape, tierL, ab.slot)
	return {
		{ name .. " / wind-up", math.max(0.12, cast * 0.75), run, CAST_CAM },
		{ name .. " / release", castT + 0.06, run, CAST_CAM },
		{ name .. " / impact", castT + wait + 0.06, run, camOn(at, farFor(ab)) },
	}
end
function rig(base: string, stars: number?, shiny: boolean?, at: Vector3?): any
	local m = R6Rig.build({}, { weapon = { base = base, stars = stars or 1, shiny = shiny == true } })
	unwrap(m).Parent = workspace
	if at then
		local shift = at - V(0, 3, 0)
		for _, d in unwrap(m):GetDescendants() do
			if d:IsA("BasePart") then
				d.CFrame = d.CFrame + shift
			end
		end
	end
	return m
end
local function swing(base: string, opts: any, stars: number?, shiny: boolean?, attrs: any?)
	return function()
		local m = rig(base, stars, shiny)
		for k, v in attrs or {} do
			unwrap(m):SetAttribute(k, v)
		end
		local o = table.clone(opts)
		o.direction = o.direction or V(0, 0, -1)
		o.sound = false
		WeaponFx.swing(m, o)
	end
end
local function monsterModel(at: Vector3): any
	local m = roblox.Instance.new("Model")
	m.Name = "Golem"
	local sizes = { V(2.6, 2.4, 1.8), V(1.6, 1.4, 1.4), V(0.9, 2.2, 0.9), V(0.9, 2.2, 0.9), V(1, 2, 1), V(1, 2, 1) }
	local offs = { V(0, 0, 0), V(0, 2, 0), V(-1.8, 0, 0), V(1.8, 0, 0), V(-0.7, -2.2, 0), V(0.7, -2.2, 0) }
	for i, s in sizes do
		local p = roblox.Instance.new("Part")
		p.Size = s
		p.CFrame = roblox.CFrame.new(at + offs[i])
		p.Color = C3(80, 86, 104)
		p.Material = Enum.Material.Slate
		p.Anchored = true
		p.Parent = m
	end
	m.PrimaryPart = m:GetChildren()[1]
	m.Parent = workspace
	return wrap(m)
end
local PAGES = {}
local MOVES_A = { { "fire", "pillar_of_flame" }, { "frost", "frozen_prison" }, { "lightning", "heavens_bolt" }, { "wind", "sky_render" }, { "earth", "quake" }, { "water", "water_prison" } }
local MOVES_B = { { "holy", "pillar_of_light" }, { "void", "collapse" }, { "venom", "toxic_bloom" }, { "life", "entangling_roots" }, { "arcane", "cataclysm" }, { "sound", "roar_of_the_deep" } }
for _, page in { { "moves_a", MOVES_A }, { "moves_b", MOVES_B } } do
	local scenes = {}
	for _, row in page[2] do
		for _, b in beats(row[2], string.upper(row[1])) do
			table.insert(scenes, b)
		end
	end
	PAGES[page[1]] = { cols = 3, w = 480, h = 300, scenes = scenes }
end
-- the impact of a dozen more moves: each element in another shape
do
	local scenes = {}
	for _, id in { "fireball", "ice_spikes", "chain_lightning", "wind_blades", "earth_pillars", "torrent", "smite", "void_orb", "venom_spray", "evergreen_sanctum", "rune_trap", "sonic_boom" } do
		local ab = Abilities.byId[id]
		if ab then
			local b = beats(id, string.upper(ab.element))[3]
			table.insert(scenes, b)
		end
	end
	PAGES.shapes = { cols = 4, w = 420, h = 280, scenes = scenes }
end
PAGES.weapons = { cols = 4, w = 420, h = 280, scenes = {
	{ "Sword, chain 1: the diagonal", 0.08, swing("crystal_longsword", { power = 12, combo = 1 }), RIG_CAM },
	{ "Sword, chain 2: the backhand", 0.08, swing("crystal_longsword", { power = 12, combo = 2 }), RIG_CAM },
	{ "Sword, chain 3: the rising cut", 0.08, swing("crystal_longsword", { power = 12, combo = 3 }), RIG_CAM },
	{ "Sword, chain 4: the finisher", 0.1, swing("crystal_longsword", { power = 12, combo = 4 }), RIG_CAM },
	{ "Greataxe (lightning), heavy", 0.1, swing("thunderhead", { power = 30, heavy = true }, 2), RIG_CAM },
	{ "Spear (lightning), the finisher", 0.09, swing("lightning_pike", { power = 20, combo = 4 }, 2), RIG_CAM },
	{ "Bow (frost), a shot", 0.09, swing("frostfeather_bow", { power = 20, target = V(0, 3, -20) }, 2), { { 10, 7, 4 }, { 0, 2.5, -8 } } },
	{ "Staff (void), a spell", 0.12, swing("deep_gate_staff", { power = 30, target = V(0, 3, -18) }, 2), { { 10, 7, 4 }, { 0, 2.5, -8 } } },
	{ "Daggers (void): the flicker", 0.11, swing("shadowglass", { power = 25, combo = 1 }, 2), RIG_CAM },
	{ "Katana, three stars and shiny", 0.08, swing("moonlit_katana", { power = 25, combo = 2 }, 3, true), RIG_CAM },
	{ "Odachi (fire), enchanted", 0.08, swing("emberwake_odachi", { power = 25, combo = 3 }, 2, false, { WeaponEnchantColor = roblox.Color3.fromRGB(120, 255, 210), WeaponEnchantLevel = 6 }), RIG_CAM },
	{ "A plunge: the slam", 0.1, function()
		CombatFx.slam(V(0, 0, -2), 10, C3(255, 150, 70), true)
		CombatFx.impact(V(0, 1, -2), { element = "fire", weight = 2 })
	end, { { 12, 10, 12 }, { 0, 0.5, -2 } } },
} }
PAGES.hits = { cols = 4, w = 420, h = 280, scenes = {
	{ "A light blow", 0.06, function()
		CombatFx.impact(V(0, 3, 0), { weight = 0.6, dir = V(0.3, 0.1, -1) })
	end },
	{ "A heavy fire blow, a crit", 0.08, function()
		CombatFx.impact(V(0, 3, 0), { element = "fire", weight = 2, crit = true, dir = V(0.3, 0.1, -1) })
	end },
	{ "A lightning finisher", 0.09, function()
		CombatFx.impact(V(0, 3, 0), { element = "lightning", weight = 3, dir = V(0.3, 0.1, -1) })
	end },
	{ "A void blow caving in", 0.22, function()
		CombatFx.impact(V(0, 3, 0), { element = "void", weight = 2 })
	end },
	{ "A frost blow", 0.12, function()
		CombatFx.impact(V(0, 3, 0), { element = "frost", weight = 1.6, dir = V(0.3, 0.1, -1) })
	end },
	{ "A monster's blow on you", 0.08, function()
		CombatFx.playerHit(V(0, 3, 0), 4, false)
	end },
	{ "A monster dies: crystal and motes", 0.32, function()
		local m = monsterModel(V(0, 3.2, 0))
		CombatFx.dissolve(m, C3(120, 180, 255))
		CombatFx.kill(V(0, 4, 0), 3)
	end, { { 9, 7, 11 }, { 0, 3.5, 0 } } },
	{ "An S-rank monster's last blow", 0.2, function()
		CombatFx.kill(V(0, 4, 0), 6)
	end, { { 9, 7, 11 }, { 0, 3.5, 0 } } },
	{ "A boss's marks filling (0.8 s of 1)", 0.8, function()
		if MonsterAnim then
			MonsterAnim.fx({ fx = "monster", what = "tele_ring", at = { -5, 2.6, -2 }, r = 7, t = 1, c = { 255, 70, 50 } })
			MonsterAnim.fx({ fx = "monster", what = "tele_cone", at = { 6, 2.6, 4 }, dir = { -0.3, 0, -1 }, len = 14, angle = 40, t = 1, c = { 255, 140, 40 } })
			MonsterAnim.fx({ fx = "monster", what = "tele_line", at = { -8, 2.6, 8 }, to = { 6, 2.6, -8 }, r = 2.5, t = 1, c = { 255, 90, 60 } })
		end
	end, { { 0, 18, 18 }, { 0, 0, -1 } } },
	{ "S-rank ultimate: Inferno", 0.3, function()
		SkillFx.play({ fx = "ability", ability = "inferno", element = "fire", tier = 6, slot = "G", player = 1, at = { 0, 3, 0 }, dir = { 0, 0, -1 }, floor = 0, targets = { { 6, 3, -4 }, { -5, 3, 3 } } })
	end, { { 18, 14, 20 }, { 0, 1, 0 } } },
	{ "The combo's tenth hit", 0.12, function()
		for _ = 1, 9 do
			CombatFx.comboHit(1, V(0, 3, -3))
		end
		table.clear(CombatFx.jobs)
		CombatFx.comboHit(1, V(0, 3, -3))
	end, { { 10, 8, 12 }, { 0, 1.5, -1 } } },
	{ "An earth weapon's heavy hit", 0.12, function()
		WeaponFx.hit(V(0, 3, 0), "earth", 30, { heavy = true, dir = V(0, 0, -1), sound = false })
	end },
} }
-- (what several of a pack do together: server/HunterLive/PackWays2)
local function later(t: number, f: () -> ())
	Loader.globals.task.delay(t, f)
end
local function pack(d: any)
	d.fx = "monster"
	MonsterAnim.fx(d)
end
PAGES.packs = { cols = 3, w = 560, h = 340, scenes = {
	{ "A thread between two spiders, coming", 2.3, function()
		pack({ what = "packline", id = "a", at = { 0, 2.6, -9 }, from = { -10, 2.6, -9 }, to = { 10, 2.6, -9 }, way = { 0, 0, 1 }, set = 1.15, wait = 0.35, run = 2, speed = 14, c = { 236, 240, 248 }, kind = "web" })
	end, { { 0, 9, 20 }, { 0, 0.5, 0 } } },
	{ "A crackling line, as it goes taut", 1.2, function()
		pack({ what = "packline", id = "b", at = { 0, 2.6, -5 }, from = { -10, 2.6, -5 }, to = { 10, 2.6, -5 }, way = { 0, 0, 1 }, set = 1.15, wait = 0.35, run = 2, speed = 14, c = { 140, 220, 255 }, kind = "spark" })
	end, { { 0, 9, 18 }, { 0, 1, -2 } } },
	{ "The line snaps", 1.3, function()
		pack({ what = "packline", id = "c", at = { 0, 2.6, -5 }, from = { -10, 2.6, -5 }, to = { 10, 2.6, -5 }, way = { 0, 0, 1 }, set = 1.15, wait = 0.35, run = 2, speed = 14, c = { 140, 220, 255 }, kind = "spark" })
		later(1.2, function()
			pack({ what = "packlineoff", id = "c", why = "cut", at = { -10, 2.6, -5 }, c = { 140, 220, 255 } })
		end)
	end, { { -4, 8, 12 }, { -7, 2, -5 } } },
	{ "A volley: rings across you", 1.3, function()
		for k = -1, 2 do
			pack({ what = "tele_ring", at = { k * 8.6, 2.6, 0 }, r = 3.9, t = 1.6, c = { 255, 80, 60 } })
			later(1.05, function()
				pack({ what = "shot", at = { k * 5, 5, -26 }, to = { k * 8.6, 2.6, 0 }, t = 0.55, kind = "arrow", lob = true })
			end)
		end
	end, { { 2, 16, 24 }, { 3, 0, -4 } } },
	{ "Shoulder to shoulder: a lane each", 0.75, function()
		pack({ what = "packrank", at = { 0, 2.6, -14 }, n = 3, t = 0.95 })
		for k = -1, 1 do
			pack({ what = "tele_line", at = { k * 5.2, 2.6, -14 }, to = { k * 5.2, 2.6, 14 }, r = 2.4, t = 0.95, c = { 255, 100, 60 } })
		end
	end, { { 0, 18, 24 }, { 0, 0, 0 } } },
	{ "A breath from side to side", 1.35, function()
		for k = -1, 1 do
			local a = k * math.rad(34)
			local d = { math.sin(a), 0, math.cos(a) }
			local when = 0.85 + (k + 1) * 0.42
			pack({ what = "tele_cone", at = { 0, 2.6, -10 }, dir = d, len = 20, angle = 17, t = when, c = { 255, 120, 40 } })
			later(when, function()
				pack({ what = "cone", at = { 0, 4, -9 }, dir = d, len = 20, angle = 17, t = 0.45, c = { 255, 120, 40 } })
			end)
		end
	end, { { 0, 16, 22 }, { 0, 0, -1 } } },
} }
PAGES.procs = { cols = 4, w = 420, h = 280, scenes = {} }
for _, pr in { { "burst", "fire" }, { "chain", "lightning" }, { "slash", "wind" }, { "mark", "void" }, { "heal", "life" }, { "shield", "frost" }, { "execute", "holy" }, { "echo", "mana" } } do
	table.insert(PAGES.procs.scenes, { string.format("Proc: %s (%s)", pr[1], pr[2]), if pr[1] == "mark" then 0.3 else 0.14, function()
		local ok = CombatFx.proc({ fx = "proc", kind = pr[1], element = pr[2], rank = 5, from = { 0, 3, 5 }, to = { 0, 3, -4 }, at = if pr[1] == "chain" then nil else { 0, 3, -4 }, floor = 0 })
		if not ok then
			error("no proc")
		end
	end, { { 10, 8, 10 }, { 0, 2, 0 } } })
end
-- (the ground a Mage's big spell leaves charged: Hunter/ClassWays, Full Pattern)
PAGES.ground = { cols = 2, w = 640, h = 420, scenes = {} }
for i, el in { "frost", "fire", "lightning", "mana" } do
	table.insert(PAGES.ground.scenes, { "Charged ground: " .. el, 0.4 + i * 0.35, function()
		if not CombatFx.proc({ fx = "proc", kind = "ground", element = el, rank = 5, player = 1, at = { 0, 3, -6 }, floor = 0, radius = 13, hold = 6 }) then
			error("no proc")
		end
	end, { { 6, 15, 18 }, { 0, 0, -6 } } })
end

table.insert(PAGES.ground.scenes, { "Gone: an Assassin was here", 0.12, function()
	CombatFx.proc({ fx = "proc", kind = "gone", element = "void", rank = 5, player = 1, at = { 0, 3, 0 }, floor = 0 })
end, { { 6, 7, 10 }, { 0, 2, 0 } } })
table.insert(PAGES.ground.scenes, { "Gone: a third of a second on", 0.35, function()
	CombatFx.proc({ fx = "proc", kind = "gone", element = "void", rank = 5, player = 1, at = { 0, 3, 0 }, floor = 0 })
end, { { 6, 7, 10 }, { 0, 2, 0 } } })

-- (v-boost) your own S-rank ultimates through their beats: the post-processing as it stands
local function ult(id: string, label: string): any
	local ab = Abilities.byId[id]
	local at, wait = landsAt(id)
	return { string.format("%s (%s, S) lands", label, ab.element), wait + 0.1, function()
		local m = message(id)
		m.slot = "G"
		m.tier = 6
		SkillFx.play(m)
	end, camOn(at, farFor(ab) * 1.2) }
end
PAGES.ultimate = { cols = 4, w = 420, h = 280, scenes = {
	{ "Inferno (fire, G): the blow lands", 0.1, function()
		SkillFx.play({ fx = "ability", ability = "inferno", element = "fire", tier = 6, slot = "G", player = 1, at = { 0, 3, 0 }, dir = { 0, 0, -1 }, floor = 0, targets = { { 6, 3, -4 }, { -5, 3, 3 } } })
	end, { { 18, 14, 20 }, { 0, 1, 0 } } },
	{ "Inferno: 0.15 s", 0.15, function()
		SkillFx.play({ fx = "ability", ability = "inferno", element = "fire", tier = 6, slot = "G", player = 1, at = { 0, 3, 0 }, dir = { 0, 0, -1 }, floor = 0, targets = { { 6, 3, -4 }, { -5, 3, 3 } } })
	end, { { 18, 14, 20 }, { 0, 1, 0 } } },
	{ "Inferno: 0.35 s", 0.35, function()
		SkillFx.play({ fx = "ability", ability = "inferno", element = "fire", tier = 6, slot = "G", player = 1, at = { 0, 3, 0 }, dir = { 0, 0, -1 }, floor = 0, targets = { { 6, 3, -4 }, { -5, 3, 3 } } })
	end, { { 18, 14, 20 }, { 0, 1, 0 } } },
	{ "Inferno: 0.8 s (settling)", 0.8, function()
		SkillFx.play({ fx = "ability", ability = "inferno", element = "fire", tier = 6, slot = "G", player = 1, at = { 0, 3, 0 }, dir = { 0, 0, -1 }, floor = 0, targets = { { 6, 3, -4 }, { -5, 3, 3 } } })
	end, { { 18, 14, 20 }, { 0, 1, 0 } } },
	ult("heavens_bolt", "Heaven's bolt"),
	ult("pillar_of_light", "Pillar of light"),
	ult("cataclysm", "Cataclysm"),
	ult("collapse", "Collapse"),
} }
local want = wantPages
local ORDER = { "moves_a", "moves_b", "shapes", "weapons", "hits", "packs", "procs", "ground", "ultimate" }
for _, pageName in ORDER do
	if next(want) ~= nil and not want[pageName] then
		continue
	end
	local page = PAGES[pageName]
	table.clear(bursts)
	local out = { scenes = {}, bursts = bursts, texmap = texmap, layout = { cols = page.cols, w = page.w, h = page.h } }
	for i, s in page.scenes do
		scene = i
		for _, c in fxRoot:GetChildren() do
			if c.Name ~= "CombatFxPool" and c.Name ~= "FxSprites" then
				c:Destroy()
			end
		end
		for _, c in workspace:GetChildren() do
			if c ~= fxRoot and c ~= camera then
				c:Destroy()
			end
		end
		advance(now + 3)
		table.clear(queue)
		table.clear(tweens)
		table.clear(CombatFx.jobs)
		pcall(CombatFx.cleanup)
		CombatWorld.clear()
		now = 0
		casterModel = nil
		local mark = #bursts
		-- (the camera where the panel looks from: rings and sprites face it)
		do
			local cm = s[4] or { { 9, 7, 11 }, { 0, 2.5, 0 } }
			camera.CFrame = roblox.CFrame.lookAt(roblox.Vector3.new(cm[1][1], cm[1][2], cm[1][3]), roblox.Vector3.new(cm[2][1], cm[2][2], cm[2][3]))
		end
		local ok, err = pcall(s[3])
		if not ok then
			print("  (" .. s[1] .. ": " .. tostring(err) .. ")")
		end
		advance(s[2])
		local d = dump({ workspace }, s[1])
		d.t = s[2]
		d.cam = s[4] or { { 9, 7, 11 }, { 0, 2.5, 0 } }
		d.missing = not ok or nil
		out.scenes[i] = d
		print(string.format("%-8s %-58s %3d parts %3d beams %3d bursts %3d sprites%s", pageName, string.sub(s[1], 1, 58), #d.parts, #d.beams, #bursts - mark, if d.sprites then #d.sprites else 0, if d.post and d.post.enabled then string.format("  post: punch %.2f rays %.2f exposure %.2f focus %s", d.post.punch or 0, d.post.rays or 0, d.post.exposure or 0, tostring(d.post.focusOn)) else ""))
	end
	fs.writeDir("tools/vfx/shots")
	local path = "tools/vfx/shots/flash_" .. pageName .. (if OPT.tag then "_" .. OPT.tag else "") .. "_dump.json"
	fs.writeFile(path, serde.encode("json", out))
	print(path)
end
