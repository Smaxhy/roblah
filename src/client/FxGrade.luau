--[[
	HOW FAR A HUNTER HAS COME, SEEN IN THEIR MOVES (BitLeveling, client). The class upgrades (the S+,
	SS+ and SSS+ trials: Hunter/Subclasses) change every move they use, so that anybody watching can
	say which upgrade just used it:

	  0  no upgrade yet    one colour: the move itself (client/FxHands)
	  1  S+                the subclass's own colour comes in beside the move's, as a second ring and
	                       in the sparks; ONE of the class's shapes stands where it landed
	  2  SS+               three shapes; the floor breaks a second time further out; light stands up
	  3  SSS+ (a Monarch)  the whole of the class's shape, tall; light falls all round it; the sky
	                       takes the subclass's colour; it burns on the floor twice as long

	THE SHAPES  fighter: great swords out of the sky, stuck in the ground. mage: wheels of light, one in
	another. assassin: a crescent moon behind the kill. tanker: tower shields shut in a row. ranger:
	arrows as long as spears. healer: a halo, then a halo and wings.
	While they wind up, one small star hangs over their head for each upgrade: count them.

		FxGrade.of(I) -> grade, colour?       (the caster's UpTier and Subclass; a move that belongs to
		                                       an upgrade or a Monarch is never drawn below it)
		FxGrade.dress(P, grade, colour)       before it is drawn: its second colour, its longer glow
		FxGrade.wind(P, t)                    with the wind-up
		FxGrade.land(P, at)                   over the blow, when it lands

	A quick skill gets a small shape and no sky; an ultimate the full one. On Low there are fewer
	shapes, and all of the colour and the sky.
]]
local FxGrade = {}
local X: any = require(script.Parent:WaitForChild("FxPieces"))

local Workspace = game:GetService("Workspace")
local V = Vector3.new
local A, F = CFrame.Angles, CFrame.new
local UP = V(0, 1, 0)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local STEEL = Color3.fromRGB(196, 206, 222)
local cos, sin, pi, max, min, clamp = math.cos, math.sin, math.pi, math.max, math.min, math.clamp
local M_ = Enum.Material

local colours: { [string]: { Color3 } }? = nil
local function colourOf(sub: string?): { Color3 }?
	if not colours then
		colours = {}
		pcall(function()
			local Sub: any = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Subclasses"))
			for _, s in Sub.list do
				local c = s.color
				;(colours :: any)[s.id] = { Color3.fromRGB(c.core[1], c.core[2], c.core[3]), Color3.fromRGB(c.dark[1], c.dark[2], c.dark[3]) }
			end
		end)
	end
	return (colours :: any)[sub or ""]
end
function FxGrade.of(I: any): (number, { Color3 }?)
	local m, def = I.model, I.def or {}
	local up, sub = 0, nil
	if m then
		pcall(function()
			up, sub = tonumber(m:GetAttribute("UpTier")) or 0, m:GetAttribute("Subclass")
		end)
	end
	local own = if def.monarch then 3 else tonumber(def.upTier) or 0
	return clamp(math.floor(max(up, own, tonumber(I.up) or 0)), 0, 3), colourOf(sub or def.subclass or def.sub)
end
function FxGrade.dress(P: any, grade: number, colour: { Color3 }?)
	P.grade = grade
	if grade <= 0 then
		return
	end
	-- (a second colour has to be another colour: one too near the move's own gives way to its accent)
	local c = colour and colour[1] or P.accent
	local h0, s0 = P.hue:ToHSV()
	local h1, s1 = c:ToHSV()
	local apart = math.abs(h0 - h1)
	apart = min(apart, 1 - apart)
	if apart < 0.05 and math.abs(s0 - s1) < 0.35 then
		c = P.accent
	end
	P.second, P.accent = c, c
	P.sky = c:Lerp(P.hue, 0.25)
end

-- how tall a shape stands, and when it comes: it rises (or falls) in a blink, stands, sinks away
local function size(P: any): number
	return clamp(2.6 + P.R * 0.5, 3.4, 9.5) * ({ 1.3, 1.15, 1.45 })[P.grade] * (if P.weight >= 5 then 1.15 elseif P.weight == 4 then 0.9 else 0.72) * (if P.me then 1 else 0.8)
end
local function stay(P: any): number
	return (if P.weight >= 5 then 1.3 else 0.75) + P.grade * 0.22
end
local function solid(P: any, props: any, t0: number, life: number, pose: (number, number) -> CFrame, cool: { Color3 }?)
	local clear = props.Transparency or 0
	X.later(t0, function()
		props.CFrame = pose(0, 0)
		local was: CFrame? = nil
		X.part(P, nil, props, life, function(p, k)
			local t = k * life
			local gone = clamp((k - 0.78) / 0.22, 0, 1)
			-- (written only while something about it changes: most of its life it just stands)
			local cf = pose(t, gone)
			if cf ~= was then
				p.CFrame, was = cf, cf
			end
			if cool and t < life * 0.5 then
				p.Color = cool[1]:Lerp(cool[2], clamp(t / (life * 0.45), 0, 1))
			end
			if gone > 0 then
				p.Transparency = clear + (1 - clear) * gone * gone
			end
		end)
	end)
end

-- (a wheel, a moon, wings and stars are flat: they turn their face to whoever is looking)
local function facing(P: any): (Vector3, Vector3)
	local ok, cf = pcall(function()
		return (Workspace.CurrentCamera :: any).CFrame
	end)
	if not ok or not cf then
		return P.right, P.dir
	end
	local right = X.flat(cf.RightVector)
	return right, UP:Cross(right)
end
local CROWN: { [string]: (any, Vector3) -> () } = {}
FxGrade.CROWN = CROWN
-- where the n shapes of a class stand, and which way each looks (P.variant: a move's own order of them)
--   1 fanned out behind the blow   2 in a ring round it   3 in two files, a road from the caster to it
--   4 a gate: half on each side, looking at each other
local function stand(P: any, i: number, n: number, wide: number): (Vector3, Vector3, number)
	local v = if n < 3 then 1 else (P.variant or 1)
	local R = P.R * 0.78
	if n == 1 then
		-- (one alone stands close behind it, where it is seen)
		return P.dir * R * 0.5 + P.right * R * (if P.turn == 0 then 0.42 else -0.42), P.dir, 0
	end
	if v == 2 then
		local d = X.round(i / n * 2 * pi + 0.4)
		return d * R * 1.05, d, 0.25
	elseif v == 3 then
		local file, k = i % 2 * 2 - 1, math.floor((i - 1) / 2)
		local row = max(1, math.ceil(n / 2) - 1)
		return P.right * file * R * 0.72 + P.dir * R * (k / row * 1.9 - 1.05), P.right * file, 0.15 + k * 0.12
	elseif v == 4 then
		local file, k = i % 2 * 2 - 1, math.floor((i - 1) / 2)
		local per = math.ceil(n / 2)
		local a = (k - (per - 1) / 2) * 0.5
		return P.right * file * cos(a) * R * 1.15 + P.dir * sin(a) * R * 1.15, P.right * file, 0.2 + math.abs(a)
	end
	local a = if n == 1 then 0 else (i - (n + 1) / 2) / (n - 1) * wide
	local d = P.dir * cos(a) + P.right * sin(a)
	return d * R, d, math.abs(a)
end
-- how many: a quick skill is dressed one upgrade down, so the big ones stay the big ones
local function many(P: any, a: number, b: number, c: number): number
	local g = P.grade - (if P.weight <= 3 then 1 else 0)
	if g <= 0 then
		return 0
	elseif P.low then
		return 1 -- (a phone, low graphics: the one shape, and the colours)
	elseif not P.me then
		g = max(1, g - 1) -- (somebody else's: a step less of it)
	end
	return if g <= 0 then 0 else X.count(P, ({ a, b, c })[g], g)
end
function CROWN.fighter(P, g)
	local h, life = size(P), stay(P)
	local n = many(P, 1, 3, 7)
	for i = 1, n do
		local off, d, a = stand(P, i, n, if n > 3 then 4.2 else 1.9)
		local tall = h * (1 - a * 0.12)
		local foot = g + off
		local face = CFrame.lookAt(foot, foot + X.flat(d)) * A(-0.12 - (i % 3) * 0.05, 0, (i % 2 - 0.5) * 0.12)
		local t0 = 0.05 + a * 0.05
		local function at(y: number): (number, number) -> CFrame
			return function(t, gone)
				local k = clamp(t / 0.1, 0, 1)
				return face * F(0, y + (1 - k * k) * 16 - gone * tall * 0.25, 0)
			end
		end
		local steel = { P.hot, STEEL:Lerp(P.second, 0.35) }
		solid(P, { Name = "Blade", Gem = "double", Size = V(tall * 0.17, tall * 0.95, tall * 0.05), Material = M_.SmoothPlastic, Color = P.hot }, t0, life, at(tall * 0.34), steel)
		if not P.low then
			solid(P, { Name = "Edge", Size = V(tall * 0.022, tall * 0.62, tall * 0.066), Color = P.second }, t0, life, at(tall * 0.32))
		end
		solid(P, { Name = "Guard", Gem = "double", Size = V(tall * 0.3, tall * 0.07, tall * 0.07), Color = P.second }, t0, life, at(tall * 0.68))
		X.later(t0 + 0.09, function()
			X.litter(P, foot, 1.4 + tall * 0.16, { life = life, n = 0.5 })
		end)
	end
end
function CROWN.mage(P, g)
	local h, life = size(P), stay(P)
	local right, away = facing(P)
	local steps = many(P, 1, 2, 3)
	if steps <= 0 then
		return
	end
	-- (standing behind the blow; lying over it; at a slant; or a small one each side)
	local v = P.variant or 1
	if v == 2 then
		away = UP
	elseif v == 3 then
		away = (away * 0.75 + UP * 0.6 * (if P.turn == 0 then 1 else -1)).Unit
	end
	local tip = if v == 2 then right:Cross(UP) elseif v == 3 then right:Cross(away) else UP
	if tip.Y < 0 then
		tip = -tip
	end
	local mids = if v == 4 then { g + UP * h * 0.5 + right * P.R * 0.85, g + UP * h * 0.5 - right * P.R * 0.85 } else { g + UP * h * (if v == 2 then 0.95 else 0.62) + X.flat(-P.dir) * -P.R * 0.2 }
	if v == 4 then
		h *= 0.72
	end
	for _, mid in mids do
	for i = 1, steps do
		local r = h * (0.3 + i * 0.13)
		X.frame(P, mid, r, { normal = away, n = if P.low then 4 else 3 + i, life = life, t0 = 0.03 + i * 0.05, w = 0.1 + r * 0.02, spin = if i % 2 == 0 then -1.6 else 1.6, color = if i % 2 == 1 then P.second else P.hot })
		if i >= 2 and not P.low then
			X.frame(P, mid, r, { normal = away, n = 3 + i, turn = pi / (3 + i), life = life, t0 = 0.08 + i * 0.05, w = 0.08 + r * 0.014, spin = 1.6, color = P.second })
		end
	end
	local n = X.count(P, ({ 3, 6, 12 })[steps] / #mids, steps + 1)
	for i = 1, n do
		local a = i / n * 2 * pi
		local r = h * (0.36 + steps * 0.13)
		solid(P, { Name = "Star", Gem = "double", Size = V(h * 0.06, h * 0.2, h * 0.06), Color = P.second }, 0.06 + i * 0.012, life, function(t, gone)
			local b = a + t * 0.8
			local out = r * (1 - (1 - clamp(t / 0.16, 0, 1)) ^ 3) * (1 + gone * 0.4)
			local d = right * cos(b) + tip * sin(b)
			local c = mid + d * out
			return CFrame.lookAt(c, c + away, d)
		end, { WHITE, P.second })
	end
	end
end
function CROWN.assassin(P, g)
	local h, life = size(P), stay(P)
	-- (the moon stands behind the kill, on its back)
	local steps = many(P, 1, 2, 3)
	if steps <= 0 then
		return
	end
	local r = h * 0.62
	local v = P.variant or 1
	local right, away = facing(P)
	local mid = g + UP * (r * 0.95) + away * P.R * 0.35
	-- (on its back; standing on its point like a scythe; upside down, shutting over the kill; or two, crossed)
	local tilt = ({ 0.5, 1.5, pi - 0.35, 0.95 })[v] * (if P.turn == 0 then 1 else -1)
	for twin = 1, if v == 4 and steps >= 2 then 2 else 1 do
	if twin == 2 then
		tilt = -tilt
	end
	local u, v = right * cos(tilt) + UP * sin(tilt), UP * cos(tilt) - right * sin(tilt)
	local function on(a: number, k: number): Vector3
		return mid + (u * cos(a) + v * sin(a)) * r * k
	end
	for _, layer in { { 1, r * 0.34, P.second, P.second, 7 }, { 0.97, r * 0.13, WHITE, P.second:Lerp(WHITE, 0.5), 9 } } do
		for _, half in { { pi * 0.72, pi * 1.5, 1 }, { pi * 1.5, pi * 2.28, 2 } } do
			local a, b = on(half[1], layer[1]), on(half[2], layer[1])
			local bow = on((half[1] + half[2]) / 2, layer[1]) - (a + b) / 2
			X.line(P, a, b, if half[3] == 1 then 0.02 else layer[2], if half[3] == 1 then layer[2] else 0.02, life * 1.25, { t0 = 0.05 + half[3] * 0.03, bend = bow, linger = true, color = layer[3], color1 = layer[4], bright = layer[5] })
		end
	end
	if twin == 2 then
		break
	end
	local n = if steps == 1 then 0 else X.count(P, if steps == 2 then 4 else 11, 2)
	for i = 1, n do
		-- (knives hung round the rim of it, and let go)
		local a = pi * (0.8 + 1.4 * (i - 0.5) / n)
		local from, to = on(a, 1.35), g + X.round(i * 2.4) * P.R * (0.3 + (i % 3) * 0.25)
		solid(P, { Name = "Knife", Gem = "double", Size = V(h * 0.045, h * 0.24, h * 0.025), Color = P.hot }, 0.08 + i * 0.015, life * 0.8, function(t)
			local k = clamp((t - 0.16 - i * 0.02) / 0.09, 0, 1)
			local p = from:Lerp(to, k * k)
			return CFrame.lookAt(p, p + (to - from).Unit) * A(-pi / 2, 0, 0)
		end, { P.hot, P.second })
	end
	end
end
function CROWN.tanker(P, g)
	local h, life = size(P) * 0.62, stay(P)
	local n = many(P, 1, 3, 7)
	for i = 1, n do
		local off, d, a = stand(P, i, n, if n > 3 then 3.4 else 1.5)
		local mid = math.abs(i - (n + 1) / 2) < 0.6
		local tall = h * (if mid then 1.15 else 0.92)
		local foot = g + off
		local face = CFrame.lookAt(foot, foot + X.flat(d))
		local t0 = 0.03 + a * 0.06
		local function at(x: number, y: number, z: number, roll: number?): (number, number) -> CFrame
			return function(t, gone)
				local k = 1 - (1 - clamp(t / 0.11, 0, 1)) ^ 3
				return face * F(x, y - (1 - k) * tall * 1.1 - gone * tall * 0.3, z) * A(0, 0, roll or 0)
			end
		end
		solid(P, { Name = "Tower", Transparency = 0.4, Size = V(tall * 0.52, tall * 0.86, 0.32), Material = M_.SmoothPlastic, Color = P.hot }, t0, life, at(0, tall * 0.48, 0), { P.hot, STEEL:Lerp(P.hue, 0.45):Lerp(BLACK, 0.25) })
		if not P.low then
			for _, k in { -1, 1 } do
				solid(P, { Name = "Rim", Size = V(0.13, tall * 0.9, 0.44), Color = P.second }, t0, life, at(k * tall * 0.27, tall * 0.48, 0))
			end
			solid(P, { Name = "Brow", Size = V(tall * 0.57, 0.13, 0.44), Color = P.second }, t0, life, at(0, tall * 0.92, 0))
		end
		solid(P, { Name = "Boss", Gem = "double", Size = V(tall * 0.2, tall * 0.42, 0.7), Color = P.second }, t0 + 0.05, life - 0.05, at(0, tall * 0.52, 0))
		X.later(t0 + 0.06, function()
			X.litter(P, foot, 1.4 + tall * 0.18, { life = life, n = 0.45 })
		end)
	end
end
function CROWN.ranger(P, g)
	local h, life = size(P), stay(P)
	local n = many(P, 1, 3, 9)
	local v = P.variant or 1
	for i = 1, n do
		local off, d = stand(P, i, n, if n > 3 then 5 else 1.8)
		local tall = h * (0.9 + (i % 3) * 0.12)
		local foot = g + off * (0.6 + (i % 2) * 0.4)
		-- (come in from behind whoever loosed them, leaning back the way they flew)
		-- (or straight down, or leaning out from the middle, or crossed)
		local way = (if v == 2 then d * -0.5 - UP elseif v == 3 then d * -0.06 - UP elseif v == 4 then d * -0.85 - UP else P.dir * 0.42 + d * 0.16 - UP).Unit
		local t0 = 0.02 + (i - 1) * 0.028
		local function at(y: number, roll: number?): (number, number) -> CFrame
			return function(t, gone)
				local k = clamp(t / 0.08, 0, 1)
				local c = foot - way * (y - gone * tall * 0.2 + (1 - k) * 20)
				return CFrame.lookAt(c, c - way, P.right) * A(-pi / 2, 0, 0) * A(0, roll or 0, 0)
			end
		end
		solid(P, { Name = "Shaft", Size = V(tall * 0.028, tall * 0.84, tall * 0.028), Color = P.hot }, t0, life, at(tall * 0.42), { WHITE, P.hot })
		solid(P, { Name = "Head", Gem = "double", Size = V(tall * 0.1, tall * 0.28, tall * 0.1), Color = P.second }, t0, life, at(tall * 0.05))
		for k = 0, (if P.low then 0 else 1) do
			solid(P, { Name = "Fletch", Gem = "petal", Size = V(tall * 0.13, tall * 0.26, tall * 0.03), Color = P.second }, t0, life, at(tall * 0.8, k * pi / 2))
		end
		X.later(t0 + 0.07, function()
			X.sparks(P, foot + UP * 0.4, tall * 0.4, { n = 6 * P.q, dir = UP, spread = 35 })
		end)
	end
end
function CROWN.healer(P, g)
	-- (they are the healer's own: they open at their back)
	local h, life = size(P), stay(P) + 0.3
	g = X.onFloor(P, P.at, 0)
	local top = g + UP * h * 0.95
	for i = 1, min(2, P.grade) do
		X.frame(P, top + UP * (i - 1) * 0.5, h * (0.3 - i * 0.05), { n = if P.low then 6 else 12, normal = UP, life = life, t0 = 0.04 + i * 0.05, w = 0.13, color = if i == 1 then P.second else P.hot })
	end
	if P.grade - (if P.weight <= 3 then 1 else 0) < 2 then
		return
	end
	-- (a wing each side: long feathers above, short ones below, opening from the middle)
	local per = X.count(P, if P.grade >= 3 then 9 else 5, 3)
	-- (seen from the side they turn a little, so that they never close to a line)
	local seen = facing(P)
	local span = X.flat(P.right + seen * (if seen:Dot(P.right) < 0 then -0.9 else 0.9))
	local back = P.dir * -0.9
	for _, k in { -1, 1 } do
		for i = 1, per do
			local f = (i - 1) / max(1, per - 1)
			-- (raised; spread level; folded forward and down over whoever is mended; or high and narrow)
			local a = ({ 1.32, 0.8, 0.35, 1.45 })[P.variant or 1] - f * ({ 1.75, 1.2, 1.5, 0.75 })[P.variant or 1]
			local L = h * (if P.grade >= 3 then 0.72 else 0.52) * (1 - f * 0.55)
			local root = g + UP * h * (0.52 - f * 0.12) + span * k * h * (0.06 + f * 0.05) + back
			solid(P, { Name = "Feather", Gem = "petal", Size = V(L * 0.19, L, L * 0.09), Color = WHITE }, 0.04 + f * 0.1, life - f * 0.1, function(t, gone)
				local open = 1 - (1 - clamp(t / 0.28, 0, 1)) ^ 3
				local b = 1.5 - (1.5 - a) * open - gone * 0.2 + sin(t * 3 + f * 2) * 0.03
				local d = span * k * cos(b) + UP * sin(b)
				local c = root + d * L * 0.5 * (0.4 + 0.6 * open)
				return CFrame.lookAt(c, c + UP:Cross(span), d)
			end, { WHITE, P.hot:Lerp(P.second, 0.3 + f * 0.5):Lerp(BLACK, 0.12 + (i % 2) * 0.12) })
		end
	end
end

function FxGrade.wind(P: any, t: number)
	local n = P.grade or 0
	if n <= 0 or t < 0.12 then
		return
	end
	local top = P.at + UP * 4.1
	local right = facing(P)
	for i = 1, n do
		-- (a star for each upgrade, lit one after another)
		local t0 = t * 0.15 * i
		solid(P, { Name = "Star", Gem = "double", Size = V(0.34, 1.15, 0.34) * (if i * 2 == n + 1 then 1.35 else 1), Color = WHITE }, t0, t + 0.12 - t0, function(u)
			local k = 1 - (1 - clamp(u / 0.1, 0, 1)) ^ 3
			return F(top + right * (i - (n + 1) / 2) * 1.05 + UP * (0.5 * k + (if i * 2 == n + 1 then 0.22 else 0)))
		end, { WHITE, P.second })
	end
	-- (the circle on the floor: it grows as they gather, one more band for each upgrade)
	local pl = X.sprites("ringthin", "plane")
	if pl then
		for i = 1, if P.low or not P.me then 1 else n do
			local r = (1.6 + P.weight * 0.45) * (0.75 + n * 0.3) * (0.8 + i * 0.36)
			local t0 = t * 0.16 * (i - 1)
			pl.plane("ringthin", { own = P.me, at = X.onFloor(P, P.at, 0.09 + i * 0.012), normal = UP, follow = P.shift, delay = t0, life = t - t0 + 0.1, size = { { 0, r * 0.6 }, { 0.75, r * 2 }, { 1, r * 2.2 } }, alpha = { { 0, 0 }, { 0.25, 0.9 }, { 0.85, 1 }, { 1, 0 } }, color = P.second, color1 = P.second:Lerp(P.hue, 0.3), bright = 2.4, rot = i * 40, spin = if i % 2 == 0 then -70 else 70 })
		end
	else
		X.ring(P, P.at, 2.6 + P.weight * 0.35, { inward = true, life = t, t0 = 0.02, color = P.second })
	end
	if n >= 3 then
		for i = 1, X.count(P, 6, 3) do
			local at = X.onFloor(P, P.at, 0.1) + X.round(i * 2.4) * (2 + (i % 3) * 0.6)
			X.line(P, at, at + UP * (4 + (i % 3) * 1.6), 0.26, 0.02, t * 0.7, { t0 = t * 0.08 * i, grow = true, linger = true, color = P.second, color1 = P.hue, bright = 4 })
		end
	end
end
function FxGrade.land(P: any, at: Vector3)
	local n = P.grade or 0
	if n <= 0 then
		return
	end
	local g = X.onFloor(P, at, 0)
	X.ring(P, at, P.R * (1.15 + n * 0.12), { t0 = 0.05, color = P.second })
	if not P.low and P.weight >= 5 then
		X.ring(P, at, P.R * (1.35 + n * 0.12), { t0 = 0.13, color = P.second })
	end
	local crown = CROWN[P.class or ""]
	if crown then
		crown(P, g)
	end
	if n >= 2 and P.weight >= 4 and P.me and not P.low then
		X.later(0.16, function()
			if not P.soft then
				X.ground(P, at, P.R * 1.15, { from = 0.78, n = 0.5 + n * 0.15, life = 0.8 + n * 0.3 })
			end
			X.ring(P, at, P.R * 1.2, { up = true, color = P.second })
		end)
	end
	if n >= 3 then
		-- (light falls all round it; the sky takes the colour. A lesser move has one of four of its own
		-- instead, or a Monarch's whole bar would end in the same columns)
		local how = if P.weight >= 5 then 1 else P.variant or 1
		if how == 2 then
			X.sparks(P, X.onFloor(P, at, 0.5), P.R * 1.2)
			X.ring(P, at, P.R * 1.3, { up = true, color = P.second })
		elseif how == 3 then
			for i = 1, if P.low then 3 else 6 do
				local d = X.round(i / 6 * 2 * pi)
				X.cut(P, g + d * P.R * 1.15 + UP * (0.8 + (i % 2) * 1.1), V(-d.Z, 0.25, d.X).Unit, P.R * 0.34, 0.22, 0.34)
			end
		elseif how == 4 then
			X.shafts(P, at + UP * 1.5, P.R * 0.7, { alpha = 0.4, life = 0.8, color = P.second })
			X.cool(P, g, P.R * 0.9, 1.2, { flat = true, color = P.second })
		end
		local far = if how ~= 1 then 0 else if P.low then 3 else X.count(P, (if P.weight >= 5 then 9 elseif P.weight == 4 then 6 else 3) * (if P.me then 1 else 0.5), 3)
		for i = 1, far do
			local p = g + X.round(i / far * 2 * pi + 0.3) * P.R * (1.05 + (i % 2) * 0.25)
			X.line(P, p + UP * (14 + P.R), p, 0.05, 0.36 + P.weight * 0.06, 0.55, { t0 = 0.1 + i * 0.022, grow = true, fold = true, color = P.second, color1 = P.hot, bright = 5 })
		end
		if P.weight >= 4 then
			local was = P.hue
			P.hue = P.sky
			X.dim(P, if P.weight >= 5 then 1 else 0.5, if P.weight >= 5 then 1 else 0.4)
			P.hue = was
		end
		if P.weight >= 5 then
			X.shafts(P, at + UP * 3, P.R * 1.1, { alpha = 0.5, life = 1.4, color = P.second })
		end
	end
end
return FxGrade
