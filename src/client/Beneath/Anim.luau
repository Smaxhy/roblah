--[[
	HOW THE SYSTEM, ITS GUARDIANS AND THE TWO SMALL ONES MOVE (BitLeveling, client; docs/DUNGEON_BENEATH.md, "What a body
	is doing"). Every joint of theirs is moved by this file and by nothing else: client/MonsterAnim asks here for each of
	the seven (Hunter/SystemKin), and the films ask it for the same bodies without a server.

		Anim.at(design, act, k, o) -> { [joint] = CFrame }     pure: how a body stands k (0..1) through an act. What the
		        joints' Motor6D.Transform are to be. o, all of it optional: { t = seconds (breath, rings),
		        form = "calm" | "combat" | "broken", rings = "calm" | "wide" | "fast" | "stop" | "break", aim = Vector3,
		        look = Vector3 (both as the body sees them: its floor is 0, it looks to -Z), size = 1, lift = 1
		        (0: an act that comes from above, or hangs, stays on the floor), rise = 0..1 (its armour coming up),
		        from = { act, k, w }  blended into this one (w 1: only that one still) }
		Anim.apply(model, pose)                                puts that on a model's joints
		Anim.secs(design, act) -> total, hit                   how long the act is made for; k = hit / total is the blow
		Anim.of(kind), Anim.pose(r, show, X), Anim.fall, Anim.layer    the same as client/CarnivalAnim has
		Anim.start(cfg), Anim.on(d)                            (client/Beneath)
		Anim.ACTS, Anim.IDS                                    the acts, and which of them an id of Beneath/Attacks is

	AN ACT is a line of poses, in seconds: { at, { channel = value } }. What a pose doesn't name goes on from the one
	before it to the one after it, smoothly; before the first and after the last it is the body's own stance (`stay`: it
	stays as the last one left it). `top`: drawn back; `hit`: it lands. The server's warning may be longer or shorter than
	that: the way from `top` to `hit` always takes its own time, so a blow is as fast as it was made, and what comes
	before it stretches. Everything is told for a body of 32 studs and fits the others by their size.

	CHANNELS  Body { pitch, yaw, roll, right, up, forth }   Torso, Chest, Head { pitch, yaw, roll }   (degrees: pitch + leans
	back, yaw + to its own left, roll + to its left)
	R, L (B: both) where a hand is: { out, up, forth, elbow } from its shoulder, in arm's lengths; the elbow turned up (+)
	HR, HL (H)     a bare hand against its forearm: { bend, turn, tilt }. turn 90: palm down / out, -90: palm up
	GR, GL (G)     a hand that holds something, against the chest: { pitch, yaw, roll } of what it holds
	FR, FL (F)     fingers { first, second, the others, thumb }, 0 straight .. 1 shut
	PR, PL         a hand on the floor: { out, up, forth, how much }, studs
	FootR, FootL (Feet) { out, up, forth, pitch, yaw }, studs and degrees: the legs follow
	hang 1: its feet go with its body, not with the floor        two 1: its left hand is on the weapon too
	aimR, aimL     a hand goes toward the aim      look: how far its head follows
	apart, crumble, open, lay: see pieces()        deep: how far its weapon may go into the floor
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Hunter = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local MonsterKit = require(Hunter:WaitForChild("MonsterKit")) :: any
local Kin = require(Hunter:WaitForChild("SystemKin")) :: any

local Anim: any = {}
local rad, sin, cos, pi, abs, max, min, clamp, sqrt, floor = math.rad, math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.clamp, math.sqrt, math.floor
local V, CF, ANG, ID = Vector3.new, CFrame.new, CFrame.Angles, CFrame.identity
local ZERO = Vector3.zero
local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function deg(v: any): CFrame
	return ANG(rad(v[1] or 0), rad(v[2] or 0), rad(v[3] or 0))
end

-- ══ THE BODIES ═══════════════════════════════════════════════════════════════
local SIZE: { [string]: number } = {}
for _, row in Kin.ROWS do
	SIZE[row[1]] = row[7].s
end
Anim.SIZE = SIZE

-- which way a ring turns about itself (tools/blender/mk_system.py draws them in these planes), degrees a second, and
-- where it goes when they spread
local RINGS = {
	{ axis = V(0.10, 0.06, 1).Unit, speed = 13, wide = V(0, 0.4, -1.2), tip = 6 },
	{ axis = V(-0.16, 0.10, 1).Unit, speed = -8, wide = V(0, 1.0, 0.6), tip = -11 },
	{ axis = V(0.05, -0.14, 1).Unit, speed = 4.6, wide = V(0, 1.6, 2.6), tip = 9 },
	{ axis = V(-0.06, 0.16, 1).Unit, speed = -3, wide = V(0, 2.4, 5.0), tip = -14 },
}
Anim.RINGS = RINGS

-- a direction and a hinge as a frame: what was along the one goes along the other
local function frame(d: Vector3, h: Vector3): CFrame
	local x = h - d * h:Dot(d)
	x = if x.Magnitude > 1e-4 then x.Unit else d:Cross(V(0.36, 0.48, 0.8)).Unit
	return CFrame.fromMatrix(ZERO, x, d, x:Cross(d))
end
local function limb(at: any, a: string, b: string, c: string, hinge: Vector3?): any
	if not (at[a] and at[b] and at[c]) then
		return nil
	end
	local d1, d2 = at[b] - at[a], at[c] - at[b]
	local l1, l2 = d1.Magnitude, d2.Magnitude
	d1, d2 = d1 / l1, d2 / l2
	local h = hinge or d1:Cross(d2).Unit
	return { a = a, b = b, c = c, l1 = l1, l2 = l2, len = l1 + l2, f1 = frame(d1, h):Inverse(), f2 = frame(d2, h):Inverse() }
end
-- two bones from a place to a place, the joint between them toward `pole`: how each of them is turned
local function reach(L: any, from: Vector3, to: Vector3, pole: Vector3): (CFrame, CFrame, Vector3)
	local v = to - from
	local far = v.Magnitude
	local d = clamp(far, abs(L.l1 - L.l2) + L.len * 0.03, L.len * 0.998)
	local n = if far > 1e-4 then v / far else V(0, -1, 0)
	local p = pole - n * pole:Dot(n)
	p = if p.Magnitude > 1e-3 then p.Unit else n:Cross(V(0.8, 0.36, 0.48)).Unit
	local ca = clamp((L.l1 * L.l1 + d * d - L.l2 * L.l2) / (2 * L.l1 * d), -1, 1)
	local e = n * ca + p * sqrt(max(0, 1 - ca * ca))
	local tip = from + n * d
	local f = (tip - (from + e * L.l1)).Unit
	local h = p:Cross(n)
	return frame(e, h) * L.f1, frame(f, h) * L.f2, tip
end

local BODIES: { [string]: any } = {}
local function body(id: string): any
	local B = BODIES[id]
	if B then
		return B
	end
	local d = SIZE[id] and MonsterKit.design(id)
	if not d then
		return nil -- (its model is still on its way)
	end
	local s = SIZE[id]
	B = { id = id, s = s, at = {}, up = {}, order = {}, points = {} }
	for i, j in d.joints do
		B.at[j.name] = j.at * s
		B.up[j.name] = if j.parent > 0 then d.joints[j.parent].name else false
		B.order[i] = j.name
	end
	for name, p in d.points do
		B.points[name] = { joint = if p.joint > 0 then d.joints[p.joint].name else nil, at = p.at * s }
	end
	local at = B.at
	B.u = (at.Body.Y) / 15.4
	local X = V(1, 0, 0)
	B.arm = { R = limb(at, "ArmR", "ForeR", "HandR", X), L = limb(at, "ArmL", "ForeL", "HandL", X) }
	B.arm2 = { R = limb(at, "ArmR2", "ForeR2", "HandR2"), L = limb(at, "ArmL2", "ForeL2", "HandL2") }
	B.leg = { R = limb(at, "LegR", "ShinR", "FootR", -X), L = limb(at, "LegL", "ShinL", "FootL", -X) }
	-- (the outermost corners of what it holds, and how far a sole goes before and behind the ankle)
	-- (and how thick each piece is: how high it lies when it lies there)
	B.far, B.sole, B.thick = {}, {}, {}
	for _, x in d.blocks do
		local name = d.joints[x.joint].name
		B.thick[name] = max(B.thick[name] or 0, min(x.size.X, x.size.Y, x.size.Z) * s / 2)
		local foot = string.match(name, "^Foot([RL])$")
		if name == "Weapon" or name == "WeaponL" or foot then
			for i = 0, 7 do
				local h = x.size / 2
				local p = (x.cf * V(if i % 2 == 0 then h.X else -h.X, if i // 2 % 2 == 0 then h.Y else -h.Y, if i // 4 == 0 then h.Z else -h.Z)) * s - at[name]
				if foot then
					local q = B.sole[foot] or { 0, 0 }
					B.sole[foot] = { min(q[1], p.Z), max(q[2], p.Z) }
				else
					B.far[name] = B.far[name] or {}
					table.insert(B.far[name], p)
				end
			end
		end
	end
	for name, all in B.far do
		local keep, known = {}, {}
		for i = 0, 25 do
			local way = V(i % 3 - 1, i // 3 % 3 - 1, i // 9 - 1)
			local best, which = -1, nil
			for k, p in all do
				local q = p:Dot(way)
				if q > best then
					best, which = q, k
				end
			end
			if which and not known[which] and all[which].Magnitude > 0.5 * B.u then
				known[which] = true
				table.insert(keep, all[which])
			end
		end
		B.far[name] = keep
	end
	BODIES[id] = B
	return B
end
Anim.body = body

-- ══ THE ACTS ═════════════════════════════════════════════════════════════════
local ACTS: { [string]: any } = {} -- ACTS[design or "all"][id]
Anim.ACTS = ACTS
local STANCE: { [string]: any } = {} -- how each of them stands when it does nothing
Anim.STANCE = STANCE
local BOTH = { B = { "R", "L" }, H = { "HR", "HL" }, G = { "GR", "GL" }, F = { "FR", "FL" }, Feet = { "FootR", "FootL" }, P = { "PR", "PL" }, B2 = { "R2", "L2" } }
local function spread(pose: any): any
	local out = {}
	for name, v in pose do
		v = if type(v) == "number" then { v } else v
		if BOTH[name] then
			out[BOTH[name][1]], out[BOTH[name][2]] = v, v
		end
	end
	for name, v in pose do
		if not BOTH[name] then
			out[name] = if type(v) == "number" then { v } else v
		end
	end
	return out
end
local function act(who: string, id: string, o: any)
	ACTS[who] = ACTS[who] or {}
	o.id = id
	o.keys = o.keys or {}
	for i, key in o.keys do
		key[2] = spread(key[2])
		-- (a hand goes to the floor from where the pose before has it: not all the way from the beginning)
		local was = i > 1 and o.keys[i - 1][2]
		for _, name in BOTH.P do
			local v = key[2][name]
			if was and v and (v[4] or 0) > 0 and not was[name] then
				was[name] = { v[1], v[2], v[3], 0 }
			end
		end
	end
	local last = if #o.keys > 0 then o.keys[#o.keys][1] else 1
	o.total = o.total or (if o.stay then last else last + 0.35)
	o.hit = o.hit or min(last, o.total)
	o.top = o.top or o.hit
	ACTS[who][id] = o
end
local function stance(who: string, pose: any)
	STANCE[who] = spread(pose)
end

-- ── how each stands ──
stance("the_system", { R = { 0.24, -0.93, 0.12 }, L = { 0.24, -0.93, 0.10 }, F = { 0.22, 0.28, 0.34, 0.2 }, HR = { 4, 0, 0 }, HL = { 4, 0, 0 }, Chest = { 3, 0, 0 }, Head = { -7, 0, 0 }, Feet = { 0.3, 0, 0, 0, -8 }, look = 0.5 })
stance("sys_sentinel", { Body = { 0, -14, 0, 0, -0.9, 0 }, Torso = { -5, 4, 0 }, Chest = { -3, 6, 0 }, Head = { 2, 8, 0 }, R = { -0.10, -0.74, 0.40 }, L = { 0.1, -0.7, 0.4 }, GR = { -38, 26, -18 }, GL = { -38, 26, -18 }, two = 1, FootR = { 0.8, 0, -1.8, 0, -24 }, FootL = { 0.6, 0, 1.8, 0, -6 }, look = 0.7 })
stance("sys_judicator", { R = { 0.66, -0.52, 0.18, 8 }, L = { 0.66, -0.52, 0.18, 8 }, H = { 12, -70, 0 }, F = { 0.12, 0.18, 0.26, 0.1 }, Head = { -6, 0, 0 }, look = 0.6 })
stance("sys_hollow", { Body = { -16, 0, 0, 0, -2.6, -0.6 }, Torso = { -14, 0, 0 }, Chest = { -10, 0, 0 }, Head = { 22, 0, 0 }, B = { 0.36, -0.72, 0.40, 10 }, G = { 34, 14, 0 }, FootR = { 1.2, 0, -2.4, 0, -14 }, FootL = { 1.0, 0, 1.8, 0, -4 }, look = 0.9 })
stance("sys_architect", { Torso = { -3, 0, 0 }, R = { 0.56, -0.56, 0.36 }, L = { 0.34, -0.80, 0.24 }, GR = { 80, -14, 0 }, GL = { -52, 6, 0 }, B2 = { 0, 0, 0 }, FootR = { 0.5, 0, -0.6, 0, -12 }, FootL = { 0.5, 0, 0.6, 0, -8 }, look = 0.6 })
stance("sys_vigil", { R = { 0.22, -0.58, 0.56 }, L = { 0.18, -0.9, 0.18 }, GR = { 84, 0, 0 }, GL = { 0, 0, 0 }, FootR = { 0.3, 0, -0.8, 0, -12 }, FootL = { 0.3, 0, 0.8, 0, -4 }, look = 0.6 })
stance("sys_shard", { look = 0.9 })

-- ── what all of them do ──
act("all", "idle", { stay = true, loop = true })
act("all", "walk", { stay = true, loop = true, walk = true })
act("all", "stagger", { stay = true, top = 0.05, hit = 0.12, jolt = 0.8, keys = {
	{ 0.12, { Body = { 16, 8, 6, 0, -0.6, -2.4 }, Torso = { 14, 6, 4 }, Chest = { 10, 4, 0 }, Head = { 24, -10, 6 }, B = { 0.62, -0.60, 0.30 }, FootR = { 0.6, 0, -3.0, 0, -20 }, look = 0 } },
	{ 0.42, { Body = { 4, 4, 3, 0, -3.4, -2.0 }, Torso = { -8, 4, 3 }, Chest = { -8, 0, 0 }, Head = { -6, -4, 4 }, FootR = { 0.8, 0, -5.0, -24, -20 } } },
	{ 0.95, { Body = { -10, 2, 4, 0, -7.0, -0.6 }, Torso = { -18, 2, 4 }, Chest = { -12, 0, 2 }, Head = { -18, 4, 6 }, R = { 0.34, -0.86, 0.30 }, L = { 0.20, -0.62, 0.52 }, FootR = { 0.7, 0.4, -7.0, -62, -10 }, FootL = { 1.0, 0, 4.2, 0, -10 } } },
} })
act("all", "kneel", { stay = true, hit = 0.7, jolt = 0.7, keys = {
	{ 0.30, { Body = { -8, 0, 0, 0, -3.0, 0.4 }, Torso = { -12, 0, 0 }, Head = { -10, 0, 0 }, FootR = { 0.6, 0, -3.6, -26, -12 } } },
	{ 0.70, { Body = { -4, 6, 0, 0, -7.2, 0 }, Torso = { -12, 4, 0 }, Chest = { -10, 0, 0 }, Head = { -22, 0, 0 }, R = { 0.26, -0.86, 0.26 }, L = { 0.16, -0.66, 0.50 }, FootR = { 0.5, 0.5, -7.2, -66, -8 }, FootL = { 0.9, 0, 4.4, 0, -8 }, look = 0 } },
	{ 1.10, { Body = { -6, 6, 0, 0, -7.4, 0 }, Torso = { -16, 4, 0 }, Chest = { -12, 0, 0 }, Head = { -26, 0, 0 } } },
} })
act("all", "rise", { hit = 0.55, total = 1.15, keys = {
	{ 0, { Body = { -6, 6, 0, 0, -7.4, 0 }, Torso = { -16, 4, 0 }, Chest = { -12, 0, 0 }, Head = { -26, 0, 0 }, FootR = { 0.5, 0.5, -7.2, -66, -8 }, FootL = { 0.9, 0, 4.4, 0, -8 }, look = 0 } },
	{ 0.30, { Body = { -18, 4, 0, 0, -5.8, 1.4 }, Torso = { -20, 2, 0 }, Head = { -4, 0, 0 } } },
	{ 0.62, { Body = { -6, 0, 0, 0, -1.6, 0.8 }, Torso = { -4, 0, 0 }, Chest = { 6, 0, 0 }, Head = { 6, 0, 0 }, FootR = { 0.5, 1.2, -1.4, 0, -8 }, FootL = { 0.5, 0, 1.2, 0, -8 } } },
} })
act("all", "land", { top = 0.10, hit = 0.42, total = 1.5, jolt = 1.6, keys = {
	{ 0, { Body = { 10, 0, 0, 0, 46, 0 }, Torso = { -10, 0, 0 }, Head = { -20, 0, 0 }, R = { 0.5, 0.7, 0.1 }, L = { 0.7, -0.1, -0.2 }, Feet = { 0.6, 1.5, -0.5, -30, 0 }, hang = 1, F = { 0.9, 0.9, 0.9, 0.8 } } },
	{ 0.10, { Body = { 4, 0, 0, 0, 34, 0 }, hang = 1 } },
	{ 0.42, { Body = { -14, 10, 0, 0, -7.2, 0 }, Torso = { -26, 8, 0 }, Chest = { -22, 10, 0 }, Head = { -10, 0, 0 }, PR = { 1.4, 1.9, 5.6, 1 }, R = { 0.1, -0.9, 0.4 }, GR = { 62, -96, 90 }, two = 0, L = { 0.66, -0.2, -0.62 }, GL = { 40, 30, 0 }, FootR = { 0.8, 0.5, -7.0, -66, -8 }, FootL = { 1.4, 0, 4.6, 0, -12 }, hang = 0, look = 0 } },
	{ 0.72, { Body = { -16, 10, 0, 0, -7.6, 0 }, Torso = { -28, 8, 0 }, Chest = { -22, 10, 0 }, Head = { -18, 0, 0 }, PR = { 1.4, 1.9, 5.6, 1 }, R = { 0.1, -0.9, 0.4 }, GR = { 64, -96, 90 }, two = 0, L = { 0.6, -0.5, -0.4 }, GL = { 30, 30, 0 }, FootR = { 0.8, 0.5, -7.0, -66, -8 }, FootL = { 1.4, 0, 4.6, 0, -12 } } },
	{ 1.05, { Body = { -8, 4, 0, 0, -3.0, 0 }, Torso = { -10, 2, 0 }, Chest = { -4, 0, 0 }, Head = { 8, 0, 0 }, PR = { 1.4, 3, 5.0, 0 }, FootR = { 0.5, 1.0, -2.6, -20, -8 } } },
} })
act("all", "fall", { stay = true, hit = 0.9, keys = {
	{ 0.20, { Body = { 8, 0, 4, 0, -0.6, -0.8 }, Torso = { 10, 0, 0 }, Head = { 20, 0, 0 }, look = 0 } },
	{ 0.90, { Body = { -6, 4, 4, 0, -7.2, 0 }, Torso = { -14, 0, 4 }, Chest = { -10, 0, 0 }, Head = { -30, 4, 6 }, B = { 0.24, -0.94, 0.14 }, FootR = { 0.5, 0.5, -7.2, -66, -8 }, FootL = { 0.9, 0, 4.4, 0, -8 }, crumble = 0 } },
	{ 1.15, { crumble = 0.02 } },
	{ 2.8, { crumble = 1, Body = { -6, 4, 4, 0, -7.2, 0 } } },
} })

-- ── THE SYSTEM ──
local function sys(id: string, o: any)
	act("the_system", id, o)
end
sys("watch", { stay = true, total = 1, keys = { { 1, { Body = { 0, 0, 0, 0, 0, 0 }, Torso = { 0, 0, 0 }, Chest = { 4, 0, 0 }, Head = { -12, 0, 0 }, B = { -0.16, -0.72, -0.42, -14 }, H = { 20, 60, 0 }, F = { 0.4, 0.5, 0.5, 0.4 }, Feet = { -1.0, -0.6, 0.2, -34, 0 }, hang = 1, look = 0.35 } } } })
sys("raise_hand", { stay = true, top = 0.55, hit = 0.9, keys = {
	{ 0.35, { Chest = { -2, 6, 0 }, R = { 0.34, -0.5, 0.5 }, HR = { -20, -40, 0 } } },
	{ 0.90, { Chest = { 7, -6, -3 }, Torso = { 2, -2, 0 }, Head = { 6, 4, 0 }, R = { 0.22, 0.90, 0.24 }, HR = { 30, -60, 0 }, FR = { 0.05, 0.05, 0.1, 0 } } },
} })
sys("close_fist", { top = 0.95, hit = 1.15, total = 2.1, jolt = 0.9, keys = {
	{ 0.45, { Chest = { 6, -8, -3 }, Head = { 5, 4, 0 }, R = { 0.34, 0.80, 0.34 }, HR = { 40, -70, 0 }, FR = { 0, 0, 0.05, 0 }, L = { 0.3, -0.88, 0.05 } } },
	{ 0.95, { Body = { 2, -6, 0, 0, 0.4, -0.3 }, Chest = { 9, -12, -4 }, Head = { 8, 6, 0 }, R = { 0.30, 0.88, 0.22 }, HR = { 50, -80, 0 }, FR = { 0.3, 0.35, 0.4, 0.3 } } },
	{ 1.15, { Body = { -6, 10, 0, 0, -1.6, 0.8 }, Torso = { -8, 8, 0 }, Chest = { -12, 14, 3 }, Head = { -2, -12, 0 }, R = { 0.16, -0.34, 0.66 }, HR = { 0, 0, 0 }, FR = { 1, 1, 1, 1 }, L = { 0.44, -0.78, -0.2 } } },
	{ 1.50, { Body = { -6, 9, 0, 0, -1.8, 0.8 }, Torso = { -8, 8, 0 }, Chest = { -12, 12, 3 }, R = { 0.16, -0.42, 0.62 }, FR = { 1, 1, 1, 1 } } },
} })
sys("arms_wide", { stay = true, hit = 0.8, keys = {
	{ 0.30, { Chest = { -8, 0, 0 }, Head = { -12, 0, 0 }, B = { 0.1, -0.7, 0.5 } } },
	{ 0.80, { Body = { 2, 0, 0, 0, 0.3, 0 }, Torso = { 3, 0, 0 }, Chest = { 10, 0, 0 }, Head = { 4, 0, 0 }, B = { 0.92, -0.10, 0.20, 10 }, H = { 10, -70, 0 }, F = { 0.05, 0.1, 0.16, 0 } } },
} })
sys("catch", { top = 0.10, hit = 0.22, total = 1.1, keys = {
	{ 0.22, { Chest = { 2, 14, 0 }, Head = { -2, -10, 0 }, R = { 0.02, -0.22, 0.80 }, HR = { 10, 0, 20 }, FR = { 0.52, 0.52, 0.95, 0.5 }, aimR = 0.6, L = { 0.26, -0.92, 0.0 } } },
	{ 0.60, { Chest = { 2, 14, 0 }, R = { 0.02, -0.22, 0.80 }, HR = { 10, 0, 20 }, FR = { 0.55, 0.55, 0.95, 0.5 }, aimR = 0.6 } },
	{ 0.74, { Chest = { 2, 4, 0 }, R = { 0.34, -0.20, 0.74 }, HR = { 10, -50, 40 }, FR = { 0.3, 0.3, 0.9, 0.3 } } },
} })
sys("flick", { top = 0.80, hit = 0.90, total = 1.6, keys = {
	{ 0.50, { Body = { 0, -4, 0 }, Chest = { 2, 10, 0 }, Head = { 0, -6, 0 }, R = { 0.08, -0.12, 0.72 }, HR = { 20, 60, 0 }, FR = { 0.85, 0.85, 0.6, 0.55 }, aimR = 0.9 } },
	{ 0.80, { Body = { 1, -8, 0, 0, 0, -0.3 }, Chest = { 3, 12, 0 }, R = { 0.08, -0.06, 0.84 }, HR = { 40, 70, 0 }, FR = { 1, 1, 0.6, 0.7 }, aimR = 1 } },
	{ 0.90, { Body = { -2, 4, 0, 0, 0, 0.5 }, Chest = { -2, 20, 0 }, R = { 0.06, -0.04, 0.98 }, HR = { -24, 70, 0 }, FR = { 0, 0, 0.5, 0 }, aimR = 1 } },
	{ 1.20, { Chest = { -1, 16, 0 }, R = { 0.08, -0.08, 0.94 }, HR = { -14, 60, 0 }, FR = { 0.05, 0.05, 0.5, 0.1 }, aimR = 1 } },
} })
sys("point", { top = 0.62, hit = 0.85, total = 1.9, stay = false, keys = {
	{ 0.45, { Body = { 1, -10, 0, 0, 0, -0.3 }, Chest = { 4, -16, 0 }, Head = { 2, 16, 0 }, R = { 0.36, -0.10, 0.20, 20 }, HR = { 0, 40, 0 }, FR = { 0.2, 0.7, 0.9, 0.6 } } },
	{ 0.85, { Body = { -3, 8, 0, 0, 0, 0.7 }, Chest = { -3, 20, 0 }, Head = { -2, -16, 0 }, R = { 0.06, -0.02, 0.99 }, HR = { 0, 70, 0 }, FR = { 0, 1, 1, 0.9 }, aimR = 1, L = { 0.34, -0.86, -0.16 } } },
	{ 1.35, { Body = { -3, 7, 0, 0, 0, 0.6 }, Chest = { -3, 19, 0 }, R = { 0.06, -0.02, 0.98 }, HR = { 0, 70, 0 }, FR = { 0, 1, 1, 0.9 }, aimR = 1 } },
} })
local function sweepOf(a: string, s: number): any
	local o = if a == "R" then "L" else "R"
	return { top = 0.72, hit = 0.98, total = 1.9, jolt = 0.4, keys = {
		{ 0.36, { Body = { 2, -10 * s, 0, 0, -0.4, 0 }, Torso = { 2, -12 * s, 0 }, Chest = { 2, -18 * s, 0 }, Head = { 0, 26 * s, 0 }, [a] = { 0.72, -0.30, 0.10, 10 }, ["H" .. a] = { 0, 20, 0 } } },
		{ 0.72, { Body = { 4, -24 * s, 0, 0, -1.2, -0.8 }, Torso = { 3, -20 * s, 0 }, Chest = { 4, -28 * s, -5 * s }, Head = { 0, 52 * s, 0 }, [a] = { 0.84, 0.14, -0.34, 18 }, ["H" .. a] = { -10, 30, 0 }, ["F" .. a] = { 0.1, 0.1, 0.15, 0 }, ["Foot" .. a] = { 0.9, 0, -2.4, 0, -30 } } },
		{ 0.98, { Body = { -6, 14 * s, 0, 0, -2.0, 1.4 }, Torso = { -8, 16 * s, 0 }, Chest = { -10, 24 * s, 6 * s }, Head = { -2, -26 * s, 0 }, [a] = { 0.30, -0.26, 0.88 }, ["H" .. a] = { 0, 20, 0 }, [o] = { 0.5, -0.70, -0.30 } } },
		{ 1.16, { Body = { -6, 24 * s, 0, 0, -2.0, 1.0 }, Torso = { -8, 18 * s, 0 }, Chest = { -8, 27 * s, 4 * s }, Head = { -2, -44 * s, 0 }, [a] = { -0.50, -0.24, 0.66 }, ["H" .. a] = { 10, 10, 0 }, [o] = { 0.56, -0.6, -0.44 } } },
	} }
end
sys("sweep_right", sweepOf("R", 1))
sys("sweep_left", sweepOf("L", -1))
sys("slam_both", { top = 0.85, hit = 1.05, total = 2.3, jolt = 1.5, keys = {
	{ 0.30, { Body = { -4, 0, 0, 0, -1.6, 0 }, Torso = { -8, 0, 0 }, B = { 0.3, -0.7, 0.4 }, F = { 0.7, 0.7, 0.7, 0.6 } } },
	{ 0.85, { Body = { 5, 0, 0, 0, 1.0, -1.0 }, Torso = { 7, 0, 0 }, Chest = { 9, 0, 0 }, Head = { -8, 0, 0 }, B = { -0.06, 0.96, 0.22, 10 }, F = { 1, 1, 1, 1 }, Feet = { 0.8, 0.5, 0, -14, -10 } } }, -- (both fists over the head: from the front too)
	{ 1.05, { Body = { -26, 0, 0, 0, -6.4, 1.4 }, Torso = { -22, 0, 0 }, Chest = { -16, 0, 0 }, Head = { 40, 0, 0 }, P = { 2.6, 2.6, 11.5, 1 }, B = { 0.1, -0.6, 0.7 }, F = { 1, 1, 1, 1 }, FootR = { 2.2, 0, -3.0, 0, -24 }, FootL = { 2.2, 0, 1.0, 0, -18 } } },
	{ 1.50, { Body = { -26, 0, 0, 0, -6.8, 1.4 }, Torso = { -23, 0, 0 }, Chest = { -14, 0, 0 }, Head = { 34, 0, 0 }, P = { 2.6, 2.6, 11.5, 1 }, F = { 1, 1, 1, 1 }, FootR = { 2.2, 0, -3.0, 0, -24 }, FootL = { 2.2, 0, 1.0, 0, -18 } } },
	{ 1.85, { Body = { -14, 0, 0, 0, -3.0, 0.8 }, P = { 2.6, 4, 10, 0 }, B = { 0.3, -0.8, 0.3 } } },
} })
sys("pull_up", { stay = true, top = 0.55, hit = 1.0, jolt = 0.3, keys = {
	{ 0.50, { Body = { -5, 0, 0, 0, -2.0, 0.4 }, Torso = { -10, 0, 0 }, Chest = { -8, 0, 0 }, Head = { -6, 0, 0 }, B = { 0.34, -0.82, 0.34 }, H = { 20, -80, 0 }, F = { 0.4, 0.4, 0.45, 0.3 } } },
	{ 1.00, { Body = { 3, 0, 0, 0, 0.5, -0.4 }, Torso = { 5, 0, 0 }, Chest = { 10, 0, 0 }, Head = { 8, 0, 0 }, B = { 0.44, 0.34, 0.60 }, H = { 26, -84, 0 }, F = { 0.1, 0.12, 0.2, 0.05 } } },
} })
sys("push_down", { top = 0.62, hit = 0.80, total = 1.55, jolt = 0.6, keys = {
	{ 0.40, { Chest = { 4, -6, -2 }, Head = { 0, 4, 0 }, R = { 0.46, 0.62, 0.36, 10 }, HR = { 60, 90, 0 }, FR = { 0, 0, 0.05, 0 } } },
	{ 0.62, { Body = { 1, -4, 0, 0, 0.3, 0 }, Chest = { 6, -8, -3 }, Head = { 0, 6, 0 }, R = { 0.42, 0.76, 0.34, 10 }, HR = { 76, 90, 0 }, FR = { 0, 0, 0, 0 } } },
	{ 0.80, { Body = { -4, 4, 0, 0, -1.4, 0.4 }, Chest = { -9, 10, 2 }, Torso = { -5, 3, 0 }, Head = { -6, -6, 0 }, R = { 0.22, -0.62, 0.62 }, HR = { 50, 90, 0 }, FR = { 0, 0, 0, 0 } } },
	{ 1.05, { Body = { -4, 4, 0, 0, -1.5, 0.4 }, Chest = { -9, 10, 2 }, R = { 0.22, -0.66, 0.58 }, HR = { 50, 90, 0 }, FR = { 0, 0, 0, 0 } } },
} })
sys("push_down_left", { top = 0.62, hit = 0.80, total = 1.55, jolt = 0.6, keys = {
	{ 0.62, { Body = { 1, 4, 0, 0, 0.3, 0 }, Chest = { 6, 8, 3 }, Head = { 0, -6, 0 }, L = { 0.42, 0.76, 0.34, 10 }, HL = { 76, 90, 0 }, FL = { 0, 0, 0, 0 } } },
	{ 0.80, { Body = { -4, -4, 0, 0, -1.4, 0.4 }, Chest = { -9, -10, -2 }, Torso = { -5, -3, 0 }, Head = { -6, 6, 0 }, L = { 0.22, -0.62, 0.62 }, HL = { 50, 90, 0 }, FL = { 0, 0, 0, 0 } } },
	{ 1.05, { Chest = { -9, -10, -2 }, L = { 0.22, -0.66, 0.58 }, HL = { 50, 90, 0 }, FL = { 0, 0, 0, 0 } } },
} })
sys("hold_open", { stay = true, top = 0.7, hit = 1.3, keys = {
	{ 0.45, { Body = { -4, 0, 0, 0, -1.2, 0 }, Chest = { -10, 0, 0 }, Head = { -14, 0, 0 }, B = { 0.12, -0.66, 0.5 }, H = { 10, -70, 0 }, F = { 0.5, 0.5, 0.5, 0.4 } } },
	{ 1.30, { Body = { 4, 0, 0, 0, 0.8, -0.3 }, Torso = { 6, 0, 0 }, Chest = { 14, 0, 0 }, Head = { 10, 0, 0 }, B = { 0.84, 0.28, 0.18, 6 }, H = { 20, -84, 0 }, F = { 0.1, 0.14, 0.22, 0.05 } } },
} })
sys("throw_open", { top = 0.62, hit = 0.80, total = 1.8, jolt = 0.5, keys = {
	{ 0.60, { Body = { -6, 0, 0, 0, -2.4, 0 }, Torso = { -12, 0, 0 }, Chest = { -14, 0, 0 }, Head = { -18, 0, 0 }, B = { -0.44, -0.34, 0.44, 20 }, H = { 0, 20, 0 }, F = { 0.9, 0.9, 0.9, 0.8 } } },
	{ 0.80, { Body = { 6, 0, 0, 0, 0.8, -0.6 }, Torso = { 8, 0, 0 }, Chest = { 18, 0, 0 }, Head = { 14, 0, 0 }, B = { 0.97, 0.06, -0.06 }, H = { 10, -40, 0 }, F = { 0, 0, 0.05, 0 } } },
	{ 1.20, { Body = { 5, 0, 0, 0, 0.5, -0.5 }, Torso = { 7, 0, 0 }, Chest = { 15, 0, 0 }, Head = { 10, 0, 0 }, B = { 0.94, -0.06, 0.02 } } },
} })
sys("call_core", { stay = true, top = 0.5, hit = 1.2, keys = {
	{ 0.50, { Chest = { -6, 0, 0 }, Head = { -14, 0, 0 }, R = { -0.28, -0.20, 0.50, 16 }, L = { -0.28, -0.38, 0.50, 6 }, HR = { 0, 80, 0 }, HL = { 0, -80, 0 }, F = { 0.3, 0.32, 0.36, 0.2 } } },
	{ 1.20, { Body = { 1, 0, 0, 0, 0.2, -0.3 }, Chest = { 2, 0, 0 }, Head = { -12, 0, 0 }, R = { -0.20, 0.02, 0.56, 26 }, L = { -0.20, -0.60, 0.56, 0 }, HR = { 0, 90, 0 }, HL = { 0, -90, 0 }, F = { 0.2, 0.22, 0.26, 0.1 } } },
} })
sys("clutch", { stay = true, hit = 0.5, keys = {
	{ 0.16, { Body = { 6, 0, 3, 0, -0.5, -1 }, Torso = { 8, 0, 0 }, Chest = { 12, 0, 0 }, Head = { 22, 0, 8 }, B = { 0.6, -0.3, 0.4 } } },
	{ 0.50, { Body = { -10, 6, 4, 0, -3.0, -0.6 }, Torso = { -14, 4, 3 }, Chest = { -12, 0, 0 }, Head = { -20, 0, 8 }, R = { -0.36, -0.34, 0.36, 24 }, L = { -0.34, -0.48, 0.38, 12 }, HR = { 0, 10, 0 }, HL = { 0, 10, 0 }, F = { 0.55, 0.55, 0.6, 0.4 }, FootR = { 1.0, 0, -2.2, 0, -16 }, FootL = { 1.0, 0, 1.6, 0, -12 } } },
} })
sys("open_chest", { stay = true, top = 0.5, hit = 0.9, keys = {
	{ 0.45, { Body = { -6, 0, 0, 0, -2.4, 0 }, Torso = { -12, 0, 0 }, Chest = { -14, 0, 0 }, Head = { -20, 0, 0 }, B = { -0.34, -0.36, 0.38, 20 }, F = { 0.7, 0.7, 0.7, 0.5 }, open = 0 } },
	{ 0.90, { Body = { 10, 0, 0, 0, -1.0, -1.4 }, Torso = { 12, 0, 0 }, Chest = { 20, 0, 0 }, Head = { 34, 0, 0 }, B = { -0.02, -0.34, 0.40, 40 }, F = { 0.8, 0.8, 0.8, 0.5 }, open = 1, FootR = { 1.2, 0, -2.0, 0, -18 }, FootL = { 1.2, 0, 1.4, 0, -14 } } },
} })
sys("break_apart", { stay = true, top = 0.18, hit = 0.34, keys = {
	{ 0.18, { Body = { -6, 0, 0, 0, -1.2, 0 }, Chest = { -10, 0, 0 }, Head = { -12, 0, 0 }, B = { 0.1, -0.6, 0.4 }, apart = 0 } },
	{ 0.60, { Body = { 4, 0, 0, 0, 0.6, 0 }, Chest = { 10, 0, 0 }, Head = { 18, 0, 0 }, B = { 0.8, -0.3, 0.2 }, apart = 0.8 } },
	{ 1.00, { apart = 1, B = { 0.74, -0.44, 0.2 } } },
} })
sys("come_together", { top = 0.5, hit = 1.05, total = 1.7, jolt = 0.8, keys = {
	{ 0, { Body = { 4, 0, 0, 0, 0.6, 0 }, Chest = { 10, 0, 0 }, Head = { 18, 0, 0 }, B = { 0.74, -0.44, 0.2 }, apart = 1 } },
	{ 0.50, { apart = 0.8 } },
	{ 1.05, { Body = { -6, 0, 0, 0, -2.0, 0 }, Torso = { -6, 0, 0 }, Chest = { -8, 0, 0 }, Head = { -14, 0, 0 }, B = { 0.34, -0.86, 0.16 }, apart = 0 } },
	{ 1.35, { Body = { 1, 0, 0, 0, 0.1, 0 }, Chest = { 8, 0, 0 }, Head = { 2, 0, 0 } } },
} })
sys("one_knee", { stay = true, hit = 0.8, jolt = 1, keys = {
	{ 0.35, { Body = { -6, 0, 4, 0, -3.4, 0 }, Torso = { -12, 0, 3 }, Head = { -14, 0, 4 }, FootR = { 0.6, 0, -3.8, -28, -12 }, L = { 0.1, -0.5, 0.5 } } },
	{ 0.80, { Body = { -10, 8, 3, 0, -7.3, 0 }, Torso = { -18, 6, 2 }, Chest = { -14, 8, 0 }, Head = { -24, 0, 4 }, PR = { 1.6, 1.9, 4.6, 1 }, R = { 0.1, -0.95, 0.3 }, HR = { 0, 0, 0 }, FR = { 0.8, 0.8, 0.8, 0.6 }, L = { -0.34, -0.44, 0.40, 14 }, FL = { 0.5, 0.5, 0.5, 0.4 }, FootR = { 0.6, 0.5, -7.2, -66, -8 }, FootL = { 1.2, 0, 4.4, 0, -10 }, look = 0.2 } },
} })
sys("offer", { stay = true, hit = 1.4, keys = {
	{ 0, { Body = { -10, 8, 3, 0, -7.3, 0 }, Torso = { -18, 6, 2 }, Chest = { -14, 8, 0 }, Head = { -24, 0, 4 }, FootR = { 0.6, 0.5, -7.2, -66, -8 }, FootL = { 1.2, 0, 4.4, 0, -10 }, L = { -0.34, -0.44, 0.40, 14 }, R = { 0.1, -0.95, 0.3 } } },
	{ 0.60, { R = { -0.30, -0.44, 0.36, 10 }, HR = { 0, -10, 0 }, FR = { 0.9, 0.9, 0.9, 0.7 }, Chest = { -12, 2, 0 }, Head = { -26, 0, 0 } } },
	{ 1.40, { Body = { -8, 4, 0, 0, -7.3, 0 }, Torso = { -14, 2, 0 }, Chest = { -6, 10, 0 }, Head = { -8, -6, 0 }, R = { 0.06, -0.06, 0.86 }, HR = { 14, -84, 0 }, FR = { 0.15, 0.18, 0.24, 0.05 }, L = { 0.24, -0.86, 0.30 }, FootR = { 0.6, 0.5, -7.2, -66, -8 }, FootL = { 1.2, 0, 4.4, 0, -10 }, look = 0.8 } },
} })
-- (what the fight asks for besides: Beneath/Attacks)
sys("ring_drop", { top = 0.75, hit = 1.05, total = 1.9, jolt = 0.5, keys = {
	{ 0.60, { Chest = { 6, 0, 0 }, Head = { 4, 0, 0 }, B = { 0.46, -0.50, 0.40 }, H = { 20, -80, 0 }, lay = 0.9 } },
	{ 0.75, { Chest = { 7, 0, 0 }, B = { 0.48, -0.40, 0.40 }, H = { 20, -80, 0 }, lay = 1 } },
	{ 1.05, { Body = { -4, 0, 0, 0, -1.6, 0 }, Chest = { -8, 0, 0 }, Head = { -10, 0, 0 }, B = { 0.40, -0.84, 0.30 }, H = { 40, 90, 0 }, F = { 0, 0, 0, 0 }, lay = 2 } },
	{ 1.45, { B = { 0.40, -0.84, 0.30 }, lay = 2 } },
	{ 1.9, { lay = 0 } },
} })
sys("turn_over", { stay = true, top = 0.9, hit = 1.5, keys = { -- (Authority: an arm straight up, and the palm turns)
	{ 0.50, { Chest = { 4, -6, -2 }, Head = { 6, 4, 0 }, R = { 0.30, 0.74, 0.40 }, HR = { 20, 60, 0 }, FR = { 0.1, 0.1, 0.1, 0 } } },
	{ 0.90, { Chest = { 7, -8, -4 }, Head = { 10, 4, 0 }, R = { 0.14, 0.96, 0.10 }, HR = { 70, 60, 0 }, FR = { 0, 0, 0, 0 } } },
	{ 1.50, { Chest = { 9, -8, -5 }, Torso = { 3, 0, 0 }, Head = { 12, 4, 0 }, R = { 0.14, 0.97, 0.06 }, HR = { 76, -110, 0 }, FR = { 0.14, 0.18, 0.24, 0.1 }, L = { 0.34, -0.86, 0.1 } } },
} })
sys("write", { stay = true, top = 0.3, hit = 1.3, keys = { -- (Spatial Fracture: short straight strokes in the air)
	{ 0.30, { Chest = { 2, 4, 0 }, R = { 0.34, 0.12, 0.66, 10 }, HR = { 10, 40, 0 }, FR = { 0.05, 0.8, 1, 0.7 } } },
	{ 0.44, { Chest = { 0, 12, 0 }, R = { -0.16, 0.20, 0.70, 10 }, HR = { 10, 40, 0 } } },
	{ 0.60, { R = { -0.16, 0.20, 0.70, 10 } } },
	{ 0.74, { Chest = { 0, 4, 0 }, R = { 0.20, -0.20, 0.72, 10 } } },
	{ 0.90, { R = { 0.20, -0.20, 0.72, 10 } } },
	{ 1.04, { Chest = { 2, 0, 0 }, R = { 0.28, 0.30, 0.66, 10 } } },
	{ 1.12, { R = { 0.28, 0.30, 0.66, 10 } } },
	{ 1.30, { Body = { -2, 6, 0, 0, 0, 0.5 }, Chest = { -6, 16, 0 }, Head = { -8, -8, 0 }, R = { 0.06, -0.34, 0.92 }, HR = { 0, 60, 0 }, FR = { 0, 1, 1, 0.9 } } },
} })
sys("draw_in", { stay = true, top = 0.45, hit = 1.3, keys = { -- (Correction: as if it wound up a thread)
	{ 0.45, { Body = { -2, 6, 0, 0, 0, 0.5 }, Chest = { -3, 16, 0 }, Head = { -2, -10, 0 }, R = { 0.14, -0.10, 0.94 }, HR = { 10, -76, 0 }, FR = { 0, 0, 0.05, 0 }, aimR = 0.5 } },
	{ 1.30, { Body = { 2, -6, 0, 0, 0, -0.6 }, Chest = { 4, -8, 0 }, Head = { -4, 6, 0 }, R = { 0.26, -0.26, 0.42, 12 }, HR = { 30, -80, 0 }, FR = { 0.7, 0.78, 0.9, 0.5 }, aimR = 0 } },
} })
sys("command", { top = 0.25, hit = 0.55, total = 2.4, keys = { -- (Absolute Command: stop. Then the hand turns over)
	{ 0.25, { Chest = { 4, -6, 0 }, R = { 0.30, -0.20, 0.36, 14 }, HR = { 60, 90, 0 }, FR = { 0.1, 0.1, 0.1, 0 } } },
	{ 0.55, { Body = { -2, 4, 0, 0, 0, 0.5 }, Chest = { -2, 14, 0 }, Head = { -4, -8, 0 }, R = { 0.10, -0.02, 0.95 }, HR = { 84, 90, 0 }, FR = { 0, 0, 0, 0 }, aimR = 0.8 } },
	{ 1.35, { Chest = { -2, 14, 0 }, R = { 0.10, -0.02, 0.95 }, HR = { 84, 90, 0 }, FR = { 0, 0, 0, 0 }, aimR = 0.8 } },
	{ 1.65, { Chest = { -4, 18, 0 }, R = { 0.06, -0.02, 0.98 }, HR = { 0, -60, 0 }, FR = { 0, 0.1, 1, 0.6 }, aimR = 1 } },
	{ 2.05, { R = { 0.06, -0.02, 0.98 }, HR = { 0, -60, 0 }, FR = { 0, 0.1, 1, 0.6 }, aimR = 1 } },
} })
sys("there", { total = 0.3, hit = 0.05, keys = { { 0, { Body = { 0, 0, 0, 0, 0, 0 }, apart = 0.16 } }, { 0.3, { apart = 0 } } } })

-- ── the guardians' blows ──
local sen = function(id, o)
	act("sys_sentinel", id, o)
end
sen("overhead", { top = 0.85, hit = 1.05, total = 2.2, jolt = 1.3, keys = {
	{ 0.35, { Body = { -4, -6, 0, 0, -2.4, -0.6 }, Torso = { -8, -6, 0 }, Chest = { -6, -6, 0 }, R = { -0.04, -0.50, 0.62 }, GR = { 20, 6, 0 } } },
	{ 0.85, { Body = { 5, -4, 0, 0, 0.6, -1.2 }, Torso = { 7, -4, 0 }, Chest = { 8, -2, 0 }, Head = { -8, 4, 0 }, R = { -0.30, 0.84, 0.30, 20 }, GR = { 88, 0, 0 }, deep = 1.4, FootR = { 1.0, 0.2, -2.6, -10, -24 }, FootL = { 0.8, 0, 2.0, 0, -8 } } },
	{ 1.05, { Body = { -22, 4, 0, 0, -5.4, 2.4 }, Torso = { -24, 4, 0 }, Chest = { -20, 2, 0 }, Head = { 22, 0, 0 }, R = { -0.34, -0.52, 0.74 }, GR = { 30, 0, 0 }, deep = 1.4, FootR = { 1.2, 0, -3.0, -8, -28 }, FootL = { 1.0, 0, 4.6, 0, -8 } } },
	{ 1.60, { Body = { -22, 4, 0, 0, -5.8, 2.4 }, Torso = { -24, 4, 0 }, Chest = { -18, 2, 0 }, Head = { 14, 0, 0 }, R = { -0.34, -0.54, 0.72 }, GR = { 30, 0, 0 }, deep = 1.4, FootR = { 1.2, 0, -3.0, -8, -28 }, FootL = { 1.0, 0, 4.6, 0, -8 } } },
} })
sen("stuck", { stay = true, loop = true, tug = true, hit = 0.1, total = 2.8, keys = {
	{ 0.10, { Body = { -18, 4, 0, 0, -5.6, 1.6 }, Torso = { -22, 4, 0 }, Chest = { -16, 2, 0 }, Head = { 8, 0, 0 }, R = { -0.34, -0.56, 0.70 }, GR = { 26, 0, 0 }, deep = 1.4, FootR = { 1.2, 0, -3.0, -8, -28 }, FootL = { 1.0, 0, 4.6, 0, -8 } } },
} })
sen("sweep", { top = 0.80, hit = 1.02, total = 2.0, jolt = 0.5, keys = {
	{ 0.80, { Body = { -4, -44, 0, 0, -3.0, -0.6 }, Torso = { -6, -26, 0 }, Chest = { -6, -26, 0 }, Head = { 0, 74, 0 }, R = { 0.30, -0.66, -0.10 }, GR = { -4, -60, -80 }, FootR = { 1.6, 0, -2.6, 0, -50 }, FootL = { 1.0, 0, 2.2, 0, -30 } } },
	{ 1.02, { Body = { -8, 10, 0, 0, -4.2, 1.2 }, Torso = { -10, 10, 0 }, Chest = { -8, 14, 0 }, Head = { 2, -20, 0 }, R = { -0.12, -0.60, 0.72 }, GR = { -2, 10, -84 } } },
	{ 1.20, { Body = { -8, 58, 0, 0, -4.0, 0.6 }, Torso = { -8, 30, 0 }, Chest = { -6, 26, 0 }, Head = { 2, -60, 0 }, R = { -0.52, -0.48, 0.52 }, GR = { 0, 74, -84 }, FootR = { 1.2, 0, 3.4, 0, 20 }, FootL = { 1.4, 0, -1.6, 0, 6 } } },
	{ 1.50, { Body = { -6, 52, 0, 0, -3.6, 0.4 }, R = { -0.50, -0.50, 0.50 }, GR = { -6, 70, -70 } } },
} })
sen("thrust_ground", { top = 0.70, hit = 0.88, total = 2.0, jolt = 1.2, keys = {
	{ 0.70, { Body = { 4, 0, 0, 0, 0.8, 0 }, Torso = { 6, 0, 0 }, Chest = { 8, 0, 0 }, Head = { -8, 0, 0 }, R = { -0.40, 0.46, 0.62, 30 }, GR = { -92, 0, 0 }, deep = 6 } },
	{ 0.88, { Body = { -10, 0, 0, 0, -5.0, 0.6 }, Torso = { -14, 0, 0 }, Chest = { -12, 0, 0 }, Head = { -6, 0, 0 }, R = { -0.40, -0.30, 0.72, 20 }, GR = { -56, 0, 0 }, deep = 6, FootR = { 1.8, 0, -1.4, 0, -26 }, FootL = { 1.8, 0, 1.4, 0, -22 } } },
	{ 1.40, { Body = { -10, 0, 0, 0, -5.2, 0.6 }, R = { -0.40, -0.32, 0.72, 20 }, GR = { -56, 0, 0 }, deep = 6 } },
} })
sen("charge", { stay = true, hold = 0.9, top = 0.9, hit = 1.05, total = 1.4, run = true, keys = {
	{ 0.60, { Body = { -10, 30, 0, 0, -3.2, -0.4 }, Torso = { -14, 12, 0 }, Chest = { -10, 10, 0 }, Head = { 14, -40, 0 }, R = { 0.30, -0.78, -0.34 }, GR = { -8, 190, 0 }, two = 0, L = { 0.02, -0.34, 0.50, 20 }, GL = { 30, 40, 0 }, FootR = { 0.8, 0, -4.0, -14, -20 }, FootL = { 0.8, 0, 2.6, 0, -6 } } },
	{ 1.05, { Body = { -26, 26, 0, 0, -2.8, 1.6 }, Torso = { -16, 10, 0 }, Head = { 28, -36, 0 }, R = { 0.30, -0.80, -0.36 }, GR = { -4, 190, 0 }, two = 0, L = { 0.02, -0.30, 0.54, 20 } } },
} })
sen("stamp", { top = 0.62, hit = 0.78, total = 1.5, jolt = 1.1, keys = {
	{ 0.62, { Body = { 6, -4, -5, -1.0, 0.2, -0.6 }, Torso = { 4, 0, 4 }, Head = { -10, 4, 0 }, FootR = { 0.4, 7.0, 3.4, 16, -10 }, FootL = { 0.4, 0, 0, 0, -12 } } },
	{ 0.78, { Body = { -10, 4, 2, 0.6, -3.0, 1.2 }, Torso = { -12, 0, 0 }, Head = { 4, 0, 0 }, FootR = { 1.2, 0, 3.6, 0, -14 } } },
	{ 1.05, { Body = { -8, 4, 2, 0.6, -2.8, 1.0 }, FootR = { 1.2, 0, 3.6, 0, -14 } } },
} })
sen("guard", { stay = true, hit = 0.3, keys = { { 0.30, { Body = { -4, 0, 0, 0, -2.6, 0 }, Torso = { -6, 0, 0 }, Chest = { -2, 0, 0 }, Head = { -6, 0, 0 }, R = { 0.10, -0.06, 0.62, 20 }, GR = { 8, 84, 0 }, two = 0, L = { 0.44, -0.08, 0.62, 20 }, GL = { 20, 40, 0 }, FootR = { 1.4, 0, -2.0, 0, -22 }, FootL = { 1.4, 0, 1.8, 0, -18 } } } } })

local jud = function(id, o)
	act("sys_judicator", id, o)
end
jud("spread", { stay = true, hit = 0.7, keys = {
	{ 0.30, { Chest = { -5, 0, 0 }, B = { 0.1, -0.5, 0.6 } } },
	{ 0.70, { Torso = { 4, 0, 0 }, Chest = { 8, 0, 0 }, Head = { 6, 0, 0 }, B = { 0.97, 0.04, 0.02 }, H = { 20, -86, 0 }, F = { 0, 0.05, 0.1, 0 } } },
} })
jud("draw_line", { top = 1.05, hit = 1.5, total = 2.3, keys = {
	{ 0.30, { B = { 0.34, 0.36, 0.72 }, H = { 20, 60, 0 }, F = { 0, 0.6, 0.9, 0.5 } } },
	{ 0.60, { B = { 0.60, 0.30, 0.66 } } },
	{ 0.72, { B = { 0.60, 0.30, 0.66 } } },
	{ 1.00, { B = { 0.52, -0.40, 0.70 } } },
	{ 1.10, { B = { 0.52, -0.40, 0.70 }, F = { 0, 0.6, 0.9, 0.5 } } },
	{ 1.50, { Chest = { -10, 0, 0 }, Head = { -14, 0, 0 }, B = { -0.12, -0.30, 0.66, 14 }, H = { 0, 0, 0 }, F = { 1, 1, 1, 1 } } },
	{ 1.80, { Chest = { -9, 0, 0 }, B = { -0.12, -0.32, 0.64, 14 }, F = { 1, 1, 1, 1 } } },
} })
jud("cage", { top = 0.8, hit = 1.2, total = 2.0, keys = {
	{ 0.55, { Chest = { 8, 0, 0 }, Head = { 6, 0, 0 }, B = { 0.95, 0.20, 0.10 }, H = { 20, 86, 0 }, F = { 0, 0, 0.05, 0 } } },
	{ 0.80, { Chest = { 9, 0, 0 }, B = { 0.94, 0.24, 0.06 }, H = { 20, 86, 0 } } },
	{ 1.20, { Body = { -2, 0, 0, 0, -0.3, 0.3 }, Chest = { -10, 0, 0 }, Head = { -10, 0, 0 }, R = { -0.44, -0.14, 0.62, 18 }, L = { -0.44, -0.30, 0.56, 10 }, H = { 20, 86, 0 }, F = { 0, 0, 0.05, 0 } } },
	{ 1.50, { Chest = { -9, 0, 0 }, R = { -0.44, -0.16, 0.60, 18 }, L = { -0.44, -0.32, 0.54, 10 } } },
} })
jud("turn_beam", { top = 0.70, hit = 0.95, total = 1.9, keys = {
	{ 0.60, { Body = { 0, -14, 0 }, Chest = { 4, -16, 0 }, Head = { 0, 24, 0 }, R = { 0.44, -0.04, 0.30, 20 }, HR = { 0, 60, 0 }, FR = { 0, 0.3, 0.7, 0.5 } } },
	{ 0.95, { Body = { 0, 6, 0 }, Chest = { -4, 18, 0 }, Head = { -2, -20, 0 }, R = { 0.06, 0.0, 0.99 }, HR = { 0, 80, 0 }, FR = { 0, 0, 0.7, 0.5 }, aimR = 1, L = { 0.86, -0.24, -0.20 } } },
	{ 1.50, { Body = { 0, 6, 0 }, Chest = { -4, 16, 0 }, Head = { -2, -18, 0 }, R = { 0.06, 0.0, 0.98 }, HR = { 0, 80, 0 }, FR = { 0, 0, 0.7, 0.5 }, aimR = 1, L = { 0.86, -0.24, -0.20 } } },
} })
jud("press", { top = 0.75, hit = 1.0, total = 1.8, jolt = 0.4, keys = {
	{ 0.75, { Chest = { 10, 0, 0 }, Head = { 8, 0, 0 }, B = { 0.50, 0.78, 0.26 }, H = { 60, 90, 0 }, F = { 0, 0, 0, 0 } } },
	{ 1.00, { Torso = { -6, 0, 0 }, Chest = { -12, 0, 0 }, Head = { -12, 0, 0 }, B = { 0.40, -0.66, 0.58 }, H = { 50, 90, 0 }, F = { 0, 0, 0, 0 } } },
	{ 1.35, { Chest = { -12, 0, 0 }, B = { 0.40, -0.70, 0.54 }, H = { 50, 90, 0 } } },
} })

local hol = function(id, o)
	act("sys_hollow", id, o)
end
hol("sink", { stay = true, hit = 0.5, sinks = true, keys = {
	{ 0.16, { Body = { -24, 0, 0, 0, -5.0, 0 }, Torso = { -20, 0, 0 }, Head = { 10, 0, 0 }, B = { 0.4, -0.7, 0.5 }, hang = 0.4, look = 0 } },
	{ 0.50, { Body = { -8, 0, 0, 0, -50, 0 }, Torso = { -10, 0, 0 }, Head = { 20, 0, 0 }, B = { 0.3, 0.86, 0.1 }, hang = 1 } },
} })
hol("under", { stay = true, loop = true, sinks = true, hit = 0.1, total = 1, keys = { { 0, { Body = { -8, 0, 0, 0, -50, 0 }, Torso = { -10, 0, 0 }, B = { 0.3, 0.86, 0.1 }, hang = 1, look = 0 } }, { 1, { Body = { -8, 0, 0, 0, -50, 0 }, Torso = { -10, 0, 0 }, B = { 0.3, 0.86, 0.1 }, hang = 1, look = 0 } } } })
hol("emerge", { top = 0.74, hit = 0.88, total = 2.0, sinks = true, keys = {
	{ 0, { Body = { -40, 0, 0, 0, -48, 0 }, Torso = { -30, 0, 0 }, R = { 0.3, 0.8, 0.3 }, L = { 0.3, 0.5, 0.6 }, hang = 1 } },
	{ 0.40, { Body = { -44, 0, 0, 0, -8.6, 0 }, Torso = { -34, -6, 0 }, Chest = { -16, -10, 0 }, Head = { 40, 0, 0 }, PL = { 2.4, 1.4, 6, 1 }, L = { 0.3, -0.6, 0.6 }, R = { 0.6, 0.1, -0.2 }, GR = { 40, -30, 0 }, hang = 0 } },
	{ 0.74, { Body = { -14, -22, 0, 0, -3.4, -0.6 }, Torso = { -10, -24, 0 }, Chest = { -6, -26, 0 }, Head = { 10, 60, 0 }, PL = { 2.4, 4, 6, 0 }, R = { 0.66, 0.36, -0.56, 20 }, GR = { 60, -60, -60 }, L = { 0.3, -0.5, 0.6 } } },
	{ 0.88, { Body = { -26, 26, 0, 0, -4.6, 2.6 }, Torso = { -18, 22, 0 }, Chest = { -16, 24, 0 }, Head = { 26, -40, 0 }, R = { -0.10, -0.30, 0.94 }, GR = { -10, 40, -70 }, L = { 0.6, -0.4, -0.5 }, FootR = { 1.0, 0, 3.6, 0, -6 }, FootL = { 1.2, 0, -3.4, -20, -16 } } },
	{ 1.05, { Body = { -28, 44, 0, 0, -5.0, 2.6 }, Torso = { -20, 30, 0 }, Chest = { -16, 30, 0 }, R = { -0.56, -0.50, 0.50 }, GR = { -30, 100, -70 } } },
	{ 1.60, { Body = { -30, 30, 0, 0, -5.4, 2.2 }, Torso = { -26, 16, 0 }, Chest = { -20, 12, 0 }, Head = { -6, -10, 0 }, R = { -0.10, -0.80, 0.50 }, L = { 0.2, -0.86, 0.4 }, GR = { -50, 30, -20 }, FootR = { 1.0, 0, 3.6, 0, -6 }, FootL = { 1.2, 0, -3.4, -20, -16 } } },
} })
hol("dash_cut", { top = 0.62, hit = 0.76, total = 1.4, run = true, keys = {
	{ 0.50, { Body = { -46, 0, 0, 0, -8.0, -1.0 }, Torso = { -24, 0, 0 }, Chest = { -6, 0, 0 }, Head = { 56, 0, 0 }, P = { 2.2, 1.4, 5.4, 1 }, B = { 0.5, -0.6, 0.5 }, G = { 74, -40, 84 }, FootR = { 1.4, 0, -5.4, -34, -10 }, FootL = { 1.4, 0, -1.0, -10, -10 } } },
	{ 0.62, { Body = { -48, 0, 0, 0, -8.6, -1.6 }, P = { 2.2, 1.4, 5.4, 1 }, G = { 74, -40, 84 } } },
	{ 0.76, { Body = { -56, 8, 0, 0, -5.6, 4.6 }, Torso = { -14, 10, 0 }, Chest = { -6, 10, 0 }, Head = { 58, -14, 0 }, P = { 3, 4, 6, 0 }, R = { 0.40, 0.74, 0.20 }, L = { 0.50, -0.70, -0.24 }, GR = { 66, -14, -76 }, GL = { 30, 150, -80 }, FootR = { 0.6, 1.0, -7.2, -50, 0 }, FootL = { 0.6, 0, 5.0, 0, 0 } } },
	{ 0.98, { Body = { -40, 14, 0, 0, -5.8, 3.0 }, R = { -0.34, 0.30, 0.56 }, GR = { 20, 70, -80 }, FootR = { 1.0, 0, -4.6, -30, -10 } } },
} })
hol("cross_cut", { top = 0.55, hit = 0.68, total = 1.4, keys = {
	{ 0.55, { Body = { -2, 0, 0, 0, -1.0, -1.0 }, Torso = { 6, 0, 0 }, Chest = { 12, 0, 0 }, Head = { 6, 0, 0 }, B = { 0.70, 0.58, -0.26, 14 }, G = { 70, -40, -40 } } },
	{ 0.68, { Body = { -22, 0, 0, 0, -4.0, 2.4 }, Torso = { -20, 0, 0 }, Chest = { -18, 0, 0 }, Head = { 30, 0, 0 }, B = { -0.16, -0.24, 0.86 }, G = { -10, 50, -60 } } },
	{ 0.84, { Body = { -24, 0, 0, 0, -4.2, 2.2 }, B = { -0.44, -0.56, 0.50 }, G = { -30, 100, -60 } } },
} })
hol("still", { stay = true, hit = 0.6, keys = { { 0.60, { Body = { 0, 0, 0, 0, 0, 0 }, Torso = { 0, 0, 0 }, Chest = { 0, 0, 0 }, Head = { -14, 0, 0 }, B = { 0.16, -0.97, 0.04 }, G = { -84, 0, 0 }, Feet = { -0.3, 0, 0, 0, 0 }, look = 0 } } } })
hol("scatter", { stay = true, hit = 0.3, sinks = true, keys = { { 0.3, { apart = 0.7 } }, { 0.7, { apart = 1, Body = { -16, 0, 0, 0, -2.6, -0.6 } } } } })

local arc = function(id, o)
	act("sys_architect", id, o)
end
arc("build", { top = 0.75, hit = 0.98, total = 1.9, jolt = 0.3, crown = 1, keys = {
	{ 0.65, { Body = { -8, 0, 0, 0, -3.0, 0 }, Torso = { -10, 0, 0 }, Head = { -6, 0, 0 }, B = { 0.40, -0.84, 0.10 }, GR = { 40, 0, 0 }, GL = { -60, 0, 0 }, B2 = { 10, -20, 0 } } },
	{ 0.98, { Body = { 6, 0, 0, 0, 0.8, 0 }, Torso = { 8, 0, 0 }, Head = { 10, 0, 0 }, B = { 0.50, 0.42, 0.66 }, GR = { 90, 0, 0 }, GL = { 50, 0, 0 }, B2 = { 62, 0, 0 } } },
	{ 1.35, { Body = { 5, 0, 0, 0, 0.6, 0 }, B = { 0.50, 0.36, 0.66 }, GR = { 88, 0, 0 }, GL = { 46, 0, 0 }, B2 = { 58, 0, 0 } } },
} })
arc("raise_wall", { top = 0.55, hit = 1.05, total = 1.7, crown = 0.6, keys = {
	{ 0.50, { Body = { -8, 10, 0, 0, -2.0, 0 }, Torso = { -10, 6, 0 }, Head = { -10, -6, 0 }, L = { 0.34, -0.62, 0.54 }, GL = { -46, 0, 0 }, L2 = { -30, 10, 0 }, R2 = { -20, -10, 0 } } },
	{ 1.05, { Body = { 4, 2, 0, 0, 0.3, 0 }, Torso = { 6, 0, 0 }, Head = { 8, -4, 0 }, L = { 0.30, 0.30, 0.80 }, GL = { 20, 0, 0 }, L2 = { 50, 0, 0 }, R2 = { 30, 0, 0 } } },
} })
arc("drop_block", { top = 0.95, hit = 1.15, total = 2.3, jolt = 1.4, crown = 2, keys = {
	{ 0.90, { Body = { 8, 0, 0, 0, 1.4, 0 }, Torso = { 8, 0, 0 }, Chest = { 8, 0, 0 }, Head = { 14, 0, 0 }, B = { 0.10, 0.94, 0.10 }, GR = { 110, 0, 0 }, GL = { 120, 0, 0 }, B2 = { 80, 0, 0 }, Feet = { 0.8, 0.6, 0, -16, -10 } } },
	{ 1.15, { Body = { -30, 0, 0, 0, -5.4, 1.6 }, Torso = { -26, 0, 0 }, Chest = { -10, 0, 0 }, Head = { 20, 0, 0 }, R = { 0.34, 0.52, 0.66 }, L = { 0.24, 0.16, 0.92 }, GR = { 60, -50, 0 }, GL = { 50, 0, 0 }, B2 = { -10, 0, 0 }, Feet = { 1.6, 0, 0, 0, -18 }, FootL = { 1.6, 0, 2.6, 0, -18 } } },
	{ 1.65, { Body = { -30, 0, 0, 0, -5.6, 1.6 }, Torso = { -26, 0, 0 }, R = { 0.34, 0.50, 0.66 }, L = { 0.24, 0.14, 0.90 }, GR = { 62, -50, 0 }, GL = { 50, 0, 0 } } },
} })
arc("pull_row", { top = 0.85, hit = 1.20, total = 2.2, jolt = 0.6, crown = 1, keys = {
	{ 0.70, { Torso = { 6, 0, 0 }, Head = { 4, 0, 0 }, B = { 0.95, 0.10, 0.14 }, GR = { 60, -70, 0 }, GL = { 30, -70, 0 }, B2 = { 20, -50, 0 } } },
	{ 1.20, { Body = { -6, 0, 0, 0, -1.6, 0.6 }, Torso = { -10, 0, 0 }, Head = { -6, 0, 0 }, B = { -0.14, -0.06, 0.84, 10 }, GR = { 80, 10, 0 }, GL = { 60, 10, 0 }, B2 = { 10, 26, 0 } } },
	{ 1.60, { Body = { -6, 0, 0, 0, -1.6, 0.6 }, B = { -0.14, -0.08, 0.82, 10 }, GR = { 80, 10, 0 }, GL = { 60, 10, 0 }, B2 = { 10, 26, 0 } } },
} })
arc("lean", { stay = true, hit = 0.8, crown = -0.5, keys = { { 0.80, { Body = { -8, -8, -3, 0, -1.6, 0.6 }, Torso = { -10, -4, 0 }, Head = { -8, 6, 0 }, R = { 0.10, -0.24, 0.70, 10 }, GR = { 84, 0, 0 }, L = { 0.1, -0.16, 0.66, 20 }, GL = { -30, 60, 0 }, B2 = { -10, 0, 0 } } } } })

local vig = function(id, o)
	act("sys_vigil", id, o)
end
vig("statue", { stay = true, loop = true, still = true, hit = 0.1, total = 1, keys = { { 1, { Head = { -8, 0, 0 }, R = { 0.26, -0.5, 0.6 }, GR = { 90, 0, 0 }, L = { 0.12, -0.96, 0.08 }, Feet = { 0, 0, 0, 0, 0 }, look = 0 } } } })
vig("wake", { top = 0.4, hit = 0.9, total = 1.4, keys = {
	{ 0, { Head = { -8, 0, 0 }, R = { 0.26, -0.5, 0.6 }, GR = { 90, 0, 0 }, L = { 0.12, -0.96, 0.08 }, Feet = { 0, 0, 0, 0, 0 } } },
	{ 0.40, { Head = { 8, -12, 0 }, Chest = { 6, 0, 0 } } },
	{ 0.65, { Body = { -6, 0, 0, 0, 0.6, 1.0 }, FootL = { 0.3, 3.2, 3.4, 14, 0 } } },
	{ 0.90, { Body = { -10, 0, 0, 0, -2.2, 2.4 }, Torso = { -6, 0, 0 }, FootL = { 0.4, 0, 4.4, 0, 0 } } },
} })
vig("chop", { top = 0.55, hit = 0.70, total = 1.4, jolt = 0.6, keys = {
	{ 0.55, { Body = { 5, -12, 0, 0, 0.2, -1.0 }, Torso = { 6, -8, 0 }, Chest = { 8, -8, 0 }, R = { 0.06, 0.80, 0.22 }, GR = { 94, 0, 0 }, L = { 0.0, 0.2, 0.7 } } },
	{ 0.70, { Body = { -20, 8, 0, 0, -3.4, 2.2 }, Torso = { -20, 8, 0 }, Chest = { -14, 8, 0 }, Head = { 20, -8, 0 }, R = { -0.10, -0.42, 0.84 }, GR = { 24, 0, 0 }, FootR = { 0.6, 0, -3.0, -14, -18 }, FootL = { 0.6, 0, 3.8, 0, -4 } } },
	{ 1.00, { Body = { -20, 8, 0, 0, -3.6, 2.2 }, R = { -0.10, -0.44, 0.82 }, GR = { 24, 0, 0 }, FootR = { 0.6, 0, -3.0, -14, -18 }, FootL = { 0.6, 0, 3.8, 0, -4 } } },
} })
vig("jab", { top = 0.50, hit = 0.62, total = 1.2, keys = {
	{ 0.50, { Body = { -2, -24, 0, 0, -1.8, -1.4 }, Chest = { 0, -18, 0 }, Head = { 0, 36, 0 }, R = { 0.34, -0.50, -0.34 }, GR = { 6, 38, 0 }, L = { 0.0, -0.3, 0.7 } } },
	{ 0.62, { Body = { -14, 12, 0, 0, -3.0, 3.2 }, Torso = { -6, 10, 0 }, Chest = { -6, 16, 0 }, Head = { 12, -30, 0 }, R = { 0.06, -0.24, 0.95 }, GR = { 22, -36, 0 }, FootR = { 0.6, 0, -3.4, -18, -18 }, FootL = { 0.6, 0, 4.6, 0, -4 } } },
	{ 0.80, { Body = { -14, 12, 0, 0, -3.0, 3.0 }, R = { 0.06, -0.26, 0.92 }, GR = { 22, -36, 0 } } },
} })
vig("sweep", { top = 0.58, hit = 0.74, total = 1.5, keys = {
	{ 0.58, { Body = { -2, -34, 0, 0, -2.0, -0.4 }, Torso = { 0, -20, 0 }, Chest = { 0, -18, 0 }, Head = { 0, 58, 0 }, R = { 0.56, -0.40, -0.10 }, GR = { 4, -50, -86 } } },
	{ 0.74, { Body = { -8, 14, 0, 0, -3.0, 1.2 }, Torso = { -8, 12, 0 }, Chest = { -6, 16, 0 }, Head = { 4, -26, 0 }, R = { -0.06, -0.44, 0.84 }, GR = { 10, 14, -86 } } },
	{ 0.90, { Body = { -6, 44, 0, 0, -2.6, 0.8 }, Torso = { -4, 24, 0 }, Head = { 4, -50, 0 }, R = { -0.50, -0.44, 0.50 }, GR = { 10, 76, -80 } } },
} })
local sha = function(id, o)
	act("sys_shard", id, o)
end
sha("glare", { top = 0.7, hit = 0.9, total = 1.5, keys = {
	{ 0.70, { Body = { 10, 0, 0, 0, 1.0, -3.0 }, lids = { 1.1 }, bits = { 0.55 } } },
	{ 0.90, { Body = { -8, 0, 0, 0, 0, 3.4 }, lids = { 1.7 }, bits = { 2.0 } } },
} })
sha("burst", { top = 0.75, hit = 0.9, total = 1.6, keys = {
	{ 0.40, { Body = { 0, 60, 0, 0, 1.6, 0 }, lids = { -0.4 }, bits = { 0.5 } } },
	{ 0.75, { Body = { 0, 260, 0, 0, 2.2, 0 }, lids = { -0.8 }, bits = { 0.2 } } },
	{ 0.90, { Body = { 0, 360, 0, 0, 0, 0 }, lids = { 2.0 }, bits = { 2.4 } } },
	{ 1.20, { Body = { 0, 360, 0 }, lids = { 1.6 }, bits = { 2.0 } } },
	{ 1.6, { Body = { 0, 360, 0 } } },
} })

-- which act an id of Beneath/Attacks is (and what the server says besides). Anything else: the body's own plain blow
Anim.IDS = {
	sen_cleave = "overhead", sen_sweep = "sweep", sen_charge = "charge", sen_stamp = "stamp",
	jud_figure = "draw_line", jud_lances = "turn_beam", jud_grid = "cage",
	hol_behind = "emerge", hol_run = "dash_cut", hol_hands = "still",
	arc_wall = "raise_wall", arc_pillars = "build", arc_press = "pull_row", arc_sentence = "drop_block",
	sys_hand = "push_down", sys_flick = "flick", sys_ring = "ring_drop", sys_there = "sweep_right",
	authority = "turn_over", nullify = "call_core", execution = "close_fist", fracture = "write", replicate = "pull_up",
	correct = "draw_in", command = "command", adapt_near = "throw_open", adapt_far = "point", adapt_side = "push_down_left",
	fail_gather = "come_together", fail_rays = "open_chest", fail_hands = "push_down", sphere = "hold_open",
	down = "fall", scatter = "break_apart", misses = "stagger",
}
local PLAIN = { the_system = "slam_both", sys_sentinel = "overhead", sys_judicator = "press", sys_hollow = "cross_cut", sys_architect = "drop_block", sys_vigil = "chop", sys_shard = "glare" }
Anim.PLAIN = PLAIN
local function find(who: string, id: string): any
	local own, all = ACTS[who] or {}, ACTS.all
	return own[id] or all[id] or own[Anim.IDS[id] or ""] or all[Anim.IDS[id] or ""]
end
function Anim.act(who: string, id: string): any
	return find(who, id) or find(who, PLAIN[who] or "idle")
end
function Anim.secs(who: string, id: string): (number, number)
	local a = Anim.act(who, id)
	return a.total, a.hit
end

-- ── the line through the poses ──
-- for each channel { times, values, slopes in, slopes out }: smooth, never beyond a pose, and at `hit` at full speed
local function lines(who: string, a: any): any
	a.lines = a.lines or {}
	local L = a.lines[who]
	if L then
		return L
	end
	L = {}
	local stand = STANCE[who] or {}
	local names = {}
	for _, key in a.keys do
		for name in key[2] do
			names[name] = true
		end
	end
	for name in names do
		local T, Y = {}, {}
		for _, key in a.keys do
			local v = key[2][name]
			if v then
				table.insert(T, key[1])
				table.insert(Y, v)
			end
		end
		local base = stand[name] or {}
		if T[1] > 0 then
			table.insert(T, 1, 0)
			table.insert(Y, 1, base)
		end
		if T[#T] < a.total then
			table.insert(T, a.total)
			table.insert(Y, if a.stay then Y[#Y] else base)
		end
		local n = 0
		for _, v in Y do
			n = max(n, #v)
		end
		local In, Out = {}, {}
		for c = 1, n do
			local d = {}
			for i = 1, #T - 1 do
				d[i] = ((Y[i + 1][c] or 0) - (Y[i][c] or 0)) / max(1e-4, T[i + 1] - T[i])
			end
			In[c], Out[c] = {}, {}
			for i = 1, #T do
				local m = 0
				if i > 1 and i < #T and d[i - 1] * d[i] > 0 then
					local h0, h1 = T[i] - T[i - 1], T[i + 1] - T[i]
					local w1, w2 = 2 * h1 + h0, h1 + 2 * h0
					m = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
				end
				In[c][i], Out[c][i] = m, m
				if abs(T[i] - a.hit) < 1e-3 and a.top < a.hit and i > 1 then
					In[c][i] = d[i - 1] * 1.5
				end
			end
		end
		L[name] = { t = T, y = Y, i = In, o = Out, n = n }
	end
	a.lines[who] = L
	return L
end
local function along(line: any, t: number): { number }
	local T, n = line.t, line.n
	local i = 1
	while i < #T - 1 and t > T[i + 1] do
		i += 1
	end
	local h = T[i + 1] and (T[i + 1] - T[i]) or 1
	local u = clamp((t - T[i]) / max(h, 1e-4), 0, 1)
	local a, b = line.y[i], line.y[i + 1] or line.y[i]
	local u2, u3 = u * u, u * u * u
	local out = table.create(n, 0)
	for c = 1, n do
		out[c] = (2 * u3 - 3 * u2 + 1) * (a[c] or 0) + (u3 - 2 * u2 + u) * h * line.o[c][i] + (3 * u2 - 2 * u3) * (b[c] or 0) + (u3 - u2) * h * (line.i[c][i + 1] or 0)
	end
	return out
end
-- (the hips go first, the hands come after: seconds early (+) or late, at neither end and not at the blow)
local LEAD = { Body = 0.05, Torso = 0.025, Head = -0.05, R = -0.02, L = -0.03, HR = -0.05, HL = -0.05, GR = -0.045, GL = -0.045, FootR = 0.04, FootL = 0.04, hang = 0.03 }

local function copy(C: any): any
	local out = {}
	for name, v in C do
		out[name] = table.clone(v)
	end
	return out
end
local function blend(A: any, B: any, w: number): any -- (A, and w of the way to B)
	if w <= 0 then
		return A
	elseif w >= 1 then
		return B
	end
	local out = {}
	for name, a in A do
		local b = B[name]
		local v = {}
		for c = 1, max(#a, if b then #b else 0) do
			local x, y = a[c] or 0, if b then b[c] or 0 else 0
			v[c] = x + (y - x) * w
		end
		out[name] = v
	end
	for name, b in B do
		if not A[name] then
			local v = {}
			for c = 1, #b do
				v[c] = b[c] * w
			end
			out[name] = v
		end
	end
	return out
end
local function plus(C: any, name: string, ...: number)
	local v = C[name]
	if not v then
		v = {}
		C[name] = v
	end
	for c = 1, select("#", ...) do
		v[c] = (v[c] or 0) + (select(c, ...)) :: number
	end
end

-- what an act's poses make of the stance, t seconds into it
local function sample(who: string, a: any, t: number): any
	local C = copy(STANCE[who] or {})
	t = clamp(t, 0, a.total)
	local u = if t <= a.hit then t / max(a.hit, 1e-3) else (t - a.hit) / max(a.total - a.hit, 1e-3)
	local bump = sin(clamp(u, 0, 1) * pi)
	for name, line in lines(who, a) do
		if (name == "GR" or name == "GL") and not C[name] then
			continue -- (it holds nothing)
		end
		local late = LEAD[name]
		C[name] = along(line, if late then clamp(t + late * bump, 0, a.total) else t)
	end
	return C
end
Anim.sample = sample

-- ══ WHAT IS ALWAYS THERE ═════════════════════════════════════════════════════
-- breath and weight, over whatever it does (`still` 0..1: none of it)
local function breathe(who: string, B: any, C: any, t: number, much: number)
	if who == "sys_shard" then
		plus(C, "Body", sin(t * 0.9) * 3 * much, sin(t * 0.53) * 7 * much, sin(t * 0.7 + 1) * 3 * much, 0, sin(t * 1.25) * 0.9 * much, 0)
		return
	end
	local b = sin(t * 1.15)
	plus(C, "Chest", 1.1 * b * much)
	plus(C, "Torso", -0.5 * sin(t * 1.15 - 0.5) * much, 0.9 * sin(t * 0.37) * much)
	plus(C, "Head", -0.9 * sin(t * 1.15 - 0.9) * much, 1.6 * sin(t * 0.29 + 1) * much)
	local hang = (C.hang and C.hang[1]) or 0
	plus(C, "Body", 0, 0, 0.35 * sin(t * 0.41) * much, 0.16 * sin(t * 0.41) * much, ((0.10 * b - 0.10) * (1 - hang) + 0.9 * sin(t * 0.55) * hang) * much)
	for _, s in { "R", "L" } do
		if C[s] and not (C["P" .. s] and (C["P" .. s][4] or 0) > 0.5) then
			plus(C, s, 0.006 * sin(t * 1.15 - 0.7) * much, 0.010 * sin(t * 1.15 - 0.4) * much)
		end
	end
	if who == "sys_judicator" then
		plus(C, "Body", 0, 0, 0, 0, 0.35 + 0.35 * sin(t * 0.8), 0)
	end
end
-- a walk: p where it is in its stride (0..1), w how much of it, far how long the stride is (studs of a 32-stud body)
local function stride(who: string, B: any, C: any, p: number, w: number, far: number)
	if who == "sys_shard" or w <= 0 then
		if who == "sys_shard" then
			plus(C, "Body", -16 * w)
		end
		return
	end
	if who == "sys_judicator" then
		plus(C, "Body", -5 * w, 0, 2 * sin(p * 2 * pi) * w, 0, 0.5 * w)
		plus(C, "Chest", -2 * w)
		return
	end
	local DUTY = 0.60 -- (how much of the time a foot is on the floor: there it goes with the floor)
	for i, s in { "R", "L" } do
		local q = (p + (i - 1) * 0.5) % 1
		local z, y, pitch
		if q < DUTY then
			z = (0.5 - q / DUTY) * far * DUTY
			y = 0
			pitch = if q > DUTY * 0.72 then -26 * smooth((q / DUTY - 0.72) / 0.28) else if q < DUTY * 0.14 then 14 * (1 - q / DUTY / 0.14) else 0
		else
			local e = (q - DUTY) / (1 - DUTY)
			z = (-0.5 + smooth(e)) * far * DUTY
			y = sin(e * pi) * (1.1 + far * 0.10)
			pitch = -26 * (1 - smooth(e * 1.6)) + 14 * smooth((e - 0.5) * 2)
		end
		local F = C["Foot" .. s] or {}
		-- (the stance's own spread of the feet goes as it walks)
		C["Foot" .. s] = { (F[1] or 0) * (1 - 0.6 * w), (F[2] or 0) + y * w, (F[3] or 0) * (1 - w) + z * w, (F[4] or 0) * (1 - w) + pitch * w, (F[5] or 0) * (1 - 0.5 * w) }
	end
	local a = p * 2 * pi
	local sway = sin(a - 0.9)
	local drop = -cos((p * 2 % 1) * 2 * pi) -- (lowest as a foot takes the weight)
	local hv = clamp(far / 12, 0.4, 1.5)
	plus(C, "Body", -3.5 * w, -7 * cos(a) * w, 2.4 * sway * w, 0.55 * sway * w, (-0.55 + 0.45 * drop) * hv * w, 0)
	plus(C, "Torso", -2 * w, 5 * cos(a) * w, -1.6 * sway * w)
	plus(C, "Chest", 0, 7 * cos(a) * w, -1.2 * sway * w)
	plus(C, "Head", 2 * w, -5 * cos(a) * w)
	local two = (C.two and C.two[1]) or 0
	local arm = if who == "the_system" then 0.20 elseif who == "sys_hollow" then 0.10 elseif who == "sys_vigil" then 0.06 else 0.05
	plus(C, "R", 0, 0, -arm * cos(a) * w)
	if two < 0.5 then
		plus(C, "L", 0, 0, (if who == "sys_vigil" then 0.22 else arm) * cos(a) * w)
	end
end
Anim.stride = stride

-- ══ FROM CHANNELS TO JOINTS ══════════════════════════════════════════════════
local function get(C: any, name: string, c: number?): number
	local v = C[name]
	return v and v[c or 1] or 0
end
local CURL1, CURL2 = 78, 92
local function fingers(P: any, B: any, s: string, f: any, k: number)
	if not B.at["Index" .. s] then
		return
	end
	local side = if s == "R" then -1 else 1
	for i, name in { "Index", "Middle", "Rest" } do
		local c = f[i] or 0
		P[name .. s] = ANG(rad((if i == 1 then 5 elseif i == 3 then -6 else 0) * (1 - c)), 0, rad(side * CURL1 * c))
		P[name .. s .. "2"] = ANG(0, 0, rad(side * CURL2 * c))
	end
	local c = f[4] or 0
	P["Thumb" .. s] = ANG(rad(-16 * c), rad(side * -46 * c), rad(side * (52 * c - 8)))
end

-- X: { t, aim, look, rings = { angle x 4 }, wide, slow, rise, form }. k: how much bigger than it was made
local function solve(who: string, B: any, C: any, X: any): any
	local P: { [string]: CFrame } = {}
	local at, u, t = B.at, B.u, X.t or 0
	local function put(name: string, cf: CFrame)
		P[name] = cf
	end
	local b = C.Body or {}
	local up = (b[5] or 0)
	if X.lift and up > 0 then
		up *= X.lift
	end
	if up < 0 and not at.FootR then
		up *= 0.3 + 0.7 * clamp(get(C, "hang") * 2, 0, 1) -- (a robe to the floor: it can't go far down)
	end
	put("Body", CF((b[4] or 0) * u, up * u, -(b[6] or 0) * u) * deg(b))
	if who == "sys_shard" then
		local lids, bits = get(C, "lids"), get(C, "bits")
		local blink = max(0, 1 - abs((t * 0.31 % 1) - 0.5) * 60)
		local o = (3 + 11 * lids) * (1 - blink)
		put("LidU", ANG(rad(-blink * 9 + o), 0, 0))
		if at.Arc then
			put("Arc", ANG(rad(7 * sin(t * 0.6)), rad(9 * sin(t * 0.43 + 1)), t * (0.35 + 1.5 * (X.busy or 0))))
		end
		put("LidD", ANG(rad(blink * 9 - o), 0, 0))
		if X.look then
			local v = P.Body:Inverse() * (X.look - at.Body)
			local q = V(v.X, v.Y, 0) / max(1, v.Magnitude)
			put("Iris", CF(clamp(q.X, -0.5, 0.5) * 0.36, clamp(q.Y, -0.5, 0.5) * 0.30, -0.10 * lids))
		else
			put("Iris", CF(0, 0, -0.10 * lids))
		end
		for i = 1, 5 do
			local w = at["Bit" .. i] - at.Body
			local flat = V(w.X, 0, w.Z).Unit
			local R = ANG(0, t * (0.5 + 0.5 * max(0, bits)), 0)
			local far = R * (w + flat * (bits * 1.1 * (0.8 + 0.1 * i)) + V(0, 0.14 * sin(t * 1.7 + i * 2), 0))
			put("Bit" .. i, CF(far - w) * R * ANG(sin(t + i) * 0.3, 0, cos(t * 0.8 + i) * 0.3))
		end
		return P
	end
	put("Torso", deg(C.Torso or {}))
	put("Chest", deg(C.Chest or {}))
	local W: { [string]: CFrame } = {}
	W.Body = CF(at.Body) * P.Body
	W.Torso = W.Body * CF(at.Torso - at.Body) * P.Torso
	W.Chest = W.Torso * CF(at.Chest - at.Torso) * P.Chest
	local chest = W.Chest
	-- the head: toward whoever it looks at, as far as a neck goes
	local head = deg(C.Head or {})
	local look = get(C, "look")
	if X.look and look > 0 then
		local v = (chest * CF(at.Head - at.Chest)):Inverse() * (X.look - V(0, 0, 0))
		local flat = max(1e-3, sqrt(v.X * v.X + v.Z * v.Z))
		local yaw = math.atan2(-v.X, -v.Z)
		if abs(yaw) > 2.4 then
			yaw = 0 -- (behind it: it doesn't try)
		end
		local pitch = math.atan2(v.Y - B.u * 2, flat)
		head = ANG(0, clamp(yaw, -1.15, 1.15) * look, 0) * ANG(clamp(pitch, -0.7, 0.6) * look, 0, 0) * head
	end
	put("Head", head)
	if at.Gaze then
		local v = X.look and (chest * CF(at.Head - at.Chest) * head):Inverse() * X.look
		local m = v and max(1, v.Magnitude) or 1
		put("Gaze", if v then CF(clamp(v.X / m, -0.6, 0.6) * 0.24, clamp(v.Y / m, -0.6, 0.6) * 0.14, 0) else ID)
	end

	-- (what hangs in the air or comes out of the floor isn't kept over it: how far under it may be)
	local free = clamp(get(C, "hang") - 0.06, 0, 1) * 64 * u
	-- the arms
	local gripR: CFrame? = nil
	for i, s in { "R", "L" } do
		local L = B.arm[s]
		if L then
			local sd = if s == "R" then 1 else -1
			local from = at["Arm" .. s] - at.Chest
			local h = C[s] or { 0.2, -0.95, 0.1 }
			local o = V((h[1] or 0) * sd, h[2] or 0, -(h[3] or 0))
			local aim = get(C, "aim" .. s)
			if aim > 0 and X.aim then
				local v = chest:Inverse() * X.aim - from
				v = V(v.X, v.Y, min(v.Z, -0.2 * v.Magnitude)) -- (not through itself)
				local w = o.Unit:Lerp(v.Unit, aim)
				o = w.Unit * o.Magnitude
			end
			local to = from + o * L.len
			local plant = C["P" .. s]
			local on = plant and plant[4] or 0
			if on > 0 then
				local g = chest:Inverse() * V(at["Arm" .. s].X * 0.55 + sd * (plant[1] or 0) * u, (plant[2] or 0) * u, -(plant[3] or 0) * u)
				to = to:Lerp(g, min(1, on))
			end
			do -- (and never in the floor, except what is planted there)
				local w = chest * to
				local least = 1.3 * u * (1 - min(1, on)) - free
				if w.Y < least then
					to = chest:Inverse() * V(w.X, least, w.Z)
				end
			end
			-- (the elbow: out and back as it hangs, out and forward over the head)
			local y = clamp(o.Y, -1, 1)
			local pole = V(sd * (0.62 + 0.3 * max(0, y)), -0.45 + 0.1 * y, 0.62 - 1.0 * max(0, y + 0.1))
			local n = (to - from).Unit
			pole = CFrame.fromAxisAngle(n, rad((h[4] or 0) * 2.2) * -sd) * pole
			local two = if s == "L" and gripR and B.points.Grip2 and B.points.GripL then get(C, "two") else 0
			local G = C["G" .. s]
			local hold: CFrame? = if G then ANG(rad(G[1] or 0), rad((G[2] or 0) * sd), rad((G[3] or 0) * sd)) else nil
			if two > 0 and gripR then
				-- (the left one where the weapon is, a hand's width behind the right)
				local g2 = gripR * (B.points.Grip2.at - at.Weapon)
				local wrist = g2 - gripR.Rotation * (B.points.GripL.at - at.HandL)
				to = to:Lerp(wrist, two)
				hold = (hold or ID):Lerp(gripR.Rotation, two)
			end
			local R1, R2, tip = reach(L, from, to, pole)
			put("Arm" .. s, R1)
			put("Fore" .. s, R1:Inverse() * R2)
			if hold then
				local tool = if s == "R" then "Weapon" else "WeaponL"
				if B.far[tool] then
					-- (no corner of what it holds is in the floor, or only as deep as it may be)
					local rot = chest.Rotation * hold
					local floor_ = (0.15 - get(C, "deep")) * u - free
					for _ = 1, 5 do
						local y0 = (chest * tip + rot * (at[tool] - at["Hand" .. s])).Y
						local turn, axis = 0, nil
						for _, q in B.far[tool] do
							local m = q.Magnitude
							local d = (rot * q).Y / m
							local least = (floor_ - y0) / m
							if d < least - 1e-4 then
								local e = math.asin(min(least, 0.98)) - math.asin(clamp(d, -1, 1))
								if e > turn then
									turn, axis = e, (rot * q):Cross(V(0, 1, 0))
									axis = if axis.Magnitude > 0.02 * m then axis else rot.RightVector -- (it points straight down)
								end
							end
						end
						if not axis or axis.Magnitude < 1e-3 then
							break
						end
						rot = CFrame.fromAxisAngle(axis.Unit, min(turn, 1.2)) * rot
					end
					hold = chest.Rotation:Inverse() * rot
				end
				put("Hand" .. s, R2:Inverse() * hold :: CFrame)
				if s == "R" and at.Weapon then
					gripR = CF(tip) * hold :: CFrame * CF(at.Weapon - at.HandR)
				end
			else
				local H = C["H" .. s] or {}
				put("Hand" .. s, ANG(rad(H[1] or 0), rad((H[2] or 0) * sd), rad((H[3] or 0) * sd)))
			end
			fingers(P, B, s, C["F" .. s] or {}, 1)
			-- the architect's short ones: turned as they are drawn
			local h2 = C[s .. "2"]
			if B.arm2[s] then
				h2 = h2 or {}
				put("Arm" .. s .. "2", ANG(rad((h2[1] or 0) * 0.55), rad((h2[2] or 0) * sd), 0))
				put("Fore" .. s .. "2", ANG(rad((h2[1] or 0) * 0.6 + 3 * sin(t * 1.3 + i)), rad((h2[2] or 0) * sd * 0.4), 0))
				put("Hand" .. s .. "2", ANG(rad(6 * sin(t * 1.7 + i * 2)), 0, 0))
			end
		end
	end

	-- the legs: each foot where it is to be
	local hang = clamp(get(C, "hang"), 0, 1)
	for _, s in { "R", "L" } do
		local L = B.leg[s]
		if L then
			local sd = if s == "R" then 1 else -1
			local f = C["Foot" .. s] or {}
			local o = V((f[1] or 0) * sd, f[2] or 0, -(f[3] or 0)) * u
			local hip = W.Body * (at["Leg" .. s] - at.Body)
			local rot = ANG(0, rad((f[5] or 0) * sd), 0) * ANG(rad(f[4] or 0), 0, 0)
			local goal = at["Foot" .. s] + o
			local pole = ANG(0, rad((f[5] or 0) * sd), 0) * V(0.10 * sd, 0, -1)
			if hang > 0 then
				goal = goal:Lerp(W.Body * (at["Foot" .. s] - at.Body + o), hang)
				rot = rot:Lerp(W.Body.Rotation * rot, hang)
				pole = pole:Lerp(W.Body.Rotation * pole, hang)
			end
			-- (never with its ankle, its toes or its heel in the floor: a foot that tips goes up on them)
			do
				local sole, a = B.sole[s], rad(f[4] or 0)
				local low = at["Foot" .. s].Y * cos(a) + (if sole then max(sole[1] * sin(a), sole[2] * sin(a), 0) else 0)
				goal = V(goal.X, max(goal.Y, low - free), goal.Z)
			end
			local Rb = W.Body.Rotation:Inverse()
			local R1, R2 = reach(L, hip, goal, pole)
			put("Leg" .. s, Rb * R1)
			put("Shin" .. s, R1:Inverse() * R2)
			put("Foot" .. s, R2:Inverse() * rot)
		end
	end

	-- (the plates of a shoulder go up with the arm under them, by less than half)
	for _, s in { "R", "L" } do
		if at["PlSh" .. s] and P["Arm" .. s] then
			local was = (at["Fore" .. s] - at["Arm" .. s]).Unit
			local now = P["Arm" .. s]:VectorToWorldSpace(was)
			local ax = was:Cross(now)
			if ax.Magnitude > 1e-3 then
				local a = math.atan2(ax.Magnitude, was:Dot(now))
				put("PlSh" .. s, CFrame.fromAxisAngle(ax.Unit, math.min(a * 0.38, 0.75)))
			end
		end
	end

	-- cloth and slabs hang down, whatever the body does, and come after it
	local lean = (b[1] or 0) + get(C, "Torso") + get(C, "Chest")
	local swing = X.swing or ZERO -- (how fast the body goes, its own way: what hangs stays behind)
	local function hangs(name: string, k: number, side: number?, free: number?)
		if at[name] then
			local w = sin(t * 1.3 + k * 1.9) * (1.4 + k * 0.3)
			local back = clamp(-swing.Z * 1.6, -24, 24)
			local out = clamp(-swing.X * 1.4, -18, 18)
			put(name, ANG(rad(clamp(-lean * (free or 0.5), -50, 50) + w - back), 0, rad(out + (side or 0) * 2 + sin(t * 1.1 + k) * 0.8)))
		end
	end
	hangs("Drape", 1, 0, if lean < 0 then 0.55 else 0.9)
	hangs("Drape2", 2, 0, 0.1)
	hangs("StoleR", 3, 1, if lean > 0 then 0.55 else 0.9)
	hangs("StoleL", 4, -1, if lean > 0 then 0.55 else 0.9)
	hangs("ClothB", 1, 0, 0.7)
	local legR, legL = get(C, "FootR", 3), get(C, "FootL", 3)
	if at.RobeF then
		local hips = (b[1] or 0)
		put("RobeF", ANG(rad(-hips + max(0, max(legR, legL)) * 3.2 + sin(t * 1.2) * 1.2 + clamp(swing.Z * 1.4, -16, 4)), 0, rad(-(b[3] or 0))))
		put("RobeB", ANG(rad(-hips - max(0, -min(legR, legL)) * 3.2 - sin(t * 1.2 + 1) * 1.2 + clamp(swing.Z * 1.4, -4, 22)), 0, rad(-(b[3] or 0))))
		put("RobeR", ANG(rad(-hips), 0, rad(-(b[3] or 0) + 1.4 * sin(t * 1.1 + 2))))
		put("RobeL", ANG(rad(-hips), 0, rad(-(b[3] or 0) - 1.4 * sin(t * 1.1 + 3))))
	elseif at.ClothF then
		local hips = (b[1] or 0)
		local low = (if up < -4 then 40 else 0)
		put("ClothF", ANG(rad(-hips * 0.9 + max(0, max(legR, legL)) * 5 + low + sin(t * 1.9) * 3), 0, 0))
		put("ClothR", ANG(rad(-hips * 0.8 + legR * 4 + sin(t * 1.7) * 3), 0, rad(4)))
		put("ClothL", ANG(rad(-hips * 0.8 + legL * 4 + sin(t * 1.5 + 1) * 3), 0, rad(-4)))
	end

	-- what hangs in the air round it
	if at.FrameHead then
		local q = X.busy or 0
		put("FrameHead", CF(0, 0.12 * sin(t * 0.9), 0) * ANG(0, 0, t * (0.22 + 0.9 * q)))
		put("FrameHead2", CF(0, 0.10 * sin(t * 0.7 + 1), 0) * ANG(rad(6 * sin(t * 0.5)), 0, -t * (0.14 + 0.6 * q)))
		put("FrameR", ANG(rad(8 * sin(t * 0.8)), t * (0.5 + 1.6 * q), 0))
		put("FrameL", ANG(rad(8 * sin(t * 0.7 + 2)), -t * (0.45 + 1.6 * q), 0))
	end
	if at.Crown then
		local c = X.crown or 0
		put("Crown", CF(0, (0.25 * sin(t * 0.8) + c * 0.7) * 1, 0) * ANG(rad(-lean * 0.6), t * 0.16, 0))
		for i = 1, 6 do
			local w = at["Block" .. i] - at.Crown
			local flat = V(w.X, 0, w.Z).Unit
			put("Block" .. i, CF(flat * (0.5 * max(0, c) + 0.1 * sin(t + i)) + V(0, 0.22 * sin(t * 0.9 + i * 1.1) + 0.3 * c * sin(i * 2.4), 0)) * ANG(0.06 * sin(t * 0.6 + i), 0, 0.06 * cos(t * 0.7 + i)))
		end
		for i = 1, 3 do
			put("Plumb" .. i, ANG(0.05 * sin(t * 1.1 + i), 0, 0.05 * cos(t * 0.9 + i)))
		end
	end

	if at.Halo then
		-- the rings keep behind its chest, and lean only a little as it leans
		local c0 = at.Chest
		local moved = chest.Position - c0
		local _, yaw = chest:ToOrientation()
		put("Halo", CF(moved) * CF(V(0, c0.Y, 0) - V(0, at.Halo.Y, 0)) * ANG(0, yaw * 0.6, 0) * ANG(rad(lean * 0.25), 0, 0) * CF(V(0, at.Halo.Y, 0) - V(0, c0.Y, 0)))
		local lay = get(C, "lay")
		local wide, broke = X.wide or 0, X.broke or 0
		for i, r in RINGS do
			local turn = (X.rings and X.rings[i]) or rad(r.speed) * t
			local nod = ANG(rad(1.6 * sin(t * 0.31 + i * 2) + r.tip * wide), rad(1.8 * cos(t * 0.27 + i) - r.tip * 0.6 * wide), 0)
			local off = r.wide * wide + V(0, 0.18 * sin(t * 0.5 + i * 1.7), 0)
			if broke > 0 then
				-- (one after the other they lose their hold: they tip, and they hang lower and lower)
				local q = smooth(broke * 1.8 - i * 0.16)
				off += V(sin(i * 2.1) * 3.5, -(3 + i * 1.6), 1.5 * i) * q
				nod *= ANG(rad((18 + 9 * i) * q), rad(22 * sin(i * 1.9) * q), 0)
			end
			local cf = CF(off) * nod * CFrame.fromAxisAngle(r.axis, turn)
			if i == 2 and lay > 0 then
				-- (the second one leaves its back, lies down flat round it, and drops: 1 in the air, 2 on the floor)
				local q = smooth(min(1, lay))
				local h = at["Ring2"]
				local low = if lay > 1 then (lay - 1) ^ 1 else 0
				local goal = V(0, 20 - 19 * low, 0) - h + V(0, 0, 0)
				cf = CF(off:Lerp(goal, q)) * nod:Lerp(ANG(rad(90), 0, 0), q) * CFrame.fromAxisAngle(r.axis, turn * (1 - q))
			end
			put("Ring" .. i, cf)
			for a, letter in { "a", "b", "c" } do
				local name = "Ring" .. i .. letter
				if at[name] then
					-- (each torn piece of it a little by itself)
					local q = 0.10 * sin(t * 0.7 + i + a * 2) + 1.1 * wide + 3.2 * broke
					local out = (at[name] - at["Ring" .. i])
					put(name, CF((if out.Magnitude > 1e-3 then out.Unit else ZERO) * q) * ANG(rad(7 * broke * sin(a * 3 + i)), rad(9 * broke * cos(a * 2 + i)), 0))
				end
			end
		end
	end
	if at.Core then
		local open = get(C, "open")
		local beat = sin(t * 5.2) * 0.5 + 0.5
		put("Core", CF(0, 0.16 * sin(t * 1.1), -0.5 * open) * ANG(0.12 * sin(t * 0.9), t * (0.8 + open * 2), 0.12 * cos(t * 0.7)))
		put("CoreRing", ANG(t * 0.6, t * 1.1, 0))
		put("SplitR", CF(0.10 * beat + 1.3 * open, 0, 0.5 * open) * ANG(0, rad(-1.5 - 16 * open), rad(-1 - 5 * open)))
		put("SplitL", CF(-0.10 * beat - 1.3 * open, 0, 0.5 * open) * ANG(0, rad(1.5 + 16 * open), rad(1 + 5 * open)))
		for i = 1, 8 do
			local name = "Loose" .. i
			if at[name] then
				put(name, CF(0.5 * sin(t * 0.7 + i * 1.3), 0.7 * sin(t * 0.55 + i * 2.1), 0.5 * cos(t * 0.6 + i)) * ANG(t * 0.22 * (if i % 2 == 0 then 1 else -1), t * 0.16 + i, 0.3 * sin(t * 0.4 + i)))
			end
		end
	end
	-- its armour stands off it by a breath; as it comes up, it comes from below and behind, plate after plate
	if at.PlBack then
		local rise = X.rise or 1
		local k = 0
		for _, name in { "PlSnR", "PlSnL", "PlThR", "PlThL", "PlBack", "PlChR", "PlChL", "PlFoR", "PlFoL", "PlShR", "PlShL", "PlHead" } do
			k += 1
			local q = smooth(clamp(rise * 1.9 - (k - 1) * 0.075, 0, 1))
			local sd = if string.sub(name, -1) == "R" then 1 elseif string.sub(name, -1) == "L" then -1 else 0
			local breath = 0.05 + 0.05 * sin(t * 1.15 - k * 0.3)
			local away = V(sd * (breath + (1 - q) * (4 + k % 3 * 2)), (1 - q) * -(10 + k), (1 - q) * 7 - (if name == "PlChR" or name == "PlChL" then breath else 0))
			put(name, CF(away) * ANG((1 - q) * 1.9, sd * (1 - q) * 1.4, (1 - q) * sd * 0.9) * (P[name] or ID))
		end
	end
	return P
end

-- ── taken apart ──
-- apart 0..1: its pieces leave it and hang round it. crumble 0..1: it comes down as loose stones, the lowest first
local CARRIED = { Index = true, Middle = true, Rest = true, Thumb = true, Iris = true, Gaze = true, CoreR = true, Plumb = true, Ring = true }
local function pieces(who: string, B: any, P: any, apart: number, crumble: number, t: number)
	if apart <= 0.001 and crumble <= 0.001 then
		return
	end
	local W: { [string]: CFrame } = {}
	local at = B.at
	local tall = at.Head and at.Head.Y or at.Body.Y * 2
	local new: { [string]: CFrame } = {}
	for i, name in B.order do
		local up = B.up[name]
		local o = if up then at[name] - at[up] else at[name]
		W[name] = (if up then W[up] else ID) * CF(o) * (P[name] or ID)
		local carried = CARRIED[string.match(name, "^%a%l+") or ""] and not (string.match(name, "^Ring%d$") and crumble > 0)
		if carried and up then
			new[name] = new[up] * CF(o) * (P[name] or ID)
		else
			local w = W[name]
			local p = w.Position
			local s1, s2, s3 = sin(i * 12.9), sin(i * 7.3 + 1), sin(i * 4.7 + 2)
			if apart > 0 then
				local out = V(p.X, (p.Y - tall * 0.55) * 0.5, p.Z * 0.6)
				out = (if out.Magnitude > 0.1 then out.Unit else V(s1, 1, s2).Unit) + V(s1, s3, s2) * 0.35
				local far = apart * (3.4 + 3.0 * abs(s2)) * B.u
				local bob = V(s2 * sin(t * 0.8 + i), sin(t * 0.7 + i * 2), s1 * cos(t * 0.6 + i)) * 0.5 * apart * B.u
				w = CF(out * far + bob) * CF(p) * ANG(s1 * 0.8 * apart, s2 * 0.9 * apart, s3 * 0.8 * apart) * w.Rotation
			end
			if crumble > 0 then
				local when = (if who == "sys_architect" then p.Y / tall * 0.55 else (1 - p.Y / tall) * 0.30) + 0.06 * (s1 + 1)
				local T = max(0, crumble * 1.7 - when)
				local lie = max((B.thick[name] or 0) * 0.9, 0.6 * B.u) + 0.5 * abs(s3) * B.u
				local h = max(0, p.Y - lie)
				local all = sqrt(2 * h / (120 * B.u)) -- (until it lies)
				local e = min(T, all)
				local y = 60 * B.u * e * e
				local r = if all > 0 then e / all else 0
				w = CF(V(p.X * 0.35 + s1 * 2.2 * B.u, 0, p.Z * 0.35 + s2 * 2.6 * B.u) * r) * CF(p - V(0, y, 0)) * ANG(s1 * 1.6 * r, s2 * 1.2 * r, s3 * 1.6 * r) * w.Rotation
			end
			new[name] = w
		end
		P[name] = CF(o):Inverse() * (if up then new[up]:Inverse() else ID) * new[name]
	end
end

local function scaled(P: any, k: number): any
	if abs(k - 1) > 1e-3 then
		for name, cf in P do
			P[name] = CF(cf.Position * k) * cf.Rotation
		end
	end
	return P
end

local MODE = { calm = { 1, 0, 0 }, wide = { 1.5, 1, 0 }, fast = { 5.5, 0.35, 0 }, stop = { 0, 0, 0 }, ["break"] = { 0.25, 0.3, 1 } }
-- (where nobody says so with SysRings: by its look, and by what it does. That they stand still is the worst sign)
local BY_LOOK = { calm = "calm", combat = "wide", broken = "break" }
local BY_ACT = { close_fist = "stop", one_knee = "stop", offer = "stop", kneel = "stop", fall = "stop", stagger = "stop", hold_open = "fast", call_core = "fast", throw_open = "fast", ring_drop = "fast", come_together = "fast" }

-- the blow's own shudder: the whole weight comes down, and comes back (seconds after it)
local function jolt(C: any, a: any, after: number)
	if a.jolt and after > 0 and after < 1 then
		local w = a.jolt * smooth(after / 0.04) * math.exp(-after * 7) * cos(after * 26)
		plus(C, "Body", -1.6 * w, 0, 0, 0, -0.55 * w, 0)
		plus(C, "Chest", -2.0 * w)
		plus(C, "Head", 3.2 * w)
	end
end
-- what an act does besides its poses
local function besides(who: string, B: any, C: any, a: any, t: number, clock: number, held: number)
	if held > 0 then
		-- (drawn back and waiting: the weight of it trembles)
		local w = min(1, held * 2)
		plus(C, "Chest", 0.35 * sin(clock * 37) * w, 0.35 * sin(clock * 31) * w)
		plus(C, "Body", 0, 0, 0, 0, 0.05 * sin(clock * 33) * w, -0.25 * w)
	end
	if a.tug then
		-- (the blade is stuck: three pulls at it, each with the whole back)
		local q = (clock * 0.95) % 1
		local w = if q < 0.35 then smooth(q / 0.35) else 1 - smooth((q - 0.35) / 0.4)
		plus(C, "Body", 12 * w, 0, 0, 0, 1.0 * w, -1.8 * w)
		plus(C, "Torso", 10 * w)
		plus(C, "R", 0, 0.05 * w, -0.04 * w)
	end
end

local function busyOf(a: any, t: number): number
	if a.loop then
		return 0
	end
	return if t < a.hit then smooth(t / max(0.1, a.hit)) else max(0, 1 - (t - a.hit) / max(0.3, a.total - a.hit))
end

-- ══ WITHOUT A SERVER ═════════════════════════════════════════════════════════
function Anim.at(who: string, id: string, k: number, o: any?): { [string]: CFrame }
	local B = body(who)
	if not B then
		return {}
	end
	local opt = o or {}
	local a = Anim.act(who, id)
	local clock = opt.t or 0
	local t = clamp(k, 0, 1) * a.total
	local C = sample(who, a, t)
	if a.walk then
		stride(who, B, C, k % 1, 1, opt.far or 13)
	elseif a.run and a.stay then -- (a charge runs, once it is drawn back)
		stride(who, B, C, (clock * 1.7) % 1, smooth((t - a.top * 0.7) / max(0.05, a.top * 0.3)), opt.far or 17)
	end
	if not a.still then
		breathe(who, B, C, clock, if a.loop or t <= 0 or t >= a.total then 1 else 0.5)
	end
	jolt(C, a, t - a.hit)
	besides(who, B, C, a, t, clock, 0)
	if opt.from then
		local f = Anim.act(who, opt.from[1])
		C = blend(C, sample(who, f, clamp(opt.from[2] or 0, 0, 1) * f.total), clamp(opt.from[3] or 0, 0, 1))
	end
	local m = MODE[opt.rings or "calm"] or MODE.calm
	local X = { t = clock, aim = opt.aim, look = opt.look, lift = opt.lift, rise = opt.rise, wide = opt.wide or m[2], broke = opt.broke or m[3], busy = busyOf(a, t), crown = (a.crown or 0) * busyOf(a, t), swing = opt.swing,
		rings = opt.angles or (if opt.rings and opt.rings ~= "calm" then (function()
			local out = {}
			for i, r in RINGS do
				out[i] = rad(r.speed) * clock * m[1]
			end
			return out
		end)() else nil) }
	local P = solve(who, B, C, X)
	pieces(who, B, P, get(C, "apart"), get(C, "crumble"), clock)
	return scaled(P, opt.size or 1)
end
function Anim.apply(model: Instance, pose: { [string]: CFrame })
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			local cf = pose[(string.gsub(d.Name, "Joint$", ""))]
			if cf then
				(d :: Motor6D).Transform = cf
			end
		end
	end
end

-- ══ IN THE GAME: client/MonsterAnim asks, once a frame ═══════════════════════
local SHOW: { [string]: any } = {}
for id, s in SIZE do
	SHOW[id] = { s = s, id = id, own = true }
end
function Anim.of(kind: any): any?
	return SHOW[tostring(kind)]
end
function Anim.layer(pose: any, name: string, cf: CFrame)
	pose[name] = (pose[name] or ID) * cf
end
local function now(): number
	return Workspace:GetServerTimeNow()
end
-- where in its act a body is: the server says when it lands, the act says how
local function clockOf(a: any, S: any, t: number): (number, number)
	if S.impact then
		local rem = S.impact - now()
		local strike = a.hit - a.top
		local wind = max(S.wind or a.hit, 0.05)
		if rem > 0 then
			if a.top <= 0 or wind <= strike * 1.15 then
				return a.hit * clamp(1 - rem / wind, 0, 1), 0
			elseif rem <= strike then
				return a.hit - rem, 0
			end
			-- (drawn back in its own time or a little slower, and then it waits)
			local all = wind - strike
			local gone = all - (rem - strike)
			local need = min(all, a.top * 1.5)
			return a.top * clamp(gone / max(need, 0.05), 0, 1), max(0, gone - need)
		end
		return a.hit - rem, 0
	end
	return t - S.at, 0
end

-- what glows in it (eyes, cracks, the heart) goes out as it turns to stone, and comes back if it gets up
local DEAD = Color3.fromRGB(50, 48, 57)
local function light(model: Instance, S: any, on: boolean, t: number)
	if on then
		if S.out then
			for p, was in S.out do
				if was == true then
					p.Enabled = true
				else
					p.Material, p.Color = Enum.Material.Neon, was
				end
			end
			S.out = nil
		end
		return
	end
	if S.out and t < S.outAt then
		return
	end
	S.out, S.outAt = S.out or {}, t + 0.5 -- (looked through again: its meshes may only just have come)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Material == Enum.Material.Neon then
			S.out[p] = p.Color
			p.Material, p.Color = Enum.Material.SmoothPlastic, DEAD
		elseif p:IsA("Light") and p.Enabled then
			S.out[p] = true
			p.Enabled = false
		end
	end
end
function Anim.pose(r: any, show: any, X: any): { [string]: CFrame }
	local who = show.id
	local B = body(who)
	if not B then
		return {}
	end
	local model, t, dt = r.model, X.t, min(X.dt, 0.1)
	local S = r.sys
	if not S then
		S = { rings = {}, turn = 1, wide = 0, broke = 0, p = (r.seed or 0) % 1, form = nil, rise = 1 }
		for i = 1, 4 do
			S.rings[i] = (r.seed or 0) + i
		end
		r.sys = S
	end
	local clock = t + (r.seed or 0) * 0.37
	local cf = r.root.CFrame
	local ground = cf * CF(0, -(r.hip + r.root.Size.Y / 2), 0)

	-- what it does now
	local id = model:GetAttribute("SysAct")
	local impact = model:GetAttribute("SysImpact")
	if type(id) ~= "string" or id == "" then
		id = nil
	end
	-- (a guardian has lain there for a moment when its Health goes: it doesn't stand up to fall again)
	if r.deathT and id ~= "down" then
		id, impact = "down", nil
	end
	if id == "hold" then
		id = S.last or "arms_wide" -- (it goes on holding what it began)
		impact = S.lastImpact
	end
	local key = tostring(id) .. "/" .. tostring(impact)
	if key ~= S.key then
		S.key = key
		S.was = S.now -- (the pose it was in, as it changes)
		S.w = if S.now then 1 else 0
		S.id, S.at = id, t
		S.impact = if type(impact) == "number" then impact else nil
		S.wind = model:GetAttribute("SysWind")
		S.act = if id then Anim.act(who, id) else nil
		if S.act and not S.act.loop and id ~= "down" then
			S.last, S.lastImpact = id, impact
		end
		-- (a blow that is nearly there already isn't waited for)
		local a = S.act
		S.fade = if a and S.impact then clamp((S.wind or 0.6) * 0.3, 0.06, 0.24) elseif a and a.hit < 0.3 then 0.08 else 0.26
		if a and a.walk then
			S.act = nil
		end
	end
	local a = S.act
	local C
	local at, held = 0, 0
	if a then
		at, held = clockOf(a, S, t)
		if at >= a.total and not a.stay and not a.loop then
			-- (done: back to how it stands)
			S.act, a = nil, nil
			S.was, S.w, S.fade = S.now, 1, 0.2
		end
	end
	local dies = a ~= nil and a.id == "fall"
	light(model, S, not (dies and (at > 0.86 or (at > 0.24 and sin(at * 46) < 0.1))), t) -- (it flickers first)
	if a then
		C = sample(who, a, at)
		jolt(C, a, at - a.hit)
		besides(who, B, C, a, at, clock, held)
	else
		C = copy(STANCE[who] or {})
		-- (what the plain fighting of every monster asks of it: a swing, a cast, a run)
		local wind, strike = max(X.wind or 0, X.cast or 0), X.strike or 0
		if wind > 0.001 or strike > 0.001 then
			local p = find(who, PLAIN[who])
			C = blend(C, sample(who, p, p.top), clamp(wind, 0, 1))
			C = blend(C, sample(who, p, p.hit + 0.02), clamp(strike, 0, 1))
		end
	end

	-- where it goes: a stride as long as it is fast, each foot where the floor is
	local real = r.showK or 1
	local speed = X.speed / max(0.05, B.u * real) -- (as if it were 32 studs tall)
	local far = clamp(7 + speed * 0.30, 8, 22)
	S.p = (S.p + dt * speed / far) % 1
	local go = X.moving * (if a and not a.run then (if a.loop then 1 else 0) else 1)
	S.go = (S.go or 0) + (go - (S.go or 0)) * (1 - math.exp(-dt * 9))
	if S.go > 0.01 then
		stride(who, B, C, S.p, S.go, far)
	end
	if not (a and a.still) then
		breathe(who, B, C, clock, if a and not a.loop then 0.4 else 1)
	end
	-- a blow it takes: a shrug, no more
	if (X.hurt or 0) > 0 then
		local d = r.struckDir or V(0, 0, 1)
		local k = X.hurt * (if who == "the_system" then 0.35 else 0.8)
		plus(C, "Chest", 4 * k * d.Z, 3 * k * d.X, -3 * k * d.X)
		plus(C, "Head", 5 * k * d.Z, 0, -4 * k * d.X)
	end
	if S.w and S.w > 0 then
		S.w = max(0, S.w - dt / S.fade)
		C = blend(C, S.was, smooth(S.w))
	end
	S.now = C

	-- what it looks at
	local aim = model:GetAttribute("SysAim")
	local Y: any = { t = clock, busy = if a then busyOf(a, at) else 0 }
	Y.crown = if a and a.crown then a.crown * Y.busy else 0
	local inv = ground:Inverse()
	if typeof(aim) == "Vector3" then
		local v = (inv * aim) / real
		S.aim = if S.aim then S.aim:Lerp(v, 1 - math.exp(-dt * 10)) else v
		Y.aim = S.aim
		Y.look = S.aim
	else
		S.aim = nil
		local me = game:GetService("Players").LocalPlayer
		local head = me and me.Character and me.Character:FindFirstChild("Head")
		if head and (head :: BasePart).Position then
			Y.look = (inv * (head :: BasePart).Position) / real
		end
	end
	if Y.look then
		S.look = if S.look then S.look:Lerp(Y.look, 1 - math.exp(-dt * 5)) else Y.look
		Y.look = S.look
	end
	-- how fast it goes, for what hangs off it
	if S.cf and dt > 0 then
		local v = cf:VectorToObjectSpace((cf.Position - S.cf) / dt) / max(0.05, B.u * real) / 4
		v = if v.Magnitude > 12 then ZERO else v -- (it stands somewhere else now: that is no wind)
		S.swing = (S.swing or ZERO):Lerp(v, 1 - math.exp(-dt * 5))
		Y.swing = S.swing
	end
	S.cf = cf.Position

	if who == "the_system" then
		local said = model:GetAttribute("SysRings")
		local m = MODE[said or (a and BY_ACT[a.id]) or BY_LOOK[model:GetAttribute("SysForm") or "calm"]] or MODE.calm
		local e = 1 - math.exp(-dt * 2.2)
		S.turn += (m[1] - S.turn) * e
		S.wide += (m[2] - S.wide) * e
		S.broke += (m[3] - S.broke) * (1 - math.exp(-dt * 1.1))
		for i, ring in RINGS do
			S.rings[i] += rad(ring.speed) * S.turn * dt
		end
		Y.rings, Y.wide, Y.broke = S.rings, S.wide, S.broke
		-- its armour comes up as it goes from the first look to the second
		local form = model:GetAttribute("SysForm") or "calm"
		if form ~= S.form then
			if S.form == "calm" and form == "combat" then
				S.rise = 0
				model:SetAttribute("SysLook", "calm combat")
			end
			S.form = form
		end
		if S.rise < 1 then
			S.rise = min(1, S.rise + dt / 1.5)
			if S.rise > 0.55 and model:GetAttribute("SysLook") ~= nil then
				model:SetAttribute("SysLook", nil)
			end
		end
		Y.rise = S.rise
	end
	local P = solve(who, B, C, Y)
	pieces(who, B, P, get(C, "apart"), get(C, "crumble"), clock)
	-- (MonsterAnim keeps a body's soles over the floor: not one that hangs, sinks or comes apart)
	r.free = get(C, "hang") > 0.3 or get(C, "apart") > 0.02 or get(C, "crumble") > 0 or (a ~= nil and a.sinks == true)
	return scaled(P, real)
end
-- (how it goes down is an act like any other: `fall`)
function Anim.fall(_r: any, _show: any, _e: number, _h: number): CFrame
	return ID
end

-- ══ client/Beneath ═══════════════════════════════════════════════════════════
function Anim.start(_cfg: any) end
function Anim.on(_d: any) end

return Anim
