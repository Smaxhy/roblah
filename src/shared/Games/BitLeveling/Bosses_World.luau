--[[
	THE WORLD'S STORY: ITS BOSSES (BitLeveling, ORIGINAL GAME CONTENT). Bosses.luau merges these.
	Every one comes at every rank (ws_<id>_<e..s>), so the card that sends a Hunter in can send
	them to the part of the fight that fits their licence: the Association never sends anyone
	where they can't come back from (WorldStory.luau deals the card of the Hunter's own rank).

		isle_knight   the Glasswing Knight: the beach on Saltwind Island (the island arc)
		isle_queen    the Glasswing Queen: the hive's heart on Saltwind Island
		herald        the Crowned Herald: the first of the Old Crowns' host through (the invasion)
		tide, stone, thorn   the Old Crowns themselves: the Drowned Queen, the Stone King and the
		              Thorn Mother, each on their own front
		far_ash, far_flood, far_frost, far_sand, far_silent   the five disasters abroad
		break         the keeper of a Dungeon Break that wrecks a district at home

	The numbers are the rank's (the theme bosses' table in Bosses.luau), a little more for the
	arcs' last fights. Nothing here is a canon monster, Monarch or person.
]]

local RANK = { "e", "d", "c", "b", "a", "s" }
local TB = {
	{ hp = 100, coins = 2, base = 6, coinPower = 3, p1 = 6, p2 = 4, pb = 1, pp = 2 },
	{ hp = 160, coins = 2, base = 9, coinPower = 4, p1 = 9, p2 = 5, pb = 2, pp = 2 },
	{ hp = 235, coins = 3, base = 14, coinPower = 5, p1 = 14, p2 = 7, pb = 3, pp = 3 },
	{ hp = 370, coins = 3, base = 24, coinPower = 6, p1 = 20, p2 = 10, pb = 4, pp = 4 },
	{ hp = 620, coins = 4, base = 26, coinPower = 8, p1 = 28, p2 = 15, pb = 6, pp = 6 },
	{ hp = 1050, coins = 4, base = 55, coinPower = 11, p1 = 44, p2 = 25, pb = 6, pp = 6 },
}

-- { name, title, family, temper, cause, hpMul, { move1 }, { move2 }, phase line, last line?, barks }
-- a move: { id, name, text, status? }
local DEFS = {
    breaker={
        "The Bell Eater", "Undertow", "aquatic", "cunning", "Lost to The Bell Eater", 1.13,
        {"breaker_one","Keelbreaker","rolls the station over like a boat","tremor"},
        {"breaker_two","Dead Air","steals the sound of your next breath","sinking"},
        "Those lights are teeth. Run!","All thirty aboard. Shall I count again?",
        {start={"All thirty aboard. Shall I count again?"},hurt={"You heard that too?"},phase={"Those lights are teeth. Run!"}},
    },
    echo={
        "The Borrowed Voice", "The last call", "undead", "cunning", "Lost to The Borrowed Voice", 1.13,
        {"echo_one","Redial","repeats the last scream on the line","rupture"},
        {"echo_two","Busy Signal","turns every ringing phone into a shock wave","tremor"},
        "Cut the wires before it learns another voice.","I know what you will say before you say it.",
        {start={"I know what you will say before you say it."},hurt={"You heard that too?"},phase={"Cut the wires before it learns another voice."}},
    },

	isle_knight = {
		"Glasswing Knight", "Guard of the beach on Saltwind Island", "insect", "quick", "Killed on the beach of Saltwind Island", 1.0,
		{ "lance", "Glass Lance", "dives with its sting held out like a spear", "bleed" },
		{ "wings", "Wing Storm", "beats its wings until the sand flies like knives", "bleed" },
		"The knight calls, and the swarm comes down off the cliffs.", nil,
		{ start = { "*a hum you feel in your teeth*" }, hurt = { "*a high, angry buzz*" }, phase = { "*the cliffs answer*" } },
	},
	isle_queen = {
		"The Glasswing Queen", "Heart of the hive on Saltwind Island", "insect", "cunning", "Killed in the hive on Saltwind Island", 1.08,
		{ "sting", "Queen's Sting", "strikes with a sting as long as a car", "bleed" },
		{ "brood", "Brood Call", "calls her brood down from the walls of the hive", "rupture" },
		"The hive walls open. Her guards pour out of them.", "The Queen tears the hive open to get at you.",
		{ start = { "*the whole hive goes silent*" }, hurt = { "*a scream like glass breaking*" }, phase = { "*the walls begin to hum*" } },
	},
	herald = {
		"The Crowned Herald", "First through, for the Old Crowns", "demon", "cunning", "Killed by the Old Crowns' herald",
		1.0,
		{ "decree", "Decree", "reads out a word that pushes like a wall", "tremor" },
		{ "banners", "Black Banners", "plants its banners, and the ground burns around them", "burn" },
		"The Herald blows its horn. Something on the other side answers.", nil,
		{ start = { "Kneel. Your new rulers are coming." }, hurt = { "You will be sorry for that." }, phase = { "Hear me, Crowns! This world fights!" } },
	},
	tide = {
		"Ismaer, the Drowned Queen", "One of the Old Crowns, from a sea beyond the Gates", "aquatic", "cunning", "Killed by the Drowned Queen", 1.06,
		{ "wave", "Black Wave", "brings a wave of cold black water down", "sinking" },
		{ "song", "Deep Song", "sings, and everyone's arms go heavy", "sinking" },
		"The Drowned Queen calls the sea up the streets.", "The Drowned Queen lets the whole sea in.",
		{ start = { "Your world is dry. I will fix that." }, hurt = { "You cut a queen? Bold." }, phase = { "Come, tide. Come." } },
	},
	stone = {
		"Dolgrim, the Stone King", "One of the Old Crowns, from a mountain beyond the Gates", "brute", "brute", "Killed by the Stone King", 1.06,
		{ "hammer", "King's Hammer", "brings down a hammer of living rock", "tremor" },
		{ "quake", "Quake", "stamps, and the whole street jumps", "tremor" },
		"The Stone King's skin turns to iron.", "The Stone King pulls the mountain down with him.",
		{ start = { "Small people. Small walls. I will take them." }, hurt = { "Hm. That one I felt." }, phase = { "Enough. Now I stop playing." } },
	},
	thorn = {
		"Ysolde, the Thorn Mother", "One of the Old Crowns, from a forest beyond the Gates", "growth", "quick", "Killed by the Thorn Mother", 1.06,
		{ "thorns", "Thorn Spears", "sends spears of wood up through the ground", "bleed" },
		{ "pollen", "Gold Pollen", "breathes out a cloud of gold that makes people sleepy", "sinking" },
		"The Thorn Mother's roots break the road open.", "The Thorn Mother becomes a whole forest at once.",
		{ start = { "Shh. Grow quiet. Grow still." }, hurt = { "You prune me? I grow back." }, phase = { "Bloom, my children." } },
	},
	far_ash = {
		"The Ash Titan", "What climbed out of the burning mountain", "brute", "brute", "Killed under the burning mountain abroad", 1.0,
		{ "fist", "Lava Fist", "swings a fist that drips fire", "burn" },
		{ "ash", "Ash Cloud", "breathes out hot ash over everyone", "burn" },
		"The titan cracks open, and fire pours out of it.", nil,
		{ start = { "*a roar like a mountain falling*" }, hurt = { "*sparks fly out of the crack*" }, phase = { "*the ground glows red*" } },
	},
	far_flood = {
		"The River Serpent", "What came up the flooded river", "aquatic", "quick", "Killed in the flooded city abroad", 1.0,
		{ "coil", "Crushing Coil", "wraps around and squeezes", "sinking" },
		{ "surge", "Surge", "pushes the whole river at you", "sinking" },
		"The serpent goes under, and the water starts to turn.", nil,
		{ start = { "*the river rises*" }, hurt = { "*a hiss like a burst pipe*" }, phase = { "*the current turns*" } },
	},
	far_frost = {
		"The Winter Wolf", "What led the winter down the mountain pass", "beast", "quick", "Killed in the frozen pass abroad", 1.0,
		{ "fangs", "Ice Fangs", "leaps with fangs made of ice", "bleed" },
		{ "blizzard", "Blizzard", "howls, and the snow comes down sideways", "sinking" },
		"The wolf howls, and the pack comes out of the snow.", nil,
		{ start = { "*a howl across the whole mountain*" }, hurt = { "*a snarl of frost*" }, phase = { "*the wind howls with it*" } },
	},
	far_sand = {
		"The Dune Emperor", "What woke under the desert city", "insect", "brute", "Killed in the desert city abroad", 1.0,
		{ "claw", "Great Claw", "snaps a claw as big as a bus", "bleed" },
		{ "sting", "Sand Sting", "stings from under the sand", "rupture" },
		"The Dune Emperor digs down, and the floor starts to sink.", nil,
		{ start = { "*the sand starts to move on its own*" }, hurt = { "*a dry rattle*" }, phase = { "*the dunes shift*" } },
	},
	far_silent = {
		"The Hush Lord", "What emptied the silent city", "undead", "cunning", "Killed in the silent city abroad", 1.0,
		{ "toll", "Toll", "rings a bell that rattles your bones", "tremor" },
		{ "hush", "Hush", "breathes a cold that steals the breath", "sinking" },
		"The bell rings by itself, and the empty streets fill.", nil,
		{ start = { "*one bell, far away*" }, hurt = { "*the bell cracks a little*" }, phase = { "*every bell in the city rings*" } },
	},
	["break"] = {
		"The Break's Keeper", "The biggest thing out of a broken Gate", "beast", "brute", "Killed in a Dungeon Break in the city", 1.0,
		{ "maul", "Maul", "comes down the street and through a bus shelter", "bleed" },
		{ "howl", "Howl", "howls, and the rest of the pack comes running", "tremor" },
		"The keeper smashes a shop front open and comes out bigger.", nil,
		{ start = { "*sirens, and a roar over them*" }, hurt = { "*a howl down the block*" }, phase = { "*the Gate behind it flares*" } },
	},
}

local BOSSES = {}
for id, d in DEFS do
	for r = 1, 6 do
		local n = TB[r]
		local mul = d[6]
		local m1, m2 = d[7], d[8]
		local phases = { { at = 0.45, line = d[9], base = n.pb, power = n.pp } }
		if d[10] and r >= 4 then
			phases = {
				{ at = 0.6, line = d[9], base = n.pb, power = n.pp },
				{ at = 0.25, line = d[10], base = n.pb + 2, power = n.pp + 2, moves = { { id = m2[1] .. "_all", name = m2[2] .. ", All at Once", text = m2[3], power = math.floor(n.p1 * 0.75), weight = 9, target = "all", status = m2[4] } } },
			}
		end
		BOSSES["ws_" .. id .. "_" .. RANK[r]] = {
			name = d[1], title = d[2], family = d[3], enemy = "gate_" .. RANK[r], rank = r,
			hp = math.floor(n.hp * mul), coins = n.coins, base = n.base, coinPower = n.coinPower, temper = d[4],
			cause = d[5],
			moves = {
				{ id = m1[1], name = m1[2], text = m1[3], power = n.p1, weight = 10, status = m1[4], heavy = if r >= 3 then true else nil },
				{ id = m2[1], name = m2[2], text = m2[3], power = n.p2, weight = 6, target = "all", status = m2[4] },
			},
			phases = phases,
			barks = d[11],
		}
	end
end

return BOSSES
