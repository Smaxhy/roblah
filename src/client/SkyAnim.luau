--[[
	HOW THE BEASTS OF THE SHATTERED SKY MOVE (BitLeveling, client; Hunter/SkyKin). They hop, walk and scuttle with the gaits
	every monster has (client/MonsterAnim); what is theirs alone lies over it, written as client/LavaAnim's is (which takes
	these in): `go` never stops, `acts` is each attack's own body (Hunter/SkyAttacks): W drawn back over the warning, S as it
	lands, air in a jump. { x, y, z in degrees, mx, my, mz in studs at the size it was made }.
]]
local Anim = {}
local KINDS: { [string]: any } = {}
Anim.KINDS = KINDS
local sin, abs, max = math.sin, math.abs, math.max

local function wave(X: any, rate: number, off: number?): number
	return sin(X.t * rate + X.seed + (off or 0))
end

-- ── Downnest ──
KINDS.burrowbud = {
	s = 0.9, roots = { "Torso" }, high = 5,
	go = function(A: any, X: any)
		-- (its two leaves lean where it goes, and its nose never rests)
		A("Sprout", -22 * X.moving + 7 * wave(X, 2.3), 0, 9 * wave(X, 1.4))
		A("Head", 5 * abs(wave(X, 5)) * (1 - X.moving), 14 * wave(X, 0.7) * (1 - X.moving))
	end,
	acts = {
		-- (it curls up, and goes head over heels down the line)
		sk_roll = { W = { Torso = { -16, 0, 0, 0, -0.3, 0.5 }, Head = { -30 }, Sprout = { 60 }, ArmR = { 50 }, ArmL = { 50 }, LegR = { -40 }, LegL = { -40 } }, S = { Torso = { -360, 0, 0, 0, 0.4, 0 }, Head = { -40 }, Sprout = { 80 }, ArmR = { 80 }, ArmL = { 80 }, LegR = { -80 }, LegL = { -80 } }, hold = 0.35 },
		sk_seed = { W = { Torso = { 26, 0, 0, 0, 0.1, 0.2 }, Head = { 24 }, Sprout = { -30 }, ArmR = { 40 }, ArmL = { 40 } }, S = { Torso = { -20 }, Head = { -26, 0, 0, 0, 0, -0.3 }, Sprout = { 50 } } },
		-- (it turns its back on you, and kicks)
		sk_husk = { W = { Torso = { 12, 180, 0, 0, 0, 0 }, Head = { -10 }, LegR = { 40 }, LegL = { 40 } }, S = { Torso = { -22, 180, 0, 0, 0.2, 0 }, LegR = { -80 }, LegL = { -80 }, ShinR = { 40 }, ShinL = { 40 } }, hold = 0.2 },
		sk_cuff = { W = { Torso = { 34, 0, 0, 0, 0.35, 0.3 }, ArmR = { 70, 0, 20 }, ArmL = { 70, 0, -20 }, Sprout = { -40 } }, S = { Torso = { -14, 0, 0, 0, -0.35, 0 }, ArmR = { -20 }, ArmL = { -20 }, Head = { -10 }, Sprout = { 40 } }, shake = 3 },
	},
}
KINDS.millseed = {
	s = 1, roots = { "Torso", "LegR", "LegL" }, high = 7,
	go = function(A: any, X: any)
		-- (the wheel turns in the wind; the faster it is, the sooner it does something)
		local r = A.r
		local busy = r.cast ~= nil or r.charge ~= nil
		r.wheel = (r.wheel or 0) + (if busy then 900 else 110 + 160 * X.moving) * math.min(X.dt, 0.1)
		A("Rotor", 0, 0, r.wheel % 360)
		A("Head", 0, 12 * wave(X, 0.6) * (1 - X.moving), 5 * wave(X, 1.1))
		A("ArmR", 0, 0, 14 + 5 * wave(X, 1.6))
		A("ArmL", 0, 0, -14 - 5 * wave(X, 1.6, 0.7))
	end,
	acts = {
		sk_stem = { W = { Torso = { 14, -24 }, Head = { 0, 20 }, ArmR = { -60, 0, 20 }, ForearmR = { 70 }, ArmL = { 40 } }, S = { Torso = { -16, 26, 0, 0, 0, -0.3 }, Head = { 0, -20 }, ArmR = { 92 }, ForearmR = { 0 }, ArmL = { -30 } } },
		sk_fan = { W = { Torso = { 0, 54 }, ArmR = { 80, 0, 60 }, ArmL = { 60, 0, -20 }, Head = { 0, -40 } }, S = { Torso = { -8, -60 }, ArmR = { 80, 0, 70 }, ArmL = { 40, 0, -80 }, Head = { 0, 40 } }, hold = 0.2 },
		sk_plant = { W = { Torso = { -14, 0, 0, 0, -0.3, 0 }, LegR = { 50 }, LegL = { 50 }, ShinR = { -80 }, ShinL = { -80 } }, air = { Torso = { 10 }, ArmR = { 40, 0, 110 }, ArmL = { 40, 0, -110 }, LegR = { -20 }, LegL = { 20 } }, S = { Torso = { -24, 0, 0, 0, -0.35, 0 }, ArmR = { -30, 0, 40 }, ArmL = { -30, 0, -40 } } },
		sk_chaff = { W = { Torso = { 20 }, Head = { 22 }, ArmR = { 130, 0, 40 }, ArmL = { 130, 0, -40 } }, S = { Torso = { -28 }, Head = { -16, 0, 0, 0, 0, -0.3 }, ArmR = { 60, 0, -10 }, ArmL = { 60, 0, 10 } }, hold = 0.4 },
	},
}

-- ── Clinker Rise ──
KINDS.kilnclaw = {
	s = 1.4, roots = { "Torso" }, high = 4,
	go = function(A: any, X: any)
		-- (the pincers open and shut while it thinks)
		local open = 12 + 12 * max(0, wave(X, 2.1))
		A("PincerR", 0, open)
		A("PincerL", 0, -open)
		A("ArmR", 0, 6 * wave(X, 0.9))
		A("ArmL", 0, 6 * wave(X, 0.9, 1))
		A("Head", 0, 10 * wave(X, 0.5))
	end,
	acts = {
		sk_tongs = { W = { Torso = { 12, 0, 0, 0, 0.2, 0.7 }, ArmR = { 24, -46 }, ArmL = { 24, 46 }, ClawR = { 0, -20 }, ClawL = { 0, 20 }, PincerR = { 0, 50 }, PincerL = { 0, -50 } }, S = { Torso = { -10, 0, 0, 0, -0.2, -0.9 }, ArmR = { 0, 40 }, ArmL = { 0, -40 }, PincerR = { 0, -10 }, PincerL = { 0, 10 } } },
		sk_plug = { W = { Torso = { -14, 0, 0, 0, -0.5, 0 }, ArmR = { -16 }, ArmL = { -16 }, Head = { -10 } }, S = { Torso = { 10, 0, 0, 0, 0.35, 0.3 }, ArmR = { 30 }, ArmL = { 30 }, Head = { 16 } }, shake = 4, hold = 0.2 },
		-- (a crab: it goes sideways)
		sk_rail = { W = { Torso = { 0, 84, 0, 0, -0.4, 0 }, ArmR = { 10, 30 }, ArmL = { 10, -30 } }, S = { Torso = { 0, 90, 8, 0, -0.1, 0 }, ArmR = { 40, 0, 20 }, ArmL = { 40, 0, -20 } }, hold = 0.4, shake = 2 },
		sk_coil = { W = { Torso = { 0, 40, 0, 0, -0.7, 0 }, ArmR = { 0, -50 }, ArmL = { 0, 50 } }, S = { Torso = { 0, -70, 0, 0, 0.3, 0 }, ArmR = { 0, -20, 20 }, ArmL = { 0, 20, -20 } }, hold = 0.3 },
	},
}
KINDS.coalskip = {
	s = 1.4, roots = { "Torso" }, high = 4,
	go = function(A: any, X: any)
		-- (a ripple runs down it, ring after ring, and its jaws work)
		local rate = 2.4 + 5 * X.moving
		for k = 1, 5 do
			A("Tail" .. k, 0, (5 + 6 * X.moving) * sin(X.t * rate - k * 0.9 + X.seed))
		end
		A("Head", 0, 9 * sin(X.t * rate + X.seed))
		local bite = 10 * max(0, wave(X, 3.4))
		A("JawR", 0, bite)
		A("JawL", 0, -bite)
	end,
	acts = {
		sk_train = { W = { Torso = { -6, 0, 0, 0, -0.4, 0.9 }, Head = { -14 }, JawR = { 0, -34 }, JawL = { 0, 34 }, Tail1 = { 0, 16 }, Tail2 = { 0, -24 }, Tail3 = { 0, 26 }, Tail4 = { 0, -24 } }, S = { Torso = { 4, 0, 0, 0, 0, -0.6 }, Head = { 10 }, JawR = { 0, 20 }, JawL = { 0, -20 } }, hold = 0.45, shake = 2 },
		sk_knot = { W = { Torso = { 0, -30, 0, 0, -0.3, 0 }, Tail1 = { 0, 34 }, Tail2 = { 0, 38 }, Tail3 = { 0, 40 }, Tail4 = { 0, 42 }, Tail5 = { 0, 42 } }, S = { Torso = { 0, 40, 0, 0, 0.3, 0 }, Head = { 20 }, Tail1 = { 0, -14 }, Tail2 = { 0, -10 }, Tail3 = { 0, -10 } }, shake = 3 },
		sk_skim = { W = { Torso = { 0, 24 }, Head = { 0, -20 }, Tail1 = { 0, -30 }, Tail2 = { 0, -30 }, Tail3 = { 0, -30 }, Tail4 = { 0, -26 } }, S = { Torso = { 0, -40 }, Head = { 0, 26 }, Tail1 = { 0, 44 }, Tail2 = { 0, 44 }, Tail3 = { 0, 40 }, Tail4 = { 0, 36 } }, hold = 0.25 },
		sk_bite = { W = { Torso = { 10, 0, 0, 0, 0.2, 0.5 }, Head = { 26 }, JawR = { 0, -44 }, JawL = { 0, 44 } }, S = { Torso = { -8, 0, 0, 0, -0.1, -0.9 }, Head = { -12 }, JawR = { 0, 26 }, JawL = { 0, -26 } } },
	},
}

-- ── Glasswater Reach ──
KINDS.prismray = {
	s = 1.5, roots = { "Torso" }, high = 5,
	go = function(A: any, X: any)
		-- (it rows through the air: both wings down together, the tips a little later, and the tail follows)
		local rate = 2.2 + 2.4 * X.moving
		local beat = sin(X.t * rate + X.seed)
		A("Torso", 4 * beat, 0, 0, 0, 0.5 * sin(X.t * rate + X.seed + 1.4))
		A("WingR", 0, 0, 20 * beat + 4)
		A("WingL", 0, 0, -20 * beat - 4)
		A("Tail1", 8 * sin(X.t * rate + X.seed - 1.1), 10 * wave(X, 0.8))
		A("Tail2", 10 * sin(X.t * rate + X.seed - 2), 14 * wave(X, 0.8, -0.7))
		A("Head", -4 * beat, 10 * wave(X, 0.6) * (1 - X.moving))
		A("BarbR", 0, 8 * wave(X, 1.9))
		A("BarbL", 0, -8 * wave(X, 1.9))
	end,
	acts = {
		sk_sheet = { W = { Torso = { -22, 0, 0, 0, 1.4, 0.8 }, WingR = { 0, 0, 52 }, WingL = { 0, 0, -52 }, Head = { 16 }, Tail1 = { -20 } }, S = { Torso = { 18, 0, 0, 0, -0.8, -1.4 }, WingR = { 0, -16, -34 }, WingL = { 0, 16, 34 }, Head = { -12 }, Tail1 = { 24 } }, hold = 0.3 },
		-- (it turns over once on its way down the lane)
		sk_mirror = { W = { Torso = { 16, 0, 24, 0, 1.6, 1.2 }, WingR = { 0, 30, 24 }, WingL = { 0, -30, -24 }, Tail1 = { -16 } }, S = { Torso = { -8, 0, 360, 0, -0.4, 0 }, WingR = { 0, 46, 0 }, WingL = { 0, -46, 0 }, Tail1 = { 0 }, Tail2 = { 0 } }, hold = 0.4 },
		sk_glitter = { W = { Torso = { 6, 180, 0, 0, 0.3, 0 }, Tail1 = { 40, 24 }, Tail2 = { 54, 26 } }, S = { Torso = { -10, 180, 0, 0, 0.4, 0 }, Tail1 = { -12, -40 }, Tail2 = { -16, -52 }, WingR = { 0, 0, 24 }, WingL = { 0, 0, -24 } }, hold = 0.2 },
		sk_focus = { W = { Torso = { -30, 0, 0, 0, 1.8, 0.4 }, Head = { 20 }, WingR = { 0, 26, 36 }, WingL = { 0, -26, -36 }, BarbR = { 0, -20 }, BarbL = { 0, 20 } }, S = { Torso = { 8, 0, 0, 0, 0.4, -0.4 }, WingR = { 0, -10, -20 }, WingL = { 0, 10, 20 }, BarbR = { 0, 24 }, BarbL = { 0, -24 } }, shake = 2 },
	},
}
KINDS.coilfin = {
	s = 1.45, roots = { "Torso" }, high = 9,
	go = function(A: any, X: any)
		-- (it hangs upright in the air, its little fins whirr, its tail winds and unwinds)
		local whirr = sin(X.t * 19 + X.seed)
		A("Torso", 5 * wave(X, 1.3) - 14 * X.moving, 0, 4 * wave(X, 0.9), 0, 0.35 * wave(X, 1.7))
		A("FinR", 0, 26 * whirr, 6)
		A("FinL", 0, -26 * whirr, -6)
		A("Head", 6 * wave(X, 1.3, 1) + 10 * X.moving, 16 * wave(X, 0.5) * (1 - X.moving))
		A("Tail1", 10 * wave(X, 1.3, -0.8) + 16 * X.moving, 0, 8 * wave(X, 0.9, -0.8))
		A("Tail2", 0, 0, 14 * wave(X, 0.9, -1.6))
	end,
	acts = {
		sk_loop = { W = { Torso = { 0, -60, 0, 0, 0.7, 0 }, Tail1 = { 30, 0, 24 }, Tail2 = { 0, 0, 40 }, Head = { 12, 40 } }, S = { Torso = { 0, 300, 0, 0, -0.3, 0 }, Tail1 = { -14, 0, -30 }, Tail2 = { 0, 0, -50 }, Head = { -8 } }, hold = 0.3 },
		sk_pipette = { W = { Torso = { -14, 0, 0, 0, 0.2, 0.9 }, Head = { 8, 0, 0, 0, 0, 0.3 }, FinR = { 0, 40 }, FinL = { 0, -40 } }, S = { Torso = { 12, 0, 0, 0, 0, -0.9 }, Head = { -4, 0, 0, 0, 0, -0.5 }, Tail1 = { -24 } }, shake = 2 },
		sk_pearls = { W = { Torso = { -16, 0, 0, 0, 0.6, 0.3 }, Head = { 52 }, FinR = { 0, 0, 50 }, FinL = { 0, 0, -50 }, Tail1 = { 20 } }, S = { Torso = { 10 }, Head = { -26 }, FinR = { 0, 0, -30 }, FinL = { 0, 0, 30 }, Tail1 = { -10 } }, hold = 0.6 },
		-- (the fins on its back stand up, and it shows you its back)
		sk_spines = { W = { Torso = { 22, 180, 0, 0, 0.3, 0 }, Head = { 20 }, Tail1 = { 30 } }, S = { Torso = { -24, 180, 0, 0, 0, 0.8 }, Head = { -20 }, Tail1 = { -20 }, FinR = { 0, 50 }, FinL = { 0, -50 } }, hold = 0.2 },
	},
}
KINDS.breakwater = {
	s = 3.2, roots = { "Torso" }, high = 10,
	go = function(A: any, X: any)
		-- (an old turtle with a gate on its back: slow breath, and the gauge between its towers swings the whole time)
		local up = 1 - (tonumber(A.r.model:GetAttribute("SkyRise")) or 1) -- (client/SkyDeeds: it lay there like a heap of stones)
		local notch = tonumber(A.r.model:GetAttribute("Notch")) or 0
		A("Torso", 1.2 * wave(X, 0.8) - 7 * up * (1 - up) * 4, 0, 5 * up, 0, 0.12 * wave(X, 0.8) - 2.1 * up)
		A("Head", 4 * wave(X, 0.8, 0.8) + 34 * up, 9 * wave(X, 0.37) * (1 - X.moving) * (1 - up), 0, 0, 0, 1.5 * up)
		A("Jaw", -3 - 3 * wave(X, 0.8, 1.4))
		-- (each time it runs into the well its gauge hangs lower)
		A("Pendulum", 0, 0, (10 + 12 * X.moving) * wave(X, 1.6) * (1 - up) + 22 * notch)
		A("Tail", 0, 14 * wave(X, 0.7))
	end,
	acts = {
		sk_sluice = { W = { Torso = { 6, 0, 0, 0, -0.5, 1.6 }, Head = { -16, 0, 0, 0, 0, 1.2 }, Jaw = { 4 }, ArmR = { 24 }, ArmL = { 24 }, Pendulum = { -30 } }, S = { Torso = { -4, 0, 0, 0, 0.1, -1.4 }, Head = { 8, 0, 0, 0, 0, -0.8 }, Jaw = { -16 }, Pendulum = { 34 } }, hold = 0.5, shake = 2 },
		sk_stopper = { W = { Torso = { 14, 0, 0, 0, 2.2, 1.2 }, ArmR = { 70 }, ArmL = { 70 }, ForearmR = { -40 }, ForearmL = { -40 }, Head = { 14 } }, S = { Torso = { -5, 0, 0, 0, -0.8, 0 }, ArmR = { -10 }, ArmL = { -10 }, Head = { -10 }, Jaw = { -12 }, Pendulum = { 24 } }, hold = 0.4 },
		sk_breakers = { W = { Torso = { 4, 0, 0, 0, 0, 0.8 }, Head = { 22, 0, 0, 0, 0.4, 1 }, Jaw = { 3 } }, S = { Torso = { -4, 0, 0, 0, 0, -0.6 }, Head = { -8, 0, 0, 0, 0, -0.8 }, Jaw = { -36 } }, hold = 0.5 },
		sk_mark = { W = { Torso = { 0, 0, 0, 0, -1, 0 }, Head = { -14 }, Pendulum = { 0, 0, 60 }, Tail = { 20 } }, S = { Torso = { 0, 0, 0, 0, 0.7, 0 }, Head = { 14 }, Jaw = { -20 }, Pendulum = { 0, 0, -60 }, Tail = { -14 } }, hold = 0.35, shake = 2 },
		sk_oldsea = { W = { Torso = { 8, 0, 0, 0, 0.8, 1 }, Pendulum = { -64 }, Head = { 10 } }, S = { Torso = { -8, 0, 0, 0, -0.3, -0.8 }, Pendulum = { 66 }, Head = { -8 }, Jaw = { -26 } }, hold = 0.45 },
		-- (it stays where it stands and turns: its tail is the blow)
		sk_backwash = { W = { Torso = { 0, 180, 0, 0, 0, 0 }, Tail = { 58 } }, S = { Torso = { -6, 180, 0, 0, 0.4, 0 }, Tail = { -28, 30 } }, hold = 0.3 },
	},
}

-- ── Vesper Groves ──
KINDS.nightpome = {
	s = 1.8, roots = { "Torso", "LegR", "LegL" }, high = 8,
	go = function(A: any, X: any)
		-- (an owl: its head turns by itself, far round, and stops; now and then it shakes its feathers out)
		local look = wave(X, 0.45)
		local far = if abs(look) > 0.8 then 74 * (if look > 0 then 1 else -1) else 0
		A.r.look = (A.r.look or 0) + (far - (A.r.look or 0)) * math.min(1, X.dt * 9)
		A("Head", 0, A.r.look * (1 - X.moving), 7 * wave(X, 0.9) * (1 - X.moving))
		local shiver = max(0, wave(X, 0.31, 2) - 0.93) * 14
		A("WingR", 0, 0, 5 + 5 * wave(X, 1.2) + 30 * shiver + 26 * X.moving * abs(wave(X, 8)))
		A("WingL", 0, 0, -5 - 5 * wave(X, 1.2) - 30 * shiver - 26 * X.moving * abs(wave(X, 8)))
		A("Tail", 6 * wave(X, 1.1))
	end,
	acts = {
		sk_windfall = { W = { Torso = { 14, 0, 0, 0, -0.5, 0 }, WingR = { 0, 0, 80 }, WingL = { 0, 0, -80 }, LegR = { 30 }, LegL = { 30 }, ShinR = { -50 }, ShinL = { -50 }, Head = { 12 } }, air = { Torso = { 24 }, WingR = { 0, -20, 96 }, WingL = { 0, 20, -96 }, LegR = { 60 }, LegL = { 60 }, FootR = { 30 }, FootL = { 30 }, Tail = { 20 } }, S = { Torso = { -16, 0, 0, 0, -0.45, 0 }, WingR = { 0, 0, 30 }, WingL = { 0, 0, -30 }, Head = { -10 } } },
		sk_drowsy = { W = { Torso = { -10, 0, 0, 0, 0, 0.4 }, Head = { 0, 0, 30 }, WingR = { 0, 30, 16 }, WingL = { 0, -30, -16 } }, S = { Torso = { 8, 0, 0, 0, 0, -0.5 }, Head = { -10, 0, -24 }, WingR = { 0, -30, 50 }, WingL = { 0, 30, -50 } }, hold = 0.45 },
		sk_bell = { W = { Torso = { 6, 0, 0, 0, -0.3, 0 }, Head = { -20 }, WingR = { 0, -40, 6 }, WingL = { 0, 40, -6 } }, S = { Torso = { -12, 0, 0, 0, 0.5, 0 }, Head = { 18 }, WingR = { 0, 20, 92 }, WingL = { 0, -20, -92 } }, shake = 3, hold = 0.3 },
		sk_branch = { W = { Torso = { 24, 0, 0, 0, -0.3, 0.8 }, Head = { -20 }, WingR = { 0, 40, 50 }, WingL = { 0, -40, -50 } }, S = { Torso = { -46, 0, 0, 0, 0.8, -0.5 }, Head = { 40 }, WingR = { 0, 50, 20 }, WingL = { 0, -50, -20 }, LegR = { -40 }, LegL = { -40 }, Tail = { 10 } }, hold = 0.35 },
	},
}
KINDS.sicklestem = {
	s = 1.7, roots = { "Torso", "LegR", "LegL" }, high = 11,
	go = function(A: any, X: any)
		-- (it sways like a stem in the wind, and its blades never quite rest)
		A("Torso", 3 * wave(X, 1.1), 0, 5 * wave(X, 0.8) * (1 - X.moving))
		A("Head", 0, 22 * wave(X, 0.5) * (1 - X.moving), 9 * wave(X, 0.8, 1))
		A("ArmR", 6 * wave(X, 1.4), 0, 0)
		A("ArmL", 6 * wave(X, 1.4, 1.2), 0, 0)
		A("BladeR", 10 * wave(X, 2.1))
		A("BladeL", 10 * wave(X, 2.1, 1.5))
	end,
	acts = {
		sk_sweep = { W = { Torso = { 0, -50, 0, 0, -0.2, 0 }, ArmR = { 10, -50, 0 }, ForearmR = { 0, -30 }, BladeR = { -40 }, Head = { 0, 36 }, ArmL = { -20 } }, S = { Torso = { -10, 60, 0, 0, -0.3, -0.5 }, ArmR = { -30, 60, 0 }, ForearmR = { -20, 40 }, BladeR = { -70 }, Head = { 0, -40 }, ArmL = { 20, 20 } } },
		sk_split = { W = { Torso = { 16, 0, 0, 0, 0.2, 0.5 }, ArmR = { 60, 20 }, ArmL = { 60, -20 }, BladeR = { 30 }, BladeL = { 30 }, Head = { 10 } }, S = { Torso = { -34, 0, 0, 0, -0.4, -0.8 }, ArmR = { -50, 34 }, ArmL = { -50, -34 }, BladeR = { -60 }, BladeL = { -60 }, Head = { 24 } } },
		sk_spores = { W = { Torso = { 10, 0, 0, 0, -0.7, 0 }, Head = { 20, 0, 0, 0, -0.4, 0 }, ArmR = { 0, 0, 30 }, ArmL = { 0, 0, -30 } }, S = { Torso = { -8, 0, 0, 0, 0.4, 0 }, Head = { -36, 0, 0, 0, 0.3, 0 }, ArmR = { 0, 0, 60 }, ArmL = { 0, 0, -60 } }, shake = 3, hold = 0.2 },
		sk_sheaf = { W = { Torso = { -16, 0, 0, 0, -0.3, -0.4 }, ArmR = { -50, -30 }, ArmL = { -50, 30 }, BladeR = { -50 }, BladeL = { -50 } }, S = { Torso = { 20, 0, 0, 0, 0.3, 0.6 }, ArmR = { 70, 20 }, ArmL = { 70, -20 }, BladeR = { 40 }, BladeL = { 40 }, Head = { 14 } }, hold = 0.3 },
	},
}

-- ── Rimewake ──
KINDS.sleetback = {
	s = 1.9, roots = { "Torso" }, high = 7,
	go = function(A: any, X: any)
		-- (heavy: its head swings low from side to side, as if it read the snow)
		A("Torso", 1.4 * wave(X, 1), 0, 0, 0, 0.12 * wave(X, 1))
		A("Head", 6 + 4 * wave(X, 0.9), 14 * wave(X, 0.42) * (1 - X.moving), 5 * wave(X, 0.42, 1) * (1 - X.moving))
		A("Tail", 6 * wave(X, 1.3), 16 * wave(X, 0.8))
	end,
	acts = {
		sk_plow = { W = { Torso = { -10, 0, 0, 0, -0.3, 1.1 }, Head = { -26 }, ArmR = { 26 }, ArmL = { 26 }, Tail = { 24 } }, S = { Torso = { -4, 0, 0, 0, 0, -0.9 }, Head = { -14 }, Tail = { -10 } }, hold = 0.45, shake = 3 },
		sk_hook = { W = { Torso = { 0, 34, 8, 0, 0, 0.5 }, Head = { -8, 38, 22 } }, S = { Torso = { 0, -36, -8, 0, 0, -0.5 }, Head = { 10, -44, -26 } }, hold = 0.25 },
		sk_mantle = { W = { Torso = { 0, 0, 0, 0, -0.9, 0 }, Head = { -24, 0, 0, 0, 0, 0.5 }, ArmR = { -18 }, ArmL = { -18 }, LegR = { 18 }, LegL = { 18 }, Tail = { 34 } }, S = { Torso = { 0, 0, 0, 0, 0.6, 0 }, Head = { 20 }, Tail = { -20 } }, shake = 4, hold = 0.3 },
		sk_bank = { W = { Torso = { 34, 0, 0, 0, 1.4, 0.8 }, ArmR = { 64 }, ArmL = { 64 }, ForearmR = { -40 }, ForearmL = { -40 }, Head = { 14 } }, S = { Torso = { -8, 0, 0, 0, -0.5, -0.5 }, ArmR = { -14 }, ArmL = { -14 }, Head = { -18 } }, hold = 0.4 },
	},
}
KINDS.chimeveil = {
	s = 1.9, roots = { "Torso" }, high = 9,
	go = function(A: any, X: any)
		-- (a bell that breathes: down a little, up a little, and seven ribbons that follow one after the other)
		local beat = wave(X, 1.5)
		A("Torso", 4 * wave(X, 0.7) - 10 * X.moving, 0, 5 * wave(X, 0.9), 0, 0.55 * beat)
		A("Head", 5 * wave(X, 1.1), 12 * wave(X, 0.5) * (1 - X.moving))
		for k = 1, 7 do
			A("Ribbon" .. k, 9 * wave(X, 1.5, -0.6 - k * 0.5) + 16 * X.moving, 0, 7 * wave(X, 1.1, k * 0.9))
			A("Ribbon" .. k .. "Tip", 12 * wave(X, 1.5, -1.3 - k * 0.5), 0, 8 * wave(X, 1.1, k * 0.9 - 0.7))
		end
	end,
	acts = {
		sk_chord = { W = { Torso = { 0, 0, 0, 0, 1.6, 0 }, Head = { 40 } }, S = { Torso = { 0, 0, 0, 0, -0.9, 0 }, Head = { -10 } }, shake = 2, hold = 0.3 },
		-- (it spins: the ribbons stand out like a skirt)
		sk_skirt = { W = { Torso = { 0, -80, 0, 0, 0.5, 0 }, Ribbon1 = { 0, 0, 30 }, Ribbon2 = { 30 }, Ribbon3 = { 30 }, Ribbon4 = { 0, 0, -30 }, Ribbon5 = { -30 }, Ribbon6 = { -30 }, Ribbon7 = { -20 } }, S = { Torso = { 0, 340, 0, 0, -0.4, 0 }, Ribbon1 = { 0, 0, 64 }, Ribbon2 = { 60 }, Ribbon3 = { 60 }, Ribbon4 = { 0, 0, -64 }, Ribbon5 = { -60 }, Ribbon6 = { -60 }, Ribbon7 = { -50 } }, hold = 0.4 },
		sk_string = { W = { Torso = { 12, 0, 0, 0, 0.2, 0.6 }, Head = { -8, 0, 0, 0, 0, -0.2 } }, S = { Torso = { -14, 0, 0, 0, 0, -0.8 }, Head = { 6 } }, shake = 2 },
		sk_tassels = { W = { Torso = { 0, 46, 14, 0, 0.3, 0.3 } }, S = { Torso = { -22, -50, -14, 0, 0, -0.6 }, Ribbon1 = { 50 }, Ribbon2 = { 64 }, Ribbon3 = { 64 }, Ribbon4 = { 50 } }, hold = 0.25 },
	},
}
KINDS.snowquill = {
	s = 3.6, roots = { "Torso", "LegR", "LegL" }, high = 16,
	go = function(A: any, X: any)
		-- (it stands on two points of gold and never quite still: a skater before the first step. Four wings steer)
		local slow = wave(X, 0.8)
		local up = 1 - (tonumber(A.r.model:GetAttribute("SkyRise")) or 1) -- (it stood there with its wings shut, like a heap of snow)
		local low = math.clamp(up * 1.6, 0, 1) -- (the low wings open first)
		if up > 0.01 then
			A("Torso", -16 * up, 0, 0, 0, -1.6 * up)
			A("Head", -34 * up)
			A("WingR", 0, 62 * up, -36 * up)
			A("WingL", 0, -62 * up, 36 * up)
			A("LowerWingR", 0, 58 * low, 30 * low)
			A("LowerWingL", 0, -58 * low, -30 * low)
			A("ArmR", 30 * up, -40 * up, 0)
			A("ArmL", 30 * up, 40 * up, 0)
			return
		end
		A("Torso", 2 * slow - 12 * X.moving, 0, 3 * wave(X, 0.5), 0, 0.3 * wave(X, 0.8))
		A("Head", 4 * wave(X, 0.8, 1), 20 * wave(X, 0.33) * (1 - X.moving), 8 * wave(X, 0.33) * (1 - X.moving))
		A("WingR", 0, 6 * slow, 8 * slow + 10 * X.moving)
		A("WingL", 0, -6 * slow, -8 * slow - 10 * X.moving)
		A("LowerWingR", 0, 5 * wave(X, 0.8, -0.8), 6 * wave(X, 0.8, -0.8) - 8 * X.moving)
		A("LowerWingL", 0, -5 * wave(X, 0.8, -0.8), -6 * wave(X, 0.8, -0.8) + 8 * X.moving)
		A("TrainR", 8 * wave(X, 1, -1.2) + 18 * X.moving, 0, 5 * wave(X, 0.7))
		A("TrainL", 8 * wave(X, 1, -1.4) + 18 * X.moving, 0, 5 * wave(X, 0.7))
		A("ArmR", 6 * wave(X, 0.8, 0.6), 0, 6)
		A("ArmL", 6 * wave(X, 0.8, 0.9), 0, -6)
		A("LegR", 14 * X.moving * wave(X, 3.2))
		A("LegL", -14 * X.moving * wave(X, 3.2))
	end,
	acts = {
		sk_stitch = { W = { Torso = { 8, 40, 0, 0, 0, 0.8 }, ArmR = { 96, 30, 20 }, ForearmR = { 50 }, Head = { 0, -36 }, WingR = { 0, -20, 24 } }, S = { Torso = { -8, -34, 0, 0, 0, -0.8 }, ArmR = { 40, -50, 0 }, ForearmR = { 4 }, Head = { 0, 30 }, WingR = { 0, 26, -10 } }, hold = 0.3 },
		sk_shear = { W = { Torso = { 12, 0, 0, 0, 0.7, 0.9 }, WingR = { 0, -40, 40 }, WingL = { 0, 40, -40 }, LowerWingR = { 0, -30, 20 }, LowerWingL = { 0, 30, -20 }, ArmR = { 0, 0, 60 }, ArmL = { 0, 0, -60 } }, S = { Torso = { -16, 0, 0, 0, 0, -1 }, WingR = { 0, 56, -10 }, WingL = { 0, -56, 10 }, LowerWingR = { 0, 40, 0 }, LowerWingL = { 0, -40, 0 }, ArmR = { 70, 0, 10 }, ArmL = { 70, 0, -10 } }, hold = 0.45 },
		sk_hem = { W = { Torso = { 0, -90, 0, 0, -0.5, 0 }, WingR = { 0, 0, -30 }, WingL = { 0, 0, 30 }, TrainR = { -20 }, TrainL = { -20 } }, S = { Torso = { 0, 330, 0, 0, 0.6, 0 }, WingR = { 0, 0, 26 }, WingL = { 0, 0, -26 }, TrainR = { 60 }, TrainL = { 60 } }, hold = 0.4 },
		sk_pinfall = { W = { Torso = { 14, 0, 0, 0, 1, 0 }, ArmL = { 170, 0, -10 }, ForearmL = { 10 }, Head = { 30 } }, S = { Torso = { -12, 0, 0, 0, -0.5, 0 }, ArmL = { 30, 0, -10 }, ForearmL = { 40 }, Head = { -16 } }, hold = 0.4 },
		sk_front = { W = { Torso = { 10, 0, 0, 0, 0.3, 1.2 }, LowerWingR = { 0, -46, 0 }, LowerWingL = { 0, 46, 0 }, WingR = { 0, 0, 40 }, WingL = { 0, 0, -40 } }, S = { Torso = { -20, 0, 0, 0, -0.4, -1.2 }, LowerWingR = { 0, 60, -10 }, LowerWingL = { 0, -60, 10 }, WingR = { 0, 30, -20 }, WingL = { 0, -30, 20 } }, hold = 0.45 },
		-- (it looks back, and comes the way it came)
		sk_back = { W = { Torso = { 6, 150, 0, 0, -0.2, 0.4 }, Head = { 0, 26 }, ArmR = { 40, 0, 40 }, ArmL = { 40, 0, -40 } }, S = { Torso = { -30, 0, 0, 0, -0.6, 0 }, ArmR = { -30, 0, 50 }, ArmL = { -30, 0, -50 }, WingR = { 0, -30, 6 }, WingL = { 0, 30, -6 }, TrainR = { 40 }, TrainL = { 40 }, LegR = { -20 }, LegL = { 30 } }, hold = 0.35 },
	},
}

-- ── the Noon Works ──
KINDS.oathcoil = {
	s = 2.1, roots = { "Torso" }, high = 10,
	go = function(A: any, X: any)
		-- (it weaves: head, neck and hood each a little later; when it moves it lies lower and the hood shuts)
		local w = wave(X, 1.1)
		A("Torso", 3 * wave(X, 0.7) - 12 * X.moving, 5 * w, 0, 0.35 * w, -0.4 * X.moving)
		A("Head", 5 * wave(X, 0.7, 1) + 9 * X.moving, -8 * w, 4 * w)
		A("HoodR", 0, 6 * wave(X, 0.9) + 26 * X.moving)
		A("HoodL", 0, -6 * wave(X, 0.9) - 26 * X.moving)
		A("Jaw", -3 - 3 * math.max(0, wave(X, 2.1)))
		A("Tail1", 0, 14 * wave(X, 1.1, -1) * (1 + X.moving))
		A("Tail2", 0, 20 * wave(X, 1.1, -1.8) * (1 + X.moving))
	end,
	acts = {
		-- (one half of the hood lights up; the bite comes from the other side)
		sk_oath = { W = { Torso = { 10, -26, 0, 0.8, 0, 0.8 }, Head = { 10, 20 }, HoodR = { 0, -40 }, HoodL = { 0, -20 }, Jaw = { -20 } }, S = { Torso = { -24, 22, 0, -0.6, -0.4, -1.3 }, Head = { -10, -10 }, HoodR = { 0, 20 }, HoodL = { 0, -20 }, Jaw = { -6 } }, hold = 0.2 },
		sk_lock = { W = { Torso = { 0, -50, 0, 0, -0.9, 0 }, Head = { -10 }, Tail1 = { 0, 60 }, Tail2 = { 0, 70 } }, S = { Torso = { 0, 300, 0, 0, 0.4, 0 }, Head = { 16 }, HoodR = { 0, -30 }, HoodL = { 0, 30 }, Tail1 = { 0, -50 }, Tail2 = { 0, -60 } }, hold = 0.4 },
		sk_fang = { W = { Torso = { 26, 0, 0, 0, 0.2, 1.8 }, Head = { -20 }, HoodR = { 0, -30 }, HoodL = { 0, 30 }, Jaw = { -30 } }, S = { Torso = { -52, 0, 0, 0, -1.2, -1.2 }, Head = { 40 }, HoodR = { 0, 40 }, HoodL = { 0, -40 }, Jaw = { -40 } }, hold = 0.35 },
		sk_wake = { W = { Torso = { 12, 0, 0, 0, 0.5, 0.6 }, HoodR = { 0, -62 }, HoodL = { 0, 62 }, Head = { 14 } }, S = { Torso = { -14, 0, 0, 0, -0.2, -0.7 }, HoodR = { 0, 54 }, HoodL = { 0, -54 }, Head = { -10 } }, hold = 0.35 },
	},
}
KINDS.sunvice = {
	s = 2.2, roots = { "Torso" }, high = 11,
	go = function(A: any, X: any)
		-- (the dial behind it turns the whole time, and its arms hang like weights on a scale)
		local r = A.r
		local busy = r.cast ~= nil or r.charge ~= nil
		r.dial = (r.dial or 0) + (if busy then 220 else 40) * math.min(X.dt, 0.1)
		A("Dial", 0, 0, r.dial % 360)
		A("Torso", 3 * wave(X, 0.8) - 9 * X.moving, 0, 5 * wave(X, 0.6), 0, 0.4 * wave(X, 1.2))
		A("Head", 4 * wave(X, 0.8, 1), 14 * wave(X, 0.4) * (1 - X.moving))
		A("ArmR", 8 * wave(X, 0.9), 0, 5 + 5 * wave(X, 0.6))
		A("ArmL", -8 * wave(X, 0.9), 0, -5 + 5 * wave(X, 0.6))
		A("ForearmR", 6 + 5 * wave(X, 0.9, -0.7))
		A("ForearmL", 6 - 5 * wave(X, 0.9, -0.7))
	end,
	acts = {
		sk_weight = { W = { Torso = { 12, 20, 0, 0, 0.6, 0.4 }, ArmR = { 165, 0, 14 }, ForearmR = { 20 }, Head = { 10, -14 } }, S = { Torso = { -22, -16, 0, 0, -0.7, -0.6 }, ArmR = { 36, 0, 0 }, ForearmR = { 6 }, Head = { -8 } }, hold = 0.35 },
		sk_beam = { W = { Torso = { 6, 0, 0, 0, 0.3, 0.5 }, ArmR = { 84, -34, 0 }, ArmL = { 84, 34, 0 }, ForearmR = { 26 }, ForearmL = { 26 } }, S = { Torso = { -8, 0, 0, 0, 0, -0.7 }, ArmR = { 90, 6, 0 }, ArmL = { 90, -6, 0 }, ForearmR = { 0 }, ForearmL = { 0 } }, shake = 3, hold = 0.2 },
		sk_dial = { W = { Torso = { 0, 0, 0, 0, 1.6, 0 }, ArmR = { 0, 0, 86 }, ArmL = { 0, 0, -86 }, Head = { 24 } }, S = { Torso = { 0, 0, 0, 0, -1, 0 }, ArmR = { 30, 0, 14 }, ArmL = { 30, 0, -14 }, Head = { -12 } }, hold = 0.45 },
		sk_swing = { W = { Torso = { 4, 60, 0, 0, 0, 0.3 }, ArmR = { 60, 60, 0 }, ArmL = { 60, 40, 0 }, Head = { 0, -40 } }, S = { Torso = { -6, -64, 0, 0, 0, -0.4 }, ArmR = { 64, -40, 0 }, ArmL = { 64, -60, 0 }, Head = { 0, 40 } }, hold = 0.35 },
	},
}
-- THE LOADBEARER. Its sails say which part of the fight it is (Phase): folded, half up, all the way up. A pad that blows
-- takes the wind out of one (Pads). After its quiet beat they hang and its chest opens (Slack). SkyRise 0: it sits asleep,
-- as it has for two hundred years; SkyRest: it has been told, and sits down for good
local function ease(r: any, name: string, want: number, rate: number, dt: number): number
	local at = r[name] or want
	at += (want - at) * (1 - math.exp(-math.min(dt, 0.1) * rate))
	r[name] = at
	return at
end
local SAILS = { "SailR", "FinL", "SailL", "FinR" }
KINDS.loadbearer = {
	s = 8, roots = { "Torso" }, legs = { "LegR", "LegL" }, high = 5,
	go = function(A: any, X: any)
		local r = A.r
		local m = r.model
		local part = tonumber(m:GetAttribute("Phase")) or 1
		local rise = tonumber(m:GetAttribute("SkyRise")) or 1
		local rest = ease(r, "lbRest", if m:GetAttribute("SkyRest") then 1 else 0, 1.1, X.dt)
		local two, three = ease(r, "lbTwo", if part == 2 then 1 else 0, 1.6, X.dt), ease(r, "lbThree", if part >= 3 then 1 else 0, 1.6, X.dt)
		local slack = ease(r, "lbSlack", if m:GetAttribute("Slack") then 1 else 0, 7, X.dt)
		local sits = max(1 - rise, rest)
		local awake = 1 - sits
		local blown = tonumber(m:GetAttribute("Pads")) or 0
		local beat = wave(X, 0.9)
		-- the sails
		for i, name in SAILS do
			local fin = string.sub(name, 1, 3) == "Fin"
			local out = (4 + (if fin then 22 else 65) * two + (if fin then 88 else 128) * three) * awake
			local off = ease(r, "lbOff" .. i, if part == 2 and blown >= i then 1 else 0, 3, X.dt)
			out *= (1 - 0.85 * off) * (1 - 0.8 * slack)
			out += (3 + 4 * two + 5 * three) * awake * wave(X, 1.3, i * 0.9)
			A(name, 0, 0, if string.sub(name, -1) == "R" then out else -out)
		end
		-- the chest: shut, ajar in the third part, wide open after the quiet beat
		local gate = (26 * three + 85 * slack) * awake + 70 * rest
		A("ShutterR", 0, -gate)
		A("ShutterL", 0, gate)
		A("Core", 0, 0, (X.t * (if slack > 0.5 then 10 else 60)) % 360)
		A("Crown", 0, 0, (r.lbCrown or 0) % 360)
		r.lbCrown = (r.lbCrown or 0) + (8 + 26 * two + 60 * three) * awake * (1 - slack) * math.min(X.dt, 0.1)
		-- it breathes, slow and heavy; asleep and at rest it squats with its head down, its fists on the ground
		A("Torso", 2 * beat * awake - 12 * sits - 9 * slack - 5 * X.moving, 0, 2.4 * wave(X, 0.45) * awake, 0, 0.35 * beat * awake - 5.6 * sits - 1.2 * slack, 1.2 * sits)
		A("Head", 3 * wave(X, 0.9, 1) * awake - 26 * sits - 14 * slack, 11 * wave(X, 0.31) * awake * (1 - X.moving))
		A("Jaw", -3 - 18 * three * awake - 8 * slack)
		for side, S in { [1] = "R", [-1] = "L" } do
			A("Arm" .. S, (5 * wave(X, 0.9, 0.7) + 16 * slack) * awake + 30 * sits, 0, side * (4 + 7 * two + 22 * three * (1 - slack) + 2 * beat) * awake + side * 8 * sits)
			A("Forearm" .. S, (8 + 10 * two) * awake - 12 * sits)
			A("Hand" .. S, 6 * wave(X, 0.9, 1.4) * awake)
			A("Leg" .. S, 87 * sits, 0, side * 10 * sits)
			A("Shin" .. S, -108 * sits)
			A("Foot" .. S, 33 * sits)
		end
	end,
	acts = {
		-- (a palm comes up, and down)
		sk_test = { W = { Torso = { 12, -14, 0, 0, 0.8, 1.2 }, ArmR = { 142, 0, 12 }, ForearmR = { 26 }, HandR = { 40 }, Head = { 6, 10 } }, S = { Torso = { -26, 12, 0, 0, -2.4, -2 }, ArmR = { 52, 0, -8 }, ForearmR = { 6 }, HandR = { -30 }, Head = { -10 } }, hold = 0.6 },
		sk_plumb = { W = { Torso = { 6, 20 }, ArmL = { 100, -20, -10 }, ForearmL = { 60 }, HandL = { -20 }, Head = { 0, -14 } }, S = { Torso = { -14, -12, 0, 0, -0.6, -0.8 }, ArmL = { 74, 0, 6 }, ForearmL = { 4 }, HandL = { 20 }, Head = { -8 } }, hold = 0.45 },
		sk_roofs = { W = { Torso = { 16, 0, 0, 0, 1, 1 }, ArmR = { 168, 0, 24 }, ArmL = { 168, 0, -24 }, ForearmR = { 30 }, ForearmL = { 30 }, Head = { 14 } }, S = { Torso = { -30, 0, 0, 0, -2.6, -2 }, ArmR = { 60, 0, 6 }, ArmL = { 60, 0, -6 }, ForearmR = { 6 }, ForearmL = { 6 }, Head = { 8 } }, hold = 0.6, shake = 0.8 },
		sk_flood = { W = { Torso = { 4, 0, 0, 0, 1.4, 0 }, LegR = { 58 }, ShinR = { -70 }, ArmR = { 20, 0, 40 }, ArmL = { 20, 0, -40 } }, S = { Torso = { -10, 0, 0, 0, -1.6, 0 }, LegR = { 6 }, ShinR = { -8 }, ArmR = { 10, 0, 24 }, ArmL = { 10, 0, -24 }, Head = { -12 } }, hold = 0.5 },
		sk_eastsail = { W = { Torso = { 6, -40, 0, 0, 0.4, 0.6 }, SailR = { 0, -30, 50 }, ArmR = { 0, 0, 60 }, Head = { 0, 30 } }, S = { Torso = { -12, 34, 0, 0, -0.8, -1 }, SailR = { 0, 46, 20 }, ArmR = { 80, 0, 10 }, Head = { 0, -24 } }, hold = 0.55 },
		sk_shutters = { W = { Torso = { 10, 0, 0, 0, 0.8, 0.8 }, FinR = { 0, -40, 40 }, FinL = { 0, 40, -40 }, ShutterR = { 0, -60 }, ShutterL = { 0, 60 }, ArmR = { 0, 0, 40 }, ArmL = { 0, 0, -40 } }, S = { Torso = { -16, 0, 0, 0, -1, -1 }, FinR = { 0, 60, 20 }, FinL = { 0, -60, -20 }, ArmR = { 60, 0, 6 }, ArmL = { 60, 0, -6 } }, hold = 0.55 },
		sk_spoke = { W = { Crown = { 0, 0, 200 }, Torso = { 8 }, Head = { 16 }, ArmR = { 0, 0, 24 }, ArmL = { 0, 0, -24 } }, S = { Crown = { 0, 0, 360 }, Torso = { -14, 0, 0, 0, -0.6, -0.8 }, Head = { -20, 0, 0, 0, 0, -1 }, ArmR = { -14, 0, 20 }, ArmL = { -14, 0, -20 } }, hold = 0.4 },
		sk_landing = { W = { Torso = { 14 }, ArmL = { 160, 0, -18 }, ForearmL = { 24 }, HandL = { 30 }, Head = { 24 } }, S = { Torso = { -22, 0, 0, 0, -2, -1.6 }, ArmL = { 44, 0, -4 }, HandL = { -20 }, Head = { -10 } }, hold = 0.6 },
		sk_blocks = { W = { Torso = { -22, 0, 0, 0, -2.4, 0 }, ArmR = { 40, 0, 10 }, ArmL = { 40, 0, -10 }, HandR = { -20 }, HandL = { -20 }, Head = { -8 } }, S = { Torso = { 14, 0, 0, 0, 0.8, 0.6 }, ArmR = { 30, 0, 80 }, ArmL = { 30, 0, -80 }, Head = { 20 } }, hold = 0.6, shake = 1 },
		sk_eye = { W = { Torso = { 14, 0, 0, 0, 0.6, 1 }, ShutterR = { 0, -70 }, ShutterL = { 0, 70 }, Head = { 18 }, ArmR = { -20, 0, 40 }, ArmL = { -20, 0, -40 } }, S = { Torso = { -8, 0, 0, 0, -0.6, -1 }, ShutterR = { 0, -80 }, ShutterL = { 0, 80 }, Head = { 10 }, ArmR = { -34, 0, 46 }, ArmL = { -34, 0, -46 } }, hold = 0.7, shake = 0.8 },
		sk_updraft = { W = { Torso = { -14, 0, 0, 0, -1.6, 0 }, SailR = { 0, -40, -40 }, SailL = { 0, 40, 40 }, FinR = { 0, -30, -30 }, FinL = { 0, 30, 30 }, ArmR = { -30, 0, 20 }, ArmL = { -30, 0, -20 } }, S = { Torso = { 10, 0, 0, 0, 0.8, -0.8 }, SailR = { 0, 40, 20 }, SailL = { 0, -40, -20 }, ArmR = { 120, 0, 24 }, ArmL = { 120, 0, -24 }, Head = { 12 } }, hold = 0.6 },
		sk_crown = { W = { Torso = { 12 }, Head = { 26, 0, 0, 0, 0.8, 0.6 }, Crown = { 0, 0, -120 } }, S = { Torso = { -24, 0, 0, 0, -1.6, -1.4 }, Head = { -34, 0, 0, 0, -0.4, -1.4 }, Crown = { 0, 0, 60 }, ArmR = { -30, 0, 30 }, ArmL = { -30, 0, -30 } }, hold = 0.6 },
		-- (its arms go round everything, and it lifts)
		sk_carry = { W = { Torso = { -28, 0, 0, 0, -3, -0.6 }, ArmR = { 50, 0, -14 }, ArmL = { 50, 0, 14 }, ForearmR = { 30 }, ForearmL = { 30 }, Head = { -10 } }, S = { Torso = { 18, 0, 0, 0, 1.6, 0.8 }, ArmR = { 150, 0, 16 }, ArmL = { 150, 0, -16 }, ForearmR = { 20 }, ForearmL = { 20 }, Head = { 26 } }, hold = 0.7, shake = 1.2 },
		-- (all of it goes still)
		sk_quiet = { W = { Torso = { -4, 0, 0, 0, 0.6, 0 }, ArmR = { 70, 0, -16 }, ArmL = { 70, 0, 16 }, ForearmR = { 50 }, ForearmL = { 50 }, Head = { -16 } }, S = { Torso = { -6, 0, 0, 0, -1, 0 }, ArmR = { 4, 0, 10 }, ArmL = { 4, 0, -10 }, Head = { -10 } }, hold = 0.4 },
	},
}

return Anim
