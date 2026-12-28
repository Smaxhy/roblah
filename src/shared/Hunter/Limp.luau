--!nocheck
--[[
	A BODY THAT GOES LIMP, AND GETS UP AGAIN (BitLeveling). Only sums: the six pieces
	of an R6 body as weights that hang together, thrown by what felled it, down on the floor and still.

	Why not the engine's own: a Humanoid's Ragdoll and FallingDown states are switched off for good
	(Hunter/Steady: people tripped over every kerb), and pieces cut loose are moved by whoever owns them, so
	each player would see another body, and one of them would fall through the floor. This is the same for
	everybody, costs next to nothing, and can be held to its limits by a test (tests/ragdoll_check).

		local b = Limp.new(pose, o)        pose: { Torso, Head, R, L, RL, LL = CFrame in the world }
		                                   o: { velocity?, push? (the blow: a direction times studs a second),
		                                        goal? (where the server says it lies: the body ends round it),
		                                        ray = function(from, way) -> hit?, normal? , floor = y }
		Limp.step(b, dt)                   -> true while it still moves
		Limp.pose(b) -> pose               where its pieces are now
		Limp.flat(root, k) -> pose         on its back beside its root, for the ones there is no time to throw
		Limp.rise(from, t) -> pose         getting up: t 0 (as it lies) to 1 (standing). All as seen from the root
		Limp.lift(pose, floor)             nothing of it under the floor
		Limp.RISE                          how long that takes
		Limp.help(t) -> pose               on one knee, helping somebody up
		Limp.ray(from, way) -> hit?, normal?   what is solid that way (the only thing here that asks the engine)
]]
local Limp = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, min, max, sin, cos, pi = math.clamp, math.min, math.max, math.sin, math.cos, math.pi

Limp.PARTS = { "Torso", "Head", "R", "L", "RL", "LL" }
Limp.SIZE = { Torso = V3(2, 2, 1), Head = V3(1.2, 1.2, 1.2), R = V3(1, 2, 1), L = V3(1, 2, 1), RL = V3(1, 2, 1), LL = V3(1, 2, 1) }
-- where the pieces are on somebody who stands, from the torso
Limp.REST = { Torso = CF(0, 0, 0), Head = CF(0, 1.5, 0), R = CF(1.5, 0, 0), L = CF(-1.5, 0, 0), RL = CF(0.5, -2, 0), LL = CF(-0.5, -2, 0) }
Limp.STILL = 2.5 -- (by now it lies, whatever it was doing)
Limp.RISE = 1.25
Limp.HIGH = 3 -- a root stands this high over the floor

local STEP = 1 / 60
local GRAVITY = V3(0, -74, 0)
local THICK = 0.5 -- half of how thick a piece is
-- the torso: four weights, in its own plane
local T = { V3(-0.55, 0.55, 0), V3(0.55, 0.55, 0), V3(-0.55, -0.55, 0), V3(0.55, -0.55, 0) }
-- the others hang on it: on (where, from the torso's middle), inn (the same place, from their own), long (from
-- there to their weight), heavy; and how far they turn: fwd {back, forward}, out {in, out}, degrees
local LIMBS = {
	Head = { on = V3(0, 1, 0), inn = V3(0, -0.5, 0), long = 0.7, heavy = 1.1, r = 0.55, up = true, cone = 38 },
	R = { on = V3(1.5, 0.6, 0), inn = V3(0, 0.6, 0), long = 1.1, heavy = 0.6, r = 0.5, side = 1, fwd = { -55, 165 }, out = { -6, 84 } },
	L = { on = V3(-1.5, 0.6, 0), inn = V3(0, 0.6, 0), long = 1.1, heavy = 0.6, r = 0.5, side = -1, fwd = { -55, 165 }, out = { -6, 84 } },
	RL = { on = V3(0.5, -1.1, 0), inn = V3(0, 0.9, 0), long = 1.4, heavy = 1, r = 0.5, side = 1, fwd = { -32, 92 }, out = { -1, 36 } },
	LL = { on = V3(-0.5, -1.1, 0), inn = V3(0, 0.9, 0), long = 1.4, heavy = 1, r = 0.5, side = -1, fwd = { -32, 92 }, out = { -1, 36 } },
}
local ORDER = { "Head", "R", "L", "RL", "LL" }
Limp.LIMBS = LIMBS
-- how much of each of the torso's weights a place on it is
for _, l in LIMBS do
	local x, y = l.on.X / 1.1 + 0.5, l.on.Y / 1.1 + 0.5 -- (0 to 1 from left to right, from low to high; past them is fine)
	l.w = { (1 - x) * y, x * y, (1 - x) * (1 - y), x * (1 - y) }
	local s = 0
	for _, w in l.w do
		s += w * w
	end
	l.sum = s
	l.rest = if l.up then V3(0, 1, 0) else V3(0, -1, 0)
end
local PAIRS = {}
for i = 1, 4 do
	for k = i + 1, 4 do
		table.insert(PAIRS, { i, k, (T[i] - T[k]).Magnitude })
	end
end

local function unit(v: Vector3, or_: Vector3): Vector3
	local m = v.Magnitude
	return if m > 1e-4 then v / m else or_
end
-- the shortest turn that brings a onto b
local function turn(a: Vector3, b: Vector3): CFrame
	local d = clamp(a:Dot(b), -1, 1)
	if d > 0.9999 then
		return CF(0, 0, 0)
	end
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-4 then
		axis = if math.abs(a.X) < 0.9 then a:Cross(V3(1, 0, 0)) else a:Cross(V3(0, 0, 1))
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(d))
end
Limp.turn = turn

function Limp.new(pose: any, o: any): any
	local torso = pose.Torso
	local b: any = {
		x = {}, px = {}, wall = {}, floorAt = {}, t = 0, owed = 0, quiet = 0, moving = true,
		goal = o.goal, ray = o.ray, floor = o.floor or (torso.Position.Y - Limp.HIGH), names = ORDER,
	}
	local v = o.velocity or V3(0, 0, 0)
	local push = o.push or V3(0, 0, 0)
	-- (whoever stands straight needs a nudge or they balance: over the way they were hit, else backward)
	local nudge = push
	if V3(push.X, 0, push.Z).Magnitude < 3 then
		local back = torso.LookVector * -1
		nudge = V3(push.X, 0, push.Z) + unit(V3(back.X, 0, back.Z), V3(0, 0, 1)) * 4 + V3(0, max(0, push.Y), 0)
	end
	local function put(i: any, at: Vector3, vel: Vector3)
		b.x[i], b.px[i] = at, at - vel * STEP
		b.floorAt[i] = b.floor
	end
	-- (the blow takes the upper body more than the legs: they go over, not along)
	for i, p in T do
		put(i, torso * p, v + nudge * (if i <= 2 then 1.15 else 0.8))
	end
	for name, l in LIMBS do
		local cf = pose[name] or torso * Limp.REST[name]
		local on = torso * l.on
		local way = unit(if l.up then cf.UpVector else cf.UpVector * -1, l.rest)
		put(name, on + way * l.long, v + nudge * (if l.up then 1.25 elseif l.long > 1.2 then 0.45 else 0.95))
	end
	-- (which way the top of it goes over, while it still stands: a blow from the side turns nobody's knees)
	local to = V3(nudge.X, 0, nudge.Z)
	local face = V3(torso.LookVector.X, 0, torso.LookVector.Z)
	b.over = unit(to, V3(0, 0, 1))
	if math.abs(b.over:Dot(unit(face, V3(0, 0, -1)))) < 0.5 then
		b.over = unit(b.over * 0.6 - unit(face, V3(0, 0, -1)), b.over)
	end
	return b
end

local function frame(b: any): CFrame
	local x = b.x
	local right = unit((x[2] - x[1]) + (x[4] - x[3]), V3(1, 0, 0))
	local up = (x[1] + x[2]) - (x[3] + x[4])
	up = unit(up - right * up:Dot(right), if math.abs(right.Y) < 0.9 then V3(0, 1, 0) else V3(0, 0, 1))
	return CFrame.fromMatrix((x[1] + x[2] + x[3] + x[4]) / 4, right, up, right:Cross(up))
end
local function placeOn(x: any, l: any): Vector3
	local w = l.w
	return x[1] * w[1] + x[2] * w[2] + x[3] * w[3] + x[4] * w[4]
end
-- a way within what the joint allows, as seen from the torso
local function allowed(l: any, d: Vector3): Vector3
	if l.up then
		local far = math.acos(clamp(d.Y, -1, 1))
		local most = math.rad(l.cone)
		if far <= most then
			return d
		end
		local flat = unit(V3(d.X, 0, d.Z), V3(0, 0, 1))
		return V3(flat.X * sin(most), cos(most), flat.Z * sin(most))
	end
	local out = math.asin(clamp(d.X * l.side, -1, 1))
	local fwd = if d.Z * d.Z + d.Y * d.Y < 1e-6 then 0 else math.atan2(-d.Z, -d.Y)
	local o2 = clamp(out, math.rad(l.out[1]), math.rad(l.out[2]))
	local lo, hi = math.rad(l.fwd[1]), math.rad(l.fwd[2])
	-- (past straight up is the far end of the way it came)
	if fwd < lo and fwd < lo - (pi * 2 - (hi - lo)) / 2 then
		fwd += pi * 2
	end
	local f2 = clamp(fwd, lo, hi)
	if o2 == out and f2 == fwd then
		return d
	end
	return V3(sin(o2) * l.side, -cos(o2) * cos(f2), -cos(o2) * sin(f2))
end
Limp.allowed = allowed

-- the ground under each piece and the wall beside it, looked for ten times a second (at first twice that)
local function look(b: any)
	local ray = b.ray
	if not ray then
		return
	end
	local mid = (b.x[1] + b.x[2] + b.x[3] + b.x[4]) / 4
	-- the wall they fly at: it stops every piece of them
	local go = b.x[1] - b.px[1]
	go = V3(go.X, 0, go.Z) / STEP
	if b.goal and (b.lookN or 0) % 2 == 1 then
		go = V3(b.goal.X - mid.X, 0, b.goal.Z - mid.Z) * 8 -- (or are drawn to)
	end
	b.lookN = (b.lookN or 0) + 1
	if go.Magnitude > 4 then
		local at, m = ray(mid, go.Unit * (go.Magnitude * 0.12 + 2.4))
		if at and m and math.abs(m.Y) < 0.5 then
			b.front = { at, m }
		end
	end
	local function one(i: any)
		local p = b.x[i]
		-- (from no higher than the middle of the body: a low roof is no floor)
		local from = V3(p.X, max(p.Y, min(mid.Y, p.Y + 1.2)) + 0.3, p.Z)
		local hit, n = ray(from, V3(0, -14, 0))
		if hit and (not n or n.Y > 0.35) then
			b.floorAt[i] = hit.Y
		elseif not hit then
			b.floorAt[i] = b.floor -- (nothing there: it hangs over an edge; the server's word on how low it may lie)
		end
		b.wall[i] = nil
		local off = V3(p.X - mid.X, 0, p.Z - mid.Z)
		if off.Magnitude > 0.2 then
			local at, m = ray(mid, off + off.Unit * 0.5)
			if at and m and math.abs(m.Y) < 0.5 then
				b.wall[i] = { at, m }
			end
		end
	end
	for i = 1, 4 do
		one(i)
	end
	for _, name in ORDER do
		one(name)
	end
end

local function tick(b: any)
	local x, px = b.x, b.px
	b.t += STEP
	if b.t >= (b.lookAt or 0) then
		b.lookAt = b.t + (if b.t < 0.5 then 0.05 else 0.1)
		look(b)
	end
	-- (the longer it lies about, the thicker the air: nobody twitches on the floor)
	local drag = if b.t < 0.9 then 0.995 elseif b.t < 1.6 then 0.96 else 0.86
	local fall = GRAVITY * (STEP * STEP)
	local touch = {}
	local mostStep = 0.9
	for i, p in x do
		local v = (p - px[i]) * drag
		if v.Magnitude > mostStep then
			v = v.Unit * mostStep
		end
		px[i] = p
		x[i] = p + v + fall
	end
	-- (nothing holds it up: the hips sink and the shoulders go over, till it lies)
	local up = ((x[1] + x[2]) - (x[3] + x[4])).Unit.Y
	if up > 0.3 and b.t < 1.6 then
		local s = b.over * (58 * up * STEP * STEP)
		x[1] += s
		x[2] += s
		x[3] -= s * 0.7
		x[4] -= s * 0.7
	end
	for _ = 1, 5 do
		for _, c in PAIRS do
			local a, d = x[c[1]], x[c[2]]
			local off = d - a
			local m = off.Magnitude
			if m > 1e-5 then
				local s = off * ((m - c[3]) / m * 0.5)
				x[c[1]] += s
				x[c[2]] -= s
			end
		end
		local cf = frame(b)
		for _, name in ORDER do
			local l = LIMBS[name]
			local on = placeOn(x, l)
			local way = unit(x[name] - on, cf:VectorToWorldSpace(l.rest))
			local own = cf:VectorToObjectSpace(way)
			local can = allowed(l, own)
			if can ~= own then
				way = cf:VectorToWorldSpace(can)
			end
			-- (what the limb is off by is shared: a light arm gives more than the body does)
			local off = on + way * l.long - x[name]
			local wl, wt = 1 / l.heavy, l.sum
			local k = wl / (wl + wt)
			x[name] += off * k
			local back = off * (-(1 - k) / l.sum)
			local w = l.w
			for i = 1, 4 do
				x[i] += back * w[i]
			end
		end
		for i, p in x do
			local r = if LIMBS[i] then LIMBS[i].r else THICK
			local low = b.floorAt[i] + r
			if p.Y < low then
				x[i] = V3(p.X, low, p.Z)
				touch[i] = true
			end
			for k = 1, 2 do
				local w = if k == 1 then b.front else b.wall[i]
				if w then
					local gap = (x[i] - w[1]):Dot(w[2]) - r
					if gap < 0 then
						x[i] -= w[2] * gap
					end
				end
			end
		end
	end
	-- (the shoulders stand out past the body: they don't go into the wall either)
	-- (what stands straight up from a body that lies tips over: an arm to its own side, a leg down again)
	if b.down and up < 0.35 then
		local cf = frame(b)
		for _, name in ORDER do
			local l = LIMBS[name]
			if l.side and x[name].Y > cf.Position.Y + 0.55 then
				x[name] += (if l.long > 1.2 then cf.UpVector * -1 else cf.RightVector * l.side) * (60 * STEP * STEP)
				b.quiet = 0
			end
		end
	end
	local front = b.front
	if front then
		for _, name in ORDER do
			local gap = (placeOn(x, LIMBS[name]) - front[1]):Dot(front[2]) - THICK
			if gap < 0 then
				local s = front[2] * -gap
				for i = 1, 4 do
					x[i] += s
				end
			end
		end
	end
	local fast = 0
	for i, p in x do
		local v = p - px[i]
		if touch[i] then
			-- (it rubs, and hardly jumps back)
			px[i] = V3(p.X - v.X * 0.62, p.Y - clamp(v.Y, -0.02, 0.05) * 0.3, p.Z - v.Z * 0.62)
			b.down = b.down or b.t
		end
		fast = max(fast, v.Magnitude)
	end
	-- round where the server has it lie (whoever helps goes there)
	if b.goal then
		local mid = (x[1] + x[2] + x[3] + x[4]) / 4
		local off = V3(b.goal.X - mid.X, 0, b.goal.Z - mid.Z)
		local far = off.Magnitude
		if far > 0.35 then
			local s = off * min(if b.t < 0.5 then 0.055 else 0.09, 0.13 / far)
			for i in x do
				x[i] += s
				px[i] += s
			end
		end
	end
	b.quiet = if fast < 0.02 and b.down then b.quiet + STEP else 0
	if b.t >= Limp.STILL or (b.quiet > 0.3 and b.t > 0.8) then
		b.moving = false
	end
end

function Limp.step(b: any, dt: number): boolean
	if not b.moving then
		return false
	end
	b.owed = min(b.owed + dt, STEP * 4)
	while b.owed >= STEP and b.moving do
		b.owed -= STEP
		tick(b)
	end
	return b.moving
end

function Limp.pose(b: any): any
	local cf = frame(b)
	local out = { Torso = cf }
	local low = b.floorAt[1]
	for _, name in ORDER do
		local l = LIMBS[name]
		low = min(low, b.floorAt[name])
		local own = cf:VectorToObjectSpace(unit(b.x[name] - placeOn(b.x, l), cf:VectorToWorldSpace(l.rest)))
		out[name] = cf * (CF(l.on) * turn(l.rest, allowed(l, own)) * CF(l.inn * -1))
	end
	-- (the weights are round and the pieces have corners: the tip of one is never under the floor)
	return Limp.lift(out, low, 1.2)
end

-- every corner of a pose
function Limp.corners(pose: any): { Vector3 }
	local out = {}
	for name, size in Limp.SIZE do
		for i = -1, 1, 2 do
			for k = -1, 1, 2 do
				for j = -1, 1, 2 do
					table.insert(out, pose[name] * V3(size.X / 2 * i, size.Y / 2 * k, size.Z / 2 * j))
				end
			end
		end
	end
	return out
end
function Limp.lift(pose: any, floor: number, most: number?): any
	local low = math.huge
	for _, c in Limp.corners(pose) do
		low = min(low, c.Y)
	end
	if low < floor then
		local up = V3(0, min(floor - low, most or 4), 0)
		for name, cf in pose do
			pose[name] = cf + up
		end
	end
	return pose
end

-- (from the root: x is right, z is behind)
local function built(torso: CFrame, j: any): any
	local out = { Torso = torso }
	for _, name in ORDER do
		local l, a = LIMBS[name], j[name]
		out[name] = torso * (CF(l.on) * (a or CF(0, 0, 0)) * CF(l.inn * -1))
	end
	return out
end
function Limp.flat(s: number?): any
	local k = s or 0
	return built(CF(0, -Limp.HIGH + 0.5, 0) * A(pi / 2, 0, 0), {
		R = A(0.1, 0, 0.3 + 0.25 * k), L = A(0.05, 0, -0.55 + 0.25 * k), RL = A(0.12, 0, 0.12), LL = A(0.02, 0, -0.3 + 0.1 * k), Head = A(0, 0.5 - k, 0),
	})
end

-- GETTING UP: the knees under the body and the hands on the floor, one foot down, up
local KNEEL = built(CF(0, -1.05, 0.25) * A(-0.55, 0, 0), {
	R = A(0.75, 0, 0.12), L = A(0.85, 0, -0.12), RL = A(1.85, 0, 0.05), LL = A(-0.8, 0, -0.05), Head = A(0.15, 0, 0),
})
local FOOT = built(CF(0, -0.55, 0.05) * A(-0.35, 0, 0), {
	R = A(0.35, 0, 0.12), L = A(0.9, 0, -0.08), RL = A(1.05, 0, 0.04), LL = A(-0.15, 0, -0.04), Head = A(0.2, 0, 0),
})
local STAND = built(CF(0, 0, 0), {})
Limp.STAND = STAND
-- between two poses: the torso goes, and what hangs on it turns with it (never through the air on its own)
local function between(a: any, b: any, k: number): any
	local torso = a.Torso:Lerp(b.Torso, k)
	local out = { Torso = torso }
	for _, name in ORDER do
		out[name] = torso * a.Torso:ToObjectSpace(a[name]):Lerp(b.Torso:ToObjectSpace(b[name]), k)
	end
	-- (the hips and the shoulders stay where they are joined, whatever the turn between)
	for _, name in ORDER do
		local l = LIMBS[name]
		local off = torso * l.on - out[name] * l.inn
		out[name] += off
	end
	return out
end
local function soft(k: number): number
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
function Limp.rise(from: any, t: number): any
	local pose
	if t < 0.55 then
		pose = between(from, KNEEL, soft(t / 0.55))
	elseif t < 0.76 then
		pose = between(KNEEL, FOOT, soft((t - 0.55) / 0.21))
	else
		pose = between(FOOT, STAND, soft((t - 0.76) / 0.24))
	end
	return Limp.lift(pose, -Limp.HIGH)
end

-- ON ONE KNEE BESIDE THEM, both hands out: whoever helps somebody up. t: seconds
local HELP = { torso = CF(0, -0.95, 0.1) * A(-0.42, 0, 0), RL = A(1.75, 0, 0.05), LL = A(-0.95, 0, -0.05), Head = A(-0.2, 0, 0) }
function Limp.help(t: number): any
	local k = sin(t * 5.2) * 0.12
	return Limp.lift(built(HELP.torso, { R = A(1.35 + k, 0, -0.12), L = A(1.35 - k, 0, 0.12), RL = HELP.RL, LL = HELP.LL, Head = HELP.Head }), -Limp.HIGH)
end
Limp.between = between

-- what is solid that way, past everybody's body: -> where, its normal (both sides use the same)
local params: any = nil
function Limp.ray(from: Vector3, way: Vector3): (Vector3?, Vector3?)
	if not params then
		params = RaycastParams.new()
		pcall(function()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.RespectCanCollide = true
		end)
	end
	for _ = 1, 5 do
		local hit = workspace:Raycast(from, way, params)
		if not hit then
			return nil, nil
		end
		local m = hit.Instance and hit.Instance:FindFirstAncestorOfClass("Model")
		if not (m and m:FindFirstChildOfClass("Humanoid")) then
			return hit.Position, hit.Normal
		end
		local ok = pcall(function()
			params:AddToFilter(m)
		end)
		if not ok then
			return nil, nil
		end
	end
	return nil, nil
end

-- everything of a pose moved: into the world, or back beside its root
function Limp.to(pose: any, by: CFrame): any
	local out = {}
	for name, cf in pose do
		out[name] = by * cf
	end
	return out
end

return Limp
