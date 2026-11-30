--[[
	THE MONARCH CLASSES (BitLeveling, NON-CANON). Merged into Skills.luau's traits and
	activities (see the comment there): { traits = { [id] = def }, order = { id... }, activities }.

	Only on the world line where the player kept the Gates (flag world_line_kept), and only for a
	life that took a dead Monarch's crown (Events/Saga_Monarch.luau: fate_monarch_<key> and
	sgm_crowned). Five Monarchs who died in canon, each a class of AUTHORITIES on three paths of
	six, eighteen each, ninety in all:

		Rakan, Monarch of Fangs (King of Beasts)          Fang, Pack, Hunt
		Sillad, the Frost Monarch (King of the Snow Folk)  Frost, Winter Court, Stillness
		Querehsha, Monarch of Plagues (Queen of Insects)   Swarm, Hive, Plague
		Legia, Monarch of the Beginning (King of Giants)   Stone, Titan, Beginning
		Tarnak, Monarch of Iron Body (King of the
		       Monstrous Humanoids)                        Iron, Horde, Unbreakable

	Their names and titles are canon; every authority, word and number here is the game's own.
	Never Ashborn (the Shadow Monarch is Sung Jinwoo's), Antares, Baran or Yogumunt; nothing says
	who killed any of them or how.

	HOW AN AUTHORITY IS LEARNED (the DO tab: "Claim <name>"), over the YEARS of a reign:
	  - the crown (fate_monarch_<key>, sgm_crowned) and a reign that hasn't been given back
	    (notFlags mr_reign_over)
	  - the authority before it on its path (the first path's first is given with the crown)
	  - years since the crown: the reign's clock (Events/Monarch_Clock.luau) sets mr_y1, mr_y2...
	    one a year
	  - deeds: the second path opens when the Monarch's kind has gathered to you (mr_<key>_kind,
	    the reign's second year); the third when you've faced its memories (mr_<key>_memory, the
	    fourth); some capstones want the reign's tests behind you (mr_tested: the Hunters who
	    came for you; mr_rival_met: the other vessel; mr_self_kept: the year you didn't lose
	    yourself)
	  - from the third step on, enough of the path's stat (modest: Hunters' stats are rarely
	    much past 80; the authorities themselves add some)
	The first comes with the crown; the last, sixteen years into a reign.

	WHAT ONE DOES: like a class skill (Skills.luau), its numbers are its effects and its
	description says them: clash bonuses, fight coins and base, heads, toughness, stats, growth,
	and yearly effects (Vitality, Composure: some authorities cost Composure every year, the
	power pressing in; the inner paths give it back; a Monarch's tribute is money a year).
	In the live city each one opens moves (Hunter/MonarchMoves.luau).

	PRACTICE (the DO tab too): every path has a way to practise it once its first authority is
	claimed (stats, Composure, sometimes a fight), and every Monarch has a way to hold the power
	still (Composure back).
]]

local STAT_ORDER = { "strength", "agility", "intelligence", "vitality", "willpower", "charisma", "luck" }
local STAT_NAME = {
	strength = "Strength", agility = "Agility", intelligence = "Intelligence", vitality = "Vitality",
	willpower = "Willpower", charisma = "Charisma", luck = "Luck",
}

-- the live-city moves each authority opens (Hunter/MonarchMoves.luau), found without waiting
local movesByUnlock: { [string]: { any } } = {}
do
	local ok, Moves = pcall(function()
		local root = script.Parent and script.Parent.Parent and script.Parent.Parent.Parent
		local hunter = root and root:FindFirstChild("Hunter")
		local mod = hunter and hunter:FindFirstChild("MonarchMoves")
		return if mod then require(mod) else nil
	end)
	if ok and type(Moves) == "table" then
		for _, set in Moves.sets or {} do
			for _, r in set.rows or {} do
				local extra = r[7]
				local unlock = type(extra) == "table" and extra.unlock or nil
				if unlock then
					movesByUnlock[unlock] = movesByUnlock[unlock] or {}
					table.insert(movesByUnlock[unlock], { name = r[2], slot = r[3] })
				end
			end
		end
	end
end

-- ── what an authority's numbers do, in words (as Skills.luau's summary, plus `any`) ──
local function signed(n: number): string
	return (if n >= 0 then "+" else "") .. tostring(n)
end
local function pct(x: number): number
	return math.floor(x * 100 + 0.5)
end
local function summary(e: any): string
	local parts = {}
	local f = e.fight
	if f then
		if f.coins then
			table.insert(parts, signed(f.coins) .. (if math.abs(f.coins) == 1 then " coin" else " coins") .. " in fights")
		end
		if f.base then
			table.insert(parts, signed(f.base) .. " base in fights")
		end
		if f.coinPower then
			table.insert(parts, signed(f.coinPower) .. " power per heads in fights")
		end
	end
	local keys = table.clone(STAT_ORDER)
	table.insert(keys, "any")
	for _, stat in keys do
		local c = e.clash and e.clash[stat]
		if c then
			local where = if stat == "any" then "every check" else STAT_NAME[stat] .. " checks"
			if c.coins then
				table.insert(parts, signed(c.coins) .. (if math.abs(c.coins) == 1 then " coin" else " coins") .. " in " .. where)
			end
			if c.base then
				table.insert(parts, signed(c.base) .. " base in " .. where)
			end
			if c.coinPower then
				table.insert(parts, signed(c.coinPower) .. " power per heads in " .. where)
			end
		end
	end
	if e.heads then
		table.insert(parts, signed(e.heads) .. "% heads in every clash")
	end
	if e.toughness then
		table.insert(parts, pct(1 - e.toughness) .. "% less damage taken")
	end
	for _, stat in STAT_ORDER do
		if e.stats and e.stats[stat] then
			table.insert(parts, signed(e.stats[stat]) .. " " .. STAT_NAME[stat])
		end
	end
	if type(e.growth) == "table" then
		for _, stat in STAT_ORDER do
			if e.growth[stat] then
				table.insert(parts, STAT_NAME[stat] .. " grows " .. pct(e.growth[stat] - 1) .. "% faster")
			end
		end
	end
	if e.yearly then
		for _, stat in STAT_ORDER do
			if e.yearly[stat] then
				table.insert(parts, signed(e.yearly[stat]) .. " " .. STAT_NAME[stat] .. " a year")
			end
		end
		if e.yearly.sanity then
			table.insert(parts, signed(e.yearly.sanity) .. " Composure a year")
		end
		if e.yearly.money then
			table.insert(parts, signed(e.yearly.money) .. " million won a year in tribute")
		end
	end
	if e.sanity then
		table.insert(parts, signed(e.sanity) .. " Composure now")
	end
	if #parts == 0 then
		return ""
	end
	local text = table.concat(parts, ", ") .. "."
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end
local function liveLine(id: string): string
	local list = movesByUnlock[id]
	if not list then
		return ""
	end
	local names = {}
	for _, mv in list do
		table.insert(names, mv.name .. " [" .. mv.slot .. "]")
	end
	return " In the city: " .. table.concat(names, ", ") .. "."
end

-- what each deed flag means, for the DO tab's line
local DEEDS = {
	tested = { flag = "mr_tested", text = "after the Hunters came for you" },
	rival = { flag = "mr_rival_met", text = "after you've faced the other vessel" },
	kept = { flag = "mr_self_kept", text = "after the year you didn't lose yourself" },
}
local YEARS = {
	-- the reign's year each step needs, by path (the first path's first comes with the crown)
	{ 0, 1, 2, 4, 6, 9 },
	{ 2, 3, 5, 7, 10, 13 },
	{ 4, 5, 7, 9, 12, 16 },
}
local NEED = {
	default = { 0, 0, 45, 55, 65, 75 },
	charisma = { 0, 0, 30, 40, 50, 60 },
}

--[[ THE FIVE. Each path: { id, name, stat, desc, skills = { { slug, name, flavour, effects, deed? } x6 } }
	(path 2 opens with mr_<key>_kind, path 3 with mr_<key>_memory).
	`practice` per path: { name, desc, result }; `still`: the way to hold the power still. ]]
local MONARCHS = {
	{
		key = "rakan",
		name = "Rakan",
		title = "Monarch of Fangs",
		king = "King of Beasts",
		color = { 214, 168, 92 },
		blurb = "The power of the Monarch of Fangs: claws and jaws that aren't there until they are, a pack of mana that runs where you point, and a hunt that never tires. (Non-canon.)",
		kindWord = "the beasts sworn to you",
		memoryWord = "the hunts it remembers",
		learnLog = "You stopped fighting the hunger for a night and let it show you something",
		paths = {
			{
				id = "fang", name = "Fang", stat = "strength",
				desc = "Claws, fangs and the strength behind them.",
				skills = {
					{ "fang_1", "Fangs of the King", "Your hands remember claws they never had, and the street does too.", { fight = { base = 2 }, clash = { strength = { base = 2 } } } },
					{ "fang_2", "Rending Claws", "Five lines of mana where your fingers were, and anything in front of them opens.", { fight = { coinPower = 1 }, stats = { strength = 8 } } },
					{ "fang_3", "Jaws of the Beast King", "A bite of pure mana that closes on whatever you're looking at.", { fight = { base = 2 }, clash = { agility = { base = 2 } } } },
					{ "fang_4", "Alpha's Strike", "The first blow of a hunt, and usually the only one it needs.", { fight = { base = 3, coinPower = 1 } } },
					{ "fang_5", "Thousand Fangs", "A storm of mana fangs that falls on everything in front of you.", { fight = { coins = 1 }, heads = 3 } },
					{ "fang_6", "Fang of the Beast King", "One fang the size of a bus, and nothing behind it is standing.", { fight = { base = 4, coinPower = 2 }, toughness = 0.9 }, "tested" },
				},
			},
			{
				id = "pack", name = "Pack", stat = "charisma",
				desc = "The beasts behind the Gates, and wolves of your own mana.",
				skills = {
					{ "pack_1", "Call of the Pack", "Every beast within a mile turns its head when you whistle.", { clash = { charisma = { base = 3 } }, yearly = { sanity = 1 } } },
					{ "pack_2", "Mana Wolf", "A wolf made of your own mana runs at your heel and bites what you point at.", { fight = { base = 1 }, heads = 2 } },
					{ "pack_3", "Pack Tactics", "You fight the way a pack does now: from every side at once.", { fight = { coinPower = 1 }, clash = { willpower = { base = 2 } } } },
					{ "pack_4", "Alpha's Voice", "When you speak, beasts listen, and so, a little, do people.", { clash = { charisma = { base = 3, coinPower = 1 } }, stats = { charisma = 8 } } },
					{ "pack_5", "The Great Pack", "A pack of mana wolves runs out of the dark and does what packs do.", { fight = { base = 3 }, toughness = 0.92 } },
					{ "pack_6", "King of Beasts", "Every beast behind every Gate knows whose pack it would run in.", { fight = { coins = 1, base = 3 }, heads = 3, yearly = { sanity = 2 } }, "rival" },
				},
			},
			{
				id = "hunt", name = "Hunt", stat = "agility",
				desc = "Speed, scent and the hunt that never tires.",
				skills = {
					{ "hunt_1", "Scent of Fear", "You can smell fear now, on monsters and people both, and you know which way it runs.", { heads = 3, clash = { intelligence = { base = 2 } } } },
					{ "hunt_2", "Endless Stride", "You run for a day and aren't tired. That should frighten you more than it does.", { growth = { agility = 1.2 }, stats = { agility = 8 } } },
					{ "hunt_3", "Howl of the Hunt", "A howl that stops every monster in the street where it stands.", { fight = { coinPower = 1 }, heads = 2 } },
					{ "hunt_4", "Prey's Terror", "Things that see you coming forget how to run. People notice it too, and step back.", { fight = { base = 2 }, clash = { charisma = { base = -1 } } } },
					{ "hunt_5", "The Long Chase", "Distance stops meaning much. Wounds close while you run.", { clash = { agility = { coins = 1 } }, yearly = { vitality = 10 } } },
					{ "hunt_6", "Hunt Without End", "The hunt is the only thing that's never tired, and now it's you.", { fight = { coins = 1, coinPower = 1 }, toughness = 0.9, yearly = { sanity = -1 } }, "kept" },
				},
			},
		},
		practice = {
			{ name = "Hunt alone in a high-rank Gate", desc = "No team, no weapon: just the hunt, the way it remembers it.", path = "fang", clash = { stat = "strength", foe = "An A-rank Gate's beasts", enemy = "foe_great_cats", coins = 4, base = 30, coinPower = 9, fight = true, fixed = true }, win = { strength = { 2, 4 }, money = { 20, 80 }, loot = { rank = 5, chance = 0.2 }, sanity = -1, log = "(non-canon) You came out at dawn with the boss's crystal in your teeth, figuratively, mostly." }, lose = { vitality = { -90, -40 }, sanity = -2, cause = "Killed hunting alone in a Gate, a Monarch's vessel (non-canon)", log = "(non-canon) The hunt went wrong in the dark, and the hunger was disappointed in you." } },
			{ name = "Run with the pack", desc = "Out past the city at night with the wolves of your mana, until the hunger quiets.", path = "pack", result = { charisma = { 1, 2 }, willpower = { 1, 3 }, sanity = 2, log = "(non-canon) You ran with them until the stars went pale. For an hour nothing in you wanted anything." } },
			{ name = "Track something across the city", desc = "Pick a scent and follow it, across rooftops, all night.", path = "hunt", result = { agility = { 2, 4 }, intelligence = 1, sanity = -1, log = "(non-canon) You followed a lost dog's scent across three districts and brought it home. Its owner cried. You felt strangely proud." } },
		},
		still = { name = "Sit with the hunger until it lies down", desc = "Hours in a quiet room, breathing, until the thing in you stops pacing.", result = { willpower = { 1, 3 }, sanity = { 3, 6 }, log = "(non-canon) The hunger paced, and paced, and lay down. You slept that night without dreaming of running." } },
	},
	{
		key = "sillad",
		name = "Sillad",
		title = "the Frost Monarch",
		king = "King of the Snow Folk",
		color = { 160, 220, 255 },
		blurb = "The power of the Frost Monarch: ice that answers before you ask, a court of snow and mana that kneels to you, and a stillness so deep that fear can't find you in it. (Non-canon.)",
		kindWord = "the Snow Folk sworn to you",
		memoryWord = "the long winters it remembers",
		learnLog = "You let the cold go a little deeper than usual, and found something waiting there",
		paths = {
			{
				id = "frost", name = "Frost", stat = "intelligence",
				desc = "Ice, spears of it, storms of it, and the cold that stops everything.",
				skills = {
					{ "frost_1", "Frost Sovereign", "Frost forms where you look. Nobody has to ask it twice.", { clash = { intelligence = { base = 2 } }, fight = { base = 1 } } },
					{ "frost_2", "Rime Spear", "A spear of ice the length of a car, thrown without lifting your hand.", { fight = { base = 2 }, stats = { intelligence = 8 } } },
					{ "frost_3", "Breath of the Long Winter", "Breathe out, and the street in front of you is a winter that lasted a thousand years.", { fight = { coinPower = 1 }, clash = { intelligence = { coinPower = 1 } } } },
					{ "frost_4", "Glacier Lance", "A lance of blue ice that doesn't melt until you let it.", { fight = { base = 3 }, heads = 2 } },
					{ "frost_5", "Endless Blizzard", "A blizzard over a whole district, and you can see through every flake of it.", { fight = { coins = 1 }, clash = { intelligence = { base = 2 } } } },
					{ "frost_6", "Absolute Zero", "Everything stops. Heat, motion, breath. Then you let it start again, if you want to.", { fight = { base = 4, coinPower = 2 }, toughness = 0.9 }, "tested" },
				},
			},
			{
				id = "court", name = "Winter Court", stat = "willpower",
				desc = "The Snow Folk behind the Gates, and a court of ice and mana around you.",
				skills = {
					{ "court_1", "Court of Snow", "The Snow Folk in the frozen Gates bow when you walk in. They wait to be told.", { clash = { charisma = { base = 2 }, willpower = { base = 2 } } } },
					{ "court_2", "Ice Sentinel", "A sentinel of ice and mana stands at your shoulder and doesn't blink.", { fight = { base = 1 }, toughness = 0.95 } },
					{ "court_3", "Frozen Banner", "A banner of frost planted in the street; everyone under it stands straighter.", { heads = 3, clash = { charisma = { base = 2 } } } },
					{ "court_4", "Oath of the Snow Folk", "They swore to a king once. They swear to you now, and they mean it.", { fight = { coinPower = 1 }, yearly = { sanity = 1 } } },
					{ "court_5", "Hall of Winter", "A hall of ice rises around you, and inside it you are always the one who decides.", { fight = { base = 3 }, toughness = 0.92 } },
					{ "court_6", "King of the Snow Folk", "Every frozen Gate in the world keeps a throne empty for you.", { fight = { coins = 1, base = 3 }, heads = 3, yearly = { sanity = 2 } }, "rival" },
				},
			},
			{
				id = "still", name = "Stillness", stat = "willpower",
				desc = "The cold's other gift: a mind so still that nothing can shake it.",
				skills = {
					{ "still_1", "Still Heart", "Your heart slows when it should race. You think more clearly than you ever have.", { heads = 3, yearly = { sanity = 1 } } },
					{ "still_2", "Frozen Moment", "For half a second, the world holds still and you don't.", { clash = { agility = { base = 2 } }, stats = { willpower = 8 } } },
					{ "still_3", "Cold Clarity", "You see the whole fight at once, the way snow sees a field.", { clash = { intelligence = { base = 2 }, willpower = { base = 2 } } } },
					{ "still_4", "Ice Mirror", "A mirror of ice takes the blow, and you are standing a step to the left.", { toughness = 0.9, heads = 2 } },
					{ "still_5", "Winter's Patience", "You can wait out anything. Monsters can't wait out you.", { clash = { willpower = { coins = 1 } }, yearly = { vitality = 8 } } },
					{ "still_6", "The Long Stillness", "Nothing reaches you that you don't let in. You try to remember to let some things in.", { fight = { coins = 1, coinPower = 1 }, toughness = 0.9, yearly = { sanity = -1 } }, "kept" },
				},
			},
		},
		practice = {
			{ name = "Walk into a frozen Gate alone", desc = "No coat, no team: let the cold test you the way it used to.", path = "frost", clash = { stat = "intelligence", foe = "An A-rank Gate's ice elves", enemy = "foe_ice_elves", coins = 4, base = 30, coinPower = 9, fight = true, fixed = true }, win = { intelligence = { 2, 4 }, money = { 20, 80 }, loot = { rank = 5, chance = 0.2 }, sanity = -1, log = "(non-canon) The ice elves of that Gate stopped fighting halfway through and knelt. You cleared it anyway, gently." }, lose = { vitality = { -90, -40 }, sanity = -2, cause = "Killed alone in a frozen Gate, a Monarch's vessel (non-canon)", log = "(non-canon) The cold didn't save you this time. You crawled out with frost in your lungs." } },
			{ name = "Hold court in the snow", desc = "Sit in a frozen Gate and let the Snow Folk bring you their troubles.", path = "court", result = { willpower = { 1, 3 }, charisma = { 1, 2 }, sanity = 1, log = "(non-canon) They brought you a dispute about a river of ice. You settled it. They seemed astonished that you listened." } },
			{ name = "Sit still in the snow until dawn", desc = "Not moving, not thinking, letting the stillness teach you.", path = "still", result = { willpower = { 2, 4 }, sanity = { 1, 3 }, log = "(non-canon) Snow settled on your shoulders all night. In the morning you were very calm, and very cold, and still yourself." } },
		},
		still = { name = "Let yourself feel something warm", desc = "A hot meal with people you love, on purpose, slowly.", result = { charisma = 1, sanity = { 3, 6 }, log = "(non-canon) Hot soup, too much talking, someone laughing at your joke. The frost in your fingers went out for a whole evening." } },
	},
	{
		key = "querehsha",
		name = "Querehsha",
		title = "Monarch of Plagues",
		king = "Queen of Insects",
		color = { 150, 220, 90 },
		blurb = "The power of the Monarch of Plagues: a swarm of mana that moves like one thought, a hive that is never quiet, and a blight that withers whatever you point it at. (Non-canon.)",
		kindWord = "the swarms sworn to you",
		memoryWord = "the hives it remembers",
		learnLog = "You let the hum get louder for one night, and it taught you a new word",
		paths = {
			{
				id = "swarm", name = "Swarm", stat = "agility",
				desc = "A swarm of mana insects that strikes from everywhere.",
				skills = {
					{ "swarm_1", "Queen of the Swarm", "A cloud of mana insects comes when you call, and moves like a single thought.", { fight = { base = 2 }, clash = { agility = { base = 2 } } } },
					{ "swarm_2", "Stinging Cloud", "Ten thousand stings at once, all on the thing you're looking at.", { fight = { coinPower = 1 }, stats = { agility = 8 } } },
					{ "swarm_3", "Locust Tide", "A tide of wings across the street, and nothing in front of it keeps its footing.", { fight = { base = 2 }, heads = 2 } },
					{ "swarm_4", "Carapace", "The swarm settles over you like armour, and blows skid off it.", { toughness = 0.9, clash = { vitality = { base = 2 } } } },
					{ "swarm_5", "Thousand Wings", "You can be anywhere the swarm is. The swarm is everywhere.", { fight = { coins = 1 }, clash = { agility = { base = 2 } } } },
					{ "swarm_6", "Swarm Without End", "The sky over a whole block goes dark with wings, all of them yours.", { fight = { base = 4, coinPower = 2 }, heads = 3 }, "tested" },
				},
			},
			{
				id = "hive", name = "Hive", stat = "intelligence",
				desc = "The insect kind behind the Gates, and a hive mind of mana.",
				skills = {
					{ "hive_1", "Hive Mind", "A thousand small minds agree with yours. It's quieter in your head than you expected.", { clash = { intelligence = { base = 3 } }, yearly = { sanity = 1 } } },
					{ "hive_2", "Drone Guard", "Drones of mana hover at your shoulders and take the blows meant for you.", { toughness = 0.94, fight = { base = 1 } } },
					{ "hive_3", "Hive Sense", "Every insect in the city is an eye, and every eye tells you what it sees.", { heads = 3, clash = { intelligence = { base = 2 } } } },
					{ "hive_4", "Royal Command", "One word in the hive's language, and the swarm does exactly what you meant.", { fight = { coinPower = 1 }, stats = { intelligence = 8 } } },
					{ "hive_5", "The Living Hive", "A hive of mana rises out of the street, and it fights for you.", { fight = { base = 3 }, toughness = 0.92 } },
					{ "hive_6", "Queen of Insects", "Every swarm behind every Gate in the world knows its queen's name.", { fight = { coins = 1, base = 3 }, heads = 3, yearly = { sanity = 2 } }, "rival" },
				},
			},
			{
				id = "plague", name = "Plague", stat = "intelligence",
				desc = "The blight: mana that withers, slows and wears things down.",
				skills = {
					{ "plague_1", "Blight Touch", "Whatever you touch with this hand wilts a little, monsters most of all.", { fight = { base = 2 }, clash = { intelligence = { base = 1 } } } },
					{ "plague_2", "Withering Mist", "A green-grey mist that leaves monsters slow and stupid.", { fight = { coinPower = 1 }, heads = 2 } },
					{ "plague_3", "Plague Bloom", "Pale flowers of blight open under their feet and keep opening.", { fight = { base = 2 }, clash = { intelligence = { coinPower = 1 } } } },
					{ "plague_4", "Mark of Wilting", "A mark on a monster that makes every blow land deeper. People flinch from the mark on you.", { fight = { base = 2, coinPower = 1 }, clash = { charisma = { base = -1 } } } },
					{ "plague_5", "Pestilence Field", "A whole street of blight that only touches what you want it to.", { fight = { coins = 1 }, yearly = { vitality = 8 } } },
					{ "plague_6", "The Queen's Plague", "One breath, and every monster in sight starts to wither at once.", { fight = { coins = 1, coinPower = 1 }, toughness = 0.9, yearly = { sanity = -1 } }, "kept" },
				},
			},
		},
		practice = {
			{ name = "Clear an insect nest alone", desc = "Walk into a nest Gate and let the swarm decide who belongs.", path = "swarm", clash = { stat = "agility", foe = "An A-rank nest", enemy = "foe_ants", coins = 4, base = 30, coinPower = 9, fight = true, fixed = true }, win = { agility = { 2, 4 }, money = { 20, 80 }, loot = { rank = 5, chance = 0.2 }, sanity = -1, log = "(non-canon) Half the nest fought you and half of it changed sides. You walked out with an escort." }, lose = { vitality = { -90, -40 }, sanity = -2, cause = "Killed alone in an insect nest, a Monarch's vessel (non-canon)", log = "(non-canon) The nest didn't recognise you. Not yet." } },
			{ name = "Listen to the hive", desc = "An hour with your eyes shut, letting every small mind in the city report in.", path = "hive", result = { intelligence = { 2, 3 }, willpower = 1, sanity = -1, log = "(non-canon) A beetle under a bridge in the next district had seen something interesting. So had nine thousand others." } },
			{ name = "Teach the blight to be careful", desc = "Wither weeds in an empty lot, one at a time, without touching the grass.", path = "plague", result = { intelligence = { 1, 3 }, willpower = { 1, 2 }, sanity = 1, log = "(non-canon) Three hundred weeds, and not one blade of grass. The blight is learning manners. So are you." } },
		},
		still = { name = "Be alone in your own head for a day", desc = "No hum, no hive: just your own thoughts, however small they sound.", result = { willpower = { 1, 3 }, sanity = { 3, 6 }, log = "(non-canon) A whole day of only your own voice. It was lonely. It was yours. You'd forgotten how much you liked it." } },
	},
	{
		key = "legia",
		name = "Legia",
		title = "Monarch of the Beginning",
		king = "King of Giants",
		color = { 196, 150, 100 },
		blurb = "The power of the Monarch of the Beginning: stone that rises when you lift your hand, a giant's body when you need one, and something older underneath, the ground as it was at the start of everything. (Non-canon.)",
		kindWord = "the giants sworn to you",
		memoryWord = "the beginnings it remembers",
		learnLog = "You put your palms flat on the ground and listened until it answered",
		paths = {
			{
				id = "stone", name = "Stone", stat = "strength",
				desc = "Stone, fists of it, and mountains when you ask.",
				skills = {
					{ "stone_1", "Lord of Stone", "The ground leans toward your hand like a dog toward its owner.", { fight = { base = 2 }, clash = { strength = { base = 2 } } } },
					{ "stone_2", "Earthen Fist", "A fist of stone the size of a car comes up out of the street and does what yours would.", { fight = { base = 2 }, stats = { strength = 8 } } },
					{ "stone_3", "Rising Stone", "Pillars of rock punch up where you point, one after another.", { fight = { coinPower = 1 }, clash = { vitality = { base = 2 } } } },
					{ "stone_4", "Mountain's Grip", "The ground closes over a monster's feet and doesn't let go.", { fight = { base = 3 }, heads = 2 } },
					{ "stone_5", "Landslide", "The whole street slides at them, and then settles back where it was.", { fight = { coins = 1 }, clash = { strength = { base = 2 } } } },
					{ "stone_6", "Mountain Rising", "A mountain comes up out of the city in a breath, and goes back down in another.", { fight = { base = 4, coinPower = 2 }, toughness = 0.9 }, "tested" },
				},
			},
			{
				id = "titan", name = "Titan", stat = "vitality",
				desc = "The giants behind the Gates, and a giant's body of your own.",
				skills = {
					{ "titan_1", "Titan's Frame", "You stand a little taller. Doorframes start to worry you.", { toughness = 0.94, stats = { vitality = 60 } } },
					{ "titan_2", "Giant's Stride", "One step, and you're across the street. The street shakes a little.", { clash = { agility = { base = 2 } }, fight = { base = 1 } } },
					{ "titan_3", "Colossal Strength", "Lifting a truck is an afterthought. You try to remember to be gentle with door handles.", { fight = { coinPower = 1 }, stats = { strength = 8 } } },
					{ "titan_4", "The Giants' Oath", "The giants in the deep Gates kneel when you walk in, and wait to be told.", { clash = { charisma = { base = 3 } }, heads = 2, yearly = { sanity = 1 } } },
					{ "titan_5", "Stone Titan", "A titan of stone and mana stands up out of the ground and fights at your side.", { fight = { base = 3 }, toughness = 0.92 } },
					{ "titan_6", "King of Giants", "Every giant behind every Gate knows whose footsteps those are.", { fight = { coins = 1, base = 3 }, heads = 3, yearly = { sanity = 2 } }, "rival" },
				},
			},
			{
				id = "begin", name = "Beginning", stat = "willpower",
				desc = "The oldest thing in the power: the ground as it was when everything began.",
				skills = {
					{ "begin_1", "First Breath", "You breathe the way the world breathed when it was new. Wounds close while you sleep.", { yearly = { vitality = 12, sanity = 1 } } },
					{ "begin_2", "Primordial Ground", "Where you stand, the ground remembers being young: it holds you up and pushes them down.", { clash = { willpower = { base = 2 } }, stats = { willpower = 8 } } },
					{ "begin_3", "The Old Earth", "You can hear what the ground remembers. It remembers a lot.", { heads = 3, clash = { intelligence = { base = 2 } } } },
					{ "begin_4", "Ancient Growth", "Stone grows like trees where you ask it, and keeps growing.", { fight = { base = 2, coinPower = 1 }, yearly = { vitality = 6 } } },
					{ "begin_5", "Genesis Pulse", "A pulse goes out of you through the ground, and everything it touches starts again.", { fight = { coins = 1 }, toughness = 0.92 } },
					{ "begin_6", "The Beginning", "For one moment the street is the world's first morning, and nothing in it can stand against you.", { fight = { coins = 1, coinPower = 1 }, toughness = 0.9, yearly = { sanity = -1 } }, "kept" },
				},
			},
		},
		practice = {
			{ name = "Wrestle a giant in a deep Gate", desc = "Alone, bare-handed, the way giants settle things.", path = "stone", clash = { stat = "strength", foe = "A deep Gate's giant", enemy = "foe_giants", coins = 4, base = 30, coinPower = 9, fight = true, fixed = true }, win = { strength = { 2, 4 }, money = { 20, 80 }, loot = { rank = 5, chance = 0.2 }, sanity = -1, log = "(non-canon) You put it on its back. It laughed, a sound like a quarry, and the whole Gate laughed with it." }, lose = { vitality = { -90, -40 }, sanity = -2, cause = "Killed wrestling a giant, a Monarch's vessel (non-canon)", log = "(non-canon) It put you on your back, and the ground under you didn't catch you this time." } },
			{ name = "Carry something too heavy for anyone else", desc = "A collapsed overpass, a stuck truck: lift it, carefully, while people get clear.", path = "titan", result = { vitality = { 10, 20 }, strength = 1, charisma = 1, sanity = 1, log = "(non-canon) You held up a fallen overpass while a bus emptied underneath. Someone filmed it. You hoped nobody would notice your feet were sinking into the road." } },
			{ name = "Listen to the ground", desc = "Lie flat in a field all afternoon and let it tell you how old it is.", path = "begin", result = { willpower = { 2, 4 }, intelligence = 1, sanity = 2, log = "(non-canon) It told you how old it was. You lay there a long time afterwards, feeling very small and not minding." } },
		},
		still = { name = "Stay your own size for a whole day", desc = "Shake hands gently. Learn the barista's name. Remember it.", result = { charisma = 1, sanity = { 3, 6 }, log = "(non-canon) You learned the barista's name. You said it the next morning. She smiled. You felt the right size." } },
	},
	{
		key = "tarnak",
		name = "Tarnak",
		title = "Monarch of Iron Body",
		king = "King of the Monstrous Humanoids",
		color = { 170, 176, 190 },
		blurb = "The power of the Monarch of Iron Body: skin like iron and fists to match, a horde of mana that marches at your back, and a body nothing can break. (Non-canon.)",
		kindWord = "the horde sworn to you",
		memoryWord = "the wars it remembers",
		learnLog = "You let the iron run a little further under your skin, and it showed you a new way to stand",
		paths = {
			{
				id = "iron", name = "Iron", stat = "vitality",
				desc = "Iron skin, iron fists, an iron body.",
				skills = {
					{ "iron_1", "Iron Sovereign", "Your skin goes grey and hard when you need it to. Knives bend.", { toughness = 0.92, fight = { base = 1 } } },
					{ "iron_2", "Iron Fist", "A punch with a ton of iron behind it.", { fight = { base = 2 }, stats = { strength = 8 } } },
					{ "iron_3", "Iron Hide", "Claws skid off you. Teeth break on you. You stop flinching at either.", { toughness = 0.92, clash = { vitality = { base = 2 } } } },
					{ "iron_4", "Forged Sinew", "Every muscle in you is wire rope now. You can feel it hum.", { fight = { base = 2, coinPower = 1 }, stats = { vitality = 40 } } },
					{ "iron_5", "Iron Storm", "Iron shards of mana tear out of you in every direction.", { fight = { coins = 1 }, heads = 2 } },
					{ "iron_6", "Body of Iron", "Nothing in any Gate has ever been harder than you are now.", { fight = { base = 4, coinPower = 2 }, toughness = 0.88 }, "tested" },
				},
			},
			{
				id = "horde", name = "Horde", stat = "charisma",
				desc = "The orcs, ogres and things with too many arms behind the Gates, and a horde of mana of your own.",
				skills = {
					{ "horde_1", "War Drum", "You beat a rhythm on your chest, and things in the Gates stand to attention.", { clash = { charisma = { base = 3 } }, heads = 1 } },
					{ "horde_2", "Horde Call", "Iron warriors of mana march out of the ground, three at a time.", { fight = { base = 1 }, toughness = 0.95 } },
					{ "horde_3", "Iron Legion", "Your mana horde holds a line now, in ranks, with shields.", { fight = { coinPower = 1 }, clash = { willpower = { base = 2 } } } },
					{ "horde_4", "Warlord's Bellow", "A bellow that puts strength in every arm that hears it, and fear in every monster.", { clash = { charisma = { base = 3, coinPower = 1 } }, stats = { charisma = 8 } } },
					{ "horde_5", "The Endless Horde", "Your horde stops being counted in dozens.", { fight = { base = 3 }, yearly = { money = 40 } } },
					{ "horde_6", "King of the Monstrous Humanoids", "Every horde behind every Gate knows whose drum that is.", { fight = { coins = 1, base = 3 }, heads = 3, yearly = { sanity = 2 } }, "rival" },
				},
			},
			{
				id = "unbreak", name = "Unbreakable", stat = "vitality",
				desc = "The iron's other side: a will and a body that never give way.",
				skills = {
					{ "unbreak_1", "Unbent", "You don't bend under a blow any more. You're not sure you know how.", { clash = { willpower = { base = 2 } }, yearly = { vitality = 8 } } },
					{ "unbreak_2", "Anvil Stance", "Plant your feet and become the thing hammers are made to hit.", { toughness = 0.92, stats = { vitality = 40 } } },
					{ "unbreak_3", "Iron Resolve of the King", "Whatever comes at you, you've already decided to still be standing after.", { heads = 3, yearly = { sanity = 1 } } },
					{ "unbreak_4", "Unbroken", "A wall of iron around everyone behind you, and nothing gets through it.", { toughness = 0.92, clash = { vitality = { base = 2 } } } },
					{ "unbreak_5", "The Last Wall", "When everything else has fallen, you are still there.", { clash = { vitality = { coins = 1 } }, yearly = { vitality = 12 } } },
					{ "unbreak_6", "Unbreakable Body", "Nothing in this world can break you. You try to remember what that used to feel like.", { fight = { coins = 1, coinPower = 1 }, toughness = 0.88, yearly = { sanity = -1 } }, "kept" },
				},
			},
		},
		practice = {
			{ name = "Stand in a high orc war band's path", desc = "Let them come, all of them, and don't raise a hand until they're tired.", path = "iron", clash = { stat = "vitality", foe = "An A-rank war band", enemy = "foe_high_orcs", coins = 4, base = 30, coinPower = 9, fight = true, fixed = true }, win = { vitality = { 20, 40 }, money = { 20, 80 }, loot = { rank = 5, chance = 0.2 }, sanity = -1, log = "(non-canon) They broke their axes on you, then their spirits. Then their chief knelt, and you sent them back to their Gate." }, lose = { vitality = { -90, -40 }, sanity = -2, cause = "Killed standing in a war band's path, a Monarch's vessel (non-canon)", log = "(non-canon) The iron cracked before they tired. It was supposed to be the other way round." } },
			{ name = "Drill the horde", desc = "Ranks, shields, marching: a hundred warriors of mana in a quarry at night.", path = "horde", result = { charisma = { 1, 2 }, willpower = { 1, 2 }, sanity = 1, log = "(non-canon) They marched in step for the first time. You were absurdly pleased." } },
			{ name = "Let the city's worst hit you", desc = "A training hall, A-rank volunteers, and a sign that says HIT HARDER.", path = "unbreak", result = { vitality = { 15, 30 }, willpower = 1, sanity = -1, log = "(non-canon) Six A-ranks took turns. One of them broke a wrist on you and apologised. You apologised back." } },
		},
		still = { name = "Hold something fragile", desc = "A friend's newborn, a soap bubble, an egg: hold it without breaking it.", result = { charisma = 1, sanity = { 3, 6 }, log = "(non-canon) You held a soap bubble for a full minute without popping it. You laughed out loud. The iron, for a while, was quiet." } },
	},
}

-- ── building it ──
local traits: { [string]: any } = {}
local order: { string } = {}
local activities: { any } = {}
local byMonarch: { [string]: { string } } = {}
local firstOf: { [string]: string } = {}

local function idOf(key: string, slug: string): string
	return "sk_mon_" .. key .. "_" .. slug
end

for _, m in MONARCHS do
	local key = m.key
	byMonarch[key] = {}
	local crown = "fate_monarch_" .. key
	local full = m.name .. ", " .. m.title
	for p, path in m.paths do
		local need = NEED[path.stat] or NEED.default
		local prev: string? = nil
		for i, sk in path.skills do
			local slug, name, flavour, effects, deed = sk[1], sk[2], sk[3], sk[4], sk[5]
			local id = idOf(key, slug)
			local years = YEARS[p][i]
			local flags = { crown, "sgm_crowned" }
			if years > 0 then
				table.insert(flags, "mr_y" .. years)
			end
			local needWords = {}
			if years > 0 then
				table.insert(needWords, string.format("%s year of the reign", (function()
					local n = years
					local suffix = if n % 10 == 1 and n ~= 11 then "st" elseif n % 10 == 2 and n ~= 12 then "nd" elseif n % 10 == 3 and n ~= 13 then "rd" else "th"
					return tostring(n) .. suffix
				end)()))
			else
				table.insert(needWords, "comes with the crown")
			end
			if i == 1 and p == 2 then
				table.insert(flags, "mr_" .. key .. "_kind")
				table.insert(needWords, "once " .. m.kindWord .. " have come")
			elseif i == 1 and p == 3 then
				table.insert(flags, "mr_" .. key .. "_memory")
				table.insert(needWords, "once you've faced " .. m.memoryWord)
			end
			if deed then
				local d = DEEDS[deed]
				table.insert(flags, d.flag)
				table.insert(needWords, d.text)
			end
			local statNeed = need[i]
			if statNeed > 0 then
				table.insert(needWords, STAT_NAME[path.stat] .. " " .. statNeed)
			end
			local text = flavour .. " " .. summary(effects) .. liveLine(id)
			local def: any = {
				name = name,
				desc = string.format("Authority of %s (non-canon). %s path, %d of 6: %s", full, path.name, i, text),
				category = "skill",
				monarch = key,
				path = path.name,
				pathId = path.id,
				step = i,
				reignYear = years,
			}
			for k, v in effects do
				def[k] = v
			end
			traits[id] = def
			table.insert(order, id)
			table.insert(byMonarch[key], id)
			if p == 1 and i == 1 then
				firstOf[key] = id
			end
			local when: any = { flags = flags, notFlags = { "mr_reign_over" }, noTrait = id }
			if prev then
				when.trait = prev
			end
			if statNeed > 0 then
				when.min = { [path.stat] = statNeed }
			end
			table.insert(activities, {
				id = "learn_mon_" .. key .. "_" .. slug,
				category = "self",
				name = "Claim " .. name,
				desc = string.format("Authority of %s (non-canon). %s path, %d of 6 (%s). %s", full, path.name, i, table.concat(needWords, ", "), text),
				minAge = 14,
				when = when,
				result = { addTrait = id, sanity = -2, log = "(non-canon) " .. m.learnLog .. ": " .. name .. "." },
			})
			prev = id
		end
	end
	-- practice: one a path, once its first authority is claimed
	for _, pr in m.practice do
		local pathFirst = nil
		for p, path in m.paths do
			if path.id == pr.path then
				pathFirst = idOf(key, path.skills[1][1])
				local _ = p
			end
		end
		local act: any = {
			id = "mon_" .. key .. "_practice_" .. pr.path,
			category = "self",
			name = pr.name,
			desc = "(non-canon) " .. pr.desc,
			minAge = 14,
			when = { flags = { crown, "sgm_crowned" }, notFlags = { "mr_reign_over" }, trait = pathFirst },
		}
		if pr.clash then
			act.cooldown = 1
			act.clash = pr.clash
			act.win = pr.win
			act.lose = pr.lose
		else
			act.result = pr.result
		end
		table.insert(activities, act)
	end
	table.insert(activities, {
		id = "mon_" .. key .. "_still",
		category = "self",
		name = m.still.name,
		desc = "(non-canon) " .. m.still.desc .. " The power gives back a little of you.",
		minAge = 14,
		cooldown = 1,
		when = { flags = { crown, "sgm_crowned" }, notFlags = { "mr_reign_over" } },
		result = m.still.result,
	})
end

return {
	traits = traits,
	order = order,
	activities = activities,
	-- for the reign's cards, the tests and the docs
	monarchs = MONARCHS,
	byMonarch = byMonarch,
	first = firstOf,
	years = YEARS,
	summary = summary,
}
