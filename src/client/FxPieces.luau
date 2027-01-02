--[[
	THE EFFECT PIECES (BitLeveling, client): what a blow is made of. Every effect in the game is put
	together from these and nothing else: a class's abilities (client/FxHands), weapon strings,
	monsters, Monarchs, the islands' big events, the cutscenes.

	THE SHAPE OF A BIG BLOW, in the order it happens:
	  gather    quiet: the world dims a little, one small bright point draws thin lines in to it
	  build     (big ones) what it is made of climbs out of the floor and winds up into a shape
	  smear     one or two frames of a body crossing the room
	  impact    one black frame with white shapes and lines running in to the blow (big blows only)
	  core      a small white-hot middle and long thin uneven rays, gone inside a quarter second
	  ground    the floor answers outward from the hit: slabs of its own stone, or spikes
	  ring      many short strokes racing outward, flat on the floor; a second one standing up
	  sparks    needles thrown up in a fan: they slow, fall, go out
	  shafts    dim beams of the colour behind it all, last to fade
	  cool      the middle going from white through its colour to dark
	  litter    a hundred small lit shards lying between the slabs
	  mark      what stays on the floor for a while, with its cracks burning out (embers)

	THE EASY WAY, for anyone:
		local FxPieces = require(client.FxPieces)
		local P = FxPieces.look({ at = pos, dir = dir, hue = Color3, accent = Color3?, me = bool })
		FxPieces.gather(P, pos, seconds)          -- while it winds up
		FxPieces.blow(P, pos, weight)             -- when it lands: 1 a light blow, 2 a heavy one,
		                                          -- 3 a skill, 4 a high-rank skill, 5 an ultimate,
		                                          -- 6 a Monarch's or a boss's biggest
	  blow's o: R (studs across its reach, else by weight), spikes = "crystal" | "ice" | "blade" |
	  "bone" | "plate" | "petal" | "stone" | "thorn", ground = false (nothing breaks), up = false (no standing
	  ring), frame = { models } (the black frame, with their shapes in it), dir, quiet = true
	  look's o: at, dir, hue (or element = "fire"...), accent, hot, deep, me (is it your own?),
	  tier 1..6, ult, floor (its height; else read from the world), class, model

	PIECE BY PIECE (P first; at a point, R studs of reach; o.t0 starts it later):
		gather(P, at, t, o)   smear(P, a, b, o)      impactFrame(P, at, models)   core(P, at, R, o)
		ground(P, at, R, o)   spikes(P, at, R, kind, o)   ring(P, at, R, o{up})   sparks(P, at, R, o)
		shafts(P, at, R, o)   cool(P, at, R, life)   mark(P, at, R, life)         dim(P, k, seconds)
		beam(P, a, b, w, o)   stroke(P, a, b, w, o)  line(P, a, b, w0, w1, life, o)
		cut(P, at, way, L, w, life)   split(P, a, b, o)
		tail(P, f, life, o)   bolt(P, a, b, o)       missile(P, a, b, time, kind, o)
		satellites(P, at(), n, o)   foes(points, most)
		build(P, focus(), t, o)   litter(P, at, R, o)   embers(P, at, R, life)   plumes, blessed (a Healer's)
		wave, airBlade, skyRain, dome, chain, clones, seal, plates, shockwall, pins, petals, frame, dust

	THE LIMITS. The core's white is small (WHITE studs at most) and gone in 0.25 s. The black frame
	comes at most once in two seconds and never with "Screen shake and flashes" off. Solid pieces are
	pooled and counted together, whoever's fight they're from (SOLID by quality); past that a blow is
	thinned, never dropped. Other people's blows are drawn at 0.6, without the black frame, the dim or
	the camera. Everything on the floor lies under a monster's warning marks (client/CombatWorld).
	On Low the solid shapes and the core stay and the haze goes.
]]
local FxPieces = {}
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any
FxPieces.made = 0 -- (pieces drawn so far, solid or line: the checks read it)
FxPieces.SOLID = { low = 54, base = 130, high = 280 } -- (solid pieces out at once, everybody's)
FxPieces.WHITE = 5.5
FxPieces.FRAME_EVERY = 2 -- (seconds between two black frames)

local Workspace = game:GetService("Workspace")

local V = Vector3.new
local A, F = CFrame.Angles, CFrame.new
local UP = V(0, 1, 0)
local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local WARM, PETAL, STEEL = rgb(255, 224, 168), rgb(255, 206, 214), rgb(188, 198, 214)
local cos, sin, pi, rad, floor, max, min, clamp = math.cos, math.sin, math.pi, math.rad, math.floor, math.max, math.min, math.clamp
local M_ = Enum.Material

local Fx: any, Bl: any = nil, nil
-- (how much a colour covers what is behind it, so it is still a colour on a pale floor: client/FxShipped)
local Mix: any = (require(script.Parent:WaitForChild("FxShipped")) :: any).mix
local function load()
	if not Fx then
		Fx = require((script.Parent :: any).CombatFx)
		Bl = require((script.Parent :: any).BlowFx)
	end
end
FxPieces._load = load
-- (client/BlowFx, for the crescents of a blade)
function FxPieces.blows(): any
	load()
	return Bl
end
local seed = 7
local function rnd(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end

-- ── the look: a hue, its heat, one accent ──
-- (hue: what you'd call it; hot: between it and white; accent: the needles'; deep: as it goes out)
local LOOKS: { [string]: { Color3 } } = {
	fire = { rgb(255, 82, 26), rgb(255, 190, 96), rgb(255, 208, 104), rgb(110, 10, 6) },
	frost = { rgb(92, 186, 255), rgb(206, 240, 255), rgb(236, 250, 255), rgb(16, 52, 116) },
	mana = { rgb(64, 122, 255), rgb(150, 214, 255), rgb(255, 146, 214), rgb(14, 24, 104) },
	holy = { rgb(255, 170, 34), rgb(255, 226, 140), rgb(255, 246, 214), rgb(150, 66, 6) },
	earth = { rgb(236, 128, 44), rgb(255, 204, 132), rgb(255, 196, 108), rgb(118, 30, 8) },
	water = { rgb(40, 150, 236), rgb(158, 230, 255), rgb(214, 250, 255), rgb(8, 44, 98) },
	life = { rgb(92, 214, 120), rgb(204, 255, 190), rgb(255, 214, 224), rgb(14, 78, 38) },
	lightning = { rgb(112, 140, 255), rgb(222, 230, 255), rgb(255, 232, 128), rgb(30, 26, 120) },
	wind = { rgb(96, 222, 190), rgb(214, 255, 240), rgb(236, 255, 250), rgb(12, 78, 70) },
	void = { rgb(138, 54, 255), rgb(212, 164, 255), rgb(255, 196, 88), rgb(44, 8, 96) },
	sound = { rgb(236, 92, 190), rgb(255, 196, 236), rgb(150, 230, 255), rgb(92, 14, 72) },
	venom = { rgb(150, 220, 40), rgb(226, 255, 140), rgb(214, 130, 255), rgb(44, 72, 8) },
	physical = { rgb(255, 142, 56), rgb(255, 218, 160), rgb(255, 220, 140), rgb(128, 26, 8) },
	blood = { rgb(232, 26, 44), rgb(255, 150, 120), rgb(255, 214, 160), rgb(88, 4, 14) },
	grave = { rgb(52, 206, 164), rgb(214, 255, 238), rgb(240, 224, 186), rgb(8, 56, 54) },
}
FxPieces.LOOKS = LOOKS
function FxPieces.look(o: any): any
	load()
	local L = LOOKS[o.element or ""]
	local hue = o.hue or (L and L[1]) or LOOKS.physical[1]
	local tier = clamp(o.tier or 3, 1, 6)
	local name = "low"
	pcall(function()
		name = Fx.tier()
	end)
	local low = Fx.quality().low == true
	local at = o.at or Vector3.zero
	local dir = o.dir or V(0, 0, -1)
	dir = if dir.Magnitude > 0.01 then dir.Unit else V(0, 0, -1)
	local side = V(-dir.Z, 0, dir.X)
	side = if side.Magnitude > 0.05 then side.Unit else V(1, 0, 0)
	local ground = o.floor
	if ground == nil then
		local _, _, y = Bl.surface(at)
		ground = if type(y) == "number" and at.Y - y < 16 then y else at.Y - 3
	end
	-- (the more is out already, whoever's it is, the less each new blow adds)
	local crowd = 0
	pcall(function()
		local c = Fx.counts()
		local most = Fx._sprites and Fx._sprites().caps().sprites or 90
		-- (and never past the particles a second this machine is given: client/CombatFx.share)
		local k = Fx.share(at) / max(0.05, Fx.quality().scale * (if low then 0.75 else 1))
		crowd = clamp(max(1 - k, (c.forms or 0) / (FxPieces.SOLID[name] or 130), (c.sprites or 0) / most), 0, 1)
	end)
	-- (a pale one, a steel weapon's: grey enough that what stays after the flash has a colour of its
	-- own, and only the flash is white)
	local pale = min(hue.R, hue.G, hue.B)
	if pale > 0.72 then
		hue = hue:Lerp(BLACK, 1 - 0.72 / pale)
	end
	local hot = o.hot or (if L and not o.hue then L[2] else hue:Lerp(WHITE, 0.62))
	local h, s, v = hue:ToHSV()
	return {
		at = at, dir = dir, right = side, floor = ground, element = o.element, class = o.class, model = o.model, me = o.me == true and not Watch.theirs, -- (a monster's blow is never yours, whatever drew it said)
	
		tier = tier, ult = o.ult == true, low = low, quality = name,
		-- (how much of it: by the machine, and whether it is your own)
		q = (if low then 0.42 elseif name == "high" then 1 else 0.7) * (if o.me then 1 else 0.6) * (1 - crowd * (if o.me then 0.35 else 0.6)),
		s = 0.8 + tier * 0.1 + (if o.ult then 0.3 else 0),
		hue = hue, hot = hot, accent = o.accent or (if L then L[3] else hot), deep = o.deep or (if L and not o.hue then L[4] else Color3.fromHSV(h, min(1, s * 1.1), v * 0.36)),
		-- (the line pieces' names for them)
		burns = o.burns or o.element == "fire" or o.element == "physical" or o.element == "earth" or o.element == "blood",
		core = hue, glow = hot, dark = hue:Lerp(BLACK, 0.72), n = 0, grade = 0, -- (grade, second: client/FxGrade)
		 targets = o.targets or {}, to = o.to or at,
	}
end
-- its colour as it cools: 0 white-hot, 0.2 hot, 0.5 its hue, 0.8 deep, 1 dead
function FxPieces.heat(P: any, k: number): Color3
	if k < 0.2 then
		return WHITE:Lerp(P.hot, k * 5)
	elseif k < 0.5 then
		return P.hot:Lerp(P.hue, (k - 0.2) / 0.3)
	elseif k < 0.8 then
		return P.hue:Lerp(P.deep, (k - 0.5) / 0.3)
	end
	return P.deep:Lerp(BLACK, (k - 0.8) * 4)
end
local heat = FxPieces.heat

local function count(P: any, n: number, least: number?): number
	return max(least or 1, floor(n * P.q + 0.5))
end
local function cap(P: any): number
	return FxPieces.SOLID[P.quality] or FxPieces.SOLID.base
end
local function part(P: any, shape: Enum.PartType?, props: any, life: number, f: (BasePart, number) -> ())
	P.n += 1
	FxPieces.made += 1
	props.Name = props.Name or "Piece"
	if props.Material == nil then
		props.Material = M_.Neon
	end
	if P.shift then
		-- (a wind-up goes along with whoever is casting)
		local go, was, g = P.shift, Vector3.zero, f
		f = function(p, k)
			p.CFrame -= was
			g(p, k)
			was = go()
			p.CFrame += was
		end
	end
	Fx.livePart(shape, props, life, f, if P.me then cap(P) else cap(P) * 0.75)
end
FxPieces.part = part
local function spr(name: string, kind: string?): any
	local s = Fx._sprites and Fx._sprites()
	-- (whether there's room for it is settled when it is drawn: your own always finds some)
	return if s and s.has(name) then s else nil
end
FxPieces.sprites = spr
local function lit(x: number): number
	return Fx.bright(1 + (x - 1) * 0.5)
end
local function later(t: number?, f: () -> ())
	if not t or t <= 0 then
		f()
	else
		Fx.later(t, function()
			Watch.try("a move's later piece", f)
		end)
	end
end
FxPieces.later = later
local function out(k: number): number
	return 1 - (1 - k) ^ 3
end
local function onFloor(P: any, at: Vector3, y: number?): Vector3
	return V(at.X, P.floor + (y or 0.08), at.Z)
end
local function flat(d: Vector3): Vector3
	local f = V(d.X, 0, d.Z)
	return if f.Magnitude > 0.01 then f.Unit else V(0, 0, -1)
end
local function round(a: number): Vector3
	return V(cos(a), 0, sin(a))
end
FxPieces.onFloor, FxPieces.flat, FxPieces.round, FxPieces.count = onFloor, flat, round, count
local function camera(): CFrame?
	local ok, cf = pcall(function()
		return (Workspace.CurrentCamera :: any).CFrame
	end)
	return if ok then cf else nil
end
-- is this near enough for the whole picture to answer it (yours always is)?
local function near(P: any, at: Vector3): boolean
	if P.me then
		return true
	end
	local c = camera()
	return c ~= nil and (c.Position - at).Magnitude < 60
end

-- ══ lines of light that taper: pooled Beams, always facing you ══
local lines: { any } = {}
FxPieces.LINES = { low = 60, base = 120, high = 230 }
local lineHome: BasePart? = nil
local GLOW = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- (Roblox's own soft round light)
-- A STROKE NEVER FILLS YOUR SCREEN BY COMING TOO CLOSE: a trail of a friend's wall, under two studs broad, went by two
-- studs before the lens and was 40% of the picture. None is broader than this share of its distance to the lens;
-- your own may be (it is your move), and in a scene the camera is where the scene wants it
FxPieces.NEAR = { mine = 0.5, theirs = 0.16 }
local eyeAt: Vector3?, eyeT, scene = nil, -1, false
local function broadest(P: any, a: Vector3, b: Vector3): number
	local now = os.clock()
	if now - eyeT > 0.006 or now < eyeT then
		eyeT = now
		local ok, at, free = pcall(function()
			local cam = Workspace.CurrentCamera :: any
			return cam.CFrame.Position, cam.CameraType == Enum.CameraType.Scriptable
		end)
		eyeAt, scene = if ok then at else nil, ok and free == true
	end
	if not eyeAt then
		return math.huge
	end
	local ab = b - a
	local long = ab:Dot(ab)
	local u = if long > 1e-6 then clamp((eyeAt - a):Dot(ab) / long, 0, 1) else 0
	return (a + ab * u - eyeAt).Magnitude * (if P.me or scene then FxPieces.NEAR.mine else FxPieces.NEAR.theirs)
end
local function takeLine(P: any): any?
	-- (graphics turned down: the lines made on High are there, and stay out of it)
	local most = floor((FxPieces.LINES[P.quality] or 72) * (if P.me then 1 else 0.6))
	local spare: any, fading: any = nil, nil
	if lineHome and #lines > 0 then
		-- (swept out of the world with everything in it: start again, or every line after that is drawn nowhere)
		if not Watch.alive(lineHome) then
			lineHome = nil
			table.clear(lines)
		end
	end
	for i, l in lines do
		if i > most then
			break
		elseif not l.busy then
			l.busy, l.own, l.gen, l.k = true, P.me == true, (l.gen or 0) + 1, 0
			return l
		elseif P.me and not l.own and (not spare or l.gen < spare.gen) then
			spare = l
		elseif P.me and l.own and (l.k or 0) > 0.35 and (not fading or l.k > fading.k) then
			fading = l
		end
	end
	if #lines >= most then
		-- (full: your own move always gets its line, from somebody else's, or from what is going out of
		-- the move before it)
		spare = spare or fading
		if spare then
			spare.own, spare.gen, spare.k = true, spare.gen + 1, 0
			return spare
		end
		Watch.lost((if P.me then "your own" else "somebody else's") .. " line")
		return nil
	end
	local ok, l = pcall(function()
		if not (lineHome and lineHome.Parent) then
			local p = Instance.new("Part")
			p.Name = "FxLines"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Transparency = 1
			p.Size = V(0.1, 0.1, 0.1)
			p.CFrame = F(0, 0, 0)
			p.Parent = Fx.poolFolder()
			lineHome = p
			table.clear(lines)
		end
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = lineHome, lineHome
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.Segments = 10
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Enabled = false
		beam.Parent = lineHome
		return { a = a, b = b, beam = beam, busy = true, own = P.me == true, gen = 1 }
	end)
	if not ok then
		Watch.fail("a line of light", l)
		return nil
	end
	table.insert(lines, l)
	return l
end
-- how much of the lines a move of P may still take (0..1): yours may take everybody else's too
function FxPieces.room(P: any): number
	local most = floor((FxPieces.LINES[P.quality] or 72) * (if P.me then 1 else 0.6))
	local n = 0
	for i, l in lines do
		if i > most then
			break
		elseif l.busy and (l.own or not P.me) then
			n += 1
		end
	end
	return 1 - n / most
end
-- how many are out now
function FxPieces.linesOut(): number
	local n = 0
	for _, l in lines do
		if l.busy then
			n += 1
		end
	end
	return n
end
-- a line from a to b, w0 wide at a and w1 at b, for `life` seconds. o: bend (Vector3: how far its
-- middle bows), color, color1 (its far end), tr, bright, grow (it shoots out from a in the first
-- fifth), fold (it leaves from a), t0, move (Vector3: it drifts), soft (both ends fade in), brush (a stroke:
-- quick at its root, thinning away at its tip)
function FxPieces.line(P: any, a: Vector3, b: Vector3, w0: number, w1: number, life: number, o: any?)
	o = o or {}
	if P.lift then
		-- (one of client/FxLift's: bolder, and longer in sight. A straight line never past a stud, that would be a
		-- strip; one that bows and runs out to a point may be broad at its root)
		local broad = if o.bend and o.bend.Magnitude > 0.05 and min(w0, w1) < 0.6 then 5.5 else 0.95
		w0, w1 = max(w0, min(if w0 > w1 then broad else 0.95, w0 * P.lift)), max(w1, min(if w1 > w0 then broad else 0.95, w1 * P.lift))
		life *= P.stay
	end
	later(o.t0, function()
		local l = takeLine(P)
		if not l then
			return
		end
		FxPieces.made += 1
		local bend = o.bend or Vector3.zero
		local tr = o.tr or 0
		pcall(function()
			local c0, c1 = o.color or P.hot, o.color1 or o.color or P.hue
			l.beam.Color = ColorSequence.new(c0, c1)
			l.beam.LightEmission, l.beam.Brightness = Mix(c0, c1, o.bright or 4)
			-- (broad and straight, or broad all along: soft at its sides, or it is a strip of paper)
			local broad = min(w0, w1) > 1 or (max(w0, w1) > 1 and bend.Magnitude < 0.05)
			local skin = if broad then Fx.shown(GLOW) else ""
			if l.beam.Texture ~= skin then
				l.beam.Texture, l.beam.TextureMode, l.beam.TextureLength, l.beam.TextureSpeed = skin, Enum.TextureMode.Stretch, 1, 0
			end
			l.beam.Enabled = true
		end)
		local gen = l.gen
		local function pose(k: number)
			local from, to = a, b
			if P.shift and not o.still then
				local go = P.shift()
				from += go
				to += go
			end
			if o.move then
				from += o.move * k
				to += o.move * k
			end
			local g = if o.grow then out(min(1, k * 5)) else 1
			local f = if o.fold then clamp((k - 0.35) / 0.65, 0, 1) else 0
			local s, e = from:Lerp(to, f), from:Lerp(to, g)
			local way = e - s
			local L = way.Magnitude
			local mid = way / 3 + bend * (4 / 3) * (g - f)
			l.a.CFrame = CFrame.lookAt(s, s + mid + V(0, 1e-3, 1e-3)) * A(0, pi / 2, 0)
			local mid2 = way / 3 - bend * (4 / 3) * (g - f)
			l.b.CFrame = CFrame.lookAt(e, e + mid2 + V(0, 1e-3, 1e-3)) * A(0, pi / 2, 0)
			l.beam.CurveSize0, l.beam.CurveSize1 = min(L, mid.Magnitude), min(L, mid2.Magnitude)
			local thin = 1 - k * k * 0.8
			local most = broadest(P, s, e)
			l.beam.Width0, l.beam.Width1 = min(w0 * thin, most), min(w1 * thin, most)
			local t = tr + (1 - tr) * k ^ (o.linger and 1.2 or 2.5)
			if o.brush then
				-- (a stroke of a brush: it comes in quickly at its root and thins away to nothing at its tip)
				l.beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.14, t), NumberSequenceKeypoint.new(0.6, t + (1 - t) * 0.12), NumberSequenceKeypoint.new(1, 1) })
			else
				l.beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if o.soft then 1 else t), NumberSequenceKeypoint.new(if o.soft then 0.3 else 0.5, t), NumberSequenceKeypoint.new(1, if o.soft then 1 else t) })
			end
		end
		pcall(pose, 0)
		Fx.animate(life, function(k)
			if l.gen == gen then
				l.k = k
				pose(k)
			end
		end, function()
			if l.gen ~= gen then
				return
			end
			l.busy = false
			pcall(function()
				l.beam.Enabled = false
			end)
		end)
	end)
end
local line = FxPieces.line

local stroke: any = nil
-- A TAIL: one line whose head is at f(t) and whose end is where that was `lag` seconds ago. f takes
-- seconds. o: w, color, color1, lag, bright, tr, t0
function FxPieces.tail(P: any, f: (number) -> Vector3, life: number, o: any?)
	o = o or {}
	later(o.t0, function()
		local l = takeLine(P)
		if not l then
			return
		end
		FxPieces.made += 1
		local lag, w, tr = o.lag or 0.12, o.w or 0.4, o.tr or 0
		pcall(function()
			l.beam.Color = ColorSequence.new(o.color or P.hot, o.color1 or P.hue)
			l.beam.LightEmission, l.beam.Brightness = Mix(o.color or P.hot, o.color1 or P.hue, o.bright or 4)
			l.beam.Transparency = NumberSequence.new(tr, 1)
			l.beam.Width0, l.beam.Width1 = w, 0
			l.beam.Texture = ""
			l.beam.Enabled = true
		end)
		local gen = l.gen
		Fx.animate(life + lag * 0.7, function(k)
			if l.gen ~= gen then
				return
			end
			local t = k * (life + lag * 0.7)
			local a, b, c = f(min(t, life)), f(clamp(t - lag * 0.5, 0, life)), f(clamp(t - lag, 0, life))
			if P.shift then
				local go = P.shift()
				a, b, c = a + go, b + go, c + go
			end
			-- (bent through where it was half-way back, so an orbit's tail is round)
			local ab, bc = b - a, c - b
			if ab.Magnitude + bc.Magnitude < 0.02 then
				l.beam.Width0 = 0
				return
			end
			l.beam.Width0 = min(w, broadest(P, a, c))
			local n0 = if ab.Magnitude > 1e-3 then ab else bc
			local n1 = if bc.Magnitude > 1e-3 then bc else ab
			l.a.CFrame = CFrame.lookAt(a, a + n0 * 2 - n1 + V(0, 1e-3, 1e-3)) * A(0, pi / 2, 0)
			l.b.CFrame = CFrame.lookAt(c, c + n1 * 2 - n0 + V(0, 1e-3, 1e-3)) * A(0, pi / 2, 0)
			local L = (c - a).Magnitude
			l.beam.CurveSize0, l.beam.CurveSize1 = L * 0.34, L * 0.34
		end, function()
			if l.gen ~= gen then
				return
			end
			l.busy = false
			pcall(function()
				l.beam.Enabled = false
			end)
		end)
	end)
end
-- A BOLT: a broken line from a to b, never the same twice. o: w, life, t0, color
function FxPieces.bolt(P: any, a: Vector3, b: Vector3, o: any?)
	o = o or {}
	local L = (b - a).Magnitude
	if L < 0.5 then
		return
	end
	local n = clamp(floor(L / 3 + 1.5), 2, if P.low then 4 else 7)
	local cf = CFrame.lookAt(a, b, if math.abs((b - a).Unit.Y) > 0.98 then V(1, 0, 0) else UP)
	local from, w = a, o.w or 0.3
	if w > 0.85 then
		-- (a thick one is strands round a thick one, each broken its own way: one line this wide is a band)
		for _ = 1, if P.low then 1 else 2 do
			FxPieces.bolt(P, a, b, { w = w * 0.35, life = (o.life or 0.24) * 1.2, t0 = o.t0, color = P.hue, bright = 5 })
		end
		w = 0.85
	end
	for i = 1, n do
		local u = i / n
		local off = if i == n then 0 else L * 0.075
		local to = (cf * F((rnd() - 0.5) * 2 * off, (rnd() - 0.5) * 2 * off, -L * u)).Position
		line(P, from, to, w * (1.1 - u * 0.4), w * (1.1 - u * 0.4), o.life or 0.24, { t0 = (o.t0 or 0) + u * 0.03, color = o.color or P.hot, color1 = o.color or P.hot, bright = o.bright or 7 })
		if i > 1 and i < n and i % 2 == 0 and not P.low then
			local d = (to - from).Unit
			line(P, to, to + (d + V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * 1.6).Unit * L * 0.14, w * 0.5, 0.01, (o.life or 0.24) * 0.7, { t0 = (o.t0 or 0) + u * 0.03, color = P.hue, bright = 5 })
		end
		from = to
	end
end
-- WHAT IS THROWN, solid, so it is seen going. kind: "shard" (a crystal), "knife" (a dark sliver),
-- "rock" (the floor's own stone, burning), "plate" (steel, turning), "arrow" (a shaft and its
-- feathers), "seed" (a small warm light in two leaves), "disc" (a shield), "ring" (a chakram), "line" (only its tail)
local THROWN: { [string]: any } = {
	shard = { gem = "double", size = V(0.42, 1.7, 0.42), mat = "Neon", w = 0.5, turn = 9 },
	knife = { shape = "Wedge", size = V(0.1, 1.5, 0.42), mat = "SmoothPlastic", dark = true, w = 0.34, turn = 0 },
	rock = { gem = "boulder", size = V(1, 1, 1), mat = "Slate", stone = true, w = 1.1, turn = 5, tumble = true },
	plate = { size = V(1.1, 1.5, 0.22), mat = "Metal", steel = true, w = 0.7, turn = 12, tumble = true },
	arrow = { size = V(0.12, 2.6, 0.12), mat = "Neon", w = 0.3, turn = 0, feather = true },
	seed = { gem = "petal", size = V(0.6, 1, 0.5), mat = "Neon", w = 0.5, turn = 7 },
	disc = { shape = "Cylinder", size = V(0.24, 2.5, 2.5), mat = "Metal", steel = true, w = 0.9, turn = 0, flat = true }, -- (a shield, let go)
	ring = { shape = "Cylinder", size = V(0.1, 1.9, 1.9), mat = "Neon", w = 0.6, turn = 0, flat = true }, -- (a chakram)
	line = { w = 0.34 },
}
FxPieces.THROWN = THROWN
-- one of them carried along f(t) for `life` seconds
local function carried(P: any, kind: string, size: number, f: (number) -> Vector3, life: number, o: any)
	local K = THROWN[kind] or THROWN.shard
	later(o.t0, function()
		if K.size then
			local gem = K.gem and Fx.gems()
			local color = if K.dark then P.deep:Lerp(BLACK, 0.5) elseif K.stone then rgb(96, 84, 78):Lerp(P.hue, 0.25) elseif K.steel then STEEL:Lerp(P.dark, 0.4) else P.hot:Lerp(P.hue, 0.25)
			local s = K.size * size
			local a0 = rnd() * 6
			part(P, if gem then nil elseif K.shape then (Enum.PartType :: any)[K.shape] elseif K.gem then Enum.PartType.CornerWedge else nil, { Name = "Thrown", Gem = if gem then K.gem else nil, Size = s, CFrame = F(f(0)), Color = color, Material = (M_ :: any)[K.mat] }, life, function(p, k)
				local t = k * life
				local at, was = f(t), f(max(0, t - 0.02))
				local way = at - was
				if way.Magnitude < 1e-3 then
					way = f(0.02) - f(0)
				end
				if way.Magnitude < 1e-3 then
					way = P.dir
				end
				local cf = CFrame.lookAt(at, at + way, if math.abs(way.Unit.Y) > 0.98 then V(1, 0, 0) else UP) * A(-pi / 2, 0, 0)
				if K.flat then
					-- (lying on the air, leaning into its curve)
					cf = CFrame.lookAt(at, at + way, UP) * A(0.12, 0, 0.3) * A(0, 0, pi / 2)
				elseif K.tumble then
					cf *= A(t * K.turn, t * K.turn * 0.6, a0)
				else
					cf *= A(0, t * K.turn + a0, 0)
				end
				p.CFrame = cf
				-- (what stays up: it comes from nothing and goes to nothing)
				if o.fades then
					p.Size = s * clamp(min(k / 0.06, (1 - k) / 0.08), 0.02, 1)
				end
			end)
			if K.feather and not P.low and not o.fades then
				part(P, nil, { Name = "Fletch", Size = V(0.5, 0.6, 0.05) * size, CFrame = F(f(0)), Color = P.hue:Lerp(BLACK, 0.2), Material = M_.SmoothPlastic }, life, function(p, k)
					local t = k * life
					local at, was = f(t), f(max(0, t - 0.02))
					local way = if (at - was).Magnitude > 1e-3 then (at - was).Unit else P.dir
					p.CFrame = CFrame.lookAt(at - way * 1.2 * size, at, if math.abs(way.Y) > 0.98 then V(1, 0, 0) else UP) * A(-pi / 2, 0, 0)
				end)
			end
		end
		if o.tail ~= false then
			FxPieces.tail(P, f, life, { w = if P.fig and not o.fades and not o.w then min(K.w * size * 1.7, 0.98) else min(K.w * size, 0.9 + size * 0.2) * (o.w or if o.fades then 0.5 else 1), lag = o.lag or 0.1, tr = if o.fades then 0.35 else 0, color = if K.stone and not P.burns then P.hue else nil })
		end
	end)
end
function FxPieces.missile(P: any, a: Vector3, b: Vector3, time: number, kind: string, o: any?)
	o = o or {}
	local arc = o.arc or Vector3.zero
	time = max(0.05, time)
	carried(P, kind, o.size or 1, function(t)
		local u = clamp(t / time, 0, 1)
		-- (it leaves slower than it lands)
		u = u * (0.72 + 0.28 * u)
		return a:Lerp(b, u) + arc * sin(u * pi)
	end, time, { t0 = o.t0, lag = min(0.16, time * 0.7) })
end
-- WHAT GOES ROUND SOMEBODY for a while. at: () -> Vector3 (they walk). o: kind, life, R, turns (a
-- second), h (how high), size, tail (long)
function FxPieces.satellites(P: any, at: () -> Vector3, n: number, o: any)
	local life, R, turns = o.life or 3, o.R or 3, o.turns or 0.6
	for i = 1, n do
		local a0 = i / n * 2 * pi
		local phase = i * 1.7
		carried(P, o.kind or "shard", (o.size or 1) * (0.75 + P.s * 0.2), function(t)
			local a = a0 + t * turns * 2 * pi
			local r = R * out(min(1, t / 0.25))
			return at() + round(a) * r + UP * ((o.h or 0) + sin(t * 2.2 + phase) * 0.25)
		end, life, { fades = true, lag = if o.tail or o.kind == "line" then 0.26 else 0.12, tail = i % 2 == 1 or o.tail or not P.low })
	end
end

-- ══ the ten pieces of a big blow ══

-- the world goes darker round a big blow, for you and those close by (k 0..1)
function FxPieces.dim(P: any, k: number, seconds: number)
	-- (somebody else's never darkens your picture: with a few of them round you it went dark and light all fight long)
	if Watch.theirs then
		return
	end
	if near(P, P.at) then
		local ok, post = pcall(require, (script.Parent :: any).PostFx)
		if ok and post then
			post.dim(k * (if P.me then 0.8 else 0.5), seconds, P.hue)
		end
	end
end

-- QUIET BEFORE: one bright point, thin lines drawn in to it. at: a Vector3, or a function giving
-- one (a hand, a blade's tip). o: R (how far the lines come from), dim (0..1), big
function FxPieces.gather(P: any, at: any, t: number, o: any?)
	o = o or {}
	if t < 0.06 then
		return
	end
	local function here(): Vector3
		return if typeof(at) == "Vector3" then at else at()
	end
	local R = o.R or (2.2 + P.tier * 0.5)
	local big = (o.big or (0.55 + P.tier * 0.13)) * (if P.ult then 1.5 else 1)
	if o.dim then
		FxPieces.dim(P, o.dim, t)
	end
	local p0 = here()
	-- (the point: hardly there, then small and very bright; it holds its breath just before)
	local s = spr("glow")
	if s then
		s.emit("glow", { own = P.me, at = p0, follow = P.shift, life = t, size = { { 0, big * 0.4 }, { 0.8, big * 2.6 }, { 1, big * 1.4 } }, alpha = { { 0, 0 }, { 0.3, 0.55 }, { 1, 0.9 } }, color = P.hue, bright = lit(2.4) })
		s.emit("dot", { own = P.me, at = p0, follow = P.shift, life = t, size = { { 0, 0.05 }, { 0.8, big * 0.9 }, { 1, big * 0.6 } }, alpha = { { 0, 0.2 }, { 0.5, 1 }, { 1, 1 } }, color = P.hot, color1 = WHITE, bright = lit(4) })
	end
	if spr("needles") then
		spr("needles").emit("needles", { own = P.me, at = p0, follow = P.shift, delay = t * 0.45, life = t * 0.55, size = { { 0, big * 1 }, { 0.8, big * 5 }, { 1, big * 2 } }, alpha = { { 0, 0 }, { 0.4, 0.8 }, { 1, 1 } }, color = P.hot, bright = lit(3), rot = rnd() * 360, spin = 25 })
	end
	-- (the lines come in, more and faster toward the end)
	for i = 1, count(P, o.n or 10, 4) do
		local u = (i - 1) / 10
		local d = V(rnd() - 0.5, (rnd() - 0.35) * 0.9, rnd() - 0.5)
		d = if d.Magnitude > 0.05 then d.Unit else UP
		local far = R * (0.7 + rnd() * 0.8)
		line(P, p0 + d * far, p0 + d * big * 0.4, 0.02, 0.09, max(0.12, t * 0.34), { t0 = t * (0.12 + 0.5 * math.sqrt(u)), fold = true, grow = true, color = P.hue, color1 = P.hot, tr = 0.1, bright = 3 })
	end
	if P.me then
		Fx.light(p0, P.hue, 3 + P.tier * 0.6, 10, 16, t)
	end
end

-- THE BUILD-UP of a big move, over the whole of its wind-up: heat gathers in the floor underfoot,
-- rings run in, what it is made of climbs out of the floor and winds up and in, a shape opens
-- overhead, and all of it closes to the hand on the last beat. It goes along with whoever casts it
-- (P.shift). focus: () -> Vector3, where it ends. o: kind (FxPieces.missile's), n, R, high
function FxPieces.build(P: any, focus: () -> Vector3, t: number, o: any?)
	o = o or {}
	if t < 0.12 then
		return
	end
	local big = P.ult or P.weight == 6
	local R = o.R or (if big then 5.5 + P.tier * 0.35 else 3 + P.tier * 0.2)
	local high = o.high or (if big then 6.5 else 4)
	local home = focus()
	local g = onFloor(P, P.at, 0)
	local pl = spr("molten", "plane")
	if pl then
		pl.plane("molten", { own = P.me, at = g + UP * 0.08, normal = UP, follow = P.shift, life = t + 0.12, size = { { 0, R * 0.5 }, { 0.85, R * 1.7 }, { 1, R * 0.9 } }, alpha = { { 0, 0 }, { 0.5, 0.55 }, { 0.9, 1 }, { 1, 0 } }, color = P.deep:Lerp(P.hue, 0.5), color1 = P.hot, bright = lit(2.6), rot = rnd() * 360, spin = 30 })
	end
	local rd = spr("ringdash", "plane")
	if rd then
		for i = 0, (if o.rings == false then -1 elseif big and not P.low then 2 else 0) do
			local t0 = t * i * 0.27
			rd.plane("ringdash", { own = P.me, at = g + UP * (0.1 + i * 0.02), normal = UP, follow = P.shift, delay = t0, life = (t - t0) * 0.95, size = { { 0, R * (3 - i * 0.4) }, { 1, R * 0.5 } }, alpha = { { 0, 0 }, { 0.3, 0.8 }, { 1, 1 } }, color = P.hue, color1 = P.hot, bright = lit(2.6), rot = rnd() * 360, spin = 200 })
		end
	end
	-- (what climbs: each starts where the floor is, later ones faster)
	local n = count(P, o.n or (if big then 16 else 7), 3)
	for i = 1, n do
		local t0 = t * 0.5 * (i - 1) / n
		local span = t - t0
		local a0, h, r1 = i * 2.39996, high * (0.55 + (i % 4) * 0.17), R * (0.8 + (i % 3) * 0.22)
		carried(P, o.kind or "shard", (if big then 1 else 0.7) * (0.6 + (i % 3) * 0.22), function(u)
			local k = clamp(u / span, 0, 1)
			local a = a0 + k * k * 3.4
			local r = r1 * (1 - 0.62 * k)
			local p = g + round(a) * r + UP * (0.2 + h * (1 - (1 - k) ^ 2))
			local last = clamp((k - 0.84) / 0.16, 0, 1)
			return p:Lerp(home, last * last)
		end, span, { t0 = t0, lag = 0.09, tail = i % 2 == 0, w = 0.4 })
	end
	-- (light standing up round them, and the ring overhead that it all winds into)
	local th = spr("ringthin", "plane")
	if th and big and o.rings ~= false then
		th.plane("ringthin", { own = P.me, at = g + UP * high * 1.15, normal = UP, follow = P.shift, delay = t * 0.15, life = t * 0.85, size = { { 0, 0.5 }, { 0.75, R * 1.5 }, { 1, R * 0.4 } }, alpha = { { 0, 0 }, { 0.4, 0.9 }, { 1, 1 } }, color = P.hue, color1 = P.hot, bright = lit(2.8), spin = -160 })
		th.plane("ringthin", { own = P.me, at = g + UP * high * 1.15, normal = -UP, follow = P.shift, delay = t * 0.15, life = t * 0.85, size = { { 0, 0.5 }, { 0.75, R * 1.5 }, { 1, R * 0.4 } }, alpha = { { 0, 0 }, { 0.4, 0.9 }, { 1, 1 } }, color = P.hue, color1 = P.hot, bright = lit(2.8), spin = 160 })
	end
	local sh = spr("shafts")
	if sh and big and not P.low then
		local c = camera()
		sh.emit("shafts", { own = P.me, at = g + UP * 2 + (if c then flat(P.at - c.Position) * 3 else Vector3.zero), follow = P.shift, life = t, size = { { 0, R }, { 1, R * 3.4 } }, alpha = { { 0, 0 }, { 0.7, 0.4 }, { 1, 0.75 } }, color = P.hue, bright = lit(1.7) })
	end
	for i = 1, (if P.low then 2 else 4) do
		later(t * i * 0.2, function()
			Fx.emitAt("needle", F(g + UP * 0.4 + (if P.shift then P.shift() else Vector3.zero)), count(P, if big then 9 else 4, 1), P.hot, 0.5)
		end)
	end
	if P.me then
		Fx.light(g + UP * 2, P.hue, 3, 8, 14 + R * 2, t)
	end
end

-- THE LUNGE: a bundle of thin lines bowing after a body, one frame thick. o.bend, w, n
function FxPieces.smear(P: any, a: Vector3, b: Vector3, o: any?)
	o = o or {}
	local w = o.w or (0.5 + P.tier * 0.14)
	local way = b - a
	if way.Magnitude < 0.5 then
		return
	end
	local bend = o.bend or UP * way.Magnitude * 0.12
	local across = way.Unit:Cross(if math.abs(way.Unit.Y) > 0.9 then V(1, 0, 0) else UP)
	local over = across:Cross(way.Unit)
	for i = 1, count(P, o.n or 9, 4) do
		local off = (across * (rnd() - 0.5) + over * (rnd() - 0.5)) * w * 2.2
		local start = rnd() * 0.45
		line(P, a:Lerp(b, start) + off * 1.3, b + off * 0.4, 0.02, w * (0.16 + rnd() * 0.2), (o.life or 0.16) * (0.8 + rnd() * 0.7), { t0 = o.t0, bend = bend * (0.6 + rnd() * 0.7), fold = true, color = P.hue, color1 = P.hot, bright = 5 })
	end
end

-- A CUT hanging in the air: thin at both ends, white inside its colour, always across your view.
-- way: along it; L its half length; w how thick. o: t0
function FxPieces.cut(P: any, at: Vector3, way: Vector3, L: number, w: number, life: number, o: any?)
	o = o or {}
	later(o.t0, function()
		way = way.Unit
		local a, b = at - way * L, at + way * L
		-- (it opens from one end: the last of it is the first to close)
		local mid = a:Lerp(b, 0.58)
		line(P, a, mid, 0.02, w, life, { color = P.hue, color1 = P.hue, bright = 4, tr = 0.15 })
		line(P, b, mid, 0.02, w, life, { color = P.hue, color1 = P.hue, bright = 4, tr = 0.15 })
		line(P, a:Lerp(b, 0.04), mid, 0.01, w * 0.45, life * 0.8, { color = P.hot, color1 = WHITE, bright = 9 })
		line(P, b:Lerp(a, 0.04), mid, 0.01, w * 0.45, life * 0.8, { color = P.hot, color1 = WHITE, bright = 9 })
		local s = spr("cut")
		local c = camera()
		if s and c then
			local x, y = way:Dot(c.RightVector), way:Dot(c.UpVector)
			local seen = math.sqrt(x * x + y * y)
			if seen > 0.2 then
				s.emit("cut", { own = P.me, at = at, life = life * 0.7, aspect = 4, size = { { 0, L * 0.3 * seen }, { 0.2, L * 0.62 * seen }, { 1, L * 0.66 * seen } }, alpha = { { 0, 1 }, { 0.4, 0.9 }, { 1, 0 } }, color = P.hot, color1 = P.hue, bright = lit(4), rot = -math.deg(math.atan2(y, x)) })
			end
		end
	end)
end
-- THE FLOOR SPLIT ALONG A LINE: slabs thrown up in pairs either side of it, one after another from
-- `a` to `b`, and heat down the middle. o: speed (studs a second), w (how wide), t0, life
function FxPieces.split(P: any, a: Vector3, b: Vector3, o: any?)
	o = o or {}
	local g0, g1 = onFloor(P, a, 0), onFloor(P, b, 0)
	local L = (g1 - g0).Magnitude
	if L < 1 then
		return
	end
	local d = (g1 - g0).Unit
	local side = V(-d.Z, 0, d.X)
	local w = o.w or (1 + P.tier * 0.2)
	local life = o.life or 1.1
	later(o.t0, function()
		local stone, mat = Bl.surface(a)
		local gems = Fx.gems()
		local n = count(P, clamp(L / (w * 0.75), 4, 16), 4)
		local speed = o.speed or 130
		for i = 1, n do
			local u = (i - 0.5) / n
			local k2 = if i % 2 == 0 then 1 else -1
			local h = w * (0.8 + rnd() * 0.9) * (0.55 + 0.45 * sin(u * pi))
			local at = g0 + d * L * u + side * k2 * w * 0.35
			local base = CFrame.lookAt(at, at + (side * k2 + d * 0.35)) * A(-rad(24 + rnd() * 22), (rnd() - 0.5) * 0.5, 0)
			local t0 = L * u / speed
			local tone = stone:Lerp(BLACK, 0.2 + rnd() * 0.25)
			local whole = t0 + life + 0.4
			part(P, if gems then nil else Enum.PartType.CornerWedge, { Name = "Slab", Gem = if gems then (if i % 3 == 0 then "slabB" else "slabA") else nil, Size = V(w * (0.7 + rnd() * 0.5), h, w * (if gems then 0.32 else 0.62)), CFrame = base * F(0, -h - 1, 0), Color = tone, Material = mat, Transparency = 0 }, whole, function(p, k)
				local t = k * whole - t0
				if t < 0 or (t > 0.3 and t < life) then
					return
				end
				local sink = clamp((t - life) / 0.4, 0, 1)
				p.CFrame = base * F(0, -h * 0.75 + h * out(min(1, t / 0.09)) + sin(clamp((t - 0.06) / 0.2, 0, 1) * pi) * h * 0.12 - sink * sink * h * 1.4, 0)
				p.Color = tone:Lerp(P.hue, 0.18 * max(0, 1 - t * 1.6))
			end)
		end
		-- (the gash itself: hot, then dark, and it stays)
		-- (it runs from side to side the way stone breaks: thick at the blow, a hair at its end)
		local bits = if P.low then 3 else clamp(floor(L / 3.2), 3, 7)
		local gash = min(w * 0.3, 0.95) -- (a street wide it would be a bare ribbon: client/FormUltFx)
		local from = g0
		for i = 1, bits do
			local u0, u1 = (i - 1) / bits, i / bits
			local to = g0 + d * L * u1 + side * (if i == bits then 0 else (if i % 2 == 0 then 1 else -1) * w * (0.12 + rnd() * 0.16))
			line(P, from + UP * 0.09, to + UP * 0.09, gash * (1 - u0 * 0.75), gash * (1 - u1 * 0.9), 1.5 * (1 - u1 * 0.3), { t0 = L * u0 / speed, grow = true, linger = true, color = P.hot, color1 = P.hue:Lerp(P.deep, 0.3), bright = 4 })
			from = to
		end
		local pl = spr("fissure", "plane")
		if not pl then
			stroke(P, g0 + UP * 0.05, g1 + UP * 0.05, w * 0.3, { draw = L / speed, hold = 1.6, fade = 1.2, color = rgb(18, 14, 15), mat = M_.Slate, flat = 0.05, tr = 0.1 })
			return
		end
		-- (what stays is broken floor with its cracks burning out, never a straight bar)
		local m = if P.low then 1 else clamp(floor(L / (w * 3.4) + 0.5), 1, 4)
		local each = L / m
		for i = 1, m do
			local at = g0 + d * each * (i - 0.5)
			local across = w * 2.3
			pl.plane("fissure", { own = P.me, at = at + UP * (0.044 + i * 0.002), normal = UP, up = side * (if i % 2 == 0 then 1 else -1), delay = (i - 0.5) * each / speed, life = 3.2, aspect = each * 1.35 / across, size = across, alpha = { { 0, 0.95 }, { 0.7, 0.8 }, { 1, 0 } }, color = rgb(16, 13, 14), dark = true })
			pl.plane("molten", { own = P.me, at = at + UP * (0.056 + i * 0.002), normal = UP, up = side * (if i % 2 == 0 then 1 else -1), delay = (i - 0.5) * each / speed, life = (if P.ult then 2.4 else 1.5) * (1 + (P.grade or 0) * 0.25), aspect = each * 1.2 / (across * 0.8), size = across * 0.8, alpha = { { 0, 0 }, { 0.05, 1 }, { 0.6, 0.75 }, { 1, 0 } }, color = P.hot:Lerp(P.hue, 0.5), color1 = P.deep:Lerp(P.hue, 0.5), bright = lit(3) })
		end
	end)
end

-- ONE BLACK FRAME: the bodies flat white, thick lines running in to the blow
local frame: any = nil
local lastFrame = -10
FxPieces.FRAME = 1 / 15
local function frameGui(): any?
	if frame and frame.gui.Parent then
		return frame
	end
	local ok = pcall(function()
		local pg = (game:GetService("Players").LocalPlayer :: any):FindFirstChildOfClass("PlayerGui")
		local gui = Instance.new("ScreenGui")
		gui.Name = "FxImpactFrame"
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = -5 -- (over the world, under every button and bar)
		gui.Enabled = false
		local black = Instance.new("Frame")
		black.Size = UDim2.fromScale(1, 1)
		black.BackgroundColor3 = BLACK
		black.BorderSizePixel = 0
		black.ClipsDescendants = true
		black.Parent = gui
		local rays = Instance.new("ImageLabel")
		rays.Name = "Lines"
		rays.BackgroundTransparency = 1
		rays.AnchorPoint = Vector2.new(0.5, 0.5)
		rays.Parent = black
		local lay = Instance.new("Frame")
		lay.Name = "PlainLines"
		lay.Size = UDim2.fromScale(1, 1)
		lay.BackgroundTransparency = 1
		lay.Visible = false
		lay.Parent = black
		for _ = 1, 30 do
			local l = Instance.new("Frame")
			l.AnchorPoint = Vector2.new(0.5, 0.5)
			l.BackgroundColor3 = WHITE
			l.BorderSizePixel = 0
			l.Parent = lay
		end
		local view = Instance.new("ViewportFrame")
		view.Name = "Shapes"
		view.Size = UDim2.fromScale(1, 1)
		view.BackgroundTransparency = 1
		view.Ambient = WHITE
		view.LightColor = WHITE
		view.Parent = black
		local cam = Instance.new("Camera")
		cam.Parent = view
		view.CurrentCamera = cam
		local star = Instance.new("ImageLabel")
		star.Name = "Star"
		star.BackgroundTransparency = 1
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Parent = black
		gui.Parent = pg
		frame = { gui = gui, lines = rays, plain = lay, view = view, cam = cam, star = star, bodies = {} }
	end)
	return if ok then frame else nil
end
-- the foes standing at these points, nearest first (for the frame's white shapes), at most `most`
function FxPieces.foes(points: { Vector3 }, most: number): { any }
	local list: { any } = {}
	pcall(function()
		for m, r in require((script.Parent :: any).MonsterAnim).tracked do
			local p = r.root.Position
			local best = 1e9
			for _, at in points do
				best = min(best, (V(p.X, at.Y, p.Z) - at).Magnitude)
			end
			if best < 9 then
				table.insert(list, { m, best })
			end
		end
	end)
	table.sort(list, function(a, b)
		return a[2] < b[2]
	end)
	local got = {}
	for i = 1, min(most, #list) do
		got[i] = list[i][1]
	end
	return got
end
-- (the white shapes are made while the blow winds up, so the blow itself costs nothing)
function FxPieces.readyFrame(P: any, models: { any })
	local q = Fx.quality()
	if not P.me or P.low or q.reduced or not q.effects or os.clock() - lastFrame < FxPieces.FRAME_EVERY then
		return
	end
	local f = frameGui()
	if not f then
		return
	end
	for _, b in f.bodies do
		pcall(b.copy.Destroy, b.copy)
	end
	table.clear(f.bodies)
	for _, m in models do
		local n = 0
		local ok, list = pcall(function()
			return if m:IsA("BasePart") then { m } else m:GetDescendants()
		end)
		for _, d in if ok then list else {} do
			if n >= 70 then
				break
			end
			pcall(function()
				if d:IsA("BasePart") and d.Transparency < 0.6 and d.Size.Magnitude > 0.35 then
					local c = d:Clone()
					for _, k in c:GetChildren() do
						if not k:IsA("DataModelMesh") then
							k:Destroy()
						elseif k:IsA("SpecialMesh") then
							k.TextureId = ""
						end
					end
					if c:IsA("MeshPart") then
						c.TextureID = ""
					end
					c.Anchored = true
					c.Color = WHITE
					c.Material = M_.SmoothPlastic
					c.Parent = f.view
					table.insert(f.bodies, { of = d, copy = c })
					n += 1
				end
			end)
		end
	end
end
-- (a film has the camera, close to somebody: their shape filled the picture, one white blot that was nothing)
local function filmed(): boolean
	local ok, on = pcall(function()
		return (require((script.Parent :: any).Cinematics) :: any).active()
	end)
	return ok and on == true
end
FxPieces.FILLS = 0.6 -- (nor in a fight: a piece of a body this much of the picture high is left out of the frame)
function FxPieces.impactFrame(P: any, at: Vector3, models: { any }?): boolean
	local q = Fx.quality()
	local now = os.clock()
	if not P.me or q.reduced or not q.effects or now - lastFrame < FxPieces.FRAME_EVERY or filmed() then
		return false
	end
	local info = nil
	pcall(function()
		info = require((script.Parent :: any).FxSprites).ourPicture("focus")
	end)
	local f = frameGui()
	if not f then
		return false
	end
	if models and #f.bodies == 0 then
		FxPieces.readyFrame(P, models)
	end
	lastFrame = now
	pcall(function()
		local cam = Workspace.CurrentCamera :: any
		f.cam.CFrame = cam.CFrame
		f.cam.FieldOfView = cam.FieldOfView
		local half = math.tan(math.rad(cam.FieldOfView) / 2)
		for _, b in f.bodies do
			b.copy.CFrame = b.of.CFrame
			local far_ = (b.of.CFrame.Position - cam.CFrame.Position).Magnitude
			b.copy.Transparency = if b.of.Size.Magnitude * 0.6 > 2 * half * far_ * FxPieces.FILLS then 1 else 0
		end
		local size = cam.ViewportSize
		local p = cam:WorldToViewportPoint(at)
		local x, y = clamp(p.X / size.X, 0.1, 0.9), clamp(p.Y / size.Y, 0.1, 0.9)
		local far = max(size.X, size.Y) * 2.1
		f.lines.Visible = info ~= nil
		f.plain.Visible = info == nil
		if info then
			f.lines.ImageContent = info.content
		else
			-- (no pictures here: the lines are thin white frames, long and short, none reaching the blow)
			for i, l in f.plain:GetChildren() do
				local a = (i + (rnd() - 0.5) * 0.7) / 30 * 2 * pi
				local gap, long = size.Y * (0.14 + rnd() * 0.16), size.X * (0.35 + rnd() * 0.5)
				l.Size = UDim2.fromOffset(long, max(1, size.Y * (0.002 + rnd() * rnd() * 0.012)))
				l.Position = UDim2.new(x, cos(a) * (gap + long / 2), y, sin(a) * (gap + long / 2))
				l.Rotation = math.deg(a)
			end
		end
		f.lines.Position = UDim2.fromScale(x, y)
		f.lines.Size = UDim2.fromOffset(far, far)
		f.lines.Rotation = rnd() * 360
		local star = require((script.Parent :: any).FxSprites).ourPicture("needles")
		f.star.Visible = star ~= nil
		if star then
			f.star.ImageContent = star.content
			f.star.Position = UDim2.fromScale(x, y)
			f.star.Size = UDim2.fromOffset(size.Y * 0.62, size.Y * 0.62)
			f.star.Rotation = rnd() * 360
		end
		f.gui.Enabled = true
	end)
	FxPieces._frame = { at = at, bodies = f.bodies, till = now + FxPieces.FRAME }
	Fx.later(FxPieces.FRAME, function()
		FxPieces._frame = nil
		pcall(function()
			f.gui.Enabled = false
		end)
		for _, b in f.bodies do
			pcall(b.copy.Destroy, b.copy)
		end
		table.clear(f.bodies)
	end)
	return true
end

-- THE FLASH: a small white-hot middle and long thin rays, none alike; all of it gone in 0.25 s
-- (o.soft: it comes from the caster and lands nowhere yet: a glow in the hands, never a star over them)
function FxPieces.core(P: any, at: Vector3, R: number, o: any?)
	o = o or {}
	later(o.t0, function()
		if P.part then -- (one of many struck at once: a small star each, or they run into one white)
			R *= 0.72
		end
		local white = clamp(R * 0.42, 0.7, FxPieces.WHITE)
		local s = spr("needles")
		if s and o.soft then
			white *= 0.6
			s.emit("glow", { own = P.me, at = at, life = 0.26, size = { { 0, R * 0.8 }, { 0.3, R * 1.3 }, { 1, R * 0.9 } }, alpha = { { 0, 0.55 }, { 0.35, 0.4 }, { 1, 0 } }, color = P.hue, bright = lit(1.6) })
			s.emit("glow", { own = P.me, at = at, life = 0.12, size = { { 0, white * 1.2 }, { 0.4, white * 1.9 }, { 1, white * 0.7 } }, alpha = { { 0, 1 }, { 0.5, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(P.hot, 0.3), color1 = P.hot, bright = lit(3.4) })
			Fx.light(at + UP * 1.5, P.hot, 5, 10 + R, 16 + R * 1.6, 0.35)
			return
		end
		if s then
			local reach = R * (o.rays or 1) * (if P.part then 0.6 else 1)
			s.emit("glow", { own = P.me, at = at, life = 0.3, size = { { 0, R * 1.1 }, { 0.3, R * 1.9 }, { 1, R * 1.2 } }, alpha = { { 0, 0.7 }, { 0.35, 0.5 }, { 1, 0 } }, color = P.hue, bright = lit(1.9) })
			s.emit("needles", { own = P.me, at = at, life = 0.13, size = { { 0, reach * 2 }, { 0.3, reach * 4 }, { 1, reach * 4.5 } }, alpha = { { 0, 1 }, { 0.6, 1 }, { 1, 0 } }, color = P.hot:Lerp(WHITE, 0.25), color1 = P.hot, bright = lit(3.4), rot = rnd() * 360 })
			s.emit("needles", { own = P.me, at = at, delay = 0.03, life = 0.2, size = { { 0, reach * 1.2 }, { 0.3, reach * 2.6 }, { 1, reach * 2.9 } }, alpha = { { 0, 0.9 }, { 0.5, 0.8 }, { 1, 0 } }, color = if P.second then P.second:Lerp(WHITE, 0.2) else P.hot:Lerp(P.hue, 0.4), color1 = P.second or P.hue, bright = lit(if P.second then 4 else 2.6), rot = rnd() * 360 })
			s.emit("glow", { own = P.me, at = at, life = 0.2, size = { { 0, white * 1.2 }, { 0.3, white * 2.3 }, { 1, white * 0.8 } }, alpha = { { 0, 1 }, { 0.5, 1 }, { 1, 0 } }, color = WHITE:Lerp(P.hot, 0.12), color1 = P.hot, bright = lit(5) })
		else
			Fx.coreFlash(at, P.hot, white * 0.6, 0.14)
			for i = 1, 6 do
				local d = V(cos(i * 1.05), 0.35 + (i % 3) * 0.3, sin(i * 1.05)).Unit
				line(P, at, at + d * R * (0.9 + (i % 3) * 0.4), 0.3, 0.02, 0.16, { color = WHITE, color1 = P.hot })
			end
		end
		Fx.light(at + UP * 1.5, P.hot, 6 + min(R, 14) * 0.8, 12 + R * 1.8, 20 + R * 2.4, 0.5)
	end)
end

-- what a floor breaks into
local FLOOR: { [string]: string } = {}
for kind, list in {
	street = { "Asphalt", "Concrete", "Pavement", "Brick", "Cobblestone", "Limestone", "Plaster", "CeramicTiles", "RoofShingles" },
	ice = { "Ice", "Glacier", "Snow", "Salt", "Glass" },
	dirt = { "Grass", "LeafyGrass", "Ground", "Mud", "Sand", "Leather", "Carpet", "Fabric" },
	plank = { "Wood", "WoodPlanks", "Metal", "DiamondPlate", "CorrodedMetal", "Foil" },
} do
	for _, m in list do
		FLOOR[m] = kind
	end
end
local BREAK = {
	-- shape, thick, how upright (0 lies flat, 1 stands), how high, how many, does dust come
	stone = { shape = "Wedge", thick = 0.4, stand = 0.84, tall = 1.45, n = 1.15 },
	street = { shape = "Block", thick = 0.3, stand = 0.78, tall = 1.35, n = 1.2 },
	-- (never see-through: FxFigure.wide draws a box you can see through as light, and a broken ice floor was white shards)
	ice = { shape = "CornerWedge", thick = 0.4, stand = 0.85, tall = 1.25, n = 1 },
	dirt = { shape = "Ball", thick = 0.8, stand = 0.3, tall = 0.6, n = 0.9, dust = 1.6 },
	plank = { shape = "Block", thick = 0.12, stand = 0.7, tall = 1.15, n = 1, narrow = 0.45 },
}
-- SMALL LIT SHARDS all over the floor: each picture is a bank of a hundred of them, hot as it comes
-- up, its colour after, dark at the end. o: life, dir, from (0..1), n, color
function FxPieces.litter(P: any, at: Vector3, R: number, o: any?)
	o = o or {}
	if P.soft then
		FxPieces.plumes(P, at, R, o)
		return
	end
	local s = spr("shardbed")
	if not s or R < 1.6 then
		return
	end
	local h0 = clamp(R * 0.3, 1, 3.6)
	local life = o.life or 1.6
	local function bank(d: Vector3, far: number, h: number, t0: number, hot: boolean)
		local p = onFloor(P, at, h * 0.33) + d * far
		local long = life * (0.8 + rnd() * 0.4)
		s.emit("shardbed", { own = P.me, at = p, frames = floor(rnd() * 3.99), delay = (o.t0 or 0) + t0, life = long, aspect = 2, size = { { 0, h * 0.35 }, { 0.09 / long, h * 1.12 }, { 0.2 / long, h }, { 0.85, h }, { 1, h * 0.8 } }, alpha = { { 0, 1 }, { 0.6, 1 }, { 1, 0 } },
			color = if hot then P.hot else P.hot:Lerp(o.color or P.hue, 0.45), color1 = (o.color or P.hue):Lerp(P.deep, if hot then 0.7 else 0.95):Lerp(BLACK, if hot then 0 else 0.25), bright = lit(if hot then 3 else 2.2), brightEnd = 1, rot = (rnd() - 0.5) * 10 })
	end
	local f = if o.dir then flat(o.dir) else nil
	if not o.from then
		bank(Vector3.zero, 0, h0 * 1.15, 0.02, true)
	end
	local rings = if R < 4 then { { 0.6, 3 } } elseif P.low then { { 0.7, 4 } } else { { 0.4, 4 }, { 0.8, 9 } }
	for ri, ring in rings do
		if ring[1] >= (o.from or 0) then
			local n = count(P, ring[2] * (o.n or 1), 2)
			local a0 = rnd() * 6
			for i = 1, n do
				local d = round(a0 + i / n * 2 * pi)
				if not f or d:Dot(f) > -0.3 then
					bank(d, R * ring[1] * (0.9 + rnd() * 0.2), h0 * (0.6 + rnd() * 0.55), ring[1] * 0.12, false)
				end
			end
		end
	end
end
-- WHAT GOES ON BURNING after a big blow, 1 to 2 seconds: the cracks in the floor glow out, and
-- sparks climb off them (off ice and water they sink instead)
local SINKS = { frost = true, water = true, wind = true }
function FxPieces.embers(P: any, at: Vector3, R: number, life: number)
	local s = spr("molten", "plane")
	if s then
		s.plane("molten", { own = P.me, at = onFloor(P, at, 0.056), normal = UP, delay = 0.12, life = life, size = R * 1.75, alpha = { { 0, 0 }, { 0.05, 0.9 }, { 0.6, 0.8 }, { 1, 0 } }, color = P.hot:Lerp(P.hue, 0.6), color1 = P.deep:Lerp(P.hue, 0.6), bright = lit(3), rot = 40 })
	end
	if not Fx.PRESET.cinder then
		Fx.PRESET.cinder = function(c: Color3, k: number): any
			return { tex = "ember", color = ColorSequence.new(c:Lerp(WHITE, 0.45), c), life = { 0.8, 1.7 }, speed = { 1, 5 * k }, spread = 50, drag = 1, accel = V(0, 3.2, 0), bright = 5, size = { { 0, 0.3 }, { 0.7, 0.2 }, { 1, 0 } }, transp = { { 0, 0 }, { 0.6, 0.1 }, { 1, 1 } } }
		end
		Fx.PRESET.chill = function(c: Color3, k: number): any
			return { tex = "flake", color = ColorSequence.new(c:Lerp(WHITE, 0.6), c), life = { 0.8, 1.6 }, speed = { 0.5, 2.5 * k }, spread = 80, drag = 1, accel = V(0, -1.2, 0), bright = 3, size = { { 0, 0.34 }, { 1, 0.1 } }, transp = { { 0, 0.1 }, { 0.6, 0.2 }, { 1, 1 } } }
		end
	end
	local sinks = SINKS[P.element or ""] == true
	for i = 1, (if P.low then 2 else 5) do
		later(0.18 + (i - 1) * life * 0.17, function()
			for j = 1, (if P.low then 1 else 3) do
				local p = onFloor(P, at, if sinks then 1.6 else 0.25) + round(i * 1.3 + j * 2.1 + rnd()) * R * 0.75 * math.sqrt(rnd())
				Fx.emitAt(if sinks then "chill" else "cinder", F(p), count(P, 3 + R * 0.25, 1), P.hue:Lerp(P.hot, 0.3), 1)
			end
		end)
	end
end
-- FEATHERS OF LIGHT (the Healer's): standing up out of the floor in a crown and leaning out, then
-- going to gold. The floor isn't touched
function FxPieces.plumes(P: any, at: Vector3, R: number, o: any?)
	o = o or {}
	local s = spr("feather")
	local c = camera()
	if not s or not c then
		return
	end
	local life = max(1, o.life or 1.6)
	-- (somebody else's stay behind your own blows: white and whole they outshone every cut of yours)
	local mine = P.me == true
	if s.built and not s.built("feather") then
		-- (no feather picture here: blades of light, wide at the floor, bowed outward, a hair at the tip)
		for ri, ring in (if R < 4 or P.low then { { 0.6, 7, 1 } } else { { 0.36, 7, 0.85 }, { 0.74, 11, 1.2 } }) do
			if ring[1] >= (o.from or 0) - 0.3 then
				local n = count(P, if mine then ring[2] else ring[2] * 0.7, 4)
				for i = 1, n do
					local d = round((i + (rnd() - 0.5) * 0.4) / n * 2 * pi + ri)
					local h = clamp(1.5 + R * 0.26, 1.6, 4.6) * ring[3] * (0.75 + rnd() * 0.5)
					local foot = onFloor(P, at, 0.05) + d * R * ring[1]
					line(P, foot, foot + UP * h + d * h * 0.55, h * 0.3, 0.02, life * (0.6 + rnd() * 0.3), { t0 = (o.t0 or 0) + ring[1] * 0.16 + rnd() * 0.05, grow = true, linger = true, bend = -d * h * 0.28, color = if i % 3 == 0 and mine then P.hot else P.hue, color1 = if mine then P.hot else P.hue, bright = if mine then 2.6 else 0.9, tr = if mine then 0.15 else 0.58, soft = true })
				end
			end
		end
		return
	end
	for ri, ring in (if R < 4 then { { 0.55, 7, 1 } } elseif P.low then { { 0.6, 7, 1 } } else { { 0.34, 7, 0.9 }, { 0.72, 13, 1.25 } }) do
		if ring[1] >= (o.from or 0) - 0.3 then
			local n = count(P, if mine then ring[2] else ring[2] * 0.7, 4)
			FxPieces.made += n
			for i = 1, n do
				local d = round((i + (rnd() - 0.5) * 0.5) / n * 2 * pi + ri)
				local h = clamp(1.5 + R * 0.26, 1.6, 4.6) * ring[3] * (0.75 + rnd() * 0.4)
				local side = d:Dot(c.RightVector)
				s.emit("feather", { own = P.me, at = onFloor(P, at, h * 0.42) + d * (R * ring[1] + h * 0.2), delay = (o.t0 or 0) + ring[1] * 0.16 + rnd() * 0.05, life = life * (0.85 + rnd() * 0.3), aspect = 0.5, size = { { 0, h * 0.2 }, { 0.08, h * 1.12 }, { 0.15, h }, { 1, h * 0.96 } },
					vel = UP * 0.35, alpha = if mine then { { 0, 1 }, { 0.5, 0.95 }, { 1, 0 } } else { { 0, 0.5 }, { 0.5, 0.42 }, { 1, 0 } }, color = if mine then WHITE:Lerp(P.hot, 0.35) else P.hue, color1 = P.hue, bright = if mine then lit(2.6) else 1, rot = side * 42 + (rnd() - 0.5) * 12, spin = side * 5 })
			end
		end
	end
end
-- SOMEBODY LIT UP by a kindness: a body of gold light behind them, a ring at their feet, feathers
function FxPieces.blessed(P: any, at: Vector3, o: any?)
	o = o or {}
	later(o.t0, function()
		local g = onFloor(P, at, 0)
		local c = camera()
		local back = if c then flat(at - c.Position) * 0.8 else Vector3.zero
		local s = spr("glow")
		if s then
			s.emit("glow", { own = P.me, at = g + UP * 2.6 + back, life = 1.3, size = { { 0, 2.5 }, { 0.15, 7.6 }, { 1, 6 } }, alpha = if s.built and not s.built("glow") then { { 0, 0 }, { 0.1, 0.3 }, { 0.5, 0.16 }, { 1, 0 } } else { { 0, 0 }, { 0.12, 0.95 }, { 0.5, 0.6 }, { 1, 0 } }, color = P.hue, color1 = P.hue:Lerp(P.deep, 0.3), bright = lit(2.4) })
		end
		if spr("ringthin", "plane") then
			spr("ringthin", "plane").plane("ringthin", { own = P.me, at = g + UP * 0.1, normal = UP, life = 0.9, size = { { 0, 1 }, { 0.3, 5.4 }, { 1, 6.4 } }, alpha = { { 0, 0 }, { 0.1, 1 }, { 1, 0 } }, color = P.hot, color1 = P.hue, bright = lit(2.6), spin = 60 })
		end
		for j = 1, count(P, 5, 2) do
			local d = round(j * 1.26) * 1.5
			line(P, g + d, g + d + UP * (5 + j % 3 * 1.4), 0.3, 0.02, 1.1, { t0 = j * 0.04, grow = true, linger = true, color = P.hot, color1 = P.hue, bright = 4 })
		end
		FxPieces.petals(P, g + UP * 0.5, 2, 4, { rise = 4, life = 1.3 })
	end)
end

-- THE GROUND ANSWERS: rings of the floor's own pieces thrown up from the middle outward over about
-- 0.3 s, biggest at the edge, lit from between while it is hot. o: life (how long it stands), dir (it
-- goes one way), from (0..1: nothing breaks inside this), heat = false, n
function FxPieces.ground(P: any, at: Vector3, R: number, o: any?)
	o = o or {}
	if P.soft then
		-- (a Healer breaks nothing: feathers of light come up where the floor would have gone)
		if spr("feather") then
			FxPieces.plumes(P, at, R, o)
		else
			FxPieces.spikes(P, at, R, "petal", { t0 = o.t0, life = o.life, rings = { { 0.8, 7, 0.8 } } })
		end
		return
	end
	later(o.t0, function()
		local stone, mat = Bl.surface(at)
		local kind = FLOOR[(mat :: any).Name] or "stone"
		local B = BREAK[kind]
		local g = onFloor(P, at, 0)
		local life = o.life or (0.7 + P.tier * 0.18)
		local rings = if R < 4 then { { 0.62, 6, 0.8 } } elseif P.low then { { 0.45, 5, 0.7 }, { 0.9, 7, 1.1 } } else { { 0.32, 7, 0.55 }, { 0.62, 12, 0.8 }, { 0.96, 19, 1.15 } }
		for ri, ring in rings do
			if ring[1] >= (o.from or 0) then
				local n = max(4, floor(ring[2] * B.n * (o.n or 1) * max(0.6, P.q) + 0.5))
				local spin = rnd() * 6
				for i = 1, n do
					local a = spin + (i + (rnd() - 0.5) * 0.7) / n * 2 * pi
					local d = round(a)
					local skip = false
					if o.dir then
						-- (a blow that goes one way breaks the floor ahead of it)
						local f = flat(o.dir)
						skip = d:Dot(f) < -0.25
						d = (d + f * 0.7).Unit
					end
					if not skip then
						local far = R * ring[1] * (0.88 + rnd() * 0.24)
						local size = (0.5 + R * 0.17) * ring[3] * (0.6 + rnd() * 0.8)
						local wide = clamp(size * (B.narrow or 1) * (0.6 + rnd() * 0.45), 0.35, 1.9)
						local tall = clamp(size * 1.2 * B.tall * (0.6 + rnd() * 0.75), 0.5, 4.4) * (o.tall or 1)
						local thick = clamp(size * B.thick, 0.22, 2.2)
						local lean = rad(90 - 62 * B.stand + (rnd() - 0.5) * 24) -- (from upright, outward)
						local t0 = far / R * 0.16 + rnd() * 0.03
						local roll = (rnd() - 0.5) * 0.7
						local base = CFrame.lookAt(g + d * far, g + d * (far + 1))
						local tone = stone:Lerp(BLACK, 0.1 + rnd() * 0.25)
						local whole = t0 + life + 0.5
						local bury = tall * 0.35
						local still = false
						-- (broken, so never all of one cut: every third is a corner, every fifth a block)
						local shape = if B.shape == "Block" then (if i % 3 == 0 then Enum.PartType.CornerWedge elseif i % 3 == 1 then Enum.PartType.Wedge else nil) elseif i % 5 == 0 then nil elseif i % 3 == 0 then Enum.PartType.CornerWedge else (Enum.PartType :: any)[B.shape]
						local props: any = { Name = "Slab", Size = V(wide, tall, thick), CFrame = base * F(0, -tall - 1, 0), Color = tone, Material = mat, Transparency = B.clear or 0 }
						if kind == "dirt" then
							props.Size = V(wide, wide * 0.8, wide)
							props.Gem = "boulder"
							bury, tall = wide * 0.3, wide * 0.8
						elseif kind ~= "ice" and kind ~= "plank" and Fx.gems() then
							props.Gem = if i % 2 == 0 then "slabA" else "slabB"
							props.Size = V(wide * 1.15, tall, thick)
						elseif kind == "stone" or kind == "street" then
							-- (a splinter with one high corner, each turned its own way: a wedge shows you a flat board)
							shape = Enum.PartType.CornerWedge
							roll += (i % 4) * pi / 2
							props.Size = V(wide * 0.9, tall * 1.1, max(thick * 2.4, wide * 0.6))
						end
						part(P, shape, props, whole, function(p, k)
							local t = k * whole - t0
							if t < 0 then
								return
							end
							local up = min(1, t / 0.09)
							local over = if t < 0.3 then 1 + sin(clamp((t - 0.05) / 0.2, 0, 1) * pi) * 0.16 else 1
							local sink = clamp((t - life) / 0.5, 0, 1)
							if t > 0.35 and sink == 0 then
								-- (it stands: only its colour goes on cooling)
								if o.heat ~= false and t < 1.1 then
									p.Color = tone:Lerp(P.deep, 0.22 * (1 - t / 1.1))
								elseif not still then
									still = true
									p.Color = tone
								end
								return
							end
							p.CFrame = base * F(0, -bury - tall * (1 - out(up)) - sink * sink * (tall + 1), 0) * A(-lean * over, 0, 0) * A(0, roll, 0) * F(0, tall / 2, 0)
							if o.heat ~= false then
								local warm = max(0, 1 - t / 1.1)
								p.Color = tone:Lerp(P.hot, 0.3 * max(0, 1 - t * 3)):Lerp(P.deep, 0.22 * warm)
							end
						end)
					end
				end
			end
		end
		-- (the light under the floor: jagged cracks running out from the middle, white, then the hue)
		if o.heat ~= false then
			local n = count(P, 5 + P.tier, 4)
			local turn = rnd() * 6
			for i = 1, n do
				local a, from = turn + (i + (rnd() - 0.5) * 0.6) / n * 2 * pi, g + UP * 0.1
				local reach = R * (0.6 + rnd() * 0.5)
				local steps = if P.low then 2 else 3
				for j = 1, steps do
					local to = g + UP * 0.1 + round(a + (rnd() - 0.5) * 0.5) * reach * j / steps
					local w = clamp(R * 0.02, 0.1, 0.36) * (1.15 - j / steps * 0.8)
					line(P, from, to, w * 1.3, w * 0.7, life * (0.8 + rnd() * 0.4), { t0 = 0.03 * j, grow = true, linger = true, color = P.hot, color1 = P.hue, bright = 4 })
					from = to
				end
			end
		end
		-- (all between the slabs: hundreds of small pieces, lit)
		if o.litter ~= false then
			FxPieces.litter(P, at, R, { dir = o.dir, from = o.from, life = life + 0.5 })
		end
		-- (rocks thrown clear, and dust that rolls out low)
		Fx.debris(g + UP * 0.8, count(P, 3 + P.tier, 2), stone:Lerp(BLACK, 0.2), R * 1.25, clamp(R * 0.075, 0.3, 1.1))
		FxPieces.dust(P, at, R * 1.05, { n = floor(6 * (B.dust or 1)), t0 = 0.05, alpha = 0.42 })
	end)
end

-- SOLID SHAPES GROWING OUT OF THE FLOOR in a crown, small inside and biggest at the edge
local SPIKE = {
	crystal = { gem = "spire", shape = "CornerWedge", w = 0.24, lean = 26, mat = "SmoothPlastic", tint = 0.0, tr = 0.3, heart = true },
	ice = { gem = "spire", shape = "CornerWedge", w = 0.26, lean = 22, mat = "Ice", tint = 0.45, tr = 0.22, heart = true },
	stone = { gem = nil, shape = "CornerWedge", w = 0.34, lean = 28, own = true },
	blade = { gem = nil, shape = "Wedge", w = 0.13, lean = 38, mat = "Metal", tint = 0.25, thin = true },
	bone = { gem = "fang", shape = "CornerWedge", w = 0.34, lean = 24, turn = true, mat = "Limestone", color = rgb(226, 214, 190) },
	plate = { gem = nil, shape = nil, w = 0.62, lean = 14, mat = "Metal", color = rgb(96, 104, 122), edge = true },
	thorn = { gem = "fang", shape = "CornerWedge", w = 0.36, lean = 22, mat = "SmoothPlastic", tint = 1, dark = true, turn = true },
	petal = { gem = "petal", shape = "CornerWedge", w = 0.5, lean = 38, mat = "Neon", tint = 0.6, flat = true, tr = 0.35 },
}
function FxPieces.spikes(P: any, at: Vector3, R: number, kind: string, o: any?)
	o = o or {}
	if P.soft and kind == "petal" and spr("feather") and not P.low then
		FxPieces.plumes(P, at, R, { t0 = o.t0, life = o.life })
		return
	end
	local K = SPIKE[kind] or SPIKE.crystal
	later(o.t0, function()
		local stone, mat = Bl.surface(at)
		local g = onFloor(P, at, 0)
		local life = o.life or (0.9 + P.tier * 0.16)
		local gems = K.gem and Fx.gems()
		local rings = o.rings or (if P.low then { { 0.8, 7, 1 } } else { { 0.5, 7, 0.62 }, { 0.74, 10, 0.8 }, { 0.98, 15, 1 } })
		for ri, ring in rings do
			local n = max(4, floor(ring[2] * (o.n or 1) * max(0.6, P.q) + 0.5))
			for i = 1, n do
				local a = (i + (rnd() - 0.5) * 0.5 + ri * 0.37) / n * 2 * pi
				local far = R * ring[1] * (0.9 + rnd() * 0.2)
				local h = clamp((1 + R * 0.3) * ring[3] * (0.5 + rnd() * 0.8) * (o.tall or 1), 0.8, 12)
				local w = h * K.w * (0.8 + rnd() * 0.5)
				local d = round(a)
				local lean = rad(K.lean * (0.6 + rnd() * 0.7)) * (if o.inward then -1 else 1)
				local base = CFrame.lookAt(g + d * far, g + d * (far + 1)) * A(-lean, 0, 0) * A(0, if K.flat or K.edge or K.thin or K.turn then pi + (rnd() - 0.5) * 0.4 else rnd() * 6, 0)
				local t0 = far / R * 0.2 + rnd() * 0.05
				local whole = t0 + life + 0.45
				local color = K.color or (if K.own then stone:Lerp(BLACK, 0.15 + rnd() * 0.2) else P.hue:Lerp(if i % 4 == 0 then P.hot else P.deep, (K.tint or 0) * 0.5 + rnd() * 0.45))
				if K.flat then
					color = P.hot:Lerp(if i % 3 == 0 then PETAL else P.hue, 0.15 + rnd() * 0.3)
				elseif kind == "ice" then
					color = P.hot:Lerp(P.hue, rnd() * 0.7)
				elseif kind == "blade" then
					color = STEEL:Lerp(P.deep, 0.35)
				end
				if K.dark then
					color = P.deep:Lerp(BLACK, 0.45):Lerp(P.hue, rnd() * 0.25)
				end
				-- (somebody else's petals stay behind your own blows: a healer's lay on the floor brighter than any cut)
				local veil = if P.me then 0.35 else 0.66
				local size = if K.flat then V(w, h, h * 0.42) elseif K.turn then V(w, h, h * 0.6) elseif K.thin then V(w * 0.35, h, w * 1.4) elseif K.edge then V(w, h, 0.35) else V(w, h, w)
				local still = false
				local sm = if K.own then mat else (M_ :: any)[K.mat]
				-- (a crystal's heart glows and its skin doesn't: Neon only while it is new)
				local glowing = kind == "crystal"
				part(P, if K.shape then (Enum.PartType :: any)[K.shape] else nil, { Name = "Spike", Gem = if gems then K.gem else nil, Size = size, CFrame = base * F(0, -h, 0), Color = color, Material = if glowing then M_.SmoothPlastic else sm, Transparency = K.tr or 0 }, whole, function(p, k)
					local t = k * whole - t0
					if t < 0 then
						return
					end
					local sink = clamp((t - life) / 0.45, 0, 1)
					if t > 0.34 and sink == 0 and K.flat then
						-- (a petal's light goes out of it while it stands)
						local c = clamp((t - 0.34) / max(0.1, life - 0.34), 0, 1)
						p.Color = color:Lerp(PETAL:Lerp(P.hue, 0.45), c)
						p.Transparency = veil + (0.94 - veil) * c
						return
					end
					if t > 0.34 and sink == 0 then
						if t < 1 then
							p.Color = color:Lerp(P.hot, 0.5 * (1 - t))
						elseif not still then
							still = true
							p.Color = color
						end
						return
					end
					local up = out(min(1, t / 0.13)) + sin(clamp((t - 0.09) / 0.2, 0, 1) * pi) * 0.09
					p.CFrame = base * F(0, -h * 0.62 + h * up - sink * sink * h * 1.1, 0)
					p.Color = color:Lerp(P.hot, 0.75 * max(0, 1 - t * 2.4) + 0.3 * (1 - sink) * max(0, 1 - t))
				end)
				-- (the light standing inside a crystal, at its foot: gone long before its skin is)
				if K.heart and ri > 1 and not P.low then
					local burn = t0 + 0.9 + rnd() * 0.5
					part(P, nil, { Name = "Heart", Gem = if gems then K.gem else nil, Size = V(w * 0.5, h * 0.62, w * 0.5), CFrame = base * F(0, -h, 0), Color = P.hot }, burn, function(p, k)
						local t = k * burn - t0
						if t < 0 then
							return
						end
						p.CFrame = base * F(0, -h * 0.72 + h * 0.8 * out(min(1, t / 0.13)), 0)
						local c = t / (burn - t0)
						p.Color = heat(P, 0.05 + c * 0.75)
						p.Transparency = clamp((c - 0.6) / 0.4, 0, 1)
					end)
				end
				if (K.edge or K.thin) and i % 2 == 0 and not P.low then
					part(P, nil, { Name = "Edge", Size = V(if K.edge then w * 1.03 else w * 0.12, if K.edge then 0.12 else h * 0.9, 0.42), CFrame = base * F(0, -h, 0), Color = P.hot }, whole * 0.7, function(p, k)
						local t = k * whole * 0.7 - t0
						if t < 0 then
							return
						end
						local up = out(min(1, t / 0.13))
						p.CFrame = base * F(0, -h * 0.62 + h * up + (if K.edge then h * 0.5 else 0), if K.thin then -w * 0.7 else 0)
						p.Color = heat(P, 0.2 + k * 0.5)
						p.Transparency = clamp((k - 0.6) / 0.4, 0, 1)
					end)
				end
			end
		end
	end)
end

-- A RING OF BROKEN STROKES racing outward, flat on the floor; o.up: standing, behind the body
function FxPieces.ring(P: any, at: Vector3, R: number, o: any?)
	o = o or {}
	-- (o.color: another colour than the move's own, and its heat with it)
	local hue, hot = o.color or P.hue, if o.color then o.color:Lerp(WHITE, 0.3) else P.hot
	local s = spr("ringdash", "plane")
	if not s then
		s = spr("shockring", "plane")
		if s then
			s.plane("shockring", { own = P.me, at = onFloor(P, at, 0.12), normal = UP, follow = P.shift, delay = o.t0 or 0, life = 0.45, size = { { 0, R * 0.6 }, { 0.5, R * 1.9 }, { 1, R * 2.2 } }, alpha = { { 0, 0.9 }, { 1, 0 } }, color = hot, color1 = hue, bright = lit(1.8) })
		elseif not o.up then
			Fx.shockRing(onFloor(P, at, 0.12), hot, R, { dur = 0.4, width = 0.25, thick = 0.05 })
		end
		return
	end
	local life = o.life or clamp(0.42 + R * 0.022, 0.4, 0.85)
	if o.inward then
		s.plane("ringdash", { own = P.me, at = onFloor(P, at, 0.12), normal = UP, follow = P.shift, delay = o.t0 or 0, life = life, size = { { 0, R * 2.6 }, { 1, R * 0.3 } }, alpha = { { 0, 0 }, { 0.3, 0.9 }, { 1, 1 } }, color = hue, color1 = hot, bright = lit(2.4), rot = rnd() * 360, spin = 120 })
		return
	end
	if o.up then
		local c = camera()
		local n = if c then flat(c.Position - at) else -P.dir
		if o.normal then
			n = o.normal
		end
		s.plane(if spr("ringthin", "plane") then "ringthin" else "ringdash", { own = P.me, at = at + UP * R * (o.lift or 0.2) - n * 1.5, normal = n, follow = P.shift, faceCamera = true, delay = o.t0 or 0.14, life = life * 1.1, size = { { 0, R * 0.7 }, { 0.35, R * 1.8 }, { 1, R * 2.6 } }, alpha = { { 0, 0 }, { 0.12, 0.85 }, { 0.6, 0.5 }, { 1, 0 } }, color = hot, color1 = hue, bright = lit(2), rot = rnd() * 360, spin = 40 })
		return
	end
	local layers = if P.low or R < 4 then 1 else 2
	for i = 1, layers do
		s.plane("ringdash", { own = P.me, at = onFloor(P, at, 0.1 + i * 0.012), normal = UP, follow = P.shift, delay = (o.t0 or 0) + (i - 1) * 0.055, life = life * (0.85 + i * 0.12), size = { { 0, R * 0.55 }, { 0.22, R * (1.45 - i * 0.12) }, { 0.5, R * (1.95 - i * 0.14) }, { 1, R * (2.25 - i * 0.16) } }, alpha = { { 0, 0 }, { 0.05, 1 }, { 0.35, 0.9 }, { 0.65, 0.35 }, { 1, 0 } }, color = if i == 2 then hue else hot, color1 = hue, bright = lit(if i == 2 then 2.4 else 3), rot = rnd() * 360, spin = (if i % 2 == 0 then -1 else 1) * 70 })
	end
end

-- NEEDLES thrown up in a fan. o: n, dir (which way they go; else up), spread (degrees), fall
FxPieces.NEEDLES = { low = 20, base = 100, high = 280 }
function FxPieces.sparks(P: any, at: Vector3, R: number, o: any?)
	o = o or {}
	later(o.t0, function()
		if not Fx.PRESET.needle then
			local function preset(spread: number)
				return function(c: Color3, s: number): any
					return { tex = "spark", color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c:Lerp(WHITE, 0.7)), ColorSequenceKeypoint.new(0.3, c), ColorSequenceKeypoint.new(1, Color3.new(c.R * 0.75, c.G * 0.35, c.B * 0.35):Lerp(c, 0.45)) }),
						life = { 0.5, 1.5 }, speed = { 8 * s, 56 * s }, spread = spread, drag = 3.6, accel = V(0, -13 * s ^ 0.5, 0), orient = "vpar", bright = 6, z = 0.5,
						squash = { { 0, 3 }, { 0.5, 2.8 }, { 1, 1.6 } }, size = { { 0, 0.62 * s ^ 0.5 }, { 0.35, 0.46 * s ^ 0.5 }, { 0.8, 0.34 * s ^ 0.5 }, { 1, 0 } }, transp = { { 0, 0 }, { 0.75, 0.1 }, { 1, 1 } } }
				end
			end
			Fx.PRESET.needle, Fx.PRESET.needleJet = preset(64), preset(24)
		end
		local n = floor((if P.weight and P.weight < 5 and not o.n then 0.6 else 1) * (o.n or (FxPieces.NEEDLES[P.quality] or 40) * clamp(R / 12, 0.12, 1.25)) * (if P.me then 1 else 0.6))
		local dir = o.dir or UP
		-- (the emitter throws along its top)
		local up = if math.abs(dir.Unit.Y) > 0.98 then F(at) else CFrame.lookAt(at, at + dir) * A(-pi / 2, 0, 0)
		local name = if o.spread and o.spread < 40 then "needleJet" else "needle"
		Fx.emitAt(name, up, floor(n * 0.62), P.accent, R / 7)
		Fx.emitAt(name, up, floor(n * 0.38), P.hot, R / 10)
		-- (the fan caught in its first frames, before the needles have spread)
		if not o.dir and R > 3 and (P.weight == nil or P.weight >= 5) then
			local s = spr("spray")
			if s then
				s.emit("spray", { own = P.me, at = at + UP * R * 0.7, vel = UP * R * 2.4, life = 0.17, size = { { 0, R * 1.5 }, { 1, R * 2.5 } }, alpha = { { 0, 1 }, { 0.5, 0.9 }, { 1, 0 } }, color = P.accent, color1 = P.accent:Lerp(P.hue, 0.4), bright = lit(2) })
			end
		end
	end)
end

-- LOOSE STUFF IN THE AIR over a patch of floor, `R` across: one burst fills the whole patch, so it costs one
-- Emit however wide the blow was. (The floor's colour is for dust and chips.)
local AIR: { [string]: any } = {
	-- climbs, glowing out
	ember = { tex = "ember", white = 0.2, life = { 0.7, 1.7 }, speed = { 2, 10 }, spread = 50, drag = 1, accel = V(0, 6, 0), bright = 3.4, size = { { 0, 0.25 }, { 0.12, 0.62 }, { 0.7, 0.42 }, { 1, 0 } } },
	-- thrown out, and down again
	spark = { tex = "spark", white = 0.35, life = { 0.45, 1.1 }, speed = { 10, 34 }, spread = 62, drag = 2.6, accel = V(0, -30, 0), bright = 4, orient = "vpar", squash = { { 0, 2.6 }, { 1, 1.4 } }, size = { { 0, 0.6 }, { 0.6, 0.42 }, { 1, 0 } } },
	chip = { tex = "shard", white = 0.12, light = 0, lit = 1, life = { 0.6, 1.1 }, speed = { 12, 27 }, spread = 40, drag = 0.8, accel = V(0, -44, 0), bright = 1, spin = { -360, 360 }, size = { { 0, 0.9 }, { 0.8, 0.8 }, { 1, 0 } } },
	-- turns and sinks
	flake = { tex = "flake", white = 0.3, life = { 0.9, 1.8 }, speed = { 1, 6 }, spread = 180, drag = 1.6, accel = V(0, -2.4, 0), bright = 3, spin = { -90, 90 }, high = 5, size = { { 0, 0.2 }, { 0.15, 0.7 }, { 0.7, 0.55 }, { 1, 0 } } },
	splinter = { tex = "shard", white = 0.3, life = { 0.45, 0.9 }, speed = { 14, 30 }, spread = 48, drag = 1.4, accel = V(0, -38, 0), bright = 3, spin = { -300, 300 }, size = { { 0, 0.95 }, { 1, 0.2 } } },
	-- rises, softly
	mote = { tex = "dot", white = 0.2, life = { 0.8, 1.7 }, speed = { 1, 6 }, spread = 40, drag = 0.8, accel = V(0, 3.6, 0), bright = 3, size = { { 0, 0 }, { 0.2, 0.62 }, { 0.6, 0.4 }, { 1, 0 } } },
	-- (the sign everybody reads as Health given back)
	plus = { tex = "plus", white = 0.35, life = { 0.8, 1.4 }, speed = { 2, 5 }, spread = 24, drag = 0.6, accel = V(0, 2, 0), bright = 3, orient = "up", rot = { 0, 0 }, size = { { 0, 0.1 }, { 0.2, 0.95 }, { 0.7, 0.8 }, { 1, 0 } } },
	bubble = { tex = "bubble", white = 0, life = { 0.6, 1.4 }, speed = { 1, 6 }, spread = 50, drag = 1.2, accel = V(0, 5, 0), bright = 2, light = 0.7, size = { { 0, 0.2 }, { 0.3, 0.7 }, { 0.92, 0.9 }, { 1, 1.3 } }, transp = { { 0, 0.1 }, { 0.9, 0.2 }, { 1, 1 } } },
	drop = { tex = "drip", white = 0.3, life = { 0.5, 1 }, speed = { 14, 30 }, spread = 34, drag = 0.4, accel = V(0, -52, 0), bright = 2.4, light = 0.7, orient = "vpar", size = { { 0, 0.7 }, { 1, 0.35 } }, transp = { { 0, 0 }, { 0.8, 0.15 }, { 1, 1 } } },
	-- carried round
	leaf = { tex = "leaf", white = 0.1, life = { 1, 2 }, speed = { 4, 13 }, spread = 70, drag = 1.6, accel = V(1.5, -1.6, 0), bright = 1.6, light = 0.5, spin = { -220, 220 }, high = 3, size = { { 0, 0.3 }, { 0.15, 0.85 }, { 0.8, 0.75 }, { 1, 0 } } },
	-- a low bank of its colour that rolls out and thins (never thick: whoever stands in it stays in sight)
	mist = { tex = "smoke", white = 0.12, light = 0.35, lit = 0.35, life = { 0.8, 1.5 }, speed = { 1, 4 }, spread = 86, drag = 2, accel = V(0, 0.3, 0), spin = { -24, 24 }, size = { { 0, 3 }, { 0.25, 6 }, { 1, 8.5 } }, transp = { { 0, 0.7 }, { 0.2, 0.34 }, { 0.6, 0.56 }, { 1, 1 } } },
	dust = { tex = "dust", white = 0.1, light = 0, lit = 1, life = { 0.7, 1.4 }, speed = { 3, 9 }, spread = 75, drag = 3, accel = V(0, 0.6, 0), spin = { -20, 20 }, size = { { 0, 1.2 }, { 1, 3.6 } }, transp = { { 0, 0.5 }, { 0.4, 0.62 }, { 1, 1 } } },
}
FxPieces.AIR = AIR
function FxPieces.air(name: string, at: Vector3, R: number, n: number, color: Color3)
	load()
	local a = AIR[name]
	if not a then
		return
	end
	local id = "air_" .. name
	if not Fx.PRESET[id] then
		Fx.PRESET[id] = function(c: Color3, s: number): any
			local o = table.clone(a)
			o.color = ColorSequence.new(c:Lerp(WHITE, a.white), c)
			o.shape, o.box = Enum.ParticleEmitterShape.Box, V(1.4 * s, a.high or 0.8, 1.4 * s)
			return o
		end
	end
	Fx.emitAt(id, at + UP * ((a.high or 0.8) / 2), n, color, R)
end
function FxPieces.floorColor(at: Vector3): Color3
	load()
	local ok, c = pcall(Bl.surface, at)
	return (if ok and c then c else Color3.fromRGB(150, 140, 128)):Lerp(WHITE, 0.2)
end

-- DIM BEAMS OF THE COLOUR behind it all, the last light to go
function FxPieces.shafts(P: any, at: Vector3, R: number, o: any?)
	o = o or {}
	local s = spr("shafts")
	if not s or P.low then
		return
	end
	local c = camera()
	local behind = if c then flat(at - c.Position) * R * 0.45 else Vector3.zero
	s.emit("shafts", { own = P.me, at = at + behind, delay = o.t0 or 0.05, life = o.life or 0.85, size = { { 0, R * 2.6 }, { 0.3, R * 4.6 }, { 1, R * 5.2 } }, alpha = { { 0, 0 }, { 0.12, o.alpha or 0.6 }, { 0.5, (o.alpha or 0.6) * 0.6 }, { 1, 0 } }, color = o.color or P.hue, color1 = P.deep:Lerp(P.hue, 0.4), bright = lit(1.7), rot = (rnd() - 0.5) * 14 })
end

-- COOLING: the middle, white then hot then its hue then dark, from the inside out
function FxPieces.cool(P: any, at: Vector3, R: number, life: number, o: any?)
	o = o or {}
	local t0 = o.t0 or 0.02
	local s = spr("molten", "plane")
	if s then
		s.plane("molten", { own = P.me, at = onFloor(P, at, 0.07), normal = UP, delay = t0, life = min(0.6, life * 0.5), size = { { 0, R * 0.8 }, { 0.25, R * 1.9 }, { 1, R * 2.05 } }, alpha = { { 0, 1 }, { 0.6, 0.9 }, { 1, 0 } }, color = P.hot, color1 = P.hue, bright = lit(3.2), rot = o.rot or 0 })
		s.plane("molten", { own = P.me, at = onFloor(P, at, 0.06), normal = UP, delay = t0 + 0.08, life = life, size = { { 0, R * 1.8 }, { 0.2, R * 2.05 }, { 1, R * 2.05 } }, alpha = { { 0, 0.9 }, { 0.4, 0.8 }, { 1, 0 } }, color = P.hue, color1 = P.deep, bright = lit(2), rot = o.rot or 0 })
	end
	-- (lumps of it over the middle: hot inside, its hue outside, thinning as they go)
	local p = spr("puff")
	local e = if P.burns then spr("explosion") else nil
	if e and not o.flat then
		for i = 1, count(P, 5, 2) do
			local d = round(i * 2.4 + rnd()) * R * 0.34 * rnd()
			e.emit("explosion", { own = P.me, at = onFloor(P, at, R * (0.12 + rnd() * 0.12)) + d, vel = d * 0.6 + UP * R * (0.1 + rnd() * 0.2), drag = 2, delay = t0 + i * 0.02, life = life * (0.45 + rnd() * 0.45), size = { { 0, R * 0.4 }, { 0.25, R * (0.6 + rnd() * 0.3) }, { 1, R * 0.7 } }, frames = true, alpha = { { 0, 1 }, { 0.7, 0.9 }, { 1, 0 } }, color = if i == 1 then P.hot else P.hue:Lerp(P.hot, 0.12), color1 = P.hue:Lerp(P.deep, 0.6), bright = lit(if i == 1 then 2.4 else 1.7), rot = rnd() * 360, spin = (rnd() - 0.5) * 30 })
		end
	elseif p and not o.flat then
		for i = 1, count(P, 6, 2) do
			local d = round(i * 2.4 + rnd()) * R * 0.26 * rnd()
			p.emit("puff", { own = P.me, at = onFloor(P, at, R * (0.06 + rnd() * 0.16)) + d, vel = d * 0.8 + UP * R * (0.12 + rnd() * 0.2), drag = 2, delay = t0 + rnd() * 0.06, life = life * (0.3 + rnd() * 0.35), size = { { 0, R * 0.22 }, { 0.3, R * (0.42 + rnd() * 0.16) }, { 1, R * 0.3 } }, alpha = { { 0, 0 }, { 0.1, 0.9 }, { 0.6, 0.7 }, { 1, 0 } }, color = if i % 3 == 0 then P.hot else P.hue, color1 = P.deep, bright = lit(if i % 3 == 0 then 3 else 2), rot = rnd() * 360, spin = (rnd() - 0.5) * 50 })
		end
	end
	if not o.flat and R > 3 then
		for i = 1, count(P, 6 + P.tier * 2, 3) do
			local a, far = i * 2.4 + rnd() * 0.6, R * 0.5 * math.sqrt(rnd())
			local s2 = (0.5 + R * 0.09) * (0.6 + rnd() * 0.8) * (1.25 - far / R)
			local g = onFloor(P, at, s2 * 0.18) + round(a) * far
			local turn = A(rnd() * 6, rnd() * 6, rnd() * 6)
			local whole = t0 + life * (0.9 + rnd() * 0.6)
			local lag = far / R * 0.12
			part(P, Enum.PartType.CornerWedge, { Name = "Ember", Gem = if Fx.gems() then (if i % 2 == 0 then "boulder" else "slabB") else nil, Size = V(s2, s2 * (0.8 + rnd() * 0.7), s2 * 0.8), CFrame = F(g - UP * 6), Color = P.hot }, whole, function(p, k)
				local t = k * whole - t0 - lag
				if t < 0 then
					return
				end
				local c = clamp(t / (whole - t0 - lag), 0, 1)
				p.CFrame = F(g + UP * s2 * (sin(min(1, t / 0.22) * pi) * 0.7 - clamp((c - 0.82) / 0.18, 0, 1) * 1.2)) * turn
				p.Color = heat(P, min(1, 0.24 + c * (0.7 + (i % 3) * 0.25)))
				if c > 0.5 then
					p.Material = M_.SmoothPlastic
				end
			end)
		end
	end
	Fx.light(at + UP * 1.4, P.hue, 5, 8 + R, 6 + R * 1.2, life)
end

-- THE MARK: what you find there afterwards
function FxPieces.mark(P: any, at: Vector3, R: number, life: number, o: any?)
	o = o or {}
	local s = spr("fissure", "plane")
	if s then
		s.plane("fissure", { own = P.me, at = onFloor(P, at, 0.045), normal = UP, delay = o.t0 or 0.03, life = life, size = { { 0, R * 1.2 }, { 0.03, R * 2.1 }, { 1, R * 2.1 } }, alpha = { { 0, 0.95 }, { 0.75, 0.8 }, { 1, 0 } }, color = rgb(16, 13, 14), dark = true, rot = rnd() * 360 })
	end
	if o.embers ~= false and R > 1.4 then
		FxPieces.embers(P, at, R, (if P.ult then 3 elseif P.tier >= 4 then 2.1 else 1.4) * (1 + (P.grade or 0) * 0.3))
	end
end

-- ══ all of it, by weight ══
FxPieces.REACH = { 1.5, 2.6, 4.6, 7, 11.5, 18 }
function FxPieces.blow(P: any, at: Vector3, weight: number, o: any?)
	o = o or {}
	local w = clamp(floor(weight + 0.5), 1, 6)
	local R = o.R or FxPieces.REACH[w]
	local low = at.Y - P.floor < max(5, R * 0.5)
	later(o.t0, function()
		if w >= 5 then
			FxPieces.dim(P, if w >= 6 then 1 else 0.85, 0.35)
			if o.frame and FxPieces.impactFrame(P, at, o.frame) then
				-- (the black frame is the blow; the light follows it)
				local rest = table.clone(o)
				rest.frame, rest.t0 = nil, FxPieces.FRAME
				FxPieces.blow(P, at, weight, rest)
				return
			end
		end
		-- (a skill's flash is a point; only an ultimate's reaches out)
		FxPieces.core(P, at, R * (if w <= 2 then 0.9 elseif w == 3 then 0.5 elseif w == 4 then 0.58 else 0.8), { rays = if w <= 4 then 0.75 else 1 })
		if w <= 2 then
			FxPieces.sparks(P, at, R, { dir = o.dir, spread = o.dir and 30, n = (if w == 1 then 7 else 16) * P.q })
			if w == 2 and low then
				FxPieces.ring(P, at, R * 1.1)
			end
			return
		end
		FxPieces.sparks(P, if low then onFloor(P, at, 0.6) else at, R, { dir = o.throw })
		if low then
			FxPieces.ring(P, at, R * 1.2)
			FxPieces.cool(P, at, R * 0.8, 0.5 + w * 0.22)
			if o.ground ~= false then
				FxPieces.ground(P, at, R * 0.8, { dir = o.dir and if o.along then o.dir else nil })
			else
				FxPieces.litter(P, at, R * 0.62, { life = 1 + w * 0.2 })
			end
			if o.spikes then
				FxPieces.spikes(P, at, R, o.spikes, { t0 = 0.05 })
			end
			FxPieces.mark(P, at, R * 0.75, (if w >= 5 then 5 elseif w == 4 then 3.5 else 2) * (1 + (P.grade or 0) * 0.2))
		end
		if w >= 4 then
			FxPieces.shafts(P, at, R)
		end
		if w >= 5 and o.up ~= false then
			FxPieces.ring(P, at, R * 1.1, { up = true })
		end
		if not o.quiet then
			local kick = ({ 0, 0, 0.1, 0.22, 0.5, 0.7 })[w]
			if P.me then
				Fx.shake(kick)
				Fx.nudge(o.dir or -UP, ({ 0, 0, 0.35, 0.7, 1.5, 2 })[w])
				if w >= 5 then
					Fx.punch(-3) -- (a small step back, to see the size of it)
				end
			elseif w >= 4 then
				Fx.shakeAt(at, kick * 0.6, 40 + R * 4)
			end
		end
	end)
end

-- ══ lines and shapes ══

-- o: t0, draw (seconds to draw it), hold, fade, color, mat, tr, thin (narrows as it goes)
function FxPieces.stroke(P: any, a: Vector3, b: Vector3, w: number, o: any?)
	o = o or {}
	later(o.t0, function()
		local way = b - a
		local L = way.Magnitude
		if L < 0.05 then
			return
		end
		local draw, hold, fade = o.draw or 0.08, o.hold or 0.1, o.fade or 0.2
		local life = draw + hold + fade
		local cf = CFrame.lookAt(a, b, if math.abs(way.Unit.Y) > 0.98 then V(1, 0, 0) else UP)
		part(P, nil, { Name = "Line", Size = V(w, w * (o.flat or 1), 0.05), CFrame = cf, Color = o.color or P.core, Material = o.mat, Transparency = o.tr or 0 }, life, function(p, k)
			local t = k * life
			local g = clamp(t / draw, 0, 1)
			local gone = clamp((t - draw - hold) / fade, 0, 1)
			-- (o.fold: it leaves the way it came, from its start; else it only thins)
			local from = if o.fold then gone * L else 0
			local to = max(from + 0.05, L * g)
			p.Size = V(w * (1 - gone * 0.75), w * (o.flat or 1) * (1 - gone * 0.75), to - from)
			p.CFrame = cf * F(0, 0, -(from + to) / 2)
			p.Transparency = (o.tr or 0) + (1 - (o.tr or 0)) * gone * gone
		end)
	end)
end
stroke = FxPieces.stroke

function FxPieces.dust(P: any, at: Vector3, R: number, o: any?)
	o = o or {}
	local s = spr("puff")
	if not s or P.low then
		return
	end
	later(o.t0, function()
		local stone = Bl.surface(at)
		local g = onFloor(P, at, 0.6)
		local n = count(P, o.n or 7)
		for i = 1, n do
			local d = round((i + rnd() * 0.6) / n * 2 * pi)
			local inward = o.inward == true
			local from = g + d * (if inward then R else R * 0.3)
			s.emit("puff", { own = P.me, at = from, vel = d * R * (if inward then -2.2 else 2.6) + UP * 0.8, drag = 3, life = (o.life or 0.7) * (0.8 + rnd() * 0.4), size = { { 0, R * 0.22 }, { 0.4, R * 0.5 }, { 1, R * 0.62 } }, alpha = { { 0, 0 }, { 0.15, o.alpha or 0.55 }, { 1, 0 } }, color = stone:Lerp(Color3.fromRGB(150, 140, 130), 0.5), rot = rnd() * 360, spin = (rnd() - 0.5) * 60, dark = true })
		end
	end)
end


-- A BEAM: a hard thin white core in its colour, thin lines winding round it; it closes to a line.
-- o: hold, t0, tap (the far end narrower), wind (how many lines wind round it)
function FxPieces.beam(P: any, a: Vector3, b: Vector3, w: number, o: any?)
	o = o or {}
	local hold = o.hold or 0.3
	later(o.t0, function()
		local L = (b - a).Magnitude
		if L < 0.5 then
			return
		end
		local cf = CFrame.lookAt(a, b, if math.abs((b - a).Unit.Y) > 0.98 then V(1, 0, 0) else UP)
		local mid = cf * F(0, 0, -L / 2) * A(0, pi / 2, 0)
		local life = 0.05 + hold + 0.2
		local function tube(width: number, color: Color3, tr: number, mat: Enum.Material?, last: number)
			part(P, Enum.PartType.Cylinder, { Name = "Beam", Size = V(L, width, width), CFrame = mid, Color = color, Material = mat, Transparency = tr }, life, function(p, k)
				local t = k * life
				-- (it comes thin, swells past its size, settles, then closes to a line)
				local open = if t < 0.05 then t / 0.05 * 1.25 else 1 + 0.25 * max(0, 1 - (t - 0.05) / 0.08)
				local shut = clamp((t - 0.05 - hold) / 0.2, 0, 1)
				local x = width * open * (1 + sin(t * 64) * 0.05) * (1 - shut * last)
				p.Size = V(L, x, x)
				p.Transparency = tr + (1 - tr) * shut * shut
			end)
		end
		tube(w * 0.34, WHITE:Lerp(P.hot, 0.2), 0, nil, 0.8)
		tube(w * 0.62, P.hot, 0.45, nil, 1)
		tube(w, P.hue, 0.62, nil, 1)
		-- (where it went stays a moment: a beam gone in a quarter of a second was missed by the eye)
		line(P, a, b, clamp(w * 0.5, 0.35, 0.95), clamp(w * 0.3, 0.25, 0.7), hold + 0.55, { color = P.hue, color1 = P.hue:Lerp(P.deep, 0.4), tr = 0.15, linger = true, bright = 2.2 })
		if not P.low then
			for i = 1, count(P, o.wind or 5, 2) do
				local a0 = i * 2.1
				local r = w * (0.7 + (i % 3) * 0.28)
				local s1, s2 = (cf * F(cos(a0) * r, sin(a0) * r, 0)).Position, (cf * F(cos(a0 + 2.6) * r, sin(a0 + 2.6) * r, -L)).Position
				line(P, s1, s2, 0.05, 0.1, hold + 0.15, { t0 = (i - 1) * 0.02, grow = true, bend = (cf.RightVector * cos(a0 + 1.3) + cf.UpVector * sin(a0 + 1.3)) * r * 1.6, color = P.hot, color1 = P.hue, tr = 0.15, linger = true })
			end
		end
	end)
end

function FxPieces.wave(P: any, from: Vector3, dir: Vector3, len: number, w: number, o: any?)
	o = o or {}
	local d = flat(dir)
	local side = V(-d.Z, 0, d.X)
	local stone, mat = Bl.surface(from)
	local n = count(P, o.n or clamp(floor(len / 2.6), 4, 14), 4)
	local speed = o.speed or 70
	-- (the way it runs, lit along the floor: both its edges)
	for _, k in { -1, 1 } do
		local g = onFloor(P, from + d * 1.5 + side * k * w * 0.42, 0.12)
		line(P, g, g + d * (len - 1.5), 0.5, 0.18, len / speed + 0.5, { t0 = o.t0, grow = true, linger = true, color = P.hue, color1 = P.hot, tr = 0.1, bright = 2.4 })
	end
	for i = 1, n do
		local at = onFloor(P, from + d * len * i / n + side * ((i % 2) * 2 - 1) * w * 0.12, 0)
		local h = (o.h or 2.2) * (0.6 + 0.6 * i / n)
		local base = CFrame.lookAt(at, at + d) * A(rad(24), 0, rad((i % 2 * 2 - 1) * 10))
		later((o.t0 or 0) + len * i / n / speed, function()
			local life = 0.62
			-- (three broken pieces of the floor side by side, never one plank)
			local gems = Fx.gems() and not o.mat
			for j = -1, 1 do
				local h2 = h * (if j == 0 then 1.15 else 0.75 + rnd() * 0.2)
				local seat = base * F(j * w * 0.27, 0, math.abs(j) * w * 0.12) * A(0, j * -0.4 + (rnd() - 0.5) * 0.4, j * -0.24)
				local tone = o.color or stone:Lerp(BLACK, 0.12 + rnd() * 0.2)
				part(P, if gems then nil else Enum.PartType.CornerWedge, { Name = "Ridge", Gem = if gems then (if (i + j) % 2 == 0 then "slabA" else "slabB") else nil, Size = V(w * 0.36, h2, 0.55 + w * 0.06), CFrame = seat * F(0, -h2, 0), Color = tone, Material = o.mat or mat, Transparency = o.tr or 0 }, life, function(p, k)
					local t = k * life
					local up = out(clamp((t - math.abs(j) * 0.02) / 0.08, 0, 1))
					local sink = clamp((t - 0.3) / 0.32, 0, 1)
					p.CFrame = seat * F(0, -h2 * 0.6 + h2 * 0.95 * up - h2 * sink * sink * 1.3, 0)
				end)
			end
			local bed = spr("shardbed")
			if bed and i % 2 == 1 and not o.mat then
				bed.emit("shardbed", { own = P.me, frames = i % 4, at = at + UP * h * 0.3, life = 0.9, aspect = 2, size = { { 0, h * 0.3 }, { 0.12, h * 0.95 }, { 1, h * 0.8 } }, alpha = { { 0, 1 }, { 0.5, 0.9 }, { 1, 0 } }, color = P.hot, color1 = P.deep, bright = lit(2.4) })
			end
			if i % 2 == 0 then
				stroke(P, at + side * w * 0.5 + UP * 0.1, at - side * w * 0.5 + UP * 0.1, 0.12, { color = P.core, draw = 0.04, hold = 0.12, fade = 0.3 })
			end
		end)
	end
end

function FxPieces.airBlade(P: any, from: Vector3, to: Vector3, w: number, o: any?)
	o = o or {}
	local way = to - from
	if way.Magnitude < 1 then
		return
	end
	local d = way.Unit
	local time = o.time or clamp(way.Magnitude / 120, 0.08, 0.6)
	local tilt = rad(o.tilt or 0)
	local base = CFrame.lookAt(from, to) * A(0, 0, tilt)
	-- (three thin pieces make its bow: the middle leads, the tips trail)
	for i = -1, 1 do
		part(P, nil, { Name = "Blade", Size = V(w * 0.42, 0.07, 0.42), CFrame = base, Color = if i == 0 then P.hot else P.core }, time + 0.12, function(p, k)
			local t = k * (time + 0.12)
			local g = clamp(t / time, 0, 1)
			local shut = clamp((t - time) / 0.12, 0, 1)
			p.CFrame = base * F(i * w * 0.34, 0, -way.Magnitude * g + math.abs(i) * w * 0.16) * A(0, -i * 0.55, 0)
			p.Size = V(w * 0.42 * (1 - shut), 0.07, 0.42)
			p.Transparency = 0.1 + 0.9 * shut
		end)
	end
	-- (and the air it cut, closing behind it)
	line(P, from, to, min(0.5, w * 0.1), min(0.95, w * 0.22), time + 0.42, { grow = true, linger = true, color = P.hue, color1 = P.hot, tr = 0.2, bright = 2.2 })
	local s = spr("streak")
	if s and not P.low then
		s.burst("streak", from + d * way.Magnitude * 0.5, count(P, 5), { dir = d, spread = 0.12, speed = { 30, 60 }, drag = 4, align = true, aspect = 0.1, size = w * 0.5, lifeRange = { 0.12, 0.24 }, alpha = { { 0, 0.8 }, { 1, 0 } }, color = P.core, bright = lit(1.5) })
	end
end

function FxPieces.skyRain(P: any, at: Vector3, R: number, n: number, o: any?)
	o = o or {}
	local c = count(P, n, 4)
	local high = o.high or 34
	for i = 1, c do
		local a = i * 2.39996
		local spot = onFloor(P, at + round(a) * R * math.sqrt(i / c) * 0.95)
		local t0 = (o.t0 or 0) + (o.over or 0.5) * (i - 1) / c
		-- (the spot first, small and quiet; then the line)
		if not P.low then
			stroke(P, spot - V(0.5, 0, 0), spot + V(0.5, 0, 0), 0.08, { t0 = t0, draw = 0.05, hold = 0.12, fade = 0.1, tr = 0.4 })
			stroke(P, spot - V(0, 0, 0.5), spot + V(0, 0, 0.5), 0.08, { t0 = t0, draw = 0.05, hold = 0.12, fade = 0.1, tr = 0.4 })
		end
		later(t0 + 0.12, function()
			local lean = o.lean or V(0, 0, 0)
			local top = spot + UP * high - lean
			local len = o.len or 5
			local cf = CFrame.lookAt(top, spot, V(1, 0, 0))
			local L = (spot - top).Magnitude
			part(P, nil, { Name = "Falling", Size = V(o.w or 0.16, o.w or 0.16, len), CFrame = cf, Color = if i % 3 == 0 then P.hot else P.core }, 0.42, function(p, k)
				local t = k * 0.42
				local g = clamp(t / 0.13, 0, 1)
				local shut = clamp((t - 0.13) / 0.29, 0, 1)
				local l = len * (1 - shut * 0.6)
				p.Size = V((o.w or 0.16) * (1 - shut * 0.5), (o.w or 0.16) * (1 - shut * 0.5), l)
				p.CFrame = cf * F(0, 0, -(L - l / 2) * g)
				p.Transparency = shut * shut
			end)
			later(0.12, function()
				if o.land then
					o.land(spot, i)
				else
					FxPieces.core(P, spot + UP * 0.6, 0.9, { rays = 0.7 })
				end
			end)
		end)
	end
end

function FxPieces.dome(P: any, at: Vector3, R: number, life: number, o: any?)
	o = o or {}
	local g = onFloor(P, at, 0.05)
	local ribs = if P.low then 3 else 5
	local h = R * (o.squash or 0.86)
	-- (it closes from the foot to the top: each rib one bow of light, so it is round)
	for r = 1, ribs * 2 do
		local d = round((r - 1) / ribs * pi)
		local foot, top = g + d * R, g + UP * h
		line(P, foot, top, (o.w or 0.13) * 2.4, (o.w or 0.13) * 1.1, life, { t0 = (o.t0 or 0) + (r % 3) * 0.03, grow = true, linger = true, bend = (d * R + UP * h) * 0.24, color = if r % 3 == 0 then P.hot else P.hue, color1 = P.hot, tr = o.tr or 0.35, bright = 3 })
	end
	local sides = if P.low then 8 else 14
	for i = 1, sides do
		local a, b = i / sides * 2 * pi, (i + 0.8) / sides * 2 * pi
		stroke(P, g + round(a) * R, g + round(b) * R, 0.2, { t0 = (o.t0 or 0) + i * 0.006, draw = 0.05, hold = life - 0.15, fade = 0.3, tr = 0.1 })
	end
	-- (its skin: hardly there, enough to see where inside begins)
	if not P.low then
		later(o.t0, function()
			part(P, Enum.PartType.Ball, { Name = "Skin", Size = V(1, 1, 1), CFrame = F(g), Color = P.core, Material = M_.Glass, Transparency = 0.9 }, life + 0.2, function(p, k)
				local t = k * (life + 0.2)
				local size = R * 2 * out(clamp(t / 0.2, 0, 1))
				p.Size = V(size, size, size)
				p.CFrame = F(g)
				p.Transparency = 0.9 + 0.1 * clamp((t - life + 0.1) / 0.3, 0, 1)
			end)
		end)
	end
end

function FxPieces.chain(P: any, a: Vector3, b: Vector3, o: any?)
	o = o or {}
	local L = (b - a).Magnitude
	if L < 0.6 then
		return
	end
	local n = count(P, clamp(L / 1.1, 4, 18), 4)
	local cf = CFrame.lookAt(a, b)
	local hold = o.hold or 0.6
	local len = L / n
	for i = 1, n do
		local u = (i - 0.5) / n
		local life = 0.14 + hold + 0.25
		later((o.t0 or 0) + u * 0.1, function()
			part(P, nil, { Name = "Link", Size = V(0.42, 0.12, len * 0.86), CFrame = cf, Color = if i % 2 == 0 then P.core else P.core:Lerp(P.dark, 0.45), Material = o.mat or (if i % 2 == 0 then M_.Neon else M_.Metal), Transparency = 0 }, life, function(p, k)
				local t = k * life
				-- (slack, then tight; it rings once as it stops)
				local tight = clamp(t / 0.14, 0, 1)
				local sag = (1 - out(tight)) * L * 0.16 + (if tight >= 1 then math.exp(-(t - 0.14) * 16) * sin((t - 0.14) * 60) * 0.25 else 0)
				local gone = clamp((t - 0.14 - hold) / 0.25, 0, 1)
				p.CFrame = cf * F(0, -sin(u * pi) * sag - gone * gone * 1.5, -L * u) * A(0, 0, (i % 2) * pi / 2 + gone * 2)
				p.Transparency = gone
			end)
		end)
	end
end

function FxPieces.clones(P: any, n: number, o: any?)
	o = o or {}
	local model = P.model
	if not model then
		return
	end
	for i = 1, max(1, floor(n * (if P.low then 0.5 else 1) + 0.5)) do
		later((o.t0 or 0) + (i - 1) * (o.every or 0.05), function()
			Fx.afterimage(model, o.color or P.dark:Lerp(P.core, 0.5), o.life or 0.3, P.at)
		end)
	end
end

-- the figures: { points round (n), step (a star when more than 1), thick } drawn in order
local FIGURE: { [string]: any } = {
	mage = { rings = { { n = 6, r = 1, w = 0.1 }, { n = 3, r = 0.98, w = 0.08, turn = pi / 6 }, { n = 3, r = 0.98, w = 0.08, turn = pi / 2 } }, ticks = 12 },
	healer = { petals = 8 },
	tanker = { rings = { { n = 6, r = 1, w = 0.34 }, { n = 6, r = 0.72, w = 0.16 } } },
	ranger = { cross = true },
	assassin = { slits = 2 },
	fighter = { cracks = 7 },
}
function FxPieces.seal(P: any, at: Vector3, R: number, life: number, o: any?)
	o = o or {}
	local fig = FIGURE[o.figure or P.class] or FIGURE.mage
	local g = if o.air then at else onFloor(P, at, 0.07) -- (air: it hangs where it is said)
	local t0 = o.t0 or 0
	local draw = o.draw or min(0.3, life * 0.4)
	local turn0 = o.turn or 0
	local fade = { draw = 0.05, hold = max(0.05, life - draw - 0.25), fade = 0.25, tr = o.tr or 0.15, color = o.color or P.core, fold = true }
	local function with(t: number, extra: any?): any
		local c = table.clone(fade)
		c.t0 = t0 + t
		for k, v in extra or {} do
			(c :: any)[k] = v
		end
		return c
	end
	-- (while a Hunter with a class upgrade winds up, it is wider, and every other ring the second colour)
	if P.winding then
		R *= 1 + 0.26 * P.grade
	end
	for ri, ring in fig.rings or {} do
		if P.winding and P.second then
			fade.color = if ri % 2 == 1 then P.second else o.color or P.core
		end
		if P.low and ri > 2 then
			break
		end
		for i = 1, ring.n do
			local a = (i - 1) / ring.n * 2 * pi + (ring.turn or 0) + turn0
			local b = i / ring.n * 2 * pi + (ring.turn or 0) + turn0
			stroke(P, g + round(a) * R * ring.r, g + round(b) * R * ring.r, ring.w * (o.thick or 1), with(draw * ((i - 1) / ring.n * 0.6 + (ri - 1) * 0.2), { draw = draw / ring.n * 1.4, flat = 0.4 }))
		end
	end
	if fig.ticks and not P.low then
		for i = 1, count(P, fig.ticks) do
			local d = round(i / fig.ticks * 2 * pi + turn0)
			stroke(P, g + d * R * 1.07, g + d * R * (if i % 3 == 0 then 1.22 else 1.13), 0.07, with(draw * 0.7 + i * 0.008))
		end
	end
	if fig.petals then
		-- (a flower: each petal two bowed lines meeting at a point)
		local n = if P.low then 5 else fig.petals
		for i = 1, n do
			local a = i / n * 2 * pi + turn0
			local d, side = round(a), round(a + pi / 2)
			for _, k in { -1, 1 } do
				line(P, g + d * R * 0.12, g + d * R, 0.1, 0.1, life, { t0 = t0 + draw * 0.5 * i / n, grow = true, bend = side * k * R * 0.2, color = o.color or P.hot, color1 = o.color or P.hue, tr = 0.1, linger = true, bright = 2.5 })
			end
		end
	end
	if fig.cross then
		-- (a sight: four brackets closing in, and a point)
		for i = 0, 3 do
			local a = i / 4 * 2 * pi + turn0 + pi / 4
			local d, side = round(a), round(a + pi / 2)
			local corner = g + d * R
			stroke(P, corner - (d - side).Unit * R * 0.36, corner, 0.12, with(i * 0.02))
			stroke(P, corner, corner - (d + side).Unit * R * 0.36, 0.12, with(i * 0.02 + 0.03))
			stroke(P, g + round(a - pi / 4) * R * 0.72, g + round(a - pi / 4) * R * 0.46, 0.08, with(0.06 + i * 0.015))
		end
	end
	if fig.slits then
		local d = o.dir or P.dir
		local side = V(-flat(d).Z, 0, flat(d).X)
		stroke(P, g - side * R - flat(d) * R * 0.3, g + side * R + flat(d) * R * 0.3, 0.07, with(0, { draw = 0.04 }))
		stroke(P, g + side * R * 0.8 - flat(d) * R * 0.4, g - side * R * 0.8 + flat(d) * R * 0.4, 0.05, with(0.05, { draw = 0.04, color = P.hot }))
	end
	if fig.cracks then
		-- (hairlines running out of the front foot, each with one bend)
		local n = count(P, fig.cracks, 4)
		for i = 1, n do
			local a = (i + rnd() * 0.6) / n * 2 * pi
			local mid = g + round(a) * R * 0.5
			local tip = g + round(a + (rnd() - 0.5) * 0.7) * R * (0.8 + rnd() * 0.4)
			stroke(P, g + round(a) * 0.4, mid, 0.13, with(rnd() * 0.04, { draw = 0.05, fold = false, color = P.dark:Lerp(P.core, 0.55) }))
			stroke(P, mid, tip, 0.08, with(0.05 + rnd() * 0.04, { draw = 0.05, fold = false }))
		end
	end
end

-- solid plates standing before a point, facing `face`. o: t0, life, size, fly (they come in from
-- outside), out (they are thrown outward at the end)
function FxPieces.plates(P: any, at: Vector3, face: Vector3, n: number, o: any?)
	o = o or {}
	local d = flat(face)
	local size = o.size or 1.7 * P.s
	local life = o.life or 0.5
	local c = max(3, if P.low then min(n, 3) else n)
	for i = 1, c do
		local slot = i - (c + 1) / 2
		local arc = slot * rad(if o.spread and o.follow then 360 / c else o.spread or 30)
		local dir = CFrame.Angles(0, -arc, 0) * d
		local seat = CFrame.lookAt(at + dir * (o.radius or 2.4), at + dir * 9) * F(0, (if i % 2 == 0 then 0.35 else -0.1), 0)
		local t0 = (o.t0 or 0) + math.abs(slot) * 0.035
		later(t0, function()
			local function pose(p: BasePart, k: number, tr: number)
				local t = k * life
				local come = out(clamp(t / 0.1, 0, 1))
				local go = clamp((t - life + 0.2) / 0.2, 0, 1)
				local push = if o.fly == false then 0 else (1 - come) * 3
				local cf = seat * F(0, 0, -push - (if o.out then go * 4 else 0)) * A(0, 0, (1 - come) * 0.8)
				if o.follow then
					-- (it goes with whoever it guards, and slowly round them)
					local now = o.follow()
					cf = F(now) * A(0, t * (o.turns or 0) * 2 * pi, 0) * F(-(o.at or at)) * cf
				end
				p.CFrame = cf
				-- (once it is up it clears, so you see past it)
				local thin = tr + (o.clear or 0) * clamp((t - 0.3) / 0.4, 0, 1)
				p.Transparency = thin + (1 - thin) * max(go * go, 1 - come)
			end
			part(P, nil, { Name = "Plate", Size = V(size * 0.78, size * 1.5, 0.22), CFrame = seat, Color = STEEL:Lerp(P.dark, 0.55), Material = M_.Metal, Transparency = 0.1 }, life, function(p, k)
				pose(p, k, 0.1)
			end)
			part(P, nil, { Name = "Edge", Size = V(size * 0.84, 0.1, 0.28), CFrame = seat, Color = P.core, Transparency = 0 }, life, function(p, k)
				pose(p, k, 0)
				p.CFrame *= F(0, size * 0.76, 0)
			end)
		end)
	end
end

-- BREATH: it pours out of a mouth or a hand and spreads as it goes, thin and hot at the start, slow
-- and dark at the end. o.gas: it hangs instead of burning
function FxPieces.breath(P: any, from: Vector3, d: Vector3, reach: number, o: any?)
	o = o or {}
	local gas = o.gas == true
	local key = if gas then "breathGas" else "breathFire"
	if not Fx.PRESET[key] then
		Fx.PRESET[key] = function(c: Color3, s: number): any
			return { tex = if gas then "smoke" else "fire", color = if gas then ColorSequence.new(c, c:Lerp(BLACK, 0.55)) else ColorSequence.new({ ColorSequenceKeypoint.new(0, c:Lerp(WHITE, 0.6)), ColorSequenceKeypoint.new(0.35, c), ColorSequenceKeypoint.new(1, c:Lerp(BLACK, 0.7)) }),
				life = if gas then { 0.7, 1.2 } else { 0.3, 0.52 }, speed = if gas then { 34 * s, 62 * s } else { 58 * s, 96 * s }, spread = 15, drag = if gas then 3.6 else 3.4, dirn = Enum.NormalId.Front,
				accel = V(0, if gas then 0.6 else 5, 0), light = if gas then 0.15 else 0.9, lit = if gas then 0.4 else nil, bright = if gas then 1.4 else 4, z = 1, spin = { -80, 80 },
				size = { { 0, 1 * s }, { 0.35, 4.4 * s }, { 1, (if gas then 7.5 else 6) * s } }, transp = { { 0, 0.3 }, { 0.12, if gas then 0.25 else 0.05 }, { 0.6, 0.45 }, { 1, 1 } } }
		end
	end
	local puffs = if P.low then 3 else 7
	local cf = CFrame.lookAt(from, from + d)
	for i = 0, puffs - 1 do
		later((o.t0 or 0) + i * 0.028, function()
			Fx.emitAt(key, cf * A(0, (rnd() - 0.5) * 0.3, 0), max(1, floor((if P.low then 2 else 6) * (if P.me then 1 else 0.6))), if i % 3 == 0 then P.hot else P.hue, reach / 15)
		end)
	end
	-- (the floor under it lit, and scorched or wet after)
	for i = 1, 3 do
		FxPieces.cool(P, onFloor(P, from + d * reach * (0.2 + i * 0.24), 0), reach * (0.08 + i * 0.05), if gas then 1.6 else 1, { flat = true, t0 = 0.05 * i })
	end
end

-- SMOKE that rolls out of a point, fills R and hangs there, thinning, for `life` seconds
function FxPieces.smoke(P: any, at: Vector3, R: number, life: number, o: any?)
	o = o or {}
	if not Fx.PRESET.screen then
		Fx.PRESET.screen = function(c: Color3, s: number): any
			return { tex = "smoke", color = ColorSequence.new(c:Lerp(WHITE, 0.2), c:Lerp(BLACK, 0.35)), life = { 1.5, 2.3 }, speed = { 10 * s, 46 * s }, spread = 85, drag = 4.6, accel = V(0, 0.5, 0), light = 0, lit = 0.75, bright = 1, z = 0, spin = { -28, 28 },
				size = { { 0, 2.4 * s }, { 0.15, 8 * s }, { 1, 12 * s } }, transp = { { 0, 0.45 }, { 0.08, 0.12 }, { 0.6, 0.35 }, { 1, 1 } } }
		end
	end
	local c = o.color or rgb(120, 124, 136):Lerp(P.hue, 0.18)
	local g = onFloor(P, at, 0.6)
	local n = if P.low then 5 else floor(16 * (if P.me then 1 else 0.6))
	later(o.t0, function()
		Fx.emitAt("screen", F(g), n, c, R / 8)
	end)
	-- (kept up while it lasts, thinly)
	for i = 1, clamp(floor(life / 1.1), 0, 7) do
		later((o.t0 or 0) + i * 1.1, function()
			Fx.emitAt("screen", F(g + round(i * 2.4) * R * 0.45), max(2, floor(n * 0.35)), c, R / 11)
		end)
	end
end

-- A CLOUD, A BANK OF MIST: smoke that hangs about a thing that moves or stands (it is hidden, only its place
-- and its size count). size: how broad the puffs get (Roblox stops at 10). o: thick (0..1), rate, rise
function FxPieces.fog(P: any, host: BasePart, color: Color3, size: number, o: any?)
	o = o or {}
	host.Transparency = 1
	pcall(function()
		local thick = o.thick or 0.7
		local s = clamp(size, 2, 10)
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "Fog"
		pe.Texture = (require((script.Parent :: any).FxShipped) :: any).shown("rbxasset://textures/particles/smoke_main.dds")
		pe.Color = ColorSequence.new(color:Lerp(WHITE, 0.12), color)
		pe.LightInfluence, pe.LightEmission = 0.35, 0
		pe.Shape, pe.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Volume
		pe.Lifetime = NumberRange.new(1.7, 2.7)
		pe.Rate = (o.rate or 7) * (if P.low then 0.5 else 1)
		pe.Speed = NumberRange.new(0.2, 1.2)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Acceleration = V(0, o.rise or 0, 0)
		pe.Rotation, pe.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-14, 14)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s * 0.6), NumberSequenceKeypoint.new(1, s) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, 1 - thick), NumberSequenceKeypoint.new(0.7, 1 - thick * 0.7), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = host
		Watch.emit(pe, if P.low then 2 else 5)
	end)
end

-- a low wall walking outward from r0 to R: solid, so the reach of a blow is a thing you see coming
function FxPieces.shockwall(P: any, at: Vector3, R: number, o: any?)
	o = o or {}
	local g = onFloor(P, at, 0)
	local dur = o.dur or clamp(R / 42, 0.16, 0.5)
	local h = o.h or (0.6 + P.s * 0.5)
	-- (single stones, however far it goes: a long wall gets more of them, never wider ones)
	local wide, thick = clamp(h * 1.5, 1.1, 3.4), clamp(h * 0.6, 0.5, 1.5)
	local n = if P.low then clamp(floor(2 * pi * R / (wide * 3)), 8, 16) else max(count(P, o.n or 14, 9), clamp(floor(2 * pi * R / (wide * 1.7)), 8, 34))
	local stone, mat = Bl.surface(at)
	for i = 1, n do
		local d = round(i / n * 2 * pi)
		later(o.t0, function()
			local life = dur + 0.18
			part(P, nil, { Name = "Wall", Size = V(1, h, thick), CFrame = F(g), Color = stone:Lerp(P.core, o.tint or 0.22), Material = mat, Transparency = 0 }, life, function(p, k)
				local t = k * life
				local g1 = clamp(t / dur, 0, 1)
				local r = R * (0.2 + 0.8 * (1 - (1 - g1) ^ 1.8))
				local sink = clamp((t - dur) / 0.18, 0, 1)
				local tall = h * (0.55 + 0.45 * sin(min(1, g1 * 1.15) * pi * 0.5)) * (1 - sink)
				-- (broken ground, no two alike: one leans out, one stands, one is a stump)
				tall *= 0.72 + 0.28 * sin(i * 2.4)
				p.Size = V(min(2 * pi * r / n * 0.86, wide * (0.75 + 0.25 * sin(i * 1.7))), max(0.05, tall), min(thick, max(0.05, tall)))
				p.CFrame = CFrame.lookAt(g + d * (r + sin(i * 4.3) * h * 0.4), g + d * (r + 90)) * A(rad(-26 + 16 * sin(i * 5.1)), sin(i * 3.1) * 0.6, sin(i * 2.9) * 0.3) * F(0, tall * 0.42, 0)
			end)
		end)
	end
	local s = spr("shockring", "plane")
	if s then
		for i = 0, if P.low then 0 else 1 do
			s.plane("shockring", { own = P.me, at = g + UP * (0.1 - i * 0.02), normal = UP, delay = (o.t0 or 0) + i * 0.09, life = dur + 0.2, size = { { 0, R * 0.4 }, { 0.6, R * 1.9 }, { 1, R * (2.1 + i * 0.3) } }, alpha = { { 0, 0.9 }, { 0.5, 0.6 }, { 1, 0 } }, color = if i == 0 then P.hot else P.core, bright = lit(1.6), rot = rnd() * 360 })
		end
	end
end

function FxPieces.pins(P: any, at: Vector3, R: number, n: number, o: any?)
	o = o or {}
	local life = o.life or 0.9
	local back = -flat(o.dir or P.dir)
	for i = 1, count(P, n, 2) do
		local spot = onFloor(P, at + round(i * 2.4) * R * math.sqrt((i - 0.6) / n), 0)
		local lean = (UP * 1.5 + back * (0.7 + rnd() * 0.4) + round(i * 5) * 0.2).Unit
		local L = 3.2 * P.s * (0.85 + rnd() * 0.3)
		later((o.t0 or 0) + (i - 1) * 0.02, function()
			local cf = CFrame.lookAt(spot, spot + lean, V(1, 0, 0.01))
			part(P, nil, { Name = "Shaft", Size = V(0.12, 0.12, L), CFrame = cf, Color = if i % 3 == 0 then P.hot else P.core }, life, function(p, k)
				local t = k * life
				local go = clamp((t - life + 0.25) / 0.25, 0, 1)
				local shiver = math.exp(-t * 11) * sin(t * 80) * 0.09
				p.CFrame = cf * A(shiver, shiver * 0.6, 0) * F(0, 0, -L * 0.42 - go * 2)
				p.Size = V(0.12, 0.12, L * (1 - go * 0.7))
				p.Transparency = go
			end)
			-- (its fletching: what makes a line an arrow)
			for _, k2 in { -1, 1 } do
				part(P, nil, { Name = "Fletch", Size = V(0.42, 0.05, 0.75), CFrame = cf, Color = P.core:Lerp(P.dark, 0.3), Material = M_.SmoothPlastic }, life - 0.1, function(p, k)
					local t = k * (life - 0.1)
					p.CFrame = cf * F(0, 0, -L * 0.84) * A(0, 0, k2 * 0.7) * F(0.2, 0, 0)
					p.Transparency = clamp((t - life + 0.4) / 0.3, 0, 1)
				end)
			end
		end)
	end
end

function FxPieces.petals(P: any, at: Vector3, R: number, n: number, o: any?)
	o = o or {}
	later(o.t0, function()
		local c = count(P, n, 4)
		local gems = Fx.gems()
		local life = o.life or 1.1
		local feather = if P.soft or not gems then spr("feather") else nil
		if feather then
			-- (a Healer's are feathers of light: thrown up, then hanging and turning as they come down)
			for i = 1, c do
				local d = round(i * 2.4 + rnd())
				local w = (0.9 + rnd() * 0.7) * (0.7 + P.s * 0.4)
				local go = R * (0.45 + rnd() * 0.65)
				local up = (o.rise or 3) * (0.6 + rnd() * 0.7)
				local inward = o.inward == true
				feather.emit("feather", { own = P.me, at = at + (if inward then d * go + UP * up else d * 0.4), follow = P.shift, vel = (if inward then -d * go - UP * up * 0.8 else d * go * 2.6 + UP * up * 3) * (if inward then 1 / life else 1), drag = if inward then 0 else 2.6, accel = if inward then nil else V(0, -1.1, 0), delay = rnd() * 0.12, life = life * (0.85 + rnd() * 0.4), aspect = 0.5,
					size = { { 0, w * 0.4 }, { 0.15, w }, { 1, w * 0.9 } }, alpha = { { 0, 0 }, { 0.08, 1 }, { 0.65, 0.95 }, { 1, 0 } }, color = WHITE:Lerp(P.hot, 0.3), color1 = P.hue, bright = lit(2.4), rot = rnd() * 360, spin = (rnd() - 0.5) * 150 })
			end
			return
		end
		for i = 1, c do
			local a = i * 2.4 + rnd()
			local d = round(a)
			local r1 = R * (0.45 + rnd() * 0.65)
			local rise = (o.rise or 3) * (0.6 + rnd() * 0.7)
			local w = (0.34 + rnd() * 0.24) * P.s
			local t0 = rnd() * 0.12
			local s1, s2 = 3 + rnd() * 4, rnd() * 6
			local inward = o.inward == true
			part(P, nil, { Name = "Petal", Gem = if gems then "petal" else nil, Size = if gems then V(w, w * 1.7, w * 0.8) else V(w, 0.05, w * 1.7), CFrame = F(at), Color = if i % 3 == 0 then PETAL elseif i % 3 == 1 then WARM else WHITE:Lerp(P.core, 0.55), Material = M_.SmoothPlastic, Transparency = 0.05 }, life, function(p, k)
				local t = max(0, k * life - t0)
				local g = if inward then 1 - out(clamp(t / (life * 0.9), 0, 1)) else out(clamp(t / (life * 0.7), 0, 1))
				local h = if inward then rise * (1 - g) else rise * sin(min(1, t / life * 1.25) * pi * 0.62)
				-- (they swing as they come down, and never fall straight)
				local turn = a + (if inward then (1 - g) * 3.5 else t * 0.9)
				p.CFrame = F(at + round(turn) * r1 * g + UP * h + d * sin(t * 4 + s2) * 0.2) * A(sin(t * s1 + s2) * 0.9, t * 2 + s2, cos(t * s1) * 0.7)
				p.Transparency = 0.05 + 0.95 * clamp((k - 0.72) / 0.28, 0, 1)
			end)
		end
	end)
end


-- a frame of four (or n) bars, turning as it opens, locking square: the Mage's own
function FxPieces.frame(P: any, at: Vector3, R: number, o: any?)
	o = o or {}
	local n = o.n or 4
	local look = o.normal or P.dir
	local base = CFrame.lookAt(at, at + look, if math.abs(look.Y) > 0.9 then V(1, 0, 0) else UP)
	local life = o.life or 0.42
	local side = 2 * sin(pi / n)
	later(o.t0, function()
		for i = 1, n do
			local a = (i - 0.5) / n * 2 * pi
			part(P, nil, { Name = "Frame", Size = V(0.1, 0.1, 0.1), CFrame = base, Color = o.color or P.core, Transparency = 0 }, life, function(p, k)
				local t = k * life
				local open = out(clamp(t / 0.12, 0, 1))
				local shut = clamp((t - life + 0.12) / 0.12, 0, 1)
				local r = R * (0.25 + 0.75 * open) * (1 - shut * shut * 0.9)
				local spin = (o.spin or 1) * (1 - open) * pi * 0.75 + (o.turn or 0)
				local w = (o.w or 0.12) * (1 - shut * 0.6)
				p.Size = V(r * side * 1.02, w, w)
				p.CFrame = base * A(0, 0, spin + a) * F(0, r * cos(pi / n), 0)
				p.Transparency = shut * 0.7
			end)
		end
	end)
end

return FxPieces
