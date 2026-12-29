--[[
	A BLOW, KEYED (BitLeveling, client): every weapon blow as a short clip of key poses, wound up /
	lands / followed through / settled, played on the R6 body by client/PlayerAnim.

	R6 has no elbows, knees or hands: a limb is one straight block. So the weight has to come from
	the whole body, and every clip here moves in the same order a real blow does:

	  the feet     split fore and aft and stay on the floor: `legs` are the leg's own angles in the
	               WORLD (however far the chest leans), and PlayerAnim drops the body until the
	               soles touch, so a deeper stance is a lower body. `anchor` keeps the back foot where
	               it is while the hips drive over it.
	  the hips     lead: root and legs are read a little ahead of the arms (LEAD)
	  the arms     swing the arc
	  the weapon   lags the arms through the strike and catches up as it lands (LAG), then carries
	               past the end (the follow-through)

	SIGNATURES are the heavy attacks (Hunter/WeaponFeel.SIGNATURES: the same ids and times), posed
	from the Raid Kit's sheets A1 to A3 and its frame table. A chain's blows (PlayerAnim.SWINGS:
	from, to) are made into clips the same way by `chain`: more of the body in them the heavier
	the weapon.

	A key: { t = frame (30 a second; a chain clip's are seconds),
	         r = { lean, twist, roll }, ra, la = { fwd, out, twist }, n = { nod, turn } (nil: the
	         head stays on the foe), legs = { right fwd, right out, left fwd, left out },
	         aim = { pitch, yaw }, aimL = the left weapon's, push = studs ahead (nil: from the anchor),
	         ease = how the body arrives here: "out" (quick, then hanging: a wind-up), "in"
	         (gathering speed: a strike), "io" (a recovery), "lin" }
	The turns are PlayerAnim's own (lean + forward, twist + the chest to its right).

		WeaponMoves.signature(id) -> clip        clip = { keys, hit, total, hands, back, id }
		WeaponMoves.chain(o) -> clip             o = { from, to, aim = { a0, a1 }, yaw = { y0, y1 },
		                                         mirror, power, fin, weight, contact, dur, foot, style }
		WeaponMoves.sample(clip, t) -> pose, w   the pose at t seconds and how much of it there is
		WeaponMoves.phaseTime(clip, phase)       "wind" | "hit" | "follow" | "recover" -> seconds
]]
local WeaponMoves = {}

WeaponMoves.LEAD = 0.03 -- the hips' and the feet's head start, seconds
WeaponMoves.LAG = 0.022 -- the weapon behind the arms at the strike's middle

-- ── the signatures ─────────────────────────────────────────────────────────────────────
local S = {}
-- Rift Fangs: sunk into a wide stance, the right blade high behind, then both across: an X
S.crossSlash = { hands = "both", back = "R", keys = {
	{ t = 5, r = { -2, 24, -4 }, ra = { 168, 24, 0 }, la = { -26, 34, 0 }, legs = { -38, 8, 32, 6 }, aim = { 162, 24 }, aimL = { -46, 18 }, ease = "out" },
	{ t = 9, r = { 18, -10, 0 }, ra = { 82, -40, 0 }, la = { 88, -34, 0 }, legs = { -48, 8, 42, 6 }, aim = { 8, -62 }, aimL = { 30, -58 }, ease = "in" },
	{ t = 12, r = { 34, -40, 4 }, ra = { 34, -34, 0 }, la = { -36, 46, 0 }, legs = { -54, 8, 46, 6 }, aim = { -28, -34 }, aimL = { -20, 34 }, ease = "decel" },
	{ t = 14, r = { 32, -36, 4 }, ra = { 32, -30, 0 }, la = { -34, 44, 0 }, legs = { -53, 8, 45, 6 }, aim = { -26, -30 }, aimL = { -20, 34 }, ease = "lin" },
	{ t = 19, ready = true, ease = "io" },
} }
-- Night Needle: the elbow drawn back beside the ribs, the off hand on the line, then through it
S.needleThrust = { hands = "right", back = "L", keys = {
	{ t = 6, r = { -8, 46, 0 }, ra = { -46, 8, 0 }, la = { 84, -10, 0 }, legs = { 12, 4, -28, 6 }, aim = { 3, 2 }, aimL = { 20, 0 }, ease = "out" },
	{ t = 10, r = { 16, -50, 0 }, ra = { 104, -2, 0 }, la = { -64, 26, 0 }, legs = { 50, 2, -52, 6 }, aim = { 0, 0 }, aimL = { -30, 20 }, ease = "in" },
	{ t = 13, r = { 18, -54, 0 }, ra = { 106, -2, 0 }, la = { -70, 28, 0 }, legs = { 52, 2, -54, 6 }, aim = { 0, 0 }, aimL = { -34, 20 }, ease = "decel" },
	{ t = 16, r = { 4, 6, 0 }, ra = { 30, 6, 0 }, la = { 10, 16, 0 }, legs = { 34, 3, -36, 6 }, aim = { 2, 0 }, aimL = { 10, 0 }, ease = "io" }, -- (drawn back along the same line)
	{ t = 22, ready = true, ease = "io" },
} }
-- Dawnbloom: the crown raised high, the off hand opened, then pointed at the ally
S.bloomRings = { hands = "right", back = "R", keys = {
	{ t = 12, r = { -16, 14, 0 }, ra = { 174, 16, 0 }, la = { 84, 52, 0 }, legs = { -42, 8, 36, 5 }, n = { -14, -10 }, aim = { 84, 4 }, ease = "out" },
	{ t = 18, r = { 10, -24, 0 }, ra = { 100, 0, 0 }, la = { -44, 32, 0 }, legs = { -48, 8, 44, 5 }, aim = { 3, 0 }, ease = "in" },
	{ t = 24, r = { 11, -25, 0 }, ra = { 101, 0, 0 }, la = { -46, 32, 0 }, legs = { -48, 8, 44, 5 }, aim = { 4, 0 }, ease = "decel" },
	{ t = 32, ready = true, ease = "io" },
} }
-- Seraph: the left palm lifts the book, the right hand sweeps across it and up
S.pageSweep = { hands = "both", back = "R", keys = {
	{ t = 10, r = { 6, 34, 0 }, ra = { 62, 74, 0 }, la = { 96, -14, 0 }, legs = { -30, 8, 26, 5 }, n = { 10, -26 }, aim = { 80, 0 }, aimL = { 80, 0 }, ease = "out" },
	{ t = 20, r = { 6, -26, 0 }, ra = { 100, -48, 0 }, la = { 104, -8, 0 }, legs = { -38, 8, 34, 5 }, n = { -4, 18 }, aim = { 80, 0 }, aimL = { 80, 0 }, ease = "in" },
	{ t = 25, r = { -12, -30, 0 }, ra = { 146, 26, 0 }, la = { 132, 10, 0 }, legs = { -38, 8, 34, 5 }, n = { -20, 16 }, aim = { 84, 0 }, aimL = { 84, 0 }, ease = "decel" },
	{ t = 36, ready = true, ease = "io" },
} }
-- Orbit: the chest turned and laid back 25 degrees, the staff over the shoulder, then thrust
S.starBolt = { hands = "both", back = "R", keys = {
	{ t = 10, r = { -25, 32, 0 }, ra = { 138, 26, 0 }, la = { 104, -34, 0 }, legs = { -40, 8, 34, 5 }, aim = { 148, 18 }, two = 1, ease = "out" },
	{ t = 15, r = { 14, -38, 0 }, ra = { 104, -2, 0 }, la = { -46, 30, 0 }, legs = { -50, 8, 46, 5 }, aim = { 1, 0 }, two = 0, ease = "in" },
	{ t = 19, r = { 10, -36, 0 }, ra = { 100, 0, 0 }, la = { -50, 32, 0 }, legs = { -48, 8, 44, 5 }, aim = { 6, 0 }, two = 0, ease = "decel" }, -- (kicked back by what left it)
	{ t = 29, ready = true, ease = "io" },
} }
-- Eclipse: the orb pulled in to the belly with both hands, then pushed out by the right palm
S.orbThrow = { hands = "right", back = "R", keys = {
	{ t = 14, r = { 26, 8, 0 }, ra = { 64, -52, 0 }, la = { 64, -52, 0 }, legs = { -36, 9, 34, 9 }, n = { 6, -6 }, aim = { 60, 0 }, ease = "out" },
	{ t = 19, r = { 14, -42, 0 }, ra = { 104, -2, 0 }, la = { -40, 28, 0 }, legs = { -50, 8, 44, 5 }, aim = { 10, 0 }, ease = "in" },
	{ t = 27, r = { 9, -38, 0 }, ra = { 104, 0, 0 }, la = { -34, 28, 0 }, legs = { -47, 8, 42, 5 }, aim = { 20, 0 }, ease = "decel" }, -- (the hand stays out for its return)
	{ t = 35, ready = true, ease = "io" },
} }
-- Kiln: the hips lead the lift, both hands over the head, then down into the floor and held there
S.floorSlam = { hands = "right", back = "R", keys = {
	{ t = 8, r = { 12, 16, 0 }, ra = { 60, -8, 0 }, la = { 58, -16, 0 }, legs = { -26, 8, 24, 6 }, aim = { 50, 10 }, ease = "io" },
	{ t = 15, r = { -24, 6, 0 }, ra = { 184, -4, 0 }, la = { 182, -6, 0 }, legs = { -24, 8, 38, 6 }, n = { -4, -4 }, aim = { 172, 6 }, ease = "out" },
	{ t = 18, r = { -22, 4, 0 }, ra = { 182, -4, 0 }, la = { 180, -6, 0 }, legs = { -28, 8, 40, 6 }, n = { -2, -4 }, aim = { 166, 4 }, ease = "lin" },
	{ t = 22, r = { 48, -4, 0 }, ra = { 82, -12, 0 }, la = { 80, -14, 0 }, legs = { -58, 8, 54, 7 }, n = { -14, 0 }, aim = { -16, 0 }, ease = "in" },
	{ t = 24, r = { 51, -4, 0 }, ra = { 79, -12, 0 }, la = { 77, -14, 0 }, legs = { -60, 8, 56, 7 }, n = { -14, 0 }, aim = { -18, 0 }, ease = "lin" }, -- (held two frames)
	{ t = 29, r = { 44, -6, 0 }, ra = { 80, -12, 0 }, la = { 78, -14, 0 }, legs = { -55, 8, 50, 7 }, aim = { -8, 0 }, ease = "decel" },
	{ t = 42, ready = true, ease = "io" },
} }
-- Sunder: coiled to the left hip, the hips turn, then the shoulder, up and across
S.risingCut = { hands = "right", back = "L", keys = {
	{ t = 7, r = { 24, -46, 4 }, ra = { 44, -58, 0 }, la = { -12, 26, 0 }, legs = { 32, 6, -40, 6 }, n = { -14, 40 }, aim = { -52, -64 }, ease = "out" },
	{ t = 11, r = { 6, 20, 0 }, ra = { 104, 6, 0 }, la = { -34, 34, 0 }, legs = { 44, 6, -50, 6 }, aim = { 22, 4 }, ease = "in" },
	{ t = 14, r = { -14, 50, -6 }, ra = { 172, 30, 0 }, la = { -40, 40, 0 }, legs = { 40, 6, -48, 6 }, n = { -8, -40 }, aim = { 124, 34 }, ease = "decel" },
	{ t = 17, r = { -12, 48, -6 }, ra = { 170, 30, 0 }, la = { -38, 40, 0 }, legs = { 38, 6, -46, 6 }, n = { -8, -38 }, aim = { 122, 34 }, ease = "lin" },
	{ t = 24, ready = true, ease = "io" },
} }
-- Bastion: the rear foot loaded, the shield tucked, then the left shoulder and the shield driven in
S.shieldBash = { hands = "left", back = "R", keys = {
	{ t = 9, r = { 4, -16, 0 }, ra = { 150, 34, 0 }, la = { 52, -34, 0 }, legs = { -40, 8, 14, 6 }, n = { 4, 14 }, aim = { 96, 16 }, ease = "out" },
	{ t = 14, r = { 30, 50, 0 }, ra = { -62, 30, 0 }, la = { 104, -10, 0 }, legs = { -58, 8, 52, 5 }, n = { -14, -44 }, aim = { 204, 10 }, ease = "in" },
	{ t = 18, r = { 27, 48, 0 }, ra = { -58, 30, 0 }, la = { 100, -10, 0 }, legs = { -56, 8, 50, 5 }, n = { -12, -42 }, aim = { 204, 10 }, ease = "decel" },
	{ t = 28, ready = true, ease = "io" },
} }
-- Iron Vow: lifted from the hip, a pause above the head, then all of its weight and a slow rise
S.groundStrike = { hands = "right", back = "R", keys = {
	{ t = 7, r = { 22, 34, 0 }, ra = { 26, 10, 0 }, la = { 40, -20, 0 }, legs = { -34, 8, 30, 6 }, aim = { -20, 30 }, ease = "io" },
	{ t = 17, r = { -26, 12, 0 }, ra = { 184, 4, 0 }, la = { 182, -6, 0 }, legs = { -16, 7, 42, 6 }, n = { -6, -8 }, aim = { 152, 6 }, ease = "out" },
	{ t = 21, r = { -28, 11, 0 }, ra = { 186, 4, 0 }, la = { 184, -6, 0 }, legs = { -14, 7, 43, 6 }, n = { -6, -8 }, aim = { 158, 6 }, ease = "lin" },
	{ t = 26, r = { 54, -6, 0 }, ra = { 86, -12, 0 }, la = { 84, -14, 0 }, legs = { -62, 8, 57, 7 }, n = { -18, 2 }, aim = { -20, 0 }, ease = "in" },
	{ t = 30, r = { 57, -6, 0 }, ra = { 82, -12, 0 }, la = { 80, -14, 0 }, legs = { -63, 8, 58, 7 }, n = { -18, 2 }, aim = { -22, 0 }, ease = "decel" },
	{ t = 35, r = { 52, -6, 0 }, ra = { 78, -12, 0 }, la = { 76, -14, 0 }, legs = { -60, 8, 55, 7 }, aim = { -20, 0 }, ease = "lin" },
	{ t = 48, ready = true, ease = "io" },
} }
-- Aegis: tucked, the left out and back, then the right with the hips behind it
S.jabPair = { hands = "both", back = "R", keys = {
	{ t = 5, r = { 8, -20, 0 }, ra = { 62, -34, 0 }, la = { 22, -8, 0 }, legs = { -30, 8, 24, 5 }, aim = { 20, 0 }, ease = "out" },
	{ t = 8, r = { 14, 36, 0 }, ra = { 60, -40, 0 }, la = { 100, -4, 0 }, legs = { -40, 8, 36, 5 }, aim = { 5, 0 }, ease = "in" },
	{ t = 11, r = { 6, 40, 0 }, ra = { 18, 0, 0 }, la = { 70, -26, 0 }, legs = { -38, 8, 34, 5 }, aim = { 20, 0 }, ease = "io" },
	{ t = 14, r = { 20, -46, 0 }, ra = { 104, -2, 0 }, la = { 58, -40, 0 }, legs = { -52, 8, 46, 5 }, aim = { 0, 0 }, ease = "in" },
	{ t = 17, r = { 21, -48, 0 }, ra = { 104, -2, 0 }, la = { 58, -40, 0 }, legs = { -52, 8, 46, 5 }, aim = { 0, 0 }, ease = "decel" },
	{ t = 24, ready = true, ease = "io" },
} }
-- Redline: side on, drawn to the cheek and held a moment, then loosed and the bow kicks
S.redlineShot = { hands = "left", back = "R", keys = {
	{ t = 12, r = { -6, 66, 0 }, ra = { 88, -48, 0 }, la = { 92, 2, 0 }, legs = { -34, 12, 32, 6 }, n = { 0, -62 }, aim = { 88, 0 }, ease = "out" },
	{ t = 16, r = { -8, 68, 0 }, ra = { 86, -52, 0 }, la = { 92, 2, 0 }, legs = { -36, 12, 33, 6 }, n = { 0, -64 }, aim = { 88, 0 }, ease = "lin" },
	{ t = 17, r = { -4, 60, 0 }, ra = { 76, 20, 0 }, la = { 94, 4, 0 }, legs = { -36, 12, 33, 6 }, n = { 0, -56 }, aim = { 84, 0 }, ease = "in" },
	{ t = 20, r = { -13, 56, 0 }, ra = { 60, 62, 0 }, la = { 104, 8, 0 }, legs = { -38, 12, 34, 6 }, n = { 4, -52 }, aim = { 74, 0 }, ease = "decel" },
	{ t = 32, ready = true, ease = "io" },
} }
-- spears and lances: both hands drawn back to the hip, then the whole body behind the point
S.driveThrust = { hands = "right", back = "R", keys = {
	{ t = 9, r = { -6, 50, 0 }, ra = { -28, 14, 0 }, la = { 60, -26, 0 }, legs = { -30, 9, 16, 6 }, aim = { 3, -4 }, ease = "out" },
	{ t = 14, r = { 30, -18, 0 }, ra = { 96, -20, 0 }, la = { 108, -14, 0 }, legs = { -60, 8, 54, 5 }, aim = { 0, 0 }, ease = "in" },
	{ t = 18, r = { 31, -20, 0 }, ra = { 97, -20, 0 }, la = { 109, -14, 0 }, legs = { -61, 8, 55, 5 }, aim = { 0, 0 }, ease = "decel" },
	{ t = 28, ready = true, ease = "io" },
} }
-- halberds, glaives, scythes: turned right round at the waist, then all the way back across
S.reapSweep = { hands = "right", back = "R", keys = {
	{ t = 12, r = { 8, 70, 0 }, ra = { 66, 18, 0 }, la = { 72, -34, 0 }, legs = { -42, 10, 34, 8 }, n = { 0, -56 }, aim = { 10, 74 }, ease = "out" },
	{ t = 18, r = { 18, -8, 0 }, ra = { 88, -10, 0 }, la = { 82, -16, 0 }, legs = { -50, 10, 44, 8 }, aim = { -4, 4 }, ease = "in" },
	{ t = 23, r = { 20, -72, 0 }, ra = { 74, -34, 0 }, la = { 60, 6, 0 }, legs = { -48, 10, 42, 8 }, n = { 0, 54 }, aim = { 4, -74 }, ease = "decel" },
	{ t = 34, ready = true, ease = "io" },
} }
S.lashCrack = { hands = "right", back = "R", keys = {
	{ t = 8, r = { -16, 40, 0 }, ra = { 178, 34, 0 }, la = { 40, -8, 0 }, legs = { -34, 8, 30, 5 }, aim = { 150, 22 }, ease = "out" },
	{ t = 14, r = { 24, -34, 0 }, ra = { 98, -8, 0 }, la = { -30, 30, 0 }, legs = { -48, 8, 44, 5 }, aim = { 2, 0 }, ease = "in" },
	{ t = 18, r = { 28, -44, 0 }, ra = { 48, -40, 0 }, la = { -36, 34, 0 }, legs = { -48, 8, 44, 5 }, aim = { -20, -30 }, ease = "decel" },
	{ t = 28, ready = true, ease = "io" },
} }
S.fanThrow = { hands = "both", back = "L", keys = {
	{ t = 7, r = { 14, -48, 0 }, ra = { 70, -62, 0 }, la = { 60, -48, 0 }, legs = { 30, 6, -36, 6 }, n = { -6, 40 }, aim = { 30, -50 }, ease = "out" },
	{ t = 11, r = { 12, 22, 0 }, ra = { 98, 24, 0 }, la = { -30, 40, 0 }, legs = { 44, 6, -48, 6 }, aim = { 6, 10 }, ease = "in" },
	{ t = 14, r = { 10, 44, 0 }, ra = { 88, 62, 0 }, la = { -40, 46, 0 }, legs = { 44, 6, -48, 6 }, n = { 0, -38 }, aim = { 0, 50 }, ease = "decel" },
	{ t = 24, ready = true, ease = "io" },
} }
S.gustFan = { hands = "right", back = "R", keys = {
	{ t = 9, r = { -4, 54, 0 }, ra = { 96, 78, 0 }, la = { 60, -20, 0 }, legs = { -38, 9, 30, 6 }, n = { 0, -46 }, aim = { 60, 50 }, ease = "out" },
	{ t = 14, r = { 14, -20, 0 }, ra = { 100, -14, 0 }, la = { -10, 30, 0 }, legs = { -48, 9, 42, 6 }, aim = { 20, -8 }, ease = "in" },
	{ t = 18, r = { 16, -56, 0 }, ra = { 96, -60, 0 }, la = { -20, 40, 0 }, legs = { -48, 9, 42, 6 }, n = { 0, 44 }, aim = { 10, -56 }, ease = "decel" },
	{ t = 28, ready = true, ease = "io" },
} }
WeaponMoves.SIGNATURES = S
-- which key lands each one (and where a second blow lands)
local HIT = { crossSlash = 2, needleThrust = 2, bloomRings = 2, pageSweep = 2, starBolt = 2, orbThrow = 2, floorSlam = 4, risingCut = 2, shieldBash = 2, groundStrike = 4, jabPair = 2, redlineShot = 3, driveThrust = 2, reapSweep = 2, lashCrack = 2, fanThrow = 2, gustFan = 2 }

-- ── a key made whole: its legs, where the hips are over the back foot ─────────────────────
local LEG = 2
local function hipsOver(k: any, back: string, z0: number): number
	-- (the back foot stays at z0: the hips are ahead of it by the leg's reach; a lean sets the
	-- hips back from the chest)
	local f = math.rad(if back == "R" then k.legs[1] else k.legs[3])
	return z0 - math.sin(f) * LEG + math.sin(math.rad(k.r[1]))
end
local function finish(clip: any): any
	local first = clip.keys[1]
	local z0 = nil
	for _, k in clip.keys do
		if k.aimL then
			clip.ownAims = true -- (both hands' weapons are posed)
		end
	end
	for _, k in clip.keys do
		if not k.ready then
			if not z0 then
				-- (wound up, the body sits a little behind where it stood)
				local f = math.rad(if clip.back == "R" then k.legs[1] else k.legs[3])
				z0 = (first.push or -0.15) + math.sin(f) * LEG - math.sin(math.rad(k.r[1]))
			end
			k.px = k.push or math.clamp(hipsOver(k, clip.back, z0), -0.8, 1.9)
			k.n = k.n or { math.clamp(-k.r[1] * 0.6, -34, 24), math.clamp(-k.r[2] * 0.85, -58, 58) }
			k.two = k.two or 1
			k.aimL = k.aimL or k.aim
		end
	end
	return clip
end

-- the enders of Hunter/ComboStrings (client/StringMoves poses them), at a tempo
WeaponMoves.STRINGS = require((script.Parent :: any):WaitForChild("StringMoves"))
local strung: { [string]: any } = {}
function WeaponMoves.string(id: string?, tempo: number?): any?
	local src = id and WeaponMoves.STRINGS[id]
	if not src then
		return nil
	end
	local k = tempo or 1
	local key = id .. string.format("%.3f", k)
	local c = strung[key]
	if c then
		return c
	end
	local keys = {}
	for i, q in src.keys do
		keys[i] = table.clone(q)
		keys[i].t = q.t / 30 * k
	end
	c = finish({ id = id, keys = keys, hands = src.hands, back = src.back, hit = keys[src.hit].t, wind = keys[1].t, total = keys[#keys].t, hitKey = src.hit, spin = src.spin, air = src.air })
	c.strike = keys[math.max(1, src.hit - 1)].t
	if src.beats then
		c.beats = {}
		for i, b in src.beats do
			c.beats[i] = { strike = keys[b - 1].t, hit = keys[b].t, key = b }
		end
	end
	strung[key] = c
	return c
end

local built: { [string]: any } = {}
function WeaponMoves.signature(id: string?): any?
	local src = id and S[id]
	if not src then
		return nil
	end
	local c = built[id :: string]
	if c then
		return c
	end
	local keys = {}
	for i, k in src.keys do
		local q = table.clone(k)
		q.t = k.t / 30
		keys[i] = q
	end
	c = finish({ id = id, keys = keys, hands = src.hands, back = src.back, hit = keys[HIT[id :: string]].t, wind = keys[1].t, total = keys[#keys].t, hitKey = HIT[id :: string] })
	-- (when the weapon starts to move for the foe: the key before it lands)
	c.strike = if c.hitKey > 1 then keys[c.hitKey - 1].t else c.wind
	if id == "jabPair" then
		c.hit2, c.strike2 = keys[4].t, keys[3].t
		c.beats = { { strike = c.strike, hit = c.hit, key = 2 }, { strike = c.strike2, hit = c.hit2, key = 4 } }
	end
	built[id :: string] = c
	return c
end

-- ── a chain's blow as a clip ─────────────────────────────────────────────────────────────
-- how much of the body goes into a blow by the weapon's weight: the stance's split when it lands,
-- the lean added, how far it is drawn back past its start, carried past its end, and how much of
-- the time before it lands is the wind-up (the rest is the strike: the heavier, the later and
-- the more sudden)
local BODY = {
	light = { split = 30, lean = 3, back = 0.14, past = 0.1, wind = 0.5 },
	medium = { split = 38, lean = 6, back = 0.18, past = 0.14, wind = 0.52 },
	heavy = { split = 46, lean = 10, back = 0.22, past = 0.18, wind = 0.6 },
	crushing = { split = 53, lean = 14, back = 0.24, past = 0.2, wind = 0.64 },
}
WeaponMoves.BODY = BODY
-- the blows whose own turn or reach is the point: how much of the split they take
local SPLIT = { shot = 0.55, spell = 0.8, bolt = 0.75, heal = 0.5, bonk = 0.7, spin = 0.8, uppercut = 0.75, rising = 0.85, thrust = 1.2, pierce = 1.4, lunge = 1.45, stab = 1.1, stabL = 1.1, slam = 1.2, overhead = 0.9, castT = 0.5, castG = 0.6 }
-- (a point is drawn straight back, not swung further round)
local BACK = { thrust = 0.05, pierce = 0.02, stab = 0.05, stabL = 0.05, lunge = 0.05, uppercut = 0.03, cross = 0.04, bolt = 0.1, shot = 0 }
local function mix(a: any, b: any, k: number, n: number): { number }
	local out = {}
	for i = 1, n do
		local x, y = (a and a[i]) or 0, (b and b[i]) or 0
		out[i] = x + (y - x) * k
	end
	return out
end
function WeaponMoves.chain(o: any): any
	local B = BODY[o.weight or "medium"] or BODY.medium
	local from, to = o.from, o.to
	local a0, a1 = o.aim and o.aim[1], o.aim and o.aim[2]
	local y0, y1 = (o.yaw and o.yaw[1]) or 0, (o.yaw and o.yaw[2]) or 0
	if o.mirror then
		from, to = to, from
		a0, a1, y0, y1 = a1, a0, y1, y0
	end
	local power = o.power or 1
	local split = B.split * (SPLIT[o.style] or 1) * (if o.fin then 1.14 else 1)
	split = math.min(split, 62)
	-- (each blow steps the other foot in, so a chain walks forward; a mirrored one from its own side)
	local right = if o.foot ~= nil then o.foot == "R" else o.mirror == true
	local contact, dur = o.contact, o.dur
	local tail = dur * 1.3 -- (settled, it lets go over the time the next blow would begin in)
	local function key(t: number, strike: number, sp: number, lean: number, easeName: string): any
		local r = mix(from.root, to.root, strike, 3)
		for i = 1, 3 do
			r[i] *= power
		end
		r[1] = math.clamp(r[1] + lean, -34, 58)
		local n = (from.neck or to.neck) and mix(from.neck, to.neck, strike, 3)
		local f1, f2 = sp, -sp * 1.06
		if not right then
			f1, f2 = -sp * 1.06, sp
		end
		return {
			t = t, r = r, ra = mix(from.ra, to.ra, strike, 3), la = mix(from.la, to.la, strike, 3), legs = { f1, 6, f2, 6 },
			n = { math.clamp(-r[1] * 0.6 + (if n then n[1] * 0.5 else 0), -40, 26), math.clamp(-r[2] * 0.85, -58, 58) },
			aim = if a0 then { a0 + (a1 - a0) * strike, y0 + (y1 - y0) * strike } else nil, ease = easeName,
		}
	end
	local wind = contact * B.wind
	local follow = contact + (dur - contact) * (if o.fin then 0.3 else 0.24)
	local settle = contact + (dur - contact) * 0.62
	local keys = {
		key(wind, -(BACK[o.style] or B.back), split * 0.5, -B.lean * 0.5, "out"),
		key(contact, if o.spin then 1 else 0.88, split, B.lean, "in"),
		key(follow, 1 + B.past, split * 1.05, B.lean * 1.15, "decel"),
		key(settle, 1 + B.past * 0.6, split, B.lean, "lin"),
		{ t = tail, ready = true, ease = "io" },
	}
	local clip = finish({ id = o.style, keys = keys, hands = o.hands or "right", back = if right then "L" else "R", hit = contact, wind = wind, strike = wind, total = tail, hitKey = 2, spin = o.spin, mirror = o.mirror == true })
	return clip
end

-- ── played ────────────────────────────────────────────────────────────────────────────
local EASE = {
	lin = function(k: number): number
		return k
	end,
	out = function(k: number): number -- (quick away, then hanging at the top)
		return 1 - (1 - k) ^ 2.2
	end,
	["in"] = function(k: number): number -- (gathering speed: fastest as it lands)
		return k ^ 2.1
	end,
	decel = function(k: number): number
		return 1 - (1 - k) ^ 3
	end,
	io = function(k: number): number
		return k * k * (3 - 2 * k)
	end,
}
WeaponMoves.EASE = EASE

-- which two keys t is between, and how far
local function span(clip: any, t: number): (any?, any, number)
	local keys = clip.keys
	if t <= keys[1].t then
		return nil, keys[1], EASE[keys[1].ease or "out"](math.clamp(t / math.max(1e-3, keys[1].t), 0, 1))
	end
	for i = 2, #keys do
		local k = keys[i]
		if t <= k.t then
			local a = keys[i - 1]
			return a, k, EASE[k.ease or "io"](math.clamp((t - a.t) / math.max(1e-3, k.t - a.t), 0, 1))
		end
	end
	return keys[#keys - 1], keys[#keys], 1
end
local function num(a: any, b: any, k: number, name: string, i: number): number
	local x, y = a[name] and a[name][i] or 0, b[name] and b[name][i] or 0
	return x + (y - x) * k
end
-- a channel at time t: (value of name[i]). `ready` ends hold the last pose: the weight lets go.
local function read(clip: any, t: number): (any, any, number)
	local a, b, k = span(clip, t)
	if not a then
		return b, b, 1
	end
	if b.ready then
		return a, a, 1
	end
	return a, b, k
end

-- the pose at t: { root (lean, twist, roll, drop, push), neck, ra, la, legs, aim, aimL, two } and
-- its weight: rising through the wind-up, whole until it settles, let go to the end
function WeaponMoves.sample(clip: any, t: number): (any, number)
	local keys = clip.keys
	local last = keys[#keys - 1]
	local w
	if t < keys[1].t then
		local k = math.clamp(t / math.max(1e-3, keys[1].t), 0, 1)
		w = 1 - (1 - k) ^ 2.2
	elseif t <= last.t then
		w = 1
	else
		w = 1 - EASE.io(math.clamp((t - last.t) / math.max(1e-3, clip.total - last.t), 0, 1))
	end
	-- the hips and the feet a little ahead of the arms, the weapon behind them through the strike
	local a, b, k = read(clip, t + WeaponMoves.LEAD * (if t < clip.hit then 1 else math.max(0, 1 - (t - clip.hit) / 0.08)))
	local p: any = { root = { 0, 0, 0, 0, 0 }, neck = { 0, 0, 0 }, ra = { 0, 0, 0 }, la = { 0, 0, 0 }, legs = { 0, 0, 0, 0 }, aim = false, aimL = false, two = 1 }
	for i = 1, 3 do
		p.root[i] = num(a, b, k, "r", i)
	end
	p.root[4] = 0
	p.root[5] = (a.px or 0) + ((b.px or 0) - (a.px or 0)) * k
	for i = 1, 4 do
		p.legs[i] = num(a, b, k, "legs", i)
	end
	a, b, k = read(clip, t)
	for i = 1, 3 do
		p.ra[i] = num(a, b, k, "ra", i)
		p.la[i] = num(a, b, k, "la", i)
	end
	for i = 1, 2 do
		p.neck[i] = num(a, b, k, "n", i)
	end
	p.neck[3] = 0
	p.two = (a.two or 1) + ((b.two or 1) - (a.two or 1)) * k
	local lag = 0
	if t > clip.strike and t < clip.hit then
		lag = WeaponMoves.LAG * math.sin(math.pi * (t - clip.strike) / (clip.hit - clip.strike))
	end
	a, b, k = read(clip, t - lag)
	if a.aim and b.aim then
		p.aim = { num(a, b, k, "aim", 1), num(a, b, k, "aim", 2) }
		p.aimL = { num(a, b, k, "aimL", 1), num(a, b, k, "aimL", 2) }
	end
	return p, w
end

function WeaponMoves.phaseTime(clip: any, phase: string): number
	if phase == "wind" or phase == "from" then
		return clip.strike
	elseif phase == "hit" or phase == "to" then
		return clip.hit
	elseif phase == "follow" then
		return clip.keys[clip.hitKey + 1].t
	end
	return clip.keys[#clip.keys - 1].t + (clip.total - clip.keys[#clip.keys - 1].t) * 0.6
end

return WeaponMoves
