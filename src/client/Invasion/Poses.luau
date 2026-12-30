--[[
	HOW A MONARCH MOVES WHEN IT ATTACKS (the Monarch Invasion, client): its joints, for the moment it winds up
	and for the moment it strikes. Only numbers in here. client/Invasion/Body plays them over the way it stands
	and walks by itself: from a wind-up slowly into the strike at once, exactly when the mark on the floor is up.

		MOVES[move] = { { wind, hit }, ... }   the strikes of an attack in turn (after the last: from the first)
		              hold = pose              one long pose instead, trembling, until the last strike
		              tall = studs             it lifts off the ground while it winds up

	A POSE is joint -> { x, y, z } in degrees. x lifts an arm forward and up, bows the body (minus) or leans it
	back (plus); y turns it to its left (plus) or right; z leans it to the side. Joints: Torso, Head, ArmR,
	ArmL, ForeR, ForeL, HandR, LegR, LegL, ShinR, ShinL, and WingR, WingL, Cape where it has them.
	`up`, `fwd`: the whole of it moved, in studs.
]]
local P: { [string]: any } = {}

-- ── standing ways ──
P.high = { Torso = { 16, 0, 0 }, Head = { 14, 0, 0 }, ArmR = { 168, 0, -10 }, ForeR = { 26, 0, 0 }, ArmL = { 60, 0, 24 }, ForeL = { 30, 0, 0 }, LegR = { 10, 0, 0 }, LegL = { -14, 0, 0 } }
P.smash = { Torso = { -42, 0, 0 }, Head = { 10, 0, 0 }, ArmR = { 48, 0, 0 }, ForeR = { 8, 0, 0 }, ArmL = { -34, 0, 30 }, LegR = { -24, 0, 0 }, ShinR = { 30, 0, 0 }, LegL = { 26, 0, 0 }, up = -1.6, fwd = 3 }
P.right = { Torso = { 6, -52, 0 }, Head = { 0, 38, 0 }, ArmR = { 76, -58, 0 }, ForeR = { 22, 0, 0 }, ArmL = { 44, -18, 0 }, LegR = { -12, 0, 0 }, LegL = { 14, 0, 0 } }
P.acrossLeft = { Torso = { -16, 62, 0 }, Head = { 0, -40, 0 }, ArmR = { 82, 64, 0 }, ForeR = { 6, 0, 0 }, ArmL = { -28, 0, 26 }, LegR = { 22, 0, 0 }, LegL = { -18, 0, 0 }, fwd = 2 }
P.left = { Torso = { 4, 56, 0 }, Head = { 0, -38, 0 }, ArmR = { 84, 58, 0 }, ForeR = { 34, 0, 0 }, ArmL = { -18, 0, 22 }, LegR = { 12, 0, 0 }, LegL = { -12, 0, 0 } }
P.acrossRight = { Torso = { -12, -56, 0 }, Head = { 0, 36, 0 }, ArmR = { 78, -66, 0 }, ForeR = { 4, 0, 0 }, ArmL = { 34, 0, 20 }, LegR = { -18, 0, 0 }, LegL = { 22, 0, 0 }, fwd = 2 }
P.draw = { Torso = { 8, -46, 0 }, Head = { 0, 42, 0 }, ArmR = { 58, -40, -20 }, ForeR = { 64, 0, 0 }, ArmL = { 84, 10, 0 }, LegR = { -18, 0, 0 }, LegL = { 18, 0, 0 } }
P.thrust = { Torso = { -20, 34, 0 }, Head = { 6, -30, 0 }, ArmR = { 92, 22, 0 }, ForeR = { 2, 0, 0 }, ArmL = { -30, 0, 24 }, LegR = { 28, 0, 0 }, LegL = { -28, 0, 0 }, fwd = 5 }
P.call = { Torso = { 14, 0, 0 }, Head = { 24, 0, 0 }, ArmR = { 118, -14, -26 }, ForeR = { 18, 0, 0 }, ArmL = { 118, 14, 26 }, ForeL = { 18, 0, 0 }, WingR = { 0, -18, 0 }, WingL = { 0, 18, 0 } }
P.plant = { Torso = { -24, 0, 0 }, Head = { -8, 0, 0 }, ArmR = { 54, 10, 0 }, ForeR = { 24, 0, 0 }, ArmL = { 54, -10, 0 }, ForeL = { 24, 0, 0 }, LegR = { -14, 0, 0 }, LegL = { 14, 0, 0 }, up = -1 }
P.fold = { Torso = { -34, 0, 0 }, Head = { -22, 0, 0 }, ArmR = { 74, 34, 0 }, ForeR = { 58, 0, 0 }, ArmL = { 74, -34, 0 }, ForeL = { 58, 0, 0 }, LegR = { 30, 0, 0 }, ShinR = { -46, 0, 0 }, LegL = { 18, 0, 0 }, ShinL = { -34, 0, 0 }, WingR = { 0, 28, 0 }, WingL = { 0, -28, 0 } }
P.burst = { Torso = { 22, 0, 0 }, Head = { 30, 0, 0 }, ArmR = { 96, -52, -34 }, ForeR = { 6, 0, 0 }, ArmL = { 96, 52, 34 }, ForeL = { 6, 0, 0 }, LegR = { -8, 0, -6 }, LegL = { 8, 0, 6 }, WingR = { 0, -34, 0 }, WingL = { 0, 34, 0 } }
-- ── moments ──
P.dive = { Torso = { -8, 0, 0 }, Head = { -26, 0, 0 }, ArmR = { 164, 0, -8 }, ForeR = { 30, 0, 0 }, ArmL = { -46, 0, 34 }, LegR = { 34, 0, 0 }, ShinR = { -58, 0, 0 }, LegL = { -16, 0, 0 }, ShinL = { -30, 0, 0 }, WingR = { 0, -30, 0 }, WingL = { 0, 30, 0 }, Cape = { 34, 0, 0 } }
P.land = { Torso = { -50, 0, 0 }, Head = { 6, 0, 0 }, ArmR = { 40, 6, 0 }, ForeR = { 12, 0, 0 }, ArmL = { -40, 0, 34 }, LegR = { 62, 0, 0 }, ShinR = { -84, 0, 0 }, LegL = { -18, 0, 0 }, ShinL = { -40, 0, 0 }, up = -6.5 }
P.roar = { Torso = { 24, 0, 0 }, Head = { 34, 0, 0 }, ArmR = { 34, -42, -40 }, ForeR = { 40, 0, 0 }, ArmL = { 34, 42, 40 }, ForeL = { 40, 0, 0 }, WingR = { 0, -36, 0 }, WingL = { 0, 36, 0 } }
P.tired = { Torso = { -46, 0, 6 }, Head = { -26, 0, 0 }, ArmR = { 48, 0, 4 }, ForeR = { 14, 0, 0 }, ArmL = { 30, 0, -4 }, LegR = { 44, 0, 0 }, ShinR = { -66, 0, 0 }, LegL = { -14, 0, 0 }, ShinL = { -34, 0, 0 }, up = -5.6 }
P.struck = { Torso = { 34, 12, 8 }, Head = { 44, 0, 0 }, ArmR = { 22, -40, -52 }, ForeR = { 12, 0, 0 }, ArmL = { 30, 40, 52 }, LegR = { -14, 0, 0 }, LegL = { 18, 0, 0 } }
P.kneel = { Torso = { -30, 0, 4 }, Head = { -38, 0, 0 }, ArmR = { 14, 0, -8 }, ForeR = { 8, 0, 0 }, ArmL = { 10, 0, 8 }, LegR = { 6, 0, 0 }, ShinR = { -96, 0, 0 }, LegL = { 6, 0, 0 }, ShinL = { -96, 0, 0 }, up = -13 }
P.leave = { Torso = { 12, 0, 0 }, Head = { -14, 0, 0 }, ArmR = { 20, 0, -14 }, ArmL = { 20, 0, 14 }, LegR = { -10, 0, 0 }, LegL = { 12, 0, 0 }, ShinL = { -24, 0, 0 }, Cape = { -16, 0, 0 } }

local MOVES: { [string]: any } = {
	-- Corrow: slow, enormous, always on the beat
	swing = { { P.right, P.acrossLeft }, { P.left, P.acrossRight } },
	toll = { { P.high, P.smash }, { P.right, P.acrossLeft }, { P.left, P.acrossRight }, { P.high, P.smash } },
	handbells = { hold = P.call },
	pulse = { { P.high, P.smash } },
	-- Isaura: thin and quick; the spear, then the sky
	lance = { { P.draw, P.thrust } },
	rain = { hold = P.call },
	panes = { { P.call, P.plant }, { P.high, P.smash } },
	wheel = { { P.right, P.acrossLeft }, { P.left, P.acrossRight } },
	-- Marrowen: she mows
	halves = { { P.right, P.acrossLeft }, { P.left, P.acrossRight } },
	seeds = { hold = P.plant },
	reap = { { P.right, P.acrossLeft } },
	rows = { { P.high, P.smash }, { P.right, P.acrossLeft } },
	-- Saverne: he throws, and pulls it home
	anchor = { { P.high, P.smash }, { P.thrust, P.draw } },
	tide = { { P.call, P.plant } },
	whirl = { { P.right, P.acrossLeft }, { P.high, P.smash } },
	geysers = { hold = P.plant },
}
-- every one of them: down on itself, then through the street; the foot comes down
MOVES.rush = { { P.fold, P.thrust }, { P.high, P.smash } }
MOVES.stamp = { { P.high, P.smash }, { P.call, P.plant } }
-- the great ones: folded into itself and off the ground, then all of it let go
for _, k in { "lastbell", "shatter", "harvest", "flood" } do
	MOVES[k] = { { P.fold, P.burst }, tall = 9 }
end

return { P = P, MOVES = MOVES }
