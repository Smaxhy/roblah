--[[
	THE SHAPES OF A BLOW (BitLeveling, client): what a hit, a cut, a guard and a broken floor look
	like, each with its own silhouette and its own order in time. Built on client/CombatFx's pools
	and the pictures client/FxTextures makes on this device; where those can't be made, the same
	beats in thin Neon (CombatFx.needles, coreFlash, shockRing).

	What makes a hit read, in the order it happens (seconds):
	  0      a white star, long along the blow, two frames, the biggest thing on screen
	  0.015  the same star in the blow's colour over a dark twin (the dark is what makes it bright)
	  0.02   by what struck it: a cut leaves its line, a blunt weapon splits wider, a point a cone
	  0.03   sparks thrown the way the blow went, never all round
	  0.05   a heavy one: a broken ring of force across the blow, smoke, the floor
	Then only what is left: smoke thinning, a crack cooling. Nothing gets brighter again.
	A light jab has the first three and is gone in a tenth of a second.

		BlowFx.struck(pos, o)      o = { dir, line (which way the cut ran), color, element, force
		                           (0..3), on (what it struck: MATTER), skin (its colour), kind = "cut" | "blunt" | "pierce" | "fist" | "claw" |
		                           "bolt", crit, mine, floor (its height), size }
		BlowFx.crescent(cf, o)     cf: looks along the blow as it lands, its up the axis the weapon
		                           turns about (so it runs from its right to its left). o =
		                           { radius, color, light, force, mirror, sweep, dur, follow, hit, path, blade }
		                           (path, blade: drawn by the blade as it passes, BlowFx.bladeHead)
		BlowFx.lance(from, to, o)  a thrust: a tapered line and the air opening at its end
		BlowFx.ground(at, o)       the floor split: cracks that glow and cool, slabs of the floor's
		                           own stone and colour heaved up and sinking back, dust
		BlowFx.guard(pos, toward, color, mine)      a blow turned on a guard: plates, sparks off sideways
		BlowFx.broken(pos, toward, o) / guardBreak  a guard broken, as its weapon breaks it: split,
		                                            shatter, burst
		BlowFx.parry(pos, toward, mine)
		BlowFx.felled(pos, o)      the last blow: { dir, color, rank, mine }
		BlowFx.surface(at) -> color, material, y    the floor under a point
		BlowFx.angle(dir) -> degrees                a sprite's rot that lays its x along dir on screen
]]
local Workspace = game:GetService("Workspace")

local BlowFx = {}

local CombatFx: any = nil
local function C(): any
	if CombatFx == nil then
		CombatFx = require((script.Parent :: any).CombatFx)
	end
	return CombatFx
end
-- the pieces every effect is made of (client/FxPieces), and this blow's look for them
local Pieces: any = nil
local function X(): any
	if Pieces == nil then
		local ok, m = pcall(function()
			return require((script.Parent :: any).FxPieces)
		end)
		Pieces = if ok and m then m else false
	end
	return Pieces or nil
end
local function lookOf(pos: Vector3, o: any, color: Color3?, floorY: number?): any
	local x = X()
	if not x then
		return nil
	end
	local el = if o.element ~= "physical" and o.element ~= "none" then o.element else nil
	return x.look({ at = pos, dir = o.dir, element = el, hue = if el then nil else color, burns = el == nil, me = o.mine == true, tier = 3, floor = floorY })
end
-- (tests hand it over)
function BlowFx.useCombatFx(m: any)
	CombatFx = m
end

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GOLD = Color3.fromRGB(255, 208, 98)
local V = Vector3.new

local function sprites(): any
	local F = C()
	return F._sprites and F._sprites()
end
-- the pictures these shapes need are there
local function drawn(S: any, name: string, kind: string?): boolean
	return S ~= nil and S.can ~= nil and S.can(name, kind)
end
local function ink(c: Color3, k: number?): Color3
	return c:Lerp(BLACK, k or 0.86)
end

function BlowFx.angle(dir: Vector3?): number
	if not dir or dir.Magnitude < 1e-3 then
		return 0
	end
	local a = 0
	pcall(function()
		local cam = Workspace.CurrentCamera.CFrame
		local x, y = dir:Dot(cam.RightVector), dir:Dot(cam.UpVector)
		if x * x + y * y > 1e-5 then
			a = -math.deg(math.atan2(y, x))
		end
	end)
	return a
end

-- the walking thing a part belongs to, if it is one's
local function bodyOf(inst: any): any
	local up = inst
	for _ = 1, 8 do
		if not up or up == Workspace then
			return nil
		end
		if up:IsA("Model") and up:FindFirstChildOfClass("Humanoid") then
			return up
		end
		up = up.Parent
	end
	return nil
end
BlowFx.bodyOf = bodyOf
local params: RaycastParams? = nil
-- (what only lies on a floor, or is no stuff at all: under it is stone, and that is what breaks. A carpet or a lit strip
-- torn up came out as white shards, brighter than the blow: client/FxFigure draws whatever is not firm as light)
local LAID = { Fabric = true, Carpet = true, Leather = true, Rubber = true, Cardboard = true, Foil = true, Neon = true, ForceField = true, SmoothPlastic = true, Plastic = true }
function BlowFx.surface(at: Vector3): (Color3, Enum.Material, number)
	local color, material, y = Color3.fromRGB(96, 92, 92), Enum.Material.Slate, at.Y
	pcall(function()
		if not params then
			local p = RaycastParams.new()
			p.FilterType = Enum.RaycastFilterType.Exclude
			params = p
		end
		local skip = {}
		for _, name in { "CombatFx", "WeaponFx", "SkillFx", "HunterFx" } do
			local f = Workspace:FindFirstChild(name)
			if f then
				table.insert(skip, f)
			end
		end
		local me = game:GetService("Players").LocalPlayer
		if me and me.Character then
			table.insert(skip, me.Character)
		end
		-- (somebody's body is no floor: a blow lands ON a monster, and its head was taken for the ground, so
		-- rings hung in the air and the stones came up in the monster's colour. Look past them)
		local hit: any = nil
		for _ = 1, 5 do
			(params :: any).FilterDescendantsInstances = skip
			hit = Workspace:Raycast(at + V(0, 3, 0), V(0, -14, 0), params)
			local body = hit and bodyOf(hit.Instance)
			if not body then
				break
			end
			hit = nil
			table.insert(skip, body)
		end
		if hit then
			y = hit.Position.Y
			material = hit.Material
			if hit.Instance == Workspace.Terrain then
				color = Workspace.Terrain:GetMaterialColor(hit.Material)
			else
				color = (hit.Instance :: any).Color
			end
			if LAID[material.Name] then
				material = Enum.Material.Slate
				color = Color3.fromRGB(104, 102, 106):Lerp(color, 0.25)
			elseif material == Enum.Material.Glass then
				material = Enum.Material.Ice
			end
		end
	end)
	return color, material, y
end

-- ── a hit ────────────────────────────────────────────────────────────────────────────
-- the accent an element leaves in a hit: one or two of its own shapes, never a second explosion
local function accent(S: any, pos: Vector3, el: string, color: Color3, R: number, dir: Vector3?, n: number)
	local F = C()
	local hot = F.bright(2.2)
	if el == "fire" then
		S.burst("tongue", pos, n, { dir = V(0, 1, 0), spread = 0.6, speed = { 3, 7 }, drag = 3, size = { { 0, R * 0.5 }, { 0.3, R * 1.1 }, { 1, R * 0.4 } }, sizeRange = { 0.7, 1.2 }, aspect = 0.8,
			lifeRange = { 0.18, 0.34 }, alpha = { { 0, 1 }, { 0.6, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.45), color1 = color:Lerp(Color3.fromRGB(150, 20, 0), 0.6), bright = hot })
	elseif el == "frost" or el == "ice" then
		S.burst("shard", pos, n + 1, { dir = dir, spread = 0.8, speed = { 7, 15 }, drag = 4, align = true, aspect = 0.42, size = { { 0, R * 0.8 }, { 1, R * 0.3 } }, sizeRange = { 0.6, 1.3 },
			lifeRange = { 0.22, 0.42 }, alpha = { { 0, 1 }, { 0.7, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.4), bright = F.bright(1.5) })
	elseif el == "lightning" then
		for _ = 1, math.max(1, n - 1) do
			local o = V(math.random() - 0.5, math.random() - 0.2, math.random() - 0.5).Unit * R * 1.7
			F.bolt(pos, pos + o, { color = color, width = 0.14, life = 0.14, jitter = 0.22 })
		end
	elseif el == "void" or el == "shadow" then
		S.emit("vortex", { at = pos, life = 0.26, size = { { 0, R * 2.4 }, { 1, R * 0.4 } }, alpha = { { 0, 0.9 }, { 1, 0.3 } }, color = color, spin = 500, bright = F.bright(1.6) })
	elseif el == "wind" then
		S.emit("swirl", { at = pos, life = 0.24, size = { { 0, R }, { 1, R * 2.6 } }, alpha = { { 0, 0.8 }, { 1, 0 } }, color = color, spin = 420, bright = F.bright(1.4) })
	elseif el == "venom" or el == "poison" or el == "water" then
		S.burst("drip", pos, n + 1, { dir = dir, spread = 0.9, speed = { 6, 12 }, drag = 1, accel = V(0, -40, 0), align = true, aspect = 0.7, size = { { 0, R * 0.34 }, { 1, R * 0.16 } }, lifeRange = { 0.25, 0.45 },
			alpha = { { 0, 1 }, { 1, 0 } }, color = color, bright = F.bright(1.4) })
	elseif el == "holy" then
		S.emit("star4", { at = pos, life = 0.22, size = { { 0, R * 1.2 }, { 0.3, R * 2.6 }, { 1, R * 0.4 } }, aspect = 0.7, alpha = { { 0, 1 }, { 1, 0 } }, color = color, bright = hot })
	elseif el == "life" then
		S.burst("leaf", pos, n + 1, { speed = { 4, 9 }, drag = 3, size = R * 0.4, lifeRange = { 0.3, 0.6 }, rot = "random", spin = { -300, 300 }, alpha = { { 0, 1 }, { 1, 0 } }, color = color, bright = F.bright(1.3) })
	end
end

-- WHAT EACH KIND OF WEAPON LEAVES WHERE IT LANDS. Told apart by outline alone: a line, a slant, a
-- broken ring, petals, a point of light, a dark that closes, a plate. c = { S, F, pos, R (size), f
-- (force), color, light, dir, rot, cutRot, life, low, floor }
local SHAPE: { [string]: (any) -> () } = {}
BlowFx.SHAPE = SHAPE
local NO_SPARKS = { petals = true, pages = true, collapse = true, shards = true, splash = true, swirl = true, rings = true }
local OWN_RING = { blunt = true, ripple = true, petals = true, collapse = true, hex = true, rings = true, splash = true, swirl = true }
local FADE = { { 0, 1 }, { 0.55, 0.9 }, { 1, 0 } }
local function ringOn(c: any, r0: number, r1: number, life: number, delay: number, color: Color3, alpha: number?)
	c.S.plane("shockring", { at = c.pos, normal = c.dir or V(0, 1, 0), faceCamera = true, delay = delay, life = life, size = { { 0, r0 }, { 0.45, r1 * 0.85 }, { 1, r1 } }, alpha = { { 0, alpha or 0.95 }, { 0.4, (alpha or 0.95) * 0.75 }, { 1, 0 } }, color = color, bright = c.F.bright(1.6), rot = math.random() * 360 })
end
-- a thrust: a hair of light clean through it, and the small hole it opened
SHAPE.pierce = function(c)
	local d = c.dir or V(0, 0, -1)
	local a = BlowFx.angle(d)
	c.S.emit("smear", { at = c.pos + d * c.R * 1.1, life = c.life, size = { { 0, c.R * 0.42 }, { 0.2, c.R * 0.6 }, { 1, c.R * 0.08 } }, aspect = 12, alpha = FADE, color = c.light, color1 = c.color, bright = c.F.bright(2.6), rot = a })
	ringOn(c, c.R * 0.5, c.R * 2.3, 0.18, 0.015, c.light)
	c.S.emit("star4", { at = c.pos, life = 0.09, size = { { 0, c.R * 0.6 }, { 1, c.R * 1.3 } }, aspect = 0.5, alpha = { { 0, 1 }, { 1, 0 } }, color = c.light, bright = c.F.bright(2), rot = a })
	if c.f >= 1.4 then
		c.S.plane("shockring", { at = c.pos + d * c.R * 1.4, normal = d, faceCamera = true, delay = 0.05, life = 0.18, size = { { 0, c.R * 0.3 }, { 1, c.R * 2.3 } }, alpha = { { 0, 0.8 }, { 1, 0 } }, color = c.color, bright = c.F.bright(1.4), rot = 0 })
	end
end
-- a blade: one slanted cut, thin at both ends, and its shadow a hair behind
SHAPE.cut = function(c)
	local L = c.R * 5.4
	if not c.low then
		c.S.emit("cut", { at = c.pos, delay = 0.012, life = c.life * 1.25, size = { { 0, L * 0.15 }, { 0.3, L * 0.23 }, { 1, L * 0.12 } }, aspect = 4.4, alpha = { { 0, 0.8 }, { 0.5, 0.65 }, { 1, 0 } }, color = ink(c.color), rot = c.cutRot + 3 })
	end
	c.S.emit("cut", { at = c.pos, life = c.life, size = { { 0, L * 0.12 }, { 0.22, L * 0.18 }, { 1, L * 0.025 } }, aspect = 5.4, alpha = { { 0, 1 }, { 0.65, 1 }, { 1, 0 } }, color = c.light, color1 = c.color, bright = c.F.bright(2.6), rot = c.cutRot })
	if c.f >= 1.6 then
		c.S.emit("cut", { at = c.pos, delay = 0.03, life = c.life, size = { { 0, L * 0.07 }, { 0.3, L * 0.13 }, { 1, L * 0.02 } }, aspect = 7, alpha = FADE, color = c.color, bright = c.F.bright(2), rot = c.cutRot - 9 })
	end
end
SHAPE.claw = function(c)
	c.S.emit("claws", { at = c.pos, life = 0.18, size = { { 0, c.R * 2.6 }, { 0.3, c.R * 3.6 }, { 1, c.R * 3.8 } }, alpha = FADE, color = c.light, color1 = c.color, bright = c.F.bright(2.4), rot = c.cutRot })
end
-- a hammer, a mace: the air cracks in a ring, chips and dust thrown back out of it
SHAPE.blunt = function(c)
	c.S.emit("fissure", { at = c.pos, delay = 0.01, life = c.life * 1.5, size = { { 0, c.R * 2 }, { 0.2, c.R * 3.6 }, { 1, c.R * 3.8 } }, alpha = { { 0, 1 }, { 0.5, 0.95 }, { 1, 0 } }, color = c.light, color1 = c.color, bright = c.F.bright(1.9), rot = math.random() * 360 })
	ringOn(c, c.R * 1.3, c.R * 4.3, 0.2 + c.f * 0.03, 0.02, c.light)
	if not c.low then
		c.S.burst("puff", c.pos, math.floor(2 + c.f * 1.6), { dir = c.dir and -c.dir + V(0, 0.4, 0) or V(0, 1, 0), spread = 0.95, speed = { 7, 13 }, drag = 5, size = { { 0, c.R * 0.35 }, { 0.3, c.R * 0.85 }, { 1, c.R * 1.1 } }, sizeRange = { 0.7, 1.15 }, lifeRange = { 0.26, 0.5 }, alpha = { { 0, 0.85 }, { 0.45, 0.55 }, { 1, 0 } }, color = Color3.fromRGB(140, 130, 122):Lerp(c.color, 0.14), rot = "random", spin = { -60, 60 }, dark = true })
	end
end
-- a fist: short, fat, close: a knuckle's ring and four stubs of force round it
SHAPE.fist = function(c)
	ringOn(c, c.R * 1.2, c.R * 3.4, 0.18, 0, c.light)
	for i = 0, 3 do
		c.S.emit("smear", { at = c.pos, life = c.life * 0.8, size = { { 0, c.R * 0.4 }, { 0.3, c.R * 0.6 }, { 1, c.R * 0.14 } }, aspect = 6.4 - (i % 2) * 2.2, alpha = FADE, color = if i % 2 == 0 then c.light else c.color, bright = c.F.bright(2), rot = c.rot + 45 * i })
	end
end
-- (Aegis) a hex plate stamped on it
SHAPE.hex = function(c)
	c.S.plane("hexplate", { at = c.pos, normal = c.dir or V(0, 1, 0), faceCamera = true, life = 0.2 + c.f * 0.03, size = { { 0, c.R * 0.7 }, { 0.35, c.R * 2.7 }, { 1, c.R * 3 } }, alpha = { { 0, 1 }, { 0.6, 0.85 }, { 1, 0 } }, color = c.light, bright = c.F.bright(2), rot = 30 })
	c.S.plane("hexplate", { at = c.pos, normal = c.dir or V(0, 1, 0), faceCamera = true, delay = 0.04, life = 0.22, size = { { 0, c.R }, { 1, c.R * 4.2 } }, alpha = { { 0, 0.6 }, { 1, 0 } }, color = c.color, bright = c.F.bright(1.5) })
end
-- a shield's face: ripples running out flat, one behind another
SHAPE.ripple = function(c)
	for i = 0, 2 do
		ringOn(c, c.R * 1.2, c.R * (3.2 + i * 1.1), 0.22, i * 0.035, if i == 0 then c.light else c.color, 0.95 - i * 0.22)
	end
end
-- a healer's: petals opening off it, a thin ring, no spark in it
SHAPE.petals = function(c)
	local d = c.dir or V(0, 0, -1)
	local x = d:Cross(V(0, 1, 0))
	x = if x.Magnitude > 1e-3 then x.Unit else V(1, 0, 0)
	local y = x:Cross(d)
	local n = if c.low then 5 else 8
	for i = 1, n do
		local a = i / n * 2 * math.pi
		local o = x * math.cos(a) + y * math.sin(a)
		c.S.emit("leaf", { at = c.pos + o * c.R * 0.3, vel = o * c.R * 7, drag = 6, life = 0.42, size = { { 0, c.R * 0.5 }, { 0.3, c.R * 0.95 }, { 1, c.R * 0.6 } }, alpha = FADE, color = c.light, color1 = c.color, bright = c.F.bright(1.5), rot = BlowFx.angle(o), spin = 40 })
	end
	ringOn(c, c.R * 0.6, c.R * 3, 0.3, 0.03, c.color, 0.7)
end
-- a staff, a wand: one point of light, four arms, that turns as it goes
SHAPE.star = function(c)
	c.S.emit("star4", { at = c.pos, life = c.life * 1.35, size = { { 0, c.R * 0.8 }, { 0.22, c.R * 2.7 }, { 1, c.R * 0.3 } }, alpha = FADE, color = c.light, color1 = c.color, bright = c.F.bright(2.2), rot = 0, spin = 120 })
	c.S.burst("star4", c.pos, if c.low then 3 else 6, { dir = c.dir and -c.dir, spread = 1, speed = { 6, 12 }, drag = 4, size = { { 0, c.R * 0.5 }, { 1, c.R * 0.1 } }, lifeRange = { 0.2, 0.36 }, alpha = { { 0, 1 }, { 1, 0 } }, color = c.color, bright = c.F.bright(1.9), rot = "random" })
end
-- an orb: it does not burst, it closes: the ring runs inward to a black point, then a wink
SHAPE.collapse = function(c)
	c.S.emit("vortex", { at = c.pos, life = 0.26, size = { { 0, c.R * 3.4 }, { 1, c.R * 0.5 } }, alpha = { { 0, 0.4 }, { 0.3, 1 }, { 1, 0.7 } }, color = c.color, bright = c.F.bright(1.7), spin = 620 })
	c.S.emit("ring", { at = c.pos, life = 0.24, size = { { 0, c.R * 4 }, { 1, c.R * 0.6 } }, alpha = { { 0, 0.3 }, { 0.5, 1 }, { 1, 1 } }, color = c.light, bright = c.F.bright(1.8) })
	c.S.emit("dot", { at = c.pos, life = 0.28, size = { { 0, c.R * 0.4 }, { 0.4, c.R * 1.5 }, { 1, 0.05 } }, alpha = { { 0, 1 }, { 1, 1 } }, color = Color3.fromRGB(10, 5, 18) })
	c.S.emit("star4", { at = c.pos, delay = 0.25, life = 0.12, size = { { 0, c.R * 0.6 }, { 0.3, c.R * 1.8 }, { 1, 0.1 } }, alpha = { { 0, 1 }, { 1, 0 } }, color = c.light, bright = c.F.bright(2) })
end
-- a book: a ring of signs that turns once and lets go of its motes
SHAPE.pages = function(c)
	c.S.emit("glyph_ring", { at = c.pos, life = 0.34, size = { { 0, c.R * 1.1 }, { 0.25, c.R * 3 }, { 1, c.R * 3.3 } }, alpha = FADE, color = c.light, color1 = c.color, bright = c.F.bright(1.7), spin = 260 })
	c.S.burst("dot", c.pos, if c.low then 5 else 12, { dir = V(0, 1, 0), spread = 0.8, speed = { 3, 8 }, drag = 2, accel = V(0, 3, 0), size = { { 0, c.R * 0.2 }, { 1, 0.04 } }, lifeRange = { 0.35, 0.7 }, alpha = { { 0, 1 }, { 1, 0 } }, color = c.color, bright = c.F.bright(1.9) })
end
-- a bell, a harp, a cry: rings one inside another, each thinner
SHAPE.rings = function(c)
	for i = 0, 2 do
		c.S.emit("shockring", { at = c.pos, delay = i * 0.055, life = 0.26, size = { { 0, c.R * 0.7 }, { 1, c.R * (2.6 + i * 0.7) } }, alpha = { { 0, 0.95 - i * 0.25 }, { 1, 0 } }, color = if i == 0 then c.light else c.color, bright = c.F.bright(1.6), rot = i * 120 })
	end
end
SHAPE.swirl = function(c)
	for i = 0, 1 do
		c.S.emit("swirl", { at = c.pos, delay = i * 0.04, life = 0.28, size = { { 0, c.R }, { 1, c.R * (3 + i) } }, alpha = { { 0, 0.95 }, { 0.5, 0.6 }, { 1, 0 } }, color = if i == 0 then c.light else c.color, bright = c.F.bright(1.5), rot = i * 150, spin = 560 })
	end
end
-- the elements' own, for skills (client/MoveBeats)
SHAPE.flame = function(c)
	c.S.emit("burst", { at = c.pos, life = c.life, size = { { 0, c.R * 1.5 }, { 0.3, c.R * 2.9 }, { 1, c.R * 3.1 } }, alpha = FADE, color = c.light, color1 = c.color, bright = c.F.bright(2), rot = math.random() * 360 })
end
SHAPE.spark = function(c)
	c.S.emit("arc", { at = c.pos, life = 0.09, size = c.R * 3, alpha = { { 0, 1 }, { 1, 0.3 } }, color = c.light, bright = c.F.bright(2.2), rot = math.random() * 360 })
	c.S.emit("arc", { at = c.pos, delay = 0.07, life = 0.09, size = c.R * 3.8, alpha = { { 0, 1 }, { 1, 0 } }, color = c.color, bright = c.F.bright(1.9), rot = math.random() * 360 })
end
SHAPE.shards = function(c)
	local n = if c.low then 5 else 9
	for i = 1, n do
		local a = c.rot + i / n * 360
		c.S.emit("shard", { at = c.pos, life = c.life * 1.3, size = { { 0, c.R * 0.8 }, { 0.25, c.R * (1.5 + (i % 3) * 0.5) }, { 1, c.R * 0.6 } }, aspect = 0.3, alpha = FADE, color = if i % 2 == 0 then c.light else c.color, bright = c.F.bright(1.5), rot = a })
	end
end
SHAPE.splash = function(c)
	c.S.emit("bubble", { at = c.pos, life = 0.22, size = { { 0, c.R }, { 1, c.R * 3.2 } }, alpha = { { 0, 0.95 }, { 1, 0 } }, color = c.light, bright = c.F.bright(1.4) })
	c.S.burst("drip", c.pos, if c.low then 4 else 8, { dir = V(0, 1, 0), spread = 0.9, speed = { 8, 16 }, drag = 1, accel = V(0, -44, 0), align = true, aspect = 0.6, size = { { 0, c.R * 0.4 }, { 1, c.R * 0.16 } }, lifeRange = { 0.25, 0.45 }, alpha = { { 0, 1 }, { 1, 0 } }, color = c.color, bright = c.F.bright(1.4) })
end
SHAPE.ray = function(c)
	c.S.emit("star4", { at = c.pos, life = c.life * 1.4, size = { { 0, c.R }, { 0.2, c.R * 3.6 }, { 1, c.R * 0.3 } }, aspect = 0.34, alpha = FADE, color = c.light, bright = c.F.bright(2.2) })
end
SHAPE.bolt = SHAPE.star

-- what comes off the thing that was struck (HitSfx.surfaceOf names it): only metal throws a full
-- fan of sparks, the rest throw bits of themselves
local M_ = Enum.Material
local MATTER: { [string]: any } = {
	metal = { sparks = 1.25 },
	stone = { sparks = 0.45, color = Color3.fromRGB(134, 130, 126), n = 5, material = M_.Slate, size = 0.26 },
	shell = { sparks = 0.35, color = Color3.fromRGB(74, 58, 46), n = 4, size = 0.22, long = 1.6 },
	bone = { sparks = 0.3, color = Color3.fromRGB(214, 206, 184), n = 4, size = 0.15, long = 2.6 },
	wood = { sparks = 0.15, color = Color3.fromRGB(126, 92, 58), n = 5, material = M_.Wood, size = 0.13, long = 4 },
	ice = { sparks = 0.35, color = Color3.fromRGB(186, 226, 246), n = 5, material = M_.Ice, size = 0.2, long = 2 },
	slime = { sparks = 0.1, n = 6, size = 0.3, drop = true },
	ghost = { sparks = 0.3, puff = Color3.fromRGB(150, 164, 196) },
	hide = { sparks = 0.4, puff = Color3.fromRGB(120, 106, 90) },
	flesh = { sparks = 0.45 },
}
BlowFx.MATTER = MATTER
local function matter(S: any, F: any, pos: Vector3, on: any, own: Color3?, dir: Vector3?, f: number, k: number, low: boolean): number
	local m = MATTER[on]
	if not m then
		return 1
	end
	if m.n and k > 0.4 then
		F.chips(pos, math.max(2, math.floor(m.n * (0.6 + f * 0.35) * (if low then 0.5 else 1))), own or m.color or Color3.fromRGB(120, 200, 130), { dir = dir, material = m.material, long = m.long, size = m.size * (1.2 + f * 0.25), drop = m.drop })
	elseif m.puff and S and not low and k > 0.4 then
		S.burst("puff", pos, 2, { dir = dir, spread = 0.6, speed = { 4, 8 }, drag = 5, size = { { 0, 0.5 + f * 0.2 }, { 1, 1.1 + f * 0.4 } }, lifeRange = { 0.25, 0.4 }, alpha = { { 0, 0.6 }, { 0.5, 0.4 }, { 1, 0 } }, color = m.puff, rot = "random", dark = true })
	end
	return m.sparks
end

function BlowFx.struck(pos: Vector3, o: any?): boolean
	o = o or {}
	local F = C()
	local k = F.share(pos)
	if k <= 0 then
		return false
	end
	local S = sprites()
	local q = F.quality()
	local f = math.clamp(tonumber(o.force) or 1, 0, 3)
	local color = o.color or F.palette(o.element).core
	local el = o.element or "physical"
	local dir = if typeof(o.dir) == "Vector3" and o.dir.Magnitude > 0.05 then o.dir.Unit else nil
	local kind = o.kind or "blunt"
	-- (your own basic blows are seen from ten to fourteen studs away: under this a light one was a speck)
	local R = (if o.blow then 1.3 + f * 0.56 else 0.72 + f * 0.66) * (o.size or 1)
	local floorY = o.floor or (if F and F.floorAt then F.floorAt(pos) else pos.Y - 2.6)
	local crit = o.crit == true
	if crit then
		color = GOLD:Lerp(color, 0.25)
	end
	local rot = BlowFx.angle(dir) + (math.random() - 0.5) * 24
	local cutRot = BlowFx.angle(if typeof(o.line) == "Vector3" then o.line else dir)

	local flying = matter(if drawn(S, "hitstar") then S else nil, F, pos, o.on, o.skin, dir, f, k, q.low)
	if not drawn(S, "hitstar") then
		-- (no pictures on this device: the same beats in Neon)
		F.coreFlash(pos, color, (0.5 + f * 0.28), 0.08 + f * 0.025)
		F.needles(pos, WHITE:Lerp(color, 0.4), math.max(2, math.floor((3 + f * 2.4) * k * flying)), { dir = dir, spread = if dir then 0.42 else 1, len = 0.9 + f * 0.5, speed = 4 + f * 2, width = 0.07 + f * 0.03, dur = 0.14 + f * 0.04, gravity = 0.8 })
		if f >= 1.2 or crit then
			F.shockRing(pos, WHITE:Lerp(color, 0.4), 1.4 + f, { dur = 0.2 + f * 0.03, width = 0.12 + f * 0.05, thick = 0.05, segs = 12, normal = dir, delay = 0.04 })
		end
		if crit then
			F.needles(pos, GOLD, 5, { len = 1.7, speed = 5, width = 0.1, dur = 0.2 })
		end
		if f >= 1.9 and pos.Y - floorY < 5 then
			BlowFx.ground(V(pos.X, floorY, pos.Z), { radius = 1.6 + f, color = color, light = true })
		end
		return true
	end

	-- 1. contact: white for two frames, small, right where it touched; a heavy one has the long thin
	-- rays every big blow has
	local P = lookOf(pos, o, color, floorY)
	if P and f >= 1.2 then
		X().core(P, pos, R * (0.8 + f * 0.2), { rays = 0.58 })
	elseif k > 0.5 then -- (in a crowd of blows the shape alone says it)
		S.emit("dot", { at = pos, life = 0.045 + f * 0.006, size = { { 0, R * 1.15 }, { 1, R * 0.7 } }, alpha = { { 0, 1 }, { 0.7, 1 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.08), bright = F.bright(2) })
	end
	-- 2. what struck it: a shape of its own for each kind of weapon, in its colour
	local life = 0.13 + f * 0.03
	local shape = SHAPE[o.shape or kind] or SHAPE.blunt
	shape({ S = S, F = F, pos = pos, R = R, f = f, color = color, light = WHITE:Lerp(color, 0.5), dir = dir, rot = rot, cutRot = cutRot, life = life, low = q.low, floor = floorY })
	-- 3. a crit, and only a crit: the gold star over its own dark, a second line across
	if crit then
		local L = R * 6
		if not q.low then
			S.emit("hitstar", { at = pos, delay = 0.012, life = life * 1.2, size = { { 0, R * 2.4 }, { 0.35, R * 3.5 }, { 1, R * 3.7 } }, alpha = { { 0, 0.75 }, { 0.55, 0.6 }, { 1, 0 } }, color = ink(color), rot = rot + 4 })
		end
		S.emit("hitstar", { at = pos, delay = 0.016, life = life * 1.05, size = { { 0, R * 2 }, { 0.35, R * 3 }, { 1, R * 2.8 } }, alpha = { { 0, 1 }, { 0.5, 0.95 }, { 1, 0 } }, color = WHITE:Lerp(GOLD, 0.6), color1 = GOLD, bright = F.bright(2.3), rot = rot + 4 })
		for c = 0, 1 do
			S.emit("cut", { at = pos, delay = c * 0.035, life = 0.17, size = { { 0, L * 0.12 }, { 0.25, L * 0.18 }, { 1, L * 0.04 } }, aspect = 4.6, alpha = { { 0, 1 }, { 0.6, 1 }, { 1, 0 } }, color = if c == 0 then WHITE:Lerp(GOLD, 0.35) else GOLD, bright = F.bright(3), rot = cutRot + c * 68 })
		end
	end
	if crit and not q.low then
		S.emit("speedlines", { at = pos, delay = 0.01, life = 0.15, size = { { 0, R * 5.6 }, { 1, R * 3.8 } }, alpha = { { 0, 0.95 }, { 0.6, 0.7 }, { 1, 0 } }, color = GOLD:Lerp(WHITE, 0.3), bright = F.bright(1.8), rot = math.random() * 360 })
	end
	-- 4. sparks, the way it went
	if NO_SPARKS[o.shape or kind] then
		-- (petals, pages and a dark that closes throw no sparks)
	elseif P then
		X().sparks(P, pos, 1.5 + f * 1.25, { dir = dir, spread = if dir then (if kind == "pierce" then 18 else 30) else nil, n = (4 + f * f * 5) * k * P.q * flying })
	else
		F.sparkSpray(pos, color, math.max(2, math.floor((3 + f * 4) * k * flying * (if q.low then 0.5 elseif o.mine then 1 else 0.7))), { dir = dir, spread = if dir then (if kind == "pierce" then 0.22 else 0.42) else 1, speed = 15 + f * 6, len = 0.75 + f * 0.22, floor = floorY + 0.1, life = 0.8 + f * 0.12 })
	end
	if el ~= "physical" and el ~= "none" then
		F.later(0.03, function()
			accent(S, pos, el, color, R, dir, if q.low then 1 else math.floor(1.4 + f * 0.9))
		end)
	end
	-- 5. a heavy one: the ring across the blow, its smoke, the floor under it
	-- (a cut opens a line, not a ring: only the heaviest push the air as well)
	if (crit or f >= (if kind == "cut" or kind == "claw" or kind == "pierce" then 2.1 else 1.5)) and not OWN_RING[o.shape or kind] then
		if P then
			X().ring(P, pos, R * 1.9, { up = true, normal = dir or V(0, 1, 0), lift = 0, t0 = 0.035, life = 0.26 + f * 0.04 })
		end
	end
	if f >= 1.2 then
		if not q.low and k > 0.5 then
			S.burst("puff", pos, math.floor(1 + f), { dir = dir, spread = 0.7, speed = { 6, 12 }, drag = 5.5, size = { { 0, R * 0.5 }, { 0.3, R * 1.05 }, { 1, R * 1.3 } }, sizeRange = { 0.7, 1.15 }, lifeRange = { 0.3, 0.52 }, delay = 0.04,
				alpha = { { 0, 0.85 }, { 0.45, 0.6 }, { 1, 0 } }, color = Color3.fromRGB(128, 122, 124):Lerp(color, 0.16), rot = "random", spin = { -60, 60 }, dark = true })
		end
	end
	if f >= 1.9 and pos.Y - floorY < 5.5 then
		F.later(0.05, function()
			BlowFx.ground(V(pos.X, floorY, pos.Z), { radius = 1.5 + f * 1.05, color = color, element = o.element, mine = o.mine, light = f < 2.5, dir = dir })
		end)
	end
	-- 6. the end of a string: its light behind it, the last to go
	if P and f >= 2.4 then
		X().shafts(P, pos, 2 + f, { alpha = 0.45, life = 0.6 })
	end
	return true
end

-- how much of a swing's arc is drawn at a time: none until the weapon reaches its start, half as it
-- lands (the arc's middle is where it lands), the rest as it follows through. `hit`: seconds until it
-- lands; `k`: how far round the weapon comes, against the arc's own length
function BlowFx.headAt(hit: number, k: number): (number) -> number
	return function(age: number): number
		if age < hit then
			local e = age / hit
			return math.max(0, 0.5 - k * (1 - e * e))
		end
		local u = math.clamp((age - hit) / math.max(0.03, hit * 0.6), 0, 1)
		return 0.5 + 0.5 * (1 - (1 - u) * (1 - u))
	end
end

-- the same, read off the weapon itself: `blade()` is the way it points now, `cf` the arc's own frame
-- (ahead: where it is as it lands; up: what it turns round), `span` its length in degrees. The arc
-- is never drawn past the blade, so it can't lead it; where the blade stops, it stops.
function BlowFx.bladeHead(cf: CFrame, span: number, hit: number, k: number, blade: () -> Vector3?): (number) -> number
	local n, ahead = cf.UpVector, cf.LookVector
	local side = n:Cross(ahead)
	local plan = BlowFx.headAt(hit, k)
	local most, turn, seen = 0, nil :: number?, false
	return function(age: number): number
		local d = blade()
		if not d then
			-- (put away, or gone)
			return if seen then most else plan(age)
		end
		local x, y = d:Dot(ahead), d:Dot(side)
		if x * x + y * y < 0.02 then
			return most
		end
		local a = math.deg(math.atan2(y, x))
		-- (the first look: on its way in it is behind where it will land, however far round)
		local was = turn or (if age < hit then -k * span * 0.5 else 0)
		while a - was > 180 do
			a -= 360
		end
		while a - was < -180 do
			a += 360
		end
		turn, seen = a, true
		most = math.max(most, math.clamp(0.5 + a / span, 0, 1))
		return most
	end
end

-- ── a swing's crescent ─────────────────────────────────────────────────────────────────
function BlowFx.crescent(cf: CFrame, o: any?): boolean
	o = o or {}
	local F = C()
	if F.share(cf.Position) <= 0 then
		return false
	end
	local S = sprites()
	local q = F.quality()
	local f = math.clamp(tonumber(o.force) or 1, 0, 3)
	local r = o.radius or 4
	local color = o.color or WHITE
	local light = o.light or WHITE:Lerp(color, 0.3)
	local sweep = math.max(0.035, o.sweep or 0.06)
	local dur = o.dur or (0.15 + f * 0.035)
	local mirror = o.mirror == true
	-- (o.path: how far round the weapon comes to where it lands, against this arc: drawn as it passes)
	local headAt = if o.path and o.blade then BlowFx.bladeHead(cf, o.span or 168, sweep, o.path, o.blade) elseif o.path then BlowFx.headAt(sweep, o.path) else nil
	if headAt then
		dur += sweep * 0.5
	end
	-- the arc's edge as a thin ribbon that turns with the view (a crescent seen edge-on is a line)
	-- (our picture isn't there: its stand-in is a ribbon already, and two never lie quite the same)
	local pic = drawn(S, "crescent", "plane")
	local whole = pic and S.built ~= nil and S.built("crescent")
	local from = o.follow and o.follow.CFrame.Position
	local function gone(): Vector3
		local d = if o.follow and o.follow.Parent then o.follow.CFrame.Position - from else Vector3.zero
		return if d.Magnitude < 18 then d else Vector3.zero
	end
	if whole or not pic then
		F.slashArc(if mirror then cf else cf * CFrame.Angles(0, 0, math.pi), { radius = r, span = o.span or 168, width = (o.width or 0.5) * (0.7 + f * 0.18), color = color, core = light, dur = dur, sweep = if headAt then sweep * 1.6 else sweep, headAt = headAt, plane = false, follow = o.follow })
	end
	if not pic then
		return true
	end
	-- the picture: its circle's middle on cf, 0.30 of its half below the picture's middle
	local L = 2 * r / 0.95
	local n = cf.UpVector
	pcall(function()
		if (Workspace.CurrentCamera.CFrame.Position - cf.Position):Dot(n) < 0 then
			n = -n
		end
	end)
	-- (its thick end where the blow ends: from the right to the left for a right-handed cut)
	local ends = if mirror then cf.RightVector else -cf.RightVector
	local tex = if cf.LookVector:Cross(n):Dot(ends) > 0 then "crescent" else "crescent_l"
	local function lay(k: number, life: number, c: Color3, alpha: any, br: number?, lift: number, delay: number?)
		S.plane(tex, { follow = if from then gone else nil, at = cf.Position, normal = n, up = cf.LookVector, offset = 0.15, size = { { 0, L * k }, { 1, L * k * 1.05 } }, life = life, wipe = if headAt then sweep * 1.6 else sweep, headAt = headAt, wipeBack = tex == "crescent_l", delay = delay, alpha = alpha, color = c, bright = br, lift = lift })
	end
	if not q.low then
		lay(1.1, dur * 1.25, ink(color, 0.86), { { 0, 0.85 }, { 0.6, 0.62 }, { 1, 0 } }, nil, -0.02) -- (its dark: against a pale foe it is what shows the light)
	end
	lay(1, dur * 1.05, color, { { 0, 1 }, { 0.6, 0.9 }, { 1, 0 } }, F.bright(2), 0.01)
	lay(0.985, dur * 0.7, light, { { 0, 1 }, { 0.5, 0.8 }, { 1, 0 } }, F.bright(3), 0.03)
	if f >= 1.7 and not q.low and whole then
		lay(1.14, dur * 1.35, color, { { 0, 0.55 }, { 1, 0 } }, F.bright(1.3), 0, 0.03) -- (a heavy blow drags the air)
	end
	if o.echo and not q.low then
		lay(1.3, dur * 1.5, color, { { 0, 0.6 * o.echo }, { 0.4, 0.45 * o.echo }, { 1, 0 } }, F.bright(1.6), 0, 0.045) -- (and the wind of it goes on)
	end
	-- sparks off the end of it, the way it was going
	F.later(sweep * (if headAt then 1.3 else 0.9), function()
		local at = cf.Position + (ends * 0.86 + cf.LookVector * 0.5) * r
		F.sparkSpray(at, color, if q.low then 1 else math.floor(2 + f * 2), { dir = ends * 0.8 - cf.LookVector * 0.4, spread = 0.35, speed = 14 + f * 4, len = 0.7 + f * 0.15, life = 0.7 })
	end)
	return true
end

-- ── a thrust ──────────────────────────────────────────────────────────────────────────
function BlowFx.lance(from: Vector3, to: Vector3, o: any?): boolean
	o = o or {}
	local F = C()
	if F.share(from) <= 0 or (to - from).Magnitude < 0.2 then
		return false
	end
	local S = sprites()
	local f = math.clamp(tonumber(o.force) or 1, 0, 3)
	local color = o.color or WHITE
	local dir = (to - from).Unit
	local w = o.width or (0.28 + f * 0.12)
	F.streak(from, to, color, w, o.dur or 0.15)
	if not drawn(S, "smear") then
		return true
	end
	local mid = from:Lerp(to, 0.62)
	local L = (to - from).Magnitude
	S.emit("smear", { at = mid, life = 0.1 + f * 0.015, size = { { 0, L * 0.2 }, { 1, L * 0.07 } }, aspect = 4.4, alpha = { { 0, 0.95 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.35), bright = F.bright(2.4), rot = BlowFx.angle(dir) })
	-- the air opening where the point goes through it
	local R = 0.8 + f * 0.5
	S.plane("shockring", { at = to, normal = dir, faceCamera = true, delay = 0.02, life = 0.17 + f * 0.02, size = { { 0, R }, { 0.4, R * 2.3 }, { 1, R * 2.8 } }, alpha = { { 0, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.4), bright = F.bright(1.7), rot = math.random() * 360 })
	if f >= 1.6 then
		S.plane("shockring", { at = from:Lerp(to, 0.6), normal = dir, faceCamera = true, delay = 0.045, life = 0.2, size = { { 0, R * 0.8 }, { 0.4, R * 1.6 }, { 1, R * 1.9 } }, alpha = { { 0, 0.7 }, { 1, 0 } }, color = color, bright = F.bright(1.3), rot = math.random() * 360 })
	end
	return true
end

-- ── the floor ─────────────────────────────────────────────────────────────────────────
-- o: { radius, color (what glows in the cracks; nil: nothing), light = true (a small one),
--      life, element, mine, dir (heaved the way it went) }
function BlowFx.ground(at: Vector3, o: any?): boolean
	o = o or {}
	local F = C()
	local k = F.share(at)
	if k <= 0 then
		return false
	end
	local R = o.radius or 4
	local _, _, y = BlowFx.surface(at)
	local P = lookOf(V(at.X, y, at.Z), { element = o.element, dir = o.dir, mine = o.mine ~= false }, o.color or Color3.fromRGB(255, 190, 120), y)
	if not P then
		return false
	end
	local g = V(at.X, y, at.Z)
	X().ground(P, g, R, { dir = o.dir, n = if o.light then 0.55 else 0.9, life = o.life })
	X().mark(P, g, R * 0.8, o.life or (1.5 + R * 0.12), { embers = not o.light })
	X().dust(P, g, R, { n = if o.light then 3 else 6 })
	if o.color and not o.light then
		X().cool(P, g, R * 0.6, 0.7)
		X().ring(P, g, R * 1.1)
	end
	return true
end

-- ── guards ────────────────────────────────────────────────────────────────────────────
local function plates(S: any, at: Vector3, face: Vector3, color: Color3, n: number, size: number, life: number, burst: number)
	local F = C()
	local right = face:Cross(V(0, 1, 0))
	right = if right.Magnitude > 1e-3 then right.Unit else V(1, 0, 0)
	local up = right:Cross(face).Unit
	for i = 1, n do
		local a = i / math.max(1, n - 1) * 6.283
		local off = if i == n then V(0, 0, 0) else (right * math.cos(a) + up * math.sin(a)) * size * 0.88
		if burst > 0 then
			-- (broken: each plate thrown out, turning, falling)
			S.emit("hexplate", { at = at + off * 0.7, vel = off.Unit * burst * (0.6 + math.random() * 0.7) - face * burst * 0.4, drag = 1.6, accel = V(0, -22, 0), life = life * (0.7 + math.random() * 0.5), size = { { 0, size }, { 1, size * 0.45 } }, alpha = { { 0, 1 }, { 0.6, 0.8 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.45), color1 = color, bright = F.bright(2), rot = math.random() * 360, spin = (math.random() - 0.5) * 900 })
		else
			S.plane("hexplate", { at = at + off, normal = face, faceCamera = true, up = up, delay = (off.Magnitude) * 0.012, life = life, size = { { 0, size * 0.8 }, { 0.2, size }, { 1, size * 1.04 } }, alpha = { { 0, 1 }, { 0.35, 0.8 }, { 1, 0 } }, color = if i == n then WHITE:Lerp(color, 0.3) else color, bright = F.bright(if i == n then 2.6 else 1.7) })
		end
	end
end
function BlowFx.guard(pos: Vector3, toward: Vector3?, color: Color3?, mine: boolean?): boolean
	local F = C()
	if F.share(pos) <= 0 then
		return false
	end
	local S = sprites()
	local c = color or Color3.fromRGB(120, 180, 255)
	local face = if toward and toward.Magnitude > 0.05 then toward.Unit else V(0, 0, -1)
	local at = pos + face * 1.7
	local side = face:Cross(V(0, 1, 0))
	-- (turned aside: sparks go off to both sides, not back)
	F.sparkSpray(at, Color3.fromRGB(255, 226, 170), if mine then 6 else 4, { dir = side + V(0, 0.3, 0), spread = 0.4, speed = 17, len = 0.8 })
	F.sparkSpray(at, Color3.fromRGB(255, 226, 170), if mine then 6 else 4, { dir = -side + V(0, 0.3, 0), spread = 0.4, speed = 17, len = 0.8 })
	if drawn(S, "hexplate", "plane") then
		plates(S, at, face, c, if F.quality().low then 1 else 4, 1.7, 0.24, 0)
		S.emit("hitstar", { at = at, life = 0.07, size = { { 0, 1.6 }, { 1, 2.4 } }, alpha = { { 0, 1 }, { 1, 0.2 } }, color = WHITE, bright = F.bright(3.4), rot = math.random() * 360 })
		return true
	end
	F.shockRing(at, c, 1.8, { dur = 0.2, width = 0.22, thick = 0.05, segs = 6, normal = face })
	F.coreFlash(at, c, 0.7, 0.1)
	return true
end
-- A GUARD BROKEN, in the shape of what broke it. o = { kind, color, k (size: 1 is a man's), held }:
--   split    a blade: one gash across, and the plate's two halves sliding off it
--   shatter  a hammer, a fist, a shield: a web of cracks where it struck, and chips flying
--   burst    a staff, a bow, a bell: a sign struck in light, its points going out
-- White only for its first two frames; no lines across the fighters.
function BlowFx.broken(pos: Vector3, toward: Vector3?, o: any?): boolean
	o = o or {}
	local F = C()
	if F.share(pos) <= 0 then
		return false
	end
	local S = sprites()
	local low = F.quality().low
	local k = o.k or 1
	local c = o.color or Color3.fromRGB(255, 196, 92)
	local face = if toward and toward.Magnitude > 0.05 then toward.Unit else V(0, 0, 1)
	local at = pos + face * 0.4
	local right = face:Cross(V(0, 1, 0))
	right = if right.Magnitude > 1e-3 then right.Unit else V(1, 0, 0)
	local up = V(0, 1, 0)
	local dark = c:Lerp(BLACK, 0.35)
	if drawn(S, "hitstar") then
		S.emit("hitstar", { at = at, life = 0.034, size = 1.7 * k, alpha = { { 0, 1 }, { 1, 0.9 } }, color = WHITE, bright = F.bright(2.4), rot = math.random() * 360 })
	end
	local kind = o.kind or "split"
	if kind == "split" then
		local gash = (right * 0.86 + up * 0.5).Unit
		local off = (up * 0.86 - right * 0.5).Unit
		if drawn(S, "cut") then
			S.emit("cut", { at = at, life = 0.2, size = { { 0, 0.16 * k }, { 0.2, 0.42 * k }, { 1, 0.04 } }, aspect = 7.5, alpha = { { 0, 1 }, { 0.5, 0.9 }, { 1, 0 } }, color = c, bright = F.bright(2.2), rot = BlowFx.angle(gash) })
		else
			F.streak(at + gash * 1.5 * k, at - gash * 1.5 * k, c, 0.14 * k, 0.16)
		end
		if drawn(S, "hexplate") then
			for i = -1, 1, 2 do
				S.emit("hexplate", { at = at + off * 0.42 * k * i, vel = off * 7 * k * i + gash * 2 * i, drag = 4.5, accel = V(0, -9, 0), life = 0.4, size = { { 0, 1.15 * k }, { 1, 0.95 * k } }, aspect = 0.62, alpha = { { 0, 0.95 }, { 0.5, 0.7 }, { 1, 0 } }, color = c, color1 = dark, bright = F.bright(1.5), rot = BlowFx.angle(gash), spin = 50 * i })
			end
		end
		F.sparkSpray(at, c, if low then 2 else 5, { dir = gash, spread = 0.35, speed = 13 * k, len = 0.55, life = 0.6 })
	elseif kind == "shatter" then
		if drawn(S, "fissure", "plane") then
			S.plane("fissure", { at = at, normal = face, faceCamera = true, life = 0.26, size = { { 0, 1.2 * k }, { 0.2, 2.7 * k }, { 1, 2.9 * k } }, alpha = { { 0, 1 }, { 0.5, 0.8 }, { 1, 0 } }, color = c, color1 = dark, bright = F.bright(2), rot = math.random() * 360 })
		end
		local n = if low then 3 else 7
		for i = 1, n do
			local a = (i + math.random() * 0.6) / n * 6.283
			local out = right * math.cos(a) + up * math.sin(a)
			if drawn(S, "hexplate") then
				S.emit("hexplate", { at = at + out * 0.5 * k, vel = out * (8 + math.random() * 6) * k - face * 3, drag = 2.4, accel = V(0, -30, 0), life = 0.34 + math.random() * 0.2, size = { { 0, (0.4 + math.random() * 0.35) * k }, { 1, 0.2 * k } }, alpha = { { 0, 1 }, { 0.6, 0.85 }, { 1, 0 } }, color = c, color1 = dark, bright = F.bright(1.5), rot = math.random() * 360, spin = (math.random() - 0.5) * 1100 })
			end
		end
		F.debris(at, if low then 2 else 4, dark, 3.4 * k, 0.32 * k)
	else
		if drawn(S, "star4") then
			S.emit("star4", { at = at, life = 0.26, size = { { 0, 0.7 * k }, { 0.25, 2.7 * k }, { 1, 0.3 } }, alpha = { { 0, 1 }, { 0.5, 0.9 }, { 1, 0 } }, color = c, bright = F.bright(2.4), rot = 45, spin = 90 })
		end
		if drawn(S, "ring", "plane") then
			S.plane("ring", { at = at, normal = face, faceCamera = true, life = 0.28, size = { { 0, 0.9 * k }, { 0.4, 2.9 * k }, { 1, 3.3 * k } }, alpha = { { 0, 1 }, { 0.5, 0.7 }, { 1, 0 } }, color = c, bright = F.bright(1.8), rot = 0 })
		else
			F.shockRing(at, c, 1.6 * k, { dur = 0.26, width = 0.14, thick = 0.05, segs = 12, normal = face })
		end
		local n = if low then 3 else 6
		for i = 1, n do
			local a = i / n * 6.283
			local out = right * math.cos(a) + up * math.sin(a)
			if S then
				S.emit("dot", { at = at + out * 1.1 * k, vel = out * 9 * k, drag = 5, life = 0.34, size = { { 0, 0.42 * k }, { 1, 0.08 } }, alpha = { { 0, 1 }, { 1, 0 } }, color = c, bright = F.bright(2) })
			end
		end
	end
	return true
end
-- (a boss's guard: the same, as big as it is, with the light it gives off)
function BlowFx.guardBreak(pos: Vector3, toward: Vector3?, color: Color3?, kind: string?): boolean
	local F = C()
	if not BlowFx.broken(pos, toward, { color = color, kind = kind or "shatter", k = 1.7 }) then
		return false
	end
	F.light(pos, color or GOLD, 11, 6, 22, 0.35)
	return true
end
function BlowFx.parry(pos: Vector3, toward: Vector3?, mine: boolean?): boolean
	local F = C()
	if F.share(pos) <= 0 then
		return false
	end
	local S = sprites()
	local face = if toward and toward.Magnitude > 0.05 then toward.Unit else V(0, 0, -1)
	local at = pos + face * 1.8
	if drawn(S, "star4") then
		S.emit("star4", { at = at, life = 0.32, size = { { 0, 1.5 }, { 0.14, 6.4 }, { 1, 0.6 } }, aspect = 0.62, alpha = { { 0, 1 }, { 0.6, 1 }, { 1, 0 } }, color = WHITE:Lerp(GOLD, 0.25), bright = F.bright(3.4), rot = 45, spin = 60 })
		S.emit("cut", { at = at, delay = 0.02, life = 0.2, size = { { 0, 0.5 }, { 0.2, 1.1 }, { 1, 0.12 } }, aspect = 8, alpha = { { 0, 1 }, { 1, 0 } }, color = WHITE, bright = F.bright(3), rot = BlowFx.angle(face:Cross(V(0, 1, 0))) - 24 })
		S.plane("shockring", { at = at, normal = face, faceCamera = true, delay = 0.03, life = 0.34, size = { { 0, 2 }, { 0.35, 8 }, { 1, 9.6 } }, alpha = { { 0, 1 }, { 0.4, 0.75 }, { 1, 0 } }, color = GOLD, bright = F.bright(2), rot = math.random() * 360 })
		if not F.quality().low then
			S.emit("speedlines", { at = at, life = 0.22, size = { { 0, 14 }, { 1, 10 } }, alpha = { { 0, 0.9 }, { 1, 0 } }, color = GOLD:Lerp(WHITE, 0.4), bright = F.bright(1.6), rot = math.random() * 360 })
		end
	else
		F.coreFlash(at, GOLD, 1.3, 0.14)
		F.shockRing(at, GOLD, 4, { dur = 0.32, width = 0.3, thick = 0.05, normal = face })
	end
	F.sparkSpray(at, GOLD, if mine then 14 else 8, { spread = 1, speed = 20, len = 1.1 })
	F.light(at, GOLD, 9, 6, 20, 0.35)
	return true
end

-- the last blow: one long line through it, its ink, and what it was coming off it as light
function BlowFx.felled(pos: Vector3, o: any?): boolean
	o = o or {}
	local F = C()
	if F.share(pos) <= 0 then
		return false
	end
	local S = sprites()
	local rank = math.clamp(tonumber(o.rank) or 1, 1, 8)
	local f = math.min(3, 1.1 + rank * 0.24)
	local color = o.color or Color3.fromRGB(120, 200, 255)
	local dir = if typeof(o.dir) == "Vector3" and o.dir.Magnitude > 0.05 then o.dir.Unit else nil
	BlowFx.struck(pos, { force = f, kind = "cut", color = color, dir = dir, line = o.line or V(math.random() - 0.5, 0.5, math.random() - 0.5), mine = o.mine, floor = o.floor })
	if drawn(S, "cut") then
		local L = 7 + rank * 1.3
		S.emit("cut", { at = pos, delay = 0.03, life = 0.26, size = { { 0, L * 0.04 }, { 0.2, L * 0.13 }, { 1, L * 0.012 } }, aspect = 8, alpha = { { 0, 1 }, { 0.7, 1 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.15), bright = F.bright(3.2), rot = BlowFx.angle(o.line or V(1, 0.4, 0)) })
	end
	F.motes(pos, color, 5 + rank, 1)
	return true
end

return BlowFx
