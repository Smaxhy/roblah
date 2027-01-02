--[[
	THE ULTIMATES (BitLeveling, client, ORIGINAL). An ultimate (a move with slot "G") is drawn by its
	class's hand like every other move (client/FxHands, client/PlayFx, client/ReignFx). This adds three
	beats round that, as big as the move really is:

	  1. THE CALL       while it is cast: lit from below, a sigil of its element opens on the floor,
	                    loose stones (or petals, drops, notes) lift, and for the caster alone it goes dim
	  2. THE LANDING    one shape only that element and that kind of move makes, then a front that runs
	                    out to the true edge and stands there a moment: that is how far it reached
	  3. WHAT IT LEAVES 1.5 to 3 seconds of burnt, frozen, broken or lit ground, then a clean fade

		UltFx.call(I, t)                 it is being cast (client/SkillFx.cast)
		UltFx.play(I, spots, wait)       it goes off, and lands `wait` seconds from now (SkillFx.play)
		UltFx.hit(I, at, r, k)           a move with a play of its own lands (client/PlayFx: land)
		UltFx.beat(d, I)                 a beat of one: some never land, they stand (PlayFx.on)
		(d.city: over the walked city it goes this far instead; the streets, the sky and shapes as
		tall as its towers are drawn round what the move always draws)
		UltFx.reach(I) -> kind, a, b     "disc", R | "lane", length, width | "fan", length, half its angle
		UltFx.count() -> number          pieces out now (tests)

	I is SkillFx's own note of a move; anything not an ultimate is let through untouched. Nothing here
	is needed for a move to work: SkillFx and PlayFx call it through CombatFx.safe.

	WHAT IT IS MADE OF. Lines and columns of light are Beams (this file's own pool), solid shapes are
	client/FxPieces' own (stones, spires, thorns, blades), dust and flames are CombatFx's presets.
	A column always has Roblox's soft round texture on it and a bare line is never a stud wide, so no
	piece can look like a block. Most of it covers what is behind it instead of only adding light, so
	it keeps its colour on a pale floor.

	THE LIMITS. MOST pieces for everybody together, ONE for a single move; Low draws a third of the
	pieces and the same outline (the edge and the sigil come first). After the first 0.4 seconds
	nothing stands between the camera and you: a piece in the way goes faint. Other people's
	ultimates: no dimming, and no shaking from further than 60 studs.
]]
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local UltFx = {}
UltFx.MOST = { high = 260, base = 140, low = 60 }
UltFx.ONE = { high = 96, base = 62, low = 32 }
UltFx.SHAKE = 60 -- (studs: other people's)

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local ZERO, UP = Vector3.zero, V(0, 1, 0)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local pi, sin, cos, abs, max, min, clamp, floor, sqrt, rad = math.pi, math.sin, math.cos, math.abs, math.max, math.min, math.clamp, math.floor, math.sqrt, math.rad
local BALL, CYL, WEDGE, CORNER = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Wedge, Enum.PartType.CornerWedge
local M_ = Enum.Material

-- (the big ordinary moves, slots R and T, of these classes: drawn the same way at half the size by
-- client/BigFx. One move's pieces, and whose are ready)
UltFx.BIG = { high = 48, base = 30, low = 16 }
UltFx.READY = { fighter = true, mage = true, assassin = true, tanker = true, healer = true, ranger = true, any = true }

local X: any, H: any, Fx: any, SOFT: string = nil, nil, nil, ""
local Big: any = nil
local function load()
	if not X then
		X = require((script.Parent :: any).FxPieces)
		H = require((script.Parent :: any).FxHands)
		Fx = require((script.Parent :: any).CombatFx)
		local Shipped: any = require((script.Parent :: any).FxShipped)
		SOFT = Shipped.shown(Shipped.TEX.glow)
		X._load()
		local kit = (UltFx :: any)._kit()
		kit.X, kit.H, kit.Fx = X, H, Fx
		Big = (require((script.Parent :: any).BigFx) :: any)(kit)
		UltFx.Big = Big
	end
end
local function out3(k: number): number
	return 1 - (1 - clamp(k, 0, 1)) ^ 3
end
local function round(a: number): Vector3
	return V(cos(a), 0, sin(a))
end
local function flat(d: Vector3): Vector3
	local f = V(d.X, 0, d.Z)
	return if f.Magnitude > 0.01 then f.Unit else V(0, 0, -1)
end
-- a value along { { k, v }, ... }
local function key(list: any, k: number): number
	if type(list) == "number" then
		return list
	end
	local a = list[1]
	for i = 2, #list do
		local b = list[i]
		if k <= b[1] then
			return a[2] + (b[2] - a[2]) * clamp((k - a[1]) / max(1e-4, b[1] - a[1]), 0, 1)
		end
		a = b
	end
	return a[2]
end
-- (its own dice, the same every time for one move: what it draws belongs to it)
local function dice(n: number): () -> number
	local s = n * 7919 + 13
	return function()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
end

-- ══ the pool of lines ══
local free: { [string]: { any } } = {}
local home: BasePart? = nil
local linesOut = 0
local solids: { number } = {} -- (when each solid of ours is over)
local function take(texture: string): any?
	if not (home and home.Parent) then
		local p = Instance.new("Part")
		p.Name = "UltLines"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = V(0.1, 0.1, 0.1)
		p.CFrame = F(0, 0, 0)
		p.Parent = Fx.poolFolder()
		home = p
		table.clear(free)
	end
	local list = free[texture]
	if not list then
		list = {}
		free[texture] = list
	end
	local l = table.remove(list)
	if not l then
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = home, home
		beam.Name = "Ult"
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.LightInfluence = 0
		beam.Texture = texture
		if texture ~= "" then
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.TextureSpeed = 0
		end
		beam.Enabled = false
		beam.Parent = home
		l = { a = a, b = b, beam = beam, tex = texture, host = home }
	end
	linesOut += 1
	return l
end
local function give(l: any)
	linesOut -= 1
	pcall(function()
		l.beam.Enabled = false
	end)
	if l.host == home then
		table.insert(free[l.tex], l)
	end
end
local function solidsOut(): number
	local now = os.clock()
	for i = #solids, 1, -1 do
		if solids[i] <= now then
			solids[i] = solids[#solids]
			solids[#solids] = nil
		end
	end
	return #solids
end
function UltFx.count(): number
	return linesOut + solidsOut()
end

-- ══ a scene: one beat of one move, and everything in it ══
local function eyes(S: any)
	-- (where you look from and who you must always see)
	S.eye, S.head = nil, nil
	pcall(function()
		S.eye = (Workspace.CurrentCamera :: any).CFrame.Position
		local me = Players.LocalPlayer
		local root = me and me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		S.head = if root then root.Position + UP * 1.2 elseif S.P.me then S.P.at + UP * 1.2 else nil
	end)
end
-- (how close two sticks come: a to b, and c to d)
local function apart(a: Vector3, b: Vector3, c: Vector3, d: Vector3): (number, number, number)
	local u, v, w = b - a, d - c, a - c
	local uu, uv, vv, uw, vw = u:Dot(u), u:Dot(v), v:Dot(v), u:Dot(w), v:Dot(w)
	local D = uu * vv - uv * uv
	local q = if D > 1e-4 then clamp((uv * vw - vv * uw) / D, 0, 1) else 0
	local k = if vv > 1e-4 then clamp((uv * q + vw) / vv, 0, 1) else 0
	q = if uu > 1e-4 then clamp((uv * k - uw) / uu, 0, 1) else 0
	return ((a + u * q) - (c + v * k)).Magnitude, k, q
end
-- how much of a piece from p to q, r studs thick, has to go so you see yourself: 0 none, 1 all of it.
-- (Right by the camera it goes sooner: a wide light there is a coloured screen)
-- (r1: its other end's, when that is not the same: a beam is as thick as it is where it passes you)
local function inWay(S: any, p: Vector3, q: Vector3, r0: number, r1: number?): number
	local e, h = S.eye, S.head
	if not e then
		return 0
	end
	local gone = 0
	if h then
		local off, k, s = apart(p, q, e, h)
		if k > 0.02 then
			gone = clamp((3.4 - (off - r0 - ((r1 or r0) - r0) * s)) / 1.6, 0, 1)
		end
	end
	local far, _, s = apart(p, q, e, e + UP * 0.01)
	local close = far - r0 - ((r1 or r0) - r0) * s
	return max(gone, clamp((9 - close) / 7, 0, 1))
end
local function along(p: Vector3, d: Vector3): CFrame
	d = if d.Magnitude > 1e-4 then d.Unit else V(1, 0, 0)
	local y = if abs(d.Y) > 0.95 then V(1, 0, 0) else UP
	local z = d:Cross(y).Unit
	return CFrame.fromMatrix(p, d, z:Cross(d))
end
local function draw(S: any, o: any)
	local t = S.t - o.t0
	if t < 0 then
		return
	end
	local k = min(1, t / o.life)
	local p0, p1, w0, w1, d0, d1, bend = o.f(k, t)
	local l = o.l
	local a = key(o.a, k)
	if not p0 or a <= 0.004 then
		if o.seen ~= 0 then
			o.seen = 0
			l.beam.Transparency = NumberSequence.new(1)
		end
		return
	end
	p0 += S.off
	p1 += S.off
	d0 = d0 or p1 - p0
	d1 = d1 or d0
	bend = bend or 0
	l.a.CFrame, l.b.CFrame = along(p0, d0), along(p1, d1)
	l.beam.CurveSize0, l.beam.CurveSize1 = bend, bend
	if l.tex == "" and bend < max(w0, w1) * 0.6 then
		-- (bare and nearly straight: a wide one would be a plank, a short one a block)
		local most = min(0.95, (p1 - p0).Magnitude / 6.4)
		w0, w1 = min(w0, most), min(w1, most)
	elseif l.tex == "" and min(w0, w1) > 0.95 then
		-- (and a bent one is thin at one end)
		if w0 < w1 then
			w0 = 0.95
		else
			w1 = 0.95
		end
	end
	l.beam.Width0, l.beam.Width1 = max(0.02, w0), max(0.02, w1)
	if S.veil > 0 then
		local r0, r1 = w0 / 2, w1 / 2
		if bend > 0.1 then
			local c = (p0 + p1) / 2 + (d0.Unit - d1.Unit) * bend * 0.375
			a *= 1 - 0.94 * S.veil * max(inWay(S, p0, c, r0, (r0 + r1) / 2), inWay(S, c, p1, (r0 + r1) / 2, r1))
		else
			a *= 1 - 0.94 * S.veil * inWay(S, p0, p1, r0, r1)
		end
	end
	if abs(a - o.seen) > 0.015 then
		o.seen = a
		l.beam.Transparency = NumberSequence.new(clamp(1 - a, 0, 1))
	end
	if o.heat then
		local c = o.heat(k)
		l.beam.Color = ColorSequence.new(c)
	end
end
-- (how many pieces one beat has out, and with it the whole move)
local function bump(S: any, d: number)
	S.n += d
	if S.group then
		S.group.n += d
	end
end
local function step(S: any, dt: number)
	S.t += dt
	S.off = if S.go then S.go() else ZERO
	S.veil = if S.group then clamp(S.t / 0.08, 0, 1) else clamp((S.t - 0.18) / 0.2, 0, 1)
	eyes(S)
	local list = S.list
	for i = #list, 1, -1 do
		local o = list[i]
		if S.t - o.t0 >= o.life then
			give(o.l)
			bump(S, -1)
			list[i] = list[#list]
			list[#list] = nil
		else
			draw(S, o)
		end
	end
end
local rank = 0
local lean = 1 -- (what the rest of a move may use while it is also drawn over the whole city: UltFx.beat)
-- P: FxHands.look's; life: when all of it is over; share: how much of one move's pieces it may use
local function scene(P: any, life: number, share: number?): any
	rank += 1
	local tier = if P.low then "low" elseif P.quality == "high" then "high" else "base"
	local one = if P.group then UltFx.BIG else UltFx.ONE
	local S: any = {
		group = P.group, cap = floor(one[tier] * (if P.me then 1 else 0.6)),
		P = P, t = 0, life = life, list = {}, n = 0, off = ZERO, veil = 0, tier = tier, r = dice((P.num or 1) + rank % 3), num = P.num or 1,
		most = floor(one[tier] * (share or 1) * lean * (if P.me then 1 else 0.6)), all = UltFx.MOST[tier] * (if P.me then 1 else 0.6),
		-- (how many of what a full one has: a third on Low)
		q = (if tier == "high" then 1 elseif tier == "base" then 0.64 else 0.34) * (if P.me then 1 else 0.7),
	}
	eyes(S)
	Fx.animate(life, function(_, dt)
		step(S, dt)
	end, function()
		for _, o in S.list do
			give(o.l)
		end
		bump(S, -S.n)
		S.list, S.over = {}, true
	end)
	return S
end
local function num(S: any, n: number, least: number?): number
	return max(least or 1, floor(n * S.q + 0.5))
end
-- a line: o.f(k, t) -> from, to, width there, width here, way out, way in, how far it bows
-- o: t0, life, a (its strength, a number or keys), c0, c1, le (0 covers, 1 only adds), b, soft (a column), segs, heat
local function room(S: any): boolean
	return not S.over and S.n < S.most and UltFx.count() < S.all and (S.group == nil or S.group.n < S.cap)
end
local function line(S: any, o: any): boolean
	if not room(S) then
		return false
	end
	local ok, l = pcall(take, if o.soft then SOFT else "")
	if not ok or not l then
		return false
	end
	o.l, o.seen = l, 0
	o.t0 = S.t + (o.t0 or 0)
	o.life = max(0.05, min(o.life or 0.5, S.life - o.t0))
	o.a = o.a or { { 0, 1 }, { 0.6, 1 }, { 1, 0 } }
	local c0 = o.c0 or S.P.hue
	local bm = l.beam
	bm.Color = ColorSequence.new(c0, o.c1 or c0)
	bm.LightEmission = o.le or 0.35
	bm.Brightness = o.b or 1.6
	bm.Segments = o.segs or (if o.soft then 6 else 8)
	bm.ZOffset = o.z or 0
	bm.Transparency = NumberSequence.new(1)
	bm.Enabled = true
	bump(S, 1)
	table.insert(S.list, o)
	return true
end
-- a solid: o.f(p, k, t); o: shape, gem, size, cf, color, mat, tr, t0, life
local function solid(S: any, o: any)
	local life = o.life or 1
	local function make()
		if not room(S) then
			return
		end
		life = min(life, S.life - S.t)
		if life < 0.06 then
			return
		end
		bump(S, 1)
		table.insert(solids, os.clock() + life)
		local base = o.tr or 0
		local done = false
		X.part(S.P, o.shape, {
			Name = o.name or "UltPiece", Gem = if o.gem and Fx.gems() then o.gem else nil, Size = o.size, CFrame = o.cf or F(S.P.at - UP * 60), Color = o.color or S.P.hue,
			Material = o.mat or M_.SmoothPlastic, Transparency = base, Orb = o.orb,
		}, life, function(p, k)
			local tr = o.f(p, k, k * life) or base
			if S.off ~= ZERO then
				p.CFrame += S.off
			end
			if S.veil > 0 then
				local s = p.Size
				tr = max(tr, 0.9 * S.veil * inWay(S, p.Position, p.Position, max(s.X, s.Y, s.Z) * 0.42))
			end
			if abs(p.Transparency - tr) > 0.02 or tr == 1 then
				p.Transparency = tr
			end
			if k >= 1 and not done then
				done = true
				if not S.over then
					bump(S, -1)
				end
			end
		end)
	end
	if (o.t0 or 0) > 0 then
		Fx.later(o.t0, make)
	else
		make()
	end
end
-- dust, flames, drops: a preset thrown from a few places across it
local function fill(S: any, name: string, at: Vector3, R: number, n: number, color: Color3, s: number, o: any?)
	o = o or {}
	local spots = num(S, o.spots or 5, 1)
	for i = 1, spots do
		local a = i * 2.4 + S.num
		local p = if spots == 1 then at else at + S.way(a) * R * sqrt((i - 0.4) / spots)
		Fx.later((o.t0 or 0) + i * 0.03, function()
			if not S.over then
				Fx.emitAt(name, p + UP * (o.y or 0.4), max(1, floor(n * S.q / spots + 0.5)), color, s)
			end
		end)
	end
end

-- ══ shapes every element shares ══
-- a circle of n bent lines. o: r (number or fn(k, t)), at (Vector3 or fn), normal, n, least, span, w,
-- thin (each stroke thin at one end), spin, turn, open (seconds it takes to be drawn), arc (half an
-- angle round S.dir: only that much of it), and line's own
local function hoop(S: any, o: any)
	local n = num(S, o.n or 6, o.least or 3)
	local N = (o.normal or UP).Unit
	local u = if abs(N.Y) > 0.9 then V(0, 0, 1) else UP
	u = (u - N * u:Dot(N)).Unit
	local x = u:Cross(-N)
	local all, from = 2 * pi, (o.turn or 0)
	if S.arc and N == UP then
		all, from = S.arc * 2, math.atan2(-S.dir.Z, S.dir.X) - S.arc
		-- (x is east and u is south on a floor: turned so that 0 is the way it goes)
		x, u = V(1, 0, 0), V(0, 0, -1)
	end
	local each = all / n
	for i = 1, n do
		local go: any = {
			t0 = o.t0, life = o.life, a = o.a, c0 = o.c0, c1 = o.c1, le = o.le, b = o.b, soft = o.soft, segs = o.segs or 10, heat = o.heat, z = o.z,
			f = function(k, t)
				local r = if type(o.r) == "function" then o.r(k, t) else o.r
				local mid = if type(o.at) == "function" then o.at(k, t) else o.at
				local span = each * (o.span or 1.02) * (if o.open then out3(t / o.open) else 1)
				local s0 = from + (i - 1) * each + (if S.arc and N == UP then 0 else (o.spin or 0) * t)
				local s1 = s0 + span
				local w = if type(o.w) == "function" then o.w(k, t) else o.w or 0.4
				if span < 0.01 or r < 0.02 then
					return nil
				end
				return mid + (x * cos(s0) + u * sin(s0)) * r, mid + (x * cos(s1) + u * sin(s1)) * r, if o.thin then w * 0.12 else w, w, u * cos(s0) - x * sin(s0), u * cos(s1) - x * sin(s1), 4 / 3 * math.tan(span / 4) * r
			end,
		}
		if not line(S, go) then
			break
		end
	end
end
-- a straight stroke on the floor that is drawn from a to b
local function stroke(S: any, a: Vector3, b: Vector3, w0: number, w1: number, o: any)
	local grow, bow = o.grow or 0.12, o.bow or 0
	local d = b - a
	local side = V(-d.Z, 0, d.X) * bow
	o.f = function(_, t)
		local g = out3(t / grow)
		local e = a + d * g
		if g < 0.02 then
			return nil
		end
		return a, e, w0, w0 + (w1 - w0) * g, d + side * 2, d - side * 2, if bow == 0 then 0 else d.Magnitude * g * 0.36
	end
	line(S, o)
end
-- a stain of the element on the floor: broad soft strokes round it and blots all over it. Only a dark
-- one has a round under it too, which reads as scorched ground; a coloured one would be a see-through
-- slab lying there (tests/plain_fx_check, "wide")
local function stain(S: any, at: Vector3, R: number, color: Color3, tr: number, t0: number, life: number)
	local mid = if S.arc then at + S.dir * R * 0.5 else at
	local r = R * (if S.arc then 0.4 else 0.74)
	local seat = F(mid + UP * 0.03) * A(0, 0, pi / 2)
	local thin = max(tr, 0.42)
	local dark = max(color.R, color.G, color.B) < 0.3
	local pic = X.sprites and X.sprites("scorch", "plane")
	if dark and not pic then
		-- (only where the burnt patches further down can't be shown: a round has an edge like a plate)
		solid(S, { name = "UltFloor", shape = CYL, size = V(0.05, r * 0.4, r * 0.4), cf = seat, color = color, tr = 1, t0 = t0, life = life, f = function(p, k, t)
			local g = out3(t / 0.22) * r * 2
			p.Size = V(0.05, g, g)
			p.CFrame = seat
			return 1 - (1 - thin) * clamp((1 - k) / 0.4, 0, 1)
		end })
	end
	local arc = S.arc
	S.arc = nil
	hoop(S, { at = mid + UP * 0.1, r = function(_, t)
		return out3(t / 0.22) * r
	end, w = clamp(R * 0.16, 1.2, 5.5), n = 6, least = 3, soft = true, span = 1.12, t0 = t0, life = life, a = { { 0, 0 }, { 0.08, (1 - thin) * 1.25 }, { 0.6, 1 - thin }, { 1, 0 } }, c0 = color, le = 0, b = 1 })
	if not dark then
		hoop(S, { at = mid + UP * 0.08, r = function(_, t)
			return out3(t / 0.22) * r * 0.5
		end, w = clamp(R * 0.3, 1.6, 9), n = 4, least = 2, soft = true, span = 1.12, t0 = t0, life = life, a = { { 0, 0 }, { 0.08, 1 - thin }, { 0.6, (1 - thin) * 0.75 }, { 1, 0 } }, c0 = color, le = 0, b = 1 })
	end
	S.arc = arc
	if not pic then
		return
	end
	for i = 1, num(S, 9, 2) do
		local a = i * 2.4 + S.num
		-- (the first of a dark one lies right in the middle, as large as they come)
		local mine = dark and i == 1
		local far = 0.3 + 0.62 * sqrt(S.r())
		pic.plane("scorch", { own = S.P.me, at = (if mine then mid else at + S.way(a) * R * far) + UP * 0.05, normal = UP, delay = t0 + i * 0.02, life = life, dark = true, rot = S.r() * 360, color = color,
			size = { { 0, 2 }, { 0.1, clamp(R * (if mine then 1 else 0.4 + S.r() * 0.35), 3, 10) }, { 1, 10 } }, alpha = { { 0, 0 }, { 0.08, 0.75 }, { 0.65, 0.6 }, { 1, 0 } } })
	end
end
-- cracks running out: dark, wide where they begin, with the element's light cooling in them
local function cracks(S: any, at: Vector3, R: number, n: number, t0: number, life: number, lit: number)
	local g = at + UP * 0.1
	local m = num(S, n, 3)
	for i = 1, m do
		local a = (i + S.r() * 0.6) / m * 2 * pi
		local mid = g + S.way(a) * R * (0.4 + S.r() * 0.14)
		local far = g + S.way(a + (S.r() - 0.5) * 0.5) * R * (0.82 + S.r() * 0.16)
		local start = g + S.way(a) * R * 0.08
		stroke(S, start, mid, 0.9, 0.62, { t0 = t0, life = life, le = 0, b = 1, c0 = S.P.dark:Lerp(BLACK, 0.55), a = { { 0, 0.9 }, { 0.7, 0.8 }, { 1, 0 } }, grow = 0.1, bow = (S.r() - 0.5) * 0.4 })
		stroke(S, mid, far, 0.62, 0.05, { t0 = t0 + 0.06, life = life - 0.06, le = 0, b = 1, c0 = S.P.dark:Lerp(BLACK, 0.55), a = { { 0, 0.9 }, { 0.7, 0.8 }, { 1, 0 } }, grow = 0.12, bow = (S.r() - 0.5) * 0.4 })
		if lit > 0 and S.tier ~= "low" then
			stroke(S, start + UP * 0.02, mid:Lerp(far, 0.7) + UP * 0.02, 0.34, 0.03, { t0 = t0, life = life * lit, le = 0.7, b = 3, heat = function(k)
				return X.heat(S.P, 0.15 + k * 0.7)
			end, grow = 0.14 })
		end
	end
end
-- the front: it runs out over the floor to the true edge, and stands there so you see how far it was
local function front(S: any, at: Vector3, R: number, o: any?)
	o = o or {}
	local P = S.P
	local run = clamp(0.24 + R * 0.006, 0.26, 0.6) * (o.slow or 1)
	local stay = (o.stay or 0.55)
	local life = run + stay
	local function r(_: number, t: number): number
		return R * (0.12 + 0.88 * out3(t / run))
	end
	local t0 = o.t0 or 0
	local g = at + UP * 0.14
	local fade = { { 0, 0.4 }, { 0.12, 1 }, { run / life, 1 }, { 0.8, 0.7 }, { 1, 0 } }
	hoop(S, { at = g, r = r, w = clamp(R * 0.022, 0.4, 0.95), n = 6, span = 1.02, t0 = t0, life = life, a = fade, c0 = P.hot, c1 = P.hue, le = 0.3, b = 2.2 })
	-- (the dark it pushes before it: this is what shows on a pale floor)
	if not o.light then
		hoop(S, { at = g - UP * 0.05, r = r, w = clamp(R * 0.1, 1.4, 5), n = 6, soft = true, span = 1.1, t0 = t0, life = life * 0.9, a = { { 0, 0.3 }, { 0.2, 0.75 }, { 0.6, 0.5 }, { 1, 0 } }, c0 = P.deep, le = 0, b = 1 })
	end
	-- (a wide one carries a band of its light, or from its middle you'd not see where it ends)
	if R > 24 and S.tier ~= "low" then
		hoop(S, { at = g + UP * 0.3, r = function(k, t)
			return r(k, t) * 0.985
		end, w = clamp(R * 0.06, 1.5, 6), n = 6, soft = true, span = 1.1, t0 = t0, life = life * 0.8, a = { { 0, 0.3 }, { 0.15, 0.9 }, { 0.6, 0.6 }, { 1, 0 } }, c0 = P.hue, le = 0.4, b = 1.7 })
	end
	-- (and broken strokes after it, thin at one end)
	hoop(S, { at = g + UP * 0.05, r = function(k, t)
		return r(k, max(0, t - 0.04)) * 0.86
	end, w = clamp(R * 0.03, 0.5, 0.95), n = 8, least = 0, thin = true, span = 0.6, spin = 0.5, t0 = t0 + 0.03, life = life * 0.8, a = { { 0, 0.9 }, { 0.5, 0.8 }, { 1, 0 } }, c0 = P.hue, c1 = P.hot, le = 0.45, b = 2 })
end
UltFx._front = front

-- ══ what each element grows ══
-- MOTIF[el](S, at, d, h, w, life, t0, i): one of its shapes standing at `at` (the floor), h high, w wide,
-- d the way out from the middle
local MOTIF: { [string]: (any, Vector3, Vector3, number, number, number, number, number) -> () } = {}
UltFx.MOTIF = MOTIF
local function side(d: Vector3): Vector3
	return V(-d.Z, 0, d.X)
end
local RISE = { { 0, 0.2 }, { 0.12, 1 }, { 0.7, 0.9 }, { 1, 0 } }

-- a tongue of flame: broad at its foot, bent like an S up to a point, always moving. A shape with an
-- edge (so it is fire on a pale floor too), its light behind it and a hot one inside
function MOTIF.fire(S, at, d, h, w, life, t0, i)
	local P, n = S.P, side(d)
	local function tongue(H: number, W: number, tip: number, soft: boolean, c0: Color3, c1: Color3, le: number, b: number, ph: number, strong: number)
		line(S, { t0 = t0, life = life, soft = soft, le = le, b = b, c0 = c0, c1 = c1, a = { { 0, 0 }, { 0.08, strong }, { 0.68, strong * 0.95 }, { 1, 0 } }, f = function(k, t)
			local g = out3(t / 0.16) * (1 - k * k * 0.5) * (0.86 + 0.14 * sin(t * 13 + i * 2 + ph))
			local lick = n * sin(t * 6.1 + i * 1.9 + ph)
			local top = at + UP * H * g + d * H * 0.2 + lick * W * 0.7
			return at - UP * H * 0.05, top, W * (1 - k * 0.35), tip, UP - lick * 0.75, UP + lick * 0.9 + d * 0.25, H * 0.36 * g
		end })
	end
	if S.tier ~= "low" then
		tongue(h * 1.15, w * 3, w, true, P.hue, P.deep, 0.15, 1.3, 0, 0.8)
	end
	tongue(h, w * 1.35, 0.04, false, P.hue, P.hue:Lerp(P.deep, 0.35), 0.12, 1.35, 0, 1)
	tongue(h * 0.6, w * 0.7, 0.03, false, P.accent:Lerp(P.hot, 0.5), P.accent, 0.5, 2.4, 0.5, 1)
end
-- a spire of ice: it stands up in a tenth of a second and stays, a white edge down its side
function MOTIF.frost(S, at, d, h, w, life, t0, i)
	local P = S.P
	local lean = rad(8 + S.r() * 14)
	local seat = CFrame.lookAt(at, at + d) * A(-lean, 0, 0) * A(0, S.r() * 6, 0)
	local color = P.hot:Lerp(P.hue, 0.15 + S.r() * 0.6)
	solid(S, { gem = "spire", shape = CORNER, size = V(w * 1.1, h, w * 1.1), cf = seat * F(0, -h, 0), color = color, mat = M_.Ice, tr = 0.14, t0 = t0, life = life, f = function(p, k, t)
		local up = out3(t / 0.12) + sin(clamp((t - 0.08) / 0.18, 0, 1) * pi) * 0.08
		local sink = clamp((k - 0.8) / 0.2, 0, 1)
		p.CFrame = seat * F(0, h * (0.46 * up - 0.5 * (1 - up)) - sink * sink * h * 0.5, 0)
		return 0.14 + 0.86 * sink
	end })
	if i % 2 == 1 then
		local top = seat * V(0, h * 0.96, 0)
		line(S, { t0 = t0 + 0.06, life = min(life, 0.7), le = 0.8, b = 3, c0 = WHITE, c1 = P.hot, f = function(_, t)
			local g = out3(t / 0.12)
			return at, at:Lerp(top, g), 0.4, 0.04
		end })
	end
end
-- a fork of lightning standing on the floor: it jumps to a new shape a few times and is gone
function MOTIF.lightning(S, at, d, h, w, life, t0, i)
	local P, n = S.P, side(d)
	local whole = min(life, 0.5 + S.r() * 0.35)
	local parts = if S.tier == "low" then 2 else 3
	local seedOf = S.num * 31 + i * 17
	local function joint(j: number, t: number): Vector3
		if j == 0 then
			return at
		end
		local s = dice(seedOf + j * 101 + floor(t * 11) * 7)
		local y = h * j / parts
		return at + UP * y + (n * (s() - 0.5) + d * (s() - 0.35)) * h * 0.34
	end
	for j = 1, parts do
		line(S, { t0 = t0, life = whole, segs = 1, le = 0.55, b = 3.4, c0 = P.hot, c1 = if j == parts then P.accent else P.hot, a = { { 0, 1 }, { 0.75, 0.9 }, { 1, 0 } }, f = function(_, t)
			local a, b = joint(j - 1, t), joint(j, t)
			local w0 = min(0.9, w * 0.5) * (1 - (j - 1) / parts * 0.6)
			return a, b, w0, if j == parts then 0.04 else min(0.9, w * 0.5) * (1 - j / parts * 0.6)
		end })
	end
	line(S, { t0 = t0, life = whole, soft = true, le = 0.3, b = 1.4, c0 = P.hue, a = { { 0, 0.8 }, { 0.6, 0.6 }, { 1, 0 } }, f = function(_, t)
		return at - UP * h * 0.1, joint(parts, t), w * 2.2, w * 1.2
	end })
end
-- the floor itself, broken upward: a clump of shards of three heights, never one flat plate
function MOTIF.earth(S, at, d, h, w, life, t0, i)
	local P = S.P
	local stone, mat = X.blows().surface(at)
	local lean = rad(10 + S.r() * 22)
	local seat = CFrame.lookAt(at, at + d) * A(-lean, 0, 0) * A(0, (S.r() - 0.5) * 0.9, (S.r() - 0.5) * 0.3)
	local tone = stone:Lerp(BLACK, 0.12 + S.r() * 0.28)
	local wide = max(w * 1.7, h * 0.42)
	local shards = if S.tier == "low" or not P.me then 1 elseif S.tier == "high" then 3 else 2
	for q = 1, shards do
		local tall = h * (if q == 1 then 1 elseif q == 2 then 0.68 else 0.5) * (0.92 + S.r() * 0.16)
		local across = if q == 1 then 0 elseif q == 2 then 1 else -1
		local own = seat * F(across * wide * 0.4, 0, (S.r() - 0.5) * w * 0.5) * A(0, S.r() * 3, rad(-across * (14 + S.r() * 10)))
		local dark = tone:Lerp(BLACK, S.r() * 0.18)
		solid(S, { gem = if (i + q) % 2 == 0 then "slabA" else "slabB", shape = CORNER, size = V(wide * (if shards == 1 then 0.72 else 0.56), tall, w * (0.9 + S.r() * 0.3)), cf = own * F(0, -h * 1.2, 0), color = dark, mat = mat, t0 = t0 + (q - 1) * 0.03, life = life, f = function(p, k, t)
			local up = out3(t / 0.13) + sin(clamp((t - 0.09) / 0.2, 0, 1) * pi) * 0.07
			local sink = clamp((k - 0.78) / 0.22, 0, 1)
			p.CFrame = own * F(0, tall * (-0.62 + up * 0.98) - sink * sink * tall * 1.1, 0)
			p.Color = dark:Lerp(P.hue, 0.35 * max(0, 1 - t * 1.6))
			return 0
		end })
	end
	if i % 2 == 1 then
		local n = seat.RightVector * wide * 0.5
		line(S, { t0 = t0 + 0.05, life = min(life, 1.2), le = 0.45, b = 2.6, heat = function(k)
			return X.heat(P, 0.2 + k * 0.6)
		end, f = function()
			return at - n + UP * 0.15, at + n + UP * 0.15, 0.2, 0.5
		end })
	end
end
-- a shaft of light let down from above, with a bright foot
function MOTIF.holy(S, at, d, h, w, life, t0, i)
	local P = S.P
	local H = h * 1.9
	line(S, { t0 = t0, life = life, soft = true, le = 0.3, b = 1.7, c0 = P.hue, c1 = P.hot, a = { { 0, 0 }, { 0.15, 0.95 }, { 0.6, 0.8 }, { 1, 0 } }, f = function(k, t)
		local come = out3(t / 0.2)
		local top = at + UP * H * 1.15 + d * H * 0.12
		return top:Lerp(at - UP * H * 0.22, come), top, w * 1.9 * (1 - k * 0.3), w * 0.9 * (1 - k * 0.3)
	end })
	if S.tier ~= "low" then
		line(S, { t0 = t0 + 0.08, life = life * 0.8, le = 0.7, b = 3, c0 = P.hot, c1 = P.hue, a = RISE, f = function()
			return at, at + UP * H * 0.8 + d * H * 0.09, 0.32, 0.05
		end })
	end
	if i % 2 == 0 then
		hoop(S, { at = at + UP * 0.12, r = function(_, t)
			return w * (0.4 + 1.1 * out3(t / 0.35))
		end, w = 0.22, n = 3, least = 1, t0 = t0 + 0.12, life = life * 0.6, c0 = P.hot, c1 = P.hue, le = 0.4, b = 2 })
	end
end
-- a claw of the dark: it bends in over the middle and closes
function MOTIF.void(S, at, d, h, w, life, t0, _i)
	local P = S.P
	local dark = P.deep:Lerp(BLACK, 0.62)
	local seat = CFrame.lookAt(at, at - d)
	solid(S, { gem = "fang", shape = CORNER, size = V(w * 1.15, h, w * 1.6), cf = seat * F(0, -h, 0), color = dark, t0 = t0, life = life, f = function(p, k, t)
		local up = out3(t / 0.16)
		local shut = rad(4 + 24 * out3((t - 0.12) / 0.3))
		local go = clamp((k - 0.75) / 0.25, 0, 1)
		p.CFrame = seat * F(0, -h * (1 - up) - go * go * h, 0) * A(-shut, 0, 0) * F(0, h * 0.46, 0) * A(0, pi, 0)
		p.Color = dark:Lerp(P.hue, 0.35 * max(0, 1 - t * 2))
		return 0
	end })
	line(S, { t0 = t0 + 0.04, life = life * 0.85, le = 0.35, b = 2.4, c0 = P.hue, c1 = P.hot, a = RISE, f = function(_, t)
		local g = out3(t / 0.2)
		local shut = out3((t - 0.12) / 0.3)
		local tip = at + UP * h * g * (1 - 0.12 * shut) - d * h * (0.12 + 0.42 * shut) * g
		return at + d * w * 0.4, tip, clamp(w * 0.5, 0.5, 1.6), 0.04, UP + d * 0.35, -d * (0.4 + shut) + UP * 0.4, h * 0.34 * g
	end })
end
-- a stalk that bends over and lets a drop fall
function MOTIF.venom(S, at, d, h, w, life, t0, i)
	local P = S.P
	local bent = d * h * (0.45 + S.r() * 0.3) + side(d) * h * (S.r() - 0.5) * 0.5
	local tip = at + UP * h * 0.82 + bent
	line(S, { t0 = t0, life = life, le = 0.05, b = 1.1, c0 = P.deep:Lerp(P.hue, 0.25), c1 = P.hue, a = { { 0, 1 }, { 0.85, 1 }, { 1, 0 } }, f = function(k, t)
		local g = out3(t / 0.24)
		local e = at:Lerp(tip, g) + UP * sin(t * 4 + i) * 0.12 * h * 0.3 - UP * clamp((k - 0.8) / 0.2, 0, 1) * h * 0.8
		return at, e, clamp(w * 0.75, 0.6, 2.4), 0.16, UP, bent.Unit - UP * 0.7, h * 0.42 * g
	end })
	local r = clamp(w * 0.7, 0.45, 2.8)
	solid(S, { shape = BALL, orb = r > 1.1, size = V(r, r, r) * 0.2, cf = F(at - UP * 3), color = P.hue, tr = 0.08, t0 = t0 + 0.14, life = min(life, 1.5), f = function(p, k, t)
		local fat = r * out3(t / 0.35) * (1 + sin(t * 9 + i) * 0.06)
		local fall = clamp((k - 0.6) / 0.25, 0, 1)
		p.Size = if fall < 1 then V(fat, fat * (1 + fall * 0.5), fat) else V(fat * 2.6 * (1 - k + 0.2), 0.16, fat * 2.6 * (1 - k + 0.2))
		p.CFrame = F(if fall < 1 then tip - UP * (fat * 0.4 + (tip.Y - at.Y) * fall * fall) else V(tip.X, at.Y + 0.1, tip.Z))
		return 0.08 + 0.92 * clamp((k - 0.88) / 0.12, 0, 1)
	end })
end
-- a turn of wind: a crescent of air going round and up
function MOTIF.wind(S, at, d, h, w, life, t0, i)
	local P = S.P
	local a0, r0 = math.atan2(d.Z, d.X), max(1.4, w * 1.5)
	for j = 1, if S.tier == "low" then 1 else 2 do
		line(S, { t0 = t0 + (j - 1) * 0.07, life = life, le = 0.3, b = 1.9, c0 = P.hue, c1 = P.hot, a = RISE, f = function(k, t)
			local a = a0 + t * (5.5 - j) + j * pi + i
			local r = r0 * (0.6 + 0.9 * k) * (1 + j * 0.25)
			local y = h * (0.12 + 0.85 * out3(k * 1.15)) * (0.6 + j * 0.3)
			local p0, p1 = at + round(a) * r + UP * y, at + round(a + 2) * r + UP * (y + h * 0.22)
			return p0, p1, 0.04, clamp(w * 0.85, 0.5, 2.6) * (1 - k * 0.5), side(round(a)) + UP * 0.2, side(round(a + 2)) + UP * 0.2, r * 0.73
		end })
	end
end
-- a column of water: up, over at the top, and down again
function MOTIF.water(S, at, d, h, w, life, t0, i)
	local P = S.P
	local whole = min(life, 1.15 + S.r() * 0.3)
	local function up(k: number): number
		return sin(clamp(k * 1.05, 0, 1) * pi) ^ 0.7
	end
	line(S, { t0 = t0, life = whole, soft = true, le = 0.12, b = 1.4, c0 = P.hue:Lerp(P.deep, 0.3), c1 = P.hue, a = { { 0, 0.4 }, { 0.12, 1 }, { 0.75, 0.9 }, { 1, 0 } }, f = function(k)
		local y = h * 1.15 * up(k)
		return at - UP * h * 0.2, at + UP * y + d * y * 0.3, w * 2.1, w * 1.2, UP, d + UP * (0.8 - k * 1.4), y * 0.34
	end })
	line(S, { t0 = t0, life = whole, le = 0.2, b = 1.7, c0 = P.hue, c1 = P.hot:Lerp(WHITE, 0.5), a = { { 0, 0.4 }, { 0.12, 1 }, { 0.7, 0.8 }, { 1, 0 } }, f = function(k)
		local y = h * up(k)
		return at, at + UP * y + d * y * 0.5, clamp(w * 0.9, 0.6, 3), 0.05, UP, d - UP * 0.6, y * 0.42
	end })
	if i % 2 == 1 then
		Fx.later(t0 + whole * 0.35, function()
			if not S.over then
				Fx.emitAt("drips", at + UP * h * 0.8, num(S, 9, 2), P.hot, clamp(w * 0.8, 1, 2.6))
			end
		end)
	end
end
-- a flower: a stem, and petals that open at its top
function MOTIF.life(S, at, d, h, w, life, t0, i)
	local P = S.P
	local top = at + UP * h * 0.8 + d * h * 0.14
	line(S, { t0 = t0, life = life, le = 0.05, b = 1.1, c0 = P.deep, c1 = P.hue, a = { { 0, 1 }, { 0.85, 1 }, { 1, 0 } }, f = function(_, t)
		local g = out3(t / 0.3)
		return at, at:Lerp(top, g), clamp(w * 0.45, 0.4, 1.4), 0.14, UP + side(d) * 0.4, UP - side(d) * 0.3, h * 0.28 * g
	end })
	local petals = if S.tier == "low" then 1 elseif S.tier == "base" then 2 else 3
	for j = 1, petals do
		local a = j / petals * 2 * pi + i
		local s = clamp(h * 0.5, 0.9, 7.5)
		solid(S, { gem = "petal", shape = WEDGE, size = V(s * 0.62, s, s * 0.34), cf = F(at - UP * 4), color = if (i + j) % 3 == 0 then P.accent else P.hot:Lerp(P.hue, S.r() * 0.6), tr = 0.05, t0 = t0 + 0.18, life = max(0.3, life - 0.18), f = function(p, k, t)
			local open = out3(t / 0.45)
			local seat = F(top) * A(0, a + t * 0.25, 0) * A(rad(6 + 58 * open), 0, 0)
			p.Size = V(s * 0.62, s, s * 0.34) * (0.25 + 0.75 * open)
			p.CFrame = seat * F(0, s * 0.42 * (0.25 + 0.75 * open), 0)
			return 0.05 + 0.95 * clamp((k - 0.8) / 0.2, 0, 1)
		end })
	end
end
-- a cut stone of mana hanging in the air over its own small figure
function MOTIF.mana(S, at, d, h, w, life, t0, i)
	local P = S.P
	local s = clamp(h * 0.66, 1, 10)
	local wide = max(w * 0.95, s * 0.34)
	local turn = S.r() * 6
	solid(S, { gem = "double", shape = CORNER, size = V(wide, s, wide), cf = F(at - UP * 8), color = P.hue:Lerp(P.hot, (i % 3) * 0.28), tr = 0.06, t0 = t0, life = life, f = function(p, k, t)
		local g = out3(t / 0.2)
		p.CFrame = F(at + UP * (h * 0.62 * g + sin(t * 2.4 + i) * 0.2) + d * k * 0.6) * A(0.16, turn + t * 1.6, 0.1)
		return 0.06 + 0.94 * clamp((k - 0.82) / 0.18, 0, 1)
	end })
	-- (a square, a triangle or a six-sided figure under it)
	local n = 3 + (i + S.num) % 2 * (if S.tier == "low" then 0 else 1)
	for j = 1, n do
		local a, b = turn + j / n * 2 * pi, turn + (j + 1) / n * 2 * pi
		if not line(S, { t0 = t0, life = life * 0.8, segs = 1, le = 0.35, b = 2, c0 = P.hue, c1 = P.hot, a = RISE, f = function(_, t)
			local r = w * 1.5 * out3(t / 0.25)
			return at + UP * 0.16 + round(a + t * 0.5) * r, at + UP * 0.16 + round(b + t * 0.5) * r, 0.24, 0.24
		end }) then
			break
		end
		if S.tier == "low" then
			break
		end
	end
end
-- a bare weapon's strength: what it is depends on whose it is (ARMS below)
local ARM: { [string]: (any, Vector3, Vector3, number, number, number, number, number) -> () } = {}
-- arrows: out of the sky at a slant, and they stay in the floor, shaft and feather
function ARM.arrow(S, at, d, h, w, life, t0, i)
	local P = S.P
	local lean = (UP * 1 - d * 0.25 + side(d) * (S.r() - 0.5) * 0.3).Unit
	local long = clamp(h * 0.85, 2.4, 11)
	local fall = 0.12
	local tail = P.dark:Lerp(P.hue, 0.35)
	line(S, { t0 = t0, life = life, segs = 1, le = 0.05, b = 1, c0 = tail, c1 = tail, a = { { 0, 1 }, { 0.85, 1 }, { 1, 0 } }, f = function(_, t)
		local up = lean * 60 * (1 - clamp(t / fall, 0, 1))
		return at + up, at + lean * long + up, clamp(w * 0.16, 0.16, 0.5), clamp(w * 0.12, 0.12, 0.4)
	end })
	for _, k in { -1, 1 } do
		line(S, { t0 = t0 + fall, life = life - fall, le = 0.25, b = 1.8, c0 = P.hue, c1 = P.hot, a = { { 0, 1 }, { 0.85, 1 }, { 1, 0 } }, f = function()
			local n = side(d) * k * long * 0.12
			return at + lean * long * 0.72, at + lean * long * 1.04 + n, 0.04, clamp(w * 0.3, 0.25, 0.9)
		end })
	end
	line(S, { t0 = t0, life = 0.4, le = 0.55, b = 3, c0 = P.hot, c1 = P.hue, a = { { 0, 1 }, { 0.4, 0.8 }, { 1, 0 } }, f = function(k, t)
		local up = 60 * (1 - clamp(t / fall, 0, 1))
		return at + lean * up, at + lean * (up + h * 3.4 * (1 - k)), clamp(w * 0.34, 0.4, 0.95), 0.03
	end })
	if i % 3 == 0 then
		hoop(S, { at = at + UP * 0.13, r = function(k)
			return w * (0.5 + 1.6 * out3(k))
		end, w = 0.3, n = 3, least = 1, t0 = t0 + fall, life = 0.5, a = { { 0, 1 }, { 1, 0 } }, c0 = P.hot, c1 = P.hue, le = 0.4, b = 2 })
	end
end
-- claws: three of them at once, up out of the floor and over, and what they leave in it
function ARM.claw(S, at, d, h, w, life, t0, i)
	local P, n = S.P, side(d) * (if i % 2 == 0 then 1 else -1)
	local whole = min(life, 0.8)
	for j = -1, 1 do
		local gap = n * j * clamp(w * 0.85, 0.7, 3)
		line(S, { t0 = t0 + (j + 1) * 0.04, life = whole, le = 0.25, b = 2, c0 = P.hue, c1 = P.hot, a = { { 0, 0.6 }, { 0.12, 1 }, { 0.6, 0.9 }, { 1, 0 } }, f = function(k, t)
			local g = out3(t / 0.16)
			local tip = at + gap + (d * h * 0.75 + UP * h * (1 - 0.15 * abs(j))) * g
			return at + gap - d * h * 0.2 + UP * 0.1, tip, clamp(w * 0.62, 0.5, 2.6) * (1 - k * 0.6), 0.03, UP + d * 0.2, d - UP * 0.5, h * 0.5 * g
		end })
		if S.tier ~= "low" then
			stroke(S, at + gap - d * h * 0.35 + UP * 0.12, at + gap + d * h * 0.75 + UP * 0.12, 0.65, 0.04, { t0 = t0 + 0.06, life = life - 0.06, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.5), grow = 0.08 })
		end
	end
end
-- knives and hooks: two cuts that cross in the air, and two more
function ARM.knife(S, at, d, h, w, life, t0, i)
	local P, n = S.P, side(d)
	for pass = 0, if S.tier == "low" then 0 else 1 do
		for _, k in { -1, 1 } do
			local mid = at + UP * h * (0.5 + pass * 0.22)
			local way = (n * k + UP * (0.8 - pass * 0.5) + d * (S.r() - 0.5) * 0.6).Unit
			line(S, { t0 = t0 + pass * 0.32 + (k + 1) * 0.035, life = 0.5, le = 0.4, b = 2.8, c0 = P.hot, c1 = P.hue, a = { { 0, 1 }, { 0.5, 0.95 }, { 1, 0 } }, f = function(q, t)
				local g = out3(t / 0.1)
				local a, b = mid - way * h * 0.75, mid + way * h * 0.75
				return a:Lerp(b, q * 0.35), a:Lerp(b, g), 0.03, clamp(w * 0.5, 0.45, 2) * (1 - q), way + d * 0.5, way - d * 0.5, h * 0.4 * g
			end })
		end
	end
	if i % 2 == 0 then
		stroke(S, at - n * w * 1.6 + UP * 0.12, at + n * w * 1.6 + UP * 0.12, 0.5, 0.04, { t0 = t0 + 0.1, life = life, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.5), grow = 0.05 })
	end
end
-- a spear: twice as tall as anything else, and thin
function ARM.spear(S, at, d, h, w, life, t0, i)
	local P = S.P
	local steel = P.hot:Lerp(Color3.new(0.6, 0.64, 0.7), 0.6)
	local tall = h * 1.5
	local seat = CFrame.lookAt(at, at + d) * A(rad(-8 - S.r() * 10), 0, 0)
	local wide = clamp(w * 0.42, 0.4, 1.8)
	solid(S, { gem = "spire", shape = CORNER, size = V(wide, tall * 0.42, wide), cf = seat * F(0, -h * 3, 0), color = steel, mat = M_.Metal, t0 = t0, life = life, f = function(p, k, t)
		p.CFrame = seat * F(0, tall * (-0.4 + 0.62 * out3(t / 0.09)), 0)
		return clamp((k - 0.85) / 0.15, 0, 1)
	end })
	line(S, { t0 = t0, life = life, segs = 1, le = 0.1, b = 1.2, c0 = P.dark:Lerp(P.hue, 0.3), a = { { 0, 1 }, { 0.85, 1 }, { 1, 0 } }, f = function(_, t)
		return at, seat * V(0, tall * 0.55 * out3(t / 0.09), 0), wide * 0.36, wide * 0.36
	end })
	line(S, { t0 = t0, life = 0.4, le = 0.55, b = 3, c0 = P.hue, c1 = P.hot, a = { { 0, 1 }, { 0.4, 0.8 }, { 1, 0 } }, f = function(k, t)
		return at, seat * V(0, tall * 1.6 * out3(t / 0.09), 0), 0.85 * (1 - k), 0.03
	end })
	if i % 2 == 0 then
		stroke(S, at - d * w + UP * 0.12, at + d * w * 2 + UP * 0.12, 0.7, 0.04, { t0 = t0 + 0.05, life = life, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.5), grow = 0.05 })
	end
end
-- fists, hammers, shields: the floor itself
function ARM.stone(S, at, d, h, w, life, t0, i)
	MOTIF.earth(S, at, d, h * 0.9, w, life, t0, i)
end
local ARMS: { { string } } = {
	{ "claw", "claws", "karambit", "wild", "beast", "rakan", "wildheart", "lycan" },
	{ "arrow", "bow", "arbalest", "compound", "recurve", "harp", "blowgun", "sling", "ranger", "archery", "marksman", "horizon", "javelin", "pathfinder" },
	{ "knife", "dagger", "sai", "tanto", "kunai", "katar", "sickle", "hooksword", "chainblade", "whip", "kusarigama", "shuriken", "chakram", "boomerang", "throwing", "assassin", "knife", "bolas", "waltz", "warfan", "parasol", "crescent" },
	{ "spear", "spear", "lance", "halberd", "glaive", "trident", "bardiche", "staff", "rod", "scythe" },
	{ "stone", "fist", "gauntlet", "hammer", "mace", "warclub", "flail", "tonfa", "warpick", "shield", "buckler", "tanker", "tarnak", "sentinel", "bulwark", "mountain", "iron", "bell", "anvil" },
}
local armOf: { [string]: string } = {}
local function armsOf(def: any): string
	local id = tostring(def.id)
	local got = armOf[id]
	if not got then
		got = "blade"
		for _, name in { tostring(def.family or ""), tostring(def.group or ""), tostring(def.class or "") } do
			for _, row in ARMS do
				for j = 2, #row do
					if got == "blade" and name ~= "" and string.find(name, row[j], 1, true) then
						got = row[1]
					end
				end
			end
			if got ~= "blade" then
				break
			end
		end
		armOf[id] = got
	end
	return got
end
-- (and a sword's: a blade that comes down point first and stays in the floor)
function MOTIF.physical(S, at, d, h, w, life, t0, i)
	local P = S.P
	local arm = ARM[P.arms or ""]
	if arm then
		arm(S, at, d, h, w, life, t0, i)
		return
	end
	local steel = P.hot:Lerp(Color3.new(0.6, 0.64, 0.7), 0.72)
	local lean = CFrame.lookAt(at, at + d) * A(rad(-14 - S.r() * 16), 0, 0) * A(0, S.r() * 2, 0)
	local wide = clamp(w * 0.8, 0.6, 3.6)
	solid(S, { shape = WEDGE, size = V(wide * 0.26, h, wide), cf = lean * F(0, h * 6, 0), color = steel, mat = M_.Metal, t0 = t0, life = life, f = function(p, k, t)
		local fall = 1 - clamp(t / 0.1, 0, 1)
		local rock = sin(clamp((t - 0.1) / 0.25, 0, 1) * pi * 3) * 0.05 * max(0, 1 - t * 2)
		p.CFrame = lean * A(rock, 0, 0) * F(0, h * (0.4 + fall * 3.4), 0) * A(pi, 0, 0)
		return clamp((k - 0.85) / 0.15, 0, 1)
	end })
	line(S, { t0 = t0, life = 0.34, le = 0.6, b = 3, c0 = P.hot, c1 = P.hue, a = { { 0, 1 }, { 0.4, 0.8 }, { 1, 0 } }, f = function(k)
		local top = lean * V(0, h * 4.2, 0)
		return at, at:Lerp(top, 1 - k * 0.7), 0.7, 0.03
	end })
	if i % 2 == 0 then
		stroke(S, at - d * w + UP * 0.12, at + d * w * 2.2 + UP * 0.12, 0.7, 0.04, { t0 = t0 + 0.1, life = life, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.5), grow = 0.05 })
	end
end
-- a string of sound: it swells and shrinks where it stands, like a note held
function MOTIF.sound(S, at, _d, h, w, life, t0, i)
	local P = S.P
	line(S, { t0 = t0, life = life, le = 0.3, b = 2.2, c0 = P.hue, c1 = P.accent, a = RISE, segs = 2, f = function(k, t)
		local y = h * (0.3 + 0.7 * abs(sin(t * 8.5 + i * 0.9))) * (1 - k * 0.4)
		return at, at + UP * y, min(0.95, w * 0.8), min(0.95, w * 0.8) * 0.5
	end })
	if i % 2 == 1 then
		hoop(S, { at = function(k, t)
			return at + UP * (h * (0.3 + 0.7 * abs(sin(t * 8.5 + i * 0.9))) * (1 - k * 0.4) + 0.3)
		end, r = w * 0.7, w = 0.2, n = 3, least = 1, t0 = t0, life = life, a = RISE, c0 = P.hot, c1 = P.hue, le = 0.4, b = 2.2 })
	end
end
MOTIF.blood = MOTIF.void
-- a rib out of the earth: pale, bent over like a finger, a shade under it, and a small light at every
-- third one's tip
local BONE = Color3.fromRGB(232, 220, 190)
UltFx.BONE = BONE
function MOTIF.grave(S, at, d, h, w, life, t0, i)
	local P = S.P
	local lean = 0.34 + S.r() * 0.22
	local wide = clamp(w * 0.62, 0.4, 3.2)
	local function rib(shade: boolean)
		return function(k: number, t: number)
			local g = out3(t / 0.15) * (1 - clamp((k - 0.82) / 0.18, 0, 1) ^ 2)
			local top = at + UP * h * g - d * h * lean * g
			return at - UP * h * 0.12, top, wide * (if shade then 1.5 else 1), 0.05, UP + d * 0.55, -d * 0.9 + UP * 0.2, h * 0.42 * g
		end
	end
	if S.tier ~= "low" then
		line(S, { t0 = t0, life = life, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.55), a = { { 0, 0 }, { 0.06, 0.9 }, { 0.85, 0.9 }, { 1, 0 } }, f = rib(true) })
	end
	line(S, { t0 = t0, life = life, le = 0.02, b = 1.05, c0 = BONE, c1 = BONE:Lerp(P.dark, 0.25), a = { { 0, 0 }, { 0.05, 1 }, { 0.86, 1 }, { 1, 0 } }, f = rib(false) })
	if i % 3 == 0 then
		line(S, { t0 = t0 + 0.12, life = max(0.2, life - 0.15), soft = true, le = 0.5, b = 2.6, c0 = P.hue, c1 = P.hot, a = RISE, f = function(k, t)
			local g = 1 - clamp((k - 0.82) / 0.18, 0, 1) ^ 2
			local p = at + UP * h * g - d * h * lean * g
			return p - UP * 0.3, p + UP * (0.7 + 0.2 * sin(t * 11 + i)), 0.75, 0.1
		end })
	end
end

-- ══ what stands in the middle ══
-- HEART[el](S, at, R, T, life): one big shape. T: how high it may be. S.hollow: somebody stands there
local HEART: { [string]: (any, Vector3, number, number, number) -> () } = {}
UltFx.HEART = HEART
-- (ribbons going up round an empty middle: r(y) wide, `turns` round)
local function twist(S: any, at: Vector3, n: number, r0: number, r1: number, T: number, turns: number, w: number, o: any)
	local arms, steps = num(S, n, 2), if S.tier == "low" then 2 else 3
	for i = 1, arms do
		for j = 1, steps do
			local go = table.clone(o)
			go.t0 = (o.t0 or 0) + (j - 1) * 0.06
			go.life = (o.life or 1) - (j - 1) * 0.06
			go.f = function(k, t)
				local q0, q1 = (j - 1) / steps, j / steps
				local g = out3(t / 0.28)
				local a = i / arms * 2 * pi + t * (o.spin or 3)
				local a0, a1 = a + q0 * turns * 2 * pi, a + q1 * turns * 2 * pi
				local ra, rb = r0 + (r1 - r0) * q0 ^ 1.4, r0 + (r1 - r0) * q1 ^ 1.4
				local b = at + UP * T * q1 * g + round(a1) * rb
				local p = at + UP * T * q0 * g + round(a0) * ra
				local thick = w * (0.35 + 0.65 * q1) * (1 - k * 0.4)
				return p, b, w * (0.35 + 0.65 * q0) * (1 - k * 0.4), if j == steps then 0.05 else thick, side(round(a0)) + UP * 0.35, side(round(a1)) + UP * 0.35, (b - p).Magnitude * 0.38
			end
			line(S, go)
		end
	end
end
local function middle(S: any, R: number): number
	return if S.hollow then clamp(R * 0.3, 5, 14) else 0
end
-- (light with an edge: a soft column, and a hard line up each side of it)
local function column(S: any, at: Vector3, T: number, w: number, life: number, o: any?)
	o = o or {}
	local P, t0 = S.P, o.t0 or 0
	local c0, c1 = o.c0 or P.hue, o.c1 or P.hot
	line(S, { t0 = t0, life = life, soft = true, le = o.le or 0.3, b = 1.8, c0 = c0, c1 = c1, a = { { 0, 0.6 }, { 0.08, 1 }, { 0.5, 0.85 }, { 1, 0 } }, f = function(k, t)
		local g = out3(t / 0.14)
		return at - UP * T * 0.22, at + UP * T * 1.25 * g, w * 1.7 * (1 - k * 0.55), w * 1.2 * (1 - k * 0.55)
	end })
	line(S, { t0 = t0, life = life * 0.7, soft = true, le = 0.85, b = 3.2, c0 = P.hot, c1 = P.hue, a = { { 0, 1 }, { 0.4, 0.9 }, { 1, 0 } }, f = function(k, t)
		return at - UP * T * 0.1, at + UP * T * out3(t / 0.1), w * 0.62 * (1 - k * 0.8), w * 0.36 * (1 - k * 0.8)
	end })
end
function HEART.fire(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	if r == 0 then
		column(S, at, T, R * 0.3, life * 0.55)
	end
	twist(S, at, 4, max(r, R * 0.1), max(r * 1.2, R * 0.26), T, 0.55, 0.95, { t0 = 0.02, life = life * 0.75, spin = 4.2, le = 0.4, b = 2.4, c0 = P.hue, c1 = P.accent, a = RISE })
	fill(S, "flame", at, max(r, R * 0.3), 26, P.hue, clamp(R * 0.16, 1.4, 4.5), { y = 1.2 })
	fill(S, "embers", at, R * 0.6, 40, P.accent, clamp(R * 0.1, 1.2, 3), { t0 = 0.12 })
end
function HEART.frost(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	-- (one great spire and four leaning off it; round somebody: a crown of them)
	local n = if r > 0 then num(S, 7, 4) else num(S, 5, 3)
	for i = 1, n do
		local d = round(i / n * 2 * pi + S.num)
		local big = i == 1 and r == 0
		MOTIF.frost(S, if big then at else at + d * (if r > 0 then r else R * 0.13), d, T * (if big then 0.85 else 0.42 + S.r() * 0.2), T * (if big then 0.24 else 0.13), life, 0.02 + i * 0.02, i)
	end
	-- (and a flake of ice grown over the floor)
	for i = 1, num(S, 6, 3) do
		local a = i / num(S, 6, 3) * 2 * pi
		local d = round(a)
		local g = at + UP * 0.13
		stroke(S, g + d * r, g + d * R * 0.88, 0.85, 0.12, { t0 = 0.03, life = life, le = 0.2, b = 1.7, c0 = P.hot, c1 = P.hue, grow = 0.26, a = { { 0, 1 }, { 0.8, 0.8 }, { 1, 0 } } })
		if S.tier ~= "low" then
			for _, s in { -1, 1 } do
				stroke(S, g + d * R * 0.5, g + d * R * 0.5 + round(a + s * 0.8) * R * 0.26, 0.6, 0.06, { t0 = 0.16, life = life - 0.13, le = 0.2, b = 1.7, c0 = P.hot, c1 = P.hue, grow = 0.16, a = { { 0, 1 }, { 0.8, 0.8 }, { 1, 0 } } })
			end
		end
	end
	fill(S, "flakes", at, R * 0.7, 34, P.hot, clamp(R * 0.12, 1.4, 4), { y = 3, t0 = 0.1 })
end
function HEART.lightning(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	-- (the bolt itself, from out of sight above; round somebody: three, about them)
	local n = if r > 0 then num(S, 3, 2) else 1
	for i = 1, n do
		local foot = if r > 0 then at + round(i / n * 2 * pi + S.num) * r else at
		local top = foot + V((S.r() - 0.5) * T * 0.5, T * 2.4, (S.r() - 0.5) * T * 0.5)
		local parts = if S.tier == "low" then 3 else 5
		local seedOf = S.num + i * 53
		local function joint(j: number, t: number): Vector3
			if j == 0 or j == parts then
				return if j == 0 then foot else top
			end
			local s = dice(seedOf + j * 211 + floor(t * 9) * 13)
			return foot:Lerp(top, j / parts) + V(s() - 0.5, 0, s() - 0.5) * T * 0.34
		end
		for j = 1, parts do
			line(S, { life = 0.55, segs = 1, le = 0.6, b = 4, c0 = P.hot:Lerp(WHITE, 0.4), c1 = P.hot, a = { { 0, 1 }, { 0.5, 1 }, { 1, 0 } }, f = function(_, t)
				return joint(j - 1, t), joint(j, t), 0.95, 0.9
			end })
		end
		line(S, { life = 0.6, soft = true, le = 0.3, b = 1.7, c0 = P.hue, c1 = P.deep, a = { { 0, 1 }, { 0.4, 0.8 }, { 1, 0 } }, f = function(k)
			return foot - UP * T * 0.2, top, R * 0.16 * (1 - k * 0.5), R * 0.1
		end })
	end
	-- (and it crawls out over the floor to the edge)
	for i = 1, num(S, 6, 3) do
		local a = i / num(S, 6, 3) * 2 * pi + S.r()
		local from = at + UP * 0.2 + round(a) * r
		for j = 1, if S.tier == "low" then 1 else 2 do
			local a0, a1 = a + (S.r() - 0.5) * 0.5, a + (S.r() - 0.5) * 0.7
			local p0 = if j == 1 then from else at + UP * 0.2 + round(a0) * R * 0.52
			local p1 = at + UP * 0.2 + round(if j == 1 and S.tier ~= "low" then a0 else a1) * R * (if j == 1 and S.tier ~= "low" then 0.52 else 0.95)
			stroke(S, p0, p1, 0.6, 0.14, { t0 = 0.04 + j * 0.05, life = 0.7, le = 0.5, b = 3, c0 = P.hot, c1 = P.accent, grow = 0.08, bow = (S.r() - 0.5) * 0.5 })
			from = p1
		end
	end
	fill(S, "streaks", at, R * 0.3, 16, P.accent, clamp(R * 0.06, 1, 2.6), { y = 1.5 })
end
function HEART.earth(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	-- (the floor stands up in steps, highest in the middle)
	local n = num(S, 9, 4)
	for i = 1, n do
		local a = i * 2.4 + S.num
		local far = max(r, R * 0.08) + R * 0.3 * sqrt((i - 0.7) / n)
		MOTIF.earth(S, at + round(a) * far, round(a), T * (0.62 - 0.36 * (i / n)) * (0.85 + S.r() * 0.3), T * 0.16, life, 0.02 + far / R * 0.14, i)
	end
	fill(S, "dust", at, R * 0.7, 26, (X.blows().surface(at)), clamp(R * 0.13, 1.6, 4), { y = 0.6 })
	Fx.debris(at + UP, num(S, 10, 3), P.dark:Lerp(Color3.new(0.45, 0.4, 0.36), 0.6), R * 0.9, clamp(R * 0.05, 0.4, 1.6))
end
function HEART.holy(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	-- (a ring of light opens high over it and lets the light down)
	local high = max(T * 0.95, 9)
	for i = 0, 1 do
		hoop(S, { at = at + UP * (high + i * T * 0.12), r = function(k, t)
			return R * (0.34 + i * 0.12) * out3(t / 0.3) * (1 + k * 0.1)
		end, w = 0.8 - i * 0.3, n = 6, spin = if i == 0 then 0.6 else -0.9, span = if i == 0 then 1.02 else 0.55, thin = i == 1, life = life, a = RISE, c0 = P.hot, c1 = P.hue, le = 0.35, b = 2.6 })
	end
	if r == 0 then
		column(S, at, high * 0.9, R * 0.22, life * 0.8)
	end
	-- (long and short rays on the floor, by turns)
	local n = num(S, 12, 6)
	for i = 1, n do
		local d = round(i / n * 2 * pi)
		local g = at + UP * 0.13
		stroke(S, g + d * max(r, R * 0.16), g + d * R * (if i % 2 == 0 then 0.9 else 0.58), 0.8, 0.05, { t0 = 0.08, life = life * 0.85, le = 0.3, b = 2, c0 = P.hot, c1 = P.hue, grow = 0.2 })
	end
	fill(S, "motes", at, R * 0.8, 30, P.hot, clamp(R * 0.09, 1.2, 3), { t0 = 0.1, y = 1 })
end
function HEART.void(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	-- (a black sun: it swallows what is round it, then shuts)
	local size = clamp(R * 0.3, 3, 16)
	local mid = at + UP * (if r > 0 then size * 0.6 + 9 else size * 0.62 + T * 0.12)
	local hold = life * 0.62
	solid(S, { name = "UltOrb", shape = BALL, size = V(size, size, size) * 0.1, cf = F(mid), color = P.deep:Lerp(BLACK, 0.86), life = hold, f = function(p, k, t)
		local g = out3(t / 0.22) * (1 + sin(t * 20) * 0.02) * (if k > 0.8 then (1 - (k - 0.8) / 0.2) ^ 0.6 else 1)
		p.Size = V(size, size, size) * max(0.02, g)
		p.CFrame = F(mid)
		return 0
	end })
	for i = 0, 1 do
		hoop(S, { at = mid, normal = V(0.5 - i * 0.9, 1, 0.25 + i * 0.3), r = function(k, t)
			return size * (0.72 + i * 0.3) * out3(t / 0.25) * (if k > 0.8 then 1 - (k - 0.8) / 0.2 else 1)
		end, w = 0.9 - i * 0.35, n = 6, thin = true, span = 0.95, spin = 5 - i * 9, life = hold, a = { { 0, 0.5 }, { 0.1, 1 }, { 1, 0.9 } }, c0 = P.hue, c1 = if i == 0 then P.hot else P.accent, le = 0.45, b = 2.8 })
	end
	-- (what is drawn in to it, along the floor and up)
	for i = 1, num(S, 9, 4) do
		local a = i / num(S, 9, 4) * 2 * pi + S.r() * 0.4
		line(S, { t0 = 0.05 + S.r() * hold * 0.35, life = hold * 0.55, le = 0.3, b = 2, c0 = P.hue, c1 = P.deep, a = { { 0, 0 }, { 0.2, 1 }, { 0.9, 0.9 }, { 1, 0 } }, f = function(k)
			local far = R * 0.92 * (1 - k) ^ 1.3 + size * 0.4
			local b = a + k * 1.1
			local p0 = at + round(b) * far + UP * 0.3
			local p1 = p0:Lerp(mid, 0.45 + 0.3 * k)
			return p0, p1, 0.06, 0.8 * (1 - k * 0.5), -round(b) + side(round(b)) * 0.8, mid - p1, (p1 - p0).Magnitude * 0.36
		end })
	end
	-- (it shuts: one thin line across, and out)
	hoop(S, { at = mid, normal = UP, r = function(k)
		return size * 0.4 + R * 0.7 * out3(k)
	end, w = 0.7, n = 6, t0 = hold * 0.96, life = 0.4, c0 = P.hot, c1 = P.hue, le = 0.5, b = 3 })
end
function HEART.venom(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	stain(S, at + UP * 0.02, R * 0.62, P.hue:Lerp(P.deep, 0.35), 0.2, 0, life)
	-- (it is thrown up in a crown, and domes of it swell and burst)
	local n = num(S, 9, 4)
	for i = 1, n do
		local d = round(i / n * 2 * pi + S.num)
		local far = max(r, R * 0.2)
		line(S, { t0 = 0.02, life = 0.95, le = 0.12, b = 1.5, c0 = P.hue:Lerp(P.deep, 0.3), c1 = P.hue, f = function(k)
			local up = sin(clamp(k * 1.1, 0, 1) * pi)
			local p0 = at + d * far
			local p1 = p0 + d * R * 0.42 * out3(k) + UP * T * 0.62 * up
			return p0, p1, 0.95, 0.3, UP + d * 0.2, d - UP * (k * 2), (p1 - p0).Magnitude * 0.36
		end })
	end
	for i = 1, num(S, 7, 3) do
		local a, far = i * 2.4, max(r, R * 0.12) + R * 0.44 * S.r()
		local s = clamp(R * (0.09 + S.r() * 0.1), 1, 6)
		local wait = 0.15 + S.r() * life * 0.4
		solid(S, { shape = BALL, orb = s > 1.1, size = V(0.2, 0.2, 0.2), cf = F(at - UP * 4), color = P.hue:Lerp(P.hot, S.r() * 0.4), tr = 0.22, t0 = wait, life = 0.75, f = function(p, k)
			local g = s * out3(k * 1.2)
			p.Size = V(g, g * 0.86, g)
			p.CFrame = F(at + round(a) * far + UP * g * 0.12)
			return if k > 0.86 then 1 else 0.22
		end })
		Fx.later(wait + 0.62, function()
			if not S.over then
				Fx.emitAt("drips", at + round(a) * far + UP * s * 0.4, num(S, 8, 2), P.hue, clamp(s * 0.5, 1, 2.6))
			end
		end)
	end
	fill(S, "bubbles", at, R * 0.6, 24, P.hue, clamp(R * 0.1, 1.2, 3.4), { t0 = 0.2 })
end
function HEART.wind(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	-- (a funnel: narrow at its foot, wide at its top, always turning)
	local foot, wide = max(r, R * 0.08), max(r * 1.5, R * 0.46)
	local rings = num(S, 5, 3)
	for i = 1, rings do
		local q = (i - 0.5) / rings
		hoop(S, { at = function(_, t)
			return at + UP * (T * 1.25 * q * out3(t / 0.3) + 0.3) + V(sin(t * 3 + i), 0, cos(t * 3 + i)) * R * 0.03
		end, r = function(_, t)
			return (foot + (wide - foot) * q ^ 1.5) * out3(t / 0.25)
		end, w = 0.4 + q * 0.5, n = 4, least = 2, thin = true, span = 0.8, spin = 9 - i, t0 = i * 0.02, life = life * 0.85, a = RISE, c0 = P.hue, c1 = P.hot, le = 0.3, b = 1.9 })
	end
	twist(S, at, 3, foot, wide * 1.05, T * 1.25, 0.7, 0.9, { t0 = 0.05, life = life * 0.8, spin = 7, le = 0.25, b = 1.7, c0 = P.hue, c1 = P.hot, a = RISE })
	fill(S, "leaves", at, R * 0.5, 22, P.hot, clamp(R * 0.12, 1.4, 4), { t0 = 0.1, y = 1.5 })
	fill(S, "dust", at, R * 0.6, 14, (X.blows().surface(at)), clamp(R * 0.12, 1.5, 3.6), {})
end
function HEART.water(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	if r == 0 then
		column(S, at, T * 0.9, R * 0.24, life * 0.6, { le = 0.15 })
	end
	-- (a wave that stands all round and runs out: each part of it a crest that leans over)
	local n = num(S, 9, 5)
	local run = clamp(0.4 + R * 0.008, 0.45, 0.85)
	for i = 1, n do
		local a = i / n * 2 * pi
		for j = 0, if S.tier == "low" then 0 else 1 do
			line(S, { t0 = j * 0.05, life = run + 0.35, soft = j == 0, le = if j == 0 then 0.1 else 0.45, b = if j == 0 then 1.4 else 2.4, c0 = if j == 0 then P.hue:Lerp(P.deep, 0.25) else WHITE:Lerp(P.hot, 0.5), segs = 8, a = { { 0, 0.5 }, { 0.15, 1 }, { 0.7, 0.85 }, { 1, 0 } }, f = function(k, t)
				local far = max(r * 0.8, 2) + (R - max(r * 0.8, 2)) * out3(t / run)
				local h = T * 0.34 * sin(clamp(k * 1.05, 0.04, 1) * pi) ^ 0.6
				local half = pi / n * 1.1
				local p0, p1 = at + round(a - half) * far, at + round(a + half) * far
				local y = UP * h * (if j == 0 then 0.5 else 1.02)
				return p0 + y, p1 + y, if j == 0 then h * 1.7 else 0.55, if j == 0 then h * 1.7 else 0.55, side(round(a - half)), side(round(a + half)), 4 / 3 * math.tan(half / 2) * far
			end })
		end
	end
	fill(S, "drips", at, R * 0.6, 34, P.hot, clamp(R * 0.09, 1.2, 3), { y = T * 0.4 })
	fill(S, "mist", at, R * 0.7, 12, P.hot, clamp(R * 0.12, 1.6, 4), { t0 = 0.15 })
end
function HEART.life(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	-- (one great flower opening: petals laid out over the floor, their tips curling up)
	local n = num(S, 8, 5)
	for i = 1, n do
		local a = i / n * 2 * pi + S.num * 0.3
		local d = round(a)
		local from = at + d * r * 0.8 + UP * 0.4
		local L = R * 0.72 - r * 0.5
		line(S, { t0 = i % 2 * 0.06, life = life, soft = true, le = 0.18, b = 1.5, c0 = P.hue, c1 = if i % 2 == 0 then P.accent else P.hot, a = { { 0, 0.3 }, { 0.12, 1 }, { 0.75, 0.9 }, { 1, 0 } }, f = function(k, t)
			local g = out3(t / 0.5)
			local tip = from + d * L * (0.35 + 0.65 * g) + UP * T * (0.75 - 0.45 * g)
			return from, tip, R * 0.14, R * 0.34 * (0.6 + 0.4 * g) * (1 - k * 0.2), d * (0.3 + g) + UP * (1.2 - g), UP * 0.8 + d * 0.4, L * 0.36
		end })
		if S.tier ~= "low" then
			line(S, { t0 = i % 2 * 0.06, life = life, le = 0.3, b = 1.8, c0 = P.hot, c1 = P.accent, a = { { 0, 0.2 }, { 0.15, 0.9 }, { 0.75, 0.7 }, { 1, 0 } }, f = function(_, t)
				local g = out3(t / 0.5)
				local tip = from + d * L * (0.35 + 0.65 * g) * 1.02 + UP * T * (0.77 - 0.45 * g)
				return from, tip, 0.5, 0.08, d * (0.3 + g) + UP * (1.2 - g), UP * 0.8 + d * 0.4, L * 0.36
			end })
		end
	end
	if r == 0 then
		column(S, at, T * 0.7, R * 0.14, life * 0.7, { c0 = P.accent, c1 = P.hot })
	end
	fill(S, "leaves", at, R * 0.7, 26, P.accent, clamp(R * 0.1, 1.3, 3.4), { t0 = 0.15, y = 2 })
	fill(S, "motes", at, R * 0.7, 18, P.hot, clamp(R * 0.08, 1.2, 2.6), { t0 = 0.2 })
end
function HEART.mana(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	-- (figures stacked in the air, each turned against the one under it, and a hard light through them)
	local sides = { 3, 4, 6, 5 }
	local first = S.num % 4
	for i = 1, num(S, 3, 2) do
		local n = sides[(first + i) % 4 + 1]
		local far = max(r, R * (0.5 - i * 0.09))
		local y = T * (0.16 + 0.3 * i) + (if r > 0 then 4 else 0)
		for j = 1, n do
			line(S, { t0 = i * 0.05, life = life * 0.85, segs = 1, le = 0.35, b = 2.6, c0 = P.hue, c1 = P.hot, a = RISE, f = function(k, t)
				local g = out3(t / 0.25)
				local a0 = j / n * 2 * pi + t * (if i % 2 == 0 then 0.9 else -0.9)
				local mid = at + UP * y * g
				return mid + round(a0) * far * g, mid + round(a0 + 2 * pi / n) * far * g, 0.6 * (1 - k * 0.4), 0.6 * (1 - k * 0.4)
			end })
		end
	end
	if r == 0 then
		column(S, at, T * 1.2, R * 0.16, life * 0.7)
	end
	for i = 1, num(S, 6, 3) do
		local a = i / num(S, 6, 3) * 2 * pi
		MOTIF.mana(S, at + round(a) * max(r, R * 0.3), round(a), T * 0.5, T * 0.09, life * 0.9, 0.06 + i * 0.03, i)
	end
end
function HEART.physical(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	if P.arms == "stone" then
		HEART.earth(S, at, R, T, life)
	elseif P.arms == "arrow" then
		-- (one great arrow, and the air it came through; round somebody: a ring of them)
		local n = if r > 0 then num(S, 6, 3) else 1
		for i = 1, n do
			local d = round(i / n * 2 * pi + S.num)
			ARM.arrow(S, if r > 0 then at + d * r else at, d, T * (if r > 0 then 0.5 else 1.1), T * (if r > 0 then 0.1 else 0.2), life + 0.6, (i - 1) * 0.04, 3)
		end
		if r == 0 then
			column(S, at, T, clamp(R * 0.12, 2, 8), 0.4)
		end
		fill(S, "dust", at, R * 0.7, 20, (X.blows().surface(at)), clamp(R * 0.11, 1.5, 3.6), {})
		fill(S, "sparks", at, R * 0.4, 24, P.hot, clamp(R * 0.06, 1, 2.4), { y = 1 })
		return
	end
	-- (great cuts across all of it, one after another: the air first, the floor after)
	local n = num(S, 3 + S.num % 2, 2)
	for i = 1, n do
		local d = round(i / n * pi + S.num * 0.7)
		local t0 = (i - 1) * 0.07
		local g = at + UP * 0.14
		stroke(S, g - d * R * 0.95, g + d * R * 0.95, 0.95, 0.2, { t0 = t0, life = life, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.5), grow = 0.07, bow = 0.08, a = { { 0, 0.9 }, { 0.8, 0.8 }, { 1, 0 } } })
		stroke(S, g - d * R * 0.95 + UP * 0.03, g + d * R * 0.95 + UP * 0.03, 0.12, 0.8, { t0 = t0, life = life * 0.6, b = 3, le = 0.5, heat = function(k)
			return X.heat(P, 0.1 + k * 0.75)
		end, grow = 0.07, bow = 0.08 })
		-- (the blade's own path, standing over it)
		local lift = if r > 0 then 7 else T * 0.36
		line(S, { t0 = t0, life = 0.42, le = 0.35, b = 2.8, c0 = P.hue, c1 = P.hot, a = { { 0, 1 }, { 0.4, 0.9 }, { 1, 0 } }, f = function(k, t)
			local go = out3(t / 0.09)
			local p0, p1 = at - d * R * 0.8 + UP * 1.2, at + d * R * 0.8 * go + UP * (1.2 + lift * 0.2)
			return p0, p1, 0.05, 0.95 * (1 - k), d + UP * 1.6, d - UP * 1.6, R * 0.5 * go
		end })
	end
	fill(S, "dust", at, R * 0.7, 20, (X.blows().surface(at)), clamp(R * 0.11, 1.5, 3.6), {})
	fill(S, "sparks", at, R * 0.4, 24, P.hot, clamp(R * 0.06, 1, 2.4), { y = 1 })
end
function HEART.sound(S, at, R, T, life)
	local P, r = S.P, middle(S, R)
	-- (rings of it, one after another, each standing a little higher and going out)
	for i = 1, num(S, 4, 2) do
		hoop(S, { at = function(k)
			return at + UP * (0.4 + T * 0.36 * sin(k * pi) * (i / 4 + 0.3))
		end, r = function(k)
			return max(r, R * 0.1) + (R * 0.95 - max(r, R * 0.1)) * out3(k)
		end, w = 0.85 - i * 0.12, n = 6, t0 = (i - 1) * 0.14, life = 0.95, a = { { 0, 0.4 }, { 0.15, 1 }, { 0.6, 0.8 }, { 1, 0 } }, c0 = if i % 2 == 0 then P.accent else P.hue, c1 = P.hot, le = 0.35, b = 2.4 })
	end
	-- (and the string it came from, swinging)
	if r == 0 then
		for i = -1, 1 do
			line(S, { life = life * 0.7, le = 0.4, b = 2.6, c0 = P.hot, c1 = P.hue, segs = 12, a = RISE, f = function(k, t)
				local sway = sin(t * 26 + i) * R * 0.12 * (1 - k)
				return at, at + UP * T * 1.1, 0.5, 0.2, UP + V(sway, 0, i * sway * 0.5) * 0.3, UP - V(sway, 0, i * sway * 0.5) * 0.3, T * 0.5
			end })
		end
	end
	fill(S, "motes", at, R * 0.7, 22, P.accent, clamp(R * 0.08, 1.2, 2.8), { y = 1.5 })
end
HEART.blood = HEART.void
-- a rib cage closing over the middle, a lantern's light inside it
function HEART.grave(S, at, R, T, life)
	local r = middle(S, R)
	local n = num(S, 8, 4)
	local wide = max(r + 2, R * 0.34)
	for i = 1, n do
		local d = round(i / n * 2 * pi)
		MOTIF.grave(S, at + d * wide, d, T * (0.72 + 0.2 * (i % 2)), clamp(R * 0.09, 1.2, 4), life * 0.94, 0.04 + i * 0.025, i)
	end
	if r == 0 then
		column(S, at, T * 0.8, R * 0.14, life * 0.85)
	end
	for i = 0, 1 do
		hoop(S, { at = at + UP * 0.14, r = function(k, t)
			return R * (0.4 + i * 0.26) * out3(t / 0.25)
		end, w = 0.5, n = 6, thin = true, span = 0.62, spin = if i == 0 then 0.35 else -0.35, life = life, a = RISE, c0 = S.P.hue, c1 = S.P.hot, le = 0.3, b = 2 })
	end
	fill(S, "motes", at, R * 0.7, 26, S.P.hue, clamp(R * 0.08, 1.1, 2.6), { t0 = 0.1, y = 1 })
end

-- ══ where they stand ══
-- LAY[name](S, R, n) -> { { place (from the middle), way out, how high 0..1, when } }
local LAY: { [string]: (any, number, number) -> { any } } = {}
UltFx.LAY = LAY
function LAY.crown(S, R, n)
	local out = {}
	for i = 1, n do
		local d = S.way((i + (S.r() - 0.5) * 0.3) / n * 2 * pi)
		table.insert(out, { d * R * (0.9 + S.r() * 0.06), d, 0.75 + S.r() * 0.45, 0.2 + S.r() * 0.04 })
	end
	return out
end
function LAY.spokes(S, R, n)
	local out = {}
	local arms = if n <= 6 then 3 else 4 + S.num % 3
	local each = max(1, floor(n / arms + 0.5))
	for a = 1, arms do
		for j = 1, each do
			local far = (j + 0.35) / (each + 0.35)
			local d = S.way(a / arms * 2 * pi + S.num)
			table.insert(out, { d * R * 0.94 * far, d, 0.45 + 0.6 * far, 0.05 + far * 0.2 })
		end
	end
	return out
end
function LAY.spiral(S, R, n)
	local out = {}
	for i = 1, n do
		local q = i / n
		local a = q * (2.2 + S.num % 3 * 0.8) * pi + S.num
		local d = S.way(a)
		table.insert(out, { d * R * (0.25 + 0.69 * q), d, 0.4 + 0.65 * q, 0.03 + q * 0.34 })
	end
	return out
end
function LAY.steps(S, R, n)
	local out = {}
	local inner = max(3, floor(n * 0.38 + 0.5))
	for i = 1, n do
		local first = i <= inner
		local m, at = if first then inner else n - inner, if first then i else i - inner
		local d = S.way((at + (if first then 0 else 0.5)) / max(1, m) * 2 * pi + S.num)
		table.insert(out, { d * R * (if first then 0.5 else 0.93), d, if first then 0.55 else 1, if first then 0.08 else 0.24 })
	end
	return out
end
function LAY.scatter(S, R, n)
	local out = {}
	for i = 1, n do
		local d = S.way(i * 2.39996 + S.num)
		table.insert(out, { d * R * 0.93 * sqrt((i - 0.3) / n), d, 0.45 + S.r() * 0.7, 0.03 + S.r() * 0.36 })
	end
	return out
end
-- how a shape of move is laid out: the first is its own, the rest its cousins'
local WAYS: { [string]: { string } } = {
	nova = { "steps", "crown", "spokes" }, shockwave = { "crown", "steps", "spokes" }, eruption = { "spokes", "scatter", "steps" }, cataclysm = { "scatter", "steps", "spokes" },
	spikes = { "spokes", "crown", "scatter" }, meteor = { "crown", "spokes", "scatter" }, smite = { "scatter", "crown", "spiral" }, rain = { "scatter", "spiral" }, storm = { "scatter", "spiral" },
	implode = { "spiral", "crown" }, orbit = { "spiral", "crown", "steps" }, field = { "crown", "scatter", "spiral" }, pillar = { "crown", "spiral" }, leap = { "spokes", "crown", "steps" },
	dome = { "crown", "steps" }, aura = { "crown", "spiral" }, cone = { "spokes", "scatter" }, slash = { "spokes", "crown" }, legion = { "crown", "steps" },
}
local FROM_SKY = { meteor = true, smite = true, rain = true, storm = true, strike = true }

-- ══ what it leaves ══
-- LEFT[el](S, at, R, t0, life)
local LEFT: { [string]: (any, Vector3, number, number, number) -> () } = {}
UltFx.LEFT = LEFT
local function some(S: any, el: string, at: Vector3, R: number, n: number, h: number, w: number, t0: number, life: number)
	local big = 1.5 + clamp((R - 40) / 70, 0, 1) * 1.3
	for i = 1, num(S, n, 2) do
		local d = S.way(i * 2.4 + S.num * 1.7)
		MOTIF[el](S, at + d * R * (0.35 + 0.55 * S.r()), d, h * big * (0.7 + S.r() * 0.6), w * big * 0.86, life * (0.7 + S.r() * 0.3), t0 + S.r() * 0.25, i)
	end
end
function LEFT.fire(S, at, R, t0, life)
	stain(S, at, R * 0.9, S.P.deep:Lerp(BLACK, 0.78), 0.28, t0, life)
	cracks(S, at, R * 0.85, 5, t0, life, 0.8)
	some(S, "fire", at, R, 5, clamp(R * 0.09, 1.4, 4), clamp(R * 0.05, 0.8, 2), t0 + 0.3, life - 0.4)
	fill(S, "smoke", at, R * 0.6, 9, S.P.dark:Lerp(BLACK, 0.4), clamp(R * 0.13, 1.5, 4), { t0 = t0 + 0.4, y = 1 })
	fill(S, "embers", at, R * 0.8, 24, S.P.accent, clamp(R * 0.08, 1, 2.6), { t0 = t0 + 0.6 })
end
function LEFT.frost(S, at, R, t0, life)
	stain(S, at, R * 0.92, S.P.hot:Lerp(S.P.hue, 0.35), 0.3, t0, life)
	some(S, "frost", at, R, 5, clamp(R * 0.12, 1.5, 5), clamp(R * 0.035, 0.6, 1.6), t0, life)
	fill(S, "flakes", at, R * 0.8, 24, S.P.hot, clamp(R * 0.1, 1.2, 3), { t0 = t0 + 0.5, y = 3 })
end
function LEFT.lightning(S, at, R, t0, life)
	cracks(S, at, R * 0.9, 6, t0, life, 0.9)
	stain(S, at, R * 0.5, S.P.deep:Lerp(BLACK, 0.7), 0.45, t0, life)
	-- (it goes on jumping from crack to crack)
	for i = 1, num(S, 5, 2) do
		local d = S.way(i * 2.4)
		MOTIF.lightning(S, at + d * R * (0.3 + 0.55 * S.r()), d, clamp(R * 0.1, 1.6, 4), 0.8, 0.4, t0 + 0.3 + i / 5 * (life - 0.8), i)
	end
end
function LEFT.earth(S, at, R, t0, life)
	cracks(S, at, R * 0.92, 8, t0, life, 0.6)
	some(S, "earth", at, R, 5, clamp(R * 0.1, 1.4, 4), clamp(R * 0.04, 0.7, 1.8), t0, life)
	fill(S, "dust", at, R * 0.8, 14, (X.blows().surface(at)), clamp(R * 0.14, 1.8, 4), { t0 = t0 + 0.3 })
end
function LEFT.holy(S, at, R, t0, life)
	hoop(S, { at = at + UP * 0.12, r = R * 0.9, w = 0.45, n = 6, span = 0.7, thin = true, spin = 0.25, t0 = t0, life = life, a = RISE, c0 = S.P.hue, c1 = S.P.hot, le = 0.3, b = 1.8 })
	some(S, "holy", at, R * 0.9, 4, clamp(R * 0.13, 2.4, 6), clamp(R * 0.05, 0.9, 2.2), t0 + 0.2, life - 0.3)
	fill(S, "motes", at, R * 0.85, 28, S.P.hot, clamp(R * 0.08, 1.2, 2.6), { t0 = t0 + 0.3 })
end
function LEFT.void(S, at, R, t0, life)
	stain(S, at, R * 0.8, S.P.deep:Lerp(BLACK, 0.8), 0.18, t0, life)
	for i = 1, num(S, 7, 3) do
		local d = S.way(i * 2.4)
		local p = at + d * R * (0.25 + 0.6 * S.r())
		local h = clamp(R * 0.16, 2, 7) * (0.6 + S.r() * 0.7)
		line(S, { t0 = t0 + S.r() * 0.5, life = life - 0.5, le = 0.1, b = 1.3, c0 = S.P.deep, c1 = S.P.hue, a = { { 0, 0 }, { 0.25, 0.9 }, { 0.7, 0.8 }, { 1, 0 } }, f = function(k, t)
			local sway = side(d) * sin(t * 2.6 + i) * 0.7
			return p, p + UP * h * out3(k * 2) + sway, 0.75 * (1 - k * 0.6), 0.03, UP + sway * 0.5, UP - sway, h * 0.3
		end })
	end
	fill(S, "ash", at, R * 0.7, 22, S.P.hue, clamp(R * 0.08, 1.2, 3), { t0 = t0 + 0.3, y = 0.8 })
end
function LEFT.venom(S, at, R, t0, life)
	stain(S, at, R * 0.88, S.P.deep:Lerp(S.P.hue, 0.45), 0.3, t0, life)
	some(S, "venom", at, R, 4, clamp(R * 0.1, 1.6, 4), clamp(R * 0.04, 0.8, 1.6), t0 + 0.1, life - 0.2)
	fill(S, "bubbles", at, R * 0.7, 28, S.P.hue, clamp(R * 0.08, 1.2, 2.6), { t0 = t0 + 0.3 })
	fill(S, "mist", at, R * 0.7, 8, S.P.hue:Lerp(S.P.deep, 0.4), clamp(R * 0.12, 1.5, 3.6), { t0 = t0 + 0.4 })
end
function LEFT.wind(S, at, R, t0, life)
	for i = 1, num(S, 5, 2) do
		hoop(S, { at = at + UP * (0.2 + i * 0.1), r = function(k)
			return R * (0.3 + i * 0.12) * (1 + k * 0.15)
		end, w = 0.7, n = 3, least = 1, span = 0.42, thin = true, spin = 1.8 - i * 0.2, turn = i * 1.3, t0 = t0 + i * 0.06, life = life - i * 0.06, a = { { 0, 0 }, { 0.15, 0.8 }, { 0.6, 0.6 }, { 1, 0 } }, c0 = S.P.hue, c1 = S.P.hot, le = 0.25, b = 1.6 })
	end
	fill(S, "leaves", at, R * 0.8, 26, S.P.hot, clamp(R * 0.1, 1.3, 3.2), { t0 = t0 + 0.3, y = 2 })
	fill(S, "dust", at, R * 0.7, 10, (X.blows().surface(at)), clamp(R * 0.12, 1.5, 3.4), { t0 = t0 + 0.2 })
end
function LEFT.water(S, at, R, t0, life)
	stain(S, at, R * 0.9, S.P.hue:Lerp(S.P.deep, 0.35), 0.42, t0, life)
	for i = 1, num(S, 3, 1) do
		hoop(S, { at = at + UP * 0.12, r = function(k)
			return R * (0.15 + 0.7 * k) * (0.7 + i * 0.1)
		end, w = 0.4, n = 6, t0 = t0 + i * 0.35, life = life - i * 0.35, a = { { 0, 0 }, { 0.2, 0.9 }, { 1, 0 } }, c0 = S.P.hot, c1 = S.P.hue, le = 0.3, b = 1.7 })
	end
	fill(S, "drips", at, R * 0.7, 18, S.P.hot, clamp(R * 0.06, 1, 2.2), { t0 = t0 + 0.2, y = 4 })
end
function LEFT.life(S, at, R, t0, life)
	stain(S, at, R * 0.86, S.P.deep:Lerp(S.P.hue, 0.5), 0.5, t0, life)
	some(S, "life", at, R, 7, clamp(R * 0.1, 1.5, 4), clamp(R * 0.03, 0.6, 1.2), t0, life)
	fill(S, "leaves", at, R * 0.8, 18, S.P.accent, clamp(R * 0.08, 1.2, 2.6), { t0 = t0 + 0.4, y = 2 })
end
function LEFT.mana(S, at, R, t0, life)
	cracks(S, at, R * 0.7, 4, t0, life, 0.9)
	some(S, "mana", at, R, 5, clamp(R * 0.13, 1.8, 5), clamp(R * 0.03, 0.6, 1.3), t0, life)
	hoop(S, { at = at + UP * 0.12, r = R * 0.88, w = 0.4, n = 6, span = 0.8, spin = -0.3, t0 = t0, life = life, a = RISE, c0 = S.P.hue, c1 = S.P.hot, le = 0.3, b = 1.8 })
	fill(S, "motes", at, R * 0.8, 20, S.P.hot, clamp(R * 0.07, 1.1, 2.4), { t0 = t0 + 0.3 })
end
function LEFT.physical(S, at, R, t0, life)
	cracks(S, at, R * 0.88, 6, t0, life, 0.4)
	some(S, "physical", at, R, 5, clamp(R * 0.13, 2, 5.5), clamp(R * 0.045, 0.8, 1.8), t0, life)
	fill(S, "dust", at, R * 0.8, 14, (X.blows().surface(at)), clamp(R * 0.13, 1.7, 3.8), { t0 = t0 + 0.3 })
end
function LEFT.sound(S, at, R, t0, life)
	for i = 1, num(S, 4, 2) do
		hoop(S, { at = at + UP * 0.14, r = R * (0.22 + i * 0.18), w = function(_, t)
			return 0.25 + 0.4 * abs(sin(t * 5 - i))
		end, n = 6, span = 0.86, t0 = t0 + i * 0.05, life = life - i * 0.1, a = { { 0, 0 }, { 0.1, 0.9 }, { 1, 0 } }, c0 = if i % 2 == 0 then S.P.accent else S.P.hue, c1 = S.P.hot, le = 0.3, b = 1.8 })
	end
	some(S, "sound", at, R, 6, clamp(R * 0.1, 1.4, 3.6), 0.6, t0 + 0.1, life - 0.2)
	fill(S, "motes", at, R * 0.8, 18, S.P.accent, clamp(R * 0.07, 1.1, 2.4), { t0 = t0 + 0.3 })
end
LEFT.blood = LEFT.void
function LEFT.grave(S, at, R, t0, life)
	stain(S, at, R * 0.85, S.P.deep:Lerp(BLACK, 0.72), 0.24, t0, life)
	cracks(S, at, R * 0.8, 5, t0, life, 0.6)
	some(S, "grave", at, R, 5, clamp(R * 0.11, 1.6, 4.6), clamp(R * 0.05, 0.8, 1.8), t0 + 0.1, life - 0.2)
	fill(S, "motes", at, R * 0.7, 18, S.P.hue, clamp(R * 0.08, 1, 2.4), { t0 = t0 + 0.4, y = 0.8 })
end

-- ══ its sigil ══
-- FIG[el](n) -> strokes on a disc one wide: { a0, r0, a1, r1, bow }, the ones that matter first
local FIG: { [string]: (number) -> { any } } = {}
local function star(n: number, skip: number, r: number, turn: number?): { any }
	local out = {}
	for i = 1, n do
		table.insert(out, { (turn or 0) + i / n * 2 * pi, r, (turn or 0) + (i + skip) / n * 2 * pi, r, 0 })
	end
	return out
end
function FIG.fire(n)
	local out, m = {}, 5 + n % 3
	for i = 1, m do
		local a = i / m * 2 * pi
		table.insert(out, { a, 0.42, a + 0.42, 0.93, 0.34 })
		table.insert(out, { a + 0.42, 0.93, a + 0.62, 0.42, 0.2 })
	end
	return out
end
function FIG.frost(n)
	local out = {}
	for i = 1, 6 do
		local a = i / 6 * 2 * pi
		table.insert(out, { a, 0.06, a, 0.94, 0 })
	end
	for i = 1, 6 do
		local a, r = i / 6 * 2 * pi, 0.45 + n % 3 * 0.08
		table.insert(out, { a, r, a + 0.3, r + 0.26, 0 })
		table.insert(out, { a, r, a - 0.3, r + 0.26, 0 })
	end
	return out
end
function FIG.lightning(n)
	local out, m = {}, 4 + n % 3
	for i = 1, m do
		local a = i / m * 2 * pi
		table.insert(out, { a, 0.14, a + 0.36, 0.5, 0 })
		table.insert(out, { a + 0.36, 0.5, a - 0.04, 0.58, 0 })
		table.insert(out, { a - 0.04, 0.58, a + 0.22, 0.95, 0 })
	end
	return out
end
function FIG.earth(n)
	local out = star(4, 1, 0.94, n)
	for _, s in star(4, 1, 0.6, n + pi / 4) do
		table.insert(out, s)
	end
	for i = 1, 4 do
		table.insert(out, { n + i / 4 * 2 * pi, 0.6 * 0.71, n + i / 4 * 2 * pi, 0.94, 0 })
	end
	return out
end
function FIG.holy(n)
	local out, m = {}, 8 + n % 2 * 4
	for _, long in { true, false } do
		for i = 1, m do
			if (i % 2 == 0) == long then
				local a = i / m * 2 * pi
				table.insert(out, { a, if long then 0.24 else 0.5, a, if long then 0.95 else 0.78, 0 })
			end
		end
	end
	return out
end
function FIG.void(n)
	local out, m = {}, 3 + n % 3
	for i = 1, m do
		local a = i / m * 2 * pi
		table.insert(out, { a, 0.95, a + 0.9, 0.52, -0.3 })
		table.insert(out, { a + 0.9, 0.52, a + 2.1, 0.12, -0.34 })
	end
	return out
end
function FIG.venom(n)
	local out, m = {}, 5 + n % 2
	for i = 1, m do
		local a = i / m * 2 * pi
		table.insert(out, { a, 0.5, a + 0.66, 0.9, -0.42 })
		table.insert(out, { a + 0.66, 0.9, a + 0.44, 0.64, 0.2 })
	end
	return out
end
function FIG.wind(n)
	local out = {}
	for i = 1, 3 do
		local a = i / 3 * 2 * pi + n
		table.insert(out, { a, 0.22, a + 1.5, 0.62, 0.4 })
		table.insert(out, { a + 1.5, 0.62, a + 2.9, 0.92, 0.36 })
	end
	for i = 1, 3 do
		local a = i / 3 * 2 * pi + n + 0.6
		table.insert(out, { a, 0.4, a + 1.2, 0.8, 0.34 })
	end
	return out
end
function FIG.water(n)
	local out = {}
	for ring = 3, 1, -1 do
		local m = 2 + ring
		for i = 1, m do
			local a = i / m * 2 * pi + ring * 0.6 + n
			table.insert(out, { a, ring * 0.26, a + 2 * pi / m * 0.72, ring * 0.26 + 0.07, 0.34 })
		end
	end
	return out
end
function FIG.life(n)
	local out, m = {}, 5 + n % 3
	for i = 1, m do
		local a = i / m * 2 * pi
		table.insert(out, { a, 0.14, a, 0.93, 0.32 })
		table.insert(out, { a, 0.14, a, 0.93, -0.32 })
	end
	return out
end
function FIG.mana(n)
	local kind = n % 3
	if kind == 0 then
		local out = star(3, 1, 0.94, 0)
		for _, s in star(3, 1, 0.94, pi / 3) do
			table.insert(out, s)
		end
		return out
	elseif kind == 1 then
		return star(5, 2, 0.94, 0.3)
	end
	local out = star(4, 1, 0.94, 0)
	for _, s in star(4, 1, 0.94, pi / 4) do
		table.insert(out, s)
	end
	return out
end
function FIG.physical(n)
	local out = {}
	for i = -1, 1 do
		local off = i * 0.3
		local half = sqrt(0.9 - off * off)
		table.insert(out, { math.atan2(off, -half) + n, 0.95, math.atan2(off, half) + n, 0.95, 0.05 })
	end
	for i = -1, 1, 2 do
		table.insert(out, { n + pi / 2 + i * 0.4, 0.95, n - pi / 2 - i * 0.2, 0.95, -0.05 })
	end
	return out
end
function FIG.sound(n)
	local out = {}
	for ring = 3, 1, -1 do
		for i = 0, 1 do
			local a = i * pi + ring * 0.5 + n
			table.insert(out, { a, ring * 0.25 + 0.12, a + 1.1, ring * 0.25 + 0.12, 0.3 })
			table.insert(out, { a + 1.1, ring * 0.25 + 0.12, a + 2.2, ring * 0.25 + 0.12, 0.3 })
		end
	end
	return out
end
FIG.blood = FIG.void
-- (a spine, and its ribs to both sides)
function FIG.grave(n)
	local out = { { pi / 2, 0.92, -pi / 2, 0.92, 0 } }
	for i = -2, 2 do
		local y = i * 0.3
		local a, r = math.atan2(y, 0.02), abs(y) + 0.02
		for s = -1, 1, 2 do
			local x1, y1 = s * sqrt(max(0.05, 0.86 - y * y)), y - 0.16
			table.insert(out, { a, r, math.atan2(y1, x1), sqrt(x1 * x1 + y1 * y1), s * 0.2 })
		end
	end
	local _ = n
	return out
end
UltFx.FIG = FIG

local function sigil(S: any, at: Vector3, R: number, t: number, stay: number)
	local P = S.P
	local life = t + stay
	local g = at + UP * 0.13
	local close = { { 0, 0.9 }, { t / life, 1 }, { 1, 0 } }
	hoop(S, { at = g, r = R * 0.985, w = clamp(R * 0.02, 0.35, 0.8), n = 6, open = max(0.1, t * 0.6), life = life, a = close, c0 = P.hue, c1 = P.hot, le = 0.3, b = 1.8, spin = 0.35 })
	-- (a dark band under its edge, for a pale floor)
	hoop(S, { at = g - UP * 0.04, r = R * 0.97, w = clamp(R * 0.07, 0.9, 3), n = 6, soft = true, open = max(0.1, t * 0.6), life = life, a = { { 0, 0.4 }, { 0.3, 0.6 }, { 1, 0 } }, c0 = P.deep, le = 0, b = 1, spin = 0.35 })
	local figure = (FIG[P.element] or FIG.mana)(S.num)
	local spin = (if S.num % 2 == 0 then 1 else -1) * 0.5
	for i = 1, min(#figure, num(S, #figure, 5)) do
		local s = figure[i]
		local w = clamp(R * 0.026, 0.3, 0.9)
		line(S, { t0 = t * 0.12 + i / #figure * t * 0.4, life = life * 0.94 - t * 0.12 - i / #figure * t * 0.4, le = 0.3, b = 1.8, c0 = P.hue, c1 = P.hot, a = { { 0, 0.4 }, { 0.2, 1 }, { 0.7, 1 }, { 1, 0 } }, f = function(_, k)
			local turn = spin * (S.t)
			local p0, p1 = g + round(s[1] + turn) * s[2] * R, g + round(s[3] + turn) * s[4] * R
			local d = p1 - p0
			local e = p0:Lerp(p1, out3(k / max(0.06, t * 0.3)))
			local n = side(d) * (s[5] or 0)
			return p0, e, w, w * 0.35, d + n * 2.6, d - n * 2.6, if s[5] == 0 then 0 else (e - p0).Magnitude * 0.38
		end })
	end
	if R > 9 then
		hoop(S, { at = g, r = R * 0.62, w = 0.3, n = 6, least = 0, span = 0.7, open = max(0.1, t * 0.5), spin = -0.8, t0 = t * 0.2, life = life - t * 0.2, a = close, c0 = P.hot, c1 = P.hue, le = 0.35, b = 1.8 })
	end
end

-- ══ which move this is ══
local groups: { [string]: { n: number, t: number } } = {}
local SOFTLY = { holy = true, life = true, water = true, sound = true, wind = true }
local function look(I: any): any
	load()
	local P = H.look(I)
	P.shift = nil
	P.element = if MOTIF[P.element or ""] then P.element else I.el
	if not MOTIF[P.element or ""] then
		P.element = "mana"
	end
	P.num = H.number(tostring(I.def.id or "x"))
	P.arms = armsOf(I.def)
	if I.small then
		-- (all the beats of one cast share what one move may have)
		local id = tostring(I.def.id) .. tostring(I.model or "")
		local g = groups[id]
		if not g or os.clock() - g.t > 20 or os.clock() < g.t then
			g = { n = 0, t = os.clock() }
			groups[id] = g
		end
		g.t = os.clock()
		P.group = g
	end
	return P
end
local function sector(S: any, I: any)
	-- (S.way: an angle round the middle -> a way on the floor; a fan has all its ways ahead of it)
	S.dir = flat(I.dir)
	S.arc = nil
	local kind, _, half = UltFx.reach(I)
	if kind == "fan" then
		S.arc = half
		local mid = math.atan2(S.dir.Z, S.dir.X)
		S.way = function(a: number): Vector3
			local q = (a / (2 * pi)) % 1
			return round(mid + (q * 2 - 1) * half * 0.96)
		end
	else
		S.way = round
	end
end
function UltFx.reach(I: any): (string, number, number)
	local ab = I.def
	local kind = ab.kind
	local R = tonumber(ab.radius) or tonumber(ab.splash)
	if ab.play then
		return "disc", R or tonumber(ab.width) or 10, 0
	elseif kind == "beam" then
		return "lane", tonumber(ab.range) or I.range, (tonumber(ab.width) or 4) * 2
	elseif kind == "dash" then
		return "lane", tonumber(ab.range) or I.range, (tonumber(ab.width) or 4) * 2
	elseif kind == "aoe" and ab.arc then
		return "fan", tonumber(ab.range) or 10, math.acos(clamp(ab.arc, -1, 1))
	elseif kind == "aoe" then
		return "disc", R or tonumber(ab.range) or 10, 0
	end
	return "disc", R or (if kind == "strike" or kind == "projectile" then 9 elseif kind == "chain" then 7 else 10), 0
end
-- (is it one of ours: an ultimate, or a big ordinary move of a class that is ready)
local function ult(I: any): boolean
	if type(I) ~= "table" or type(I.def) ~= "table" then
		return false
	end
	local slot = I.def.slot or I.slot
	if slot == "G" or I.slot == "G" then
		return true
	end
	if (slot == "R" or slot == "T") and UltFx.READY[tostring(I.def.class)] then
		load()
		I.small = true
		return true
	end
	return false
end
local function feet(I: any, p: Vector3): Vector3
	return V(p.X, I.floor + 0.02, p.Z)
end
-- (is this move centred on the one who made it?)
local SELF = { heal = true, shield = true, buff = true, taunt = true }
local SELF_SHAPE = { nova = true, shockwave = true, aura = true, haste = true, dome = true, ward = true, renew = true, cleanse = true, taunt = true, motes = true, orbit = true, field = true }
local function own(I: any): boolean
	local ab = I.def
	return ab.center ~= "aim" and ab.center ~= "target" and ab.center ~= "front" and (SELF[ab.kind] or SELF_SHAPE[ab.shape or ""]) == true
end
-- for the tests: told of every beat drawn (what, where, how far it reaches)
UltFx.told = nil :: ((string, any, Vector3, number) -> ())?
local function tell(what: string, I: any, at: Vector3, r: number)
	if UltFx.told then
		UltFx.told(what, I, at, r)
	end
end

-- ══ 1. THE CALL ══
local called: { [any]: any } = {}
function UltFx.call(I: any, t: number)
	if not ult(I) then
		return
	end
	t = clamp(t, 0.1, 2)
	called[I.model or I.at] = { id = I.def.id, at = os.clock() + t }
	if I.small then
		Big.call(I, t)
		return
	end
	local P = look(I)
	local S = scene(P, t + 0.45, 0.5)
	sector(S, I)
	S.arc = nil
	local at = feet(I, I.at)
	if I.caster then
		S.go = function()
			local now = I.caster()
			return V(now.X - I.at.X, 0, now.Z - I.at.Z)
		end
	end
	local kind, a, b = UltFx.reach(I)
	local R = if kind == "disc" and own(I) then a elseif kind == "disc" then clamp(a, 5, 13) else clamp(b, 5, 13)
	if P.me then
		X.dim(P, 0.75, t + 0.25)
		-- (and the picture goes round to where you see it whole: client/FightCam)
		pcall(function()
			(require((script.Parent :: any).FightCam) :: any).ult(I.at, S.dir, if I.def.play then "play" else kind, t)
		end)
	end
	sigil(S, at, R, t, 0.32)
	tell("call", I, at, R)
	if kind == "lane" then
		-- (the way it will go, drawn along the floor)
		local d, n = S.dir, side(S.dir)
		for _, s in { -1, 1 } do
			stroke(S, at + n * s * b * 0.5 + d * 2 + UP * 0.12, at + n * s * b * 0.5 + d * a * 0.96 + UP * 0.12, 0.4, 0.12, { t0 = t * 0.25, life = t * 0.75 + 0.2, le = 0.3, b = 1.6, c0 = P.hue, c1 = P.hot, grow = t * 0.6, a = { { 0, 0.8 }, { 0.8, 0.8 }, { 1, 0 } } })
		end
	end
	-- lit from below: a light at the feet, and thin lines going up behind them
	Fx.light(at + UP * 0.8, P.hot, 3.4, 9, 20, t + 0.2)
	for i = 1, num(S, 7, 3) do
		local a0 = i / num(S, 7, 3) * 2 * pi + S.num
		local r = 2.6 + (i % 3) * 0.7
		line(S, { t0 = t * (0.1 + 0.5 * S.r()), life = t * 0.55 + 0.15, le = 0.55, b = 2.4, c0 = P.hot, c1 = P.hue, a = { { 0, 0 }, { 0.3, 0.8 }, { 1, 0 } }, f = function(k)
			local p = at + round(a0 + k * 0.6) * r
			return p + UP * (0.2 + k * 2.2), p + UP * (1.4 + k * 6), 0.24, 0.03
		end })
	end
	-- what lies about lifts off the floor, hangs, and drops as it goes off
	local far = clamp(R * 0.75, 5, 16)
	if SOFTLY[P.element] then
		fill(S, if P.element == "life" then "leaves" elseif P.element == "water" then "drips" else "motes", at, far, 22, P.hot, 1.5, { spots = 4 })
	end
	local stone, mat = X.blows().surface(at)
	for i = 1, num(S, if SOFTLY[P.element] then 5 else 12, 3) do
		local a0, r = i * 2.4 + S.num, 3.6 + (far - 3.6) * sqrt(S.r())
		local s = 0.35 + S.r() * 0.75
		local p0 = at + round(a0) * r
		local h, turn = 1.4 + S.r() * 4.2, V(S.r() - 0.5, S.r() - 0.5, S.r() - 0.5) * 5
		local tone = stone:Lerp(BLACK, S.r() * 0.3)
		local wait = t * 0.35 * S.r()
		local whole = t + 0.35 - wait
		solid(S, { name = "UltLoose", gem = "boulder", shape = if i % 2 == 0 then CORNER else WEDGE, size = V(s, s * 0.8, s), cf = F(p0 - UP), color = tone:Lerp(P.hue, 0.18), mat = mat, t0 = wait, life = whole, f = function(p, _, now)
			local up = out3(now / max(0.15, t - wait))
			local drop = clamp((now - (t - wait)) / 0.3, 0, 1)
			p.CFrame = F(p0 + UP * (h * up * (1 - drop * drop) + s * 0.2)) * A(turn.X * now, turn.Y * now, turn.Z * now)
			return drop * drop * 0.9
		end })
	end
end
local function wasCalled(I: any): boolean
	local c = called[I.model or I.at]
	return c ~= nil and c.id == I.def.id and os.clock() - c.at < (if I.small then 5 else 1.5)
end

-- ══ 2. THE LANDING, and 3. WHAT IT LEAVES ══
local function after(I: any): number
	return 1.5 + clamp(I.tier, 1, 6) * 0.2
end
local function kick(P: any, at: Vector3, k: number)
	if P.me then
		Fx.shake(0.3 * k)
		pcall(function()
			(require((script.Parent :: any).FightCam) :: any).struck()
		end)
	else
		Fx.shakeAt(at, 0.3 * k, UltFx.SHAKE)
	end
end
local function tall(R: number): number
	return clamp(R * 0.75, 6, 46)
end
-- something of the element coming down out of the sky, onto `at` at t0
local function fallOn(S: any, at: Vector3, R: number, t0: number)
	local P = S.P
	local from = at + UP * 70 - S.dir * 18
	local time = max(0.06, min(0.3, t0))
	line(S, { t0 = t0 - time, life = time + 0.16, soft = true, le = 0.3, b = 2.2, c0 = P.hot, c1 = P.hue, a = { { 0, 0.8 }, { 0.7, 1 }, { 1, 0 } }, f = function(_, t)
		local k = clamp(t / time, 0, 1)
		local head = from:Lerp(at, k * k)
		return head, head:Lerp(from, 0.5 * (1 - k * 0.4)), clamp(R * 0.24, 2, 9), 0.4
	end })
	line(S, { t0 = t0 - time, life = time + 0.1, le = 0.7, b = 3.4, c0 = WHITE:Lerp(P.hot, 0.5), c1 = P.hot, a = { { 0, 1 }, { 0.8, 1 }, { 1, 0 } }, f = function(_, t)
		local k = clamp(t / time, 0, 1)
		local head = from:Lerp(at, k * k)
		return head, head:Lerp(from, 0.3), 0.95, 0.05
	end })
end
-- the motifs of one element, R wide, n of them, the way this move lays them out
local function grow(S: any, I: any, at: Vector3, R: number, n: number, life: number, k: number)
	local el = S.P.element
	local ways = WAYS[I.def.shape or ""] or { "crown", "spokes", "spiral", "steps", "scatter" }
	local lay = LAY[ways[S.num % #ways + 1]]
	local top = clamp(1.6 + R * 0.34, 3.4, 34) * k
	for i, p in lay(S, R, num(S, n + S.num % 4, 5)) do
		local h = top * p[3]
		MOTIF[el](S, at + p[1], p[2], h, clamp(h * 0.26, 0.7, 8), life * (0.8 + S.r() * 0.2), p[4], i)
	end
end
-- the whole of it, on a disc (or a fan)
local function burst(I: any, at: Vector3, R: number, o: any?)
	o = o or {}
	if I.small then
		Big.burst(I, at, R, o)
		return
	end
	local P = look(I)
	local rest = after(I)
	local life = 1.5
	local lead = if o.sky then 0.28 else 0
	local S = scene(P, lead + 0.45 + rest + 0.5)
	sector(S, I)
	if not o.fan then
		S.arc, S.way = nil, round
	end
	S.hollow = o.self
	if o.sky then
		fallOn(S, at, R, lead)
	end
	local function land()
		tell("land", I, at, R)
		front(S, at, R)
		HEART[P.element](S, if S.arc then at + S.dir * R * 0.45 else at, if S.arc then R * 0.5 else R, tall(R), life)
		grow(S, I, at, R, 14, life + 0.4, 1)
		Fx.light(at + UP * 3, P.hot, 5, R * 0.7, min(60, R * 1.5), 0.6)
		kick(P, at, 1)
	end
	if lead > 0 then
		Fx.later(lead, land)
	else
		land()
	end
	Fx.later(lead + 0.45, function()
		tell("left", I, at, R)
		LEFT[P.element](S, at, R, 0, rest + 0.4)
	end)
end
-- it stands for as long as it works: an edge at its true reach, its shapes round it, and its middle
local function stand(I: any, at: Vector3, R: number, seconds: number, o: any?)
	o = o or {}
	if I.small then
		Big.stand(I, at, R, seconds, o)
		return
	end
	local P = look(I)
	local rest = 1.5 + clamp(I.tier, 1, 6) * 0.1
	local T = clamp(seconds, 0.8, 14)
	local S = scene(P, T + rest + 0.2)
	sector(S, I)
	S.arc, S.way = nil, round
	S.hollow = o.self
	if o.follow and I.caster then
		S.go = function()
			local now = I.caster()
			return V(now.X - at.X, 0, now.Z - at.Z)
		end
	end
	tell("land", I, at, R)
	front(S, at, R, { stay = 0.2 })
	HEART[P.element](S, at, R, tall(R) * 0.8, min(1.6, T))
	kick(P, at, 0.7)
	-- (its edge, exactly: what is inside it is in it)
	local open = { { 0, 0 }, { min(0.5, 0.25 / T), 0.95 }, { 1 - min(0.4, 0.4 / T), 0.85 }, { 1, 0 } }
	hoop(S, { at = at + UP * 0.15, r = R * 0.985, w = clamp(R * 0.02, 0.4, 0.8), n = 6, span = 0.9, spin = 0.22, t0 = 0.2, life = T - 0.2, a = open, c0 = P.hue, c1 = P.hot, le = 0.3, b = 1.9 })
	hoop(S, { at = at + UP * 0.1, r = R * 0.965, w = clamp(R * 0.08, 1, 3.4), n = 6, soft = true, span = 1.08, t0 = 0.2, life = T - 0.2, a = { { 0, 0 }, { 0.1, 0.55 }, { 0.9, 0.5 }, { 1, 0 } }, c0 = P.deep, le = 0, b = 1 })
	hoop(S, { at = at + UP * 0.13, r = R * 0.6, w = 0.4, n = 6, least = 0, thin = true, span = 0.6, spin = -0.5, t0 = 0.3, life = T - 0.3, a = open, c0 = P.hot, c1 = P.hue, le = 0.3, b = 1.7 })
	-- (its shapes come up again and again, somewhere else each time, low enough to see over)
	local every, i = clamp(T / 5, 0.7, 1.5), 0
	local function again()
		if S.over or S.t > T - 0.5 then
			return
		end
		i += 1
		S.num = P.num + i
		grow(S, I, at, R, 9, min(every * 1.4, T - S.t + 0.2), 0.62)
		if i % 2 == 0 then
			front(S, at, R, { stay = 0.15, light = true, slow = 1.6 })
		end
		Fx.later(every, again)
	end
	Fx.later(0.25, again)
	Fx.later(T, function()
		tell("left", I, at, R)
		LEFT[P.element](S, at, R, 0, rest)
	end)
end

-- ── a lane: a column with an edge, and the element all along it ──
local LANE: { [string]: string } = {
	fire = "rows", frost = "rows", earth = "rows", physical = "rows", venom = "rows", holy = "rows",
	grave = "rows", lightning = "coil", wind = "coil", life = "coil", water = "coil", void = "gates", sound = "gates", mana = "gates",
}
local function lane(I: any, from: Vector3, d: Vector3, L: number, W: number, o: any?): any
	o = o or {}
	if I.small then
		return Big.lane(I, from, d, L, W, o)
	end
	local P = look(I)
	local rest = after(I)
	local el, run = P.element, clamp(o.run or L * 0.0022, 0.08, 3)
	local hold = (o.hold or if o.quick then 0.5 else 0.85) + (if o.run then run else 0)
	local S = scene(P, hold + 0.4 + rest + 0.2, o.share)
	sector(S, I)
	S.arc, S.way, S.dir = nil, round, d
	local n = side(d)
	local g = from + UP * 0.13
	local mid = from + UP * clamp(W * 0.32, 2.4, 6)
	local far = from + d * L
	-- (which way it points now: a beam you steer turns with you, a wheel goes once round)
	local way, base = d, mid
	if o.steer then
		local was = -1
		way = nil :: any
		S.turn = function(t: number)
			if was ~= S.t then
				was = S.t
				local root = I.model and I.model:FindFirstChild("HumanoidRootPart")
				way = if o.wheel then V(d.X * cos(t / hold * 2 * pi) - d.Z * sin(t / hold * 2 * pi), 0, d.X * sin(t / hold * 2 * pi) + d.Z * cos(t / hold * 2 * pi)) elseif root then flat(root.CFrame.LookVector) else d
				base = (if root then V(root.Position.X, mid.Y, root.Position.Z) else mid)
			end
			return way
		end
		way = d
	end
	local function aim(t: number): Vector3
		return if S.turn then S.turn(t) else d
	end
	local function ease(t: number): number
		return if o.run then clamp(t / run, 0, 1) else out3(t / run)
	end
	tell("land", I, far, L)
	-- the column: a dark skin, its colour, and a hard white middle that is soon gone
	-- (it opens out of your hands: thin in front of you and wide from there on. One that began at your back lay between
	-- you and the camera, and the whole of it went see-through a quarter of a second after it came)
	local lead, slim = min(6, L * 0.3), min(W * 0.3, 3.4)
	local function reach(w: Vector3, to: number): Vector3
		return base + w * max(lead + 1, to)
	end
	local dark = el == "void"
	if o.wall then
		-- (one that stands: a low curtain of it, from end to end)
		for i = 0, 1 do
			line(S, { life = hold, soft = true, le = if i == 0 then 0.1 else 0.4, b = if i == 0 then 1.2 else 2, c0 = if i == 0 then P.deep:Lerp(P.hue, 0.5) else P.hot, c1 = P.hue, a = { { 0, 0.5 }, { min(0.4, 0.2 / hold), 0.7 }, { 0.8, 0.6 }, { 1, 0 } }, f = function(_, t)
				local e = ease(t)
				return mid - d * L * 0.06, mid + d * L * 1.06 * e, W * (1.3 - i * 0.7), W * (1.3 - i * 0.7)
			end })
		end
	else
		line(S, { life = hold, soft = true, le = 0, b = 1, c0 = P.deep, a = { { 0, 0.7 }, { 0.6, 0.6 }, { 1, 0 } }, f = function(k, t)
			local e, w = ease(t), aim(t)
			return base + w * lead, reach(w, L * 1.1 * e), slim * 1.35 * (1 - k * k * 0.7), W * 1.5 * (1 - k * k * 0.7)
		end })
		line(S, { life = hold, soft = true, le = 0.3, b = 2, c0 = P.hot:Lerp(P.hue, 0.6), c1 = P.hue, a = { { 0, 1 }, { 0.6, 0.95 }, { 1, 0 } }, f = function(k, t)
			local e, w = ease(t), aim(t)
			return base + w * lead, reach(w, L * 1.08 * e), slim * (1 + sin(t * 30) * 0.08) * (1 - k * k * 0.8), W * 1.12 * (1 + sin(t * 30) * 0.04) * (1 - k * k * 0.8)
		end })
		line(S, { life = hold * 0.8, soft = true, le = if dark then 0 else 0.8, b = if dark then 1 else 3.4, c0 = if dark then BLACK else WHITE:Lerp(P.hot, 0.45), c1 = if dark then P.deep:Lerp(BLACK, 0.7) else P.hot, z = 0.3, a = { { 0, 1 }, { 0.5, 0.9 }, { 1, 0 } }, f = function(k, t)
			local e, w = ease(t), aim(t)
			return base + w * lead, reach(w, L * 1.05 * e), slim * 0.6 * (1 - k * 0.8), W * 0.42 * (1 - k * 0.8)
		end })
		-- (from your hands to where it opens)
		line(S, { life = hold * 0.8, soft = true, le = if dark then 0 else 0.8, b = if dark then 1 else 3, c0 = if dark then P.deep else WHITE:Lerp(P.hot, 0.5), c1 = P.hue, a = { { 0, 1 }, { 0.5, 0.9 }, { 1, 0 } }, f = function(k, t)
			local w = aim(t)
			return base + w * 1.4, base + w * (lead + 0.6), 0.8 * (1 - k * 0.6), slim * 1.1 * (1 - k * 0.7)
		end })
		-- (and its two edges, bright and thin: where it ends to either side)
		for _, s in { -1, 1 } do
			line(S, { life = hold, le = 0.5, b = 3, segs = 1, c0 = P.hot, c1 = P.hue, a = { { 0, 1 }, { 0.7, 0.9 }, { 1, 0 } }, f = function(k, t)
				local e, w = ease(t), aim(t)
				local off = side(w) * s * W * 0.46 * (1 - k * k * 0.6)
				return base + w * lead + side(w) * s * slim * 0.5, reach(w, L * e) + off, 0.25, 0.7 * (1 - k * 0.6)
			end })
		end
	end
	if S.turn then
		-- (it goes where you look: how far it reaches is drawn round you, what grows is what it has passed)
		hoop(S, { at = from + UP * 0.14, r = L, w = 0.6, n = 8, least = 4, span = 0.7, life = hold, c0 = P.hue, c1 = P.hot, le = 0.3, b = 1.8 })
		local every = clamp(hold / 7, 0.14, 0.4)
		for i = 1, num(S, 7, 3) do
			Fx.later(i * every, function()
				if not S.over then
					local w = aim(S.t)
					local p = V(base.X, g.Y, base.Z)
					for j = 1, num(S, 3, 1) do
						MOTIF[el](S, p + w * L * (0.2 + 0.26 * j), side(w), clamp(W * 0.6, 2, 7), clamp(W * 0.16, 0.6, 2), 1.1, 0, i + j)
					end
				end
			end)
		end
		kick(P, from, 0.7)
		Fx.later(hold * 0.75, function()
			if not S.over then
				tell("left", I, from, L)
				LEFT[el](S, V(base.X, from.Y, base.Z) + aim(S.t) * L * 0.5, min(L * 0.5, W * 2.4), 0, rest)
			end
		end)
		return S
	end
	-- the floor along both sides: its true width, and it stays
	for _, s in { -1, 1 } do
		stroke(S, g + n * s * W * 0.5, g + n * s * W * 0.5 + d * L, 0.55, 0.55, { life = hold + 0.4, le = 0.3, b = 2.2, c0 = P.hot, c1 = P.hue, grow = run, a = { { 0, 1 }, { 0.6, 0.9 }, { 1, 0 } } })
		stroke(S, g + n * s * W * 0.5 - UP * 0.04, g + n * s * W * 0.5 + d * L - UP * 0.04, W * 0.1, W * 0.24, { life = hold + 0.4, soft = true, le = 0, b = 1, c0 = P.deep, grow = run, a = { { 0, 0.7 }, { 1, 0 } } })
	end
	-- the element, all the way along
	local kind = LANE[el] or "rows"
	local m = num(S, if o.quick then 6 else 9, 4)
	if kind == "rows" then
		for i = 1, m do
			local sides: { number } = if S.tier == "low" then { i % 2 * 2 - 1 } else { -1, 1 }
			for _, s in sides do
				local q = (i - 0.4) / m
				local h = clamp(W * (0.4 + 0.5 * q), 2, 13) * (0.8 + S.r() * 0.4)
				MOTIF[el](S, from + d * L * q + n * s * W * (0.44 + S.r() * 0.08), (n * s + d * 0.4).Unit, h, clamp(h * 0.24, 0.5, 2.6), max(1.3, hold), 0.03 + q * max(0.3, if o.run then run else 0), i)
			end
		end
	elseif kind == "coil" then
		for c = 1, if S.tier == "low" then 1 else 2 do
			for i = 1, m do
				local q0, q1 = (i - 1) / m, i / m
				local turn = c * pi + (if el == "life" then 0 else 1) * S.num
				line(S, { t0 = q0 * run, life = hold + 0.15 - q0 * run, segs = if el == "lightning" then 1 else 8, le = if el == "life" then 0.08 else 0.4, b = if el == "life" then 1.3 else 2.6, c0 = if el == "life" then P.deep:Lerp(P.hue, 0.5) else P.hot, c1 = if c == 1 then P.hue else P.accent, a = { { 0, 0.6 }, { 0.1, 1 }, { 0.7, 0.9 }, { 1, 0 } }, f = function(k, t)
					local function on(q: number): (Vector3, Vector3)
						local a = turn + q * L * 0.16 + t * (if el == "life" then 1 else 7)
						local r = W * (0.52 + 0.12 * q)
						if el == "lightning" then
							local s = dice(S.num + floor(q * m + 0.5) * 97 + floor(t * 12) * 31 + c)
							r *= 0.5 + s() * 0.8
							a += s() * 1.5
						end
						return mid + d * L * q + (n * cos(a) + UP * sin(a) * 0.8) * r, d * 1.2 + (n * -sin(a) + UP * cos(a) * 0.8) * W * 0.1
					end
					local p0, d0 = on(q0)
					local p1, d1 = on(q1)
					local w = min(0.95, 0.3 + W * 0.05) * (1 - k * 0.5)
					return p0, p1, w, w, d0, d1, if el == "lightning" then 0 else (p1 - p0).Magnitude * 0.36
				end })
			end
		end
		for i = 1, num(S, 6, 2) do
			local q = (i - 0.3) / num(S, 6, 2)
			local s = if i % 2 == 0 then 1 else -1
			MOTIF[el](S, from + d * L * q + n * s * W * 0.5, n * s, clamp(W * 0.5, 2, 8), clamp(W * 0.12, 0.5, 2), 1.2, 0.05 + q * 0.25, i)
		end
	else
		-- (frames it goes through, each wider, each a beat after the last)
		for i = 1, num(S, 5, 3) do
			local q = (i - 0.4) / num(S, 5, 3)
			local at = mid + d * L * q
			local t0 = 0.02 + q * max(0.22, if o.run then run else 0)
			if el == "mana" then
				local sides = 3 + (S.num + i) % 4
				for j = 1, sides do
					line(S, { t0 = t0, life = max(0.5, hold - t0), segs = 1, le = 0.35, b = 2.6, c0 = P.hue, c1 = P.hot, a = RISE, f = function(k, t)
						local r = W * (0.62 + 0.2 * q) * out3(t / 0.12) * (1 + k * 0.25)
						local a0 = j / sides * 2 * pi + t * (if i % 2 == 0 then 1.6 else -1.6)
						local a1 = a0 + 2 * pi / sides
						return at + (n * cos(a0) + UP * sin(a0)) * r, at + (n * cos(a1) + UP * sin(a1)) * r, 0.55 * (1 - k * 0.5), 0.55 * (1 - k * 0.5)
					end })
				end
			else
				hoop(S, { at = at, normal = d, r = function(k, t)
					return if el == "void" then W * 1.1 * (1 - 0.6 * k) * out3(t / 0.1) else W * (0.45 + 0.5 * out3(k)) * (0.8 + 0.4 * q)
				end, w = 0.75, n = 5, thin = el == "void", span = if el == "void" then 0.9 else 1.02, spin = if el == "void" then 6 else 0, t0 = t0, life = max(0.5, hold - t0), a = RISE, c0 = P.hue, c1 = if i % 2 == 0 then P.accent else P.hot, le = 0.35, b = 2.6 })
			end
		end
		for i = 1, num(S, 6, 2) do
			local q = (i - 0.3) / num(S, 6, 2)
			local s = if i % 2 == 0 then 1 else -1
			MOTIF[el](S, from + d * L * q + n * s * W * 0.52, n * s, clamp(W * 0.5, 2, 9), clamp(W * 0.12, 0.5, 2), 1.3, 0.05 + q * 0.25, i)
		end
	end
	-- where it ends: a ring standing across it, thrown wide
	hoop(S, { at = mid + d * L, normal = d, r = function(k)
		return W * (0.3 + 0.75 * out3(k * 1.3))
	end, w = 0.8, n = 6, t0 = run, life = 0.6, c0 = P.hot, c1 = P.hue, le = 0.4, b = 2.8 })
	kick(P, from, if o.quick then 0.6 else 1)
	Fx.light(mid + d * 4, P.hot, 5, 14, 34, 0.5)
	Fx.later(max(0.5, hold * 0.8), function()
		if S.over then
			return
		end
		tell("left", I, far, L)
		-- (what is left is a road of it: the same marks, one after another along the way)
		local spots = num(S, 3, 2)
		for i = 1, spots do
			local p = from + d * L * (i - 0.5) / spots
			stain(S, p, min(W * 0.8, L / spots * 0.6), (if el == "frost" then P.hot elseif el == "water" or el == "venom" or el == "life" then P.hue else P.deep:Lerp(BLACK, 0.7)), 0.4, i * 0.04, rest + 0.5)
		end
		stroke(S, g, g + d * L * 0.98, 0.95, 0.25, { life = rest + 0.6, le = 0, b = 1, c0 = P.dark:Lerp(BLACK, 0.5), grow = 0.12, bow = 0.03, a = { { 0, 0.85 }, { 0.7, 0.8 }, { 1, 0 } } })
		stroke(S, g + UP * 0.03, g + d * L * 0.9 + UP * 0.03, 0.4, 0.06, { life = rest * 0.8, le = 0.6, b = 2.8, grow = 0.12, bow = 0.03, heat = function(k)
			return X.heat(P, 0.15 + k * 0.7)
		end })
		for i = 1, num(S, 6, 2) do
			local q = (i - 0.4) / num(S, 6, 2)
			local s = if i % 2 == 0 then 1 else -1
			MOTIF[el](S, from + d * L * q + n * s * W * 0.3 * S.r(), (n * s + d).Unit, clamp(W * 0.3, 1.3, 4), clamp(W * 0.08, 0.5, 1.4), rest, S.r() * 0.3, i)
		end
		for i = 1, 3 do
			fill(S, if el == "fire" then "embers" elseif el == "frost" then "flakes" elseif el == "venom" then "bubbles" elseif el == "life" or el == "wind" then "leaves" elseif el == "earth" or el == "physical" then "dust" elseif el == "water" then "drips" else "motes", from + d * L * (i - 0.5) / 3, W * 0.6, 10, if el == "earth" or el == "physical" then (X.blows().surface(from)) else P.hot, clamp(W * 0.12, 1.2, 3), { t0 = i * 0.1, spots = 2, y = 1 })
		end
	end)
	return S
end

-- ══ which of them a move is ══
local last: { [any]: { t: number, r: number } } = setmetatable({}, { __mode = "k" }) :: any
local function who(I: any): any
	return I.model or tostring(I.def.id)
end
-- (is the whole of it due now, or did it only just come? One a good deal wider than the last always is)
local function due(I: any, gap: number?, r: number?): boolean
	local id, now = who(I), os.clock()
	local was = last[id]
	if was and now - was.t < (gap or 1.3) and now >= was.t and not (r and r > was.r * 1.2) then
		return false
	end
	last[id] = { t = now, r = r or 0 }
	return true
end
-- one that follows close on another: its edge and a few of its shapes, no more
local function again(I: any, at: Vector3, R: number, k: number?)
	if I.small then
		Big.again(I, at, R, k)
		return
	end
	local P = look(I)
	local S = scene(P, 1.7, 0.34)
	sector(S, I)
	S.arc, S.way = nil, round
	tell("land", I, at, R)
	front(S, at, R, { stay = 0.35 })
	grow(S, I, at, R, 6, 1.2, 0.8)
	kick(P, at, 0.35 * min(1, k or 1))
end
local function full(I: any, at: Vector3, R: number, o: any?, gap: number?)
	if due(I, gap, R) then
		burst(I, at, R, o)
	else
		again(I, at, R)
	end
end
local function near(I: any, at: Vector3): boolean
	return (feet(I, at) - feet(I, I.at)).Magnitude < 4
end
-- a road from one place to another: a short, quick lane
local function road(I: any, a: Vector3, b: Vector3, W: number, opts: any?)
	local o: any = opts or {}
	local from, to = feet(I, a), feet(I, b)
	local d = to - from
	if d.Magnitude < 1 then
		return
	end
	o.quick = o.quick ~= false
	o.share = o.share or (if due(I, 0.9) then 0.8 else 0.4)
	lane(I, from, d.Unit, d.Magnitude, max(3, W), o)
end
-- something of it holding two together: a cord that shivers, and a knot of light at each end
local function link(I: any, a: Vector3, b: Vector3, seconds: number, share: number?)
	if I.small then
		Big.link(I, a, b, seconds, share)
		return
	end
	local P = look(I)
	local rest = 1.5
	local S = scene(P, seconds + rest + 0.2, share or 0.3)
	sector(S, I)
	S.arc, S.way = nil, round
	local d = b - a
	local L = max(1, d.Magnitude)
	local n = side(flat(d))
	tell("land", I, feet(I, b), 5)
	line(S, { life = seconds, soft = true, le = 0.25, b = 1.8, c0 = P.hue, c1 = P.hot, a = { { 0, 1 }, { 0.6, 0.85 }, { 1, 0 } }, f = function(k, t)
		return a - d * 0.05, a + d * 1.05 * out3(t / 0.1), 2.6 * (1 - k * 0.5), 2.6 * (1 - k * 0.5)
	end })
	for i = 0, 1 do
		line(S, { life = seconds, segs = 12, le = 0.4, b = 2.8, c0 = if i == 0 then P.hot else P.accent, c1 = P.hue, a = { { 0, 1 }, { 0.7, 0.9 }, { 1, 0 } }, f = function(_, t)
			local sway = (n * sin(t * 13 + i * pi) + UP * cos(t * 10 + i * pi)) * min(4, L * 0.12)
			return a, a + d * out3(t / 0.1), 0.65, 0.4, d.Unit * L + sway * 2, d.Unit * L - sway * 2, L * 0.3
		end })
	end
	for _, p in { a, b } do
		hoop(S, { at = feet(I, p) + UP * 0.14, r = function(_, t)
			return 1 + 4 * out3(t / 0.3)
		end, w = 0.5, n = 4, least = 2, life = seconds, c0 = P.hot, c1 = P.hue, le = 0.35, b = 2.2 })
	end
	local foot = feet(I, b)
	for i = 1, num(S, 4, 2) do
		local w = round(i / num(S, 4, 2) * 2 * pi)
		MOTIF[P.element](S, foot + w * 3, w, 3.6, 1, seconds, 0.05, i)
	end
	Fx.later(seconds * 0.7, function()
		if not S.over then
			tell("left", I, foot, 5)
			LEFT[P.element](S, foot, 5, 0, rest)
		end
	end)
	kick(P, b, 0.4)
end
-- waiting for something: its edge, thin, and its sigil, dim. No more: it hasn't landed yet
local function wait_(I: any, at: Vector3, R: number, seconds: number)
	if I.small then
		Big.wait_(I, at, R, seconds)
		return
	end
	local P = look(I)
	local T = clamp(seconds, 0.3, 14)
	local S = scene(P, T + 0.1, 0.36)
	sector(S, I)
	S.arc, S.way = nil, round
	local a = { { 0, 0 }, { min(0.4, 0.2 / T), 0.75 }, { 1 - min(0.3, 0.2 / T), 0.7 }, { 1, 0 } }
	hoop(S, { at = at + UP * 0.13, r = R * 0.985, w = clamp(R * 0.018, 0.3, 0.6), n = 6, span = 0.8, spin = 0.5, life = T, a = a, c0 = P.hue, c1 = P.hot, le = 0.3, b = 1.6 })
	local figure = (FIG[P.element] or FIG.mana)(S.num)
	for i = 1, min(#figure, num(S, #figure, 3)) do
		local s = figure[i]
		line(S, { t0 = i / #figure * 0.2, life = T, le = 0.3, b = 1.4, c0 = P.hue, c1 = P.hot, a = a, f = function(_, t)
			local turn = S.t * 0.3
			local p0, p1 = at + UP * 0.12 + round(s[1] + turn) * s[2] * R * 0.7, at + UP * 0.12 + round(s[3] + turn) * s[4] * R * 0.7
			local d = p1 - p0
			local n = side(d) * (s[5] or 0)
			return p0, p0:Lerp(p1, out3(t / 0.3)), 0.4, 0.12, d + n * 2.6, d - n * 2.6, if s[5] == 0 then 0 else d.Magnitude * 0.38
		end })
	end
end
-- a small patch it leaves behind as it goes
local function patch(I: any, at: Vector3, R: number, seconds: number)
	if I.small then
		Big.patch(I, at, R, seconds)
		return
	end
	local P = look(I)
	local S = scene(P, clamp(seconds, 0.6, 4) + 0.1, 0.22)
	sector(S, I)
	S.arc, S.way = nil, round
	tell("left", I, at, R)
	LEFT[P.element](S, at, R, 0, clamp(seconds, 0.6, 4))
end

-- A SUNRISE (a heal, a strength lent): nothing bursts. Light comes up round them from low down, opens
-- like a fan, climbs, and goes on out over everyone it reaches
local function sun(I: any, at: Vector3, R: number, seconds: number, o: any?)
	o = o or {}
	if I.small then
		Big.sun(I, at, R, seconds)
		return
	end
	local P = look(I)
	local rest = after(I)
	local T = clamp(seconds, 1.6, 2.6)
	local S = scene(P, T + rest + 0.2)
	sector(S, I)
	S.arc, S.way, S.hollow = nil, round, true
	if I.caster then
		S.go = function()
			local now = I.caster()
			return V(now.X - at.X, 0, now.Z - at.Z)
		end
	end
	tell("land", I, at, R)
	front(S, at, R, { slow = 2.4, stay = 0.8 })
	local high = clamp(R * 0.45, 7, 24)
	-- (the sun's own rays: low and wide first, then up)
	local n = num(S, 14, 7)
	for i = 1, n do
		local d = round(i / n * 2 * pi + S.num)
		local long = if i % 2 == 0 then 1 else 0.68
		line(S, { t0 = i % 3 * 0.05, life = T, soft = true, le = 0.3, b = 1.7, c0 = P.hue, c1 = P.hot, a = { { 0, 0 }, { 0.2, 0.9 }, { 0.6, 0.75 }, { 1, 0 } }, f = function(k, t)
			local g = out3(t / 0.7)
			local foot = at + d * clamp(R * 0.12, 3.4, 7)
			local tip = foot + d * R * 0.42 * long * (1.1 - 0.5 * g) + UP * high * long * (0.15 + 0.85 * g)
			return foot - UP * 1.2, tip, clamp(R * 0.03, 0.8, 2), clamp(R * 0.14, 2.4, 8) * (1 - k * 0.3)
		end })
	end
	-- (rings climbing past them, each a little smaller)
	for i = 1, num(S, 3, 2) do
		hoop(S, { at = function(k)
			return at + UP * (0.3 + high * 0.9 * out3(k))
		end, r = function(k)
			return clamp(R * 0.16, 3.6, 9) * (1.15 - k * 0.5)
		end, w = 0.55, n = 5, least = 3, thin = true, span = 0.86, spin = if i % 2 == 0 then -1.6 else 1.6, t0 = (i - 1) * 0.28, life = T * 0.7, a = RISE, c0 = P.hot, c1 = P.hue, le = 0.4, b = 2.3 })
	end
	if o.big ~= false then
		HEART[P.element](S, at, R * 0.7, high * 0.7, T)
	end
	grow(S, I, at, R, 9, T, 0.6)
	Fx.light(at + UP * 4, P.hot, 3.4, 12, min(50, R * 1.4), T)
	Fx.later(T * 0.6, function()
		if not S.over then
			tell("left", I, at, R)
			LEFT[P.element](S, at, R, 0, rest)
		end
	end)
	if P.me then
		Fx.shake(0.08)
	end
end
-- A DOME (a guard): ribs that close over the top, and what holds them up at its foot
local function dome(I: any, at: Vector3, R: number, seconds: number)
	if I.small then
		Big.dome(I, at, R, seconds)
		return
	end
	local P = look(I)
	local rest = 1.6 + clamp(I.tier, 1, 6) * 0.1
	local T = clamp(seconds, 1.6, 5)
	local S = scene(P, T + rest + 0.2)
	sector(S, I)
	S.arc, S.way, S.hollow = nil, round, true
	tell("land", I, at, R)
	front(S, at, R, { stay = 0.5 })
	local high = clamp(R * 0.62, 7, 30)
	local ribs = num(S, 10, 5)
	local a = { { 0, 0.3 }, { min(0.4, 0.3 / T), 0.95 }, { 0.8, 0.8 }, { 1, 0 } }
	for i = 1, ribs do
		local d = round(i / ribs * 2 * pi + S.num * 0.1)
		line(S, { t0 = i % 2 * 0.06, life = T, segs = 12, le = 0.3, b = 2.2, c0 = P.hue, c1 = P.hot, a = a, f = function(_, t)
			local g = out3(t / 0.45)
			local foot = at + d * R * 0.97
			local top = foot:Lerp(at + UP * high, g) + UP * (1 - g) * high * 0.5 * g
			return foot, top, 0.9, 0.3, UP, -d, 0.55 * (high + R) * 0.5 * g
		end })
	end
	for i = 1, 2 do
		local q = i * 0.36
		hoop(S, { at = at + UP * high * sin(q * pi / 2) * 0.98, r = R * 0.97 * cos(q * pi / 2), w = 0.6, n = 6, least = 3, span = if i == 2 then 0.8 else 1.02, spin = 0.25 * (if i == 1 then 1 else -1), open = 0.5, t0 = 0.12 * i, life = T - 0.12 * i, a = a, c0 = P.hot, c1 = P.hue, le = 0.3, b = 2 })
	end
	-- (a soft skin between some of its ribs, never in front of you)
	for i = 1, num(S, 5, 0) do
		local d = round(i / 5 * 2 * pi + 0.4)
		line(S, { t0 = 0.2, life = T - 0.2, soft = true, le = 0.25, b = 1.2, c0 = P.hue, a = { { 0, 0 }, { 0.2, 0.42 }, { 0.8, 0.32 }, { 1, 0 } }, f = function()
			return at + d * R * 0.99 - UP * high * 0.1, at + d * R * 0.62 + UP * high * 0.86, R * 0.4, R * 0.24, UP, UP * 0.4 - d, high * 0.4
		end })
	end
	-- what holds it up
	for i, p in LAY.crown(S, R, num(S, 12, 6)) do
		local h = clamp(R * 0.2, 2.6, 9) * p[3]
		MOTIF[P.element](S, at + p[1] * 1.03, p[2], h, clamp(h * 0.3, 0.7, 3), min(T, 3.4), p[4], i)
	end
	Fx.light(at + UP * 5, P.hot, 3, 10, min(45, R * 1.2), 0.8)
	kick(P, at, 0.5)
	Fx.later(T - 0.2, function()
		if not S.over then
			tell("left", I, at, R)
			LEFT[P.element](S, at, R, 0, rest)
		end
	end)
end
-- A ROAR (a taunt): rings of it going out over their heads, and everyone's eyes drawn back in
local function roar(I: any, at: Vector3, R: number)
	if I.small then
		Big.roar(I, at, R)
		return
	end
	local P = look(I)
	local rest = after(I)
	local S = scene(P, 1.6 + rest + 0.2)
	sector(S, I)
	S.arc, S.way, S.hollow = nil, round, true
	tell("land", I, at, R)
	front(S, at, R)
	for i = 1, num(S, 4, 2) do
		hoop(S, { at = at + UP * (3.2 + i * 1.3), r = function(k)
			return 3 + R * 0.86 * out3(k)
		end, w = function(k)
			return 0.95 * (1 - k * 0.6)
		end, n = 6, span = 0.94, thin = i % 2 == 0, t0 = (i - 1) * 0.13, life = 0.9, a = { { 0, 0.5 }, { 0.15, 1 }, { 1, 0 } }, c0 = P.hot, c1 = P.hue, le = 0.35, b = 2.6 })
	end
	-- (darts on the floor, all pointing in at the one who called)
	local n = num(S, 14, 6)
	for i = 1, n do
		local d = round(i / n * 2 * pi + S.num)
		line(S, { t0 = 0.3 + i % 2 * 0.12, life = 1.1, le = 0.25, b = 2.2, c0 = P.hue, c1 = P.hot, a = { { 0, 0 }, { 0.2, 1 }, { 0.7, 0.8 }, { 1, 0 } }, f = function(k)
			local far = R * (0.92 - 0.3 * out3(k))
			return at + d * far + UP * 0.15, at + d * (far - R * 0.17) + UP * 0.15, 0.95, 0.04
		end })
	end
	HEART[P.element](S, at, R * 0.6, tall(R) * 0.6, 1.4)
	grow(S, I, at, R, 9, 1.6, 0.9)
	kick(P, at, 1)
	Fx.later(1, function()
		if not S.over then
			tell("left", I, at, R)
			LEFT[P.element](S, at, R, 0, rest + 0.4)
		end
	end)
end
-- one thrown: a head of light with its own tail, there by `time`
local function thrown(I: any, a: Vector3, b: Vector3, time: number)
	if I.small then
		Big.thrown(I, a, b, time)
		return
	end
	local P = look(I)
	local S = scene(P, time + 0.35, 0.12)
	sector(S, I)
	line(S, { life = time + 0.2, soft = true, le = 0.3, b = 2.2, c0 = P.hot, c1 = P.hue, a = { { 0, 0.9 }, { 0.8, 1 }, { 1, 0 } }, f = function(_, t)
		local k = clamp(t / time, 0, 1)
		return a:Lerp(b, k), a:Lerp(b, max(0, k - 0.34 * (1 - k * 0.4))), 3.4, 0.6
	end })
	line(S, { life = time + 0.12, le = 0.7, b = 3.4, c0 = WHITE:Lerp(P.hot, 0.4), c1 = P.hot, a = { { 0, 1 }, { 0.85, 1 }, { 1, 0 } }, f = function(_, t)
		local k = clamp(t / time, 0, 1)
		return a:Lerp(b, k), a:Lerp(b, max(0, k - 0.24)), 0.9, 0.05
	end })
end
-- a gate something steps out of: its shapes in a ring, and rings of light climbing off it
local function gate(I: any, at: Vector3, R: number)
	if I.small then
		Big.gate(I, at, R)
		return
	end
	burst(I, at, R, {})
	local P = look(I)
	local S = scene(P, 1.8, 0.2)
	sector(S, I)
	for i = 1, num(S, 3, 1) do
		hoop(S, { at = function(k)
			return at + UP * (0.3 + R * 1.1 * k)
		end, r = R * 0.72, w = 0.6, n = 4, least = 3, thin = true, span = 0.84, spin = if i % 2 == 0 then 2 else -2, t0 = 0.1 + i * 0.2, life = 1, a = RISE, c0 = P.hot, c1 = P.hue, le = 0.4, b = 2.4 })
	end
end

local function aimed(I: any): boolean
	local c = I.def.center
	return c == "aim" or c == "front" or c == "target"
end
-- a move without a play of its own, as it lands
local function handOver(I: any, spots: { Vector3 })
	local ab = I.def
	local kind, a, b = UltFx.reach(I)
	local here = feet(I, I.at)
	local there = feet(I, if aimed(I) then I.to else I.at)
	last[who(I)] = { t = os.clock(), r = a }
	if ab.kind == "beam" then
		lane(I, here, flat(I.dir), a, b)
	elseif ab.kind == "zone" then
		if ab.shape == "wall" then
			-- (a wall is wide and thin: it stands across the way you face)
			local n = side(flat(I.dir))
			lane(I, there - n * a, n, a * 2, clamp(a * 0.3, 5, 9), { hold = clamp(I.duration, 1, 8), wall = true })
		else
			stand(I, there, a, I.duration, { self = not aimed(I), follow = ab.follow == true })
		end
	elseif kind == "fan" then
		burst(I, here, a, { fan = true })
	elseif ab.kind == "aoe" then
		burst(I, there, a, { self = near(I, there), sky = FROM_SKY[ab.shape or ""] })
	elseif ab.kind == "heal" or ab.kind == "buff" then
		sun(I, here, a, 2)
	elseif ab.kind == "shield" then
		dome(I, here, a, I.duration)
	elseif ab.kind == "taunt" then
		roar(I, here, a)
	elseif ab.kind == "construct" then
		gate(I, feet(I, I.to), max(a, 12))
	elseif ab.kind == "dash" or ab.kind == "blink" then
		road(I, I.at, I.to, b, { share = 0.6 })
		if ab.radius then
			burst(I, feet(I, I.to), a, {})
		end
	elseif ab.kind == "chain" then
		local was = I.at
		for i, t in if #I.targets > 0 then I.targets else { I.to } do
			if i > 6 then
				break
			end
			link(I, was, t, 0.8, 0.26)
			was = t
		end
		burst(I, feet(I, was), 10, {})
	else
		-- (thrown or struck: where it lands, up to three of them. A big ordinary one that strikes only one is
		-- drawn no wider than that one)
		local wide = if I.small then (tonumber(ab.radius) or tonumber(ab.splash) or 5.5) else max(a, 10)
		for i, p in spots do
			local q = feet(I, p)
			if i == 1 then
				burst(I, q, wide, { sky = ab.shape == "strike" })
			elseif i <= 3 then
				again(I, q, wide)
			end
		end
	end
end
function UltFx.play(I: any, spots: { Vector3 }?, wait: number?)
	if not ult(I) then
		return
	end
	if not wasCalled(I) then
		-- (one that goes off at once: its sigil opens as it does)
		UltFx.call(I, clamp((wait or 0) + 0.05, 0.16, 0.6))
	end
	if I.def.play then
		return -- (its beats come one by one: UltFx.hit, UltFx.beat)
	end
	local list = if spots and #spots > 0 then spots else { I.to }
	if I.def.kind == "projectile" and (wait or 0) > 0.08 then
		for i, p in list do
			if i <= 5 then
				thrown(I, I.at, p, wait :: number)
			end
		end
	end
	local early = if FROM_SKY[I.def.shape or ""] and I.def.kind ~= "zone" then 0.28 else 0
	X.later(max(0, (wait or 0) - early), function()
		handOver(I, list)
	end)
end
-- a move with a play of its own has landed, r wide and k strong: the first time it is the whole of
-- it; the ones that follow close on it are its edge and a few of its shapes
local stepped: { [any]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any
function UltFx.hit(I: any, at: Vector3, r: number, k: number?)
	if not ult(I) or I.beaten then
		return
	end
	load()
	local p = feet(I, at)
	r = max(r, tonumber(I.ultR) or 0)
	-- (one that walks along a line lands whole at every step of it, not only at the first)
	local gap: number? = nil
	if I.small then
		local id = who(I)
		local was = stepped[id]
		if was and (p - was).Magnitude > r * 0.9 then
			gap = 0.4
		end
		stepped[id] = p
	end
	if r >= 4 and due(I, gap, r) then
		burst(I, p, if I.small then r else max(r, 7), { self = near(I, p) })
	else
		again(I, p, max(r, 4), k)
	end
end

-- ══ the beats of a play that say more than "it landed here" ══
-- BEAT[play .. "." .. ev](I, d, R, W, left): R how wide this beat is, W half as wide as its road
local BEAT: { [string]: (any, any, number, number, number) -> () } = {}
UltFx.BEAT = BEAT
local function v3(t: any): Vector3?
	return if type(t) == "table" and type(t[1]) == "number" then V(t[1], t[2], t[3]) else nil
end
local function standing(I, _d, R, _W, left)
	due(I, 0, R)
	stand(I, feet(I, I.at), R, left, { self = near(I, I.at) and I.def.center ~= "aim" })
end
local function waits(I, _d, R, _W, left)
	wait_(I, feet(I, I.at), R, left)
end
local function waitsThere(I, _d, R, _W, left)
	wait_(I, feet(I, I.to), R, left)
end
local function rides(I, _d, _R, W)
	road(I, I.at, I.to, W * 2)
end
-- (strength in them for a while: a small sunrise)
local function lent(I, _d, R, _W, left)
	due(I)
	sun(I, feet(I, I.at), max(R, 10), left)
end
BEAT["flow.dash"], BEAT["boomerang.throw"], BEAT["stance.wave"], BEAT["hook.line"], BEAT["bounce.skip"] = rides, rides, rides, rides, rides
-- (the one that breaks open where it lands keeps its pieces for that)
BEAT["split.shot"] = function(I, d, _R, W)
	road(I, I.at, I.to, W * 2, if I.small and d.form == "burst" then { share = 0.3 } else nil)
end
BEAT["turret.stand"], BEAT["banner.plant"], BEAT["loose.circle"], BEAT["drain.drink"], BEAT["hush.hush"] = standing, standing, standing, standing, standing
BEAT["inout.draw"], BEAT["riposte.set"], BEAT["pulse.beats"], BEAT["skyfall.ring"], BEAT["called.mark"], BEAT["lob.mark"] = waits, waits, waits, waits, waits, waits
BEAT["anchor.anchor"], BEAT["swap.double"] = waits, waits
BEAT["decoy.double"], BEAT["plant.stick"], BEAT["veil.under"] = waitsThere, waitsThere, waitsThere
BEAT["vow.vow"], BEAT["stance.stance"], BEAT["shell.mend"] = lent, lent, lent
-- (thrown high: its place waits for it, and all of that place is where it comes down)
BEAT["lob.lob"] = function(I, d, R, W, left)
	waitsThere(I, d, R, W, left)
	X.later(max(0, (tonumber(d.time) or 0.8) - 0.33), function()
		full(I, feet(I, I.to), R, { sky = true }, 0.2)
	end)
end
BEAT["trail.run"] = function(I, _d, R, W)
	full(I, feet(I, I.at), max(R, W, 8), { self = true })
end
BEAT["trail.drop"] = function(I, _d, R, _W, left)
	patch(I, feet(I, I.at), R, left)
end
BEAT["string.beat"] = function(I, d, R, W)
	if d.form == "cuts" then
		full(I, feet(I, I.at), R, { self = true })
	else
		road(I, I.at, I.to, W * 2)
	end
end
-- (turned, and struck back: some moves draw that themselves and never say where it landed)
BEAT["riposte.answer"] = function(I, _d, R)
	I.beaten = true
	full(I, feet(I, I.at), R, { self = true })
end
BEAT["echo.strike"] = function(I, _d, R)
	full(I, feet(I, I.at), R, { self = true })
end
BEAT["tether.peg"] = function(I, _d, R, _W, left)
	due(I)
	stand(I, feet(I, I.to), R, left)
end
BEAT["tether.tie"] = function(I, _d, _R, _W, left)
	link(I, I.at, I.to, clamp(left, 0.8, 5))
end
BEAT["drain.latch"] = BEAT["tether.tie"]
BEAT["brand.brand"] = function(I, _d, _R, _W, left)
	link(I, I.at, I.to, 0.7)
	wait_(I, feet(I, I.to), 7, left)
end
BEAT["bounce.send"] = function(I)
	link(I, I.at, I.to, 0.7)
end
BEAT["bounce.hop"] = function(I, d)
	if d.to and not d.radius then
		link(I, I.at, I.to, 0.7)
	end
end
BEAT["link.web"] = function(I)
	local was = I.at
	for i, t in I.targets do
		if i > 6 then
			break
		end
		link(I, was, t, 2.2, 0.26)
		was = t
	end
	if #I.targets == 0 then
		link(I, I.at, I.to, 1)
	end
end
BEAT["shatter.rise"] = function(I, d, R, W)
	if d.width then
		local n = side(flat(I.dir))
		road(I, I.at - n * W, I.at + n * W, 5, { wall = true })
	else
		full(I, feet(I, I.at), R, { self = true })
	end
end
BEAT["shatter.smash"] = function(I, d, R, W)
	if d.form == "ring" then
		due(I)
		burst(I, feet(I, I.at), R, { self = true })
	else
		road(I, I.at, I.at + flat(I.dir) * R, W * 1.6, { share = 0.9 })
	end
end
BEAT["anchor.snap"] = function(I, d, _R, W)
	if d.form == "line" then
		road(I, I.at, I.to, W * 2)
	end
end
BEAT["lend.send"] = function(I, _d, R, _W, left)
	link(I, I.at, I.to, 0.8)
	due(I)
	stand(I, feet(I, I.to), max(R, 8), clamp(left, 1, 6))
end
BEAT["lend.spot"] = function(I, _d, R, _W, left)
	due(I)
	stand(I, feet(I, I.to), R, left)
end
BEAT["sweep.lit"] = function(I, d, R, W)
	due(I)
	local time = tonumber(d.time) or 1.4
	if d.form == "breath" then
		I.def = setmetatable({ arc = tonumber(d.arc) or 0.6, range = R, radius = false, play = false, kind = "aoe" }, { __index = I.def })
		burst(I, feet(I, I.at), R, { fan = true })
	else
		local ring = I.small and d.form == "wheel"
		if ring then
			burst(I, feet(I, I.at), R, { self = true })
		end
		lane(I, feet(I, I.at), flat(I.dir), R * (if ring then 0.9 else 1), W * 2, { hold = time, steer = true, wheel = d.form == "wheel", quick = true })
	end
end
BEAT["trap.set"] = function(I, _d, R, _W, left)
	for i, t in I.targets do
		if i <= 3 then
			wait_(I, feet(I, t), R, left)
		end
	end
end
BEAT["fence.stand"] = function(I, d, R, _W, left)
	local t = I.targets
	if #t > 2 then
		local mid = ZERO
		for _, p in t do
			mid += p / #t
		end
		due(I)
		stand(I, feet(I, mid), max(R, (feet(I, t[1]) - feet(I, mid)).Magnitude), left)
	elseif #t == 2 then
		road(I, t[1], t[2], 5, { hold = clamp(left, 1, 8), wall = true })
	end
	local _ = d
end
BEAT["charge.loose"] = function(I, d, R, W)
	if d.form == "shot" then
		road(I, I.at, I.to, W * 2, { share = 0.9, quick = false })
	elseif d.form == "cut" then
		due(I)
		burst(I, feet(I, I.at + flat(I.dir) * R * 0.5), R * 0.5, {})
	else
		full(I, feet(I, I.at), R, { self = true })
	end
end
BEAT["split.fork"] = function(I, d, _R, W)
	for i, l in d.lines or {} do
		local a, b = v3(l[1]), v3(l[2])
		if a and b and i <= 4 then
			road(I, a, b, W * 1.6, { share = if i == 1 then nil else 0.3 })
		end
	end
end
BEAT["split.break"] = function(I, _d, R)
	due(I)
	burst(I, feet(I, I.at), R, {})
end
BEAT["loose.loose"] = function(I, d, R)
	if d.form == "one" then
		X.later(0.35, function()
			full(I, feet(I, I.to), max(R, 9), nil)
		end)
	elseif d.form == "out" then
		full(I, feet(I, I.at), R, { self = true })
	else
		X.later(0.2, function()
			full(I, feet(I, I.to), R, { sky = true })
		end)
	end
end
BEAT["focus.focus"] = function(I, d, R, W)
	local k = d.k or 1
	if k == 1 and #I.targets == 0 then
		road(I, I.at, I.to, W * 2)
	elseif d.form == "blade" and k == 2 then
		-- (half round: all of it ahead)
		I.def = setmetatable({ arc = 0, range = R, radius = false, play = false, kind = "aoe" }, { __index = I.def })
		burst(I, feet(I, I.at), R, { fan = true })
	elseif d.form == "blade" then
		full(I, feet(I, I.at), R, { self = true })
	else
		for i, t in I.targets do
			if i <= 3 then
				link(I, I.at, t, 0.6)
			end
		end
		if k >= 3 then
			full(I, feet(I, I.to), R, { sky = true }, 0.2)
		end
	end
end
BEAT["pack.call"] = function(I, _d, R)
	due(I)
	gate(I, feet(I, I.at), max(R, 11))
end
BEAT["lives.plates"] = function(I, _d, R, _W, left)
	due(I)
	dome(I, feet(I, I.at), max(R, 8), left)
end
BEAT["shell.shell"] = BEAT["lives.plates"]
BEAT["swap.change"] = function(I, _d, R)
	road(I, I.at, I.to, 5)
	X.later(0.08, function()
		full(I, feet(I, I.to), R, nil, 0.05)
	end)
end
BEAT["gates.doors"] = function(I, _d, R)
	due(I)
	gate(I, feet(I, I.at + flat(I.dir) * 3), max(R, 8))
	again(I, feet(I, I.to), max(R, 8))
end
BEAT["skyfall.up"] = function(I, _d, R)
	again(I, feet(I, I.at), max(6, R * 0.5))
end
-- (up: the ground answers it, all round)
BEAT["height.spring"] = function(I, _d, R)
	full(I, feet(I, I.at), R, { self = true })
end
BEAT["skyfall.shower"] = function(I, _d, R)
	full(I, feet(I, I.to), R, { sky = true })
end
BEAT["height.shower"] = BEAT["skyfall.shower"]
BEAT["ride.ride"] = function(I, _d, R, W, left)
	due(I)
	stand(I, feet(I, I.at), max(W * 1.4, min(R, 12)), left, { self = true, follow = true })
end
BEAT["roller.roll"] = function(I, d, _R, W)
	road(I, I.at, I.to, W * 2, { run = tonumber(d.time) or 0.6, share = 0.9 })
end
BEAT["seize.lift"], BEAT["seize.throw"], BEAT["seize.hold"] = waitsThere, waitsThere, waitsThere
BEAT["facing.way"] = function(I, _d, R)
	full(I, feet(I, I.at), R, { self = true })
end
BEAT["called.fall"] = function(I, d, _R, W)
	if d.form == "lines" then
		road(I, I.at, I.to, W * 2)
	end
end
BEAT["stance.blast"] = function(I, _d, R)
	again(I, feet(I, I.at), R)
end
BEAT["turret.beat"] = BEAT["stance.blast"]
-- (client/PlayFxMagic3's: a rock in the sky, fire all round you, arrows all round you. Each draws its own
-- body there; what the whole place does while it lasts, and when it lands, is here)
BEAT["overhead.crash"] = function(I, _d, R)
	due(I)
	I.beaten = true
	burst(I, feet(I, I.at), R, {})
	X.later(0.7, function()
		patch(I, feet(I, I.at), R * 0.8, 3)
	end)
end
BEAT["stormeye.ring"] = function(I, _d, R, _W, left)
	due(I)
	stand(I, feet(I, I.at), R, left, { self = true, follow = true })
end
BEAT["stormeye.storm"] = BEAT["stormeye.ring"]
BEAT["stormeye.blast"] = function(I, _d, R)
	I.beaten = true
	burst(I, feet(I, I.at), R, { self = true })
end
-- (client/PlayFxMagic3's Levitate All: the ground lets go. The stones that come off it are drawn there; here is
-- the light they come out of, as high as they will hang, and the whole of it coming down again)
BEAT["upturn.rise"] = function(I, d, R, _W, left)
	due(I)
	local at = feet(I, I.at)
	if I.small then
		Big.wait_(I, at, R, left)
		return
	end
	local P = look(I)
	local T, top = clamp(left, 0.8, 6), clamp(tonumber(d.time) or 0.95, 0.4, 2)
	local S = scene(P, T + 0.2, 0.85)
	sector(S, I)
	S.arc, S.way = nil, round
	tell("land", I, at, R)
	local high = clamp(R * 0.6, 14, 26)
	local open = { { 0, 0 }, { min(0.4, 0.2 / T), 0.95 }, { 1 - min(0.3, 0.2 / T), 0.85 }, { 1, 0 } }
	cracks(S, at, R * 0.95, 9, 0, T, 0.9)
	hoop(S, { at = at + UP * 0.15, r = R * 0.985, w = clamp(R * 0.02, 0.4, 0.8), n = 6, span = 0.9, spin = 0.2, life = T, a = open, c0 = P.hue, c1 = P.hot, le = 0.3, b = 1.9 })
	-- (rings that climb off its edge, one over another: that high they all go)
	for i = 1, num(S, 3, 2) do
		local t0, to = (i - 1) * top * 0.22, high * i / 3
		hoop(S, { at = function(_, t)
			return at + UP * (0.3 + to * out3(t / (top * 1.1)) + sin(S.t * 1.7 + i) * 0.3)
		end, r = R * (0.98 - i * 0.05), w = 0.5, n = 6, least = 3, thin = true, span = 0.7, spin = if i % 2 == 0 then -0.5 else 0.5, t0 = t0, life = T - t0, a = open, c0 = P.hot, c1 = P.hue, le = 0.35, b = 2 })
	end
	-- (light stands up out of the cracks, more and more of it, till they hang still)
	local n = num(S, 13, 6)
	for i = 1, n do
		local t0 = i / n * top * 0.8
		local foot = at + round(i * 2.4 + S.num) * R * 0.92 * sqrt((i - 0.4) / n)
		line(S, { t0 = t0, life = T - t0, soft = true, le = 0.4, b = 2.4, c0 = P.hue, c1 = P.hot, a = { { 0, 0 }, { 0.15, 0.95 }, { 0.8, 0.85 }, { 1, 0 } }, f = function(_, t)
			local g = out3(t / 0.5)
			local w = 1 + 0.18 * sin(S.t * 5 + i * 2)
			return foot - UP * 2, foot + UP * high * (0.7 + (i % 3) * 0.3) * g, clamp(R * 0.17, 3, 6.5) * w, clamp(R * 0.05, 0.9, 2.2) * w
		end })
	end
	-- (and what they are pushed up against: a dark lid that draws together over them)
	hoop(S, { at = at + UP * (high + 4), r = function(_, t)
		return R * (0.95 - 0.4 * out3(t / top))
	end, w = clamp(R * 0.34, 5, 14), n = 6, least = 4, soft = true, span = 1.2, spin = 0.5, t0 = top * 0.2, life = T - top * 0.2, a = { { 0, 0 }, { 0.3, 0.8 }, { 0.85, 0.85 }, { 1, 0 } }, c0 = P.deep, c1 = P.dark, le = 0, b = 1 })
	Fx.light(at + UP * 5, P.hot, 3, 10, min(50, R * 1.4), T)
	kick(P, at, 0.6)
end
BEAT["upturn.down"] = function(I, _d, R)
	if I.small then
		return
	end
	local at = feet(I, I.at)
	local P = look(I)
	local S = scene(P, 0.6, 0.6)
	S.arc, S.way = nil, round
	local high = clamp(R * 0.6, 14, 26)
	for k = 0, 1 do
		hoop(S, { at = function(_, t)
			local q = clamp(t / 0.17, 0, 1)
			return at + UP * (0.3 + (high + 4) * (1 - q * q))
		end, r = R * (0.95 - k * 0.4), w = 1.1 - k * 0.3, n = 6, least = 4, span = 1.02, life = 0.4, a = { { 0, 0.6 }, { 0.4, 1 }, { 1, 0 } }, c0 = P.hot, c1 = P.hue, le = 0.4, b = 2.4 })
	end
	local n = num(S, 14, 6)
	for i = 1, n do
		local foot = at + round(i * 2.4) * R * 0.95 * sqrt((i - 0.4) / n)
		line(S, { t0 = i / n * 0.05, life = 0.4, soft = true, le = 0.4, b = 2.2, c0 = P.hot, c1 = P.hue, a = { { 0, 0.9 }, { 0.5, 0.9 }, { 1, 0 } }, f = function(_, t)
			local q = clamp(t / 0.16, 0, 1)
			local head = foot + UP * high * (1 - q * q)
			return head, foot + UP * high * (1.1 - q * 0.4), 1.7, 0.2
		end })
	end
end
BEAT["upturn.land"] = function(I, d, R)
	I.beaten = true
	burst(I, feet(I, I.at), R * (if d.good then 1 else 0.82), {})
end
-- (client/PlayFxMagic6's, the great ones: a book, a bell, a black point, stars. The thing itself is drawn there)
BEAT["encore.open"] = function(I, _d, R, _W, left)
	due(I)
	wait_(I, feet(I, I.to), R, left)
end
BEAT["encore.slam"] = function(I, _d, R)
	I.beaten = true
	burst(I, feet(I, I.at), R, {})
end
BEAT["prism.white"] = function(I, d, _R, W)
	I.beaten = true
	due(I)
	lane(I, feet(I, I.at), flat(I.dir), tonumber(d.range) or 60, W * 1.5, {})
end
-- (it leaves torn floor behind it wherever it has been)
BEAT["cyclone.at"] = function(I, _d, R)
	if due(I, 0.95) then
		patch(I, feet(I, I.at), R * 0.55, 1.5)
	end
end
BEAT["cyclone.crash"] = function(I, d, R)
	I.beaten = true
	burst(I, feet(I, I.at), R * (if tonumber(d.k) == 1 then 1 else 0.9), {})
end
BEAT["swallow.point"] = function(I, _d, R, _W, left)
	due(I)
	stand(I, feet(I, I.at), R, left, {})
end
BEAT["swallow.burst"] = BEAT["encore.slam"]
BEAT["toll.hang"] = function(I, _d, R, _W, left)
	due(I)
	wait_(I, feet(I, I.at), R, left)
end
BEAT["toll.toll"] = function(I, d, R)
	if d.k == d.of then
		I.beaten = true
		burst(I, feet(I, I.at), R, {})
	else
		again(I, feet(I, I.at), R, 0.8)
	end
end
BEAT["arcway.arch"] = function(I, _d, R, _W, left)
	due(I)
	wait_(I, feet(I, I.at), R, left)
end
BEAT["arcway.roof"] = BEAT["encore.slam"]
BEAT["sunrise.burst"] = function(I, _d, R)
	I.beaten = true
	burst(I, feet(I, I.at), min(R, 32), {})
end
BEAT["flights.draw"] = BEAT["encore.open"]
BEAT["flights.fall"] = function(I, d, R)
	if d.k == d.of then
		I.beaten = true
		burst(I, feet(I, I.at), R, {})
	elseif due(I, 0.45) then
		again(I, feet(I, I.at), R * 0.8, 0.5)
	end
end
BEAT["overcast.dark"] = BEAT["arcway.arch"]
BEAT["overcast.drop"] = BEAT["encore.slam"]
BEAT["windwall.break"] = BEAT["encore.slam"]
-- (client/PlayFxMagic7's: a lake, a storm of snow, a peak of ice, a chain of runes, three circles)
BEAT["flood.rise"] = BEAT["arcway.arch"]
BEAT["flood.gulp"] = BEAT["encore.slam"]
BEAT["whiteout.blow"] = BEAT["arcway.arch"]
BEAT["whiteout.shatter"] = BEAT["encore.slam"]
BEAT["icepeak.peak"] = function(I, _d, R)
	due(I)
	again(I, feet(I, I.at), R, 1)
end
BEAT["icepeak.break"] = BEAT["encore.slam"]
BEAT["runes.open"] = BEAT["arcway.arch"]
BEAT["runes.last"] = BEAT["encore.slam"]
BEAT["circles.fire"] = BEAT["prism.white"]
BEAT["rink.freeze"] = BEAT["arcway.arch"]
BEAT["rink.break"] = BEAT["encore.slam"]
BEAT["liverod.great"] = BEAT["encore.slam"]
BEAT["pools.clouds"] = BEAT["arcway.arch"]
BEAT["pools.burst"] = BEAT["encore.slam"]
-- (client/PlayFxMagic8's: a mountain, a white sky, stars you set, a page, two suns, a crown of ice)
BEAT["mountain.hang"] = BEAT["arcway.arch"]
BEAT["mountain.land"] = BEAT["encore.slam"]
BEAT["mountain.burst"] = function(I, _d, R)
	again(I, feet(I, I.at), R, 1)
end
BEAT["whitesky.white"] = BEAT["arcway.arch"]
BEAT["whitesky.down"] = BEAT["encore.slam"]
BEAT["constellation.night"] = BEAT["arcway.arch"]
BEAT["constellation.falls"] = BEAT["encore.slam"]
BEAT["leafpage.page"] = BEAT["arcway.arch"]
BEAT["leafpage.flung"] = BEAT["encore.slam"]
BEAT["twinsuns.meet"] = BEAT["encore.slam"]
BEAT["bellows.blow"] = function(I, d, _R, W)
	if d.k == d.of then
		I.beaten = true
		due(I)
		lane(I, feet(I, I.at), flat(I.dir), tonumber(d.range) or 40, W, { quick = true })
	end
end
BEAT["horizon.back"] = BEAT["prism.white"]
BEAT["skycrack.shards"] = BEAT["encore.slam"]
BEAT["ninth.ninth"] = function(I, _d, R)
	I.beaten = true
	burst(I, feet(I, I.to), R * 1.4, {})
end
BEAT["icecrown.crown"] = BEAT["arcway.arch"]
BEAT["icecrown.burst"] = BEAT["encore.slam"]
BEAT["gusts.gust"] = function(I, d, R)
	if d.k == d.of then
		I.beaten = true
		burst(I, feet(I, I.at), R, {})
	elseif due(I, 0.45) then
		again(I, feet(I, I.at), R * 0.8, 0.5)
	end
end
BEAT["spearline.stand"] = function(I, _d, R)
	due(I)
	again(I, feet(I, I.at), R * 2, 0.8)
end
BEAT["orbits.stars"] = BEAT["stormeye.ring"]
BEAT["orbits.line"] = function(I, d, _R, W)
	due(I)
	lane(I, feet(I, I.at), flat(I.dir), tonumber(d.range) or 60, W * 1.6, { quick = true, share = 0.7 })
end
-- (a line laid down waits as a line, not a ring)
-- (a Monarch's own moves, client/ReignFx: which of their beats is the blow, which only keeps it going)
local function holds(I, _d, R, _W, left)
	full(I, feet(I, I.at), R)
	if left > 1.2 then
		stand(I, feet(I, I.at), R, left, {})
	end
end
local function onThem(I, d, R, _W, left)
	due(I)
	stand(I, feet(I, I.at), if tonumber(d.radius) then R else clamp(R, 6, 22), min(left, 3), { self = true })
end
local function lands(I, _d, R)
	full(I, feet(I, I.at), R, {})
end
local function anew(I, d, R)
	again(I, feet(I, I.at), R, tonumber(d.k) or 1)
end
local function comes(I, _d, R, _W, left)
	local at = feet(I, I.at)
	wait_(I, at, R, left)
	X.later(left, function()
		full(I, at, R, { sky = true }, 0.2)
	end)
end
local function rayed(I, d)
	if (feet(I, I.to) - feet(I, I.at)).Magnitude < 3 then -- (straight down out of the sky)
		full(I, feet(I, I.to), 6, { sky = true }, 0.7)
		return
	end
	road(I, I.at, I.to, 3, { share = if (tonumber(d.k) or 1) == 1 then 0.6 else 0.2 })
end
local REIGNS: { [string]: any } = {
	pin = holds, cage = holds, chains = holds, prison = holds, shackles = holds, chord = holds, pole = holds, gag = holds, bonds = holds, bound = holds,
	dome = standing, halo = standing, maelstrom = standing, throne = standing, snow = standing, margin = standing, roof = standing, garden = standing, clouds = standing, hush = standing, spiral = standing,
	eye = onThem, swallow = onThem, bow = onThem, beast = onThem, mantle = onThem, heroes = onThem, blood = onThem, coil = onThem, banner = onThem, line = onThem, unseen = onThem, unbending = onThem, tailwind = onThem, bark = onThem,
	roar = lands, coffin = lands, seal = lands, coils = lands, quake = lands, breath = lands, reap = lands, down = lands, ring = lands, fall = lands,
	burst = anew, clear = anew, again = anew, push = lands, open = anew, strike = anew, last = anew,
	mark = comes, up = waits, horn = waits, grove = waits, beam = rayed, range = rides,
	prey = function(I)
		full(I, feet(I, I.at), 5.5, {})
	end,
}
local function reign(d: any): any
	return if string.find(tostring(d.play), "^reign_") and not string.find(tostring(d.play), "_crown$") then REIGNS[tostring(d.ev)] else nil
end
-- (THE ONES THAT LANDED WITHOUT THE PLACE ANSWERING. The form's own ultimates, the king's fist, the wheel of arms and a
-- few more were ultimates whose last blow said nothing here: it dealt its damage in a wide circle and only their own
-- shape was seen in the middle of it. Each ends with its edge as far as it truly reached, and leaves its mark. They bring
-- a great shape of their own, so the place gets half of what it gets elsewhere.)
local OWN_SHARE = 0.5
local function ends(I: any, d: any, R: number, whole: boolean)
	if not tonumber(d.radius) then
		return
	end
	lean = OWN_SHARE
	local ok, err = pcall(function()
		local at = feet(I, I.at)
		if whole then
			I.beaten = true
			due(I, 0, R)
			burst(I, at, R, { self = near(I, I.at) and I.def.center ~= "aim" })
		else
			full(I, at, R, nil)
		end
	end)
	lean = 1
	if not ok then
		error(err, 0)
	end
end
for name, whole in {
	["giant.fall"] = true, ["finish.reap"] = true, ["finish.fall"] = true, ["relay.burst"] = true, ["seesaw.land"] = true, ["windup.let"] = true, ["windup.tight"] = true,
	["giant.rise"] = 3, ["giant.fist"] = false, ["arsenal.strike"] = 4,
	["form_class.close"] = true, ["form_class.rain"] = 5, ["form_class.giveback"] = true, ["form_class.crash"] = false, ["form_class.ninth"] = true, ["form_class.ring"] = 3,
	["form_reign.land"] = false, ["form_reign.cutall"] = true, ["form_reign.crack"] = true, ["form_reign.strike"] = 3, ["form_reign.ride"] = false, ["form_reign.clap"] = true, ["form_reign.herd"] = false,
	["form_reign.throw"] = true, ["form_reign.wall"] = false, ["form_reign.ram"] = true, ["form_reign.noonend"] = true, ["form_reign.bloomout"] = true, ["form_reign.storm"] = 4, ["form_reign.beat"] = false,
	["form_reign.fruit"] = true, ["form_reign.fall"] = true, ["form_reign.break"] = true,
} :: { [string]: any } do
	-- (true: its last blow. A number: its last blow is that one. false: one of many, each as wide as it is)
	BEAT[name] = function(I, d, R)
		ends(I, d, R, whole == true or (type(whole) == "number" and ((tonumber(d.k) or 0) >= whole or d.form == "last")))
	end
end
-- (the book shuts on all of it; the grave's hands only close then, and clap a moment later)
BEAT["form_reign.shut"] = function(I, d, R)
	if d.form == "codex" then
		ends(I, d, R, true)
	end
end
-- (blades thrown out and called home: how far they went is where they stand. Out, the place answers; home, it ends.
-- They had no beat at all here, and an ultimate of them was four thin knives)
for name, whole in { ["callback.throw"] = false, ["callback.call"] = true } :: { [string]: any } do
	BEAT[name] = function(I, d, _R, W)
		local far = 0
		for _, t in d.targets or {} do
			local p = Vector3.new(t[1], t[2], t[3])
			if d.form == "ring" then
				far = max(far, ((p - I.at) * Vector3.new(1, 0, 1)).Magnitude)
			elseif whole then
				road(I, p, I.at, W)
			else
				road(I, I.at, p, W)
			end
		end
		if far > 1 then
			ends(I, { radius = far }, far, whole)
		end
	end
end
local plainMark = BEAT["called.mark"]
BEAT["called.mark"] = function(I, d, R, W, left)
	if d.form == "lines" then
		return
	end
	plainMark(I, d, R, W, left)
end
-- (the last move of a class's crown, client/ReignFx: most gather over the whole field first, then come
-- down on all of it; the rest stand there for a while)
-- ══ A MONARCH'S LAST MOVE OVER THE CITY ══
-- In the streets it goes 500 to 700 studs (Hunter/Abilities.ULT.city: the server's word, d.city).
-- That is drawn out of what you can see of a city: its sky, its streets with the light running down
-- them, and a few shapes as high as its towers, standing at its crossroads. No more pieces than any
-- other ultimate has: what the class draws at the middle is told to make do with what is left.
local CITY_SHARE = 0.6
local BLOCK_, FIRST = 148, -1258 -- (its crossroads: server/HunterLive/Map.line)
local function crossing(p: Vector3): Vector3
	return V(floor((p.X - FIRST) / BLOCK_ + 0.5) * BLOCK_ + FIRST, p.Y, floor((p.Z - FIRST) / BLOCK_ + 0.5) * BLOCK_ + FIRST)
end
UltFx._crossing = crossing
-- a wide ring up in the sky, thin where each stroke of it begins
local function skyRing(S: any, at: Vector3, high: number, r: any, w: number, o: any)
	hoop(S, { at = at + UP * high, r = r, w = w, n = o.n or 8, least = o.least or 4, soft = true, thin = true, span = o.span or 1.3, spin = o.spin or 0.12, turn = o.turn, t0 = o.t0, life = o.life, a = o.a, c0 = o.c0, c1 = o.c1, le = o.le, b = o.b or 1.6 })
end
-- before it falls: the sky closes over the city in a slow wheel, and a thin light comes down on every
-- place it is going to stand
local function cityWait(I: any, at: Vector3, R: number, seconds: number)
	local P = look(I)
	local T = clamp(seconds, 0.4, 4)
	local S = scene(P, T + 0.6, CITY_SHARE)
	S.arc, S.way, S.dir = nil, round, flat(I.dir)
	tell("sky", I, at, R)
	local open = { { 0, 0 }, { 0.35, 0.85 }, { T / (T + 0.6), 1 }, { 1, 0 } }
	-- (its edge on the ground: this far)
	hoop(S, { at = at + UP * 5, r = R * 0.985, w = 7, n = 10, least = 6, soft = true, span = 1.05, open = T * 0.7, life = T + 0.5, a = open, c0 = P.hue, c1 = P.hot, le = 0.3, b = 1.7 })
	skyRing(S, at, 210, function(_, t)
		return R * (0.95 - 0.45 * out3(t / T))
	end, 70, { n = 7, life = T + 0.6, a = open, c0 = P.deep, c1 = P.dark, le = 0, b = 1, spin = 0.22 })
	skyRing(S, at, 196, function(_, t)
		return R * (0.62 - 0.36 * out3(t / T))
	end, 34, { n = 6, least = 3, life = T + 0.6, a = open, c0 = P.hue, c1 = P.hot, le = 0.35, b = 1.9, spin = 0.5, span = 0.9 })
	-- (the arms of the wheel, bent, running in to over your head)
	for i = 1, num(S, 7, 3) do
		local a0 = i / num(S, 7, 3) * 2 * pi
		line(S, { t0 = T * 0.1, life = T * 0.9 + 0.5, soft = true, le = 0.2, b = 1.5, c0 = P.deep, c1 = P.hue, a = open, f = function(_, t)
			local turn = a0 + 0.22 * t
			local r0, r1 = R * (0.95 - 0.45 * out3(t / T)), R * 0.1
			local p0, p1 = at + round(turn) * r0 + UP * 208, at + round(turn + 1.1) * r1 + UP * 190
			return p0, p1, 10, 44, side(round(turn)) - round(turn) * 0.6, side(round(turn + 1.1)) * 0.4 - round(turn + 1.1), r0 * 0.35
		end })
	end
	for i = 1, num(S, 8, 3) do
		local foot = crossing(at + round(i * 2.4 + S.num) * R * (0.25 + 0.6 * sqrt(i / 9)))
		line(S, { t0 = T * 0.15 + i * 0.05, life = T * 0.85, soft = true, le = 0.35, b = 1.8, c0 = P.hot, c1 = P.hue, a = { { 0, 0 }, { 0.3, 0.75 }, { 0.9, 0.9 }, { 1, 0 } }, f = function(k)
			return foot, foot + UP * 205, 1.5 + k * 2.5, 9 + k * 5
		end })
	end
end
-- it falls. o: stays (seconds: it goes on), opens (it takes all of `stays` to get to its edge), small (one of several)
local function cityLand(I: any, at: Vector3, R: number, o: any)
	local P = look(I)
	local stays = clamp(o.stays or 0, 0, 14)
	local run = if o.opens then max(1, stays) else 1.05
	local life = max(run + 1.2, stays + 0.8)
	local S = scene(P, life + 0.4, CITY_SHARE * (if o.small then 0.5 else 1))
	S.arc, S.way, S.dir = nil, round, flat(I.dir)
	tell("city", I, at, R)
	local function r(_: number, t: number): number
		return R * (if o.opens then 0.06 + 0.925 * clamp(t / run, 0, 1) else 0.08 + 0.905 * out3(t / run))
	end
	-- (the front, as high as a house, all the way out: you see it come down the street)
	local shown = { { 0, 0.7 }, { min(0.6, run / life), 1 }, { 0.82, 0.65 }, { 1, 0 } }
	hoop(S, { at = at + UP * 7, r = r, w = 15, n = if o.small then 8 else 10, least = 6, soft = true, span = 1.08, life = life, a = shown, c0 = P.hue, c1 = P.hot, le = 0.3, b = 1.9 })
	-- (its own shapes, taller than most of the towers, one after another as the front goes by)
	local n = if o.small then num(S, 5, 2) else num(S, 9, 4)
	for i = 1, n do
		local foot = crossing(at + round(i * 2.4 + S.num + (o.turn or 0)) * R * (0.22 + 0.56 * sqrt((i - 0.5) / n)))
		local far = V(foot.X - at.X, 0, foot.Z - at.Z)
		if far.Magnitude < 60 then
			foot += round(i * 2.4) * BLOCK_
			far = V(foot.X - at.X, 0, foot.Z - at.Z)
		end
		local h = (if o.small then 120 else 160) + 90 * S.r()
		local begins = if o.opens then far.Magnitude / R * run else 0.1 + far.Magnitude / R * run * 0.5
		if begins < life - 0.6 then
			MOTIF[P.element](S, foot, far.Unit, h, clamp(h * 0.2, 20, 44), min(life - begins, if stays > 0 then stays else 2.2), begins, i)
		end
	end
	-- (out of the sky onto the middle of it, from over your head)
	if not o.small then
		line(S, { life = 1.1, soft = true, le = 0.3, b = 2, c0 = P.hue, c1 = P.hot, a = { { 0, 1 }, { 0.4, 0.9 }, { 1, 0 } }, f = function(k)
			return at + UP * 34, at + UP * 330, 26 * (1 - k * 0.5), 64 * (1 - k * 0.4)
		end })
		line(S, { life = 0.7, soft = true, le = 0.8, b = 3, c0 = P.hot, c1 = P.hot, a = { { 0, 1 }, { 0.4, 0.8 }, { 1, 0 } }, f = function(k)
			return at + UP * 30, at + UP * 330, 9 * (1 - k * 0.7), 20 * (1 - k * 0.7)
		end })
		skyRing(S, at, 200, function(_, t)
			return R * (0.16 + 0.6 * out3(t / 1.3))
		end, 46, { n = 6, least = 4, life = max(1.7, stays), a = { { 0, 0.4 }, { min(0.4, 0.5 / max(1.7, stays)), 1 }, { 0.8, 0.8 }, { 1, 0 } }, c0 = P.hue, c1 = P.deep, le = 0.25, b = 1.6, spin = 0.3 })
	end
	-- (down every street from where you stand)
	local mid = crossing(at)
	for i = 1, (if o.small or S.tier == "low" then 4 else 6) do
		local way = round(i * pi / 2)
		local off = side(way) * (if i <= 4 then 0 else BLOCK_)
		local d = max(20, R * R - off:Dot(off)) ^ 0.5
		stroke(S, mid + off + way * (if i <= 4 then 12 else 0) + UP * 1.2, mid + off + way * d * 0.94 + UP * 1.2, 9, 4, { life = min(life, 1.9), soft = true, le = 0.4, b = 1.9, c0 = P.hot, c1 = P.hue, grow = 0.8, a = { { 0, 1 }, { 0.6, 0.8 }, { 1, 0 } } })
	end
	-- (and the dark it pushes before it)
	hoop(S, { at = at + UP * 3, r = function(k, t)
		return r(k, t) * 0.97
	end, w = 24, n = 6, least = 0, soft = true, span = 1.1, life = life * 0.8, a = { { 0, 0.4 }, { 0.4, 0.75 }, { 1, 0 } }, c0 = P.deep, le = 0, b = 1 })
	Fx.light(at + UP * 14, P.hot, 6, 60, 60, 1.1)
	kick(P, at, if o.small then 0.7 else 1.5)
	if o.small then
		return
	end
	-- what it leaves: its edge glows on, and the air is full of it for a while
	Fx.later(max(1.2, stays), function()
		tell("after", I, at, R)
		fill(S, if SOFTLY[P.element] then "motes" else "embers", at + UP * 6, 60, 34, P.hot, 3, { spots = 5, y = 5 })
	end)
end
local CROWN: { [string]: string } = {
	glow = "waits", up = "waits", rise = "waits", dark = "waits", shake = "waits", coming = "waits", raise = "waits", black = "waits", write = "waits", ebb = "waits", mist = "waits",
	fall = "full", down = "full", night = "full", peaks = "full", through = "full", shatter = "full", ["break"] = "full", page = "full", flood = "full", burst = "full", flower = "full", last = "full",
	noon = "stand", winter = "stand", open = "stand", loose = "stand",
	dusk = "again", stop = "again", home = "again", join = "again",
}
local CITY: { [string]: any } = {
	peaks = {}, night = {}, shatter = {}, page = {}, flood = {}, burst = {}, flower = {}, down = {}, fall = {}, through = {}, ["break"] = {}, city = {}, last = {},
	noon = { long = true }, winter = { long = true }, loose = { long = true }, open = { long = true, opens = true },
}
-- (THE RESTLESS GRAVE'S BROKE HERE. Its graves open first and it strikes three times after that; but "open" is also how
-- the furnace's stands there burning, so the whole place went off a second and more before the first blow, and the three
-- blows that did the damage, over the whole district, had nothing. By its own name: it waits, then it lands)
local OWN: { [string]: string } = { ["reign_grave_crown.open"] = "waits", ["reign_grave_crown.strike"] = "full" }
CITY.strike = {}
local function crownHow(d: any): string?
	return OWN[tostring(d.play) .. "." .. tostring(d.ev)] or CROWN[tostring(d.ev)]
end
local fell: { [any]: number } = {}
local function overCity(d: any, I: any, R: number)
	local at = feet(I, I.at)
	if crownHow(d) == "waits" then
		if d.time then
			cityWait(I, at, R, tonumber(d.time) or 1)
		end
		return
	end
	local c = CITY[tostring(d.ev)]
	if not c then
		return
	end
	-- (one that falls more than once: whole the first time, then only its front and a few shapes)
	local k, id, now = tonumber(d.k) or 1, who(I), os.clock()
	local small = k > 1 or (fell[id] ~= nil and now >= fell[id] and now - fell[id] < 2)
	fell[id] = now
	cityLand(I, at, R, { stays = if c.long or d.left then tonumber(d.left) or 2 else 0, opens = c.opens, small = small, turn = if small then k * 0.9 + 0.7 else 0 })
end
local function crown(d: any): any
	if not string.find(tostring(d.play), "^reign_.*_crown$") or not d.radius then
		return nil
	end
	local how = crownHow(d)
	if d.ev == "city" then
		how = if d.left then "stand" else "full"
	end
	if how == "waits" then
		return if d.time then waits else nil
	elseif how == "stand" then
		return standing
	elseif how == "full" then
		return function(I, _d, R)
			full(I, feet(I, I.at), R, { self = true, sky = d.ev == "fall" or d.ev == "down" or d.ev == "break" })
		end
	elseif how == "again" then
		return function(I, _d, R)
			again(I, feet(I, I.at), R, 0.6)
		end
	end
	return nil
end
function UltFx.beat(d: any, I: any)
	if not ult(I) then
		return
	end
	I.ultR = tonumber(d.radius) -- (how wide this beat truly is: what lands in it is drawn that wide)
	local go = BEAT[tostring(d.play) .. "." .. tostring(d.ev)] or crown(d) or (I.small and reign(d))
	if not go then
		return
	end
	-- (from another Gate, or off an island, nobody sees it: what it is made of is for those who do)
	local cam = Workspace.CurrentCamera
	if cam and typeof(I.at) == "Vector3" and (cam.CFrame.Position - I.at).Magnitude > 900 + (tonumber(d.city) or 0) then
		return
	end
	load()
	if not wasCalled(I) then
		UltFx.call(I, 0.16)
	end
	local ab = I.def
	local R = tonumber(d.radius) or tonumber(ab.radius) or 9
	local W = tonumber(d.width) or tonumber(ab.width) or 3.5
	local left = (tonumber(d.left) or tonumber(d.time) or 1) * (if d.ev == "beats" then d.k or 1 else 1)
	local wide = tonumber(d.city)
	if not wide then
		go(I, d, R, W, left)
		return
	end
	lean = 1 - CITY_SHARE
	local ok, err = pcall(go, I, d, R, W, left)
	lean = 1
	if not ok then
		error(err, 0)
	end
	overCity(d, I, clamp(wide, R, 800))
end

-- what a pack of plays draws its own ultimates' beats with (client/PlayFxBloom and the others put them in
-- UltFx.BEAT): each takes the note of the move, a place, how wide, how long
UltFx.HOW = { burst = burst, stand = stand, lane = lane, road = road, link = link, wait = wait_, patch = patch, sun = sun, dome = dome, roar = roar, thrown = thrown, gate = gate, full = full, again = again, due = due, near = near, feet = feet }

-- what client/BigFx draws with
function UltFx._kit(): any
	return {
		Abilities = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Abilities") :: any), MOTIF = MOTIF, LAY = LAY,
		line = line, hoop = hoop, solid = solid, fill = fill, stroke = stroke, num = num, twist = twist, scene = scene, sector = sector, look = look, reach = UltFx.reach,
		tell = tell, feet = feet, out3 = out3, round = round, flat = flat, side = side,
	}
end

return UltFx
