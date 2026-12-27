--[[
	WHOSE ABILITY IT IS (BitLeveling, client): every ability of a class goes through that class's hand,
	put together from client/FxPieces. client/SkillFx calls these three:

		FxHands.cast(I, seconds)              its wind-up, while it is being cast
		FxHands.play(I, targets, wait)        the move itself; it lands `wait` seconds from now.
		                                      false: this shape isn't drawn here (SkillFx draws it)

	  Mage      precise: figures drawn on the floor, crystal, beams with a hard core
	  Assassin  thin and fast: the light goes out, one cut that opens late, no floor broken, no circles
	  Fighter   heavy: the floor lifts in slabs of its own stone, dust, one broad stroke
	  Tanker    solid: plates that close and slam, a wall that walks outward
	  Ranger    lines and marks: a sight line, brackets that close, shafts left standing
	  Healer    warm: a flower opening, petals, light climbing slowly

	SIZE BY THE BLOW: an ability's weight (3 a skill, 4 a high-rank one, 5 an ultimate, 6 a Monarch's)
	picks how much of FxPieces' list it gets. If everything is big, nothing is.
]]
local FxPieces = require(script.Parent:WaitForChild("FxPieces"))
local FxMoves = require(script.Parent:WaitForChild("FxMoves"))
local Body: any = require(script.Parent:WaitForChild("FxBody"))
local Figure: any = require(script.Parent:WaitForChild("FxFigure"))
local Signs: any = require(script.Parent:WaitForChild("FxSigns"))
local Lift = require(script.Parent:WaitForChild("FxLift"))
local FxHands = {}
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any
local X: any = FxPieces
local Grade: any = require(script.Parent:WaitForChild("FxGrade"))
-- (the plain shapes the faceted ones fall back to: a point stays a point, never a cube)
local GEM_SHAPE: any = { spire = Enum.PartType.CornerWedge, cluster = Enum.PartType.CornerWedge, icicle = Enum.PartType.CornerWedge, double = Enum.PartType.CornerWedge, boulder = Enum.PartType.CornerWedge, slabA = Enum.PartType.CornerWedge, slabB = Enum.PartType.CornerWedge, petal = Enum.PartType.Wedge, fang = Enum.PartType.CornerWedge }
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local WARM = Color3.fromRGB(255, 206, 104)
local cos, sin, pi, max, min, clamp = math.cos, math.sin, math.pi, math.max, math.min, math.clamp

local function fx(): any
	return require((script.Parent :: any).CombatFx)
end

-- whose hand it is when nobody's class says so (a monster's, a Monarch's own, a test's)
local BY_ELEMENT = { physical = "fighter", earth = "fighter", holy = "healer", life = "healer", void = "assassin", blood = "assassin", venom = "assassin" }
function FxHands.classOf(I: any): string
	local c = I.class
	return if c and FxMoves.CLASS[c] then c else BY_ELEMENT[I.el or ""] or "mage"
end
-- a move's own number, always the same one: it picks its last touch
function FxHands.number(id: string): number
	local n = 7
	for i = 1, #id do
		n = (n * 31 + string.byte(id, i)) % 1000003
	end
	return n
end
function FxHands.look(I: any): any
	local class = FxHands.classOf(I)
	local ult = I.slot == "G"
	local P = X.look({ at = I.at, dir = I.dir, element = I.el, tier = I.tier, ult = ult, me = I.me, floor = I.floor, class = class, model = I.model, targets = I.targets, to = I.to })
	if class == "healer" and (I.el == "life" or I.el == "holy") then
		-- (a healer's light is warm, whatever it is made of)
		P.hot = P.hot:Lerp(WARM, 0.3)
		P.glow = P.hot
	end
	if I.awakened and I.pal then
		-- (its awakened form: its other colours, with sparks of the old one: Hunter/Abilities.AWAKENED)
		P.accent = P.hue
		P.hue, P.deep = I.pal.core, I.pal.dark
		P.hot = I.pal.core:Lerp(I.pal.glow, 0.7)
		P.core, P.glow, P.dark = P.hue, P.hot, P.hue:Lerp(BLACK, 0.72)
	elseif I.def.id then
		-- (two moves of one element are never quite the same colour)
		local n = FxHands.number(I.def.id)
		local h, sat, v = P.hue:ToHSV()
		P.hue = Color3.fromHSV((h + (n % 7 - 3) * 0.0065) % 1, clamp(sat * (0.92 + n % 5 * 0.04), 0, 1), v)
		P.core = P.hue
	end
	P.I = I
	-- (the ones measured too thin or too short to see: client/FxLift)
	local lift = I.def.id and Lift[I.def.id]
	if lift then
		P.lift, P.stay = lift[1], lift[2]
	end
	if not ult then
		-- (its R and T are client/UltFx's where it has taken a class on: a plain body under it, no figure)
		local slot, big = I.slot or I.def.slot, false
		if slot == "R" or slot == "T" then
			pcall(function()
				local at = (require(script.Parent:WaitForChild("UltFx")) :: any).READY
				big = at ~= nil and at[class] == true
			end)
		end
		P.big = big
		P.fig = if big then nil else Figure.of(I.def)
	end
	if I.grade == nil then
		I.grade, I.second = Grade.of(I)
	end
	Grade.dress(P, I.grade, I.second)
	P.weight = if I.def.monarch and ult then 6 elseif ult then 5 elseif P.tier >= 4 or I.awakened then 4 else 3
	P.soft = FxHands.classOf(I) == "healer"
	P.R = X.REACH[P.weight]
	local r = tonumber(I.radius)
	if r and r > 0 then
		-- (as wide as it really reaches, so what you see is what it hits)
		P.R = clamp(r, P.R * 0.75, P.R * 1.25)
	end
	return P
end
local head = FxMoves.head
local function bodies(P: any): { any }
	local list = {}
	if P.model then
		table.insert(list, P.model)
	end
	for _, m in X.foes(if #P.targets > 0 then P.targets else { P.to }, 3) do
		table.insert(list, m)
	end
	return list
end

-- ══ the wind-up ══
local WIND: { [string]: (any, number) -> () } = {}
FxHands.WIND = WIND
-- (a big one is read from across the room: FxPieces.build, and a shape of the class's own over it)
local function hand(P: any): () -> Vector3
	local h = head(P)
	return function()
		return h
	end
end
function WIND.mage(P, t)
	X.seal(P, P.at, (2.1 + P.tier * 0.28) * (if P.ult then 1.6 else 1), t + 0.25, { draw = t * 0.7, turn = 0.2, figure = "mage" })
	X.gather(P, function()
		return head(P)
	end, t, { dim = if P.ult then 0.55 else nil })
	if P.weight >= 4 then
		local h = head(P) + P.dir * 0.8
		X.frame(P, h, 1.4 + P.tier * 0.16, { life = t + 0.05, n = 4 })
		X.frame(P, h, 1.4 + P.tier * 0.16, { life = t + 0.05, n = 4, turn = pi / 4, spin = -1, t0 = t * 0.3, color = P.hot })
		X.build(P, hand(P), t, { kind = "shard" })
	end
	if P.weight >= 5 then
		-- (three figures stacked overhead, each wider, turning against the one below)
		for i = 0, 2 do
			X.frame(P, P.at + UP * (4.6 + i * 1.7), 2 + i * 1.1, { n = 6 - i, life = t * (1 - i * 0.2) + 0.06, t0 = t * i * 0.2, normal = UP, w = 0.15, spin = if i % 2 == 0 then 1.5 else -1.5, color = if i == 1 then P.hot else P.hue })
		end
	end
end
function WIND.assassin(P, t)
	-- (no circle: hairlines shut on the blade like scissors, and the light goes)
	X.gather(P, function()
		return head(P)
	end, t, { n = 5, big = 0.5, R = 3, dim = if P.ult then 0.75 else 0.25 })
	local h = head(P)
	for i = 0, (if P.weight >= 5 then 5 elseif P.weight >= 4 then 2 else 0) do
		local far, a = 3.4 + i * 1.5, 0.5 + i * 0.52
		for _, k in { -1, 1 } do
			X.line(P, h + (P.right * cos(a) + UP * sin(a)) * k * far, h, 0.01, 0.12 + i * 0.02, t * 0.5, { t0 = t * (0.4 - i * 0.05), grow = true, fold = true, color = P.hot, bright = 6 })
		end
	end
	if P.weight >= 4 then
		X.build(P, hand(P), t, { kind = "knife", rings = false, n = if P.weight >= 5 then 12 else 5 })
	end
	X.clones(P, if P.weight >= 5 then 3 else 1, { t0 = t * 0.4, life = 0.3, every = t * 0.15, color = P.dark })
end
function WIND.fighter(P, t)
	-- (weight goes down into the front foot: the floor gives, dust comes in to it)
	X.gather(P, function()
		return head(P)
	end, t, { n = 7, dim = if P.ult then 0.55 else nil })
	local foot = P.at + P.dir * 0.6
	X.seal(P, foot, 1.8 + P.tier * 0.22, t + 0.3, { draw = t * 0.6, tr = 0.05, figure = "fighter" })
	X.dust(P, foot, 3 + P.tier * 0.35, { n = 6, inward = true, life = t + 0.2, alpha = 0.45 })
	if P.weight >= 4 then
		-- (the floor comes loose round them and hangs there)
		X.build(P, hand(P), t, { kind = "rock", n = if P.weight >= 5 then 14 else 6, high = if P.weight >= 5 then 5.5 else 3 })
		X.litter(P, P.at, if P.weight >= 5 then 4.5 else 2.6, { life = t + 0.2, t0 = t * 0.25 })
	end
	if P.weight >= 5 then
		-- (and the blow drawn on the air before it is struck: up the back, over the head)
		for i = -1, 1 do
			X.line(P, X.onFloor(P, P.at - P.dir * 3.4, 0.4) + P.right * i * 0.7, P.at + UP * 6.6 + P.right * i * 0.25, 0.08, 0.5 - math.abs(i) * 0.2, t * 0.75, { t0 = t * (0.2 + math.abs(i) * 0.08), grow = true, linger = true, bend = -P.dir * 1.9, color = P.hue, color1 = P.hot, bright = 5 })
		end
	end
end
function WIND.tanker(P, t)
	X.plates(P, P.at + UP * 0.2, P.dir, if P.weight >= 4 then 5 else 3, { life = t + 0.15, radius = 2.6 })
	X.gather(P, P.at + UP * 0.6 + P.dir * 2.4, t, { n = 6, dim = if P.ult then 0.5 else nil })
	X.seal(P, P.at, 2.2 + P.tier * 0.2, t + 0.2, { draw = t * 0.5, figure = "tanker" })
	if P.weight >= 4 then
		X.build(P, function()
			return P.at + UP * 0.8 + P.dir * 2.2
		end, t, { kind = "plate", n = if P.weight >= 5 then 10 else 5, high = 4 })
	end
	if P.weight >= 5 then
		-- (a wall of them behind, taller than they are, that will come down)
		X.plates(P, P.at + UP * 3.4, -P.dir, 7, { life = t * 0.85, t0 = t * 0.2, radius = 3.2, size = 2.6, spread = 26 })
	end
end
function WIND.ranger(P, t)
	local h = head(P)
	local to = P.targets[1] or P.to
	X.gather(P, function()
		return head(P)
	end, t, { n = 5, big = 0.45, R = 2.6, dim = if P.ult then 0.5 else nil })
	X.line(P, h, to + UP * 0.4, 0.03, 0.06, t, { grow = true, tr = 0.4, color = P.hot, color1 = P.hue, bright = 3 })
	X.seal(P, to, 1.7 * P.s, t + 0.2, { draw = t * 0.5, figure = "ranger" })
	if P.weight >= 4 then
		X.build(P, hand(P), t, { kind = "line", n = if P.weight >= 5 then 12 else 6 })
		-- (a fan of shafts hung over the shoulder, each drawn back in its turn)
		local n = if P.weight >= 5 then 9 else 4
		for i = 1, X.count(P, n, 3) do
			local a = (i - (n + 1) / 2) * (if P.weight >= 5 then 0.3 else 0.34)
			local seat = P.at + UP * (2.6 + cos(a) * 2.6) + P.right * sin(a) * 4 - P.dir * 0.8
			X.line(P, seat, seat + P.dir * 3.2 + (UP * cos(a) + P.right * sin(a)) * 0.2, 0.05, 0.26, t * (1 - i / n * 0.45), { t0 = t * i / n * 0.45, grow = true, linger = true, color = P.hue, color1 = P.hot, bright = 6 })
		end
	end
end
function WIND.healer(P, t)
	X.seal(P, P.at, (2 + P.tier * 0.25) * (if P.ult then 1.5 else 1), t + 0.4, { draw = t * 0.7, color = P.hue:Lerp(WARM, 0.45), figure = "healer" })
	X.gather(P, P.at + UP * 0.6, t, { n = 8, dim = if P.ult then 0.4 else nil })
	X.petals(P, X.onFloor(P, P.at, 0.3), 2.8, if P.weight >= 5 then 12 else 6, { inward = true, rise = 3.6, life = t + 0.15 })
	if P.weight >= 4 then
		X.build(P, function()
			return P.at + UP * 0.8
		end, t, { kind = "line", n = if P.weight >= 5 then 12 else 6, high = 5 })
	end
	if P.weight >= 5 then
		-- (feathers open behind them, a pair of wings before the light)
		X.plumes(P, P.at, 3.6, { life = t + 0.3, t0 = t * 0.3 })
	end
end
function FxHands.cast(I: any, t: number): boolean
	local f = WIND[FxHands.classOf(I)]
	if not f or t < 0.06 then
		return f ~= nil
	end
	local P = FxHands.look(I)
	-- (it goes along with them: they can walk while they cast)
	local from = I.caster and I.caster() or nil
	if from then
		P.shift = function(): Vector3
			return I.caster() - from
		end
	end
	P.winding = P.grade > 0
	local ok, err = pcall(function()
		f(P, t)
		Grade.wind(P, t)
		Signs.wind(P, t)
	end)
	if not ok then
		Watch.fail("the wind-up of a " .. tostring(I.class), err)
	end
	if P.ult and (P.class == "assassin" or P.class == "fighter") then
		X.readyFrame(P, bodies(P))
	end
	return ok
end
-- the key went down on a move with no cast of its own: it goes off as soon as the server answers, and
-- the body draws back meanwhile (client/PlayerAnim). So does its light, for that long: a move's own
-- sign (client/FxSigns), or a small gathering at the hand
function FxHands.press(I: any, t: number)
	local P = FxHands.look(I)
	local from = I.caster()
	P.shift = function(): Vector3
		return I.caster() - from
	end
	if not Signs.wind(P, t) then
		X.gather(P, hand(P), t, { n = 5, big = 0.45, R = 2.2 })
	end
	if P.weight >= 5 then
		X.build(P, hand(P), t, { kind = FxMoves.CLASS[P.class].throw, n = 6 })
	end
end

local camera_side: any = nil
-- ══ the moves ══
local MOVE: { [string]: { [string]: (any, { Vector3 }, number) -> () } } = {}
FxHands.MOVE = MOVE
for class in WIND do
	MOVE[class] = {}
end

-- FIGHTER, a slam: overhead, down, and the floor pays for it
local function slam(P: any, list: { Vector3 }, wait: number)
	local reach = if P.weight >= 5 then 4.5 else 3.4
	local goal = X.onFloor(P, P.at + P.dir * reach, 0)
	if P.I.def.center == "aim" and list[1] then
		goal = X.onFloor(P, list[1], 0)
	end
	local top = P.at + UP * (5 + P.s) - P.dir * 1.6
	X.smear(P, top, goal + UP * 0.6, { t0 = max(0, wait - 0.07), bend = (UP * 0.5 + P.dir) * 2.6, w = 0.7 * P.s, life = 0.17 })
	X.later(wait, function()
		X.blow(P, goal, P.weight, { R = P.R, frame = if P.weight >= 5 then bodies(P) else nil, dir = -UP })
	end)
	if P.weight >= 5 then
		-- (it goes on: a second ring of the floor, further out, a breath later)
		X.later(wait + 0.24, function()
			X.ground(P, goal, P.R * 1.25, { from = 0.8, n = 1.3, life = 1.2 })
			X.ring(P, goal, P.R * 1.7)
			X.sparks(P, goal + UP * 0.5, P.R * 0.8, { n = 40 * P.q })
			if P.me then
				fx().shake(0.3)
			end
		end)
	end
end
MOVE.fighter.shockwave, MOVE.fighter.cataclysm, MOVE.fighter.smite = slam, slam, slam

-- MAGE, a beam from the sky: a wheel turns overhead, the line comes down, crystal answers
local function skybeam(P: any, list: { Vector3 }, wait: number)
	local goal = X.onFloor(P, list[1] or P.to, 0)
	local high = 20 + P.weight * 3
	local w = 0.9 + P.weight * 0.55
	local s = X.sprites("ringdash", "plane")
	if s then
		for i = 1, if P.low then 1 else 2 do
			s.plane("ringdash", { own = P.me, at = goal + UP * (high - i * 0.6), normal = -UP, life = wait + 0.75, size = { { 0, P.R * (1.1 - i * 0.2) }, { 0.3, P.R * (1.7 - i * 0.35) }, { 0.8, P.R * (1.5 - i * 0.35) }, { 1, P.R * 0.5 } }, alpha = { { 0, 0 }, { 0.15, 1 }, { 0.8, 0.8 }, { 1, 0 } }, color = P.hot, color1 = P.hue, bright = 2, spin = if i == 1 then 210 else -140, rot = i * 50 })
		end
	end
	X.seal(P, goal, P.R * 0.55, wait + 0.5, { draw = max(0.05, wait * 0.8), figure = "mage" })
	X.beam(P, goal + UP * high, goal, w, { t0 = max(0, wait - 0.05), hold = 0.22 + P.weight * 0.07 })
	X.later(wait, function()
		X.blow(P, goal + UP * 1.2, P.weight, { R = P.R, spikes = if P.I.el == "frost" then "ice" else "crystal", ground = P.weight >= 5 and P.I.el ~= "frost" })
	end)
	if P.weight >= 4 then
		X.frame(P, goal + UP * 2.2, P.R * 0.5, { n = 6, life = 0.5, normal = UP, t0 = wait + 0.05, w = 0.14 })
		X.frame(P, goal + UP * 3.4, P.R * 0.36, { n = 6, life = 0.45, normal = UP, t0 = wait + 0.1, w = 0.1, spin = -1, color = P.hot })
	end
end
MOVE.mage.pillar, MOVE.mage.smite = skybeam, skybeam

-- ASSASSIN, an execution: they are through before you see it; the cut opens after
local function execute(P: any, list: { Vector3 }, wait: number)
	local goal = list[1] or P.to
	local chest = goal + UP * 0.5
	local way = (chest - P.at)
	way = if way.Magnitude > 1 then way.Unit else P.dir
	local past = chest + way * 6
	local cut = (X.flat(way):Cross(UP) * 0.82 + UP * 0.58).Unit
	local L = P.R * (if P.weight >= 5 then 1.05 else 1.3)
	X.smear(P, P.at + UP * 0.6, past, { t0 = max(0, wait - 0.05), w = 0.5, bend = UP * 0.3, n = 8, life = 0.18 })
	X.clones(P, 2, { t0 = max(0, wait - 0.04), life = 0.35, color = P.dark })
	local function open(delay: number)
		X.later(delay, function()
			-- (one long cut, longer than any blade; then two more across it, late)
			local big = P.weight >= 5
			local c = camera_side(chest)
			local cut2 = (X.flat(way):Cross(UP) * -0.94 + UP * 0.34).Unit
			local cut3 = (cut * 0.25 + UP).Unit
			X.cut(P, chest + c * 0.4, cut, L * 1.7, 0.46 * P.s, 0.5)
			X.cut(P, chest + c * 0.5, cut2, L * 1.25, 0.32 * P.s, 0.42, { t0 = 0.1 })
			if big then
				X.cut(P, chest + c * 0.6, cut3, L * 1, 0.26 * P.s, 0.38, { t0 = 0.18 })
			end
			X.core(P, chest, P.R * 0.55, { rays = 1 })
			for _, k in { -1, 1 } do
				X.sparks(P, chest, P.R * 0.85, { dir = cut * k, spread = 24, n = (if big then 130 else 30) * P.q })
			end
			if big then
				X.sparks(P, chest, P.R * 0.7, { t0 = 0.1, dir = cut2, spread = 24, n = 50 * P.q })
				X.sparks(P, chest, P.R * 0.7, { t0 = 0.1, dir = -cut2, spread = 24, n = 50 * P.q })
			end
			if P.weight >= 4 then
				X.ring(P, chest, P.R * 0.8, { up = true, t0 = 0.08, lift = 0 })
				X.shafts(P, chest, P.R, { alpha = 0.6 })
			end
			-- (the floor under it opens along the cut, and stays open)
			local f = X.flat(cut)
			X.split(P, goal - f * L * 1.1, goal + f * L * 1.1, { w = (if big then 1.5 else 1) * P.s, speed = 200 })
			if big then
				local f2 = X.flat(cut2 + X.flat(way) * 0.7)
				X.split(P, goal - f2 * L * 0.8, goal + f2 * L * 0.8, { w = 1.05 * P.s, speed = 200, t0 = 0.1 })
			end
			if P.me then
				fx().shake(if P.weight >= 5 then 0.4 else 0.15)
				fx().nudge(cut, if P.weight >= 5 then 1.6 else 0.7)
			end
		end)
	end
	X.later(wait, function()
		if P.weight >= 5 then
			X.dim(P, 1, 0.45)
			if X.impactFrame(P, chest, bodies(P)) then
				open(X.FRAME)
				return
			end
		end
		open(0)
	end)
end
camera_side = function(at: Vector3): Vector3
	local ok, d = pcall(function()
		return ((workspace :: any).CurrentCamera.CFrame.Position - at).Unit
	end)
	return if ok then d else UP
end
MOVE.assassin.strike = execute

-- HEALER, a burst of light: a flower opens where they stand, everything goes up, nothing breaks
local function bloom(P: any, list: { Vector3 }, wait: number)
	local g = X.onFloor(P, P.at, 0)
	X.later(wait, function()
		local w = P.weight
		if w >= 5 then
			X.dim(P, 0.75, 0.5)
		end
		X.core(P, P.at + UP * 0.8, P.R * 0.62, { rays = 0.8 })
		X.ring(P, g, P.R * 1.1)
		X.plumes(P, g, P.R * 0.8, { life = 1.2 + w * 0.18 })
		X.seal(P, g, P.R * 0.95, 1.5, { draw = 0.2, figure = "healer", color = P.hue:Lerp(WARM, 0.35) })
		X.cool(P, g, P.R * 0.7, 1.1, { flat = true })
		X.embers(P, g, P.R * 0.75, 0.9 + w * 0.3)
		X.petals(P, g + UP * 0.6, P.R, 8 + w * 3, { rise = 4 + w, life = 1.6 })
		X.sparks(P, g + UP * 0.5, P.R * 0.62, { n = (if w >= 5 then 70 else 24) * P.q })
		X.shafts(P, g + UP * 1, P.R * 0.9, { alpha = 0.8, life = 1.5 })
		if w >= 4 then
			X.ring(P, P.at + UP * 0.6, P.R * 0.85, { up = true, t0 = 0.16 })
		end
		-- (a column of light on each it reaches)
		for i, at in list do
			local f = X.onFloor(P, at, 0)
			for j = 1, 3 do
				local o = X.round(j * 2.1) * 0.9
				X.line(P, f + o, f + o + UP * (6 + j * 1.5) * P.s, 0.42, 0.05, 0.9, { t0 = 0.08 + i * 0.05 + j * 0.03, grow = true, linger = true, color = P.hot, color1 = P.hue, tr = 0.25, bright = 3 })
			end
		end
		-- (and everyone they mend is lit)
		for i, at in P.I.healed or {} do
			if i <= 5 then
				X.blessed(P, at, { t0 = 0.12 + i * 0.05 })
			end
		end
		if P.me and w >= 4 then
			fx().shake(0.12)
		end
	end)
end
MOVE.healer.nova = bloom

-- ══ the last touch: one more gesture as it lands, each move its own ══
-- (forty shapes in six hands are shared by two thousand moves: this is what tells two bolts of the
-- same fire apart)
local TOUCH: { (any, Vector3) -> () } = {
	function(P, at) -- a second ring, standing across the blow
		X.ring(P, at, P.R * 0.7, { up = true, normal = P.dir, lift = 0, t0 = 0.07 })
	end,
	function(P, at) -- a thin cut across it, late
		X.cut(P, at, (P.right * (if P.turn == 0 then 1 else -1) + UP * 0.55).Unit, P.R * 0.62, 0.2, 0.26, { t0 = 0.12 })
	end,
	function(P, at) -- it draws back in, once
		X.ring(P, at, P.R * 0.7, { inward = true, t0 = 0.2 })
		X.gather(P, at + UP * 0.6, 0.24, { n = 5, R = P.R * 0.6, big = 0.4 })
	end,
	function(P, at) -- lines standing up out of the floor round it
		local g = X.onFloor(P, at, 0.1)
		for i = 1, 4 + P.turn do
			local d = X.round(i * 2 * pi / (4 + P.turn) + 0.5)
			X.line(P, g + d * P.R * 0.7, g + d * P.R * 0.74 + UP * P.R * (0.7 + i % 2 * 0.4), 0.3, 0.03, 0.34, { t0 = 0.05 + i * 0.02, grow = true, fold = true })
		end
	end,
	function(P, at) -- small lights that wind in to the middle
		local n = 3 + P.turn
		for i = 1, n do
			X.tail(P, function(t: number): Vector3
				local k = 1 - t / 0.34
				local a = i / n * 2 * pi + t * 13
				return at + V(cos(a), 0.15 + k * 0.4, sin(a)) * P.R * 0.75 * k
			end, 0.33, { w = 0.3, lag = 0.09, color = P.accent, color1 = P.hue })
		end
	end,
	function(P, at) -- a figure of hard lines, turning once
		X.frame(P, at + UP * 0.5, P.R * 0.55, { n = 3 + P.turn * 2, life = 0.34, normal = UP, w = 0.1, t0 = 0.04, spin = 1.4 })
	end,
	function(P, at) -- it lands twice
		X.core(P, at + P.right * P.R * 0.22 + UP * 0.8, P.R * 0.3, { t0 = 0.13, rays = 0.6 })
		X.sparks(P, at + UP * 0.8, P.R * 0.5, { t0 = 0.13, n = 8 * P.q })
	end,
	function(P, at) -- strokes run out along the floor
		local g = X.onFloor(P, at, 0.14)
		for i = 1, 5 + P.turn do
			local d = X.round(i * 2 * pi / (5 + P.turn) + 0.2)
			X.line(P, g + d * P.R * 0.35, g + d * P.R * 1.25, 0.26, 0.02, 0.3, { t0 = 0.03, grow = true, fold = true, color = P.hue, color1 = P.accent })
		end
	end,
}
FxHands.TOUCH = TOUCH
-- ══ and how it goes in: six ways for the same blow to land, over whatever the class does ══
local MANNER: { (any, Vector3) -> () } = {
	function() -- plainly
	end,
	function(P, at) -- in two: a smaller one beside it, a beat later
		local side = P.right * (if P.turn == 0 then 1 else -1) * P.R * 0.62
		X.core(P, at + side, P.R * 0.32, { t0 = 0.09, rays = 0.8 })
		X.litter(P, at + side, P.R * 0.36, { t0 = 0.09, life = 0.9 })
		X.ring(P, at + side, P.R * 0.55, { t0 = 0.09 })
		X.sparks(P, at + side + UP * 0.5, P.R * 0.45, { t0 = 0.09, n = 10 * P.q })
	end,
	function(P, at) -- out of the sky: a hard line down on it, leaning
		local lean = (P.right * (if P.turn == 0 then 0.35 else -0.35) - P.dir * 0.25 + UP).Unit
		local g = X.onFloor(P, at, 0.2)
		X.line(P, g + lean * (12 + P.R * 1.6), g, 0.05, 0.34 + P.weight * 0.16, 0.34, { grow = true, fold = true, color = P.hue, color1 = P.hot, bright = 6 })
		X.line(P, g + lean * (12 + P.R * 1.6), g, 0.02, 0.12 + P.weight * 0.05, 0.42, { grow = true, linger = true, color = P.hot, color1 = WHITE, bright = 9 })
	end,
	function(P, at) -- turning: arms of light wound outward along the floor
		local g = X.onFloor(P, at, 0.35)
		local way = if P.turn == 0 then 1 else -1
		for i = 1, X.count(P, 4, 2) do
			local a0 = i * pi / 2
			X.tail(P, function(t: number): Vector3
				local k = t / 0.36
				return g + X.round(a0 + way * k * 2.6) * P.R * (0.2 + 0.95 * k)
			end, 0.36, { w = 0.3 + P.weight * 0.1, lag = 0.17, color = P.hot, color1 = P.hue })
		end
	end,
	function(P, at) -- it goes in, and then comes up: a jet out of the middle
		local g = X.onFloor(P, at, 0.3)
		X.sparks(P, g, P.R * 1.1, { t0 = 0.13, dir = UP, spread = 16, n = (10 + P.weight * 6) * P.q })
		for i = -1, 1 do
			local lean = (UP + P.right * i * 0.16).Unit
			X.line(P, g, g + lean * P.R * (1.5 - math.abs(i) * 0.5), 0.6 + P.weight * 0.14 - math.abs(i) * 0.4, 0.03, 0.5, { t0 = 0.12 + math.abs(i) * 0.03, grow = true, linger = true, color = P.hot, color1 = P.hue, bright = 5 })
		end
	end,
	function(P, at) -- a star of broken floor: strokes out to five points, a small heap at each
		local g = X.onFloor(P, at, 0.12)
		local n = 5
		for i = 1, n do
			local d = X.round(i / n * 2 * pi + P.turn * 0.6)
			local far = P.R * 0.95
			X.line(P, g, g + d * far, 0.4 + P.weight * 0.06, 0.05, 0.42, { t0 = 0.02, grow = true, linger = true, color = P.hot, color1 = P.hue, bright = 5 })
			if not P.soft then
				X.later(0.09, function()
					X.litter(P, g + d * far, 1.7 + P.weight * 0.25, { life = 0.9, n = 0.4 })
				end)
			end
		end
	end,
}
FxHands.MANNER = MANNER
-- which touch and which manner are a move's: moves that play alike never share both
local ways: { [string]: { number } }? = nil
function FxHands.wayOf(id: string?): (number, number, number)
	if not ways then
		ways = {}
		local n: { [string]: number } = {}
		for _, ab in (require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Abilities")) :: any).list do
			local group = if ab.play then ab.play .. " " .. tostring(ab.form) else tostring(ab.shape)
			local i = n[group] or FxHands.number(group) % 96
			n[group] = i + 1
			;(ways :: any)[ab.id] = { i % 8 + 1, (i // 8 + i % 8) % #MANNER + 1, (i // 48 + i) % 2 }
		end
	end
	local w = (ways :: any)[id or ""]
	if w then
		return w[1], w[2], w[3]
	end
	local n = FxHands.number(id or "")
	return n % 8 + 1, n // 8 % #MANNER + 1, n % 2
end
-- its own way of landing, over the class's blow
local function ownWay(P: any, at: Vector3)
	local touch, manner = FxHands.wayOf(P.I and P.I.def.id)
	P.variant = (touch + manner) % 4 + 1
	Grade.land(P, at)
	-- (the moves pressed most have their own: client/FxSigns)
	if Signs.blow(P, at) or P.low then
		return
	end
	MANNER[manner](P, at)
	TOUCH[touch](P, at)
end
-- the dark beat of the biggest: one black frame if there may be one, and the world down for a moment
local function darkBeat(P: any, at: Vector3)
	if P.weight >= 5 then
		X.dim(P, 0.75, 0.4)
		if P.I and P.I.def.power then
			X.impactFrame(P, at, bodies(P))
		end
	end
end
-- is this shape one of ours?
function FxHands.draws(shape: string?): boolean
	return shape ~= nil and FxMoves.SHAPE[shape] ~= nil
end
-- (what hangs over the spot while it waits: thin lines falling into it faster and faster, and a beat on
-- the floor every half second or so, each wider than the last)
local function brew(P: any, at: Vector3, R: number, wait: number)
	local n = X.count(P, math.floor(8 + wait * 8), 6)
	for i = 1, n do
		local u = math.sqrt((i - 1) / n) -- (more of them toward the end)
		local a = i * 2.39996
		local d = V(math.cos(a), 0, math.sin(a)) * R * (0.25 + 0.7 * ((i * 0.618) % 1))
		X.line(P, at + d + UP * (17 + (i % 3) * 3), at + d * 0.86 + UP * 0.3, 0.1, 0.5, 0.42 - 0.14 * u, { t0 = wait * u * 0.92, grow = true, color = P.hue, color1 = P.hot, tr = 0.12, bright = 2.6 })
	end
	-- (the thing itself, small and far up at first, then big, bright and coming down)
	local sky, big = at + UP * 11, math.clamp(R * 0.62, 5, 8)
	local glow = X.sprites("glow")
	if glow then
		glow.emit("glow", { own = P.me, at = sky, life = wait, size = { { 0, big * 0.3 }, { 0.75, big }, { 1, big * 1.25 } }, alpha = { { 0, 0 }, { 0.12, 0.6 }, { 0.8, 0.8 }, { 1, 1 } }, color = P.hue, bright = 2.2 })
		glow.emit("dot", { own = P.me, at = sky, life = wait, size = { { 0, big * 0.12 }, { 0.75, big * 0.4 }, { 1, big * 0.6 } }, alpha = { { 0, 0 }, { 0.12, 1 }, { 1, 1 } }, color = P.hot, bright = 3.4 })
	end
	local thorns = X.sprites("needles")
	if thorns then
		for i = 1, 2 do
			thorns.emit("needles", { own = P.me, at = sky, life = wait, size = { { 0, big * 0.4 }, { 0.8, big * 1.15 }, { 1, big * 1.25 } }, alpha = { { 0, 0 }, { 0.3, 0.6 }, { 1, 1 } }, color = P.hot, bright = 2.6, rot = i * 47, spin = if i == 1 then 34 else -26 })
		end
	end
	-- (it comes down: a round shaft with a white heart. One wide line was a bare strip where there are no pictures)
	X.beam(P, sky, at, big * 0.42, { t0 = math.max(0, wait - 0.14), hold = 0.08, wind = 3 })
	local beats = math.max(1, math.floor(wait / 0.55))
	for i = 1, beats do
		X.later(wait * (i - 0.6) / beats, function()
			X.ring(P, at, R * (0.45 + 0.55 * i / beats))
		end)
	end
end
function FxHands.play(I: any, list: { Vector3 }, wait: number): boolean
	local class, shape = FxHands.classOf(I), I.def.shape or ""
	-- (a class's own way with a shape, else the shape in the class's hand: client/FxMoves)
	local own, all = MOVE[class][shape], FxMoves.SHAPE[shape]
	if not own and not all then
		return false
	end
	local P = FxHands.look(I)
	local _, _, side = FxHands.wayOf(I.def.id)
	P.turn = side
	own = Signs.shape(P) or own
	-- (what reads of it from the fight camera, under everything finer: client/FxBody)
	-- (an ultimate's is client/UltFx's)
	if I.slot ~= "G" then
		Watch.try("the body of " .. shape, Body.shape, P, shape, list, wait)
	end
	-- (a move with a figure of its own, client/FxFigure, is that and nothing over it: the class's older
	-- lines on top of it made every move the same bright tangle)
	local ok, err = true, nil
	if not (P.fig or P.big) then
		ok, err = pcall(own or all, P, list, wait, FxMoves.CLASS[class])
	end
	if ok and wait >= 0.5 and own ~= skybeam then
		-- (a long wait is seen all the way: the ground it will land on is drawn, and what falls gathers over it)
		local over = table.clone(P)
		over.at = X.onFloor(P, list[1] or P.at, 0)
		over.shift = nil
		ok, err = pcall(function()
			-- (its true edge, and inside it a circle and a gathering small enough to be in sight whole: one
			-- fifty studs across had all of its lines past the edges of the screen, and three seconds of nothing)
			local near = math.min(P.R * 0.9, 13)
			if P.R * 0.9 > near + 2 then
				X.seal(over, over.at, P.R * 0.9, wait + 0.15, { draw = wait * 0.7 })
			end
			X.seal(over, over.at, near, wait + 0.15, { draw = math.min(wait * 0.4, 0.8), thick = 1.8 })
			X.build(over, function()
				return over.at + UP * 9
			end, wait, { R = near * 0.62, high = 9 })
			brew(over, over.at, near, wait)
		end)
	end
	if ok and list[1] then
		X.later(wait, function()
			darkBeat(P, list[1])
			if P.fig or P.big then
				Grade.land(P, list[1])
				if P.me then
					fx().shake(0.045 * P.weight)
				end
			else
				ownWay(P, list[1])
			end
		end)
	end
	if not ok then
		Watch.fail(tostring(I.def.id), err)
	end
	return ok
end

-- ══ moves with a play of their own (client/PlayFx): the same tools, in the class's hand ══
-- PlayFx draws a play beat by beat with SkillFx.kit's tools; these take their place, so a hook, a
-- trap or a turret lands the way everything else of that class does. It keeps what the kit has that
-- isn't a drawing (parts, tweens, sounds).
local OF: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local function of(I: any): any
	local P = OF[I]
	if not P then
		P = FxHands.look(I)
		OF[I] = P
	end
	return P
end
-- a blow of this move at `at`, `r` studs wide, k strong (0.3 a tick, 1 its usual, 1.4 its best)
function FxHands.land(I: any, at: Vector3, r: number, k: number)
	local P = table.clone(of(I))
	P.weight = if k < 0.6 then 2 elseif k < 1 then min(3, P.weight) elseif k < 1.25 then min(4, P.weight) else P.weight
	P.R = clamp(r, 1.5, X.REACH[min(6, P.weight + 1)])
	local _, _, side = FxHands.wayOf(I.def.id)
	P.turn = side
	if not (P.fig or P.big) then
		FxMoves.CLASS[P.class].hit(P, at, { dir = P.dir })
	end
	Body.touch(P, at, max(3.5, P.R), clamp(k, 0.5, 1.5))
	if k >= 0.8 and P.R > 4 then
		Body.wall(P, at, P.R, clamp(k * 0.7, 0.5, 1.1))
	end
	if k >= 0.8 then
		if k >= 1 then
			darkBeat(P, at)
		end
		if P.fig or P.big then
			Grade.land(P, at)
		else
			ownWay(P, at)
		end
	end
	if P.me then
		fx().shake(0.05 * P.weight * min(1.3, k))
	end
end
function FxHands.kit(K: any): any
	local T = table.clone(K)
	local P: any = nil -- (the look of whichever move is being drawn)
	local function look(color: Color3?): any
		local L = P or X.look({})
		if color and color ~= L.hue and L.I and L.I.pal and color ~= L.I.pal.core and color ~= L.I.pal.glow then
			L = table.clone(L)
			L.hue, L.hot = color, color:Lerp(WHITE, 0.5)
		end
		return L
	end
	T.info = function(d: any): any
		local I = K.info(d)
		P = of(I)
		return I
	end
	-- (a beat a move draws for itself: client/FxSigns. true: that was the whole of it)
	T.sign = function(d: any, I: any): boolean
		return Signs.beat(of(I), d, I, T)
	end
	T.lookOf, T.Body = of, Body
	T.land = FxHands.land
	T.impactBeat = function(I: any, at: Vector3, k: number?)
		FxHands.land(I, at, of(I).R, k or 1)
	end
	-- something small touched: a point and a few needles
	T.small = function(I: any, at: Vector3)
		local L = of(I)
		Body.touch(L, at - UP * 0.4, 3.4, 0.55)
		X.core(L, at + UP * 0.5, 1.5 + L.tier * 0.12, { rays = 0.6 })
		X.sparks(L, at + UP * 0.5, 2.6, { n = 7 * L.q })
	end
	T.ring = function(at: Vector3, r0: number, r1: number, color: Color3, _life: number?, n: number?, _h: number?)
		local L = look(color)
		X.ring(L, at, max(r0, r1) * 0.92, { inward = r1 < r0 })
		if r1 > r0 then
			Body.wall(L, at, r1 * 0.92, clamp((_h or 1) * 0.6, 0.4, 1.3))
		end
		if r1 > r0 and (n or 0) >= 14 then
			X.sparks(L, at + UP * 0.6, r1 * 0.5, { n = 14 * L.q })
		end
	end
	T.disc = function(at: Vector3, r: number, color: Color3)
		X.ring(look(color), at, r * 0.92)
	end
	-- a stroke of light from a to b, and its thin line left hanging
	T.slash = function(a: Vector3, b: Vector3, color: Color3, w: number, life: number?)
		local L = look(color)
		local t = max(0.2, life or 0.2)
		local way = b - a
		if way.Magnitude > 4 and w >= 0.45 and math.abs(way.Unit.Y) < 0.6 then
			-- (one that runs along the ground, away from you: client/FxBody's spear, or it hides behind your back)
			Body.spear(L, a, b, clamp(w, 0.5, 1.5))
			return
		end
		X.line(L, a, b, 0.06, clamp(w * 1.5, 0.4, 0.95), t, { grow = true, fold = true, color = L.hue, color1 = L.hue, bright = 2 })
		X.line(L, a, b, 0.03, clamp(w * 0.5, 0.16, 0.45), t * 1.3, { grow = true, linger = true, color = L.hot, color1 = WHITE, bright = 7, tr = 0.05 })
		if way.Magnitude > 8 and w >= 0.6 and way.Unit.Y < -0.6 then
			Body.beacon(L, b, 3, t * 1.4, clamp(w * 0.6, 0.4, 1.2))
		end
	end
	-- a swung edge: its arc from one tip over the middle to the other, thin at both ends
	T.crescent = function(cf: CFrame, r: number, color: Color3, life: number, _pieces: number?, w: number?)
		local L = look(color)
		Body.sweep(L, cf, r, life, clamp(w or 0.6, 0.4, 1.6))
		local function on(a: number): Vector3
			return cf.Position + (cf.RightVector * sin(a) + cf.LookVector * cos(a)) * r
		end
		local right = cf.RightVector
		if L.weight >= 3 then
			X.sparks(L, on(0.5), r * 0.4, { dir = right, spread = 30, n = 6 * L.q })
		end
	end
	T.pillar = function(at: Vector3, r: number, h: number, color: Color3, life: number, delay: number?)
		local L = look(color)
		X.later(delay, function()
			Body.beacon(L, at, r * 1.6, max(0.35, life), clamp(h / 14, 0.5, 1.4))
		end)
		X.beam(L, at + UP * h * 1.4, at, r * (if r < 2 then 0.4 else 0.75), { t0 = delay, hold = max(0.08, life * 0.35) })
		X.ring(L, at, r * 1.8, { t0 = delay })
	end
	-- (a faceted shape where they're built: client/GemMesh)
	T.part = function(props: any, life: number?): BasePart
		local gem = props.Gem
		if gem == nil then
			return K.part(props, life)
		end
		props.Gem = nil
		local plain = { shape = GEM_SHAPE[gem] }
		local ok, p = pcall(function()
			local g = (require((script.Parent :: any).GemMesh) :: any).template(gem)
			return g and g:Clone()
		end)
		if not ok or not p then
			props.Shape = props.Shape or plain.shape
			return K.part(props, life)
		end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		for k, v in props do
			(p :: any)[k] = v
		end
		p.Parent = K.root()
		if life then
			K.debris(p, life)
		end
		return p
	end
	-- one thing that breaks up out of the floor and sinks again
	T.spike = function(base: Vector3, h: number, w: number, color: Color3, mat: Enum.Material, hold: number, tilt: Vector3?, delay: number?)
		local L = P or X.look({})
		local way = ((tilt or Vector3.zero) + UP).Unit
		local cf = CFrame.lookAt(base, base + way, V(1, 0, 0)) * A(-pi / 2, 0, 0)
		local kind = if mat == Enum.Material.Slate then "slabA" elseif mat == Enum.Material.Glass or mat == Enum.Material.Ice or mat == Enum.Material.Glacier then "spire" else "fang"
		local life = 0.08 + hold + 0.3
		X.later(delay, function()
			X.part(L, nil, { Name = "Spike", Gem = kind, Size = V(w * 1.5, h * 1.15, w * 1.1), CFrame = cf * F(0, -h, 0), Color = color, Material = mat }, life, function(p, k)
				local t = k * life
				local up = min(1, t / 0.08)
				local down = clamp((t - 0.08 - hold) / 0.3, 0, 1)
				p.CFrame = cf * F(0, h * (0.5 * up * (2 - up) - 0.5 * (1 - up) - 1.2 * down * down), 0)
			end)
		end)
	end
	T.zigzag = function(a: Vector3, b: Vector3, color: Color3, w: number, life: number)
		X.bolt(look(color), a, b, { w = w * 0.5, life = life })
	end
	T.shoot = function(I: any, a: Vector3, b: Vector3, size: number, speed: number, onLand: (() -> ())?)
		local L = of(I)
		Body.muzzle(L, a, b - a, clamp(size, 0.5, 1.3))
		local time = max(0.05, (b - a).Magnitude / speed)
		X.missile(L, a, b, time, FxMoves.CLASS[L.class].throw, { size = 0.7 + size * 0.5 })
		if onLand then
			Watch.after(time, onLand)
		end
	end
	T.debrisAt = function(I: any, at: Vector3, n: number)
		X.dust(of(I), at, 2 + n * 0.25, { n = n * 0.6 })
	end
	T.puff = function(I: any, at: Vector3)
		X.dust(of(I), at, 3, { n = 5 })
	end
	return T
end

return FxHands
