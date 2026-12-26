--[[
	FIGHT CINEMA (BitLeveling): the fights' own cutscenes on the life's screens, filmed in a Gate.

	The fights you don't walk (a card's fight, a boss fought in turns) used to be acted on the old
	kit's street sets (UI/Stage: walk in, a name plate, FIGHT, VICTORY). These are new, and look
	like the live city's Gates: a chamber of the Gate's own kind (its rock, ice, fire or ruin, a
	rune ring where the boss stands, the Gate you came through glowing behind you), the people as
	the one character they are everywhere (UI/RigView: your look, your rank's gear, your weapon;
	your party as they look on the party screen), the monsters as the live city builds them
	(Hunter/Monsters, a boss in its own look: Hunter/BossLooks, sized as its Gate has it:
	Games/BitLeveling/BossScenes), effects in layers, and a camera that cuts between shots.

		FightCine.enabled(ctx) -> boolean             the 3D stage is there and cutscenes are on
		FightCine.bossIntro(ctx, layer, boss, opts)   a Gate boss's entrance (boss = the battle
		                                              view's boss; opts.fighters = its fighters)
		FightCine.clash(ctx, layer, clash, opts)      a card's fight starts: you and the foe rush
		                                              in and meet in the middle
		FightCine.outcome(ctx, layer, clash, opts)    and how it ended: your finishing blow, or
		                                              you knocked to one knee
		FightCine.finisher(ctx, layer, spec)          a boss in turns brought down: the party's
		                                              blows, your finishing strike, the Gate cleared
		                                              (spec = { boss, fighters, grade?, quick? })
		FightCine.buildRoom(folder, opts) -> meta     the chamber alone (UI/Arena's fights use it)
		FightCine.themeOf(bossId?, enemy?, art?) -> theme, rank, red
	Each yields until it's over and returns true if it played (false: the caller shows its old
	scene). SKIP (or Space, Enter, a pad's B or Start) ends one at once.

	HOW ONE PLAYS (a "film"): a plan of shots (a camera move each, eased over its time) and cues
	(something happens at a time). Every frame is run in a pcall, every cue in its own; a frame
	that fails is skipped, and after many failures the film ends. Slow motion stretches the
	film's own clock. The 3D stage (UI/World3D) puts the camera, the light and the HUD back when
	the film closes, whatever happened; nothing is left in the Workspace.

	The look: the Gate's rank light (E grey .. S red), soft glows and real lights, Neon only on
	thin or small pieces (the play-tests: "too much neon"), ForceField and Glass for the big
	shapes of an effect. Particles from client/CombatFx are laid on top where it's running.
	FightCine.offline = true (the offline renders) places the monsters' joints by hand.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local World3D = require(script.Parent.World3D)
local RigView = require(script.Parent.RigView)

local FightCine = {}
FightCine.offline = false
FightCine.current = nil :: any -- the film playing now (tools read it)
FightCine.played = {} :: { [string]: number } -- how many of each kind played (tests)

local C, F = Theme.colors, Theme.fonts
local new = Kit.new
local V3 = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local M = Enum.Material

-- ── the modules it leans on (each optional: a missing one leaves its part out) ──
local mods: { [string]: any } = {}
local function opt(key: string, find: () -> Instance?): any
	local have = mods[key]
	if have == nil then
		local ok, m = pcall(function()
			local inst = find()
			return if inst then require(inst :: any) else nil
		end)
		have = if ok and m then m else false
		mods[key] = have
	end
	return have or nil
end
local function shared(): Instance?
	return ReplicatedStorage:FindFirstChild("LifeSim")
end
local function hunterMod(name: string): any
	return opt("H." .. name, function()
		local s = shared()
		local h = s and s:FindFirstChild("Hunter")
		return h and h:FindFirstChild(name)
	end)
end
local function clientMod(name: string): any
	return opt("C." .. name, function()
		return script.Parent.Parent:FindFirstChild(name)
	end)
end
local function uiMod(name: string): any
	return opt("U." .. name, function()
		return script.Parent:FindFirstChild(name)
	end)
end
local function bossScenes(): any
	return opt("BossScenes", function()
		local s = shared()
		local g = s and s:FindFirstChild("Games")
		local b = g and g:FindFirstChild("BitLeveling")
		return b and b:FindFirstChild("BossScenes")
	end)
end

local function sfx(name: string, opts: any?)
	local S = clientMod("Sfx")
	if S and S.play then
		pcall(S.play, name, opts)
	end
end
local function cfx(name: string, ...: any)
	local X = clientMod("CombatFx")
	local fn = X and X[name]
	if fn then
		pcall(fn, ...)
	end
end

-- ── small maths ──────────────────────────────────────────────────────────────
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local EASE = {
	linear = function(k: number): number
		return k
	end,
	out = function(k: number): number
		return 1 - (1 - k) ^ 3
	end,
	inn = function(k: number): number
		return k * k * k
	end,
	inOut = function(k: number): number
		return if k < 0.5 then 4 * k * k * k else 1 - (-2 * k + 2) ^ 3 / 2
	end,
	expo = function(k: number): number
		return if k >= 1 then 1 else 1 - 2 ^ (-10 * k)
	end,
}
FightCine.EASE = EASE
local fadeCard: (any) -> ()
local LAST_AT: Vector3? = nil -- where the shot being worked out looks (the camera's subject)
local fitScreen: (CFrame, number, number) -> (CFrame, number)
local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local function rgb(t: any, fallback: Color3?): Color3
	if typeof(t) == "Color3" then
		return t
	end
	if type(t) == "table" and #t >= 3 then
		return Color3.fromRGB(t[1], t[2], t[3])
	end
	return fallback or WHITE
end
local function flat(v: Vector3): Vector3
	return V3(v.X, 0, v.Z)
end
-- the yaw that turns a figure built facing -Z toward a direction
local function yawTo(dir: Vector3): number
	local d = flat(dir)
	if d.Magnitude < 1e-4 then
		return 0
	end
	return math.atan2(-d.X, -d.Z)
end

-- ── a part ───────────────────────────────────────────────────────────────────
local function mk(parent: Instance, props: any): BasePart
	local p = Instance.new(if props.wedge then "WedgePart" else "Part") :: BasePart
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = props.shadow == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = props.material or M.SmoothPlastic
	if props.shape and p:IsA("Part") then
		(p :: Part).Shape = props.shape
	end
	p.Size = props.size or V3(1, 1, 1)
	p.CFrame = props.cf or CF()
	p.Color = props.color or WHITE
	p.Transparency = props.transparency or 0
	p.Name = props.name or "Piece"
	if props.neonOk then
		p:SetAttribute("NeonOK", true)
	end
	p.Parent = parent
	return p
end
local function light(host: BasePart, color: Color3, range: number, brightness: number): PointLight
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = host
	return l
end

-- a ring of short thin Neon pieces (never one big glowing disc: the play-tests' "too much neon")
local function ringSegs(parent: Instance, n: number, color: Color3, transparency: number, name: string): { BasePart }
	local segs = {}
	for i = 1, n do
		segs[i] = mk(parent, { name = name, size = V3(1, 0.06, 0.2), color = color, material = M.Neon, transparency = transparency })
	end
	return segs
end
local function placeRing(segs: { BasePart }, center: Vector3, r: number, width: number)
	local n = #segs
	local seg = 2 * math.pi * r / n * 1.04
	for i, p in segs do
		local a = (i - 1) / n * 2 * math.pi
		p.Size = V3(seg, 0.06, width)
		p.CFrame = CF(center) * ANG(0, a, 0) * CF(0, 0, -r)
	end
end
FightCine.ringSegs, FightCine.placeRing = ringSegs, placeRing

-- ════════════════════════════════════════════════════════════════════════════
-- THE CHAMBER
-- ════════════════════════════════════════════════════════════════════════════
-- the looks a Gate's room comes in (each of BossScenes' 54 places is one of these, tinted)
--   floor/wall: colour and material; roof: a cave's ceiling (nil: open sky); props: what stands
--   about; glow: the colour of its lit things (nil: the Gate's rank light)
local LOOKS = {
	cave = { floor = { { 58, 54, 56 }, M.Slate }, wall = { { 44, 41, 48 }, M.Slate }, roof = true, props = "cave" },
	ice = { floor = { { 150, 178, 206 }, M.Glacier }, wall = { { 120, 156, 196 }, M.Ice }, roof = true, props = "ice", glow = { 150, 210, 255 } },
	snow = { floor = { { 214, 222, 234 }, M.Snow }, wall = { { 150, 166, 190 }, M.Ice }, props = "ice", glow = { 170, 220, 255 } },
	fire = { floor = { { 52, 46, 48 }, M.Basalt }, wall = { { 40, 34, 36 }, M.Basalt }, roof = true, props = "fire", glow = { 255, 130, 60 } },
	crypt = { floor = { { 64, 64, 72 }, M.Cobblestone }, wall = { { 50, 50, 58 }, M.Cobblestone }, roof = true, props = "crypt", glow = { 255, 200, 120 } },
	ruin = { floor = { { 70, 84, 84 }, M.Limestone }, wall = { { 92, 100, 96 }, M.Marble }, roof = true, props = "ruin", glow = { 110, 220, 210 } },
	grove = { floor = { { 52, 74, 50 }, M.Grass }, wall = { { 70, 52, 40 }, M.Wood }, props = "grove", glow = { 255, 210, 130 } },
	hive = { floor = { { 96, 72, 44 }, M.Sand }, wall = { { 150, 100, 40 }, M.Glass }, roof = true, props = "hive", glow = { 255, 180, 70 } },
	nest = { floor = { { 54, 50, 54 }, M.Slate }, wall = { { 40, 38, 44 }, M.Slate }, roof = true, props = "nest", glow = { 200, 230, 255 } },
	hall = { floor = { { 46, 44, 56 }, M.Marble }, wall = { { 60, 56, 70 }, M.Marble }, roof = true, props = "hall" },
	fort = { floor = { { 90, 72, 52 }, M.Ground }, wall = { { 96, 70, 46 }, M.Wood }, props = "fort", glow = { 255, 170, 90 } },
	mine = { floor = { { 84, 68, 52 }, M.Ground }, wall = { { 56, 48, 44 }, M.Slate }, roof = true, props = "mine" },
	sand = { floor = { { 176, 146, 100 }, M.Sand }, wall = { { 160, 126, 84 }, M.Sandstone }, props = "sand", glow = { 255, 210, 140 } },
	sky = { floor = { { 96, 98, 104 }, M.Rock }, wall = { { 84, 86, 94 }, M.Rock }, props = "sky", glow = { 200, 230, 255 } },
	void = { floor = { { 30, 28, 44 }, M.Glass }, wall = { { 40, 34, 60 }, M.Marble }, props = "void" },
	street = { floor = { { 44, 46, 52 }, M.Asphalt }, wall = { { 60, 62, 70 }, M.Concrete }, props = "street", glow = { 255, 214, 150 } },
	dojo = { floor = { { 140, 104, 70 }, M.WoodPlanks }, wall = { { 110, 84, 60 }, M.Wood }, roof = true, props = "dojo", glow = { 255, 220, 170 } },
	roof = { floor = { { 70, 72, 78 }, M.Concrete }, wall = { { 60, 62, 70 }, M.Concrete }, props = "roof", glow = { 255, 214, 150 } },
}
FightCine.LOOKS = LOOKS
local LOOK_OF = {
	cavern = "cave", slime = "cave", burrows = "cave", den = "cave", quarry = "mine", mine = "mine", nest = "nest",
	fort = "fort", warcamp = "fort", market = "fort", crypt = "crypt", tomb = "sand", graveyard = "crypt", lichtower = "crypt",
	ruin = "ruin", drowned = "ruin", coral = "ruin", bog = "grove", grove = "grove", mushroom = "grove", bamboo = "grove",
	thornmaze = "grove", jungle = "grove", roots = "grove", sanctum = "grove", ice = "ice", crevasse = "ice", citadel = "ice",
	snowfield = "snow", forge = "fire", lair = "fire", lavatube = "fire", caldera = "fire", obsidian = "fire", clockwork = "hall",
	bastion = "hall", hive = "hive", throne = "hall", manor = "hall", library = "hall", toybox = "hall", giant = "hall",
	cathedral = "hall", mirror = "void", colosseum = "sand", saltflat = "sand", ridge = "sky", roost = "sky", skyisle = "sky",
	stormpeak = "sky", celestial = "void", starfall = "void", rift = "void", subway = "street", street = "street",
	alley = "street", dojo = "dojo", rooftop = "roof",
}
LOOK_OF.eclipse, LOOK_OF.luggage, LOOK_OF.upturned, LOOK_OF.leviathan, LOOK_OF.glasssea = "sand", "hall", "void", "crypt", "void"
require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("PlaceKin")).fill(LOOK_OF)
FightCine.LOOK_OF = LOOK_OF
local RANK_LIGHT = { { 170, 180, 205 }, { 96, 214, 136 }, { 92, 164, 255 }, { 172, 116, 255 }, { 255, 152, 64 }, { 255, 84, 72 } }
local RED_LIGHT = { 255, 52, 58 }

-- which room, which rank, and is it red: for a boss (BossScenes' own entry), or any foe
function FightCine.themeOf(bossId: string?, enemy: any?, art: string?): (string, number, boolean)
	local B = bossScenes()
	if B and bossId then
		local ok, scene = pcall(B.forBoss, bossId, enemy)
		if ok and type(scene) == "table" then
			return scene.theme or "cavern", tonumber(scene.rank) or 3, scene.red == true
		end
	end
	if B and type(enemy) == "table" then
		local family, rank = nil, nil
		local shape = enemy.shape
		if type(shape) == "string" then
			family = string.match(shape, "^hunter:([%w_]+)$")
		end
		local Monsters = hunterMod("Monsters")
		if Monsters then
			local ok, kind, fam = pcall(B.kindFor, enemy, enemy.name, Monsters, hunterMod("Bestiary"))
			if ok and kind then
				family = family or fam
				local d = Monsters.DEFS and Monsters.DEFS[kind]
				rank = d and tonumber(d.rank)
			end
		end
		local preset = B.foes and enemy.id and B.foes[enemy.id]
		rank = (preset and preset.rank) or rank or 3
		local ok, place = pcall(B.placeFor, enemy, family, art)
		if ok and type(place) == "string" then
			return place, math.clamp(rank, 1, 6), false
		end
	end
	return if type(enemy) == "table" and enemy.kind == "creature" then "cavern" else "alley", 3, false
end

-- builds the chamber into folder. opts = { theme, rank, red, arena (the fight line runs along X:
-- UI/Arena's stage), seed }. Returns { floorY = 0, look, glow, bossAt, gateAt, gateCf }
function FightCine.buildRoom(folder: Instance, opts: any?): any
	opts = opts or {}
	local theme = tostring(opts.theme or "cavern")
	local lookId = LOOK_OF[theme] or "cave"
	local L = LOOKS[lookId]
	local rank = math.clamp(tonumber(opts.rank) or 3, 1, 6)
	local rankLight = rgb(if opts.red then RED_LIGHT else RANK_LIGHT[rank])
	local glow = if L.glow then rgb(L.glow):Lerp(rankLight, 0.35) else rankLight
	local seed = 0
	for i = 1, #theme do
		seed = (seed * 31 + string.byte(theme, i)) % 1000003
	end
	local rand = Random.new(seed + (tonumber(opts.seed) or 0) + rank * 17)
	local function r(a: number?, b: number?): number
		if a == nil then
			return rand:NextNumber()
		end
		return rand:NextNumber(a, b or a)
	end
	local room = Instance.new("Model")
	room.Name = "GateRoom"
	room:SetAttribute("Theme", theme)
	room:SetAttribute("Look", lookId)
	room.Parent = folder
	local floorC, floorM = rgb(L.floor[1]), L.floor[2]
	local wallC, wallM = rgb(L.wall[1]), L.wall[2]
	local R = 44 -- the room's radius
	-- the floor, a darker ring at its edge, and the walls standing round it
	mk(room, { name = "Floor", size = V3(150, 2, 150), cf = CF(0, -1, 0), color = floorC, material = floorM })
	mk(room, { name = "FloorEdge", shape = Enum.PartType.Cylinder, size = V3(0.2, R * 2 + 30, R * 2 + 30), cf = CF(0, 0.02, 0) * ANG(0, 0, math.rad(90)), color = floorC:Lerp(BLACK, 0.3), material = floorM })
	mk(room, { name = "FloorMid", shape = Enum.PartType.Cylinder, size = V3(0.2, R * 2 - 6, R * 2 - 6), cf = CF(0, 0.04, 0) * ANG(0, 0, math.rad(90)), color = floorC, material = floorM })
	local open = L.roof ~= true
	local wallH = if open then 18 else 60
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2 + r(-0.05, 0.05)
		local d = R + r(4, 9)
		local h = wallH * r(0.7, 1.15)
		local w = r(14, 20)
		mk(room, { name = "Wall", size = V3(w, h, r(8, 12)), cf = CF(math.sin(a) * d, h / 2 - 1, math.cos(a) * d) * ANG(0, a, 0) * ANG(r(-0.06, 0.06), 0, r(-0.08, 0.08)), color = wallC:Lerp(BLACK, r(0, 0.35)), material = wallM })
	end
	if not open then
		mk(room, { name = "Roof", size = V3(160, 2, 160), cf = CF(0, 62, 0), color = wallC:Lerp(BLACK, 0.6), material = wallM })
	end
	-- pillars round the middle (where the theme stands them), never in the fight's way
	local props = L.props
	local function ring(n: number, dist: number, fn: (number, Vector3, number) -> ())
		for i = 0, n - 1 do
			local a = (i + 0.5) / n * math.pi * 2
			local d = dist + r(-2, 2)
			fn(i, V3(math.sin(a) * d, 0, math.cos(a) * d), a)
		end
	end
	local lit = 0
	local function glowAt(pos: Vector3, color: Color3, size: number, range: number, bright: number)
		-- a small glowing thing (Neon kept small) and, for a few, a real light
		local p = mk(room, { name = "Glow", shape = Enum.PartType.Ball, size = V3(size, size, size), cf = CF(pos), color = color, material = M.Neon, transparency = 0.15 })
		if lit < 9 then
			lit += 1
			light(p, color, range, bright)
		end
		return p
	end
	local function crystal(pos: Vector3, color: Color3, h: number, lean: number)
		local w = h * 0.28
		mk(room, { name = "Crystal", size = V3(w, h, w), cf = CF(pos + V3(0, h * 0.4, 0)) * ANG(lean, r(0, 3), lean * 0.6) * ANG(0, math.rad(45), 0), color = color:Lerp(WHITE, 0.25), material = M.Glass, transparency = 0.25 })
		mk(room, { name = "CrystalCore", size = V3(w * 0.35, h * 0.75, w * 0.35), cf = CF(pos + V3(0, h * 0.4, 0)) * ANG(lean, 0, lean * 0.6), color = color, material = M.Neon, transparency = 0.2 })
	end
	if props == "cave" or props == "mine" or props == "nest" then
		ring(9, 33, function(i, at, a)
			local h = r(10, 22)
			mk(room, { name = "Rock", size = V3(r(5, 8), h, r(5, 8)), cf = CF(at + V3(0, h / 2 - 1, 0)) * ANG(r(-0.1, 0.1), a, r(-0.12, 0.12)), color = wallC:Lerp(floorC, r()), material = wallM })
			if i % 2 == 0 then
				crystal(at + V3(r(-3, 3), 0, r(-3, 3)) * 0.92, glow, r(3, 6), r(-0.4, 0.4))
			end
		end)
		for _ = 1, 14 do
			local a, d = r(0, math.pi * 2), r(14, 40)
			local len = r(6, 16)
			mk(room, { name = "Stalactite", wedge = false, size = V3(r(1.6, 3.2), len, r(1.6, 3.2)), cf = CF(math.sin(a) * d, 61 - len / 2, math.cos(a) * d) * ANG(0, r(0, 3), 0), color = wallC:Lerp(BLACK, 0.25), material = wallM })
		end
		if props == "mine" then
			for _, x in { -14, 14 } do
				for z = -24, 24, 16 do
					mk(room, { name = "Beam", size = V3(1.2, 16, 1.2), cf = CF(x, 8, z), color = rgb({ 110, 82, 52 }), material = M.Wood })
				end
				mk(room, { name = "Beam", size = V3(1, 1.2, 50), cf = CF(x, 16, 0), color = rgb({ 100, 74, 48 }), material = M.Wood })
				glowAt(V3(x, 13, -8), rgb({ 255, 190, 110 }), 0.7, 22, 1.2)
			end
		end
		if props == "nest" then
			for _ = 1, 10 do
				local a = r(0, math.pi * 2)
				local p0 = V3(math.sin(a) * 34, r(8, 30), math.cos(a) * 34)
				local p1 = V3(math.sin(a + r(0.6, 1.3)) * 34, r(8, 30), math.cos(a + r(0.6, 1.3)) * 34)
				local mid = (p0 + p1) / 2
				mk(room, { name = "Web", size = V3(0.12, 0.12, (p1 - p0).Magnitude), cf = CFrame.lookAt(mid, p1), color = rgb({ 220, 224, 230 }), material = M.SmoothPlastic, transparency = 0.45 })
			end
		end
	elseif props == "ice" then
		ring(10, 32, function(i, at, a)
			local h = r(12, 26)
			mk(room, { name = "IcePillar", size = V3(r(3, 5), h, r(3, 5)), cf = CF(at + V3(0, h / 2 - 1, 0)) * ANG(r(-0.15, 0.15), a, r(-0.15, 0.15)), color = rgb({ 170, 214, 250 }), material = M.Glass, transparency = 0.25 })
			if i % 3 == 0 then
				glowAt(at + V3(0, 2, 0) * 0.9, glow, 0.8, 24, 1.1)
			end
		end)
		for _ = 1, 12 do
			mk(room, { name = "Drift", shape = Enum.PartType.Ball, size = V3(r(6, 12), r(2, 4), r(6, 12)), cf = CF(r(-36, 36), 0, r(-36, 36)), color = rgb({ 226, 234, 246 }), material = M.Snow })
		end
	elseif props == "fire" then
		ring(9, 32, function(i, at, a)
			local h = r(10, 24)
			mk(room, { name = "Basalt", size = V3(r(4, 6), h, r(4, 6)), cf = CF(at + V3(0, h / 2 - 1, 0)) * ANG(0, a + 0.5, 0), color = rgb({ 36, 30, 32 }), material = M.Basalt })
		end)
		for _, p in { { -24, -18 }, { 22, -24 }, { -30, 10 }, { 28, 14 } } do
			mk(room, { name = "Lava", shape = Enum.PartType.Cylinder, size = V3(0.3, r(10, 16), r(10, 16)), cf = CF(p[1], 0.08, p[2]) * ANG(0, 0, math.rad(90)), color = rgb({ 255, 110, 40 }), material = M.CrackedLava })
			glowAt(V3(p[1], 1.2, p[2]), rgb({ 255, 120, 50 }), 0.6, 26, 1.6)
		end
	elseif props == "crypt" or props == "hall" or props == "ruin" or props == "dojo" then
		local colC = if props == "ruin" then rgb({ 150, 160, 156 }) elseif props == "dojo" then rgb({ 120, 70, 50 }) else wallC:Lerp(WHITE, 0.08)
		local colM = if props == "ruin" then M.Marble elseif props == "dojo" then M.Wood else wallM
		ring(10, 30, function(i, at, a)
			local broken = props == "ruin" and i % 3 == 1
			local h = if broken then r(6, 12) else 28
			if props == "dojo" then
				h = 22
			end
			mk(room, { name = "Column", shape = if props == "crypt" or props == "dojo" then nil else Enum.PartType.Cylinder, size = if props == "crypt" or props == "dojo" then V3(3.2, h, 3.2) else V3(h, 3.4, 3.4), cf = if props == "crypt" or props == "dojo" then CF(at + V3(0, h / 2 - 1, 0)) * ANG(0, a, 0) else CF(at + V3(0, h / 2 - 1, 0)) * ANG(0, 0, math.rad(90)), color = colC, material = colM })
			if props == "hall" and i % 2 == 0 then
				-- a long banner in the Gate's colour
				mk(room, { name = "Banner", size = V3(3, 12, 0.2), cf = CF(at * 0.97 + V3(0, 17, 0)) * ANG(0, a, 0), color = glow:Lerp(BLACK, 0.45), material = M.Fabric })
			end
			if (props == "crypt" or props == "dojo") and i % 2 == 0 then
				glowAt(at * 0.93 + V3(0, 6, 0), rgb({ 255, 190, 110 }), 0.5, 18, 1.1)
			end
		end)
		if props == "ruin" then
			mk(room, { name = "Water", size = V3(150, 0.3, 40), cf = CF(0, 0.15, -44), color = rgb({ 40, 80, 96 }), material = M.Glass, transparency = 0.35 })
		end
		if props == "hall" then
			-- braziers either side of the boss's end
			for _, x in { -12, 12 } do
				mk(room, { name = "Brazier", shape = Enum.PartType.Cylinder, size = V3(3, 2.4, 2.4), cf = CF(x, 1.5, -22) * ANG(0, 0, math.rad(90)), color = rgb({ 60, 56, 58 }), material = M.Metal })
				glowAt(V3(x, 3.4, -22), rgb({ 255, 160, 80 }), 1.2, 24, 1.4)
			end
		end
	elseif props == "grove" then
		ring(9, 33, function(i, at, a)
			local h = r(24, 36)
			mk(room, { name = "Trunk", shape = Enum.PartType.Cylinder, size = V3(h, r(3.5, 5.5), r(3.5, 5.5)), cf = CF(at + V3(0, h / 2 - 1, 0)) * ANG(0, 0, math.rad(90)), color = rgb({ 76, 56, 42 }), material = M.Wood })
			mk(room, { name = "Leaves", shape = Enum.PartType.Ball, size = V3(r(14, 20), r(9, 13), r(14, 20)), cf = CF(at + V3(0, h, 0)), color = rgb({ 40, 72, 44 }):Lerp(floorC, r(0, 0.3)), material = M.Grass })
			if i % 2 == 0 then
				glowAt(at * 0.85 + V3(0, 7, 0), glow, 0.7, 20, 1.2)
			end
		end)
	elseif props == "hive" then
		ring(14, 34, function(i, at, a)
			for k = 0, 2 do
				mk(room, { name = "Cell", shape = Enum.PartType.Cylinder, size = V3(3, 5, 5), cf = CF(at + V3(0, 3 + k * 4.6, 0)) * ANG(0, a, 0) * ANG(0, math.rad(90), 0) * ANG(0, 0, math.rad(90)) * ANG(math.rad(30), 0, 0), color = rgb({ 210, 140, 50 }):Lerp(BLACK, r(0, 0.3)), material = M.Glass, transparency = 0.3 })
			end
			if i % 3 == 0 then
				glowAt(at * 0.9 + V3(0, 4, 0), glow, 0.6, 20, 1.2)
			end
		end)
	elseif props == "fort" then
		ring(22, 36, function(i, at, a)
			local h = r(10, 13)
			mk(room, { name = "Stake", shape = Enum.PartType.Cylinder, size = V3(h, 1.6, 1.6), cf = CF(at + V3(0, h / 2 - 1, 0)) * ANG(0, 0, math.rad(90)), color = rgb({ 100, 74, 50 }), material = M.Wood })
			if i % 5 == 0 then
				mk(room, { name = "Banner", size = V3(2.4, 7, 0.2), cf = CF(at * 0.96 + V3(0, 10, 0)) * ANG(0, a, 0), color = glow:Lerp(BLACK, 0.4), material = M.Fabric })
				glowAt(at * 0.9 + V3(0, 3, 0), rgb({ 255, 160, 80 }), 1, 20, 1.3)
			end
		end)
	elseif props == "sand" then
		for _ = 1, 9 do
			mk(room, { name = "Dune", shape = Enum.PartType.Ball, size = V3(r(20, 36), r(6, 10), r(20, 36)), cf = CF(r(-60, 60), -1, r(-60, 60)), color = floorC:Lerp(WHITE, r(0, 0.15)), material = M.Sand })
		end
		ring(7, 32, function(_i, at, a)
			local h = r(8, 16)
			mk(room, { name = "Block", size = V3(r(4, 7), h, r(4, 7)), cf = CF(at + V3(0, h / 2 - 1.5, 0)) * ANG(r(-0.2, 0.2), a, r(-0.2, 0.2)), color = wallC, material = M.Sandstone })
		end)
	elseif props == "sky" or props == "void" then
		ring(8, 34, function(i, at, a)
			local h = r(14, 30)
			mk(room, { name = "Spire", size = V3(r(4, 7), h, r(4, 7)), cf = CF(at + V3(0, h / 2 - 4, 0)) * ANG(r(-0.15, 0.15), a, r(-0.2, 0.2)), color = wallC:Lerp(BLACK, r(0, 0.3)), material = wallM })
			if props == "void" and i % 2 == 0 then
				crystal(at * 0.85 + V3(0, r(4, 10), 0), glow, r(3, 5), r(-0.6, 0.6))
			end
		end)
		if props == "sky" then
			for _ = 1, 10 do
				mk(room, { name = "Cloud", shape = Enum.PartType.Ball, size = V3(r(16, 30), r(6, 10), r(16, 30)), cf = CF(r(-90, 90), r(-14, -6), r(-90, 90)), color = rgb({ 226, 230, 240 }), material = M.SmoothPlastic, transparency = 0.35 })
			end
		end
	elseif props == "street" or props == "roof" then
		-- shopfronts and flats round a street at night, lamps, a Gate's light down the road
		for side = -1, 1, 2 do
			for k = -3, 3 do
				local h = r(18, 34)
				local w = r(10, 14)
				local b = mk(room, { name = "Building", size = V3(12, h, w), cf = CF(side * 30, h / 2 - 1, k * 15), color = wallC:Lerp(rgb({ 70, 60, 64 }), r()), material = M.Concrete })
				local _ = b
				for row = 1, math.floor(h / 6) do
					if r() < 0.55 then
						mk(room, { name = "Window", size = V3(0.2, 1.6, 2.4), cf = CF(side * 23.9, row * 5.2, k * 15 + r(-3, 3)), color = rgb({ 255, 214, 150 }):Lerp(BLACK, r(0.2, 0.55)), material = M.SmoothPlastic })
					end
				end
			end
			for z = -30, 30, 20 do
				mk(room, { name = "Lamp", size = V3(0.5, 12, 0.5), cf = CF(side * 20, 5, z), color = rgb({ 50, 52, 58 }), material = M.Metal })
				glowAt(V3(side * 19, 11, z), rgb({ 255, 220, 170 }), 0.8, 26, 1.2)
			end
		end
		if props == "street" then
			mk(room, { name = "Line", size = V3(0.6, 0.06, 90), cf = CF(0, 0.05, 0), color = rgb({ 200, 190, 150 }):Lerp(BLACK, 0.3), material = M.SmoothPlastic })
		end
	end
	-- rubble and small stones everywhere but the fight's own ground
	for _ = 1, 22 do
		local a, d = r(0, math.pi * 2), r(18, 38)
		local s = r(0.8, 2.4)
		mk(room, { name = "Rubble", size = V3(s, s * 0.7, s), cf = CF(math.sin(a) * d, s * 0.25, math.cos(a) * d) * ANG(r(0, 1), r(0, 3), r(0, 1)), color = floorC:Lerp(wallC, r()):Lerp(BLACK, r(0, 0.3)), material = floorM })
	end
	-- where the boss stands: a low dais and the Gate's rune ring on it
	local bossAt = if opts.arena then V3(5, 0, -1) else V3(0, 0, -15)
	if not opts.arena then
		mk(room, { name = "Dais", shape = Enum.PartType.Cylinder, size = V3(0.8, 26, 26), cf = CF(bossAt + V3(0, 0.3, 0)) * ANG(0, 0, math.rad(90)), color = floorC:Lerp(BLACK, 0.25), material = floorM })
	end
	local ringY = if opts.arena then 0.08 else 0.72
	placeRing(ringSegs(room, 36, rankLight, 0.4, "RuneRing"), bossAt + V3(0, ringY, 0), 10.6, 0.32)
	placeRing(ringSegs(room, 28, rankLight, 0.6, "RuneRing"), bossAt + V3(0, ringY, 0), 7.6, 0.14)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		mk(room, { name = "Rune", size = V3(1.6, 0.06, 0.35), cf = CF(bossAt + V3(math.sin(a) * 9, ringY + 0.03, math.cos(a) * 9)) * ANG(0, a, 0), color = rankLight, material = M.Neon, transparency = 0.45 })
	end
	local heart = mk(room, { name = "BossLight", size = V3(0.2, 0.2, 0.2), cf = CF(bossAt + V3(0, 14, -4)), transparency = 1 })
	light(heart, rankLight, 40, 1.4)
	-- the Gate you came through, behind you (its light on your backs)
	local gateCf = if opts.arena then CFrame.lookAt(V3(-22, 7.4, -26), V3(-22, 7.4, 0)) else CFrame.lookAt(V3(0, 7.4, 27), V3(0, 7.4, 0))
	local gateLight = mk(room, { name = "GateLight", size = V3(0.2, 0.2, 0.2), cf = gateCf * CF(0, 0, -4), transparency = 1 })
	light(gateLight, rgb(if opts.red then RED_LIGHT else { 110, 170, 255 }), 34, 1.1)
	return {
		floorY = 0,
		look = lookId,
		theme = theme,
		glow = glow,
		rankLight = rankLight,
		bossAt = bossAt,
		gateCf = gateCf,
		open = open,
		room = room,
		time = { skyTop = { 10, 12, 22 }, skyLow = { 24, 26, 40 }, ambient = { 96, 100, 124 }, light = { 200, 210, 240 }, dir = { -0.3, -1, -0.5 } },
	}
end

-- ════════════════════════════════════════════════════════════════════════════
-- THE CAST
-- ════════════════════════════════════════════════════════════════════════════
-- A PERSON: their R6 rig (UI/RigView: the same one character as everywhere), every part anchored
-- and moved by the limb it hangs from (what's welded to an arm, a weapon too, swings with it).
-- Poses are angles per limb (x: forward and up, z: out to the side), eased toward a target.
local POSES = {
	idle = { armR = { 0.05, 0.08 }, armL = { 0.05, -0.08 }, legR = { 0, 0 }, legL = { 0, 0 }, lean = 0 },
	guard = { armR = { 1.1, 0.15 }, armL = { 0.6, -0.25 }, legR = { -0.22, 0.04 }, legL = { 0.28, -0.04 }, lean = 0.06 },
	ready = { armR = { 1.45, 0.1 }, armL = { 0.3, -0.4 }, legR = { -0.3, 0.06 }, legL = { 0.36, -0.06 }, lean = 0.1 },
	windup = { armR = { 2.9, 0.12 }, armL = { 0.7, -0.3 }, legR = { -0.3, 0.06 }, legL = { 0.4, -0.06 }, lean = -0.14 },
	slash = { armR = { 0.3, -0.45 }, armL = { -0.5, -0.3 }, legR = { -0.55, 0.05 }, legL = { 0.6, -0.05 }, lean = 0.32 },
	thrust = { armR = { 1.6, 0 }, armL = { -0.5, -0.2 }, legR = { -0.5, 0 }, legL = { 0.5, 0 }, lean = 0.26 },
	cast = { armR = { 1.5, -0.12 }, armL = { 1.5, 0.12 }, legR = { -0.15, 0 }, legL = { 0.2, 0 }, lean = 0.05 },
	raise = { armR = { 2.9, 0.25 }, armL = { 2.9, -0.25 }, legR = { 0, 0.04 }, legL = { 0, -0.04 }, lean = -0.05 },
	cheer = { armR = { 3, 0.1 }, armL = { 0.2, -0.2 }, legR = { 0, 0.05 }, legL = { 0, -0.05 }, lean = -0.04 },
	dash = { armR = { -0.9, 0.2 }, armL = { -0.9, -0.2 }, legR = { -0.6, 0 }, legL = { 0.7, 0 }, lean = 0.5 },
	leap = { armR = { 2.7, 0.2 }, armL = { 2.2, -0.3 }, legR = { 0.7, 0 }, legL = { -0.3, 0 }, lean = -0.1 },
	hurt = { armR = { -0.4, 0.35 }, armL = { -0.4, -0.35 }, legR = { 0.3, 0 }, legL = { -0.2, 0 }, lean = -0.32 },
	kneel = { armR = { 0.35, 0.1 }, armL = { 0.9, -0.1 }, legR = { -0.25, 0 }, legL = { 1.45, 0 }, lean = 0.2, drop = 1 },
	shield = { armR = { 0.9, 0.1 }, armL = { 1.45, 0.35 }, legR = { -0.3, 0.06 }, legL = { 0.35, -0.06 }, lean = 0.12 },
	point = { armR = { 1.6, 0 }, armL = { 0.1, -0.1 }, legR = { 0, 0 }, legL = { 0, 0 }, lean = 0 },
}
FightCine.POSES = POSES
local LIMBS = { ["Right Arm"] = "armR", ["Left Arm"] = "armL", ["Right Leg"] = "legR", ["Left Leg"] = "legL", Head = "head" }

local Person = {}
Person.__index = Person

local function groupParts(model: Model): ({ [any]: string }, { [string]: CFrame })
	-- which limb each part hangs from: everything joined to a limb (welds, a wrist's Motor6D),
	-- never across the torso; and where each limb's joint is
	local links: { [any]: { any } } = {}
	local pivots: { [string]: CFrame } = {}
	local function link(a: any, b: any)
		if a and b then
			links[a] = links[a] or {}
			links[b] = links[b] or {}
			table.insert(links[a], b)
			table.insert(links[b], a)
		end
	end
	local torso = model:FindFirstChild("Torso")
	for _, j in model:GetDescendants() do
		if j:IsA("WeldConstraint") then
			link(j.Part0, j.Part1)
		elseif j:IsA("JointInstance") then
			local p0, p1 = (j :: any).Part0, (j :: any).Part1
			local g = p1 and LIMBS[p1.Name]
			if p0 and p0 == torso and g then
				-- a limb's own joint: where it turns
				local ok, at = pcall(function()
					return p0.CFrame * (j :: any).C0
				end)
				if ok then
					pivots[g] = CF(at.Position)
				end
			elseif p0 and p1 and p0.Name ~= "Torso" and p1.Name ~= "Torso" and p0.Name ~= "HumanoidRootPart" and p1.Name ~= "HumanoidRootPart" then
				link(p0, p1)
			end
		end
	end
	local groupOf: { [any]: string } = {}
	for name, g in LIMBS do
		local limb = model:FindFirstChild(name)
		if limb then
			groupOf[limb] = g
			local queue = { limb }
			while #queue > 0 do
				local p: any = table.remove(queue)
				for _, q: any in (links[p] or {}) :: { any } do
					if groupOf[q] == nil and q:IsA("BasePart") and q ~= torso and q.Name ~= "HumanoidRootPart" and not LIMBS[q.Name] then
						groupOf[q] = g
						table.insert(queue, q)
					end
				end
			end
		end
	end
	return groupOf, pivots
end

function Person.new(film: any, appearance: any, opts: any?): any?
	opts = opts or {}
	if type(appearance) ~= "table" then
		return nil
	end
	local ok, rig, info = pcall(RigView.model, appearance)
	if not ok or not rig then
		return nil
	end
	local self = setmetatable({}, Person)
	self.kind = "person"
	self.name = opts.name or "Hunter"
	self.color = opts.color or C.accentHi
	self.model = rig :: Model
	rig.Name = "Cine_" .. tostring(opts.key or self.name)
	info = info or {}
	local k = tonumber(info.scale) or 1
	self.k = k
	self.height = tonumber(info.height) or 5.2 * k
	self.headY = tonumber(info.headY) or 4.5 * k
	local groupOf, pivots = groupParts(rig)
	local defaults = { armR = V3(1.5 * k, 3.5 * k, 0), armL = V3(-1.5 * k, 3.5 * k, 0), legR = V3(0.5 * k, 2 * k, 0), legL = V3(-0.5 * k, 2 * k, 0), head = V3(0, 4.5 * k, 0) }
	self.pivot, self.pivotInv = {}, {}
	for g, v in defaults do
		local p = pivots[g] or CF(v)
		self.pivot[g] = p
		self.pivotInv[g] = p:Inverse()
	end
	for _, j in rig:GetDescendants() do
		if j:IsA("JointInstance") or j:IsA("WeldConstraint") or j:IsA("Humanoid") or j:IsA("Script") or j:IsA("LocalScript") then
			pcall(j.Destroy, j)
		end
	end
	self.parts, self.bases, self.groups = {}, {}, {}
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			pcall(function()
				p.CanQuery = false
				p.CanTouch = false
			end)
			table.insert(self.parts, p)
			table.insert(self.bases, p.CFrame)
			table.insert(self.groups, groupOf[p] or "body")
		end
	end
	self.pos = opts.at or V3()
	self.yaw = opts.yaw or 0
	self.lift = 0
	self.tilt = 0 -- a fall: backward (+) on its back
	self.cur = { armR = { 0, 0 }, armL = { 0, 0 }, legR = { 0, 0 }, legL = { 0, 0 }, head = { 0, 0 }, lean = 0, drop = 0 }
	self.target = POSES.idle
	self.rate = 10
	self.phase = math.random() * 6
	self.gait = 0
	self.alive = true
	rig.Parent = film.folder
	self:place()
	return self
end

function Person:pose(name: string, rate: number?)
	self.target = POSES[name] or POSES.idle
	self.poseName = name
	self.rate = rate or 10
end
-- snap straight to a pose (a cut)
function Person:snap(name: string)
	self:pose(name, 10)
	local t = self.target
	for _, g in { "armR", "armL", "legR", "legL" } do
		self.cur[g] = { t[g][1], t[g][2] }
	end
	self.cur.lean = t.lean or 0
	self.cur.drop = t.drop or 0
end
-- move to a spot over `dur` (film seconds), facing the way it goes unless told
function Person:go(film: any, to: Vector3, dur: number, ease: string?, face: Vector3?)
	self.move = { from = self.pos, to = to, t0 = film.t, dur = math.max(0.05, dur), ease = EASE[ease or "out"] or EASE.out }
	local d = to - self.pos
	if face then
		self.yaw = yawTo(face - self.pos)
	elseif flat(d).Magnitude > 0.2 then
		self.yaw = yawTo(d)
	end
end
function Person:face(point: Vector3)
	self.yaw = yawTo(point - self.pos)
end
function Person:headPos(): Vector3
	return self.pos + V3(0, self.headY + self.lift - (self.cur.drop or 0) * self.k, 0)
end
function Person:chest(): Vector3
	return self.pos + V3(0, self.height * 0.62 + self.lift - (self.cur.drop or 0) * self.k, 0)
end
function Person:hand(): Vector3
	local i = 0
	for n, p in self.parts do
		if p.Name == "Right Arm" then
			i = n
			break
		end
	end
	local p = self.parts[i]
	if p then
		return (p.CFrame * CF(0, -p.Size.Y / 2, 0)).Position
	end
	return self:chest()
end

function Person:update(dt: number, film: any)
	if not self.alive then
		return
	end
	-- moving
	local speed = 0
	if self.move then
		local mv = self.move
		local k = clamp01((film.t - mv.t0) / mv.dur)
		local was = self.pos
		self.pos = mv.from:Lerp(mv.to, mv.ease(k))
		if dt > 0 then
			speed = (self.pos - was).Magnitude / dt
		end
		if k >= 1 then
			self.move = nil
		end
	end
	-- the limbs ease toward the pose
	local a = 1 - math.exp(-dt * self.rate)
	local tg = self.target
	for _, g in { "armR", "armL", "legR", "legL" } do
		local c, t = self.cur[g], tg[g] or { 0, 0 }
		c[1] += (t[1] - c[1]) * a
		c[2] += (t[2] - c[2]) * a
	end
	self.cur.lean += ((tg.lean or 0) - self.cur.lean) * a
	self.cur.drop += ((tg.drop or 0) - self.cur.drop) * a
	-- a walk or a run on top while it moves
	local want = clamp01(speed / 14)
	self.gait += (want - self.gait) * math.min(1, dt * 12)
	self.phase += dt * (6 + 8 * self.gait) * (if self.gait > 0.05 then 1 else 0)
	self.breath = (self.breath or 0) + dt
	self:place()
end

function Person:place()
	local c = self.cur
	local s = math.sin(self.phase)
	local swing = self.gait * 0.95
	local breathe = math.sin((self.breath or 0) * 2.2) * 0.025
	local drop = (c.drop or 0) * self.k
	local root = CF(self.pos + V3(0, self.lift - drop + math.abs(s) * 0.12 * self.gait, 0)) * ANG(0, self.yaw, 0)
	if self.tilt ~= 0 then
		root *= ANG(-self.tilt * 1.45, 0, 0)
	end
	root *= ANG(-(c.lean + self.gait * 0.12), 0, 0)
	local ang = {
		armR = { c.armR[1] - s * swing * 0.8 + breathe, c.armR[2] },
		armL = { c.armL[1] + s * swing * 0.8 + breathe, c.armL[2] },
		legR = { c.legR[1] + s * swing, c.legR[2] },
		legL = { c.legL[1] - s * swing, c.legL[2] },
		head = { (c.head and c.head[1]) or 0, 0 },
	}
	local cfs = table.create(#self.parts)
	for i, base in self.bases do
		local g = self.groups[i]
		local cf = base
		if g ~= "body" then
			local an = ang[g]
			if an and (an[1] ~= 0 or an[2] ~= 0) then
				-- (the rig faces -Z: a limb swung forward turns about +X the other way round)
				cf = self.pivot[g] * ANG(-an[1], 0, an[2]) * self.pivotInv[g] * cf
			end
		end
		cfs[i] = root * cf
	end
	local ok = pcall(function()
		workspace:BulkMoveTo(self.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	if not ok then
		for i, p in self.parts do
			p.CFrame = cfs[i]
		end
	end
end

function Person:fade(alpha: number)
	for _, p in self.parts do
		if p.Transparency < 1 then
			p:SetAttribute("CineBaseT", p:GetAttribute("CineBaseT") or p.Transparency)
			local b = p:GetAttribute("CineBaseT") or 0
			p.Transparency = b + (1 - b) * alpha
		end
	end
end

-- A MONSTER: the live city's own (Hunter/Monsters), at its Gate's size, a boss in its own look;
-- its root anchored and its limbs on their joints, animated by client/MonsterAnim.
local Monster = {}
Monster.__index = Monster

local function bounds(model: Model): (number, number, number, number)
	local lo, hi, front = math.huge, -math.huge, 0
	local wide = 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local cf, sz = p.CFrame, p.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz2 in { -1, 1 } do
						local w = cf * V3(sx * sz.X, sy * sz.Y, sz2 * sz.Z)
						lo = math.min(lo, w.Y)
						hi = math.max(hi, w.Y)
						front = math.min(front, w.Z)
						wide = math.max(wide, math.abs(w.X), math.abs(w.Z))
					end
				end
			end
		end
	end
	if lo == math.huge then
		return 0, 6, 0, 4
	end
	return lo, hi, front, wide * 2
end

local function scaleModel(model: Model, k: number)
	if math.abs(k - 1) < 0.01 then
		return
	end
	local ok, now = pcall(function()
		(model :: any):ScaleTo(k)
		return (model :: any):GetScale()
	end)
	if ok and type(now) == "number" and math.abs(now - k) < 0.01 then
		return
	end
	-- (no ScaleTo, the offline renders': everything scaled about the pivot by hand)
	local pivot = model:GetPivot()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = pivot:ToObjectSpace(d.CFrame)
			d.Size *= k
			d.CFrame = pivot * (rel - rel.Position + rel.Position * k)
		elseif d:IsA("JointInstance") then
			local j = d :: any
			j.C0 = j.C0 - j.C0.Position + j.C0.Position * k
			j.C1 = j.C1 - j.C1.Position + j.C1.Position * k
		elseif d:IsA("Attachment") then
			d.CFrame = d.CFrame - d.CFrame.Position + d.CFrame.Position * k
		elseif d:IsA("SpecialMesh") then
			d.Scale *= k
		elseif d:IsA("Humanoid") then
			d.HipHeight *= k
		end
	end
end

function Monster.new(film: any, kind: string, opts: any?): any?
	opts = opts or {}
	local Monsters = hunterMod("Monsters")
	if not Monsters or type(kind) ~= "string" then
		return nil
	end
	local ok, model = pcall(Monsters.build, kind)
	if not ok or not model then
		return nil
	end
	local self = setmetatable({}, Monster)
	self.kind = "monster"
	self.model = model
	self.name = opts.name or kind
	model.Name = "Cine_" .. tostring(opts.key or kind)
	model:PivotTo(CF())
	if opts.scale and opts.scale ~= 1 then
		scaleModel(model, opts.scale)
	end
	if opts.bossId then
		local BL = hunterMod("BossLooks")
		if BL then
			pcall(BL.apply, model, opts.bossId, { rank = opts.rank })
		end
	end
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		pcall(model.Destroy, model)
		return nil
	end
	self.root = root
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = p == root
			p.CanCollide = false
			pcall(function()
				p.CanQuery = false
				p.CanTouch = false
			end)
		elseif p:IsA("Script") or p:IsA("LocalScript") then
			pcall(p.Destroy, p)
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function()
			hum.PlatformStand = true
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end)
	end
	local lo, hi, front, wide = bounds(model)
	self.lift0 = -lo -- the pivot's height over its feet
	self.height = math.max(2, hi - lo)
	self.front = front
	self.width = wide
	-- its head (the joint named Head): where a close shot looks, and its body's height (a banner
	-- or a raised weapon over it doesn't count)
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and (d.Name == "Head" or d.Name == "HeadJoint") and d.Part1 then
			self.headPart = d.Part1
			break
		end
	end
	local bodyH = self.height
	if self.headPart then
		local hp = self.headPart :: BasePart
		bodyH = math.clamp(hp.Position.Y + hp.Size.Y / 2 - lo, 2, self.height)
		self.headY = hp.Position.Y - lo
	end
	self.bodyH = bodyH
	-- how big it reads on screen (a spider is wide, not tall)
	self.size = math.max(bodyH, math.min(self.width, bodyH * 3) * 0.55)
	self.pos = opts.at or V3()
	self.yaw = opts.yaw or 0
	self.lift = opts.hover or 0
	self.hover = opts.hover or 0
	self.lean = 0
	self.leanTo = 0
	self.tilt = 0
	self.sink = 0
	self.alive = true
	local A = clientMod("MonsterAnim")
	if A and A.rig then
		local okR, r = pcall(A.rig, model)
		self.rig = if okR then r else nil
	end
	model.Parent = film.folder
	self:place(0, film)
	return self
end

function Monster:go(film: any, to: Vector3, dur: number, ease: string?)
	self.move = { from = self.pos, to = to, t0 = film.t, dur = math.max(0.05, dur), ease = EASE[ease or "out"] or EASE.out }
end
function Monster:face(point: Vector3)
	self.yaw = yawTo(point - self.pos)
end
function Monster:headPos(): Vector3
	local hp = self.headPart
	if hp and hp.Parent then
		return hp.Position
	end
	return self.pos + V3(0, self.lift + self.bodyH * 0.88 - self.sink, 0) + ANG(0, self.yaw, 0).LookVector * math.min(2, self.bodyH * 0.08)
end
function Monster:chest(): Vector3
	return self.pos + V3(0, self.lift + self.bodyH * 0.6 - self.sink, 0)
end
function Monster:hand(): Vector3
	return self:chest()
end
function Monster:pose(name: string)
	-- what MonsterAnim reads (the live city's server sets the same attributes)
	local m = self.model
	if name == "roar" or name == "cast" then
		m:SetAttribute("Casting", "roar")
		self.leanTo = -0.05
	elseif name == "attack" then
		m:SetAttribute("Casting", nil)
		m:SetAttribute("Attacking", (m:GetAttribute("Attacking") or 0) + 1)
		self.leanTo = 0.12
	elseif name == "charge" then
		m:SetAttribute("Charging", "slam")
		self.leanTo = 0.2
	elseif name == "hurt" then
		self.leanTo = -0.2
	else
		m:SetAttribute("Casting", nil)
		m:SetAttribute("Charging", nil)
		self.leanTo = 0
	end
end
function Monster:voice(event: string)
	local A = clientMod("MonsterAnim")
	if A and A.voice then
		pcall(A.voice, self.model, event, { volume = 1.2 })
	end
end
function Monster:update(dt: number, film: any)
	if not self.alive then
		return
	end
	if self.move then
		local mv = self.move
		local k = clamp01((film.t - mv.t0) / mv.dur)
		self.pos = mv.from:Lerp(mv.to, mv.ease(k))
		if k >= 1 then
			self.move = nil
		end
	end
	self.lean += (self.leanTo - self.lean) * math.min(1, dt * 6)
	self:place(dt, film)
end
function Monster:place(dt: number, film: any)
	local pivot = CF(self.pos + V3(0, self.lift0 + self.lift - self.sink, 0)) * ANG(0, self.yaw, 0) * ANG(-self.lean - self.tilt * 1.3, 0, 0)
	local A = clientMod("MonsterAnim")
	if self.rig and A and A.animate and dt > 0 then
		self.clock = (self.clock or 0) + dt
		pcall(A.animate, self.rig, dt, self.clock)
	end
	pcall(function()
		self.model:PivotTo(pivot)
	end)
	if FightCine.offline and self.rig and A and A.applyOffline then
		pcall(A.applyOffline, self.model, self.rig)
	end
end
function Monster:fade(alpha: number)
	for _, p in self.model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			p:SetAttribute("CineBaseT", p:GetAttribute("CineBaseT") or p.Transparency)
			local b = p:GetAttribute("CineBaseT") or 0
			p.Transparency = b + (1 - b) * alpha
		end
	end
end
-- a blow lands: a white flash over it for a blink
function Monster:flash()
	pcall(function()
		local h = Instance.new("Highlight")
		h.FillColor = WHITE
		h.OutlineColor = WHITE
		h.FillTransparency = 0.3
		h.OutlineTransparency = 0.4
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = self.model
		task.delay(0.12, function()
			pcall(h.Destroy, h)
		end)
	end)
end
Person.flash = Monster.flash

-- the kind of monster a foe is (BossScenes knows every boss and every foe family)
local function kindFor(boss: any?, enemy: any?, name: string?): (string?, number, number, number)
	local B = bossScenes()
	local Monsters = hunterMod("Monsters")
	if B and boss and boss.id then
		local ok, scene = pcall(B.forBoss, boss.id, boss)
		if ok and type(scene) == "table" and scene.kind and (not Monsters or Monsters.DEFS == nil or Monsters.DEFS[scene.kind]) then
			return scene.kind, tonumber(scene.scale) or 1, tonumber(scene.hover) or 0, tonumber(scene.rank) or 3
		end
	end
	if B and type(enemy) == "table" and Monsters then
		local ok, kind = pcall(B.kindFor, enemy, name, Monsters, hunterMod("Bestiary"))
		if ok and type(kind) == "string" then
			return kind, 1, 0, 3
		end
	end
	return nil, 1, 0, 3
end

-- ════════════════════════════════════════════════════════════════════════════
-- THE EFFECTS (parts of the film's own, moved by its clock: slow motion slows them too)
-- ════════════════════════════════════════════════════════════════════════════
-- Drawn with the game's own pieces (client/FxPieces, client/FxBody: the ones the moves use, Beams and
-- Roblox's own particles). A film used to cut its slashes, bolts and streaks out of lit boxes. Those are
-- only what is left if the pieces can't be had at all.
local Fx = {}
FightCine.Fx = Fx
local function pieces(film: any, at: Vector3, color: Color3, dir: Vector3?, f: (any, any, any) -> ()): boolean
	local X, B = clientMod("FxPieces"), clientMod("FxBody")
	if not X or not X.look or film.plainFx then
		return false
	end
	local ok, err = pcall(function()
		-- (one hot heart, one colour, and no more of it than a phone can take: look asks the device)
		f(X, B, X.look({ at = at, dir = dir, hue = color, me = true, tier = 4 }))
	end)
	if not ok then
		local W = clientMod("FxWatch")
		if W then
			W.fail("a film's effect", err)
		end
	end
	return ok
end

-- a ring across the floor, growing and fading
function Fx.ring(film: any, pos: Vector3, color: Color3, r0: number, r1: number, dur: number, thick: number?)
	if pieces(film, pos, color, nil, function(X, _B, P)
		X.ring(P, pos, r1 * 0.9)
	end) then
		return
	end
	local width = math.max(0.18, (thick or 0.12) * 2.2)
	local n = math.clamp(math.floor(r1 * 2.2), 14, 40)
	local segs = ringSegs(film.folder, n, color, 0.2, "FxRing")
	local at = pos + V3(0, 0.1, 0)
	film:anim(segs, dur, function(k: number)
		local e = EASE.out(k)
		placeRing(segs, at, lerp(r0, r1, e), width * (1 - k * 0.5))
		for _, p in segs do
			p.Transparency = 0.2 + 0.8 * k
		end
	end)
end
-- a dome of force, expanding (the shock of a blow, a roar)
function Fx.shock(film: any, pos: Vector3, color: Color3, r0: number, r1: number, dur: number)
	local p = mk(film.folder, { name = "FxShock", shape = Enum.PartType.Ball, size = V3(r0, r0, r0) * 2, cf = CF(pos), color = color, material = M.ForceField, transparency = 0.6 })
	film:anim({ p }, dur, function(k: number)
		local r = lerp(r0, r1, EASE.out(k))
		p.Size = V3(r, r, r) * 2
		p.Transparency = 0.6 + 0.4 * k
	end)
end
-- a crescent of light across a blow, facing the way cf looks (point it at the camera): the arc
-- goes round cf's look axis, its middle at cf's up, sweeping across in `dur`
function Fx.slash(film: any, cf: CFrame, color: Color3, radius: number, span: number?, dur: number?)
	-- (the sweep's arc runs in the plane of its own right and look, its middle ahead)
	if pieces(film, cf.Position, color, cf.UpVector, function(X, B, P)
		local arc = CFrame.fromMatrix(cf.Position, cf.RightVector, -cf.LookVector, -cf.UpVector)
		B.sweep(P, arc, radius, dur or 0.45, 1.3)
		X.sparks(P, cf.Position + cf.UpVector * radius * 0.6, radius, { dir = cf.RightVector, spread = 40, n = 14 * P.q })
	end) then
		return
	end
	local n = 11
	local sp = math.rad(span or 150)
	local parts = {}
	for i = 1, n do
		local a = -sp / 2 + sp * (i - 0.5) / n
		local w = 0.35 + 0.75 * math.sin(math.pi * (i - 0.5) / n)
		local seg = radius * sp / n * 1.12
		local at = cf * ANG(0, 0, a) * CF(0, radius, 0)
		local outer = mk(film.folder, { name = "FxSlash", size = V3(seg, w * 0.55, 0.12), cf = at, color = color, material = M.Neon, transparency = 1 })
		local core = mk(film.folder, { name = "FxSlashCore", size = V3(seg, w * 0.2, 0.14), cf = at * CF(0, w * 0.08, 0.02), color = WHITE, material = M.Neon, transparency = 1 })
		table.insert(parts, { outer, core, i / n })
	end
	local all = {}
	for _, sg in parts do
		table.insert(all, sg[1])
		table.insert(all, sg[2])
	end
	film:anim(all, dur or 0.45, function(k: number)
		for _, sg in parts do
			local on = clamp01((k * 4) - sg[3] * 1.2 + 0.2)
			local fade = clamp01((k - 0.35) / 0.65)
			sg[1].Transparency = 1 - on * (1 - fade) * 0.8
			sg[2].Transparency = 1 - on * (1 - fade) * 0.9
		end
	end)
end
-- streaks shooting out of a point (speed lines in the world)
function Fx.streaks(film: any, pos: Vector3, color: Color3, n: number, len: number, dur: number, flatOnly: boolean?)
	if pieces(film, pos, color, nil, function(X, _B, P)
		X.core(P, pos, math.clamp(len * 2, 3, 9), { ground = false })
		X.sparks(P, pos, len * 2.4, { n = n * 1.5 * P.q, spread = if flatOnly then 70 else 180 })
	end) then
		return
	end
	local parts, dirs = {}, {}
	local rnd = Random.new(math.floor(pos.X * 13 + pos.Z * 7 + n))
	for i = 1, n do
		local d = V3(rnd:NextNumber(-1, 1), if flatOnly then rnd:NextNumber(-0.15, 0.25) else rnd:NextNumber(-0.4, 1), rnd:NextNumber(-1, 1))
		if d.Magnitude < 0.1 then
			d = V3(1, 0, 0)
		end
		d = d.Unit
		local p = mk(film.folder, { name = "FxStreak", size = V3(0.08, 0.08, len), cf = CFrame.lookAt(pos, pos + d), color = if i % 3 == 0 then WHITE else color, material = M.Neon, transparency = 0.2 })
		table.insert(parts, p)
		dirs[i] = d
	end
	film:anim(parts, dur, function(k: number)
		local e = EASE.out(k)
		for i, p in parts do
			local d = dirs[i]
			local head = pos + d * (len * 0.4 + len * 2.4 * e)
			local l = len * (1 - k * 0.8)
			p.Size = V3(0.08 * (1 - k * 0.6), 0.08 * (1 - k * 0.6), math.max(0.1, l))
			p.CFrame = CFrame.lookAt(head - d * l / 2, head)
			p.Transparency = 0.2 + 0.8 * k
		end
	end)
end
-- stones thrown up and falling back
function Fx.debris(film: any, pos: Vector3, color: Color3, n: number, spread: number, size: number?)
	local parts, vel, spin = {}, {}, {}
	local rnd = Random.new(math.floor(pos.X * 7 + pos.Z * 3 + n * 11))
	for i = 1, n do
		local s = (size or 0.8) * rnd:NextNumber(0.5, 1.4)
		local p = mk(film.folder, { name = "FxRock", size = V3(s, s * 0.8, s), cf = CF(pos + V3(rnd:NextNumber(-1, 1), 0.4, rnd:NextNumber(-1, 1))), color = color:Lerp(BLACK, rnd:NextNumber(0, 0.35)), material = M.Slate })
		local Shipped = clientMod("FxShipped")
		if Shipped then
			Shipped.cut(p) -- (broken off something: a splinter, never a cube)
		end
		table.insert(parts, p)
		vel[i] = V3(rnd:NextNumber(-1, 1) * spread, rnd:NextNumber(10, 22), rnd:NextNumber(-1, 1) * spread)
		spin[i] = V3(rnd:NextNumber(-6, 6), rnd:NextNumber(-6, 6), rnd:NextNumber(-6, 6))
	end
	film:anim(parts, 1.4, function(k: number, dt: number)
		for i, p in parts do
			vel[i] += V3(0, -55 * dt, 0)
			local at = p.Position + vel[i] * dt
			if at.Y < 0.3 then
				at = V3(at.X, 0.3, at.Z)
				vel[i] = V3(vel[i].X * 0.5, -vel[i].Y * 0.3, vel[i].Z * 0.5)
			end
			p.CFrame = CF(at) * p.CFrame.Rotation * ANG(spin[i].X * dt, spin[i].Y * dt, spin[i].Z * dt)
			p.Transparency = clamp01((k - 0.7) / 0.3)
		end
	end)
end
-- dust rolling out along the floor
function Fx.dust(film: any, pos: Vector3, n: number, size: number?, color: Color3?)
	cfx("dust", pos, size or 2, n, color)
	if clientMod("CombatFx") and not film.plainFx then
		return
	end
	local parts, dirs = {}, {}
	for i = 1, n do
		local a = (i / n) * math.pi * 2
		local s = (size or 2) * 0.6 * (0.8 + 0.4 * ((i * 37) % 10) / 10)
		local p = mk(film.folder, { name = "FxDust", shape = Enum.PartType.Ball, size = V3(s, s * 0.6, s), cf = CF(pos + V3(0, s * 0.3, 0)), color = color or Color3.fromRGB(150, 142, 132), material = M.SmoothPlastic, transparency = 0.72 })
		table.insert(parts, p)
		dirs[i] = V3(math.sin(a), 0.15, math.cos(a))
	end
	local base = {}
	for i, p in parts do
		base[i] = p.Size
	end
	film:anim(parts, 1.1, function(k: number)
		local e = EASE.out(k)
		for i, p in parts do
			p.Size = base[i] * (1 + e * 1.4)
			p.CFrame = CF(pos + dirs[i] * (0.8 + e * (size or 2) * 2.4) + V3(0, base[i].Y * 0.3 + e * 0.6, 0))
			p.Transparency = 0.72 + 0.28 * k
		end
	end)
end
-- motes of light rising (a monster coming apart, mana let go)
function Fx.motes(film: any, pos: Vector3, color: Color3, n: number, spread: number, height: number, dur: number)
	if pieces(film, pos, color, nil, function(X, B, P)
		X.embers(P, pos, math.max(2, spread), dur)
		for k = 0, 2 do
			X.later(dur * 0.22 * k, function()
				X.petals(P, pos + V3(0, height * 0.15 * k, 0), spread, n * 0.5 * P.q, { rise = height / dur, life = dur * 0.6 })
			end)
		end
		B.haze(P, pos + V3(0, height * 0.35, 0), math.min(9, spread * 2.4), dur * 0.8, { a = 0.45 })
	end) then
		return
	end
	local parts, from, sp = {}, {}, {}
	local rnd = Random.new(math.floor(pos.X * 5 + pos.Z * 9 + n))
	for i = 1, n do
		local p = mk(film.folder, { name = "FxMote", shape = Enum.PartType.Ball, size = V3(1, 1, 1) * rnd:NextNumber(0.18, 0.45), cf = CF(pos), color = color:Lerp(WHITE, rnd:NextNumber(0, 0.5)), material = M.Neon, transparency = 0.15 })
		table.insert(parts, p)
		from[i] = pos + V3(rnd:NextNumber(-spread, spread), rnd:NextNumber(0, height * 0.4), rnd:NextNumber(-spread, spread))
		sp[i] = rnd:NextNumber(0.6, 1.2)
	end
	film:anim(parts, dur, function(k: number)
		for i, p in parts do
			local kk = clamp01(k * sp[i])
			p.CFrame = CF(from[i] + V3(math.sin(kk * 6 + i) * 0.4, height * EASE.out(kk), math.cos(kk * 5 + i) * 0.4))
			p.Transparency = 0.15 + 0.85 * clamp01((k - 0.5) / 0.5)
		end
	end)
end
-- a pillar of light (a buff, a clear)
function Fx.pillar(film: any, pos: Vector3, color: Color3, height: number, width: number, dur: number)
	if pieces(film, pos, color, nil, function(X, B, P)
		B.beacon(P, pos, width * 0.7, dur, math.clamp(height / 18, 0.8, 1.9))
		X.ring(P, pos, width * 1.4)
		X.petals(P, pos + V3(0, 1, 0), width * 0.6, 16 * P.q, { rise = 9, life = dur * 0.8 })
		Fx.flare(film, pos + V3(0, 3, 0), color, 2.6, 24, dur)
	end) then
		return
	end
	local core = mk(film.folder, { name = "FxPillarCore", shape = Enum.PartType.Cylinder, size = V3(height, width * 0.3, width * 0.3), cf = CF(pos + V3(0, height / 2, 0)) * ANG(0, 0, math.rad(90)), color = color:Lerp(WHITE, 0.4), material = M.Neon, transparency = 0.35 })
	local shell = mk(film.folder, { name = "FxPillar", shape = Enum.PartType.Cylinder, size = V3(height, width, width), cf = core.CFrame, color = color, material = M.ForceField, transparency = 0.55 })
	local l = light(core, color, 22, 0)
	film:anim({ core, shell }, dur, function(k: number)
		local up = clamp01(k / 0.2)
		local down = clamp01((k - 0.6) / 0.4)
		local w = width * (0.4 + 0.6 * EASE.out(up)) * (1 - down * 0.8)
		core.Size = V3(height, w * 0.3, w * 0.3)
		shell.Size = V3(height, w, w)
		core.Transparency = 0.35 + 0.65 * down
		shell.Transparency = 0.55 + 0.45 * down
		l.Brightness = 2.2 * up * (1 - down)
	end)
end
-- a light that flares and dies
function Fx.flare(film: any, pos: Vector3, color: Color3, bright: number, range: number, dur: number)
	local host = mk(film.folder, { name = "FxLight", size = V3(0.2, 0.2, 0.2), cf = CF(pos), transparency = 1 })
	local l = light(host, color, range, bright)
	film:anim({ host }, dur, function(k: number)
		l.Brightness = bright * (1 - k) ^ 2
	end)
end
-- mana gathering into a point (a wind-up): bits drawn in, a growing glow
function Fx.gather(film: any, posOf: () -> Vector3, color: Color3, dur: number)
	if pieces(film, posOf(), color, nil, function(X, _B, P)
		X.gather(P, posOf, dur, { R = 4.5, dim = 0 })
	end) then
		return
	end
	local parts, offs = {}, {}
	local rnd = Random.new(7)
	for i = 1, 14 do
		local d = V3(rnd:NextNumber(-1, 1), rnd:NextNumber(-0.6, 1), rnd:NextNumber(-1, 1))
		d = if d.Magnitude > 0.1 then d.Unit else V3(0, 1, 0)
		offs[i] = d * rnd:NextNumber(3, 5)
		table.insert(parts, mk(film.folder, { name = "FxGather", size = V3(0.12, 0.12, 0.9), cf = CF(posOf() + offs[i]), color = if i % 2 == 0 then WHITE else color, material = M.Neon, transparency = 0.3 }))
	end
	local orb = mk(film.folder, { name = "FxOrb", shape = Enum.PartType.Ball, size = V3(0.3, 0.3, 0.3), cf = CF(posOf()), color = color, material = M.ForceField, transparency = 0.2 })
	table.insert(parts, orb)
	film:anim(parts, dur, function(k: number)
		local at = posOf()
		for i = 1, 14 do
			local p = parts[i]
			local kk = clamp01(k * 1.3 - (i % 4) * 0.08)
			local from = at + offs[i] * (1 - EASE.inn(kk))
			p.CFrame = CFrame.lookAt(from, at)
			p.Transparency = 0.3 + 0.7 * kk
		end
		local s = 0.3 + 1.6 * EASE.out(k)
		orb.Size = V3(s, s, s)
		orb.CFrame = CF(at)
		orb.Transparency = 0.2 + 0.4 * k
	end)
end
-- a ghost of someone where they were (an afterimage): their visible parts, in a colour
function Fx.ghost(film: any, actor: any, color: Color3, dur: number)
	local F = clientMod("CombatFx")
	if F and F.afterimage and not film.plainFx and actor.model:FindFirstChild("Head") then
		-- (a limb of light where each limb was; copies of the limbs were a man of boxes)
		if pcall(F.afterimage, actor.model, color, dur, actor.pos) then
			return
		end
	end
	local parts = {}
	local n = 0
	for _, p in actor.model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.6 and n < 90 then
			n += 1
			local g = mk(film.folder, { name = "FxGhost", size = p.Size, cf = p.CFrame, color = color, material = M.ForceField, transparency = 0.55 })
			if p:IsA("Part") then
				pcall(function()
					(g :: Part).Shape = (p :: Part).Shape
				end)
				-- (a round head is a mesh in a box: without it the ghost had a cube on its shoulders)
				local round = p:FindFirstChildOfClass("SpecialMesh")
				if round then
					round:Clone().Parent = g
				end
			end
			table.insert(parts, g)
		end
	end
	film:anim(parts, dur, function(k: number)
		for _, g in parts do
			g.Transparency = 0.55 + 0.45 * k
		end
	end)
end
-- a bolt of mana from one point to another (a jagged line)
function Fx.bolt(film: any, a: Vector3, b: Vector3, color: Color3, dur: number?)
	if pieces(film, b, color, b - a, function(X, _B, P)
		X.bolt(P, a, b, { w = 0.6, life = dur or 0.35 })
		X.bolt(P, a, b, { w = 0.3, life = (dur or 0.35) * 0.8, t0 = 0.05 })
		X.core(P, b, 4, { ground = false })
	end) then
		return
	end
	local parts = {}
	local n = 7
	local rnd = Random.new(math.floor(a.X * 3 + b.Z * 5))
	local prev = a
	for i = 1, n do
		local k = i / n
		local nextP = a:Lerp(b, k) + (if i < n then V3(rnd:NextNumber(-1, 1), rnd:NextNumber(-1, 1), rnd:NextNumber(-1, 1)) * 0.9 else V3())
		local mid = (prev + nextP) / 2
		table.insert(parts, mk(film.folder, { name = "FxBolt", size = V3(0.22, 0.22, (nextP - prev).Magnitude + 0.1), cf = CFrame.lookAt(mid, nextP), color = color:Lerp(WHITE, 0.3), material = M.Neon, transparency = 0.1 }))
		prev = nextP
	end
	film:anim(parts, dur or 0.35, function(k: number)
		for _, p in parts do
			p.Transparency = 0.1 + 0.9 * k
		end
	end)
end
-- something flying from a to b (an arrow, a fireball, a thrown shield), then what it does there
function Fx.shot(film: any, a: Vector3, b: Vector3, color: Color3, dur: number, size: number?, onHit: (() -> ())?)
	local s = size or 0.5
	if pieces(film, a, color, b - a, function(X, _B, P)
		X.missile(P, a, b, dur, if s < 0.4 then "arrow" else "shard", { size = math.clamp(s * 2, 0.7, 1.6), arc = V3(0, 1.2, 0) })
	end) then
		film:anim({}, dur, function(k: number)
			if k >= 1 and onHit then
				local f = onHit
				onHit = nil
				pcall(function()
					pieces(film, b, color, b - a, function(X, _B, P)
						X.core(P, b, 5, { ground = false })
					end)
					f()
				end)
			end
		end)
		return
	end
	local head = mk(film.folder, { name = "FxShot", shape = Enum.PartType.Ball, size = V3(s, s, s), cf = CF(a), color = color:Lerp(WHITE, 0.4), material = M.Neon, transparency = 0.1 })
	local tail = mk(film.folder, { name = "FxShotTail", size = V3(s * 0.5, s * 0.5, 0.1), cf = CF(a), color = color, material = M.Neon, transparency = 0.35 })
	local hit = false
	film:anim({ head, tail }, dur + 0.05, function(k: number)
		local kk = clamp01(k * (dur + 0.05) / dur)
		local at = a:Lerp(b, kk) + V3(0, math.sin(kk * math.pi) * 1.2, 0)
		head.CFrame = CF(at)
		local back = a:Lerp(b, math.max(0, kk - 0.25))
		tail.Size = V3(s * 0.5, s * 0.5, math.max(0.1, (at - back).Magnitude))
		tail.CFrame = CFrame.lookAt((at + back) / 2, at)
		if kk >= 1 and not hit then
			hit = true
			head.Transparency, tail.Transparency = 1, 1
			if onHit then
				pcall(onHit)
			end
		end
	end)
end
-- mana crystals floating up out of a fallen boss (its loot, as light)
function Fx.crystals(film: any, pos: Vector3, color: Color3, n: number, dur: number)
	local parts, d = {}, {}
	for i = 1, n do
		local a = i / n * math.pi * 2
		local s = 0.5 + (i % 3) * 0.2
		local p = mk(film.folder, { name = "FxCrystal", size = V3(s, s * 1.8, s), cf = CF(pos), color = color:Lerp(WHITE, 0.2), material = M.SmoothPlastic, transparency = 0 })
		local Shipped = clientMod("FxShipped")
		if Shipped then
			Shipped.cut(p) -- (a crystal comes to a point)
		end
		table.insert(parts, p)
		d[i] = { a = a, r = 2 + (i % 4) * 0.9, h = 3 + (i % 5) * 1.1 }
	end
	film:anim(parts, dur, function(k: number)
		local e = EASE.out(k)
		for i, p in parts do
			local q = d[i]
			local a = q.a + k * 2.2
			p.CFrame = CF(pos + V3(math.sin(a) * q.r * e, q.h * e + math.sin(k * 8 + i) * 0.2, math.cos(a) * q.r * e)) * ANG(0, k * 6 + i, math.rad(45))
			p.Transparency = clamp01((k - 0.75) / 0.25)
		end
	end)
end

-- ════════════════════════════════════════════════════════════════════════════
-- THE SCREEN: letterbox, cards, the skip button
-- ════════════════════════════════════════════════════════════════════════════
local Z = 90

local function keysOn(): boolean
	local ok, k = pcall(function()
		return UserInputService.KeyboardEnabled
	end)
	return ok and k == true
end

local function buildScreen(film: any, layer: Instance)
	local narrow = false
	pcall(function()
		local abs = (layer :: any).AbsoluteSize
		narrow = abs.X > 0 and abs.X < 700
	end)
	film.narrow = narrow
	local root = new("Frame", { Name = "FightCine", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z, Active = true, Parent = layer })
	film.ui = root
	local barH = if narrow then 0.075 else 0.1
	film.barTop = new("Frame", { Name = "BarTop", BackgroundColor3 = BLACK, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), ZIndex = Z + 1, Parent = root })
	film.barBottom = new("Frame", { Name = "BarBottom", BackgroundColor3 = BLACK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0), ZIndex = Z + 1, Parent = root })
	Kit.tween(film.barTop, 0.35, { Size = UDim2.fromScale(1, barH) })
	Kit.tween(film.barBottom, 0.35, { Size = UDim2.fromScale(1, barH) })
	-- a soft vignette, a flash
	new("Frame", { Name = "Vignette", BackgroundColor3 = BLACK, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z, Parent = root }, {
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.2, 1), NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(1, 0.45) }) }),
	})
	film.flashFrame = new("Frame", { Name = "Flash", BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z + 8, Parent = root })
	-- the small line at the top (where you are)
	film.whereLabel = Kit.caps({ Name = "Where", Text = "", FontFace = F.displayMed, TextSize = if narrow then 12 else 14, TextColor3 = C.sub, TextTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, if narrow then 16 else 28, 1 - barH / 2, 0), Size = UDim2.new(0.6, 0, 0, 18), ZIndex = Z + 3, Parent = root })
	-- SKIP: plain to see, low on the right, with its key on a PC
	local keys = keysOn()
	local skip = new("TextButton", {
		Name = "CineSkip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, if narrow then -12 else -24, 1, if narrow then -10 else -16),
		Size = UDim2.fromOffset(if keys then 168 else 128, if narrow then 44 else 48),
		BackgroundColor3 = Theme.tint.text,
		BackgroundTransparency = 0.08,
		AutoButtonColor = true,
		Text = if keys then "SKIP (Space)" else "SKIP >>",
		TextColor3 = Theme.tint.panelLo,
		FontFace = F.display,
		TextSize = if narrow then 17 else 22,
		ZIndex = Z + 9,
		Parent = root,
	}, {
		Kit.corner(12),
		new("UIStroke", { Color = Color3.fromRGB(120, 170, 255), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	})
	skip:SetAttribute("UiSound", "close")
	film.skipButton = skip
	skip.Activated:Connect(function()
		film:skip()
	end)
end

-- the Gate card, low on the left: its badge, a small line, the name slamming in, a rule, a line under
local function nameCard(film: any, spec: any)
	if film.card then
		pcall(film.card.Destroy, film.card)
	end
	local narrow = film.narrow
	local color = spec.color or C.accentHi
	local holder = new("Frame", { Name = "NameCard", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, if narrow then 16 else 40, if narrow then 0.86 else 0.83, 0), Size = UDim2.new(if narrow then 0.9 else 0.56, 0, 0, if narrow then 92 else 112), ZIndex = Z + 4, Parent = film.ui })
	film.card = holder
	local x = 0
	local HunterUi = uiMod("HunterUi")
	if spec.rank and HunterUi then
		local size = if narrow then 54 else 68
		local ok, badge = pcall(HunterUi.gateBadge, spec.rank, if spec.red then "red" else nil, size)
		if ok and badge then
			badge.AnchorPoint = Vector2.new(0, 0.5)
			badge.Position = UDim2.new(0, 0, 0.5, 0)
			badge.Parent = holder
			x = size + 14
		end
	end
	local kicker = Kit.caps({ Name = "Kicker", Text = spec.kicker or "", FontFace = F.display, TextSize = if narrow then 12 else 14, TextColor3 = color, Position = UDim2.fromOffset(x, if narrow then 8 else 10), Size = UDim2.new(1, -x, 0, 16), ZIndex = Z + 5, Parent = holder })
	local title = new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Text = string.upper(spec.title or ""), FontFace = F.display, TextSize = if narrow then 28 else 34, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, Position = UDim2.fromOffset(x, if narrow then 24 else 26), Size = UDim2.new(1, -x, 0, if narrow then 36 else 46), ZIndex = Z + 5, Parent = holder })
	new("UIStroke", { Color = BLACK, Thickness = 2, Transparency = 0.35, Parent = title })
	local scale = new("UIScale", { Scale = 1.5, Parent = title })
	local rule = new("Frame", { Name = "Rule", BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset(x, if narrow then 62 else 74), Size = UDim2.new(0, 0, 0, 2), ZIndex = Z + 5, Parent = holder })
	local sub = new("TextLabel", { Name = "Sub", BackgroundTransparency = 1, Text = spec.sub or "", FontFace = F.uiMedium, TextSize = if narrow then 13 else 17, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, Position = UDim2.fromOffset(x, if narrow then 68 else 82), Size = UDim2.new(1, -x, 0, 20), ZIndex = Z + 5, Parent = holder })
	kicker.TextTransparency = 1
	Kit.tween(kicker, 0.2, { TextTransparency = 0 })
	Kit.tween(title, 0.16, { TextTransparency = 0 })
	Kit.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	Kit.tween(rule, 0.4, { Size = UDim2.new(if narrow then 0.8 else 0.7, -x, 0, 2) }, Enum.EasingStyle.Quart)
	task.delay(0.2, function()
		if sub.Parent then
			Kit.tween(sub, 0.3, { TextTransparency = 0.05 })
		end
	end)
	-- phases as small pips after the line
	if (tonumber(spec.phases) or 0) > 1 then
		local pips = new("Frame", { Name = "Phases", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, if narrow then 46 else 50), Size = UDim2.fromOffset(200, 8), ZIndex = Z + 5, Parent = holder }, { Kit.list(4, Enum.FillDirection.Horizontal) })
		pips.Visible = false
		for i = 1, math.min(8, spec.phases) do
			new("Frame", { Name = "Pip", BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromOffset(14, 4), LayoutOrder = i, ZIndex = Z + 5, Parent = pips })
		end
	end
	sfx("bossStart", { volume = 0.5, pitch = 1.1 })
	return holder
end

-- the card goes (a shot it doesn't belong in)
fadeCard = function(film: any)
	local card = film.card
	if not card then
		return
	end
	film.card = nil
	for _, d in card:GetDescendants() do
		if d:IsA("TextLabel") then
			Kit.tween(d, 0.25, { TextTransparency = 1 })
		elseif d:IsA("Frame") and d.BackgroundTransparency < 1 then
			Kit.tween(d, 0.25, { BackgroundTransparency = 1 })
		elseif d:IsA("UIStroke") then
			Kit.tween(d, 0.25, { Transparency = 1 })
		end
	end
	task.delay(0.3, function()
		pcall(card.Destroy, card)
	end)
end

-- two names across the screen (a fight starting): you on the left, the foe on the right
local function plates(film: any, you: string, youColor: Color3, foe: string, foeColor: Color3, sub: string?)
	local narrow = film.narrow
	local function plate(side: number, name: string, color: Color3, line: string?)
		local f = new("Frame", { Name = if side < 0 then "PlateYou" else "PlateFoe", BackgroundColor3 = Theme.tint.shade, BackgroundTransparency = 0.2, BorderSizePixel = 0, AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 0), Position = UDim2.new(if side < 0 then -0.5 else 1.5, 0, 0.16, 0), Size = UDim2.new(if narrow then 0.44 else 0.3, 0, 0, if narrow then 50 else 58), ZIndex = Z + 4, Parent = film.ui }, {
			new("UIStroke", { Color = color, Thickness = 1.5, Transparency = 0.3 }),
		})
		new("Frame", { Name = "Edge", BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 0), Position = UDim2.fromScale(if side < 0 then 0 else 1, 0), Size = UDim2.new(0, 5, 1, 0), ZIndex = Z + 5, Parent = f })
		new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Text = string.upper(name), FontFace = F.display, TextSize = if narrow then 22 else 28, TextColor3 = WHITE, TextXAlignment = if side < 0 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right, Position = UDim2.fromOffset(16, 4), Size = UDim2.new(1, -32, 0, if narrow then 26 else 30), ZIndex = Z + 5, Parent = f })
		if line and line ~= "" then
			Kit.caps({ Name = "Line", Text = line, FontFace = F.displayMed, TextSize = if narrow then 12 else 12, TextColor3 = color, TextXAlignment = if side < 0 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right, Position = UDim2.fromOffset(16, if narrow then 30 else 36), Size = UDim2.new(1, -32, 0, 14), ZIndex = Z + 5, Parent = f })
		end
		Kit.tween(f, 0.32, { Position = UDim2.new(if side < 0 then 0 else 1, if side < 0 then (if narrow then 12 else 28) else (if narrow then -12 else -28), 0.16, 0) }, Enum.EasingStyle.Quart)
		return f
	end
	plate(-1, you, youColor, "You")
	plate(1, foe, foeColor, sub)
	local vs = new("TextLabel", { Name = "Versus", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.16, 0), Size = UDim2.fromOffset(80, if narrow then 50 else 58), Text = "VS", FontFace = F.display, TextSize = if narrow then 28 else 34, TextColor3 = C.accentHi, TextTransparency = 1, ZIndex = Z + 5, Parent = film.ui })
	new("UIStroke", { Color = BLACK, Thickness = 2, Transparency = 0.3, Parent = vs })
	task.delay(0.25, function()
		if vs.Parent then
			Kit.tween(vs, 0.2, { TextTransparency = 0 })
		end
	end)
end

-- a big word in the middle, slammed in (FIGHT!, YOU WIN, GATE CLEARED)
local function slam(film: any, word: string, color: Color3?, line: string?, y: number?)
	if film.slamFrame then
		pcall(film.slamFrame.Destroy, film.slamFrame)
	end
	local narrow = film.narrow
	local f = new("Frame", { Name = "Slam", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y or 0.46), Size = UDim2.new(0.92, 0, 0, if narrow then 110 else 150), ZIndex = Z + 6, Parent = film.ui })
	film.slamFrame = f
	-- (a long word, GATE CLEARED on a phone, shrinks to fit the width; never bigger than its size)
	local t = new("TextLabel", { Name = "Word", BackgroundTransparency = 1, Text = string.upper(word), FontFace = F.display, TextScaled = true, TextSize = if narrow then 48 else 72, TextColor3 = WHITE, TextTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then 64 else 96), ZIndex = Z + 6, Parent = f })
	new("UITextSizeConstraint", { MaxTextSize = if narrow then 48 else 72, Parent = t })
	new("UIStroke", { Color = (color or C.accentHi):Lerp(BLACK, 0.55), Thickness = if narrow then 2 else 3, Transparency = 0.1, Parent = t })
	new("UIGradient", { Color = ColorSequence.new(WHITE, (color or C.accentHi):Lerp(WHITE, 0.35)), Rotation = 90, Parent = t })
	local sc = new("UIScale", { Scale = 1.8, Parent = t })
	Kit.tween(t, 0.12, { TextTransparency = 0 })
	Kit.tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	if line and line ~= "" then
		local l = Kit.caps({ Name = "Line", Text = line, FontFace = F.displayMed, TextSize = if narrow then 14 else 17, TextColor3 = color or C.accentHi, TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, Position = UDim2.fromOffset(0, if narrow then 66 else 100), Size = UDim2.new(1, 0, 0, 22), ZIndex = Z + 6, Parent = f })
		task.delay(0.2, function()
			if l.Parent then
				Kit.tween(l, 0.3, { TextTransparency = 0 })
			end
		end)
	end
end

-- ════════════════════════════════════════════════════════════════════════════
-- THE FILM
-- ════════════════════════════════════════════════════════════════════════════
local Film = {}
Film.__index = Film

-- the mood of a Gate (World3D's light while a film is up): dark, the people lit, a soft glow
World3D.MOODS.gate = World3D.MOODS.gate or { clock = 0.4, brightness = 2, ambient = { 110, 114, 142 }, outdoor = { 128, 134, 166 }, exposure = 0.5, tint = { 232, 236, 255 }, contrast = 0.1, saturation = 0.02, bloom = { 0.3, 16, 1.4 }, key = 2.2 }

function Film:at(t: number, fn: (any) -> ())
	table.insert(self.cues, { t = t, fn = fn })
	table.sort(self.cues, function(a, b)
		return a.t < b.t
	end)
end
-- a shot from t0 to t1: fn(k, film) -> CFrame (k eased 0..1), and its lens
function Film:shot(t0: number, t1: number, fn: (number, any) -> CFrame, fov: any?, ease: string?)
	table.insert(self.shots, { t0 = t0, t1 = t1, fn = fn, fov = fov or 40, ease = EASE[ease or "inOut"] or EASE.inOut })
	table.sort(self.shots, function(a, b)
		return a.t0 < b.t0
	end)
end
-- slow motion: from film time t0, for `dur` film seconds, the film runs at `rate`
function Film:slow(t0: number, dur: number, rate: number)
	table.insert(self.slows, { t0 = t0, t1 = t0 + dur, rate = rate })
end
-- an effect's parts, moved by fn(k, dt) over dur film seconds, then removed
function Film:anim(parts: { Instance }, dur: number, fn: (number, number) -> ())
	table.insert(self.anims, { parts = parts, t0 = self.t, dur = math.max(0.01, dur), fn = fn })
	pcall(fn, 0, 0)
end
function Film:shake(kind: string?)
	if self.w and not self.reduced then
		pcall(self.w.shake, self.w, kind or "medium")
	end
end
function Film:punch(deg: number?)
	if self.w and not self.reduced then
		pcall(self.w.punch, self.w, deg or 6)
	end
end
function Film:impact(kind: string?)
	if self.w and not self.reduced then
		pcall(self.w.impactFrame, self.w, kind or "white")
	end
end
function Film:tint(color: Color3, sec: number?)
	if self.w then
		pcall(self.w.tint, self.w, color, sec or 0.4)
	end
end
function Film:flash(color: Color3?, strength: number?)
	local f = self.flashFrame
	if not f or self.reduced then
		return
	end
	f.BackgroundColor3 = color or WHITE
	f.BackgroundTransparency = 1 - (strength or 0.7)
	Kit.tween(f, 0.35, { BackgroundTransparency = 1 })
end
function Film:where(text: string)
	if self.whereLabel then
		self.whereLabel.Text = string.upper(text)
		Kit.tween(self.whereLabel, 0.4, { TextTransparency = 0.15 })
	end
end
function Film:skip()
	if self.t >= 0.35 or self.realT >= 0.35 then
		self.skipped = true
	end
end
function Film:rate(): number
	for _, s in self.slows do
		if self.t >= s.t0 and self.t < s.t1 then
			return s.rate
		end
	end
	return 1
end
-- where the world point is on the screen (fractions), for a number or a mark
function Film:project(pos: Vector3): (Vector2, boolean)
	if self.w then
		return self.w:project(pos)
	end
	return Vector2.new(0.5, 0.5), false
end

local function effectsOff(ctx: any): boolean
	local meta = ctx and ctx.state and ctx.state.meta
	local s = meta and meta.settings
	if s and s.effects == false then
		return true
	end
	local Motion = uiMod("Motion")
	return Motion ~= nil and Motion.level == "reduced"
end

-- one frame on the clock the game runs on (RenderStepped in a game; the virtual clock in tests)
local RunService: any = nil
pcall(function()
	RunService = game:GetService("RunService")
end)
local function step(): number
	local dt = nil
	if RunService and not FightCine.offline then
		local ok, d = pcall(function()
			return RunService.RenderStepped:Wait()
		end)
		dt = if ok then d else nil
	end
	if type(dt) ~= "number" or dt <= 0 then
		dt = task.wait()
	end
	if type(dt) ~= "number" or dt <= 0 then
		return 1 / 60
	end
	return math.min(dt, 0.1)
end

-- the shots are framed for a wide screen (16:10); a narrower one (a phone held upright) gets a
-- wider lens, up to 70 degrees (never a step back: in a chamber that puts a wall in the way),
-- and loses a little at the sides
local WIDE = 1.6
fitScreen = function(cf: CFrame, fov: number, dist: number): (CFrame, number)
	local aspect = WIDE
	pcall(function()
		local v = workspace.CurrentCamera.ViewportSize
		if v.X > 0 and v.Y > 0 then
			aspect = v.X / v.Y
		end
	end)
	if aspect >= WIDE - 0.05 then
		return cf, fov
	end
	local t = math.tan(math.rad(fov) / 2) * math.sqrt(WIDE / aspect)
	local _ = dist
	return cf, math.min(70, math.deg(2 * math.atan(t)))
end
FightCine.fitScreen = fitScreen
-- how far a camera stands for `size` studs to fill `fill` of the frame's height
local function fit(size: number, fov: number, fill: number?): number
	-- (the letterbox bars take a fifth of the height)
	return size / (2 * math.tan(math.rad(fov) / 2) * (fill or 0.8) * 0.8)
end
FightCine.fit = fit

function FightCine.enabled(ctx: any): boolean
	if not Theme.isHunter() or not RigView.on() then
		return false
	end
	local meta = ctx and ctx.state and ctx.state.meta
	local s = meta and meta.settings and meta.settings.cutscenes
	if s == "off" then
		return false
	end
	return World3D.available(ctx)
end

-- plays a film: build(film) sets the stage, the cast, the shots and the cues and returns its
-- length. Always ends with everything put back.
local function play(ctx: any, layer: Instance, kind: string, opts: any, build: (any) -> number?): boolean
	if FightCine.current then
		-- (one at a time: the one playing is cut short)
		FightCine.current.skipped = true
		local guard = 0
		while FightCine.current and guard < 60 do
			guard += 1
			task.wait()
		end
	end
	local before = World3D.current()
	local w = World3D.open(ctx, layer, { mood = opts.mood or "gate", fov = 40 })
	if not w then
		return false
	end
	local film = setmetatable({}, Film)
	film.kind = kind
	film.ctx = ctx
	film.w = w
	film.folder = Instance.new("Folder")
	film.folder.Name = "FightCine"
	film.folder:SetAttribute("ClientScene", true)
	film.folder.Parent = w.folder
	film.t, film.realT = 0, 0
	film.cues, film.shots, film.slows, film.anims, film.actors = {}, {}, {}, {}, {}
	film.reduced = effectsOff(ctx)
	film.errors = 0
	film.length = 4
	FightCine.current = film
	local inputConn: any = nil
	local okRun, err = pcall(function()
		buildScreen(film, layer)
		film.length = build(film) or film.length
		-- the keys that skip (never in the first moment, so a held key doesn't)
		pcall(function()
			inputConn = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
				local k = input.KeyCode
				if k == Enum.KeyCode.Space or k == Enum.KeyCode.Return or k == Enum.KeyCode.KeypadEnter or k == Enum.KeyCode.ButtonB or k == Enum.KeyCode.ButtonStart then
					if not processed or k == Enum.KeyCode.Space then
						film:skip()
					end
				end
			end)
		end)
		local nextCue = 1
		local shot = nil
		local limit = film.length * 4 + 8
		while not film.skipped and film.t < film.length and film.realT < limit do
			local dt = step()
			film.realT += dt
			local ok, e = pcall(function()
				local fdt = dt * film:rate()
				film.t += fdt
				while nextCue <= #film.cues and film.cues[nextCue].t <= film.t do
					local cue = film.cues[nextCue]
					nextCue += 1
					local okC, eC = pcall(cue.fn, film)
					if not okC then
						film.errors += 1
						warn("[BitLeveling] fight cutscene cue: " .. tostring(eC))
					end
				end
				for i = #film.anims, 1, -1 do
					local a = film.anims[i]
					local k = clamp01((film.t - a.t0) / a.dur)
					pcall(a.fn, k, fdt)
					if k >= 1 then
						for _, p in a.parts do
							pcall(p.Destroy, p)
						end
						table.remove(film.anims, i)
					end
				end
				for _, a in film.actors do
					pcall(a.update, a, fdt, film)
				end
				-- the camera: the shot this moment is in
				shot = nil
				for _, s in film.shots do
					if film.t >= s.t0 and film.t < s.t1 then
						shot = s
					end
				end
				if not shot then
					shot = film.shots[#film.shots]
				end
				if shot then
					local k = shot.ease(clamp01((film.t - shot.t0) / math.max(0.01, shot.t1 - shot.t0)))
					LAST_AT = nil
					local cf = shot.fn(k, film)
					local fov = if type(shot.fov) == "table" then lerp(shot.fov[1], shot.fov[2], k) else shot.fov
					local at = LAST_AT or (cf.Position + cf.LookVector * 14)
					cf, fov = fitScreen(cf, fov, (cf.Position - at).Magnitude)
					w:setCamera(cf, fov)
					film.cam = cf
					film.fov = fov
					-- (what the shot looks at is in focus; the far room softens)
					pcall(w.focus, w, (cf.Position - at).Magnitude, math.max(8, (cf.Position - at).Magnitude * 0.6))
				end
			end)
			if not ok then
				film.errors += 1
				if film.errors <= 3 then
					warn("[BitLeveling] fight cutscene frame: " .. tostring(e))
				end
				if film.errors > 30 then
					break
				end
			end
		end
	end)
	if not okRun then
		warn("[BitLeveling] fight cutscene " .. kind .. " failed: " .. tostring(err))
	end
	-- everything back: the input, the screen, the stage (camera, light, HUD)
	if inputConn then
		pcall(function()
			inputConn:Disconnect()
		end)
	end
	pcall(function()
		if film.ui then
			film.ui:Destroy()
		end
	end)
	for _, a in film.anims do
		for _, p in a.parts do
			pcall(p.Destroy, p)
		end
	end
	World3D.closeAbove(before)
	FightCine.current = nil
	FightCine.played[kind] = (FightCine.played[kind] or 0) + 1
	FightCine.last = { kind = kind, skipped = film.skipped == true, errors = film.errors, length = film.length, t = film.t }
	pcall(function()
		local H = hunterMod("Health")
		if H and H.seen then
			H.seen("cine/" .. kind, string.format("played %.1f s%s", film.t, if film.skipped then ", skipped" else ""))
		end
	end)
	return okRun
end
FightCine._play = play

-- ── the cast, set on the stage ──────────────────────────────────────────────
local function addActor(film: any, a: any?): any?
	if a then
		table.insert(film.actors, a)
	end
	return a
end
local function you(film: any, at: Vector3, yaw: number): any?
	local life = film.ctx and film.ctx.state and film.ctx.state.life
	local ap = life and life.appearance
	if type(ap) ~= "table" then
		return nil
	end
	local cls = type(ap.class) == "string" and ap.class or nil
	return addActor(film, Person.new(film, ap, { key = "you", name = (life and life.first) or "You", at = at, yaw = yaw, color = Theme.classColor(cls) }))
end
local function allies(film: any, fighters: any, spots: { Vector3 }, yaw: number): { any }
	local out = {}
	for _, f in (if type(fighters) == "table" then fighters else {}) do
		if #out >= #spots then
			break
		end
		if type(f) == "table" and not f.me and type(f.appearance) == "table" then
			local spot = spots[#out + 1]
			local cls = f.class or (type(f.appearance.person) == "table" and f.appearance.person.class) or nil
			local a = Person.new(film, f.appearance, { key = "ally" .. (#out + 1), name = f.first or f.name, at = spot, yaw = yaw, color = Theme.classColor(cls) })
			if a then
				a.class = cls
				table.insert(out, addActor(film, a))
			end
		end
	end
	return out
end
-- the foe: a monster of its kind, or a person
local function foe(film: any, enemy: any, name: string?, at: Vector3, yaw: number, boss: any?): any?
	local kind, scale, hover, rank = kindFor(boss, enemy, name)
	if kind then
		local m = Monster.new(film, kind, { key = "foe", name = name, at = at, yaw = yaw, scale = scale, hover = hover, rank = rank, bossId = boss and boss.id })
		if m then
			return addActor(film, m)
		end
	end
	if type(enemy) == "table" and (enemy.look or enemy.kind ~= "creature") then
		-- a person: dealt a look of their own (a hunter gone bad wears a hunter's gear)
		local id = tostring(enemy.id or name or "foe")
		local hunter = string.find(string.lower(id .. " " .. tostring(name)), "hunter", 1, true) ~= nil
		local p = Person.new(film, { person = { person = "foe:" .. id, class = if hunter then "assassin" else nil, rank = if hunter then 3 else 0, civilian = not hunter }, age = 30, form = "human" }, { key = "foe", name = name, at = at, yaw = yaw })
		if p then
			p:snap("guard")
			return addActor(film, p)
		end
	end
	-- (nothing known: a monster of the Gate's rank stands in)
	local B = bossScenes()
	local fallback = if B then "hobgoblin" else nil
	if fallback then
		return addActor(film, Monster.new(film, fallback, { key = "foe", name = name, at = at, yaw = yaw }))
	end
	return nil
end

-- ── the camera's moves ───────────────────────────────────────────────────────
local function look(from: Vector3, at: Vector3, roll: number?): CFrame
	LAST_AT = at
	local cf = CFrame.lookAt(from, at)
	if roll and roll ~= 0 then
		cf *= ANG(0, 0, roll)
	end
	return cf
end
-- an orbit round a point: angle (degrees, 0 = from +Z), distance, height
local function orbit(at: Vector3, deg: number, dist: number, height: number): Vector3
	local a = math.rad(deg)
	return at + V3(math.sin(a) * dist, height, math.cos(a) * dist)
end

-- a class's own colour and how its blow is drawn
local CLASS_MOVE = { fighter = "slash", assassin = "dash", tanker = "slam", mage = "bolt", ranger = "arrow", healer = "light" }
local function classOf(ctx: any): string?
	local life = ctx and ctx.state and ctx.state.life
	local ap = life and life.appearance
	local cls = ap and ap.class
	if type(cls) ~= "string" then
		local HunterUi = uiMod("HunterUi")
		if HunterUi and HunterUi.lifeClass then
			local ok, c = pcall(HunterUi.lifeClass, life)
			cls = if ok then c else nil
		end
	end
	return if type(cls) == "string" then string.lower(cls) else nil
end
local function classColor(cls: string?): Color3
	return Theme.classColor(cls)
end

-- an ally's blow at the foe, drawn as its class (a short beat in the finisher)
local function allyBlow(film: any, a: any, target: any, t: number)
	local cls = a.class or "fighter"
	local color = classColor(cls)
	local move = CLASS_MOVE[cls] or "slash"
	film:at(t, function()
		a:face(target.pos)
		if move == "bolt" or move == "light" then
			a:pose("cast", 18)
		elseif move == "arrow" then
			a:pose("point", 18)
		elseif move == "slam" then
			a:pose("shield", 18)
		else
			a:pose("windup", 18)
		end
	end)
	film:at(t + 0.22, function()
		local hit = target:chest()
		if move == "bolt" then
			Fx.bolt(film, a:hand(), hit, color)
			Fx.shock(film, hit, color, 1, 4, 0.4)
			sfx("crit", { volume = 0.5, pitch = 1.2 })
		elseif move == "arrow" then
			Fx.shot(film, a:hand(), hit, color, 0.18, 0.35, function()
				Fx.streaks(film, hit, color, 8, 1.6, 0.35)
			end)
			sfx("pierce", { volume = 0.6 })
		elseif move == "light" then
			Fx.pillar(film, target.pos, color, 22, 5, 0.8)
			sfx("resonance", { volume = 0.4 })
		elseif move == "slam" then
			Fx.ring(film, target.pos, color, 2, 12, 0.6)
			Fx.debris(film, target.pos, Color3.fromRGB(110, 104, 100), 8, 6)
			sfx("blunt", { volume = 0.6 })
		else
			a:pose("slash", 22)
			Fx.slash(film, CFrame.lookAt(hit, hit + (a.pos - target.pos)) * ANG(0, 0, math.rad(35)), color, 3, 140, 0.4)
			sfx("slash", { volume = 0.6 })
		end
		if target.flash then
			target:flash()
		end
	end)
	film:at(t + 0.6, function()
		a:pose("ready", 8)
	end)
end

-- ════════════════════════════════════════════════════════════════════════════
-- THE FILMS
-- ════════════════════════════════════════════════════════════════════════════
local function gateWord(rank: number, red: boolean): string
	local letter = Theme.rankLetters[math.clamp(rank, 1, 6)]
	return if red then "Red Gate · " .. letter .. "-rank" else letter .. "-rank Gate"
end
local function placeName(theme: string): string?
	local B = bossScenes()
	local t = B and B.themes and B.themes[theme]
	return if type(t) == "table" and type(t.name) == "string" then t.name else nil
end
local function sceneOf(boss: any): any?
	local B = bossScenes()
	if B and boss and boss.id then
		local ok, s = pcall(B.forBoss, boss.id, boss)
		return if ok and type(s) == "table" then s else nil
	end
	return nil
end
-- the Gate you came through, open behind you, turning
local function openGate(film: any, room: any, rank: number, red: boolean): any?
	local G = clientMod("GateVfx")
	if not G then
		return nil
	end
	local ok, g = pcall(G.new, film.folder, room.gateCf, 7, { rank = rank, red = red })
	if not ok or not g then
		return nil
	end
	pcall(g.open, g, 0.05)
	film:anim({}, 30, function(_k: number, dt: number)
		pcall(g.step, g, math.max(dt, 1 / 120))
	end)
	return g
end

-- A GATE BOSS WALKS IN. The party comes out of the Gate into its chamber; the boss makes its
-- entrance as its scene says (it strides out of the dark, drops from above, rises through its
-- rune ring, or wakes); a roar, its name; then the party squares up, seen from behind them.
-- Brief backlit fan. It lives on the film clock so skip and slow motion also
-- own the geometry. The front hemisphere stays open for the face and name.
local function corona(film: any, at: Vector3, tall: number, hue: Color3, red: boolean)
	if film.reduced then return end
	local rays={}
	local n=if red then 15 else 11
	local radius=math.clamp(tall*.68,3.8,14)
	for i=1,n do
		rays[i]=mk(film.folder,{name="CrownRay",size=V3(.1,.1,.1),color=if i%3==0 then WHITE else hue,
			material=M.Neon,transparency=1})
	end
	film:anim(rays,.74,function(k: number)
		local spread=1-(1-k)^3
		local origin=at+V3(0,0,-radius*.54)
		for i,p in rays do
			local a=(i-(n+1)*.5)/(n-1)*math.pi*(.48+.65*spread)
			local d=V3(math.sin(a),math.cos(a),-.18).Unit
			local len=radius*(if i%2==0 then .34 else .62)*math.sin(math.pi*k)^.65
			local mid=origin+d*(radius*(.29+spread*.96)-len*.5)
			p.CFrame=CFrame.lookAt(mid,mid+d)
			p.Size=V3(.065+.09*(1-k),.08,math.max(.02,len))
			p.Transparency=.18+.82*k*k
		end
	end)
end
function FightCine.bossIntro(ctx: any, layer: Instance, boss: any, opts: any?): boolean
	opts = opts or {}
	if type(boss) ~= "table" or not FightCine.enabled(ctx) then
		return false
	end
	local theme, rank, red = FightCine.themeOf(boss.id, boss.enemy)
	local scene = sceneOf(boss)
	local entrance = (scene and scene.entrance) or "stride"
	return play(ctx, layer, "bossIntro", opts, function(film)
		local room = FightCine.buildRoom(film.folder, { theme = theme, rank = rank, red = red })
		local key=tostring(boss.id or boss.name or theme)
        local book=hunterMod("BossBook")
        local entry=book and book[key]
        local dance=entry and clientMod("BossDance")
        local seed=19
        for i=1,#key do seed=(seed*131+string.byte(key,i))%2147483647 end
        local v=seed/2147483647
        local sign=if seed%2==0 then 1 else -1
        local rl=room.rankLight:Lerp(Color3.fromHSV(v,.7,1),.44)
		openGate(film, room, rank, red)
		local spot = room.bossAt
		local hover = (scene and tonumber(scene.hover)) or 0
		local start = spot + V3(sign*(3+v*5), hover, -16)
		if entrance == "drop" then
			start = spot + V3(0, 40, 0)
		elseif entrance == "rise" then
			start = spot + V3(0, -18, 0)
		elseif entrance == "stand" or entrance == "wake" then
			start = spot + V3(0, hover, 0)
		end
		local b = foe(film, boss.enemy, boss.name, start, 0, boss)
		if not b then
			return 0.1
		end
		b:face(V3(0, 0, 20))
		if entrance == "wake" then
			b.leanTo, b.lean = 0.5, 0.5
		end
		local tall = math.max(5, b.size or b.height or 8)
		-- out of the Gate (at z 27) to their marks
		local me = you(film, V3(0, 0, 26), 0)
		local party = allies(film, opts.fighters, { V3(-2.6, 0, 27.5), V3(2.6, 0, 27.5), V3(0, 0, 29.5) }, 0)
		local marks = { V3(0, 0, 12.5), V3(-6, 0, 14), V3(6, 0, 14), V3(0, 0, 17.5) }
		film:where(gateWord(rank, red) .. "  ·  " .. (placeName(theme) or "Boss room"))
		film:at(0, function()
			if me then
				me:go(film, marks[1], 1.9, "out")
			end
			for i, a in party do
				a:go(film, marks[i + 1], 1.9 + i * 0.12, "out")
			end
			sfx("transition", { volume = 0.5 })
		end)
		-- 0: the Gate behind them, the party coming out of it toward us
		film:shot(0, 1.6, function(k: number)
			return look(V3(-7, 2.6, 4):Lerp(V3(-5.6, 3.2, 6.8), k), V3(0, 5.4, 24):Lerp(V3(0, 4.6, 18), k), math.rad(-2))
		end, { 46, 42 }, "out")
		-- 1.6: the entrance
		local t1 = 1.6
		local dur = 1.35
		if entrance == "drop" then
			film:at(t1, function()
				b:go(film, spot + V3(0, hover, 0), 0.6, "inn")
				sfx("evade", { volume = 0.6, pitch = 0.6 })
			end)
			film:at(t1 + 0.6, function()
				Fx.ring(film, spot, rl, 2, 22, 0.9, 0.2)
				Fx.dust(film, spot, 12, tall * 0.2)
				Fx.debris(film, spot, room.glow:Lerp(Color3.fromRGB(110, 104, 98), 0.7), 14, 10, 1.2)
				Fx.shock(film, spot + V3(0, 2, 0), rl, 2, tall * 0.7, 0.5)
				film:impact("black")
				film:shake("huge")
				sfx("blunt", { volume = 1, pitch = 0.6 })
				cfx("dust", spot, 3, 10)
			end)
			local d = fit(tall * 1.35, 48, 0.8)
			film:shot(t1, t1 + dur, function(k: number)
				local at = b:chest()
				local travel = if film.reduced then 0 else k
				return look(orbit(spot, 28-9*travel, d*(1+.085*travel), 1.5+travel*.65), V3(at.X, math.max(at.Y, tall * 0.45), at.Z), math.rad(4*(1-travel)))
			end, { 52, 46 }, "inOut")
		elseif entrance == "rise" then
			film:at(t1, function()
				Fx.ring(film, spot, rl, 10, 12, 1.4, 0.3)
				Fx.pillar(film, spot, rl, 30, 9, 1.4)
				b:go(film, spot + V3(0, hover, 0), 1.15, "out")
				Fx.debris(film, spot, Color3.fromRGB(110, 104, 98), 16, 9, 1)
				film:shake("heavy")
				sfx("shatter", { volume = 0.8, pitch = 0.7 })
			end)
			local d = fit(tall * 1.2, 46, 0.85)
			film:shot(t1, t1 + dur, function(k: number)
				local at = b:chest()
				return look(orbit(spot, lerp(-34, -22, k), d, 1.6), V3(at.X, math.max(at.Y, 2.5), at.Z))
			end, { 48, 44 }, "out")
		elseif entrance == "stand" or entrance == "wake" then
			film:at(t1, function()
				b.leanTo = 0
				Fx.dust(film, spot, 10, 2.4)
				Fx.flare(film, b:headPos(), rl, 3, 18, 1)
				b:voice("aggro")
				sfx("stagger", { volume = 0.7, pitch = 0.7 })
			end)
			local d = fit(tall * 1.1, 44, 0.85)
			film:shot(t1, t1 + dur, function(k: number)
				return look(orbit(spot, 16 + k * 14, d, 1), b:chest())
			end, { 44, 40 }, "inOut")
		else -- stride: out of the dark, every step a stomp
			film:at(t1, function()
				b:go(film, spot + V3(0, hover, 0), dur, "linear")
			end)
			for step = 0, 2 do
				film:at(t1 + 0.25 + step * 0.42, function()
					Fx.dust(film, b.pos + V3(0, 0, 1.5), 6, math.min(3, tall * 0.14))
					film:shake(if tall > 10 then "medium" else "light")
					sfx("blunt", { volume = 0.5, pitch = 0.55 })
				end)
			end
			local d = fit(tall * 0.8, 42, 0.9)
			film:shot(t1, t1 + dur, function(_k: number)
				local feet = b.pos
				return look(feet + V3(-d * 0.42, 1, d * 0.86), feet + V3(0, tall * 0.4, 0), math.rad(5))
			end, { 42, 38 }, "linear")
		end
		-- the roar, its name
		local t2 = t1 + dur
        if dance and not film.reduced and b.model and b.model:GetAttribute("Gait") then
            film:at(t2-.42,function()
                b.model:SetAttribute("Boss",true)
                b.model:SetAttribute("Dance",entry[1])
                b.model:SetAttribute("Overture",workspace:GetServerTimeNow())
            end)
        end
        -- Anticipation, release and falling dust on separate beats.
		film:at(t2-.29,function()
			if film.reduced then return end
			Fx.ring(film,spot,rl,math.min(11,tall*.78),1.6,.29,.12)
			sfx("transition",{volume=.24,pitch=.72})
		end)
		film:at(t2+.21,function()
			if not film.reduced then Fx.dust(film,spot,7,math.min(4,tall*.18)) end
		end)
		film:at(t2, function()
			b:pose("roar")
            if not film.reduced then
                local n=3+seed%5
                for i=1,n do
                    local a=i*2*math.pi/n+v*math.pi
                    local base=spot+V3(math.cos(a),0,math.sin(a))*math.min(14,4+tall*.42)
                    if seed%3==0 then Fx.bolt(film,base+V3(0,tall*.95,0),base,rl,.38)
                    elseif seed%3==1 then Fx.ring(film,base,rl,1,4,.54,.12)
                    else Fx.bolt(film,base,b:chest(),rl,.27) end
                end
            end
			corona(film,b:headPos(),tall,rl,red)
			b:voice("roar")
			Fx.shock(film, b:headPos(), rl, 1, math.max(4, tall * 0.3), 0.6)
			Fx.ring(film, spot, rl, 3, 26, 1.0, 0.18)
			Fx.streaks(film, b:headPos(), rl, 12, tall * 0.18, 0.5)
			film:shake("heavy")
			film:punch(7)
			film:tint(rl, 0.5)
			sfx("bossStart", { volume = 0.9, pitch = .78+v*.27 })
			nameCard(film, { rank = rank, red = red, color = rl, kicker = if red then "Red Gate boss" else "Gate boss", title = tostring(boss.name or "The boss"), sub = tostring(boss.title or ""), phases = boss.phases })
		end)
		film:at(t2 + 0.9, function()
			b:pose("idle")
		end)
		local dHead = fit(tall * 0.8, 40, 0.85)
		film:shot(t2, t2 + 1.5, function(k: number)
			local head = b:headPos()
			if dance and not film.reduced then
                local seq=entry[1]
                local t=math.clamp(k*2,0,1.9999)
                local j=math.floor(t)+1
                local u,w=dance.poses[seq:sub(j,j)],dance.poses[seq:sub(j+1,j+1)]
                local a=lerp(u[7],w[7],t%1)*.68
                local h=lerp(u[8],w[8],t%1)-.58
                return look(head+V3(math.sin(a)*dHead,h*tall*.5,math.cos(a)*dHead),head-V3(0,tall*.08,0))
            end
            local a = math.rad(if film.reduced then -8 else sign*lerp(-15-24*v, 5+v*10, k))
			return look(head + V3(math.sin(a) * dHead, tall * (if film.reduced then -.12 else -.22+.26*v*k), math.cos(a) * dHead), head - V3(0, tall * 0.08, 0))
		end, { 40, 44 }, "out")
		-- the party squares up: seen from behind them, the boss beyond
		local t3 = t2 + 1.5
		local cls = classOf(ctx)
		film:at(t3, function()
			fadeCard(film)
			if me then
				me:face(b.pos)
				me:pose("ready", 12)
				Fx.ring(film, me.pos, classColor(cls), 0.5, 3.5, 0.7, 0.1)
				Fx.gather(film, function()
					return me:hand()
				end, classColor(cls), 1.2)
			end
			for i, a in party do
				a:face(b.pos)
				a:pose(if i % 2 == 0 then "guard" else "ready", 10)
				Fx.ring(film, a.pos, classColor(a.class), 0.5, 3, 0.7, 0.08)
			end
			sfx("guard", { volume = 0.5 })
		end)
		film:shot(t3, t3 + 1.6, function(k: number)
			return look(V3(5, 7.4, 29.5):Lerp(V3(3.6, 6.6, 25.5), k), spot + V3(0, tall * 0.42, 0))
		end, { 42, 40 }, "inOut")
		film:at(t3 + 1.45, function()
			film:flash(WHITE, 0.5)
		end)
		return t3 + 1.6
	end)
end

-- A CARD'S FIGHT STARTS. You and the foe at your marks, the names across the screen; both rush
-- in and meet in the middle (an impact frame, a held moment, sparks and a shock); pushed apart,
-- FIGHT! (After the first, a fight that isn't a boss's starts at the rush.)
FightCine.fightsSeen = 0
function FightCine.clash(ctx: any, layer: Instance, clash: any, opts: any?): boolean
	opts = opts or {}
	if type(clash) ~= "table" or not FightCine.enabled(ctx) then
		return false
	end
	local enemy = clash.enemy or {}
	local name = tostring(enemy.name or (clash.foe and clash.foe.name) or "Someone")
	local theme, rank, red = FightCine.themeOf(nil, enemy, opts.art)
	local short = FightCine.fightsSeen > 0 and clash.boss ~= true and opts.full ~= true
	FightCine.fightsSeen += 1
	return play(ctx, layer, "clash", opts, function(film)
		FightCine.buildRoom(film.folder, { theme = theme, rank = rank, red = red, arena = true })
		local cls = classOf(ctx)
		local mine = classColor(cls)
		local me = you(film, V3(-9, 0, 0), yawTo(V3(1, 0, 0)))
		local f = foe(film, enemy, name, V3(9, 0, 0), yawTo(V3(-1, 0, 0)), nil)
		if not me or not f then
			return 0.1
		end
		local foeColor = rgb(enemy.eye, C.crimsonHi)
		local fh = math.max(4, f.size or f.height or 5)
		local meet = if fh > 7 then V3(-1.8, 0, 0) else V3(0, 0, 0)
		local look2 = V3(0, math.min(3.4, 2.4 + fh * 0.08), 0)
		film:where(if LOOK_OF[theme] == "street" or LOOK_OF[theme] == "roof" then "In the city" elseif LOOK_OF[theme] == "dojo" then "Training hall" else gateWord(rank, red))
		me:snap("ready")
		if f.kind == "person" then
			f:snap("ready")
		end
		if short then
			film.t = 0.8
		else
			film:at(0.05, function()
				plates(film, me.name or "You", mine, name, foeColor, if clash.boss then "A strong foe" else nil)
				sfx("transition", { volume = 0.5 })
			end)
		end
		-- 0: at their marks
		film:shot(0, 0.95, function(k: number)
			return look(V3(lerp(-2, -0.5, k), 3.8, lerp(21, 19.5, k)), look2)
		end, 40, "out")
		-- 0.95: the rush
		film:at(0.95, function()
			me:pose("dash", 14)
			me:go(film, meet + V3(-1.6, 0, 0), 0.5, "inn")
			Fx.dust(film, me.pos, 5, 1.4)
			if f.kind == "person" then
				f:pose("dash", 14)
			else
				f:pose("charge")
			end
			f:go(film, meet + V3(1.2 + fh * 0.18, 0, 0), 0.5, "inn")
			sfx("evade", { volume = 0.6 })
		end)
		film:at(1.2, function()
			Fx.ghost(film, me, mine, 0.35)
		end)
		film:shot(0.95, 1.45, function(k: number)
			return look(V3(lerp(-8, -3.5, k), 1.2, 9.5), V3(lerp(-4, 0, k), 2.6, 0), math.rad(-6))
		end, { 46, 52 }, "inn")
		-- 1.45: they meet
		local hitY = math.min(3.2, 1.6 + fh * 0.25)
		film:at(1.45, function()
			me:pose("slash", 30)
			if f.kind == "person" then
				f:pose("slash", 30)
			else
				f:pose("attack")
			end
			local hit = meet + V3(0, hitY, 0)
			film:impact("white")
			Fx.shock(film, hit, mine:Lerp(foeColor, 0.5), 0.6, 5, 0.45)
			Fx.streaks(film, hit, WHITE:Lerp(mine, 0.4), 14, 2.2, 0.55, true)
			Fx.ring(film, meet, mine, 1, 11, 0.8, 0.14)
			Fx.dust(film, meet, 10, 2)
			Fx.slash(film, CFrame.lookAt(hit, hit + V3(0, 0, 1)) * ANG(0, 0, math.rad(60)), mine, 2.4, 160, 0.5)
			Fx.flare(film, hit, mine, 4, 24, 0.5)
			film:shake("heavy")
			film:punch(6)
			sfx("clash", { volume = 0.9 })
			cfx("impact", hit, { color = mine, weight = 2 })
		end)
		film:slow(1.45, 0.32, 0.22)
		local dHit = fit(math.max(5.25, fh) * 1.15, 40, 0.85)
		film:shot(1.45, 2.3, function(k: number)
			local c = meet + V3(0, math.max(5.25, fh) * 0.5, 0)
			return look(orbit(c, lerp(-30, 22, k), dHit, lerp(-0.6, 0.4, k)), c)
		end, { 38, 42 }, "linear")
		-- 2.3: pushed apart, ready again
		film:at(2.3, function()
			me:pose("ready", 10)
			me:go(film, V3(-4.5, 0, 0), 0.45, "out")
			if f.kind == "person" then
				f:pose("ready", 10)
			else
				f:pose("idle")
			end
			f:go(film, V3(4 + fh * 0.2, 0, 0), 0.45, "out")
			Fx.dust(film, me.pos, 4, 1.2)
		end)
		film:at(2.55, function()
			slam(film, "Fight!", mine, nil, 0.3)
			sfx("confirm", { volume = 0.6 })
		end)
		film:shot(2.3, 3.3, function(k: number)
			return look(V3(lerp(1, 0, k), 4, lerp(19, 21, k)), look2)
		end, 40, "out")
		return 3.3
	end)
end

-- HOW A CARD'S FIGHT ENDED. Won: your weapon charges, you cross the foe in one blow (time holds,
-- the screen goes white), it falls and comes apart in light; YOU WIN. Lost: its heavy blow lands,
-- you're thrown back to one knee, the colour drains; YOU LOST.
function FightCine.outcome(ctx: any, layer: Instance, clash: any, opts: any?): boolean
	opts = opts or {}
	if type(clash) ~= "table" or not FightCine.enabled(ctx) then
		return false
	end
	local enemy = clash.enemy or {}
	local name = tostring(enemy.name or (clash.foe and clash.foe.name) or "Someone")
	local theme, rank, red = FightCine.themeOf(nil, enemy, opts.art)
	local won = clash.won == true
	return play(ctx, layer, if won then "win" else "loss", opts, function(film)
		FightCine.buildRoom(film.folder, { theme = theme, rank = rank, red = red, arena = true })
		local cls = classOf(ctx)
		local mine = classColor(cls)
		local me = you(film, V3(-4.5, 0, 0), yawTo(V3(1, 0, 0)))
		local f = foe(film, enemy, name, V3(4.5, 0, 0), yawTo(V3(-1, 0, 0)), nil)
		if not me or not f then
			return 0.1
		end
		local fh = math.max(4, f.size or f.height or 5)
		f.pos = V3(3.8 + fh * 0.22, 0, 0)
		local foeColor = rgb(enemy.eye, C.crimsonHi)
		me:snap("ready")
		if f.kind == "person" then
			f:snap("guard")
		end
		if won then
			-- the charge
			film:at(0, function()
				me:pose("windup", 9)
				Fx.gather(film, function()
					return me:hand()
				end, mine, 0.9)
				Fx.ring(film, me.pos, mine, 0.6, 4, 0.9, 0.1)
				sfx("resonance", { volume = 0.5 })
			end)
			film:shot(0, 0.95, function(k: number)
				local p = me.pos
				return look(p + V3(lerp(-6, -5, k), lerp(2.8, 2.5, k), lerp(7, 6, k)), p + V3(4.5, 3, 0))
			end, { 44, 40 }, "out")
			-- the blow: across, and through
			local through = f.pos + V3(fh * 0.2 + 4, 0, 0)
			film:at(0.95, function()
				me:pose("slash", 30)
				Fx.ghost(film, me, mine, 0.45)
				me:go(film, through, 0.14, "linear")
			end)
			film:at(1.08, function()
				local hit = f:chest()
				film:impact("white")
				film:flash(WHITE, 0.6)
				Fx.slash(film, CFrame.lookAt(hit, hit + V3(0, 0, 1)) * ANG(0, 0, math.rad(-25)), mine, math.max(2.6, fh * 0.45), 170, 0.6)
				Fx.streaks(film, hit, mine, 12, 2.4, 0.5, true)
				Fx.shock(film, hit, mine, 0.6, 4.5, 0.4)
				Fx.flare(film, hit, mine, 5, 26, 0.6)
				f:flash()
				f:pose("hurt")
				film:shake("heavy")
				film:punch(8)
				sfx("crit", { volume = 0.9 })
				cfx("impact", hit, { color = mine, weight = 3, crit = true })
			end)
			film:slow(1.08, 0.3, 0.2)
			local dSide = fit(fh * 1.2, 40, 0.85)
			film:shot(0.95, 1.9, function(k: number)
				local c = f:chest()
				return look(c + V3(lerp(-2.5, 2, k), lerp(-0.4, 0.3, k), dSide), c + V3(lerp(-1, 1.5, k), 0, 0), math.rad(lerp(-5, 3, k)))
			end, { 40, 36 }, "linear")
			-- it falls
			film:at(1.9, function()
				me:face(f.pos)
				me:pose("idle", 6)
				if f.kind == "monster" then
					film:anim({}, 0.8, function(k: number)
						f.tilt = EASE.inn(k) * 0.9
						f.sink = EASE.inn(k) * fh * 0.15
					end)
				else
					f:pose("kneel", 8)
				end
				Fx.dust(film, f.pos, 8, 2)
				sfx("stagger", { volume = 0.6 })
			end)
			film:at(2.5, function()
				if f.kind == "monster" then
					Fx.motes(film, f.pos + V3(0, 1, 0), foeColor, 18, 2.4, fh, 1.2)
					cfx("dissolve", f.model, foeColor, f:chest())
					film:anim({}, 0.9, function(k: number)
						f:fade(k)
					end)
				end
				slam(film, "You win", C.accentHi, name, 0.74)
				sfx("clashWin", { volume = 0.7 })
			end)
			local dWide = fit(math.max(6, fh) * 1.25, 40, 0.75)
			film:shot(1.9, 3.6, function(k: number)
				local c = (me.pos + f.pos) / 2
				return look(c + V3(lerp(-2, 2, k), lerp(3.2, 4, k), dWide * lerp(1, 1.1, k)), c + V3(0, 2.4, 0))
			end, 40, "out")
			return 3.6
		end
		-- lost: its blow, you thrown back
		film:at(0, function()
			if f.kind == "monster" then
				f:pose("charge")
			else
				f:pose("windup", 10)
			end
			me:pose("guard", 10)
			Fx.gather(film, function()
				return f:chest()
			end, foeColor, 0.8)
			sfx("panic", { volume = 0.4 })
		end)
		local dFoe = fit(fh * 0.95, 44, 0.85)
		film:shot(0, 0.85, function(k: number)
			local c = f:chest()
			return look(c + V3(-dFoe * lerp(0.7, 0.6, k), lerp(-fh * 0.2, -fh * 0.1, k), dFoe * 0.75), c, math.rad(4))
		end, { 44, 40 }, "out")
		film:at(0.85, function()
			if f.kind == "monster" then
				f:pose("attack")
			else
				f:pose("slash", 30)
			end
			local hit = me:chest()
			film:impact("black")
			film:tint(C.crimsonHi, 0.6)
			Fx.shock(film, hit, foeColor, 0.5, 4.5, 0.4)
			Fx.streaks(film, hit, foeColor, 10, 2.2, 0.45, true)
			me:pose("hurt", 26)
			me:go(film, me.pos + V3(-5.5, 0, 0), 0.4, "out")
			Fx.dust(film, me.pos, 6, 1.6)
			film:shake("heavy")
			sfx("blunt", { volume = 0.9 })
		end)
		film:slow(0.85, 0.25, 0.25)
		film:at(1.4, function()
			me:pose("kneel", 8)
			sfx("defeat", { volume = 0.6 })
		end)
		local dMe = fit(5.5, 40, 0.8)
		film:shot(0.85, 1.7, function(k: number)
			local c = me:chest()
			return look(c + V3(lerp(1, 0, k), lerp(0.4, 1, k), dMe), c, math.rad(lerp(6, 0, k)))
		end, { 40, 44 }, "linear")
		film:at(1.9, function()
			slam(film, "You lost", C.crimsonHi, name, 0.74)
			if film.w and film.w.grade then
				pcall(function()
					Kit.tween(film.w.grade, 0.8, { Saturation = -0.6 })
				end)
			end
		end)
		film:shot(1.7, 3.4, function(k: number)
			local c = me.pos
			return look(c + V3(lerp(-6, -7, k), lerp(2, 2.4, k), lerp(8, 9, k)), f:chest() + V3(0, fh * 0.1, 0))
		end, 42, "out")
		return 3.4
	end)
end

-- A BOSS BROUGHT DOWN (a boss fought in turns). It staggers; your party's blows land in turn;
-- you leap and bring the finishing blow down (time holds, white, a shock across the room); it
-- falls and comes apart in light, its crystals rising; the party gathers: GATE CLEARED.
-- spec.quick: no blows (it was already down): its fall and the clear only.
function FightCine.finisher(ctx: any, layer: Instance, spec: any): boolean
	if type(spec) ~= "table" or type(spec.boss) ~= "table" or not FightCine.enabled(ctx) then
		return false
	end
	local boss = spec.boss
	local theme, rank, red = FightCine.themeOf(boss.id, boss.enemy)
	return play(ctx, layer, if spec.quick then "clear" else "finisher", spec, function(film)
		local room = FightCine.buildRoom(film.folder, { theme = theme, rank = rank, red = red })
		local rl = room.rankLight
		local spot = room.bossAt
		local cls = classOf(ctx)
		local mine = classColor(cls)
		local me = you(film, V3(0, 0, -1), 0)
		local party = allies(film, spec.fighters, { V3(-6.5, 0, 1.5), V3(6.5, 0, 1.5), V3(-2.5, 0, 5) }, 0)
		local b = foe(film, boss.enemy, boss.name, spot, 0, boss)
		if not me or not b then
			return 0.1
		end
		b:face(V3(0, 0, 10))
		local tall = math.max(5, b.size or b.height or 8)
		openGate(film, room, rank, red)
		me:face(b.pos)
		me:snap("ready")
		for _, a in party do
			a:face(b.pos)
			a:snap("ready")
		end
		film:where(gateWord(rank, red) .. "  ·  " .. tostring(boss.name or "Boss"))
		local t = 0
		if not spec.quick then
			-- it staggers; the party's blows
			film:at(0, function()
				b:pose("hurt")
				Fx.ring(film, spot, rl, 9, 11, 0.8, 0.2)
				sfx("stagger", { volume = 0.7 })
			end)
			for i, a in party do
				allyBlow(film, a, b, 0.25 + (i - 1) * 0.42)
			end
			local partyT = math.max(1.1, 0.25 + #party * 0.42 + 0.2)
			local dWide = fit(tall * 1.3, 44, 0.85)
			film:shot(0, partyT, function(k: number)
				return look(orbit(spot + V3(0, 0, 8), lerp(32, 50, k), dWide, tall * 0.32), spot + V3(0, tall * 0.4, 4))
			end, 44, "linear")
			t = partyT
			-- you leap
			film:at(t, function()
				me:pose("leap", 14)
				me:go(film, spot + V3(0, tall * 0.55 + 3, 7), 0.55, "out")
				Fx.ring(film, me.pos, mine, 0.6, 5, 0.6, 0.12)
				Fx.dust(film, me.pos, 8, 1.8)
				Fx.gather(film, function()
					return me:hand()
				end, mine, 0.6)
				sfx("evade", { volume = 0.7, pitch = 0.9 })
			end)
			film:shot(t, t + 0.65, function(k: number)
				local p = me.pos
				return look(p + V3(lerp(5, 6, k), lerp(-2.5, -3.5, k), lerp(8.5, 9.5, k)), p + V3(0, 1, -4), math.rad(-8))
			end, { 46, 50 }, "out")
			-- the blow comes down
			local t2 = t + 0.65
			film:at(t2, function()
				me:pose("windup", 30)
				Fx.ghost(film, me, mine, 0.4)
			end)
			film:at(t2 + 0.12, function()
				me:pose("slash", 40)
				me:go(film, spot + V3(0, 0, 4.5), 0.16, "inn")
			end)
			film:at(t2 + 0.28, function()
				local hit = b:chest()
				film:impact("white")
				film:flash(WHITE, 0.75)
				Fx.slash(film, CFrame.lookAt(hit, hit + V3(1, 0, 0)) * ANG(0, 0, math.rad(80)), mine, math.max(4, tall * 0.5), 175, 0.7)
				Fx.slash(film, CFrame.lookAt(hit, hit + V3(1, 0, 0)) * ANG(0, 0, math.rad(-20)), WHITE:Lerp(mine, 0.4), math.max(3, tall * 0.4), 150, 0.6)
				Fx.shock(film, hit, mine, 1, tall * 0.8, 0.6)
				Fx.streaks(film, hit, mine, 18, tall * 0.25, 0.6)
				Fx.ring(film, spot, mine, 3, 34, 1.1, 0.22)
				Fx.debris(film, spot + V3(0, 0, 4), Color3.fromRGB(110, 104, 98), 18, 12, 1.1)
				Fx.dust(film, spot + V3(0, 0, 4), 14, 3)
				Fx.flare(film, hit, mine, 6, 40, 0.8)
				b:flash()
				b:pose("hurt")
				film:shake("huge")
				film:punch(10)
				sfx("crit", { volume = 1 })
				sfx("blunt", { volume = 0.8, pitch = 0.7 })
				cfx("impact", hit, { color = mine, weight = 3, crit = true })
			end)
			film:slow(t2 + 0.28, 0.45, 0.18)
			local dSide = fit(tall * 1.3, 40, 0.9)
			film:shot(t2, t2 + 1.15, function(k: number)
				local c = spot + V3(0, tall * 0.42, 2)
				return look(orbit(c, lerp(68, 92, k), dSide, lerp(-tall * 0.22, -tall * 0.08, k)), c, math.rad(lerp(8, 2, k)))
			end, { 40, 44 }, "linear")
			t = t2 + 1.15
		end
		-- it falls, and comes apart in light
		film:at(t, function()
			me:pose("idle", 6)
			film:anim({}, 1.0, function(k: number)
				b.tilt = EASE.inn(k) * 0.85
				b.sink = EASE.inn(k) * tall * 0.12
			end)
			b:voice("death")
		end)
		film:at(t + 1.0, function()
			Fx.dust(film, spot + V3(0, 0, -tall * 0.4), 14, math.min(4, tall * 0.2))
			Fx.debris(film, spot + V3(0, 0, -tall * 0.4), Color3.fromRGB(110, 104, 98), 10, 8, 1)
			film:shake("heavy")
			sfx("blunt", { volume = 0.8, pitch = 0.5 })
		end)
		film:at(t + 1.25, function()
			Fx.motes(film, spot + V3(0, 1, -tall * 0.3), rl, 30, tall * 0.4, tall * 1.2, 1.8)
			Fx.crystals(film, spot + V3(0, 1, 0), rl, 9, 2.6)
			cfx("dissolve", b.model, rl, b:chest())
			film:anim({}, 1.3, function(k: number)
				b:fade(k)
			end)
			sfx("shatter", { volume = 0.6, pitch = 1.2 })
		end)
		local dFall = fit(tall * 1.25, 42, 0.8)
		film:shot(t, t + 1.9, function(k: number)
			return look(orbit(spot, lerp(22, 8, k), dFall, lerp(4, 7, k)), spot + V3(0, tall * 0.3, 0))
		end, 42, "out")
		-- the party gathers: GATE CLEARED
		local t3 = t + 1.9
		local slots = { V3(-3.4, 0, 4.6), V3(3.4, 0, 4.6), V3(-6.8, 0, 2.8), V3(6.8, 0, 2.8) }
		film:at(t3, function()
			me:go(film, V3(0, 0, 6.2), 0.6, "out", V3(0, 0, 30))
			for i, a in party do
				a:go(film, slots[i], 0.75, "out", V3(0, 0, 30))
			end
			Fx.pillar(film, spot + V3(0, 0, 4), Color3.fromRGB(255, 214, 130), 44, 7, 2.4)
			Fx.ring(film, V3(0, 0, 5), Color3.fromRGB(255, 214, 130), 2, 16, 1.2, 0.12)
			cfx("roomClear", V3(0, 3, 4))
			sfx("clashWin", { volume = 0.8 })
		end)
		film:at(t3 + 0.75, function()
			me:face(V3(0, 0, 30))
			me:pose("cheer", 9)
			for i, a in party do
				a:face(V3(0, 0, 30))
				a:pose(if i % 2 == 1 then "raise" else "cheer", 8)
			end
			slam(film, "Gate cleared", C.accentHi, if spec.grade then tostring(spec.grade) else tostring(boss.name or ""), 0.76)
		end)
		local dGroup = fit(6.4, 40, 0.5)
		film:shot(t3, t3 + 2.4, function(k: number)
			local c = V3(0, 2.8, 4.5)
			return look(orbit(c, lerp(-18, 14, k), dGroup * lerp(1.1, 0.95, k), lerp(1.8, 1.2, k)), c + V3(0, 0.6, 0))
		end, 40, "linear")
		return t3 + 2.4
	end)
end

FightCine.Person = Person
FightCine.Monster = Monster
FightCine.kindFor = kindFor

return FightCine
