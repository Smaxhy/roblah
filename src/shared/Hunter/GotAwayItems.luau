--[[
	WHAT IS LEFT OF THE ONE THAT GOT AWAY (BitLeveling, ORIGINAL items): twelve weapons, one off each of them
	(Games/BitLeveling/GotAwayWho), given at its den and nowhere else: never in a hoard, a shop or a workshop. Data
	only: Hunter/WeaponsGate takes the rows in among its own, so a card, a stat line, the Forge and a save know them
	like any other. B-grade, and no stronger than another named one of B. Their models are put together from the
	packs' own pieces: tools/blender/gotaway_arms.py.

		LIST, BUFFS, TRAITS, TRAIT_OF    as Hunter/CarnivalItems has them
]]
local function rgb(r: number, g: number, b: number): { number }
	return { r, g, b }
end
local G = {}
-- (c: the blade, the grip, the trim, the light: the colors of whoever it came off)
G.LIST = {
	{ id = "ga_whiteeye", name = "The Night Latch", family = "daggers", element = "frost", foe = "ga_latchkey", who = "Latchkey", c = { rgb(238, 232, 214), rgb(74, 84, 108), rgb(232, 186, 70), rgb(214, 236, 250) }, desc = "Two of Latchkey's teeth on a door chain. They wait, and then they don't." },
	{ id = "ga_count", name = "Threecount", family = "warhammer", element = "earth", foe = "ga_threecount", who = "Old Threecount", c = { rgb(72, 96, 158), rgb(40, 40, 60), rgb(214, 168, 78), rgb(255, 190, 80) }, desc = "The broken horn on a bell's iron. It hits hardest on three." },
	{ id = "ga_manners", name = "Good Manners", family = "axe", element = "none", foe = "ga_thankyou", who = "Mister Thankyou", c = { rgb(196, 62, 58), rgb(96, 58, 104), rgb(244, 238, 224), rgb(250, 224, 150) }, desc = "A street sign with an edge on it. PLEASE is on one side. THANK YOU is on the other." },
	{ id = "ga_fitting", name = "The Last Fitting", family = "scythe", element = "none", foe = "ga_shears", who = "Auntie Shears", c = { rgb(214, 220, 226), rgb(110, 74, 128), rgb(196, 150, 214), rgb(206, 244, 216) }, desc = "One half of her shears on a curtain pole. It cuts clean, and never the wrong thing." },
	{ id = "ga_echo", name = "The Second Voice", family = "recurve", element = "wind", foe = "ga_sayagain", who = "Sayagain", c = { rgb(58, 56, 88), rgb(40, 38, 56), rgb(214, 160, 62), rgb(255, 214, 90) }, desc = "Its longest feather, strung. Every shot is followed by a smaller one that says the same thing." },
	{ id = "ga_doorknock", name = "The Knocker", family = "gauntlets", element = "earth", foe = "ga_doorstep", who = "Doorstep", c = { rgb(134, 144, 108), rgb(84, 62, 46), rgb(178, 74, 58), rgb(255, 214, 120) }, desc = "The brass off the little front door, one for each hand. Knock first." },
	{ id = "ga_lastlight", name = "The Last Candle", family = "staff", element = "fire", foe = "ga_sevenlights", who = "Sevenlights", c = { rgb(52, 48, 74), rgb(74, 66, 92), rgb(226, 190, 120), rgb(255, 176, 74) }, desc = "One black antler with its flame still on it. The wind can't do a thing about it." },
	{ id = "ga_downpour", name = "Downpour", family = "spear", element = "frost", foe = "ga_raincoat", who = "Raincoat", c = { rgb(246, 200, 60), rgb(60, 142, 132), rgb(38, 104, 116), rgb(186, 236, 250) }, desc = "Its best umbrella, shut. Shake it once before you use it." },
	{ id = "ga_again", name = "Again", family = "greatsword", element = "none", foe = "ga_nobody", who = "Sir Nobody", c = { rgb(170, 186, 210), rgb(52, 74, 122), rgb(112, 128, 158), rgb(92, 214, 232) }, desc = "His sword. It never touched anything it didn't mean to. Say the word before you swing it." },
	{ id = "ga_offbeat", name = "Off the Beat", family = "flail", element = "none", foe = "ga_tumbledown", who = "Tumbledown Tom", c = { rgb(232, 214, 178), rgb(150, 48, 50), rgb(206, 62, 62), rgb(240, 200, 90) }, desc = "His cut strings, with a wooden hand on the end. It never lands when they think it will." },
	{ id = "ga_ladle", name = "The Royal Ladle", family = "mace", element = "none", foe = "ga_nib", who = "Nib", c = { rgb(196, 200, 210), rgb(126, 44, 46), rgb(176, 62, 58), rgb(255, 208, 84) }, desc = "It has been a scepter for longer than it was a spoon. You try telling him." },
	{ id = "ga_wakeup", name = "The Wake-Up Call", family = "hammer", element = "none", foe = "ga_sunday", who = "Sunday", c = { rgb(120, 156, 214), rgb(150, 108, 72), rgb(226, 178, 84), rgb(190, 226, 255) }, desc = "The clock off its back, on a bedpost. It goes off when it lands." },
}
for _, w in G.LIST do
	w.grade, w.kit, w.p, w.place = 4, w.id, {}, { "gotaway" }
	w.where = "the den of " .. w.who
end
-- (each its own small buff, of the kinds every weapon has: Hunter/WeaponBuffs)
G.BUFFS = {
	ga_whiteeye = { "Patience", "crit" },
	ga_count = { "And Three", "nova" },
	ga_manners = { "After You", "execute" },
	ga_fitting = { "Measured Twice", "precision" },
	ga_echo = { "Said Again", "echo" },
	ga_doorknock = { "Three Knocks", "haste" },
	ga_lastlight = { "Still Lit", "mana" },
	ga_downpour = { "Bad Weather", "chain" },
	ga_again = { "Again!", "finisher" },
	ga_offbeat = { "Where You Aren't", "fury" },
	ga_ladle = { "By Order of the King", "ward" },
	ga_wakeup = { "Five More Minutes", "mark" },
}
G.TRAITS = {}
G.TRAIT_OF = {}
return G
