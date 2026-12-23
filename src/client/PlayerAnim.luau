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

-- every Hunter's walk, run, jump and the rest are posed here in code (client/Locomotion). Off:
-- client/HunterLive plays the old R6 animation assets on your own character instead, and this
-- only adds the fight on top
PlayerAnim.PROCEDURAL = true
-- (quick anims) your own blows and your own run start on the input, this frame, never on the
-- server's answer: PlayerAnim.predictSwing (client/HunterLive calls it as the attack is sent)
-- and the stride led by the Humanoid's MoveDirection. Off: everything waits for the server again.
PlayerAnim.PREDICT = true

local JOINTS = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
PlayerAnim.JOINTS = JOINTS
-- (v-models) a weapon that stands up out of the fist has a wrist (Hunter/WeaponModels): turned so
-- the weapon points where the blow goes, whatever the arm is doing
local WRISTS = { "Right Wrist", "Left Wrist" }
PlayerAnim.WRISTS = WRISTS
local FAR, NEAR = 140, 60
local COMBAT_HOLD = 5 -- seconds a fight's stance holds after the last blow

-- the stance each weapon family fights in (Hunter/WeaponGrips.FAMILIES[f].stance; this copy is
-- what a rig with no ReplicatedStorage reads, and tests/weapon_grip_check keeps the two the same)
PlayerAnim.KINDS = {
	sword = "blade", katana = "blade", odachi = "twohand", twinswords = "dual", greatsword = "twohand", cleaver = "heavy", scythe = "twohand",
	spear = "spear", trident = "spear", axe = "heavy", axes = "dual", greataxe = "twohand", warhammer = "twohand", gauntlets = "fists", falchion = "blade",
	shield = "shield", buckler = "shield", towershield = "shield", mace = "heavy", hammer = "twohand", flail = "heavy", halberd = "spear", glaive = "spear",
	lance = "lance", warpick = "heavy", bardiche = "spear", spikeshield = "shield", roundshield = "shield", warclub = "heavy", shieldspear = "shield",
	dagger = "dagger", daggers = "dagger", rapier = "blade", sai = "dagger", katar = "fists", claws = "fists", whip = "blade", chainblade = "blade",
	kusarigama = "dual", tanto = "dagger", karambit = "dagger", hookswords = "dual", sickles = "dual", shuriken = "thrown", tonfa = "dual",
	bow = "bow", longbow = "bow", crossbow = "wand", arbalest = "wand", javelin = "spear", kunai = "thrown", chakram = "dual", recurve = "bow",
	compound = "bow", handbows = "dual", sling = "thrown", boomerang = "thrown", throwingaxes = "thrown", blowgun = "wand", bolas = "thrown",
	staff = "staff", wand = "wand", orb = "focus", crystal = "focus", tome = "focus", codex = "focus", tablet = "focus", warfan = "wand",
	spellblade = "blade", twinorbs = "focus", prism = "focus", hourglass = "focus", quill = "wand", runegauntlet = "fists", runestones = "focus",
	censer = "focus", thurible = "focus", bell = "focus", rod = "staff", scepter = "wand", crescent = "staff", lotus = "staff", sundisc = "focus",
	beads = "focus", vessel = "focus", dewwand = "wand", harp = "focus", featherfan = "wand", mirror = "focus", parasol = "blade",
}
PlayerAnim.STANCE_KINDS = { "blade", "twohand", "dual", "spear", "lance", "heavy", "dagger", "bow", "staff", "wand", "focus", "shield", "fists", "thrown" }
-- (v-grips) Hunter/WeaponGrips, when the game has it (ReplicatedStorage.LifeSim.Hunter): which
-- chain a family swings, which hands hold it; tests hand it over with PlayerAnim.useGrips
local gripsMod: any = nil
function PlayerAnim.useGrips(mod: any)
	gripsMod = mod
end
local function grips(): any?
	if gripsMod == nil then
		gripsMod = false
		pcall(function()
			local RS = game:GetService("ReplicatedStorage")
			local m = RS:FindFirstChild("LifeSim")
			m = m and m:FindFirstChild("Hunter")
			m = m and m:FindFirstChild("WeaponGrips")
			if m then
				gripsMod = require(m :: any)
			end
		end)
	end
	return if gripsMod then gripsMod else nil
end
PlayerAnim.grips = grips
-- (how the body under the fight moves: client/Locomotion; tests hand it over with useLocomotion)
local locoMod: any = nil
function PlayerAnim.useLocomotion(mod: any)
	locoMod = mod
end
local function loco(): any
	if not locoMod then
		locoMod = require((script.Parent :: any).Locomotion)
	end
	return locoMod
end
PlayerAnim.locomotion = loco
function PlayerAnim.kindOf(family: string?): string
	if family == nil or family == "" then
		return "fists"
	end
	local g = grips()
	local e = g and g.FAMILIES[family]
	if e and PlayerAnim.STANCES and PlayerAnim.STANCES[e.stance] then
		return e.stance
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
	-- (v-grips) a lance couched low at the hip, its point level ahead; a mace or an axe raised in
	-- one hand; daggers low and close; a wand pointed; a focus held up in front; a knife cocked
	lance = { root = { 6, 26, 0, 0.02 }, neck = { 0, -24, 0 }, ra = { 18, 4, 0 }, la = { 44, -14, 0 }, rl = { -14, 6 }, ll = { 16, 6 } },
	heavy = { root = { 8, -16, 0, 0.02 }, neck = { 0, 14, 0 }, ra = { 62, 14, 0 }, la = { 22, 18, 0 }, rl = { 10, 5 }, ll = { -8, 5 } },
	dagger = { root = { 14, -10, 0, 0.12 }, neck = { -6, 8, 0 }, ra = { 34, 14, 0 }, la = { 40, 12, 0 }, rl = { 14, 8 }, ll = { -12, 8 } },
	wand = { root = { 2, -14, 0, 0 }, neck = { 0, 12, 0 }, ra = { 64, 6, 0 }, la = { 14, 16, 0 }, rl = { 6, 4 }, ll = { -6, 4 } },
	focus = { root = { 2, 8, 0, 0 }, neck = { -2, -6, 0 }, ra = { 56, 16, 0 }, la = { 34, -8, 0 }, rl = { -4, 4 }, ll = { 6, 4 } },
	thrown = { root = { 6, 22, 0, 0 }, neck = { 0, -18, 0 }, ra = { -18, 22, 0 }, la = { 52, -10, 0 }, rl = { -12, 6 }, ll = { 14, 6 } },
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
-- (v-grips) the blows each family's own chain needs: a big two-handed cleave, an overhead chop,
-- a quick stab (and one with the left hand, for a pair), a spell bolt flung from the weapon's
-- tip, and a healer's light bonk
SWINGS.cleave = { from = { root = { -12, 26, 0, -0.04 }, neck = { -10, -10, 0 }, ra = { 168, 22, 0 }, la = { 160, 4, 0 } }, to = { root = { 22, -24, 0, 0.14 }, neck = { 8, 10, 0 }, ra = { 44, -34, 0 }, la = { 46, -22, 0 }, rl = { 14, 0 }, ll = { -16, 0 } } }
SWINGS.chop = { from = { root = { -8, 22, 0 }, neck = { -8, -8, 0 }, ra = { 172, 24, 0 }, la = { 30, 12, 0 } }, to = { root = { 18, -16, 0, 0.08 }, neck = { 6, 8, 0 }, ra = { 34, -18, 0 }, la = { -8, 20, 0 } } }
SWINGS.stab = { from = { root = { -2, 18, 0, 0, -0.1 }, ra = { 18, 12, 0 }, la = { 34, 10, 0 } }, to = { root = { 10, -18, 0, 0.05, 0.35 }, ra = { 90, -6, 0 }, la = { 22, 16, 0 }, rl = { -10, 0 }, ll = { 12, 0 } } }
SWINGS.stabL = { from = { root = { -2, -18, 0, 0, -0.1 }, ra = { 34, 10, 0 }, la = { 18, 12, 0 } }, to = { root = { 10, 18, 0, 0.05, 0.35 }, ra = { 22, 16, 0 }, la = { 90, -6, 0 }, rl = { 12, 0 }, ll = { -10, 0 } } }
SWINGS.bolt = { from = { root = { -4, 16, 0 }, ra = { 52, 26, 0 }, la = { 30, 10, 0 } }, to = { root = { 6, -10, 0, 0.02, 0.15 }, neck = { -2, 6, 0 }, ra = { 94, -4, 0 }, la = { 18, 16, 0 } } }
SWINGS.bonk = { from = { root = { -6, 12, 0 }, ra = { 140, 14, 0 }, la = { 26, 10, 0 } }, to = { root = { 12, -8, 0, 0.06 }, ra = { 62, -8, 0 }, la = { 20, 14, 0 } } }
SWINGS.lunge = { from = { root = { -6, 26, 0, 0, -0.25 }, ra = { 12, 6, 0 }, la = { 40, -12, 0 }, rl = { -10, 0 }, ll = { 10, 0 } }, to = { root = { 20, 22, 0, 0.16, 1.1 }, neck = { -8, -20, 0 }, ra = { 40, 2, 0 }, la = { 60, -16, 0 }, rl = { -34, 0 }, ll = { 30, 0 } } }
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
-- (v-grips) EACH FAMILY'S OWN M1 CHAIN (Hunter/WeaponGrips m1): swords slash, spears thrust and
-- sweep, lances drive in, maces and hammers come down overhead, daggers stab fast, axes chop,
-- staffs and wands fling a bolt from the tip, bows loose, fists punch, healers bonk and mend
local CHAINS = {
	slash = COMBOS.slash,
	cleave = { { "cleave" }, { "sweep", mirror = true, power = 1.05 }, { "rising" }, { "slam", fin = true } },
	chop = { { "chop" }, { "sweep", mirror = true }, { "chop", quick = true }, { "slam", fin = true } },
	smash = { { "smash" }, { "slash", mirror = true }, { "smash", power = 1.1 }, { "slam", fin = true } },
	thrust = { { "thrust" }, { "thrust", quick = true }, { "sweep" }, { "pierce", fin = true } },
	lance = { { "thrust" }, { "thrust", quick = true }, { "thrust", power = 1.1 }, { "lunge", fin = true } },
	polearm = { { "sweep" }, { "sweep", mirror = true }, { "thrust" }, { "overhead", fin = true } },
	stab = { { "stab" }, { "stab", quick = true }, { "slash", mirror = true }, { "pierce", fin = true } },
	dual = KIND_COMBO.dual,
	punch = COMBOS.punch,
	lash = COMBOS.lash,
	bash = COMBOS.bash,
	shot = COMBOS.shot,
	throw = COMBOS.throw,
	cast = { { "bolt" }, { "bolt", quick = true }, { "bolt" }, { "overhead", fin = true } },
	gust = COMBOS.gust,
	heal = { { "bonk" }, { "heal" }, { "bonk", quick = true }, { "overhead", fin = true } },
}
-- (a pair of knives stabs hand after hand)
CHAINS.stabPair = { { "stab" }, { "stabL" }, { "stab", quick = true }, { "cross", fin = true } }
CHAINS.crossbow = { { "bolt" }, { "bolt", quick = true }, { "bolt", quick = true }, { "bolt", fin = true, power = 1.2 } }
CHAINS.castStaff = { { "spell" }, { "bolt", quick = true }, { "spell" }, { "overhead", fin = true } }
PlayerAnim.CHAINS = CHAINS
-- the chain a family swings (Hunter/WeaponGrips m1, or the stance's own without it)
local M1_OF_KIND = { blade = "slash", twohand = "cleave", dual = "dual", spear = "thrust", lance = "lance", heavy = "smash", dagger = "stab", bow = "shot", staff = "cast", wand = "cast", focus = "cast", shield = "bash", fists = "punch", thrown = "throw" }
PlayerAnim.M1_OF_KIND = M1_OF_KIND
function PlayerAnim.chainOf(family: string?): ({ any }, string)
	local g = grips()
	local e = g and family and g.FAMILIES[family]
	local m1 = if e then e.m1 else M1_OF_KIND[PlayerAnim.kindOf(family)] or "slash"
	if m1 == "stab" and e and e.hold == "dual" then
		return CHAINS.stabPair, m1
	end
	-- (a crossbow is aimed and loosed from the shoulder, not drawn like a bow)
	if m1 == "shot" and e and e.hold ~= "bow" and e.stance ~= "thrown" then
		return CHAINS.crossbow, m1
	end
	-- (a staff is pointed with both arms out; a wand or an orb flicks from one hand)
	if m1 == "cast" and e and e.stance == "staff" then
		return CHAINS.castStaff, m1
	end
	return CHAINS[m1] or CHAINS.slash, m1
end

-- (v-models) WHERE THE WEAPON POINTS: the angle of a wristed weapon's tip above level ahead, in
-- degrees, the body's own (the wrist makes up whatever the arm and the lean add). In a stance, by
-- kind; in a blow, from its start to its end (a backhand the other way). A spear stays level
-- through its thrust and its sweep; a mace or an axe goes up over the head, then down; a staff
-- comes down to point at the foe for a spell and goes up high for a heal.
local AIM = {
	stance = { blade = 50, twohand = 40, dual = 30, spear = 4, staff = 80, lance = 6, heavy = 68, dagger = 8, wand = 8, thrown = 60, shield = 45, bow = 86 },
	swing = {
		slash = { 115, 5 }, smash = { 125, -25 }, thrust = { 8, 0 }, sweep = { 2, 2 }, pierce = { 10, -4 },
		rising = { -110, 120 }, spin = { 12, 12 }, slam = { 135, -35 }, overhead = { 110, 30 },
		spell = { 95, 28 }, gust = { 60, 18 }, heal = { 82, 100 }, throw = { 40, 6 }, lash = { 115, 0 },
		castQ = { 90, 22 }, castE = { 40, 10 }, castR = { 60, 16 }, castT = { 100, 96 }, castG = { 70, 104 },
		cleave = { 120, -20 }, chop = { 120, -30 }, stab = { 18, 0 }, stabL = { 18, 0 }, bolt = { 50, 4 }, bonk = { 105, 15 },
		lunge = { 6, 0 }, cross = { 90, 10 }, hook = { 30, 10 }, punch = { 20, 5 }, uppercut = { -10, 90 }, bash = { 40, 20 }, shot = { 86, 84 },
	},
	victory = 96,
}
PlayerAnim.AIM = AIM
-- (v-grips) and which way across: degrees out to the weapon's own side (+), or in across the
-- body (-), the body's own; a blow from its start to its end
local AIM_YAW = {
	stance = { blade = -12, twohand = -18, dual = 18, spear = -6, lance = -4, heavy = 0, dagger = 6, wand = -4, thrown = 0, shield = -6, staff = 0 },
	swing = {
		slash = { 25, -40 }, sweep = { 75, -70 }, rising = { 20, 10 }, cleave = { 25, -35 }, chop = { 15, -15 },
		smash = { 5, -5 }, slam = { 0, 0 }, cross = { 45, -45 }, spin = { 0, 0 }, lash = { 30, -30 }, gust = { 40, -40 },
		thrust = { 0, -2 }, pierce = { 0, 0 }, lunge = { 0, 0 }, stab = { 6, 0 }, stabL = { 6, 0 }, bolt = { 6, 0 },
		bonk = { 10, -10 }, overhead = { 0, 0 }, punch = { 0, 0 }, hook = { 40, -40 }, uppercut = { 0, 0 }, bash = { 10, 0 },
	},
}
PlayerAnim.AIM_YAW = AIM_YAW
-- acc's aim += target, weighted (a blow's weighs more than the stance under it)
local function aimInto(a: any, target: number, w: number, yaw: number?)
	a[1] += target * w
	a[2] += w
	a[3] = (a[3] or 0) + (yaw or 0) * w
end
local function aimAt(acc: any, target: number?, w: number, yaw: number?)
	if target and w > 0 then
		aimInto(acc.aim, target, w, yaw)
		-- (v-grips) the left hand's weapon (a pair's second blade) takes the same aim
		if acc.aimL then
			aimInto(acc.aimL, target, w, yaw)
		end
	end
end
-- (v-grips) which hand a blow is struck with, for a pair: the other blade holds its guard
local SWING_HANDS = { shot = "left", stabL = "left", cross = "both", spin = "both", overhead = "both", spell = "both", heal = "both", castR = "both", castT = "both", castG = "both" }
PlayerAnim.SWING_HANDS = SWING_HANDS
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
-- what the body tells the effects (client/RunFx sets start, footfall and dodge; client/MoveFx
-- the rest): start(model) a sprint begins; footfall(model, side); dodge(model, dir, kind) and
-- dash(model, dir, kind) a roll, a dash, an air dash or a slide begins; land(model, power, hard);
-- jump(model); knockdown(model); ultimate(model) an ultimate is loosed
PlayerAnim.events = {} :: { [string]: any }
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
	return { root = { 0, 0, 0, 0, 0 }, neck = { 0, 0, 0 }, ra = { 0, 0, 0 }, la = { 0, 0, 0 }, rl = { 0, 0 }, ll = { 0, 0 }, aim = { 0, 0, 0 }, aimL = { 0, 0, 0 } }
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

-- ── (v-grips) THE WRIST, AIMED: the weapon pointed where the blow goes ─────────────────
-- A pose's aim is a pitch (degrees above level ahead: 90 straight up, past 90 back over the
-- head) and a yaw (degrees out to the weapon's own side, less than 0 across the body), in the
-- body's own space. Each frame the wrist turns the weapon's line (GripAxis, measured when it
-- was built) onto that direction, whatever the arm is doing, then rolls it so a blow leads with
-- the edge; a two-handed weapon's other hand is reached onto it (GripSupport).
local function dirOf(pitch: number, yaw: number, side: number): Vector3
	local p, y = math.rad(pitch), math.rad(yaw)
	local d = Vector3.new(0, math.sin(p), -math.cos(p)) * math.cos(y) + Vector3.new(side * math.sin(y), 0, 0)
	return if d.Magnitude > 1e-4 then d.Unit else Vector3.new(0, 0, -1)
end
PlayerAnim.dirOf = dirOf
-- the least turn that takes direction a onto b
local function turnTo(a: Vector3, b: Vector3): CFrame
	local c = a:Cross(b)
	local dot = a:Dot(b)
	if c.Magnitude < 1e-5 then
		if dot > 0 then
			return CFrame.new()
		end
		local ref = if math.abs(a.X) < 0.9 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
		return CFrame.fromAxisAngle(a:Cross(ref).Unit, math.pi)
	end
	return CFrame.fromAxisAngle(c.Unit, math.atan2(c.Magnitude, dot))
end
PlayerAnim.turnTo = turnTo
-- the angle about `d` from u to v (both taken across d)
local function rollAbout(d: Vector3, u: Vector3, v: Vector3): number?
	local a = u - d * u:Dot(d)
	local b = v - d * v:Dot(d)
	if a.Magnitude < 0.2 or b.Magnitude < 0.2 then
		return nil
	end
	return math.atan2(d:Dot(a:Cross(b)), a:Dot(b))
end
local function transformOf(m: any): CFrame
	local ok, tr = pcall(function()
		return m.Transform
	end)
	return if ok and typeof(tr) == "CFrame" then tr else CFrame.new()
end
-- the wrist's turn for this frame (nil: as built)
local function aimWrist(t: any, p: any, side: string, arm: CFrame, c0: { [string]: CFrame }, torso: CFrame?): CFrame?
	local name = side .. " Wrist"
	local w = t.motors[name]
	local a = if side == "Left" and p.aimL then p.aimL else p.aim
	if not (w and t.base[name] and a and a[2] > 0.001) then
		return nil
	end
	local wrist = w.Part1
	local axis = wrist and wrist:GetAttribute("GripAxis")
	if typeof(axis) ~= "Vector3" or wrist:GetAttribute("GripAims") == false or w.Enabled == false then
		return nil
	end
	local sgn = if side == "Right" then 1 else -1
	local weight = math.min(1, a[2])
	local d = dirOf(a[1] / a[2], (a[3] or 0) / a[2], sgn)
	if p.guard == side and torso then
		d = torso.Rotation * d
	end
	local m = (arm * t.base[name]).Rotation
	local c1 = w.C1.Rotation:Inverse()
	local ax = c1 * axis
	local want = m:Inverse() * d
	local q = turnTo(ax, want)
	-- (a blow leads with the edge: a two-edged blade's flat across the swing, a one-edged
	-- weapon's edge the way it goes)
	local mo = p.motion
	local mine = p.motionHand == nil or p.motionHand == "both" or (p.motionHand == "left") == (side == "Left")
	if mine and mo and mo.Magnitude > 0.05 and (p.motionW or 0) > 0.01 then
		local mv = m:Inverse() * Vector3.new(mo.X * sgn, mo.Y, mo.Z)
		local flat, edge = wrist:GetAttribute("GripFlat"), wrist:GetAttribute("GripEdge")
		local ang: number? = nil
		if wrist:GetAttribute("GripOneEdge") == true and typeof(edge) == "Vector3" then
			ang = rollAbout(want, q * (c1 * edge), mv)
		elseif typeof(flat) == "Vector3" then
			local n = want:Cross(mv)
			local f = q * (c1 * flat)
			if n.Magnitude > 0.05 then
				if f:Dot(n) < 0 then
					n = -n
				end
				ang = rollAbout(want, f, n)
			end
		end
		if ang then
			q = CFrame.fromAxisAngle(want, ang * math.min(1, p.motionW)) * q
		end
	end
	return CFrame.new():Lerp(q, weight)
end
-- the left arm reached onto a two-handed weapon's handle (from its wrist, at GripSupport along
-- its line): the arm's own pose turned the least way that puts its end on the line, as near the
-- support as an arm's length lets it be
local ARM_END = Vector3.new(0, -1, 0)
local function reachLeft(t: any, p: any, torso: CFrame, rightWrist: CFrame?, c0: { [string]: CFrame }, weight: number)
	local w = t.motors["Right Wrist"]
	local sh = t.motors["Left Shoulder"]
	local wrist = w and w.Part1
	local sup = wrist and wrist:GetAttribute("GripSupport")
	local axis = wrist and wrist:GetAttribute("GripAxis")
	if not (rightWrist and sh and t.base["Left Shoulder"] and typeof(sup) == "Vector3" and typeof(axis) == "Vector3") or weight < 0.01 or w.Enabled == false then
		return
	end
	local at = rightWrist.Position
	local line = rightWrist:VectorToWorldSpace(axis)
	local s0 = sup:Dot(axis)
	local j = torso * t.base["Left Shoulder"]
	local tr = transformOf(sh) * sh.C1:Inverse()
	local e1 = c0["Left Shoulder"] * tr * ARM_END
	local len = e1.Magnitude
	local rel = at - j.Position
	local b = line:Dot(rel)
	local disc = b * b - (rel:Dot(rel) - len * len)
	local s = -b
	if disc >= 0 then
		local r = math.sqrt(disc)
		local s1, s2 = -b - r, -b + r
		s = if math.abs(s1 - s0) < math.abs(s2 - s0) then s1 else s2
	end
	local target = j:PointToObjectSpace(at + line * s)
	if target.Magnitude < 1e-3 or len < 1e-3 then
		return
	end
	local r = turnTo(e1.Unit, target.Unit)
	c0["Left Shoulder"] = CFrame.new():Lerp(r, weight) * c0["Left Shoulder"]
end
-- a two-handed weapon's right hand brought in toward the middle (R6's arms hang a shoulder's
-- width apart: two hands on one handle need both drawn in), when the arm is out in front
local function pullRight(t: any, torso: CFrame, c0: { [string]: CFrame }, weight: number)
	local w = t.motors["Right Wrist"]
	local sh = t.motors["Right Shoulder"]
	local wrist = w and w.Part1
	local sup = wrist and wrist:GetAttribute("GripSupport")
	if not (sh and t.base["Right Shoulder"] and typeof(sup) == "Vector3") or weight < 0.01 or w.Enabled == false then
		return
	end
	local j = torso * t.base["Right Shoulder"]
	local e1 = c0["Right Shoulder"] * transformOf(sh) * sh.C1:Inverse() * ARM_END
	local endT = torso:PointToObjectSpace(j * e1)
	local pivotT = torso:PointToObjectSpace(j.Position)
	-- (out in front, or raised over the head)
	local k = math.max(math.clamp((-endT.Z - 0.5) / 0.5, 0, 1), math.clamp((endT.Y - 0.9) / 0.6, 0, 1)) * weight
	local axis = wrist:GetAttribute("GripAxis")
	local toX = if typeof(axis) == "Vector3" and sup:Dot(axis) > 0 then 0.4 else 0.25
	if k < 0.01 or endT.X <= toX then
		return
	end
	local want = Vector3.new(toX, endT.Y, endT.Z)
	want = pivotT + (want - pivotT).Unit * (endT - pivotT).Magnitude
	local target = j:PointToObjectSpace(torso:PointToWorldSpace(want))
	local r = turnTo(e1.Unit, target.Unit)
	c0["Right Shoulder"] = CFrame.new():Lerp(r, k) * c0["Right Shoulder"]
end
-- every joint's offset this frame (C0 = built C0 * offset): the pose's turns, the wrists aimed
-- and a two-handed weapon's other hand on it (tools/avatar renders the same)
function PlayerAnim.offsets(t: any, p: any): { [string]: CFrame }
	local c0 = toC0(p)
	local rj = t.motors.RootJoint
	if not (rj and t.base.RootJoint and (t.motors["Right Wrist"] or t.motors["Left Wrist"])) then
		return c0
	end
	local torso = t.base.RootJoint * c0.RootJoint * transformOf(rj) * rj.C1:Inverse()
	local function armOf(side: string): CFrame?
		local name = side .. " Shoulder"
		local sh = t.motors[name]
		if not (sh and t.base[name]) then
			return nil
		end
		return torso * t.base[name] * c0[name] * transformOf(sh) * sh.C1:Inverse()
	end
	local rightWrist: CFrame? = nil
	local a = p.aim
	if a and a[2] > 0.001 then
		pullRight(t, torso, c0, math.min(1, a[2]))
	end
	local ra = armOf("Right")
	if ra then
		local q = aimWrist(t, p, "Right", ra, c0, torso)
		c0["Right Wrist"] = q or CFrame.new()
		local w = t.motors["Right Wrist"]
		if w and t.base["Right Wrist"] then
			rightWrist = ra * t.base["Right Wrist"] * c0["Right Wrist"] * w.C1:Inverse()
		end
	end
	if a and a[2] > 0.001 then
		reachLeft(t, p, torso, rightWrist, c0, math.min(1, a[2]) * (p.twoHand or 1))
	end
	local la = armOf("Left")
	if la then
		c0["Left Wrist"] = aimWrist(t, p, "Left", la, c0, torso) or CFrame.new()
	end
	return c0
end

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
	-- (v-grips) the same weapon put on again is new joints too
	local r, l = t.model:FindFirstChild("WeaponWristRight"), t.model:FindFirstChild("WeaponWristLeft")
	if key == t.weapon and r == t.wristR and l == t.wristL then
		return
	end
	t.weapon, t.wristR, t.wristL = key, r, l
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
		model = model, motors = ms, base = base, weapon = model:GetAttribute("WeaponBase"), phase = math.random() * 10, w = { stance = 0, guard = 0, lean = 0, sprint = 0, blow = 0, upper = 0 }, sprinting = false, stride = 0, stepAt = 0,
		combatUntil = 0, swing = nil, windup = nil, victory = nil, applied = false, frame = 0,
		loco = loco().new(math.random() * 10), sense = {},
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
	-- (v-grips) the first blow of the family's own chain
	local fam = model:GetAttribute("WeaponFamily")
	if type(fam) == "string" and grips() and grips().FAMILIES[fam] then
		local chain = PlayerAnim.chainOf(fam)
		return chain[1][1]
	end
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

-- (v-grips) ONE BLOW INTO A POSE: its arc from start to end (`strike` 0 to 1, past either for the
-- wind-back and the follow-through; a backhand the other way), the weapon aimed along it (the
-- other blade of a pair holds its guard, turned with the chest, unless the blow is its own), and,
-- while it strikes, the
-- way it travels (so the edge leads)
function PlayerAnim.blowInto(p: any, kind: string, style: string, mirror: boolean?, power: number?, strike: number, weight: number, striking: boolean?)
	local sw = SWINGS[style] or SWINGS.slash
	if mirror then
		lerpPose(sw.to, sw.from, strike, weight * (power or 1), p)
	else
		lerpPose(sw.from, sw.to, strike, weight * (power or 1), p)
	end
	local sa = AIM.swing[style]
	if not sa then
		return
	end
	local a0, a1 = sa[1], sa[2]
	local ya = AIM_YAW.swing[style] or { 0, 0 }
	local y0, y1 = ya[1], ya[2]
	if mirror then
		a0, a1 = a1, a0
		y0, y1 = y1, y0
	end
	local pitch, yaw = a0 + (a1 - a0) * strike, y0 + (y1 - y0) * strike
	local hands = SWING_HANDS[style] or "right"
	if hands ~= "left" then
		aimInto(p.aim, pitch, weight * 4, yaw)
	end
	if hands ~= "right" then
		aimInto(p.aimL, pitch, weight * 4, yaw)
	end
	-- (the hand not striking holds its guard, turned with the chest)
	local guard = AIM.stance[kind]
	if guard and hands ~= "both" then
		aimInto(if hands == "left" then p.aim else p.aimL, guard, weight, AIM_YAW.stance[kind])
		p.guard = if hands == "left" then "Right" else "Left"
	end
	if striking then
		p.motion = dirOf(a1, y1, 1) - dirOf(a0, y0, 1)
		p.motionW = weight
		p.motionHand = hands
	end
end
-- a blow of a family's chain held at its start ("from") or its end ("to"), the way the game
-- shows it at full strength (tools/avatar renders these; tests/weapon_grip_check measures them)
function PlayerAnim.blowPose(family: string?, step: number, phase: string, heavy: boolean?): (any, any)
	local kind = PlayerAnim.kindOf(family)
	local c = PlayerAnim.comboStep("slash", kind, step, heavy, family)
	local p = blank()
	add(p, STANCES[kind], 0.14)
	PlayerAnim.blowInto(p, kind, c.style, c.mirror, c.power, if phase == "from" then 0 else 1, 1, phase == "to")
	return p, c
end
-- the fight stance of a family, aimed (the same)
function PlayerAnim.stancePose(family: string?): any
	local kind = PlayerAnim.kindOf(family)
	local p = blank()
	add(p, STANCES[kind], 1)
	aimAt(p, AIM.stance[kind], 1, AIM_YAW.stance[kind])
	return p
end

-- one joint's swing this frame, from the Animator (degrees; 0 where there's none)
local function swingOf(t: any, name: string): number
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
-- how the body is moving this frame, on its own terms (tests: t.sim = { fwd, side, vy, yaw,
-- grounded }, or t.speedOverride for a run straight ahead)
local function sense(t: any, root: BasePart?): any
	local s = t.sense
	s.fwd, s.side, s.vy, s.yaw, s.grounded = 0, 0, 0, 0, true
	local sim = t.sim
	if sim then
		s.fwd, s.side, s.vy, s.yaw = sim.fwd or 0, sim.side or 0, sim.vy or 0, sim.yaw or 0
		s.grounded = sim.grounded ~= false
		return s
	end
	if t.speedOverride then
		s.fwd = t.speedOverride
	elseif root then
		pcall(function()
			local cf = root.CFrame
			local v = root.AssemblyLinearVelocity
			local l = cf:VectorToObjectSpace(v)
			s.fwd, s.side, s.vy = -l.Z, l.X, v.Y
			local look = cf.LookVector
			s.yaw = math.atan2(-look.X, -look.Z)
		end)
	end
	local hum = t.hum
	if hum == nil then
		hum = t.model:FindFirstChildOfClass("Humanoid") or false
		t.hum = hum
	end
	if hum then
		pcall(function()
			s.grounded = hum.FloorMaterial ~= Enum.Material.Air
		end)
		-- (quick anims) your own Hunter runs from the key, not from the body catching up: the
		-- stride starts the frame the stick moves, at the speed the Humanoid is about to reach
		if PlayerAnim.PREDICT and t.model == localModel and root and s.grounded and not t.speedOverride then
			pcall(function()
				local md = hum.MoveDirection
				if md.Magnitude > 0.05 then
					local want = root.CFrame:VectorToObjectSpace(md * hum.WalkSpeed)
					local wf, ws = -want.Z, want.X
					if wf * wf + ws * ws > s.fwd * s.fwd + s.side * s.side then
						s.fwd, s.side = wf, ws
					end
					s.led = true
				end
			end)
		end
	end
	return s
end

-- pose += a stance, split: the arms and the head take `upper` of it, the legs and the body's
-- drop `lower` (so a Hunter keeps the weapon up while the legs run)
local function addSplit(acc: any, pose: any?, upper: number, lower: number)
	if not pose or (upper == 0 and lower == 0) then
		return
	end
	local r = pose.root
	if r then
		local dst = acc.root
		local mid = (upper + lower) * 0.5
		dst[1] += (r[1] or 0) * lower
		dst[2] += (r[2] or 0) * mid
		dst[3] += (r[3] or 0) * lower
		dst[4] += (r[4] or 0) * lower
		dst[5] += (r[5] or 0) * lower
	end
	for _, k in { "neck", "ra", "la" } do
		local src = pose[k]
		if src then
			local dst = acc[k]
			for i = 1, #dst do
				dst[i] += (src[i] or 0) * upper
			end
		end
	end
	for _, k in { "rl", "ll" } do
		local src = pose[k]
		if src then
			local dst = acc[k]
			for i = 1, #dst do
				dst[i] += (src[i] or 0) * lower
			end
		end
	end
end
PlayerAnim.addSplit = addSplit

-- what this Hunter's pose is right now (pure but for the clock): a table of turns
function PlayerAnim.poseOf(t: any, dt: number): any
	local model = t.model
	local p = blank()
	local Loco = loco()
	local L = t.loco
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local s = sense(t, root)
	local speed = math.sqrt(s.fwd * s.fwd + s.side * s.side)
	local kind = kindOfModel(model)
	local fighting = clock < t.combatUntil or model:GetAttribute("Blocking") == true or (model == localModel and myLock)
	-- (blended toward their targets, so nothing snaps)
	local k = 1 - math.exp(-dt * 9)
	-- THE BODY UNDER THE FIGHT (client/Locomotion): idle, the stride, the lean, the air, a landing,
	-- a dash, a blow taken. Where an Animator is playing a walk of its own (L.external), the
	-- stride is left to it and only carried further in a sprint.
	local rh, lh = swingOf(t, "Right Hip"), swingOf(t, "Left Hip")
	local driven = math.abs(rh) > 0.5 or math.abs(lh) > 0.5
	if driven then
		t.drivenAt = clock
	end
	L.external = L.external + ((if t.drivenAt and clock - t.drivenAt < 0.5 then 1 else 0) - L.external) * (1 - math.exp(-dt * 12))
	s.sprint = not fighting
	Loco.step(L, s, dt, clock)
	local body, arms = Loco.pose(L, clock)
	local over = L.over or 0
	local moving = L.move
	-- (the arms are the fight's while there is one: a stance, a guard, a blow)
	local blowing = t.swing ~= nil or t.windup ~= nil
	t.w.blow += ((if blowing then 1 else 0) - t.w.blow) * (1 - math.exp(-dt * (if blowing then 34 else 12)))
	t.w.stance += ((if model:GetAttribute("Sheathed") then 0 elseif fighting then 1 elseif model:GetAttribute("WeaponFamily") then (if kind == "twohand" or kind == "staff" then 0.62 elseif kind == "bow" then 0.47 else 0.32) else 0) - t.w.stance) * k
	t.w.guard += ((if model:GetAttribute("Blocking") == true then 1 else 0) - t.w.guard) * (1 - math.exp(-dt * 16))
	local busy = math.max(t.w.blow, t.w.guard, t.w.stance * 0.8) * (1 - over)
	t.w.upper += (busy - t.w.upper) * (1 - math.exp(-dt * 14))
	add(p, body, 1)
	add(p, arms, 1 - t.w.upper)
	t.w.sprint = L.sprint
	t.w.lean = math.clamp(L.speed / 26, 0, 1)
	local breathe = math.sin((clock + t.phase) * 1.6) * (1 - moving)
	for _, ev in L.events do
		if ev[1] == "land" then
			emit("land", model, ev[2], ev[3])
		elseif ev[1] == "jump" then
			emit("jump", model)
		elseif ev[1] == "step" and s.grounded and t.sprinting and L.external < 0.5 then
			emit("footfall", model, ev[2])
		end
	end
	if L.external > 0.01 and t.w.sprint > 0.01 then
		-- (an Animator's own run swung wider: each limb's swing this frame carried further)
		local sk = t.w.sprint * L.external
		p.ra[1] += swingOf(t, "Right Shoulder") * SPRINT.arms * sk
		p.la[1] -= swingOf(t, "Left Shoulder") * SPRINT.arms * sk
		p.rl[1] += rh * SPRINT.legs * sk
		p.ll[1] -= lh * SPRINT.legs * sk
		-- (a footfall: the legs pass each other; R6's hips are mirrored, so the right leg's
		-- forward swing less the left's is rh + lh)
		local stride = rh + lh
		t.stepAt += dt
		if s.grounded and t.sprinting and (stride > 0) ~= (t.stride > 0) and math.abs(stride - t.stride) > 4 and t.stepAt > 0.14 then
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
	-- the weapon's stance, and the guard over it: the arms and the head hold it whatever the
	-- legs do; its footwork only while standing (the upper / lower split)
	local swingWeight = (1 - 0.86 * t.w.blow) * (1 - over)
	local stanceUp = t.w.stance * swingWeight * (1 - 0.3 * L.sprint)
	local stanceLow = stanceUp * (1 - 0.9 * moving) * (1 - L.air)
	addSplit(p, STANCES[kind], stanceUp, stanceLow)
	-- (v-grips) the stance points the weapon too (out of a fight, as much as the stance shows)
	aimAt(p, AIM.stance[kind], stanceUp, AIM_YAW.stance[kind])
	if kind == "staff" or kind == "bow" then
		add(p, { root = { 0, 0, breathe * 0.8, 0 }, ra = { breathe * 2, 0, 0 }, la = { -breathe * 1.6, 0, 0 } }, stanceUp)
	end
	add(p, GUARDS[if kind == "shield" or kind == "bow" then kind else "other"], t.w.guard * (1 - over))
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
			local wy = AIM_YAW.swing[w.style]
			aimAt(p, wa and wa[1], amt * 4, wy and wy[1])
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
            local spellLike=s.style=="spell" or s.style=="bolt"
            local a=if s.style=="shot" then .33 elseif spellLike then .29 elseif s.fin then .26 else .16
            local b=if s.style=="shot" then .45 elseif spellLike then .54 elseif s.fin then .47 else .37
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
			PlayerAnim.blowInto(p, kind, s.style, s.mirror, s.power, strike, weight, e >= a * 0.5 and e < b + 0.08)
			if sw.spin then
				-- a spinning finisher: the whole body turns once through the strike
				p.root[2] += (if s.mirror then 1 else -1) * sw.spin * math.clamp(strike, 0, 1) * (if e < 0.62 then 1 else 1 - ease((e - 0.62) / 0.38))
			end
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
	t.pose = p -- (this frame's pose, for whoever wants to look: tests, the HUD)
	local c0 = PlayerAnim.offsets(t, p)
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

local HELD = { "swing", "windup", "victory" }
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
			loco().shift(t.loco, dt)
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
function PlayerAnim.comboStep(style: string, kind: string?, step: number?, heavy: boolean?, family: string?): any
	-- (v-grips) a family's own chain (Hunter/WeaponGrips m1) when it has one
	local chain = (family and grips() and PlayerAnim.chainOf(family)) or (kind and KIND_COMBO[kind]) or COMBOS[style] or COMBOS.slash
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
		c = PlayerAnim.comboStep(styleOfModel(model), kindOfModel(model), tonumber(opts.combo), opts.heavy == true, model:GetAttribute("WeaponFamily") :: string?)
	end
	local style = c.style
	t.swing = {
		at = clock, style = style, power = c.power or 1, fin = c.fin, mirror = c.mirror == true,
		dur = if opts.dur then opts.dur elseif opts.heavy then 0.6 elseif c.fin then 0.5 elseif c.quick then 0.28 elseif style == "shot" or style == "spell" or style == "bolt" then 0.4 elseif style == "stab" or style == "stabL" then 0.26 else 0.34,
	}
end
-- (quick anims) YOUR OWN BLOW, THE MOMENT YOU PRESS: the same chain the server keeps
-- (server/HunterLive: four blows, each with its own wait, a pause of 1.05 s breaks it; a heavy
-- one winds up for 0.45 s), kept here too so the swing starts on the input. When the server's
-- own "drawBlade" or "windup" for it arrives a moment later it is the same blow, not a second one.
local STEP_WAIT = { 0.34, 0.38, 0.44, 0.78 }
local STEP_DUR = { 0.34, 0.38, 0.44, 0.62 }
PlayerAnim.STEP_WAIT, PlayerAnim.STEP_DUR = STEP_WAIT, STEP_DUR
local pred = { last = -10, combo = 0, recover = -10 }
PlayerAnim.predicted = pred
local function wallClock(): number
	return os.clock()
end
PlayerAnim._now = wallClock -- (tests move it)
function PlayerAnim.predictSwing(model: Model?, heavy: boolean?): number?
	if not PlayerAnim.PREDICT or not model then
		return nil
	end
	local t = PlayerAnim.attach(model)
	if not t then
		return nil
	end
	local now = PlayerAnim._now()
	local wait = if heavy then 1.5 else STEP_WAIT[math.clamp(pred.combo, 1, 4)] or 0.36
	if now < pred.recover or now - pred.last < wait then
		return nil -- (too soon: the server will refuse it too)
	end
	-- (stunned, on the floor or dazed: no blow)
	local okS, state = pcall(PlayerAnim.stateOf, model)
	if okS and (state == "knockdown" or state == "stun" or state == "getup") then
		return nil
	end
	if heavy then
		pred.combo = 0
		pred.last = now
		pred.recover = now + 0.83
		PlayerAnim.windup(model, 0.45)
		if t.windup then
			t.windup.pred = now
		end
		return 0
	end
	local step = if now - pred.last <= 1.05 and pred.combo < 4 then pred.combo + 1 else 1
	pred.combo = step
	pred.last = now
	pred.recover = now + STEP_WAIT[step]
	PlayerAnim.swing(model, { combo = step, dur = STEP_DUR[step] })
	if t.swing then
		t.swing.pred = now
		t.swing.combo = step
	end
	return step
end
-- the server's own word of a blow of yours: true when it is the one already being drawn
local function alreadyDrawn(model: Model, what: string, combo: any): boolean
	if model ~= localModel or not PlayerAnim.PREDICT then
		return false
	end
	local t = tracked[model]
	local now = PlayerAnim._now()
	if what == "swing" then
		local sw = t and t.swing
		if sw and sw.pred and now - sw.pred < 0.75 and (combo == nil or sw.combo == combo) then
			sw.pred = nil -- (answered: the next one from the server is a new blow)
			return true
		end
		-- (the server's chain is the one that counts: follow it when the two differ)
		if type(combo) == "number" then
			pred.combo = combo
		end
	elseif what == "windup" then
		local w = t and t.windup
		if w and w.pred and now - w.pred < 0.75 then
			w.pred = nil
			return true
		end
	end
	return false
end
-- (quick anims) everything a first blow needs, worked out before it's asked for: the grips, the
-- body's own module, this weapon's chain and each of its poses
function PlayerAnim.warm(model: Model?): number
	local n = 0
	pcall(function()
		grips()
		loco()
		local family = model and model:GetAttribute("WeaponFamily") :: string?
		local kind = if model then kindOfModel(model) else "blade"
		local style = if model then styleOfModel(model) else "slash"
		for step = 1, 4 do
			local c = PlayerAnim.comboStep(style, kind, step, false, family)
			local okP = pcall(PlayerAnim.blowPose, family, step, "strike", false)
			if c and okP then
				n += 1
			end
		end
		PlayerAnim.comboStep(style, kind, 1, true, family)
		pcall(PlayerAnim.stancePose, family)
		n += 1
	end)
	return n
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
		if slot == "G" then
			emit("ultimate", model) -- (the cloth swirls: client/MoveFx, client/ClothPhysics)
		end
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
-- which way a move goes, the body's own (ahead, to its right), from a direction in the world
local function localDir(model: Model, dir: Vector3?): (number, number)
	local fwd, side = 1, 0
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if dir and dir.Magnitude > 0.1 and root then
		local l = root.CFrame:VectorToObjectSpace(dir.Unit)
		fwd, side = -l.Z, l.X
		local n = math.max(math.abs(fwd), math.abs(side), 1e-3)
		fwd, side = fwd / n, side / n
	end
	return fwd, side
end
-- THE DASH AND THE DODGE, the way they go (dir in the world). kind:
--   "roll"     the dodge: tucked, turned over once (forward rolls over, sideways cartwheels)
--   "dash"     a burst: a lunge forward, a hop back, a step to the side
--   "airdash"  the same in the air, laid out flat
--   "slide"    low on the ground, leaning back, one leg leading
PlayerAnim.DASH_KINDS = { roll = true, dash = true, airdash = true, slide = true }
function PlayerAnim.dodge(model: Model, dir: Vector3?, kind: string?)
	local t = PlayerAnim.attach(model)
	if not t then
		return
	end
	fight(t)
	local fwd, side = localDir(model, dir)
	local k = if kind and PlayerAnim.DASH_KINDS[kind] then kind else "roll"
	loco().dash(t.loco, clock, k, fwd, side)
	emit("dodge", model, dir, k)
	emit("dash", model, dir, k)
end
function PlayerAnim.dash(model: Model, dir: Vector3?, kind: string?)
	PlayerAnim.dodge(model, dir, kind or "dash")
end
-- a blow taken: a jolt away from where it came from (`from`: a point in the world)
function PlayerAnim.recoil(model: Model, amount: number?, from: Vector3?)
	local t = PlayerAnim.attach(model)
	if t then
		fight(t)
		local fwd, side = 1, 0
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if from and root then
			pcall(function()
				fwd, side = localDir(model, from - root.CFrame.Position)
			end)
		end
		loco().hit(t.loco, clock, amount, fwd, side)
	end
end
-- a heavy blow: a stumble back
function PlayerAnim.knockback(model: Model, power: number?)
	local t = PlayerAnim.attach(model)
	if t then
		fight(t)
		loco().knockback(t.loco, clock, power)
	end
end
-- knocked flat for `seconds`, then up again through a crouch
function PlayerAnim.knockdown(model: Model, seconds: number?)
	local t = PlayerAnim.attach(model)
	if t then
		t.swing, t.windup = nil, nil
		loco().knockdown(t.loco, clock, seconds)
		emit("knockdown", model)
	end
end
-- dazed for `seconds`
function PlayerAnim.stun(model: Model, seconds: number?)
	local t = PlayerAnim.attach(model)
	if t then
		loco().stun(t.loco, clock, seconds)
	end
end
-- what a Hunter is doing right now: client/Locomotion.STATES, or "attack" / "guard" over them
function PlayerAnim.stateOf(model: Model): string
	local t = tracked[model]
	if not t then
		return "idle"
	end
	local st = loco().stateOf(t.loco, clock)
	if st == "idle" or st == "walk" or st == "run" or st == "sprint" then
		if t.swing or t.windup then
			return "attack"
		elseif t.w.guard > 0.5 then
			return "guard"
		end
	end
	return st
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
		-- (quick anims) your own blow was drawn the moment you pressed it: not drawn twice
		if ch and not (fx == "drawBlade" and alreadyDrawn(ch, "swing", d.combo)) then
			PlayerAnim.swing(ch, { dur=d.duration, combo = d.combo, heavy = d.heavy == true or fx == "plunge", style = if fx == "plunge" then "slam" else nil })
		end
	elseif fx == "windup" then
		local ch = characterOf(d.player)
		if ch and not alreadyDrawn(ch, "windup", nil) then
			PlayerAnim.windup(ch, tonumber(d.time))
		end
	elseif fx == "dodge" then
		local ch = characterOf(d.player)
		-- (your own was drawn the moment you pressed it: client/Dash)
		if ch and not (ch == localModel and tracked[ch] and loco().dashing(tracked[ch].loco)) then
			local kind = if type(d.kind) == "string" then d.kind else nil
			if not kind then
				-- (the server doesn't say: in the air it was an air dash, at a sprint a slide)
				local t = PlayerAnim.attach(ch)
				kind = if t and not t.loco.grounded then "airdash" elseif t and t.loco.sprint > 0.7 then "slide" else "dash"
			end
			PlayerAnim.dodge(ch, v3(d.dir), kind)
		end
	elseif fx == "hit" or (fx == "dmg" and d.kind == "player") then
		local ch = characterOf(d.player)
		if ch then
			PlayerAnim.recoil(ch, if fx == "hit" then 1 else 0.7, v3(d.from))
			-- (a boss's blow, or a big one: a stumble back)
			if fx == "hit" and (d.kind == "boss" or (tonumber(d.rank) or 0) >= 5) then
				PlayerAnim.knockback(ch, 1)
			end
		end
	elseif fx == "status" and d.kind == "stun" then
		local ch = characterOf(d.player)
		if ch then
			local dur = tonumber(d.dur) or 0.9
			if dur >= 1.5 then
				PlayerAnim.knockdown(ch, dur - 0.6)
			else
				PlayerAnim.stun(ch, dur)
			end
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
						-- (quick anims) the first blow's poses worked out now, and again
						-- whenever the weapon in hand changes
						PlayerAnim.warm(ch)
						pcall(function()
							ch:GetAttributeChangedSignal("WeaponFamily"):Connect(function()
								PlayerAnim.warm(ch)
							end)
						end)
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
