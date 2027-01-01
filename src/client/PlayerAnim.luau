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
	update every other frame, past 80 every third, and one that is out of the picture not at all; a joint whose offset is nothing isn't touched.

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
local FAR, THIRD, NEAR = 140, 80, 60 -- studs: posed every third frame past THIRD, every second past NEAR, not at all past FAR
PlayerAnim.SIDE = 0.28 -- (out of the picture: how far round from where the camera looks, as a cosine, wide screens and all)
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
-- is an Animator playing anything on this body right now
function PlayerAnim.animating(model: Model): boolean
	local ok, n = pcall(function()
		local hum = model:FindFirstChildOfClass("Humanoid")
		local an = hum and hum:FindFirstChildOfClass("Animator")
		return if an then #(an :: any):GetPlayingAnimationTracks() else 0
	end)
	return ok and n > 0
end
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
-- (v-hold: how a weapon is carried while nobody is fighting: client/WeaponHold)
local holdMod: any = nil
local function holds(): any
	if not holdMod then
		holdMod = require((script.Parent :: any):WaitForChild("WeaponHold"))
	end
	return holdMod
end
-- (how each ride is sat in: Hunter/Rides.SEAT by the design's name, or a summoner's beast)
local ridesMod: any = nil
local ASTRIDE = { kind = "hooves", y = -0.5, legs = { 34, 62 }, arms = { 38, -8 }, bow = 5 }
function PlayerAnim.useRides(mod: any)
	ridesMod = mod
end
local function seatOf(what: any): any
	if ridesMod == nil then
		ridesMod = false
		pcall(function()
			ridesMod = require((game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter.Rides)
		end)
	end
	return ridesMod and ridesMod.SEAT and (ridesMod.SEAT[what] or ridesMod.SEAT[ridesMod.BEASTS[what] or ""]) or ASTRIDE
end
-- (every blow's key poses: client/WeaponMoves)
local movesMod: any = nil
function PlayerAnim.useMoves(mod: any)
	movesMod = mod
end
local function moves(): any
	if not movesMod then
		movesMod = require((script.Parent :: any).WeaponMoves)
	end
	return movesMod
end
PlayerAnim.moves = moves
-- (how heavy each family is, when its blows land, which heavy attack is its own: Hunter/WeaponFeel,
-- the server's own table; without it, a medium weapon's numbers)
local feelMod: any = nil
function PlayerAnim.useFeel(mod: any)
	feelMod = mod
end
local PLAIN_WAIT, PLAIN_DUR = { 0.34, 0.38, 0.44, 0.78 }, { 0.34, 0.38, 0.44, 0.62 }
local PLAIN = {
	EARLY = 0.07,
	weightOf = function(_: any): string
		return "medium"
	end,
	blow = function(_: any, step: number?, haste: number?): any
		local i = math.clamp(math.floor(step or 1), 1, 4)
		local k = haste or 1
		return { wait = PLAIN_WAIT[i] * k, dur = PLAIN_DUR[i] * k, contact = PLAIN_DUR[i] * k * (if i == 4 then 0.4 else 0.33), mult = 1, gap = 1.05 }
	end,
	heavy = function(_: any, _id: any, haste: number?): any
		local k = haste or 1
		return { id = "risingCut", hits = { { 11 / 30 * k, 1 } }, wind = 7 / 30 * k, hit = 11 / 30 * k, total = 0.8 * k, wait = 1.5 * k, recover = 0.7 * k }
	end,
}
local function feel(): any
	if feelMod == nil then
		feelMod = false
		pcall(function()
			local m = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
			m = m and m:FindFirstChild("Hunter")
			m = m and m:FindFirstChild("WeaponFeel")
			if m then
				feelMod = require(m :: any)
			end
		end)
	end
	return if feelMod then feelMod else PLAIN
end
PlayerAnim.feel = feel
-- (what a run of presses becomes: Hunter/ComboStrings, the server's own table and rules)
local stringsMod: any = nil
function PlayerAnim.useStrings(mod: any)
	stringsMod = mod
end
local function strings(): any
	if not stringsMod then
		-- (asked again until it is there: a press can come before the rules have arrived)
		pcall(function()
			local h = (game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter
			local m = h:FindFirstChild("ComboStrings")
			stringsMod = m and require(m :: any)
		end)
	end
	return stringsMod or nil
end
PlayerAnim.strings = strings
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
	-- (rl, ll: standing, the legs' own angles in the world, the soles on the floor whatever the body
	-- does over them: PlayerAnim.plant)
	-- (a right-handed blade: the right side forward; the bow, the spear, the shield and the fists:
	-- the left side forward, the way an archer, a pikeman and a boxer stand)
	blade = { root = { 6, -18, 0, 0 }, neck = { 0, 16, 0 }, ra = { 38, 8, 0 }, la = { 18, 18, 0 }, rl = { 20, 6 }, ll = { -22, 7 } },
	twohand = { root = { 9, -22, 0, 0.02 }, neck = { -2, 20, 0 }, ra = { 46, -16, 0 }, la = { 52, -24, 0 }, rl = { 24, 9 }, ll = { -26, 9 } },
	dual = { root = { 11, 4, 0, 0.03 }, neck = { -4, -4, 0 }, ra = { 34, 26, 0 }, la = { 34, 26, 0 }, rl = { -26, 11 }, ll = { 24, 10 } },
	spear = { root = { 6, 32, 0, 0 }, neck = { 0, -30, 0 }, ra = { -6, 10, 0 }, la = { 56, -12, 0 }, rl = { -28, 8 }, ll = { 26, 6 } },
	bow = { root = { 2, 58, 0, 0 }, neck = { 0, -54, 0 }, ra = { 76, -26, 0 }, la = { 86, 6, 0 }, rl = { -20, 13 }, ll = { 20, 10 } },
	staff = { root = { 3, 10, 0, 0 }, neck = { -2, -10, 0 }, ra = { 26, 10, 0 }, la = { 30, -16, 0 }, rl = { -20, 6 }, ll = { 20, 5 } },
	shield = { root = { 8, 14, 0, 0.02 }, neck = { 0, -14, 0 }, ra = { 12, 18, 0 }, la = { 62, -22, 0 }, rl = { -26, 8 }, ll = { 24, 7 } },
	fists = { root = { 8, 20, 0, 0.02 }, neck = { -2, -18, 0 }, ra = { 52, -22, 0 }, la = { 60, -16, 0 }, rl = { -26, 9 }, ll = { 24, 7 } },
	-- (v-grips) a lance couched low at the hip, its point level ahead; a mace or an axe raised in
	-- one hand; daggers low and close; a wand pointed; a focus held up in front; a knife cocked
	lance = { root = { 6, 26, 0, 0.02 }, neck = { 0, -24, 0 }, ra = { 18, 4, 0 }, la = { 44, -14, 0 }, rl = { -28, 8 }, ll = { 26, 6 } },
	heavy = { root = { 8, -16, 0, 0.02 }, neck = { 0, 14, 0 }, ra = { 62, 14, 0 }, la = { 22, 18, 0 }, rl = { 22, 8 }, ll = { -24, 8 } },
	dagger = { root = { 14, -10, 0, 0.12 }, neck = { -6, 8, 0 }, ra = { 34, 14, 0 }, la = { 40, 12, 0 }, rl = { 30, 10 }, ll = { -32, 10 } },
	wand = { root = { 2, -14, 0, 0 }, neck = { 0, 12, 0 }, ra = { 64, 6, 0 }, la = { 14, 16, 0 }, rl = { 16, 5 }, ll = { -18, 6 } },
	focus = { root = { 2, 8, 0, 0 }, neck = { -2, -6, 0 }, ra = { 56, 16, 0 }, la = { 34, -8, 0 }, rl = { -16, 6 }, ll = { 16, 5 } },
	thrown = { root = { 6, 22, 0, 0 }, neck = { 0, -18, 0 }, ra = { -18, 22, 0 }, la = { 52, -10, 0 }, rl = { -24, 8 }, ll = { 22, 7 } },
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
SWINGS.cross = { from = { root = { -8, 0, 0 }, ra = { 146, 58, 0 }, la = { 146, 58, 0 } }, to = { root = { 16, 0, 0, 0.1 }, ra = { 60, -52, 0 }, la = { 60, -52, 0 } } }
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
		smash = { 5, -5 }, slam = { 0, 0 }, cross = { 62, -52 }, spin = { 18, 26 }, lash = { 30, -30 }, gust = { 40, -40 },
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
	return { root = { 0, 0, 0, 0, 0 }, neck = { 0, 0, 0 }, ra = { 0, 0, 0 }, la = { 0, 0, 0 }, rl = { 0, 0 }, ll = { 0, 0 }, aim = { 0, 0, 0 }, aimL = { 0, 0, 0 }, legs = { 0, 0, 0, 0 }, plant = 0 }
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
-- what the Animator has turned a joint by. (Asked for safely once a joint: it either has it, as
-- in the game, or never does, as in the tests, and six guarded reads a body a frame add up.)
local STILL = CFrame.new()
local turns: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function transformOf(m: any): CFrame
	local has = turns[m]
	if has == nil then
		has = (pcall(function()
			return m.Transform
		end))
		turns[m] = has
	end
	local tr = if has then m.Transform else nil
	return if typeof(tr) == "CFrame" then tr else STILL
end
-- (v-arm: GripUnder's three measures, at 20, 40 and 60 degrees of slope)
local function roomUnder(room: Vector3, slope: number): number
	if slope <= 20 then
		return room.X * slope / 20
	elseif slope <= 40 then
		return room.X + (room.Y - room.X) * (slope - 20) / 20
	end
	return room.Y + (room.Z - room.Y) * math.min(1, (slope - 40) / 20)
end
-- the wrist's turn for this frame (nil: as built)
local function aimWrist(t: any, p: any, side: string, arm: CFrame, c0: { [string]: CFrame }, torso: CFrame?): CFrame?
	local name = side .. " Wrist"
	local w = t.motors[name]
	local a = if side == "Left" and p.aimL then p.aimL else p.aim
	local wrist = w and w.Part1
	if w and t.base[name] and (p.level or 0) > 0.01 and w.Enabled ~= false and wrist and wrist:GetAttribute("GripAims") == false then
		-- (what is held up, not pointed: it stays as upright as it was made while the arm comes up, and
		-- stands on the fist, or hangs from it)
		local hand = arm * t.base[name]
		local turn = t.base[name].Rotation * w.C1.Rotation:Inverse()
		local at = hand.Position
		local sit = wrist:GetAttribute("GripSit")
		if typeof(sit) == "Vector3" then
			local u = arm.Rotation:Inverse() * Vector3.new(0, 1, 0)
			local top = 0.5 / math.max(math.abs(u.X), math.abs(u.Y), math.abs(u.Z))
			-- (a broad one is lifted off the arm that slopes up behind it: Hunter/GripRoom)
			local room = wrist:GetAttribute("GripUnder")
			local off = if typeof(room) == "Vector3" then roomUnder(room, math.deg(math.asin(math.clamp(arm.UpVector.Y, 0, 1)))) else 0
			local over = arm * (Vector3.new(0, -0.62, 0) + u * (top + off + (wrist:GetAttribute("GripGap") or 0) + (p.bob or 0)))
			-- (an arm that hangs has no top to stand it on: there it is as it was made, in front of the fist)
			local up = math.clamp((1 - math.abs(u.Y)) * 5 - 0.2, 0, 1)
			at = at:Lerp(over - turn * sit, up)
		end
		return CFrame.new():Lerp(hand:Inverse() * (CFrame.new(at) * turn) * w.C1, math.min(1, p.level))
	end
	if not (w and t.base[name] and a and a[2] > 0.001) then
		return nil
	end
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
	local easy = p.easy or 0
	local slide = 0
	local shift: Vector3? = nil
	if easy > 0.01 then
		local H = holds()
		local hand = (arm * t.base[name]).Position
		local floor = t.floorY or -3
		local tip, tail = wrist:GetAttribute("GripTip") or 0, wrist:GetAttribute("GripTail") or 0
		if (p.rest or 0) > 0.01 and torso and side == "Right" then
			-- (v-arm: it lies on the shoulder and on the arm's top, as far off it as it is thick: Hunter/GripRoom)
			local lay = math.rad(wrist:GetAttribute("GripLay") or 14)
			local top = arm.LookVector -- (an arm that comes up in front: its front is its top)
			local over = arm.UpVector * math.cos(lay) + top * math.sin(lay)
			local k = math.min(1, p.rest)
			local to = d:Lerp(over, k)
			d = if to.Magnitude > 0.05 then to.Unit else over
			shift = top * (H.LIFT * k)
		end
		local safe = H.settle(d, hand, tip, tail, floor)
		d = d:Lerp(safe, math.min(1, easy))
		d = if d.Magnitude > 0.05 then d.Unit else safe
		if (p.prop or 0) > 0.01 and d.Y > 0.5 then
			-- (planted: held as high up its shaft as it takes for the butt to stand on the floor)
			slide = math.clamp((hand.Y - floor) / d.Y - tail, -1.4, 2.2) * p.prop
		end
	end
	local open = wrist:GetAttribute("GripStub")
	if open and easy < 0.01 and p.motion == nil then
		-- (v-arm: standing ready, a short thick head isn't laid along the arm either; a blow goes where it goes)
		local up = arm.UpVector
		local ang = math.deg(math.acos(math.clamp(d:Dot(up), -1, 1)))
		if ang < open and ang > 2 then
			local out = up:Cross(d)
			if out.Magnitude > 0.02 then
				d = CFrame.fromAxisAngle(out.Unit, math.rad(open - ang)) * d
			end
		end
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
	if (p.rest or 0) > 0.01 and side == "Right" and weight > 0.01 then
		-- (on the shoulder a broad blade lies flat; a one-edged one on its back)
		local up = m:Inverse() * Vector3.new(0, 1, 0)
		local flat, edge = wrist:GetAttribute("GripFlat"), wrist:GetAttribute("GripEdge")
		local face = if wrist:GetAttribute("GripOneEdge") == true and typeof(edge) == "Vector3" then edge else flat
		if typeof(face) == "Vector3" then
			local f = q * (c1 * face)
			if face == flat and f:Dot(up) < 0 then
				f = -f
			end
			local ang = rollAbout(want, f, up)
			if ang then
				q = CFrame.fromAxisAngle(want, ang * math.min(1, p.rest)) * q
			end
		end
	end
	local turned = CFrame.new():Lerp(q, weight)
	if shift then
		turned = CFrame.new(m:Inverse() * shift * weight) * turned
	end
	return if slide ~= 0 then CFrame.new(want * -slide) * turned else turned
end
-- (v-arm) carried, the arm comes up as far as the weapon in it needs to be clear of it: a broad head on the
-- shoulder, a lance upright in the fist, a big orb on it. Degrees, on top of the way's own
local function armRoom(t: any, p: any, side: string): number
	local w = t.motors[side .. " Wrist"]
	local wrist = w and w.Part1
	local easy = math.min(1, p.easy or 0)
	if not wrist or easy < 0.01 or w.Enabled == false then
		return 0
	end
	local arm = if side == "Right" then p.ra else p.la
	local under = wrist:GetAttribute("GripUnder")
	local up = 0
	if typeof(under) == "Vector3" then
		up = math.min(26, under.Y * 48) * math.min(1, p.level or 0)
	elseif side == "Right" then
		local rest = math.min(1, p.rest or 0)
		up = ((wrist:GetAttribute("GripLay") or 14) - 14) * 0.8 * rest
		local a, open = p.aim, wrist:GetAttribute("GripOpen")
		if open and a and a[2] > 0.01 and rest < 0.01 and p.upright then
			-- (the arm's line points up and back at 90 + its lift; the weapon at its own pitch)
			local pitch = a[1] / a[2]
			up = math.clamp(open - (90 + arm[1] - pitch), 0, 48) * math.clamp((pitch - 40) / 20, 0, 1)
		end
	end
	return math.min(up, math.max(0, 88 - arm[1])) * easy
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
-- THE FEET ON THE FLOOR (R6: a leg is one straight block). p.legs are the legs' angles in the
-- world { right fwd, right out, left fwd, left out }: each hip is turned so its leg keeps that
-- angle however the chest leans and twists, and the body is let down until the lower sole just
-- touches: a wide stance is a low one, and no foot sinks or floats. p.plant: how much of it.
local SOLE = 0.34 -- (a tilted block's front corner is lower than its middle: this much of it counts)
function PlayerAnim.plant(t: any, p: any, c0: { [string]: CFrame }): number
	local k = math.clamp(p.plant or 0, 0, 1)
	local rj = t.motors.RootJoint
	local rh, lh = t.motors["Right Hip"], t.motors["Left Hip"]
	if k < 0.01 or not (rj and rh and lh and t.base["Right Hip"] and t.base["Left Hip"]) then
		return 0
	end
	local c1 = rj.C1:Inverse()
	if not t.floorY then
		-- (where the soles are with the body as built)
		local e = t.base.RootJoint * c1 * t.base["Right Hip"] * rh.C1:Inverse() * Vector3.new(0, -1, 0)
		t.floorY = e.Y
	end
	local r = p.root
	local flat = CFrame.new(0, -(r[5] or 0), 0) * CFrame.Angles(rad(r[1]), rad(r[3] or 0), -rad(r[2]))
	local torso = t.base.RootJoint * flat * c1
	local low = math.huge
	local found = {}
	for i, name in { "Right Hip", "Left Hip" } do
		local m = t.motors[name]
		local s = if i == 1 then 1 else -1
		local f, o = rad(p.legs[i * 2 - 1]), rad(p.legs[i * 2])
		local dir = Vector3.new(s * math.tan(o), -1, -math.tan(math.clamp(f, -1.35, 1.35))).Unit
		local j = torso * t.base[name]
		local e1 = m.C1:Inverse() * Vector3.new(0, -1, 0)
		-- (the leg's top middle hangs beside the hip joint: the sole is the leg's length down `dir`)
		local side = m.C1:Inverse() * Vector3.new(0, 1, 0)
		local turn = turnTo((e1 - side).Unit, j:VectorToObjectSpace(dir))
		local sole = j * (turn * e1)
		local corner = SOLE * math.sqrt(math.max(0, 1 - dir.Y * dir.Y))
		low = math.min(low, sole.Y - corner)
		found[name] = turn
	end
	local drop = low - t.floorY
	-- (the body let down to its feet)
	c0.RootJoint = CFrame.new(0, -(r[5] or 0), -((r[4] or 0) * (1 - k) + drop * k)) * CFrame.Angles(rad(r[1]), rad(r[3] or 0), -rad(r[2]))
	for name, turn in found do
		c0[name] = c0[name]:Lerp(turn, k)
	end
	return drop * k
end
-- every joint's offset this frame (C0 = built C0 * offset): the pose's turns, the wrists aimed
-- and a two-handed weapon's other hand on it (tools/avatar renders the same)
function PlayerAnim.offsets(t: any, p: any): { [string]: CFrame }
	local lift, liftL = armRoom(t, p, "Right"), armRoom(t, p, "Left")
	p.ra[1] += lift
	p.la[1] += liftL
	local c0 = toC0(p)
	p.ra[1] -= lift -- (the pose stays the caller's)
	p.la[1] -= liftL
	PlayerAnim.plant(t, p, c0)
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
		pullRight(t, torso, c0, math.min(1, a[2]) * (p.pull or 1))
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
local started = false
PlayerAnim.tracked = tracked
local clock = 0
local myLock = false
local localModel: Model? = nil
local turn = 0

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
	turn += 1 -- (far ones take turns, so they don't all fall on one frame)
	t = {
		model = model, motors = ms, base = base, weapon = model:GetAttribute("WeaponBase"), phase = math.random() * 10, w = { stance = 0, guard = 0, lean = 0, sprint = 0, blow = 0, upper = 0 }, sprinting = false, stride = 0, stepAt = 0,
		combatUntil = 0, swing = nil, windup = nil, victory = nil, applied = false, frame = turn,
		loco = loco().new(math.random() * 10), sense = {},
	}
	tracked[model] = t
	return t
end

-- A BODY COMES IN PIECES (the owner, twice: "running animation doesn't work until I swing"). On the live
-- client a character is there a moment before its joints are, leaves the world and comes back (streaming,
-- a Gate, a ride), and an outfit can bring new joints. Taken up once and never looked at again, a Hunter
-- stood stiff until the first blow looked. So nobody is taken up "once": every Hunter in the game is
-- looked at four times a second, for as long as they play, and whatever is missing or new is taken up.
local LOOK_EVERY = 0.25
local lookAt = 0
local wanted: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
PlayerAnim.health = { bodies = 0, stiff = 0, errors = 0, last = "" } -- (Studio's checks read it)
function PlayerAnim.want(model: Model): any
	local t = PlayerAnim.attach(model)
	wanted[model] = true
	return t
end
-- the joints that came late, went, or were changed for new ones
local function mend(t: any): boolean
	local missing = false
	for _, name in JOINTS do
		local m = t.motors[name]
		if not m or not m:IsDescendantOf(t.model) then
			missing = true
			break
		end
	end
	if not missing then
		return true
	end
	local now = motors(t.model)
	for _, name in JOINTS do
		local old, new = t.motors[name], now[name]
		if new and new ~= old then
			t.motors[name], t.base[name] = new, new.C0
		elseif not new and old then
			t.motors[name], t.base[name] = nil, nil
		end
	end
	return now.RootJoint ~= nil and now["Right Hip"] ~= nil and now["Left Hip"] ~= nil
end
local function lookAgain(dt: number)
	lookAt -= dt
	if lookAt > 0 then
		return
	end
	lookAt = LOOK_EVERY
	if started then
		pcall(function()
			local Players = game:GetService("Players")
			for _, p in Players:GetPlayers() do
				if p.Character then
					wanted[p.Character] = true
				end
			end
			-- (yours, whether or not the word that it was added ever came)
			localModel = (Players.LocalPlayer and Players.LocalPlayer.Character) or localModel
		end)
	end
	local stiff = 0
	for model in wanted do
		if model.Parent and not tracked[model] then
			if PlayerAnim.attach(model) then
				if model == localModel then
					pcall(PlayerAnim.warm, model)
				end
			else
				stiff += 1
			end
		end
	end
	local n = 0
	for _, t in tracked do
		n += 1
		if not mend(t) then
			stiff += 1
		end
	end
	PlayerAnim.health.bodies, PlayerAnim.health.stiff = n, stiff
end

-- a joint as it was built, before any pose (client/Actors.double)
function PlayerAnim.restOf(model: Model, name: string): CFrame?
	local t = tracked[model]
	return t and t.base[name] or nil
end
-- every joint back to exactly what it was built with
function PlayerAnim.release(model: Model)
	wanted[model] = nil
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

-- A BLOW AS A CLIP of key poses (client/WeaponMoves): one of the family's chain, or its heavy
-- attack. o: { style, mirror, power, fin, step, contact, dur, family }
local function clipOf(o: any): any
	local sw = SWINGS[o.style] or SWINGS.slash
	return moves().chain({
		style = o.style, from = sw.from, to = sw.to, aim = AIM.swing[o.style], yaw = AIM_YAW.swing[o.style], mirror = o.mirror, power = o.power, fin = o.fin,
		weight = feel().weightOf(o.family), contact = o.contact, dur = o.dur, hands = SWING_HANDS[o.style], spin = sw.spin,
		-- (a chain walks forward: each blow steps the other foot in; the thrusts lead with the right)
		foot = if o.style == "stab" or o.style == "thrust" or o.style == "pierce" or o.style == "lunge" or o.style == "rising" then "R" elseif o.style == "bash" or o.style == "stabL" or o.style == "shot" then "L" elseif o.step then (if o.step % 2 == 1 then "R" else "L") else nil,
	})
end
PlayerAnim.clipOf = clipOf
local function heavyClip(family: string?, weaponId: string?): any?
	local h = feel().heavy(family, weaponId, 1)
	return moves().signature(h.id)
end
-- the clip's pose at t laid over p: `low` is how much of the legs and the body's drop it takes
-- (none at a run: the legs keep running under the blow)
local function clipInto(p: any, kind: string, clip: any, t: number, over: number, low: number): number
	local q, w = moves().sample(clip, t)
	w *= over
	local legK = w * low
	local rk = { w * (0.72 + 0.28 * low), w * (0.8 + 0.2 * low), w, 0, w * (0.25 + 0.75 * low) }
	for i = 1, 5 do
		p.root[i] += ((q.root[i] or 0) - p.root[i]) * rk[i]
	end
	p.root[4] *= 1 - legK
	for _, k in { "neck", "ra", "la" } do
		for i = 1, 3 do
			p[k][i] += ((q[k][i] or 0) - p[k][i]) * w
		end
	end
	for i = 1, 4 do
		p.legs[i] += ((q.legs[i] or 0) - p.legs[i]) * legK
	end
	p.plant = math.max(p.plant or 0, legK)
	p.twoHand = 1 - (1 - (q.two or 1)) * w
	-- where the weapon points: the striking hand's along the blow; the other's guard, turned with
	-- the chest, unless the clip poses it too
	local function onto(a: any, pitch: number, yaw: number)
		local have = math.min(1, a[2])
		local p0, y0 = if a[2] > 0.001 then a[1] / a[2] else pitch, if a[2] > 0.001 then (a[3] or 0) / a[2] else yaw
		local wt = math.max(have, w)
		a[1], a[2], a[3] = (p0 + (pitch - p0) * w) * wt, wt, (y0 + (yaw - y0) * w) * wt
	end
	if q.aim then
		local hands = clip.hands
		local guard = AIM.stance[kind]
		if clip.ownAims or hands == "both" then
			onto(p.aim, q.aim[1], q.aim[2])
			onto(p.aimL, q.aimL[1], q.aimL[2])
		elseif hands == "left" then
			onto(p.aimL, q.aim[1], q.aim[2])
			onto(p.aim, guard or q.aim[1], AIM_YAW.stance[kind] or 0)
			p.guard = "Right"
		else
			onto(p.aim, q.aim[1], q.aim[2])
			onto(p.aimL, guard or q.aim[1], AIM_YAW.stance[kind] or 0)
			p.guard = "Left"
		end
		-- (the edge leads: rolled in as the strike starts, let go after it)
		local a, b = clip.keys[clip.hitKey - 1], clip.keys[clip.hitKey]
		if a.aim and b.aim then
			local ease01 = function(x: number): number
				local k = math.clamp(x, 0, 1)
				return k * k * (3 - 2 * k)
			end
			local mw = ease01((t - (clip.strike - 0.09)) / 0.09) * (1 - ease01((t - clip.hit - 0.12) / 0.16))
			if mw > 0.01 then
				p.motion = dirOf(b.aim[1], b.aim[2], 1) - dirOf(a.aim[1], a.aim[2], 1)
				p.motionW = mw * w
				p.motionHand = hands
			end
		end
	end
	if clip.spin then
		-- a spinning finisher: the whole body turns once through the strike
		local k = math.clamp((t - clip.strike) / math.max(0.05, (clip.keys[clip.hitKey + 1].t - clip.strike)), 0, 1)
		p.root[2] += (if clip.mirror then 1 else -1) * clip.spin * k * k * (3 - 2 * k)
	end
	return w
end
PlayerAnim.clipInto = clipInto
-- the clip of a family's blow, as the game times it (heavy: its own signature)
function PlayerAnim.blowClip(family: string?, step: number, heavy: boolean?, weaponId: string?): (any, any)
	local kind = PlayerAnim.kindOf(family)
	local c = PlayerAnim.comboStep("slash", kind, step, heavy, family)
	if heavy then
		local clip = heavyClip(family, weaponId)
		if clip then
			return clip, c
		end
	end
	local b = feel().blow(family, step, 1)
	return clipOf({ style = c.style, mirror = c.mirror, power = c.power, fin = c.fin, step = step, contact = b.contact, dur = b.dur, family = family }), c
end
-- a blow of a family's chain held at a moment: "from" (wound up), "to" (as it lands), "follow",
-- "recover"; the way the game shows it at full strength (tools/avatar renders these;
-- tests/weapon_grip_check measures them)
function PlayerAnim.blowPose(family: string?, step: number, phase: string, heavy: boolean?, weaponId: string?): (any, any)
	local kind = PlayerAnim.kindOf(family)
	local clip, c = PlayerAnim.blowClip(family, step, heavy, weaponId)
	local p = PlayerAnim.stancePose(family)
	local t = moves().phaseTime(clip, phase)
	local spin = clip.spin
	clip.spin = nil
	clipInto(p, kind, clip, t, 1, 1)
	clip.spin = spin
	return p, c
end
-- the fight stance of a family, aimed (the same)
function PlayerAnim.stancePose(family: string?): any
	local kind = PlayerAnim.kindOf(family)
	local p = blank()
	add(p, STANCES[kind], 1)
	aimAt(p, AIM.stance[kind], 1, AIM_YAW.stance[kind])
	local st = STANCES[kind]
	p.legs = { st.rl[1], st.rl[2], st.ll[1], st.ll[2] }
	p.plant = 1
	return p
end

-- one joint's swing this frame, from the Animator (degrees; 0 where there's none)
local function swingOf(t: any, name: string): number
	local m = t.motors[name]
	if not m then
		return 0
	end
	local tr = transformOf(m)
	if tr == STILL then
		return 0
	end
	local _, _, rz = tr:ToEulerAnglesXYZ()
	return if rz == rz then math.deg(rz) else 0
end
-- IN FLIGHT (a Mage: client/Movement). Your own is told by the controller; somebody else's is seen: they can
-- fly, their feet are off the ground, and they are not falling the way a body falls.
-- PlayerAnim.flightOf(model) -> { k, boost, halt, bank }? (set by client/Slipstream)
PlayerAnim.flightOf = nil :: ((any) -> any)?
local function flightInto(t: any, s: any, root: BasePart?)
	local own = PlayerAnim.flightOf and PlayerAnim.flightOf(t.model)
	if own then
		s.fly = own
		return
	end
	if t.model == localModel or not root or t.model:GetAttribute("CanFly") ~= true then
		t.fly = nil
		return
	end
	local f = t.fly
	local now = PlayerAnim._now()
	if not f then
		f = { vy = s.vy, ay = 0, at = now, up = 0, k = 0, v0 = 0 }
		t.fly = f
	end
	local dt = math.clamp(now - f.at, 1e-3, 0.2)
	f.at = now
	f.ay += (math.clamp((s.vy - f.vy) / dt, -260, 260) - f.ay) * (1 - math.exp(-dt * 7))
	f.vy = s.vy
	local off = false
	pcall(function()
		local h = t.model:FindFirstChildOfClass("Humanoid")
		off = h ~= nil and h.FloorMaterial == Enum.Material.Air
	end)
	f.up = if off and f.ay > -120 then math.min(0.6, f.up + dt) else math.max(0, f.up - dt * 3)
	if f.up < (if f.on then 0.05 else 0.35) then
		f.on = false
		return
	end
	f.on = true
	local most = math.max(20, tonumber(t.model:GetAttribute("FlySpeed")) or 46)
	local v = math.sqrt(s.fwd * s.fwd + s.side * s.side + s.vy * s.vy)
	f.halt, f.boost = v < f.v0 * 0.6 and f.v0 > most * 0.5, v > most * 1.28
	f.v0 += (v - f.v0) * (1 - math.exp(-dt * 3))
	f.k = v / most
	local right = root.CFrame.RightVector
	f.bank = math.clamp(right.Y * 1.3, -1, 1)
	s.fly = f
end

-- how the body is moving this frame, on its own terms (tests: t.sim = { fwd, side, vy, yaw,
-- grounded }, or t.speedOverride for a run straight ahead)
local function sense(t: any, root: BasePart?): any
	local s = t.sense
	s.fwd, s.side, s.vy, s.yaw, s.grounded, s.fly = 0, 0, 0, 0, true, nil
	local sim = t.sim
	if sim then
		s.fwd, s.side, s.vy, s.yaw = sim.fwd or 0, sim.side or 0, sim.vy or 0, sim.yaw or 0
		s.grounded = sim.grounded ~= false
		s.fly = sim.fly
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
	flightInto(t, s, root)
	local hum = t.hum
	if hum == nil then
		hum = t.model:FindFirstChildOfClass("Humanoid")
		t.hum = hum -- (not there yet: looked for again next frame)
	end
	if hum then
		pcall(function()
			s.grounded = hum.FloorMaterial ~= Enum.Material.Air or t.model:GetAttribute("Behind") ~= nil -- (carried on a friend's beast: no fall)
		end)
		-- (quick anims) your own Hunter runs from the key, not from the body catching up: the
		-- stride starts the frame the stick moves, at the speed the Humanoid is about to reach
		if PlayerAnim.PREDICT and t.model == localModel and root and s.grounded and not s.fly and not t.speedOverride then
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
	-- (only a turn that MOVES is somebody's walk. One left behind on a joint, by a flight or a ride that
	-- ended, stayed for good and took the legs' stride away with it: it is put back instead)
	local turning = math.abs(rh - (t.wasRh or 0)) + math.abs(lh - (t.wasLh or 0))
	t.wasRh, t.wasLh = rh, lh
	if math.abs(rh) > 0.5 or math.abs(lh) > 0.5 then
		if turning > 0.02 then
			t.drivenAt, t.leftAt = clock, nil
		else
			t.leftAt = t.leftAt or clock
			-- (a pose an Animator is holding, a seat's, is no leftover: it would only be written again)
			if clock - t.leftAt > 0.4 and not PlayerAnim.animating(model) then
				t.leftAt = nil
				for _, m in t.motors do
					pcall(function()
						m.Transform = CFrame.identity
					end)
				end
				rh, lh = 0, 0
			end
		end
	else
		t.leftAt = nil
	end
	L.external = L.external + ((if t.drivenAt and clock - t.drivenAt < 0.5 then 1 else 0) - L.external) * (1 - math.exp(-dt * 12))
	s.sprint = not fighting
	Loco.step(L, s, dt, clock)
	local body, arms = Loco.pose(L, clock)
	local over = L.over or 0
	local moving = L.move
	-- (the arms are the fight's while there is one: a stance, a guard, a blow)
	local blowing = t.windup ~= nil or (t.swing ~= nil and clock - t.swing.at < t.swing.clip.total * 0.8)
	t.w.blow += ((if blowing then 1 else 0) - t.w.blow) * (1 - math.exp(-dt * (if blowing then 34 else 12)))
	local armed = model:GetAttribute("WeaponFamily") ~= nil and not model:GetAttribute("Sheathed")
	t.w.stance += ((if armed == false and model:GetAttribute("Sheathed") then 0 elseif fighting then 1 else 0) - t.w.stance) * k
	t.w.ease = (t.w.ease or 0) + ((if armed and not fighting then 1 else 0) - (t.w.ease or 0)) * k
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
	-- (its footwork: the legs at their own angles, the soles on the floor)
	do
		local st = STANCES[kind]
		p.rl[1] -= st.rl[1] * stanceLow
		p.rl[2] -= st.rl[2] * stanceLow
		p.ll[1] -= st.ll[1] * stanceLow
		p.ll[2] -= st.ll[2] * stanceLow
		p.legs = { st.rl[1] * stanceLow, st.rl[2] * stanceLow, st.ll[1] * stanceLow, st.ll[2] * stanceLow }
		p.plant = stanceLow
	end
	-- (v-grips) the stance points the weapon too
	aimAt(p, AIM.stance[kind], stanceUp, AIM_YAW.stance[kind])
	-- (v-hold) what is held up stands on the fist in a fight too; an orb breathes a little
	p.level = if armed and kind == "focus" then 1 else 0
	p.bob = math.sin(clock * 1.7) * 0.05
	if kind == "focus" and model:GetAttribute("WeaponFamily") == "twinorbs" then
		add(p, { la = { 20, 18, 0 } }, stanceUp) -- (an orb on each fist)
	end
	-- out of a fight it is carried: low at the side, on the shoulder, planted, trailing on the run
	-- (how far it is at ease. Not called `ease`: that is the function the poses below ask)
	local atEase = (t.w.ease or 0) * (1 - t.w.blow) * (1 - t.w.guard) * (1 - over) * (1 - 0.6 * L.air) * (1 - 0.7 * L.fly)
	if atEase > 0.001 then
		local H = holds()
		local family = model:GetAttribute("WeaponFamily")
		local g = grips()
		if t.wayOf ~= family then
			t.wayOf = family
			t.way = H.WAYS[H.wayOf(family, g and type(family) == "string" and g.FAMILIES[family], kind)]
		end
		-- (one way or the other, never for long between two: a tip half way from ahead to behind points nowhere)
		local turnK = 1 - math.exp(-dt * 9)
		t.w.go = (t.w.go or 0) + ((if L.speed > (if (t.w.go or 0) > 0.5 then 9 else 11) then 1 else 0) - (t.w.go or 0)) * turnK
		t.w.fast = (t.w.fast or 0) + ((if L.sprint > (if (t.w.fast or 0) > 0.5 then 0.4 else 0.6) then 1 else 0) - (t.w.fast or 0)) * turnK
		H.pose(p, t.way, arms, atEase, t.w.go, t.w.fast, moving)
		-- (and the feet a little apart, the way somebody armed stands)
		local st, set = STANCES[kind], atEase * 0.3 * (1 - moving) * (1 - L.air)
		for i, v in { st.rl[1], st.rl[2], st.ll[1], st.ll[2] } do
			p.legs[i] += v * set
		end
		p.plant = math.min(1, p.plant + set)
	end
	if kind == "staff" or kind == "bow" then
		add(p, { root = { 0, 0, breathe * 0.8, 0 }, ra = { breathe * 2, 0, 0 }, la = { -breathe * 1.6, 0, 0 } }, stanceUp)
	end
	add(p, GUARDS[if kind == "shield" or kind == "bow" then kind else "other"], t.w.guard * (1 - over))
	local low = (1 - moving) * (1 - L.air) * (1 - over)
	-- a move being drawn in (a cast's own time): the swing's start, drawn deeper, low
	local w = t.windup
	if w then
		local e = (clock - w.at) / w.time
		if e >= 1.4 then
			t.windup = nil
		else
			if not w.clip then
				w.clip = clipOf({ style = w.style, contact = w.time + 0.12, dur = w.time + 0.3, family = model:GetAttribute("WeaponFamily") })
			end
			-- (held at the top until it is loosed, sinking a little)
			local amt = if e > 1 then math.max(0, 1 - (e - 1) / 0.4) else 1
			clipInto(p, kind, w.clip, math.min(clock - w.at, w.clip.wind), amt * (1 - over), low)
			local k = ease(math.clamp(e, 0, 1)) * amt
			p.root[1] += 5 * k
			for i, a in { 7, 2, -7, 2 } do
				p.legs[i] += a * k * low
			end
		end
	end
	-- a blow: drawn back, struck, carried through, let go (client/WeaponMoves)
	local s = t.swing
	if s then
		local e = clock - s.at
		if e >= s.clip.total then
			t.swing = nil
		else
			clipInto(p, kind, s.clip, e, 1 - over, low)
		end
	end
	-- riding (client/RideModels; how each is sat in: Hunter/Rides.SEAT): the legs held, not running on its back
	local saddle = model:GetAttribute("Riding") or (if model:GetAttribute("RideComes") then nil else model:GetAttribute("Mounted")) -- (RideComes: it is still running in)
	t.w.ride = (t.w.ride or 0) + ((if saddle then 1 else 0) - (t.w.ride or 0)) * (1 - math.exp(-dt * 10))
	if saddle then
		t.seat = seatOf(saddle)
	end
	if t.w.ride > 0.01 then
		local seat = t.seat or seatOf(nil)
		local r, n = t.w.ride, 1 - t.w.ride
		local go = math.min(1, speed / 16)
		-- (a beast's back carries its rider: that is laid on in `apply`, from the beast itself; here only what
		-- the rider does of its own: up in the stirrups with each beat, hands giving with the neck)
		local beast = seat.kind == "hooves"
		local post = if beast then t.post or 0 else 0
		local bob = if beast then -post else math.sin(clock * 11) * 0.015 * go
		-- (pedals: one foot up as the other goes down)
		local pedal = (seat.pedal or 0) * math.sin(clock * 0.55 * math.min(speed, 26)) * go
		local fw, out = seat.legs[1], seat.legs[2]
		p.rl = { p.rl[1] * n + (fw + pedal) * r, p.rl[2] * n + out * r }
		p.ll = { p.ll[1] * n + (fw - pedal) * r, p.ll[2] * n + out * r }
		p.root = { p.root[1] * n + (seat.bow or 0) * r, p.root[2] * n, (p.root[3] or 0) * n, (p.root[4] or 0) * n + (bob - (seat.y or 0)) * r, (p.root[5] or 0) * n }
		p.plant = p.plant * n
		-- (the free arm on the reins, the bars or the wheel; the weapon's arm its own)
		local rein = r * (1 - t.w.upper)
		local a1, a2 = seat.arms[1] + post * 90, seat.arms[2]
		if model:GetAttribute("Behind") ~= nil then
			a1, a2 = 62, -14 -- (they hold on to whoever is in front)
		end
		p.la[1], p.la[2] = p.la[1] * (1 - rein) + a1 * rein, p.la[2] * (1 - rein) + a2 * rein
		p.ra[1], p.ra[2] = p.ra[1] * (1 - rein) + a1 * rein, p.ra[2] * (1 - rein) + a2 * rein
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
	-- (in the form a body stands and runs its own way: client/FormFx)
	local Form = script.Parent:FindFirstChild("FormFx")
	if Form and (model:GetAttribute("UpForm") or model:FindFirstChild("FormLook")) then
		(require(Form) :: any).pose(t, p, speed, clock)
	end
	-- (one blow into the next: out of the pose the body was in, never a jump)
	local x = t.from
	if x then
		local k = (clock - x.at) / x.time
		if k >= 1 then
			t.from = nil
		else
			k = ease(math.max(0, k))
			for name, src in x.pose do
				local dst = p[name]
				if type(src) == "table" and type(dst) == "table" then
					for i = 1, #dst do
						dst[i] = (src[i] or 0) + (dst[i] - (src[i] or 0)) * k
					end
				end
			end
			p.plant = x.pose.plant + (p.plant - x.pose.plant) * k
			p.twoHand = (x.pose.twoHand or 1) + ((p.twoHand or 1) - (x.pose.twoHand or 1)) * k
			if x.pose.motion and not p.motion then
				p.motion, p.motionHand, p.motionW = x.pose.motion, x.pose.motionHand, (x.pose.motionW or 0) * (1 - k)
			elseif p.motion then
				p.motionW *= k
			end
		end
	end
	return p
end

-- this frame's offsets onto the joints (C0 = built C0 * the turn)
local function apply(t: any, dt: number)
	refreshWrists(t)
	local saddle: CFrame? = nil
	if PlayerAnim.saddleOf then
		saddle, t.post = PlayerAnim.saddleOf(t.model)
	end
	local p = PlayerAnim.poseOf(t, dt)
	t.pose = p -- (this frame's pose, for whoever wants to look: tests, the HUD)
	local c0 = PlayerAnim.offsets(t, p)
	for name, m in t.motors do
		local off = c0[name]
		if off and m.Parent then
			m.C0 = t.base[name] * off
		end
	end
	-- (in the saddle: the whole body goes with the beast's back)
	local rj = t.motors.RootJoint
	if saddle and rj and rj.Parent then
		rj.C0 = (if t.w.ride > 0.99 then saddle else CFrame.identity:Lerp(saddle, t.w.ride)) * rj.C0
	end
	t.applied = true
end

PlayerAnim._camera = nil :: any -- (tests hand one over)
local function camPos(): (Vector3?, Vector3?)
	local ok, cam = pcall(function()
		return PlayerAnim._camera or workspace.CurrentCamera
	end)
	if ok and cam then
		return cam.CFrame.Position, cam.CFrame.LookVector
	end
	return nil, nil
end

local HELD = { "swing", "windup", "victory", "from" }
-- a new move starts out of the pose the body is in now
local function blendFrom(t: any, seconds: number)
	local p = t.pose
	if not p then
		return
	end
	local keep = table.clone(p)
	for k, v in keep do
		if type(v) == "table" then
			keep[k] = table.clone(v)
		end
	end
	keep.plant = p.plant or 0
	t.from = { at = clock, time = seconds, pose = keep }
end
-- what a blow tells the effects as it plays: "strike" (it starts to come: the trail, the whoosh, the
-- crescent), "contact" (the moment it lands). info: { style, id, step, heavy, fin, mirror, hands,
-- time (strike to contact), weight, second }
-- the arc the weapon goes through round a key, the body's own { from, at, to } directions (the
-- effects lie along it), the left hand's too when both strike
local function arcOf(clip: any, i: number): any
	local a, b, c = clip.keys[i - 1], clip.keys[i], clip.keys[i + 1]
	if not (a and b and a.aim and b.aim) then
		return nil
	end
	c = if c and c.aim then c else b
	local function dirs(name: string, side: number): any
		-- (the fourth: half way to where it lands, since an overhead blow turns half a circle)
		return { dirOf(a[name][1], a[name][2], side), dirOf(b[name][1], b[name][2], side), dirOf(c[name][1], c[name][2], side), dirOf((a[name][1] + b[name][1]) / 2, (a[name][2] + b[name][2]) / 2, side) }
	end
	local left = clip.hands == "both" or clip.hands == "left"
	return { right = if clip.hands ~= "left" then dirs("aim", 1) else nil, left = if left and b.aimL then dirs(if clip.ownAims then "aimL" else "aim", -1) else nil }
end
local function cue(t: any)
	local s = t.swing
	if not s then
		return
	end
	local e = clock - s.at
	local clip = s.clip
	-- (a blow of one beat, or of several: a pair of jabs, a flurry)
	local beats = clip.beats
	local n = if beats then #beats else 1
	local i = s.beat or 1
	while i <= n do
		local b = if beats then beats[i] else nil
		local strike, hit, key = if b then b.strike else clip.strike, if b then b.hit else clip.hit, if b then b.key else clip.hitKey
		if s.struck ~= i then
			if e < strike - 0.012 then
				break
			end
			s.struck = i
			s.info.time = math.max(0.03, hit - strike)
			s.info.beat, s.info.beats, s.info.second = i, n, i > 1
			s.info.arc = arcOf(clip, key)
			emit("strike", t.model, s.info)
		end
		if e < hit then
			break
		end
		s.landed = true
		s.info.beat = i
		emit("contact", t.model, s.info)
		i += 1
		s.beat = i
	end
end
-- (feel) YOUR OWN BLOW AND THE WIRE: the server says what a blow hit a moment after your client
-- shows it landing. When something is in reach (PlayerAnim.inReach, client/HunterLive), the blow
-- slows to a crawl at the point it lands, up to WAIT_MAX seconds, so the word comes back with
-- the weapon still on what it struck; the hit-stop then takes over. Nothing in reach: a clean
-- miss, it swings straight through.
PlayerAnim.WAIT_MAX = 0.11
local pred: any = nil -- (your own string, kept on this device too: made further down)
PlayerAnim.inReach = nil :: ((Model, any) -> boolean)?
local function waitForWord(t: any, dt: number)
	local s = t.swing
	if not s or not s.mine or s.told then
		return
	end
	local e = clock - s.at
	if e < s.clip.hit or s.waited >= PlayerAnim.WAIT_MAX then
		return
	end
	if s.near == nil then
		local ok, yes = pcall(function()
			return PlayerAnim.inReach ~= nil and (PlayerAnim.inReach :: any)(t.model, s.info)
		end)
		s.near = ok and yes == true
	end
	if s.near then
		local back = math.min(dt * 0.88, PlayerAnim.WAIT_MAX - s.waited)
		s.waited += back
		s.at += back
	end
end
-- the server's word of your blow is here (client/HitFeel): no more waiting
function PlayerAnim.told(model: Model?)
	local t = model and tracked[model]
	if t and t.swing then
		t.swing.told = true
	end
end
-- (strings) the rest of what the server says of your blow: a foe thrown up opens the air, and an
-- ender that found nothing stands there a moment longer
function PlayerAnim.word(model: Model?, d: any)
	local t = model and tracked[model]
	if model == localModel and strings() then
		local st = (PlayerAnim :: any).stringState()
		if d.launched and strings() then
			st.air = PlayerAnim._now() + strings().AIR
			st.close = math.max(st.close, st.air)
		end
		if type(d.miss) == "number" and d.miss > 0 and st.path == d.node then
			st.ready += d.miss
			st.close += d.miss
			st.path = ""
		end
		if d.hit and (d.node == "^L" or d.node == "^LL") then
			st.air = math.max(st.air, PlayerAnim._now() + 0.75)
		end
	end
	local s = t and t.swing
	if s and type(d.miss) == "number" and d.miss > 0 and s.info.node == d.node and not s.missed then
		s.missed = true
		local c = table.clone(s.clip)
		c.keys = table.clone(c.keys)
		-- (the weapon's weight carries on past where the foe should have been, and has to be pulled back)
		for i = c.hitKey + 2, #c.keys do
			c.keys[i] = table.clone(c.keys[i])
			c.keys[i].t += d.miss * (if i == #c.keys then 1 else 0.7)
		end
		c.total += d.miss
		s.clip = c
	end
end
PlayerAnim.posed = 0 -- (how many bodies have been posed: tests count them)
local function cueNow(t: any, dt: number)
	waitForWord(t, dt)
	cue(t)
end
local Limp_: any = nil
local function limp(model: Model, t: any, dt: number): boolean
	if not (t.limp or model:GetAttribute("Down") or model:GetAttribute("RiseAt") or model:GetAttribute("Doing") == "help") then
		return false
	end
	Limp_ = Limp_ or require(script.Parent:WaitForChild("Ragdoll")) :: any
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local ok, on = pcall(Limp_.hold, model, root, t.motors, t.base, dt)
	if not ok then
		PlayerAnim.health.errors += 1
		PlayerAnim.health.last = tostring(on)
		on = false
	end
	if on then
		t.swing, t.windup, t.dodge = nil, nil, nil -- (nobody finishes a blow lying down)
	elseif t.limp then
		-- (on their feet: every joint as it was built, and the next pose goes on from there)
		for name, m in t.motors do
			m.C0 = t.base[name]
		end
	end
	t.limp = on or nil
	return on == true
end
function PlayerAnim.step(dt: number)
	lookAgain(dt)
	clock += dt
	local eye, ahead = camPos()
	for model, t in tracked do
		if not model.Parent then
			tracked[model] = nil
			continue
		end
		-- (down, getting up again, or on one knee beside somebody: the whole body is client/Ragdoll's)
		if limp(model, t, dt) then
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
		if t.slowUntil and clock < t.slowUntil then
			local held = dt * (1 - t.slowRate)
			for _, key in HELD do
				local mv = t[key]
				if mv then
					mv.at += held
				end
			end
			loco().shift(t.loco, held)
		end
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local from = if eye and root then root.CFrame.Position - eye else nil
		local dist = if from then from.Magnitude else 0
		if dist > FAR and model ~= localModel then
			-- (far away: back to as built, and left alone)
			if t.applied then
				for name, m in t.motors do
					m.C0 = t.base[name]
				end
				t.applied = false
			end
			continue
		end
		if t.swing then
			local okCue, errCue = pcall(cueNow, t, dt)
			if not okCue then
				t.swing = nil
				PlayerAnim.health.errors += 1
				PlayerAnim.health.last = tostring(errCue)
			end
		end
		-- (its moves are called out on time above whether it is posed or not; the pose catches up)
		t.frame += 1
		t.owed = (t.owed or 0) + dt
		if model ~= localModel then
			local every = if dist > THIRD then 3 elseif dist > NEAR then 2 else 1
			if every > 1 and t.frame % every ~= 0 then
				continue
			end
			if from and ahead and dist > 14 and from:Dot(ahead) < dist * PlayerAnim.SIDE then
				continue -- (nobody is looking)
			end
		end
		local owed = math.min(t.owed, 0.1)
		t.owed = 0
		PlayerAnim.posed += 1
		-- (one body whose pose fails must not leave everyone after it standing stiff)
		local ok, err = pcall(apply, t, owed)
		if not ok then
			local H = PlayerAnim.health
			H.errors += 1
			if H.last ~= tostring(err) then
				H.last = tostring(err)
				warn("[PlayerAnim] " .. H.last)
			end
		end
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
-- what kind of blow an ender is for the effects and the edge (the styles SWINGS knows)
local MOVE_STYLE = {
	launchCut = "rising", launchHeave = "rising", launchFist = "uppercut", launchPole = "rising", closeLunge = "lunge", closeSlip = "sweep", closeShoulder = "bash", gatherHook = "sweep",
	areaWheel = "spin", areaQuake = "slam", flurry = "stab", breakCleave = "slam", breakCross = "cross", breakDrill = "pierce", breakKick = "uppercut",
	pushShot = "gust", pinShot = "throw", pillarShot = "rising", gatherShot = "spell", burstShot = "overhead", rainShot = "shot", volleyShot = "bolt", pierceShot = "bolt", mendBloom = "heal", mendTide = "heal",
	airCut = "slash", airCutBack = "sweep", airSlam = "slam", airShot = "bolt", dashCut = "sweep", dashShot = "bolt", counterCut = "sweep", counterShot = "bolt", counterTurn = "spin", verdict = "slam",
}
PlayerAnim.MOVE_STYLE = MOVE_STYLE
function PlayerAnim.swing(model: Model, opts: any?)
	local t = PlayerAnim.attach(model)
	if not t then
		return
	end
	opts = opts or {}
	fight(t)
	t.windup = nil
	local family = model:GetAttribute("WeaponFamily") :: string?
	local step = tonumber(opts.combo)
	local haste = tonumber(model:GetAttribute("AttackHaste")) or 1
	local c
	if opts.style then
		c = { style = opts.style, power = if opts.heavy then 1.25 else 1, fin = opts.heavy == true or opts.fin == true }
	else
		c = PlayerAnim.comboStep(styleOfModel(model), kindOfModel(model), step, opts.heavy == true, family)
	end
	local clip: any
	local id = nil
	-- (strings) an ender, an air blow, a counter: its own clip (client/StringMoves)
	local SM = strings()
	local node = if type(opts.node) == "string" then opts.node else nil
	local mv = if node and SM and not opts.style then SM.at(family, node, haste, model:GetAttribute("WeaponBase")) else nil
	if mv and (mv.light or mv.heavy) then
		if mv.flail then
			step = 1
		end
		mv = nil
	end
	if mv then
		clip = moves().string(mv.id, mv.total / SM.MOVES[mv.id].total)
		if clip then
			c = { style = MOVE_STYLE[mv.id] or c.style, power = 1.2, fin = mv.fin == true }
		end
	end
	if not clip and opts.heavy and not opts.style then
		-- the heavy attack: the weapon's own (Hunter/WeaponFeel, client/WeaponMoves), stretched so it
		-- lands when the server says
		local h = feel().heavy(family, model:GetAttribute("WeaponBase"), haste)
		id = if type(opts.move) == "string" and moves().SIGNATURES[opts.move] then opts.move else h.id
		clip = moves().signature(id)
		if clip then
			local hit = opts.hit or h.hit
			if math.abs(hit - clip.hit) > 0.004 then
				clip = PlayerAnim.stretched(clip, hit / clip.hit)
			end
		end
	end
	if not clip then
		local b = feel().blow(family, step or 1, haste)
		local dur = opts.dur or (if opts.heavy then 0.6 else b.dur)
		local contact = opts.contact or b.contact * dur / math.max(0.05, b.dur)
		if opts.style and not opts.contact then
			contact = dur * 0.3
		end
		clip = clipOf({ style = c.style, mirror = c.mirror, power = c.power, fin = c.fin, step = step, contact = contact, dur = dur, family = family })
	end
	blendFrom(t, math.min(0.09, clip.wind * 0.8))
	t.swing = {
		at = clock, clip = clip, style = c.style, power = c.power or 1, fin = c.fin, mirror = c.mirror == true, combo = step, heavy = opts.heavy == true, waited = 0, dur = clip.total,
		info = { node = node, move = mv and mv.id, does = mv and mv.does, name = mv and mv.name, style = c.style, id = id, step = if mv then (if mv.air then 2 else 4) else step, heavy = opts.heavy == true, fin = c.fin == true, mirror = c.mirror == true, hands = clip.hands, cast = opts.cast == true, weight = feel().weightOf(family), element = opts.element, power = opts.power },
	}
end
-- a clip played k times slower (or quicker)
function PlayerAnim.stretched(clip: any, k: number): any
	local c = table.clone(clip)
	c.keys = table.clone(clip.keys)
	for i, key in c.keys do
		local q = table.clone(key)
		q.t *= k
		c.keys[i] = q
	end
	for _, f in { "hit", "wind", "strike", "total", "hit2", "strike2" } do
		if c[f] then
			c[f] *= k
		end
	end
	if c.beats then
		c.beats = table.clone(c.beats)
		for i, b in c.beats do
			c.beats[i] = { strike = b.strike * k, hit = b.hit * k, key = b.key }
		end
	end
	return c
end
-- a blow let go early: once it has landed, a dodge, a dash, a guard or a move takes over from it
-- (before that it is still coming: the server lands it whatever the body does)
function PlayerAnim.cancel(model: Model?): boolean
	local t = model and tracked[model]
	local s = t and t.swing
	if not s then
		return false
	end
	local where = PlayerAnim.phase(model)
	if where == "after" or where == "wind" then
		if where == "wind" and clock - s.at >= s.clip.strike - 0.05 then
			-- (its trail had begun: cut here, not drawn on through the roll)
			model:SetAttribute("WeaponFxSwing", (tonumber(model:GetAttribute("WeaponFxSwing")) or 0) + 1)
		end
		blendFrom(t, 0.08)
		t.swing = nil
		return true
	end
	return false
end
-- where a blow of this Hunter's is: nil (none), "wind" (still drawn back: a dodge or a guard drops it),
-- "strike" (coming: whatever you press waits for it), "after" (it has landed). And how long until
-- it has.
-- (the third: it is one of the quick light blows)
function PlayerAnim.phase(model: Model?): (string?, number, boolean?)
	local t = model and tracked[model]
	local s = t and t.swing
	if not s or s.info.cast then
		return nil, 0
	end
	local e = clock - s.at
	local clip = s.clip
	-- (left until a tenth of a second before it lands, however slow the weapon: the server keeps the
	-- same line, ComboStrings.COMMIT)
	local S2 = strings()
	if e < math.max(clip.strike - 0.03, clip.hit - (if S2 then S2.COMMIT else 0.1)) then
		return "wind", clip.hit - e, not s.info.heavy and s.info.move == nil and not s.info.fin
	elseif e < clip.hit + 0.02 then
		return "strike", clip.hit + 0.02 - e
	end
	return "after", 0
end
-- (quick anims) YOUR OWN BLOW, THE MOMENT YOU PRESS: the same chain the server keeps
-- (server/HunterLive: four blows, each with its own wait, a pause of 1.05 s breaks it; a heavy
-- one winds up for 0.45 s), kept here too so the swing starts on the input. When the server's
-- own "drawBlade" or "windup" for it arrives a moment later it is the same blow, not a second one.
local function wallClock(): number
	return os.clock()
end
PlayerAnim._now = wallClock -- (tests move it)
pred = { st = nil, dash = -10, counter = -10 }
PlayerAnim.predicted = pred
local function stringState(): any
	if not pred.st then
		local SM = strings()
		if not SM then
			return nil -- (the server alone decides until then)
		end
		pred.st = SM.new()
	end
	return pred.st
end
PlayerAnim.stringState = stringState
local function feelOf(model: Model): (string?, any, number)
	return model:GetAttribute("WeaponFamily") :: string?, feel(), tonumber(model:GetAttribute("AttackHaste")) or 1
end
-- what the string machine has to know of this press (Hunter/ComboStrings)
local function howOf(o: any?): any
	local now = PlayerAnim._now()
	local st = stringState()
	local SM = strings()
	return {
		flail = o ~= nil and o.flail == true, dash = now - pred.dash < SM.DASH, air = o ~= nil and o.air == true,
		counter = pred.counter > now and not (string.sub(st.path, 1, 1) == "C" and now <= st.close) and not (o ~= nil and o.heavy and st.path == ""),
	}
end
-- how long until the next blow can start (0: now), the same sum the server does
function PlayerAnim.readyIn(model: Model?, heavy: boolean?): number
	if not model then
		return 0
	end
	if not stringState() then
		return 0
	end
	local family, _, haste = feelOf(model)
	local ready = strings().readyAt(stringState(), family, if heavy then "H" else "L", haste, model:GetAttribute("WeaponBase"), howOf({ heavy = heavy }))
	return math.max(0, ready - PlayerAnim._now())
end
-- (strings) a press: "go", "keep" (in its window: it waits its turn), "early" (too soon), and
-- whether the clicking has become mashing
function PlayerAnim.pressed(heavy: boolean?): (string, boolean)
	local st, now = stringState(), PlayerAnim._now()
	if not st then
		return "go", false
	end
	return strings().press(st, if heavy then "H" else "L", now), strings().mashing(st, now)
end
-- (strings) a dash, a roll, a perfect dodge or a parry, a move cast: what they do to the string
-- (a skill: `slot` and its move; what it is to the string comes back: ComboStrings.cast)
function PlayerAnim.stringEvent(what: string, slot: string?, ab: any?): any
	local st, now = stringState(), PlayerAnim._now()
	local SM = strings()
	if not st then
		return nil
	end
	if what == "roll" then
		SM.rolled(st, now)
	elseif what == "dash" then
		pred.dash = now
		SM.freed(st, now, 0.12)
	elseif what == "counter" then
		pred.counter = now + SM.COUNTER
	elseif what == "skill" then
		return SM.cast(st, "skill" .. tostring(slot), ab, now, { guess = true })
	elseif what == "drop" then
		SM.freed(st, now, 0.12)
		SM.reset(st)
	end
	return nil
end
-- (held by a stun or the floor: no blow)
function PlayerAnim.held(model: Model?): boolean
	local okS, state = pcall(PlayerAnim.stateOf, model)
	return okS and (state == "knockdown" or state == "down" or state == "stun" or state == "getup")
end
-- o: { flail, air }. Returns the light blow's number (0: anything else), the string's path, the move
function PlayerAnim.predictSwing(model: Model?, heavy: boolean?, o: any?): (number?, string?, any)
	if not PlayerAnim.PREDICT or not model or not stringState() then
		return nil
	end
	local t = PlayerAnim.attach(model)
	if not t then
		return nil
	end
	local now = PlayerAnim._now()
	if PlayerAnim.readyIn(model, heavy) > 1e-3 or PlayerAnim.held(model) then
		return nil -- (too soon: the server will refuse it too; client/AttackBuffer keeps the press)
	end
	local family, _, haste = feelOf(model)
	local SM = strings()
	local how = howOf(o)
	local st = stringState()
	local m = SM.next(st, family, if heavy then "H" else "L", now, haste, model:GetAttribute("WeaponBase"), how)
	if m.path == "C" then
		pred.counter = -10
	elseif m.path == "D" then
		pred.dash = -10
	end
	PlayerAnim.swing(model, { node = m.path, heavy = m.heavy == true, hit = if m.heavy then m.hit else nil, combo = m.light, dur = m.total, contact = m.hit })
	if t.swing then
		t.swing.pred, t.swing.mine = now, true
		t.swing.combo = m.light
	end
	return m.light or 0, m.path, m
end
-- the server's own word of a blow of yours: true when it is the one already being drawn
local function alreadyDrawn(model: Model, what: string, combo: any, node: any?): boolean
	if model ~= localModel or not PlayerAnim.PREDICT then
		return false
	end
	local t = tracked[model]
	local now = PlayerAnim._now()
	if what == "swing" then
		local sw = t and t.swing
		if sw and sw.pred and now - sw.pred < 0.75 and (if node ~= nil then sw.info.node == node else combo == nil or sw.combo == combo) then
			sw.pred = nil -- (answered: the next one from the server is a new blow)
			return true
		end
		-- (the server's chain is the one that counts: follow it when the two differ)
		local st = if type(node) == "string" then stringState() else nil -- (none until the strings are loaded)
		if st then
			st.path = node
		end
	elseif what == "windup" then
		local w = t and t.swing
		if w and w.heavy and w.pred and now - w.pred < 1.2 then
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
		pcall(PlayerAnim.blowPose, family, 1, "to", true, model and model:GetAttribute("WeaponBase"))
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
		blendFrom(t, 0.08)
		t.windup = { at = clock, time = math.max(0.15, gather), style = style }
	else
		t.windup = nil
		if slot == "G" then
			emit("ultimate", model) -- (the cloth swirls: client/MoveFx, client/ClothPhysics)
		end
		-- (the move is out: loosed at once, then held and let go)
		local dur = if slot == "G" then 0.8 elseif slot == "Q" then 0.4 else 0.52
		PlayerAnim.swing(model, { style = style, fin = slot == "G" or slot == "R", dur = dur, contact = 0.075, cast = true })
	end
end
-- a heavy blow begins: the weapon's own attack, landing `time` seconds from now
function PlayerAnim.windup(model: Model, time: number?, move: string?)
	PlayerAnim.swing(model, { node = "H", heavy = true, hit = math.max(0.15, time or 0.45), move = move })
end
-- which way a move goes, the body's own (ahead, to its right), from a direction in the world
local function localDir(model: Model, dir: Vector3?, face: Vector3?): (number, number)
	local fwd, side = 1, 0
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if dir and dir.Magnitude > 0.1 and root then
		local cf = root.CFrame
		if face and Vector3.new(face.X, 0, face.Z).Magnitude > 0.05 then
			cf = CFrame.lookAt(Vector3.zero, Vector3.new(face.X, 0, face.Z))
		end
		local l = cf:VectorToObjectSpace(dir.Unit)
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
-- (each in its own way: client/DodgeMoves, by what is in the hands and by the class. face: the way the body is
-- being turned to meanwhile, for your own, which keeps its eyes on the foe)
function PlayerAnim.dodge(model: Model, dir: Vector3?, kind: string?, face: Vector3?)
	local t = PlayerAnim.attach(model)
	if not t then
		return
	end
	fight(t)
	PlayerAnim.cancel(model)
	local fwd, side = localDir(model, dir, face)
	local k = if kind and PlayerAnim.DASH_KINDS[kind] then kind else "roll"
	loco().dash(t.loco, clock, k, fwd, side, loco().dodges().style(kindOfModel(model), model:GetAttribute("Class")))
	emit("dodge", model, dir, k)
	emit("dash", model, dir, k)
end
-- the clip of the dodge being made (client/DodgeMoves), if there is one
function PlayerAnim.dodgeClip(model: Model): any
	local t = tracked[model]
	local m = t and loco().dashing(t.loco)
	return m and m.clip
end
-- THE BODY HANGS: for `seconds` every move of it goes on at `rate` of its speed (a perfect dodge, the last of a pack)
function PlayerAnim.slow(model: Model, seconds: number, rate: number)
	local t = tracked[model]
	if t then
		t.slowUntil, t.slowRate = clock + math.clamp(seconds, 0, 1), math.clamp(rate, 0.1, 1)
	end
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
		if ch and not (fx == "drawBlade" and alreadyDrawn(ch, "swing", d.combo, d.node)) then
			if fx == "swing" and d.heavy then
				-- (a heavy blow was drawn from its wind-up: this is only what it struck)
				local t = PlayerAnim.attach(ch)
				if t and t.swing and t.swing.heavy then
					return
				end
			end
			PlayerAnim.swing(ch, { node = if fx == "drawBlade" then d.node else nil, dur = d.duration, contact = tonumber(d.contact), combo = d.combo, heavy = d.heavy == true or fx == "plunge", style = if fx == "plunge" then "slam" else nil, element = d.element, power = d.power })
		end
	elseif fx == "windup" then
		local ch = characterOf(d.player)
		if ch and not alreadyDrawn(ch, "windup", nil) then
			PlayerAnim.windup(ch, tonumber(d.time), d.move)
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
			if p == me then
				localModel = ch
			end
			task.defer(function()
				if PlayerAnim.want(ch) and p == me then
					-- (quick anims) the first blow's poses worked out now, and again
					-- whenever the weapon in hand changes
					PlayerAnim.warm(ch)
				end
				if p == me then
					pcall(function()
						ch:GetAttributeChangedSignal("WeaponFamily"):Connect(function()
							PlayerAnim.warm(ch)
						end)
					end)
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
		if PlayerAnim.first then
			pcall(PlayerAnim.first, dt) -- (what they ride moves before they do: client/RideModels)
		end
		PlayerAnim.step(math.min(dt, 0.1))
	end)
	PlayerAnim.running = true
end

return PlayerAnim
