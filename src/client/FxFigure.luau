--[[
	WHAT A MOVE LOOKS LIKE AT ONE GLANCE (BitLeveling, client). client/FxBody says where and when the big,
	plain shape of a move stands; this says WHICH shape it is and WHAT it is made of, so no two moves on
	the first two keys of a class are alike:

		the figure    thirty-odd shapes you could name: a crescent, a cross, claws, jaws, wings, a crown...
		the matter    how a stroke of it is drawn, by its element: tongues of fire, ice with a hard point,
		              a jagged bolt, broken stone, a black core with a lit rim, drops, leaves, rays...
		the carry     how it goes from you to there: a cut (one, twin, saw...) or a way (drill, bars...)
		what is left  a small thing on the ground for half a second, by the element

		FxFigure.of(ability) -> { fig, carry }          PICK below, else a free one of its class
		FxFigure.draw(P, name, at, right, up, R, life)  the figure in that plane
		FxFigure.stroke(P, a, b, w, life, o)            one stroke of the move's matter
		FxFigure.left(P, at)                            what stays

	Everything is client/FxPieces' lines: pooled, capped, no picture and no mesh needed. Every stroke has
	a dark edge under it (so it reads on a pale floor) and a white-hot line in it.
]]
local FxPieces = require(script.Parent:WaitForChild("FxPieces"))
local Shipped: any = require(script.Parent:WaitForChild("FxShipped"))
local FxFigure = {}
local X: any = FxPieces
local V = Vector3.new
local UP = V(0, 1, 0)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local cos, sin, pi, max, min, clamp, floor = math.cos, math.sin, math.pi, math.max, math.min, math.clamp, math.floor
local line = X.line

-- ══ THE MATTER: one stroke, broad at a and gone at b ══
-- o: t0, bend, alpha, grow, fold, move, color, thin (no hot line), both (broad in its middle), calm (no
-- extras: the element's own bits are left off)
local function brush(P: any, a: Vector3, b: Vector3, w: number, life: number, o: any, color: Color3, alpha: number, bright: number?)
	local set = { t0 = o.t0, bend = o.bend, grow = o.grow, fold = o.fold, move = o.move, brush = true, color = color, color1 = o.color1 or color, bright = bright or 2, tr = 1 - alpha }
	if o.both and P.low and (o.calm or o.light) then
		-- (on Low the lesser ones are one line, not two: a figure has to fit in what a phone may have out)
		set.brush, set.soft = nil, true
		line(P, a, b, min(w, 0.95), min(w, 0.95), life, set)
	elseif o.both then
		local mid = (a + b) / 2 + o.bend
		for _, e in { a, b } do
			local s = table.clone(set)
			s.bend = o.bend * 0.25
			line(P, mid + (mid - e).Unit * w * 0.5, e, w, 0.04, life, s)
		end
	else
		line(P, a, b, w, 0.05, life, set)
	end
end
local EXTRA: { [string]: (any, Vector3, Vector3, number, number, any) -> () } = {}
function FxFigure.stroke(P: any, a: Vector3, b: Vector3, w: number, life: number, o: any?)
	o = o or {}
	if (b - a).Magnitude < 0.05 then
		return
	end
	local hue = o.color or P.hue
	local alpha = (o.alpha or 1) * (if P.me then 1 else 0.75)
	-- (on Low there are fewer and no soft glow round them: each is broader and stays a little longer)
	if P.low then
		w, life = w * 1.4, life * 1.15
	end
	w = min(w, 4.2)
	-- (little room left: the stroke itself and nothing round it, so all of the figure still comes)
	local room = X.room(P)
	local bare = o.light or room < (if o.calm then 0.75 else 0.4)
	o.bend = o.bend or (b - a):Cross(UP + V(0.01, 0, 0.02)).Unit * 0.12 -- (never quite straight)
	local el = P.element
	if not bare and not (P.low and (o.thin or o.calm)) then
		-- the dark edge: seen on a pale floor, lost on a dark one
		brush(P, a, b, min(w * 1.42, 5.4), life * 1.05, o, P.deep:Lerp(BLACK, 0.35), 0.75 * alpha, 1)
	end
	if el == "void" then
		-- (black inside, its colour round it)
		brush(P, a, b, w * 1.1, life, o, hue, 0.85 * alpha)
		brush(P, a, b, w * 0.6, life, o, P.deep:Lerp(BLACK, 0.75), 0.95 * alpha, 0.6)
	else
		brush(P, a, b, w, life, o, hue, 0.94 * alpha)
	end
	if not o.thin and not (P.low and o.calm) and (room > (if o.calm then 0.55 else 0.15)) then
		local c = clamp(w * 0.3, 0.16, 0.62)
		line(P, a, b, c, c * 0.3, life * 0.8, { t0 = o.t0, bend = o.bend, grow = o.grow, fold = o.fold, move = o.move, linger = true, soft = true, color = P.hot, color1 = WHITE:Lerp(P.hot, 0.5), bright = 5 })
	end
	if P.me and not P.low and not o.calm then
		local go = if P.shift then P.shift() else Vector3.zero
		Shipped.blade({ own = true, a = a + go, b = b + go, w = w * 1.7, life = life, delay = o.t0, bend = o.bend, grow = o.grow, fold = o.fold, move = o.move, alpha = 0.6 * alpha, color = hue, color1 = P.deep, bright = 1.6 })
	end
	if not o.calm and not bare and not P.low and P.me and EXTRA[el] then
		EXTRA[el](P, a, b, w, life, o)
	end
end
local stroke = FxFigure.stroke
local function side(a: Vector3, b: Vector3, o: any): Vector3
	local s = if o.bend and o.bend.Magnitude > 0.2 then o.bend else (b - a):Cross(V(0.3, 0.2, 1))
	return if s.Magnitude > 1e-3 then s.Unit else UP
end
-- (small ones along it: tongues that lick upward)
EXTRA.fire = function(P, a, b, w, life, o)
	local L = (b - a).Magnitude
	for i = 1, clamp(floor(L / 2.6), 1, 3) do
		local p = a:Lerp(b, i / 4 + 0.1) + (o.bend or Vector3.zero) * 0.7
		line(P, p, p + UP * (0.9 + w * 0.5) + (b - a).Unit * 0.7, w * 0.42, 0.03, life * 0.9, { t0 = (o.t0 or 0) + 0.02 * i, bend = (b - a).Unit * 0.35, grow = true, brush = true, move = UP * 1.6, color = P.hot, color1 = P.hue, bright = 2.4, tr = 0.15 })
	end
end
-- (splinters off its end, hard and straight)
EXTRA.frost = function(P, a, b, w, life, o)
	local d, s = (b - a).Unit, side(a, b, o)
	for _, j in { -1, 1 } do
		local p = a:Lerp(b, 0.62) + (o.bend or Vector3.zero) * 0.8
		line(P, p, p + d * (0.8 + w * 0.5) + s * j * (0.7 + w * 0.4), w * 0.34, 0.02, life, { t0 = (o.t0 or 0) + 0.03, brush = true, color = P.hot, color1 = P.hue, bright = 2.6, tr = 0.1 })
	end
end
-- (a crack of light beside it)
EXTRA.lightning = function(P, a, b, w, life, o)
	local s, was = side(a, b, o), a
	for i = 1, 4 do
		local p = a:Lerp(b, i / 4) + (o.bend or Vector3.zero) * 4 * (i / 4) * (1 - i / 4) + s * (if i % 2 == 0 then -1 else 1) * (0.35 + w * 0.3) * (if i == 4 then 0 else 1)
		line(P, was, p, 0.24, 0.12, life * 0.75, { t0 = (o.t0 or 0) + i * 0.008, color = WHITE:Lerp(P.hot, 0.3), bright = 7 })
		was = p
	end
end
-- (stone thrown off it)
EXTRA.earth = function(P, a, b, w, life, o)
	local p = a:Lerp(b, 0.55) + (o.bend or Vector3.zero) * 0.8
	local s = side(a, b, o)
	X.part(P, Enum.PartType.CornerWedge, { Size = V(0.4, 0.55, 0.4) * clamp(w * 0.6, 0.6, 1.5), CFrame = CFrame.new(p) * CFrame.Angles(p.X, p.Z, 0.6), Color = P.deep:Lerp(Color3.fromRGB(110, 96, 84), 0.6), Material = Enum.Material.Slate }, life * 1.5, function(q, k)
		q.CFrame = CFrame.new(p + s * 2.4 * k + UP * (3.4 * k - 6 * k * k)) * CFrame.Angles(k * 5 + p.X, k * 3, 0.6)
	end)
end
-- (drops that run down from it)
EXTRA.venom = function(P, a, b, w, life, o)
	for _, f in { 0.35, 0.7 } do
		local p = a:Lerp(b, f) + (o.bend or Vector3.zero) * 0.8
		line(P, p, p - UP * (1 + w * 0.5), w * 0.36, 0.02, life * 1.15, { t0 = (o.t0 or 0) + 0.05, brush = true, grow = true, move = -UP * 1.2, color = P.hue, color1 = P.deep, tr = 0.12 })
	end
end
-- (a second band beside it, like water bent)
EXTRA.water = function(P, a, b, w, life, o)
	local s = side(a, b, o)
	line(P, a + s * w * 0.55, b + s * w * 0.25, w * 0.34, 0.03, life * 1.1, { t0 = (o.t0 or 0) + 0.035, bend = (o.bend or Vector3.zero) * 1.12, grow = o.grow, fold = o.fold, brush = true, color = P.hot, color1 = P.hue, bright = 2.6, tr = 0.12 })
end
-- (thin air either side)
EXTRA.wind = function(P, a, b, w, life, o)
	local s = side(a, b, o)
	for _, j in { -1, 1 } do
		line(P, a:Lerp(b, 0.12) + s * j * w * 0.8, a:Lerp(b, 0.94) + s * j * w * 0.45, 0.1, 0.02, life * 0.85, { t0 = (o.t0 or 0) + 0.03, bend = (o.bend or Vector3.zero) * 1.15, grow = true, fold = true, color = P.hot, bright = 4, soft = true })
	end
end
-- (a ray past its end)
EXTRA.holy = function(P, a, b, w, life, o)
	local d = (b - a).Unit
	line(P, b - d * 0.4, b + d * (1.2 + w * 0.6), 0.14, 0.02, life, { t0 = (o.t0 or 0) + 0.04, color = P.hot, color1 = WHITE, bright = 6 })
end
-- (a leaf on its way)
EXTRA.life = function(P, a, b, w, life, o)
	local d, s = (b - a).Unit, side(a, b, o)
	local p = a:Lerp(b, 0.5) + (o.bend or Vector3.zero)
	line(P, p, p + (d + s) * (0.8 + w * 0.35), w * 0.4, 0.02, life * 1.2, { t0 = (o.t0 or 0) + 0.04, bend = d * 0.25, brush = true, grow = true, color = P.hot, color1 = P.hue, bright = 2.2, tr = 0.12 })
end
-- (its figure drawn again, thin and exact)
EXTRA.mana = function(P, a, b, w, life, o)
	local s = side(a, b, o)
	line(P, a + s * w * 0.62, b + s * w * 0.62, 0.09, 0.09, life, { t0 = (o.t0 or 0) + 0.03, bend = o.bend, grow = true, color = P.accent:Lerp(P.hot, 0.4), bright = 5 })
end
-- (and heard again: the same line further out, twice)
EXTRA.sound = function(P, a, b, w, life, o)
	local s = side(a, b, o)
	for i = 1, 2 do
		line(P, a:Lerp(b, 0.1 * i) + s * w * 0.75 * i, a:Lerp(b, 1 - 0.1 * i) + s * w * 0.75 * i, 0.14 / i, 0.14 / i, life * 0.8, { t0 = (o.t0 or 0) + 0.045 * i, bend = o.bend, soft = true, color = P.hot, bright = 4 })
	end
end
-- (bones along it, like the ribs along a spine)
EXTRA.grave = function(P, a, b, w, life, o)
	local d, s = (b - a).Unit, side(a, b, o)
	for i = 1, 3 do
		local p = a:Lerp(b, i / 4) + (o.bend or Vector3.zero) * 0.85
		line(P, p, p + s * (0.9 + w * 0.5) + d * 0.5, w * 0.3, 0.03, life * 1.1, { t0 = (o.t0 or 0) + 0.02 * i, bend = d * 0.3, brush = true, grow = true, color = P.accent, color1 = P.accent:Lerp(P.deep, 0.3), bright = 1.3, tr = 0.06 })
	end
end
-- (the edge of the steel going on past it, thin and white)
EXTRA.physical = function(P, a, b, w, life, o)
	local d = (b - a).Unit
	line(P, b - d * w, b + d * (1 + w * 0.5), 0.3, 0.02, life * 0.45, { t0 = (o.t0 or 0) + 0.03, grow = true, fold = true, color = WHITE, color1 = P.hot, bright = 6 })
end

-- ══ THE FIGURES ══
-- each draws with D: D.s(x0, y0, x1, y1, w, o) a stroke between two points of its plane (R is 1), o.b how
-- far it bows (to its left), o.t when; D.arc(cx, cy, r, a0, a1, w, o) a stroke along a circle; w is a
-- share of R. D.n(n) how many of n this device draws
local FIG: { [string]: (any) -> () } = {}
FxFigure.FIG = FIG
FIG.moon = function(D) -- a crescent, thick in its middle
	D.arc(-0.35, 0, 1.02, -1.25, 1.25, 0.4, { both = true })
	D.arc(-0.62, 0, 1.04, -1.0, 1.0, 0.2, { both = true, t = 0.04, c = 2 })
end
FIG.cross = function(D) -- two cuts through one point
	D.s(-0.95, 0.85, 0.95, -0.85, 0.32, { both = true, b = 0.1 })
	D.s(0.95, 0.85, -0.95, -0.85, 0.32, { both = true, b = -0.1, t = 0.05 })
end
FIG.claws = function(D) -- four rents side by side
	for i = 1, D.n(4) do
		local x = (i - (D.n(4) + 1) / 2) * 0.46
		D.s(x + 0.42, 0.95 - 0.1 * i, x - 0.42, -0.85 + 0.08 * i, 0.22, { b = 0.16, t = i * 0.018 })
	end
end
FIG.jaws = function(D) -- it bites: fangs from above and below
	for _, j in { 1, -1 } do
		D.arc(0, j * 0.35, 0.95, if j > 0 then 0.35 else pi + 0.35, if j > 0 then pi - 0.35 else 2 * pi - 0.35, 0.2, { both = true, m = { 0, -j * 0.22 } })
		for i = 1, D.n(4) do
			local x = -0.6 + (i - 1) * 1.2 / max(1, D.n(4) - 1)
			D.s(x, j * (1.08 - math.abs(x) * 0.35), x * 0.8, j * 0.16, 0.2, { t = 0.03, m = { 0, -j * 0.22 } })
		end
	end
end
FIG.spike = function(D) -- one great point driven up
	D.s(-0.42, -0.9, 0, 1.25, 0.34, { b = 0.05 })
	D.s(0.42, -0.9, 0, 1.25, 0.34, { b = -0.05 })
	D.s(-0.85, -0.85, -0.35, 0.3, 0.2, { t = 0.05 })
	D.s(0.85, -0.85, 0.35, 0.3, 0.2, { t = 0.05 })
end
FIG.hammer = function(D) -- a block of light comes down flat
	D.s(-0.7, 0.45, 0.7, 0.45, 0.46, { both = true, b = 0.02, m = { 0, -0.5 } })
	D.s(0, 1.3, 0, 0.3, 0.24, { m = { 0, -0.5 }, thin = true })
	for i = 1, D.n(4) do
		local x = if i % 2 == 0 then 1 else -1
		D.s(x * 0.15, -0.55, x * (0.55 + i * 0.16), -0.62 + (i // 3) * 0.34, 0.18, { t = 0.06, b = x * 0.06 })
	end
end
FIG.lotus = function(D) -- a flower opening
	local n = D.n(6)
	for i = 1, n do
		local a = i / n * 2 * pi + pi / 2
		for _, j in if D.low then { 1 } else { -1, 1 } do
			D.s(cos(a) * 0.12, sin(a) * 0.12, cos(a), sin(a), 0.2, { b = j * 0.22, thin = j < 0, calm = j < 0 })
		end
	end
end
FIG.whirl = function(D) -- three arms round a still point
	for i = 1, 3 do
		local a = i / 3 * 2 * pi
		D.s(cos(a) * 0.12, sin(a) * 0.12, cos(a + 1.5), sin(a + 1.5), 0.32, { b = -0.42, f = true })
	end
	D.arc(0, 0, 0.98, 0.4, 2, 0.1, { t = 0.05, thin = true, calm = true })
end
FIG.shock = function(D) -- a star of long uneven points
	local n = D.n(8)
	for i = 1, n do
		local a = 0.35 + i / n * 2 * pi
		local l = if i % 2 == 0 then 0.6 else 1.08
		D.s(cos(a) * 0.06, sin(a) * 0.06, cos(a) * l, sin(a) * l, 0.24, { b = 0.06, thin = i % 2 == 0, calm = i % 2 == 0 })
	end
end
FIG.delta = function(D) -- three strokes that close on each other
	for i = 1, 3 do
		local a, b = pi / 2 + i / 3 * 2 * pi, pi / 2 + (i + 1) / 3 * 2 * pi
		D.s(cos(a) * 1.08, sin(a) * 1.08, cos(b) * 1.02, sin(b) * 1.02, 0.26, { t = i * 0.035, b = -0.04 })
	end
	D.s(0, -0.5, 0, 0.55, 0.2, { t = 0.13 })
end
FIG.diamond = function(D) -- a cut stone: four sides and its facets
	for i = 1, 4 do
		local a, b = pi / 2 + i / 4 * 2 * pi, pi / 2 + (i + 1) / 4 * 2 * pi
		D.s(cos(a) * 0.72, sin(a) * 1.12, cos(b) * 0.72, sin(b) * 1.12, 0.22, { b = 0 })
	end
	D.s(-0.7, 0.05, 0.7, 0.05, 0.13, { t = 0.05, thin = true, calm = true })
	D.s(0, 1.05, 0.2, -1.0, 0.13, { t = 0.05, thin = true, calm = true })
end
FIG.star = function(D) -- five points in one line
	for i = 1, 5 do
		local a, b = pi / 2 + i * 0.8 * pi, pi / 2 + (i + 1) * 0.8 * pi
		D.s(cos(a) * 1.05, sin(a) * 1.05, cos(b) * 1.05, sin(b) * 1.05, 0.18, { t = i * 0.02, b = 0, calm = i % 2 == 0 })
	end
end
FIG.eye = function(D) -- it looks at you
	D.arc(0, -0.75, 1.3, 0.95, pi - 0.95, 0.24, { both = true })
	D.arc(0, 0.75, 1.3, pi + 0.95, 2 * pi - 0.95, 0.24, { both = true })
	D.s(0, 0.36, 0, -0.36, 0.3, { both = true, b = 0.02, t = 0.06 })
	D.arc(0, 0, 0.42, 0.3, 2.6, 0.12, { t = 0.06, thin = true, calm = true })
	D.arc(0, 0, 0.42, 3.4, 5.7, 0.12, { t = 0.06, thin = true, calm = true })
end
FIG.wings = function(D) -- two fans of feathers
	for _, j in { -1, 1 } do
		for i = 1, D.n(4) do
			local a = 1.25 - i * 0.42
			D.s(j * 0.16, -0.2, j * cos(a) * (1.3 - i * 0.1), sin(a) * (1.3 - i * 0.1) - 0.1, 0.22, { b = j * 0.2, t = i * 0.02, thin = i > 2, calm = i > 1 })
		end
	end
end
FIG.crown = function(D) -- points on a band
	D.arc(0, 0.9, 1.5, pi + 0.95, 2 * pi - 0.95, 0.2, { both = true })
	for i = 1, 5 do
		local x = (i - 3) * 0.4
		D.s(x * 0.95, -0.5 + math.abs(x) * 0.12, x * 1.25, 0.35 + (if i % 2 == 1 then 0.5 else 0.1), 0.2, { t = 0.02 * math.abs(i - 3), thin = i % 2 == 0, calm = i % 2 == 0 })
	end
end
FIG.comet = function(D) -- it comes down aslant and bursts at the foot
	D.s(1.05, 1.35, -0.25, -0.35, 0.34, { b = 0.08, r = true })
	D.s(1.25, 0.95, -0.15, -0.4, 0.16, { b = 0.05, r = true, t = 0.03, thin = true, calm = true })
	for i = 1, D.n(5) do
		local a = pi * 0.75 + i * 0.52
		D.s(-0.3, -0.4, -0.3 + cos(a) * 0.72, -0.4 + sin(a) * 0.6, 0.2, { t = 0.06, calm = i % 2 == 0 })
	end
end
FIG.fan = function(D) -- blades spread from one hand
	local n = D.n(5)
	for i = 1, n do
		local a = pi * (0.14 + 0.72 * (i - 1) / max(1, n - 1))
		D.s(0, -0.75, cos(a) * 1.15, -0.75 + sin(a) * 1.75, 0.23, { t = i * 0.02, b = 0.03 })
	end
end
FIG.ripples = function(D) -- rings behind each other, broken
	for i = 1, if D.low then 2 else 3 do
		local r = 0.36 + 0.34 * (i - 1)
		for q = 0, 1 do
			D.arc(0, 0, r, q * pi + i * 0.7, q * pi + i * 0.7 + 2.3, 0.26 - 0.05 * i, { both = true, t = i * 0.035, m2 = 0.25, calm = i > 1 })
		end
	end
end
FIG.cage = function(D) -- bars, and two bands round them
	for i = 1, D.n(5) do
		local x = -0.8 + (i - 1) * 1.6 / max(1, D.n(5) - 1)
		D.s(x, -1, x, 1.05, 0.17, { t = i * 0.015, b = 0, calm = i % 2 == 0 })
	end
	D.s(-1, 0.62, 1, 0.62, 0.15, { both = true, b = 0.14, t = 0.07, thin = true, calm = true })
	D.s(-1, -0.6, 1, -0.6, 0.15, { both = true, b = 0.14, t = 0.09, thin = true, calm = true })
end
FIG.branch = function(D) -- a tree of light, struck from above
	D.s(0.1, 1.35, -0.12, 0.35, 0.2, { b = 0.08, r = true })
	D.s(-0.12, 0.4, 0.12, -0.95, 0.24, { b = -0.08, t = 0.02 })
	for i, b in { { -0.1, 0.45, -0.95, 0.75 }, { -0.05, 0.2, 0.9, 0.55 }, { 0.02, -0.2, -0.85, -0.45 }, { 0.08, -0.45, 0.8, -0.8 } } do
		if i <= D.n(4) then
			D.s(b[1], b[2], b[3], b[4], 0.16, { t = 0.03 + i * 0.012, b = if i % 2 == 0 then 0.1 else -0.1, calm = i > 2 })
		end
	end
end
FIG.serpent = function(D) -- a long S with a forked end
	D.s(-0.75, -0.95, 0, -0.05, 0.3, { b = -0.4 })
	D.s(0, -0.05, 0.55, 0.85, 0.3, { b = 0.4, t = 0.05 })
	D.s(0.55, 0.85, 1.05, 1.15, 0.15, { t = 0.1, calm = true })
	D.s(0.55, 0.85, 1.15, 0.75, 0.15, { t = 0.1, calm = true })
end
FIG.chevrons = function(D) -- arrowheads after each other, upward
	for i = 1, if D.low then 2 else 3 do
		local y = -0.75 + (i - 1) * 0.62
		for _, j in { -1, 1 } do
			D.s(0, y + 0.55, j * 0.85, y, 0.22, { t = i * 0.045, b = 0, calm = j > 0 })
		end
	end
end
FIG.glass = function(D) -- two funnels meeting: an hourglass
	D.s(-0.8, 1, 0.8, -1, 0.24, { b = 0.08 })
	D.s(0.8, 1, -0.8, -1, 0.24, { b = -0.08 })
	D.s(-0.95, 1, 0.95, 1, 0.18, { both = true, b = 0.02, t = 0.05, calm = true })
	D.s(-0.95, -1, 0.95, -1, 0.18, { both = true, b = -0.02, t = 0.05, calm = true })
end
FIG.hook = function(D) -- a great hook
	D.s(0.45, 1.25, 0.42, -0.35, 0.28, { b = 0.05 })
	D.arc(-0.12, -0.35, 0.55, 0, -pi * 0.95, 0.28, { t = 0.05 })
	D.s(-0.66, -0.45, -0.32, 0.05, 0.2, { t = 0.1 })
end
FIG.curl = function(D) -- a wave about to break
	for i = 1, if D.low then 2 else 3 do
		local k = 1 - (i - 1) * 0.26
		D.s(-1.05, -0.8, 0.45 * k, 0.75 * k + 0.05, 0.3 - i * 0.05, { b = -0.4 * k, t = i * 0.03, calm = i > 1 })
		D.arc(0.42 * k, 0.38 * k, 0.42 * k, pi * 0.5, -pi * 0.55, 0.22 - i * 0.03, { t = 0.05 + i * 0.03, calm = true })
	end
end
FIG.sun = function(D) -- a ring and its rays
	D.arc(0, 0, 0.5, 0.2, 3.1, 0.18, { both = true })
	D.arc(0, 0, 0.5, 3.4, 6.2, 0.18, { both = true, calm = true })
	local n = D.n(8)
	for i = 1, n do
		local a = i / n * 2 * pi
		D.s(cos(a) * 0.66, sin(a) * 0.66, cos(a) * (1.02 + (i % 2) * 0.2), sin(a) * (1.02 + (i % 2) * 0.2), 0.16, { t = 0.04, b = 0, calm = i % 2 == 0, thin = i % 2 == 0 })
	end
end
FIG.rune = function(D) -- one upright and three strokes off it
	D.s(-0.12, 1.1, -0.12, -1.1, 0.2, { b = 0 })
	D.s(-0.1, 0.9, 0.75, 0.35, 0.18, { t = 0.04, b = 0 })
	D.s(0.75, 0.35, -0.08, -0.15, 0.18, { t = 0.08, b = 0, calm = true })
	D.s(-0.1, -0.3, -0.85, -0.85, 0.18, { t = 0.1, b = 0 })
end
FIG.gear = function(D) -- a wheel with teeth
	local n = D.n(8)
	for i = 1, n do
		local a = i / n * 2 * pi
		D.arc(0, 0, 0.68, a, a + 2 * pi / n * 0.92, 0.18, { calm = true, thin = i % 2 == 0 })
		D.s(cos(a) * 0.72, sin(a) * 0.72, cos(a) * 1.08, sin(a) * 1.08, 0.24, { t = 0.03, b = 0, thin = true, calm = i % 2 == 0 })
	end
end
FIG.twin = function(D) -- two long cuts the same way, one answering the other
	D.s(-1.1, 0.55, 0.85, -0.35, 0.3, { both = true, b = 0.14 })
	D.s(1.1, -0.6, -0.85, 0.3 - 0.95 + 0.35, 0.3, { both = true, b = 0.14, t = 0.07 })
end
FIG.knot = function(D) -- three loops tied
	for i = 1, 3 do
		local a = pi / 2 + i / 3 * 2 * pi
		D.s(0, 0, cos(a + 0.35) * 0.95, sin(a + 0.35) * 0.95, 0.2, { b = -0.26 })
		D.s(cos(a + 0.35) * 0.95, sin(a + 0.35) * 0.95, 0, 0, 0.2, { b = -0.34, t = 0.04, calm = true })
	end
end
FIG.drop = function(D) -- a drop falls and the ring jumps up
	D.s(0, 1.2, -0.22, 0.1, 0.24, { b = 0.12, m = { 0, -0.45 } })
	D.s(0, 1.2, 0.22, 0.1, 0.24, { b = -0.12, m = { 0, -0.45 }, calm = true })
	for i = 1, D.n(6) do
		local x = (if i % 2 == 0 then 1 else -1) * (0.2 + (i // 2) * 0.3)
		D.s(x * 0.7, -0.75, x * 1.3, -0.75 + 0.75 - math.abs(x) * 0.5, 0.18, { t = 0.07, b = -x * 0.12, calm = i > 2 })
	end
end
FIG.shards = function(D) -- broken pieces flying out
	local n = D.n(6)
	for i = 1, n do
		local a = i / n * 2 * pi + 0.5
		local c, s = cos(a), sin(a)
		D.s(c * 0.35, s * 0.35, c * 0.98, s * 0.98, 0.3, { both = true, b = 0.02, m = { c * 0.3, s * 0.3 }, t = (i % 3) * 0.015, calm = i % 2 == 0 })
	end
end
FIG.pincer = function(D) -- it closes from both sides
	for _, j in { -1, 1 } do
		D.arc(j * 0.1, 0, 1, if j > 0 then -1.15 else pi + 1.15, if j > 0 then 1.15 else pi - 1.15, 0.3, { both = true, m = { -j * 0.3, 0 } })
		D.s(j * 1.05, 0, j * 0.3, 0, 0.22, { t = 0.05, m = { -j * 0.2, 0 } })
	end
end
FIG.steps = function(D) -- slabs, each above the last
	for i = 1, if D.low then 3 else 4 do
		local y, x = -0.9 + (i - 1) * 0.58, (i - 2.5) * 0.26
		D.s(x - 0.6, y, x + 0.6, y, 0.24, { both = true, b = 0.02, t = i * 0.035, calm = i % 2 == 0 })
	end
end
FIG.halo = function(D) -- a thin ring over a pillar
	D.arc(0, 0.75, 0.62, 0.1, 3.05, 0.17, { both = true, flat = 0.36 })
	D.arc(0, 0.75, 0.62, 3.25, 6.2, 0.17, { both = true, flat = 0.36, calm = true })
	D.s(-0.2, -1, -0.1, 0.75, 0.22, { b = 0, t = 0.04 })
	D.s(0.2, -1, 0.1, 0.75, 0.22, { b = 0, t = 0.04, calm = true })
	D.s(-0.75, -0.95, 0.75, -0.95, 0.16, { both = true, b = 0.02, t = 0.06, calm = true })
end
FIG.scythe = function(D) -- a long haft and one great curve
	D.s(-0.75, -1.05, 0.35, 0.85, 0.14, { b = 0, thin = true, calm = true })
	D.s(0.35, 0.85, -1.1, 0.2, 0.36, { b = 0.4 })
	D.s(0.3, 0.7, -0.75, 0.25, 0.14, { b = 0.24, t = 0.04, calm = true })
end
FIG.thorns = function(D) -- it grows up crooked, with hooks
	for i = 1, if D.low then 3 else 4 do
		local x = -0.85 + (i - 1) * 0.55
		D.s(x, -0.95, x + 0.25, 0.35 + (i % 2) * 0.55, 0.22, { b = if i % 2 == 0 then 0.18 else -0.18, t = i * 0.02 })
		D.s(x + 0.1, -0.25, x + (if i % 2 == 0 then 0.5 else -0.3), 0.05, 0.15, { t = 0.06, b = 0.05, calm = true })
	end
end
FIG.net = function(D) -- lines tied across
	for i = 1, 3 do
		local q = -0.55 + (i - 1) * 0.55
		D.s(-1, q + 0.35, 1, q - 0.35, 0.13, { both = true, b = 0.1, t = i * 0.02, calm = i ~= 2 })
		D.s(q - 0.35, 1, q + 0.35, -1, 0.13, { both = true, b = 0.1, t = 0.03 + i * 0.02, calm = i ~= 2 })
	end
end
FIG.palm = function(D) -- an open hand
	for i = 1, 4 do
		local a = pi * (0.3 + 0.135 * i)
		D.s(cos(a) * 0.35, sin(a) * 0.35 - 0.1, cos(a) * 1.12, sin(a) * 1.12 - 0.05, 0.22, { b = 0, t = i * 0.012, calm = i % 2 == 0 })
	end
	D.s(0.3, -0.25, 0.85, 0.15, 0.22, { t = 0.05, b = 0.05 })
	D.arc(0, -0.35, 0.42, 0.2, -pi - 0.2, 0.3, { both = true, t = 0.02, calm = true })
end

local NAMES = {}
for name in FIG do
	table.insert(NAMES, name)
end
table.sort(NAMES)
FxFigure.NAMES = NAMES

-- the figure in the plane of `r` and `u` round `at`, R big
function FxFigure.draw(P: any, name: string, at: Vector3, r: Vector3, u: Vector3, R: number, life: number, o: any?)
	o = o or {}
	local f = FIG[name]
	if not f then
		return
	end
	local turn = o.turn or 0
	if turn ~= 0 then
		r, u = r * cos(turn) + u * sin(turn), u * cos(turn) - r * sin(turn)
	end
	if o.flip then
		r = -r
	end
	local n = r:Cross(u)
	local D: any = { low = P.low == true }
	local share = (if P.low then 0.55 else 1) * (if P.me then 1 else 0.6)
	function D.n(k: number): number
		return max(min(k, 3), floor(k * share + 0.5))
	end
	local function on(x: number, y: number): Vector3
		return at + r * x * R + u * y * R
	end
	local colours = { P.hue, P.hue:Lerp(P.hot, 0.45) }
	local function put(a: Vector3, b: Vector3, w: number, q: any, bend: Vector3)
		stroke(P, a, b, w * R, life * (q.long or 1), {
			t0 = (o.t0 or 0) + (q.t or 0), bend = bend, both = q.both, grow = true, fold = q.f, thin = q.thin, calm = q.calm or o.calm, light = o.light, alpha = o.alpha,
			color = colours[q.c or 1], move = if q.m then (r * q.m[1] + u * q.m[2]) * R else nil,
		})
	end
	function D.s(x0: number, y0: number, x1: number, y1: number, w: number, q: any?)
		q = q or {}
		local a, b = on(x0, y0), on(x1, y1)
		local d = b - a
		local s = n:Cross(d)
		put(a, b, w, q, (if s.Magnitude > 1e-3 then s.Unit else u) * (q.b or 0.05) * R)
	end
	function D.arc(cx: number, cy: number, rad: number, a0: number, a1: number, w: number, q: any?)
		q = q or {}
		local sq = q.flat or 1
		local function p(a: number): Vector3
			return on(cx + cos(a) * rad, cy + sin(a) * rad * sq)
		end
		local a, b = p(a0), p(a1)
		if q.m2 then
			local m = (a0 + a1) / 2
			q.m = { cos(m) * q.m2, sin(m) * q.m2 }
		end
		put(a, b, w, q, p((a0 + a1) / 2) - (a + b) / 2)
	end
	f(D)
end

-- ══ THE LANDING ══
-- a small white heart with uneven rays, the figure standing over it, the floor's answer running out to
-- where the blow really reached, and what stays
function FxFigure.land(P: any, name: string, at: Vector3, r: Vector3, u: Vector3, R: number, life: number, o: any?)
	o = o or {}
	local g = X.onFloor(P, at, 0.12)
	local n = if P.low then 3 elseif P.me then 6 else 4
	for i = 1, n do
		local a = i / n * 2 * pi + 0.5 + (i % 3) * 0.17
		local l = R * (0.26 + (i * 29 % 7) * 0.05)
		local d = r * cos(a) + u * sin(a)
		line(P, at + d * 0.3, at + d * l, 0.75, 0.03, 0.17, { brush = true, grow = true, color = WHITE, color1 = P.hot, bright = 6 })
	end
	FxFigure.draw(P, name, at + u * R * 0.24, r, u, R, life, o)
	local mine = P.fig
	if mine and mine.inner and mine.fig == name then
		FxFigure.draw(P, mine.inner, at + u * R * 0.2, r, u, R * 0.46, life * 0.9, { t0 = 0.05, light = true, turn = 0.3 })
	end
	-- (the floor: dark underneath, its colour on top, broken in four)
	local far = clamp((P.R or 5) * 1.15, 6.5, 14)
	local parts = if P.low or not P.me then 3 else 4
	for q = 1, parts do
		local a0 = q / parts * 2 * pi + 0.3
		local a1 = a0 + 2 * pi / parts * (0.62 + (q % 2) * 0.2)
		local m = V(cos((a0 + a1) / 2), 0, sin((a0 + a1) / 2))
		local a, b = g + V(cos(a0), 0, sin(a0)) * far * 0.6, g + V(cos(a1), 0, sin(a1)) * far * 0.6
		stroke(P, a, b, clamp(far * 0.2, 1.2, 2.4), life * 1.1, { t0 = 0.03, both = true, bend = m * far * 0.6 * (1 - cos((a1 - a0) / 2)), move = m * far * 0.42, thin = true, calm = true })
	end
	FxFigure.left(P, at)
end

-- ══ WHAT IS LEFT ══ (half a second, small, on the floor or in the air where it landed)
function FxFigure.left(P: any, at: Vector3)
	local g = X.onFloor(P, at, 0.12)
	local el, few = P.element, P.low or not P.me
	local function up3(h: number, w: number, life: number, o: any?)
		o = o or {}
		for i = 1, if few then 2 else 3 do
			local a = i * 2.1 + (o.turn or 0)
			local p = g + V(cos(a), 0, sin(a)) * (1.5 + (i % 2) * 0.8)
			line(P, p, p + UP * h * (0.7 + (i % 2) * 0.4) + V(cos(a), 0, sin(a)) * (o.lean or 0), w, 0.03, life, { t0 = 0.08 + i * 0.03, brush = true, grow = true, linger = true, bend = V(sin(a), 0, cos(a)) * (o.b or 0.1), move = o.move, color = o.color or P.hue, color1 = o.color1 or P.hot, bright = 2.4, tr = 0.1 })
		end
	end
	local function ring(r: number, life: number, t0: number, w: number, rise: number?)
		for q = 0, 1 do
			local a0, a1 = q * pi + 0.2, q * pi + 2.9
			local function p(a: number): Vector3
				return g + V(cos(a), 0, sin(a)) * r
			end
			line(P, p(a0), p(a1), w, w, life, { t0 = t0, bend = p((a0 + a1) / 2) - (p(a0) + p(a1)) / 2, soft = true, linger = true, move = if rise then UP * rise else nil, color = P.hot, color1 = P.hue, bright = 3 })
		end
	end
	if el == "fire" then
		up3(1.6, 0.9, 0.6, { move = UP * 0.8, b = 0.25, color = P.hot, color1 = P.hue })
	elseif el == "frost" then
		up3(2, 0.7, 0.75, { lean = 0.5, b = 0, color = P.hot, color1 = P.hue })
	elseif el == "earth" then
		for i = 1, if few then 2 else 3 do
			local a = i * 2.2
			local p = g + V(cos(a), 0, sin(a)) * 1.9
			X.part(P, Enum.PartType.Wedge, { Size = V(0.7, 0.2, 0.9), CFrame = CFrame.new(p), Color = P.deep:Lerp(Color3.fromRGB(112, 98, 86), 0.7), Material = Enum.Material.Slate }, 0.75, function(q, k)
				local h = min(1, k * 7) * (1 - max(0, k - 0.75) * 4) * 1.5
				q.Size = V(0.7, max(0.1, h), 0.9)
				q.CFrame = CFrame.new(p + UP * h / 2) * CFrame.Angles(0, -a, 0)
			end)
		end
	elseif el == "lightning" then
		for i = 1, if few then 2 else 4 do
			local a = i * 1.9
			local p = g + V(cos(a), 0, sin(a)) * 1.6 + UP * 0.2
			line(P, p, p + V(cos(a + 1), 0.35, sin(a + 1)) * 1.6, 0.2, 0.04, 0.12, { t0 = 0.1 + i * 0.1, color = WHITE, color1 = P.hot, bright = 7 })
		end
	elseif el == "void" then
		ring(1.6, 0.5, 0.08, 0.3)
		line(P, g + V(-1.2, 0, 0), g + V(1.2, 0, 0.2), 1.6, 1.6, 0.55, { t0 = 0.06, soft = true, linger = true, bend = V(0, 0, 0.12), color = BLACK, color1 = P.deep, bright = 0.5, tr = 0.15 })
	elseif el == "venom" then
		line(P, g + V(-1.6, 0, 0.1), g + V(1.7, 0, -0.1), 1.5, 1.2, 0.7, { t0 = 0.08, soft = true, linger = true, bend = V(0, 0, 0.3), color = P.hue, color1 = P.deep, bright = 1.4, tr = 0.3 })
		up3(0.9, 0.35, 0.5, { move = UP * 0.7 })
	elseif el == "grave" then
		ring(1.4, 0.6, 0.07, 0.2)
		up3(1.1, 0.3, 0.6, { lean = -0.7, b = 0.4 })
	elseif el == "holy" then
		ring(1.8, 0.65, 0.06, 0.18, 1.6)
	elseif el == "life" then
		up3(1.2, 0.8, 0.7, { lean = 0.9, b = 0.3, move = UP * 0.3 })
	elseif el == "water" then
		ring(1.1, 0.45, 0.05, 0.22)
		ring(2, 0.5, 0.15, 0.14)
	elseif el == "wind" then
		for i = 1, if few then 1 else 3 do
			local a = i * 2.1
			line(P, g + V(cos(a), 0.2, sin(a)) * 1.9, g + V(cos(a + 1.8), 0.6, sin(a + 1.8)) * 1.6, 0.3, 0.03, 0.5, { t0 = 0.06 + i * 0.05, brush = true, grow = true, fold = true, bend = V(cos(a + 0.9), 0.4, sin(a + 0.9)) * 1.1, color = P.hot, color1 = P.hue, bright = 3 })
		end
	elseif el == "mana" then
		ring(1.5, 0.6, 0.06, 0.14)
		for i = 1, if few then 0 else 3 do
			local a, b = i / 3 * 2 * pi, (i + 1) / 3 * 2 * pi
			line(P, g + V(cos(a), 0, sin(a)) * 1.5, g + V(cos(b), 0, sin(b)) * 1.5, 0.12, 0.12, 0.6, { t0 = 0.1, grow = true, linger = true, color = P.accent, bright = 4 })
		end
	elseif el == "sound" then
		ring(1.2, 0.3, 0.06, 0.24)
		ring(1.9, 0.3, 0.2, 0.18)
		ring(2.6, 0.3, 0.34, 0.12)
	else
		-- (steel: the cut hangs in the air, cooling)
		for i = 1, if few then 1 else 2 do
			local j = if i == 1 then 1 else -1
			line(P, at + V(-1.5 * j, 1.2, 0), at + V(1.5 * j, -0.9, 0.2), 0.2, 0.03, 0.55, { t0 = 0.05 * i, linger = true, bend = V(0.3 * j, 0.3, 0), color = P.hot, color1 = P.hue, bright = 4 })
		end
	end
end

-- ══ HOW IT GOES THERE ══
-- a cut across you: { edges = { how far in, how thick, when, how much, how far round }, tilt }
FxFigure.CUT = {
	wide = { { { 1, 1, 0, 1, 1.35 }, { 0.84, 0.95, 0.03, 0.75, 1.15 } }, 0 },
	heavy = { { { 0.95, 1.6, 0, 1, 1.05 } }, 0 },
	twin = { { { 1.08, 0.7, 0, 1, 1.3 }, { 0.72, 0.7, 0.06, 1, 1.3 } }, 0 },
	saw = { { { 1, 0.9, 0, 1, 1.3 } }, 0, teeth = 6 },
	steep = { { { 1, 1.1, 0, 1, 1.2 }, { 0.8, 0.7, 0.03, 0.7, 1 } }, 0.75 },
	rise = { { { 1, 1.1, 0, 1, 1.2 }, { 0.8, 0.7, 0.03, 0.7, 1 } }, -0.95 },
	comb = { { { 1.1, 0.5, 0, 1, 1.2 }, { 0.88, 0.5, 0.02, 1, 1.2 }, { 0.66, 0.5, 0.04, 1, 1.2 } }, 0.15 },
	round = { { { 1, 0.9, 0, 1, 1.5 }, { 1, 0.9, 0.05, 0.8, 1.5, pi } }, 0 },
	scissor = { { { 1, 1, 0, 1, 1.1 } }, 0.5, again = -0.5 },
}
-- a way to a place: what runs along it (client/FxBody.spear)
FxFigure.WAY = { "blades", "drill", "bars", "heads", "beads", "ribbon", "rails", "forks", "steps" }
-- a way from a to b: `wide` how far its strokes stand off the line, `k` how strong
local WAY: { [string]: (any, Vector3, Vector3, Vector3, Vector3, Vector3, number, number, number) -> () } = {}
FxFigure.WAYS = WAY
local LIFE = 0.36
-- three long blades that meet at the point
WAY.blades = function(P, a, b, d, s, u, L, w, k)
	for i, j in if P.low then { 1 } else { 1, -1, 0 } do
		local off = s * j * w * 0.7 + u * (if j == 0 then w * 0.5 else 0)
		stroke(P, a + off * 0.8, b, w * 1.2, LIFE, { bend = off * 1.4, grow = true, fold = true, thin = i > 1, calm = i > 1 })
	end
end
-- a screw: strokes that wind round the line
WAY.drill = function(P, a, b, d, s, u, L, w, k)
	local n = clamp(floor(L / 3), 3, if P.low then 4 else 7)
	for i = 1, n do
		local f0, f1 = (i - 1) / n, i / n
		local t0, t1 = i * 2.2, i * 2.2 + 2.4
		local r = w * (1.25 - 0.6 * f0)
		local p, q = a:Lerp(b, f0) + (s * cos(t0) + u * sin(t0)) * r, a:Lerp(b, min(1, f1 + 0.06)) + (s * cos(t1) + u * sin(t1)) * r
		local m = (t0 + t1) / 2
		stroke(P, p, q, w * 0.75, LIFE * 0.9, { t0 = f0 * 0.07, bend = (s * cos(m) + u * sin(m)) * r * 0.75, grow = true, fold = true, thin = true, calm = i % 3 ~= 1 })
	end
	line(P, a, b, 0.1, 0.4, LIFE * 0.7, { grow = true, fold = true, color = P.hot, color1 = WHITE, bright = 7 })
end
-- upright bars that spring up one after another
WAY.bars = function(P, a, b, d, s, u, L, w, k)
	local n = clamp(floor(L / 3.2), 3, if P.low then 4 else 7)
	for i = 1, n do
		local p = X.onFloor(P, a:Lerp(b, i / n), 0.1)
		local h = (1.8 + 2.2 * i / n) * (0.8 + 0.3 * k)
		stroke(P, p + s * (if i % 2 == 0 then 0.5 else -0.5), p + UP * h + d * 0.5, w * 0.95, LIFE, { t0 = i / n * 0.1, bend = d * -0.2, grow = true, thin = i % 2 == 0, calm = i % 2 == 0 })
	end
end
-- arrowheads after each other
WAY.heads = function(P, a, b, d, s, u, L, w, k)
	local n = clamp(floor(L / 4), 2, if P.low then 3 else 5)
	for i = 1, n do
		local p = a:Lerp(b, i / n)
		local r = w * (0.9 + 0.7 * i / n)
		for _, j in { -1, 1 } do
			stroke(P, p + d * r * 0.7, p - d * r * 1.1 + s * j * r * 1.3, w * 0.8, LIFE, { t0 = i / n * 0.09, bend = s * j * 0.15, grow = true, thin = i < n, calm = i < n or j > 0 })
		end
	end
end
-- a string of lights, each a small star, growing toward the end
WAY.beads = function(P, a, b, d, s, u, L, w, k)
	local n = clamp(floor(L / 3), 3, if P.low then 4 else 7)
	for i = 1, n do
		local p = a:Lerp(b, i / n) + u * sin(i * 1.7) * 0.4
		local r = w * (0.55 + 0.6 * i / n)
		stroke(P, p - s * r, p + s * r, w * 0.55, LIFE * 0.8, { t0 = i / n * 0.1, both = true, bend = u * 0.06, thin = true, calm = true })
		stroke(P, p - u * r, p + u * r * 1.3, w * 0.55, LIFE * 0.8, { t0 = i / n * 0.1, bend = s * 0.06, thin = i < n, calm = i < n })
	end
	line(P, a, b, 0.05, 0.14, LIFE * 0.8, { grow = true, fold = true, color = P.hot, bright = 5 })
end
-- one band that swings from side to side
WAY.ribbon = function(P, a, b, d, s, u, L, w, k)
	local n = clamp(floor(L / 5), 2, if P.low then 3 else 4)
	for i = 1, n do
		local j = if i % 2 == 0 then 1 else -1
		stroke(P, a:Lerp(b, (i - 1) / n), a:Lerp(b, i / n), w * 1.05, LIFE * 1.05, { t0 = (i - 1) / n * 0.09, bend = (s * j + u * 0.5 * j) * w * 1.5, grow = true, fold = true, both = true, calm = i > 1, thin = i % 2 == 0 })
	end
end
-- two straight rails with rungs of light between them
WAY.rails = function(P, a, b, d, s, u, L, w, k)
	for _, j in { -1, 1 } do
		stroke(P, a + s * j * w * 0.95, b + s * j * w * 0.35, w * 0.7, LIFE, { bend = s * j * 0.2, grow = true, fold = true, calm = j > 0 })
	end
	line(P, a, b, 0.25, 0.5, LIFE * 0.8, { grow = true, fold = true, color = P.hot, color1 = WHITE, bright = 7 })
	for i = 1, if P.low then 0 else clamp(floor(L / 4), 2, 5) do
		local p = a:Lerp(b, i / 6 + 0.1)
		line(P, p - s * w * 0.95, p + s * w * 0.95, 0.12, 0.12, LIFE * 0.7, { t0 = i * 0.018, soft = true, bend = d * 0.3, color = P.hot, bright = 4 })
	end
end
-- a crooked line that forks on its way
WAY.forks = function(P, a, b, d, s, u, L, w, k)
	local n = clamp(floor(L / 3.4), 3, if P.low then 4 else 6)
	local was = a
	for i = 1, n do
		local j = if i % 2 == 0 then 1 else -1
		local p = a:Lerp(b, i / n) + (if i == n then Vector3.zero else s * j * w * 0.9 + u * sin(i * 2.3) * w * 0.5)
		stroke(P, was, p, w * 0.85, LIFE * 0.85, { t0 = i * 0.012, bend = u * 0.08, calm = i % 2 == 0, thin = i % 2 == 0 })
		if i < n and not P.low then
			line(P, p, p + d * 1.8 + s * j * (1.4 + w), 0.3, 0.03, LIFE * 0.7, { t0 = i * 0.012 + 0.02, grow = true, brush = true, color = P.hot, color1 = P.hue, bright = 4 })
		end
		was = p
	end
end
-- short strokes, left and right, like feet
WAY.steps = function(P, a, b, d, s, u, L, w, k)
	local n = clamp(floor(L / 2.6), 3, if P.low then 4 else 8)
	for i = 1, n do
		local j = if i % 2 == 0 then 1 else -1
		local p = X.onFloor(P, a:Lerp(b, i / n), 0.35) + s * j * w * 0.7
		stroke(P, p - d * 0.9, p + d * 1.3 + UP * 0.9, w * 0.9, LIFE, { t0 = i / n * 0.11, bend = UP * -0.25, grow = true, thin = i % 2 == 0, calm = i % 2 == 0 })
	end
	line(P, a, b, 0.05, 0.3, LIFE * 0.75, { grow = true, fold = true, color = P.hot, color1 = WHITE, bright = 6 })
end
function FxFigure.way(P: any, name: string, a: Vector3, b: Vector3, wide: number, k: number)
	local go = b - a
	local L = go.Magnitude
	if L < 1 then
		return
	end
	local d = go.Unit
	local s = if math.abs(d.Y) > 0.9 then V(1, 0, 0) else V(-d.Z, 0, d.X).Unit
	local f = WAY[name] or WAY[FxFigure.WAY[#name % #FxFigure.WAY + 1]] or WAY.blades
	f(P, a, b, d, s, s:Cross(d).Unit, L, clamp(wide, 0.8, 2.6), k)
end
local CUTS = {}
for name in FxFigure.CUT do
	table.insert(CUTS, name)
end
table.sort(CUTS)

-- ══ WHICH MOVE HAS WHICH ══ (chosen by hand for each class's first two keys: what the move says it does.
-- figure, its cut or its way. Everything else takes a free one of its class or its weapon: `of`)
FxFigure.PICK = {
	-- the Fighter
	cleave = "moon wide", rising_cut = "spike rise", double_cleave = "twin twin", hundred_cuts = "net comb", overhead_cut = "scythe steep", pommel_jab = "hammer bars",
	mo_anvil_ringing_blow = "hammer heavy", mo_edges_edge_of_edges = "delta comb", mo_edges_falling_crescents = "moon ribbon", mo_wilds_crown_claw = "claws saw", mo_wilds_tooth_and_storm = "jaws saw",
	sc_blade_master_first_light = "halo rise", sc_blade_master_returning_edge = "whirl round", sc_blade_master_sky_rending = "scythe rails", sc_blade_master_sovereign_draw = "eye heavy",
	sc_iron_breaker_forge_hammer = "hammer steep", sc_iron_breaker_hammer_fist = "shock bars", sc_iron_breaker_molten_knuckle = "palm heavy", sc_iron_breaker_rivet_punch = "gear beads",
	sc_wildheart_feral_frenzy = "claws scissor", sc_wildheart_primal_rake = "claws round", sc_wildheart_rake = "claws comb", sc_wildheart_snap_bite = "jaws wide", sundering_blow = "steps heavy",
	berserk_rush = "comet drill", charging_cut = "chevrons rails", hook_step = "hook drill", keel_rise = "curl rise", leap_strike = "thorns steps", lion_pounce = "jaws heavy",
	mo_anvil_anvil_wall = "steps bars", mo_anvil_meteor_shoulder = "comet heavy", mo_edges_horizon_draw = "twin rails", mo_edges_ten_thousand_steps = "fan steps", mo_wilds_herd_charge = "curl wide", mo_wilds_sky_pounce = "claws drill",
	sc_blade_master_flowing_step = "serpent ribbon", sc_blade_master_half_step = "cross heads", sc_blade_master_petal_storm = "lotus beads", sc_blade_master_thousandfold = "fan forks",
	sc_iron_breaker_earthsplitter = "spike steps", sc_iron_breaker_forge_rush = "star bars", sc_iron_breaker_ram_charge = "pincer heavy", sc_iron_breaker_shoulder_check = "shock rails",
	sc_wildheart_alpha_leap = "palm steep", sc_wildheart_low_dash = "pincer drill", sc_wildheart_pounce = "drop heavy", sc_wildheart_stampede = "wings heads", shoulder_charge = "diamond heads", storm_charge = "branch drill",
	-- the Mage
	arcanum_ray = "halo rails", crystal_magic_shard = "diamond beads", flame_lance = "spike drill", glacier_spear = "thorns blades", glass_comet = "comet beads", line_magic_thread = "net rails", line_magic_twin_thread = "knot ribbon",
	mana_bolt = "star heads", mo_codex_annulment_line = "eye rails", mo_codex_falling_script = "rune steps", mo_furnace_crimson_needle = "spike rails", mo_storm_ninefold_spark = "branch forks", prism_bolts = "delta heads",
	relay_flare = "sun forks", sc_arcanist_archsage_bolt = "halo rails", sc_arcanist_seeker_lines = "eye beads", sc_arcanist_thread_bolt = "hook ribbon", sc_arcanist_twin_threads = "glass ribbon",
	sc_emberwright_ember_dart = "drop heads", sc_emberwright_furnace_bolt = "shock drill", sc_emberwright_hot_coals = "steps beads", sc_emberwright_spark_shower = "fan beads", sc_tempest_weaver_forked_sky = "branch rails",
	sc_tempest_weaver_spark_needle = "chevrons forks", sc_tempest_weaver_thunder_lash = "serpent forks", sc_tempest_weaver_twin_sparks = "twin forks", solar_thread = "crown rails", spark_dart = "cross forks",
	storm_relay = "net forks", void_needle = "pincer drill", weight_magic_press = "hammer steps", winter_fan = "fan blades", woven_bolts = "rune beads",
	arcane_step = "whirl ribbon", astral_walk = "halo ribbon", comet_step = "comet drill", crystal_magic_crystal_step = "shards heads", crystal_magic_prison = "cage bars", ley_step = "glass rails", line_magic_step = "cage rails",
	mo_codex_page_turn = "wings ribbon", mo_codex_sky_thread = "chevrons rails", mo_furnace_furnace_wings = "wings blades", mo_furnace_molten_lines = "claws bars", mo_storm_bolt_road = "delta forks", mo_storm_lightning_rain = "comet forks", mo_storm_storm_road = "gear forks",
	mo_grave_will_o_wisp = "drop beads", mo_grave_ghost_walk = "ripples ribbon", sc_gravecaller_bone_splinter = "thorns heads", sc_gravecaller_point_the_way = "pincer steps", sc_gravecaller_trade_places = "twin ribbon",
	sc_gravecaller_two_graves = "cage beads", sc_gravecaller_crook_swing = "hook blades", sc_gravecaller_knucklebones = "shards steps", sc_gravecaller_bone_tide = "curl heads", sc_gravecaller_lantern_ray = "sun ribbon",
	sc_arcanist_fold_space = "knot beads", sc_arcanist_null_seal = "ripples bars", sc_arcanist_short_fold = "diamond rails", sc_arcanist_star_chart = "star rails", sc_emberwright_ember_hop = "lotus drill", sc_emberwright_ember_wings = "crown blades",
	sc_emberwright_fire_lines = "moon heads", sc_emberwright_flame_skate = "serpent ribbon", sc_tempest_weaver_nine_bolts = "shards forks", sc_tempest_weaver_static_hop = "spike forks", sc_tempest_weaver_storm_step = "thorns forks", sc_tempest_weaver_thunder_dash = "claws forks",
	sky_fault = "steps heavy", spell_skip = "ripples beads", spellstride = "scythe forks", weight_magic_heavy_step = "drop bars", weight_magic_lift = "chevrons steps", winter_dial = "gear blades",
	-- the Assassin
	backstab_lunge = "fan scissor", ghost_dash = "claws drill", knife_dance_knife_rain = "shards beads", knife_dance_knife_step = "twin steps", mo_veil_through_the_veil = "eye ribbon", mo_veil_unheard_steps = "net scissor",
	mo_venoms_green_needle = "spike drill", mo_venoms_viper_waltz = "serpent ribbon", mo_winter_glass_street = "thorns steps", mo_winter_hundred_icicles = "star bars", mo_winter_winter_road = "chevrons blades",
	moon_step = "moon steps", needle_exit = "glass heads", sc_phantom_hundred_steps = "scythe steps", sc_phantom_side_slip = "wings heads", sc_phantom_vanish_step = "whirl beads", sc_phantom_veil_walk = "halo ribbon",
	sc_rimeblade_frost_slide = "curl rails", sc_rimeblade_ice_glide = "delta rails", sc_rimeblade_mirror_ice = "diamond round", sc_rimeblade_winter_steps = "lotus steps", sc_venom_dancer_dancing_cut = "whirl ribbon", sc_venom_dancer_serpent_line = "curl wide",
	sc_venom_dancer_side_skip = "drop beads", sc_venom_dancer_venom_rain = "thorns beads", shade_slip = "ripples rails", shadow_step = "pincer rails", side_step = "comet ribbon", smoke_bomb = "shock beads",
	blade_flurry = "cross scissor", fan_of_knives = "fan heads", fang_feint = "jaws scissor", knife_dance_first_knife = "delta heads", knife_dance_quiet_knives = "gear beads", mo_veil_soundless_cut = "moon heavy", mo_venoms_thousandth_sting = "crown beads",
	mo_venoms_wilting_line = "hook forks", mo_winter_rime_reaper_cut = "scythe wide", quick_nick = "twin comb", quickdraw_cut = "eye steep", sc_phantom_after_image = "twin twin", sc_phantom_ghost_cut = "ripples comb", sc_phantom_hushed_cut = "cross wide",
	sc_phantom_two_shades = "knot drill", sc_rimeblade_chill_cut = "claws twin", sc_rimeblade_cold_pair = "glass bars", sc_rimeblade_reaper_frost = "hook steep", sc_rimeblade_winter_edge = "star saw", sc_venom_dancer_sovereign_sting = "chevrons drill",
	sc_venom_dancer_sting = "star forks", sc_venom_dancer_twin_stings = "scythe twin", sc_venom_dancer_viper_coil = "knot ribbon", twin_fang_strike = "jaws ribbon", viper_bite = "jaws forks",
	-- the Healer
	guiding_rush = "comet rails", halo_leap = "halo bars", helping_wind = "whirl ribbon", light_step = "sun beads", mending_arts_green_rings = "ripples beads", mending_arts_mend_step = "lotus ribbon", mercy_seal = "crown bars",
	mo_bloom_petal_road = "thorns ribbon", mo_bloom_spring_guardian = "palm bars", mo_choir_echoing_round = "ripples ribbon", mo_choir_song_step = "wings beads", mo_dawn_light_step = "glass rails", mo_dawn_pillar_of_morning = "spike bars",
	purifying_wave = "curl wide", sc_choirwarden_choir_wall = "cage bars", sc_choirwarden_echo_step = "twin beads", sc_choirwarden_skip_beat = "chevrons heads", sc_choirwarden_song_wind = "curl round", sc_exorcist_dawn_step = "drop rails",
	sc_exorcist_halo_step = "gear rails", sc_exorcist_light_step = "chevrons rails", sc_exorcist_radiant_chains = "knot bars", sc_lifebinder_grove_road = "wings steps", sc_lifebinder_root_step = "hook steps", sc_lifebinder_saint_steps = "drop steps",
	sc_lifebinder_vine_step = "serpent ribbon", sun_step = "star steps", wing_step = "wings blades",
	dawn_needle = "fan drill", gentle_touch = "palm beads", halo_toss = "moon round", mending_arts_quick_mend = "cross beads", mending_arts_steady_heart = "drop beads", mend = "lotus beads", mo_bloom_thorned_bloom = "thorns drill",
	mo_choir_stone_breaking_note = "shards heads", mo_dawn_first_light = "sun drill", mo_dawn_lances_of_day = "fan blades", radiant_spark = "shock bars", sc_choirwarden_chorus_call = "delta ribbon", sc_choirwarden_keeper_canon = "steps heads",
	sc_choirwarden_note = "glass heads", sc_choirwarden_two_notes = "pincer scissor", sc_exorcist_dawn_ray = "halo rails", sc_exorcist_holy_needle = "spike heads", sc_exorcist_radiant_word = "rune steps", sc_exorcist_two_rays = "delta wide",
	sc_lifebinder_bloom_burst = "sun steps", sc_lifebinder_grove_seed = "diamond forks", sc_lifebinder_seed_shot = "whirl bars", sc_lifebinder_small_bloom = "fan beads", small_mend = "knot ribbon", soothing_light = "diamond beads",
	-- the Ranger
	backstep_shot = "ripples heads", cliff_leap = "chevrons heads", hawk_dive = "wings drill", kite_wire = "net rails", mo_horizon_hundred_arrow_line = "fan rails", mo_horizon_skyline_leap = "twin heads", mo_host_hawk_host = "wings ribbon",
	mo_host_host_charge = "crown wide", mo_host_vanguard_riders = "chevrons comb", mo_sky_gale_lances = "spike drill", mo_sky_sky_walk = "steps ribbon", sc_beastcaller_leap_aside = "palm beads", sc_beastcaller_legion_charge = "claws heads",
	sc_beastcaller_pack_run = "jaws steps", sc_marksman_back_roll = "shock heads", sc_marksman_horizon_line = "net heads", sc_marksman_skyline_shot = "star rails", sc_marksman_step_and_shoot = "cross heads", sc_pathfinder_quick_vault = "hook ribbon",
	sc_pathfinder_sky_road = "scythe drill", sc_pathfinder_sky_step = "glass ribbon", sc_pathfinder_wind_leap = "lotus heads", sky_archery_light_step = "sun beads", sky_archery_through_arrow = "rune rails", sky_step = "drop drill", trackers_leap = "whirl drill",
	tumble_shot = "delta heads", wind_vault = "curl ribbon",
	fire_arrow = "comet drill", gale_piercer = "serpent drill", mo_horizon_arrow_past_sight = "eye rails", mo_host_vanguard_call = "crown bars", mo_sky_wind_blade = "moon twin", multishot = "fan heads", piercing_arrow = "spike rails", rail_shot = "branch rails",
	sc_beastcaller_call_hound = "jaws heads", sc_beastcaller_hawk_flight = "wings rails", sc_beastcaller_legion_lance = "gear wide", sc_beastcaller_whistle_hawk = "wings comb", sc_marksman_double_tap = "twin rails", sc_marksman_horizon_shot = "halo heads",
	sc_marksman_star_arrow = "star beads", sc_marksman_true_shot = "diamond heads", sc_pathfinder_gust_arrow = "whirl round", sc_pathfinder_sky_arrow = "delta drill", sc_pathfinder_strider_volley = "shards drill", sc_pathfinder_twin_gusts = "pincer twin",
	sky_archery_light_arrow = "sun rails", steady_shot = "eye heads", swift_loose = "claws rails",
	-- the Tanker
	boulder_roll = "gear heavy", brace_step = "pincer heavy", bulwark_charge = "diamond bars", hero_landing = "sun bars", iron_muster = "crown bars", iron_stride = "chevrons steps", mo_bastion_last_wall_charge = "diamond heads", mo_bastion_shield_host = "crown rails",
	mo_mountain_mountain_road = "steps heavy", mo_mountain_rising_cliff = "steps bars", mo_mountain_stone_host = "palm bars", mo_tide_pressure_line = "drop rails", mo_tide_ride_the_deep = "curl ribbon", rampart_leap = "hammer bars", sc_bulwark_bulwark_rush = "chevrons rails",
	sc_bulwark_gate_of_light = "cage rails", sc_bulwark_rampart_march = "comet bars", sc_bulwark_shield_step = "halo rails", sc_sentinel_cliff_rise = "thorns bars", sc_sentinel_heavy_step = "shock steps", sc_sentinel_landslide_step = "curl saw",
	sc_sentinel_rockslide = "shards heavy", sc_tidewall_deep_current = "whirl wide", sc_tidewall_surf = "serpent ribbon", sc_tidewall_tidal_leap = "drop drill", sc_tidewall_wave_step = "ripples wide", wall_rush = "cage bars",
	anvil_blow = "hammer steep", fortress_blow = "scythe heavy", gate_slam = "glass bars", mo_bastion_bastion_edge = "moon round", mo_mountain_mountain_fist = "spike bars", mo_tide_undertow_strike = "pincer wide", rampart_slam = "ripples bars",
	sc_bulwark_bastion_strike = "hammer rails", sc_bulwark_bright_bash = "shock wide", sc_bulwark_rampart_bash = "rune heavy", sc_bulwark_shield_tap = "delta twin", sc_sentinel_mountain_fist = "palm heavy", sc_sentinel_rock_toss = "comet beads",
	sc_sentinel_stone_jab = "fan steps", sc_sentinel_warden_fist = "palm steps", sc_tidewall_deep_lash = "hook ribbon", sc_tidewall_riptide = "claws wide", sc_tidewall_tide_slap = "moon ribbon", sc_tidewall_water_whip = "serpent drill",
	shield_bash = "diamond heavy", shield_shove = "chevrons wide", taunting_strike = "twin heavy",
} :: { [string]: string }

-- which figures a shape takes first, when nobody chose one for the move
local SUITS: { [string]: { string } } = {
	slash = { "moon", "twin", "scythe", "claws", "cross", "comet" }, strike = { "shock", "palm", "hammer", "delta", "cross", "pincer" }, lance = { "spike", "chevrons", "cross", "fan" }, dash = { "comet", "chevrons", "twin", "serpent", "wings" },
	ward = { "crown", "diamond", "wings", "sun", "halo" }, motes = { "lotus", "halo", "sun", "drop" }, bind = { "cage", "net", "pincer", "knot" }, blink = { "whirl", "glass", "ripples", "shards" }, rain = { "drop", "comet", "fan", "thorns" },
	nova = { "sun", "shock", "gear", "ripples" }, shockwave = { "ripples", "curl", "shock" }, field = { "whirl", "gear", "ripples", "star" }, chain = { "knot", "branch", "net" }, spikes = { "thorns", "spike", "shards" }, leap = { "hammer", "comet", "drop" },
}
local group: { [string]: { [string]: number } } = {}
local chosen: { [string]: any } = {}
local ready = false
local function hash(s: string): number
	local h = 7
	for i = 1, #s do
		h = (h * 31 + string.byte(s, i)) % 1000003
	end
	return h
end
local function cutter(ab: any): boolean
	local s, p = ab.shape, ab.play
	return s == "slash" or s == "cone" or s == "wave" or p == "sweep" or p == "boomerang" or p == "echo" or p == "facing" or p == "focus"
end
local function groupOf(ab: any): string
	local class = ab.class
	return if class and class ~= "any" then class else tostring(ab.family or ab.unlock or string.match(ab.id, "^%a+_%a+") or "any")
end
local function begin()
	ready = true
	local A: any = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Abilities"))
	local list = table.clone(A.list)
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	local again: { [string]: number } = {}
	local INNER = { "star", "whirl", "delta", "diamond", "cross", "ripples" }
	local function take(ab: any, fig: string, carry: string)
		local g = groupOf(ab)
		group[g] = group[g] or {}
		group[g][fig] = (group[g][fig] or 0) + 1
		-- (the second of its class and element with that figure: another one inside it, and turned a little)
		local key = g .. " " .. fig .. " " .. tostring(ab.element)
		local n = again[key] or 0
		again[key] = n + 1
		local inner = if n == 0 then nil else INNER[(hash(ab.id) + n) % #INNER + 1]
		chosen[ab.id] = { fig = fig, carry = carry, turn = (n % 3) * 0.32, inner = if inner == fig then "shards" else inner }
	end
	for _, ab in list do
		local pick = FxFigure.PICK[ab.id]
		if pick then
			local w = string.split(pick, " ")
			take(ab, w[1], w[2])
		end
	end
	for _, ab in list do
		if not chosen[ab.id] then
			-- (the one its class or weapon has used least, its shape's own first)
			local used = group[groupOf(ab)] or {}
			local h = hash(ab.id)
			local best, score = NAMES[1], math.huge
			local suits = SUITS[ab.shape] or {}
			for i = 1, #NAMES do
				local name = NAMES[(h + i) % #NAMES + 1]
				local s = (used[name] or 0) * 10 + (if table.find(suits, name) then -6 else 0) + i * 0.01
				if s < score then
					best, score = name, s
				end
			end
			take(ab, best, if cutter(ab) then CUTS[h % #CUTS + 1] else FxFigure.WAY[h % #FxFigure.WAY + 1])
		end
	end
end
function FxFigure.of(ab: any): any
	if not ready then
		begin()
	end
	local id = if type(ab) == "table" then ab.id else ab
	return (id and chosen[id]) or { fig = NAMES[hash(tostring(id)) % #NAMES + 1], carry = "wide", turn = 0 }
end

-- ══ A SOLID OF LIGHT ══
-- What a play sets down, throws or raises (client/PlayFx) was a part of its colour: where our own shapes
-- can't be built (client/GemMesh) that is a coloured block. Stone, ice and steel may be solid; anything
-- else is a body of strokes in the same place, moving, turning and growing with a part nobody sees.
local FIRM: { [any]: boolean } = {}
for _, name in { "Slate", "Rock", "Basalt", "Granite", "Concrete", "Ice", "Glacier", "Metal", "DiamondPlate", "Wood", "WoodPlanks", "Limestone", "Marble", "LeafyGrass",
	-- (and every floor there is: a street or a hall broken open throws up its own stone. These were missing, and on
	-- cobbles, asphalt or earth the pieces turned into white shards brighter than the blow that broke them)
	"Cobblestone", "Brick", "Pavement", "Asphalt", "Ground", "Mud", "Grass", "Sand", "Sandstone", "Snow", "Pebble", "Salt", "CrackedLava",
	"Plaster", "CeramicTiles", "ClayRoofTiles", "RoofShingles", "CorrodedMetal" } do
	FIRM[name] = true
end
-- is this better drawn as light? props: a part's (Size, Material, Shape), gem: the shape it would have
function FxFigure.light(props: any, gem: string?): boolean
	if gem then
		local ok, there = pcall(function()
			return (require((script.Parent :: any).GemMesh) :: any).template(gem) ~= nil
		end)
		if ok and there then
			return false
		end
	end
	local s = props.Size
	local d = { s.X, s.Y, s.Z }
	table.sort(d)
	if d[2] < 0.4 or (props.Shape == Enum.PartType.Cylinder and d[1] < 0.3) or (props.Transparency or 0) >= 0.99 then
		return false -- (a stick, a round on the floor, nothing at all)
	end
	return not FIRM[if props.Material then props.Material.Name else "Plastic"] or (gem == "petal" and d[2] > 1.2)
end
-- A BOX NOBODY SHOULD SEE: a wide thing you can see through, a wide coloured one, or a wide flat sheet.
-- (a stone, a splinter of ice or steel up to about a stud across, or a whole rock, may be solid.)
-- The two places every loose or pooled part comes through ask this: client/FxShipped.cut, client/CombatFx
FxFigure.WIDE = 1.1
function FxFigure.wide(size: Vector3, tr: number?, mat: any): boolean
	local d = { size.X, size.Y, size.Z }
	table.sort(d)
	if d[2] < FxFigure.WIDE or (tr or 0) >= 0.95 then
		return false
	end
	-- (a stone stays a stone while it fades; ice is seen through)
	local name = if mat then mat.Name else "Neon"
	return ((tr or 0) > 0.05 and (not FIRM[name] or name == "Ice" or name == "Glacier")) or not FIRM[name] or (d[1] < d[2] * 0.35 and d[2] > 1.6)
end
-- a pale round sheet you see through, lying there (a dark one is a hole: that may be)
function FxFigure.sheet(size: Vector3, tr: number?, c: Color3): boolean
	return size.X < 0.5 and min(size.Y, size.Z) > 1.6 and (tr or 0) > 0.05 and (tr or 0) < 0.95 and max(c.R, c.G, c.B) > 0.3
end
-- draws it as light instead -> what takes the light off again (a pooled part's next life)
local lately, since = 0, 0
function FxFigure.unbox(p: BasePart, low: boolean): (() -> ())?
	local c = p.Color
	local top = max(c.R, c.G, c.B)
	local hue = if top < 0.45 then c:Lerp(WHITE, 0.3) else c
	-- (a storm of them at once is drawn lighter)
	local now = os.clock()
	if now - since > 1.2 then
		lately, since = 0, now
	end
	lately += 1
	local shape = if p:IsA("Part") then p.Shape else nil
	return FxFigure.dress(p, if shape == Enum.PartType.Cylinder then "disc" elseif shape == Enum.PartType.Ball then "orb" else nil, { hue, hue:Lerp(WHITE, 0.65), c:Lerp(BLACK, 0.65) }, low or lately > 14)
end
-- how: "cracks" (a rock that stays one, lit), "orb" (round), "leaf" (broad at its foot, a point on top),
-- "pool" (it lies there and stays: water, goo, molten rock; its edge and its drift are drawn on it), "disc" (a
-- standing one; only its light), else a lens. c = { hue, hot, deep }
-- (what stands between your lens and you: its light goes thinner, client/PlayFx.VEIL. k: 0 as it was made .. 1 gone)
local thinner: { [BasePart]: (number) -> () } = setmetatable({}, { __mode = "k" }) :: any
-- (what takes the light off that it has on now: a piece is lit ONCE. Whoever makes one lights it, and a box that comes
-- through client/FxShipped.cut is lit there too: both at once was every wall and blade of a move twice as bright, and
-- twice as heavy, as it was drawn to be)
local worn: { [BasePart]: () -> () } = setmetatable({}, { __mode = "k" }) :: any
local function strip(p: BasePart)
	local off = worn[p]
	if off then
		worn[p] = nil
		off()
	end
end
function FxFigure.veil(p: BasePart, k: number)
	local f = thinner[p]
	if f then
		f(k)
	end
end
-- HOW MANY WERE LIT IN THE LAST HALF SECOND, and from which on they are drawn with fewer strokes, then with the fewest.
-- (one or two of them are looked at; thirty at once are a swarm, and each was fourteen pieces made in the one frame
-- the move went off: the hitch at the start of the great ones. tools/vfx/ult_cost counts it)
-- (at once: so many are lit in the frame they are made in. The others wait their turn, `each` a frame: unseen till then,
-- and thirty of them are all lit within three frames)
FxFigure.SWARM = { over = 0.5, lighter = 8, least = 20, atOnce = 8, each = 9 }
local swarm, swarmAt = 0, 0
local RunService: any = game:GetService("RunService")
local queue: { () -> () } = {}
local turn: any = nil
local atOnce, atOnceT = 0, -1
local function nextOnes()
	for _ = 1, FxFigure.SWARM.each do
		local f = table.remove(queue, 1)
		if not f then
			break
		end
		pcall(f)
	end
	if #queue == 0 and turn then
		turn:Disconnect()
		turn = nil
	end
end
local function inTurn(f: () -> ())
	local now = os.clock()
	if now - atOnceT > 0.008 then
		atOnce, atOnceT = 0, now
	end
	atOnce += 1
	if atOnce <= FxFigure.SWARM.atOnce and #queue == 0 then
		f()
		return
	end
	table.insert(queue, f)
	if not turn then
		turn = RunService.Heartbeat:Connect(nextOnes)
	end
end
function FxFigure.dress(p: BasePart, how: string?, c: any, low: boolean): () -> ()
	strip(p)
	local clock = os.clock()
	if clock - swarmAt > FxFigure.SWARM.over then
		swarm, swarmAt = 0, clock
	end
	swarm += 1
	low = low or swarm > FxFigure.SWARM.lighter
	local least = swarm > FxFigure.SWARM.least
	local clear, conns = p.Transparency, {}
	local thin, veiled = 1, 1
	if how ~= "cracks" and how ~= "pool" then
		pcall(function()
			(p :: any).LocalTransparencyModifier = 1
		end)
		p:SetAttribute("OfLight", true)
	end
	local beams: { any } = {}
	local was, wasWide = Vector3.zero, -1
	local function set()
		local s = p.Size
		-- (a hair's breadth isn't seen: it isn't laid out again for it)
		if wasWide == thin * veiled and (s - was).Magnitude < was.Magnitude * 0.03 then
			return
		end
		was, wasWide = s, thin * veiled
		local axis, across, L, W = V(0, 1, 0), V(1, 0, 0), s.Y, max(s.X, s.Z)
		if not how then
			if s.X > s.Y and s.X >= s.Z then
				axis, across, L, W = V(1, 0, 0), if s.Y > s.Z then V(0, 1, 0) else V(0, 0, 1), s.X, max(s.Y, s.Z)
			elseif s.Z > s.Y and s.Z > s.X then
				axis, across, L, W = V(0, 0, 1), if s.Y > s.X then V(0, 1, 0) else V(1, 0, 0), s.Z, max(s.X, s.Y)
			elseif s.Z > s.X then
				across = V(0, 0, 1)
			end
		end
		for _, b in beams do
			if b.r0 then
				-- (on the round: from b.r0 at b.a0 to b.r1 at b.a1, bent along it)
				local flat = how == "pool" or how == "glow"
				local R = if flat then min(s.X, s.Z) / 2 else min(s.Y, s.Z) / 2
				local function at(a: number, r: number): Vector3
					return (if flat then V(cos(a), 0, sin(a)) else V(0, cos(a), sin(a))) * R * r
				end
				local from, to = at(b.a0, b.r0), at(b.a1, b.r1)
				local round = b.r0 == b.r1
				local k = if round then R * b.r0 * (4 / 3) * math.tan((b.a1 - b.a0) / 4) else (to - from).Magnitude / 3
				local m0 = if round then at(b.a0 + pi / 2, 1).Unit else (to - from).Unit
				local m1 = if round then at(b.a1 + pi / 2, 1).Unit else (at(b.a1 + pi / 2, 1).Unit * 0.8 + (to - from).Unit).Unit
				local up = if flat then V(0, 1, 0) else V(1, 0, 0)
				local lift = if flat then V(0, s.Y * 0.36 * math.sqrt(max(0, 1 - b.r1 * b.r1 * 0.8)) + 0.05, 0) else Vector3.zero
				b.a.CFrame = CFrame.lookAt(from + lift, from + lift + m0, up) * CFrame.Angles(0, pi / 2, 0)
				b.b.CFrame = CFrame.lookAt(to + lift, to + lift + m1, up) * CFrame.Angles(0, pi / 2, 0)
				b.beam.CurveSize0, b.beam.CurveSize1 = k, k
				local wide = clamp(R * b.w, 0.14, 0.9) * thin * veiled
				b.beam.Width0, b.beam.Width1 = wide, wide * b.tip
				continue
			end
			local x, w = b.x * W, clamp(W * b.w, 0.12, 3.4)
			-- (from b.f to b.t of its length, bowed b.bow of its width out to the side it leans)
			local from, to = axis * L * b.f + b.side(across, axis) * x, axis * L * b.t + b.side(across, axis) * x * b.close
			local way = to - from
			local out = b.side(across, axis) * (b.bow * W)
			local m0, m1 = way / 3 + out * (4 / 3), way / 3 - out * (4 / 3)
			b.a.CFrame = CFrame.lookAt(from, from + m0 + V(0, 0, 1e-3), V(0.3, 0.2, 1)) * CFrame.Angles(0, pi / 2, 0)
			b.b.CFrame = CFrame.lookAt(to, to + m1 + V(0, 0, 1e-3), V(0.3, 0.2, 1)) * CFrame.Angles(0, pi / 2, 0)
			b.beam.CurveSize0, b.beam.CurveSize1 = m0.Magnitude, m1.Magnitude
			b.beam.Width0, b.beam.Width1 = w * thin * veiled, w * b.tip * thin * veiled
		end
	end
	local function add(c0: Color3, c1: Color3, bright: number, tr: number, o: any)
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = p, p
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera, beam.Segments, beam.LightInfluence = true, 8, 0
		beam.Color = ColorSequence.new(c0, c1)
		beam.LightEmission, beam.Brightness = Shipped.mix(c0, c1, bright)
		beam.ZOffset = o.z or 0
		local K = NumberSequenceKeypoint.new
		beam.Transparency = if o.even then NumberSequence.new({ K(0, 1), K(0.25, tr), K(0.75, tr), K(1, 1) }) else NumberSequence.new({ K(0, if o.root then 1 else tr), K(0.14, tr), K(0.6, tr), K(1, 1) })
		beam.Parent = p
		o.a, o.b, o.beam = a, b, beam
		o.x, o.w, o.f, o.t, o.bow, o.tip, o.close = o.x or 0, o.w or 1, o.f or -0.5, o.t or 0.5, o.bow or 0.08, o.tip or 0.05, o.close or 1
		o.side = o.side or function(x: Vector3)
			return x
		end
		table.insert(beams, o)
	end
	local hue, hot, deep = c[1], c[2], c[3]:Lerp(BLACK, 0.3)
	local WHITISH = WHITE:Lerp(hot, 0.4)
	local over = false
	local function light()
	if over or not p.Parent then
		return
	end
	if how == "cracks" then
		-- (a rock stays a rock: lit cracks run over it from pole to pole)
		for i = 1, if low then 2 else 4 do
			add(hot, hue, 4, 0, { w = 0.075, bow = 0.5 * (if i % 2 == 0 then 1 else -1), tip = 0.5, even = true, side = if i > 2 or (low and i == 2) then function(x: Vector3, y: Vector3): Vector3
				return x:Cross(y)
			end else nil })
		end
	elseif how == "disc" or how == "pool" or how == "glow" then
		-- (broken arcs round its edge, crooked lines in from them)
		local n = if low then 3 else 5
		for i = 1, n do
			local a = i / n * pi * 2 + (i % 2) * 0.3
			add(hue, hue, 2, 0.1, { r0 = 0.92, r1 = 0.92, a0 = a, a1 = a + pi * 2 / n * 0.7, w = 0.13, even = true, tip = 1 })
			add(hot, hue, 3, 0.05, { r0 = 0.86, r1 = 0.25, a0 = a + 0.2, a1 = a + 0.75, w = 0.07, tip = 0.1 })
		end
	elseif how == "orb" then
		-- (four broad bands from pole to pole, a white heart)
		local function other(x: Vector3, y: Vector3): Vector3
			return x:Cross(y)
		end
		for i, j in if least then { 1 } elseif low then { -1, 1 } else { -1, 1, -1, 1 } do
			local s = if i > 2 then other else nil
			if not low then
				add(deep, deep, 1, 0.35, { w = 0.7, bow = 0.34 * j, tip = 1, even = true, side = s })
			end
			add(hue, hue, 2, 0.08, { w = 0.52, bow = 0.3 * j, tip = 1, even = true, side = s })
		end
		add(hot, WHITISH, 5, 0, { w = 0.24, bow = 0.06, tip = 0.8, even = true, f = -0.3, t = 0.3, z = 0.2 })
	else
		local s = p.Size
		local d = { s.X, s.Y, s.Z }
		table.sort(d)
		-- (one as broad as it is long is a few side by side)
		local n = if how == "leaf" or least then 1 else clamp(floor(d[2] / 1.7 + 0.5), 1, if low then 2 else 3)
		for i = 1, n do
			local x = if n == 1 then 0 else (i - (n + 1) / 2) / n
			local bow = if n == 1 then 0.14 else x * 0.5
			if how == "leaf" then
				if not low then
					add(deep, deep, 1, 0.3, { w = 1.3, bow = 0.3, tip = 0.1, root = true })
				end
				add(hue, hue, 2, 0.06, { w = 0.95, bow = 0.28, tip = 0.05, root = true })
				if least then
					continue
				end
				add(hot, WHITISH, 3, 0.1, { x = 0.3, w = 0.11, bow = 0.3, tip = 0.2, root = true, z = 0.1, close = 0.1 })
			else
				for _, j in if least then { 1 } else { -1, 1 } do
					if not low then
						add(deep, deep, 1, 0.35, { x = x, w = 1.3 / n, bow = bow * 0.3, f = -0.12 * j, t = 0.54 * j, root = true })
					end
					add(hue, hue, 2, 0.06, { x = x, w = 0.95 / n, bow = bow * 0.3, f = if least then -0.5 else -0.1 * j, t = 0.5 * j, root = true })
				end
				add(hot, WHITISH, 5, 0, { x = x, w = 0.26 / n, bow = bow, tip = 0.9, even = true, f = -0.4, t = 0.4, z = 0.1 })
			end
		end
	end
	if clear < 0.95 and p.Transparency ~= clear then
		thin = clamp((1 - p.Transparency) / (1 - clear), 0, 1)
	end
	if thin <= 0.03 then
		for _, b in beams do
			b.beam.Enabled = false
		end
	end
	set()
	end
	inTurn(light)
	thinner[p] = function(k: number)
		veiled = 1 - clamp(k, 0, 1)
		pcall(set)
	end
	pcall(function()
		conns[1] = p:GetPropertyChangedSignal("Size"):Connect(function()
			pcall(set)
		end)
		-- (whoever made it fades it out: its light thins to nothing with it)
		conns[2] = p:GetPropertyChangedSignal("Transparency"):Connect(function()
			local now = if clear >= 0.95 then (if p.Transparency < 0.95 then 1 else 0) else clamp((1 - p.Transparency) / (1 - clear), 0, 1)
			if math.abs(now - thin) > 0.04 or (now <= 0) ~= (thin <= 0) then
				thin = now
				for _, b in beams do
					b.beam.Enabled = thin > 0.03
				end
				pcall(set)
			end
		end)
	end)
	worn[p] = function()
		over = true
		thinner[p] = nil
		pcall(function()
			for _, c2 in conns do
				c2:Disconnect()
			end
			for _, b in beams do
				b.a:Destroy()
				b.b:Destroy()
				b.beam:Destroy()
			end
			(p :: any).LocalTransparencyModifier = 0
			p:SetAttribute("OfLight", nil)
		end)
	end
	return function()
		strip(p)
	end
end

return FxFigure
