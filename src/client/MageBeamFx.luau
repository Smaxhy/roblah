--[[
	MAGE BEAM FX (BitLeveling): draws a caster weapon's M1 from its spec (Hunter/MageBeams): the
	family's pattern at this rank, in the element's colours.

		MageBeamFx.draw(root, a, b, spec, quality?) -> number of parts made
		MageBeamFx.forCharacter(character, d) -> spec   (reads WeaponFamily, WeaponGrade,
		                                                  WeaponElement, WeaponEnchantColor)

	Patterns: straight (a core and sheaths), helix (strands wound round the core), forked (branches
	that split off and rejoin near the end), pulsed (dashes that run down the line), lance (a
	thick beam that tapers to a point, collars along it), ribbon (flat blades fanned round the
	line), orbs (beads that fly down a thread), rings (hoops that open along the line), glyphs
	(small plates turning along the line), braid (strands crossing over and over).

	Short-lived, anchored, non-colliding parts handed to Debris, moved by TweenService. Neon only on
	the thin core; the sheaths are see-through.
]]
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MageBeams = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("MageBeams"))
local Shipped = require(script.Parent:WaitForChild("FxShipped"))

local MageBeamFx = {}
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any
MageBeamFx.MAX_PARTS = 30
MageBeamFx.pictures = true -- (false: solid pieces only; tests/mage_beams_check counts those)
MageBeamFx.made = 0

local V = Vector3.new
local pi, sin, cos = math.pi, math.sin, math.cos

local function rgb(t: any): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- one drawing: its budget of parts and where they go
local function newPart(D: any, props: any, life: number): BasePart?
	if D.n >= D.cap then
		return nil
	end
	local p = Instance.new("Part")
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	for k, v in props do
		if k ~= "Shape" then
			(p :: any)[k] = v
		end
	end
	-- (Neon stays thin: a wide piece is plain and see-through instead)
	if p.Material == Enum.Material.Neon then
		local big, small = math.max(p.Size.X, p.Size.Y, p.Size.Z), math.min(p.Size.X, p.Size.Y, p.Size.Z)
		local mid = p.Size.X + p.Size.Y + p.Size.Z - big - small
		if mid > 0.9 and big * mid > 12 then
			p.Material = Enum.Material.SmoothPlastic
			p.Transparency = math.max(p.Transparency, 0.6)
		end
	end
	p.Parent = D.root
	Shipped.wear(p, props.Name == "SpellTrace" or props.Name == "SpellRibbon" or props.Name == "SpellHead") -- (a line of light, never a rod; what leaves the weapon is light too)
	Debris:AddItem(p, life + 0.1)
	D.n += 1
	MageBeamFx.made += 1
	return p
end
local function tween(p: Instance, t: number, goals: any, delay: number?)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay or 0), goals):Play()
end
-- a straight length from p to q: `width` across, fading and thinning over its life
local function seg(D: any, p: Vector3, q: Vector3, width: number, color: Color3, material: Enum.Material, tr: number, life: number, delay: number?): BasePart?
	local len = (q - p).Magnitude
	if len < 0.02 then
		return nil
	end
	local part = newPart(D, { Name = "SpellTrace", Size = V(width, width, len), CFrame = CFrame.lookAt((p + q) * 0.5, q), Color = color, Material = material, Transparency = if delay and delay > 0 then 1 else tr }, life + (delay or 0))
	if part then
		if delay and delay > 0 then
			tween(part, 0.03, { Transparency = tr }, delay)
		end
		tween(part, life, { Transparency = 1, Size = V(width * 0.15, width * 0.15, len) }, delay)
	end
	return part
end
-- the pictures (client/FxSprites), when the place may draw them; the solid pieces below stand in
local okS, Sprites = pcall(function()
	return require(script.Parent:WaitForChild("FxSprites")) :: any
end)
local function picture(name: string, kind: string?): any
	if not MageBeamFx.pictures or not okS or type(Sprites) ~= "table" then
		return nil
	end
	local ok, yes = pcall(Sprites.can, name, kind)
	return if ok and yes then Sprites else nil
end
-- a hoop round the line at p, opening from `d0` to `d1` across
local function hoop(D: any, name: string, p: Vector3, d0: number, d1: number, color: Color3, delay: number)
	local dirn = (D.b - D.a).Unit
	local S = picture("shockring", "plane")
	if S and S.plane("shockring", { at = p, normal = dirn, faceCamera = true, delay = delay, life = D.spec.life + 0.08, size = { { 0, d0 }, { 0.5, d1 * 1.15 }, { 1, d1 * 1.3 } }, alpha = { { 0, 0.95 }, { 1, 0 } }, color = color, bright = 1.6, rot = D.rand() * 360 }) then
		return
	end
	local ring = newPart(D, { Name = name, Shape = Enum.PartType.Cylinder, Size = V(0.07, d0, d0), CFrame = CFrame.lookAt(p, p + dirn) * CFrame.Angles(0, pi / 2, 0), Color = color, Material = D.sheath, Transparency = if delay > 0 then 1 else 0.45 }, D.spec.life + delay)
	if ring then
		if delay > 0 then
			tween(ring, 0.03, { Transparency = 0.45 }, delay)
		end
		tween(ring, D.spec.life, { Size = V(0.04, d1, d1), Transparency = 1 }, delay + 0.03)
	end
end
-- the thin core and its see-through sheaths (the layers), kinked when the element wavers
local function coreLine(D: any, a: Vector3, b: Vector3, width: number, layers: number)
	local S = D.spec
	local points = { a }
	local kinks = if S.jitter >= 0.6 then 4 elseif S.jitter > 0 then 2 else 0
	local dirn = (b - a).Unit
	for i = 1, kinks do
		local u = i / (kinks + 1)
		table.insert(points, a + (b - a) * u + (D.right * (D.rand() - 0.5) + D.up * (D.rand() - 0.5)) * S.jitter * 2.2)
	end
	table.insert(points, b)
	for i = 1, #points - 1 do
		seg(D, points[i], points[i + 1], width, D.core, Enum.Material.Neon, 0.12, S.life)
	end
	for l = 2, layers do
		local w = width * (1.6 + l * 0.9)
		seg(D, a, b, w, D.color, D.sheath, 0.5 + l * 0.1, S.life * (1 - l * 0.06))
	end
	local _ = dirn
end
local function along(D: any, u: number): Vector3
	return D.a + (D.b - D.a) * u
end
local function around(D: any, ang: number, r: number): Vector3
	return (D.right * cos(ang) + D.up * sin(ang)) * r
end

local PATTERN: { [string]: (any) -> () } = {}
PATTERN.straight = function(D)
	coreLine(D, D.a, D.b, D.spec.width, D.spec.layers + 1)
end
PATTERN.helix = function(D)
	local S = D.spec
	coreLine(D, D.a, D.b, S.width, S.layers)
	local turns = math.clamp(D.len / 9, 1.5, 6)
	local steps = math.clamp(math.floor(D.pieces(7)), 4, 10)
	local r = 0.35 + S.width * 2.2
	for s = 1, math.min(S.strands, 3) do
		local ph = (s - 1) / math.min(S.strands, 3) * pi * 2
		local prev = along(D, 0) + around(D, ph, r * 0.2)
		for i = 1, steps do
			local u = i / steps
			local taper = sin(u * pi) * 0.8 + 0.2
			local nxt = along(D, u) + around(D, ph + u * turns * pi * 2, r * taper)
			seg(D, prev, nxt, S.width * 0.55, D.color, Enum.Material.Neon, 0.3, S.life, u * 0.05)
			prev = nxt
		end
	end
end
PATTERN.forked = function(D)
	local S = D.spec
	coreLine(D, D.a, D.b, S.width, S.layers)
	local forks = math.clamp(S.strands + 1, 2, 4)
	for f = 1, forks do
		local ang = (f / forks) * pi * 2 + D.rand()
		local u0 = 0.15 + D.rand() * 0.25
		local start = along(D, u0)
		local mid = along(D, u0 + 0.3) + around(D, ang, 1.2 + S.width * 6)
		local out = along(D, 0.9) + around(D, ang, 0.5 + S.width * 3)
		seg(D, start, mid, S.width * 0.6, D.color, Enum.Material.Neon, 0.25, S.life, 0.02)
		seg(D, mid, out, S.width * 0.5, D.color, Enum.Material.Neon, 0.3, S.life, 0.04)
		seg(D, out, D.b, S.width * 0.4, D.core, Enum.Material.Neon, 0.3, S.life, 0.05)
	end
end
PATTERN.pulsed = function(D)
	local S = D.spec
	seg(D, D.a, D.b, S.width * 0.45, D.core, Enum.Material.Neon, 0.45, S.life)
	local n = math.clamp(math.floor(D.pieces(6)), 3, 9)
	local dash = D.len / n * 0.55
	local dirn = (D.b - D.a).Unit
	for i = 1, n do
		local u = (i - 1) / n
		local p = along(D, u)
		local part = newPart(D, { Name = "SpellTrace", Size = V(S.width * 2.2, S.width * 2.2, dash), CFrame = CFrame.lookAt(p + dirn * dash * 0.5, p + dirn * dash), Color = if i % 2 == 0 then D.color else D.core, Material = if i % 2 == 0 then D.sheath else Enum.Material.Neon, Transparency = if i % 2 == 0 then 0.35 else 0.15 }, S.life)
		if part then
			tween(part, S.life, { CFrame = part.CFrame + dirn * (D.len / n) * 0.9, Transparency = 1 })
		end
	end
	for l = 2, S.layers do
		seg(D, D.a, D.b, S.width * (1.6 + l), D.color, D.sheath, 0.62 + l * 0.06, S.life * 0.9)
	end
end
PATTERN.lance = function(D)
	-- a thick beam that tapers to a point, with collars along it
	local S = D.spec
	local cuts = { 0, 0.45, 0.78, 1 }
	local widths = { 3.4, 2.4, 1.3 }
	for i = 1, 3 do
		seg(D, along(D, cuts[i]), along(D, cuts[i + 1]), S.width * widths[i], D.color, D.sheath, 0.45, S.life)
	end
	seg(D, D.a, D.b, S.width * 0.8, D.core, Enum.Material.Neon, 0.1, S.life)
	local collars = math.clamp(math.floor(D.pieces(3)), 2, 5)
	for i = 1, collars do
		local p = along(D, i / (collars + 1))
		local d0 = S.width * 5
		hoop(D, "SpellCollar", p, d0, d0 * 2.6, D.color, i * 0.02)
	end
	for l = 3, S.layers do
		seg(D, D.a, D.b, S.width * (3 + l), D.color, D.sheath, 0.75, S.life * 0.8)
	end
end
PATTERN.ribbon = function(D)
	-- flat blades fanned round the line
	local S = D.spec
	seg(D, D.a, D.b, S.width * 0.5, D.core, Enum.Material.Neon, 0.2, S.life)
	local n = math.clamp(S.strands, 2, 5)
	for i = 1, n do
		local roll = (i - 1) / n * pi
		local part = newPart(D, { Name = "SpellRibbon", Size = V(S.width * 7, 0.05, D.len), CFrame = CFrame.lookAt((D.a + D.b) * 0.5, D.b) * CFrame.Angles(0, 0, roll), Color = if i % 2 == 0 then D.core else D.color, Material = D.sheath, Transparency = 0.5 }, S.life)
		if part then
			tween(part, S.life, { Transparency = 1, Size = V(S.width, 0.03, D.len), CFrame = part.CFrame * CFrame.Angles(0, 0, 0.9) })
		end
	end
	for l = 2, S.layers do
		seg(D, D.a, D.b, S.width * (1.2 + l), D.color, D.sheath, 0.7, S.life * 0.9)
	end
end
PATTERN.orbs = function(D)
	-- beads flying down a thin thread
	local S = D.spec
	seg(D, D.a, D.b, S.width * 0.35, D.core, Enum.Material.Neon, 0.5, S.life)
	local n = math.clamp(math.floor(D.pieces(S.strands + 1)), 2, 7)
	for i = 1, n do
		local size = S.width * (4.2 - i * 0.3)
		local from = along(D, (i - 1) / n * 0.5) + around(D, i * 2.1, 0.25 * i * S.width * 4)
		local orb = newPart(D, { Name = "SpellOrb", Shape = Enum.PartType.Ball, Size = V(size, size, size), CFrame = CFrame.new(from), Color = if i % 2 == 0 then D.core else D.color, Material = if size <= 0.9 then Enum.Material.Neon else D.sheath, Transparency = 0.15 }, S.life)
		if orb then
			tween(orb, S.life * 0.9, { CFrame = CFrame.new(D.b), Size = V(size, size, size) * 0.45 }, i * 0.012)
			tween(orb, S.life * 0.3, { Transparency = 1 }, S.life * 0.7)
		end
	end
	for l = 2, S.layers do
		seg(D, D.a, D.b, S.width * (1 + l * 0.8), D.color, D.sheath, 0.7, S.life * 0.9)
	end
end
PATTERN.rings = function(D)
	-- hoops that open one after another along the line
	local S = D.spec
	seg(D, D.a, D.b, S.width * 0.5, D.core, Enum.Material.Neon, 0.3, S.life)
	local n = math.clamp(math.floor(D.pieces(5)), 3, 8)
	for i = 1, n do
		local p = along(D, i / (n + 1))
		local d0 = S.width * (3 + i * 0.8)
		hoop(D, "SpellRing", p, d0, d0 * 2.4, if i % 2 == 0 then D.core else D.color, i * 0.018)
	end
	for l = 2, S.layers do
		seg(D, D.a, D.b, S.width * (1 + l), D.color, D.sheath, 0.7, S.life * 0.9)
	end
end
PATTERN.glyphs = function(D)
	-- small plates turning along the line (pages, runes, tablets)
	local S = D.spec
	seg(D, D.a, D.b, S.width * 0.6, D.core, Enum.Material.Neon, 0.2, S.life)
	local n = math.clamp(math.floor(D.pieces(S.strands + 2)), 3, 8)
	for i = 1, n do
		local p = along(D, i / (n + 1)) + around(D, i * 1.9, 0.5 + S.width * 2)
		local s = 0.35 + S.width * 2.4
		local plate = newPart(D, { Name = "SpellGlyph", Size = V(s, s, 0.05), CFrame = CFrame.lookAt(p, D.b) * CFrame.Angles(0, 0, i), Color = if i % 2 == 0 then D.core else D.color, Material = D.sheath, Transparency = 0.3 }, S.life)
		if plate then
			tween(plate, S.life, { CFrame = plate.CFrame * CFrame.Angles(0, 0, 2.4) + (D.b - D.a).Unit * 2.5, Transparency = 1, Size = V(s * 1.5, s * 1.5, 0.03) }, i * 0.012)
		end
	end
	for l = 2, S.layers do
		seg(D, D.a, D.b, S.width * (1.2 + l), D.color, D.sheath, 0.7, S.life * 0.9)
	end
end
PATTERN.braid = function(D)
	-- strands that cross over and over, no core between them until the end
	local S = D.spec
	local strands = math.clamp(S.strands, 2, 4)
	local steps = math.clamp(math.floor(D.pieces(6)), 4, 8)
	local r = 0.3 + S.width * 1.8
	for l = 2, S.layers do
		seg(D, D.a, D.b, S.width * (2 + l), D.color, D.sheath, 0.72, S.life * 0.9)
	end
	for s = 1, strands do
		local ph = (s - 1) / strands * pi * 2
		local prev = D.a
		for i = 1, steps do
			local u = i / steps
			local swing = sin(u * pi * steps * 0.5 + ph)
			local nxt = if i == steps then D.b else along(D, u) + D.right * swing * r + D.up * cos(u * pi * steps * 0.5 + ph) * r * 0.4
			seg(D, prev, nxt, S.width * 0.7, if s % 2 == 0 then D.core else D.color, Enum.Material.Neon, 0.2, S.life, u * 0.04)
			prev = nxt
		end
	end
end
MageBeamFx.PATTERN = PATTERN

-- what leaves the weapon
local function head(D: any)
	local S = D.spec
	local h = S.head
	local s = 0.35 + S.width * 3
	local dirn = (D.b - D.a).Unit
	if h == "ring" or h == "halo" or h == "chime" then
		local n = if h == "chime" then 2 else 1
		for i = 1, n do
			hoop(D, "SpellHead", D.a, s, s * (2.5 + i), D.color, (i - 1) * 0.05)
		end
	elseif h == "page" or h == "petal" or h == "gust" then
		local n = if h == "petal" then 4 else 2
		for i = 1, n do
			local roll = i / n * pi * 2
			local plate = newPart(D, { Name = "SpellHead", Size = if h == "gust" then V(s * 2.4, 0.05, s * 0.6) else V(s, 0.05, s * 1.3), CFrame = CFrame.lookAt(D.a, D.a + dirn) * CFrame.Angles(0, 0, roll) * CFrame.new(0, s * 0.5, 0), Color = if i % 2 == 0 then D.core else D.color, Material = D.sheath, Transparency = 0.35 }, S.life)
			if plate then
				tween(plate, S.life, { CFrame = plate.CFrame * CFrame.new(0, s, -1) * CFrame.Angles(0.8, 0, 0), Transparency = 1 })
			end
		end
	else
		-- spark, orb, shard, drop: a small bright body that swells and goes
		local P = picture("star4")
		if P then
			P.emit(if h == "orb" or h == "drop" then "glow" else "star4", { at = D.a, life = 0.14, size = { { 0, s * 1.6 }, { 0.3, s * 3.4 }, { 1, s * 0.8 } }, alpha = { { 0, 1 }, { 1, 0 } }, color = D.core:Lerp(D.color, 0.4), bright = 2, rot = D.rand() * 90 })
			return
		end
		local ball = h ~= "shard"
		local p = newPart(D, { Name = "SpellHead", Shape = if ball then Enum.PartType.Ball else nil, Size = if ball then V(s, s, s) * 0.7 else V(s * 0.5, s * 0.5, s * 1.4), CFrame = CFrame.lookAt(D.a, D.a + dirn) * (if ball then CFrame.new() else CFrame.Angles(0, 0, pi / 4)), Color = if h == "spark" then D.core else D.color, Material = if h == "spark" then Enum.Material.Neon else D.sheath, Transparency = 0.2 }, S.life)
		if p then
			tween(p, S.life, { Size = p.Size * (if h == "drop" then 0.3 else 1.8), Transparency = 1 })
		end
	end
end
-- the element's accent where it lands: a few small pieces thrown off
local function accent(D: any)
	local S = D.spec
	local n = math.clamp(math.floor(D.pieces(3)), 2, 5)
	for i = 1, n do
		local ang = i / n * pi * 2 + D.rand()
		local out = around(D, ang, 1 + S.width * 5) - (D.b - D.a).Unit * 0.6
		local s = 0.14 + S.width * 0.8
		local ball = S.accent == "bubbles" or S.accent == "drops" or S.accent == "motes" or S.accent == "pull"
		local p = newPart(D, { Name = "SpellChip", Shape = if ball then Enum.PartType.Ball else nil, Size = if ball then V(s, s, s) else V(s * 0.6, s * 0.6, s * 2.2), CFrame = CFrame.lookAt(D.b, D.b + out), Color = if i % 2 == 0 then D.core else D.color, Material = if s <= 0.5 then Enum.Material.Neon else D.sheath, Transparency = 0.15 }, S.life + 0.1)
		if p then
			-- (the void draws its chips in; everything else throws them off)
			local goal = if S.accent == "pull" then CFrame.new(D.b) else p.CFrame + out
			if S.accent == "pull" then
				p.CFrame = CFrame.new(D.b + out)
			end
			tween(p, S.life + 0.08, { CFrame = goal, Transparency = 1, Size = p.Size * 0.3 })
		end
	end
end

-- the shot's own speed on it: a tapered smear down the line and the air opening where it lands,
-- so it reads as something thrown and not as a rod between two points
local function dress(D: any)
	if not picture("smear") then
		return
	end
	local S = D.spec
	local Blow = require(script.Parent:WaitForChild("BlowFx")) :: any
	Blow.lance(D.a, D.b, { force = math.clamp(S.width * 4 + S.layers * 0.25, 0.3, 2.4), color = D.color, width = math.max(0.14, S.width * 1.4), dur = S.life })
end

local QUALITY_PIECES = { [0] = 0.5, [1] = 0.75, [2] = 1 }
local seed = 4242
local function rand(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
function MageBeamFx.draw(root: Instance, a: Vector3, b: Vector3, spec: any, quality: number?): number
	local len = (b - a).Magnitude
	if len < 0.1 or not root then
		return 0
	end
	local q = math.clamp(math.floor(quality or 2), 0, 2)
	local dirn = (b - a).Unit
	local right = dirn:Cross(Vector3.yAxis)
	right = if right.Magnitude > 1e-3 then right.Unit else V(1, 0, 0)
	local okM, sheath = pcall(function()
		return (Enum.Material :: any)[spec.sheath]
	end)
	local D = {
		root = root, a = a, b = b, len = len, spec = spec, right = right, up = right:Cross(dirn), rand = rand,
		color = rgb(spec.color), core = rgb(spec.core), sheath = if okM and sheath then sheath else Enum.Material.Glass,
		n = 0, cap = math.floor(MageBeamFx.MAX_PARTS * (if q == 0 then 0.5 elseif q == 1 then 0.75 else 1)),
		pieces = function(n: number): number
			return n * spec.pieces * QUALITY_PIECES[q]
		end,
	}
	local draw = PATTERN[spec.pattern] or PATTERN.straight
	local ok, err = pcall(draw, D)
	if not ok then
		warn("[MageBeamFx] " .. tostring(spec.pattern) .. ": " .. tostring(err))
		Watch.try("MageBeamFx: straight", PATTERN.straight, D)
	end
	pcall(head, D)
	pcall(accent, D)
	pcall(dress, D)
	return D.n
end

-- the spec for the weapon a character holds (its attributes, set by Hunter/WeaponModels)
function MageBeamFx.forCharacter(character: Instance?, d: any): any
	local family, grade, element, enchant = nil, 1, d and d.element, nil
	if character then
		pcall(function()
			family = character:GetAttribute("WeaponFamily")
			grade = tonumber(character:GetAttribute("WeaponGrade")) or 1
			element = (d and d.element) or character:GetAttribute("WeaponElement")
			local c = character:GetAttribute("WeaponEnchantColor")
			if typeof(c) == "Color3" then
				enchant = { math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) }
			end
		end)
	end
	return MageBeams.spec(family, grade, element, { heavy = d and d.heavy == true, finisher = d and d.finisher == true, enchant = enchant })
end

return MageBeamFx
