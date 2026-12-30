--[[
	A MOVE'S BEATS, IN SHAPES (BitLeveling, client): the drawn half of every move over its solid
	pieces (client/FxMoves), in the order a hit reads: drawn in, a flash with an edge to it, the
	body that swells after the flash is gone, the ring, the floor, and what is left cooling. One
	set of beats a style (fire, frost, storm...), so a move is known by its shape before its colour.

	HOW MUCH by rank, so an E-rank poke and an S-rank move are never the same picture:
	  E, D   the flash, sparks, a small body: gone in a third of a second
	  C      and a ring, and the floor cracks
	  B      a bigger body that outlives the flash, the floor broken
	  A      and lines of force, a second ring behind the first
	  S      and it lands twice: the hit, a breath, then half as big again
	  Awakened: a dark heart inside the bright edge, and its own second colour behind it
	An ultimate is client/FxMoves' too.

		MoveBeats.level(M) -> { force, body, ring, floor, lines, twice, dark }
		MoveBeats.gather(M, at, t)               drawn in over t seconds
		MoveBeats.hit(M, at, o)                  where it lands: o = { dir, R, t0, small, noFloor, whole }
		MoveBeats.body(M, at, R, t0)             the style's own mass
		MoveBeats.floor(M, at, r0, r1, t0, life, a) -> boolean     a zone's floor, as a picture
		MoveBeats.arc(M, cf, R, o)               a cut of the move's own
		MoveBeats.shaft(M, a, b, w, t0, hold)    a beam's body and its two ends

	M is client/FxMoves' own record of the move. Everything is pooled and capped (client/FxSprites,
	client/CombatFx); with no pictures on this device each returns false and the solid pieces and
	client/BlowFx's Neon carry the move. A floor picture lies under the marks a monster's blow
	leaves (client/CombatWorld, 0.14 up) and is never brighter than they are.
]]
local MoveBeats = {}

local CombatFx: any, BlowFx: any = nil, nil
local function F(): any
	if not CombatFx then
		CombatFx = require((script.Parent :: any).CombatFx)
	end
	return CombatFx
end
local function B(): any
	if not BlowFx then
		BlowFx = require((script.Parent :: any).BlowFx)
	end
	return BlowFx
end
local V = Vector3.new
local UP = Vector3.new(0, 1, 0)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local cos, sin, pi, rad, floor, max, min = math.cos, math.sin, math.pi, math.rad, math.floor, math.max, math.min

local function S(name: string, kind: string?): any
	local s = F()._sprites and F()._sprites()
	return if s and s.can(name, kind) then s else nil
end
local function low(): boolean
	return F().quality().low
end
local function n(M: any, count: number): number
	return max(1, floor(count * (M.q or 1) + 0.5))
end

-- the pictures are made on this device: the beats carry the moves (the older layers that say the
-- same thing step aside: client/SkillFx, client/FxPieces)
function MoveBeats.ready(): boolean
	local s = F()._sprites and F()._sprites()
	return s ~= nil and s.has ~= nil and s.has("hitstar") and s.has("puff")
end

local lit: (number) -> number
local LEVEL = {
	{ force = 0.7, body = 0.55 }, { force = 1, body = 0.7 }, { force = 1.4, body = 0.85, ring = true, floor = 0.6 },
	{ force = 1.8, body = 1, ring = true, floor = 0.85 }, { force = 2.3, body = 1.15, ring = true, floor = 1, lines = true, second = true },
	{ force = 2.8, body = 1.3, ring = true, floor = 1.15, lines = true, second = true, twice = true },
}
function MoveBeats.level(M: any): any
	if M.level then
		return M.level
	end
	local L = table.clone(LEVEL[math.clamp(floor(M.tier or 1), 1, 6)])
	if M.d and (M.d.awakened or M.d.unbound) then
		L.force = min(3, L.force + 0.3)
		L.body *= 1.12
		L.dark = true
		L.lines = true
	end
	M.level = L
	return L
end
-- (how far past white a picture is lit: enough to glow, not so far that its colour burns out. The
-- white belongs to the first two frames of a hit, which client/BlowFx draws)
function lit(x: number): number
	return F().bright(1 + (x - 1) * 0.5)
end
-- the colours: hot (near white), core, edge (deep) and, awakened, the second one behind
local function tones(M: any): (Color3, Color3, Color3)
	local core = M.pal.core
	return WHITE:Lerp(M.pal.glow, 0.68), core, core:Lerp(M.pal.dark, 0.55)
end

-- ── drawn in ──
function MoveBeats.gather(M: any, at: Vector3, t: number): boolean
	local s = S("speedlines")
	if not s then
		return false
	end
	local hot, core = tones(M)
	local R = 1.6 * M.s
	s.emit("speedlines", { at = at, life = t, size = { { 0, R * 4.2 }, { 1, R * 1.1 } }, alpha = { { 0, 0 }, { 0.5, 0.75 }, { 1, 0.95 } }, color = core, color1 = hot, bright = lit(1.7), rot = math.random() * 360, spin = 90 })
	s.emit("glow", { at = at, life = t, size = { { 0, R * 2.6 }, { 1, R * 0.5 } }, alpha = { { 0, 0.2 }, { 1, 0.9 } }, color = core, bright = lit(1.8) })
	return true
end

-- ── the style's own mass: it swells while the flash dies, then thins ──
local BODY: { [string]: any } = {}
local function around(i: number, count: number, jitter: number): Vector3
	local a = (i + (math.random() - 0.5) * jitter) / count * 2 * pi
	return V(cos(a), 0, sin(a))
end
function BODY.fire(M, s, at, R)
	local hot, core, edge = tones(M)
	local c = n(M, 5 + M.tier)
	for i = 1, c do
		local out = around(i, c, 0.8)
		local h = R * (0.75 + math.random() * 0.55)
		s.emit("tongue", { at = at + out * R * 0.32 + UP * h * 0.32, vel = out * R * 0.9 + UP * R * 1.1, drag = 3.4, delay = math.random() * 0.05, life = 0.34 + math.random() * 0.26, size = { { 0, h * 0.3 }, { 0.3, h * 1.15 }, { 1, h * 0.75 } }, aspect = 0.78, alpha = { { 0, 1 }, { 0.6, 0.95 }, { 1, 0 } },
			color = if i % 3 == 0 then hot else WHITE:Lerp(core, 0.62), color1 = edge, bright = lit(2), rot = (math.random() - 0.5) * 34 })
	end
	s.burst("puff", at + UP * R * 0.4, n(M, 2 + floor(M.tier / 2)), { dir = UP, spread = 0.8, speed = { R * 1.2, R * 2.2 }, drag = 2.6, delay = 0.12, size = { { 0, R * 0.4 }, { 0.4, R * 0.9 }, { 1, R * 1.15 } }, sizeRange = { 0.7, 1.1 }, lifeRange = { 0.5, 0.95 }, alpha = { { 0, 0 }, { 0.2, 0.62 }, { 1, 0 } },
		color = edge:Lerp(Color3.fromRGB(70, 58, 54), 0.45), color1 = Color3.fromRGB(54, 48, 50), rot = "random", spin = { -50, 50 }, dark = true })
end
local function shardy(M, s, at, R)
	local hot, core, edge = tones(M)
	local c = n(M, 7 + M.tier)
	for i = 1, c do
		local out = (around(i, c, 0.9) + UP * (0.25 + math.random() * 0.9)).Unit
		local h = R * (0.55 + math.random() * 0.6)
		s.emit("shard", { at = at + out * R * 0.2, vel = out * R * (2.6 + math.random() * 2.4), drag = 5, accel = V(0, -7, 0), align = true, life = 0.32 + math.random() * 0.3, size = { { 0, h * 0.5 }, { 0.2, h * 1.1 }, { 1, h * 0.45 } }, aspect = 0.4, alpha = { { 0, 1 }, { 0.7, 0.95 }, { 1, 0 } }, color = if i % 2 == 0 then hot else WHITE:Lerp(core, 0.55), color1 = core, bright = lit(1.5) })
	end
	s.burst("puff", at, n(M, 3), { spread = 1, speed = { R * 1.2, R * 2 }, drag = 4, size = { { 0, R * 0.35 }, { 1, R * 0.95 } }, lifeRange = { 0.3, 0.6 }, alpha = { { 0, 0.5 }, { 1, 0 } }, color = WHITE:Lerp(core, 0.3), rot = "random", spin = { -40, 40 } })
	local _ = edge
end
BODY.frost = shardy
-- crystal: no smoke and no mist. It breaks into a few big clean pieces that spin, fall and lie there
-- a moment, and each break flashes on its edges
function BODY.crystal(M, s, at, R)
	local hot, core = tones(M)
	local Fx = F()
	if not (Fx.gems and Fx.gems()) then
		return shardy(M, s, at, R)
	end
	local rose = core:Lerp(Color3.fromRGB(255, 150, 210), 0.4)
	-- (a move that breaks many at once shares out one heap of pieces, not a heap each)
	local count = min(n(M, 5 + M.tier), max(2, 40 - (M.facets or 0)))
	count = if (M.facets or 0) > 24 then min(count, 3) else count
	M.facets = (M.facets or 0) + count
	for i = 1, count do
		local out = (around(i, 5 + M.tier, 0.8) + UP * (0.7 + math.random() * 0.9)).Unit
		local speed = R * (2.6 + math.random() * 2.2)
		local w = R * (0.2 + math.random() * 0.2)
		local size = V(w, w * (1.9 + math.random()), w)
		local turn = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		local spin = 5 + math.random() * 7
		local life = 0.9 + math.random() * 0.35
		local rest = nil
		Fx.livePart(nil, { Gem = "double", Name = "Facet", Material = Enum.Material.SmoothPlastic, Color = if i % 3 == 0 then rose elseif i % 3 == 1 then WHITE:Lerp(core, 0.45) else core, Size = size, CFrame = CFrame.new(at) }, life, function(p, k)
			local t = k * life
			local pos = at + out * speed * t + V(0, -17 * t * t, 0)
			if pos.Y < M.floor + w * 0.4 then
				rest = rest or { V(pos.X, M.floor + w * 0.4, pos.Z), t }
			end
			p.CFrame = if rest then CFrame.new(rest[1]) * turn * CFrame.Angles(rest[2] * spin, 0, pi / 2) else CFrame.new(pos) * turn * CFrame.Angles(t * spin, t * spin * 0.6, 0)
			p.Transparency = if k > 0.75 then 0.08 + (k - 0.75) * 3.68 else 0.08
			p.Size = size * (if k > 0.75 then 1 - (k - 0.75) * 2 else 1)
			p.Reflectance = 0.14
		end)
	end
	for i = 1, n(M, 2 + floor(M.tier / 2)) do
		local p = at + (around(i, 4, 1) + UP * (math.random() * 1.4 - 0.2)) * R * 0.75
		s.emit("star4", { at = p, delay = i * 0.045, life = 0.2, size = { { 0, 0.2 }, { 0.3, R * 0.9 }, { 1, 0.1 } }, aspect = 0.55, alpha = { { 0, 1 }, { 1, 0 } }, color = hot, bright = lit(2.2) })
	end
end
function BODY.storm(M, s, at, R)
	local hot, core = tones(M)
	for k = 0, 1 do
		F().later(k * 0.075, function()
			for i = 1, n(M, if (M.hits or 0) > 2 then 2 else 2 + floor(M.tier / 3)) do
				local out = (around(i, 4, 1) + UP * (math.random() * 0.9 - 0.15)).Unit
				F().bolt(at, at + out * R * (0.9 + math.random() * 0.6), { color = if k == 0 then hot else core, width = 0.16 + M.tier * 0.02, life = 0.16, jitter = 0.24 })
			end
			s.emit("arc", { at = at, life = 0.1, size = R * (1.8 + k * 0.5), alpha = { { 0, 0.9 }, { 1, 0.1 } }, color = if k == 0 then hot else core, bright = lit(1.8), rot = math.random() * 360 })
		end)
	end
	s.emit("glow", { at = at, life = 0.3, size = { { 0, R * 1.2 }, { 1, R * 2 } }, alpha = { { 0, 0.35 }, { 1, 0 } }, color = core, bright = lit(1.4) })
end
function BODY.void(M, s, at, R)
	local hot, core, edge = tones(M)
	-- (light round nothing: a black heart, its rim the only bright thing)
	s.emit("speedlines", { at = at, life = 0.26, size = { { 0, R * 3.4 }, { 1, R * 1.4 } }, alpha = { { 0, 0.9 }, { 1, 0 } }, color = core, bright = lit(1.5), rot = math.random() * 360 })
	s.emit("vortex", { at = at, life = 0.6, size = { { 0, R * 2.4 }, { 0.3, R * 2 }, { 1, R * 0.7 } }, alpha = { { 0, 0.9 }, { 0.6, 0.8 }, { 1, 0 } }, color = core, bright = lit(1.7), spin = 420 })
	s.emit("dot", { at = at, life = 0.55, size = { { 0, R * 0.8 }, { 0.3, R * 2.1 }, { 1, R * 0.2 } }, alpha = { { 0, 1 }, { 0.8, 1 }, { 1, 0 } }, color = Color3.fromRGB(8, 4, 14) })
	s.emit("ring", { at = at, life = 0.5, delay = 0.03, size = { { 0, R * 0.7 }, { 0.3, R * 1.75 }, { 1, R * 0.4 } }, alpha = { { 0, 1 }, { 1, 0.2 } }, color = hot, bright = lit(2.2), spin = -200 })
	local _ = edge
end
function BODY.light(M, s, at, R)
	local hot, core = tones(M)
	-- (a star, not a wall: on a wide move it stays a star's size and the rays do the width)
	local q = min(R, 3)
	s.emit("star4", { at = at, life = 0.36, size = { { 0, q }, { 0.16, q * 3 }, { 1, R * 0.5 } }, aspect = 0.5, alpha = { { 0, 1 }, { 0.6, 0.95 }, { 1, 0 } }, color = hot, bright = lit(2.4) })
	s.emit("rays", { at = at, delay = 0.04, life = 0.6, size = { { 0, R * 1.2 }, { 1, R * 3.6 } }, alpha = { { 0, 0.75 }, { 1, 0 } }, color = core, bright = lit(1.5), rot = math.random() * 360, spin = 26 })
	for i = 1, n(M, 2 + floor(M.tier / 2)) do
		local p = at + around(i, 5, 0.8) * R * 0.7
		F().streak(p - UP * R * 0.4, p + UP * R * (1.6 + math.random()), hot, 0.22, 0.3)
	end
end
local function wet(M, s, at, R)
	local hot, core, edge = tones(M)
	s.burst("drip", at, n(M, 8 + M.tier), { dir = UP, spread = 0.85, speed = { R * 2.4, R * 5 }, drag = 1.2, accel = V(0, -46, 0), align = true, aspect = 0.6, size = { { 0, R * 0.42 }, { 1, R * 0.2 } }, sizeRange = { 0.5, 1.2 }, lifeRange = { 0.35, 0.7 }, floor = M.floor + 0.1, alpha = { { 0, 1 }, { 0.8, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(core, 0.5), color1 = core, bright = lit(1.4) })
	s.burst("puff", at, n(M, 3), { dir = UP, spread = 1, speed = { R, R * 1.8 }, drag = 3.4, size = { { 0, R * 0.5 }, { 0.4, R * 1.1 }, { 1, R * 1.3 } }, lifeRange = { 0.4, 0.8 }, alpha = { { 0, 0.7 }, { 0.5, 0.45 }, { 1, 0 } }, color = core:Lerp(edge, 0.3), color1 = edge, rot = "random", spin = { -40, 40 } })
	s.emit("bubble", { at = at, life = 0.26, size = { { 0, R }, { 1, R * 2.3 } }, alpha = { { 0, 0.8 }, { 1, 0 } }, color = hot, bright = lit(1.3) })
end
BODY.water, BODY.poison = wet, wet
function BODY.earth(M, s, at, R)
	local _, core, edge = tones(M)
	s.burst("puff", at, n(M, 5 + floor(M.tier / 2)), { dir = UP, spread = 0.85, speed = { R * 1.6, R * 3 }, drag = 3.4, accel = V(0, -3, 0), size = { { 0, R * 0.4 }, { 0.35, R * 1 }, { 1, R * 1.3 } }, sizeRange = { 0.7, 1.15 }, lifeRange = { 0.5, 1 }, alpha = { { 0, 0.9 }, { 0.5, 0.6 }, { 1, 0 } }, color = core:Lerp(Color3.fromRGB(150, 128, 102), 0.6), color1 = edge, rot = "random", spin = { -40, 40 }, dark = true })
	F().debris(at, n(M, 5 + M.tier), M.pal.dark:Lerp(Color3.fromRGB(96, 84, 70), 0.6), R * 1.5, 0.4 + R * 0.05)
end
function BODY.wind(M, s, at, R)
	local hot, core = tones(M)
	for i = 0, 1 do
		s.plane("swirl", { at = at + UP * (0.2 + i * R * 0.35), normal = UP, faceCamera = true, delay = i * 0.05, life = 0.42, size = { { 0, R * 0.9 }, { 0.5, R * (2.4 + i * 0.5) }, { 1, R * (2.9 + i * 0.5) } }, alpha = { { 0, 0.95 }, { 0.5, 0.6 }, { 1, 0 } }, color = if i == 0 then hot else core, bright = lit(1.6), rot = math.random() * 360, spin = 520 })
	end
	s.burst("streak", at, n(M, 7), { spread = 1, speed = { R * 5, R * 9 }, drag = 6, align = true, aspect = 0.12, size = R * 0.9, lifeRange = { 0.2, 0.34 }, alpha = { { 0, 0.9 }, { 1, 0 } }, color = hot, bright = lit(1.6) })
end
function BODY.steel(M, s, at, R)
	local hot, core = tones(M)
	local a0 = math.random() * 180
	for i = 1, min(4, 1 + floor(M.tier / 2)) do
		s.emit("cut", { at = at, delay = (i - 1) * 0.05, life = 0.2, size = { { 0, R * 0.3 }, { 0.2, R * 0.72 }, { 1, R * 0.05 } }, aspect = 6, alpha = { { 0, 1 }, { 0.6, 1 }, { 1, 0 } }, color = if i % 2 == 0 then hot else WHITE:Lerp(core, 0.35), bright = lit(2.5), rot = a0 + i * 64 })
	end
	F().sparkSpray(at, core, n(M, 6 + M.tier), { spread = 1, speed = 16 + R * 2, len = 0.8, floor = M.floor + 0.1 })
end
function BODY.life(M, s, at, R)
	local hot, core, edge = tones(M)
	s.burst("leaf", at, n(M, 7 + M.tier), { dir = UP, spread = 0.9, speed = { R * 1.4, R * 3.2 }, drag = 2.4, accel = V(0, -2, 0), size = R * 0.36, sizeRange = { 0.6, 1.3 }, lifeRange = { 0.5, 1 }, rot = "random", spin = { -320, 320 }, alpha = { { 0, 1 }, { 0.7, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(core, 0.55), color1 = edge, bright = lit(1.3) })
	s.emit("rays", { at = at, life = 0.5, size = { { 0, R }, { 1, R * 2.6 } }, alpha = { { 0, 0.5 }, { 1, 0 } }, color = hot, bright = lit(1.4), spin = 30 })
end
function BODY.mana(M, s, at, R)
	local hot, core = tones(M)
	s.emit("glyph_ring", { at = at, life = 0.5, size = { { 0, R * 0.8 }, { 0.25, R * 2.2 }, { 1, R * 2.5 } }, alpha = { { 0, 1 }, { 0.5, 0.7 }, { 1, 0 } }, color = core, bright = lit(1.8), rot = math.random() * 360, spin = 140 })
	s.emit("star4", { at = at, life = 0.28, size = { { 0, R * 0.8 }, { 0.2, R * 2.3 }, { 1, R * 0.3 } }, aspect = 0.8, alpha = { { 0, 1 }, { 1, 0 } }, color = hot, bright = lit(2.2), spin = 90 })
	s.burst("dot", at, n(M, 6 + M.tier), { spread = 1, speed = { R * 1.5, R * 3.4 }, drag = 3, accel = V(0, 3, 0), size = { { 0, 0.4 }, { 1, 0.08 } }, lifeRange = { 0.4, 0.8 }, alpha = { { 0, 1 }, { 1, 0 } }, color = core, bright = lit(2) })
end
function BODY.sound(M, s, at, R)
	local hot, core = tones(M)
	for i = 0, min(3, 1 + floor(M.tier / 2)) do
		s.emit("shockring", { at = at, delay = i * 0.06, life = 0.3, size = { { 0, R * 0.6 }, { 1, R * (2 + i * 0.6) } }, alpha = { { 0, 0.95 }, { 1, 0 } }, color = if i % 2 == 0 then hot else core, bright = lit(1.7), rot = i * 90 })
	end
end
MoveBeats.BODY = BODY
function MoveBeats.body(M: any, at: Vector3, R: number, t0: number?): boolean
	local s = S("puff")
	local fn = BODY[M.style]
	if not s or not fn then
		return false
	end
	F().later(t0 or 0, function()
		pcall(fn, M, s, at, R)
	end)
	return true
end

-- ── where it lands ──
-- (the mark a move of each element leaves at the moment it lands: client/BlowFx.SHAPE)
local MARK = { grave = "shards", steel = "cut", fire = "flame", storm = "spark", frost = "shards", crystal = "shards", void = "collapse", light = "ray", earth = "blunt", poison = "splash", water = "splash", wind = "swirl", life = "petals", mana = "star", sound = "rings" }
local SWIFT = { steel = true, storm = true, sound = true }
local KIND = { steel = "cut", storm = "bolt", void = "bolt", light = "bolt", mana = "bolt", sound = "bolt" }
function MoveBeats.hit(M: any, at: Vector3, o: any?): boolean
	o = o or {}
	-- (a move that lands many times, a volley, a chain, a rain: the first two whole, the rest smaller,
	-- and only every other one with its body. Eight full hits on top of each other are one white blob)
	M.hits = (M.hits or 0) + 1
	local many = M.hits > 2 and not o.whole
	if many and not o.small then
		o = table.clone(o)
		o.small = true
	end
	local L = MoveBeats.level(M)
	local Bl, Fx = B(), F()
	local k = if many then 0.5 elseif o.small then 0.62 else 1
	local R = (o.R or (1.5 + M.s * 1.15)) * L.body * k
	local t0 = o.t0 or 0
	local hot, core, edge = tones(M)
	local gy = M.floor
	local function land(f: number, size: number)
		-- (the flash and its dark: client/BlowFx, without its floor: the move breaks it below)
		Bl.struck(at, { dir = o.dir, color = core, element = "physical", force = min(1.85, f), kind = KIND[M.style] or "blunt", shape = MARK[M.style], mine = M.I and M.I.me, floor = gy, size = size })
	end
	Fx.later(t0, function()
		land(L.force * k, 0.85 + L.force * 0.12)
		local s = S("shockring", "plane")
		local near = at.Y - gy < 6
		if L.dark and not low() then
			-- (awakened: a dark heart, and the second colour a step behind it)
			local d = S("dot")
			if d then
				d.emit("dot", { at = at, life = 0.26, size = { { 0, R * 0.4 }, { 0.3, R * 1.1 }, { 1, 0.1 } }, alpha = { { 0, 1 }, { 0.7, 1 }, { 1, 0 } }, color = BLACK:Lerp(core, 0.08) })
				d.emit("shockring", { at = at, delay = 0.05, life = 0.36, size = { { 0, R * 1.2 }, { 1, R * 3.4 } }, alpha = { { 0, 0.9 }, { 1, 0 } }, color = M.pal.glow, bright = lit(1.8), rot = math.random() * 360 })
			end
		end
		-- (lines of speed belong to what is quick: steel, a storm, a sound; and to an awakened hand.
		-- On everything they were the same picture on every skill)
		if L.lines and not o.small and not low() and (L.dark or SWIFT[M.style]) then
			local sp = S("speedlines")
			if sp then
				sp.emit("speedlines", { at = at, life = 0.17, size = { { 0, R * 3.7 }, { 1, R * 2.5 } }, alpha = { { 0, 0.6 }, { 1, 0 } }, color = hot, bright = lit(1.6), rot = math.random() * 360 })
			end
		end
		if s and L.ring and near then
			local rr = R * (if o.small then 1.5 else 2.1)
			s.plane("shockring", { at = V(at.X, gy + 0.1, at.Z), normal = UP, delay = 0.05, life = 0.34, size = { { 0, R * 0.8 }, { 0.4, rr * 1.7 }, { 1, rr * 2 } }, alpha = { { 0, 0.95 }, { 0.4, 0.7 }, { 1, 0 } }, color = hot, bright = lit(1.7), rot = math.random() * 360 })
			if L.second and not o.small then
				s.plane("shockring", { at = V(at.X, gy + 0.09, at.Z), normal = UP, delay = 0.13, life = 0.42, size = { { 0, R }, { 0.4, rr * 2.3 }, { 1, rr * 2.7 } }, alpha = { { 0, 0.7 }, { 1, 0 } }, color = core, bright = lit(1.4), rot = math.random() * 360 })
			end
		end
		if L.floor and near and not o.noFloor and not o.small then
			local wet2 = M.style == "wind" or M.style == "sound" or M.style == "life" or M.style == "light"
			if not wet2 then
				Bl.ground(V(at.X, gy, at.Z), { radius = R * (0.9 + L.floor * 0.45), color = if M.style == "earth" or M.style == "steel" then nil else core, light = L.floor < 1, life = 1.3 + L.floor })
			end
		end
	end)
	if not many or M.hits % 2 == 1 then
		MoveBeats.body(M, at, R, t0 + 0.035)
	end
	if L.twice and not o.small then
		local wide = min(R, 4.5)
		-- (S-rank: a breath, then it goes again, half as big again)
		Fx.later(t0 + 0.17, function()
			land(L.force, 1.5)
			local s = S("shockring")
			if s then
				s.emit("shockring", { at = at, life = 0.32, size = { { 0, wide * 1.4 }, { 0.4, wide * 3.4 }, { 1, wide * 4 } }, alpha = { { 0, 0.8 }, { 1, 0 } }, color = WHITE:Lerp(core, 0.4), bright = lit(2), rot = math.random() * 360 })
			end
		end)
		MoveBeats.body(M, at + UP * R * 0.25, R * (if R > 4 then 1.1 else 1.4), t0 + 0.2)
	end
	local _ = edge
	return S("hitstar") ~= nil
end

-- ── a zone's floor ──
local FLOOR = { grave = "fissure", fire = "scorch", frost = "crack", crystal = "crack", storm = "arc", void = "vortex", light = "magic_circle", poison = "ring_soft", earth = "fissure", water = "ring_soft", wind = "swirl", steel = "shockring", life = "glyph_ring", mana = "glyph_ring", sound = "shockring" }
local TURN = { void = 60, light = 14, wind = 160, life = 18, mana = 22 }
function MoveBeats.floor(M: any, at: Vector3, r0: number, r1: number, t0: number, life: number, alpha: number?): boolean
	local tex = FLOOR[M.style] or "shockring"
	local s = S(tex, "plane")
	if not s then
		return false
	end
	local _, core, edge = tones(M)
	local a = alpha or 0.5
	local dark = M.style == "fire" or M.style == "earth"
	s.plane(tex, { at = at + V(0, 0.05, 0), normal = UP, delay = t0, life = life, size = { { 0, r0 * 2 }, { min(0.4, 0.25 / math.max(0.3, life)), r1 * 2 }, { 1, r1 * 2.04 } }, alpha = { { 0, 0 }, { 0.08, a }, { 0.75, a * 0.8 }, { 1, 0 } }, color = if dark then BLACK:Lerp(edge, 0.3) else core, bright = lit(1.25), rot = math.random() * 360, spin = TURN[M.style] or 0, dark = dark })
	if not low() and life > 0.8 and M.style ~= "mana" and M.style ~= "light" then
		-- (its edge, thin: where the zone ends)
		s.plane("ring", { at = at + V(0, 0.07, 0), normal = UP, delay = t0, life = life, size = { { 0, r0 * 2.4 }, { min(0.4, 0.25 / math.max(0.3, life)), r1 * 2.44 } , { 1, r1 * 2.44 } }, alpha = { { 0, 0 }, { 0.08, a * 0.8 }, { 0.8, a * 0.6 }, { 1, 0 } }, color = core, bright = lit(1.3) })
	end
	return true
end

-- ── a guard's shell: plates of light round the rim, facing out, never a wall of fog ──
function MoveBeats.shell(M: any, c: Vector3, R: number, seconds: number): boolean
	local s = S("hexplate", "plane")
	if not s then
		return false
	end
	local hot, core = tones(M)
	local count = if low() then 4 elseif R < 4 then 6 else 8
	for i = 1, count do
		local a = i / count * 2 * pi
		local out = V(cos(a), 0, sin(a))
		local near = R < 4
		s.plane("hexplate", { at = c + out * R * 0.97 + UP * (if near then 1.6 + (i % 2) * 2 else 2.4 + (i % 2) * 2.2), normal = out + UP * 0.25, faceCamera = true, delay = i * 0.025, life = seconds, size = if near then { { 0, 0.8 }, { 0.2, 2 }, { 1, 2.1 } } else { { 0, 2 }, { min(0.3, 0.2 / seconds), 4.6 }, { 1, 4.8 } }, alpha = { { 0, 0 }, { 0.05, 0.75 }, { 0.25, 0.3 }, { 0.85, 0.25 }, { 1, 0 } }, color = if i % 2 == 0 then hot else core, bright = lit(1.3) })
	end
	return true
end

-- ── a cut ──
function MoveBeats.arc(M: any, cf: CFrame, R: number, o: any?): boolean
	o = o or {}
	local hot, core = tones(M)
	local L = MoveBeats.level(M)
	F().later(o.t0 or 0, function()
		B().crescent(cf, { radius = R, span = o.span or 170, width = 0.5 + L.force * 0.14, color = core, light = hot, force = L.force, sweep = o.sweep or 0.09, dur = 0.24 + L.force * 0.05, mirror = o.mirror })
	end)
	return S("crescent", "plane") ~= nil
end

-- ── a beam ──
function MoveBeats.shaft(M: any, a: Vector3, b: Vector3, w: number, t0: number, hold: number): boolean
	local s = S("smear")
	if not s then
		return false
	end
	local hot, core = tones(M)
	local dir = (b - a).Unit
	local L = (b - a).Magnitude
	local Fx = F()
	Fx.later(t0, function()
		local rot = B().angle(dir)
		-- its mouth: the air opening, twice; and streaks running down it
		for i = 0, 1 do
			s.plane("shockring", { at = a + dir * (0.6 + i * 1.6), normal = dir, faceCamera = true, delay = i * 0.05, life = 0.3, size = { { 0, w * 1.4 }, { 0.4, w * (4.4 - i) }, { 1, w * (5.4 - i) } }, alpha = { { 0, 1 }, { 1, 0 } }, color = if i == 0 then hot else core, bright = lit(1.8), rot = math.random() * 360 })
		end
		local steps = max(2, min(7, floor(L / 6)))
		for i = 1, steps do
			local u = (i - 0.5) / steps
			s.emit("smear", { at = a + dir * L * u, vel = dir * 26, delay = u * 0.07, life = hold * 0.7 + 0.1, size = { { 0, w * 1.7 }, { 0.5, w * 1.2 }, { 1, w * 0.3 } }, aspect = (L / steps) * 1.5 / max(0.5, w * 1.7), alpha = { { 0, 0.9 }, { 0.6, 0.7 }, { 1, 0 } }, color = if i % 2 == 0 then hot else WHITE:Lerp(core, 0.6), bright = lit(1.9), rot = rot })
		end
		-- its end: held, flickering, for as long as it burns
		local beats = max(1, floor(hold / 0.09))
		for i = 0, beats do
			s.emit("hitstar", { at = b, delay = 0.05 + i * 0.09, life = 0.1, size = w * (3.4 + math.random() * 1.2), alpha = { { 0, 1 }, { 1, 0.3 } }, color = hot, bright = lit(2.2), rot = math.random() * 360 })
		end
	end)
	return true
end

-- ── the big moments that aren't a move ─────────────────────────────────────────────────
local function record(color: Color3, floorY: number, style: string, tier: number): any
	return { pal = { core = color, glow = WHITE:Lerp(color, 0.45), dark = color:Lerp(BLACK, 0.7) }, tier = tier, s = 1.5, q = if low() then 0.45 else 1, floor = floorY, style = style }
end
local STYLE_OF = { grave = "grave", fire = "fire", frost = "frost", lightning = "storm", wind = "wind", earth = "earth", water = "water", holy = "light", void = "void", venom = "poison", life = "life", mana = "mana", sound = "sound" }
-- A HUNTER RISES (a rank, an awakening, a class upgrade): everything round their feet drawn in
-- for `wait` seconds, then out: a star over them, lines of light each their own height, two rings,
-- the floor split. feet: on the floor. o: { color, element, tier (1..6), wait }
function MoveBeats.rise(feet: Vector3, o: any): boolean
	local s = S("star4")
	local color = o.color or Color3.fromRGB(140, 200, 255)
	local wait = o.wait or 1.2
	local tier = math.clamp(o.tier or 4, 1, 6)
	local Fx = F()
	local chest = feet + UP * 3
	if s then
		s.plane("ring", { at = feet + UP * 0.08, normal = UP, life = wait, size = { { 0, 26 }, { 1, 5 } }, alpha = { { 0, 0 }, { 0.3, 0.6 }, { 1, 1 } }, color = color, bright = lit(1.6) })
		s.plane("magic_circle", { at = feet + UP * 0.05, normal = UP, life = wait + 1.4, size = { { 0, 5 }, { wait / (wait + 1.4), 12 }, { 1, 15 } }, alpha = { { 0, 0 }, { 0.2, 0.55 }, { 0.8, 0.45 }, { 1, 0 } }, color = color, bright = lit(1.3), spin = 24 })
		s.emit("speedlines", { at = chest, life = wait, size = { { 0, 17 }, { 1, 6 } }, alpha = { { 0, 0 }, { 0.7, 0.6 }, { 1, 1 } }, color = color, bright = lit(1.4), spin = 40 })
	end
	local lines = if low() then 5 else 8 + tier
	for i = 1, lines do
		local a = i * 2.399
		local r = 1.6 + (i % 4) * 0.75
		local p = feet + V(cos(a) * r, 0, sin(a) * r)
		-- (thin ones climbing while it gathers, tall ones as it goes)
		Fx.later(wait * i / lines * 0.9, function()
			Fx.streak(p, p + UP * (2.5 + (i % 3)), color, 0.13, 0.35)
		end)
		Fx.later(wait + (i % 5) * 0.025, function()
			Fx.streak(p, p + UP * (9 + (i % 5) * 3.2 + tier), WHITE:Lerp(color, 0.4), 0.42, 0.55)
		end)
	end
	local M = record(color, feet.Y, STYLE_OF[o.element or ""] or "light", tier)
	Fx.later(wait, function()
		if s then
			s.emit("star4", { at = chest + UP * 1.5, life = 0.7, size = { { 0, 2 }, { 0.12, 10 + tier }, { 1, 1 } }, aspect = 0.5, alpha = { { 0, 1 }, { 0.6, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.3), bright = lit(2.6) })
			for i = 0, 1 do
				s.plane("shockring", { at = feet + UP * 0.1, normal = UP, delay = i * 0.12, life = 0.6, size = { { 0, 4 }, { 0.4, 20 + i * 12 }, { 1, 26 + i * 14 } }, alpha = { { 0, 1 }, { 0.4, 0.7 }, { 1, 0 } }, color = if i == 0 then WHITE:Lerp(color, 0.4) else color, bright = lit(1.8), rot = i * 140 })
			end
		end
		MoveBeats.body(M, chest, 3.2, 0.03)
		B().ground(feet, { radius = 4 + tier * 0.8, color = color, life = 2.4 })
		Fx.light(chest, color, 12, 10, 40, 0.9)
	end)
	return s ~= nil
end
-- A BOSS TURNS: black, then its own colour out of it, the floor broken under it, twice over
function MoveBeats.turn(pos: Vector3, floorY: number, color: Color3, size: number?): boolean
	local Fx = F()
	local R = math.clamp(size or 5, 3, 12)
	local M = record(color, floorY, "void", 6)
	M.level = { force = 3, body = 1, ring = true, floor = 1.2, lines = true, second = true, dark = true }
	MoveBeats.gather(M, pos, 0.22)
	Fx.later(0.2, function()
		MoveBeats.hit(M, pos, { R = R, dir = UP, noFloor = true })
		local f = record(color, floorY, "fire", 6)
		for i = 1, if low() then 3 else 6 do
			local a = i / 6 * 2 * pi
			MoveBeats.body(f, V(pos.X + cos(a) * R * 1.5, floorY + 1, pos.Z + sin(a) * R * 1.5), R * 0.5, i * 0.03)
		end
		-- (never red: red on the floor is where it will hit, and this net of cracks, as wide as the hall, hits nobody)
		B().ground(V(pos.X, floorY, pos.Z), { radius = R * 2.4, color = MoveBeats.CRACKS, life = 2, rocks = 12 })
		Fx.light(pos, color, 14, 12, 46, 1)
	end)
	return true
end
MoveBeats.CRACKS = Color3.fromRGB(176, 204, 255)
-- WHAT A MONSTER LANDS (client/MonsterAnim's bursts, breaths, quakes): the element's own body where
-- it hit and the floor broken to the size it reached. The impact itself is CombatFx's.
function MoveBeats.monster(at: Vector3, floorY: number, color: Color3, element: string?, r: number, breakFloor: boolean?): boolean
	if not MoveBeats.ready() or F().share(at) <= 0 then
		return false
	end
	local style = STYLE_OF[element or ""]
	local M = record(color, floorY, style or "earth", if r >= 10 then 4 elseif r >= 6 then 3 else 2)
	if style then
		MoveBeats.body(M, at, math.clamp(r * 0.55, 1.6, 6), 0)
	end
	if breakFloor ~= false and at.Y - floorY < 6 then
		B().ground(V(at.X, floorY, at.Z), { radius = math.clamp(r * 0.8, 2, 12), color = if style then color else nil, life = 1.6, rocks = math.clamp(math.floor(r), 3, 12) })
	end
	return true
end
-- A BOSS FALLS: one line through it, a breath, then it goes: three beats, each wider
function MoveBeats.fall(pos: Vector3, floorY: number, color: Color3, size: number?): boolean
	local Fx, Bl = F(), B()
	local R = math.clamp(size or 5, 3, 12)
	Bl.felled(pos, { rank = 8, color = color, floor = floorY, line = V(1, 0.5, 0) })
	local M = record(color, floorY, "mana", 6)
	M.level = { force = 2.6, body = 1.2, ring = true, floor = 1, lines = true, second = true }
	for i, t in { 0.42, 0.62, 0.86 } do
		Fx.later(t, function()
			MoveBeats.hit(M, pos + V((i % 2 * 2 - 1) * R * 0.35, (i - 2) * R * 0.25, 0), { whole = true, R = R * (0.5 + i * 0.25), dir = UP, noFloor = i < 3 })
		end)
	end
	Fx.later(1, function()
		Fx.motes(pos, WHITE:Lerp(color, 0.4), if low() then 8 else 22, 1.6)
		local s = S("rays")
		if s then
			s.emit("rays", { at = pos, life = 1.4, size = { { 0, R }, { 1, R * 5 } }, alpha = { { 0, 0.7 }, { 1, 0 } }, color = color, bright = lit(1.4), spin = 14 })
		end
	end)
	return true
end

return MoveBeats
