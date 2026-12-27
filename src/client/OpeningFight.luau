--[[
	THE OPENING FILM, THE FIGHT (BitLeveling, ORIGINAL; client/OpeningFilm plays it): five fast cuts, one
	deed each. The Tank slides under the bus and holds it; the Mage freezes the wave that hangs over it;
	the Assassin runs up the arm; the Ranger's arrow goes in at the eye; the Fighter cuts the hand off
	the road, and all of it falls back into the Gate, and the Gate shuts.

		Fight.pieces(film)      what is in it besides people: a broken piece of road, the wave, the arrow
		Fight.add(Film, K)      its shots, into OpeningFilm.SHOTS
]]

local Fight = {}

local Acting = require(script.Parent:WaitForChild("FilmActing")) :: any
local Set = require(script.Parent:WaitForChild("OpeningSet")) :: any
local Actors = require(script.Parent:WaitForChild("Actors")) :: any

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local M = Enum.Material
local rad, sin, cos, clamp, noise = math.rad, math.sin, math.cos, math.clamp, math.noise
local ease = Acting.ease
local AWAY = F(0, -400, 0)
local END = Set.WEST - Set.HINGE

local BLUE, PALE = rgb(110, 178, 255), rgb(196, 220, 255)
local WARM, FIRE = rgb(255, 196, 128), rgb(255, 122, 38)
local FROST, CYAN, LEAFY, GOLD = rgb(170, 226, 255), rgb(120, 230, 255), rgb(170, 255, 170), rgb(255, 214, 130)

local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local function rx(d: number): CFrame
	return A(rad(d), 0, 0)
end
local function ry(d: number): CFrame
	return A(0, rad(d), 0)
end
local function rz(d: number): CFrame
	return A(0, 0, rad(d))
end
-- a smooth line through points, u 0 to 1
local function through(p: { Vector3 }, u: number): Vector3
	local n = #p - 1
	local i = clamp(math.floor(u * n), 0, n - 1)
	local t = u * n - i
	local b, c = p[i + 1], p[i + 2]
	local a, d = p[i] or (b * 2 - c), p[i + 3] or (c * 2 - b)
	return (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t * t * t) * 0.5
end

-- ── what is in it besides people ────────────────────────────────────────────
-- (the hanging road's own space: a piece of it that broke off and was caught by its bars)
local SHELF = -5.5
-- the wave: tongues of water side by side, each a chain of long round pieces; a piece's length, how
-- thick, how wide, and how far from upright it leans once the wave has curled
local CHAIN = {
	{ 10, 10, 9.6, -8 }, { 10, 9.4, 9.2, -4 }, { 10, 8.4, 8.6, 5 }, { 10, 7.2, 7.8, 22 }, { 9, 5.8, 6.6, 48 },
	{ 8.4, 4.4, 5.4, 78 }, { 7, 3.2, 4.2, 104 }, { 5.6, 2, 2.8, 134 },
}
local WATER, WATER_TOP, FOAM = rgb(26, 66, 112), rgb(112, 178, 220), rgb(226, 240, 250)
local ICE, ICE_TOP = rgb(84, 146, 206), rgb(176, 216, 244)

function Fight.pieces(X: any)
	local set, r, lite = X.set, Random.new(77), X.lite
	local m = Instance.new("Folder")
	m.Name = "Fight"
	m.Parent = X.bits

	-- 1. the piece of road
	local shelf: { any } = {}
	local function lay(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, props: any)
		table.insert(shelf, { p = set:part(m, size, AWAY, color, material, props), at = cf })
	end
	local flat = F(61, SHELF - 0.75, 5.4) * rz(-2)
	lay(V(12, 1.5, 11), flat, rgb(54, 56, 62), M.Asphalt, { Name = "Shelf" })
	lay(V(12, 0.08, 0.4), flat * F(0, 0.79, -2.4), rgb(228, 176, 56), M.SmoothPlastic, { Name = "Shelf" })
	for i = 1, if lite then 5 else 9 do
		local z = -5.4 + 10.8 * (i - 0.5) / (if lite then 5 else 9)
		lay(V(2.2, 1.5, r:NextNumber(1.8, 4.2)), flat * F(6.4, -0.05, z) * ry(-90) * rz(r:NextNumber(-10, 10)), rgb(104, 106, 112), M.Slate, { Name = "Shelf", Shape = Enum.PartType.Wedge })
	end
	for i = 0, if lite then 3 else 6 do
		local a, b = V(END - 0.6, -1, -0.4 + i * 1.8 + r:NextNumber(-0.4, 0.4)), V(55.6 + r:NextNumber(0, 1), SHELF - 0.5, -0.2 + i * 1.8)
		lay(V((b - a).Magnitude, 0.22, 0.22), CFrame.lookAt((a + b) / 2, b) * ry(90), rgb(116, 70, 50), M.CorrodedMetal, { Name = "Shelf", Shape = Enum.PartType.Cylinder })
	end
	X.shelfParts = shelf

	-- 2. the wave
	local wave: any = { tongues = {}, model = m }
	local n = if lite then 5 else 9
	for j = 1, n do
		local w = if lite then 1.7 else 1
		local tall = ({ 0.86, 1.02, 1.2, 1.12, 1.3, 1.16, 1.04, 1.12, 0.9 })[if lite then j * 2 - 1 else j]
		local t: any = { z = -9 + (j - 1) * (if lite then 6.6 else 3.3), tall = tall, yaw = r:NextNumber(-9, 9), lag = r:NextNumber(0, 0.12), o = r:NextNumber() * 6, segs = {}, foam = {}, spikes = {} }
		for i, q in CHAIN do
			local k = (i - 1) / (#CHAIN - 1)
			t.segs[i] = { p = set:egg(m, V(q[2] * tall ^ 0.5, q[1] * tall * 1.5, q[3] * w), AWAY, WATER:Lerp(WATER_TOP, k ^ 1.4), M.SmoothPlastic, { Name = "Wave", Reflectance = 0.16 }), was = WATER:Lerp(WATER_TOP, k ^ 1.4), ice = ICE:Lerp(ICE_TOP, k), size = V(q[2] * tall ^ 0.5, q[1] * tall * 1.5, q[3] * w) }
		end
		for i = 1, if lite then 2 else 5 do
			local s = r:NextNumber(1.2, 2.8)
			t.foam[i] = { p = set:egg(m, V(s, s * 0.8, s * 1.3), AWAY, FOAM, M.SmoothPlastic, { Name = "Foam" }), at = V(r:NextNumber(-1.4, 1), r:NextNumber(-3.4, 2.4), r:NextNumber(-1.8, 1.8) * w), seg = if i % 2 == 0 then 8 else 7 }
		end
		-- (ice that comes out of it when it stops: shards on its back and face, icicles off its lip)
		for i = 1, if lite then 2 else 4 do
			local lip = i % 2 == 0
			local long = if lip then r:NextNumber(4, 7.5) else r:NextNumber(4, 8)
			local wide = if lip then r:NextNumber(0.7, 1.2) else r:NextNumber(1.2, 2.2)
			t.spikes[i] = { p = set:part(m, V(wide, long, wide), AWAY, rgb(196, 226, 248), M.Glass, { Name = "Icicle", Shape = Enum.PartType.Wedge, Reflectance = 0.1, Transparency = 0.12 }), long = long, wide = wide, lip = lip, seg = if lip then r:NextInteger(6, 8) else r:NextInteger(2, 5), turn = r:NextNumber(-34, 34), side = r:NextNumber(-1.6, 1.6) * w }
		end
		wave.tongues[j] = t
	end
	X.wave = wave

	-- 3. the arrow: a shaft, its head, three feathers, and the light it draws behind it
	local arrow: { any } = {}
	local function piece(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?)
		local p = set:part(m, size, AWAY, color, material, { Name = "Arrow" })
		if shape then
			(p :: any).Shape = shape
		end
		table.insert(arrow, { p = p, at = cf })
		return p
	end
	piece(V(3.6, 0.13, 0.13), ry(90), rgb(96, 74, 54), M.Wood, Enum.PartType.Cylinder)
	for k = 0, 1 do
		piece(V(0.1, 0.6, 0.24), F(0, 0, -2.05) * rz(k * 180) * F(0, 0, 0) * rx(-90) * F(0, 0, 0.12), rgb(214, 226, 236), M.Metal, Enum.PartType.Wedge)
	end
	for k = 0, 2 do
		piece(V(0.04, 0.36, 0.8), rz(k * 120) * F(0, 0.2, 1.5) * ry(180), if k == 0 then rgb(236, 240, 230) else rgb(80, 190, 120), M.Fabric, Enum.PartType.Wedge)
	end
	local host = piece(V(0.2, 0.2, 0.2), F(0, 0, 0), LEAFY, M.SmoothPlastic)
	host.Transparency = 1
	X.trail = {
		set:soft(host, F(0, 0.1, -2.6), F(0, 0.1, 9), 0.34, 0.34, LEAFY, 0.55, 2),
		set:soft(host, F(0, 0.1, -2.4), F(0, 0.1, 4), 0.14, 0.14, rgb(240, 255, 236), 0.8, 3),
		set:soft(host, F(0, -0.6, -2), F(0, 0.6, -2), 1.2, 1.2, LEAFY, 0.4, 2),
	}
	X.arrowParts = arrow

	-- 4. its eyes: two coals under the brow (the head's own space)
	X.eyes = {}
	for i, side in { -1, 1 } do
		local h = set:part(m, V(0.2, 0.2, 0.2), AWAY, FIRE, M.SmoothPlastic, { Name = "Eye", Transparency = 1 })
		X.eyes[i] = { p = h, beam = set:soft(h, F(0, -1.6, 0), F(0, 1.6, 0), 3.2, 3.2, rgb(255, 196, 96), 0.9, 3), side = side, on = true }
	end
end

local function bulk(list: { any }, on: CFrame?)
	local parts, cfs = table.create(#list), table.create(#list)
	for i, e in list do
		parts[i], cfs[i] = e.p, if on then on * e.at else AWAY
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
-- (the broken piece of road; the one that hangs there otherwise is out of the way meanwhile)
function Fight.shelf(X: any, on: boolean)
	if X.shelfParts and X.shelfOn ~= on then
		X.shelfOn = on
		for _, p in X.set.leaf:GetChildren() do
			if p.Name == "Hanging" then
				p.Transparency = if on then 1 else 0
			end
		end
		bulk(X.shelfParts, if on then X.set.base * X.set:hang(X.set.angle) else nil)
	end
end
function Fight.arrow(X: any, at: CFrame?)
	if X.arrowParts and (at or X.arrowOn) then
		X.arrowOn = at ~= nil
		bulk(X.arrowParts, at)
	end
end
-- the wave at a moment: how far it is up, how far it has curled, and how far up it the ice has come
function Fight.wave(X: any, t: number, up: number, curl: number, ice: number)
	local wave = X.wave
	if not wave then
		return
	end
	local parts, cfs = {}, {}
	local base = X.set.base
	local function put(p: BasePart, cf: CFrame)
		table.insert(parts, p)
		table.insert(cfs, cf)
	end
	for _, q in wave.tongues do
		local yaw = rad(q.yaw)
		local out, along = V(-cos(yaw), 0, sin(yaw)), V(sin(yaw), 0, cos(yaw))
		local at = V(9, -9 - (1 - clamp(up - q.lag, 0, 1)) * 44, q.z)
		local frames = {}
		for i, s in q.segs do
			local L = CHAIN[i][1] * q.tall
			local cold = clamp(ice * 1.5 - (i - 1) / #CHAIN * 0.5 - (17 - q.z) * 0.006, 0, 1)
			local a = rad(CHAIN[i][4] * mix(0.3, 1, curl) + sin(t * 5 + q.o - i * 0.7) * 3 * (1 - cold))
			local dir = V(0, 1, 0) * cos(a) + out * sin(a)
			local face = out * cos(a) - V(0, 1, 0) * sin(a)
			local cf = base * CFrame.fromMatrix(at + dir * L / 2, face, dir, along)
			frames[i] = cf
			if cold ~= s.cold then
				s.cold = cold
				s.p.Color = s.was:Lerp(s.ice, cold)
				s.p.Material = if cold > 0.5 then M.Glacier else M.SmoothPlastic
				s.p.Size = s.size * (1 + sin(cold * math.pi) * 0.07)
			end
			put(s.p, cf)
			at += dir * L
		end
		local all = clamp(ice * 1.5 - 0.5, 0, 1)
		for _, e in q.foam do
			put(e.p, frames[e.seg] * F(e.at * q.tall))
		end
		for _, e in q.spikes do
			local grown = ease("out", clamp(ice * 1.5 - e.seg / #CHAIN * 0.5 - 0.12, 0, 1))
			if grown <= 0.02 then
				put(e.p, AWAY)
			else
				e.p.Size = V(e.wide, e.long * grown, e.wide)
				local on = frames[e.seg]
				if e.lip then
					-- (down from the lip, whichever way the lip lies)
					put(e.p, F((on * F(CHAIN[e.seg][2] * 0.3, 0, e.side)).Position) * F(0, -e.long * grown * 0.5, 0) * rx(180) * ry(e.turn))
				else
					put(e.p, on * F(CHAIN[e.seg][2] * 0.36, 0, e.side) * rz(-62) * rx(e.turn) * F(0, e.long * grown * 0.42, 0))
				end
			end
		end
		q.tip = (frames[#frames] * F(0, 2, 0)).Position
		local _ = all
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	wave.on = true
end
function Fight.calmWater(X: any)
	local wave = X.wave
	if wave and wave.on then
		wave.on = false
		local parts, cfs = {}, {}
		for _, q in wave.tongues do
			for _, list in { q.segs, q.foam, q.spikes } do
				for _, e in list do
					table.insert(parts, e.p)
					table.insert(cfs, AWAY)
				end
			end
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
-- (put away at every cut; a shot that needs one brings it out)
function Fight.clear(X: any)
	if X.wave then
		Fight.calmWater(X)
		Fight.arrow(X, nil)
		Fight.shelf(X, false)
		Fight.coals(X, false)
		X.hand.cut = nil
	end
end
-- (its eyes burn: on its head, wherever that is; one can be put out)
local EYE = V(3.7, -8.4, -10)
function Fight.eye(X: any, side: number): Vector3
	return (X.p.giant:part("Head") * F(EYE.X * side, EYE.Y, EYE.Z)).Position
end
function Fight.coals(X: any, on: boolean, out: number?)
	for i, e in X.eyes do
		local lit = on and out ~= i
		e.p.CFrame = if lit then F(Fight.eye(X, e.side)) else AWAY
	end
end

-- the game's own effects, the pieces a skill is made of (client/FxPieces): fn(pieces, look)
local function skill(X: any, o: any, fn: any)
	pcall(function()
		local P = require(script.Parent:FindFirstChild("FxPieces") :: any) :: any
		fn(P, P.look({ at = o.at, dir = o.dir, hue = o.hue, element = o.element, me = true, floor = o.floor, tier = o.tier or 4, ult = o.ult }))
	end)
	local _ = X
end

function Fight.add(Film: any, K: any)
	local SHOTS, rail = Film.SHOTS, K.rail
	-- one of the game's own blows, wound up ("from") or struck ("to")
	local function swing(family: string, n: number, phase: string, over: any?): any
		return function()
			local PA = require(script.Parent:WaitForChild("PlayerAnim")) :: any
			local ok, p = pcall(PA.blowPose, family, n, phase)
			local pose = if ok and p then table.clone(p) else PA.STANCES[family]
			for k, v in over or {} do
				pose[k] = v
			end
			return pose
		end
	end
	-- a place in the hanging road's own space, in the set's studs (feet go here)
	local function road(X: any, x: number, y: number, z: number): Vector3
		return (X.set:hang(X.set.angle) * F(x, y, z)).Position
	end
	-- a place on the bus, in the set's studs, wherever it has got to
	local function bus(X: any, x: number, y: number, z: number): Vector3
		return (X.set.base:Inverse() * X.set:busPivot() * F(x, y, z)).Position
	end
	-- everything as the drop left it
	local function field(X: any, ids: { string })
		X:stage(18.1, 4.4, true)
		X:only(ids)
		X.set.aimed = true
		X:crackUp(1)
		Fight.shelf(X, true)
		X.set:tip(0)
		local g = X.p.giant
		g:cut({ at = F(-7, -18, -32) * ry(125), pose = { Torso = rx(-17), Head = rx(4), Jaw = rx(20) } })
		K.holdRoad(X, g, function()
			return (K.handAt(5))
		end)
		g:grip("R", -1, 0, K.SIDE(X), { pole = X.w(-30, 60, -90) })
	end
	-- (every frame of it: the hand on the road, the fire in the chest)
	local function burn(X: any, s: number, k: number)
		local at, curl = K.HELD(s)
		X:putHand(at, curl)
		local g = X.p.giant
		X.fire.set((g:part("Torso") * F(0, 2, -18)).Position, (2.6 + k) * (0.9 + 0.2 * noise(s * 9, 2)), FIRE, 60)
		X:maw(0.25 + 0.4 * k)
		Fight.coals(X, true)
		X.set.search.aim(X.set.base:PointToObjectSpace(g:part("Head").Position))
	end

	-- 5a HOLD: he goes in under the bus feet first, comes up with both hands over his head, and it comes
	-- down on them
	local SLIDE = { root = { -38, -16, 0, 1.3 }, neck = { 26, 12, 0 }, ra = { -34, 44, 0 }, la = { 104, -10, 0 }, rl = { 88, 8 }, ll = { 26, 16 } }
	local TAKE = { root = { 6, 6, 0 }, neck = { -18, -6, 0 }, ra = { 178, 16, 0 }, la = { 178, 16, 0 }, legs = { 30, 14, -26, 16 }, plant = 1 }
	local SUNK = { root = { 15, 9, 3 }, neck = { -2, -9, 0 }, ra = { 172, 26, 0 }, la = { 172, 26, 0 }, legs = { 62, 18, -54, 20 }, plant = 1 }
	local PUSH = { root = { -5, 3, 0 }, neck = { -26, -4, 0 }, ra = { 180, 12, 0 }, la = { 180, 12, 0 }, legs = { 16, 13, -14, 14 }, plant = 1 }
	SHOTS.hold = {
		d = 1.4,
		near = "the front of the bus",
		set = function(X)
			field(X, { "giant", "tor", "redline" })
			local t = X.p.tor
			local function spot(): Vector3
				return road(X, 61.2, SHELF + 0.1, 5.4)
			end
			t:cut({ at = function(): CFrame
				return F(spot()) * ry(-90)
			end, pose = SLIDE, alive = 0.5, lift = 1.2 })
			t:along(0, 0.32, function(u: number): CFrame
				local a, b = road(X, 52.4, 0.6, 12.6), spot()
				local k = ease("out", u)
				return F(a:Lerp(b, k) + V(0, 2.2 * sin(u * math.pi) * (1 - u), 0)) * ry(mix(-64, -90, k))
			end)
			t:key(0.2, 0.4, TAKE, "out"):key(0.44, 0.54, SUNK, "out")
			t:key(0.54, 0.86, function(s: number): any
				-- (it shakes him)
				local p = table.clone(SUNK)
				p.root = { 15 + noise(s * 21, 1) * 5, 9, 3 + noise(s * 24, 4) * 5 }
				return p
			end)
			t:key(0.86, 1.32, PUSH, "wind")
			t:feel(0, "fierce")
			local rl = X.p.redline
			if rl then
				rl:cut({ at = function(): CFrame
					return F(bus(X, 0, 8.9, 11.9)) * ry(-40)
				end, pose = X.stance("bow"), alive = 1 })
			end
			X.key.set(X.w(-13, 15, 13), 3.4, PALE, 30)
			X.rim.set(X.w(-26, 21, -5), 5, BLUE, 22)
		end,
		cam = rail({
			{ 0, V(-6, 15.8, 12.2), V(-24.6, 22.6, 7), 56, -5 },
			{ 0.44, V(-11.4, 16.6, 10), V(-23.4, 21.6, 5.4), 52, -2 },
			{ 1.4, V(-14.4, 17.6, 8), V(-23.7, 21.6, 5), 50, 1 },
		}, { go = true }),
		each = function(X, s, _dt)
			-- (down onto him, a little further, and up again)
			X.set:tip(2.5 + 6.5 * ease("in", (s - 0.16) / 0.28) + 1.6 * ease("hit", (s - 0.44) / 0.5) - 5 * ease("wind", (s - 0.86) / 0.5))
			burn(X, s, 0.4)
			X.glow.set(X.w(-19, 20, 6), 1.6, WARM, 16)
		end,
		cues = {
			{ 0, function(X)
				X.snd(function(W)
					return W.play("earth.scrape", X.w(-26, 20, 6), { volume = 1, pitch = 1.2 })
				end)
				X.snd(function(W)
					return W.play("boss.metal", X.w(-24, 26, 5), { volume = 1.2, pitch = 0.7 })
				end)
			end },
			{ 0.44, function(X)
				X:jolt(1.5)
				local at = X.p.tor:point("head")
				X.fx:sparks(at + V(0, 1.6, 0), GOLD, 16, 24, 0.45, V(0.6, -0.1, 0.2))
				local foot = road(X, 61, SHELF + 0.4, 5.4)
				X:dust(foot, 1.6)
				X.fx:ring(X.w(foot.X, foot.Y, foot.Z), GOLD, 7, 0.5)
				X:stones(foot + V(1, -1, 0), 10, 8, V(0.7, -0.2, 0.2))
				X.snd(function(W)
					return W.play("shield.bang", at, { volume = 1.4, pitch = 0.6 })
				end)
				X.snd(function(W)
					return W.play("metal.clang", at, { volume = 1.2, pitch = 0.5 })
				end)
				X.snd(function(W)
					return W.play("earth.crack", at, { volume = 0.9 })
				end)
			end },
			{ 0.92, function(X)
				X.snd(function(W)
					return W.play("boss.metal", X.w(-24, 26, 5), { volume = 1, pitch = 1.1 })
				end)
			end },
		},
	}

	-- 5b FREEZE: a wall of the river hangs over the bus, and she stands on its roof under it. She lifts the
	-- staff, strikes with it, and the wave stops where it is
	local ROOF = 8.9
	SHOTS.freeze = {
		d = 1.3,
		near = "the torn cable",
		set = function(X)
			field(X, { "giant", "ione", "tor" })
			X.set:tip(3.6)
			local i, t = X.p.ione, X.p.tor
			local stand = function(): CFrame
				return F(bus(X, 0.4, ROOF, -4)) * ry(-96)
			end
			i:cut({ at = stand, pose = X.stance("staff"), alive = 0.8, lift = 2.4 })
			i:key(-0.3, 0.2, swing("staff", 4, "from"), "io"):key(0.24, 0.34, swing("staff", 4, "to"), "in")
			i:key(0.34, 0.6, { root = { 34, 4, 0 }, neck = { -34, 0, 0 } }, "hit")
			i:key(0.66, 1.16, { root = { -6, -10, 0 }, neck = { -20, 8, 0 }, ra = { 40, 18, 0 }, la = { 14, 26, 0 }, legs = { 12, 6, -16, 8 } }, "over")
			i:feel(0, "resolute")
			t:cut({ at = function(): CFrame
				return F(road(X, 61.2, SHELF + 0.1, 5.4)) * ry(-90)
			end, pose = PUSH, alive = 1.4 })
			t:feel(0, "fierce")
			X.key.set(X.w(-34, 42, 20), 3, PALE, 34)
			X.rim.set(X.w(-20, 44, -8), 6, BLUE, 34)
		end,
		cam = rail({
			{ 0, V(-28.4, 28.4, 30), V(-16.6, 34, 2), 60, 5 },
			{ 0.34, V(-27.6, 30.4, 25.4), V(-18, 35.4, 3), 57, 2 },
			{ 1.3, V(-27.2, 34.6, 18), V(-19.4, 38.6, 3.4), 52, -1 },
		}, { go = true, on = true }),
		each = function(X, s, _dt)
			burn(X, s, 0.2)
			local ice = ease("out", (s - 0.34) / 0.36)
			-- (it comes on until the moment the staff is down)
			Fight.wave(X, math.min(s, 0.4), 0.6 + 0.4 * ease("out", (s + 0.2) / 0.55), 0.3 + 0.7 * ease("io", (s + 0.1) / 0.46), ice)
			X.pool.set(X.w(-12, 40, 14), 1 + 1.6 * ice * (1 - 0.7 * ease("io", (s - 0.6) / 0.4)), FROST, 44)
			for k, e in X.falls do
				local q = X.wave.tongues[(k * 2 - 1) % #X.wave.tongues + 1]
				e.host.CFrame = F(q.tip)
				e.pe.Rate = if ice > 0.1 then 0 else 34
			end
		end,
		cues = {
			{ 0, function(X)
				X.snd(function(W)
					return W.play("water.boom", X.w(-10, 20, 14), { volume = 1.3, pitch = 0.7 })
				end)
				local p = bus(X, 0.4, ROOF + 7.6, -4.6)
				X.fx:charge(X.w(p.X, p.Y, p.Z), FROST, 0.3)
			end },
			{ 0.34, function(X)
				X:jolt(1)
				local at = bus(X, 0.4, ROOF, -6.4)
				local w = X.w(at.X, at.Y, at.Z)
				skill(X, { at = w, element = "ice", hue = FROST, floor = w.Y, dir = V(1, 0, -0.2) }, function(P, look)
					P.ring(look, w, 7)
					P.sparks(look, w, 7)
					P.spikes(look, w, 3.4, "ice", { life = 3 })
				end)
				X.fx:flash(w + V(0, 1, 0), FROST, 4, 0.24)
				X.snd(function(W)
					return W.play("frost.crackle", w, { volume = 1.4, pitch = 0.8 })
				end)
				X.snd(function(W)
					return W.magic("ice", "burst", w, { volume = 0.9 })
				end)
			end },
			{ 0.62, function(X)
				X.snd(function(W)
					return W.play("frost.chill", X.w(-14, 34, 12), { volume = 1.2, pitch = 0.8 })
				end)
				X.snd(function(W)
					return W.play("frost.cracks", X.w(-14, 34, 12), { volume = 1 })
				end)
			end },
		},
	}

	-- 5c CLIMB: up the arm it holds the road with, in one run; off the shoulder, over, and two blades
	-- across its face
	-- (along its arm from the fist: how far up it, and how far out from its middle the stone goes there)
	local STONE = { { 0.11, 11.6 }, { 0.3, 11.6 }, { 0.5, 10.4 }, { 0.73, 11.2 }, { 0.92, 10.8 }, { 1.12, 11 }, { 1.35, 14 } }
	local function armLine(X: any): { Vector3 }
		local g, b = X.p.giant, X.set.base
		local fist, shoulder = b:PointToObjectSpace(g:fist("L").Position), b:PointToObjectSpace(g:joint("ArmL"))
		local way = shoulder - fist
		local d = way.Unit
		local up, side = (V(0, 1, 0) - d * d.Y).Unit, (V(0, 0, 1) - d * d.Z).Unit
		local out = (up * 0.84 + side * 0.54).Unit
		local line = { fist + V(-13, 9, 4) }
		for _, q in STONE do
			table.insert(line, fist + way * q[1] + out * q[2])
		end
		return line
	end
	local OFF, FACE = 0.64, 1.06
	local climbLens = rail({
		{ 0, V(-39, 37.4, 9), V(-23, 35, -2), 50, -7 },
		{ 0.3, V(-31, 41.6, 12.6), V(-10, 43, -1), 40, -6 },
		{ 0.62, V(-28, 48.6, 12.4), V(-1, 54, -1), 35, -2 },
		{ 0.92, V(-36.4, 52.8, 8.6), V(-21, 53.6, -11), 58, 4 },
		{ 1.1, V(-41.6, 52.4, 5.4), V(-29.6, 50.6, -16), 58, 6 },
		{ 1.4, V(-43, 52, 4.6), V(-29.4, 50, -17), 55, 7 },
	}, { go = true, on = true })
	SHOTS.climb = {
		d = 1.4,
		near = "the arm",
		set = function(X)
			field(X, { "giant", "vesper" })
			X.set:tip(3)
			local v, g = X.p.vesper, X.p.giant
			local function up(s: number): number
				return clamp(s / OFF, 0, 1) ^ 0.92
			end
			v:cut({ at = F(0, 0, 0), pose = { plant = 0, rl = { 0, 0 }, ll = { 0, 0 } }, alive = 0.3, lift = 2.4 })
			v:along(-1, OFF, function(_: number, s: number): CFrame
				local line = armLine(X)
				local k = up(s)
				local a, b = through(line, k), through(line, math.min(1, k + 0.04))
				if k > 0.95 then
					a, b = through(line, k - 0.04), a
				end
				local d = (b - a).Unit
				-- (upright over the slope, but not all the way)
				local lean = (V(0, 1, 0) * 0.62 + (V(0, 1, 0) - d * d.Y).Unit * 0.38).Unit
				local right = d:Cross(lean).Unit
				return CFrame.fromMatrix(through(line, k), right, right:Cross(d).Unit:Lerp(lean, 0.5).Unit)
			end)
			v:key(-1, -0.9, function(s: number): any
				local st = Actors.stride(up(s) * 44 / 2.6 + 1, 1.9)
				return { root = { 36, st.root[2], 0, st.root[4] }, neck = { -30, 0, 0 }, ra = { -66, 24, 0 }, la = { -58, 26, 0 }, rl = st.rl, ll = st.ll, plant = 0 }
			end)
			local head = function(): Vector3
				return X.set.base:PointToObjectSpace((g:part("Head") * F(-0.5, -10.6, -13)).Position)
			end
			-- (off the shoulder: over backwards, and round to the face)
			v:along(OFF, FACE + 0.06, function(u: number): CFrame
				local a, b = through(armLine(X), 1), head()
				local at = a:Lerp(b, u) + V(0, 6 * sin(u * math.pi), 2 * sin(u * math.pi))
				local d = (b - a) * V(1, 0, 1)
				local face = CFrame.lookAt(Vector3.zero, d.Unit)
				return F(at) * ry(-360 * ease("io", u) * 0.5) * face * ry(180 * ease("io", u)) * F(0, 3, 0) * rx(-34 * sin(u * math.pi)) * F(0, -3, 0)
			end)
			v:along(FACE + 0.06, 1.4, function(u: number): CFrame
				local b = head()
				return F(b + V(-3.4 * u, 1.5 * u - 5 * u * u, 4.6 * u)) * CFrame.lookAt(Vector3.zero, (X.set.base:PointToObjectSpace(g:part("Head").Position) - b) * V(1, 0, 1)) * rx(10 + 20 * u)
			end)
			v:key(OFF, OFF + 0.12, { root = { -8, 0, 0 }, neck = { -10, 0, 0 }, ra = { 150, 40, 0 }, la = { 140, 44, 0 }, rl = { 62, 8 }, ll = { 20, 12 } }, "out")
			v:key(0.86, FACE - 0.04, { root = { -20, 30, 0 }, ra = { 196, 24, 0 }, la = { 188, 30, 0 }, rl = { 40, 12 }, ll = { -20, 14 } }, "io")
			v:key(FACE - 0.02, FACE + 0.05, { root = { 34, -34, 0 }, neck = { -10, 20, 0 }, ra = { 40, -30, 0 }, la = { 150, 40, 0 }, rl = { 70, 14 }, ll = { 10, 14 } }, "out")
			v:key(FACE + 0.1, FACE + 0.17, { root = { 26, 40, 0 }, neck = { -6, -24, 0 }, ra = { -30, 40, 0 }, la = { 44, -34, 0 }, rl = { 24, 14 }, ll = { 60, 14 } }, "out")
			v:key(1.24, 1.4, { root = { -14, 10, 0 }, ra = { -40, 60, 0 }, la = { -30, 66, 0 }, rl = { 50, 10 }, ll = { 34, 12 } }, "io")
			v:feel(0, "fierce")
			-- (it feels her on it; it is too slow)
			g:look(0.24, 0.8, X.w(-34, 58, 12))
			g:key(0.3, 0.7, { Torso = rx(-10) * rz(-4), Jaw = rx(34) }, "io")
			g:key(FACE, FACE + 0.07, { Head = rx(12) * ry(12) * rz(-9), Torso = rx(-6) * rz(3) }, "out")
			g:key(FACE + 0.11, FACE + 0.18, { Head = rx(20) * ry(-10) * rz(10), Torso = rx(-2) }, "out")
			X.key.set(X.w(-14, 52, 16), 3, PALE, 36)
			X.rim.set(X.w(-4, 60, -26), 7, BLUE, 44)
			if X.set.search then
				X.set.search.dim(0.25) -- (its light would lie over her)
			end
		end,
		-- (a long lens on her while she runs, thrown open as she comes off the shoulder at its face)
		cam = function(X, s)
			local eye, to, fov, lean = climbLens(X, s)
			-- (she comes past close: the lens lets her go by before it has her)
			local on = (0.5 + 0.5 * ease("io", s / 0.24)) * (1 - ease("io", (s - OFF + 0.04) / 0.26))
			local her = X.set.base:PointToObjectSpace(X.p.vesper:point("chest")) + V(-1.4, 0.6, 0)
			return eye, to:Lerp(her, on), fov, lean
		end,
		each = function(X, s, _dt)
			burn(X, s, 0.5 + 0.5 * ease("io", (s - 0.3) / 0.4))
			-- (blades of light behind her as she goes)
			X.time2 = X.time2 or 0
			if s < OFF and s > X.time2 + 0.07 then
				X.time2 = s
				local at = X.p.vesper:point("chest")
				X.fx:sparks(at - V(0, 2.6, 0), CYAN, 3, 12, 0.32, V(-0.8, 0.2, 0.3))
			end
			X.glow.set(X.p.vesper:point("chest") + V(-1, 1, 4), 1.4, CYAN, 12)
		end,
		cues = {
			{ 0, function(X)
				X.time2 = 0
				X.snd(function(W)
					return W.play("blade.draw", nil, { volume = 0.8, pitch = 1.2 })
				end)
				X.snd(function(W)
					return W.play("heavy.whoosh", nil, { volume = 0.7, pitch = 1.1 })
				end)
			end },
			{ 0.12, function(X)
				X.snd(function(W)
					return W.step("stone", X.p.vesper:point("chest"), { run = true, weight = 0.6 })
				end)
			end },
			{ 0.28, function(X)
				X.snd(function(W)
					return W.step("stone", X.p.vesper:point("chest"), { run = true, weight = 0.6 })
				end)
			end },
			{ 0.44, function(X)
				X.snd(function(W)
					return W.step("stone", X.p.vesper:point("chest"), { run = true, weight = 0.6 })
				end)
			end },
			{ OFF, function(X)
				X:stones(X.set.base:PointToObjectSpace(X.p.vesper:point("chest")) - V(0, 3, 0), 5, 9, V(0.4, 0.4, 0.4))
				X.snd(function(W)
					return W.play("blade.swish", nil, { volume = 0.9, pitch = 0.9 })
				end)
			end },
			{ FACE, function(X)
				X:jolt(0.9)
				local at = (X.p.giant:part("Head") * F(0, -9, -11.4)).Position
				local cam = X:lens()
				X.fx:slash(CFrame.fromMatrix(at, (cam.RightVector + cam.UpVector * -0.7).Unit, cam.LookVector * -1), CYAN, 17, 0.34)
				X.fx:sparks(at, CYAN, 12, 26, 0.4, V(-0.5, 0.3, 0.6))
				X.fx:flash(at, CYAN, 7, 0.16)
				X.snd(function(W)
					return W.play("blade.hit", at, { volume = 1.2 })
				end)
			end },
			{ FACE + 0.11, function(X)
				X:jolt(1.1)
				local at = (X.p.giant:part("Head") * F(0, -10, -11.6)).Position
				local cam = X:lens()
				X.fx:slash(CFrame.fromMatrix(at, (cam.RightVector * -1 + cam.UpVector * -0.6).Unit, cam.LookVector * -1), rgb(236, 252, 255), 20, 0.36)
				X.fx:sparks(at, CYAN, 14, 30, 0.45, V(-0.6, 0.2, 0.6))
				X:stones(X.set.base:PointToObjectSpace(at), 7, 13, V(-0.6, 0.5, 0.6))
				X.snd(function(W)
					return W.play("blade.hit", at, { volume = 1.3, pitch = 0.85 })
				end)
				X.snd(function(W)
					return W.boss("growl", at, { voice = "cinderjaw", rank = 6, volume = 1.2 })
				end)
			end },
		},
	}

	-- 5d ARROW: over his shoulder as he draws; it looks at us; and we go with the arrow, all the way in
	local LET, IN = 0.4, 0.96
	-- (the eye it goes for; where that was when the arrow got there, once it has)
	local function target(X: any): Vector3
		if X.s < IN or not X.eyeAt then
			X.eyeAt = Fight.eye(X, 1)
		end
		return X.eyeAt
	end
	local function flight(X: any, s: number): (Vector3, Vector3)
		local from = X.flightFrom or Vector3.zero
		local to = target(X)
		local u = clamp((s - LET) / (IN - LET), 0, 1)
		return from:Lerp(to, u) + V(0, 0.3 * sin(u * math.pi), 0), (to - from).Unit
	end
	SHOTS.arrow = {
		d = 1.2,
		near = "the ranger's shoulder, then the arrow",
		set = function(X)
			field(X, { "giant", "redline" })
			X.set:tip(3)
			local rl, g = X.p.redline, X.p.giant
			local eye = function(): Vector3
				return Fight.eye(X, 1)
			end
			local at = function(): CFrame
				local p = bus(X, 0.4, 8.9, 8.4)
				local d = X.set.base:PointToObjectSpace(g:part("Head").Position) - p
				return F(p) * CFrame.lookAt(Vector3.zero, V(d.X, 0, d.Z).Unit)
			end
			rl:cut({ at = at, pose = swing("bow", 4, "from", { legs = { -30, 12, 34, 12 } }), alive = 0.7, lift = 1.8 })
			rl:key(LET, LET + 0.07, swing("bow", 4, "to", { legs = { -34, 12, 38, 12 } }), "out")
			rl:look(-1, 0, eye)
			rl:feel(0, "resolute")
			-- (from side to side for her; then it has seen the bow)
			g:cut({ at = F(-7, -18, -32) * ry(125), pose = { Torso = rx(-15), Head = rx(8) * ry(-20) * rz(8), Jaw = rx(20) } })
			K.holdRoad(X, g, function()
				return (K.handAt(5))
			end)
			g:grip("R", -1, 0, K.SIDE(X), { pole = X.w(-30, 60, -90) })
			g:look(0, 0.44, function(): Vector3
				return rl:point("head")
			end)
			g:key(0.3, 0.7, { Torso = rx(-20), Jaw = rx(40) }, "io")
			g:key(IN, IN + 0.09, { Head = rx(26) * ry(16) * rz(-8), Torso = rx(4), Jaw = rx(46) }, "out")
			X.key.set(X.w(-46, 48, 10), 2.6, PALE, 26)
			X.rim.set(X.w(-37, 47, -6), 5, BLUE, 26)
			X.flightFrom, X.eyeAt = nil, nil
		end,
		each = function(X, s, _dt)
			burn(X, s, 0.7)
			local rl = X.p.redline
			if s < LET or not X.flightFrom then
				-- (on the string: from his right hand through his left)
				local hand, bow = rl:point("R"), rl:point("L")
				local to = Fight.eye(X, 1)
				local d = (to - bow).Unit
				X.flightFrom = bow + d * 1.2
				Fight.arrow(X, if (hand - bow).Magnitude > 0.1 then CFrame.lookAt(bow + d * 0.4, to) else nil)
				X.trail[1].Enabled, X.trail[2].Enabled = false, false
			elseif s < IN then
				local p, _ = flight(X, s)
				local q = flight(X, s + 0.02)
				X.trail[1].Enabled, X.trail[2].Enabled = true, true
				Fight.arrow(X, CFrame.lookAt(p, if (q - p).Magnitude > 0.01 then q else Fight.eye(X, 1)) * rz(s * 900))
			else
				Fight.arrow(X, nil)
				Fight.coals(X, true, 2)
			end
			if s > LET then
				local p = flight(X, s)
				X.glow.set(p + V(0, 0.5, 0), 3, LEAFY, 14)
			end
		end,
		cam = function(X, s)
			local b = X.set.base
			local rl = X.p.redline
			-- (its head snaps back as the arrow goes in: not the lens with it)
			local eye = target(X)
			local chest = rl:point("chest")
			local d = (eye - chest).Unit
			local side = d:Cross(V(0, 1, 0)).Unit
			-- behind his shoulder, the bow and the arrow in front of us
			local at0 = chest - d * mix(5.4, 4.6, ease("io", s / LET)) + side * 2.5 + V(0, 2.5, 0)
			local to0 = chest + d * 22 + V(0, 1.2, 0)
			-- and then on the arrow's tail; not into its eye with it: we stop, and see it go in
			local A = IN - 0.17
			local p = flight(X, if s < A then s else A + 0.095 * (1 - math.exp(-(s - A) / 0.095)))
			local back = ease("out", (s - IN) / 0.24) * 5
			local at1 = p - d * (3.3 + back) - V(0, 0.5, 0) + side * 0.8
			local to1 = eye - V(0, 0.4, 0)
			local k = ease("io", (s - LET + 0.03) / 0.16)
			return b:PointToObjectSpace(at0:Lerp(at1, k)), b:PointToObjectSpace(to0:Lerp(to1, k)), mix(mix(46, 42, ease("io", s / LET)), 66, k) - 8 * ease("out", (s - IN) / 0.24), 4 * k * (1 - ease("io", (s - 0.7) / 0.3))
		end,
		cues = {
			{ 0, function(X)
				X.snd(function(W)
					return W.play("bow.draw", nil, { volume = 1.1 })
				end)
			end },
			{ LET, function(X)
				X:jolt(0.35)
				X.snd(function(W)
					return W.play("bow.release", nil, { volume = 1.2 })
				end)
				X.snd(function(W)
					return W.play("heavy.whoosh", nil, { volume = 0.8, pitch = 1.3 })
				end)
			end },
			{ IN, function(X)
				X:jolt(1.3)
				local at = Fight.eye(X, 1)
				X.fx:flash(at, rgb(255, 214, 130), 12, 0.24)
				X.fx:sparks(at, rgb(255, 180, 80), 22, 34, 0.5, V(-0.7, 0.1, 0.6))
				X:stones(X.set.base:PointToObjectSpace(at), 7, 14, V(-0.4, 0.8, -0.2), 0.42)
				X.snd(function(W)
					return W.play("arrow.hit", at, { volume = 1.4, pitch = 0.8 })
				end)
				X.snd(function(W)
					return W.play("fire.explode", at, { volume = 0.8, pitch = 1.2 })
				end)
				X.snd(function(W)
					return W.boss("roar", at, { voice = "cinderjaw", rank = 6, volume = 1.4 })
				end)
			end },
		},
	}

	-- 5e CUT: she comes down over the hand with all of it, and the hand is off the road. It goes over
	-- backwards, into the Gate, and the Gate goes with it
	local DOWN = 0.4
	SHOTS.cut = {
		d = 2.1,
		near = "the fingers",
		set = function(X)
			field(X, { "giant", "sable" })
			X.set:tip(3)
			local b, g = X.p.sable, X.p.giant
			b:cut({ at = F(0, 0, 0), pose = { root = { -10, 0, 0 }, neck = { 10, 0, 0 }, ra = { 150, 20, 0 }, la = { 150, 10, 0 }, rl = { 40, 8 }, ll = { -14, 10 } }, alive = 0.4, lift = 2 })
			b:along(-1, DOWN, function(_: number, s: number): CFrame
				-- (from the roof of the bus, over the lens and down in front of the hand)
				local u = clamp((s + 0.14) / (DOWN + 0.14), 0, 1)
				local a, c = V(-57, 47, -1), road(X, 39.6, 0, -4.6)
				return F(a:Lerp(c, u) + V(0, 13 * u * (1 - u), 0)) * ry(mix(-96, -76, u))
			end)
			b:key(-0.1, 0.2, swing("twohand", 1, "from", { rl = { 58, 8 }, ll = { -10, 10 }, legs = false, plant = 0 }), "io")
			b:key(DOWN - 0.1, DOWN + 0.02, swing("twohand", 1, "to"), "in")
			-- (all her weight in it, and then up, slowly, and watch it go)
			b:key(DOWN + 0.02, DOWN + 0.24, { root = { 40, -52, 0 }, neck = { -20, 34, 0 }, legs = { 62, 12, -56, 13 } }, "hit")
			b:key(0.98, 1.6, { root = { 2, -26, 0 }, neck = { -6, 18, 0 }, ra = { 14, 26, 0 }, la = { 8, 16, 0 }, legs = { -10, 10, 14, 11 } }, "io")
			b:look(0.74, 1.1, function(): Vector3
				return if X.gone then X.w(4, 84, -78) else g:part("Head").Position
			end)
			b:feel(0, "fierce")
			b:feel(1.2, "resolute")
			-- (its good eye finds her, too late)
			g:look(-1, 0, function(): Vector3
				return b:point("head")
			end)
			g:key(DOWN + 0.04, DOWN + 0.14, { Torso = rx(8), Head = rx(16), Jaw = rx(44) }, "out")
			g:key(0.66, 1.5, { Torso = rx(30) * rz(6), Head = rx(26), Jaw = rx(48), ArmL = rx(100) * rz(-20), ForeL = rx(10), ArmR = rx(120) * rz(24), ForeR = rx(10) }, "io")
			for _, h in g.holds do
				h.t2, h.t3 = DOWN + 0.05, DOWN + 0.5
			end
			g:go(DOWN + 0.16, 1.44, F(24, -40, -112) * ry(140), "in")
			X.key.set(X.w(-52, 43, 2), 3, PALE, 30)
			X.rim.set(X.w(-36, 40, -20), 6, BLUE, 30)
			X.gone = false
			X.set.gate.surgeAmt = 0
		end,
		cam = rail({
			{ 0, V(-51.6, 36.6, -9.4), V(-34, 42.4, -8), 70, 6 },
			{ 0.36, V(-51.2, 36.5, -9), V(-34, 38.4, -7), 64, 3 },
			{ 0.62, V(-51.6, 36.6, -7), V(-32, 40, -10), 62, 0 },
			{ 1.3, V(-48.8, 35.8, 0.8), V(-24, 52, -36), 60, -2 },
			{ 2.1, V(-48.4, 35.8, 2.2), V(-26, 52, -36), 56, -1 },
		}),
		each = function(X, s, _dt)
			local g = X.p.giant
			local at, curl = K.HELD(s)
			local fall = s - DOWN - 0.02
			if fall <= 0 then
				X:putHand(at, curl)
			elseif s < 1.3 then
				-- (the fingers stay a moment longer than what they belonged to)
				X.hand.cut = fall
				local k = ease("in", (fall - 0.02) / 0.6)
				X:putHand(at * F(3 * ease("out", fall / 0.1) + 34 * k, 2 * ease("out", fall / 0.16) - 30 * k, -26 * k) * rz(-40 * k), curl)
			else
				X:putHand(nil, curl)
			end
			X.fire.set((g:part("Torso") * F(0, 2, -18)).Position, 3.4 * (1 - ease("io", (s - 1.1) / 0.4)), FIRE, 60)
			X:maw(0.6 * (1 - ease("io", (s - 1) / 0.3)))
			Fight.coals(X, s < 1.3, 2)
			if s > 1.4 and not X.gone then
				X.gone = true
				g:hide()
			end
			-- (dark, once it has shut)
			local shut = ease("io", (s - 1.5) / 0.5)
			X.rim.set(X.w(-36, 42, -20), mix(6, 1.4, shut), BLUE, 34)
			X.gust = V(8, 2, -26) * (ease("io", (s - 1) / 0.3) * (1 - ease("io", (s - 1.8) / 0.3)))
		end,
		cues = {
			{ 0, function(X)
				X.snd(function(W)
					return W.play("heavy.whoosh", nil, { volume = 1.1, pitch = 0.7 })
				end)
			end },
			{ DOWN, function(X)
				X:jolt(2)
				local p = road(X, 47.4, 2, -5.6)
				local at, ground = X.w(p.X, p.Y, p.Z), X.w(p.X, p.Y - 1.6, p.Z)
				local sable, giant = X.p.sable.a.model, X.p.giant.a.model
				local b = X.set.base
				local way = b:VectorToWorldSpace(V(0.1, -0.42, -1))
				skill(X, { at = at, hue = GOLD, floor = ground.Y, dir = V(0, -1, 0), tier = 5, ult = true }, function(P, look)
					P.blow(look, at, 5, { R = 13, frame = { sable, giant }, ground = false, quiet = true, dir = V(0, -1, 0) })
					P.ground(look, ground, 5)
				end)
				skill(X, { at = at, hue = GOLD, floor = ground.Y, tier = 5, ult = true }, function(P, look)
					P.cut(look, at + V(0, 1.4, 0), way, 17, 1.1, 0.4)
				end)
				local cam = X:lens()
				local blade = (cam.RightVector * -1 + cam.UpVector * -0.55).Unit
				X.fx:slash(CFrame.fromMatrix(at + V(-2, 1, 0), blade, cam.LookVector * -1), rgb(255, 240, 206), 26, 0.4)
				X.fx:slash(CFrame.fromMatrix(at + V(-2, 1.4, 0), blade, cam.LookVector * -1), GOLD, 30, 0.5)
				X:stones(p + V(1, 1, 0), 18, 20, V(-0.2, 0.9, 0.2))
				X:stones(p + V(1, 1, -5), 12, 15, V(0.5, 0.7, 0.3))
				X:dust(p, 3)
				X.level(1.2, 0.05)
				X.snd(function(W)
					return W.play("cine.boom", nil, { volume = 1.2 })
				end)
				X.snd(function(W)
					return W.weapon("twohand", "heavy")
				end)
				X.snd(function(W)
					return W.play("earth.crack", at, { volume = 1.3, pitch = 0.7 })
				end)
				X.snd(function(W)
					return W.play("boss.crash", at, { volume = 1.2 })
				end)
			end },
			{ 0.62, function(X)
				X.snd(function(W)
					return W.boss("roar", X.w(0, 50, -50), { voice = "cinderjaw", rank = 6, volume = 1.3, pitch = 0.8 })
				end)
			end },
			{ 1.36, function(X)
				local gate = X.set.gate
				if gate then
					gate:surge(3)
				end
				X:jolt(1.2, 0.7)
				X.fx:flash(X.w(8, 60, -70), BLUE, 70, 0.5)
				X.snd(function(W)
					return W.play("water.boom", X.w(6, 10, -78), { volume = 1.4, pitch = 0.6 })
				end)
				X.snd(function(W)
					return W.play("boss.avalanche", X.w(6, 30, -78), { volume = 1 })
				end)
			end },
			{ 1.44, function(X)
				local gate = X.set.gate
				if gate and gate.alive ~= false then
					gate:close(0.6)
				end
				for _, e in X.set.gateLights do
					X.fx.tween(e.l, 0.5, { Brightness = 0 })
				end
				X.level(0, 0.9)
				X.snd(function(W)
					return W.gate("close", X.w(4, 60, -78), { rank = 6, near = 120, far = 600, volume = 1.3 })
				end)
			end },
		},
	}
end

return Fight
