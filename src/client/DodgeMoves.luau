--[[
	HOW EACH HUNTER GETS OUT OF THE WAY (BitLeveling, client): every dodge as a short clip of key poses, one for
	the way you go and the kind of fighter you are. client/Locomotion plays them over the body, client/PlayerAnim
	asks for them, client/Dash moves the Hunter. Nothing here decides anything: how far, how fast and how long you
	can't be touched stay the same whichever one is drawn.

	  swift    daggers, two blades, fists, what is thrown: flips, an aerial, a corkscrew
	  blade    swords, spears: a dive that rolls out on one knee, a spin round the blow, a long skid back
	  heavy    great weapons and shields: a shoulder through, the guard up going back, a barrel roll
	  caster   staffs, books, orbs: lifted off the floor, a turn on the toes, drifting back
	  archer   bows: under it on one knee, over backwards, out to the side and up again aiming

	A clip: { time, steps = { key... } }, a key { at 0..1, r = { lean, twist, roll, up, push }, n = { nod, turn, tilt },
	ra, la = { fwd, out, twist }, rl, ll = { fwd, out } }, the turns client/PlayerAnim's own: lean above 0 forward, twist
	above 0 the chest to its right, roll above 0 over to its LEFT; `up` in studs. A turn adds up (a flip ends at 360).
	The side ones are written for the right and mirrored for the left.

		DodgeMoves.pick(style, kind, fwd, side, again) -> clip, mirror     again: the second in a row is another one
		DodgeMoves.style(stance, class) -> style
		DodgeMoves.sample(clip, e, mirror) -> pose                          e: 0 to 1 (the pose table is used again)
]]
local DodgeMoves = {}

local function K(at: number, r: { number }, ra: { number }?, la: { number }?, rl: { number }?, ll: { number }?, n: { number }?): any
	return { at = at, r = r, ra = ra or { 0, 0, 0 }, la = la or { 0, 0, 0 }, rl = rl or { 0, 0 }, ll = ll or { 0, 0 }, n = n or { 0, 0, 0 } }
end
local function clip(time: number, steps: { any }): any
	table.insert(steps, 1, K(0, { 0, 0, 0, 0, 0 }))
	local last = steps[#steps]
	if last.at < 1 then
		-- (home: whole turns are where they began)
		local r = last.r
		local function whole(a: number): number
			return math.round(a / 360) * 360
		end
		table.insert(steps, K(1, { whole(r[1]), whole(r[2]), whole(r[3]), 0, 0 }))
	end
	local turns = false
	for _, k in steps do
		turns = turns or math.max(math.abs(k.r[1]), math.abs(k.r[2]), math.abs(k.r[3])) > 180
	end
	return { time = time, steps = steps, turns = turns }
end
DodgeMoves.clip = clip

local C: { [string]: any } = {}
DodgeMoves.CLIPS = C

-- ── swift ──
-- over the top, tucked tight, down on one knee with the blade behind
C.flipOver = clip(0.52, {
	K(0.1, { 22, 0, 0, -0.5, 0.1 }, { -46, 22 }, { -46, 22 }, { 52, 4 }, { -30, 4 }, { -10 }),
	K(0.3, { 112, 0, 0, 1.5, 0.3 }, { 62, -6 }, { 62, -6 }, { 74, 3 }, { 88, 3 }, { 24 }),
	K(0.52, { 226, 0, 0, 1.9, 0.2 }, { 58, -8 }, { 58, -8 }, { 92, 3 }, { 76, 3 }, { 26 }),
	K(0.72, { 334, 0, 0, 0.5, 0 }, { -18, 44 }, { 20, 48 }, { 44, 6 }, { -14, 6 }, { 4 }),
	K(0.84, { 388, -18, 0, -0.95, 0.2 }, { -62, 34 }, { 46, 30 }, { 66, 9 }, { -52, 10 }, { -24 }),
})
-- laid out like an arrow and turned round its own length
C.corkscrew = clip(0.5, {
	K(0.12, { 40, 20, 0, -0.35, 0.3 }, { -40, 16 }, { -30, 20 }, { 48, 3 }, { -44, 3 }, { -26 }),
	K(0.32, { 84, 120, 0, 0.9, 0.5 }, { -14, 10 }, { 160, 6 }, { -6, 3 }, { -16, 3 }, { -40 }),
	K(0.56, { 86, 285, 0, 1.0, 0.4 }, { -10, 8 }, { 164, 4 }, { -14, 3 }, { -4, 3 }, { -40 }),
	K(0.76, { 44, 376, 0, 0.0, 0.1 }, { -44, 40 }, { 60, 34 }, { 58, 5 }, { -30, 6 }, { -24 }),
	K(0.88, { 20, 370, 0, -0.8, 0 }, { -50, 42 }, { 30, 36 }, { 58, 8 }, { -46, 9 }, { -14 }),
})
-- over backwards, high, and down low with a hand on the floor
C.backflip = clip(0.56, {
	K(0.1, { 16, 0, 0, -0.55, 0 }, { -58, 12 }, { -58, 12 }, { 48, 4 }, { -30, 4 }, { -4 }),
	K(0.26, { -52, 0, 0, 1.3, -0.2 }, { 148, 12 }, { 148, 12 }, { 6, 4 }, { -16, 4 }, { -24 }),
	K(0.46, { -168, 0, 0, 2.5, -0.1 }, { 120, 18 }, { 120, 18 }, { 52, 4 }, { 84, 4 }, { -22 }),
	K(0.66, { -286, 0, 0, 1.5, 0 }, { 26, 44 }, { 26, 44 }, { 66, 5 }, { 36, 5 }, { 6 }),
	K(0.82, { -334, 12, 0, -0.95, 0 }, { -58, 46 }, { 70, 10 }, { 66, 10 }, { -50, 12 }, { -28 }),
})
-- a cartwheel that never touches the floor, the legs wide
C.aerial = clip(0.52, {
	K(0.12, { 8, 24, -28, -0.45, 0 }, { -24, 40 }, { 30, 62 }, { 16, 30 }, { -14, -2 }, { -6, 10 }),
	K(0.32, { 6, 20, -112, 1.0, 0 }, { 20, 96 }, { 16, 92 }, { 22, 34 }, { -22, 38 }, { -8 }),
	K(0.54, { 4, 10, -214, 1.5, 0 }, { 10, 100 }, { 20, 96 }, { -26, 36 }, { 26, 40 }, { -8 }),
	K(0.74, { 8, 0, -316, 0.4, 0 }, { -10, 60 }, { 30, 44 }, { -10, 26 }, { 18, 18 }, { -4 }),
	K(0.86, { 20, -16, -366, -0.9, 0 }, { -54, 42 }, { 50, 28 }, { 62, 12 }, { -46, 16 }, { -20 }),
})
-- a twist through the air, flat over whatever swept under it
C.butterfly = clip(0.54, {
	K(0.12, { 28, -26, -12, -0.5, 0 }, { -10, 72 }, { 40, 40 }, { 30, 10 }, { -30, 12 }, { -8 }),
	K(0.34, { 66, 90, -20, 0.8, 0 }, { 0, 88 }, { 0, 84 }, { -48, 20 }, { -12, 22 }, { -30 }),
	K(0.56, { 62, 216, -16, 1.1, 0 }, { 6, 84 }, { -6, 84 }, { -8, 24 }, { -52, 20 }, { -30 }),
	K(0.76, { 30, 332, -8, 0.1, 0 }, { -20, 62 }, { 26, 50 }, { 36, 10 }, { -20, 14 }, { -14 }),
	K(0.87, { 18, 372, 0, -0.85, 0 }, { -52, 44 }, { 40, 32 }, { 60, 10 }, { -48, 12 }, { -16 }),
})

-- ── blade ──
-- a long dive, over one shoulder, up on a knee with the sword already drawn back
C.diveRoll = clip(0.52, {
	K(0.14, { 58, 10, 0, 0.1, 0.5 }, { 120, 14 }, { 150, 4 }, { -24, 4 }, { -50, 4 }, { -34 }),
	K(0.32, { 128, 22, 8, -0.95, 0.3 }, { 74, 2 }, { 118, -8 }, { 40, 4 }, { 22, 4 }, { 24 }),
	K(0.5, { 232, 18, 8, -1.3, 0 }, { 62, -4 }, { 66, -6 }, { 94, 3 }, { 80, 3 }, { 28 }),
	K(0.68, { 326, -4, 0, -1.15, 0 }, { -6, 26 }, { 30, 18 }, { 88, 5 }, { 30, 6 }, { 6 }),
	K(0.82, { 374, -34, 0, -1.0, 0.1 }, { -66, 30 }, { 60, 16 }, { 74, 8 }, { -58, 8 }, { -16, 26 }),
})
-- down under it, all the way round, the blade out at the end of the arm
C.spinUnder = clip(0.5, {
	K(0.14, { 30, -44, 0, -0.7, 0.2 }, { 24, 50 }, { 20, 20 }, { 54, 8 }, { -44, 8 }, { -12 }),
	K(0.36, { 36, 110, -6, -0.95, 0.3 }, { 10, 92 }, { -20, 54 }, { 58, 10 }, { -50, 12 }, { -16 }),
	K(0.58, { 32, 262, -4, -0.9, 0.2 }, { 4, 96 }, { -26, 56 }, { 54, 10 }, { -50, 12 }, { -14 }),
	K(0.8, { 20, 378, 0, -0.75, 0 }, { -40, 56 }, { 44, 26 }, { 58, 9 }, { -46, 10 }, { -14 }),
})
-- a spring back, and a long skid: three limbs on the floor, the sword up behind
C.skidBack = clip(0.58, {
	K(0.1, { 18, 0, 0, -0.45, 0 }, { -20, 24 }, { 30, 20 }, { 40, 4 }, { -36, 4 }, { -6 }),
	K(0.28, { -14, -12, 0, 1.0, -0.2 }, { -30, 62 }, { 54, 40 }, { 48, 8 }, { 18, 10 }, { 2 }),
	K(0.46, { 20, -26, 0, -0.55, 0 }, { -70, 54 }, { 74, 18 }, { 72, 14 }, { -46, 18 }, { -22, 10 }),
	K(0.6, { 40, -34, 0, -1.15, 0 }, { -104, 48 }, { 86, 20 }, { 84, 16 }, { -62, 20 }, { -40, 14 }),
	K(0.8, { 36, -32, 0, -1.05, 0 }, { -98, 46 }, { 80, 20 }, { 80, 16 }, { -58, 20 }, { -36, 14 }),
})
-- round the blow: a whole turn on one foot, leaning out of its way
C.spinStep = clip(0.48, {
	K(0.14, { 6, -34, -22, -0.35, 0 }, { 20, 56 }, { 40, 20 }, { 20, 26 }, { -12, -6 }, { 0, 10 }),
	K(0.36, { -14, 96, -24, 0.25, 0 }, { -6, 84 }, { 12, 70 }, { 30, 18 }, { -20, 12 }, { 6 }),
	K(0.6, { -10, 238, -14, 0.3, 0 }, { 8, 88 }, { -10, 74 }, { -22, 14 }, { 30, 16 }, { 4 }),
	K(0.82, { 18, 372, 6, -0.75, 0 }, { -46, 52 }, { 50, 24 }, { 54, 12 }, { -46, 14 }, { -14 }),
})
-- hands down, feet over, up with the blade coming round
C.cartwheel = clip(0.52, {
	K(0.14, { 14, 10, -46, -0.2, 0 }, { 30, 130 }, { 20, 60 }, { 6, 20 }, { -8, 30 }, { -4, 12 }),
	K(0.36, { 6, 4, -146, 0.3, 0 }, { 10, 158 }, { 10, 156 }, { 20, 34 }, { -18, 36 }, { -12 }),
	K(0.58, { 6, 0, -240, 0.35, 0 }, { 10, 150 }, { 10, 156 }, { -20, 34 }, { 22, 30 }, { -10 }),
	K(0.78, { 12, 0, -330, -0.2, 0 }, { -10, 70 }, { 30, 90 }, { 10, 24 }, { -10, 18 }, { -4 }),
	K(0.88, { 18, -18, -364, -0.75, 0 }, { -50, 44 }, { 44, 24 }, { 56, 10 }, { -44, 12 }, { -16 }),
})

-- ── heavy ──
-- the shoulder first, straight through, and a stamp to stop
C.shoulder = clip(0.5, {
	K(0.16, { 30, 44, 0, -0.5, 0.2 }, { -38, 20 }, { 62, -26 }, { -34, 5 }, { 50, 5 }, { -14, -30 }),
	K(0.42, { 42, 60, 4, -0.45, 0.5 }, { -52, 22 }, { 76, -34 }, { 58, 6 }, { -58, 6 }, { -22, -42 }),
	K(0.64, { 40, 58, 4, -0.5, 0.4 }, { -50, 22 }, { 74, -34 }, { -50, 6 }, { 56, 6 }, { -22, -40 }),
	K(0.82, { 10, 20, 0, -0.95, -0.1 }, { -30, 40 }, { 40, 20 }, { 74, 12 }, { -44, 14 }, { -6, -10 }),
})
-- behind the guard: two long steps, never turning away
C.guardBack = clip(0.52, {
	K(0.14, { -10, 20, 0, -0.35, -0.1 }, { 74, -20 }, { 82, -16 }, { 36, 7 }, { -32, 7 }, { 6, -8 }),
	K(0.36, { -18, 26, 0, 0.3, -0.3 }, { 84, -24 }, { 92, -20 }, { -30, 9 }, { 46, 9 }, { 10, -12 }),
	K(0.6, { 14, 20, 0, -0.85, 0 }, { 76, -22 }, { 84, -18 }, { 68, 14 }, { -46, 16 }, { -14, -10 }),
	K(0.82, { 12, 18, 0, -0.8, 0 }, { 70, -18 }, { 78, -14 }, { 64, 14 }, { -44, 16 }, { -12, -8 }),
})
-- over the big shoulder, plates and all
C.barrel = clip(0.54, {
	K(0.14, { 26, 12, -38, -0.75, 0 }, { 50, 10 }, { 60, -10 }, { 46, 10 }, { 20, 4 }, { 10, 16 }),
	K(0.36, { 20, 0, -148, -1.25, 0 }, { 72, -14 }, { 72, -14 }, { 78, 4 }, { 70, 4 }, { 26 }),
	K(0.58, { 20, 0, -262, -1.3, 0 }, { 72, -14 }, { 72, -14 }, { 74, 4 }, { 80, 4 }, { 26 }),
	K(0.78, { 24, -10, -352, -1.1, 0 }, { -20, 30 }, { 54, 14 }, { 82, 8 }, { -40, 10 }, { 0 }),
	K(0.88, { 18, -14, -362, -0.8, 0 }, { -40, 36 }, { 46, 20 }, { 62, 10 }, { -46, 12 }, { -12 }),
})

-- ── caster ──
-- carried: off the floor, one turn in the air, the robes after it
C.glide = clip(0.54, {
	K(0.16, { 30, -10, 0, 0.35, 0.3 }, { -30, 34 }, { -36, 38 }, { -14, 3 }, { -30, 3 }, { -22 }),
	K(0.38, { 44, 120, 0, 0.9, 0.4 }, { -28, 62 }, { -24, 66 }, { -22, 3 }, { -34, 2 }, { -34 }),
	K(0.6, { 40, 262, 0, 0.85, 0.3 }, { -30, 62 }, { -26, 64 }, { -34, 2 }, { -20, 3 }, { -32 }),
	K(0.82, { 4, 360, 0, 0.3, 0 }, { 10, 46 }, { 20, 50 }, { 16, 3 }, { -12, 3 }, { -4 }),
})
-- drifting back upright, one palm out at them
C.drift = clip(0.58, {
	K(0.16, { -18, 10, 0, 0.45, -0.2 }, { 50, 20 }, { 62, 8 }, { 22, 3 }, { 34, 3 }, { 10 }),
	K(0.42, { -26, 20, 6, 1.2, -0.3 }, { 24, 62 }, { 92, -4 }, { 34, 3 }, { 46, 4 }, { 16, -8 }),
	K(0.68, { -18, 16, 2, 0.95, -0.1 }, { 20, 66 }, { 90, -2 }, { 24, 4 }, { 6, 3 }, { 12, -6 }),
	K(0.86, { 4, 8, 0, 0.1, 0 }, { 6, 34 }, { 50, 12 }, { 20, 4 }, { -14, 4 }, { 0 }),
})
-- a turn on the toes, the arms open, a hand's breadth off the floor
C.pirouette = clip(0.52, {
	K(0.16, { -4, -30, -12, 0.25, 0 }, { 20, 52 }, { 30, 56 }, { 10, 6 }, { -14, 2 }, { 0, 8 }),
	K(0.38, { -8, 110, -16, 0.75, 0 }, { 10, 88 }, { 6, 92 }, { 46, 6 }, { -6, 2 }, { 4 }),
	K(0.6, { -6, 252, -10, 0.75, 0 }, { 6, 92 }, { 10, 88 }, { 40, 4 }, { -8, 2 }, { 2 }),
	K(0.82, { 4, 362, -2, 0.15, 0 }, { 14, 50 }, { 30, 40 }, { 16, 4 }, { -14, 4 }, { -2 }),
})

-- ── archer ──
-- under it on one knee, leaning back, the bow held out of the way
C.kneeSlide = clip(0.56, {
	K(0.14, { 12, 10, 0, -0.5, 0.1 }, { -20, 30 }, { 40, 20 }, { 62, 5 }, { -40, 5 }, { -4 }),
	K(0.34, { -40, 16, 0, -1.25, 0.2 }, { -14, 62 }, { 46, 40 }, { 96, 8 }, { 22, 12 }, { 24 }),
	K(0.58, { -44, 18, 0, -1.3, 0.2 }, { -12, 64 }, { 50, 40 }, { 98, 8 }, { 18, 12 }, { 26 }),
	K(0.8, { 8, 34, 0, -0.95, 0 }, { 84, 20 }, { 92, -6 }, { 74, 7 }, { -44, 8 }, { 0, -28 }),
})
-- out to the side, over, and up on a knee with the string drawn
C.sideRoll = clip(0.54, {
	K(0.14, { 20, 10, -46, -0.5, 0 }, { 40, 30 }, { 50, 0 }, { 26, 16 }, { 10, 4 }, { 8, 14 }),
	K(0.36, { 14, 0, -158, -1.15, 0 }, { 66, -8 }, { 70, -10 }, { 78, 4 }, { 66, 4 }, { 24 }),
	K(0.56, { 14, 0, -268, -1.25, 0 }, { 60, -8 }, { 66, -8 }, { 70, 4 }, { 78, 4 }, { 22 }),
	K(0.76, { 10, 24, -354, -1.05, 0 }, { 60, 24 }, { 84, -4 }, { 80, 8 }, { -46, 8 }, { -2, -20 }),
	K(0.88, { 8, 32, -360, -0.95, 0 }, { 82, 22 }, { 92, -6 }, { 74, 8 }, { -50, 8 }, { 0, -28 }),
})

-- ── the dash: gone from here, standing there ──
C.flashAhead = clip(0.44, {
	K(0.14, { 54, 16, 0, -0.55, 0.5 }, { -64, 20 }, { -50, 22 }, { 66, 3 }, { -66, 3 }, { -38, -8 }),
	K(0.4, { 62, 24, 0, -0.6, 0.7 }, { -78, 24 }, { -58, 26 }, { 70, 3 }, { -74, 3 }, { -44, -12 }),
	K(0.62, { -6, -18, 0, -0.85, 0 }, { -44, 54 }, { 54, 30 }, { 74, 9 }, { -40, 10 }, { 2, 12 }),
	K(0.8, { 10, -14, 0, -0.75, 0 }, { -40, 46 }, { 44, 26 }, { 62, 9 }, { -42, 10 }, { -8, 8 }),
})
C.flashBack = clip(0.46, {
	K(0.14, { 20, 0, 0, -0.3, -0.3 }, { 62, 26 }, { 70, 18 }, { 48, 5 }, { 30, 6 }, { -14 }),
	K(0.38, { 30, -8, 0, 0.25, -0.5 }, { 74, 32 }, { 84, 24 }, { 62, 6 }, { 44, 8 }, { -24 }),
	K(0.64, { 34, -24, 0, -1.0, 0 }, { -72, 48 }, { 78, 20 }, { 76, 14 }, { -54, 16 }, { -32, 10 }),
	K(0.82, { 26, -18, 0, -0.85, 0 }, { -60, 44 }, { 62, 22 }, { 66, 12 }, { -48, 14 }, { -22, 8 }),
})
C.flashSide = clip(0.42, {
	K(0.16, { 14, 10, -40, -0.6, 0 }, { -30, 46 }, { 20, 74 }, { 12, 44 }, { -10, -26 }, { -8, 16, 16 }),
	K(0.42, { 18, 14, -50, -0.7, 0 }, { -36, 50 }, { 16, 88 }, { 14, 54 }, { -14, -30 }, { -10, 18, 22 }),
	K(0.66, { 14, -12, 18, -0.9, 0 }, { -44, 56 }, { 40, 34 }, { 36, 46 }, { -18, 20 }, { -8, 8, -10 }),
	K(0.82, { 14, -10, 8, -0.7, 0 }, { -38, 46 }, { 40, 28 }, { 44, 24 }, { -34, 14 }, { -10, 6 }),
})
-- the same lifted off the floor, for whoever casts
C.blinkAhead = clip(0.44, {
	K(0.16, { 58, 0, 0, 0.3, 0.5 }, { -50, 24 }, { -50, 24 }, { -24, 2 }, { -32, 2 }, { -44 }),
	K(0.42, { 66, 0, 0, 0.45, 0.6 }, { -60, 30 }, { -60, 30 }, { -30, 2 }, { -38, 2 }, { -50 }),
	K(0.7, { -10, 0, 0, 0.35, 0 }, { 30, 58 }, { 34, 60 }, { 26, 4 }, { 8, 4 }, { 8 }),
})

-- what its effects answer (client/FightShow), 0 to 1 along the clip: lands: the feet come down; skid: they begin to
-- slide; still: nothing swings, so the weapon draws no light
for name, m in {
	flipOver = { lands = 0.76 }, corkscrew = { lands = 0.78 }, backflip = { lands = 0.76 }, aerial = { lands = 0.78 }, butterfly = { lands = 0.78 },
	diveRoll = { lands = 0.28 }, spinUnder = { skid = 0.2 }, skidBack = { lands = 0.44, skid = 0.46 }, spinStep = { lands = 0.76 }, cartwheel = { lands = 0.8 },
	shoulder = { lands = 0.74, skid = 0.3 }, guardBack = { lands = 0.52, skid = 0.55, still = true }, barrel = { lands = 0.24 },
	glide = { lands = 0.86 }, drift = { lands = 0.88, still = true }, pirouette = { lands = 0.84 },
	kneeSlide = { skid = 0.2, still = true }, sideRoll = { lands = 0.26 },
	flashAhead = { lands = 0.6, skid = 0.58 }, flashBack = { lands = 0.58, skid = 0.58 }, flashSide = { lands = 0.6, skid = 0.5 }, blinkAhead = { lands = 0.8 },
} do
	for k, v in m :: any do
		C[name][k] = v
	end
end

-- who moves how: the way they go, and another for the second in a row
local STYLES: { [string]: any } = {
	swift = { fwd = { "flipOver", "corkscrew" }, back = { "backflip" }, side = { "aerial", "butterfly" } },
	blade = { fwd = { "diveRoll", "spinUnder" }, back = { "skidBack", "backflip" }, side = { "spinStep", "cartwheel" } },
	heavy = { fwd = { "shoulder", "diveRoll" }, back = { "guardBack" }, side = { "barrel" } },
	caster = { fwd = { "glide" }, back = { "drift" }, side = { "pirouette" } },
	archer = { fwd = { "kneeSlide", "diveRoll" }, back = { "backflip" }, side = { "sideRoll", "aerial" } },
}
DodgeMoves.STYLES = STYLES
local STANCE = {
	blade = "blade", spear = "blade", lance = "blade", twohand = "heavy", heavy = "heavy", shield = "heavy", dual = "swift", dagger = "swift",
	fists = "swift", thrown = "swift", bow = "archer", staff = "caster", focus = "caster", book = "caster",
}
local CLASS = { fighter = "blade", tanker = "heavy", assassin = "swift", ranger = "archer", mage = "caster", healer = "caster" }
function DodgeMoves.style(stance: string?, class: string?): string
	-- (a crossbow is held as a wand is: whoever shoots rolls like one who shoots)
	if class == "ranger" and (stance == "wand" or stance == "thrown") then
		return "archer"
	end
	return STANCE[stance or ""] or CLASS[string.lower(class or "")] or "blade"
end

function DodgeMoves.pick(style: string?, kind: string?, fwd: number, side: number, again: boolean?): (any, boolean)
	local s = STYLES[style or ""] or STYLES.blade
	local way = if math.abs(side) > math.abs(fwd) * 1.15 then "side" elseif fwd < 0 then "back" else "fwd"
	local mirror = way == "side" and side < 0
	if kind == "dash" then
		if way == "fwd" then
			return if style == "caster" then C.blinkAhead else C.flashAhead, false
		end
		return if way == "back" then (if style == "caster" then C.drift else C.flashBack) else C.flashSide, mirror
	elseif kind ~= "roll" then
		return nil, false
	end
	local list = s[way]
	return C[list[if again and list[2] then 2 else 1]], mirror
end

-- ── a clip at a moment: through its keys without a corner anywhere ──
local OUT = { root = { 0, 0, 0, 0, 0 }, neck = { 0, 0, 0 }, ra = { 0, 0, 0 }, la = { 0, 0, 0 }, rl = { 0, 0 }, ll = { 0, 0 } }
local PART = { root = "r", neck = "n", ra = "ra", la = "la", rl = "rl", ll = "ll" }
local function curve(a: number, b: number, c: number, d: number, ta: number, tb: number, tc: number, td: number, u: number): number
	local span = tc - tb
	local m1 = if tc > ta then (c - a) / (tc - ta) * span else 0
	local m2 = if td > tb then (d - b) / (td - tb) * span else 0
	local u2, u3 = u * u, u * u * u
	return (2 * u3 - 3 * u2 + 1) * b + (u3 - 2 * u2 + u) * m1 + (-2 * u3 + 3 * u2) * c + (u3 - u2) * m2
end
local function keyed(c: any, e: number): any
	local S = c.steps
	e = math.clamp(e, 0, 1)
	local i = 1
	while i < #S - 1 and e > S[i + 1].at do
		i += 1
	end
	local k0, k1, k2, k3 = S[math.max(1, i - 1)], S[i], S[i + 1], S[math.min(#S, i + 2)]
	local u = (e - k1.at) / math.max(1e-4, k2.at - k1.at)
	for name, key in PART do
		local out = (OUT :: any)[name]
		for j = 1, #out do
			out[j] = curve(k0[key][j] or 0, k1[key][j] or 0, k2[key][j] or 0, k3[key][j] or 0, k0.at, k1.at, k2.at, k3.at, u)
		end
	end
	return OUT
end

-- NOTHING GOES THROUGH THE FLOOR. A blocky leg is one stiff piece, so how low a body can go hangs on where its legs
-- are: the first time a clip is played its lowest corner is found all along it, and where that is under the floor
-- the body is carried that much higher.
local LIFTS = 32
local FLOOR = -3 -- (studs under the middle of the chest)
local BOXES: { any } = { -- (each as built in an R6 body, the chest at 0)
	{ nil :: string?, Vector3.new(1, 1, 0.5), nil :: any, nil :: any },
	{ "neck", Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, 1, 0), CFrame.new(0, 0.6, 0) },
	{ "rl", Vector3.new(0.5, 1, 0.5), CFrame.new(1, -1, 0), CFrame.new(-0.5, -1, 0), true },
	{ "ll", Vector3.new(0.5, 1, 0.5), CFrame.new(-1, -1, 0), CFrame.new(0.5, -1, 0) },
	{ "ra", Vector3.new(0.5, 1, 0.5), CFrame.new(1, 0.5, 0), CFrame.new(0.5, -0.5, 0), true },
	{ "la", Vector3.new(0.5, 1, 0.5), CFrame.new(-1, 0.5, 0), CFrame.new(-0.5, -0.5, 0) },
}
local function lowest(p: any): number
	local r = math.rad
	local body = CFrame.new(0, p.root[4], 0) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(r(p.root[1]), 0, 0) * CFrame.Angles(0, 0, r(-p.root[3])) * CFrame.Angles(0, r(-p.root[2]), 0) * CFrame.Angles(0, math.pi, 0)
	local low = math.huge
	for _, b in BOXES do
		local at = body
		if b[1] then
			local a = p[b[1]]
			local turn = if b[1] == "neck" then CFrame.Angles(r(-a[1]), 0, 0) else CFrame.Angles(0, 0, r(if b[5] then a[2] else -a[2])) * CFrame.Angles(r(a[1]), 0, 0)
			at = body * b[3] * turn * b[4]
		end
		local h = b[2]
		low = math.min(low, at.Position.Y - math.abs(at.RightVector.Y) * h.X - math.abs(at.UpVector.Y) * h.Y - math.abs(at.LookVector.Y) * h.Z)
	end
	return low
end
DodgeMoves.lowest = lowest
local function liftsOf(c: any): { number }
	if not c.lifts then
		local raw, out = {}, {}
		for i = 0, LIFTS do
			raw[i] = math.max(0, FLOOR - lowest(keyed(c, i / LIFTS)))
		end
		for i = 0, LIFTS do
			-- (a moment wide, so no step of it is ever short)
			out[i] = math.max(raw[i], raw[i - 1] or 0, raw[i + 1] or 0)
		end
		c.lifts = out
	end
	return c.lifts
end
function DodgeMoves.sample(c: any, e: number, mirror: boolean?): any
	e = math.clamp(e, 0, 1)
	local lifts = liftsOf(c)
	keyed(c, e)
	local i = math.min(LIFTS - 1, math.floor(e * LIFTS))
	OUT.root[4] += lifts[i] + (lifts[i + 1] - lifts[i]) * (e * LIFTS - i)
	OUT.root[4] = -OUT.root[4] -- (up, as written here; the body's own number is how far down)
	if mirror then
		OUT.root[2], OUT.root[3] = -OUT.root[2], -OUT.root[3]
		OUT.neck[2], OUT.neck[3] = -OUT.neck[2], -OUT.neck[3]
		for j = 1, 3 do
			OUT.ra[j], OUT.la[j] = OUT.la[j], OUT.ra[j]
		end
		for j = 1, 2 do
			OUT.rl[j], OUT.ll[j] = OUT.ll[j], OUT.rl[j]
		end
	end
	return OUT
end

return DodgeMoves
