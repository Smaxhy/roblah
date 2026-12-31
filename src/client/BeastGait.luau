--!optimize 2
--[[
	HOW A BEAST ON FOUR LEGS MOVES UNDER ITS RIDER (client/RideModels; the beasts: tools/blender/
	mk_fam_mounts.py, mk_fam_rides.py). Every foot is put somewhere on the ground and the leg is bent to
	reach it (two bones and a foot in front, three and a foot behind), so nothing slides or floats:
		it stands     breathes, shifts its weight, looks about, scrapes the ground, shakes its head
		a walk        four beats, one foot at a time
		a trot        two and two across, up and down
		a gallop      the hind feet strike, it opens out in the air, the front feet strike, it gathers itself
		              under its belly: its back bends, its shoulders rise and fall, its neck reaches
		a leap        forelegs up, hind legs out behind; down with the forelegs reaching for the ground
		also          it leans into a bend, sits back to brake, digs in to set off, its tail follows
	The stride comes from how long its legs are and how fast it goes: a foot on the ground stays there.

	All in the design's own space (feet on y = 0, its head toward -Z, studs). A turn about X that is
	positive swings a leg forward and lifts a nose.
		Gait.of(design) -> its skeleton (or nil: it has no four legs, nor two)
	A bird has two: the hind ones, one after the other whatever its pace, and wings that open in a leap (sk.two).
		Gait.step(sk, st, dt, input, set) -> the body's own movement (for whoever sits on it)
]]
local Tail = require((script.Parent :: any):WaitForChild("TailMotion")) :: any

local Gait = {}

local V, sin, cos, pi = Vector3.new, math.sin, math.cos, math.pi
local TAU = pi * 2
local clamp, exp, max, min, abs = math.clamp, math.exp, math.max, math.min, math.abs

local function smooth(a: number, b: number, x: number): number
	local k = clamp((x - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end

-- the turn of a direction in the plane it walks in: 0 straight down, + forward
local function angle(y: number, z: number): number
	return math.atan2(-z, -y)
end
local function long(y: number, z: number): number
	return math.sqrt(y * y + z * z)
end

-- ── the skeleton, once a design ──────────────────────────────────────────────
-- (groups: Hunter/MonsterKit.groups(id), its meshes by joint: how long its paws are; tail: a client/TailMotion kind)
function Gait.of(design: any, groups: any?, tail: string?): any
	local at = {}
	for _, j in design.joints do
		at[j.name] = j.at
	end
	local two = at.LegR1 == nil
	if not (at.Body and at.LegR2 and at.ShinR2 and at.PawR2 and (two or (at.ShinR1 and at.PawR1))) then
		return nil
	end
	local sk: any = { at = at, body = at.Body, rear = at.Rear or at.Body, legs = {}, two = two }
	for _, side in { "R", "L" } do
		for k = if two then 2 else 1, 2 do
			local hip, knee, ankle, hock = at["Leg" .. side .. k], at["Shin" .. side .. k], at["Paw" .. side .. k], at["Hock" .. side .. k]
			local low = if hock then hock else ankle -- (where the second bone ends)
			-- (its sole, about the ankle: how far ahead, how far behind, how far down)
			local toe, heel = 0.35, 0.2
			for _, g in groups or {} do
				local j = design.joints[g.joint]
				if j and j.name == "Paw" .. side .. k then
					local rest = if j.rest then j.rest * CFrame.new(Vector3.zero) else CFrame.new(ankle)
					local c = rest.Position + (g.at - (if j.rest then j.rest.Position else ankle))
					toe = max(toe, ankle.Z - (c.Z - g.size.Z / 2))
					heel = max(heel, c.Z + g.size.Z / 2 - ankle.Z)
				end
			end
			local l: any = {
				front = k == 1, right = side == "R", x = ankle.X,
				names = { "Leg" .. side .. k, "Shin" .. side .. k, if hock then "Hock" .. side .. k else nil, "Paw" .. side .. k },
				leg = "Leg" .. side .. k, shin = "Shin" .. side .. k, hockName = if hock then "Hock" .. side .. k else nil, paw = "Paw" .. side .. k,
				hip = hip, foot = ankle, toe = toe, heel = heel, sole = ankle.Y,
				u = long(knee.Y - hip.Y, knee.Z - hip.Z), v = long(low.Y - knee.Y, low.Z - knee.Z),
				u0 = angle(knee.Y - hip.Y, knee.Z - hip.Z), v0 = angle(low.Y - knee.Y, low.Z - knee.Z),
				hy = if hock then hock.Y - ankle.Y else 0, hz = if hock then hock.Z - ankle.Z else 0,
			}
			table.insert(sk.legs, l)
		end
	end
	local names = Tail.pieces(function(n: string): any
		return at[n]
	end)
	sk.tail, sk.tailKind = if #names > 0 then names else nil, tail or (if #names > 1 then "cat" else "stub")
	-- (a hare's hind foot is as long as its leg: it comes down flat, and its strides are longer)
	for _, l in sk.legs do
		l.flat = math.clamp(1.6 / l.toe, 0.12, 1)
	end
	sk.far = if at.HockR2 then 1 else 1.22
	sk.L = if two then (at.LegR2.Y - at.PawR2.Y) * 0.8 else at.LegR1.Y - at.PawR1.Y -- (how long its legs are: every size below is a share of it)
	return sk
end

-- when each foot comes down in its stride, and how long it stays, for the three ways of going
local BEAT = {
	walk = { R2 = 0, R1 = 0.25, L2 = 0.5, L1 = 0.75 },
	trot = { R2 = 0, R1 = 0.5, L2 = 0.5, L1 = 0 },
	gallop = { R2 = 0, R1 = 0.47, L2 = 0.09, L1 = 0.57 },
}
-- (the shorter way round from one beat to another, so a change of pace never runs a leg backwards)
-- (on two legs there is only one way: left, right)
local TWO = { R2 = 0, L2 = 0.5 }
local function mix(a: number, b: number, k: number): number
	local d = (b - a + 0.5) % 1 - 0.5
	return a + d * k
end

function Gait.new(seed: number?): any
	return { t = (seed or 0) * 7.3, cycle = 0, w = 0, air = 0, give = 0, lean = 0, brake = 0, dig = 0, gallop = 0, trot = 0, seed = seed or 0, posts = 0, ts = {} }
end

-- one leg, bent so that its foot is where it is wanted. py, pz: where the leg hangs; tilt: how far what
-- it hangs from has turned; y, z: where the ankle goes; metatarsus and foot turned that far in all
local function bend(l: any, set: any, py: number, pz: number, tilt: number, y: number, z: number, hock: number, paw: number, out: number)
	local ey, ez = y, z
	if l.hockName then
		local c, s = cos(hock), sin(hock)
		ey, ez = y + l.hy * c - l.hz * s, z + l.hy * s + l.hz * c
	end
	local dy, dz = ey - py, ez - pz
	local u, v = l.u, l.v
	local d = clamp(long(dy, dz), abs(u - v) + 0.02, (u + v) * 0.998)
	local line = angle(dy, dz)
	local b = math.acos(clamp((u * u + d * d - v * v) / (2 * u * d), -1, 1))
	local g = math.acos(clamp((v * v + d * d - u * u) / (2 * v * d), -1, 1))
	local ru, rv = line + b - l.u0, line - g - l.v0
	set(l.leg, CFrame.Angles(0, 0, out) * CFrame.Angles(ru - tilt, 0, 0))
	set(l.shin, CFrame.Angles(rv - ru, 0, 0))
	if l.hockName then
		set(l.hockName, CFrame.Angles(hock - rv, 0, 0))
		set(l.paw, CFrame.Angles(paw - hock, 0, 0))
	else
		set(l.paw, CFrame.Angles(paw - rv, 0, 0))
	end
end

-- input: speed (studs a second), turn (radians a second, + to its left), push (studs a second a second, +
-- slowing down), climb (rising speed), up (it is off the ground), heavy (0..1: how much less it bounds)
-- -> how its back has moved from where it stands: a CFrame about the joint Body, to be laid on the rider
function Gait.step(sk: any, st: any, dt: number, input: any, set: (string, CFrame) -> ()): CFrame
	st.t += dt
	st.two = sk.two
	local t, L = st.t, sk.L
	local heavy = input.heavy or 0
	local turn = input.turn or 0
	local k7 = 1 - exp(-dt * 7)
	-- (turning on the spot is a walk too)
	local speed = max(input.speed, min(3.5, abs(turn) * 1.1))
	local pace = speed / math.sqrt(L / 2.6)
	st.w += ((if speed > 1 then 1 else 0) - st.w) * (1 - exp(-dt * 9))
	st.gallop += (smooth(18, 25, pace) - st.gallop) * (1 - exp(-dt * 6))
	st.trot += (smooth(7, 12, pace) * (1 - smooth(18, 25, pace)) - st.trot) * (1 - exp(-dt * 6))
	st.lean += (clamp(turn * min(1, speed / 18) * 0.075, -0.24, 0.24) - st.lean) * (1 - exp(-dt * 6))
	st.brake += (clamp((input.push or 0) / 70, 0, 1) - st.brake) * k7
	st.dig += (clamp(-(input.push or 0) / 70, 0, 1) - st.dig) * k7
	local w, g, tr = st.w, st.gallop, st.trot
	local wa = max(0, 1 - g - tr)

	-- how long each foot stays down, how far it goes meanwhile, and so how many strides a second
	local D = 0.64 * wa + 0.45 * tr + (0.27 - 0.05 * smooth(26, 50, pace)) * g
	local S = L * (0.60 * wa + 0.84 * tr + (1.10 + 0.22 * smooth(26, 50, pace)) * g) * (sk.far or 1)
	local rate = min(speed * D / S, 2.75)
	local was = st.cycle
	st.cycle = (st.cycle + rate * dt) % 1
	local c = st.cycle * TAU
	st.beat = if st.cycle < was then (st.beat or 0) + 1 else st.beat or 0

	-- ── the trunk ──
	local still = 1 - w
	local live = w * (1 - st.air)
	local bound = g * live * (1 - 0.45 * heavy) * (if sk.two then 0.3 else 1)
	local y = -(0.05 * g + 0.02 * tr) * L * w -- (it goes a little lower the faster it runs)
	local pitch = 0
	-- the gallop: low as the feet strike, high in between; its front up over the hind feet, down over the front
	y -= bound * 0.085 * L * cos(2 * (c - 0.15 * TAU))
	pitch += bound * 0.125 * cos(c - 0.15 * TAU)
	-- the trot springs, the walk rolls
	y -= tr * live * 0.055 * L * cos(2 * c - 0.44 * TAU)
	y += wa * live * 0.018 * L * sin(2 * c)
	pitch += wa * live * 0.018 * sin(2 * c + 0.8)
	-- standing: it breathes
	local breath = sin(t * 1.5)
	y += still * breath * 0.012 * L
	pitch += still * sin(t * 0.37 + 1) * 0.008
	-- setting off and stopping: down on its haunches
	y -= (st.brake * 0.07 + st.dig * 0.05) * L * w
	pitch += (st.brake * 0.10 + st.dig * 0.05) * w
	-- in the air: nose up as it rises, down as it falls; and the give of its legs as it lands
	st.air += ((if input.up then 1 else 0) - st.air) * (1 - exp(-dt * 12))
	st.give *= exp(-dt * 6.5)
	local climb = clamp((input.climb or 0) / 55, -1, 1)
	pitch += st.air * climb * 0.20 - st.give * 0.06
	y -= st.give * 0.17 * L
	-- the back: gathered under it, then opened out
	local back = bound * 0.27 * cos(c - 0.93 * TAU) + st.brake * w * 0.16 + st.dig * w * 0.05 - st.air * max(0, climb) * 0.16 + st.air * max(0, -climb) * 0.12
	if not sk.at.Rear then
		back = 0 -- (all of its trunk is one piece: its hind legs hang on that)
	end
	local sway = (wa * live * 0.045 + tr * live * 0.02) * sin(c) - clamp(turn * 0.045, -0.12, 0.12) * w
	local lean = st.lean
	-- (all of it leans, about the ground under its middle)
	local h = sk.body.Y
	local roll = CFrame.new(0, -h, 0) * CFrame.Angles(0, 0, lean) * CFrame.new(0, h, 0)
	local body = roll * CFrame.new(0, y, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, 0, wa * live * 0.022 * sin(c + 0.6) + still * sin(t * 0.5) * 0.008)
	set("Body", body)
	set("Rear", CFrame.Angles(back, sway, 0))

	-- ── the legs ──
	local cp, sp = cos(pitch), sin(pitch)
	local B, R = sk.body, sk.rear
	local function onBody(p: Vector3): (number, number)
		local a, b = p.Y - B.Y, p.Z - B.Z
		return B.Y + y + a * cp - b * sp, B.Z + a * sp + b * cp
	end
	local ry, rz = onBody(R)
	local cb, sb = cos(pitch + back), sin(pitch + back)
	-- (it scrapes the ground with a front foot now and then)
	local wait = (t + st.seed * 3.1) % 11
	local scrape = if still > 0.95 and wait < 1.5 then wait / 1.5 else nil
	for _, l in sk.legs do
		local key = (if l.right then "R" else "L") .. (if l.front then "1" else "2")
		local ph = if sk.two then TWO[key] else mix(mix(BEAT.walk[key], BEAT.trot[key], tr / max(1e-3, tr + wa)), BEAT.gallop[key], g)
		local f = (st.cycle - ph) % 1
		local x, up, hock, paw = 0, 0, 0, 0 -- (x: how far ahead of where it stands)
		if f < D then
			-- on the ground: it goes back under the body at the speed the ground does; the heel comes up last
			local s = f / D
			x = 0.5 - s
			local late = smooth(0.62, 1, s)
			hock = 0.20 - 0.62 * s
			paw = -0.55 * late
		else
			-- through the air: folded up behind, carried forward, reaching
			local s = (f - D) / (1 - D)
			x = -0.5 + (s - sin(TAU * s) / TAU)
			local lift = 0.13 * wa + 0.22 * tr + 0.34 * g
			up = lift * sin(pi * min(1, s ^ 0.8))
			hock = if s < 0.35 then -0.42 - 0.50 * smooth(0, 0.35, s) else -0.92 + 1.12 * smooth(0.35, 1, s)
			paw = if s < 0.3 then -0.55 - 0.75 * smooth(0, 0.3, s) else -1.30 + 1.58 * smooth(0.3, 0.86, s) - 0.28 * smooth(0.86, 1, s)
		end
		local fz, fy = -x * S * w, up * L * w
		hock, paw = hock * w, paw * w
		if g > 0 and not l.front then
			fz -= g * w * 0.04 * L -- (the hind feet come down well under it)
		end
		if l.front and st.brake > 0.01 then
			fz -= st.brake * w * 0.22 * L
		end
		if scrape and l.front and l.right then
			local s = scrape :: number
			local a = sin(pi * clamp(s * 1.15, 0, 1))
			fz += (-0.42 * sin(s * TAU * 1.5) * a) * L
			fy += 0.20 * a * max(0, sin(s * TAU * 1.5 + 0.9)) * L
			paw -= 0.5 * a
		end
		if st.air > 0.01 then
			local a = st.air
			local rise, fall = max(0, climb), max(0, -climb)
			local side = if l.right then 1 else -1
			local az, ay, ah, ap
			if l.front then
				az, ay = -(0.30 + 0.12 * rise + 0.30 * fall) * L + side * 0.06 * L, (0.16 + 0.38 * rise) * L * (1 - 0.8 * fall)
				ah, ap = 0, -0.5 - 0.7 * rise + 0.9 * fall
			else
				az, ay = (0.34 + 0.42 * rise - 0.50 * fall) * L - side * 0.05 * L, (0.06 + 0.10 * rise + 0.20 * fall) * L
				ah, ap = -0.35 - 0.45 * rise + 0.35 * fall, -0.5 - 0.5 * rise + 0.3 * fall
			end
			fz, fy, hock, paw = fz + (az - fz) * a, fy + (ay - fy) * a, hock + (ah - hock) * a, paw + (ap - paw) * a
		end
		local py, pz, tilt
		if l.front then
			py, pz = onBody(l.hip)
			tilt = pitch
		else
			local a, b = l.hip.Y - R.Y, l.hip.Z - R.Z
			py, pz = ry + a * cb - b * sb, rz + a * sb + b * cb
			tilt = pitch + back
		end
		paw *= l.flat or 1
		-- (tipped onto its toes, or its heel, the ankle comes up by as much: the paw stays out of the ground)
		local a, b = cos(paw), sin(paw)
		local tip = max(0, l.sole * a - l.toe * b, l.sole * a + l.heel * b) - l.sole
		bend(l, set, py, pz, tilt, l.foot.Y + max(0, tip) + fy, l.foot.Z + fz, hock, paw, 0)
	end

	-- ── neck, head and tail: they come after the body, and keep their eyes on where it goes ──
	local look = (math.noise(t * 0.21, st.seed + 0.5) * 1.5) * still
	look = clamp(look * abs(look) * 2.2, -0.6, 0.6)
	local shake = 0
	local again = (t + st.seed * 5.7) % 17
	if still > 0.9 and again < 0.7 then
		shake = sin(again * 34) * 0.20 * sin(again / 0.7 * pi)
	end
	local reach = bound * 0.15 * cos(c - 0.42 * TAU) -- (out and down as it opens, up as it gathers)
	local nod = wa * live * 0.05 * sin(2 * c + 1.9) + tr * live * 0.025 * sin(2 * c)
	local neck = -pitch * 0.75 - 0.13 * g * w - reach + nod + still * (sin(t * 0.61) * 0.03) + st.brake * w * 0.14 - st.air * climb * 0.08
	if sk.two then
		neck += 0.13 * live * max(g, tr) * sin(2 * c + 0.8) -- (a bird's head goes with every step)
	end
	if scrape then
		neck -= 0.16 * sin(pi * scrape)
	end
	local bendIn = clamp(turn * 0.10, -0.30, 0.30)
	if sk.at.Neck then
		set("Neck", CFrame.Angles(neck, bendIn * w + look * 0.45, 0) * CFrame.Angles(0, 0, -lean * 0.5))
		set("Head", CFrame.Angles(-(pitch + neck) * 0.75 + still * sin(t * 0.8 + 2) * 0.03, look * 0.75 + bendIn * 0.4 * w, shake - lean * 0.3))
	else
		set("Head", CFrame.Angles(-pitch * 0.8, look + bendIn * w, shake))
	end
	if sk.at.WingR then
		-- (shut while it runs, a beat with every step; in a leap they are wide open)
		local open = st.air * (0.9 + 0.25 * sin(t * 9)) + 0.10 * g * w * (0.5 + 0.5 * sin(2 * c))
		set("WingR", CFrame.new(0.34 * open, 0, 0) * CFrame.Angles(0.15 * open, 0.2 * open, 1.1 * open))
		set("WingL", CFrame.new(-0.34 * open, 0, 0) * CFrame.Angles(0.15 * open, -0.2 * open, -1.1 * open))
	end
	set("Jaw", CFrame.Angles(-(0.10 * g * w * (0.5 + 0.5 * sin(c)) + 0.03 * (0.5 + 0.5 * breath)), 0, 0))
	-- (client/TailMotion: it stays behind in a turn, streams out at a run, drops in a leap and whips as it lands)
	local names = sk.tail
	if names then
		if not st.tail then
			st.tail = Tail.new(#names, st.seed, sk.tailKind)
		end
		st.ts.speed, st.ts.turn, st.ts.vy, st.ts.pitch, st.ts.stride = w * (0.35 * wa + 0.65 * tr + g), turn, input.climb or 0, pitch + back, c
		Tail.step(st.tail, dt, st.ts)
		for i, n in names do
			set(n, Tail.at(st.tail, i))
		end
	end
	st.pitch, st.bounce, st.back = pitch, y, back
	-- (somebody on its back comes up out of the saddle a little with each beat: never down into it)
	st.post = (tr * 0.10 * max(0, -cos(2 * c - 0.44 * TAU)) + g * 0.085 * (0.5 - 0.5 * cos(2 * (c - 0.15 * TAU)))) * live + st.air * max(0, climb) * 0.05
	return body
end

-- which feet came down since the last look: for the dust and the sound (0..1 how hard)
local HIT = { "R2", "L2", "R1", "L1" }
function Gait.strikes(st: any, from: number, to: number, fn: (string, number) -> ())
	local g, tr = st.gallop, st.trot
	local wa = max(0, 1 - g - tr)
	for _, key in HIT do
		if st.two and not TWO[key] then
			continue
		end
		local ph = if st.two then TWO[key] else mix(mix(BEAT.walk[key], BEAT.trot[key], tr / max(1e-3, tr + wa)), BEAT.gallop[key], g) % 1
		if (from <= to and ph > from and ph <= to) or (from > to and (ph > from or ph <= to)) then
			fn(key, 0.45 * wa + 0.65 * tr + g)
		end
	end
end

return Gait
