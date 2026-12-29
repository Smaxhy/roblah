--[[
	THE BODY OF A MOVE (BitLeveling, client): the big, plain-to-see shape under its fine lines.

	Measured from the fight camera (tools/vfx/see_moves: 14 studs behind you, 7 up), a quarter of the
	moves were a stick of light two pixels wide: a thrust runs straight away from the camera behind your
	own back, a ring lies flat, a cut is thinner than a sword. These are the shapes that read from there.
	Each is in the move's own colour and drawn in its class's own hand, soft-edged (never a slab or a
	sheet) with one hard line of light in it, so it is there even where a picture isn't, and gone inside
	half a second:

		FxBody.haze(P, at, size, life, o)       a soft light of its colour, for the rest to stand in
		FxBody.blade(P, a, b, w, life, o)       one blade of light, its line inside it
		FxBody.spear(P, a, b, k)                a thrust: the air opening in rings across its way, its
		                                        long blades running in to one point, and that point bursting
		FxBody.sweep(P, cf, r, life, k)         a cut: edges behind one another, thick in the middle
		FxBody.touch(P, at, R, k)               where it lands
		FxBody.wall(P, at, R, k)                a ring that stands up and runs outward
		FxBody.ward(P, at(), R, life, k)        round a body
		FxBody.beacon(P, at, R, life, k)        something set down: a shaft over it and light at its foot
		FxBody.muzzle(P, at, dir, k)            the moment it leaves the hand

	k: how strong (0.5 a tick, 1 its usual, 1.5 its best). Built of client/FxPieces and the pooled
	pictures only: capped, lighter on Low and for others, and always under a monster's warning marks.

	THE HANDS (HAND): fighter flames, tanker the ribs of a bell, mage hoops, assassin hooked cuts low
	round the feet, ranger winds, healer petals.
]]
local Workspace = game:GetService("Workspace")
local FxPieces = require(script.Parent:WaitForChild("FxPieces"))
local Shipped: any = require(script.Parent:WaitForChild("FxShipped"))
local Figure: any = require(script.Parent:WaitForChild("FxFigure"))
local FxBody = {}
local X: any = FxPieces
local V = Vector3.new
local UP = V(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)
local cos, sin, pi, max, min, clamp, floor = math.cos, math.sin, math.pi, math.max, math.min, math.clamp, math.floor
local line, flat, round, later = X.line, X.flat, X.round, X.later

-- how much bigger a move of a higher rank stands (its tier 1..6: 1.12 to 1.5; under that a weapon's own
-- small arts filled less of the screen than the grass)
local function grow(P: any): number
	return (1.12 + 0.076 * ((P.tier or 1) - 1)) * (1 + ((if P.wide then 1 else P.lift or 1) - 1) * 0.6)
end
local function across(d: Vector3): Vector3
	return V(-d.Z, 0, d.X)
end
local function pic(name: string, kind: string?): any
	return X.sprites(name, kind)
end
local function view(): (Vector3, Vector3)
	local ok, cf = pcall(function()
		return (Workspace.CurrentCamera :: any).CFrame
	end)
	if ok and cf then
		return cf.RightVector, cf.UpVector
	end
	return V(1, 0, 0), UP
end
-- how many of n: all for you, fewer for others and on Low (never fewer than 2)
local function some(P: any, n: number): number
	return max(2, floor(n * (if P.low then 0.5 else 1) * (if P.me then 1 else 0.6) * (if P.half then (if P.low then 0.75 else 0.55) else 1) + 0.5))
end
-- under client/UltFx's own figure (an R or a T it draws) the wall, the ward and the beacon stand at half,
-- and none of it crosses the caster's own back
local function under(P: any): any
	if not P.big or P.half then
		return P
	end
	local q = table.clone(P)
	q.half = true
	return q
end
local function eyeAt(): Vector3?
	local ok, eye = pcall(function()
		return (Workspace.CurrentCamera :: any).CFrame.Position
	end)
	return if ok then eye else nil
end
-- (a stroke between your camera and you would be the whole screen: the nearer it comes the thinner it is,
-- so it never looks broader than one at your own place, and right at the lens there is none. 0..1)
local function near(P: any, a: Vector3, b: Vector3, move: Vector3?): number
	local eye = eyeAt()
	if not eye then
		return 1
	end
	local ref = clamp((P.at - eye).Magnitude, 8, 18) * 0.9
	local best = math.huge
	for _, p in { a, (a + b) / 2, b } do
		best = min(best, (p - eye).Magnitude, if move then (p + move - eye).Magnitude else math.huge)
	end
	return clamp((best - ref * 0.3) / (ref * 0.7), 0, 1)
end
local function acrossBack(P: any, p: Vector3): boolean
	local eye = eyeAt()
	if not eye then
		return false
	end
	local way = P.at - eye
	local L = way.Magnitude
	if L < 1 then
		return false
	end
	local along = (p - eye):Dot(way.Unit)
	return along < L + 0.5 and (eye + way.Unit * along - p).Magnitude < 2.4
end
-- AN ORDINARY MOVE HAS A SHARE OF YOUR SCREEN, and an ultimate or a Monarch's move the rest: past SHARE of it
-- alight within a third of a second, what is still to come of that cast is drawn thinner (never gone).
-- What a stroke takes: its length and its width as your camera sees them. 0.4..1
FxBody.SHARE = 0.32
-- (what one cast has had so far, over all its beats: every beat of a move comes with an `I` of its own)
local casts: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local NOBODY = {}
local function castOf(P: any): any
	local I = P.I
	if not I then
		return P
	end
	local who, id, now = I.model or NOBODY, I.def and I.def.id, os.clock()
	local c = casts[who]
	if not c or c.id ~= id or now - c.used > 1.2 then
		c = { id = id }
		casts[who] = c
	end
	c.used = now
	return c
end
local function ordinary(P: any): boolean
	local I = P.I
	return not P.low and P.me and I ~= nil and not P.ult and I.slot ~= "G" and not (I.def and I.def.monarch)
end
local function share(P: any, a: Vector3, b: Vector3, w: number): number
	if not ordinary(P) then
		return 1
	end
	local I = castOf(P)
	local eye = eyeAt()
	if not eye then
		return 1
	end
	local now = os.clock()
	local s = I.shared
	if not s or now - s.t > 0.35 then
		s = { t = now, had = 0 }
		I.shared = s
	end
	local D = max(5, ((a + b) / 2 - eye).Magnitude)
	-- (and none is broader to you than one at the fight itself: what stands beside your camera stays slim)
	local slim = min(1, D * 0.095 / max(w, 0.1))
	-- (0.7: half the height of the picture at one stud away; it is 1.78 times as wide)
	local k = clamp(1.5 - s.had / FxBody.SHARE, 0.4, 1)
	k = min(k, slim)
	s.had += min((b - a).Magnitude, D * 1.6) * w * k * 0.8 / (D * D * 0.7 * 0.7 * 4 * 1.78)
	return k
end
FxBody.HAND = { fighter = "flame", tanker = "bell", mage = "hoop", assassin = "hook", ranger = "wind", healer = "petal" }
local function hand(P: any): string
	return FxBody.HAND[P.class] or "flame"
end

-- w: how thick it reads. A stroke of its colour, broad at its root and gone at its tip, a hot line down it
-- and (yours, not on Low) the engine's soft glow round it. The stroke and the line need no picture.
-- o: t0, alpha, bend, grow, fold, move, color, thin (no hot line), both (as broad at its far end: a stroke
-- across you, or along the floor)
function FxBody.blade(P: any, a: Vector3, b: Vector3, w: number, life: number, o: any?)
	o = o or {}
	if P.half and acrossBack(P, (a + b) / 2 + (o.bend or Vector3.zero)) then
		return
	end
	local n = near(P, a, b, o.move)
	if n < 0.12 then
		return
	end
	w *= n * share(P, a, b, w)
	if P.fig then
		-- (in the move's matter: client/FxFigure)
		local q = table.clone(o)
		q.calm = o.calm ~= false
		Figure.stroke(P, a, b, w, life, q)
		return
	end
	local hue = o.color or P.hue
	local alpha = (o.alpha or 1) * (if P.me then 1 else 0.75)
	local bend = o.bend or (b - a):Cross(UP + V(0.01, 0, 0.02)).Unit * 0.12 -- (never quite straight)
	local set = { t0 = o.t0, bend = bend, grow = o.grow, fold = o.fold, move = o.move, brush = true, color = hue, color1 = o.color1 or hue, bright = 2, tr = 1 - 0.8 * alpha }
	-- (on Low there are half as many and no soft glow round them: each is broader and stays a little longer)
	if P.low then
		w, life = w * 1.45, life * 1.15
	end
	w = min(w, if P.low then 4.2 else 3.2)
	if o.both then
		-- (thick in its middle: two strokes from there)
		local mid = (a + b) / 2 + bend
		local q = bend * 0.25
		for _, e in { a, b } do
			local s = table.clone(set)
			local lap = (mid - e).Unit * w * 0.5
			s.bend = q
			line(P, mid + lap, e, w, 0.04, life, s)
		end
	else
		line(P, a, b, w, 0.05, life, set)
	end
	if not o.thin then
		local c = clamp(w * 0.3, 0.16, 0.6)
		line(P, a, b, c, c * 0.3, life * 0.8, { t0 = o.t0, bend = bend, grow = o.grow, fold = o.fold, move = o.move, linger = true, soft = true, color = P.hot, color1 = WHITE:Lerp(P.hot, 0.5), bright = 5 })
	end
	if P.me and not P.low then
		local go = if P.shift then P.shift() else Vector3.zero
		Shipped.blade({ own = true, a = a + go, b = b + go, w = w * 1.7, life = life, delay = o.t0, bend = bend, grow = o.grow, fold = o.fold, move = o.move, alpha = 0.7 * alpha, color = hue, color1 = P.deep, bright = 1.6 })
	end
end
local blade = FxBody.blade

function FxBody.haze(P: any, at: Vector3, size: number, life: number, o: any?)
	o = o or {}
	local s = pic("glow")
	if not s or (P.low and not P.me) then
		return
	end
	local a = (o.a or 0.6) * (if P.me then 1 else 0.6)
	-- (a puff of its colour: a glow alone is a quarter as wide as it is asked for)
	s.emit("puff", { own = P.me, at = at, delay = o.t0, follow = o.follow, life = life, size = { { 0, size * 0.5 }, { 0.25, size * 0.9 }, { 1, size * (o.swell or 1.1) } }, alpha = { { 0, a * 0.6 }, { 0.12, a }, { 0.5, a * 0.75 }, { 1, 0 } }, color = o.color or P.hue, color1 = o.color1 or P.deep, bright = o.bright or 1.3, spin = 40 })
	if not o.plain then
		s.emit("glow", { own = P.me, at = at, delay = o.t0, follow = o.follow, life = life * 0.7, size = { { 0, size }, { 0.25, size * 1.6 }, { 1, size } }, alpha = { { 0, a }, { 0.3, a }, { 1, 0 } }, color = P.hot:Lerp(P.hue, 0.5), color1 = P.hue, bright = 1.8 })
	end
end
local haze = FxBody.haze

-- the dashed ring, across `way` or flat on the floor
local function dashes(P: any, at: Vector3, way: Vector3, R: number, life: number, o: any?)
	o = o or {}
	local s = pic("ringdash", "plane")
	if s then
		s.plane("ringdash", { own = P.me, at = at, normal = way, thick = o.thick or 0.1, faceCamera = o.face, delay = o.t0, life = life, size = { { 0, R * 0.8 }, { 0.4, R * 2 }, { 1, R * (o.to or 2.5) } }, alpha = { { 0, 1 }, { 0.5, 0.85 }, { 1, 0 } }, color = o.color or P.hue, color1 = P.hue, bright = 2, rot = o.rot or 40, spin = o.spin or 180 })
	end
end
local function sparkle(P: any, at: Vector3, R: number, life: number)
	local s = pic("star")
	if s then
		s.emit("star", { own = P.me, at = at, life = life, size = { { 0, R * 0.9 }, { 0.3, min(9, R * 1.9) }, { 1, R * 0.8 } }, alpha = { { 0, 1 }, { 0.5, 0.95 }, { 1, 0 } }, color = WHITE:Lerp(P.hot, 0.35), color1 = P.hot, bright = 4, rot = 20 })
	end
end

-- WHAT HANGS IN THE AIR AFTER IT, each element's own way: embers climb, ice turns and sinks, chips and
-- dust drop, motes of light rise. It is what an ultimate has over a flat blow: something is still moving when
-- the light is gone. { which (client/FxPieces.AIR), how many }
local AIR: { [string]: { { any } } } = {
	fire = { { "ember", 22 }, { "spark", 10 } },
	frost = { { "flake", 18 }, { "splinter", 8 } },
	venom = { { "bubble", 14 }, { "mote", 8 } },
	water = { { "drop", 18 }, { "bubble", 7 } },
	wind = { { "leaf", 12 }, { "mote", 8 } },
	lightning = { { "spark", 24 }, { "mote", 6 } },
	void = { { "mote", 20 }, { "ember", 6 } },
	holy = { { "mote", 24 }, { "spark", 5 } },
	life = { { "leaf", 11 }, { "mote", 12 } },
	mana = { { "mote", 20 }, { "spark", 6 } },
	sound = { { "mote", 14 }, { "spark", 8 } },
	earth = { { "chip", 14 }, { "dust", 5 }, { "ember", 6 } },
	physical = { { "spark", 18 }, { "chip", 6 }, { "dust", 3 } },
	grave = { { "mote", 16 }, { "chip", 7 }, { "ember", 5 } },
}
local FLOORS = { chip = true, dust = true } -- (these are the floor's own colour, the rest the move's)
function FxBody.air(P: any, at: Vector3, R: number, k: number)
	-- (one patch at a time for each cast, however many strokes it has: they share their emitters with all)
	local seen = P.I or P
	local now = os.clock()
	if now - (seen.aired or -9) < 0.1 then
		return
	end
	seen.aired = now
	R = clamp(R, 2, 14)
	local much = (0.62 + 0.12 * (P.tier or 1)) * k * clamp(R / 5, 1, 2) * (if P.low then 0.35 else 1) * (if P.me then 1 else 0.4)
	for i, a in AIR[P.element or "physical"] or AIR.physical do
		if i > 1 and P.low then
			break
		end
		X.air(a[1], at, R, max(1, floor(a[2] * much + 0.5)), if FLOORS[a[1]] then X.floorColor(at) else P.hue:Lerp(P.hot, 0.2))
	end
end

-- THE SECOND BEAT, a tenth of a second behind the blow: what an ordinary move had none of and an ultimate
-- lives on. A class has its own, so you know whose move it was from what comes after it.
local AFTER: { [string]: (any, Vector3, number, number) -> () } = {}
-- (the cuts you didn't see: one after another through the same place, each at its own angle, then its shade)
AFTER.assassin = function(P, at, R, k)
	local tier = P.tier or 1
	local n = if P.low then 2 elseif P.me then 3 + (if tier >= 4 then 1 else 0) + (if tier >= 6 then 1 else 0) else 2
	local r, u = view()
	local mid = at + UP * 1.4
	local long = clamp(R * 1.35, 6.5, 12) * (0.85 + 0.05 * tier)
	for i = 1, n do
		local a = 0.5 + i * 2.05 + (P.turn or 0)
		local L = long * (if i == n then 1.25 else 0.8 + (i % 2) * 0.15) -- (the last is the longest)
		local way = (r * cos(a) + u * sin(a) * 0.75).Unit
		local off = r * sin(i * 1.9) * L * 0.22 + u * cos(i * 2.7) * L * 0.16
		later(0.08 + i * 0.055, function()
			local c = mid + off
			local side, w = (way:Cross(r:Cross(u))).Unit * L * 0.09, if i == n then 1.9 else 1.3
			line(P, c - way * L, c + way * L * 0.15, 0.05, w, 0.24, { grow = true, linger = true, bend = side, color = P.hue, color1 = P.hue:Lerp(P.hot, 0.5), bright = 3 })
			line(P, c + way * L, c + way * L * 0.15, 0.05, w, 0.24, { linger = true, bend = side * 0.6, color = P.hue, color1 = P.hue:Lerp(P.hot, 0.5), bright = 3 })
			line(P, c - way * L * 0.9, c + way * L * 0.9, 0.3, 0.05, 0.3, { grow = true, linger = true, bend = side, color = WHITE, color1 = P.hot, bright = 6 })
			if i == n and not P.low then
				X.sparks(P, c, L * 0.4, { dir = way, spread = 26, n = 10 * k })
			end
		end)
	end
	if P.me or not P.low then
		X.air("mist", at, clamp(R * 0.7, 2.5, 8), if P.low then 3 elseif P.me then 8 else 4, P.deep:Lerp(P.hue, 0.25))
	end
end
-- (the spell written out behind it, once a cast: a circle, and in it the sign of its element, stroke by stroke
-- the way a hand draws it; then it breaks into motes. No two strokes of it cross: a figure, not scratches)
-- the sign's corners, by the turn (0 = right, a quarter = up) and how far out; `round`: its strokes bow outward
local SIGN: { [string]: { any } } = {
	flame = { { 0.25, 1 }, { 0.583, 1 }, { 0.917, 1 } }, -- a triangle, point up
	water = { { 0.75, 1 }, { 0.083, 1 }, { 0.417, 1 } }, -- and point down
	frost = { { 0.25, 1 }, { 0.417, 1 }, { 0.583, 1 }, { 0.75, 1 }, { 0.917, 1 }, { 0.083, 1 } }, -- six sides
	earth = { { 0.125, 1 }, { 0.375, 1 }, { 0.625, 1 }, { 0.875, 1 } }, -- a square on its side
	mana = { { 0.25, 1 }, { 0.5, 1 }, { 0.75, 1 }, { 0, 1 } }, -- a square on its point
	storm = { { 0.25, 1 }, { 0.5, 0.42 }, { 0.75, 1 }, { 0, 0.42 } }, -- a long spindle
	holy = { { 0.25, 1 }, { 0.375, 0.4 }, { 0.5, 1 }, { 0.625, 0.4 }, { 0.75, 1 }, { 0.875, 0.4 }, { 0, 1 }, { 0.125, 0.4 } }, -- a star of four points
	void = { round = true, { 0.25, 1 }, { 0.75, 1 }, { 0.25, 1 } }, -- a moon
}
local SIGN_OF = { grave = "flame", fire = "flame", ice = "frost", physical = "earth", lightning = "storm", light = "holy", life = "holy", shadow = "void", blood = "void", venom = "void", wind = "storm", arcane = "mana", poison = "void" }
AFTER.mage = function(P, at, R, k)
	local tier = P.tier or 1
	local r, u = view()
	local mid = at + UP * 2
	local seen = castOf(P)
	local size = clamp(R * 0.95, 4.6, 8.5) * (0.85 + 0.05 * tier)
	if not seen.signed then
		seen.signed = true
		local el = P.element or "mana"
		local sign = SIGN[el] or SIGN[SIGN_OF[el] or "mana"] or SIGN.mana
		local w = if P.low then 0.6 else 0.46
		local far = 0.14 + #sign * 0.035 + 0.42 -- (it goes all at once, however long it took to write)
		-- the circle, in four bows one after another
		for i = 1, 4 do
			local a, b = (0.25 - (i - 1) / 4) * 2 * pi, (0.25 - i / 4) * 2 * pi
			local da, db = r * cos(a) + u * sin(a), r * cos(b) + u * sin(b)
			local t0 = 0.05 + i * 0.025
			line(P, mid + da * size, mid + db * size, w, w, far - t0, { t0 = t0, grow = true, linger = true, bend = (da + db).Unit * size * 0.293, color = P.hue, color1 = P.hot, bright = 3 })
		end
		local n = #sign
		local inner = size * 0.94
		local function point(i: number): Vector3
			local c = sign[(i - 1) % n + 1]
			local a = c[1] * 2 * pi
			return mid + (r * cos(a) + u * sin(a)) * inner * c[2]
		end
		for i = 1, if sign.round then n - 1 else n do
			local a, b = point(i), point(i + 1)
			local t0 = 0.14 + i * 0.035
			local bend = if sign.round then r * inner * (if i == 1 then -0.98 else -0.45) else nil
			line(P, a, b, w * 1.15, w * 1.15, far - t0, { t0 = t0, grow = true, linger = true, bend = bend, color = P.hot, color1 = P.hot, bright = 5 })
		end
	end
	if P.me and not P.low then
		later(0.3, function()
			X.air("mote", mid - UP * 1.5, size * 0.6, floor((7 + tier * 2) * k), P.hot)
		end)
	end
end
-- (what a healer leaves behind stays warm: light winds up out of the floor, and the signs of Health rise in it)
AFTER.healer = function(P, at, R, k)
	local tier = P.tier or 1
	local g = X.onFloor(P, at, 0.15)
	local rr = clamp(R * 0.75, 3, 7)
	local n = if P.low or not P.me then 3 else 5 + floor(tier / 3)
	for i = 1, n do
		local a = i / n * 2 * pi + (P.turn or 0)
		local d, d2 = round(a), round(a + 1.25)
		local h = 5.5 + (i % 3) * 1.6
		blade(P, g + d * rr, g + d2 * rr * 0.55 + UP * h, 1.2, 0.62, { t0 = 0.08 + (i % 3) * 0.05, grow = true, fold = true, bend = (d + d2) * rr * 0.34, move = UP * 1.4, thin = i % 2 == 0 })
	end
	X.ring(P, g, rr * 1.25, { t0 = 0.12, life = 0.8 })
	X.air("plus", g + UP * 1, rr, if P.low then 3 elseif P.me then floor((5 + tier) * k) else 3, P.hue:Lerp(P.hot, 0.4))
	if P.me and tier >= 3 and not P.low then
		later(0.14, function()
			X.plumes(P, at, rr * 0.9, { life = 1.1 })
		end)
	end
end
-- (the rest of the quiver: slim shafts come down round the place, and the air they drew closes behind them)
AFTER.ranger = function(P, at, R, k)
	local tier = P.tier or 1
	local g = X.onFloor(P, at, 0.12)
	local rr = clamp(R * 0.85, 3, 8)
	local from = (flat(P.dir) * -5 + UP * 11)
	local n = if P.low or not P.me then 3 else 4 + floor(tier / 2)
	for i = 1, n do
		local spot = g + round(i * 2.4 + (P.turn or 0)) * rr * math.sqrt((i - 0.4) / n)
		local t0 = 0.07 + i * 0.035
		line(P, spot + from, spot, 0.05, 0.6, 0.2, { t0 = t0, grow = true, fold = true, bend = UP * 0.4, color = P.hue, color1 = P.hot, bright = 4 })
		line(P, spot + from * 0.28, spot, 0.1, 0.26, 0.6, { t0 = t0 + 0.05, linger = true, color = P.hot, color1 = P.hue, bright = 4.5 })
		if P.me and not P.low then
			later(t0 + 0.05, function()
				X.sparks(P, spot + UP * 0.3, 2.4, { n = 4 * k })
			end)
		end
	end
	local r = (view())
	for _, j in if P.low then { 1 } else { -1, 1 } do
		blade(P, at + r * j * rr * 1.2 + UP * 0.4, at - r * j * rr * 0.5 + UP * (2.6 + j), 1.1, 0.4, { t0 = 0.1, grow = true, fold = true, bend = UP * 2.2 * j, color = P.hue:Lerp(P.hot, 0.3) })
	end
end
-- (the blow goes on into the ground: it cracks away from it in crooked lines, still hot, and stone jumps)
AFTER.fighter = function(P, at, R, k)
	local tier = P.tier or 1
	local g = X.onFloor(P, at, 0.12)
	local far = clamp(R * 1.25, 4.5, 11)
	local n = if P.low or not P.me then 3 else 5 + floor(tier / 2)
	for i = 1, n do
		local a = i / n * 2 * pi + (P.turn or 0) + (i % 3) * 0.2
		local was = g + round(a) * 0.8
		local long = far * (0.65 + (i * 37 % 10) * 0.045)
		local steps = if P.low then 2 else 3
		for j = 1, steps do
			local to = g + round(a + (if (i + j) % 2 == 0 then 0.2 else -0.2)) * long * j / steps
			local w = (0.95 - j / steps * 0.6) * (0.8 + 0.05 * tier)
			line(P, was, to, min(0.9, w), min(0.9, w) * 0.55, 0.62 + 0.05 * tier, { t0 = 0.05 + j * 0.03, grow = true, linger = true, color = if j == 1 then P.hot else P.hue, color1 = if j == steps then P.deep else P.hue, bright = 3.6 })
			was = to
		end
	end
	if P.me or not P.low then
		later(0.07, function()
			X.air("chip", g, far * 0.7, if P.low then 3 else floor((7 + tier * 2) * k), X.floorColor(at))
		end)
	end
	if P.me and not P.low then
		X.dust(P, at, far * 0.6, { n = 5, t0 = 0.08, alpha = 0.35 })
	end
end
-- (weight: the floor takes the blow a second time, and a palisade of light stands up out of it and drops)
AFTER.tanker = function(P, at, R, k)
	local tier = P.tier or 1
	local g = X.onFloor(P, at, 0.1)
	local rr = clamp(R * 0.95, 4, 9)
	X.ring(P, g, rr * 0.9, { t0 = 0.09 })
	X.ring(P, g, rr * 1.35, { t0 = 0.22 })
	local n = if P.low or not P.me then 5 else 7 + floor(tier / 2)
	for i = 1, n do
		local d = round(i / n * 2 * pi + (P.turn or 0))
		local h = (2.6 + 0.25 * tier) * (if i % 2 == 0 then 1 else 1.35)
		blade(P, g + d * rr, g + d * rr * 0.9 + UP * h, 1.7, 0.46, { t0 = 0.1 + (i % 2) * 0.04, grow = true, fold = true, move = d * 0.8, bend = d * 0.3, thin = i % 2 == 0 })
	end
	if P.me and not P.low then
		later(0.1, function()
			X.air("chip", g, rr, floor((6 + tier * 2) * k), X.floorColor(at))
		end)
		X.dust(P, at, rr, { n = 7, t0 = 0.1, alpha = 0.4 })
	end
end
function FxBody.after(P: any, at: Vector3, R: number, k: number)
	local f = AFTER[P.class or ""]
	local seen = castOf(P)
	local now = os.clock()
	if not f or now - (seen.aftered or -9) < 0.3 then
		return
	end
	seen.aftered = now
	f(P, at, R, k)
end

-- ══ where it lands: across your view, a shape for each hand ══
local TOUCH: { [string]: (any, Vector3, Vector3, Vector3, number, number) -> () } = {}
-- a star of long uneven blades
TOUCH.flame = function(P, at, r, u, R, life)
	local n = some(P, 8)
	for i = 1, n do
		local a = 0.35 + i / n * 2 * pi
		local long = R * (if i % 2 == 0 then 0.62 else 1) * (0.9 + (i * 37 % 7) * 0.03)
		local d = r * cos(a) + u * sin(a)
		blade(P, at + d * R * 0.06, at + d * long, R * 0.26, life * (if i % 2 == 0 then 0.8 else 1), { bend = (u * cos(a) - r * sin(a)) * long * 0.1, grow = true, color = if i % 2 == 0 then P.hue else P.hue:Lerp(P.hot, 0.3) })
	end
end
-- a crown thrown up off the floor, and the floor's own ring
TOUCH.bell = function(P, at, r, u, R, life)
	local n = some(P, 7)
	for i = 1, n do
		local a = pi * (0.06 + 0.88 * (i - 0.5) / n)
		local d = r * cos(a) + u * sin(a)
		local foot = at - u * R * 0.42 + r * cos(a) * R * 0.3
		blade(P, foot, foot + d * R * (0.95 + (i % 2) * 0.3), R * 0.34, life, { bend = r * cos(a) * R * 0.12, grow = true })
	end
	dashes(P, X.onFloor(P, at, 0.12), UP, R * 0.8, life, { thick = 0.09 })
end
-- a hoop struck like a bell, its marks round it
TOUCH.hoop = function(P, at, r, u, R, life)
	local n = some(P, 6)
	for i = 1, n do
		local a, b = i / n * 2 * pi, (i + 0.72) / n * 2 * pi
		local m = (a + b) / 2
		local function on(x: number): Vector3
			return at + (r * cos(x) + u * sin(x)) * R * 0.8
		end
		local out = r * cos(m) + u * sin(m)
		blade(P, on(a), on(b), R * 0.24, life, { bend = out * R * 0.8 * (1 - cos((b - a) / 2)), move = out * R * 0.22 })
		blade(P, at + out * R * 0.12, at + out * R * 0.5, R * 0.16, life * 0.7, { grow = true, thin = P.low })
	end
end
-- two long cuts crossed, and a third a breath later
TOUCH.hook = function(P, at, r, u, R, life)
	for i, c in { { 0.72, 1.25, 0 }, { 2.35, 1.25, 0.03 }, { 0.05, 1.05, 0.07 } } do
		if i <= 2 or not P.low then
			local d = r * cos(c[1]) + u * sin(c[1])
			local side = (u * cos(c[1]) - r * sin(c[1])) * (if i % 2 == 0 then 1 else -1)
			blade(P, at - d * R * c[2], at + d * R * c[2], R * 0.3, life, { both = true, t0 = c[3], bend = side * R * 0.34, grow = true, fold = true, color = if i == 3 then P.hot:Lerp(P.hue, 0.5) else P.hue })
		end
	end
end
-- a long needle across and the wind bent round it
TOUCH.wind = function(P, at, r, u, R, life)
	blade(P, at - r * R * 1.35, at + r * R * 1.35, R * 0.22, life * 0.9, { both = true, bend = u * 0.1, color = P.hot:Lerp(P.hue, 0.45) })
	local n = some(P, 5)
	for i = 1, n do
		local a = i / n * 2 * pi + 0.4
		local d, e = r * cos(a) + u * sin(a), r * cos(a + 1.3) + u * sin(a + 1.3)
		blade(P, at + d * R * 0.3, at + e * R * 0.98, R * 0.26, life, { bend = (d + e) * R * 0.22, grow = true, fold = true })
	end
end
-- a flower opening
TOUCH.petal = function(P, at, r, u, R, life)
	local n = some(P, 6)
	for i = 1, n do
		local a = i / n * 2 * pi + pi / 2
		local d, s = r * cos(a) + u * sin(a), u * cos(a) - r * sin(a)
		for _, j in if P.low then { 1 } else { -1, 1 } do
			blade(P, at + d * R * 0.1, at + d * R * 0.92, R * 0.24, life * 1.1, { bend = s * j * R * 0.24, grow = true, thin = j < 0 })
		end
	end
end

function FxBody.touch(P: any, at: Vector3, R: number, k: number)
	R = clamp(R, 5.6, 11) * grow(P) * (0.9 + 0.2 * k)
	-- (your own bolt that lands thirty studs off is a quarter of the size on your screen: it is given some back.
	-- This is the mark of a hit, never its reach)
	local eye = if P.me then eyeAt() else nil
	local most = math.huge
	if eye then
		local D = (at - eye).Magnitude
		R *= clamp(D / 17, 1, 1.55)
		if ordinary(P) then
			-- (and one that lands at your feet, right under the camera, is no more than two thirds of its height)
			most = max(5, D * 0.47)
			R = min(R, most)
		end
	end
	local life = 0.34 + 0.06 * min(2, k)
	at += UP * 0.6
	haze(P, at, min(10, R * 1.5), life + 0.1, { a = 0.42 + 0.2 * min(1.4, k), plain = P.fig ~= nil })
	local r, u = view()
	if k >= 0.6 then
		FxBody.air(P, at, R * 0.6, k)
		FxBody.after(P, at, R * 0.7, k)
	end
	if P.fig then
		-- (the move's own figure, client/FxFigure: whole when it lands, its lines only for what follows)
		local seen = P.I or P
		local first = k >= 0.45 and os.clock() - (seen.touched or -9) > 0.35
		if first then
			seen.touched = os.clock()
		end
		if first then
			-- (raised, so your own back doesn't hide it, and no smaller than you can read)
			Figure.land(P, P.fig.fig, at, r, u, min(most, max(7.4 + 0.5 * (P.tier or 1), R * 1.15)), life * 1.3, { flip = seen.turned == true, turn = P.fig.turn })
		else
			Figure.draw(P, P.fig.fig, at + u * 0.4, r, u, max(4, min(R * 0.72, most * 0.6)), life * 0.9, { light = true, flip = seen.turned == true })
		end
		seen.turned = not seen.turned
		return
	else
		TOUCH[hand(P)](P, at, r, u, R, life)
	end
	sparkle(P, at, R * 0.9, life * 0.6)
end

function FxBody.muzzle(P: any, at: Vector3, dir: Vector3, k: number)
	local d = flat(dir)
	-- (seen from behind, a ring across its way is a whole circle round your own outline)
	local R = (2.9 + 0.8 * k) * grow(P)
	dashes(P, at + d * 2.4 + UP * 0.5, d, R, 0.28, { thick = 0.11, face = true, spin = 200 })
	local x = across(d)
	-- (either side of the body, where the body doesn't hide it)
	for _, j in if P.low then { 1 } else { -1, 1 } do
		local p = at + d * 1.2 + x * j * R * 0.75
		haze(P, p - UP * 0.8, min(9, R * 1.25), 0.3, { a = 0.5, plain = true })
		if P.fig then
			-- (thin air pushed back on either side: the figure is what you look at)
			line(P, p - d * 0.6, p - d * (2 + k) + x * j * 1.4 + UP * 0.5, 0.4, 0.03, 0.24, { brush = true, grow = true, fold = true, bend = x * j * 0.3, color = P.hot, color1 = P.hue, bright = 3 })
			continue
		end
		blade(P, p - UP * 1.6 - d * 1.5, p + d * (2.5 + 2 * k) + UP * 0.8 - x * j * R * 0.3, 1.3 + 0.4 * k, 0.32, { bend = x * j * 0.7, grow = true, fold = true })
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
	local wide = (1 + 0.4 * k) * G
	if P.fig and L > 4 then
		Figure.way(P, P.fig.carry, a, b, wide, k)
		FxBody.muzzle(P, a, d, k * 0.7)
		FxBody.touch(P, b, 5 + k, k)
		return
	end
	-- its long blades: a body either side of the middle and one over it, bowed out and shut again at the point
	for _, j in if P.low then { 0 } else { -1, 1, 0 } do
		local off = side * j * wide * 0.7 + over * (if j == 0 then wide * 0.5 else 0)
		blade(P, a + off * 0.8, b, (1.7 + 0.5 * k) * G, 0.4, { grow = true, fold = true, bend = off * 1.4, thin = j ~= 0 })
	end
	line(P, a, b + d * 1.2, 0.05, 0.3 + 0.1 * k, 0.22, { grow = true, fold = true, color = P.hot, color1 = WHITE, bright = 7 })
	-- the air opens across its way, wider as it goes
	if L > 5 and math.abs(d.Y) < 0.75 then
		for i, f in if P.low or not P.me then { 0.9 } else { 0.34, 0.66, 0.95 } do
			dashes(P, a:Lerp(b, f), d, (2.2 + 1.8 * f) * G * (0.8 + 0.25 * k), 0.3, { t0 = (i - 1) * 0.03, face = true, rot = i * 50, spin = 160, to = 2.6, color = if i % 2 == 0 then P.hot else P.hue })
		end
	end
	FxBody.muzzle(P, a, d, k * 0.8)
	FxBody.touch(P, b, 5 + k, k)
end

function FxBody.sweep(P: any, cf: CFrame, r: number, life: number, k: number)
	local G = grow(P)
	local cut = if P.fig then Figure.CUT[P.fig.carry] else nil
	if cut and cut[2] ~= 0 then
		cf *= CFrame.Angles(0, 0, cut[2])
	end
	local c, right, ahead, up = cf.Position, cf.RightVector, cf.LookVector, cf.UpVector
	r = clamp(r, 3.5, 24)
	life = max(0.3, life)
	local w = clamp((1.6 + 0.7 * k) * G * (if P.fig then 1.35 else 1), 1.6, 4.2)
	local function on(a: number, q: number): Vector3
		return c + (right * sin(a) + ahead * cos(a)) * r * q
	end
	-- its edges, one behind another: { how far in, how thick, when, how much, how far round, from where }
	local edges = { { 1, 1, 0, 1, 1.35 } }
	if cut then
		-- (the move's own cut: client/FxFigure)
		edges = if P.low then { cut[1][1] } else cut[1]
	elseif not P.low then
		table.insert(edges, { 0.84, 0.95, 0.03, 0.75, 1.15 })
		if P.me then
			table.insert(edges, { 0.66, 0.85, 0.06, 0.5, 0.95 })
		end
	end
	for i, e in edges do
		local o = e[6] or 0
		local a, b = on(o - e[5], e[1]), on(o + e[5], e[1])
		local bow = (on(o, e[1]) - (a + b) / 2)
		if cut then
			-- (the cut in the move's matter, by client/FxFigure: fire, ice, a bolt, stone)
			Figure.stroke(P, a, b, w * e[2], life * (0.9 + i * 0.12), { both = true, t0 = e[3], bend = bow, alpha = e[4], thin = true, calm = i > 1, color = if i == 1 then P.hue else P.hue:Lerp(P.deep, 0.2 * (i - 1)) })
		else
			blade(P, a, b, w * e[2], life * (0.9 + i * 0.12), { both = true, t0 = e[3], bend = bow, alpha = e[4], thin = true, color = if i == 1 then P.hue else P.hue:Lerp(P.deep, 0.25 * i) })
		end
	end
	if cut and cut.teeth then
		-- (its edge is toothed: short points outward)
		local n = if P.low then 3 else cut.teeth
		for i = 1, n do
			local m = -1.1 + 2.2 * (i - 1) / (n - 1)
			local at = on(m, 1)
			Figure.stroke(P, at, on(m + 0.12, 1.28), w * 0.7, life * 0.9, { t0 = 0.01 * i, grow = true, thin = true, calm = true })
		end
	end
	if cut and cut.again and not P.low then
		-- (and back across itself)
		local back = cf * CFrame.Angles(0, 0, cut.again - (cut[2] or 0))
		local a, b = back.Position + (back.RightVector * sin(-1.1) + back.LookVector * cos(1.1)) * r, back.Position + (back.RightVector * sin(1.1) + back.LookVector * cos(1.1)) * r
		Figure.stroke(P, b, a, w, life, { both = true, t0 = 0.06, bend = back.Position + back.LookVector * r - (a + b) / 2, thin = true, calm = true })
	end
	-- (the bright edge itself, in two halves, so it is thin at both ends)
	for _, h in { { -1.35, 0.12, -0.62, 0 }, { 0.12, 1.35, 0.74, 0.035 } } do
		local a, b = on(h[1], 1.02), on(h[2], 1.02)
		local first, t = h[4] == 0, clamp(w * 0.24, 0.35, 0.8)
		line(P, a, b, if first then 0.02 else t, if first then t else 0.02, life * 0.8, { t0 = h[4], bend = on(h[3], 1.02) - (a + b) / 2, grow = true, color = P.hot, color1 = WHITE, bright = 7 })
	end
	for i, a in if P.low then { 0.1 } else { 0.1, -0.7, 0.85 } do
		haze(P, on(a, 0.85) + up * 0.1, clamp(r * 0.7, 4.5, 10) * (if i == 1 then 1.1 else 0.85), life * 0.9, { t0 = (i - 1) * 0.025, a = 0.45, plain = i > 1 })
	end
	if not P.fig then
		sparkle(P, on(0.35, 1), 2.4 * G, 0.2)
	end
end

-- ══ a ring that stands up and runs outward ══
-- each hand: { how many (of 12), how high, how thick, how far it leans out, how far round it slants }
local WALL: { [string]: { number } } = {
	flame = { 1, 1.1, 0.34, 0.3, 0.1 }, bell = { 0.7, 0.9, 0.62, 0.15, 0 }, hoop = { 0.8, 1.35, 0.2, 0, 0 },
	hook = { 0.9, 0.62, 0.34, 0.9, 0.5 }, wind = { 0.9, 0.85, 0.3, 0.45, 0.85 }, petal = { 0.85, 1.05, 0.4, 0.8, 0 },
}
function FxBody.wall(P: any, at: Vector3, R: number, k: number)
	P = under(P)
	local H = WALL[hand(P)]
	local g = X.onFloor(P, at, 0.1)
	-- (a ring and a landing on one spot are one wall, not two inside each other)
	local I = castOf(P)
	if P.I and not P.low then
		local was, now = I.walled, os.clock()
		if was and now - was.t < 0.12 and (was.at - g).Magnitude < 2 and R <= was.R * 1.25 then
			return
		end
		I.walled = { t = now, at = g, R = R }
	end
	R = clamp(R, 2.5, 30)
	P.wide = R > 9 -- (one this wide is seen anyway: client/FxLift is for the small ones)
	-- (fewer of them for a low rank: a wide first-rank move must not fill what an ultimate fills)
	local rank = if P.low then 1 else 0.62 + 0.076 * ((P.tier or 1) - 1)
	local n = max(5, some(P, clamp(floor((7 + R * 0.5) * H[1]), 6, 15) * rank))
	local h = (2.7 + 1.7 * k) * grow(P) * clamp(R / 8, 0.75, 1.4) * H[2] * (if P.fig then 1.4 elseif P.half then (if P.low then 0.85 else 0.6) else 1)
	P.wide = nil
	local life = 0.36 + R * 0.006
	-- (a bowl open toward your camera: the side between you and the fight stands half as high)
	local eye = eyeAt()
	local seen = eye and V(eye.X - g.X, 0, eye.Z - g.Z)
	seen = if seen and seen.Magnitude > 1 then seen.Unit else nil
	for i = 1, n do
		local d = round(i / n * 2 * pi + 0.2)
		local s = V(-d.Z, 0, d.X)
		local from = g + d * R * 0.32
		local low = if seen then 1 - 0.55 * clamp(d:Dot(seen) * 1.4 + 0.2, 0, 1) else 1
		local tall = h * (0.8 + (i % 3) * 0.2) * low
		blade(P, from, from + UP * tall + (d * H[4] + s * H[5]) * h * low * low, max(1.5, h * H[3]) * (0.4 + 0.6 * low) * (if R > 10 then 0.85 else 1), life, { move = d * R * 0.62, bend = (d * -0.14 + s * H[5] * 0.3) * h * low * low, thin = P.low and i % 2 == 0 })
	end
	FxBody.air(P, g + UP * 0.4, R, max(0.8, k))
	FxBody.after(P, g, R * 0.7, k)
	local puffs = if P.low then 0 elseif P.me then 5 else 3
	for i = 1, puffs do
		haze(P, g + round(i / puffs * 2 * pi) * R * 0.62 + UP * 0.8, clamp(R * 0.8, 3.5, 7), life, { a = 0.36, plain = true })
	end
	haze(P, g + UP, clamp(R * 1.3, 4, 8), life * 0.8, { a = 0.45 })
	dashes(P, g, UP, R * 0.8, life, { thick = clamp(0.5 / R + 0.03, 0.04, 0.1) })
end

-- ══ round a body: it rises from the floor ══
local WARD: { [string]: (any, Vector3, number, number, number) -> () } = {}
WARD.flame = function(P, g, R, h, life)
	local n = some(P, 9)
	for i = 1, n do
		local d = round(i / n * 2 * pi + 0.4)
		local tall = h * (0.5 + (i * 29 % 6) * 0.09)
		blade(P, g + d * R, g + d * R * 0.86 + UP * tall, 1.8, life * (0.75 + (i % 3) * 0.12), { t0 = (i % 3) * 0.025, bend = d * 0.35, grow = true, move = UP * h * 0.35 })
	end
end
WARD.bell = function(P, g, R, h, life)
	local n = some(P, 6)
	for i = 1, n do
		local d = round(i / n * 2 * pi + 0.4)
		blade(P, g + d * R, g + d * R * 0.4 + UP * h, 2.1, life, { bend = d * R * 0.42, grow = true })
	end
end
WARD.hoop = function(P, g, R, h, life)
	-- (three hoops up the body, each a turn on from the last)
	local rows = if P.low then 2 else 3
	for row = 1, rows do
		local at = g + UP * h * (0.12 + 0.66 * (row - 1) / rows)
		local r = R * (1.12 - 0.14 * row)
		for i = 1, 4 do
			local a, b = i / 4 * 2 * pi + row * 0.5, (i + 0.8) / 4 * 2 * pi + row * 0.5
			local m = round((a + b) / 2)
			blade(P, at + round(a) * r, at + round(b) * r, 1.3, life, { t0 = (row - 1) * 0.04, bend = m * r * (1 - cos((b - a) / 2)), move = UP * h * 0.22, thin = P.low })
		end
	end
end
WARD.hook = function(P, g, R, h, life)
	local n = some(P, 6)
	for i = 1, n do
		local a = i / n * 2 * pi
		local from, to = round(a), round(a + 1.7)
		blade(P, g + from * R * 1.25 + UP * 0.3, g + to * R * 0.6 + UP * h * (0.35 + (i % 2) * 0.28), 2, life, { t0 = (i % 3) * 0.03, bend = (from + to) * R * 0.32, grow = true, fold = true, color = if i % 2 == 0 then P.hue:Lerp(P.deep, 0.3) else P.hue })
	end
end
WARD.wind = function(P, g, R, h, life)
	local n = some(P, 5)
	for i = 1, n do
		local a = i / n * 2 * pi
		local low, mid, top = round(a), round(a + 1.5), round(a + 3)
		blade(P, g + low * R, g + mid * R * 0.95 + UP * h * 0.48, 1.6, life * 0.9, { bend = (low + mid) * R * 0.3, grow = true, fold = true })
		blade(P, g + mid * R * 0.95 + UP * h * 0.48, g + top * R * 0.7 + UP * h, 1.4, life, { t0 = 0.07, bend = (mid + top) * R * 0.3, grow = true, fold = true })
	end
end
WARD.petal = function(P, g, R, h, life)
	local n = some(P, 8)
	for i = 1, n do
		local d = round(i / n * 2 * pi + 0.4)
		local wide = i % 2 == 0
		blade(P, g + d * R * 0.35 + UP * 0.2, g + d * R * (if wide then 1.45 else 0.8) + UP * h * (if wide then 0.42 else 0.72), 2.1, life * 1.05, { t0 = if wide then 0.05 else 0, bend = (UP * -0.5 + d) * R * 0.2, grow = true })
	end
end
function FxBody.ward(P: any, at: () -> Vector3, R: number, life: number, k: number)
	P = under(P)
	R = clamp(R, 2.8, 12)
	local base = at()
	local g = X.onFloor(P, base, 0.1)
	WARD[hand(P)](P, g, R, (6.4 + 1.6 * k) * grow(P) * (if P.half then (if P.low then 0.75 else 0.5) else 1), life * 1.15)
	if P.fig and k >= 0.45 and X.room(P) > 0.55 then
		-- (and the move's own figure under it, laid on the floor like a seal)
		local r, u = view()
		local ahead = flat(u + V(0, 0, -1e-3))
		Figure.draw(P, P.fig.fig, g + UP * 0.12, across(ahead), ahead, max(6, R * 1.8), life * 1.3, { calm = true })
	end
	FxBody.air(P, g + UP * 0.6, R, 0.7 * k)
	haze(P, base + UP * 0.4, min(10, R * 2.4), life, { a = 0.4, follow = function()
		local ok, now = pcall(at)
		return if ok then now - base else Vector3.zero
	end })
	dashes(P, g, UP, R * 1.1, life, { thick = 0.09, color = P.hot, spin = 90, to = 2.4 })
end

function FxBody.beacon(P: any, at: Vector3, R: number, life: number, k: number)
	P = under(P)
	local G = grow(P)
	local g = X.onFloor(P, at, 0.1)
	local how = hand(P)
	local h = (7.5 + 3 * k) * G * (if P.half then 0.5 else 1) * (if how == "hook" then 0.7 else 1)
	local x = (view())
	-- the shaft: down out of the sky (an assassin's comes up out of the floor; a ranger's falls aslant)
	local top = g + UP * h + (if how == "wind" then x * h * 0.35 else Vector3.zero)
	local a, b = if how == "hook" then g else top, if how == "hook" then top else g
	blade(P, a, b, (1.5 + 0.5 * k) * G, life, { grow = true })
	if how == "hoop" then
		for i = 1, if P.low then 1 else 3 do
			dashes(P, g + UP * h * 0.24 * i, UP, 2.6 * G - i * 0.4, life * 0.8, { t0 = i * 0.03, thick = 0.09, spin = 240 })
		end
	end
	local n = some(P, 6)
	for i = 1, n do
		local d = round(i / n * 2 * pi + 0.5)
		local out = clamp(R * 0.7, 2, 6)
		blade(P, g + d * 0.4, g + d * out + UP * (1.6 + 1 * k) * G * (if how == "petal" then 0.6 elseif how == "bell" then 1.3 else 1), 1.7, life * 0.8, { grow = true, bend = -UP * 0.7, thin = i % 2 == 0 })
	end
	FxBody.air(P, g + UP * 0.6, clamp(R * 0.6, 2, 7), max(0.6, k))
	haze(P, g + UP * 1.4, clamp(R * 1.5, 5, 10), life, { a = 0.5 })
	dashes(P, g, UP, clamp(R, 2.5, 9), life, { thick = 0.07 })
end

-- ══ the moves without a play of their own: a body for each shape ══
-- FxBody.shape(P, shape, list, wait): it lands on `list` `wait` seconds from now (client/FxHands.play)
local SHAPE: { [string]: (any, { Vector3 }, number, number) -> () } = {}
local function high(p: Vector3): Vector3
	return p + UP * 1.2
end
local function facing(P: any, tilt: number, y: number?): CFrame
	local at = P.at + UP * (y or 0.9)
	return CFrame.lookAt(at, at + flat(P.dir)) * CFrame.Angles(0, 0, tilt)
end
local function lands(P: any, list: { Vector3 }, wait: number, k: number, f: (Vector3, number) -> ())
	for i, at in list do
		if i <= 3 then
			later(wait + (i - 1) * 0.04, function()
				f(at, if i == 1 then k else k * 0.7)
			end)
		end
	end
end
-- a cut in front of you
SHAPE.slash = function(P, list, wait, k)
	FxBody.sweep(P, facing(P, -0.42), clamp(P.R * 1.2, 8.5, 14), 0.4, k)
	lands(P, list, wait, k * 0.8, function(at, q)
		FxBody.touch(P, at, P.R * 0.6, q)
	end)
end
-- a breath before you: one low sweep, a second further out
SHAPE.cone = function(P, list, wait, k)
	FxBody.muzzle(P, P.at, P.dir, k)
	FxBody.sweep(P, facing(P, 0.06, 0.2), clamp(P.R * 0.55, 5, 11), 0.32, k * 0.8)
	later(0.07, function()
		FxBody.sweep(P, facing(P, -0.06, 0), clamp(P.R, 9, 20), 0.36, k)
	end)
end
-- a wave runs out along the ground: crest after crest
SHAPE.wave = function(P, list, wait, k)
	FxBody.muzzle(P, P.at, P.dir, k)
	local d = flat(P.dir)
	local L = clamp(((list[1] or P.to) - P.at).Magnitude, 8, 40)
	for i = 0, if P.low then 1 else 2 do
		later(i * max(0.06, wait / 3), function()
			local at = P.at + d * L * (0.12 + 0.36 * i) - UP * 0.8
			FxBody.sweep(P, CFrame.lookAt(at, at + d) * CFrame.Angles(0, 0, 0.1), clamp(P.R * 0.7, 5, 11), 0.34, k * (0.8 + i * 0.15))
		end)
	end
end
-- let go, and where it lands
SHAPE.projectile = function(P, list, wait, k)
	FxBody.muzzle(P, P.at, P.dir, k)
	lands(P, list, wait, k, function(at, q)
		FxBody.touch(P, at, max(if q >= k and P.fig then 6.5 else 5, P.R * 0.7), q)
	end)
end
SHAPE.volley, SHAPE.barrage, SHAPE.chain, SHAPE.piercer = SHAPE.projectile, SHAPE.projectile, SHAPE.projectile, SHAPE.projectile
-- a line driven through
SHAPE.lance = function(P, list, wait, k)
	local d = (if list[1] then list[1] - P.at else P.dir)
	FxBody.spear(P, high(P.at) + flat(d), high(P.at) + (if d.Magnitude > 3 then d else flat(P.dir) * 14), k)
end
SHAPE.needle = SHAPE.lance
SHAPE.dash = SHAPE.lance
-- out of the ground, or down onto it
SHAPE.strike = function(P, list, wait, k)
	if wait < 0.25 then
		FxBody.muzzle(P, P.at, P.dir, k * 0.8)
	end
	lands(P, list, wait, k, function(at, q)
		FxBody.touch(P, at, max(5, P.R * 0.7), q)
	end)
end
SHAPE.smite = function(P, list, wait, k)
	lands(P, list, wait, k, function(at, q)
		FxBody.beacon(P, at, max(4, P.R * 0.7), 0.5, q * 1.2)
		FxBody.touch(P, at, 5, q)
	end)
end
SHAPE.pillar, SHAPE.storm, SHAPE.rain = SHAPE.smite, SHAPE.smite, SHAPE.smite
-- (the move's own figure standing in the middle of what spreads)
local function middle(P: any, at: Vector3, k: number)
	if P.fig then
		FxBody.touch(P, at, P.R * 0.7, k)
	end
end
SHAPE.nova = function(P, list, wait, k)
	later(wait, function()
		FxBody.wall(P, list[1] or P.at, P.R, k)
		middle(P, list[1] or P.at, k)
	end)
end
SHAPE.shockwave = SHAPE.nova
-- (what comes up out of the floor stands there: a stand of points, tallest in the middle, one after another
-- from the caster's side to the far one; an eruption goes straight up and opens at its top)
local function stand(P: any, at: Vector3, R: number, k: number, up: boolean)
	P = under(P)
	local g = X.onFloor(P, at, 0.05)
	R = clamp(R, 4, 11)
	local n, G = some(P, if up then 7 else 11), grow(P)
	local d = P.dir
	for i = 1, n do
		local out = math.sqrt((i - 0.5) / n)
		local a = round(i * 2.39996)
		local base = g + a * R * out * (if up then 0.22 else 0.8)
		local h = (if up then 7.4 - out * 2.2 else 6.2 - out * 2.8) * G * (0.85 + (i % 3) * 0.14) * (0.8 + 0.2 * k)
		local lean = a * h * (if up then 0.5 * out else 0.24)
		blade(P, base, base + UP * h + lean, (if up then 1.9 else 1.6) * G, 0.62 + (i % 3) * 0.1, {
			t0 = if up then i * 0.012 else clamp((a:Dot(d) * out + 1) * 0.06, 0, 0.14), bend = if up then a * h * -0.12 else nil, grow = true, thin = P.low and i % 3 == 0,
		})
	end
	haze(P, g + UP * 1.5, clamp(R * 1.3, 4, 10), 0.6, { a = 0.5 })
	dashes(P, g, UP, R * 0.9, 0.5, { thick = clamp(0.5 / R + 0.03, 0.04, 0.1) })
end
SHAPE.spikes = function(P, list, wait, k)
	later(wait, function()
		stand(P, list[1] or P.at, P.R, k, false)
		middle(P, list[1] or P.at, k)
	end)
end
SHAPE.eruption = function(P, list, wait, k)
	lands(P, list, wait, k, function(at, s)
		stand(P, at, P.R * 0.8, s, true)
		middle(P, at, s)
	end)
end
SHAPE.cataclysm = function(P, list, wait, k)
	later(wait, function()
		local at = list[1] or P.at
		FxBody.wall(P, at, P.R, k * 1.2)
		FxBody.beacon(P, at, P.R * 0.6, 0.6, k * 1.4)
		FxBody.touch(P, at, P.R * 0.6, k)
	end)
end
SHAPE.meteor, SHAPE.leap = SHAPE.cataclysm, SHAPE.cataclysm
local MISTY = { grave = true, venom = true, void = true, frost = true, water = true, wind = true }
SHAPE.field = function(P, list, wait, k)
	later(wait, function()
		local at = list[1] or P.at
		if MISTY[P.element or ""] then
			-- (it lies on the ground it covers, thin enough to see feet through)
			local far = clamp(max(P.R, (tonumber(P.I and P.I.radius) or 0) * 0.9), 3, 14)
			for i = 0, if P.low then 1 else 3 do
				later(i * 0.45, function()
					X.air("mist", at, far, max(3, floor(far * (if P.low then 0.5 else 1.1) * (if P.me then 1 else 0.5))), P.hue:Lerp(P.deep, 0.12))
				end)
			end
		end
		FxBody.wall(P, at, P.R * 0.85, k)
		if P.fig then
			middle(P, at, k)
		else
			FxBody.beacon(P, at, P.R * (if P.low then 0.9 else 0.7), 0.6, k)
		end
	end)
end
SHAPE.implode, SHAPE.bind, SHAPE.curse = SHAPE.field, SHAPE.field, SHAPE.field
-- it stands up across the way: tall ones in the middle first, then out to the sides
SHAPE.wall = function(P, list, _wait, k)
	local d = flat(P.dir)
	local at = list[1] or P.to
	if (at - P.at).Magnitude < 4 then
		at = P.at + d * 6
	end
	local side, W = across(d), clamp(P.R * 1.15, 8, 15)
	local g = at - UP * (at.Y - P.at.Y + 2.4)
	local n = if P.me then 3 else 2
	for i = -n, n do
		local u = i / n
		blade(P, g + side * W * u, g + side * W * u * 1.08 + UP * (9.4 - math.abs(u) * 2.6) + d * 0.4, (3.4 - math.abs(u) * 0.6) * grow(P), 0.8, { t0 = math.abs(i) * 0.05, grow = true, bend = side * u * 1.2, thin = i % 2 ~= 0 })
	end
	FxBody.sweep(P, CFrame.lookAt(g + UP * 1.2, g + UP * 1.2 + d), W * 0.9, 0.3, k * 0.8)
end
-- on whoever makes it
SHAPE.ward = function(P, _list, _wait, k)
	FxBody.ward(P, function()
		return P.at + (if P.shift then P.shift() else Vector3.zero)
	end, 3.4 + (P.tier or 1) * 0.15, 0.5, k)
end
SHAPE.dome = function(P, list, wait, k)
	SHAPE.ward(P, list, wait, k)
	FxBody.wall(P, P.at, P.R * 0.7, k * 0.6)
end
SHAPE.motes = function(P, list, wait, k)
	SHAPE.ward(P, list, wait, k * 0.8)
	for i, at in list do
		if i <= 3 and (at - P.at).Magnitude > 3 then
			FxBody.beacon(P, at, 4, 0.5, k * 0.6)
		end
	end
end
SHAPE.haste, SHAPE.taunt, SHAPE.orbit, SHAPE.construct, SHAPE.legion, SHAPE.cleanse, SHAPE.renew, SHAPE.aura = SHAPE.ward, SHAPE.dome, SHAPE.ward, SHAPE.ward, SHAPE.dome, SHAPE.motes, SHAPE.motes, SHAPE.dome
SHAPE.blink = function(P, list, wait, k)
	SHAPE.ward(P, list, wait, k * 0.7)
	FxBody.touch(P, P.to or list[1] or P.at, 5, k)
end
FxBody.SHAPE = SHAPE
function FxBody.shape(P: any, shape: string, list: { Vector3 }, wait: number)
	local f = SHAPE[shape]
	if f then
		f(P, list, wait, 0.75 + 0.1 * (P.tier or 1))
	end
end

return FxBody
