--[[
	THE KETTLEKIN (BitLeveling, shared; the lava arc, docs/LAVA_ARC.md): what lives on Kettlehorn. All ORIGINAL.
	Their bodies are Hunter/LavaPack (tools/blender/mk_lava.py, designs in lava_kin.py), their stand-in shapes
	Hunter/LavaSolids, their attacks Hunter/LavaAttacks, how they move client/LavaAnim, how they fight
	server/HunterLive/LavaKinWays.

		kettlekin       what the mountain made: slag with a fire inside
		lowharbor       what the town under the sea left behind: glass, copper and lamps
		kettle_lords    the four with a name: Rivermaw, the Glazier, Thrum, Old Bellows
	All three are `story`: no Gate, no break and no hunt ever picks one of them, only the island does.

	The same tables as Hunter/MonsterKin, which takes these in. `s` is the size the body was made at (mk_lava.KINDS).
]]
local Attacks = require(script.Parent:WaitForChild("LavaAttacks")) :: any
local Kin = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local PLAN = { plan = "golem" } -- (only for a place with no bodies at all: every one of these has its own)
local CRUST, FIRE, EYE = rgb(66, 60, 68), rgb(255, 138, 44), rgb(255, 224, 138)

Kin.STYLE = {
	kettlekin = { gait = "biped", c = CRUST, a = FIRE, eye = EYE, atk = "swing", story = true, b = PLAN },
	lowharbor = { gait = "biped", c = rgb(48, 84, 94), a = rgb(202, 124, 72), eye = rgb(255, 216, 122), atk = "swing", story = true, b = PLAN },
	kettle_lords = { gait = "biped", c = CRUST, a = FIRE, eye = rgb(255, 240, 176), atk = "slam", story = true, b = PLAN },
}

Kin.ROWS = {}
local function R(id: string, fam: string, rank: number, role: string, beh: string, name: string, o: any)
	o.sp = o.sp or Attacks.of(id)
	table.insert(Kin.ROWS, { id, fam, rank, role, beh, name, o })
end
R("kk_slagling", "kettlekin", 5, "swarm", "swarm", "Slagling", { s = 0.95, c = CRUST, a = FIRE, eye = EYE, atk = "claw", speed = 19 })
R("kk_crustback", "kettlekin", 5, "brute", "brute", "Crustback", { s = 1.45, gait = "crawler", c = CRUST, a = FIRE, eye = EYE, atk = "slam", speed = 14 })
R("kk_candlewing", "kettlekin", 5, "flier", "flier", "Candlewing", { s = 1.25, gait = "flyer", c = rgb(110, 76, 60), a = FIRE, eye = EYE, atk = "claw", speed = 21 })
R("kk_tumbler", "kettlekin", 5, "warrior", "melee", "Tumbler", { s = 1.15, c = rgb(70, 54, 58), a = FIRE, eye = EYE, atk = "kick", speed = 22 })
R("kk_slaghulk", "kettlekin", 6, "brute", "brute", "Slaghulk", { s = 1.9, gait = "stomp", c = CRUST, a = FIRE, eye = EYE, atk = "slam", speed = 12, sum = "kk_slagling", sp = { "kv_ladle", "kv_set", "kv_pour", "split" } })
R("kk_cindereel", "kettlekin", 6, "ambusher", "melee", "Cindereel", { s = 1.35, gait = "slither", c = CRUST, a = FIRE, eye = EYE, atk = "bite", speed = 20 })
R("kk_ashcoat", "kettlekin", 6, "ambusher", "melee", "Ashcoat", { s = 1.45, gait = "quad", c = rgb(158, 148, 142), a = CRUST, eye = rgb(255, 154, 58), atk = "bite", speed = 24 })
R("kk_paneknight", "lowharbor", 6, "warrior", "melee", "Pane Knight", { s = 1.45, c = rgb(72, 62, 90), a = rgb(70, 170, 164), eye = rgb(255, 202, 106), atk = "thrust", speed = 16 })
R("kk_lamplighter", "lowharbor", 6, "shaman", "healer", "Lamplighter", { s = 1.35, c = rgb(48, 84, 94), a = rgb(202, 124, 72), eye = rgb(255, 216, 122), atk = "cast", basic = "kv_wick", range = 24 })
R("kk_whistlepot", "lowharbor", 6, "warrior", "melee", "Whistlepot", { s = 1.4, gait = "quad", c = rgb(202, 124, 72), a = rgb(92, 160, 144), eye = EYE, atk = "bite", speed = 17 })
R("kk_hookhand", "lowharbor", 6, "warrior", "brute", "Hookhand", { s = 1.6, c = rgb(214, 192, 150), a = rgb(92, 160, 144), eye = rgb(255, 176, 74), atk = "slam", speed = 13 })
R("kk_thumper", "lowharbor", 6, "elite", "brute", "Thumper", { s = 1.35, gait = "stomp", c = CRUST, a = rgb(202, 124, 72), eye = rgb(255, 216, 122), atk = "slam", speed = 14 })
-- the four with a name: the island stands them up (server/HunterLive/IslandDrum, IslandBlow, IslandBellows)
R("kk_rivermaw", "kettle_lords", 6, "leader", "brute", "Rivermaw", { s = 3, gait = "slither", c = CRUST, a = FIRE, eye = rgb(255, 240, 176), atk = "bite", speed = 17 })
R("kk_glazier", "kettle_lords", 6, "leader", "brute", "The Glazier", { s = 2.9, c = rgb(48, 84, 94), a = rgb(70, 170, 164), eye = rgb(255, 216, 122), atk = "cast", speed = 13 })
R("kk_thrum", "kettle_lords", 6, "leader", "brute", "Thrum", { s = 3.3, c = rgb(42, 38, 46), a = rgb(92, 160, 144), eye = rgb(255, 216, 122), atk = "slam", speed = 13 })
R("kk_bellows", "kettle_lords", 6, "leader", "brute", "Old Bellows", { s = 7.5, gait = "stomp", c = CRUST, a = FIRE, eye = rgb(255, 240, 176), atk = "slam", speed = 8 })

Kin.FAMILIES = {
	kettlekin = {
		name = "Kettlekin", canon = false,
		note = "ORIGINAL: this game's own, and only on Kettlehorn.",
		habitat = "Kettlehorn, the island that came up out of the sea.",
		behaviour = "Every one of them is a crust with a fire inside. What it does with the fire is up to it.",
		weakness = "Ice and water. A cold one is slow, and a crust that cools too fast cracks open.",
		text = "The mountain drips, and some of the drips get up. They keep close to the heat, and they hate the tide.",
	},
	lowharbor = {
		name = "The Lights of Lowharbor", canon = false,
		note = "ORIGINAL: this game's own, and only on Kettlehorn.",
		habitat = "The drowned town on Kettlehorn's back.",
		behaviour = "They do the work they did before the water came: they guard, they light the lamps, they boil the tea.",
		weakness = "None of them turns around fast. Go for the back, and put the lamps out first.",
		text = "Lowharbor was a town of glass and copper, and it sank in one night. Nobody told its lamps.",
	},
	kettle_lords = {
		name = "The Four of Kettlehorn", canon = false,
		note = "ORIGINAL: this game's own, and only on Kettlehorn.",
		habitat = "Kettlehorn: the river, the glass house, the drum hall and the crater.",
		behaviour = "Each of them keeps time in its own way. Watch for the pattern before you hit back.",
		weakness = "Patience. Every one of them has to breathe.",
		text = "The town had a lullaby to keep the mountain asleep. Then somebody forgot how it went.",
	},
}

Kin.KINDS = {
	kk_slagling = { text = "A drip that got up and grew teeth. Alone it's nothing. It's never alone." },
	kk_crustback = { text = "A crab in a shell of cold lava. The shell shuts out almost everything, and it opens when it strikes." },
	kk_candlewing = { text = "A moth with a wick for a tail. The closer it is to burning out, the brighter it gets. Don't stand by for the end." },
	kk_tumbler = { text = "An imp that rides one rock its whole life. Take the rock and it just stands there, very upset." },
	kk_slaghulk = { text = "So much slag that it can't hold itself together. Cut it in half and you have two problems." },
	kk_cindereel = { text = "It swims in what would kill you. Watch the glow: it rises right before the eel does." },
	kk_ashcoat = { text = "A hound with a coat of ash. In a cloud you can't see it. You can see its eyes." },
	kk_paneknight = { text = "The town guard, cast in window glass. The shield turns every blow from the front." },
	kk_lamplighter = { text = "It walks the same round every night and lights what has gone out. That goes for its friends too." },
	kk_whistlepot = { text = "The big kettle from the harbor kitchen. When it whistles, step to the side." },
	kk_hookhand = { text = "A diver who went down to look and never came up. Something else is wearing the suit now." },
	kk_thumper = { text = "One of the drum hall's own. Three beats, each farther out. Walk in behind the first." },
	kk_rivermaw = { text = "The mother of every eel in the river. The river is not in her way. She is the river." },
	kk_glazier = { text = "He made every window in Lowharbor. He's still working on the last one, and he needs more sand." },
	kk_thrum = { text = "The town's drummer. He played the mountain to sleep for forty years. Then he learned another song." },
	kk_bellows = { text = "It's not on the mountain. It is what the mountain breathes with." },
}

Kin.FOES = { kettlekin = "foe_kettlekin", lowharbor = "foe_kettlekin", kettle_lords = "foe_kettlekin" }
Kin.HOME = { kettlekin = "forge", lowharbor = "forge", kettle_lords = "forge" }
Kin.TROPHY = {
	kettlekin = { name = "warm slag", pay = 1.35 },
	lowharbor = { name = "harbor glass", pay = 1.4 },
	kettle_lords = { name = "kettle stone", pay = 1.7 },
}

return Kin
