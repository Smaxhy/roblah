--[[
	HOW A HUNTER MOVES, IN CODE (BitLeveling, client). No animation assets: every pose here is
	built from numbers each frame, so it shows in every place, on every blocky R6 body, and one
	state always blends into the next.

	client/PlayerAnim owns the joints and the fight (stances, blows, the guard). This module is
	the body under them: it is handed how the body is moving this frame and gives back two poses,
	the BODY (root, head, legs) and the ARMS, so a weapon's stance or a blow can take the arms
	while the legs keep running (the upper / lower split).

	  idle        breathing, the weight shifting from foot to foot, the head drifting
	  walk        a short stride, small arm swing
	  run         a longer stride, the chest turning into each step, a bob at each footfall
	  sprint      the anime run: a deep lean, the head up, long strides, big arm swings
	  start/stop  the body tips into a start and sits back into a stop (from the acceleration)
	  turn        the body banks into a turn, more the faster it goes
	  strafe / back  the legs step out sideways, or the stride runs backwards, leaning away
	  jump        a stretch at take-off, one knee up, the arms back
	  fall        the arms out and up, the legs loose, the head down
	  land        a squash on the ground, deeper the harder the fall; a hard landing while moving
	              turns into a small roll
	  roll        a dodge: tucked, turned over once the way it goes
	  dash        a burst the way it goes: a lunge forward, a hop back, a step to the side
	  airdash     the same in the air, laid out flat
	  slide       low on the ground, leaning back, one leg leading
	  hit         a jolt away from the blow
	  knockback   a stumble backwards
	  down        knocked flat on the back
	  getup       up through a crouch
	  stun        dazed: the head down, the arms hanging, swaying

	NOTHING SNAPS. Speeds and weights are eased toward their targets, and every one-off move
	(dash, land, hit, down) is an envelope that starts and ends at nothing.

		local L = Locomotion.new(seed?)
		Locomotion.step(L, s, dt, clock)     s = { fwd, side, vy, yaw, grounded } the body's own:
		                                     studs a second ahead and to its right, up, its heading
		                                     (radians), feet on the ground
		Locomotion.pose(L, clock) -> body, arms      (the pose tables of client/PlayerAnim)
		Locomotion.dash(L, clock, kind, fwd, side, style)   kind: "roll" | "dash" | "airdash" | "slide"; style: DodgeMoves
		Locomotion.hit(L, clock, amount, fwd, side)  where the blow came from, the body's own
		Locomotion.knockback(L, clock, power)
		Locomotion.knockdown(L, clock, seconds)
		Locomotion.stun(L, clock, seconds)
		Locomotion.stateOf(L, clock) -> name         (the list above: Locomotion.STATES)
		L.events                                     { { "land", power }, { "jump" }, { "step", side } } this frame
]]

local Locomotion = {}

Locomotion.STATES = { "idle", "walk", "run", "sprint", "jump", "fall", "land", "roll", "dash", "airdash", "slide", "hit", "knockback", "down", "getup", "stun" }
-- the speeds (studs a second) a walk, a run and the sprint are whole at
Locomotion.WALK, Locomotion.RUN, Locomotion.SPRINT_FROM, Locomotion.SPRINT_FULL = 8, 16, 15, 22
-- how long each one-off move lasts (seconds)
Locomotion.TIME = { roll = 0.42, dash = 0.3, airdash = 0.3, slide = 0.6, hit = 0.34, knockback = 0.6, fall = 0.3, getup = 0.6, land = 0.24, landHard = 0.5 }
-- a landing harder than this (studs a second) is a hard one; while moving it rolls
Locomotion.LAND_SOFT, Locomotion.LAND_HARD = 30, 82

-- ── the poses the one-off moves blend through ({ root = lean, twist, roll, drop, push }; a roll
-- above 0 tips the body to its LEFT, a twist above 0 turns the chest to its right) ──
local POSES = {
	jump = { root = { -5, 0, 0, -0.04 }, neck = { -8, 0, 0 }, ra = { -30, 20, 0 }, la = { -22, 16, 0 }, rl = { 34, 2 }, ll = { -20, 2 } },
	fall = { root = { 7, 0, 0, 0 }, neck = { 12, 0, 0 }, ra = { 36, 58, 0 }, la = { 30, 62, 0 }, rl = { 12, 7 }, ll = { -16, 7 } },
	-- (a Mage's flight; client/Movement tips the whole body forward, these are what it does with it)
	hover = { root = { -3, 0, 0, 0 }, neck = { -2, 0, 0 }, ra = { 12, 30, 0 }, la = { 6, 34, 0 }, rl = { 26, 4 }, ll = { -14, 4 } },
	cruise = { root = { 0, 0, 0, 0 }, neck = { -36, 0, 0 }, ra = { -26, 17, 0 }, la = { -30, 17, 0 }, rl = { -10, 4 }, ll = { 5, 4 } },
	soar = { root = { 0, 0, 0, 0 }, neck = { -48, 0, 0 }, ra = { 158, 4, 0 }, la = { -34, 9, 0 }, rl = { -12, 2 }, ll = { 2, 2 } },
	halt = { root = { -20, 0, 0, 0 }, neck = { 14, 0, 0 }, ra = { 44, 48, 0 }, la = { 40, 52, 0 }, rl = { 38, 8 }, ll = { 20, 9 } },
	stretch = { root = { -3, 0, 0, -0.12 }, neck = { -6, 0, 0 }, ra = { -16, 8, 0 }, la = { -16, 8, 0 }, rl = { -4, 0 }, ll = { -4, 0 } },
	land = { root = { 13, 0, 0, 0.42 }, neck = { 8, 0, 0 }, ra = { -24, 28, 0 }, la = { -18, 32, 0 }, rl = { 36, 9 }, ll = { -32, 9 } },
	landHard = { root = { 26, 0, 0, 0.82 }, neck = { -6, 0, 0 }, ra = { -34, 34, 0 }, la = { 58, -6, 0 }, rl = { 56, 12 }, ll = { -44, 12 } },
	roll = { root = { 0, 0, 0, 1.2 }, neck = { 30, 0, 0 }, ra = { 110, -10, 0 }, la = { 110, -10, 0 }, rl = { 80, 0 }, ll = { 80, 0 } },
	dashF = { root = { 38, 0, 0, 0.16, 0.3 }, neck = { -27, 0, 0 }, ra = { -58, 14, 0 }, la = { -52, 16, 0 }, rl = { 44, 0 }, ll = { -52, 0 } },
	dashB = { root = { -17, 0, 0, 0.1, -0.2 }, neck = { 10, 0, 0 }, ra = { 44, 22, 0 }, la = { 38, 24, 0 }, rl = { -34, 4 }, ll = { 26, 4 } },
	-- (a step to the right; mirrored for the left)
	dashS = { root = { 6, 8, -24, 0.14 }, neck = { -4, 14, 12 }, ra = { -10, 44, 0 }, la = { 12, 6, 0 }, rl = { 6, 30 }, ll = { -6, -18 } },
	airdash = { root = { 54, 0, 0, 0, 0.2 }, neck = { -40, 0, 0 }, ra = { -66, 12, 0 }, la = { -66, 12, 0 }, rl = { -30, 3 }, ll = { -40, 3 } },
	slide = { root = { -31, 0, 6, 1.08 }, neck = { 24, 0, 0 }, ra = { -34, 32, 0 }, la = { 22, 40, 0 }, rl = { 80, 4 }, ll = { 54, 9 } },
	hit = { root = { -14, 0, 0 }, neck = { -18, 0, 0 }, ra = { -18, 30, 0 }, la = { -18, 30, 0 } },
	hitBack = { root = { 16, 0, 0 }, neck = { 14, 0, 0 }, ra = { 20, 26, 0 }, la = { 20, 26, 0 } },
	hitSide = { root = { 0, 8, 15 }, neck = { 0, 6, -12 }, ra = { 0, 6, 0 }, la = { 0, 34, 0 } },
	knockback = { root = { -20, 0, 0, 0.1, -0.2 }, neck = { -14, 0, 0 }, ra = { 30, 46, 0 }, la = { 24, 50, 0 }, rl = { -30, 6 }, ll = { 22, 6 } },
	down = { root = { -84, 0, 0, 2.45, -0.5 }, neck = { -10, 0, 0 }, ra = { -10, 70, 0 }, la = { -6, 74, 0 }, rl = { 18, 8 }, ll = { -6, 10 } },
	getup = { root = { 34, 0, 0, 0.72 }, neck = { -20, 0, 0 }, ra = { 30, -10, 0 }, la = { 52, 10, 0 }, rl = { 52, 6 }, ll = { -38, 6 } },
	stun = { root = { 12, 0, 0, 0.08 }, neck = { 26, 0, 0 }, ra = { 4, 6, 0 }, la = { 4, 6, 0 }, rl = { 0, 5 }, ll = { 0, 5 } },
}
Locomotion.POSES = POSES

-- (the dodges themselves: client/DodgeMoves; tests hand it over with useDodges)
local dodgesMod: any = nil
function Locomotion.useDodges(mod: any)
	dodgesMod = mod
end
local function dodges(): any
	if not dodgesMod then
		dodgesMod = require((script.Parent :: any):WaitForChild("DodgeMoves"))
	end
	return dodgesMod
end
Locomotion.dodges = dodges

local BODY_KEYS = { "root", "neck", "rl", "ll" }
local ARM_KEYS = { "ra", "la" }

local function ease(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
Locomotion.ease = ease
-- 0 at both ends: up over `rise` of it, whole until `fallAt`, then away
local function env(e: number, rise: number, fallAt: number): number
	if e <= 0 or e >= 1 then
		return 0
	end
	if e < rise then
		return ease(e / rise)
	end
	if e > fallAt then
		return 1 - ease((e - fallAt) / (1 - fallAt))
	end
	return 1
end
Locomotion.env = env
local function toward(cur: number, want: number, rate: number, dt: number): number
	return cur + (want - cur) * (1 - math.exp(-dt * rate))
end
local function wrap(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

local function zero(p: any)
	for _, list in p do
		for i = 1, #list do
			list[i] = 0
		end
	end
end
-- body / arms += pose * w (mirror: the same move to the other side)
local function put(body: any, arms: any, pose: any, w: number, mirror: boolean?)
	if w == 0 then
		return
	end
	for _, k in BODY_KEYS do
		local src = pose[k]
		if mirror and (k == "rl" or k == "ll") then
			src = pose[if k == "rl" then "ll" else "rl"]
		end
		if src then
			local dst = body[k]
			for i = 1, #dst do
				local v = src[i] or 0
				if mirror and ((k == "root" and (i == 2 or i == 3)) or (k == "neck" and i >= 2)) then
					v = -v
				end
				dst[i] += v * w
			end
		end
	end
	for _, k in ARM_KEYS do
		local src = pose[if mirror then (if k == "ra" then "la" else "ra") else k]
		if src then
			local dst = arms[k]
			for i = 1, 3 do
				dst[i] += (src[i] or 0) * w
			end
		end
	end
end
Locomotion.put = put

function Locomotion.new(seed: number?): any
	return {
		seed = seed or 0,
		phase = (seed or 0) * 1.7,
		fwd = 0, side = 0, speed = 0, raw = 0, acc = 0, turn = 0, yaw = nil :: number?, vy = 0,
		move = 0, run = 0, sprint = 0, air = 0, airLead = 0, rise = 0, dirF = 1, dirS = 0,
		external = 0, over = 0,
		fly = 0, flyK = 0, flyS = 0, flyH = 0, flyBank = 0, -- (in flight: how much, how fast, soaring, halting)
		grounded = true, airTime = 0, fallVy = 0, groundTime = 1,
		-- (the one-off moves running now, each on its own clock: { slot, at, dur, cut?, ... }.
		-- A new one never replaces an old one outright: the old one is cut, and fades away)
		moves = {} :: { any },
		fading = {} :: { [string]: number },
		lastStep = 0, stepSign = 1,
		events = {},
		body = { root = { 0, 0, 0, 0, 0 }, neck = { 0, 0, 0 }, rl = { 0, 0 }, ll = { 0, 0 } },
		arms = { ra = { 0, 0, 0 }, la = { 0, 0, 0 } },
		movesBody = { root = { 0, 0, 0, 0, 0 }, neck = { 0, 0, 0 }, rl = { 0, 0 }, ll = { 0, 0 } },
		movesArms = { ra = { 0, 0, 0 }, la = { 0, 0, 0 } },
	}
end

-- ── one frame of how the body is moving ──
function Locomotion.step(L: any, s: any, dt: number, clock: number)
	table.clear(L.events)
	dt = math.max(dt, 1e-3)
	local fwd, side = s.fwd or 0, s.side or 0
	local raw = math.sqrt(fwd * fwd + side * side)
	-- (quick anims) a start is picked up fast (the stride begins within a frame or two of the
	-- key); a stop still eases out, so nothing snaps
	local rising = raw > L.speed
	L.fwd = toward(L.fwd, fwd, if rising then 22 else 10, dt)
	L.side = toward(L.side, side, if rising then 22 else 10, dt)
	local was = L.speed
	L.speed = math.sqrt(L.fwd * L.fwd + L.side * L.side)
	-- (speeding up or slowing down: what tips the body into a start and back into a stop)
	L.acc = toward(L.acc, math.clamp((L.speed - was) / dt, -90, 90), 9, dt)
	L.raw = raw
	-- (turning: what banks it)
	local yaw = s.yaw or 0
	local rate = if L.yaw then math.clamp(wrap(yaw - L.yaw) / dt, -9, 9) else 0
	L.yaw = yaw
	L.turn = toward(L.turn, rate, 7, dt)
	-- (which way the stride runs, held while standing so a stop doesn't flip it)
	if L.speed > 0.8 then
		L.dirF = toward(L.dirF, L.fwd / L.speed, 12, dt)
		L.dirS = toward(L.dirS, L.side / L.speed, 12, dt)
	end
	L.vy = s.vy or 0
	-- (in flight nobody falls, lands or walks, however near the ground: sense, client/PlayerAnim)
	local f = s.fly
	L.fly = toward(L.fly, if f then 1 else 0, if f then 8 else 11, dt)
	L.flyK = toward(L.flyK, if f then math.clamp(f.k or 0, 0, 1) else 0, 7, dt)
	L.flyS = toward(L.flyS, if f and f.boost then 1 else 0, 8, dt)
	L.flyH = toward(L.flyH, if f and f.halt then 1 else 0, 10, dt)
	L.flyBank = toward(L.flyBank, if f then f.bank or 0 else 0, 8, dt)
	local grounded = s.grounded ~= false and not f
	-- the ground: a take-off and a landing
	if grounded and not L.grounded then
		if L.airTime > 0.1 then
			local impact = math.max(0, -L.fallVy)
			if impact > 8 then
				local power = math.clamp((impact - Locomotion.LAND_SOFT) / (Locomotion.LAND_HARD - Locomotion.LAND_SOFT), 0, 1.4)
				local hard = impact >= Locomotion.LAND_HARD
				local rolls = hard and raw > 6
				Locomotion.start(L, clock, { slot = "land", power = math.min(1, power), hard = hard, roll = rolls, dur = if hard then Locomotion.TIME.landHard else Locomotion.TIME.land + 0.12 * math.min(1, power) })
				table.insert(L.events, { "land", math.min(1, power), hard })
			end
		end
		L.groundTime = 0
	elseif not grounded and L.grounded then
		L.airTime, L.fallVy = 0, 0
		if L.vy > 8 then
			Locomotion.start(L, clock, { slot = "jump", dur = 0.2 })
			table.insert(L.events, { "jump" })
		end
	end
	if grounded then
		L.groundTime += dt
	else
		L.airTime += dt
		L.fallVy = if f then 0 else math.min(L.fallVy, L.vy)
	end
	L.grounded = grounded
	-- the weights every pose is mixed by
	local moveTo = math.clamp((raw - 0.6) / 5, 0, 1)
	local runTo = math.clamp((raw - Locomotion.WALK) / (Locomotion.RUN - Locomotion.WALK), 0, 1)
	L.move = toward(L.move, moveTo, if moveTo > L.move then 24 else 10, dt)
	L.run = toward(L.run, runTo, if runTo > L.run then 18 else 8, dt)
	local sprintTo = if grounded and s.sprint ~= false then math.clamp((raw - Locomotion.SPRINT_FROM) / (Locomotion.SPRINT_FULL - Locomotion.SPRINT_FROM), 0, 1) else 0
	L.sprint = toward(L.sprint, sprintTo, if sprintTo > L.sprint then 11 else 10, dt)
	-- (eased twice over, so leaving the ground and meeting it both start gently)
	L.airLead = toward(L.airLead, if grounded then 0 else 1, if grounded then 26 else 20, dt)
	L.air = toward(L.air, L.airLead, if grounded then 26 else 20, dt)
	L.rise = toward(L.rise, math.clamp(L.vy / 26, -1, 1), 9, dt)
	-- the stride
	local before = math.sin(L.phase)
	L.phase += dt * math.clamp(4.2 + L.speed * 0.4, 0, 15) * math.clamp(L.speed / 1.5, 0, 1)
	local after = math.sin(L.phase)
	L.lastStep += dt
	if grounded and (before > 0) ~= (after > 0) and L.speed > 3 and L.lastStep > 0.12 then
		L.lastStep = 0
		table.insert(L.events, { "step", if after > 0 then "Left" else "Right" })
	end
end

-- ── the one-off moves ──
Locomotion.CUT = 0.12 -- seconds a move takes to fade when another takes its place
-- which moves a new one takes the place of
local CUTS = {
	dash = { dash = true },
	land = { land = true },
	jump = { jump = true },
	hurt = { hurt = true },
	shove = { shove = true },
	floor = { floor = true, dash = true, shove = true, dazed = true },
	dazed = { dazed = true },
}
function Locomotion.start(L: any, clock: number, move: any): any
	move.at = clock
	local cuts = CUTS[move.slot]
	for _, m in L.moves do
		if cuts[m.slot] and not m.cut then
			m.cut = clock
		end
	end
	table.insert(L.moves, move)
	return move
end
-- the newest move of a slot still running (not cut)
local function current(L: any, slot: string): any
	for i = #L.moves, 1, -1 do
		local m = L.moves[i]
		if m.slot == slot and not m.cut then
			return m
		end
	end
	return nil
end
Locomotion.current = current
-- style: how this Hunter does it (client/DodgeMoves; none: the plain tuck and lunge)
function Locomotion.dash(L: any, clock: number, kind: string?, fwd: number?, side: number?, style: string?)
	local k = if kind == "airdash" or kind == "slide" or kind == "roll" then kind else "dash"
	local f, s = fwd or 1, side or 0
	local n = math.max(math.abs(f), math.abs(s), 1e-3)
	local clip, mirror = nil, false
	if style then
		-- (two soon after each other are never the same one)
		local soon = L.dodgedAt ~= nil and clock - L.dodgedAt < 3.5
		L.dodgedAgain = soon and not L.dodgedAgain
		L.dodgedAt = clock
		clip, mirror = dodges().pick(style, k, f / n, s / n, L.dodgedAgain)
	end
	Locomotion.start(L, clock, { slot = "dash", kind = k, fwd = f / n, side = s / n, dur = if clip then clip.time else Locomotion.TIME[k], clip = clip, mirror = mirror })
end
function Locomotion.hit(L: any, clock: number, amount: number?, fwd: number?, side: number?)
	-- (fwd, side: where the blow came from. From ahead by default: the body jolts back)
	local f, s = fwd or 1, side or 0
	local n = math.max(math.sqrt(f * f + s * s), 1e-3)
	Locomotion.start(L, clock, { slot = "hurt", amount = math.clamp(amount or 1, 0.3, 1.5), fwd = f / n, side = s / n, dur = Locomotion.TIME.hit })
end
function Locomotion.knockback(L: any, clock: number, power: number?)
	Locomotion.start(L, clock, { slot = "shove", power = math.clamp(power or 1, 0.4, 1.4), dur = Locomotion.TIME.knockback })
end
function Locomotion.knockdown(L: any, clock: number, seconds: number?)
	local lie = math.clamp(seconds or 0.8, 0.2, 6)
	Locomotion.start(L, clock, { slot = "floor", lie = lie, dur = Locomotion.TIME.fall + lie + Locomotion.TIME.getup })
end
function Locomotion.stun(L: any, clock: number, seconds: number?)
	Locomotion.start(L, clock, { slot = "dazed", dur = math.clamp(seconds or 0.9, 0.3, 8) })
end
-- hit-stop: every move waits `dt` (client/PlayerAnim.hold)
function Locomotion.shift(L: any, dt: number)
	for _, m in L.moves do
		m.at += dt
		if m.cut then
			m.cut += dt
		end
	end
end
-- is a dash, a roll or a slide running (client/PlayerAnim: your own was drawn already)
function Locomotion.dashing(L: any): any
	return current(L, "dash")
end

-- how far down a knockdown is (1 flat), and how far through getting up (0 to 1, nil if not)
local function floorOf(f: any, clock: number): (number, number?)
	local T = Locomotion.TIME
	local e = clock - f.at
	if e < T.fall then
		return ease(e / T.fall), nil
	elseif e < T.fall + f.lie then
		return 1, nil
	elseif e < f.dur then
		local g = (e - T.fall - f.lie) / T.getup
		return 1 - ease(math.min(1, g * 1.5)), g
	end
	return 0, nil
end

-- the name of what the body is doing most (the HUD, tests)
function Locomotion.stateOf(L: any, clock: number): string
	local f = current(L, "floor")
	if f and clock - f.at < f.dur then
		return if clock - f.at < Locomotion.TIME.fall + f.lie then "down" else "getup"
	end
	local sh = current(L, "shove")
	if sh and clock - sh.at < sh.dur then
		return "knockback"
	end
	local d = current(L, "dash")
	if d and clock - d.at < d.dur then
		return d.kind
	end
	local dz = current(L, "dazed")
	if dz and clock - dz.at < dz.dur then
		return "stun"
	end
	local h = current(L, "hurt")
	if h and clock - h.at < h.dur then
		return "hit"
	end
	local ld = current(L, "land")
	if ld and clock - ld.at < ld.dur then
		return "land"
	end
	if not L.grounded then
		return if L.vy > 2 then "jump" else "fall"
	end
	if L.sprint > 0.5 then
		return "sprint"
	elseif L.raw > (Locomotion.WALK + Locomotion.RUN) / 2 then
		return "run"
	elseif L.raw > 0.8 then
		return "walk"
	end
	return "idle"
end

-- one move's pose into the body. Returns how much of the whole body it has (`over`), how much
-- of the legs (`legs`: the stride gives way), and how flat it has laid the body (`down`).
local function keepOf(m: any, clock: number): number
	return if m.cut then 1 - ease((clock - m.cut) / Locomotion.CUT) else 1
end
local function play(L: any, m: any, clock: number, t: number, body: any, arms: any, room: number): (number, number, number)
	local e = (clock - m.at) / m.dur
	-- (cut by a newer move: fading away; a roll still finishes its turn. The newer one comes in
	-- as the old one goes: `room` is what the fading ones have left it)
	local keep = if m.cut then keepOf(m, clock) else room
	local slot = m.slot
	if slot == "dash" then
		if m.clip then
			-- (a turn once begun is always finished, whatever cuts it short: only the limbs let go)
			local pose = dodges().sample(m.clip, e, m.mirror)
			local rootKeep = if m.clip.turns then 1 else keep
			for i = 1, 5 do
				body.root[i] += pose.root[i] * rootKeep
			end
			for i = 1, 3 do
				body.neck[i] += pose.neck[i] * keep
				arms.ra[i] += pose.ra[i] * keep
				arms.la[i] += pose.la[i] * keep
			end
			for i = 1, 2 do
				body.rl[i] += pose.rl[i] * keep
				body.ll[i] += pose.ll[i] * keep
			end
			local w = env(e, 0.1, 0.84) * keep
			return w, w, 0
		end
		if m.kind == "roll" then
			-- (tucked and turned over once: forward rolls over, sideways cartwheels)
			local tuck = math.sin(e * math.pi) * keep
			local turn = ease(e) * 360
			put(body, arms, POSES.roll, tuck)
			body.root[1] += turn * m.fwd
			body.root[3] += turn * m.side
			return math.sin(e * math.pi), tuck, 0
		end
		local w = env(e, 0.22, if m.kind == "slide" then 0.72 else 0.55) * keep
		if m.kind == "slide" then
			put(body, arms, POSES.slide, w)
		elseif m.kind == "airdash" then
			put(body, arms, POSES.airdash, w)
		else
			put(body, arms, POSES.dashF, w * math.max(0, m.fwd))
			put(body, arms, POSES.dashB, w * math.max(0, -m.fwd))
			put(body, arms, POSES.dashS, w * math.abs(m.side), m.side < 0)
		end
		return w, w, 0
	elseif slot == "land" then
		if m.roll then
			-- (a hard landing while moving: a roll out of it)
			local tuck = math.sin(e * math.pi) * keep
			put(body, arms, POSES.roll, tuck)
			body.root[1] += ease(e) * 360
			return tuck, tuck, 0
		end
		local w = env(e, 0.22, 0.4) * keep
		if m.hard then
			put(body, arms, POSES.landHard, w)
		else
			put(body, arms, POSES.land, w * (0.45 + 0.55 * m.power))
		end
		return 0, 0.8 * w, 0
	elseif slot == "jump" then
		put(body, arms, POSES.stretch, env(e, 0.3, 0.4) * keep)
	elseif slot == "hurt" then
		-- a blow taken: a jolt away from where it came from
		local w = math.sin(math.min(1, e * 2.2) * math.pi * 0.5) * (1 - e) * m.amount * keep
		put(body, arms, POSES.hit, w * math.max(0, m.fwd))
		put(body, arms, POSES.hitBack, w * math.max(0, -m.fwd))
		-- (from its right: thrown to its left)
		put(body, arms, POSES.hitSide, w * math.abs(m.side), m.side < 0)
	elseif slot == "shove" then
		local w = env(e, 0.14, 0.45) * m.power * keep
		put(body, arms, POSES.knockback, w)
		-- (two stumbling steps back)
		local stepK = math.sin(e * math.pi * 3) * 18 * w
		body.rl[1] += stepK
		body.ll[1] += -stepK
	elseif slot == "dazed" then
		local w = env(e, math.min(0.3, 0.18 / m.dur), 1 - math.min(0.3, 0.25 / m.dur)) * keep
		put(body, arms, POSES.stun, w)
		body.root[3] += math.sin(t * 3.1) * 5 * w
		body.neck[3] += math.sin(t * 3.1 + 1) * 6 * w
	elseif slot == "floor" then
		-- knocked flat, and up again through a crouch
		local down, getup = floorOf(m, clock)
		down *= keep
		put(body, arms, POSES.down, down)
		local up = 0
		if getup then
			up = math.sin(math.clamp(getup, 0, 1) * math.pi) * 0.9 * keep
			put(body, arms, POSES.getup, up)
		end
		return math.max(down, up), math.max(down, up), down
	end
	return 0, 0, 0
end

-- ── this frame's pose: the body (root, head, legs) and the arms ──
function Locomotion.pose(L: any, clock: number): (any, any)
	local body, arms = L.body, L.arms
	zero(body)
	zero(arms)
	local moves = L.moves
	local movesBody, movesArms = L.movesBody, L.movesArms
	zero(movesBody)
	zero(movesArms)
	local t = clock + L.seed
	-- the one-off moves first (into their own pose): what they take, the rest gives way to
	local over, legsTaken, down = 0, 0, 0
	local fading = L.fading
	table.clear(fading)
	for _, m in moves do
		if m.cut then
			fading[m.slot] = math.max(fading[m.slot] or 0, keepOf(m, clock))
		end
	end
	for i = #moves, 1, -1 do
		local m = moves[i]
		local turning = (m.kind == "roll" or m.roll or (m.clip and m.clip.turns)) and clock - m.at < m.dur
		if clock - m.at >= m.dur or (m.cut and clock - m.cut >= Locomotion.CUT and not turning) then
			table.remove(moves, i)
		else
			local o, lg, dn = play(L, m, clock, t, movesBody, movesArms, 1 - (fading[m.slot] or 0))
			over, legsTaken, down = math.max(over, o), math.max(legsTaken, lg), math.max(down, dn)
		end
	end
	over, legsTaken, down = math.min(1, over), math.min(1, legsTaken), math.min(1, down)
	local move, run, sprint = L.move, L.run, L.sprint
	local stride = (1 - L.air) * (1 - legsTaken)

	-- idle: breathing, the weight shifting, the head drifting
	local still = (1 - move) * (1 - L.air) * (1 - down)
	local breathe = math.sin(t * 1.6)
	local shift = math.sin(t * 0.52) + 0.5 * math.sin(t * 0.23 + 1.3)
	body.root[1] += breathe * 1.2 * still
	body.root[2] += math.sin(t * 0.31) * 2 * still
	body.root[3] += shift * 1.5 * still
	body.root[4] += (0.02 * breathe + 0.015) * still
	body.neck[1] += -breathe * 0.8 * still
	body.neck[2] += math.sin(t * 0.37) * 3 * still
	body.neck[3] += -shift * 1.0 * still
	-- (the feet stay planted under a shifting body)
	body.rl[2] += -shift * 1.5 * still
	body.ll[2] += shift * 1.5 * still
	arms.ra[2] += (1.5 + breathe) * (1 - L.air)
	arms.la[2] += (1.5 + breathe) * (1 - L.air)
	arms.ra[1] += shift * 1.2 * still
	arms.la[1] += -shift * 1.2 * still

	-- the stride: walk into run into sprint, one swing getting longer
	local g = move * stride * (1 - L.external)
	if g > 0.001 then
		local sn, bob = math.sin(L.phase), math.cos(2 * L.phase)
		local dirF, dirS = L.dirF, L.dirS
		local legA = 14 + 24 * run + 22 * sprint
		local armA = 10 + 22 * run + 42 * sprint
		local swingF = sn * dirF
		body.rl[1] += legA * swingF * g
		body.ll[1] += -legA * swingF * g
		-- (sideways: the legs step out and close)
		body.rl[2] += (1 + 15 * sn * dirS) * g
		body.ll[2] += (1 - 15 * sn * dirS) * g
		body.root[1] += 1.4 * bob * g
		body.root[2] += (3 + 3 * run + 5 * sprint) * swingF * g
		body.root[3] += 1.8 * sn * g
		body.root[4] += (0.045 + 0.05 * run) * bob * g
		body.neck[1] += -bob * g
		body.neck[2] += -(2 + 3 * sprint) * swingF * g
		arms.ra[1] += -armA * swingF * g
		arms.la[1] += armA * swingF * g
		arms.ra[2] += (2 + 3 * run + 3 * sprint) * g
		arms.la[2] += (2 + 3 * run + 3 * sprint) * g
		arms.ra[3] += -3 * sn * g
		arms.la[3] += 3 * sn * g
	end
	-- the lean: into the run (away from it going backwards), into a start and out of a stop,
	-- banking into a turn and a sidestep
	local fly = L.fly * (1 - down) * (1 - over)
	local free = (1 - down) * (1 - over) * (1 - fly)
	local pace = math.clamp(L.speed / 26, 0, 1) * (1 - 0.6 * L.air) * free
	local ahead = L.dirF
	body.root[1] += (if ahead >= 0 then 13 * ahead else 6 * ahead) * pace
	body.neck[1] += -8 * math.max(0, ahead) * pace
	body.root[3] += -7 * L.dirS * pace
	body.root[1] += math.clamp(L.acc * 0.2, -9, 10) * (1 - L.air) * free * math.max(0.4, math.abs(ahead)) * (if ahead < 0 then -1 else 1)
	local bank = math.clamp(L.turn * L.speed * 0.2, -14, 14) * free
	body.root[3] += bank
	body.neck[3] += -bank * 0.5
	body.neck[2] += -math.clamp(L.turn * 4, -16, 16) * free
	-- the anime sprint: the deep lean, the head up
	if sprint > 0.001 then
		body.root[1] += 20 * sprint * free
		body.root[4] += 0.06 * sprint * free
		body.neck[1] += -16 * sprint * free
		arms.ra[2] += 7 * sprint
		arms.la[2] += 7 * sprint
	end

	-- in the air: up (a knee lifted, the arms back), then down (the arms out, the head down)
	if fly > 0.001 then
		-- in flight: upright and easy while it hangs there, laid out behind the head on the way, one arm
		-- ahead at full speed, everything thrown forward to stop
		local halt = L.flyH
		local k = L.flyK * (1 - halt)
		local soar = L.flyS * k
		put(body, arms, POSES.hover, fly * (1 - k) * (1 - halt))
		put(body, arms, POSES.cruise, fly * (k - soar))
		put(body, arms, POSES.soar, fly * soar)
		put(body, arms, POSES.halt, fly * halt)
		-- (it breathes; the wind pulls at the legs and the arms)
		local ease2, wind = math.sin(t * 2.1) * (1 - k), math.sin(t * 7.3) * k
		body.root[4] += 0.09 * ease2 * fly
		body.rl[1] += (5 * ease2 + 3.2 * wind) * fly
		body.ll[1] += (-4 * ease2 - 3.2 * math.sin(t * 7.3 + 1.1) * k) * fly
		arms.ra[2] += (4 * ease2 + 1.6 * wind * (1 - soar)) * fly
		arms.la[2] += (4 * ease2 - 1.6 * wind) * fly
		-- (into a bend: the head looks round it, the outer arm lifts)
		local b = L.flyBank
		body.neck[2] += -20 * b * fly
		arms.ra[2] += math.max(0, b) * 22 * (1 - soar) * fly
		arms.la[2] += math.max(0, -b) * 22 * fly
	end
	local air = L.air * (1 - down) * (1 - over) * (1 - fly)
	if air > 0.001 then
		local up = math.clamp(L.rise * 0.5 + 0.5, 0, 1)
		put(body, arms, POSES.jump, air * up)
		put(body, arms, POSES.fall, air * (1 - up))
		local flail = math.sin(t * 9) * 5 * air * (1 - up)
		arms.ra[1] += flail
		arms.la[1] += -flail
	end
	-- the one-off moves over it all
	for _, key in BODY_KEYS do
		local dst, src = body[key], movesBody[key]
		for i = 1, #dst do
			dst[i] += src[i]
		end
	end
	for _, key in ARM_KEYS do
		local dst, src = arms[key], movesArms[key]
		for i = 1, 3 do
			dst[i] += src[i]
		end
	end
	-- (how much of the whole body a one-off move has: a stance and a guard give way to it)
	L.over = over
	return body, arms
end

return Locomotion
