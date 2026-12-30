--[[
	THE ONES THAT GOT AWAY (BitLeveling), every one ORIGINAL: twelve monsters with a name, one to a life
	(Games/BitLeveling/GotAway, GotAwayWho). The same tables as Hunter/MonsterKin, which takes these in.
	Bodies: Hunter/GotAwayPack and Hunter/GotAwaySolids (tools/blender/mk_gotaway.py; the sizes here are its own).
	The rank a body is dressed for is the meeting's: 1 as it first came, 2 with your mark, 3 with what it took,
	4 with everything it ever took. What they do: server/HunterLive/GotAway.
]]
local Kin = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local C, A, EYE = rgb(96, 104, 124), rgb(226, 186, 96), rgb(255, 226, 150)
Kin.STYLE = {
	-- (`story`: nothing picks one of these by itself, Hunter/Monsters.STORY)
	ga_cast = { gait = "biped", c = C, a = A, eye = EYE, atk = "swing", story = true, b = { plan = "golem" } },
}
local function row(id: string, beh: string, name: string, s: number, gait: string, c: Color3, a: Color3, eye: Color3, speed: number): any
	return { id, "ga_cast", 2, "leader", beh, name, { s = s, gait = gait, c = c, a = a, eye = eye, atk = "swing", speed = speed, sp = { "cleave" } } }
end
Kin.ROWS = {
	row("ga_latchkey", "melee", "Latchkey", 1.45, "quad", rgb(92, 104, 128), rgb(232, 186, 70), rgb(240, 244, 250), 22),
	row("ga_threecount", "brute", "Old Threecount", 1.5, "biped", rgb(40, 62, 118), rgb(214, 168, 78), rgb(255, 190, 80), 18),
	row("ga_thankyou", "brute", "Mister Thankyou", 1.5, "stomp", rgb(96, 58, 104), rgb(222, 178, 70), rgb(250, 236, 190), 17),
	row("ga_shears", "melee", "Auntie Shears", 2, "hexapod", rgb(226, 224, 208), rgb(150, 96, 176), rgb(200, 240, 210), 20),
	row("ga_sayagain", "melee", "Sayagain", 2.3, "flyer", rgb(40, 38, 56), rgb(214, 160, 62), rgb(255, 214, 90), 22),
	row("ga_doorstep", "brute", "Doorstep", 2.1, "quad", rgb(118, 128, 92), rgb(178, 74, 58), rgb(255, 214, 120), 13),
	row("ga_sevenlights", "melee", "Sevenlights", 1.45, "quad", rgb(236, 234, 226), rgb(255, 186, 92), rgb(255, 220, 150), 22),
	row("ga_raincoat", "brute", "Raincoat", 2.4, "hop", rgb(60, 142, 132), rgb(246, 200, 60), rgb(255, 226, 110), 17),
	row("ga_nobody", "melee", "Sir Nobody", 1.45, "biped", rgb(150, 168, 196), rgb(92, 214, 232), rgb(120, 230, 250), 19),
	row("ga_tumbledown", "melee", "Tumbledown Tom", 1.9, "float", rgb(232, 214, 178), rgb(206, 62, 62), rgb(90, 170, 240), 20),
	row("ga_nib", "melee", "Nib", 1.1, "biped", rgb(104, 158, 74), rgb(176, 62, 58), rgb(255, 222, 80), 20),
	row("ga_sunday", "brute", "Sunday", 1.75, "quad", rgb(236, 226, 204), rgb(86, 122, 190), rgb(120, 190, 250), 16),
}
Kin.FAMILIES = {
	ga_cast = {
		name = "The Ones That Got Away", canon = false,
		note = "ORIGINAL: this game's own.",
		habitat = "Wherever you are, sooner or later.",
		behaviour = "It comes when you've just won. It takes one thing and leaves, and it doesn't forget you.",
		weakness = "It never forgets how you beat it back. So next time, do something else.",
		text = "Every Hunter has one. Ask the old ones about theirs, and they look at the door first.",
	},
}
Kin.KINDS = {
	ga_latchkey = { text = "A gray wolf with one white eye and a door chain round its neck. You hear the chain before you see the wolf." },
	ga_threecount = { text = "A bull in a blue coat, one horn broken, three white stripes down his face. He counts to three, out loud, and on three he comes." },
	ga_thankyou = { text = "A troll in a top hat with a sack full of other people's things. He says thank you for all of them." },
	ga_shears = { text = "A pale mantis in round glasses, with needles in her hair. She hums while she measures you." },
	ga_sayagain = { text = "A great black bird with one eye tied up and an old horn on its back. It says the last thing somebody said, in their voice." },
	ga_doorstep = { text = "A tortoise with a little house on its back. There is a light on. Nobody has ever seen who lives there." },
	ga_sevenlights = { text = "A white stag with seven candles in its black antlers. It bows to you before it starts." },
	ga_raincoat = { text = "A toad as big as a van in a yellow raincoat. First it rains indoors. Then you hear the chuckle." },
	ga_nobody = { text = "A suit of armor with nobody in it and no arms on it. The sword floats. He waits until you're back on your feet." },
	ga_tumbledown = { text = "A wooden puppet in a paper crown. His strings are cut, and he dances anyway, never on the beat." },
	ga_nib = { text = "A goblin with a cooking pot for a helmet, who says he's a king. He is bigger every time." },
	ga_sunday = { text = "A cream-colored bear in a striped nightcap. It falls asleep in the middle of a fight. Don't be near when it wakes up." },
}
Kin.FOES = { ga_cast = "foe_giants" }
Kin.HOME = { ga_cast = "cavern" }
Kin.TROPHY = { ga_cast = { name = "torn corner", pay = 1.2 } }

return Kin
