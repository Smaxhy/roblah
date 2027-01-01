--[[
	THE SYSTEM, ITS FOUR GUARDIANS AND WHAT STANDS IN THE HALLS ABOVE (BitLeveling, shared; the dungeon beneath,
	docs/DUNGEON_BENEATH.md). All ORIGINAL. Their bodies are Hunter/SystemPack (tools/blender/mk_system.py), their
	stand-in shapes Hunter/SystemSolids, how they move client/Beneath/Anim, what they do server/HunterLive/Beneath.
	`story`: no Gate, no break and no hunt ever picks one of them.

	The same tables as Hunter/MonsterKin, which takes these in. `s` is the size the body was made at (mk_system.KINDS).
	THE SYSTEM's body has three looks, one at a time: its model's SysForm ("calm", "combat", "broken"; MonsterKit.shows).

	JOINTS (the same in every one that has them): Body (the hips) > Torso > Chest > Head; ArmR > ForeR > HandR;
	LegR > ShinR > FootR, and the same with L; Weapon in the right hand, WeaponL in the left.
		the_system     IndexR > IndexR2, MiddleR, RestR (the last two fingers), ThumbR, and with L
		               Halo > Ring1 Ring2 Ring3 Ring4            the rings, from the smallest to the largest, each
		               in the pieces it is broken into (Ring1a Ring1b, Ring2a b, Ring3a b c, Ring4a b c); Gaze: its eyes
		               Mantle > Drape > Drape2, StoleR, StoleL   calm
		               PlSh* PlCh* PlFo* PlTh* PlSn* PlBack PlHead (* = R, L)   combat: its armour
		               SplitR SplitL Core > CoreRing, Loose1 .. Loose8   broken
		sys_sentinel   PlSh*                                     sys_judicator  RobeF RobeB RobeR RobeL, FrameHead,
		sys_hollow     ClothB ClothF ClothR ClothL                              FrameHead2, FrameR, FrameL, and fingers
		sys_architect  ArmR2 > ForeR2 > HandR2 and L2, Crown > Block1 .. Block6, Plumb1 .. Plumb3, RobeF RobeB
		sys_shard      Body > Iris, LidU, LidD, Bit1 .. Bit5, Arc (the half ring round it)
	POINTS (Attachments by these names): Eyes; the_system Palm PalmL Pinch Heart; Tip (a weapon's end), TipL,
	sys_sentinel Grip2 Edge.
]]
local Kin = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local PLAN = { plan = "golem" } -- (only for a place with no bodies at all: every one of these has its own)
local STONE, VEIN, WHITE = rgb(58, 56, 68), rgb(226, 228, 255), rgb(255, 255, 255)

Kin.STYLE = {
	beneath = { gait = "biped", c = STONE, a = VEIN, eye = WHITE, atk = "swing", story = true, b = PLAN },
}

Kin.ROWS = {}
local function R(id: string, role: string, beh: string, name: string, o: any)
	o.sp = o.sp or {}
	table.insert(Kin.ROWS, { id, "beneath", 6, role, beh, name, o })
end
-- the two that stand in the halls
R("sys_vigil", "warrior", "melee", "Vigil", { s = 1.6, reach = 9, speed = 15, sp = { "cleave", "charge" } })
R("sys_shard", "caster", "caster", "Shard", { s = 1.1, gait = "float", speed = 14, sp = { "shard" }, basic = "shard", atk = "cast" })
-- the guardians, and who they guard (server/HunterLive/Beneath/Guardians and Fight start everything they do)
R("sys_sentinel", "leader", "brute", "The Sentinel", { s = 3.6, reach = 16, speed = 13, atk = "slam" })
R("sys_judicator", "leader", "caster", "The Judicator", { s = 3.3, speed = 11, atk = "cast" })
R("sys_hollow", "leader", "melee", "The Hollow", { s = 2.6, speed = 26, atk = "claw" })
R("sys_architect", "leader", "brute", "The Architect", { s = 3.1, reach = 14, speed = 12, atk = "slam" })
R("the_system", "leader", "brute", "THE SYSTEM", { s = 6, reach = 22, speed = 12, atk = "slam" })

Kin.FAMILIES = {
	beneath = {
		name = "What Is Beneath", canon = false,
		note = "ORIGINAL: this game's own, and on no map.",
		habitat = "Under the last Gate. Nobody has ever written down where.",
		behaviour = "They don't hunt and they don't guard treasure. They keep everything the way it is.",
		weakness = "It expects what you did last time. Do something else.",
		text = "Black stone, cracked through, and something pale behind the cracks. It was there before the first Gate.",
	},
}

Kin.KINDS = {
	sys_vigil = { text = "A statue, until you've walked past it. Then there's an empty plinth." },
	sys_shard = { text = "A stone eye that hangs in the air and looks. When the lids open wide, don't be where it's looking." },
	sys_sentinel = { text = "The first of four. All plate, and a blade with no point to it. That blade was never meant for a fight." },
	sys_judicator = { text = "The second. It holds its arms out like a scale, and it has already decided." },
	sys_hollow = { text = "The third. Where a face would be there's a hole. Watch the shadows, not the hole." },
	sys_architect = { text = "The fourth. It built the floor you're standing on, and it can build it somewhere else." },
	the_system = { text = "Nobody made it and nobody put it in charge. It opens the Gates, it gives out the levels, and it has never been wrong before." },
}

Kin.FOES = { beneath = "foe_giants" }
Kin.HOME = { beneath = "cavern" }
Kin.TROPHY = { beneath = { name = "pale splinter", pay = 1.9 } }

return Kin
