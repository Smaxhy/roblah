--[[
	HOW THE KETTLEKIN MOVE (BitLeveling, client; the lava arc, Hunter/LavaKin). They stand and walk with the gaits every
	monster has (client/MonsterAnim); this file lays over it what is theirs alone:

		go      what never stops: a crab's shell that shuts and opens, an imp running on its rock, a kettle's lid, a
		        drum's skin, the giant's breath going in and out of his ribs
		stands  it goes out where it stands: it never falls over
		acts    each attack's own body (Hunter/LavaAttacks): W drawn back over the warning, S as it lands, air in a jump.
		        Written as client/CarnivalAnim's: { x, y, z in degrees, mx, my, mz in studs at the size it was made }

	What the server tells it by the model's attributes (server/HunterLive/LavaKinWays, IslandDrum, IslandBellows):
		Soft (its shell is open), Veil (in its coat of ash), Open (its guard is down), Rideless (its rock is gone), Lit 0..1 (a wick near its end), Beat (a drum struck: a number
		that goes up), Breath "in" "out" "hold" with BreathT0 and BreathFor (the giant), Cold (it has gone out)
]]
local Workspace = game:GetService("Workspace")
local Show = require(script.Parent:WaitForChild("CarnivalAnim")) :: any
local Tools = Show.tools
local key, builder, acting = Tools.key, Tools.builder, Tools.acting

local Anim = {}
local KINDS: { [string]: any } = {}
Anim.KINDS = KINDS
local sin, pi, abs, max, min, clamp = math.sin, math.pi, math.abs, math.max, math.min, math.clamp

local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function up(x: number): number
	return sin(clamp(x, 0, 1) * pi)
end
local function wave(X: any, rate: number, off: number?): number
	return sin(X.t * rate + X.seed + (off or 0))
end
-- a value that goes after an attribute instead of jumping to it
local function ease(r: any, name: string, want: number, rate: number, dt: number): number
	local at = r[name] or want
	at += (want - at) * (1 - math.exp(-dt * rate))
	r[name] = at
	return at
end
local function now(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.clock()
end

-- ── what the mountain made ──
KINDS.kk_slagling = {
	s = 0.95, roots = { "Torso", "LegR", "LegL" },
	acts = {
		kv_spit = { W = { Head = { 26, 0, 0, 0, 0, 0.1 }, Torso = { 12, 0, 0, 0, -0.1, 0.15 }, ArmR = { -30, 0, 22 }, ArmL = { -30, 0, -22 } }, S = { Head = { -20, 0, 0, 0, 0, -0.35 }, Torso = { -16, 0, 0, 0, 0, -0.15 }, ArmR = { 30 }, ArmL = { 30 } } },
		kv_hop = { W = { Torso = { -14, 0, 0, 0, -0.25, 0 }, ArmR = { -50, 0, 20 }, ArmL = { -50, 0, -20 } }, air = { Torso = { 26 }, ArmR = { 130, 0, 30 }, ArmL = { 130, 0, -30 }, LegR = { -40 }, LegL = { -40 } }, S = { Torso = { -34, 0, 0, 0, -0.35, 0 }, ArmR = { 60, 0, 40 }, ArmL = { 60, 0, -40 } } },
	},
}
KINDS.kk_crustback = {
	s = 1.45, roots = { "Body" },
	go = function(A: any, X: any)
		-- (shut it is a rock. Open, the plates ride high on the fire under them, and tremble)
		local k = ease(A.r, "shellK", if A.r.model:GetAttribute("Soft") then 1 else 0, 9, X.dt)
		local z = 46 * k + k * 3 * sin(X.t * 23)
		A("PlateR", 0, 0, -z, 0.3 * k, 0.12 * k, 0)
		A("PlateL", 0, 0, z, -0.3 * k, 0.12 * k, 0)
		A("Body", 0, 0, 0, 0, -0.16 * k, 0)
	end,
	acts = {
		kv_hammer = { W = { Body = { 12, -14, 0, 0, 0.15, 0.2 }, ArmR = { 88, 16, 14 }, ArmL = { 6, 20 } }, air = { Body = { 16 }, ArmR = { 24 } }, S = { Body = { -12, 10, 0, 0, -0.25, -0.2 }, ArmR = { -26, -10 } } },
		kv_scuttle = { W = { Body = { -8, 0, 0, 0, -0.25, 0.45 }, ArmR = { 10, 30 }, ArmL = { 10, -30 } }, S = { Body = { -10, 0, 0, 0, -0.1, -0.3 }, ArmR = { 0, 34 }, ArmL = { 0, -34 } }, shake = 2 },
		kv_snap = { W = { Body = { 4, 24 }, ArmL = { 16, 40, 0, 0, 0.1, 0.35 }, ArmR = { -8, 20 } }, S = { Body = { -4, -20, 0, 0, 0, -0.3 }, ArmL = { 4, -34, 0, 0, 0, -0.7 } } },
	},
}
KINDS.kk_candlewing = {
	s = 1.25, roots = { "Body" },
	go = function(A: any, X: any)
		-- (near its end it can't hold still)
		local lit = A.r.model:GetAttribute("Lit") or 0
		A("Tail", 10 * lit + 4 * wave(X, 2.1), wave(X, 1.7) * 9)
		A("Tail2", 14 * lit + 6 * wave(X, 2.1, 0.8), wave(X, 1.7, 0.8) * 13)
		if lit > 0.02 then
			A("Body", 0, 0, lit * 5 * sin(X.t * 31), 0, lit * 0.1 * sin(X.t * 47), 0)
		end
	end,
	acts = {
		kv_dive = { W = { Body = { 34, 0, 0, 0, 0.9, 0.5 }, WingR = { 0, 0, 40 }, WingL = { 0, 0, -40 }, Tail = { 34 } }, S = { Body = { -34, 0, 0, 0, -0.6, 0 }, WingR = { 0, -44, 12 }, WingL = { 0, 44, -12 }, Tail = { -12 }, Tail2 = { -12 } } },
		kv_drip = { W = { Body = { 40, 0, 0, 0, 0.4, 0 }, Tail = { -44 }, Tail2 = { -46 } }, S = { Body = { 26 }, Tail = { -86 }, Tail2 = { -60 } } },
		kv_flash = { W = { Body = { 30, 0, 0, 0, 1.1, 0 }, WingR = { 0, 0, -34 }, WingL = { 0, 0, 34 }, Head = { -30 }, Tail = { 50 }, Tail2 = { 50 } }, S = { Body = { 10 }, WingR = { 0, 0, 70 }, WingL = { 0, 0, -70 }, Head = { 40 }, Tail = { -30 } }, shake = 4 },
	},
}
KINDS.kk_tumbler = {
	s = 1.15, roots = { "Torso", "Ball" },
	go = function(A: any, X: any)
		local r = A.r
		local gone = r.model:GetAttribute("Rideless") == true
		-- (the rock turns as far as the floor goes by, and its feet run the other way to stay on top)
		r.rolled = (r.rolled or 0) + X.speed * min(X.dt, 0.1) / (1.2 * A.q)
		local fast = clamp(X.speed / 14, 0, 1.6)
		if not gone then
			A("Ball", -math.deg(r.rolled) % 360)
			local p = X.t * (7 + 9 * fast) + X.seed
			local swing = 14 + 34 * min(1, fast)
			A("KickR", sin(p) * swing)
			A("KickL", -sin(p) * swing)
			A("Torso", -7 * fast + 3 * wave(X, 1.9), 0, 6 * wave(X, 2.6) * (1.2 - 0.5 * min(1, fast)), 0, 0.09 * abs(sin(p)), 0)
			A("ArmR", 0, 0, 58 + 18 * wave(X, 2.6))
			A("ArmL", 0, 0, -58 + 18 * wave(X, 2.6))
			A("Head", 0, 10 * wave(X, 0.8))
		else
			-- (no rock: it stands on the ground, and stamps, and shakes both fists)
			A("Ball", 0, 0, 0, 0, -30, 0) -- (in pieces: it isn't there)
			local k = ease(r, "downK", 1, 8, X.dt)
			A("Torso", 0, 0, 0, 0, -1.95 * k, 0)
			local p = X.t * 13 + X.seed
			A("KickR", 24 * max(0, sin(p)))
			A("KickL", 24 * max(0, -sin(p)))
			A("ArmR", 120 + 20 * sin(p * 1.1), 0, 14)
			A("ArmL", 120 - 20 * sin(p * 1.1), 0, -14)
			A("Head", 8, 0, 9 * sin(p * 0.5))
		end
	end,
	acts = {
		kv_roll = { W = { Torso = { 18, 0, 0, 0, 0, 0.3 }, ArmR = { -40, 0, 20 }, ArmL = { -40, 0, -20 }, Head = { 8 } }, S = { Torso = { -24, 0, 0, 0, 0, -0.25 }, ArmR = { -30 }, ArmL = { -30 }, Head = { 18 } }, spin = 720 },
		kv_gravel = { W = { Torso = { -8, 34 }, KickR = { -50 }, Head = { 0, -30 } }, S = { Torso = { 12, -26 }, KickR = { 70 }, Head = { 0, 22 } }, spin = -500 },
	},
}
KINDS.kk_slaghulk = {
	s = 1.9, roots = { "Torso", "LegR", "LegL" },
	acts = {
		kv_ladle = { W = { Torso = { 14, -26 }, ArmR = { -44, 0, 20 }, ForeR = { 34 }, ArmL = { 20, 0, -14 }, Head = { 4, 20 } }, S = { Torso = { -14, 24 }, ArmR = { 118 }, ForeR = { 6 }, Head = { 8, -14 } } },
		kv_set = { W = { Torso = { 16, 0, 0, 0, 0.12, 0.1 }, ArmR = { 158, 0, 10 }, ArmL = { 158, 0, -10 }, ForeR = { 26 }, ForeL = { 26 }, Head = { 20 } }, S = { Torso = { -34, 0, 0, 0, -0.3, -0.1 }, ArmR = { 46, 0, 12 }, ArmL = { 46, 0, -12 }, Head = { 14 } }, hold = 0.25 },
		kv_pour = { W = { Torso = { 22 }, Head = { 34, 0, 0, 0, 0, 0.2 }, ArmR = { -26, 0, 34 }, ArmL = { -26, 0, -34 } }, S = { Torso = { -26 }, Head = { -8, 0, 0, 0, 0, -0.4 }, ArmR = { 16, 0, 30 }, ArmL = { 16, 0, -30 } }, hold = 0.35, shake = 1 },
	},
}
KINDS.kk_cindereel = {
	s = 1.35, roots = { "Neck", "Seg1" },
	go = function(A: any, X: any)
		A("Neck", 3 * wave(X, 1.3), 8 * wave(X, 0.9) * (1 - X.moving))
		A("Head", 0, -8 * wave(X, 0.9) * (1 - X.moving))
	end,
	acts = {
		kv_leap = { W = { Neck = { -46, 0, 0, 0, -0.2, 0.2 }, Head = { 40 }, Seg1 = { 6 }, Seg2 = { 8 } }, air = { Neck = { 60 }, Head = { 20 }, Jaw = { -40 }, Seg1 = { -20 }, Seg2 = { -20 }, Seg3 = { 16 }, Seg4 = { 16 } }, S = { Neck = { -20 }, Head = { 6 }, Jaw = { -24 }, Seg1 = { 4 } } },
		kv_lash = { W = { Neck = { 0, 40 }, Head = { 0, -20 }, Seg1 = { 0, -34 }, Seg2 = { 0, -30 }, Seg3 = { 0, -24 } }, S = { Neck = { -6, -30 }, Seg1 = { 0, 44 }, Seg2 = { 0, 40 }, Seg3 = { 0, 34 }, Seg4 = { 0, 26 } } },
		kv_stream = { W = { Neck = { 24, 0, 0, 0, 0, 0.3 }, Head = { 26 }, Jaw = { -10 } }, S = { Neck = { -12 }, Head = { 6 }, Jaw = { -46 } }, hold = 0.3 },
	},
}
KINDS.kk_ashcoat = {
	s = 1.45, roots = { "Body" },
	go = function(A: any, _X: any)
		-- (in its coat of ash there is nothing of it but two eyes and a glow between its ribs)
		local r = A.r
		local veil = r.model:GetAttribute("Veil") == true
		if veil ~= (r.veil or false) then
			r.veil = veil
			for _, p in r.model:GetDescendants() do
				-- (a block that wears its model stays hidden: given back at 0 it stood there over it for good)
				if p:IsA("BasePart") and p.Material ~= Enum.Material.Neon and not p:GetAttribute("KitHidden") then
					p.LocalTransparencyModifier = if veil then 0.88 else 0
				end
			end
		end
	end,
	acts = {
		kv_pounce = { W = { Body = { -10, 0, 0, 0, -0.5, 0.35 }, Head = { 12 }, LegR1 = { 26 }, LegL1 = { 26 }, LegR2 = { 34 }, LegL2 = { 34 }, ShinR2 = { -40 }, ShinL2 = { -40 }, Tail = { 16 } }, air = { Body = { 22 }, LegR1 = { 66 }, LegL1 = { 66 }, LegR2 = { -58 }, LegL2 = { -58 }, Jaw = { -40 }, Head = { 6 } }, S = { Body = { -16, 0, 0, 0, -0.4, 0 }, Head = { -10 }, LegR1 = { 40 }, LegL1 = { 40 } } },
		kv_rake = { W = { Body = { 10, 14 }, LegR1 = { 84, 0, 10 }, Head = { 16, -10 }, Jaw = { -36 } }, S = { Body = { -8, -12, 0, 0, 0, -0.35 }, LegR1 = { -10 }, Head = { -10 }, Jaw = { 4 } } },
		kv_coat = { W = { Body = { 0, 0, 0, 0, -0.25, 0 }, Head = { -26 }, Tail = { -20 } }, S = { Body = { 6, 0, 0, 0, 0.1, 0 }, Head = { 34 }, Jaw = { -30 }, Tail = { 30 } }, shake = 12 },
	},
}

-- ── what Lowharbor left ──
KINDS.kk_paneknight = {
	s = 1.45, roots = { "Torso", "LegR", "LegL" },
	go = function(A: any, X: any)
		-- (the window stays between you and it; stunned or broken, it hangs)
		local k = ease(A.r, "guardK", if A.r.model:GetAttribute("Open") then 0 else 1, 7, X.dt)
		A("ArmL", 12 * k, -26 * k, 4 * k, 0, 0, -0.3 * k)
		A("ForeL", -10 * k)
		A("ArmR", 0, 0, 8)
	end,
	acts = {
		kv_thrust = { W = { Torso = { 6, -34 }, ArmR = { -46, 0, 12 }, ForeR = { 58 }, ArmL = { 6, -10 }, Head = { 0, 30 } }, S = { Torso = { -14, 30, 0, 0, 0, -0.4 }, ArmR = { 56 }, ForeR = { 0 }, Head = { 6, -24 } } },
		kv_panes = { W = { Torso = { 4, 46 }, ArmL = { 0, 50 }, ForeL = { 0 }, Head = { 0, -36 } }, S = { Torso = { -6, -38 }, ArmL = { 8, -30, -30, 0, 0.3, -0.5 }, ForeL = { 0 }, Head = { 0, 30 } } },
		kv_press = { W = { Torso = { -12, 0, 0, 0, -0.25, 0.2 }, ArmL = { 8, 0, 0, 0, 0.2, 0.1 }, ArmR = { -40 } }, S = { Torso = { -20 }, ArmL = { 24, 0, 0, 0, 0.2, -0.6 }, ArmR = { -54 } } },
	},
}
KINDS.kk_lamplighter = {
	s = 1.35, roots = { "Torso", "LegR", "LegL" },
	go = function(A: any, X: any)
		A("Head", 0, 24 * wave(X, 0.5) * (1 - X.moving), 5 * wave(X, 0.9))
		A("Sway1", 0, 0, 9 * wave(X, 1.8))
	end,
	acts = {
		kv_relight = { W = { Torso = { 8, 20 }, ArmR = { 116, 0, 16 }, ForeR = { 24 }, ArmL = { 40, 0, -40 }, Head = { 14 } }, S = { Torso = { -14, -14 }, ArmR = { 84 }, ForeR = { -6 }, ArmL = { 60, 0, -70 }, Head = { 10 } }, hold = 0.5 },
		kv_wick = { W = { Torso = { 6, -30 }, ArmR = { 96, 0, 20 }, ForeR = { -20 }, Head = { 0, 26 } }, S = { Torso = { -14, 26 }, ArmR = { 34 }, ForeR = { -82 }, Head = { 6, -20 } } },
		kv_oil = { W = { Torso = { 14 }, ArmL = { -50, 0, -20 }, ForeL = { 40 }, Head = { 10 } }, S = { Torso = { -16, -20 }, ArmL = { 130 }, ForeL = { 6 }, Head = { 14 } } },
	},
}
KINDS.kk_whistlepot = {
	s = 1.4, roots = { "Body" },
	go = function(A: any, X: any)
		-- (the lid says how close it is)
		local hot = max(0, sin(X.t * 0.9 + X.seed)) ^ 3
		A("Lid", (3 + 7 * hot) * abs(sin(X.t * (11 + 9 * hot))))
	end,
	acts = {
		kv_spout = { W = { Body = { 16, 0, 0, 0, 0, 0.25 }, Lid = { 14 } }, S = { Body = { -16, 0, 0, 0, 0, -0.2 }, Lid = { 6 } }, hold = 0.8, shake = 3 },
		kv_boilover = { W = { Body = { 0, 0, 0, 0, -0.35, 0 }, Lid = { 22 } }, S = { Body = { 0, 0, 0, 0, 0.4, 0 }, Lid = { 64 } }, hold = 0.25, shake = 5 },
		kv_lid = { W = { Body = { 14, 0, 0, 0, -0.1, 0.2 }, Lid = { 40 } }, S = { Body = { -12 }, Lid = { 20, 0, 0, 0, 0.7, -2.6 } }, hold = 0.2 },
	},
}
KINDS.kk_hookhand = {
	s = 1.6, roots = { "Torso", "LegR", "LegL" },
	go = function(A: any, X: any)
		A("Chain", 6 * wave(X, 1.6), 0, 7 * wave(X, 1.1))
	end,
	acts = {
		kv_haul = { W = { Torso = { 8, -40 }, ArmR = { -50, 0, 30 }, ForeR = { 20 }, Head = { 0, 34 }, Chain = { -40 } }, S = { Torso = { -16, 30 }, ArmR = { 92 }, ForeR = { -6 }, Head = { 6, -24 }, Chain = { 60, 0, 0, 0, 1.6, -3.4 } }, hold = 0.2 },
		kv_boots = { W = { Torso = { 12, 0, 10 }, LegR = { 74 }, ShinR = { -60 }, ArmR = { 20, 0, 50 }, ArmL = { 20, 0, -50 } }, S = { Torso = { -20, 0, -4, 0, -0.25, 0 }, LegR = { 14 }, ArmR = { 10, 0, 34 }, ArmL = { 10, 0, -34 } } },
		kv_hose = { W = { Torso = { 14 }, ArmL = { 60, 0, 10 }, ForeL = { 60 }, Head = { 10 } }, S = { Torso = { -10 }, ArmL = { 78 }, ForeL = { 4 }, Head = { -4 } }, hold = 0.5, shake = 3 },
	},
}
-- a drum's sticks: one arm, then the other, and the skin gives
local function beats(A: any, X: any, deep: number)
	local r = A.r
	local n = r.model:GetAttribute("Beat")
	if n ~= r.beatN then
		r.beatN, r.beatT = n, X.t
	end
	local k = 1 - smooth((X.t - (r.beatT or -9)) / 0.3)
	if k > 0 then
		local s = if (n or 0) % 2 == 0 then "R" else "L"
		A("Arm" .. s, 26 * k)
		A("Fore" .. s, -30 * k)
		A("Torso", -6 * k, 0, 0, 0, -0.08 * k, 0)
	end
	A("Drum", 0, 0, 0, 0, 0, deep * k)
end
KINDS.kk_thumper = {
	s = 1.35, roots = { "Torso", "LegR", "LegL" },
	go = function(A: any, X: any)
		local p = X.t * 3.1 + X.seed
		-- (he keeps time even when he only stands there)
		A("ArmR", 34 + 9 * max(0, sin(p)))
		A("ArmL", 34 + 9 * max(0, -sin(p)))
		A("ForeR", 34)
		A("ForeL", 34)
		beats(A, X, 0.16)
	end,
	acts = {
		kv_sticks = { W = { Torso = { 10, 0 }, ArmR = { 112 }, ArmL = { 112 }, Head = { 8 } }, S = { Torso = { -26, 0, 0, 0, -0.15, 0 }, ArmR = { 6 }, ArmL = { 6 }, Head = { 10 } } },
		kv_march = { W = { Torso = { 12, 0, 0, 0, 0, 0.2 }, ArmR = { 60 }, ArmL = { 60 }, Head = { -6 } }, S = { Torso = { -20 }, ArmR = { 74 }, ArmL = { 74 } } },
		kv_beat1 = { W = { Torso = { 14 }, ArmR = { 116 }, Head = { 14 } }, S = { Torso = { -16 }, ArmR = { -12 }, Drum = { 0, 0, 0, 0, 0, 0.3 } } },
		kv_beat2 = { W = { Torso = { 14 }, ArmL = { 116 }, Head = { 14 } }, S = { Torso = { -16 }, ArmL = { -12 }, Drum = { 0, 0, 0, 0, 0, 0.3 } } },
		kv_beat3 = { W = { Torso = { 20, 0, 0, 0, 0.1, 0 }, ArmR = { 126 }, ArmL = { 126 }, Head = { 20 } }, S = { Torso = { -28, 0, 0, 0, -0.2, 0 }, ArmR = { -14 }, ArmL = { -14 }, Drum = { 0, 0, 0, 0, 0, 0.42 } }, hold = 0.25 },
	},
}

-- ── the guardians ──
KINDS.kk_rivermaw = {
	s = 3, roots = { "Neck", "Seg1" },
	go = function(A: any, X: any)
		A("MandR", 0, 7 + 7 * wave(X, 1.7))
		A("MandL", 0, -7 - 7 * wave(X, 1.7))
		A("Neck", 3 * wave(X, 0.9), 9 * wave(X, 0.6) * (1 - X.moving))
		A("Head", 0, -6 * wave(X, 0.6, 0.6) * (1 - X.moving))
	end,
	acts = {
		kv_surge = { W = { Neck = { 28, 0, 0, 0, 0, 0.8 }, Head = { -10 }, MandR = { 0, -34 }, MandL = { 0, 34 } }, S = { Neck = { -24, 0, 0, 0, 0.3, 0 }, Head = { 26 }, Jaw = { -34 }, MandR = { 0, 20 }, MandL = { 0, -20 } }, shake = 2 },
		kv_spew = { W = { Neck = { 30, 0, 0, 0, 0, 0.6 }, Head = { 24 }, Jaw = { -8 } }, S = { Neck = { -12 }, Head = { 8 }, Jaw = { -44 }, MandR = { 0, -44 }, MandL = { 0, 44 } }, hold = 0.45, shake = 3 },
		kv_coil = { W = { Neck = { 10, 46 }, Head = { 0, -26 }, Seg1 = { 0, -40 }, Seg2 = { 0, -36 }, Seg3 = { 0, -30 }, Seg4 = { 0, -26 } }, S = { Neck = { 0, -46 }, Head = { 0, 26 }, Seg1 = { 0, 48 }, Seg2 = { 0, 46 }, Seg3 = { 0, 40 }, Seg4 = { 0, 34 }, Seg5 = { 0, 26 } }, hold = 0.25 },
		kv_under = { W = { Neck = { -54, 0, 0, 0, -0.8, 0.3 }, Head = { 30 } }, air = { Neck = { 74 }, Head = { 16 }, Jaw = { -40 }, Seg1 = { -26 }, Seg2 = { -20 }, Seg3 = { 14 }, Seg4 = { 18 }, Seg5 = { 14 } }, S = { Neck = { -20 }, Head = { 14 }, Jaw = { -20 } } },
	},
}
KINDS.kk_glazier = {
	s = 2.9, roots = { "Torso", "LegR", "LegL" },
	go = function(A: any, X: any)
		A("Rack", 2 * wave(X, 0.9), 0, 2.5 * wave(X, 0.7))
		-- (he never stops turning the pipe: glass that rests falls off)
		A("Blow", 0, 0, (X.t * 90) % 360)
		A("Head", 0, 10 * wave(X, 0.4))
	end,
	acts = {
		kv_pipe = { W = { Torso = { 6, -30 }, ArmR = { 40, 0, 20 }, ForeR = { 40 }, Head = { 0, 26 } }, S = { Torso = { -14, 26 }, ArmR = { 78 }, ForeR = { -8 }, Head = { 0, -20 } } },
		kv_gather = { W = { Torso = { 16 }, ArmR = { 84 }, ForeR = { 40 }, ArmL = { 84, 0, 20 }, ForeL = { 30 }, Head = { 12 } }, S = { Torso = { -18 }, ArmR = { 50 }, ForeR = { 0 }, ArmL = { 30, 0, -30 }, Head = { 6 } }, hold = 0.2 },
		kv_rack = { W = { Torso = { -26, 0, 0, 0, -0.2, 0.2 }, Rack = { 12, 0, 0, 0, 0, 0.2 }, ArmR = { -30, 0, 34 }, ArmL = { -30, 0, -34 }, Head = { 20 } }, S = { Torso = { 14 }, Rack = { -46, 0, 0, 0, 0.8, -0.8 }, ArmR = { 60, 0, 60 }, ArmL = { 60, 0, -60 }, Head = { 4 } }, hold = 0.25 },
		kv_twin = { W = { Torso = { 8 }, ArmR = { 140, 0, 26 }, ArmL = { 140, 0, -26 }, Head = { 14 } }, S = { Torso = { -22 }, ArmR = { 66, 0, 18 }, ArmL = { 66, 0, -18 }, Head = { 8 } }, hold = 0.2 },
		kv_ring = { W = { Torso = { 6, 50 }, ArmL = { 70, 0, -20 }, ArmR = { 30, 0, 40 }, Head = { 0, -30 } }, S = { Torso = { -6, -60 }, ArmL = { 70, 0, -70 }, ArmR = { 50, 0, 60 }, Head = { 0, 40 } }, hold = 0.2 },
	},
}

-- ── Thrum: everything he does is on the beat (server/HunterLive/IslandDrum) ──
KINDS.kk_thrum = {
	s = 3.3, roots = { "Torso", "LegR", "LegL" },
	go = function(A: any, X: any)
		local r = A.r
		-- (the bar he is in, by the hall's own clock: he nods on every beat, and the arm that is next comes up)
		local t0, beat = r.model:GetAttribute("DrumT0"), r.model:GetAttribute("DrumBeat") or 0.78
		local u = if type(t0) == "number" then (now() - t0) / beat else X.t / beat
		local f = u % 1
		local n = math.floor(u) % 4
		local nod = (1 - f) ^ 3
		local still = ease(r, "stillK", if r.model:GetAttribute("Open") then 1 else 0, 5, X.dt)
		local on = (1 - still) * (1 - 0.6 * X.moving)
		A("Head", -9 * nod * on, 6 * wave(X, 0.5))
		A("Torso", -3 * nod * on, 0, 0, 0, -0.06 * nod * on, 0)
		A("ArmR", (30 + (if n % 2 == 0 then 40 * smooth(f) else 0)) * on, 0, 10 * on)
		A("ArmL", (30 + (if n % 2 == 1 then 40 * smooth(f) else 0)) * on, 0, -10 * on)
		A("ForeR", 28 * on)
		A("ForeL", 28 * on)
		-- (his rhythm is broken: the sticks hang, his head goes)
		A("Torso", -22 * still, 0, 4 * still * sin(X.t * 1.4), 0, -0.3 * still, 0)
		A("Head", -20 * still, 0, 10 * still * sin(X.t * 2.3))
		A("ArmR", 12 * still, 0, 16 * still)
		A("ArmL", 12 * still, 0, -16 * still)
	end,
	acts = {
		kv_one = { W = { Torso = { 14, -16 }, ArmR = { 116, 0, 10 }, ForeR = { 20 }, Head = { 8, 10 } }, S = { Torso = { -26, 14, 0, 0, -0.2, 0 }, ArmR = { 24 }, Head = { 10 } } },
		kv_drumroll = { W = { Torso = { 6 }, ArmR = { 50 }, ArmL = { 50 }, Head = { 6 } }, S = { Torso = { -14 }, ArmR = { 10 }, ArmL = { 10 } }, trill = "Arm", hold = 0.8 },
		kv_two = { W = { Torso = { 10 }, ArmR = { 80, 0, 60 }, ArmL = { 80, 0, -60 }, Head = { 14 } }, S = { Torso = { -16 }, ArmR = { 50, 0, -20 }, ArmL = { 50, 0, 20 }, Head = { 4 } } },
		kv_close = { W = { Torso = { 18, 0, 0, 0, 0.15, 0 }, ArmR = { 130, 0, 14 }, ArmL = { 130, 0, -14 }, Head = { 20 } }, S = { Torso = { -34, 0, 0, 0, -0.35, 0 }, ArmR = { 20 }, ArmL = { 20 }, Head = { 16 } }, hold = 0.2 },
		kv_lane = { W = { Torso = { 8, -46 }, ArmR = { 60, 0, 60 }, ForeR = { 20 }, Head = { 0, 40 } }, S = { Torso = { -16, 34 }, ArmR = { 76 }, Head = { 0, -26 } } },
		kv_lanes = { W = { Torso = { 12 }, ArmR = { 118, 0, 44 }, ArmL = { 118, 0, -44 }, Head = { 12 } }, S = { Torso = { -28, 0, 0, 0, -0.2, 0 }, ArmR = { 46, 0, 30 }, ArmL = { 46, 0, -30 } } },
		kv_fan = { W = { Torso = { 4, 60 }, ArmR = { 70, 0, 20 }, ArmL = { 40, 0, -70 }, Head = { 0, -44 } }, S = { Torso = { -14, -54 }, ArmR = { 60, 0, 50 }, ArmL = { 60, 0, 10 }, Head = { 0, 40 } }, hold = 0.25 },
	},
}

-- ── Old Bellows (server/HunterLive/IslandBellows): he can't walk; the whole of him breathes ──
-- his arm to a place: where his joints are in his body (tools/blender/lava_kin.py), in the sizes it was made in. The upper
-- arm and the forearm are turned so that the fist is AT that place, whatever his chest is doing meanwhile
local V, CF = Vector3.new, CFrame.new
local TORSO, CHEST, ARM, ELBOW, FIST = V(0, 0.6, 0.2), V(0, 2.6, 0.3), V(2.62, 5.35, 0.1), V(3.95, 3.3, -0.1), V(2.873, 0.967, -2.253)
local UPPER, LOWER = ELBOW - ARM, FIST - ELBOW
-- how he leans on one: where the fist lies, and where it is before it comes down (his own right side)
local PLANT, RAISED = V(2.8, 2.3, -5.5), V(3.3, 9.4, -3.2)
local OVER, DOWN = V(1.4, 10.6, -1.6), V(1.05, 1.5, -5.4) -- (both together: `kv_weight`)
local function frame(a: Vector3, n: Vector3): CFrame
	local x = a.Unit
	local z = n.Unit
	return CFrame.fromMatrix(V(0, 0, 0), x, z:Cross(x), z)
end
local function armTo(pose: { [string]: CFrame }, side: number, at: Vector3): (CFrame, CFrame)
	-- (worked out for the right arm; the left one is its mirror: x turned round before, y and z of the turn after)
	local function flip(cf: CFrame): CFrame
		if side > 0 then
			return cf.Rotation
		end
		local x, y, z = cf.RightVector, cf.UpVector, -cf.LookVector
		return CFrame.fromMatrix(V(0, 0, 0), V(x.X, -x.Y, -x.Z), V(-y.X, y.Y, y.Z), V(-z.X, z.Y, z.Z))
	end
	local torso, chest = flip(pose.Torso or CF()), flip(pose.Chest or CF())
	local whole = torso * chest
	local shoulder = TORSO + torso * (CHEST - TORSO) + whole * (ARM - CHEST)
	local v = whole:Inverse() * (at - shoulder)
	local la, lb = UPPER.Magnitude, LOWER.Magnitude
	local d = clamp(v.Magnitude, abs(la - lb) + 0.05, la + lb - 0.04)
	v = v.Unit * d
	local along = (la * la - lb * lb + d * d) / (2 * d)
	local pole = whole:Inverse() * V(0.55, 1, 0.1) -- (his elbow: up, and out to the side)
	pole -= v.Unit * pole:Dot(v.Unit)
	local e = v.Unit * along + pole.Unit * math.sqrt(max(0, la * la - along * along))
	local arm = frame(e, e:Cross(v - e)) * frame(UPPER, UPPER:Cross(LOWER)):Inverse()
	local n = UPPER:Cross(LOWER).Unit
	local to = arm:Inverse() * (v - e)
	local turn = math.atan2(n:Dot(LOWER:Cross(to)), LOWER:Dot(to))
	return flip(arm), flip(CFrame.fromAxisAngle(n, turn))
end
Anim.armTo = armTo -- (tests)
KINDS.kk_bellows = {
	s = 7.5, roots = { "Torso" }, stands = true,
	-- (over everything else he does: a fist that lies on a stone lies there)
	last = function(r: any, pose: { [string]: CFrame }, on: any?)
		if on and on.id == "kv_weight" then
			-- (both arms, right up over his head and down before him)
			local k = max(on.w, on.k)
			for side, S in { [1] = "R", [-1] = "L" } do
				local arm, fore = armTo(pose, side, OVER:Lerp(DOWN, on.k ^ 2))
				pose["Arm" .. S] = (pose["Arm" .. S] or CF()):Lerp(arm, k)
				pose["Fore" .. S] = (pose["Fore" .. S] or CF()):Lerp(fore, k)
			end
			return
		end
		local k = r.leanK or 0
		if k < 0.01 then
			return
		end
		local side = r.leanSide
		local arm, fore = armTo(pose, side, RAISED:Lerp(PLANT, (r.leanDown or 0) ^ 2))
		local S = if side > 0 then "R" else "L"
		pose["Arm" .. S] = (pose["Arm" .. S] or CF()):Lerp(arm, k)
		pose["Fore" .. S] = (pose["Fore" .. S] or CF()):Lerp(fore, k)
	end,
	go = function(A: any, X: any)
		local r = A.r
		local m = r.model
		-- full: 1 all of the air is in (his ribs are open, the fire behind them shows), 0 none
		local how, t0, secs = m:GetAttribute("Breath"), m:GetAttribute("BreathT0"), m:GetAttribute("BreathFor") or 8
		local full
		if type(t0) == "number" then
			local u = smooth((now() - t0) / secs)
			full = if how == "in" then u elseif how == "out" then 1 - u elseif how == "hold" then 1 else 0
		else
			full = 0.5 + 0.5 * wave(X, 0.7)
		end
		full = ease(r, "fullK", full, 7, X.dt)
		local open = ease(r, "ribsK", if how == "in" or m:GetAttribute("Open") then 1 else 0.12, 3, X.dt)
		-- (all three valves are shut: he hangs there with his ribs wide open and gets no air)
		local gasp = ease(r, "gaspK", if (m:GetAttribute("Gasp") or 0) > now() then 1 else 0, 4, X.dt)
		open = math.max(open, gasp)
		full *= 1 - 0.8 * gasp
		-- (which fist, and when it comes down on a high stone; and he is struck so hard that he lets go of his breath)
		local word = m:GetAttribute("Lean")
		local side, lands = string.match(if type(word) == "string" then word else "", "^(%u) (%S+)$")
		if side then
			r.leanSide, r.leanAt = if side == "R" then 1 else -1, tonumber(lands) or 0
		end
		r.leanK = if side then smooth((now() - r.leanAt + 1.7) / 1) elseif (r.leanK or 0) > 0.01 then ease(r, "leanK", 0, 5, X.dt) else 0
		local lean = if side then smooth((now() - r.leanAt + 0.22) / 0.22) else r.leanK
		r.leanDown = lean
		local n = m:GetAttribute("Flinch")
		if n ~= r.flinchN then
			r.flinchN, r.flinchT, r.flinchBy = n, if n then X.t else nil, if (r.leanK or 0) > 0.5 then -1 else 1
		end
		local fl = if r.flinchT then up((X.t - r.flinchT) / 1.1) ^ 0.7 else 0
		local roarN = m:GetAttribute("Roar")
		if roarN ~= r.roarN then
			r.roarN, r.roarT = roarN, if roarN then X.t else nil
		end
		-- (he bends over what he has in him, 0.35 s; then it comes out, his arms wide and his ribs flung open, 1.5 s)
		local rt = if r.roarT then X.t - r.roarT else 9
		local wind = if rt < 0.35 then smooth(rt / 0.35) else 1 - smooth((rt - 0.35) / 0.16)
		local cry = if rt < 0.35 then 0 else smooth((rt - 0.35) / 0.18) * (1 - smooth((rt - 1.7) / 0.5))
		local cold = ease(r, "coldK", if m:GetAttribute("Cold") or r.deathT then 1 else 0, 0.8, X.dt)
		local live = 1 - cold
		A("Chest", (4 * full - 2) * live, 0, 1.2 * wave(X, 0.5) * live, 0, 0.16 * full * live, 0.05 * full)
		if lean > 0.01 then
			-- (his whole weight on that arm: he hangs over the floor, and he strains)
			A("Torso", -8 * lean)
			A("Chest", -20 * lean + 1.4 * sin(X.t * 9) * lean, 8 * r.leanSide * lean)
			A("Head", 14 * lean, -10 * r.leanSide * lean)
		end
		if wind > 0.01 or cry > 0.01 then
			local z = sin(X.t * 47) * 1.6 * cry
			open = math.max(open, cry)
			A("Torso", -12 * wind + 9 * cry)
			A("Chest", -18 * wind + 17 * cry, 0, z)
			A("Head", -20 * wind + 34 * cry, z)
			A("Jaw", -34 * cry)
			A("ArmR", 20 * wind + 26 * cry, 0, -8 * wind + 58 * cry)
			A("ArmL", 20 * wind + 26 * cry, 0, 8 * wind - 58 * cry)
			A("ForeR", 20 * wind + 16 * cry)
			A("ForeL", 20 * wind + 16 * cry)
		end
		if fl > 0.01 then
			local z = sin(X.t * 38) * 2.4 * fl
			A("Torso", (if r.flinchBy > 0 then 9 else -7) * fl, 0, z * 0.5)
			A("Chest", (if r.flinchBy > 0 then 16 else -12) * fl, 0, z)
			A("Head", (if r.flinchBy > 0 then 26 else -16) * fl)
			A("Jaw", -26 * fl)
			open *= 1 - 0.8 * fl * (if r.flinchBy > 0 then 1 else 0)
		end
		for i = 1, 3 do
			-- (a rib's hinge is at his side: it swings forward and out)
			local a = (8 + 34 * open + 10 * full) * live
			A("Rib" .. i .. "R", 0, -a, (i - 2) * 5 * open, 0.12 * open, 0, 0)
			A("Rib" .. i .. "L", 0, a, -(i - 2) * 5 * open, -0.12 * open, 0, 0)
		end
		local beat = abs(sin(X.t * 1.7)) ^ 6 * live
		A("Heart", 0, 0, 0, 0, 0.05 * beat, -0.16 * beat - 0.2 * open)
		-- (the valves on his collar turn with the air)
		local turn = X.t * (if how == "in" then 160 elseif how == "out" then -240 else 14)
		if m:GetAttribute("Split") then
			turn = sin(X.t * 31) * 12
		end
		A("ValveR", 0, 0, turn * live)
		A("ValveL", 0, 0, -turn * live)
		A("Jaw", -(6 + (if how == "out" then 26 else 3 * full)) * live - 14 * cold)
		A("Head", (5 * full - 3) * live - 26 * cold, 6 * wave(X, 0.35) * live, 0)
		-- (his fists rest on the rim of the lake)
		A("ArmR", 16 - 6 * full, 0, 9 + 3 * full)
		A("ArmL", 16 - 6 * full, 0, -9 - 3 * full)
		A("ForeR", 22)
		A("ForeL", 22)
		if gasp > 0.01 then
			local pant = sin(X.t * 7)
			A("Torso", -10 * gasp)
			A("Head", (-22 + 4 * pant) * gasp)
			A("Jaw", (-24 - 5 * pant) * gasp)
			A("Chest", 3 * pant * gasp)
		end
		if cold > 0.01 then
			A("Torso", -14 * cold)
			A("ArmR", 16 * cold, 0, 12 * cold)
			A("ArmL", 16 * cold, 0, -12 * cold)
		end
	end,
	acts = {
		kv_fist = { W = { Chest = { 8, -26 }, ArmR = { 128, 0, 20 }, ForeR = { 20 }, Head = { 4, 22 } }, S = { Chest = { -20, 20 }, ArmR = { 40 }, ForeR = { -14 }, Head = { 12, -14 } }, hold = 0.35 },
		kv_brand = { W = { Chest = { 10, -20 }, ArmR = { 150, 0, 16 }, ForeR = { 30 }, Head = { 8, 16 } }, S = { Chest = { -26, 18 }, ArmR = { 36 }, ForeR = { -14 }, Head = { 16, -12 } }, hold = 0.45, shake = 1.5 },
		kv_fists = { W = { Chest = { 14 }, ArmR = { 138, 0, 14 }, ArmL = { 138, 0, -14 }, ForeR = { 24 }, ForeL = { 24 }, Head = { 16 } }, S = { Chest = { -26 }, ArmR = { 42 }, ArmL = { 42 }, ForeR = { -14 }, ForeL = { -14 }, Head = { 20 } }, hold = 0.4 },
		kv_sweep = { W = { Chest = { -4, 54 }, ArmL = { 34, 0, -66 }, ForeL = { -10 }, Head = { 0, -40 } }, S = { Chest = { -12, -50 }, ArmL = { 60, 0, 10 }, ForeL = { -14 }, Head = { 0, 40 } }, hold = 0.3 },
		kv_breath = { W = { Chest = { 16 }, Head = { 20 }, ArmR = { -10, 0, 20 }, ArmL = { -10, 0, -20 } }, S = { Chest = { -20 }, Head = { -6, 0, 0, 0, 0, -0.4 }, Jaw = { -34 }, ArmR = { 10, 0, 16 }, ArmL = { 10, 0, -16 } }, hold = 1.1, shake = 1.5 },
		kv_left = { W = { Chest = { 8, 26 }, ArmL = { 128, 0, -20 }, ForeL = { 20 }, Head = { 4, -22 } }, S = { Chest = { -20, -20 }, ArmL = { 40 }, ForeL = { -14 }, Head = { 12, 14 } }, hold = 0.35 },
		kv_weight = { W = { Torso = { 10, 0, 0, 0, 0.1, 0.15 }, Chest = { 20 }, Head = { 22 }, Jaw = { -20 } }, S = { Torso = { -14, 0, 0, 0, -0.2, 0 }, Chest = { -28 }, Head = { 20 }, Jaw = { -30 } }, hold = 0.9, shake = 1.2 },
		kv_lean = { W = { Chest = { 10 }, Head = { 8 } }, S = {}, hold = 0.1 }, -- (his arm: `armTo`)
		kv_seam = { W = { Chest = { 12 }, ArmR = { 120, 0, -10 }, ArmL = { 120, 0, 10 }, ForeR = { 30 }, ForeL = { 30 }, Head = { 10 } }, S = { Chest = { -30 }, ArmR = { 34, 0, -8 }, ArmL = { 34, 0, 8 }, Head = { 22 } }, hold = 0.35 },
		kv_boil = { W = { Chest = { 18, 0, 0, 0, 0.2, 0.1 }, ArmR = { 60, 0, 70 }, ArmL = { 60, 0, -70 }, Head = { 30 } }, S = { Chest = { -14, 0, 0, 0, -0.2, 0 }, ArmR = { 20, 0, 30 }, ArmL = { 20, 0, -30 }, Head = { -8 }, Jaw = { -30 } }, hold = 0.3, shake = 2 },
	},
}

-- (the beasts of the Shattered Sky are written the same way, in a file of their own)
pcall(function()
	for id, k in (require(script.Parent:WaitForChild("SkyAnim")) :: any).KINDS do
		KINDS[id] = k
	end
end)

function Anim.of(kind: any): any?
	return if type(kind) == "string" then KINDS[kind] else nil
end
-- does this one have a body of its own for what it winds up? (then the gait's plain lean stays out of it)
function Anim.acts(r: any): boolean
	local K = r.lava
	return K ~= nil and K.acts ~= nil and ((r.cast ~= nil and K.acts[r.cast] ~= nil) or (r.charge ~= nil and K.acts[r.charge] ~= nil))
end

-- over the pose the gait made. X: { t, dt, moving, speed }
function Anim.over(r: any, pose: { [string]: CFrame }, X: any)
	local K = r.lava
	local A = builder(r, pose, r.lavaK)
	X.seed = r.seed
	if K.go and (not r.deathT or K.stands) then
		K.go(A, X)
	end
	local on = if K.acts and not r.deathT then acting(r, K, X.t) else nil
	if not on then
		if K.last then
			K.last(r, pose, nil)
		end
		return
	end
	local act, w, k = on.act, on.w, on.k
	key(A, K, act.W, w)
	key(A, K, act.S, k)
	if act.shake then
		local z = act.shake * (if on.since then k else w * w) * sin(X.t * 52)
		A(K.roots[1], 0, z * 0.4, z)
	end
	if act.trill then
		local z = 24 * max(w * 0.4, k) * sin(X.t * 26)
		A(act.trill .. "R", z)
		A(act.trill .. "L", -z)
	end
	if act.spin then
		-- (its rock spins under it before it goes)
		A("Ball", (-act.spin * w * w * (X.t - on.from)) % 360)
	end
	if on.air then
		-- (it leaves the ground, all of it)
		local u = on.air
		local high = CFrame.new(0, 4 * (K.high or 5) * A.q * u * (1 - u), 0)
		for _, name in K.roots do
			pose[name] = high * (pose[name] or CFrame.identity)
		end
		key(A, K, act.air, up(u))
	end
	if K.last then
		K.last(r, pose, on)
	end
end

return Anim
