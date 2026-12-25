--[[
	THE BODY OF A MOVE (BitLeveling, client): the big, plain-to-see shape under its fine lines.

	Measured from the fight camera (tools/vfx/see_moves: 14 studs behind you, 7 up), most moves were a
	stick of light two pixels wide: a thrust runs straight away from the camera behind your own back, a
	ring lies flat, a cut is thinner than a sword. These are the shapes that read from there, each in the
	move's own colour, with soft edges (never a slab or a sheet) and gone inside half a second:

		FxBody.haze(P, at, size, life, o)       a soft light of its colour, for the rest to stand in
		FxBody.spear(P, a, b, k)                a thrust: the air opening in rings across its way, its
		                                        long blades running in to one point, and that point bursting
		FxBody.sweep(P, cf, r, life, k)         a cut: three edges behind one another, thick in the middle
		FxBody.touch(P, at, R, k)               where it lands: a star across it, petals of light, a haze
		FxBody.wall(P, at, R, k)                a ring that stands up: a crown of blades running outward
		FxBody.ward(P, at(), R, life, k)        round a body: ribs of light rising from the floor
		FxBody.beacon(P, at, R, life, k)        something set down: a shaft over it and light at its foot
		FxBody.muzzle(P, at, dir, k)            the moment it leaves the hand

	k: how strong (0.5 a tick, 1 its usual, 1.5 its best). Built of client/FxPieces and the pooled
	pictures only: capped, lighter on Low and for others, and always under a monster's warning marks.
]]
local FxPieces = require(script.Parent:WaitForChild("FxPieces"))
local FxBody = {}
local X: any = FxPieces
local V, A = Vector3.new, CFrame.Angles
local UP = V(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)
local cos, sin, pi, max, min, clamp = math.cos, math.sin, math.pi, math.max, math.min, math.clamp
local line, later, flat, round = X.line, X.later, X.flat, X.round

-- how much bigger a move of a higher rank stands (its tier 1..6)
local function grow(P: any): number
	return 1 + 0.11 * ((P.tier or 1) - 1)
end
local function across(d: Vector3): Vector3
	return V(-d.Z, 0, d.X)
end
local function pic(name: string, kind: string?): any
	return X.sprites(name, kind)
end
local function camera(): CFrame?
	local ok, cf = pcall(function()
		return (workspace.CurrentCamera :: any).CFrame
	end)
	return if ok then cf else nil
end

-- (others' are thinner: P.me false)
function FxBody.haze(P: any, at: Vector3, size: number, life: number, o: any?)
	o = o or {}
	local s = pic("glow")
	if not s or (P.low and not P.me) then
		return
	end
	local a = (o.a or 0.62) * (if P.me then 1 else 0.6)
	-- (a puff of its colour: a glow alone is a quarter as wide as it is asked for)
	s.emit("puff", { own = P.me, at = at, delay = o.t0, follow = o.follow, life = life, size = { { 0, size * 0.5 }, { 0.25, size * 0.9 }, { 1, size * (o.swell or 1.1) } }, alpha = { { 0, a * 0.6 }, { 0.12, a }, { 0.5, a * 0.75 }, { 1, 0 } }, color = o.color or P.hue, color1 = o.color1 or P.deep, bright = o.bright or 1.3, spin = 40 })
	if not o.plain then
		s.emit("glow", { own = P.me, at = at, delay = o.t0, follow = o.follow, life = life * 0.7, size = { { 0, size }, { 0.25, size * 1.6 }, { 1, size } }, alpha = { { 0, a }, { 0.3, a }, { 1, 0 } }, color = P.hot:Lerp(P.hue, 0.5), color1 = P.hue, bright = 1.8 })
	end
end
local haze = FxBody.haze

-- a star of long uneven blades across your view, at a point
local function star(P: any, at: Vector3, R: number, n: number, life: number, o: any?)
	o = o or {}
	local c = camera()
	local r, u = if c then c.RightVector else V(1, 0, 0), if c then c.UpVector else UP
	local a0 = o.turn or 0.35
	for i = 1, n do
		local a = a0 + i / n * 2 * pi
		local long = R * (if i % 2 == 0 then 0.62 else 1) * (0.9 + (i * 37 % 7) * 0.03)
		local d = r * cos(a) + u * sin(a)
		-- (each a curved blade, so it can be broad and still never a bar)
		local bow = (u * cos(a) - r * sin(a)) * long * 0.13
		line(P, at + d * R * 0.08, at + d * long, clamp(R * 0.24, 0.7, 2.2), 0.02, life * (if i % 2 == 0 then 0.8 else 1), { t0 = o.t0, bend = bow, grow = true, color = if i % 2 == 0 then P.hot else P.hue, color1 = P.hue, bright = 2.6 })
	end
end

function FxBody.touch(P: any, at: Vector3, R: number, k: number)
	local G = grow(P)
	R = clamp(R * 0.95, 3.5, 10) * G * (0.8 + 0.2 * k)
	local life = 0.28 + 0.06 * min(2, k)
	at += UP * 0.6
	haze(P, at, min(10, R * 1.6), life + 0.1, { a = 0.45 + 0.2 * min(1.4, k) })
	star(P, at, R, if P.low then 4 elseif P.me then 8 else 5, life)
	local s = pic("star")
	if s then
		s.emit("star", { own = P.me, at = at, life = life * 0.7, size = { { 0, R * 0.9 }, { 0.3, min(9, R * 1.9) }, { 1, R * 0.8 } }, alpha = { { 0, 1 }, { 0.5, 0.95 }, { 1, 0 } }, color = WHITE:Lerp(P.hot, 0.35), color1 = P.hot, bright = 4, rot = 20 })
	end
end

function FxBody.muzzle(P: any, at: Vector3, dir: Vector3, k: number)
	local G = grow(P)
	local d = flat(dir)
	-- (seen from behind, a ring across its way is a whole circle round your own outline)
	local s = pic("ringdash", "plane")
	local R = (2.7 + 0.8 * k) * G
	if s then
		s.plane("ringdash", { own = P.me, at = at + d * 2.4 + UP * 0.5, normal = d, thick = 0.11, faceCamera = true, life = 0.26, size = { { 0, R * 0.9 }, { 0.4, R * 2 }, { 1, R * 2.5 } }, alpha = { { 0, 0.95 }, { 0.5, 0.75 }, { 1, 0 } }, color = P.hue, color1 = P.hue, bright = 1.8, rot = 40, spin = 200 })
	end
	-- (either side of the body, where the body doesn't hide it)
	for _, j in if P.low then { 1 } else { -1, 1 } do
		haze(P, at + d * 1.2 + across(d) * j * R * 0.8 - UP * 0.8, min(9, R * 1.25), 0.28, { a = 0.5, plain = true })
	end
end

function FxBody.spear(P: any, a: Vector3, b: Vector3, k: number)
	local way = b - a
	local L = way.Magnitude
	if L < 2 then
		return
	end
	local d = way.Unit
	local G = grow(P)
	local side = if math.abs(d.Y) > 0.9 then V(1, 0, 0) else across(flat(d))
	local over = side:Cross(d).Unit
	local w = clamp(0.62 + 0.26 * k, 0.6, 0.95)
	local wide = (0.9 + 0.35 * k) * G
	-- its long blades: a body either side of the middle, bowed out and shut again at the point
	for _, j in if P.low then { 0 } else { -1, 1, 0 } do
		local off = side * j * wide * 0.55 + over * (if j == 0 then wide * 0.45 else 0)
		line(P, a + off * 0.8, b, 0.05, w * (if j == 0 then 1.7 else 1.3), 0.28, { grow = true, fold = true, bend = off * 1.5, color = P.hue, color1 = P.hue, bright = 1.8, tr = 0.08 })
	end
	line(P, a, b + d * 1.2, 0.05, w * 0.42, 0.2, { grow = true, fold = true, color = P.hot, color1 = WHITE, bright = 7 })
	-- the air opens across its way, wider as it goes
	local s = pic("ringdash", "plane")
	if s and L > 5 and math.abs(d.Y) < 0.75 then
		for i, f in if P.low or not P.me then { 0.9 } else { 0.3, 0.62, 0.95 } do
			local R = (2 + 1.7 * f) * G * (0.8 + 0.25 * k)
			s.plane("ringdash", { own = P.me, at = a:Lerp(b, f), normal = d, thick = 0.1, faceCamera = true, delay = (i - 1) * 0.03, life = 0.28, size = { { 0, R * 0.8 }, { 0.4, R * 2 }, { 1, R * 2.6 } }, alpha = { { 0, 1 }, { 0.5, 0.8 }, { 1, 0 } }, color = if i % 2 == 0 then P.hot else P.hue, color1 = P.hue, bright = 2, rot = i * 50, spin = 160 })
		end
	end
	FxBody.muzzle(P, a, d, k * 0.8)
	FxBody.touch(P, b, 3.8 + k, k)
end

function FxBody.sweep(P: any, cf: CFrame, r: number, life: number, k: number)
	local G = grow(P)
	local c, right, ahead, up = cf.Position, cf.RightVector, cf.LookVector, cf.UpVector
	r = clamp(r, 3.5, 24)
	life = max(0.3, life)
	local wide = clamp((1.3 + 0.6 * k) * G, 1.4, 2.7)
	local function on(a: number, q: number): Vector3
		return c + (right * sin(a) + ahead * cos(a)) * r * q
	end
	-- (q: how far in it runs; w: how thick; when it comes; its colours)
	local edges = {
		{ 1, 1, 0, P.hue, P.hue, 1.8, 0.05, 1 },
		{ 1.01, 0.42, 0, P.hot, WHITE, 7, 0, 0.75 },
	}
	if not P.low then
		table.insert(edges, { 0.8, 0.8, 0.03, P.hue, P.deep, 1.5, 0.3, 1.1 })
		if P.me then
			table.insert(edges, { 0.62, 0.55, 0.06, P.deep, P.hue, 1.4, 0.42, 1.15 })
		end
	end
	for i, e in edges do
		for _, half in { { -1.35, 0.12, -0.62, 0 }, { 0.12, 1.35, 0.74, 0.035 } } do
			local a, b = on(half[1], e[1]), on(half[2], e[1])
			local bow = on(half[3], e[1]) - (a + b) / 2
			local first = half[4] == 0
			local w = wide * e[2]
			line(P, a, b, if first then 0.02 else w, if first then w else 0.02, life * e[8], { t0 = e[3] + half[4], bend = bow, grow = true, linger = i ~= 2, color = e[4], color1 = e[5], bright = e[6], tr = e[7] })
		end
	end
	-- the light it leaves on the way: at its thick middle and its two quarters
	for i, a in if P.low then { 0.1 } else { 0.1, -0.75, 0.9 } do
		haze(P, on(a, 0.85) + up * 0.1, clamp(r * 0.62, 4, 9) * (if i == 1 then 1.1 else 0.8), life * 0.9, { t0 = (i - 1) * 0.025, a = 0.45 })
	end
	local s = pic("star")
	if s then
		s.emit("star", { own = P.me, at = on(0.35, 1), delay = 0.03, life = 0.18, size = { { 0, 1.5 * G }, { 0.35, 4 * G }, { 1, 1 } }, alpha = { { 0, 1 }, { 0.6, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(P.hot, 0.3), color1 = P.hot, bright = 4, rot = 15 })
	end
end

function FxBody.wall(P: any, at: Vector3, R: number, k: number)
	local G = grow(P)
	local g = X.onFloor(P, at, 0.1)
	R = clamp(R, 2.5, 30)
	local n = if P.low then 6 elseif P.me then clamp(math.floor(7 + R * 0.5), 8, 16) else 7
	local h = (1.8 + 1.5 * k) * G * clamp(R / 8, 0.7, 1.7)
	local life = 0.34 + R * 0.006
	for i = 1, n do
		local d = round(i / n * 2 * pi + 0.2)
		local from = g + d * R * 0.35
		line(P, from, from + UP * h * (0.75 + (i % 3) * 0.22) + d * h * 0.35, clamp(h * 0.34, 0.8, 1.9), 0.03, life, { move = d * R * 0.6, bend = -d * h * 0.16, linger = true, color = P.hue, color1 = P.hot, bright = 1.8, tr = 0.05 })
	end
	local puffs = if P.low then 0 elseif P.me then 5 else 3
	for i = 1, puffs do
		local d = round(i / puffs * 2 * pi)
		haze(P, g + d * R * 0.62 + UP * 0.8, clamp(R * 0.8, 3.5, 9), life, { a = 0.42 })
	end
	haze(P, g + UP, clamp(R * 1.3, 4, 10), life * 0.8, { a = 0.5 })
end

function FxBody.ward(P: any, at: () -> Vector3, R: number, life: number, k: number)
	local G = grow(P)
	R = clamp(R, 2.6, 12)
	local n = if P.low then 4 elseif P.me then 8 else 5
	local base = at()
	local g = X.onFloor(P, base, 0.1)
	local h = (5.5 + 1.4 * k) * G
	-- (they rise out of the floor and lean in over the head, like the ribs of a bell)
	for i = 1, n do
		local d = round(i / n * 2 * pi + 0.4)
		local foot, head = g + d * R, g + d * R * 0.45 + UP * h
		line(P, foot, head, 1.05 + 0.2 * k, 0.03, life, { t0 = (i % 3) * 0.02, bend = d * R * 0.42, grow = true, linger = true, color = P.hue, color1 = P.hot, bright = 1.9, tr = 0.05 })
	end
	haze(P, base + UP * 0.4, min(10, R * 2.4), life, { a = 0.4, follow = function()
		local ok, now = pcall(at)
		return if ok then now - base else Vector3.zero
	end })
	local s = pic("ringdash", "plane")
	if s then
		s.plane("ringdash", { own = P.me, at = g, normal = UP, life = life, size = { { 0, R * 1.2 }, { 0.3, R * 2.3 }, { 1, R * 2.7 } }, alpha = { { 0, 1 }, { 0.6, 0.8 }, { 1, 0 } }, color = P.hot, color1 = P.hue, bright = 2.2, spin = 90 })
	end
end

function FxBody.beacon(P: any, at: Vector3, R: number, life: number, k: number)
	local G = grow(P)
	local g = X.onFloor(P, at, 0.1)
	local h = (7 + 3 * k) * G
	local c = camera()
	local x = if c then flat(c.RightVector) else V(1, 0, 0)
	for _, j in if P.low then { 1 } else { -1, 1 } do
		line(P, g + UP * h, g, 0.03, 1 + 0.35 * k, life, { bend = x * j * (0.5 + 0.25 * k), linger = true, color = P.hot, color1 = P.hue, bright = 2, tr = 0.05 })
	end
	for i = 1, if P.low then 2 else 5 do
		local d = round(i / 5 * 2 * pi + 0.5)
		line(P, g + d * 0.5, g + d * clamp(R * 0.6, 1.6, 5) + UP * (2.4 + 0.8 * k) * G, 1.1, 0.02, life * 0.8, { grow = true, linger = true, bend = -UP * 0.8, color = P.hue, color1 = P.hot, bright = 1.8, tr = 0.05 })
	end
	haze(P, g + UP * 1.4, clamp(R * 1.5, 5, 10), life, { a = 0.5 })
end

return FxBody
