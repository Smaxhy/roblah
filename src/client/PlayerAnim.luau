--[[
	THE HUNTERS' OWN MOVES, LAYERED OVER ROBLOX'S ANIMATIONS (BitLeveling, client).

	Roblox's Animator plays the R6 walk, run, jump and idle on every character (client/HunterLive
	plays them on yours; they replicate). Here, each frame, every Hunter near the camera gets a
	little more on top, the way client/MonsterAnim moves the monsters' joints:

	  idle         the chest rises and falls; the head drifts
	  run          the body leans into the run, more the faster it goes
	  sprint       (v-models) running at full speed on the ground: the anime sprint (SPRINT): a
	               deep lean, the head up, and the Animator's own run swung wider (each limb's
	               swing read from its Motor6D.Transform this frame and carried further: a long
	               stride, big arm swings); its start and its footfalls tell client/RunFx
	               (PlayerAnim.events), which draws the wind
	  stance       in a fight (locked on, a blow in the last few seconds, blocking, in a dungeon or
	               a duel) the body takes its weapon's stance (STANCES):
	                 blade (one-handed), twohand, dual, spear, bow, staff, shield, fists
	               full while standing, a little of it while running
	  guard        blocking: the guard comes up (the shield, or the weapon across the body)
	  swing        each blow the server announces (fx "swing", "plunge") is a pose in the weapon's
	               style (SWINGS: slash, smash, thrust, punch, bash, lash, shot, throw, spell, gust,
	               heal), alternating with the combo's step, peaking as the blow lands
	  wind-up      a heavy blow being wound up (fx "windup"): drawn back, low, for its time
	  dodge        a roll (fx "dodge"): tucked, turned over once the way it goes
	  recoil       a blow taken (fx "hit" / "dmg" on a player): the body jolts back
	  victory      a room cleared, a duel won: a fist raised, the head up

	HOW IT LAYERS. It never fights the Animator: the Animator writes each Motor6D's Transform, and
	this only ever sets the joints' C0 to their own built C0 times a small turn (Part1 = Part0 * C0 *
	Transform * C1^-1), so both apply, and when nothing is layered C0 goes back to exactly what it
	was built with (PlayerAnim.release puts every joint back). Nothing is sent to the server: C0
	set here is this client's own, and every client animates every Hunter it can see.

	CHEAP. Hunters past 140 studs from the camera are left alone (their C0 put back); past 60 they
	update every other frame; a joint whose offset is nothing isn't touched.

		PlayerAnim.start()                    on the live client (client/HunterLive)
		PlayerAnim.on(d)                      the server's fx: swing, windup, dodge, hit, dmg, block...
		PlayerAnim.lockOn(on)                 your lock-on (client/HunterLive)
		PlayerAnim.victory(model)             a victory pose
		PlayerAnim.attach(model) / release(model) / step(dt)   (tests drive it by hand)
		PlayerAnim.kindOf(family) -> stance   PlayerAnim.STANCES, SWINGS, KINDS
]]

local PlayerAnim = {}

local JOINTS = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
PlayerAnim.JOINTS = JOINTS
-- (v-models) a weapon that stands up out of the fist has a wrist (Hunter/WeaponModels): turned so
-- the weapon points where the blow goes, whatever the arm is doing
local WRISTS = { "Right Wrist", "Left Wrist" }
PlayerAnim.WRISTS = WRISTS
local FAR, NEAR = 140, 60
local COMBAT_HOLD = 5 -- seconds a fight's stance holds after the last blow

-- the stance each weapon family fights in (Hunter/Weapons families; anything else: blade)
PlayerAnim.KINDS = {
	sword = "blade", katana = "blade", rapier = "blade", dagger = "blade", cleaver = "blade", whip = "blade", chainblade = "blade",
	kunai = "blade", mace = "blade", flail = "blade", axe = "blade",
	greatsword = "twohand", odachi = "twohand", greataxe = "twohand", warhammer = "twohand", hammer = "twohand",
	scythe = "twohand", halberd = "twohand", glaive = "twohand",
	twinswords = "dual", axes = "dual", daggers = "dual", sai = "dual", kusarigama = "dual", chakram = "dual",
	spear = "spear", trident = "spear", lance = "spear", javelin = "spear",
	bow = "bow", recurve = "bow", longbow = "bow", crossbow = "bow", arbalest = "bow",
	staff = "staff", wand = "staff", orb = "staff", crystal = "staff", tome = "staff", codex = "staff", tablet = "staff",
	warfan = "staff", censer = "staff", thurible = "staff", bell = "staff", rod = "staff", scepter = "staff", crescent = "staff",
	shield = "shield", buckler = "shield", towershield = "shield",
	gauntlets = "fists", claws = "fists", katar = "fists",
}
PlayerAnim.STANCE_KINDS = { "blade", "twohand", "dual", "spear", "bow", "staff", "shield", "fists" }
function PlayerAnim.kindOf(family: string?): string
	if family == nil or family == "" then
		return "fists"
	end
	return PlayerAnim.KINDS[family] or "blade"
end

--[[ A pose is a set of turns, in degrees, on the body's own terms (the same for every rig):
		root = { lean (+ forward), twist (+ the chest turns to its right), roll, drop (studs: R6 legs
		         don't bend, so only a roll drops far), push (studs: the body lunges ahead) }
		neck = { nod (+ down), turn (+ to its right), tilt }
		ra / la = { fwd (+ the arm swings forward), out (+ out to the side), twist }
		rl / ll = { fwd (+ the leg swings forward), out }
	Joint frames differ left and right (R6's mirrored joints): toC0 turns these into each joint's own. ]]
local STANCES = {
	-- (a right-handed blade: the right side forward; the bow, the spear, the shield and the fists:
	-- the left side forward, the way an archer, a pikeman and a boxer stand)
	blade = { root = { 6, -18, 0, 0 }, neck = { 0, 16, 0 }, ra = { 38, 8, 0 }, la = { 18, 18, 0 }, rl = { 10, 4 }, ll = { -8, 4 } },
	twohand = { root = { 9, -22, 0, 0.02 }, neck = { -2, 20, 0 }, ra = { 46, -16, 0 }, la = { 52, -24, 0 }, rl = { 12, 8 }, ll = { -12, 8 } },
	dual = { root = { 11, 4, 0, 0.03 }, neck = { -4, -4, 0 }, ra = { 34, 26, 0 }, la = { 34, 26, 0 }, rl = { -10, 10 }, ll = { 10, 10 } },
	spear = { root = { 6, 32, 0, 0 }, neck = { 0, -30, 0 }, ra = { -6, 10, 0 }, la = { 56, -12, 0 }, rl = { -14, 6 }, ll = { 16, 6 } },
	bow = { root = { 2, 58, 0, 0 }, neck = { 0, -54, 0 }, ra = { 76, -26, 0 }, la = { 86, 6, 0 }, rl = { -8, 10 }, ll = { 8, 10 } },
	staff = { root = { 3, 10, 0, 0 }, neck = { -2, -10, 0 }, ra = { 26, 10, 0 }, la = { 30, -16, 0 }, rl = { -6, 4 }, ll = { 8, 4 } },
	shield = { root = { 8, 14, 0, 0.02 }, neck = { 0, -14, 0 }, ra = { 12, 18, 0 }, la = { 62, -22, 0 }, rl = { -12, 6 }, ll = { 14, 6 } },
	fists = { root = { 8, 20, 0, 0.02 }, neck = { -2, -18, 0 }, ra = { 52, -22, 0 }, la = { 60, -16, 0 }, rl = { -12, 6 }, ll = { 14, 6 } },
}
PlayerAnim.STANCES = STANCES
-- a guard up while blocking (over the stance)
local GUARDS = {
	shield = { ra = { 10, 10, 0 }, la = { 86, -30, 0 }, root = { 10, 10, 0, 0.03 } },
	bow = { ra = { 40, -30, 0 }, la = { 70, -30, 0 }, root = { 8, 20, 0, 0.03 } },
	other = { ra = { 78, -38, 0 }, la = { 72, -34, 0 }, root = { 10, 12, 0, 0.03 } },
}
-- a blow in each style: { from, to } poses, the strike from one to the other (the combo's even
-- steps are mirrored where that makes a backhand). A twist + turns the chest to its right: a
-- right-handed blow winds up turned right and strikes turning left.
local SWINGS = {
	slash = { from = { root = { 0, 30, 0 }, ra = { 150, 30, 0 }, la = { 20, 10, 0 } }, to = { root = { 14, -34, 0 }, ra = { 50, -46, 0 }, la = { -10, 20, 0 } } },
	smash = { from = { root = { -12, 0, 0 }, ra = { 170, 0, 0 }, la = { 165, -6, 0 } }, to = { root = { 26, -4, 0, 0.12 }, ra = { 36, -8, 0 }, la = { 34, -10, 0 } } },
	thrust = { from = { root = { -4, 22, 0, 0, -0.15 }, ra = { 10, 6, 0 }, la = { 30, 10, 0 } }, to = { root = { 16, -26, 0, 0.04, 0.45 }, ra = { 92, -6, 0 }, la = { -6, 20, 0 }, rl = { -14, 0 }, ll = { 16, 0 } } },
	punch = { from = { root = { 0, 18, 0 }, ra = { 30, -10, 0 }, la = { 60, -16, 0 } }, to = { root = { 10, -24, 0, 0.03 }, ra = { 94, -8, 0 }, la = { 30, 10, 0 } } },
	bash = { from = { root = { -4, -12, 0 }, ra = { 10, 10, 0 }, la = { 40, -10, 0 } }, to = { root = { 16, 18, 0, 0.04 }, ra = { 20, 20, 0 }, la = { 96, -20, 0 } } },
	lash = { from = { root = { -6, 24, 0 }, ra = { 165, 20, 0 }, la = { 10, 14, 0 } }, to = { root = { 12, -22, 0 }, ra = { 66, -10, 0 }, la = { 0, 18, 0 } } },
	shot = { from = { root = { 0, 58, 0 }, ra = { 80, -30, 0 }, la = { 88, 6, 0 } }, to = { root = { -4, 54, 0 }, ra = { 70, 26, 0 }, la = { 90, 8, 0 } } },
	throw = { from = { root = { -8, 26, 0 }, ra = { -40, 20, 0 }, la = { 40, 10, 0 } }, to = { root = { 16, -26, 0, 0.03 }, ra = { 130, -10, 0 }, la = { -10, 16, 0 } } },
	spell = { from = { root = { -4, 10, 0 }, ra = { 40, 30, 0 }, la = { 40, 30, 0 } }, to = { root = { 8, -6, 0, 0.02 }, ra = { 96, -4, 0 }, la = { 92, -4, 0 } } },
	gust = { from = { root = { 0, 30, 0 }, ra = { 60, 50, 0 }, la = { 30, 10, 0 } }, to = { root = { 8, -30, 0 }, ra = { 80, -50, 0 }, la = { 20, 20, 0 } } },
	heal = { from = { root = { 0, 0, 0 }, ra = { 30, 10, 0 }, la = { 30, 10, 0 } }, to = { root = { -8, 0, 0 }, neck = { -14, 0, 0 }, ra = { 120, 40, 0 }, la = { 120, 40, 0 } } },
}
-- (v-flash) the rest of a chain's blows, the finishers and the casts
SWINGS.rising = { from = { root = { 8, 26, 0, 0.12 }, ra = { -20, 24, 0 }, la = { 10, 10, 0 } }, to = { root = { -10, -28, 0 }, neck = { -12, 0, 0 }, ra = { 176, -18, 0 }, la = { 0, 22, 0 } } }
SWINGS.spin = { from = { root = { 6, 44, 0, 0.08 }, ra = { 84, 70, 0 }, la = { 30, 30, 0 } }, to = { root = { 12, -30, 0, 0.12 }, ra = { 92, 82, 0 }, la = { 24, 44, 0 } }, spin = 360 }
SWINGS.slam = { from = { root = { -20, 0, 0, -0.12 }, neck = { -16, 0, 0 }, ra = { 178, 4, 0 }, la = { 175, -4, 0 } }, to = { root = { 34, -4, 0, 0.55 }, neck = { 14, 0, 0 }, ra = { 30, -6, 0 }, la = { 28, -8, 0 }, rl = { 22, 0 }, ll = { -26, 0 } } }
SWINGS.sweep = { from = { root = { 2, 52, 0 }, ra = { 64, -20, 0 }, la = { 60, 40, 0 } }, to = { root = { 8, -52, 0, 0.06 }, ra = { 72, -40, 0 }, la = { 50, 22, 0 } } }
SWINGS.pierce = { from = { root = { -8, 32, 0, 0, -0.2 }, ra = { 0, 10, 0 }, la = { 20, 10, 0 }, rl = { -10, 0 }, ll = { 10, 0 } }, to = { root = { 26, -30, 0, 0.22, 0.8 }, neck = { -12, 0, 0 }, ra = { 98, -6, 0 }, la = { 82, -10, 0 }, rl = { -32, 0 }, ll = { 32, 0 } } }
SWINGS.hook = { from = { root = { 0, 28, 0 }, ra = { 30, 44, 0 }, la = { 60, -16, 0 } }, to = { root = { 8, -38, 0, 0.04 }, ra = { 90, -44, 0 }, la = { 40, 10, 0 } } }
SWINGS.uppercut = { from = { root = { 12, 18, 0, 0.3 }, ra = { -12, 10, 0 }, la = { 60, -16, 0 } }, to = { root = { -16, -22, 0, -0.12 }, neck = { -18, 0, 0 }, ra = { 168, -10, 0 }, la = { 20, 20, 0 } } }
SWINGS.cross = { from = { root = { -4, 0, 0 }, ra = { 150, 40, 0 }, la = { 150, 40, 0 } }, to = { root = { 16, 0, 0, 0.1 }, ra = { 60, -52, 0 }, la = { 60, -52, 0 } } }
SWINGS.overhead = { from = { root = { -14, 0, 0 }, neck = { -22, 0, 0 }, ra = { 176, 10, 0 }, la = { 170, 10, 0 } }, to = { root = { 22, 0, 0, 0.24 }, ra = { 82, 0, 0 }, la = { 78, 0, 0 } } }
-- a cast for each slot: Q a flick of one arm, E a sweep to the side, R both arms driven out, T
-- arms raised over the head, G (the ultimate) crouched and gathered, then flung wide
SWINGS.castQ = { from = { root = { -2, 22, 0 }, ra = { 40, 22, 0 } }, to = { root = { 10, -16, 0 }, ra = { 98, -2, 0 }, la = { 10, 14, 0 } } }
SWINGS.castE = { from = { root = { 0, 42, 0 }, ra = { 60, 60, 0 }, la = { 40, 50, 0 } }, to = { root = { 8, -42, 0, 0.06 }, ra = { 88, -52, 0 }, la = { 72, -40, 0 } } }
SWINGS.castR = { from = { root = { -10, 14, 0, 0.12 }, ra = { 20, 40, 0 }, la = { 20, 40, 0 } }, to = { root = { 18, -6, 0, 0.14 }, neck = { -6, 0, 0 }, ra = { 96, -6, 0 }, la = { 94, -6, 0 }, rl = { -16, 0 }, ll = { 18, 0 } } }
SWINGS.castT = { from = { root = { 6, 0, 0, 0.1 }, ra = { 20, 10, 0 }, la = { 20, 10, 0 } }, to = { root = { -12, 0, 0 }, neck = { -22, 0, 0 }, ra = { 152, 50, 0 }, la = { 152, 50, 0 } } }
SWINGS.castG = { from = { root = { 22, 0, 0, 0.5 }, neck = { 18, 0, 0 }, ra = { 64, -44, 0 }, la = { 64, -44, 0 }, rl = { 32, 6 }, ll = { -22, 6 } }, to = { root = { -20, 0, 0, -0.22 }, neck = { -30, 0, 0 }, ra = { 162, 72, 0 }, la = { 162, 72, 0 }, rl = { 0, 16 }, ll = { 0, 16 } } }
PlayerAnim.SWINGS = SWINGS
-- each style's chain of four: distinct blows, the fourth a big finisher (a heavy blow is the
-- finisher drawn out; mirror: the same arc the other way, a backhand)
local COMBOS = {
    slash = { {"slash"}, {"sweep",mirror=true}, {"rising"}, {"slam",fin=true} },
	smash = { { "smash" }, { "slash", mirror = true, power = 1.1 }, { "rising", power = 1.1 }, { "slam", fin = true } },
	thrust = { { "thrust" }, { "sweep" }, { "thrust", quick = true }, { "pierce", fin = true } },
	punch = { { "punch" }, { "punch", mirror = true }, { "hook" }, { "uppercut", fin = true } },
	bash = { { "bash" }, { "punch" }, { "bash", mirror = true }, { "slam", fin = true } },
	lash = { { "lash" }, { "lash", mirror = true }, { "sweep" }, { "spin", fin = true } },
	shot = { { "shot" }, { "shot", quick = true }, { "shot", quick = true }, { "shot", fin = true, power = 1.3 } },
	throw = { { "throw" }, { "throw", mirror = true }, { "throw" }, { "spin", fin = true } },
	spell = { { "spell" }, { "gust" }, { "spell" }, { "overhead", fin = true } },
	gust = { { "gust" }, { "gust", mirror = true }, { "sweep" }, { "spin", fin = true } },
	heal = { { "heal" }, { "spell" }, { "heal" }, { "overhead", fin = true } },
}
PlayerAnim.COMBOS = COMBOS
-- (a two-handed weapon's chain is the smash's whatever its style; a pair of blades cross)
local KIND_COMBO = {
	twohand = COMBOS.smash,
	dual = { { "slash" }, { "slash", mirror = true }, { "cross" }, { "spin", fin = true } },
}
PlayerAnim.KIND_COMBO = KIND_COMBO

-- (v-models) WHERE THE WEAPON POINTS: the angle of a wristed weapon's tip above level ahead, in
-- degrees, the body's own (the wrist makes up whatever the arm and the lean add). In a stance, by
-- kind; in a blow, from its start to its end (a backhand the other way). A spear stays level
-- through its thrust and its sweep; a mace or an axe goes up over the head, then down; a staff
-- comes down to point at the foe for a spell and goes up high for a heal.
local AIM = {
	stance = { blade = 50, twohand = 40, dual = 40, spear = 4, staff = 80 },
	swing = {
		slash = { 115, 5 }, smash = { 125, -25 }, thrust = { 8, 0 }, sweep = { 2, 2 }, pierce = { 10, -4 },
		rising = { -15, 120 }, spin = { 12, 12 }, slam = { 135, -35 }, overhead = { 110, 30 },
		spell = { 95, 28 }, gust = { 60, 18 }, heal = { 82, 100 }, throw = { 40, 6 }, lash = { 115, 0 },
		castQ = { 90, 22 }, castE = { 40, 10 }, castR = { 60, 16 }, castT = { 100, 96 }, castG = { 70, 104 },
	},
	victory = 96,
}
PlayerAnim.AIM = AIM
-- acc's aim += target, weighted (a blow's weighs more than the stance under it)
local function aimAt(acc: any, target: number?, w: number)
	if target and w > 0 then
		acc.aim[1] += target * w
		acc.aim[2] += w
	end
end
PlayerAnim.aimAt = aimAt
-- (each weapon kind's own windup is its swing's "from", drawn deeper)
-- (v-models) THE ANIME SPRINT: at full speed on the ground. `lean` is held; the run's own swing (the
-- Animator's, read back from each joint's Transform) is carried `arms` / `legs` times further.
-- `a` is one frame of it (the sheets: tools/avatar/weapon_poses). FROM / FULL: the speeds (studs a
-- second) it starts and is whole at.
local SPRINT = {
	lean = { root = { 20, 0, 0, 0.06 }, neck = { -16, 0, 0 }, ra = { 0, 7, 0 }, la = { 0, 7, 0 } },
	arms = 0.85, legs = 0.7, from = 15, full = 22,
	a = { root = { 31, 0, 0, 0.06 }, neck = { -24, 0, 0 }, ra = { 78, 7, 0 }, la = { -70, 7, 0 }, rl = { -62, 0 }, ll = { 58, 0 } },
}
PlayerAnim.SPRINT = SPRINT
-- what the sprint tells the wind (client/RunFx sets these): start(model), footfall(model, side), dodge(model, dir)
PlayerAnim.events = {} :: { start: ((Model) -> ())?, footfall: ((Model, string) -> ())?, dodge: ((Model, Vector3?) -> ())? }
local function emit(name: string, ...: any)
	local fn = (PlayerAnim.events :: any)[name]
	if fn then
		pcall(fn, ...)
	end
end
local VICTORY = { root = { -6, 0, 0 }, neck = { -16, 8, 0 }, ra = { 172, 4, 0 }, la = { -8, 26, 0 }, rl = { 0, 4 }, ll = { 0, 4 } }
local RECOIL = { root = { -14, 0, 0 }, neck = { -18, 0, 0 }, ra = { -18, 30, 0 }, la = { -18, 30, 0 } }

-- ── poses as joint turns ─────────────────────────────────────────────────────────
local KEYS = { "root", "neck", "ra", "la", "rl", "ll" }
local function blank(): any
	return { root = { 0, 0, 0, 0, 0 }, neck = { 0, 0, 0 }, ra = { 0, 0, 0 }, la = { 0, 0, 0 }, rl = { 0, 0 }, ll = { 0, 0 }, aim = { 0, 0 } }
end
-- acc += pose * w
local function add(acc: any, pose: any?, w: number, mirror: boolean?)
	if not pose or w == 0 then
		return
	end
	for _, k in KEYS do
		local src = pose[k]
		if mirror and (k == "ra" or k == "la") then
			src = pose[if k == "ra" then "la" else "ra"]
		end
		local dst = acc[k]
		if src then
			for i = 1, #dst do
				local v = src[i] or 0
				if mirror and k == "root" and (i == 2 or i == 3) then
					v = -v
				elseif mirror and k == "neck" and i == 2 then
					v = -v
				end
				dst[i] += v * w
			end
		end
	end
end
local function lerpPose(a: any, b: any, t: number, w: number, acc: any, mirror: boolean?)
	add(acc, a, (1 - t) * w, mirror)
	add(acc, b, t * w, mirror)
end
PlayerAnim.blank = blank

local rad = math.rad
local function A(x: number, y: number, z: number): CFrame
	return CFrame.Angles(rad(x), rad(y), rad(z))
end
-- the turns into each joint's own frame (R6: shoulders and hips turn about their Z to swing, the
-- left side mirrored; the neck and the root: X nods, Z turns, Y rolls)
-- (v-models) a wristed weapon's bend (degrees, + tips it forward and down) for an arm swung `fwd`:
-- the weapon's own pitch (p.hold) plus the arm's swing, less the lean, brought to the aim; none
-- when nothing aims it (out of a fight: as built)
local function bendOf(p: any, fwd: number): number
	local a = p.aim
	if not (p.hold and a and a[2] > 0.001) then
		return 0
	end
	return math.min(1, a[2]) * (p.hold + fwd - p.root[1] - a[1] / a[2])
end
PlayerAnim.bendOf = bendOf
local function toC0(p: any): { [string]: CFrame }
	local r, n = p.root, p.neck
	return {
		RootJoint = CFrame.new(0, -(r[5] or 0), -(r[4] or 0)) * A(r[1], r[3] or 0, -r[2]),
		Neck = A(n[1], n[3] or 0, -n[2]),
		["Right Shoulder"] = A(-p.ra[2], p.ra[3] or 0, p.ra[1]),
		["Left Shoulder"] = A(-p.la[2], -(p.la[3] or 0), -p.la[1]),
		["Right Hip"] = A(-p.rl[2], 0, p.rl[1]),
		["Left Hip"] = A(-p.ll[2], 0, -p.ll[1]),
		["Right Wrist"] = A(-bendOf(p, p.ra[1]), 0, 0),
		["Left Wrist"] = A(-bendOf(p, p.la[1]), 0, 0),
	}
end
PlayerAnim.toC0 = toC0

-- ── one Hunter ──────────────────────────────────────────────────────────────────
local tracked: { [Model]: any } = {}
PlayerAnim.tracked = tracked
local clock = 0
local myLock = false
local localModel: Model? = nil

local function motors(model: Model): { [string]: Motor6D }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and (table.find(JOINTS, d.Name) or table.find(WRISTS, d.Name)) then
			out[d.Name] = d
		end
	end
	return out
end
-- a weapon swapped (a new one, or none): its wrists are new joints
local function refreshWrists(t: any)
	local key = t.model:GetAttribute("WeaponBase")
	if key == t.weapon then
		return
	end
	t.weapon = key
	for _, name in WRISTS do
		t.motors[name] = nil
		t.base[name] = nil
	end
	for _, d in t.model:GetDescendants() do
		if d:IsA("Motor6D") and table.find(WRISTS, d.Name) then
			t.motors[d.Name] = d
			t.base[d.Name] = d.C0
		end
	end
end

function PlayerAnim.attach(model: Model): any
	local t = tracked[model]
	if t then
		return t
	end
	local ms = motors(model)
	if not ms.RootJoint or not ms["Right Shoulder"] then
		return nil
	end
	local base = {}
	for name, m in ms do
		base[name] = m.C0
	end
	t = {
		model = model, motors = ms, base = base, weapon = model:GetAttribute("WeaponBase"), phase = math.random() * 10, w = { stance = 0, guard = 0, lean = 0, sprint = 0 }, sprinting = false, stride = 0, stepAt = 0,
		combatUntil = 0, swing = nil, windup = nil, dodge = nil, recoil = nil, victory = nil, applied = false, frame = 0,
	}
	tracked[model] = t
	return t
end

-- every joint back to exactly what it was built with
function PlayerAnim.release(model: Model)
	local t = tracked[model]
	if not t then
		return
	end
	for name, m in t.motors do
		pcall(function()
			m.C0 = t.base[name]
		end)
	end
	tracked[model] = nil
end

local function kindOfModel(model: Model): string
	return PlayerAnim.kindOf(model:GetAttribute("WeaponFamily") :: string?)
end
local function styleOfModel(model: Model): string
    local stance=kindOfModel(model)
    if stance=="bow" then return "shot" elseif stance=="staff" then return "spell" end
	local s = model:GetAttribute("WeaponStyle")
	if type(s) == "string" and SWINGS[s] then
		return s
	end
	local kind = kindOfModel(model)
	return if kind == "fists" then "punch" elseif kind == "bow" then "shot" elseif kind == "staff" then "spell" elseif kind == "spear" then "thrust" elseif kind == "twohand" then "smash" else "slash"
end

local function ease(k: number): number
	return k * k * (3 - 2 * k)
end

-- what this Hunter's pose is right now (pure but for the clock): a table of turns
function PlayerAnim.poseOf(t: any, dt: number): any
	local model = t.model
	local p = blank()
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local speed = t.speedOverride or 0 -- (tests set speedOverride)
	if root and not t.speedOverride then
		local ok, v = pcall(function()
			return root.AssemblyLinearVelocity
		end)
		if ok and v then
			speed = Vector3.new(v.X, 0, v.Z).Magnitude
		end
	end
	local kind = kindOfModel(model)
	local fighting = clock < t.combatUntil or model:GetAttribute("Blocking") == true or (model == localModel and myLock)
	-- (blended toward their targets, so nothing snaps)
	local k = 1-math.exp(-dt*9)
    local moving=math.clamp((speed-2)/10,0,1)
    local run=math.clamp((speed-14)/15,0,1)
    t.stride=(t.stride or 0)+math.min(dt,.06)*math.clamp(4.5+speed*.38,0,16)
    t.drive=(t.drive or 0)+(moving-(t.drive or 0))*k
    if not t.windup and not t.swing and not t.dodge then
        local sway=math.sin(t.stride)
        local contact=math.cos(2*t.stride)
        local armed=model:GetAttribute("WeaponFamily") and not model:GetAttribute("Sheathed")
        local pump=if armed then 6+run*4 else 14+run*10
        local reach=(13+run*12)*sway
        add(p,{root={1.2*contact,3*sway,1.8*sway,.045*contact},neck={-contact,-3*sway,-sway},
          ra={-pump*sway,2+run*3,-3*sway},la={pump*sway,2+run*3,3*sway},
          rl={reach,1},ll={-reach,1}},t.drive)
    end
	t.w.stance += ((if model:GetAttribute("Sheathed") then 0 elseif fighting then 1 - (if kind=="bow" or kind=="staff" then .44 else .68)*moving elseif model:GetAttribute("WeaponFamily") then (if kind=="twohand" or kind=="staff" then .62 elseif kind=="bow" then .47 else .32)*(1-.55*moving) else 0) - t.w.stance) * k
	t.w.guard += ((if model:GetAttribute("Blocking") == true then 1 else 0) - t.w.guard) * (1-math.exp(-dt*16))
	t.w.lean += (math.clamp(speed / 26, 0, 1) - t.w.lean) * (1-math.exp(-dt*6))
	-- breathing, and the run's lean
	local breathe = math.sin((clock + t.phase) * 1.6) * (1 - moving)
	add(p, { root = { breathe * 1.2, 0, 0 }, neck = { -breathe * 0.8, math.sin((clock + t.phase) * 0.37) * 3 * (1 - t.w.stance), 0 }, ra = { 0, 1.5 + breathe, 0 }, la = { 0, 1.5 + breathe, 0 } }, 1)
	add(p, { root = { 13, 0, 0 }, neck = { -8, 0, 0 } }, t.w.lean)
	-- the anime sprint: at full speed, on the ground, not in a fight's stance
	local grounded = true
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function()
			grounded = hum.FloorMaterial ~= Enum.Material.Air
		end)
	end
	local sprintTo = if grounded and not fighting then math.clamp((speed - SPRINT.from) / (SPRINT.full - SPRINT.from), 0, 1) else 0
	t.w.sprint += (sprintTo - t.w.sprint) * math.min(1, dt * (if sprintTo > t.w.sprint then 6 else 10))
	if t.w.sprint > 0.01 then
		add(p, SPRINT.lean, t.w.sprint)
		-- (the run swung wider: each limb's swing this frame, from the Animator, carried further)
		local function swingOf(name: string): number
			local m = t.motors[name]
			if not m then
				return 0
			end
			local ok, z = pcall(function()
				local _, _, rz = m.Transform:ToEulerAnglesXYZ()
				return math.deg(rz)
			end)
			return if ok and type(z) == "number" and z == z then z else 0
		end
		local sk = t.w.sprint
		local rh, lh = swingOf("Right Hip"), swingOf("Left Hip")
		p.ra[1] += swingOf("Right Shoulder") * SPRINT.arms * sk
		p.la[1] -= swingOf("Left Shoulder") * SPRINT.arms * sk
		p.rl[1] += rh * SPRINT.legs * sk
		p.ll[1] -= lh * SPRINT.legs * sk
		-- (a footfall: the legs pass each other; R6's hips are mirrored, so the right leg's
		-- forward swing less the left's is rh + lh)
		local stride = rh + lh
		t.stepAt += dt
		if t.sprinting and (stride > 0) ~= (t.stride > 0) and math.abs(stride - t.stride) > 4 and t.stepAt > 0.14 then
			t.stepAt = 0
			emit("footfall", model, if stride > 0 then "Left" else "Right")
		end
		t.stride = stride
	end
	-- (its start: the wind round the legs)
	if not t.sprinting and t.w.sprint > 0.6 then
		t.sprinting = true
		emit("start", model)
	elseif t.sprinting and t.w.sprint < 0.25 then
		t.sprinting = false
	end
	-- the weapon's stance, and the guard over it
    local swingWeight=if t.swing or t.windup then .14 else 1
    add(p, STANCES[kind], t.w.stance*swingWeight)
    if kind=="staff" or kind=="bow" then
        add(p,{root={0,0,breathe*.8,0},ra={breathe*2,0,0},la={-breathe*1.6,0,0}},t.w.stance*swingWeight)
    end
	add(p, GUARDS[if kind == "shield" or kind == "bow" then kind else "other"], t.w.guard)
	-- a heavy blow's wind-up: the swing's start, drawn deeper, low
	local w = t.windup
	if w then
		local e = (clock - w.at) / w.time
		if e >= 1.4 then
			t.windup = nil
		else
			local sw = SWINGS[w.style] or SWINGS.slash
			local amt = ease(math.clamp(e, 0, 1)) * (if e > 1 then math.max(0, 1 - (e - 1) / 0.4) else 1)
			add(p, sw.from, amt * 1.15)
			local wa = AIM.swing[w.style]
			aimAt(p, wa and wa[1], amt * 4)
			add(p, { root = { 8, 0, 0, 0.35 } }, amt)
		end
	end
	-- a blow: anticipation, the strike (fast), the follow-through and the recovery
	local s = t.swing
	if s then
		local e = (clock - s.at) / s.dur
		if e >= 1 then
			t.swing = nil
		else
			local sw = SWINGS[s.style] or SWINGS.slash
			-- (v-flash) snappier: drawn back past the start (anticipation), struck in a blink and
			-- carried past the end (follow-through), held, then let go
            local a=if s.style=="shot" then .33 elseif s.style=="spell" then .29 elseif s.fin then .26 else .16
            local b=if s.style=="shot" then .45 elseif s.style=="spell" then .54 elseif s.fin then .47 else .37
			local strike, weight
			if e < a then
				local k = e / a
				strike, weight = -0.18 * ease(k), ease(math.min(1, k * 1.6))
			elseif e < b then
				local k = (e - a) / (b - a)
				strike, weight = -0.18 + 1.28 * (1 - (1 - k) ^ 2), 1
			elseif e < 0.62 then
				strike, weight = 1.1 - 0.1 * ease((e - b) / (0.62 - b)), 1
			else
				strike, weight = 1, 1 - ease((e - 0.62) / 0.38)
			end
			-- (a backhand: the same arc the other way)
			if s.mirror then
				lerpPose(sw.to, sw.from, strike, weight * s.power, p)
			else
				lerpPose(sw.from, sw.to, strike, weight * s.power, p)
			end
			local sa = AIM.swing[s.style]
			if sa then
				local a0, a1 = sa[1], sa[2]
				if s.mirror then
					a0, a1 = a1, a0
				end
				aimAt(p, a0 + (a1 - a0) * strike, weight * 4)
			end
			if sw.spin then
				-- a spinning finisher: the whole body turns once through the strike
				p.root[2] += (if s.mirror then 1 else -1) * sw.spin * math.clamp(strike, 0, 1) * (if e < 0.62 then 1 else 1 - ease((e - 0.62) / 0.38))
			end
		end
	end
	-- a dodge: tucked and turned over once, the way it goes
	local d = t.dodge
	if d then
		local e = (clock - d.at) / d.dur
		if e >= 1 then
			t.dodge = nil
		else
			local tuck = math.sin(e * math.pi)
			local turn = ease(e) * 360
			add(p, { root = { 0, 0, 0, 1.2 * tuck }, neck = { 30, 0, 0 }, ra = { 110, -10, 0 }, la = { 110, -10, 0 }, rl = { 80, 0 }, ll = { 80, 0 } }, tuck)
			p.root[1] += turn * d.fwd
			p.root[3] += turn * d.side
		end
	end
	-- a blow taken: a jolt back
	local r = t.recoil
	if r then
		local e = (clock - r.at) / 0.32
		if e >= 1 then
			t.recoil = nil
		else
			add(p, RECOIL, math.sin(math.min(1, e * 2.2) * math.pi * 0.5) * (1 - e) * r.amount)
		end
	end
	-- a fist raised
	local v = t.victory
	if v then
		local e = (clock - v.at) / 1.8
		if e >= 1 then
			t.victory = nil
		else
			local vw = ease(math.min(1, e * 4)) * (1 - ease(math.max(0, (e - 0.75) / 0.25)))
			add(p, VICTORY, vw)
			aimAt(p, AIM.victory, vw * 4)
		end
	end
	return p
end

-- this frame's offsets onto the joints (C0 = built C0 * the turn)
local function apply(t: any, dt: number)
	refreshWrists(t)
	local p = PlayerAnim.poseOf(t, dt)
	local c0 = toC0(p)
	for name, m in t.motors do
		local off = c0[name]
		if off and m.Parent then
			m.C0 = t.base[name] * off
		end
	end
	t.applied = true
end

local function camPos(): Vector3?
	local ok, cam = pcall(function()
		return workspace.CurrentCamera
	end)
	return if ok and cam then cam.CFrame.Position else nil
end

local HELD = { "swing", "windup", "dodge", "recoil", "victory" }
function PlayerAnim.step(dt: number)
	clock += dt
	local eye = camPos()
	for model, t in tracked do
		if not model.Parent then
			tracked[model] = nil
			continue
		end
		if t.holdUntil and clock < t.holdUntil then
			-- (hit-stop: the pose holds where it is, and every move waits for it)
			for _, key in HELD do
				local mv = t[key]
				if mv then
					mv.at += dt
				end
			end
			continue
		end
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local dist = if eye and root then (root.Position - eye).Magnitude else 0
		if dist > FAR then
			-- (far away: back to as built, and left alone)
			if t.applied then
				for name, m in t.motors do
					m.C0 = t.base[name]
				end
				t.applied = false
			end
			continue
		end
		t.frame += 1
		if dist > NEAR and t.frame % 2 == 1 then
			continue
		end
		apply(t, if dist > NEAR then dt * 2 else dt)
	end
end
function PlayerAnim.clock(): number
	return clock
end

-- ── what the server says happened ────────────────────────────────────────────────
local function characterOf(userId: any): Model?
	if type(userId) ~= "number" then
		return nil
	end
	local ok, who = pcall(function()
		return game:GetService("Players"):GetPlayerByUserId(userId)
	end)
	local ch = ok and who and who.Character
	return if ch and ch:IsA("Model") then ch else nil
end
local function fight(t: any)
	t.combatUntil = clock + COMBAT_HOLD
end

-- a blow (fx "swing"): its style, the combo's step (odd steps backhand), a heavy one bigger
-- which blow of the chain this is: { style, mirror, power, fin, quick }
function PlayerAnim.comboStep(style: string, kind: string?, step: number?, heavy: boolean?): any
	local chain = (kind and KIND_COMBO[kind]) or COMBOS[style] or COMBOS.slash
	if heavy then
		local f = chain[4]
		return { style = f[1], mirror = f.mirror == true, power = 1.25, fin = true }
	end
	local i = ((math.max(1, math.floor(step or 1)) - 1) % 4) + 1
	local c = chain[i]
	return { style = c[1], mirror = c.mirror == true, power = c.power or 1, fin = c.fin == true, quick = c.quick == true }
end
function PlayerAnim.swing(model: Model, opts: any?)
	local t = PlayerAnim.attach(model)
	if not t then
		return
	end
	opts = opts or {}
	fight(t)
	t.windup = nil
	local c
	if opts.style then
		c = { style = opts.style, power = if opts.heavy then 1.25 else 1, fin = opts.heavy == true or opts.fin == true }
	else
		c = PlayerAnim.comboStep(styleOfModel(model), kindOfModel(model), tonumber(opts.combo), opts.heavy == true)
	end
	local style = c.style
	t.swing = {
		at = clock, style = style, power = c.power or 1, fin = c.fin, mirror = c.mirror == true,
		dur = if opts.dur then opts.dur elseif opts.heavy then 0.6 elseif c.fin then 0.5 elseif c.quick then 0.28 elseif style == "shot" or style == "spell" then 0.4 else 0.34,
	}
end
-- HIT-STOP (client/CombatFx.hitstop): the pose holds for `seconds`, then carries on
function PlayerAnim.hold(model: Model, seconds: number)
	local t = tracked[model]
	if t then
		t.holdUntil = math.max(t.holdUntil or 0, clock + math.clamp(seconds, 0, 0.3))
	end
end
-- a move cast from a slot: drawn in (the cast's time), then loosed (PlayerAnim.cast)
local CAST_SLOTS = { Q = "castQ", E = "castE", R = "castR", T = "castT", G = "castG" }
PlayerAnim.CAST_SLOTS = CAST_SLOTS
local abilitiesMod: any = nil
local function slotOf(d: any): string
	if type(d.slot) == "string" and CAST_SLOTS[d.slot] then
		return d.slot
	end
	if abilitiesMod == nil then
		abilitiesMod = false
		pcall(function()
			local RS = game:GetService("ReplicatedStorage")
			local m = RS:FindFirstChild("LifeSim")
			m = m and m:FindFirstChild("Hunter")
			m = m and m:FindFirstChild("Abilities")
			if m then
				abilitiesMod = require(m :: any)
			end
		end)
	end
	local ab = abilitiesMod and type(d.ability) == "string" and abilitiesMod.byId and abilitiesMod.byId[d.ability]
	return if ab and CAST_SLOTS[ab.slot] then ab.slot else "R"
end
PlayerAnim.slotOf = slotOf
function PlayerAnim.cast(model: Model, slot: string?, gather: number?)
	local t = PlayerAnim.attach(model)
	if not t then
		return
	end
	fight(t)
	local style = CAST_SLOTS[slot or "R"] or "castR"
	if gather and gather > 0 then
		t.windup = { at = clock, time = math.max(0.15, gather), style = style }
	else
		t.windup = nil
		t.swing = { at = clock, style = style, power = if slot == "G" then 1.2 else 1, fin = slot == "G" or slot == "R", mirror = false, dur = if slot == "G" then 0.75 elseif slot == "Q" then 0.36 else 0.5 }
	end
end
function PlayerAnim.windup(model: Model, time: number?)
	local t = PlayerAnim.attach(model)
	if t then
		fight(t)
		t.windup = { at = clock, time = math.max(0.15, time or 0.45), style = styleOfModel(model) }
	end
end
-- a roll the way it goes (dir in the world; forward rolls over, sideways cartwheels)
function PlayerAnim.dodge(model: Model, dir: Vector3?)
	local t = PlayerAnim.attach(model)
	if not t then
		return
	end
	fight(t)
	local fwd, side = 1, 0
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if dir and dir.Magnitude > 0.1 and root then
		local l = root.CFrame:VectorToObjectSpace(dir.Unit)
		fwd, side = -l.Z, l.X
		local n = math.max(math.abs(fwd), math.abs(side), 1e-3)
		fwd, side = fwd / n, side / n
	end
	t.dodge = { at = clock, dur = 0.42, fwd = fwd, side = side }
	emit("dodge", model, dir)
end
function PlayerAnim.recoil(model: Model, amount: number?)
	local t = PlayerAnim.attach(model)
	if t then
		fight(t)
		t.recoil = { at = clock, amount = math.clamp(amount or 1, 0.3, 1.5) }
	end
end
function PlayerAnim.victory(model: Model?)
	local t = model and PlayerAnim.attach(model)
	if t then
		t.combatUntil = 0
		t.victory = { at = clock }
	end
end
function PlayerAnim.lockOn(on: boolean)
	myLock = on == true
end
function PlayerAnim.setLocal(model: Model?)
	localModel = model
end

local function v3(t: any): Vector3?
	return if type(t) == "table" then Vector3.new(tonumber(t[1] or t.x) or 0, tonumber(t[2] or t.y) or 0, tonumber(t[3] or t.z) or 0) else nil
end
-- every message from the live server (client/HunterLive hands it over)
function PlayerAnim.on(d: any)
	if type(d) ~= "table" then
		return
	end
	local fx = d.fx
    if d.staged then return end
	if fx=="drawBlade" or fx == "swing" or fx == "plunge" then
		local ch = characterOf(d.player)
		if ch then
			PlayerAnim.swing(ch, { dur=d.duration, combo = d.combo, heavy = d.heavy == true or fx == "plunge", style = if fx == "plunge" then "slam" else nil })
		end
	elseif fx == "windup" then
		local ch = characterOf(d.player)
		if ch then
			PlayerAnim.windup(ch, tonumber(d.time))
		end
	elseif fx == "dodge" then
		local ch = characterOf(d.player)
		if ch then
			PlayerAnim.dodge(ch, v3(d.dir))
		end
	elseif fx == "hit" or (fx == "dmg" and d.kind == "player") then
		local ch = characterOf(d.player)
		if ch then
			PlayerAnim.recoil(ch, if fx == "hit" then 1 else 0.7)
		end
	elseif fx == "abilityCast" or fx == "ability" then
		local ch = characterOf(d.player or d.caster)
		if ch then
			-- (a cast with a wind-up draws in for its time; the move itself looses it)
			local gather = if fx == "abilityCast" then tonumber(d.cast) else nil
			PlayerAnim.cast(ch, slotOf(d), if fx == "abilityCast" then math.max(0.2, gather or 0.3) else nil)
		end
	elseif fx == "block" or fx == "parry" then
		local ch = characterOf(d.player or d.caster)
		local t = ch and PlayerAnim.attach(ch)
		if t then
			fight(t)
		end
	elseif fx == "roomClear" or (fx == "duelEnd" and d.won) then
		PlayerAnim.victory(localModel)
	end
	-- (a dungeon cleared, a duel won)
	if type(d.dungeon) == "table" and d.dungeon.state == "cleared" then
		local t = localModel and tracked[localModel]
		if t and not t.victory and (t.lastCleared or 0) < clock - 10 then
			t.lastCleared = clock
			PlayerAnim.victory(localModel)
		end
	end
	if type(d.arena) == "table" and d.arena.state == "won" then
		PlayerAnim.victory(localModel)
	end
end

-- ── on the live client ──────────────────────────────────────────────────────────
local started = false
function PlayerAnim.start()
	if started then
		return
	end
	started = true
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local me = Players.LocalPlayer
	local function watch(p: Player)
		local function onChar(ch: Model)
			task.defer(function()
				if ch:WaitForChild("Humanoid", 5) then
					PlayerAnim.attach(ch)
					if p == me then
						localModel = ch
					end
				end
			end)
		end
		if p.Character then
			onChar(p.Character)
		end
		p.CharacterAdded:Connect(onChar)
		p.CharacterRemoving:Connect(function(ch)
			PlayerAnim.release(ch)
		end)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	-- (after the Animator has posed this frame's bodies, before they're drawn)
	RunService.RenderStepped:Connect(function(dt)
		PlayerAnim.step(math.min(dt, 0.1))
	end)
end

return PlayerAnim
