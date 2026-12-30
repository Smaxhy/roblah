--[[
	YOU RISE (BitLeveling, client): the scenes that are about you, filmed in a place made for them.

	The place is nowhere on the map: black water that gives back whatever stands in it, a dark with no
	walls, and a great dead ring over it that wakes. It is built on this client for the scene, high over
	where you stand, and gone after it. You are never moved: the one you see is a double of you, in your
	own clothes and with your own weapon (client/Actors).

		RiseScene.rank(P, S, d, api)     your Hunter rank rose: a stair out of the water, a standing stone
		                                 for every rank from E to S. You climb to yours, lay a hand on it,
		                                 and it wakes.
		RiseScene.class(P, S, d, api)    your class rose: you kneel on a round floor, and your own weapon
		                                 stands behind you, forty studs tall. d.tier 1 to 3: more of it each time.
	Both write the plan (shots, cues, P.tick) and return true; false when there is no you to copy (then
	client/Cinematics films where you stand, as before).
		RiseScene.LETTERS                the letters as strokes, for anything else that carves one
]]
local RiseScene = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max, min = math.rad, math.sin, math.cos, math.pi, math.max, math.min
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

RiseScene.HIGH = 900 -- (studs over where you stand)
local STONE, EDGE, WATER, DEAD = rgb(44, 44, 56), rgb(74, 74, 92), rgb(8, 9, 15), rgb(62, 62, 78)

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
-- every part your weapon is drawn with (Hunter/WeaponModels.pieces)
local function weaponPieces(model: Model): { BasePart }
	local ok, list = pcall(function()
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
		return require((shared :: any).Hunter.WeaponModels).pieces(model)
	end)
	return if ok then list else {}
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function smooth(x: number): number
	x = clamp01(x)
	return x * x * (3 - 2 * x)
end

-- strokes in a box 2 wide and 3.2 tall, its middle at 0, 0
RiseScene.LETTERS = {
	E = { { -1, -1.6, -1, 1.6 }, { -1, 1.6, 1, 1.6 }, { -1, 0, 0.6, 0 }, { -1, -1.6, 1, -1.6 } },
	D = { { -1, -1.6, -1, 1.6 }, { -1, 1.6, 0.3, 1.6 }, { 0.3, 1.6, 1, 0.9 }, { 1, 0.9, 1, -0.9 }, { 1, -0.9, 0.3, -1.6 }, { 0.3, -1.6, -1, -1.6 } },
	C = { { 1, 1.6, -0.3, 1.6 }, { -0.3, 1.6, -1, 0.9 }, { -1, 0.9, -1, -0.9 }, { -1, -0.9, -0.3, -1.6 }, { -0.3, -1.6, 1, -1.6 } },
	B = {
		{ -1, -1.6, -1, 1.6 }, { -1, 1.6, 0.5, 1.6 }, { 0.5, 1.6, 0.9, 1.2 }, { 0.9, 1.2, 0.9, 0.4 }, { 0.9, 0.4, 0.5, 0 }, { -1, 0, 0.5, 0 },
		{ 0.5, 0, 1, -0.45 }, { 1, -0.45, 1, -1.15 }, { 1, -1.15, 0.55, -1.6 }, { 0.55, -1.6, -1, -1.6 },
	},
	A = { { -1, -1.6, 0, 1.6 }, { 0, 1.6, 1, -1.6 }, { -0.6, -0.45, 0.6, -0.45 } },
	S = {
		{ 1, 1.6, -0.55, 1.6 }, { -0.55, 1.6, -1, 1.15 }, { -1, 1.15, -1, 0.45 }, { -1, 0.45, -0.55, 0 }, { -0.55, 0, 0.55, 0 },
		{ 0.55, 0, 1, -0.45 }, { 1, -0.45, 1, -1.15 }, { 1, -1.15, 0.55, -1.6 }, { 0.55, -1.6, -1, -1.6 },
	},
}
local NAMES = { "E", "D", "C", "B", "A", "S" }

-- ── the place ──────────────────────────────────────────────────────────────────────────────
-- K: at(x, y, z) a point of it (x along, z toward the lens, y over the water), part(...), light(...),
-- every(f(t, dt)), over(t0, t1, f(k)), cue(t, f), shot(...), a (your double), fx(name, ...)
local function place(P: any, S: any, api: any, color: Color3, class: string?): any
	local Actors = client("Actors")
	local body = S.char
	if not (Actors and body and S.folder) then
		return nil
	end
	local okA, a = pcall(Actors.double, S.folder, body)
	if not (okA and a and a.root) then
		return nil
	end
	local O = F(S.me.X, S.me.Y + RiseScene.HIGH, S.me.Z)
	local Pieces = client("FxPieces")
	local look = nil
	if Pieces then
		local ok, l = pcall(Pieces.look, { at = O.Position + UP * 3, dir = V(0, 0, 1), hue = color, me = true, tier = 5, ult = true, class = class, floor = O.Y, element = P.data and P.data.element })
		look = if ok then l else nil
	end
	local low = look ~= nil and look.low == true
	local K: any = { O = O, a = a, P = look, low = low, color = color, hot = color:Lerp(WHITE, 0.45), ticks = {}, made = 0 }
	function K.at(x: number, y: number, z: number): Vector3
		return (O * F(x, y, z)).Position
	end
	function K.part(size: Vector3, cf: CFrame, c: Color3, material: any, o: any?): BasePart
		o = o or {}
		local p = Instance.new((if o.wedge then "WedgePart" else "Part") :: any) :: any
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, o.floor == true
		p.CastShadow = o.shadow == true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if o.shape then
			p.Shape = o.shape
		end
		p.Size, p.CFrame, p.Color, p.Material = size, O * cf, c, material or M.Slate
		p.Transparency = o.clear or 0
		p.Name = o.name or "Set"
		p.Parent = S.folder
		K.made += 1
		return p
	end
	-- (a line of it that is lit is drawn as light, client/FxShipped: a lit bar is a lit bar)
	local Shipped = client("FxShipped")
	function K.lit(p: any)
		if p and Shipped then
			pcall(Shipped.wear, p)
		end
	end
	-- a piece, and the same piece upside down under the water: the water gives it back
	function K.stands(size: Vector3, cf: CFrame, c: Color3, material: any, o: any?): (BasePart, BasePart?)
		local p = K.part(size, cf, c, material, o)
		if low then
			return p, nil
		end
		local at = cf.Position
		local _, _, turn = cf:ToOrientation()
		local q = K.part(size, F(at.X, -at.Y, at.Z) * (if o and o.wedge then cf.Rotation * A(0, 0, pi) else A(0, 0, -turn)), c, material, { wedge = o and o.wedge, name = "Mirror" })
		return p, q
	end
	function K.light(at: Vector3, c: Color3, bright: number, range: number): any
		local holder = K.part(V(0.2, 0.2, 0.2), F(at), c, M.SmoothPlastic, { clear = 1, name = "Lamp" })
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = c, bright, range, false
		l.Parent = holder
		return l, holder
	end
	function K.every(f)
		table.insert(K.ticks, f)
	end
	function K.over(t0: number, t1: number, f: (number) -> ())
		local done = false
		K.every(function(t)
			if t >= t0 and not done then
				local k = clamp01((t - t0) / max(0.01, t1 - t0))
				f(k)
				done = k >= 1
			end
		end)
	end
	function K.cue(t: number, f: () -> ())
		P:at(t, f)
	end
	function K.fx(name: string, ...)
		api.call("SceneSfx", "fx", name, ...)
		if look and Pieces then
			pcall(Pieces[name], look, ...)
		end
	end
	function K.shot(seconds: number, e0: Vector3, e1: Vector3, a0: Vector3, a1: Vector3, o: any?)
		o = o or {}
		o.collide = false
		o.ease = o.ease or "smooth"
		P:shot(seconds, api.MOVES.dolly(e0, e1, a0, a1), o)
	end

	-- the dark, and the water
	local ink = rgb(5, 5, 9)
	for _, w in { { V(620, 300, 4), F(0, 80, -230) }, { V(620, 300, 4), F(0, 80, 230) }, { V(4, 300, 460), F(-290, 80, 0) }, { V(4, 300, 460), F(290, 80, 0) } } do
		K.part(w[1], w[2], ink, M.SmoothPlastic, { name = "Dark" })
	end
	K.part(V(620, 4, 460), F(0, 230, 0), ink, M.SmoothPlastic, { shadow = true, name = "Roof" })
	K.part(V(620, 2, 460), F(0, -64, 0), BLACK, M.SmoothPlastic, { name = "Dark" })
	K.part(V(620, 0.2, 460), F(0, -0.1, 0), WATER, M.SmoothPlastic, { clear = if low then 0 else 0.5, floor = true, name = "Water" })

	-- light on your double: one lamp that shows the face, one behind in the scene's own colour
	local key, keyAt = K.light(V(0, 6, 6), rgb(255, 240, 222), 1.5, 15)
	local rim, rimAt = K.light(V(0, 7, -5), color, 2.6, 16)
	K.key, K.rim = key, rim
	K.keyFrom, K.rimFrom = V(3.4, 5.6, 5.4), V(-3.4, 6.4, -4)
	K.every(function()
		local at = a.ground.Position
		keyAt.CFrame = F(at + K.keyFrom)
		rimAt.CFrame = F(at + K.rimFrom)
	end)

	-- the ring, far behind: dead stone, until something wakes it
	function K.ring(x: number, y: number, z: number, r: number)
		local n = if low then 18 else 32
		K.ringStone = {}
		for i = 1, n do
			local t = i / n * 2 * pi
			local deep = if i % 4 == 0 then 1.35 else 1
			local len = 2 * pi * r / n
			local cf = F(x + cos(t) * r, y + sin(t) * r, z) * A(0, 0, t)
			K.part(V(r * 0.13 * deep, len * 0.96, 4 * deep), cf, STONE:Lerp(BLACK, 0.25), M.Slate, { name = "RingStone" })
			table.insert(K.ringStone, K.part(V(0.5, len * 0.8, 0.6), F(x + cos(t) * r * 0.925, y + sin(t) * r * 0.925, z + 2) * A(0, 0, t), DEAD:Lerp(BLACK, 0.4), M.Slate, { name = "Carved" }))
		end
		local disc = K.part(V(0.4, r * 1.82, r * 1.82), F(x, y, z - 1) * A(0, pi / 2, 0), BLACK, M.SmoothPlastic, { shape = Enum.PartType.Cylinder, name = "Disc" })
		local glow = K.light(V(x, y, z + 14), color, 0, 60)
		disc.Transparency = 1 -- (nothing there until it wakes: a dead disc is a grey plate in the dark)
		-- (what wakes in it: arms of light that wind in to the middle and turn, each a stroke that comes to a point)
		local arms, woke = {}, 0
		local many, long = if low then 3 else 5, if low then 3 else 4
		for i = 1, many do
			for j = 0, long - 1 do
				local function spot(u: number): Vector3
					local t = i / many * 2 * pi - u * 2.5
					return V(cos(t), sin(t), 0) * r * (0.9 - 0.8 * u)
				end
				local from, to = spot(j / long), spot((j + 1.25) / long)
				local q = K.part(V(min(4.6, r * 0.1) * (1 - 0.72 * j / long), 0.2, (from - to).Magnitude), F(x, y, z - 0.6), color:Lerp(WHITE, 0.5 * j / long), M.Neon, { wedge = true, clear = 1, name = "Arm" })
				K.lit(q)
				local back = (to - from).Unit
				table.insert(arms, { p = q, cf = CFrame.fromMatrix((from + to) / 2, V(0, 0, 1):Cross(back), V(0, 0, 1), back), clear = 0.15 + 0.12 * j })
			end
		end
		local spun, shown = 0, -1
		K.every(function(_t: number, dt: number)
			if woke > 0 then
				spun += dt * 0.5 * woke
				for _, e in arms do
					e.p.CFrame = O * F(x, y, z - 0.6) * A(0, 0, spun) * e.cf
					if shown ~= woke then
						e.p.Transparency = 1 - (1 - e.clear) * woke
					end
				end
				shown = woke
			end
		end)
		K.wakeRing = function(k: number)
			woke = k
			disc.Transparency = 1 - min(1, k * 2)
			disc.Color = color:Lerp(BLACK, 0.97 - 0.1 * k)
			glow.Brightness = 3.4 * k
			for i, q in K.ringStone do
				-- (round from the bottom, both ways, and shut at the top)
				local round = math.abs(((i / n - 0.75) % 1 + 1) % 1 - 0.5) * 2 -- (1 at the bottom, 0 at the top)
				if k * 1.15 > 1 - round and not q:GetAttribute("On") then
					q:SetAttribute("On", true)
					q.Material, q.Color = M.Neon, K.hot
					K.lit(q)
				end
			end
		end
	end

	-- a standing stone: dark, cut slant at the top, two channels up its face, and a letter if it has one
	function K.stone(x: number, base: number, z: number, h: number, w: number, o: any?): any
		o = o or {}
		local at = F(x, base, z) * A(0, o.turn or 0, 0)
		local d = w * 0.34
		local s: any = { h = h, channels = {}, letter = {}, on = 0 }
		K.stands(V(w, h, d), at * F(0, h / 2, 0), STONE, M.Slate, { shadow = true, name = "Stone" })
		K.stands(V(d, w * 0.42, w), at * F(0, h + w * 0.21, 0) * A(0, pi / 2, 0), STONE, M.Slate, { wedge = true })
		for side = -1, 1, 2 do
			K.stands(V(w * 0.09, h * 0.98, d * 1.16), at * F(side * w * 0.47, h * 0.49, 0), EDGE, M.Slate, { name = "Stone" })
			local tall = h * 0.9
			K.stands(V(0.16, tall, 0.1), at * F(side * w * 0.34, tall / 2, d / 2 + 0.02), BLACK, M.SmoothPlastic, { name = "Channel" })
			-- (made long, so it is a line from the start: s.wake sizes it)
			local lit, under = K.stands(V(0.2, 1, 0.16), at * F(side * w * 0.34, 0.5, d / 2 + 0.03), o.color or color, M.Neon, { clear = 1 })
			K.lit(lit)
			K.lit(under)
			table.insert(s.channels, { lit, under, at * F(side * w * 0.34, 0, d / 2 + 0.03), tall })
		end
		if o.letter then
			local y = o.letterAt or min(h * 0.68, 9)
			local size = o.size or w * 0.29
			for _, l in RiseScene.LETTERS[o.letter] do
				local p, q = V(l[1], l[2], 0) * size, V(l[3], l[4], 0) * size
				local mid = (p + q) / 2
				local v = q - p
				local one, two = K.stands(V(v.Magnitude + 0.34, 0.34, 0.3), at * F(mid.X, y + mid.Y, d / 2 + 0.06) * A(0, 0, math.atan2(v.Y, v.X)), DEAD, M.Slate, { name = "Letter" })
				table.insert(s.letter, one)
				table.insert(s.letter, two)
			end
			s.at = at * F(0, y, d / 2)
		end
		local c = o.color or color
		local lamp = nil
		-- k 0 to 1: the light climbs the channels; the letter takes at `half`
		function s.wake(k: number)
			for _, ch in s.channels do
				local tall = max(0.1, ch[4] * k)
				for i = 1, 2 do
					local p = ch[i]
					if p then
						p.Transparency = if k > 0.01 then 0 else 1
						p.Size = V(0.2, tall, 0.16)
						local cf = ch[3] * F(0, tall / 2, 0)
						p.CFrame = O * (if i == 1 then cf else F(cf.X, -cf.Y, cf.Z))
					end
				end
			end
			if k >= (o.half or 0.5) and s.on == 0 then
				s.on = 1
				for _, p in s.letter do
					p.Material, p.Color = M.Neon, c:Lerp(WHITE, 0.12)
					K.lit(p)
				end
				if s.at and not lamp then
					lamp = K.light((s.at * F(0, 0, 2.2)).Position, c, 1.6, 15)
					s.lamp = lamp
				end
			end
		end
		return s
	end

	-- the light of the place (client/WorldLight): its own, for as long as it is on the screen
	local WL = client("WorldLight")
	local function dark(on: boolean)
		if WL and WL.scene then
			pcall(WL.scene, if on then color else nil)
		end
	end
	dark(true)
	P.cleanup = { function()
		dark(false)
		pcall(a.destroy, a)
	end }
	-- (the way back is a cut: there are nine hundred studs of air between)
	P.noBlend = true
	P.handBack = { keep = true }
	P.tick = function(t: number, dt: number)
		if not a.dead then
			a:step(dt / (P.scaled or 1))
		end
		for _, f in K.ticks do
			f(t, dt)
		end
		return true
	end
	-- the end of every one of them: the dark comes up, and you are where you were, with it still on you
	function K.home(feet: Vector3)
		local T = P.length
		K.cue(max(0, T - 0.2), function()
			api.sound("ab.whoosh.big", nil, { volume = 0.4, pitch = 0.75 })
			api.fadeTo(BLACK, 0.18)
		end)
		K.cue(max(0, T - 0.05), function()
			api.call("CombatFx", "groundRing", feet + UP * 0.15, color, 12, { dust = true })
			api.call("CombatFx", "emitAt", "motes", CFrame.new(feet + UP * 0.5), 20, color, 1.2)
		end)
	end
	return K
end
RiseScene.place = place

-- ── YOUR RANK ──────────────────────────────────────────────────────────────────────────────
local STEP, RISE, WIDE = 11, 1.5, 8.6
local TALL = { 13, 14, 15.5, 18, 21.5, 26 }
local function stepX(i: number): number
	return (i - 3) * STEP
end
local function stepY(i: number): number
	return 0.6 + i * RISE
end
-- how high the stair is at x (up the small treads between two steps as one slope)
local function stairY(x: number): number
	local i = math.clamp(math.floor((x + 3 * STEP) / STEP + 0.5), 0, 6)
	local from = x - stepX(i)
	local gap = STEP - WIDE
	if from > WIDE / 2 and i < 6 then
		return stepY(i) + RISE * clamp01((from - WIDE / 2) / gap)
	elseif from < -WIDE / 2 and i > 0 then
		return stepY(i) - RISE * clamp01((-from - WIDE / 2) / gap)
	end
	return stepY(i)
end
RiseScene.stairY = stairY

function RiseScene.rank(P: any, S: any, d: any, api: any): boolean
	local rank = math.clamp(math.floor(tonumber(d.rank) or 1), 1, 6)
	local was = math.clamp(math.floor(tonumber(d.from) or 0), 0, 6)
	local color = api.rankColor(rank)
	local K = place(P, S, api, color, nil)
	if not K then
		return false
	end
	local a = K.a
	-- the stair
	local edges = {}
	for i = 0, 6 do
		local x, y = stepX(i), stepY(i)
		K.stands(V(WIDE, y, 14), F(x, y / 2, 0), STONE:Lerp(BLACK, 0.15), M.Slate, { floor = true, shadow = true, name = "Step" })
		local one, two = K.stands(V(WIDE + 0.1, 0.16, 0.3), F(x, y - 0.1, 7), EDGE, M.Slate, { name = "Step" })
		local function lit(c: Color3)
			for _, q in { one, two } do
				if q then -- (on Low there is none under the water)
					q.Material, q.Color = M.Neon, c:Lerp(BLACK, 0.2)
					K.lit(q)
				end
			end
		end
		edges[i] = lit
		if i > 0 and i <= was and i < rank then
			lit(api.rankColor(i))
		end
		if i < 6 then
			local gap = STEP - WIDE
			for n = 1, 3 do
				local h = y + RISE * n / 4
				K.stands(V(gap / 3, h, 11), F(x + WIDE / 2 + gap * (n - 0.5) / 3, h / 2, 0), STONE:Lerp(BLACK, 0.3), M.Slate, { floor = true, name = "Step" })
			end
		end
	end
	local stones = {}
	for i = 1, 6 do
		local c = api.rankColor(i)
		stones[i] = K.stone(stepX(i), stepY(i), -4.4, TALL[i], 5.4, { letter = NAMES[i], color = c })
		if i <= was and i < rank then
			stones[i].wake(1)
		end
	end
	K.ring(stepX(rank) * 0.6 + 6, 30, -92, 46)

	-- you, one step down from it
	local x0, x1 = stepX(rank - 1), stepX(rank)
	local start, stand = K.at(x0 - 1.5, stairY(x0 - 1.5), 1.6), K.at(x1, stepY(rank), -1.2)
	a:sheathe(true)
	a:place(CFrame.lookAt(start, start + V(1, 0, 0)))
	a:snap("stand")
	local A1, B1, C1 = 1.35, 2.6, 3.4
	local touch = C1 - 0.42
	-- (what is heard: your boots on the stair, each stone as it wakes a note higher, your hand on yours, and
	-- its own voice when it takes: client/SceneSfx has the floor under it, the rise and the weight)
	P.hit, P.rise = C1, { sound = if rank >= 5 then "cine.whiteout" elseif rank >= 3 then "ab.charge.big" else "holy.rise", pitch = 1.1 - rank * 0.03, volume = 0.55 }
	for i = 0, 5 do
		K.cue(0.12 + i * 0.43, function()
			api.call("WorldSfx", "step", "hard", a.ground.Position, { volume = 2.4, prio = 3, pitch = 0.94 + (i % 2) * 0.08 })
			api.call("SceneSfx", "heard")
		end)
	end
	a:walk(V(stand.X, start.Y, start.Z), B1 - 0.15, {})
	K.every(function(t)
		if t < B1 then
			-- (the stair under the feet, and round to the stone at the end of it)
			local p = a.ground.Position
			local x = p.X - K.O.X
			local near = smooth((x - (x1 - 5)) / 5)
			local z = K.O.Z + 1.6 - 2.8 * near
			a.ground = F(p.X, K.O.Y + stairY(x), z) * A(0, -pi / 2 + (pi / 2) * smooth((t - (B1 - 0.55)) / 0.5), 0)
			a:_put()
		end
	end)
	K.cue(0, function()
		api.flash(BLACK, 1, 0.4)
		api.call("UiSounds", "play", "shimmer")
	end)
	-- (one who woke, or jumped a rank: the stones they passed take one after the other)
	for i = was + 1, rank - 1 do
		K.over(0.25 + (i - was) * 0.16, 0.6 + (i - was) * 0.16, function(k)
			stones[i].wake(k)
			if k > 0.4 then
				edges[i](api.rankColor(i))
			end
		end)
		K.cue(0.43 + (i - was) * 0.16, function()
			api.sound("bell.chime", K.at(stepX(i), stepY(i) + 8, -4), { volume = 0.6, pitch = 0.62 + i * 0.09 })
		end)
	end

	-- 1. all of it: the stones you have, the ones you haven't, and you, small
	local top = stepY(rank) + TALL[rank] + 2
	local back = max(30, top * 1.12)
	K.shot(A1, K.at(x0 - 15, 7.5, back + 7), K.at(x0 - 7, 6, back + 2), K.at(x0 + 2, top * 0.32, 0), K.at(x0 + 4, top * 0.36, 0), { ease = "out", fov = { 58, 53 } })
	-- 2. up the last step, over your shoulder
	P:shot(B1 - A1, function(k: number)
		local g = a.ground.Position
		local eye = g + V(-6.6 + 1.4 * k, 3.1 - 1.3 * k, 4.6 + 0.8 * k)
		return eye, g + V(2.6 - 1.4 * k, 4.2 + 1.6 * k, -1.6)
	end, { ease = "linear", fov = { 48, 44 }, roll = { -2, 0 }, collide = false })
	-- 3. your hand on it
	K.shot(C1 - B1, stand + V(6.4, 5.2, 0.9), stand + V(5.4, 4.9, 0.5), stand + V(0.1, 3.9, -1.1), stand + V(0.1, 4.1, -1.1), { ease = "out", fov = { 46, 40 } })
	K.cue(B1 - 0.05, function()
		a.path = nil
		a:place(CFrame.lookAt(stand, stand + V(0, 0, -1)))
		a:pose({ root = { 4, 10, 0 }, neck = { -8, -6, 0 }, ra = { 96, -4, 0 }, la = { -6, 10, 0 }, rl = { 10, 4 }, ll = { -12, 4 } }, 9)
		a:look(K.at(x1, stepY(rank) + 8, -3.4))
	end)
	K.over(touch, C1 + 0.2, function(k)
		stones[rank].wake(k)
	end)
	K.cue(touch, function()
		K.keyFrom = V(0.4, 5.4, -1.6)
		K.key.Color, K.key.Brightness = K.hot, 2.4
		api.call("UiSounds", "play", "unlock")
		api.sound("shield.hit", stand + V(0, 4, -1), { volume = 0.5, pitch = 0.7 })
		api.sound("earth.scrape", K.at(x1, stepY(rank) + 5, -4), { volume = 0.55, pitch = 0.75 })
	end)
	-- 4. it is yours: turned round to the world, the stone burning over you and the ring behind it
	local feet = stand + V(0, 0, 1.6)
	K.shot(1.65, feet + V(1, 0.9, 7.4), feet + V(3, 1.7, 14.5), feet + V(1.4, 4.4, 0), feet + V(3.6, 5.4, 0), { ease = "outExpo", fov = { 58, 60 }, roll = { 3, 0 } })
	K.cue(C1, function()
		a:look(nil)
		a:place(CFrame.lookAt(feet, feet + V(0, 0, 1)))
		a:sheathe(false)
		a:snap("recoil")
		a:stance(7)
		K.keyFrom, K.key.Color, K.key.Brightness = V(4, 4.6, 6), rgb(255, 240, 222), 1.7
		edges[rank](color)
		K.rim.Brightness = 4.5
		local face = K.at(x1, stepY(rank) + 8, -4)
		api.sound("bell.chime", face, { volume = 0.9, pitch = 0.62 + rank * 0.09 })
		api.sound("ab.boom.big", feet, { volume = 0.45 + rank * 0.05, pitch = 1.1 - rank * 0.05 })
		if rank >= 4 then
			api.sound("holy.swell", face, { volume = 0.5, pitch = 0.9 })
		end
		if rank >= 6 then
			api.sound("holy.choir", face, { volume = 0.6, pitch = 0.85 })
		end
		api.flash(WHITE, 0.4, 0.3)
		api.call("CombatFx", "impactFrame", "black")
		api.call("CombatFx", "shake", 0.6)
		K.fx("ring", feet + UP * 0.1, 15)
		K.fx("sparks", feet + UP * 1, 12)
		api.card({
			style = "badge", right = true, rank = rank, color = color, kicker = d.kicker or "RANK UP", title = NAMES[rank] .. "-RANK HUNTER", sub = d.words, hold = 1.3,
		})
	end)
	K.over(C1, C1 + 0.7, function(k)
		K.wakeRing(1 - (1 - k) ^ 2)
	end)
	-- (the ring turns behind you, and what broke comes down)
	K.cue(C1 + 0.4, function()
		api.sound("gate.whomp", K.at(stepX(rank), 20, -60), { volume = 0.7, pitch = 0.8 })
		api.sound("ab.debris", feet, { volume = 0.35 })
	end)
	K.cue(C1 + 1, function()
		api.sound("cine.shimmer", feet, { volume = 0.5, pitch = 0.95 })
	end)
	K.home(S.me - UP * 3)
	return true
end

-- ── YOUR CLASS ─────────────────────────────────────────────────────────────────────────────
-- (what stands with its point or its head in the water, and what stands on its foot, head up; the
-- others have neither: they stand the way you hold them, their face to the lens)
local PLANTED, LONG_ONES = {}, {}
for w in string.gmatch("sword greatsword rapier odachi katana twinswords tanto kunai katar dagger daggers sai falchion cleaver chainblade hookswords karambit spellblade hammer warhammer warclub warpick axe axes greataxe throwingaxes sickles tonfa mace flail claws", "%S+") do
	PLANTED[w] = true
end
for w in string.gmatch("staff scepter wand dewwand rod trident spear shieldspear lance javelin glaive halberd bardiche scythe kusarigama quill parasol", "%S+") do
	LONG_ONES[w] = true
end
-- your own weapon, as tall as `tall`, its point in the water (one with no point stands on its foot)
local function giant(K: any, model: Model, tall: number, at: CFrame): any
	local wrist: BasePart? = nil
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("WeaponWrist") and (wrist == nil or p.Name:find("Right")) then
			wrist = p
		end
	end
	local pieces = weaponPieces(model)
	if #pieces == 0 then
		return nil
	end
	-- (what is drawn only: the plain blocks under a mesh are there and unseen)
	local seen = {}
	for _, p in pieces do
		local ltm = 0
		pcall(function()
			ltm = (p :: any).LocalTransparencyModifier or 0
		end)
		if p.Transparency < 0.9 and ltm < 0.9 and not p:GetAttribute("KitHidden") then
			table.insert(seen, p)
		end
	end
	if #seen == 0 then
		return nil
	end
	-- (one hand's only: of a pair the right one, never the quiver on the back or what floats beside it)
	local function heldBy(p: BasePart): (string?, boolean)
		local host: any = p
		for _ = 1, 4 do
			local w = host:FindFirstChildOfClass("WeldConstraint") or host:FindFirstChildOfClass("Weld")
			host = w and w.Part0
			if not host then
				return nil, false
			elseif host:GetAttribute("WeaponPivot") then
				return nil, true
			elseif host:GetAttribute("WeaponWrist") then
				return tostring(host:GetAttribute("WeaponWrist")), false
			elseif not host:GetAttribute("WeaponPiece") then
				return host.Name, false
			end
		end
		return nil, false
	end
	local hands: { [string]: number } = {}
	local held = {}
	for _, p in seen do
		local by, floats = heldBy(p)
		if by and not floats then
			held[p] = by
			local v = p.Size
			hands[by] = (hands[by] or 0) + v.X * v.Y + v.Y * v.Z + v.X * v.Z
		end
	end
	local main: string? = nil
	for by, v in hands do
		if by ~= "Torso" and (main == nil or v > hands[main] * 1.05 or (by:find("Right") ~= nil and v > hands[main] * 0.95)) then
			main = by
		end
	end
	if main then
		for _, p in model:GetChildren() do
			if p:GetAttribute("WeaponWrist") == main then
				wrist = p :: BasePart
			end
		end
	end
	local frame = if wrist then wrist.CFrame else (seen[1] :: BasePart).CFrame
	local mine, points = {}, {}
	for _, p in seen do
		local rel = frame:ToObjectSpace(p.CFrame)
		if (main == nil or held[p] == main) and rel.Position.Magnitude < 9 then
			table.insert(mine, { p, rel })
			for n = 0, 7 do
				local h = p.Size / 2
				table.insert(points, rel * V(if n % 2 == 0 then h.X else -h.X, if n % 4 < 2 then h.Y else -h.Y, if n < 4 then h.Z else -h.Z))
			end
		end
	end
	if #mine == 0 then
		return nil
	end
	-- the way it is long, and the way it is wide, however it lies in the hand
	local middle = Vector3.zero
	for _, q in points do
		middle += q / #points
	end
	local function along(not1: Vector3?): Vector3
		local v = V(0.31, 0.86, 0.41)
		for _ = 1, 40 do
			local sum = Vector3.zero
			for _, q in points do
				local r = q - middle
				if not1 then
					r -= not1 * r:Dot(not1)
				end
				sum += r * r:Dot(v)
			end
			if sum.Magnitude < 1e-6 then
				break
			end
			v = sum.Unit
		end
		return v
	end
	local axis = along(nil)
	local wide = along(axis)
	wide -= axis * wide:Dot(axis)
	wide = if wide.Magnitude > 0.01 then wide.Unit else axis:Cross(V(0.3, 0.5, 0.8)).Unit
	local function span(v: Vector3): (number, number)
		local lo, hi = 1e9, -1e9
		for _, q in points do
			lo, hi = min(lo, q:Dot(v)), max(hi, q:Dot(v))
		end
		return lo, hi
	end
	local l0, l1 = span(axis)
	local w0, w1 = span(wide)
	local deep = axis:Cross(wide)
	local d0, d1 = span(deep)
	local long = max(0.5, l1 - l0)
	local mid = axis * ((l0 + l1) / 2) + wide * ((w0 + w1) / 2) + deep * ((d0 + d1) / 2)
	-- (the point is the end farther from the hand. A bow or a shield has none: its top is the end that
	-- is up as you stand, and its face looks away from the arm)
	local point = if math.abs(l1) >= math.abs(l0) then axis else -axis
	local family = tostring(model:GetAttribute("WeaponFamily"))
	local down = PLANTED[family] == true
	if not (down or LONG_ONES[family]) then
		if frame:VectorToWorldSpace(axis).Y < 0 then
			point = -axis
		else
			point = axis
		end
		local front = if mid.Magnitude > 0.05 and math.abs(mid:Dot(deep)) > 0.05 then deep * math.sign(mid:Dot(deep)) else deep
		if wide:Cross(point):Dot(front) < 0 then
			wide = -wide
			w0, w1 = -w1, -w0
		end
	end
	local upAxis = if down then -point else point
	local turn = CFrame.fromMatrix(Vector3.zero, wide, upAxis, wide:Cross(upAxis)):Inverse()
	local k = tall / long
	local sunk = if down then tall * 0.1 else 0
	local stand = Instance.new("Model")
	stand.Name = "Giant"
	stand:SetAttribute("Actor", true)
	stand.Parent = K.a.model.Parent
	local out = {}
	for _, m in mine do
		local ok, q = pcall(function()
			return m[1]:Clone()
		end)
		if ok and q then
			for _, c in q:GetChildren() do
				if not c:IsA("SurfaceAppearance") and not c:IsA("SpecialMesh") then
					c:Destroy()
				end
			end
			local rel = m[2]
			q.Size = m[1].Size * k
			q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
			q.CFrame = K.O * at * F(0, tall / 2 - sunk, 0) * turn * (F((rel.Position - mid) * k) * rel.Rotation)
			table.insert(out, { part = q, color = q.Color, material = q.Material })
			q.Parent = stand
		end
	end
	return { parts = out, tall = tall - sunk, wide = (w1 - w0) * k }
end

function RiseScene.class(P: any, S: any, d: any, api: any): boolean
	local tier = math.clamp(math.floor(tonumber(d.tier) or 1), 1, 3)
	local color = d.hue or api.rankColor(3 + tier)
	local K = place(P, S, api, color, S.char and S.char:GetAttribute("Class"))
	if not K then
		return false
	end
	local a = K.a
	-- the floor you kneel on
	for i, r in { 15, 12, 9 } do
		local h = 0.6 * i
		K.part(V(h, r * 2, r * 2), F(0, h / 2, 0) * A(0, 0, pi / 2), if i == 2 then EDGE:Lerp(BLACK, 0.3) else STONE, M.Slate, { shape = Enum.PartType.Cylinder, floor = true })
	end
	local n = if K.low then 16 else 28
	local seal = {}
	for i = 1, n do
		local t = i / n * 2 * pi
		table.insert(seal, K.part(V(0.22, 0.12, 2 * pi * 7.4 / n * 0.72), F(cos(t) * 7.4, 1.83, sin(t) * 7.4) * A(0, -t, 0), DEAD:Lerp(BLACK, 0.35), M.Slate, { name = "Carved" }))
	end
	local top = 1.8
	-- the stones round the back of it
	local stones = {}
	local count = 4 + tier * 2
	for i = 1, count do
		local side = if i % 2 == 0 then 1 else -1
		local far = math.ceil(i / 2)
		local t = rad(58 - far * 13) -- (out to the sides, then back)
		local r = 25 + far * 5
		table.insert(stones, K.stone(side * sin(t) * r * 1.15, 0, -cos(t) * r * 0.7 - 2, 11 + far * 4, 4.4, { turn = -side * t * 0.55 }))
	end
	local tall = 26 + tier * 5
	local arm = giant(K, a.model, tall, F(0, 0, -15))
	if arm then
		for _, q in arm.parts do
			q.part.Color, q.part.Material = q.color:Lerp(rgb(24, 24, 34), 0.8), M.SmoothPlastic
		end
	end
	K.ring(0, 25 + tier * 3, -96, 44 + tier * 3)
	K.light(V(-9, 17, 10), rgb(196, 210, 255), 1.5, 38)
	K.light(V(0, 5, -25), color, 2.2, 42)

	local feet = K.at(0, top, 0)
	a:place(CFrame.lookAt(feet, feet + V(0, 0, 1)))
	a:sheathe(true)
	a:snap("land")
	a:mood("resolute")
	K.keyFrom = V(3, 4.4, 5)
	local quick = S.short or d.quick == true
	local A1 = if quick then 0 else 0.7 + tier * 0.15
	local B1 = A1 + (if quick then 0.7 else 1)
	local C1 = B1 + (if quick then 0 else 0.55 + tier * 0.08)
	local D1 = 1.45 + tier * 0.1
	-- (heard: the thing in the water, the stones, the light going up it, and what your class is made of)
	local el = if type(d.element) == "string" then d.element else "steel"
	P.hit, P.rise = C1, { sound = if tier >= 3 then "cine.whiteout" else "ab.charge.big", pitch = 1.08 - tier * 0.05, volume = 0.55 }
	local far = K.at(0, 8, -14)
	K.cue(0.02, function()
		api.sound("water.boom", far, { volume = 0.6, pitch = 0.65 })
	end)
	if A1 > 0 then
		K.cue(A1 * 0.55, function()
			api.sound("water.flow", far, { volume = 0.7, pitch = 0.8 })
		end)
	end
	K.cue(A1 + 0.06, function()
		api.call("WorldSfx", "magic", el, "charge", feet, { volume = 0.9, prio = 3 })
		api.call("SceneSfx", "heard")
	end)
	for i = 1, 2 + tier do
		K.cue(A1 + (B1 - A1) * 0.3 + i * 0.14 + 0.2, function()
			api.sound("bell.chime", K.at(if i % 2 == 0 then 18 else -18, 12, -12), { volume = 0.5, pitch = 0.7 + i * 0.1 })
		end)
	end
	if C1 > B1 then
		K.cue(B1 + 0.05, function()
			api.sound("armor.rattle", feet, { volume = 0.5, pitch = 0.95 })
			api.sound("earth.rumble", far, { volume = 0.6, pitch = 0.8 })
		end)
	end
	K.cue(C1, function()
		api.call("WorldSfx", "magic", el, if tier >= 2 then "explosion" else "nova", feet, { volume = 0.9, prio = 3 })
		api.sound("ab.boom.big", feet, { volume = 0.6 + tier * 0.08, pitch = 1.06 - tier * 0.07 })
		api.sound("blade.draw", feet + UP * 3, { volume = 0.8, pitch = 0.85 })
	end)
	K.cue(C1 + 0.42, function()
		api.sound("gate.whomp", K.at(0, 25, -60), { volume = 0.7, pitch = 0.85 - tier * 0.04 })
		if tier >= 2 then
			api.sound(if tier == 3 then "holy.choir" else "holy.swell", K.at(0, 20, -20), { volume = 0.6, pitch = 0.85 })
		end
	end)
	K.cue(C1 + 1, function()
		api.sound("cine.shimmer", feet, { volume = 0.5, pitch = 0.9 })
	end)
	K.cue(0, function()
		api.flash(BLACK, 1, 0.4)
		api.call("UiSounds", "play", "shimmer")
	end)
	-- 1. down out of the dark: the water, the stones, the thing that stands there, and you at its foot
	if A1 > 0 then
		K.shot(A1, K.at(-17, 25, 40), K.at(-11, 13, 31), K.at(0, 12, -8), K.at(0, 10, -6), { ease = "out", fov = { 58, 54 }, roll = { -3, 0 } })
	end
	-- 2. low and close: it comes to you across the water
	K.shot(B1 - A1, feet + V(3.2, 1.5, 7.2), feet + V(2, 1.9, 5.6), feet + V(-0.2, 2.6, 0), feet + V(-0.1, 3.1, 0), { ease = "smooth", fov = { 46, 40 } })
	K.over(A1, C1, function(k)
		for i, q in seal do
			if k * 1.05 >= i / #seal and not q:GetAttribute("On") then
				q:SetAttribute("On", true)
				q.Material, q.Color = M.Neon, color
				K.lit(q)
			end
		end
	end)
	K.cue(A1 + 0.05, function()
		K.fx("gather", feet + UP * 2.4, C1 - A1 - 0.1, { R = 11 })
		a:look(feet + V(0.6, 5.5, 9))
	end)
	for i, s in stones do
		local t = A1 + (B1 - A1) * 0.3 + math.ceil(i / 2) * 0.14
		K.over(t, t + 0.5, s.wake)
	end
	-- 3. up it, as you get to your feet
	if C1 > B1 then
		K.shot(C1 - B1, feet + V(-2.6, 0.5, 13.5), feet + V(-1.8, 0.4, 11.8), K.at(0, tall * 0.3, -12), K.at(0, tall * 0.47, -12), { ease = "inOut", fov = { 66, 70 }, roll = { 3, 0 } })
	end
	if arm then
		-- (the light goes up it, from the water to the top)
		local climb, climbAt = K.light(V(3, 0, -9), K.hot, 0, 30)
		K.over(A1 + (B1 - A1) * 0.5, C1, function(k)
			climb.Brightness = 5 * min(1, k * 4)
			climbAt.CFrame = K.O * F(3, arm.tall * k, -9)
		end)
	end
	K.cue(B1, function()
		a:look(nil)
		a:pose("brace", 5)
	end)
	K.cue(B1 + (C1 - B1) * 0.55, function()
		a:pose("proud", 7)
	end)
	-- 4. and it is yours
	K.shot(D1, feet + V(-1.4, 0.7, 7.6), feet + V(-3, 1.5, 12 + tier), feet + V(0, 3.8, 0), feet + V(0, 6.6, -4), { ease = "outExpo", fov = { 58, 62 }, roll = { -3, 0 } })
	K.cue(C1, function()
		a:sheathe(false)
		a:snap("recoil")
		a:stance(8)
		a:mood("fierce")
		if arm then
			for _, q in arm.parts do
				q.part.Color, q.part.Material = q.color, q.material
			end
			for i = 1, if K.low then 1 else 3 do
				K.light(V(if i % 2 == 0 then 5 else -5, arm.tall * i / 3.4, -9), if i == 2 then rgb(255, 240, 226) else color, 1.3, 26)
			end
		end
		K.rim.Brightness = 3.2
		api.flash(WHITE, 0.3 + tier * 0.05, 0.3)
		api.call("CombatFx", "impactFrame", "black")
		api.call("CombatFx", "shake", 0.45 + tier * 0.15)
		K.fx("ring", feet + UP * 0.1, 12 + tier * 4)
		K.fx("sparks", feet + UP * 1.5, 10 + tier * 3)
		if tier >= 2 then
			K.fx("ring", K.at(0, 0.1, -15), 22 + tier * 5, { t0 = 0.1 })
		end
		K.fx("shafts", feet + UP * 7, 16 + tier * 4)
		if d.card then
			api.card(d.card)
		end
	end)
	K.over(C1, C1 + 0.7, function(k)
		K.wakeRing((1 - (1 - k) ^ 2) * (0.55 + tier * 0.15))
	end)
	K.home(S.me - UP * 3)
	return true
end

return RiseScene
