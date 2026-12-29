--[[
	THE NIGHT CARNIVAL'S CREATURES (BitLeveling): fifteen of them, every one ORIGINAL, from a finished art pack.
	Their bodies are Hunter/CarnivalPack (tools/blender/mk_carnival.py, from tools/blender/sources/carnival), their
	stand-in shapes Hunter/CarnivalSolids, their attacks Hunter/CarnivalAttacks, how they move client/CarnivalAnim.

		carnival        the twelve you meet in the show, E to S
		carnival_cast   its stars: Tollbelly (B) and Votive (A), who keep the middle of it, and The Last Guest (S).
		                `story`: nothing picks one of these by itself (Hunter/Monsters.STORY)

	The same tables as Hunter/MonsterKin, which takes these in: STYLE, ROWS, FAMILIES, KINDS, FOES, HOME, TROPHY.
	`s` is the size the body was made at (mk_carnival.KINDS): at that size it is as tall as in the pack, and its
	attacks are as wide as they say. An S-rank one keeps its fourth act (`late`) for when it is hurt.
]]
local Attacks = require(script.Parent:WaitForChild("CarnivalAttacks")) :: any
local Kin = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local PLAN = { plan = "puppet" } -- (only for a place with no bodies at all: every one of these has its own)

Kin.STYLE = {
	carnival = { gait = "biped", c = rgb(150, 62, 76), a = rgb(238, 214, 170), eye = rgb(255, 196, 96), atk = "swing", b = PLAN },
	carnival_cast = { gait = "biped", c = rgb(150, 62, 76), a = rgb(238, 214, 170), eye = rgb(255, 196, 96), atk = "swing", story = true, b = PLAN },
}

Kin.ROWS = {}
local function R(id: string, fam: string, rank: number, role: string, beh: string, name: string, o: any)
	o.sp = o.sp or Attacks.of(id)
	table.insert(Kin.ROWS, { id, fam, rank, role, beh, name, o })
end
R("stubbit", "carnival", 1, "swarm", "swarm", "Stubbit", { s = 0.9, gait = "hop", c = rgb(222, 88, 82), a = rgb(255, 228, 183), eye = rgb(67, 255, 226), atk = "bite" })
-- (skates in, swipes with a fan, throws its thread and wax. Not "ranged": nobody hangs back in an E-rank Gate, and it would never come out there)
R("wickskate", "carnival", 1, "flier", "flier", "Wickskate", { s = 1, gait = "biped", c = rgb(66, 122, 116), a = rgb(233, 160, 68), eye = rgb(255, 71, 106) })
R("ratchet", "carnival", 2, "ambusher", "melee", "Ratchet Smile", { s = 1.4, gait = "quad", c = rgb(87, 163, 136), a = rgb(205, 128, 64), eye = rgb(255, 83, 112), atk = "bite" })
R("vesperlace", "carnival", 2, "flier", "flier", "Vesperlace", { s = 1.3, gait = "flyer", c = rgb(120, 58, 98), a = rgb(235, 166, 82), eye = rgb(91, 255, 255), atk = "claw" })
R("drub", "carnival", 3, "brute", "brute", "Drub of the Red Row", { s = 1.45, gait = "biped", c = rgb(196, 62, 66), a = rgb(233, 165, 69), eye = rgb(67, 255, 226), atk = "slam" })
R("selvage", "carnival", 3, "shaman", "healer", "Madam Selvage", { s = 1.5, gait = "biped", c = rgb(120, 58, 98), a = rgb(255, 234, 194), eye = rgb(91, 255, 255), atk = "cast", basic = "cv_loose", range = 20 })
R("hushpipe", "carnival", 4, "brute", "caster", "Hushpipe", { s = 1.7, gait = "slither", c = rgb(73, 128, 122), a = rgb(233, 160, 68), eye = rgb(255, 71, 106), atk = "slam", basic = "cv_roof", range = 30, speed = 10 })
R("giltstride", "carnival", 4, "warrior", "melee", "Giltstride", { s = 1.8, gait = "quad", c = rgb(233, 168, 74), a = rgb(112, 53, 85), eye = rgb(86, 244, 253), atk = "horn", speed = 21 })
R("sundial", "carnival", 5, "brute", "brute", "Sun off its Axle", { s = 2.2, gait = "golem", c = rgb(233, 165, 69), a = rgb(232, 89, 83), eye = rgb(67, 255, 226), atk = "slam", speed = 17 })
R("snips", "carnival", 5, "ambusher", "melee", "Snips on Stilts", { s = 1.8, gait = "biped", c = rgb(50, 164, 156), a = rgb(237, 176, 96), eye = rgb(255, 102, 65), atk = "peck", speed = 19 })
R("pavilion", "carnival", 6, "summoner", "melee", "The Crawling Pavilion", { s = 2.3, gait = "spider", c = rgb(182, 86, 131), a = rgb(255, 234, 194), eye = rgb(91, 255, 255), atk = "whip", sum = "stubbit", speed = 13, sp = { "cv_stake", "cv_carpet", "cv_seam" }, late = "cv_side" })
R("brassmaw", "carnival", 6, "brute", "melee", "Brassmaw", { s = 2.4, gait = "quad", c = rgb(196, 128, 56), a = rgb(255, 189, 75), eye = rgb(129, 254, 250), atk = "bite", speed = 20, sp = { "cv_hoop", "cv_roar", "cv_chase" }, late = "cv_sparks" })
-- the show's own three: they are stood up by the place (Games/BitLeveling/DungeonPlaces' carnival)
R("tollbelly", "carnival_cast", 4, "leader", "brute", "Tollbelly, Keeper of Coats", { s = 3.2, gait = "stomp", c = rgb(38, 150, 136), a = rgb(219, 135, 64), eye = rgb(255, 194, 43), atk = "slam", speed = 13 })
R("votive", "carnival_cast", 5, "leader", "brute", "Votive, the Mute Choir", { s = 3.2, gait = "biped", c = rgb(88, 54, 110), a = rgb(255, 234, 194), eye = rgb(235, 166, 82), atk = "cast", speed = 13 })
R("last_guest", "carnival_cast", 6, "leader", "brute", "The Last Guest", { s = 5, gait = "biped", c = rgb(101, 40, 79), a = rgb(234, 163, 72), eye = rgb(90, 255, 242), atk = "slam", speed = 12 })

Kin.FAMILIES = {
	carnival = {
		name = "Carnival Folk", canon = false,
		note = "ORIGINAL: carnival folk are this game's own: the rides, coats and puppets of a show that never closed.",
		habitat = "E to S Gates: the Night Carnival.",
		behaviour = "Every one of them has an act, and it's always the same act. Learn it once and you know where to stand.",
		weakness = "They bow first. When one of them winds up, the floor shows you where not to be.",
		text = "Tickets with teeth, a drum that plays itself, a carousel hart with the pole still in its back. They aren't hungry. They just can't let anyone go home.",
	},
	carnival_cast = {
		name = "The Stars of the Show", canon = false,
		note = "ORIGINAL: this game's own.",
		habitat = "The Night Carnival: one keeps the coats, one leads the choir, one has the best seat in the house.",
		behaviour = "Bigger acts, and longer ones. The last of them stops to take a bow.",
		weakness = "Patience. None of them can stand a quiet house.",
		text = "The names on the poster. The paint has run, but you can still read all three.",
	},
}

Kin.KINDS = {
	stubbit = { text = "A ticket punch with rabbit feet and one half-used ear. It hops twice, then it bites." },
	wickskate = { text = "A lost lantern that skates on three wire feet. It drops hot wax and flies off in a draft." },
	ratchet = { text = "A wooden ride crocodile in a tiny hat. It hides under loose boards with only the hat showing." },
	vesperlace = { text = "A velvet moth with two painted eyes. It hides its friends in dust and dives low." },
	drub = { text = "A drum that marches and beats its own chest. Stand close, where the beat can't reach." },
	selvage = { text = "A walking dressmaker with a doll on each hand. She stitches the others back together." },
	hushpipe = { text = "A snail with a broken brass organ for a shell. The pipes still know the way home." },
	giltstride = { text = "A carousel hart that tore free of its track. The pole is still in its saddle." },
	sundial = { text = "The hub of a broken sky wheel, still rolling. It wants the last hands that pushed it." },
	snips = { text = "A long-legged usher with a bill like scissors. It folds itself into the dark above you." },
	pavilion = { text = "A rotten big top that walks on eight legs. There's a white face under the roof." },
	brassmaw = { text = "A furnace lion with the sun for a mane. It still guards a ring of fire that went out." },
	tollbelly = { text = "A huge toad who keeps the cloakroom. What you leave with it goes in the safe under its chin, and stays there." },
	votive = { text = "Four arms and a choir of candles. It has no voice, so it borrows theirs." },
	last_guest = { text = "An empty seat that learned to wear a crown. It wants the whole city to stay for one more act." },
}

Kin.FOES = { carnival = "foe_carnival", carnival_cast = "foe_carnival" }
Kin.HOME = { carnival = "carnival", carnival_cast = "carnival" }
Kin.TROPHY = {
	carnival = { name = "gold ticket stub", pay = 1.35 },
	carnival_cast = { name = "faded playbill", pay = 1.6 },
}

return Kin
