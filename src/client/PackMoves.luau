--[[
	WHAT A MONSTER DOES WHEN IT ISN'T STRIKING (BitLeveling, client). client/MonsterAnim asks it once a
	frame, with everything else of the pose laid down, whatever body the monster has:

		PackMoves.pose(r, t, pose, layer)        r: MonsterAnim's own record; adds to pose

	The server says what (server/HunterLive/PackMind), on the model:
	  PackAct, PackAt   "sleep" "heap" "sit" "eat" "scrap" "guard" "still"       before it has noticed anybody
	                    "shout" "start"                                         it has: the first one calls
	                    "beat" "jeer" "limp" "cower" "bolt"                     it comes, it mocks, it is badly hurt, it loses heart
	                    "sign"                                                  the leader points at you: those who wait come
	                    "paw" "hum" "horn"                                      what it is about to do (server/HunterLive/PackWays)
	                    "stuck" "dizzy" "tumble" "spent" "skid"                 it missed: its weak moment
	                    "feign"                                                 it plays dead
	  PackLead          the one the others follow: a crown, its chest out, its head up
	  Feint             a counter: half a step at you, with the arm up, and back. Nothing falls
	  Eyes              whom it watches while it goes round: the body turns to them, the legs walk on

	A two-legged one, a four-legged one, a crawler, a flier, a snake, a blob and a thing that floats each do
	it their own way; nothing here moves the real body.
]]
local PackMoves: any = {}
local Players = game:GetService("Players")

local sin, clamp, max = math.sin, math.clamp, math.max
local function rx(a: number): CFrame
	return CFrame.Angles(a, 0, 0)
end
local function ry(a: number): CFrame
	return CFrame.Angles(0, a, 0)
end
local function rz(a: number): CFrame
	return CFrame.Angles(0, 0, a)
end
local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end
local function ease(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- up in a, held, down again by the end
local function hold(u: number, a: number, dur: number, b: number): number
	return ease(u / a) * (1 - ease((u - (dur - b)) / b))
end

local TWO = { biped = true, stomp = true, golem = true, centaur = true, hop = true }
local MANY = { crawler = true, hexapod = true, spider = true }

-- the whole body, off its root: laid under what hangs from the root
local function whole(r: any, pose: any, X: CFrame)
	local names = r.packTop
	if not names then
		names = {}
		for _, jt in r.top do
			for name, o in r.joints do
				if o == jt then
					table.insert(names, { name = name, jt = jt })
				end
			end
		end
		r.packTop = names
	end
	for _, q in names do
		pose[q.name] = q.jt.C0:Inverse() * X * q.jt.C0 * (pose[q.name] or CFrame.identity)
	end
end
-- every leg of it, front ones and hind ones (front: the first half of the numbers)
local function legs(r: any, pose: any, layer: any, front: CFrame, hind: CFrame, both: boolean?)
	local n = max(#r.legsR, #r.legsL)
	for k = 1, n do
		local f = if k <= n / 2 then front else hind
		if r.legsR[k] then
			layer(pose, "LegR" .. k, f)
		end
		if r.legsL[k] then
			layer(pose, "LegL" .. k, if both then f:Inverse() else f)
		end
	end
end

-- ══ EACH THING IT DOES ══ f(r, pose, layer, u, t, k): u seconds in, k how far it has gone into it (0 to 1)
local ACT: any = {}
local function down(r: any): number
	-- (from where its middle is to where it lies)
	return r.hip + r.root.Size.Y * 0.5
end
ACT.sleep = { into = 0.9, f = function(r, pose, layer, _, t, k)
	local s, g = r.size, r.gait
	local b = sin(t * 1.15 + r.seed)
	if TWO[g] then
		if r.seed % 2 > 1 or g == "golem" or g == "stomp" then
			-- (sat down where it stood, chin on its chest)
			whole(r, pose, at(0, -(r.hip * 0.82) * k, 0) * rx(-0.12 * k))
			layer(pose, "LegR", rx(1.42 * k) * rz(0.16 * k))
			layer(pose, "LegL", rx(1.36 * k) * rz(-0.2 * k))
			layer(pose, "Torso", rx((-0.3 + 0.04 * b) * k))
			layer(pose, "Head", rx((-0.55 + 0.07 * b) * k) * rz(0.22 * k))
			layer(pose, "ArmR", rx(0.62 * k))
			layer(pose, "ArmL", rx(0.55 * k))
		else
			-- (flat on its back, one arm over its eyes)
			whole(r, pose, at(0, -(down(r) - r.root.Size.Z * 0.62 - 0.03 * s * b) * k, 0) * rx(1.5 * k))
			layer(pose, "ArmR", rx(2.7 * k) * rz(-0.5 * k))
			layer(pose, "ArmL", rx(0.1 * k) * rz(-0.35 * k))
			layer(pose, "LegR", rz(0.16 * k))
			layer(pose, "LegL", rx(0.5 * k))
			layer(pose, "Torso", rx(0.05 * b * k))
		end
	elseif g == "quad" then
		whole(r, pose, at(0, (-r.hip * 0.66 + 0.03 * s * b) * k, 0) * rz(0.1 * k))
		legs(r, pose, layer, rx(1.25 * k), rx(1.05 * k))
		layer(pose, "Neck", rx(-0.42 * k) * ry(0.4 * k))
		layer(pose, "Head", rx((-0.42 + 0.03 * b) * k) * ry(0.5 * k))
		layer(pose, "Tail", ry(0.9 * k))
		layer(pose, "Tail2", ry(0.7 * k))
	elseif MANY[g] then
		whole(r, pose, at(0, (-r.hip * 0.6 + 0.02 * s * b) * k, 0))
		for i = 1, 8 do
			if r.legsR[i] then
				layer(pose, "LegR" .. i, rz(0.42 * k))
			end
			if r.legsL[i] then
				layer(pose, "LegL" .. i, rz(-0.42 * k))
			end
		end
		layer(pose, "Head", rx(-0.3 * k))
		layer(pose, "Tail", rx(-0.5 * k))
	elseif g == "flyer" then
		-- (down on the ground, folded)
		whole(r, pose, at(0, (-r.hip * 0.84 + 0.03 * s * b) * k, 0))
		layer(pose, "WingR", rz(-1.05 * k) * ry(0.7 * k))
		layer(pose, "WingL", rz(1.05 * k) * ry(-0.7 * k))
		layer(pose, "Head", rx(-0.6 * k) * ry(0.7 * k))
		layer(pose, "Neck", rx(-0.4 * k))
	elseif g == "slither" or g == "serpent" then
		layer(pose, "Neck", rx((-0.62 + 0.03 * b) * k))
		layer(pose, "Head", rx(-0.42 * k) * ry(0.5 * k))
		layer(pose, "Torso", rx(-0.7 * k))
		for i = 1, 8 do
			layer(pose, "Seg" .. i, ry(0.24 * k))
		end
	else
		whole(r, pose, at(0, (-r.hip * 0.55 + 0.05 * s * b) * k, 0) * rz(0.12 * k))
		layer(pose, "Head", rx(-0.5 * k))
	end
end }
-- (bones in a heap, a thing let fall: it gets up when you come)
ACT.heap = { into = 0.7, f = function(r, pose, layer, _, t, k)
	if TWO[r.gait] and r.gait ~= "centaur" then
		whole(r, pose, at(0, -(down(r) - r.root.Size.Z * 0.6) * k, 0) * ry(0.5 * k) * rx(-1.46 * k))
		layer(pose, "LegR", rx(0.35 * k) * rz(0.5 * k))
		layer(pose, "LegL", rx(-0.2 * k) * rz(-0.6 * k))
		layer(pose, "ArmR", rx(2.3 * k) * rz(0.7 * k))
		layer(pose, "ArmL", rx(-0.4 * k) * rz(-1.1 * k))
		layer(pose, "Head", ry(1.1 * k))
	else
		ACT.sleep.f(r, pose, layer, 0, t, k)
	end
end }
ACT.sit = { into = 0.6, f = function(r, pose, layer, _, t, k)
	if TWO[r.gait] and r.gait ~= "centaur" then
		whole(r, pose, at(0, -r.hip * 0.8 * k, 0))
		layer(pose, "LegR", rx(1.45 * k) * rz(0.2 * k))
		layer(pose, "LegL", rx(1.3 * k) * rz(-0.2 * k))
		layer(pose, "ArmR", rx(0.8 * k))
		layer(pose, "Head", ry(0.6 * sin(t * 0.55 + r.seed) * k))
	else
		ACT.sleep.f(r, pose, layer, 0, t, k)
	end
end }
ACT.eat = { into = 0.5, f = function(r, pose, layer, _, t, k)
	local g: string = r.gait
	local tear = sin(t * 5.4 + r.seed)
	local pull = max(0, sin(t * 1.3 + r.seed)) ^ 3
	if TWO[g] and g ~= "centaur" then
		-- (on its hunkers over it, both hands to the mouth and down again)
		whole(r, pose, at(0, -r.hip * 0.5 * k, 0) * rx(-0.3 * k))
		layer(pose, "LegR", rx(1.0 * k) * rz(0.3 * k))
		layer(pose, "LegL", rx(1.0 * k) * rz(-0.3 * k))
		layer(pose, "ArmR", rx((1.25 + 0.75 * pull + 0.08 * tear) * k) * rz(-0.3 * k))
		layer(pose, "ArmL", rx((1.3 + 0.6 * pull - 0.08 * tear) * k) * rz(0.3 * k))
		layer(pose, "Head", rx((-0.4 + 0.3 * pull + 0.07 * tear) * k))
		layer(pose, "Jaw", rx(0.3 * max(0, tear) * k))
	else
		-- (nose down in it, and a wrench to one side)
		layer(pose, "Body", rx(-0.16 * k))
		layer(pose, "Neck", rx((-0.55 + 0.1 * tear) * k) * ry(0.3 * pull * k))
		layer(pose, "Head", rx((-0.5 + 0.12 * tear) * k) * rz(0.35 * pull * k))
		layer(pose, "Jaw", rx(0.45 * max(0, tear) * k))
		layer(pose, "MandR", ry(0.4 * tear * k))
		layer(pose, "MandL", ry(-0.4 * tear * k))
		if g == "quad" then
			local n = #r.legsR
			for i = 1, math.floor(n / 2) do
				layer(pose, "LegR" .. i, rx(0.3 * k))
				layer(pose, "LegL" .. i, rx(-0.25 * k))
			end
		end
	end
end }
-- (a quarrel: one shoves, the other gives way and shoves back; the clock is the server's, so they take turns)
ACT.scrap = { into = 0.4, f = function(r, pose, layer, _, _, k)
	local now = workspace:GetServerTimeNow()
	local n = now * 0.9
	local mine = (math.floor(n) + (if r.root.CFrame.LookVector.X + r.root.CFrame.LookVector.Z * 0.37 > 0 then 1 else 0)) % 2 == 0
	local q = n - math.floor(n)
	local hit = hold(q, 0.22, 0.7, 0.3) * k
	local s = r.size
	if mine then
		whole(r, pose, at(0, 0.05 * s * hit, -0.42 * s * hit) * rx(-0.16 * hit))
		layer(pose, "ArmR", rx(1.6 * hit))
		layer(pose, "ArmL", rx(1.4 * hit))
		layer(pose, "Head", rx(0.25 * hit))
		layer(pose, "Jaw", rx(0.6 * hit))
		layer(pose, "WingR", rz(0.7 * hit))
		layer(pose, "WingL", rz(-0.7 * hit))
	else
		whole(r, pose, at(0, 0, 0.34 * s * hit) * rx(0.14 * hit))
		layer(pose, "Head", ry(0.5 * hit) * rx(-0.2 * hit))
		layer(pose, "ArmR", rx(0.5 * hit) * rz(0.5 * hit))
		layer(pose, "ArmL", rx(0.5 * hit) * rz(-0.5 * hit))
	end
end }
-- (a post kept: upright, the head going slowly from one side to the other)
ACT.guard = { into = 0.6, f = function(r, pose, layer, _, t, k)
	local q = clamp(sin(t * 0.55 + r.seed) * 1.8, -1, 1)
	layer(pose, "Torso", rx(0.05 * k) * ry(0.18 * q * k))
	layer(pose, "Head", ry(0.75 * q * k))
	layer(pose, "Neck", ry(0.3 * q * k) * rx(0.12 * k))
	if TWO[r.gait] and r.atk ~= "shoot" then
		layer(pose, "ArmR", rx(0.42 * k) * rz(-0.2 * k))
	end
end }
-- (not a breath: a tree, a statue, a chest. It undoes what the idle laid down, nearly all of it)
ACT.still = { into = 0.4, f = function(r, pose, _, _, _, k)
	for name, cf in pose do
		pose[name] = cf:Lerp(CFrame.identity, 0.94 * k)
	end
	if r.gait == "golem" or r.gait == "stomp" then
		whole(r, pose, at(0, -r.hip * 0.3 * k, 0) * rx(-0.2 * k))
		pose.LegR = rx(0.7 * k) * (pose.LegR or CFrame.identity)
		pose.LegL = rx(0.7 * k) * (pose.LegL or CFrame.identity)
		pose.Head = rx(-0.4 * k) * (pose.Head or CFrame.identity)
	end
end }

-- once, and over
ACT.shout = { dur = 0.95, f = function(r, pose, layer, u, t)
	local k = hold(u, 0.16, 0.95, 0.3)
	local shake = sin(t * 44) * 0.05 * k
	local s = r.size
	whole(r, pose, at(0, 0.12 * s * k, 0) * rx(0.16 * k))
	layer(pose, "Head", rx(0.62 * k + shake))
	layer(pose, "Neck", rx(0.4 * k))
	layer(pose, "Jaw", rx(1.0 * k))
	layer(pose, "Jaw2", rx(0.9 * k))
	layer(pose, "Jaw3", rx(0.9 * k))
	layer(pose, "ArmR", rx(-0.5 * k) * rz(0.95 * k))
	layer(pose, "ArmL", rx(-0.5 * k) * rz(-0.95 * k))
	layer(pose, "WingR", rz(0.9 * k))
	layer(pose, "WingL", rz(-0.9 * k))
	layer(pose, "MandR", ry(0.8 * k))
	layer(pose, "MandL", ry(-0.8 * k))
	layer(pose, "Tail", rx(0.5 * k))
	layer(pose, "Lid", rx(0.8 * k))
end }
ACT.start = { dur = 0.5, f = function(r, pose, layer, u, _)
	local k = hold(u, 0.07, 0.5, 0.32)
	whole(r, pose, at(0, 0.34 * r.size * sin(clamp(u / 0.26, 0, 1) * math.pi), 0.14 * r.size * k))
	layer(pose, "Head", rx(0.35 * k))
	layer(pose, "Neck", rx(0.35 * k))
	layer(pose, "ArmR", rx(0.9 * k) * rz(0.4 * k))
	layer(pose, "ArmL", rx(0.9 * k) * rz(-0.4 * k))
	layer(pose, "WingR", rz(0.6 * k))
	layer(pose, "WingL", rz(-0.6 * k))
end }
ACT.beat = { dur = 0.95, f = function(r, pose, layer, u, _)
	local k = hold(u, 0.12, 0.95, 0.25)
	local q = sin(u * 21)
	layer(pose, "ArmR", rx((1.35 + 0.35 * max(0, q)) * k) * rz(-0.75 * k))
	layer(pose, "ArmL", rx((1.35 + 0.35 * max(0, -q)) * k) * rz(0.75 * k))
	layer(pose, "Torso", rx(0.12 * k) * ry(0.1 * q * k))
	layer(pose, "Head", rx(0.3 * k))
	layer(pose, "Jaw", rx(0.6 * k))
	if not r.joints.ArmR then
		-- (no arms to beat with: it stamps)
		whole(r, pose, at(0, 0.14 * r.size * max(0, q) * k, 0) * rx(0.1 * k))
	end
end }
ACT.jeer = { dur = 1.2, f = function(r, pose, layer, u, _)
	local k = hold(u, 0.12, 1.2, 0.25)
	local hop = math.abs(sin(u * 11))
	local w = sin(u * 11)
	whole(r, pose, at(0.14 * r.size * w * k, 0.3 * r.size * hop * k, 0) * rz(-0.1 * w * k))
	layer(pose, "ArmR", rx((2.6 + 0.3 * w) * k) * rz(0.45 * k))
	layer(pose, "ArmL", rx((2.6 - 0.3 * w) * k) * rz(-0.45 * k))
	layer(pose, "Head", rz(0.34 * w * k) * rx(0.16 * k))
	layer(pose, "Jaw", rx(0.7 * hop * k))
	layer(pose, "LegR", rx(0.5 * hop * k))
	layer(pose, "LegL", rx(-0.4 * hop * k))
end }
ACT.cower = { dur = 3.2, f = function(r, pose, layer, u, t)
	local k = hold(u, 0.18, 3.2, 0.4)
	local shiver = sin(t * 37) * 0.035 * k
	whole(r, pose, at(shiver * r.size, -r.hip * 0.3 * k, 0.12 * r.size * k) * rx(-0.24 * k))
	layer(pose, "ArmR", rx(2.35 * k + shiver) * rz(-0.45 * k))
	layer(pose, "ArmL", rx(2.35 * k - shiver) * rz(0.45 * k))
	layer(pose, "Head", rx(-0.55 * k) * ry(shiver * 2))
	layer(pose, "Neck", rx(-0.5 * k))
	layer(pose, "LegR", rx(0.55 * k))
	layer(pose, "LegL", rx(0.45 * k))
	layer(pose, "Tail", rx(-0.7 * k))
	layer(pose, "WingR", rz(-0.8 * k))
	layer(pose, "WingL", rz(0.8 * k))
end }
-- (badly hurt, it falls back to the others: bent over, a hand to its side, one leg behind the other)
ACT.limp = { dur = 2.7, f = function(r, pose, layer, u, t)
	local k = hold(u, 0.15, 2.7, 0.35)
	local w = math.abs(sin(t * 4.6 + r.seed))
	whole(r, pose, at(0, (-0.12 - 0.14 * w) * r.size * k, 0) * rz(0.13 * k) * rx(-0.1 * k))
	layer(pose, "Torso", rx(-0.38 * k) * rz(0.12 * k))
	layer(pose, "Head", rx(-0.3 * k))
	layer(pose, "Neck", rx(-0.4 * k))
	layer(pose, "ArmR", rx(0.75 * k) * rz(-0.85 * k))
	layer(pose, "ArmL", rx(-0.2 * k))
	layer(pose, "LegL", rx(-0.35 * k * w))
	layer(pose, "Tail", rx(-0.7 * k))
	layer(pose, "WingR", rz(-0.7 * k))
end }
ACT.bolt = { dur = 5, f = function(r, pose, layer, u, t)
	local k = hold(u, 0.2, 5, 0.6)
	local w = sin(t * 15 + r.seed)
	layer(pose, "Torso", rx(-0.3 * k))
	layer(pose, "ArmR", rx((2.5 + 0.35 * w) * k) * rz(0.4 * k))
	layer(pose, "ArmL", rx((2.5 - 0.35 * w) * k) * rz(-0.4 * k))
	layer(pose, "Head", ry(0.45 * w * k))
	layer(pose, "Tail", rx(-0.6 * k))
	layer(pose, "Body", rx(-0.1 * k))
end }
-- (the arm thrown out at you: go. Without an arm to point with it rears up, and comes down)
ACT.sign = { dur = 0.85, f = function(r, pose, layer, u, _)
	local k = hold(u, 0.13, 0.85, 0.3)
	local s = r.size
	layer(pose, "Head", rx(0.3 * k))
	layer(pose, "Neck", rx(0.35 * k))
	layer(pose, "Jaw", rx(0.95 * k))
	layer(pose, "MandR", ry(0.7 * k))
	layer(pose, "MandL", ry(-0.7 * k))
	if r.joints.ArmR then
		whole(r, pose, at(0, 0.05 * s * k, -0.16 * s * k) * rx(-0.05 * k))
		layer(pose, "Torso", ry(0.3 * k) * rx(0.08 * k))
		layer(pose, "ArmR", rx(1.62 * k) * ry(-0.3 * k))
		layer(pose, "ArmL", rx(-0.45 * k) * rz(-0.55 * k))
		layer(pose, "LegR", rx(0.3 * k))
		layer(pose, "LegL", rx(-0.25 * k))
	elseif r.gait == "quad" then
		whole(r, pose, at(0, 0.34 * s * k, 0.1 * s * k) * rx(0.44 * k))
		legs(r, pose, layer, rx(0.9 * k), rx(-0.35 * k))
	else
		whole(r, pose, at(0, 0.26 * s * k, 0) * rx(0.24 * k))
		layer(pose, "WingR", rz(1.0 * k))
		layer(pose, "WingL", rz(-1.0 * k))
		layer(pose, "Torso", rx(0.3 * k))
	end
end }
-- ══ THE WAYS THEY FIGHT ══ (server/HunterLive/PackWays): what is coming, and the weak moment after it
-- (head down, and a foot that scrapes the ground)
ACT.paw = { dur = 0.85, f = function(r, pose, layer, u, _)
	local k = hold(u, 0.12, 0.85, 0.2)
	local q = max(0, sin(u * 17))
	whole(r, pose, at(0, -0.08 * r.hip * k, 0.12 * r.size * k) * rx(-0.12 * k))
	layer(pose, "Neck", rx(-0.45 * k))
	layer(pose, "Head", rx(-0.4 * k))
	if TWO[r.gait] then
		layer(pose, "Torso", rx(-0.4 * k))
		layer(pose, "ArmR", rx(-0.5 * k) * rz(0.4 * k))
		layer(pose, "ArmL", rx(-0.5 * k) * rz(-0.4 * k))
		layer(pose, "LegR", rx((0.7 - 1.5 * q) * k))
	else
		layer(pose, "LegR1", rx((0.8 - 1.7 * q) * k))
		layer(pose, "Tail", ry(0.4 * sin(u * 9) * k))
	end
end }
-- (it ran past you, and digs its heels in)
ACT.skid = { dur = 0.6, f = function(r, pose, layer, u, _)
	local k = hold(u, 0.08, 0.6, 0.25)
	whole(r, pose, at(0, -0.12 * r.hip * k, 0) * rx(0.26 * k) * rz(0.12 * k))
	legs(r, pose, layer, rx(0.6 * k), rx(0.5 * k))
	layer(pose, "LegR", rx(0.7 * k))
	layer(pose, "LegL", rx(0.3 * k))
	layer(pose, "Head", rx(0.3 * k))
end }
-- (its head in the wall: the hind end kicks and pulls)
ACT.stuck = { dur = 1.9, f = function(r, pose, layer, u, t)
	local k = hold(u, 0.06, 1.9, 0.25)
	local w = sin(t * 19)
	local pull = max(0, sin(u * 5.2))
	whole(r, pose, at(0.05 * r.size * w * k, 0.1 * r.size * pull * k, 0.16 * r.size * pull * k) * rx(-0.2 * k) * rz(0.09 * w * k))
	layer(pose, "Head", rx(0.25 * k))
	layer(pose, "Neck", rx(0.2 * k))
	if TWO[r.gait] then
		layer(pose, "Torso", rx(-0.5 * k))
		layer(pose, "ArmR", rx(1.5 * k + 0.2 * w * k) * rz(0.35 * k))
		layer(pose, "ArmL", rx(1.5 * k - 0.2 * w * k) * rz(-0.35 * k))
		layer(pose, "LegR", rx(0.6 * w * k))
		layer(pose, "LegL", rx(-0.6 * w * k))
	else
		for i = 1, 4 do
			local s = if i % 2 == 0 then w else -w
			if r.legsR[i] then
				layer(pose, "LegR" .. i, rx(0.55 * s * k))
			end
			if r.legsL[i] then
				layer(pose, "LegL" .. i, rx(-0.55 * s * k))
			end
		end
		layer(pose, "Tail", ry(0.8 * w * k))
	end
end }
-- (over it goes: a four-legged one rolls, a two-legged one lands on its backside)
ACT.tumble = { dur = 1, f = function(r, pose, layer, u, _)
	if TWO[r.gait] then
		local k = hold(u, 0.16, 1, 0.35)
		whole(r, pose, at(0, -r.hip * 0.62 * k, 0.2 * r.size * k) * rx(0.62 * k))
		layer(pose, "LegR", rx(1.25 * k) * rz(0.25 * k))
		layer(pose, "LegL", rx(1.1 * k) * rz(-0.25 * k))
		layer(pose, "ArmR", rx(-0.9 * k) * rz(0.7 * k))
		layer(pose, "ArmL", rx(-0.9 * k) * rz(-0.7 * k))
		layer(pose, "Head", rx(-0.4 * k))
	else
		local k = hold(u, 0.1, 1, 0.3)
		whole(r, pose, at(0, (-r.hip * 0.45 + 0.35 * r.size * sin(clamp(u / 0.6, 0, 1) * math.pi)) * k, 0) * rz(math.pi * 2 * ease(u / 0.7)))
		legs(r, pose, layer, rx(0.9 * k), rx(0.7 * k), true)
		layer(pose, "Neck", rx(-0.5 * k))
	end
end }
ACT.dizzy = { dur = 1.5, f = function(r, pose, layer, u, t)
	local k = hold(u, 0.15, 1.5, 0.3)
	local a, b = sin(t * 4.6), math.cos(t * 4.6)
	whole(r, pose, at(0.12 * r.size * a * k, -0.12 * r.hip * k, 0) * rz(0.15 * a * k) * rx(0.08 * b * k))
	layer(pose, "Head", rx(0.3 * b * k) * rz(0.38 * a * k))
	layer(pose, "Neck", rx(0.2 * b * k) * rz(0.2 * a * k))
	layer(pose, "Torso", rz(0.12 * a * k))
	layer(pose, "ArmR", rx(0.2 * k) * rz(0.5 * k))
	layer(pose, "ArmL", rx(0.2 * k) * rz(-0.5 * k))
	layer(pose, "WingR", rz(-0.6 * k))
	layer(pose, "WingL", rz(0.6 * k))
end }
-- (out of breath, its hands on its knees)
ACT.spent = { dur = 1.25, f = function(r, pose, layer, u, t)
	local k = hold(u, 0.15, 1.25, 0.3)
	local b = sin(t * 8.5)
	whole(r, pose, at(0, (-0.1 * r.hip + 0.04 * r.size * b) * k, 0))
	layer(pose, "Torso", rx((-0.62 + 0.07 * b) * k))
	layer(pose, "Body", rx((-0.1 + 0.03 * b) * k))
	layer(pose, "Neck", rx(-0.4 * k))
	layer(pose, "Head", rx((-0.3 + 0.12 * b) * k))
	layer(pose, "Jaw", rx(0.5 * k))
	layer(pose, "ArmR", rx(0.95 * k) * rz(0.12 * k))
	layer(pose, "ArmL", rx(0.95 * k) * rz(-0.12 * k))
end }
-- (all of them at once: they shake where they are, and rise)
ACT.hum = { dur = 1.8, f = function(r, pose, layer, u, t)
	local k = hold(u, 0.3, 1.8, 0.15)
	local w = sin(t * 58)
	whole(r, pose, at(0.045 * r.size * w * k, (0.12 + 0.1 * sin(t * 7 + r.seed)) * r.size * k, 0) * rx(0.12 * k))
	layer(pose, "WingR", rz((0.45 + 0.4 * w) * k))
	layer(pose, "WingL", rz((-0.45 - 0.4 * w) * k))
	layer(pose, "Head", rx(0.25 * k))
	layer(pose, "Jaw", rx(0.5 * k))
	layer(pose, "ArmR", rx(1.3 * k) * rz((0.3 + 0.08 * w) * k))
	layer(pose, "ArmL", rx(1.3 * k) * rz((-0.3 - 0.08 * w) * k))
	layer(pose, "Tail", rx(0.5 * k) * ry(0.15 * w * k))
end }
-- (dead on the floor, and now and then a finger that twitches; at the end it gets up)
ACT.feign = { dur = 3.2, f = function(r, pose, layer, u, t)
	local k = ease(u / 0.3) * (1 - ease((u - 2.7) / 0.5))
	local jerk = max(0, sin(u * 3.1 - 1.2)) ^ 14
	if TWO[r.gait] and r.gait ~= "centaur" then
		ACT.heap.f(r, pose, layer, u, t, k)
		layer(pose, "ArmR", rx(0.5 * jerk * k))
	else
		whole(r, pose, at(0, -r.hip * 0.62 * k, 0) * rz(1.45 * k))
		legs(r, pose, layer, rx(0.3 * k), rx(-0.25 * k), true)
		layer(pose, "Head", rx(0.3 * k))
		layer(pose, "Tail", ry(0.3 * jerk * k))
	end
	layer(pose, "Head", ry(0.45 * jerk * k))
	layer(pose, "Jaw", rx(0.4 * k))
end }
-- (the horn at its lips, its chest filling: three long breaths)
ACT.horn = { dur = 2.05, f = function(r, pose, layer, u, _)
	local k = hold(u, 0.2, 2.05, 0.25)
	local b = math.abs(sin(u * 4.8))
	whole(r, pose, at(0, 0.05 * r.size * b * k, 0) * rx((0.06 + 0.06 * b) * k))
	layer(pose, "Torso", rx((0.12 + 0.1 * b) * k))
	layer(pose, "Head", rx((0.3 + 0.12 * b) * k))
	layer(pose, "Neck", rx(0.2 * k))
	layer(pose, "ArmR", rx(2.05 * k) * rz(-0.62 * k))
	layer(pose, "ArmL", rx(0.5 * k) * rz(-0.35 * k))
end }
-- WHAT SEVERAL OF THEM DO TOGETHER (server/HunterLive/PackWays2)
-- (a bow, a sling, a staff: aimed high, held, and let go at 1.05)
ACT.draw = { dur = 1.6, f = function(r, pose, layer, u, t)
	local k = hold(u, 0.3, 1.6, 0.35)
	local off = clamp((u - 1.05) / 0.12, 0, 1)
	local pull = ease(u / 0.85) * (1 - off)
	whole(r, pose, at(0, -0.06 * r.hip * k, 0.1 * r.size * pull) * rx((0.16 + 0.1 * pull) * k))
	layer(pose, "ArmL", rx((2.15 + 0.25 * off) * k) * rz(0.1 * k))
	layer(pose, "ArmR", rx((1.9 - 0.9 * off) * k) * rz(-0.55 * pull))
	layer(pose, "Torso", ry(-0.35 * pull))
	layer(pose, "Head", rx(0.42 * k) * ry(0.3 * pull))
	layer(pose, "Neck", rx(0.3 * k))
	layer(pose, "Jaw", rx(0.5 * off * k))
	layer(pose, "Tail", rx(0.5 * k + sin(t * 20) * 0.05 * pull))
	layer(pose, "WingR", rz(0.6 * k))
	layer(pose, "WingL", rz(-0.6 * k))
end }
-- (nothing on the string: it bends down and fumbles for the next one)
ACT.reload = { dur = 1.4, f = function(r, pose, layer, u, _)
	local k = hold(u, 0.18, 1.4, 0.25)
	local w = sin(u * 13)
	whole(r, pose, at(0, -0.2 * r.hip * k, 0))
	layer(pose, "Torso", rx(-0.5 * k) * ry(0.3 * k))
	layer(pose, "Head", rx(-0.45 * k) * ry(0.12 * w * k))
	layer(pose, "Neck", rx(-0.4 * k))
	layer(pose, "ArmR", rx((0.6 + 0.35 * w) * k) * rz(0.2 * k))
	layer(pose, "ArmL", rx((1.0 - 0.2 * w) * k) * rz(-0.35 * k))
	layer(pose, "LegR", rx(0.35 * k))
	layer(pose, "LegL", rx(-0.25 * k))
	layer(pose, "WingR", rz(-0.6 * k))
	layer(pose, "WingL", rz(0.6 * k))
end }
-- (one end of the line in both hands, leaning back against it)
ACT.hold = { dur = 6, f = function(r, pose, layer, u, t)
	local k = ease(u / 0.25)
	local taut = ease((u - 0.9) / 0.3)
	local w = sin(t * 31) * 0.03 * taut
	whole(r, pose, at(w * r.size, 0, 0) * rz(w))
	layer(pose, "ArmR", rx((1.25 + w) * k) * rz(-0.5 * taut * k))
	layer(pose, "ArmL", rx((1.25 - w) * k) * rz(0.5 * taut * k))
	layer(pose, "Torso", rx(0.12 * taut * k))
	layer(pose, "Head", rx(0.2 * k))
	layer(pose, "Jaw", rx(0.45 * taut * k))
	layer(pose, "Tail", rx(0.8 * taut * k))
	if r.legsR[1] then
		layer(pose, "LegR1", rz(0.8 * taut * k))
		layer(pose, "LegL1", rz(-0.8 * taut * k))
	end
end }
-- (the chest fills, the head goes back; then it comes down and goes from one side to the other)
ACT.inhale = { dur = 2, f = function(r, pose, layer, u, t)
	local side = r.model:GetAttribute("BreathSide") or 1
	local fill = ease(u / 0.7) * (1 - ease((u - 0.8) / 0.12))
	local out = ease((u - 0.8) / 0.12) * (1 - ease((u - 1.75) / 0.25))
	local yaw = (1 - 2 * clamp((u - 0.85) / 0.85, 0, 1)) * -0.35 * side
	local w = sin(t * 47) * 0.03 * out
	whole(r, pose, at(0, 0.1 * r.size * fill, 0.22 * r.size * fill - 0.2 * r.size * out) * rx(0.2 * fill - 0.1 * out))
	layer(pose, "Torso", rx(0.3 * fill - 0.15 * out))
	layer(pose, "Body", rx(0.1 * fill))
	layer(pose, "Neck", rx(0.7 * fill - 0.3 * out + w) * ry(yaw * out))
	layer(pose, "Head", rx(0.5 * fill - 0.12 * out + w) * ry(yaw * out))
	layer(pose, "Jaw", rx(0.15 * fill + 1.1 * out))
	layer(pose, "ArmR", rx(-0.6 * (fill + out)) * rz(0.5 * (fill + out)))
	layer(pose, "ArmL", rx(-0.6 * (fill + out)) * rz(-0.5 * (fill + out)))
	layer(pose, "WingR", rz(0.9 * fill + 0.5 * out))
	layer(pose, "WingL", rz(-0.9 * fill - 0.5 * out))
	layer(pose, "Tail", rx(0.4 * fill))
end }
-- (hop, hop, HOP: squashed before each, stretched on the way up)
ACT.hop = { dur = 1.8, f = function(r, pose, layer, u, _)
	local from, long, high = 0, 0.5, 1.5
	if u >= 1 then
		from, long, high = 1, 0.75, 5.5
	elseif u >= 0.5 then
		from, high = 0.5, 2.2
	end
	local q = clamp((u - from) / long, 0, 1)
	local air = clamp((q - 0.12) / 0.88, 0, 1)
	local y = 4 * air * (1 - air)
	local squat = if q < 0.12 then sin(q / 0.12 * math.pi) else 0
	local over = 1 - ease((u - 1.75) / 0.05)
	whole(r, pose, at(0, (high * r.size * y - 0.4 * r.hip * squat) * over, 0) * rx((0.24 - 0.48 * air) * math.min(1, y * 2) * over))
	layer(pose, "ArmR", rx(0.5 * y * over) * rz(1.1 * y * over))
	layer(pose, "ArmL", rx(0.5 * y * over) * rz(-1.1 * y * over))
	layer(pose, "LegR", rx((0.9 * squat - 0.5 * y) * over))
	layer(pose, "LegL", rx((0.9 * squat - 0.3 * y) * over))
	layer(pose, "Head", rx(0.3 * y * over))
	layer(pose, "Jaw", rx(0.7 * y * over))
	legs(r, pose, layer, rx(0.5 * y * over), rx(-0.4 * y * over))
end }
-- (it came down on nothing: flat on its front, everything spread)
ACT.flat = { dur = 1.4, f = function(r, pose, layer, u, t)
	local k = hold(u, 0.08, 1.4, 0.35)
	local w = sin(t * 9) * 0.1
	whole(r, pose, at(0, -r.hip * (if TWO[r.gait] or r.legsR[1] then 0.8 else 0.36) * k, 0) * rx(-0.16 * k))
	layer(pose, "ArmR", rx(1.4 * k) * rz((1.2 + w) * k))
	layer(pose, "ArmL", rx(1.4 * k) * rz((-1.2 + w) * k))
	layer(pose, "LegR", rx(-0.9 * k) * rz(0.5 * k))
	layer(pose, "LegL", rx(-0.9 * k) * rz(-0.5 * k))
	layer(pose, "Head", rx(-0.2 * k) * ry(w * 2 * k))
	legs(r, pose, layer, rz(0.7 * k), rz(0.7 * k), true)
	layer(pose, "WingR", rz(-0.8 * k))
	layer(pose, "WingL", rz(0.8 * k))
end }
PackMoves.ACT = ACT

-- THE CROWN: over the head of the one the others follow (server/HunterLive/PackMind). Five points of old gold
-- and one red stone, a little askew, the same from every side; it goes where the head goes
-- (how a part sits when nothing moves it, off the root: many a head is built lying on its side)
local function atRest(r: any, part: any): CFrame
	local cf, on = CFrame.identity, part
	for _ = 1, 8 do
		if on == r.root then
			return cf
		end
		local jt = nil
		for _, j in r.joints do
			if j.Part1 == on then
				jt = j
				break
			end
		end
		if not jt then
			break
		end
		cf = jt.C0 * jt.C1:Inverse() * cf
		on = jt.Part0
	end
	return r.root.CFrame:ToObjectSpace(part.CFrame)
end
function PackMoves.crown(r: any): boolean
	local joint = r.joints.Head or r.joints.Torso or r.joints.Body
	local host = joint and joint.Part1 or r.root
	if not host then
		return false
	end
	if host:FindFirstChild("PackCrown") then
		return true
	end
	-- (its box as it stands: across, high, deep)
	local turned = atRest(r, host).Rotation
	local X, Y, Z = turned.XVector, turned.YVector, turned.ZVector
	local h = host.Size
	local size = Vector3.new(
		math.abs(X.X) * h.X + math.abs(Y.X) * h.Y + math.abs(Z.X) * h.Z,
		math.abs(X.Y) * h.X + math.abs(Y.Y) * h.Y + math.abs(Z.Y) * h.Z,
		math.abs(X.Z) * h.X + math.abs(Y.Z) * h.Y + math.abs(Z.Z) * h.Z
	)
	local upright = host.CFrame * turned:Inverse()
	local unit = max(clamp(max(math.min(size.X, size.Z), size.Y * 0.8), 0.8, 5) * (if r.joints.Head then 0.7 else 0.34), r.size * 0.62)
	-- (over whatever it wears: horns, a helmet, ears; and over the knees of one that crawls)
	local top = size.Y * 0.5
	local crawls = MANY[r.gait]
	for _, p in r.model:GetDescendants() do
		if p:IsA("BasePart") and p ~= host and p.Transparency < 0.9 then
			local o = upright:PointToObjectSpace(p.CFrame.Position)
			if crawls then
				top = max(top, math.min(o.Y + 0.2, size.Y * 0.5 + r.size * 2.6))
			elseif math.abs(o.X) < size.X * 0.6 and math.abs(o.Z) < size.Z * 0.6 and o.Y > 0 then
				top = max(top, math.min(o.Y + math.min(p.Size.X, p.Size.Y, p.Size.Z) * 0.5, size.Y * 1.1))
			end
		end
	end
	local base = upright * at(0, top + unit * 0.3, 0) * rz(0.13) * rx(0.05)
	local GOLD, STONE = Color3.fromRGB(255, 200, 92), Color3.fromRGB(255, 84, 62) -- art: old gold and a red stone, on a monster
	local function piece(class: string, dims: Vector3, cf: CFrame, color: Color3, neon: boolean?)
		local p = Instance.new(class) :: BasePart
		p.Name = "PackCrown"
		p.Massless, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Color = color
		p.Size = dims * unit
		p.CFrame = base * cf
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = host, p
		weld.Parent = p
		p.Parent = host
		if neon then
			pcall(function()
				(require(script.Parent:WaitForChild("FxShipped")) :: any).wear(p)
			end)
		end
	end
	local n, R = 5, 0.72
	local side = 2 * R * math.tan(math.pi / n)
	for i = 0, n - 1 do
		local turn = ry(i * 2 * math.pi / n)
		local out = turn * at(0, 0, -R * unit)
		piece("Part", Vector3.new(side * 1.04, 0.3, 0.12), out, GOLD)
		-- (a point: two halves back to back. A wedge is high at its back: that goes to the middle)
		for _, s in { -1, 1 } do
			piece("WedgePart", Vector3.new(0.1, 0.62, side * 0.5), out * at(s * side * 0.25 * unit, 0.44 * unit, 0) * ry(s * math.pi / 2), GOLD:Lerp(Color3.new(1, 1, 1), 0.12))
		end
	end
	piece("Part", Vector3.new(0.24, 0.24, 0.14), at(0, 0.02 * unit, -(R + 0.05) * unit) * rz(math.pi / 4), STONE, true)
	return true
end

-- THE HORN one of them blows for help: bone, with a brass rim, at its lips. There while it blows, and gone
function PackMoves.horn(r: any, on: boolean)
	local joint = r.joints.Head or r.joints.Torso
	local host = joint and joint.Part1
	if not host then
		return
	end
	for _, c in host:GetChildren() do
		if c.Name == "PackHorn" then
			c:Destroy()
		end
	end
	if not on then
		return
	end
	local turned = atRest(r, host).Rotation
	local X, Y, Z = turned.XVector, turned.YVector, turned.ZVector
	local h = host.Size
	local high = math.abs(X.Y) * h.X + math.abs(Y.Y) * h.Y + math.abs(Z.Y) * h.Z
	local deep = math.abs(X.Z) * h.X + math.abs(Y.Z) * h.Y + math.abs(Z.Z) * h.Z
	local unit = max(clamp(high, 0.7, 3), r.size * 0.8)
	local BONE, BRASS = Color3.fromRGB(236, 222, 190), Color3.fromRGB(255, 196, 110) -- art: a horn of bone with a brass rim
	-- (from the lips outward: each piece wider than the last, and turned further up)
	local on_ = host.CFrame * turned:Inverse() * at(0, -high * 0.14, -deep * 0.5) * rx(-0.12)
	for _, q in { { 0.34, 0.13, 0.22, BONE }, { 0.34, 0.21, 0.42, BONE }, { 0.32, 0.31, 0.42, BONE }, { 0.09, 0.4, 0.1, BRASS } } do
		on_ = on_ * rx(q[3])
		local p = Instance.new("Part")
		p.Name = "PackHorn"
		p.Shape = Enum.PartType.Cylinder
		p.Massless, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = q[4]
		p.Size = Vector3.new(q[1] * 1.12, q[2], q[2]) * unit
		p.CFrame = on_ * at(0, 0, -q[1] * 0.5 * unit) * ry(math.pi / 2)
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = host, p
		weld.Parent = p
		p.Parent = host
		on_ = on_ * at(0, 0, -q[1] * unit)
	end
end

local function voice(model: Model, event: string, volume: number)
	local MA = PackMoves.anim
	if MA and MA.voice then
		pcall(MA.voice, model, event, { volume = volume })
	end
end

local FEINT = 0.42
function PackMoves.pose(r: any, t: number, pose: any, layer: any)
	if r.deathT or r.burrowed then
		return
	end
	local m = r.model
	-- (Asleep: the ones of a hall you are asked to walk past quietly, server/HunterLive/DungeonGoals)
	local act = m:GetAttribute("PackAct") or (if m:GetAttribute("Asleep") then "sleep" else nil)
	if act ~= r.packAct then
		local seen = r.packRead
		if act == "horn" or r.packAct == "horn" then
			pcall(PackMoves.horn, r, act == "horn")
		end
		r.packAct, r.packT = act, t
		if act and not seen then
			-- (it was at it before you came: no lying down before your eyes)
			local since = workspace:GetServerTimeNow() - (tonumber(m:GetAttribute("PackAt")) or 0)
			r.packT = t - clamp(since, 0, 60)
		elseif act == "shout" then
			voice(m, "aggro", 1.35)
		elseif act == "start" and r.seed % 1 < 0.35 then
			voice(m, "aggro", 0.7)
		elseif act == "jeer" or act == "beat" then
			voice(m, "attack", 0.9)
		elseif act == "sign" then
			voice(m, "aggro", 1.15)
		elseif (act == "cower" or act == "bolt") and r.seed % 1 < 0.6 then
			voice(m, "hurt", 0.65)
		elseif act == "feign" then
			voice(m, "death", 0.8)
		elseif act == "stuck" or act == "tumble" then
			voice(m, "hurt", 0.9)
		elseif act == "paw" then
			voice(m, "aggro", 0.75)
		end
	end
	r.packRead = true
	local moving = clamp((r.speed or 0) / 4, 0, 1)
	if m:GetAttribute("PackLead") then
		if not r.packCrown then
			r.packCrown = true
			local ok, err = pcall(PackMoves.crown, r)
			if not ok then
				warn("[PackMoves] no crown on " .. tostring(m:GetAttribute("Kind")) .. ": " .. tostring(err))
			end
		end
		-- (proud: its chest out, its head up, its arms off its sides)
		layer(pose, "Torso", rx(0.1))
		layer(pose, "Neck", rx(0.14))
		layer(pose, "Head", rx(0.08))
		layer(pose, "ArmR", rz(0.13))
		layer(pose, "ArmL", rz(-0.13))
	end
	if act == "horn" and r.packHornT ~= r.packT and t - r.packT > ACT.horn.dur then
		r.packHornT = r.packT
		pcall(PackMoves.horn, r, false) -- (blown out: it lets it hang)
	end
	if act then
		local A = ACT[act]
		local u = t - r.packT
		if A and (not A.dur or u < A.dur) then
			if A.dur then
				A.f(r, pose, layer, u, t, 1)
			else
				A.f(r, pose, layer, u, t, ease(u / A.into) * (1 - moving))
			end
		end
	end
	-- (it draws a blow back behind your back: you hear it, as the ground shows it)
	if r.charge ~= r.packCharge then
		r.packCharge = r.charge
		if r.charge == "blow" then
			local mine = Players.LocalPlayer and Players.LocalPlayer.Character
			local hrp = mine and mine:FindFirstChild("HumanoidRootPart")
			if hrp then
				local off = r.root.CFrame.Position - hrp.CFrame.Position
				local far = off.Magnitude
				if far < 16 + r.size * 2 and hrp.CFrame.LookVector:Dot(off) < -0.25 * far then
					voice(m, "aggro", 1.1)
				end
			end
		end
	end
	-- half a step at you and back
	local n = m:GetAttribute("Feint")
	if n ~= r.packFeint then
		if n and r.packFeint ~= nil or (n and r.packSeen) then
			r.packFeintT = t
		end
		r.packFeint = n
	end
	r.packSeen = true
	local f = t - (r.packFeintT or -99)
	if f < FEINT and r.charge ~= "blow" then
		local k = hold(f, 0.12, FEINT, 0.2)
		local s = r.size
		whole(r, pose, at(0, 0, -0.55 * s * k) * rx(-0.12 * k))
		layer(pose, "ArmR", rx(1.5 * k))
		layer(pose, "Head", rx(0.16 * k))
		layer(pose, "Jaw", rx(0.7 * k))
		layer(pose, "MandR", ry(0.6 * k))
		layer(pose, "MandL", ry(-0.6 * k))
	end
	-- turned to whom it watches, while its legs take it round
	local id = m:GetAttribute("Eyes")
	local want = 0
	if id and not (act and ACT[act] and not ACT[act].dur) then
		local p = Players:GetPlayerByUserId(id)
		local hrp = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			local to = r.root.CFrame:PointToObjectSpace(hrp.CFrame.Position)
			local far = math.sqrt(to.X * to.X + to.Z * to.Z)
			if far > 1.5 and far < 46 then
				want = clamp(math.atan2(-to.X, -to.Z), -1.35, 1.35)
			end
		end
	end
	local now = r.packYaw or 0
	now += (want - now) * (1 - math.exp(-clamp(t - (r.packLast or t), 0, 0.2) * 9))
	r.packYaw, r.packLast = now, t
	if math.abs(now) > 0.04 then
		whole(r, pose, ry(now))
		-- (the legs keep to the way it goes)
		local back, on = ry(-now), ry(now)
		for name in r.joints do
			if string.sub(name, 1, 3) == "Leg" and pose[name] then
				pose[name] = back * pose[name] * on
			end
		end
	end
end

return PackMoves
