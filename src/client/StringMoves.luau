--[[
	THE ENDERS, POSED (BitLeveling, client): one clip for every move of Hunter/ComboStrings.MOVES, in
	client/WeaponMoves' own keys (read its header first: r = lean, twist, roll; ra, la = forward,
	out; legs = each leg's own angles; aim = where the weapon points). Frames are a medium weapon's;
	the ids and the times are the table's, and WeaponMoves.string stretches a clip to the weapon.

	Each has to be told apart from across a room by the body alone, so no two share a silhouette:
	the launchers end tall with the weapon over the head, the rushes long and low, the breakers
	folded over the blow (or on one leg), the wheels turn right round, the pulls lean back.

	hit = which key lands it; beats = the keys that land, for a move of several blows; spin = a full
	turn of the body between the key before the hit and the key after; air = the feet are off the
	floor.
]]
local S: { [string]: any } = {}

-- ── up ──
-- sunk to the back foot, the blade low behind, then the legs, the hips and the arm all go up
S.launchCut = { hit = 2, hands = "right", back = "L", keys = {
	{ t = 7, r = { 30, 40, 0 }, ra = { -34, 34, 0 }, la = { 54, -20, 0 }, legs = { 30, 8, -44, 8 }, n = { -24, -30 }, aim = { -128, 18 }, ease = "out" },
	{ t = 11, r = { -8, -10, 0 }, ra = { 128, -4, 0 }, la = { -20, 30, 0 }, legs = { 24, 6, -34, 6 }, n = { -14, 6 }, aim = { 66, -2 }, ease = "in" },
	{ t = 14, r = { -24, -30, 0 }, ra = { 184, -6, 0 }, la = { -34, 40, 0 }, legs = { 14, 6, -26, 6 }, n = { -28, 20 }, aim = { 104, 6 }, ease = "decel" },
	{ t = 17, r = { -22, -28, 0 }, ra = { 182, -6, 0 }, la = { -32, 38, 0 }, legs = { 14, 6, -26, 6 }, n = { -26, 18 }, aim = { 100, 6 }, ease = "lin" },
	{ t = 22, ready = true, ease = "io" },
} }
-- both hands under it, the head of the weapon dragged along the floor and heaved overhead
S.launchHeave = { hit = 2, hands = "right", back = "R", keys = {
	{ t = 9, r = { 44, 46, 0 }, ra = { 4, 26, 0 }, la = { 38, -30, 0 }, legs = { -36, 10, 32, 8 }, n = { -34, -34 }, aim = { -100, 44 }, ease = "out" },
	{ t = 14, r = { 2, -14, 0 }, ra = { 122, -10, 0 }, la = { 118, -18, 0 }, legs = { -34, 8, 30, 8 }, n = { -12, 10 }, aim = { 48, -6 }, ease = "in" },
	{ t = 18, r = { -32, -34, 0 }, ra = { 186, -10, 0 }, la = { 180, -10, 0 }, legs = { -12, 8, 20, 8 }, n = { -30, 22 }, aim = { 124, -6 }, ease = "decel" },
	{ t = 21, r = { -30, -32, 0 }, ra = { 184, -10, 0 }, la = { 178, -10, 0 }, legs = { -13, 8, 20, 8 }, n = { -28, 20 }, aim = { 122, -6 }, ease = "lin" },
	{ t = 27, ready = true, ease = "io" },
} }
-- a knee and a fist: folded right down, then all of it up through the chin
S.launchFist = { hit = 2, hands = "right", back = "L", keys = {
	{ t = 6, r = { 36, 34, 0 }, ra = { -20, 14, 0 }, la = { 86, -30, 0 }, legs = { -30, 8, 30, 8 }, n = { -28, -26 }, aim = { -30, 0 }, ease = "out" },
	{ t = 10, r = { -10, -26, 0 }, ra = { 150, -12, 0 }, la = { -20, 26, 0 }, legs = { 84, 0, -14, 4 }, n = { -14, 18 }, aim = { 70, 0 }, ease = "in" },
	{ t = 13, r = { -22, -38, 0 }, ra = { 180, -12, 0 }, la = { -44, 34, 0 }, legs = { 96, 0, -10, 4 }, n = { -26, 24 }, aim = { 88, 0 }, ease = "decel" },
	{ t = 15, r = { -20, -36, 0 }, ra = { 178, -12, 0 }, la = { -42, 34, 0 }, legs = { 88, 0, -10, 4 }, n = { -24, 24 }, aim = { 88, 0 }, ease = "lin" },
	{ t = 21, ready = true, ease = "io" },
} }
-- the pole slid low under the foe, then levered up over the front knee
S.launchPole = { hit = 2, hands = "right", back = "R", keys = {
	{ t = 7, r = { 26, 52, 0 }, ra = { 40, 16, 0 }, la = { 60, -30, 0 }, legs = { -42, 10, 42, 6 }, n = { -18, -44 }, aim = { -34, 26 }, ease = "out" },
	{ t = 11, r = { 4, 4, 0 }, ra = { 84, -6, 0 }, la = { 120, -16, 0 }, legs = { -34, 8, 38, 6 }, n = { -14, -4 }, aim = { 42, 4 }, ease = "in" },
	{ t = 14, r = { -22, -6, 0 }, ra = { 104, -10, 0 }, la = { 166, -8, 0 }, legs = { -24, 8, 34, 6 }, n = { -26, 4 }, aim = { 82, 0 }, ease = "decel" },
	{ t = 17, r = { -20, -6, 0 }, ra = { 102, -10, 0 }, la = { 164, -8, 0 }, legs = { -24, 8, 34, 6 }, n = { -24, 4 }, aim = { 80, 0 }, ease = "lin" },
	{ t = 23, ready = true, ease = "io" },
} }
-- ── in ──
-- the longest line the body makes: back leg straight, the weapon out past the front knee
S.closeLunge = { hit = 2, hands = "right", back = "L", keys = {
	{ t = 6, r = { 2, 62, 0 }, ra = { 62, 30, 0 }, la = { 76, -34, 0 }, legs = { -10, 6, 10, 6 }, n = { 0, -54 }, aim = { 8, 20 }, ease = "out" },
	{ t = 11, r = { 36, -34, 0 }, ra = { 116, -4, 0 }, la = { -70, 40, 0 }, legs = { 62, 2, -62, 5 }, n = { -26, 30 }, aim = { 2, -2 }, ease = "in" },
	{ t = 15, r = { 39, -40, 0 }, ra = { 118, -8, 0 }, la = { -76, 44, 0 }, legs = { 62, 2, -62, 5 }, n = { -28, 34 }, aim = { -4, -10 }, ease = "decel" },
	{ t = 17, r = { 37, -38, 0 }, ra = { 114, -8, 0 }, la = { -72, 42, 0 }, legs = { 60, 2, -61, 5 }, n = { -26, 32 }, aim = { -4, -10 }, ease = "lin" },
	{ t = 23, ready = true, ease = "io" },
} }
-- past them, not at them: low, turned side on, the blade trailing across as you go by
S.closeSlip = { hit = 2, hands = "right", back = "R", keys = {
	{ t = 5, r = { 40, -50, 0 }, ra = { 60, -66, 0 }, la = { 20, 30, 0 }, legs = { -50, 8, 40, 8 }, n = { -24, 44 }, aim = { 4, -84 }, ease = "out" },
	{ t = 9, r = { 46, 14, 0 }, ra = { 84, 44, 0 }, la = { 40, 50, 0 }, legs = { -62, 6, 60, 6 }, n = { -34, -10 }, aim = { 0, 40 }, ease = "in" },
	{ t = 12, r = { 40, 64, 0 }, ra = { 70, 88, 0 }, la = { 30, 64, 0 }, legs = { -58, 6, 56, 6 }, n = { -28, -52 }, aim = { 4, 96 }, ease = "decel" },
	{ t = 14, r = { 38, 62, 0 }, ra = { 68, 86, 0 }, la = { 28, 62, 0 }, legs = { -56, 6, 54, 6 }, n = { -26, -50 }, aim = { 6, 94 }, ease = "lin" },
	{ t = 20, ready = true, ease = "io" },
} }
-- the weapon tucked behind, the shoulder and all the weight driven in
S.closeShoulder = { hit = 2, hands = "right", back = "R", keys = {
	{ t = 7, r = { 14, -40, 0 }, ra = { 46, -30, 0 }, la = { 40, -30, 0 }, legs = { -44, 8, 20, 8 }, n = { -10, 34 }, aim = { 128, 10 }, ease = "out" },
	{ t = 12, r = { 38, 66, 0 }, ra = { -40, 40, 0 }, la = { 42, -62, 0 }, legs = { -57, 8, 51, 6 }, n = { -18, -54 }, aim = { 150, 40 }, ease = "in" },
	{ t = 16, r = { 40, 70, 0 }, ra = { -46, 42, 0 }, la = { 44, -64, 0 }, legs = { -57, 8, 51, 6 }, n = { -18, -56 }, aim = { 152, 42 }, ease = "decel" },
	{ t = 18, r = { 38, 68, 0 }, ra = { -44, 42, 0 }, la = { 44, -64, 0 }, legs = { -56, 8, 50, 6 }, n = { -16, -54 }, aim = { 150, 42 }, ease = "lin" },
	{ t = 25, ready = true, ease = "io" },
} }
-- thrown out wide past them, then hauled back in with the whole body sitting away from it
S.gatherHook = { hit = 3, hands = "right", back = "R", keys = {
	{ t = 6, r = { 18, 58, 0 }, ra = { 96, 66, 0 }, la = { 40, -20, 0 }, legs = { -36, 10, 34, 8 }, n = { -6, -48 }, aim = { 8, 70 }, ease = "out" },
	{ t = 9, r = { 32, -20, 0 }, ra = { 112, -20, 0 }, la = { 100, -20, 0 }, legs = { -54, 8, 50, 8 }, n = { -16, 14 }, aim = { -4, -26 }, ease = "in" },
	{ t = 13, r = { -30, 28, 0 }, ra = { 40, 18, 0 }, la = { 54, -30, 0 }, legs = { -10, 10, 46, 8 }, n = { 14, -20 }, aim = { 14, -6 }, ease = "in" },
	{ t = 17, r = { -36, 40, 0 }, ra = { 6, 30, 0 }, la = { 38, -34, 0 }, legs = { -4, 10, 48, 8 }, n = { 18, -30 }, aim = { 26, 8 }, ease = "decel" },
	{ t = 20, r = { -34, 38, 0 }, ra = { 8, 30, 0 }, la = { 38, -34, 0 }, legs = { -5, 10, 47, 8 }, n = { 16, -28 }, aim = { 26, 8 }, ease = "lin" },
	{ t = 27, ready = true, ease = "io" },
} }
-- ── round ──
S.areaWheel = { hit = 2, hands = "both", back = "R", spin = 360, keys = {
	{ t = 9, r = { 14, 66, 0 }, ra = { 86, 60, 0 }, la = { 70, -44, 0 }, legs = { -42, 12, 38, 12 }, n = { 0, -54 }, aim = { 4, 84 }, ease = "out" },
	{ t = 14, r = { 22, -10, 0 }, ra = { 94, 40, 0 }, la = { 88, 40, 0 }, legs = { -46, 14, 44, 14 }, n = { -14, 0 }, aim = { 0, 30 }, ease = "in" },
	{ t = 19, r = { 26, -56, 0 }, ra = { 86, 78, 0 }, la = { 80, 78, 0 }, legs = { -46, 14, 44, 14 }, n = { -16, 40 }, aim = { 2, 60 }, ease = "decel" },
	{ t = 22, r = { 25, -54, 0 }, ra = { 84, 76, 0 }, la = { 78, 76, 0 }, legs = { -45, 14, 43, 14 }, n = { -15, 38 }, aim = { 2, 58 }, ease = "lin" },
	{ t = 30, ready = true, ease = "io" },
} }
-- up on the toes with it over the head, then down on one knee's height with both hands
S.areaQuake = { hit = 3, hands = "right", back = "R", keys = {
	{ t = 7, r = { 24, 30, 0 }, ra = { 20, 16, 0 }, la = { 44, -26, 0 }, legs = { -30, 8, 28, 6 }, n = { -10, -24 }, aim = { -40, 30 }, ease = "io" },
	{ t = 13, r = { -34, 4, 0 }, ra = { 190, 10, 0 }, la = { 188, 4, 0 }, legs = { 6, 8, 10, 8 }, n = { -20, -4 }, aim = { 176, 6 }, ease = "out" },
	{ t = 19, r = { 60, -2, 0 }, ra = { 88, -10, 0 }, la = { 86, -12, 0 }, legs = { -66, 10, 62, 10 }, n = { -36, 0 }, aim = { -34, 0 }, ease = "in" },
	{ t = 22, r = { 63, -2, 0 }, ra = { 84, -10, 0 }, la = { 82, -12, 0 }, legs = { -67, 10, 63, 10 }, n = { -38, 0 }, aim = { -36, 0 }, ease = "decel" },
	{ t = 27, r = { 58, -2, 0 }, ra = { 80, -10, 0 }, la = { 78, -12, 0 }, legs = { -64, 10, 60, 10 }, n = { -34, 0 }, aim = { -32, 0 }, ease = "lin" },
	{ t = 36, ready = true, ease = "io" },
} }
-- five, hand after hand, the chest snapping side to side; the last with everything
S.flurry = { hit = 2, beats = { 2, 3, 4, 5, 7 }, hands = "both", back = "L", keys = {
	{ t = 6, r = { 16, 30, 0 }, ra = { 30, 20, 0 }, la = { 70, -20, 0 }, legs = { 40, 8, -40, 8 }, n = { -12, -26 }, aim = { 20, 6 }, aimL = { 10, 0 }, ease = "out" },
	{ t = 9, r = { 22, -22, 0 }, ra = { 106, -8, 0 }, la = { 28, 8, 0 }, legs = { 46, 8, -46, 8 }, n = { -16, 20 }, aim = { 6, -8 }, aimL = { 26, 10 }, ease = "in" },
	{ t = 12, r = { 22, 24, 0 }, ra = { 28, 10, 0 }, la = { 108, -8, 0 }, legs = { 46, 8, -46, 8 }, n = { -16, -20 }, aim = { 26, 10 }, aimL = { -4, -8 }, ease = "in" },
	{ t = 15, r = { 24, -26, 0 }, ra = { 112, 6, 0 }, la = { 26, 10, 0 }, legs = { 47, 8, -47, 8 }, n = { -18, 22 }, aim = { -10, 10 }, aimL = { 26, 10 }, ease = "in" },
	{ t = 18, r = { 24, 28, 0 }, ra = { 26, 10, 0 }, la = { 112, 6, 0 }, legs = { 47, 8, -47, 8 }, n = { -18, -24 }, aim = { 30, 10 }, aimL = { 8, 10 }, ease = "in" },
	{ t = 20, r = { 6, 46, 0 }, ra = { 40, 46, 0 }, la = { 40, 46, 0 }, legs = { 46, 8, -46, 8 }, n = { -6, -40 }, aim = { 40, 40 }, aimL = { 40, 40 }, ease = "io" },
	{ t = 23, r = { 34, -44, 0 }, ra = { 118, -14, 0 }, la = { 96, -20, 0 }, legs = { 54, 5, -54, 7 }, n = { -24, 38 }, aim = { 0, 0 }, aimL = { 0, -6 }, ease = "in" },
	{ t = 26, r = { 36, -46, 0 }, ra = { 118, -14, 0 }, la = { 96, -20, 0 }, legs = { 54, 5, -54, 7 }, n = { -26, 40 }, aim = { -2, 0 }, aimL = { -2, -6 }, ease = "decel" },
	{ t = 32, ready = true, ease = "io" },
} }
-- ── through a guard ──
-- the big one: stood right up, then folded over the blow
S.breakCleave = { hit = 2, hands = "right", back = "R", keys = {
	{ t = 10, r = { -30, 26, 0 }, ra = { 188, 22, 0 }, la = { 178, -2, 0 }, legs = { -20, 8, 40, 6 }, n = { -6, -22 }, aim = { 168, 22 }, ease = "out" },
	{ t = 15, r = { 46, -20, 0 }, ra = { 92, -22, 0 }, la = { 90, -20, 0 }, legs = { -58, 8, 56, 7 }, n = { -28, 18 }, aim = { -8, -8 }, ease = "in" },
	{ t = 18, r = { 54, -26, 0 }, ra = { 70, -26, 0 }, la = { 68, -22, 0 }, legs = { -62, 8, 59, 7 }, n = { -32, 22 }, aim = { -38, -12 }, ease = "decel" },
	{ t = 23, r = { 50, -24, 0 }, ra = { 68, -26, 0 }, la = { 66, -22, 0 }, legs = { -59, 8, 56, 7 }, n = { -30, 20 }, aim = { -36, -12 }, ease = "lin" },
	{ t = 31, ready = true, ease = "io" },
} }
-- two blades opened wide and shut like shears
S.breakCross = { hit = 2, hands = "both", back = "R", keys = {
	{ t = 8, r = { -18, 0, 0 }, ra = { 104, 88, 0 }, la = { 104, 88, 0 }, legs = { -30, 10, 34, 8 }, n = { -4, 0 }, aim = { 20, 80 }, aimL = { 20, 80 }, ease = "out" },
	{ t = 12, r = { 28, 0, 0 }, ra = { 96, -40, 0 }, la = { 96, -40, 0 }, legs = { -52, 8, 50, 8 }, n = { -20, 0 }, aim = { 4, -34 }, aimL = { -4, -34 }, ease = "in" },
	{ t = 15, r = { 36, 0, 0 }, ra = { 78, -62, 0 }, la = { 78, -62, 0 }, legs = { -56, 8, 54, 8 }, n = { -24, 0 }, aim = { -10, -66 }, aimL = { -14, -66 }, ease = "decel" },
	{ t = 19, r = { 34, 0, 0 }, ra = { 76, -60, 0 }, la = { 76, -60, 0 }, legs = { -55, 8, 53, 8 }, n = { -22, 0 }, aim = { -10, -64 }, aimL = { -14, -64 }, ease = "lin" },
	{ t = 27, ready = true, ease = "io" },
} }
-- wound right round from the back hip, the point driven through and turned
S.breakDrill = { hit = 2, hands = "right", back = "R", keys = {
	{ t = 9, r = { -10, 74, 0 }, ra = { -34, 22, 0 }, la = { 90, -30, 0 }, legs = { -48, 12, 14, 8 }, n = { 2, -58 }, aim = { 2, 0 }, ease = "out" },
	{ t = 13, r = { 38, -28, 0 }, ra = { 114, -10, 0 }, la = { 98, -24, 0 }, legs = { -62, 6, 60, 5 }, n = { -26, 24 }, aim = { -2, 0 }, ease = "in" },
	{ t = 16, r = { 42, -34, 0 }, ra = { 118, -12, 20 }, la = { 100, -26, 0 }, legs = { -63, 6, 61, 5 }, n = { -28, 30 }, aim = { -3, 0 }, ease = "decel" },
	{ t = 20, r = { 40, -32, 0 }, ra = { 116, -12, 40 }, la = { 98, -26, 0 }, legs = { -62, 6, 60, 5 }, n = { -26, 28 }, aim = { -3, 0 }, ease = "lin" },
	{ t = 28, ready = true, ease = "io" },
} }
-- the foot goes in: the weapon out of the way, the body laid back off the standing leg
S.breakKick = { hit = 2, hands = "right", back = "L", keys = {
	{ t = 7, r = { 18, -20, 0 }, ra = { 60, -20, 0 }, la = { 60, -20, 0 }, legs = { 66, 4, -16, 6 }, n = { -8, 16 }, aim = { 70, -10 }, ease = "out" },
	{ t = 11, r = { -34, 14, 0 }, ra = { -30, 44, 0 }, la = { 34, 50, 0 }, legs = { 104, -4, -30, 6 }, n = { 22, -10 }, aim = { 40, 40 }, ease = "in" },
	{ t = 14, r = { -38, 16, 0 }, ra = { -36, 48, 0 }, la = { 38, 54, 0 }, legs = { 108, -4, -32, 6 }, n = { 26, -12 }, aim = { 38, 44 }, ease = "decel" },
	{ t = 17, r = { -30, 12, 0 }, ra = { -28, 42, 0 }, la = { 34, 46, 0 }, legs = { 86, 0, -28, 6 }, n = { 20, -10 }, aim = { 42, 38 }, ease = "io" },
	{ t = 25, ready = true, ease = "io" },
} }
-- ── what is fired ──
-- both palms (or the weapon side on) shoved out at arm's length, the body thrown back by it
S.pushShot = { hit = 2, hands = "both", back = "R", keys = {
	{ t = 7, r = { 22, 14, 0 }, ra = { 60, -40, 0 }, la = { 60, -40, 0 }, legs = { -26, 8, 40, 6 }, n = { -12, -10 }, aim = { 60, -10 }, ease = "out" },
	{ t = 11, r = { 10, -4, 0 }, ra = { 104, 8, 0 }, la = { 104, 8, 0 }, legs = { -46, 8, 46, 6 }, n = { -8, 2 }, aim = { 4, 0 }, ease = "in" },
	{ t = 15, r = { -24, 0, 0 }, ra = { 122, 14, 0 }, la = { 122, 14, 0 }, legs = { -20, 8, 52, 6 }, n = { 10, 0 }, aim = { 24, 0 }, ease = "decel" },
	{ t = 18, r = { -20, 0, 0 }, ra = { 116, 14, 0 }, la = { 116, 14, 0 }, legs = { -22, 8, 50, 6 }, n = { 8, 0 }, aim = { 22, 0 }, ease = "lin" },
	{ t = 24, ready = true, ease = "io" },
} }
-- a hard flick down and in: nail it to the floor
S.pinShot = { hit = 2, hands = "right", back = "L", keys = {
	{ t = 7, r = { -14, 44, 0 }, ra = { 160, 40, 0 }, la = { 90, -10, 0 }, legs = { 26, 8, -30, 6 }, n = { 0, -36 }, aim = { 130, 20 }, ease = "out" },
	{ t = 11, r = { 32, -30, 0 }, ra = { 76, -16, 0 }, la = { -30, 30, 0 }, legs = { 50, 6, -50, 6 }, n = { -18, 26 }, aim = { -16, -6 }, ease = "in" },
	{ t = 15, r = { 36, -38, 0 }, ra = { 54, -30, 0 }, la = { -38, 36, 0 }, legs = { 52, 6, -52, 6 }, n = { -20, 32 }, aim = { -30, -16 }, ease = "decel" },
	{ t = 23, ready = true, ease = "io" },
} }
-- the hand sweeps from the floor to the sky and what it points at goes with it
S.pillarShot = { hit = 2, hands = "right", back = "R", keys = {
	{ t = 9, r = { 34, 20, 0 }, ra = { 40, 10, 0 }, la = { 50, -20, 0 }, legs = { -36, 8, 34, 6 }, n = { -22, -16 }, aim = { -46, 6 }, ease = "out" },
	{ t = 14, r = { -10, -14, 0 }, ra = { 140, 0, 0 }, la = { 30, 40, 0 }, legs = { -30, 8, 28, 6 }, n = { -14, 10 }, aim = { 58, 0 }, ease = "in" },
	{ t = 18, r = { -26, -22, 0 }, ra = { 178, 2, 0 }, la = { 20, 58, 0 }, legs = { -22, 8, 24, 6 }, n = { -26, 16 }, aim = { 88, 0 }, ease = "decel" },
	{ t = 21, r = { -24, -20, 0 }, ra = { 176, 2, 0 }, la = { 20, 56, 0 }, legs = { -22, 8, 24, 6 }, n = { -24, 16 }, aim = { 86, 0 }, ease = "lin" },
	{ t = 27, ready = true, ease = "io" },
} }
-- opened wide, then both hands close on nothing and draw it in
S.gatherShot = { hit = 2, hands = "both", back = "R", keys = {
	{ t = 8, r = { -12, 0, 0 }, ra = { 96, 84, 0 }, la = { 96, 84, 0 }, legs = { -34, 12, 30, 10 }, n = { -8, 0 }, aim = { 78, 20 }, ease = "out" },
	{ t = 13, r = { -16, 26, 0 }, ra = { 138, -16, 0 }, la = { 58, -38, 0 }, legs = { -42, 12, 40, 10 }, n = { -12, 0 }, aim = { 70, -10 }, ease = "in" },
	{ t = 18, r = { -22, 38, 0 }, ra = { 112, -44, 0 }, la = { 40, -52, 0 }, legs = { -34, 12, 40, 10 }, n = { 4, 0 }, aim = { 84, -4 }, ease = "decel" },
	{ t = 21, r = { -21, 36, 0 }, ra = { 112, -42, 0 }, la = { 42, -50, 0 }, legs = { -34, 12, 40, 10 }, n = { 4, 0 }, aim = { 84, -4 }, ease = "lin" },
	{ t = 28, ready = true, ease = "io" },
} }
-- held up over the head in both hands, then thrown down at them
S.burstShot = { hit = 2, hands = "both", back = "R", keys = {
	{ t = 12, r = { -28, 8, 0 }, ra = { 184, 14, 0 }, la = { 184, 14, 0 }, legs = { -30, 8, 40, 6 }, n = { -20, -6 }, aim = { 112, 4 }, ease = "out" },
	{ t = 17, r = { 34, -16, 0 }, ra = { 104, -4, 0 }, la = { 104, -8, 0 }, legs = { -58, 8, 54, 6 }, n = { -20, 14 }, aim = { 6, 0 }, ease = "in" },
	{ t = 21, r = { 38, -20, 0 }, ra = { 96, -6, 0 }, la = { 96, -10, 0 }, legs = { -60, 8, 56, 6 }, n = { -22, 18 }, aim = { -4, 0 }, ease = "decel" },
	{ t = 25, r = { 36, -18, 0 }, ra = { 94, -6, 0 }, la = { 94, -10, 0 }, legs = { -58, 8, 55, 6 }, n = { -20, 16 }, aim = { -2, 0 }, ease = "lin" },
	{ t = 33, ready = true, ease = "io" },
} }
-- the bow up at the sky, one long draw; what it looses comes down
S.rainShot = { hit = 2, hands = "left", back = "R", keys = {
	{ t = 10, r = { -30, 54, 0 }, ra = { 134, -40, 0 }, la = { 146, 4, 0 }, legs = { -36, 12, 34, 6 }, n = { -30, -48 }, aim = { 140, 0 }, ease = "out" },
	{ t = 15, r = { -26, 48, 0 }, ra = { 112, 40, 0 }, la = { 150, 6, 0 }, legs = { -38, 12, 36, 6 }, n = { -28, -44 }, aim = { 136, 0 }, ease = "in" },
	{ t = 20, r = { -20, 40, 0 }, ra = { 70, 60, 0 }, la = { 136, 8, 0 }, legs = { -36, 12, 34, 6 }, n = { -14, -36 }, aim = { 124, 0 }, ease = "decel" },
	{ t = 26, r = { -8, 36, 0 }, ra = { 50, 40, 0 }, la = { 110, 8, 0 }, legs = { -34, 12, 32, 6 }, n = { -4, -32 }, aim = { 104, 0 }, ease = "io" },
	{ t = 34, ready = true, ease = "io" },
} }
-- three, thrown from three places
S.volleyShot = { hit = 2, beats = { 2, 4, 6 }, hands = "both", back = "L", keys = {
	{ t = 9, r = { 0, 46, 0 }, ra = { 120, 60, 0 }, la = { 60, -20, 0 }, legs = { 30, 8, -30, 8 }, n = { 0, -40 }, aim = { 60, 40 }, ease = "out" },
	{ t = 13, r = { 14, -28, 0 }, ra = { 100, -20, 0 }, la = { 30, 30, 0 }, legs = { 42, 8, -42, 8 }, n = { -10, 26 }, aim = { 6, -14 }, ease = "in" },
	{ t = 15, r = { 8, -46, 0 }, ra = { 60, -50, 0 }, la = { 120, 60, 0 }, legs = { 40, 8, -40, 8 }, n = { -6, 40 }, aim = { 30, -40 }, ease = "io" },
	{ t = 17, r = { 14, 30, 0 }, ra = { 100, 30, 0 }, la = { 102, -16, 0 }, legs = { 44, 8, -44, 8 }, n = { -10, -26 }, aim = { 6, 14 }, ease = "in" },
	{ t = 19, r = { -14, 34, 0 }, ra = { 174, 26, 0 }, la = { 150, 10, 0 }, legs = { 30, 8, -32, 8 }, n = { -8, -28 }, aim = { 120, 14 }, ease = "io" },
	{ t = 22, r = { 32, -30, 0 }, ra = { 100, -8, 0 }, la = { 92, -14, 0 }, legs = { 54, 6, -54, 6 }, n = { -20, 26 }, aim = { 0, 0 }, ease = "in" },
	{ t = 25, r = { 34, -34, 0 }, ra = { 96, -10, 0 }, la = { 88, -16, 0 }, legs = { 55, 6, -55, 6 }, n = { -22, 30 }, aim = { -4, 0 }, ease = "decel" },
	{ t = 30, ready = true, ease = "io" },
} }
-- braced low, sighted down the arm; the whole body jolts
S.pierceShot = { hit = 3, hands = "both", back = "R", keys = {
	{ t = 9, r = { 12, 62, 0 }, ra = { 86, -44, 0 }, la = { 104, 4, 0 }, legs = { -46, 14, 42, 8 }, n = { -6, -58 }, aim = { 4, -2 }, ease = "out" },
	{ t = 15, r = { 14, 66, 0 }, ra = { 84, -50, 0 }, la = { 104, 4, 0 }, legs = { -48, 14, 44, 8 }, n = { -8, -60 }, aim = { 2, 0 }, ease = "lin" },
	{ t = 17, r = { 4, 50, 0 }, ra = { 92, 10, 0 }, la = { 108, 6, 0 }, legs = { -46, 14, 44, 8 }, n = { -2, -46 }, aim = { 4, 0 }, ease = "in" },
	{ t = 20, r = { -26, 44, 0 }, ra = { 60, 60, 0 }, la = { 132, 10, 0 }, legs = { -26, 14, 50, 8 }, n = { 10, -40 }, aim = { 30, 0 }, ease = "decel" },
	{ t = 24, r = { -18, 42, 0 }, ra = { 58, 50, 0 }, la = { 120, 10, 0 }, legs = { -30, 14, 48, 8 }, n = { 6, -38 }, aim = { 24, 0 }, ease = "lin" },
	{ t = 32, ready = true, ease = "io" },
} }
-- a mending weapon: opened from the chest to the sky
S.mendBloom = { hit = 2, hands = "both", back = "R", keys = {
	{ t = 9, r = { 28, 0, 0 }, ra = { 66, -54, 0 }, la = { 66, -54, 0 }, legs = { -26, 8, 26, 8 }, n = { 18, 0 }, aim = { 80, -10 }, ease = "out" },
	{ t = 14, r = { -14, 0, 0 }, ra = { 128, 62, 0 }, la = { 128, 62, 0 }, legs = { -24, 10, 24, 10 }, n = { -22, 0 }, aim = { 92, 16 }, ease = "in" },
	{ t = 19, r = { -20, 0, 0 }, ra = { 140, 78, 0 }, la = { 140, 78, 0 }, legs = { -22, 10, 22, 10 }, n = { -30, 0 }, aim = { 94, 20 }, ease = "decel" },
	{ t = 22, r = { -18, 0, 0 }, ra = { 138, 76, 0 }, la = { 138, 76, 0 }, legs = { -22, 10, 22, 10 }, n = { -28, 0 }, aim = { 94, 20 }, ease = "lin" },
	{ t = 28, ready = true, ease = "io" },
} }
-- and brought down so it runs out over the floor
S.mendTide = { hit = 2, hands = "both", back = "R", keys = {
	{ t = 11, r = { -26, 10, 0 }, ra = { 182, 12, 0 }, la = { 176, 12, 0 }, legs = { -18, 8, 28, 8 }, n = { -28, -8 }, aim = { 98, 0 }, ease = "out" },
	{ t = 17, r = { 30, 0, 0 }, ra = { 72, 24, 0 }, la = { 72, 24, 0 }, legs = { -50, 12, 48, 12 }, n = { 0, 0 }, aim = { 64, 0 }, ease = "in" },
	{ t = 21, r = { 34, 0, 0 }, ra = { 54, 58, 0 }, la = { 54, 58, 0 }, legs = { -52, 12, 50, 12 }, n = { 2, 0 }, aim = { 70, 10 }, ease = "decel" },
	{ t = 25, r = { 32, 0, 0 }, ra = { 54, 60, 0 }, la = { 54, 60, 0 }, legs = { -51, 12, 49, 12 }, n = { 0, 0 }, aim = { 72, 10 }, ease = "lin" },
	{ t = 33, ready = true, ease = "io" },
} }
-- ── in the air ──
S.airCut = { hit = 2, hands = "right", back = "R", air = true, keys = {
	{ t = 4, r = { -10, 48, 14 }, ra = { 130, 60, 0 }, la = { 50, -20, 0 }, legs = { -40, 10, 30, 8 }, n = { 0, -40 }, aim = { 80, 50 }, ease = "out" },
	{ t = 7, r = { 20, -30, -10 }, ra = { 96, -30, 0 }, la = { -20, 40, 0 }, legs = { -20, 10, 46, 8 }, n = { -14, 26 }, aim = { 8, -30 }, ease = "in" },
	{ t = 9, r = { 22, -50, -14 }, ra = { 70, -56, 0 }, la = { -30, 48, 0 }, legs = { -16, 10, 48, 8 }, n = { -14, 42 }, aim = { -10, -62 }, ease = "decel" },
	{ t = 14, ready = true, ease = "io" },
} }
S.airCutBack = { hit = 2, hands = "right", back = "R", air = true, spin = -360, keys = {
	{ t = 4, r = { 10, -56, -10 }, ra = { 70, -64, 0 }, la = { 20, 40, 0 }, legs = { 30, 10, -30, 8 }, n = { -6, 48 }, aim = { 0, -80 }, ease = "out" },
	{ t = 7, r = { 4, 10, 6 }, ra = { 100, 20, 0 }, la = { 20, 60, 0 }, legs = { 40, 12, -36, 12 }, n = { -6, -8 }, aim = { 10, 30 }, ease = "in" },
	{ t = 10, r = { -4, 46, 12 }, ra = { 110, 80, 0 }, la = { 20, 70, 0 }, legs = { 40, 12, -36, 12 }, n = { 0, -38 }, aim = { 22, 84 }, ease = "decel" },
	{ t = 15, ready = true, ease = "io" },
} }
S.airSlam = { hit = 2, hands = "right", back = "R", air = true, keys = {
	{ t = 8, r = { -40, 6, 0 }, ra = { 194, 12, 0 }, la = { 190, 4, 0 }, legs = { -64, 8, -52, 8 }, n = { -6, 0 }, aim = { 192, 6 }, ease = "out" },
	{ t = 12, r = { 52, -8, 0 }, ra = { 90, -12, 0 }, la = { 88, -14, 0 }, legs = { 44, 8, 20, 8 }, n = { -30, 4 }, aim = { -26, 0 }, ease = "in" },
	{ t = 15, r = { 58, -8, 0 }, ra = { 80, -12, 0 }, la = { 78, -14, 0 }, legs = { -60, 9, 56, 9 }, n = { -34, 4 }, aim = { -38, 0 }, ease = "decel" },
	{ t = 19, r = { 54, -8, 0 }, ra = { 78, -12, 0 }, la = { 76, -14, 0 }, legs = { -60, 9, 56, 9 }, n = { -30, 4 }, aim = { -36, 0 }, ease = "lin" },
	{ t = 25, ready = true, ease = "io" },
} }
S.airShot = { hit = 2, hands = "right", back = "R", air = true, keys = {
	{ t = 4, r = { -8, 34, 10 }, ra = { 60, 40, 0 }, la = { 80, 0, 0 }, legs = { -30, 10, 40, 8 }, n = { 4, -28 }, aim = { 40, 20 }, ease = "out" },
	{ t = 7, r = { 14, -20, -6 }, ra = { 104, -6, 0 }, la = { 10, 50, 0 }, legs = { -10, 10, 50, 8 }, n = { -4, 18 }, aim = { 2, 0 }, ease = "in" },
	{ t = 9, r = { 4, -24, -8 }, ra = { 112, 0, 0 }, la = { 6, 56, 0 }, legs = { -10, 10, 50, 8 }, n = { 2, 20 }, aim = { 16, 0 }, ease = "decel" },
	{ t = 14, ready = true, ease = "io" },
} }
-- ── out of a dash, and off a counter ──
-- still going: slid in on the front leg, the cut taken on the way past
S.dashCut = { hit = 2, hands = "right", back = "L", keys = {
	{ t = 3, r = { 26, 54, 0 }, ra = { 60, 56, 0 }, la = { 60, -30, 0 }, legs = { 50, 6, -50, 8 }, n = { -16, -46 }, aim = { 0, 70 }, ease = "out" },
	{ t = 6, r = { 32, -26, 0 }, ra = { 92, -34, 0 }, la = { -40, 44, 0 }, legs = { 66, 4, -58, 6 }, n = { -22, 24 }, aim = { 0, -34 }, ease = "in" },
	{ t = 9, r = { 28, -54, 0 }, ra = { 70, -60, 0 }, la = { -46, 48, 0 }, legs = { 62, 4, -56, 6 }, n = { -18, 46 }, aim = { 6, -80 }, ease = "decel" },
	{ t = 15, ready = true, ease = "io" },
} }
S.dashShot = { hit = 2, hands = "both", back = "L", keys = {
	{ t = 4, r = { 24, 40, 0 }, ra = { 70, -40, 0 }, la = { 80, 0, 0 }, legs = { 54, 6, -50, 8 }, n = { -14, -34 }, aim = { 20, 0 }, ease = "out" },
	{ t = 7, r = { 18, 10, 0 }, ra = { 104, -4, 0 }, la = { 100, 0, 0 }, legs = { 62, 6, -54, 8 }, n = { -12, -8 }, aim = { 2, 0 }, ease = "in" },
	{ t = 10, r = { 6, 14, 0 }, ra = { 116, 6, 0 }, la = { 108, 6, 0 }, legs = { 56, 6, -52, 8 }, n = { -2, -12 }, aim = { 18, 0 }, ease = "decel" },
	{ t = 16, ready = true, ease = "io" },
} }
-- turned off the blow that missed you: straight back in with it
S.counterCut = { hit = 2, hands = "right", back = "R", keys = {
	{ t = 3, r = { 20, -58, 0 }, ra = { 54, -70, 0 }, la = { 30, 30, 0 }, legs = { -44, 10, 40, 8 }, n = { -14, 50 }, aim = { 20, -80 }, ease = "out" },
	{ t = 6, r = { 14, 20, 0 }, ra = { 104, 30, 0 }, la = { -30, 50, 0 }, legs = { -54, 8, 52, 6 }, n = { -14, -16 }, aim = { 10, 24 }, ease = "in" },
	{ t = 8, r = { 6, 56, 0 }, ra = { 110, 86, 0 }, la = { -36, 56, 0 }, legs = { -52, 8, 50, 6 }, n = { -6, -48 }, aim = { 16, 88 }, ease = "decel" },
	{ t = 14, ready = true, ease = "io" },
} }
S.counterShot = { hit = 2, hands = "both", back = "R", keys = {
	{ t = 4, r = { -20, 30, 0 }, ra = { 40, 30, 0 }, la = { 100, 10, 0 }, legs = { -10, 8, 50, 8 }, n = { 8, -26 }, aim = { 60, 10 }, ease = "out" },
	{ t = 7, r = { 22, -24, 0 }, ra = { 106, -4, 0 }, la = { 40, 40, 0 }, legs = { -54, 8, 50, 6 }, n = { -16, 20 }, aim = { 2, 0 }, ease = "in" },
	{ t = 10, r = { 20, -28, 0 }, ra = { 104, -4, 0 }, la = { 34, 46, 0 }, legs = { -54, 8, 50, 6 }, n = { -14, 24 }, aim = { 8, 0 }, ease = "decel" },
	{ t = 16, ready = true, ease = "io" },
} }
S.counterTurn = { hit = 2, hands = "both", back = "L", spin = -360, keys = {
	{ t = 5, r = { 16, -50, 0 }, ra = { 80, -60, 0 }, la = { 60, 60, 0 }, legs = { 40, 12, -38, 12 }, n = { -10, 44 }, aim = { 2, -76 }, ease = "out" },
	{ t = 9, r = { 20, 6, 0 }, ra = { 94, 30, 0 }, la = { 88, 40, 0 }, legs = { 44, 14, -44, 14 }, n = { -12, -4 }, aim = { 2, 30 }, ease = "in" },
	{ t = 12, r = { 16, 50, 0 }, ra = { 90, 84, 0 }, la = { 60, 60, 0 }, legs = { 44, 14, -44, 14 }, n = { -10, -42 }, aim = { 6, 84 }, ease = "decel" },
	{ t = 19, ready = true, ease = "io" },
} }
-- the last word: a held breath over the head, then through them to the floor
S.verdict = { hit = 3, hands = "right", back = "R", keys = {
	{ t = 6, r = { -30, 40, 0 }, ra = { 186, 34, 0 }, la = { 120, -10, 0 }, legs = { -10, 8, 40, 8 }, n = { 0, -34 }, aim = { 150, 30 }, ease = "out" },
	{ t = 10, r = { -34, 42, 0 }, ra = { 190, 34, 0 }, la = { 124, -10, 0 }, legs = { -8, 8, 41, 8 }, n = { 2, -36 }, aim = { 156, 30 }, ease = "lin" },
	{ t = 14, r = { 48, -40, 0 }, ra = { 84, -44, 0 }, la = { -60, 40, 0 }, legs = { -64, 8, 62, 7 }, n = { -30, 34 }, aim = { -18, -30 }, ease = "in" },
	{ t = 17, r = { 52, -52, 0 }, ra = { 50, -56, 0 }, la = { -72, 46, 0 }, legs = { -65, 8, 63, 7 }, n = { -32, 44 }, aim = { -36, -60 }, ease = "decel" },
	{ t = 22, r = { 50, -50, 0 }, ra = { 50, -54, 0 }, la = { -70, 46, 0 }, legs = { -64, 8, 62, 7 }, n = { -30, 42 }, aim = { -34, -58 }, ease = "lin" },
	{ t = 30, ready = true, ease = "io" },
} }

return S
