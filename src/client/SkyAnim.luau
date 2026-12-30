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

return Anim
