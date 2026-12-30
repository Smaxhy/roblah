--[[
	HOW THE NIGHT CARNIVAL'S CREATURES MOVE (BitLeveling, client). client/MonsterAnim asks here for each of the
	fifteen (Hunter/CarnivalKin): every named joint of theirs is moved by this file, and by nothing else (a throw,
	a scene and a pack's own ways still go over it, as for any other).

		CarnivalAnim.of(kind) -> show?               nil: it is somebody else's
		CarnivalAnim.pose(r, show, X) -> pose        r: MonsterAnim's rig; X: { t, dt, moving, speed, wind, strike }
		CarnivalAnim.fall(r, show, e) -> CFrame?     how the whole of it goes down (e 0..1)

	A creature is: `go(A, X)` how it stands and walks, `hurt(A, k)`, `die(A, e)`, and for each of its attacks two
	poses: how it is drawn back (W) and how it has struck (S), in degrees and studs, as the pack drew them:
	{ turn x, turn y, turn z, move x, move y, move z } of a joint. Turned about its own pivot: x+ lifts what hangs
	and tips a head back, y+ turns to its own left, z+ tips to its own right (what hangs swings out on the right).
	`sq`: it squats so many studs, its feet stay. The times are the attack's own (Hunter/CarnivalAttacks), so the
	strike comes as the floor's warning ends.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Attacks = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("CarnivalAttacks")) :: any

local Anim = {}
local rad, sin, cos, pi, abs, max, min, clamp = math.rad, math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.clamp
local ID = CFrame.identity
local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function up(x: number): number -- (0..1: up and down again)
	return sin(clamp(x, 0, 1) * pi)
end

local SHOW: { [string]: any } = {}
Anim.SHOW = SHOW
function Anim.of(kind: any): any?
	return SHOW[tostring(kind)]
end

-- ── a pose being built: A(joint, x, y, z, mx, my, mz) ────────────────────────────
local function builder(r: any, over: any?, size: number?): any
	local P = over or {}
	local q = size or r.showK or 1
	local A = { P = P, r = r, q = q }
	setmetatable(A, {
		__call = function(_, name: string, x: number?, y: number?, z: number?, mx: number?, my: number?, mz: number?)
			local cf = CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0))
			if mx or my or mz then
				cf = CFrame.new((mx or 0) * q, (my or 0) * q, (mz or 0) * q) * cf
			end
			P[name] = (P[name] or ID) * cf
		end,
	})
	return A
end
-- its body lower, its feet where they were
local function squat(A: any, show: any, by: number)
	A("Torso", 0, 0, 0, 0, -by, 0)
	for _, leg in show.legs or {} do
		A(leg, 0, 0, 0, 0, by, 0)
	end
end
local function key(A: any, show: any, pose: any?, k: number)
	if not pose or abs(k) < 0.001 then
		return
	end
	for name, v in pose do
		if name == "sq" then
			squat(A, show, v * k)
		else
			A(name, (v[1] or 0) * k, (v[2] or 0) * k, (v[3] or 0) * k, (v[4] or 0) * k, (v[5] or 0) * k, (v[6] or 0) * k)
		end
	end
end
-- a stride: how far one leg swings (degrees), how long it is (studs): the phase goes on as the floor goes by
local function stride(A: any, X: any, swing: number, leg: number, name: string?): number
	local r = A.r
	local far = 4 * leg * A.q * sin(rad(swing))
	r.stride = (r.stride or r.seed) + min(X.dt, 0.08) * clamp(X.speed / max(far, 0.1), 0, 3.4) * 2 * pi
	return r.stride
end
-- one leg at `p` of its stride: it swings, and its foot comes up on the way forward
local function step(A: any, name: string, p: number, swing: number, lift: number, mv: number)
	A(name, sin(p) * swing * mv, 0, 0, 0, max(0, cos(p)) * lift * mv, 0)
end
local function wave(X: any, rate: number, off: number?): number
	return sin(X.t * rate + X.seed + (off or 0))
end

-- ══ E ══
SHOW.stubbit = {
	s = 0.9, legs = { "LegL", "LegR" }, high = 1.6,
	go = function(A: any, X: any)
		local r, mv = A.r, X.moving
		-- (squat, hop, hop, and a skid on both heels)
		r.stride = (r.stride or r.seed) + min(X.dt, 0.08) * X.speed / (4.5 + X.speed * 0.36)
		local u = r.stride % 1
		local y, legs, lean, ears = 0, 0, 0, 0
		if u < 0.3 then
			y, legs, lean = up(u / 0.3) * 0.95, -44 + 84 * (u / 0.3), -12
			ears = cos(u / 0.3 * pi)
		elseif u < 0.6 then
			y, legs, lean = up((u - 0.3) / 0.3) * 1.35, -48 + 90 * ((u - 0.3) / 0.3), -14
			ears = cos((u - 0.3) / 0.3 * pi)
		else
			local e = (u - 0.6) / 0.4
			y, legs, lean = -0.16 * up(e), 34 * (1 - e * 0.6), 16 * up(e)
			ears = -0.5 * up(e)
		end
		A("Torso", lean * mv, 0, wave(X, 1.3) * 2 * (1 - mv), 0, max(y, 0) * mv, 0)
		if y < 0 then
			squat(A, SHOW.stubbit, -y * mv)
		end
		A("LegL", legs * mv)
		A("LegR", legs * mv)
		A("ArmL", -26 * mv - y * 24 * mv, 0, -8 - 14 * mv)
		A("ArmR", -26 * mv - y * 24 * mv, 0, 8 + 14 * mv)
		A("Tail", 10 * wave(X, 5) - y * 14 * mv)
		A("Head", -lean * 0.7 * mv, (1 - mv) * wave(X, 0.7) * 14)
		-- (one ear folds to the beat of the teeth)
		local beat = max(0, sin(X.t * 6.4 + X.seed)) ^ 3
		A("Jaw", -(4 + 15 * beat) * (1 - mv * 0.4))
		A("EarR", -38 * beat * (1 - mv) - ears * 34 * mv, 0, -8 * beat)
		A("EarL", 4 * wave(X, 2.1) - ears * 40 * mv)
	end,
	hurt = function(A: any, k: number)
		A("EarL", 0, 0, 46 * k)
		A("EarR", 0, 0, -46 * k)
		A("Torso", 18 * k)
		A("Tail", 26 * k)
		A("Jaw", -18 * k)
	end,
	die = function(A: any, e: number)
		local bite = up(e / 0.4)
		A("Jaw", -34 * bite)
		A("Head", 16 * bite - 62 * smooth((e - 0.35) / 0.5))
		A("EarL", 70 * smooth((e - 0.4) / 0.5))
		A("EarR", 70 * smooth((e - 0.4) / 0.5))
		A("ArmL", 60 * e)
		A("ArmR", 60 * e)
	end,
	acts = {
		cv_punch = { W = { sq = 0.36, EarL = { 0, 0, -34 }, EarR = { 0, 0, 34 }, ArmL = { 100, 0, -16 }, ArmR = { 100, 0, 16 }, Head = { -10 } },
			S = { sq = 0.3, Torso = { -12 }, EarL = { 0, 0, 34 }, EarR = { 0, 0, -34 }, ArmL = { -30, 0, -34 }, ArmR = { -30, 0, 34 }, Jaw = { -22 } } },
		cv_tear = { W = { sq = 0.24, Torso = { 8 }, Head = { -26 }, EarL = { -62 }, EarR = { 20 }, ArmL = { -48 }, ArmR = { -48 }, Tail = { 24 } },
			S = { Torso = { -26 }, Head = { 6 }, Jaw = { -30 }, EarL = { 52 }, EarR = { 44 }, ArmL = { -72, 0, -20 }, ArmR = { -72, 0, 20 } }, scurry = 60 },
		cv_clip = { W = { Head = { 18, 16 }, Jaw = { -34 }, Torso = { 8 }, ArmL = { 30, 0, -24 }, ArmR = { 30, 0, 24 } },
			S = { Head = { -20, -8, 0, 0, 0, -0.34 }, Torso = { -10 } },
			also = function(A: any, w: number, k: number, o: any)
				if o.since then
					A("Jaw", -34 * abs(cos(clamp(o.since / 0.32, 0, 1) * pi * 2)) * (1 - clamp((o.since - 0.3) / 0.2, 0, 1)))
				end
			end },
	},
	blow = { W = { Head = { 16 }, Jaw = { -32 }, Torso = { 10 }, ArmL = { 60 }, ArmR = { 60 } }, S = { Head = { -24, 0, 0, 0, 0, -0.3 }, Torso = { -16 }, ArmL = { 20 }, ArmR = { 20 } } },
}
SHOW.wickskate = {
	s = 1, legs = { "LegL", "LegR", "Tail" },
	go = function(A: any, X: any)
		local r, mv = A.r, X.moving
		-- (it kicks off with the wire behind it, and glides low on the two in front)
		r.stride = (r.stride or r.seed) + min(X.dt, 0.08) * X.speed / (7 + X.speed * 0.25)
		local u = r.stride % 1
		local kick = if u < 0.28 then up(u / 0.28) else 0
		local side = if math.floor(r.stride) % 2 == 0 then 1 else -1
		A("Torso", (-16 + 12 * kick) * mv, side * 6 * mv, side * 8 * sin(u * pi) * mv, 0, 0.12 * wave(X, 2.2) * (1 - mv) + 0.1, 0)
		A("Tail", (-58 * kick + 12) * mv)
		A("LegL", (10 - 16 * kick) * mv, 0, -7 * mv * max(0, side))
		A("LegR", (10 - 16 * kick) * mv, 0, 7 * mv * max(0, -side))
		-- (one bank of vanes tilts, then the other; in the glide both lie back)
		local a, b = max(0, wave(X, 1.7)), max(0, -wave(X, 1.7))
		A("WingL", 0, 20 * mv - 14 * a, -12 * a - 10 * kick * mv)
		A("WingR", 0, -20 * mv + 14 * b, 12 * b + 10 * kick * mv)
		A("Head", 10 * mv + 3 * wave(X, 1.1), (1 - mv) * wave(X, 0.6) * 18)
	end,
	hurt = function(A: any, k: number)
		A("WingL", 0, 78 * k)
		A("WingR", 0, -78 * k)
		squat(A, SHOW.wickskate, 0.4 * k)
		A("Head", 14 * k)
	end,
	die = function(A: any, e: number)
		A("WingL", 0, 82 * e)
		A("WingR", 0, -82 * e)
		A("LegL", 0, 0, -26 * e)
		A("LegR", 0, 0, 26 * e)
		A("Tail", -30 * e)
		A("Head", -30 * e)
	end,
	acts = {
		cv_thread = { W = { Head = { 12, 0, 0, 0, 0.1, 0.2 }, Torso = { 6 }, WingL = { 0, 34, -14 }, WingR = { 0, -34, 14 }, Tail = { -18 } },
			S = { Head = { -14, 0, 0, 0, 0, -0.3 }, Torso = { -8 }, WingL = { 0, -26 }, WingR = { 0, 26 }, Tail = { -26 } } },
		cv_wax = { W = { Torso = { 8, 0, 0, 0, 0.7, 0 }, LegL = { -14 }, LegR = { -14 }, WingL = { 0, 0, -32 }, WingR = { 0, 0, 32 }, Head = { -12 } },
			S = { Torso = { -14, 0, 0, 0, 0.1, 0 }, WingL = { 0, -14, 22 }, WingR = { 0, 14, -22 }, Head = { -16 } } },
		cv_draft = { W = { Torso = { 4, 0, 0, 0, 0.5, 0 }, WingL = { 0, -58, -10 }, WingR = { 0, 58, 10 }, Head = { -6 } },
			S = { Torso = { 0, 0, 0, 0, 0.9, 0 }, WingL = { 0, 46, 6 }, WingR = { 0, -46, -6 }, Head = { 8 } } },
	},
	blow = { W = { Torso = { 10 }, WingR = { 0, -40, 10 }, WingL = { 0, 20 } }, S = { Torso = { -14, 24 }, WingR = { 0, 58 }, WingL = { 0, -20 } } },
}
-- ══ D ══
SHOW.ratchet = {
	s = 1.4, legs = { "ArmL", "ArmR", "LegL", "LegR" }, high = 3,
	go = function(A: any, X: any)
		local mv = X.moving
		local p = stride(A, X, 30, 2.2)
		-- (one front leg with the hind leg across from it; the tail steers)
		step(A, "ArmR", p, 30, 0.45, mv)
		step(A, "LegL", p, 30, 0.45, mv)
		step(A, "ArmL", p + pi, 30, 0.45, mv)
		step(A, "LegR", p + pi, 30, 0.45, mv)
		A("Torso", 0, sin(p) * 5 * mv, cos(p) * 2.5 * mv, 0, 0.1 * abs(sin(p)) * mv, 0)
		A("Tail", 3 * wave(X, 1.2), -sin(p) * 22 * mv + wave(X, 1.5) * 12 * (1 - mv))
		-- (it lifts its hat to you, with a slow turn of the head)
		local tip = max(0, sin(X.t * 0.8 + X.seed)) ^ 2 * (1 - mv)
		A("Head", 11 * tip, -sin(p) * 6 * mv + wave(X, 0.55) * 20 * (1 - mv), 7 * tip)
		A("Jaw", -2 - 7 * abs(sin(p)) * mv - 5 * tip)
	end,
	hurt = function(A: any, k: number)
		A("Jaw", -34 * k)
		A("Head", 14 * k, 0, 8 * k)
		A("Torso", 4 * k)
	end,
	after = function(A: any, age: number) -- (its jaw hangs for a beat)
		if age < 0.7 then
			A("Jaw", -20 * (1 - age / 0.7))
		end
	end,
	die = function(A: any, e: number)
		A("Jaw", -30 * abs(cos(e * 9)) * (1 - e))
		A("Head", 0, 0, -14 * e)
		for _, n in { "ArmL", "ArmR", "LegL", "LegR" } do
			A(n, 0, 0, 26 * e)
		end
	end,
	-- (nothing of it over the floor but its little hat)
	hide = { Torso = { 0, 0, 0, 0, -4.7, 0 }, Head = { -8 }, Tail = { 24 } },
	acts = {
		cv_plank = { W = { Head = { 26 }, Jaw = { -26 }, Torso = { 7 }, Tail = { -8 } }, S = { Head = { -1, 0, 0, 0, 0, -0.6 }, Torso = { -2 }, Jaw = { 12 }, Tail = { 16 } } },
		cv_sweep = { W = { Tail = { 0, -58 }, Torso = { 0, 20 }, Head = { 0, 24 }, sq = 0.2 }, S = { Tail = { 0, 52 }, Head = { 0, -18 } }, turn = -360 },
		cv_track = { W = { sq = 0.7, Torso = { 4 }, Head = { 10, 0, 14 }, Tail = { -10 } }, S = { ArmL = { 62 }, ArmR = { 62 }, LegL = { -58 }, LegR = { -58 }, Head = { 10 }, Jaw = { -30 }, Tail = { 20 }, Torso = { -4 } }, bound = 3.6 },
	},
	blow = { W = { Head = { 20 }, Jaw = { -32 }, Torso = { 6 } }, S = { Head = { -2, 10, 0, 0, 0, -0.8 }, Torso = { -2, 8 }, Jaw = { 12 } } },
}
SHOW.vesperlace = {
	s = 1.3, legs = {}, high = 0,
	go = function(A: any, X: any)
		local mv = X.moving
		-- (a slow figure of eight in the air, its feet drawn up)
		local a = X.t * (1.3 + mv * 0.8) + X.seed
		A("Torso", -14 * mv + 3 * wave(X, 1.4), sin(a) * 10, -sin(a) * 7, sin(a) * 0.5, sin(a * 2) * 0.32, 0)
		A("LegL", -34 - 6 * wave(X, 1.6), 0, 5)
		A("LegR", -34 - 6 * wave(X, 1.6, 1), 0, -5)
		A("ArmL", 14 + 6 * wave(X, 1.2), 0, -6)
		A("ArmR", 14 + 6 * wave(X, 1.2, 2), 0, 6)
		-- (standing in the air it opens one wing, then the other; flying it beats both)
		local beat = sin(X.t * (7 + mv * 5) + X.seed)
		local one, two = 0.5 + 0.5 * wave(X, 1.1), 0.5 - 0.5 * wave(X, 1.1)
		A("WingL", 0, (30 * one + 6) * (1 - mv) + (20 + 32 * beat) * mv + 5 * beat, -5 * beat)
		A("WingR", 0, -(30 * two + 6) * (1 - mv) - (20 + 32 * beat) * mv - 5 * beat, 5 * beat)
		A("Head", 8 * mv + 4 * wave(X, 0.9), wave(X, 0.5) * 12)
	end,
	hurt = function(A: any, k: number)
		A("WingL", 0, 66 * k)
		A("WingR", 0, -66 * k)
		A("Torso", 14 * k)
	end,
	die = function(A: any, e: number)
		A("WingL", 0, -76 * e)
		A("WingR", 0, 76 * e)
		A("Head", -24 * e)
		A("ArmL", 50 * e)
		A("ArmR", 50 * e)
	end,
	acts = {
		cv_coat = { W = { Torso = { 6, 0, 0, 0, 0.6, 0 }, WingL = { 0, -72 }, WingR = { 0, 72 }, ArmL = { 70 }, ArmR = { 70 }, Head = { -14 } },
			S = { Torso = { -4, 0, 0, 0, 0.9, 0 }, WingL = { 0, 34, -10 }, WingR = { 0, -34, 10 }, ArmL = { 60, 0, -50 }, ArmR = { 60, 0, 50 }, Head = { 10 } }, trill = "Wing" },
		cv_dawn = { W = { Torso = { 12, 0, 0, 0, 0.3, 0.3 }, WingL = { 0, 26, 8 }, WingR = { 0, -26, -8 }, Head = { -18 }, ArmL = { -20, 0, -20 }, ArmR = { -20, 0, 20 } },
			S = { Torso = { -12, 0, 0, 0, 0, -0.4 }, WingL = { 0, -34, -12 }, WingR = { 0, 34, 12 }, Head = { 4 }, ArmL = { 30, 0, -40 }, ArmR = { 30, 0, 40 } } },
		cv_stripe = { W = { Torso = { 16, 0, 0, 0, 1.9, 0.6 }, WingL = { 0, 58, -14 }, WingR = { 0, -58, 14 }, Head = { -10 } },
			S = { Torso = { -66, 0, 0, 0, -1.7, 0 }, WingL = { 0, 34 }, WingR = { 0, -34 }, Head = { 46 }, ArmL = { -30 }, ArmR = { -30 }, LegL = { -10 }, LegR = { -10 } } },
	},
	blow = { W = { Torso = { 14, 0, 0, 0, 0.4, 0 }, WingR = { 0, -50 }, WingL = { 0, 40 } }, S = { Torso = { -18, 14, 0, 0, -0.5, -0.4 }, WingR = { 0, 46 }, WingL = { 0, -30 }, ArmL = { 50 }, ArmR = { 50 } } },
}
-- ══ C ══
SHOW.drub = {
	s = 1.45, legs = { "LegL", "LegR" },
	go = function(A: any, X: any)
		local mv = X.moving
		local p = stride(A, X, 34, 1.7)
		-- (heel first, and a sharp bob of the head)
		step(A, "LegR", p, 34, 0.5, mv)
		step(A, "LegL", p + pi, 34, 0.5, mv)
		local tap = abs(sin(p)) ^ 4
		A("Torso", 2 * wave(X, 1.6) * (1 - mv), sin(p) * 6 * mv, cos(p) * 3.5 * mv, 0, 0.16 * abs(cos(p)) * mv, 0)
		A("Head", -12 * tap * mv + 3 * wave(X, 1.6), -sin(p) * 6 * mv + (1 - mv) * wave(X, 0.7) * 12, 0, 0, -0.1 * tap * mv, 0)
		-- (both beaters over the rim, never still)
		local l, r = max(0, sin(p)) ^ 2, max(0, -sin(p)) ^ 2
		A("ArmL", 10 + 4 * wave(X, 3) + 24 * l * mv)
		A("ArmR", 10 - 4 * wave(X, 3) + 24 * r * mv)
		A("WeaponL", 8 * wave(X, 3, 0.6) - 26 * l * mv)
		A("WeaponR", -8 * wave(X, 3, 0.6) - 26 * r * mv)
	end,
	hurt = function(A: any, k: number)
		A("Torso", 16 * k, 0, 0, 0, 0.2 * k, 0)
		A("ArmL", 46 * k, 0, -20 * k)
		A("ArmR", 20 * k, 0, 26 * k)
		A("Head", -10 * k)
	end,
	die = function(A: any, e: number)
		A("Torso", 0, 360 * smooth(e / 0.6))
		squat(A, SHOW.drub, 1.1 * smooth((e - 0.4) / 0.5))
		A("LegL", 70 * smooth((e - 0.4) / 0.5))
		A("LegR", 70 * smooth((e - 0.4) / 0.5))
		A("ArmL", 30 * e, -34 * e)
		A("ArmR", 30 * e, 34 * e)
		A("Head", -26 * e)
	end,
	acts = {
		cv_downbeat = { W = { Torso = { 12, 0, 0, 0, 0.15, 0 }, ArmL = { 74, 0, -14 }, ArmR = { 74, 0, 14 }, WeaponL = { 44 }, WeaponR = { 44 }, Head = { 14 } },
			S = { sq = 0.35, Torso = { -10 }, ArmL = { -20 }, ArmR = { -20 }, WeaponL = { -42 }, WeaponR = { -42 }, Head = { -20 } } },
		cv_solo = { W = { Torso = { 4, -16 }, ArmR = { 84, 0, 10 }, WeaponR = { -40 }, ArmL = { 30 }, WeaponL = { 30 }, Head = { -4, -8 } },
			S = {},
			also = function(A: any, w: number, k: number, o: any)
				if o.since then
					local a, b = up(o.since / 0.34), up((o.since - 0.36) / 0.34)
					A("ArmR", -24 * a + 40 * b)
					A("WeaponR", -50 * a + 20 * b)
					A("ArmL", 50 * a - 24 * b)
					A("WeaponL", 26 * a - 54 * b)
					A("Torso", -8 * (a + b), -10 * a + 12 * b)
				end
			end },
		cv_parade = { W = { Torso = { 10 }, Head = { 10 }, ArmL = { 40 }, ArmR = { 40 }, WeaponL = { 20 }, WeaponR = { 20 } }, march = 5,
			S = { Torso = { -14 }, Head = { 10 }, ArmL = { 24 }, ArmR = { 24 } }, scurry = 46 },
	},
	blow = { W = { ArmR = { 96, 0, 12 }, WeaponR = { 40 }, Torso = { 8, -18 } }, S = { ArmR = { -10, 14 }, WeaponR = { -54 }, Torso = { -16, 16 } } },
}
SHOW.selvage = {
	s = 1.5, legs = {},
	go = function(A: any, X: any)
		local r, mv = A.r, X.moving
		r.stride = (r.stride or r.seed) + min(X.dt, 0.08) * (1.4 + X.speed * 0.22)
		local p = r.stride
		-- (she slides on her hem, both bars level: the skirt leans, the bars don't)
		A("Torso", -7 * mv + 1.5 * wave(X, 1.3), sin(p * 0.5) * 6 * mv, sin(p) * 3 * mv, 0, 0.08 * abs(sin(p)) * mv, 0)
		-- (one bar goes up, and the doll on the other bows)
		local b = wave(X, 1.1) * (1 - mv)
		A("ArmL", 7 * mv, 0, -13 * max(0, b) - sin(p) * 3 * mv)
		A("ArmR", 7 * mv, 0, 13 * max(0, -b) - sin(p) * 3 * mv)
		A("WeaponR", -34 * max(0, b) + 12 * sin(p * 2) * mv + 4 * wave(X, 2.3), 10 * wave(X, 0.9), 4 * wave(X, 1.9))
		A("WeaponL", -34 * max(0, -b) - 12 * sin(p * 2) * mv + 4 * wave(X, 2.1, 1), 10 * wave(X, 0.8, 2), 4 * wave(X, 1.7, 1))
		A("Head", 4 * mv, -sin(p * 0.5) * 4 * mv + 14 * b, -5 * b)
	end,
	hurt = function(A: any, k: number)
		A("ArmR", 0, 0, 34 * k)
		A("Head", 6 * k, -18 * k, 20 * k)
		A("WeaponR", 0, 0, -30 * k)
		A("Torso", 8 * k)
	end,
	die = function(A: any, e: number)
		A("Head", -34 * e)
		A("ArmL", 0, 0, 22 * e)
		A("ArmR", 0, 0, -22 * e)
		A("WeaponL", -46 * up(e / 0.8))
		A("WeaponR", -46 * up(e / 0.8))
	end,
	acts = {
		cv_loose = { W = { Torso = { 4, 14 }, ArmR = { 24, -34 }, WeaponR = { 40 }, ArmL = { 0, 0, -14 }, Head = { 6, -10 } },
			S = { Torso = { -8, -20 }, ArmR = { -6, 40, 14 }, WeaponR = { -58 }, Head = { -8, 12 } } },
		cv_mend = { W = { Torso = { -6 }, Head = { -16 }, ArmL = { 12, -22 }, ArmR = { 12, 22 } }, trill = "Arm",
			S = { ArmL = { 0, 0, -30 }, ArmR = { 0, 0, 30 }, Head = { 8 }, WeaponL = { 24 }, WeaponR = { 24 } } },
		cv_needle = { W = { Torso = { 8 }, ArmL = { 10, -56 }, ArmR = { 10, 56 }, Head = { 6 }, WeaponL = { 14 }, WeaponR = { 14 } },
			S = { Torso = { -12, 0, 0, 0, 0, -0.3 }, ArmL = { 0, 34, -8 }, ArmR = { 0, -34, 8 }, Head = { -10 }, WeaponL = { -40 }, WeaponR = { -40 } } },
	},
	blow = { W = { ArmR = { 0, -30, 26 }, WeaponR = { 34 }, Torso = { 4, 12 } }, S = { ArmR = { -20, 46 }, WeaponR = { -50 }, Torso = { -8, -16 } } },
}
-- ══ B ══
SHOW.hushpipe = {
	s = 1.7, legs = {},
	go = function(A: any, X: any)
		local r, mv = A.r, X.moving
		-- (the foot pulls forward in slow waves, and the shell comes after)
		r.stride = (r.stride or r.seed) + min(X.dt, 0.08) * (X.speed * 0.42)
		local p = r.stride
		local pull = sin(p)
		A("Torso", 2.5 * cos(p) * mv + wave(X, 1) * (1 - mv), 0, 3 * wave(X, 0.9) * (1 - mv) + 1.5 * sin(p * 0.5) * mv, 0, 0.05 * abs(pull) * mv, -0.3 * pull * mv)
		A("Head", -4 * cos(p) * mv + 4 * wave(X, 1.2), wave(X, 0.5) * 22 * (1 - mv * 0.7), wave(X, 0.7) * 5, 0, 0, 0.42 * pull * mv - 0.1)
		A("WeaponL", 5 * wave(X, 1.4) - 5 * pull * mv, 0, 4 + 3 * wave(X, 0.9))
		A("WeaponR", 5 * wave(X, 1.4, 1.4) - 5 * pull * mv, 0, -4 + 3 * wave(X, 0.9))
	end,
	hurt = function(A: any, k: number)
		A("Head", -6 * k, 0, 0, 0, -0.2 * k, 0.95 * k)
		A("WeaponL", 0, 0, 34 * k, 0, -0.2 * k, 0)
		A("WeaponR", 0, 0, -34 * k, 0, -0.2 * k, 0)
	end,
	die = function(A: any, e: number)
		A("Head", -10 * e, 0, 0, 0, -0.3 * e, 0.9 * e)
		A("WeaponL", 0, 0, 44 * e)
		A("WeaponR", 0, 0, -44 * e)
	end,
	acts = {
		cv_roof = { W = { Torso = { 5 }, Head = { 14, 0, 0, 0, 0.1, 0.2 }, WeaponL = { -12, 0, 0, 0, -0.45, 0 }, WeaponR = { -12, 0, 0, 0, -0.45, 0 } }, trill = "Weapon",
			S = { Torso = { -4 }, WeaponL = { 12, 0, 0, 0, 0.35, 0 }, WeaponR = { 12, 0, 0, 0, 0.35, 0 }, Head = { 6 } } },
		cv_valve = { W = { Head = { -4, 0, 0, 0, -0.1, 0.85 }, Torso = { 2, 0, 0, 0, 0, 0.3 }, WeaponL = { 8 }, WeaponR = { 8 } },
			S = { Head = { 4, 0, 0, 0, 0, -0.7 }, Torso = { 3, 0, 0, 0, 0, 0.5 }, WeaponL = { -10 }, WeaponR = { -10 } }, hold = 0.45, shake = 1.6 },
		cv_press = { W = { WeaponL = { 0, 0, -12, 0, -0.3, 0 }, WeaponR = { 0, 0, 12, 0, -0.3, 0 }, Head = { -8, 0, 0, 0, 0, 0.6 } },
			S = { WeaponL = { 0, 0, 44 }, WeaponR = { 0, 0, -44 }, Head = { 8, 0, 0, 0, 0, -0.2 }, Torso = { 0, 0, 0, 0, 0.12, 0 } }, hold = 0.2 },
	},
	blow = { W = { Head = { 16, 0, 0, 0, 0.2, 0.7 }, Torso = { 5 } }, S = { Head = { -3, 0, 0, 0, 0.05, -0.8 }, Torso = { -1, 0, 0, 0, 0, -0.4 } } },
}
SHOW.giltstride = {
	s = 1.8, legs = { "ArmL", "ArmR", "LegL", "LegR" }, high = 7,
	go = function(A: any, X: any)
		local mv = X.moving
		local p = stride(A, X, 36, 3.4)
		-- (a canter: the front pair reaches, the hind pair pushes off together)
		step(A, "ArmR", p, 38, 0.7, mv)
		step(A, "ArmL", p - 0.6, 38, 0.7, mv)
		step(A, "LegR", p + pi, 36, 0.6, mv)
		step(A, "LegL", p + pi - 0.45, 36, 0.6, mv)
		A("Torso", sin(p + 0.6) * 5 * mv, 0, 1.5 * wave(X, 0.8) * (1 - mv), 0, 0.3 * max(0, sin(p)) * mv, 0)
		-- (it paws the floor, and turns its antlers to the nearest rail)
		local paw = max(0, sin(X.t * 1.1 + X.seed)) ^ 4 * (1 - mv)
		A("ArmR", 26 * paw * (0.6 + 0.4 * sin(X.t * 9)), 0, 0, 0, 0.35 * paw, 0)
		A("Head", -sin(p + 0.6) * 7 * mv - 6 * paw + 2 * wave(X, 1.2), wave(X, 0.5) * 22 * (1 - mv))
		A("Tail", -8 + sin(p) * 12 * mv + 4 * wave(X, 1.5), wave(X, 1.9) * 12)
		A("Weapon", sin(p) * 3 * mv, 0, wave(X, 1.7) * 1.5, 0, 0.1 * sin(p) * mv, 0)
	end,
	hurt = function(A: any, k: number)
		A("Torso", 16 * k)
		A("ArmL", 34 * k)
		A("ArmR", 26 * k)
		A("LegL", -16 * k)
		A("LegR", -16 * k)
		A("Head", 14 * k)
	end,
	die = function(A: any, e: number)
		-- (down on both knees, the pole to the floor)
		A("Torso", -17 * e, 0, 0, 0, -1.0 * e, 0)
		A("ArmL", -64 * e, 0, 0, 0, 0.9 * e, 0)
		A("ArmR", -64 * e, 0, 0, 0, 0.9 * e, 0)
		A("LegL", 17 * e, 0, 0, 0, 0.4 * e, 0)
		A("LegR", 17 * e, 0, 0, 0, 0.4 * e, 0)
		A("Head", -26 * e)
		A("Weapon", -22 * e)
	end,
	acts = {
		cv_rail = { W = { Torso = { -5, 0, 0, 0, 0, 0.5 }, Head = { -40 }, LegL = { 14 }, LegR = { 14 }, Tail = { 16 } }, paw = 7,
			S = { Head = { -34 }, Torso = { -2 }, Tail = { 34 } }, scurry = 50 },
		cv_fork = { W = { Head = { 6, 42, -14 }, Torso = { 0, 10 }, ArmR = { 24, 0, 0, 0, 0.4, 0 } }, S = { Head = { -28, -46, 12 }, Torso = { -4, -14, 0, 0, 0, -0.5 } } },
		cv_saddle = { W = { sq = 0.5, Torso = { 12 }, Head = { 14 }, ArmL = { 30 }, ArmR = { 30 } }, S = { sq = 0.7, Torso = { -6 }, Head = { -18 }, LegL = { 10 }, LegR = { 10 } },
			air = { ArmL = { 58 }, ArmR = { 58 }, LegL = { 40 }, LegR = { 40 }, Torso = { 6 } } },
	},
	blow = { W = { Torso = { 14 }, ArmL = { 44 }, ArmR = { 50 }, LegL = { -14 }, LegR = { -14 }, Head = { 8 } }, S = { Torso = { -6 }, ArmL = { 12 }, ArmR = { 16 }, Head = { -28 } } },
}
-- ══ A ══
SHOW.sundial = {
	s = 2.2, legs = {}, wheels = { "RimFront", "RimBack" },
	go = function(A: any, X: any)
		local r, mv = A.r, X.moving
		-- (it turns its rims the way it goes and rolls on them; its face stays level, turned to you)
		local spun = X.speed * min(X.dt, 0.08) / (4.45 * A.q)
		r.roll = (r.roll or 0) + spun * mv
		local to = if (r.lateral or 0) > 0.75 then 0 else 56 * mv
		if A.r.rolling then
			to = 88
		end
		r.yaw = (r.yaw or 0) + (to - (r.yaw or 0)) * (1 - math.exp(-min(X.dt, 0.1) * 9))
		local wob = wave(X, 1.2) * (1 - mv)
		A("Torso", 0, r.yaw, 2 * wob)
		local deg = math.deg(r.roll)
		A("RimFront", 0, 0, -deg + 5 * wob)
		A("RimBack", 0, 0, -deg - 5 * wob)
		A("Head", 0, -r.yaw * 0.86 + (1 - mv) * wave(X, 0.6) * 7, -3 * wob)
		local pump = sin(r.roll * 2)
		A("ArmL", 26 * pump * mv + 5 * wave(X, 1.5), 0, -6)
		A("ArmR", -26 * pump * mv - 5 * wave(X, 1.5), 0, 6)
	end,
	hurt = function(A: any, k: number)
		A("Torso", 8 * k, 0, 15 * k * sin(A.r.t0 * 26))
		A("Head", 0, 0, 13 * k * sin(A.r.t0 * 60))
		A("ArmL", 0, 0, -44 * k)
		A("ArmR", 0, 0, 44 * k)
	end,
	die = function(A: any, e: number)
		A("ArmL", 84 * e, 0, 0)
		A("ArmR", 84 * e, 0, 0)
		A("Head", 0, 0, 12 * sin(e * 20) * (1 - e))
	end,
	acts = {
		cv_brakes = { W = { ArmL = { 40, 0, -50 }, ArmR = { 40, 0, 50 } }, S = { ArmL = { -40, 0, -36 }, ArmR = { 40, 0, 36 } }, roll = 11 },
		cv_noon = { W = { ArmL = { 0, 0, -128 }, ArmR = { 0, 0, 128 }, Torso = { 5 } }, S = { ArmL = { 34, 0, -12 }, ArmR = { 34, 0, 12 }, Torso = { -6 } }, dial = 150 },
		cv_catch = { W = { ArmL = { 20, 46, -38 }, ArmR = { 20, -46, 38 }, Torso = { 8 } }, S = { ArmL = { 60, -74, 10 }, ArmR = { 60, 74, -10 }, Torso = { -9, 0, 0, 0, 0, -0.6 } } },
	},
	blow = { W = { ArmR = { 70, 0, 74 }, Torso = { 6, -14 } }, S = { ArmR = { 70, 54, 0 }, Torso = { -8, 18 } } },
}
SHOW.snips = {
	s = 1.8, legs = { "LegL", "LegR" },
	go = function(A: any, X: any)
		local mv = X.moving
		local p = stride(A, X, 27, 4.5)
		-- (each foot high, and down again toes first)
		step(A, "LegR", p, 29, 1.15, mv)
		step(A, "LegL", p + pi, 29, 1.15, mv)
		local bob = 0.22 * abs(cos(p)) * mv
		-- (standing, one knee gives and then the other; its head never moves)
		local a, b = max(0, wave(X, 1.2)) ^ 2, max(0, -wave(X, 1.2)) ^ 2
		local low = 0.34 * (a + b) * (1 - mv)
		squat(A, SHOW.snips, low)
		A("LegR", -7 * a * (1 - mv), 0, 0, 0, 0.35 * a * (1 - mv), 0)
		A("LegL", -7 * b * (1 - mv), 0, 0, 0, 0.35 * b * (1 - mv), 0)
		A("Torso", -4 * mv, sin(p) * 4 * mv, cos(p) * 2 * mv, 0, bob, 0)
		A("Head", 5 * mv, -sin(p) * 4 * mv, -cos(p) * 2 * mv, 0, low - bob, 0)
		A("Jaw", -3 - 5 * max(0, wave(X, 2.3)) ^ 6)
		A("Tail", 5 * wave(X, 1.6) + 6 * sin(p * 2) * mv, 8 * wave(X, 1.1))
		A("WingL", 0, 0, -3 - 4 * max(0, wave(X, 0.9)))
		A("WingR", 0, 0, 3 + 4 * max(0, wave(X, 0.9)))
	end,
	hurt = function(A: any, k: number)
		A("Head", 11 * k, 0, 0, 0, -0.35 * k, 0.3 * k)
		A("WingL", 0, 0, -34 * k)
		A("WingR", 0, 0, 34 * k)
		A("Jaw", -20 * k)
	end,
	die = function(A: any, e: number)
		-- (its legs fold under it, and its bill rests on the boards)
		A("Torso", 0, 0, 0, 0, -3.5 * e, 0)
		A("LegL", -78 * e, 0, -8 * e, 0, 0.6 * e, 0)
		A("LegR", -78 * e, 0, 8 * e, 0, 0.6 * e, 0)
		A("Head", -17 * e)
		A("WingL", 0, 0, -26 * e)
		A("WingR", 0, 0, 26 * e)
	end,
	lies = true,
	acts = {
		cv_cut = { W = { Torso = { 9 }, Head = { 9, 0, 0, 0, -0.25, 0.3 }, Jaw = { -30 }, sq = 0.4, WingL = { 0, 0, -20 }, WingR = { 0, 0, 20 } },
			S = { Torso = { -20 }, Head = { -24, 0, 0, 0, -0.3, -0.9 }, Tail = { 22 }, WingL = { 0, 0, -44 }, WingR = { 0, 0, 44 } } },
		cv_file = { W = { Torso = { 8 }, WingL = { 0, 26, -84 }, WingR = { 0, -26, 84 }, Head = { 4, 0, 0, 0, -0.2, 0 }, Tail = { 18 } },
			S = { Torso = { -14 }, WingL = { 0, -64, -30 }, WingR = { 0, 64, 30 }, Head = { -8 }, Tail = { -8 } } },
		cv_stilt = { W = { Torso = { 8, 0, -6 }, LegR = { 66, 0, 0, 0, 1.6, 0 }, Head = { -18 }, WingL = { 0, 0, -36 }, WingR = { 0, 0, 24 } },
			S = { Torso = { -12, 0, 4 }, LegR = { 24 }, LegL = { -14 }, Head = { -26 }, WingL = { 0, 0, -58 }, WingR = { 0, 0, 58 } } },
	},
	blow = { W = { Head = { 10, 0, 0, 0, -0.25, 0.25 }, Jaw = { -26 }, Torso = { 8 } }, S = { Head = { -24, 0, 0, 0, -0.2, -0.6 }, Torso = { -15 }, WingL = { 0, 0, -30 }, WingR = { 0, 0, 30 } } },
}
-- ══ S ══
-- (its eight legs, round from the front: which way each stands out)
local EIGHT = { { "ArmL", -0.45, -1 }, { "ArmR", 0.45, -1 }, { "TendrilR", 1, -0.45 }, { "LegR", 1, 0.45 }, { "TailR", 0.45, 1 }, { "TailL", -0.45, 1 }, { "LegL", -1, 0.45 }, { "TendrilL", -1, -0.45 } }
local function eight(A: any, fn: (number, string) -> (number, number)) -- fn: how far up (degrees), how far round
	for k, leg in EIGHT do
		local out = Vector3.new(leg[2], 0, leg[3]).Unit
		local high, round = fn(k, leg[1])
		local cf = CFrame.Angles(0, rad(round), 0) * CFrame.fromAxisAngle(out:Cross(Vector3.yAxis), rad(high))
		A.P[leg[1]] = (A.P[leg[1]] or ID) * cf
	end
end
SHOW.pavilion = {
	s = 2.3, legs = { "ArmL", "ArmR", "TendrilR", "LegR", "TailR", "TailL", "LegL", "TendrilL" },
	go = function(A: any, X: any)
		local r, mv = A.r, X.moving
		r.stride = (r.stride or r.seed) + min(X.dt, 0.08) * X.speed * 0.62
		local p = r.stride
		-- (four and four, and the roof is pulled along after; standing, a ripple goes round from front to back)
		eight(A, function(k: number, _name: string): (number, number)
			local q = p + (if k % 2 == 0 then 0 else pi)
			local lift = max(0, cos(q)) * 26 * mv
			local side = EIGHT[k][2]
			local far = if k <= 2 then 0 elseif k <= 4 then 1 elseif k <= 6 then 2.4 else 1
			local ripple = max(0, sin(X.t * 2 + X.seed - far)) ^ 3 * 13 * (1 - mv)
			return lift + ripple, sin(q) * 21 * mv * (if side > 0 then 1 else -1)
		end)
		A("Torso", 3 * sin(p) * mv, 0, 2.5 * cos(p) * mv, 0, 0.14 * wave(X, 1.6) + 0.1 * abs(sin(p)) * mv, 0)
		A("Head", 3 * wave(X, 0.9), 14 * wave(X, 0.5) * (1 - mv), -2.5 * cos(p) * mv)
		A("Canopy", 5 * mv + 3 * wave(X, 1.3) - 5 * sin(p) * mv, 8 * wave(X, 0.45), 4 * wave(X, 1.1) - 4 * cos(p) * mv)
	end,
	hurt = function(A: any, k: number)
		A("Canopy", 16 * k, 0, 18 * k)
		eight(A, function(): (number, number)
			return -9 * k, 0
		end)
		A("Head", 8 * k)
	end,
	die = function(A: any, e: number)
		A("Torso", 0, 0, 0, 0, -1.5 * e, 0)
		eight(A, function(): (number, number)
			return 30 * e, 0
		end)
		A("Canopy", -26 * e, 0, 14 * e)
	end,
	lies = true,
	acts = {
		cv_stake = { W = { Torso = { 0, 0, 0, 0, 0.1, 0 }, Canopy = { 0, 30, 0, 0, 0.7, 0 }, Head = { 6 } }, S = { Torso = { 0, 0, 0, 0, -0.3, 0 }, Canopy = { 0, -20, 0, 0, -0.35, 0 }, Head = { -8 } },
			also = function(A: any, w: number, k: number)
				eight(A, function(i: number): (number, number)
					return (if i % 2 == 0 then 34 else 6) * w + 5 * k, 0
				end)
			end },
		cv_carpet = { W = { Torso = { 7 }, Head = { 8 }, Canopy = { 10 } }, S = { Torso = { -8, 0, 0, 0, 0, 0.6 }, Head = { -8 }, Canopy = { -12 } },
			also = function(A: any, w: number, k: number)
				A("ArmL", 74 * w - 6 * k, -20 * w, 0, 0, 0.3 * w, -1.1 * w + 0.5 * k)
				A("ArmR", 74 * w - 6 * k, 20 * w, 0, 0, 0.3 * w, -1.1 * w + 0.5 * k)
			end },
		cv_side = { W = { Canopy = { 0, 160, 0, 0, 0.9, 0 }, Torso = { 0, 0, 0, 0, -0.4, 0 }, Head = { -8 } }, S = { Canopy = { -10, 200, 0, 0, 0.2, 0 }, Head = { 8 }, Torso = { 0, 0, 0, 0, 0.3, 0 } }, shake = 1.5 },
		cv_seam = { W = { Torso = { 12, 0, 0, 0, 0.4, 0.5 }, Canopy = { 14 }, Head = { 6 } }, S = { Torso = { -7, 0, 0, 0, 0.35, -0.8 }, Canopy = { -26 }, Head = { -8 } },
			also = function(A: any, w: number, k: number)
				A("ArmL", 104 * w + 20 * k, -14 * w + 12 * k, 0, 0, 0, -1.2 * k)
				A("ArmR", 104 * w + 20 * k, 14 * w - 12 * k, 0, 0, 0, -1.2 * k)
			end },
	},
	blow = { W = { Torso = { 8 }, ArmR = { 86 }, Canopy = { 8 } }, S = { Torso = { -10, 10 }, ArmR = { 22, 14, 0, 0, 0, -0.6 }, Canopy = { -10 } } },
}
SHOW.brassmaw = {
	s = 2.4, legs = { "ArmL", "ArmR", "LegL", "LegR" }, high = 8,
	go = function(A: any, X: any)
		local mv = X.moving
		local p = stride(A, X, 27, 3.9)
		-- (low, a rear paw in each front print)
		step(A, "ArmR", p, 28, 0.7, mv)
		step(A, "LegR", p - 1.3, 26, 0.55, mv)
		step(A, "ArmL", p + pi, 28, 0.7, mv)
		step(A, "LegL", p + pi - 1.3, 26, 0.55, mv)
		squat(A, SHOW.brassmaw, 0.28 * mv)
		A("Torso", 1.5 * wave(X, 1.3) * (1 - mv), sin(p) * 3 * mv, cos(p) * 2 * mv)
		A("Mane", 2 * wave(X, 1.3), 0, 6 * wave(X, 0.7))
		A("Head", -6 * mv, -sin(p) * 3 * mv + wave(X, 0.5) * 16 * (1 - mv), -6 * wave(X, 0.7))
		A("Jaw", -5 - 9 * max(0, wave(X, 1.5)) ^ 2)
		-- (it waves the star past its mane)
		A("Tail", 9 * wave(X, 1.4), 24 * wave(X, 1.1), 12 * wave(X, 1.1, 0.8))
	end,
	hurt = function(A: any, k: number)
		A("Mane", 0, 0, 24 * k * sin(A.r.t0 * 40))
		A("Torso", 6 * k, 0, 0, 0, 0, 0.5 * k)
		A("ArmL", 22 * k)
		A("ArmR", 22 * k)
		A("Head", 10 * k)
	end,
	die = function(A: any, e: number)
		-- (it sits back, and tucks the star under its chin)
		A("Torso", 15 * e, 0, 0, 0, -0.9 * e, 0)
		A("LegL", 50 * e, 0, 0, 0, 1.3 * e, 0)
		A("LegR", 50 * e, 0, 0, 0, 1.3 * e, 0)
		A("ArmL", -15 * e)
		A("ArmR", -15 * e)
		A("Tail", 0, -80 * e, -20 * e)
		A("Head", -38 * e)
	end,
	acts = {
		cv_hoop = { W = { sq = 0.9, Torso = { 4 }, Head = { 6 }, Tail = { -26, 0, 0 } }, S = { sq = 0.8, Torso = { -5 }, Head = { -10 }, Jaw = { -30 }, Tail = { 20 } },
			air = { ArmL = { 58 }, ArmR = { 58 }, LegL = { -52 }, LegR = { -52 }, Torso = { 8 } } },
		cv_roar = { W = { Torso = { 6 }, Mane = { 6, 0, -26 }, Head = { 16, 0, 26 }, Jaw = { -10 } }, S = { Torso = { -5 }, Mane = { -4, 0, 30 }, Head = { 2, 0, -30, 0, 0, -0.5 }, Jaw = { -40 } }, hold = 0.5, shake = 1.6 },
		cv_chase = { W = { sq = 0.6, Torso = { -2 }, Head = { -6 }, Tail = { 0, 0, -50 } }, S = { Head = { -8 }, Jaw = { -26 }, Tail = { 26 } }, scurry = 50 },
		cv_sparks = { W = { Torso = { 4 }, Head = { -14 } }, S = { Mane = { 0, 0, 90 }, Head = { 10, 0, -90 }, Jaw = { -16 }, Torso = { -3 } },
			also = function(A: any, w: number, _k: number)
				local z = 15 * w * sin(A.r.t0 * 30)
				A("Mane", 0, 0, z)
				A("Head", 0, 0, -z)
			end },
	},
	blow = { W = { Torso = { 8 }, ArmR = { 74, 0, 14 }, Head = { 8 }, Jaw = { -14 } }, S = { Torso = { -6, 10 }, ArmR = { 24, 14 }, Head = { -14 }, Jaw = { -30 } } },
}
-- ══ the stars ══
SHOW.tollbelly = {
	s = 3.2, legs = { "ArmL", "ArmR", "LegL", "LegR" }, high = 17,
	go = function(A: any, X: any)
		local r, mv = A.r, X.moving
		-- (the front pads go down, and the hind legs spring past them)
		r.stride = (r.stride or r.seed) + min(X.dt, 0.08) * X.speed / (12 * A.q)
		local u = r.stride % 1
		local air = if u < 0.45 then up(u / 0.45) else 0
		local land = if u >= 0.45 then up((u - 0.45) / 0.35) else 0
		A("Torso", (9 * air - 7 * land) * mv + 2.5 * wave(X, 1.1) * (1 - mv), 0, 1.2 * wave(X, 0.7), 0, 2.1 * air * mv + 0.14 * wave(X, 1.1) * (1 - mv), 0)
		squat(A, SHOW.tollbelly, 0.7 * land * mv)
		A("ArmL", (36 * air) * mv, 0, -6 * air * mv)
		A("ArmR", (36 * air) * mv, 0, 6 * air * mv)
		A("LegL", (-46 * air) * mv)
		A("LegR", (-46 * air) * mv)
		-- (it puffs its safe out till the keyhole looks at the roof)
		local puff = max(0, wave(X, 1.1)) * (1 - mv)
		A("Head", -2.5 * wave(X, 1.1) * (1 - mv) - 6 * land * mv, wave(X, 0.45) * 7 * (1 - mv))
		A("Jaw", 5 * puff - 5 * air * mv, 0, 0, 0, 0.12 * puff, -0.35 * puff)
		A("Weapon", 8 * (air - land) * mv, 0, 7 * wave(X, 1.6) + 9 * sin(r.stride * 2 * pi) * mv)
	end,
	hurt = function(A: any, k: number)
		A("Weapon", -26 * k)
		A("Head", 8 * k)
		A("Jaw", -10 * k)
	end,
	die = function(A: any, e: number)
		squat(A, SHOW.tollbelly, 0.9 * smooth(e / 0.4))
		A("Jaw", -14 * smooth((e - 0.3) / 0.5))
		A("Head", 12 * e)
		A("Weapon", 0, 0, 40 * e)
	end,
	acts = {
		cv_claim = { W = { Torso = { 6 }, Head = { 6 }, Jaw = { 4, 0, 0, 0, 0.1, 0.5 }, Weapon = { 14 } }, S = { Torso = { -3, 0, 0, 0, 0, -0.4 }, Head = { 9 }, Jaw = { -20 }, Weapon = { -18 } }, hold = 0.6, shake = 1.2 },
		cv_deposit = { W = { sq = 1.5, Torso = { 5 }, Head = { 9 }, Weapon = { 0, 0, 0, 0, 0.4, 0 } }, S = { sq = 1.05, Torso = { -2 }, Head = { -10 }, Jaw = { 3, 0, 0, 0, 0.5, 0 }, Weapon = { 24 } },
			air = { ArmL = { 30, 0, -34 }, ArmR = { 30, 0, 34 }, LegL = { -54 }, LegR = { -54 }, Weapon = { 0, 0, 0, 0, 0.9, 0 } } },
		cv_bell = { W = { Head = { 8 }, Torso = { 3 } }, S = { Head = { -13 }, Weapon = { -34 }, Torso = { -4 }, sq = 0.5 },
			also = function(A: any, w: number, k: number)
				A("Weapon", 0, 0, 34 * w * sin(A.r.t0 * 9))
				A("Head", 0, 0, -5 * w * sin(A.r.t0 * 9))
				local _ = k
			end },
		cv_number = { W = { Torso = { 8 }, Head = { 9 }, Jaw = { 4, 0, 0, 0, 0, 0.6 } }, S = { Torso = { -4 }, Head = { -4 }, Jaw = { -18, 0, 0, 0, 0, -0.3 } }, hold = 0.35 },
	},
	blow = { W = { ArmR = { 66, 0, 24 }, Torso = { 5, 6, -4 } }, S = { ArmR = { 18, 24 }, Torso = { -7, -8 }, Jaw = { -12 } } },
}
SHOW.votive = {
	s = 3.2, legs = {},
	go = function(A: any, X: any)
		local mv = X.moving
		-- (a slow count of four with the batons, the bells held still; gliding, the sleeves go round against each other)
		local n = X.t * 1.5 + X.seed
		A("Torso", -5 * mv + 1.2 * wave(X, 1), 4 * sin(n * 0.5) * mv, 1.6 * sin(n) * mv, 0, 0.16 * wave(X, 1.2), 0)
		A("ArmL", 12 * sin(n) * (1 - mv) + 24 * sin(n) * mv, 14 * cos(n) * mv, -8 * abs(cos(n)) - 6 * sin(n * 2) * (1 - mv))
		A("ArmR", 12 * sin(n) * (1 - mv) - 24 * sin(n) * mv, 14 * cos(n) * mv, 8 * abs(cos(n)) + 6 * sin(n * 2) * (1 - mv))
		A("LowerArmL", 3 * wave(X, 0.8) - 12 * sin(n) * mv, 0, -3 - 8 * mv * abs(cos(n)))
		A("LowerArmR", 3 * wave(X, 0.8, 1) + 12 * sin(n) * mv, 0, 3 + 8 * mv * abs(cos(n)))
		A("Head", 4 * mv + 3 * wave(X, 0.8), wave(X, 0.45) * 13 * (1 - mv * 0.5))
	end,
	hurt = function(A: any, k: number)
		-- (both batons over its open mouth)
		A("ArmL", 34 * k, -62 * k, 12 * k)
		A("ArmR", 34 * k, 62 * k, -12 * k)
		A("Head", -10 * k)
	end,
	die = function(A: any, e: number)
		A("ArmL", -20 * smooth(e / 0.35), 0, 74 * smooth(e / 0.35))
		A("ArmR", -20 * smooth((e - 0.2) / 0.35), 0, -74 * smooth((e - 0.2) / 0.35))
		A("LowerArmL", 0, 0, 30 * smooth((e - 0.4) / 0.35))
		A("LowerArmR", 0, 0, -30 * smooth((e - 0.5) / 0.35))
		A("Head", -34 * smooth((e - 0.5) / 0.5))
		A("Torso", -16 * smooth((e - 0.5) / 0.5))
	end,
	acts = {
		cv_first = { W = { Torso = { 6, -12 }, ArmR = { 24, -20, 44 }, ArmL = { 0, 0, 12 }, Head = { 4, -10 } }, S = { Torso = { -9, 12 }, ArmR = { 74, 34, -40 }, ArmL = { -10, 0, -14 }, Head = { -8, 6 } } },
		cv_answer = { W = { Torso = { 6 }, LowerArmL = { 40, -10, -16 }, LowerArmR = { 40, 10, 16 }, ArmL = { 0, 0, 14 }, ArmR = { 0, 0, -14 }, Head = { 6 } },
			S = { Torso = { -6 }, LowerArmL = { 64, -26 }, LowerArmR = { 64, 26 }, Head = { -8 } }, hold = 0.45, trill = "LowerArm" },
		cv_waxsolo = { W = { ArmL = { 20, -30, -34 }, ArmR = { 20, 30, 34 }, Head = { 10 }, Torso = { 4 } }, trill = "Arm", S = { ArmL = { 60, -40, 40 }, ArmR = { 60, 40, -40 }, Head = { -12 }, Torso = { -6 } } },
		cv_rest = { W = { ArmL = { 0, 14, -30 }, ArmR = { 0, -14, 30 }, LowerArmL = { 0, 0, -22 }, LowerArmR = { 0, 0, 22 }, Head = { 9 } }, S = { ArmL = { 34, -46, 34 }, ArmR = { 34, 46, -34 }, Head = { -20 }, Torso = { -7 } }, hold = 0.3 },
		cv_loft = { W = { ArmL = { 0, 0, -46 }, ArmR = { 0, 0, 46 }, LowerArmL = { 20 }, LowerArmR = { 20 }, Head = { 14 }, Torso = { 5 } }, S = {},
			also = function(A: any, w: number, k: number, o: any)
				if o.since then
					local a, b = up(o.since / 0.6), up((o.since - 0.95) / 0.6)
					A("ArmL", 58 * (a + b), 0, 30 * (a + b))
					A("ArmR", 58 * (a + b), 0, -30 * (a + b))
					A("Head", -10 * (a + b))
				end
			end, lasts = 1.7 },
	},
	blow = { W = { LowerArmR = { 0, -30, 40 }, ArmR = { 0, 0, 24 }, Torso = { 5, -14 } }, S = { LowerArmR = { 60, 50 }, ArmR = { 50, 30, -20 }, Torso = { -9, 18 } } },
}
SHOW.last_guest = {
	s = 5, legs = { "LegL", "LegR" },
	-- (its second and its third act: the pack's own turns)
	phases = {
		{},
		{ WingL = { 0, 0, -71 }, WingR = { 0, 0, 71 } },
		{ WingL = { 0, 0, -117 }, WingR = { 0, 0, 117 }, MaskL = { 0, 154, 0 }, MaskR = { 0, -154, 0 }, Jaw = { -25 }, ArmL = { 0, 0, -36 } },
	},
	-- (bent over its own hand, the staff laid out to one side; and thrown back, its chest wide open)
	poses = {
		bow = { Torso = { -40, 0, 0, 0, -0.4, 0.8 }, LegL = { 44, 0, 0, 0, 0.3, 0 }, LegR = { 36, 0, 0, 0, 0.3, 0 }, Head = { -14 }, Ruff = { -4 }, ArmL = { 64, -58, 0 }, HandL = { 40 }, ArmR = { 18, 0, 46 }, HandR = { -10 }, Weapon = { 22, 0, -30 } },
		open = { sq = 1.1, Torso = { 15 }, LegL = { 6 }, LegR = { -26 }, Head = { 20, 0, 6 }, Jaw = { -12 }, ArmL = { -22, 0, -58 }, HandL = { -14 }, ArmR = { -14, 0, 40 }, HandR = { 10 }, Weapon = { -14, 0, -26 } },
	},
	go = function(A: any, X: any)
		local r, mv = A.r, X.moving
		local p = stride(A, X, 22, 8.2)
		step(A, "LegR", p, 23, 1.5, mv)
		step(A, "LegL", p + pi, 23, 1.5, mv)
		A("Torso", -2 * mv + 0.8 * wave(X, 0.9), sin(p) * 4 * mv, cos(p) * 1.6 * mv, 0, 0.3 * abs(cos(p)) * mv + 0.12 * wave(X, 0.9), 0)
		-- (the staff leads each stride)
		A("ArmR", 10 * max(0, sin(p)) * mv + 1.5 * wave(X, 0.9))
		A("HandR", -8 * max(0, sin(p)) * mv)
		A("Weapon", -4 * sin(p) * mv, 0, 1.5 * wave(X, 0.8))
		-- (the free hand counts the empty chairs)
		local count = max(0, wave(X, 2.4)) ^ 3 * (1 - mv)
		A("ArmL", 16 * (1 - mv) - 9 * sin(p) * mv, wave(X, 0.4) * 14 * (1 - mv), -4)
		A("HandL", 20 * count, 0, 6 * wave(X, 0.4))
		-- (the crown comes a beat late)
		local turn = wave(X, 0.4) * 13 * (1 - mv)
		A("Head", 2 * wave(X, 0.9, -0.7) + 2 * mv, turn - sin(p - 0.7) * 4 * mv, 2 * wave(X, 0.4, -0.8))
		A("Ruff", 1.5 * wave(X, 0.9, -0.4), turn * 0.4)
		A("Jaw", -1.5 - 1.5 * wave(X, 1.7))
		local open = min(14, abs(r.turned or 0) * 0.3)
		A("WingL", 0, 5 * wave(X, 0.7), -3 * wave(X, 0.7) - open)
		A("WingR", 0, -5 * wave(X, 0.7), 3 * wave(X, 0.7) + open)
		A("MaskL", 0, 1.5 + 1.5 * wave(X, 1.1))
		A("MaskR", 0, -1.5 - 1.5 * wave(X, 1.1))
	end,
	hurt = function(A: any, k: number)
		A("Torso", 5 * k)
		A("Head", -9 * k)
		A("ArmL", 20 * k, -20 * k)
		A("MaskL", 0, 8 * k)
		A("MaskR", 0, -8 * k)
	end,
	die = function(A: any, e: number)
		-- (down on one knee, the fans closed, the staff laid low, and a bow till the crown touches the ring)
		local a, b, c = smooth(e / 0.35), smooth((e - 0.25) / 0.35), smooth((e - 0.5) / 0.5)
		A("Torso", -30 * c, 0, 0, 0, -3.4 * a, 0)
		A("LegL", 52 * a + 24 * c, 0, 0, 0, 2.6 * a, 0)
		A("LegR", -58 * a + 30 * c, 0, 0, 0, 2.2 * a, 0)
		A("Weapon", -56 * c)
		A("ArmR", 26 * c)
		A("Head", -34 * c)
		A("Jaw", 20 * b)
	end,
	lies = true,
	acts = {
		cv_admit = { W = { Torso = { 4, -16 }, ArmR = { -34, 0, 10 }, HandR = { 10 }, Weapon = { -52 }, Head = { 0, 12 } }, S = { Torso = { -10, 16, 0, 0, 0, -1.6 }, ArmR = { 48, 10, 0, 0, 0, -2.4 }, HandR = { -10 }, Weapon = { -72 }, Head = { 6, -12 }, LegR = { 16 }, LegL = { -14 } } },
		cv_house = { W = { Torso = { 3, 22 }, ArmL = { 26, 58, -50 }, HandL = { 20 }, Head = { 0, -14 } }, S = { Torso = { -7, -26 }, ArmL = { 66, -64, 0 }, HandL = { -20 }, Head = { 0, 18 } } },
		cv_seat = { W = { ArmL = { 128, 0, -20 }, HandL = { 24 }, Head = { 8 }, Torso = { 3 } }, S = { ArmL = { 30 }, HandL = { -30 }, Head = { -8 }, Torso = { -6 } } },
		cv_standing = { W = { ArmL = { 20, 0, -58 }, ArmR = { 46, 0, 26 }, Weapon = { 16 }, HandR = { 8 }, Head = { 8 }, Torso = { 4, 0, 0, 0, 0.5, 0 } }, S = { sq = 0.9, ArmL = { 24, 0, -30 }, ArmR = { -12 }, Weapon = { 6 }, Head = { -10 }, Torso = { -6 } } },
		cv_gale = { W = { Torso = { 4, 26 }, WingL = { 0, 26, -14 }, WingR = { 0, -40, 16 }, ArmL = { 20, 20, -30 }, Head = { 0, -18 } }, S = { Torso = { -8, -30 }, WingL = { 0, -40, -20 }, WingR = { 0, 52, 22 }, ArmL = { 50, -40, -10 }, Head = { 0, 22 } } },
		cv_double = { W = { Torso = { 5 }, WingL = { 0, 30, -20 }, WingR = { 0, -30, 20 }, ArmL = { -20, 0, -30 }, Head = { 6 } }, S = { Torso = { -14, 0, 0, 0, 0, -1.2 }, WingL = { 0, -78, 10 }, WingR = { 0, 78, -10 }, ArmL = { 60, 0, -20 }, Head = { 6 } }, hold = 0.2 },
		cv_applause = { W = { MaskL = { 0, 40 }, MaskR = { 0, -40 }, ArmL = { 60, 40, -40 }, ArmR = { 30 }, Head = { 8 } }, S = { MaskL = { 0, -152 }, MaskR = { 0, 152 }, ArmL = { 80, -50, 20 }, ArmR = { 50, 20 }, Head = { -8 }, Torso = { -5 } } },
		cv_unmasked = { W = { Head = { 14 }, Jaw = { -6 }, Torso = { 5 }, ArmL = { 20, 0, -40 } }, S = { Jaw = { -40 }, Head = { 4 }, Torso = { -4 }, ArmL = { 20, 0, -50 } }, hold = 0.6, shake = 1.2 },
		cv_train = { W = { Head = { 5, 0, 0, 0, 0, 0.5 }, Torso = { 4 }, ArmL = { -10, 0, -20 }, ArmR = { -8 } }, S = { Head = { -5, 0, 0, 0, 0, -0.6 }, Torso = { -4 }, Jaw = { -14 }, ArmL = { 10, 0, -40 } }, hold = 0.7, shake = 0.8 },
	},
	blow = { W = { ArmR = { 54, 0, 16 }, Weapon = { 10 }, Torso = { 4, -8 } }, S = { ArmR = { 20, 10 }, Weapon = { -50 }, Torso = { -8, 12 }, HandR = { -10 } } },
}

-- ── the whole pose of one of them ────────────────────────────────────────────────
-- the attack it is in: { id, act, a, w (drawn back), k (struck), since (seconds since it struck), air }
local function acting(r: any, show: any, t: number): any?
	local on = r.act
	local id, from = nil, nil
	for _, q in { { r.cast, r.castT }, { r.charge, r.chargeT } } do
		if type(q[1]) == "string" and show.acts[q[1]] then
			id, from = q[1], q[2]
		end
	end
	if id then
		if not on or on.id ~= id or on.from ~= from then
			on = { id = id, from = from, a = Attacks.find(id), act = show.acts[id] }
			r.act = on
		end
	elseif not on then
		return nil
	end
	local a, act = on.a, on.act
	if not on.hit and not id then
		-- (its warning is over: it has struck, or was broken off)
		if (r.specialT or -99) >= on.from then
			on.hit = r.specialT
		else
			on.off = on.off or t
		end
	end
	local k = 0
	local w = smooth((t - on.from) / (a.t * 0.72))
	if on.off then
		w *= 1 - smooth((t - on.off) / 0.25)
		if w < 0.01 then
			r.act = nil
			return nil
		end
	end
	on.since = nil
	if on.hit then
		local s = t - on.hit
		on.since = s
		w = 1 - smooth(s / 0.09)
		local run = Attacks.runFor(a)
		local keep = (act.hold or 0.12) + run
		k = smooth(s / 0.11) * (1 - smooth((s - keep) / 0.5))
		on.run = if run > 0 then clamp(s / run, 0, 1) else nil
		if s > max(keep + 0.52, act.lasts or 0) then
			r.act = nil
			return nil
		end
	end
	on.w, on.k = w, k
	-- (a jump to its circle: it is in the air for the last of the warning)
	local air = Attacks.airFor(a)
	on.air = if air > 0 and not on.off then clamp((t - on.from - (a.t - air)) / air, 0, 1) else nil
	if on.hit then
		on.air = nil
	end
	return on
end

-- (client/LavaAnim lays its own poses over a gait with these)
Anim.tools = { builder = builder, key = key, acting = acting }

function Anim.pose(r: any, show: any, X: any): { [string]: CFrame }
	local t = X.t
	local A = builder(r)
	r.t0 = t
	X.seed = r.seed
	if r.deathT and not r.sentAt then
		X.moving, X.speed = 0, 0
	end
	local look = r.root.CFrame.LookVector
	local yaw = math.deg(math.atan2(-look.X, -look.Z))
	local turned = (yaw - (r.yaw0 or yaw) + 540) % 360 - 180
	r.yaw0 = yaw
	r.turned = (r.turned or 0) + (turned / max(X.dt, 0.001) - (r.turned or 0)) * (1 - math.exp(-X.dt * 6))
	local on = acting(r, show, t)
	r.rolling = on ~= nil and on.act.roll ~= nil and (on.w > 0.2 or on.k > 0.2)
	-- (at its attack it stands: only the running ones move their legs)
	if on and not on.run then
		X.moving *= 1 - max(on.w, on.k)
	end
	local ok, err = pcall(show.go, A, X)
	if not ok then
		error("CarnivalAnim: " .. tostring(err))
	end
	-- (which act it is in: from one of the pack's poses to the next)
	if show.phases then
		local want = r.model:GetAttribute("Act") or 1
		-- (a filmed scene holds it back, and lets it go at its own moment: client/CarnivalScenes. Never for long)
		local held = r.model:GetAttribute("ActHeld")
		if held ~= r.heldAct then
			r.heldAct, r.heldT = held, t
		end
		local filmed = type(held) == "number" and show.phases[held] ~= nil and t - r.heldT < 4
		if filmed then
			want = held
		elseif r.deathT then
			want = 1 -- (its fans fold and its face shuts as it goes down)
		end
		if want ~= r.actNow then
			r.actWas, r.actNow, r.actT = r.actNow or want, want, t
			r.actFor = if filmed then 0.5 else 1.6
		end
		local k = smooth((t - (r.actT or -9)) / (r.actFor or 1.6))
		key(A, show, show.phases[r.actWas], 1 - k)
		key(A, show, show.phases[want], k)
	end
	-- (and how it holds itself for a while: its bow, its open chest. server/HunterLive/CarnivalGuest)
	if show.poses then
		local want = r.model:GetAttribute("GuestPose") or ""
		if want ~= r.poseNow then
			r.poseWas, r.poseNow, r.poseT = r.poseNow or "", want, t
		end
		local k = smooth((t - (r.poseT or -9)) / 0.75)
		key(A, show, show.poses[r.poseWas], 1 - k)
		key(A, show, show.poses[want], k)
		if want == "open" and k > 0.5 then
			A("Torso", 1.6 * wave(X, 2.6), 0, 0)
			A("Head", 2.4 * wave(X, 2.6, -0.5), 0, 3 * wave(X, 1.3))
		end
	end
	if on then
		local act, w, k = on.act, on.w, on.k
		key(A, show, act.W, w)
		key(A, show, act.S, k)
		if act.also then
			act.also(A, w, k, on)
		end
		if act.shake then
			local z = act.shake * (if on.since then k else w * w) * sin(t * 52)
			A("Torso", 0, z * 0.4, z)
		end
		if act.trill then
			-- (its hands, its wings or its pipes at work while it is drawn back)
			local z = 13 * w * sin(t * 13)
			A(act.trill .. "L", z, 0, -abs(z) * 0.4)
			A(act.trill .. "R", -z, 0, abs(z) * 0.4)
		end
		if act.march then
			local z = sin(t * act.march * 2)
			for i, leg in show.legs do
				A(leg, 26 * w * max(0, if i % 2 == 0 then z else -z), 0, 0, 0, 0.7 * w * max(0, if i % 2 == 0 then z else -z), 0)
			end
		end
		if act.paw then
			A("ArmR", 34 * w * max(0, sin(t * act.paw)), 0, 0, 0, 0.5 * w * max(0, sin(t * act.paw)), 0)
		end
		if act.scurry and on.run and k > 0 then
			-- (down its line: its legs as fast as they will go)
			local p = t * 21
			for i, leg in show.legs do
				local q = if #show.legs == 2 then i * pi elseif i <= 2 then i * 0.5 else pi + i * 0.5
				A(leg, act.scurry * k * sin(p + q), 0, 0, 0, 0.5 * k * max(0, cos(p + q)), 0)
			end
			A("Torso", 4 * sin(p) * k, 0, 0, 0, 0.35 * abs(sin(p * 0.5)) * k, 0)
		end
		if act.bound and on.run then
			A("Torso", 0, 0, 0, 0, act.bound * up(on.run), 0)
		end
		if act.turn and on.since then
			A("Torso", 0, act.turn * smooth(on.since / 0.42))
		end
		if act.roll then
			local spin = math.deg(act.roll * (t - on.from) * (if on.since then 0 else w))
			A("RimFront", 0, 0, -spin)
			A("RimBack", 0, 0, -spin)
		end
		if act.dial then
			A("RimFront", 0, 0, act.dial * w)
			A("RimBack", 0, 0, -act.dial * w)
		end
		if on.air then
			local u = on.air
			A.P.Torso = CFrame.new(0, 4 * (show.high or 5) * A.q * u * (1 - u), 0) * (A.P.Torso or ID)
			key(A, show, act.air, up(u))
			if act.W and act.W.sq then
				squat(A, show, -act.W.sq * w * smooth(u * 5))
			end
		end
		r.high = (on.air or 0) > 0 or (act.bound and on.run ~= nil and on.run < 1)
	else
		r.high = false
		if show.blow and (X.wind > 0.001 or X.strike > 0.001) then
			key(A, show, show.blow.W, X.wind)
			key(A, show, show.blow.S, X.strike)
		end
		-- (something it winds up that isn't in its act: it leans back, and trembles)
		local other = max(X.cast or 0, X.charge or 0)
		if other > 0 and show.blow then
			key(A, show, show.blow.W, other * 0.8)
			A("Torso", 0, 0, 1.2 * other * sin(t * 40))
		end
	end
	if r.deathT and show.die then
		show.die(A, clamp((t - r.deathT) / 0.85, 0, 1))
	else
		if X.hurt > 0 and show.hurt then
			show.hurt(A, X.hurt)
		elseif show.after and r.hurtT and t - r.hurtT > 0 then
			show.after(A, t - r.hurtT)
		end
		if show.hide then
			local want = if r.disguised then 1 else 0
			r.hideK = (r.hideK or want) + (want - (r.hideK or want)) * (1 - math.exp(-X.dt * 12))
			if r.hideK > 0.01 then
				key(A, show, show.hide, r.hideK)
			end
		end
	end
	for _, wheel in show.wheels or {} do
		-- (a rim is the same again every eighth of a turn: it never has to be turned further than that)
		local _, _, z = (A.P[wheel] or ID):ToEulerAnglesXYZ()
		A.P[wheel] = CFrame.Angles(0, 0, (z + pi / 8) % (pi / 4) - pi / 8)
	end
	r.sunk = (show.hide ~= nil and (r.hideK or 0) > 0.01) or (r.deathT ~= nil and show.lies == true)
	return A.P
end

-- somebody else's pose over it (client/PackMoves): the same joints, but a jaw here opens the other way
function Anim.layer(pose: { [string]: CFrame }, name: string, cf: CFrame)
	pose[name] = (pose[name] or ID) * (if name == "Jaw" then cf:Inverse() else cf)
end

-- how the whole of it goes down: most sit, fold or kneel where they stand. These go over (turn x, turn z, and the
-- edge they go over, in studs to the right and behind), or come down out of the air
local OVER = { ratchet = { 0, 1.4, -2.2, 0 }, sundial = { -1.45, 0, 0, -1 }, stubbit = { -1.1, 0, 0, -0.9 }, hushpipe = { 0, 0.42, -2.2, 0 } }
function Anim.fall(r: any, kind: string, e: number, h: number): CFrame?
	local k = smooth((e - 0.3) / 0.6)
	if kind == "vesperlace" then
		return CFrame.new(0, -2.2 * (r.showK or 1) * k * k, 0) * CFrame.Angles(-0.35 * k, 0, 0)
	end
	local o = OVER[kind]
	if not o then
		return CFrame.identity
	end
	local edge = Vector3.new(o[3], 0, o[4]) * (r.showK or 1) - Vector3.new(0, h, 0)
	return CFrame.new(edge) * CFrame.Angles(o[1] * k, 0, o[2] * k) * CFrame.new(-edge)
end

return Anim
