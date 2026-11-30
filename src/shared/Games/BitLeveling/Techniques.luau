--[[
	TECHNIQUES (BitLeveling, ORIGINAL game content). Merged into Skills.luau's traits (see the
	comment near its end): { traits = { [id] = def }, order = { id... } }.

	A technique is a thing a long career teaches. Nobody sells one and the DO tab never lists
	one: every technique is taught by a card (Events/Technique_*.luau), and what the card asks
	for is a life, not money: years on the licence, a rank, a class, a career, a retired Hunter
	who decides you're worth the trouble, an incident you came through (the engine's marks:
	hw_was_break, hw_was_red, hw_was_double, hw_was_raid, hw_saved), a monster watched closely,
	a season abroad, the age you were when you awakened.

	Seventy-three of them, in eight groups:
		Veteran's Craft    the refresher yard, at the licence's renewals (1, 3, 6, 10, 15, 20 years)
		Awakening Arts     as a child, young, as a working adult, late; and the very few who wake twice
		Mentor's Arts      Jayeon Paeng (a Ranger's thread), Muyeol Eom (a Fighter's weight),
		                   Haesun Bae (a Healer's rule): three retired Hunters, all this game's own
		Guild Secrets      collection crews, guilds, major guilds, freelancers, the Surveillance Team
		Self-Made          the notes you keep after raids, and where they end up
		Survivor's Arts    a Dungeon Break, the people you got out, a Red Gate, a Double Dungeon
		Monster Studies    a rare one's way of fighting, copied
		Exchange Arts      the Kogetsu school (Kanazawa), the Foundry (Pittsburgh), the Nine Bends
		                   lineage (the upper Yangtze), the Monsoon Breath (Pune), the Lantern Order
		                   (Bruges): five schools abroad, every one invented for this game

	WHAT ONE DOES. In a life it is a trait like a class skill: its numbers are its effects and
	its description says them (small ones: a technique is a habit, not a rank). In the live city
	it opens one move (Hunter/TechniqueMoves.luau: tq_<slug>), usable from the move's tier up.
	A third are E- and D-tier on purpose: rank is fixed at awakening, so a low-rank Hunter's long
	career has to be able to teach something a low-rank Hunter can use.

	Every name here is this game's own. None of it is the System's; these are things people
	teach each other.
]]

local STAT_ORDER = { "strength", "agility", "intelligence", "vitality", "willpower", "charisma", "luck" }
local STAT_NAME = {
	strength = "Strength", agility = "Agility", intelligence = "Intelligence", vitality = "Vitality",
	willpower = "Willpower", charisma = "Charisma", luck = "Luck",
}
local RANK_LETTER = { "E", "D", "C", "B", "A", "S" }

-- the live-city move each technique opens (Hunter/TechniqueMoves.luau), found without waiting
local moveOf: { [string]: any } = {}
do
	local ok, Moves = pcall(function()
		local root = script.Parent and script.Parent.Parent and script.Parent.Parent.Parent
		local hunter = root and root:FindFirstChild("Hunter")
		local mod = hunter and hunter:FindFirstChild("TechniqueMoves")
		return if mod then require(mod) else nil
	end)
	if ok and type(Moves) == "table" then
		for _, set in Moves.sets or {} do
			for _, r in set.rows or {} do
				local extra = r[7]
				local unlock = type(extra) == "table" and extra.unlock or nil
				if unlock then
					moveOf[unlock] = { name = r[2], slot = r[3], tier = r[4] }
				end
			end
		end
	end
end

-- ── what a technique's numbers do, in words (as Skills.luau's summary) ──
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
	for _, stat in STAT_ORDER do
		local c = e.clash and e.clash[stat]
		if c then
			if c.coins then
				table.insert(parts, signed(c.coins) .. (if math.abs(c.coins) == 1 then " coin" else " coins") .. " in " .. STAT_NAME[stat] .. " checks")
			end
			if c.base then
				table.insert(parts, signed(c.base) .. " base in " .. STAT_NAME[stat] .. " checks")
			end
			if c.coinPower then
				table.insert(parts, signed(c.coinPower) .. " power per heads in " .. STAT_NAME[stat] .. " checks")
			end
		end
	end
	if e.heads then
		table.insert(parts, signed(e.heads) .. "% heads in every clash")
	end
	if e.toughness then
		table.insert(parts, pct(1 - e.toughness) .. "% less damage taken")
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

--[[ THE GROUPS, and every technique: { slug, name, tier (1 E .. 6 S: its move's), what it is
	in a life, effects, how it's learned (a hint for a list of the ones you haven't found) } ]]
local GROUPS = {
	{
		id = "tq_veteran", name = "Veteran's Craft",
		blurb = "Habits the refresher yard behind the branch teaches at a licence's renewals. Nothing flashy. They are why old Hunters are old.",
		list = {
			{ "breath_count", "Breath Count", 1, "Four in, four out, before every Gate. The oldest habit the refresher yard teaches.", { yearly = { sanity = 1 } }, "The refresher yard, at a Hunter's first licence renewal." },
			{ "second_wind", "Second Wind", 1, "A breath taken on purpose in the worst minute of a fight.", { yearly = { vitality = 2 } }, "The refresher yard, at a Hunter's first licence renewal." },
			{ "marked_exit", "Marked Exit", 1, "You find the way out of a room before you look at anything else in it.", { clash = { agility = { base = 1 } } }, "Three years on the licence, in the refresher yard." },
			{ "callout", "Callout", 2, "You learned to say the right three words loud enough to carry over a fight.", { clash = { charisma = { base = 1 } }, heads = 1 }, "A raid leader who lost his voice, for Hunters three years in (D-rank and up)." },
			{ "measured_strike", "Measured Strike", 2, "One blow where it counts, in place of five where it doesn't.", { fight = { base = 1 } }, "Six years on the licence (D-rank and up)." },
			{ "old_hands_read", "Old Hand's Read", 3, "You've seen enough of them to know where each kind is thin.", { clash = { intelligence = { base = 2 } }, heads = 1 }, "Six years on the licence, and an eye for monsters (C-rank and up)." },
			{ "economy_of_motion", "Economy of Motion", 3, "You stopped wasting steps years ago. It shows.", { toughness = 0.97, clash = { agility = { base = 1 } } }, "Ten years on the licence (C-rank and up)." },
			{ "everything_youve_got", "Everything You've Got", 1, "Ten years of staying alive taught you exactly how much you have, and how to spend all of it at once.", { fight = { base = 1 }, heads = 1 }, "Ten years on the licence. Any rank at all." },
			{ "veterans_wall", "Veteran's Wall", 4, "Where you stand, the people behind you stop being afraid.", { toughness = 0.96, heads = 1 }, "Fifteen years on the licence (B-rank and up)." },
			{ "the_long_road", "The Long Road", 5, "Twenty years of raids, and everything they taught you answers at once.", { fight = { base = 2 }, heads = 2, yearly = { sanity = 1 } }, "Twenty years on the licence (A-rank and up)." },
		},
	},
	{
		id = "tq_age", name = "Awakening Arts",
		blurb = "What the age you awakened at left in you. Nobody chooses theirs, and nobody can learn another's.",
		list = {
			{ "playground_step", "Playground Step", 1, "You awakened before you were grown, and learned mana as a game.", { clash = { agility = { base = 1 } } }, "For those who awakened as children: the Association's youth programme." },
			{ "second_nature", "Second Nature", 1, "Mana has been part of you for longer than it hasn't.", { heads = 2 }, "For those who awakened as children, once they're grown." },
			{ "cohort_drill", "Cohort Drill", 1, "The first drill of an academy cohort, ten thousand times over.", { fight = { base = 1 } }, "For those who awakened young (16 to 22): the academy cohort." },
			{ "graduation_piece", "Graduation Piece", 2, "The one move you built yourself for the academy's last exam.", { clash = { intelligence = { base = 1 } }, fight = { base = 1 } }, "For those who awakened young, at the end of the cohort (D-rank and up)." },
			{ "shift_workers_pace", "Shift Worker's Pace", 1, "You had a working life before the Gates had you. You know how to last a long night.", { yearly = { vitality = 2 }, clash = { willpower = { base = 1 } } }, "For those who awakened as working adults (23 to 33)." },
			{ "trade_hands", "Trade Hands", 2, "A trade's worth of patience in your hands, and now mana in them too.", { clash = { intelligence = { base = 1 }, strength = { base = 1 } } }, "For those who awakened as working adults, a few years on (D-rank and up)." },
			{ "late_bloom", "Late Bloom", 1, "It came late, and it came all at once. You remember exactly what that felt like.", { heads = 1, sanity = 2 }, "For those who awakened late (34 and over)." },
			{ "unhurried", "Unhurried", 3, "You had a whole life before this. Nothing behind a Gate has ever managed to rush you.", { toughness = 0.96, yearly = { sanity = 1 } }, "For those who awakened late, a few years on (C-rank and up)." },
			{ "second_dawn", "Second Dawn", 2, "The second awakening left something behind that the first never did.", { heads = 2, fight = { base = 1 } }, "Only for the very few who awaken twice." },
		},
	},
	{
		id = "tq_mentor", name = "Mentor's Arts",
		blurb = "Three retired Hunters who still teach, each in their own way and only when they feel like it: Jayeon Paeng at her mending stall, Muyeol Eom at a public gym at dawn, Haesun Bae at a weekend stretcher course.",
		list = {
			{ "needle_and_thread", "Needle and Thread", 1, "Auntie Paeng's first lesson: mana along a thread, straight, first time.", { clash = { agility = { base = 1 } } }, "A retired Ranger mends raid gear at a stall by the branch. Ask her about the thread." },
			{ "patchwork_ward", "Patchwork Ward", 1, "Scraps of mana, stitched. Jayeon Paeng says nothing in a raid is ever whole anyway.", { toughness = 0.98 }, "Jayeon Paeng's second lesson, two years after the first." },
			{ "the_long_stitch", "The Long Stitch", 2, "The move Jayeon Paeng retired with: one thread through all of them.", { fight = { base = 1 }, heads = 1 }, "Jayeon Paeng's own move, for a student she has kept for years (D-rank and up)." },
			{ "dawn_set", "Dawn Set", 3, "Five in the morning, four blows, every day, until Muyeol Eom stops correcting your feet.", { fight = { base = 2 } }, "A retired A-rank coaches at a public gym at dawn (C-rank and up). Turn up." },
			{ "falling_mountain", "Falling Mountain", 4, "Muyeol Eom's own move, taught with a stick and very few words.", { fight = { base = 2 }, clash = { strength = { base = 1 } } }, "Muyeol Eom's second lesson (B-rank and up)." },
			{ "one_knee_down", "One Knee Down", 5, "The last thing Muyeol Eom did as a Hunter. He only teaches it to people he thinks can stand back up.", { fight = { base = 3, coinPower = 1 } }, "Muyeol Eom's last lesson (A-rank and up)." },
			{ "triage_line", "Triage Line", 2, "Worst first. Haesun Bae's stretcher course, with mana in your hands.", { yearly = { vitality = 3 } }, "A retired Healer runs a weekend stretcher course (D-rank and up)." },
			{ "field_hospital", "Field Hospital", 3, "A circle where people stop getting worse, the way she once drew one in an industrial yard.", { yearly = { vitality = 3 }, heads = 1 }, "Haesun Bae's second course (C-rank and up)." },
			{ "nobody_left_behind", "Nobody Left Behind", 4, "Her one rule. She makes you say it before she'll show you how.", { yearly = { vitality = 5, sanity = 1 }, heads = 1 }, "Haesun Bae's last lesson (B-rank and up)." },
		},
	},
	{
		id = "tq_guild", name = "Guild Secrets",
		blurb = "What crews, guilds and the Association keep to themselves, and only hand down to people on the payroll.",
		list = {
			{ "porters_brace", "Porter's Brace", 1, "A year under a hundred kilos of crystal teaches a way of standing.", { toughness = 0.98 }, "A collection crew teaches it to anyone who lasts past Porter." },
			{ "miners_strike", "Miner's Strike", 1, "Monsters and crystal seams crack along the same lines.", { fight = { base = 1 } }, "A collection crew's lead hands know it." },
			{ "guild_formation", "Guild Formation", 2, "Where to stand, and who to stand next to: the first thing a guild drills into you.", { fight = { base = 1 }, heads = 1 }, "A guild teaches it to its members (D-rank and up)." },
			{ "strike_team_breach", "Strike Team Breach", 3, "First through the door. A strike team teaches you to like it.", { fight = { base = 2 } }, "A guild's strike team (C-rank and up)." },
			{ "squad_leaders_volley", "Squad Leader's Volley", 4, "Five people loosing on one word of yours.", { fight = { base = 2 }, clash = { charisma = { base = 2 } } }, "A guild's squad leaders (B-rank and up)." },
			{ "jack_of_all_raids", "Jack of All Raids", 2, "A freelancer fills every gap in every party, and keeps a little of each.", { heads = 2 }, "A freelancer who has become a Veteran (D-rank and up)." },
			{ "vault_technique", "Vault Technique", 4, "A major guild's sealed manual, read once under supervision and never copied.", { fight = { base = 2 }, heads = 1 }, "A major guild's vault, for its strike leads (B-rank and up)." },
			{ "assault_captains_charge", "Assault Captain's Charge", 5, "The charge a major guild's assault captains lead from the front.", { fight = { base = 3, coinPower = 1 } }, "A major guild's assault captains (A-rank and up)." },
			{ "surveillance_hold", "Surveillance Hold", 3, "Built by the Association to stop Hunters, not monsters. You were taught it, and told when not to use it.", { fight = { base = 1 }, clash = { willpower = { base = 2 } } }, "The Association's Surveillance Team, for its senior agents (C-rank and up)." },
		},
	},
	{
		id = "tq_self", name = "Self-Made",
		blurb = "The notes you keep after raids, and where they end up: one move that is nobody's but yours.",
		list = {
			{ "raid_rhythm", "Raid Rhythm", 1, "The pace of a raid going right. You can call it up on purpose now.", { heads = 1 }, "Three years of raids, and noticing what you keep doing." },
			{ "worn_groove", "Worn Groove", 1, "Nobody taught you this cut. A few hundred raids did.", { fight = { base = 1 } }, "A Fighter's own, two years into their notes." },
			{ "margin_notes", "Margin Notes", 1, "It isn't in any school's book. It's in the margins of yours.", { clash = { intelligence = { base = 2 } } }, "A Mage's own, two years into their notes." },
			{ "blind_spot", "Blind Spot", 1, "Everything has a place it can't see. Finding it stopped being a decision.", { fight = { base = 1 } }, "An Assassin's own, two years into their notes." },
			{ "standing_order", "Standing Order", 1, "'Behind me.' You've said it so often that it does something now.", { toughness = 0.98 }, "A Tanker's own, two years into their notes." },
			{ "ranging_shot", "Ranging Shot", 1, "The first arrow is a question. You always have the second ready.", { clash = { agility = { base = 2 } } }, "A Ranger's own, two years into their notes." },
			{ "rounds", "Rounds", 1, "You walk the line after every fight and check everyone, yourself last.", { yearly = { vitality = 2 } }, "A Healer's own, two years into their notes." },
			{ "signature", "Signature", 2, "The move other Hunters describe when they describe you.", { fight = { base = 1 }, heads = 2 }, "Where a self-made Hunter's notes end (D-rank and up)." },
		},
	},
	{
		id = "tq_survivor", name = "Survivor's Arts",
		blurb = "Nobody teaches these. They are what is left in the people who came through: a Dungeon Break, a Red Gate, a place that shouldn't have been there.",
		list = {
			{ "street_sense", "Street Sense", 1, "Your legs learned something in a Dungeon Break that the rest of you is still catching up with.", { heads = 1 }, "Only for someone who has come through a Dungeon Break." },
			{ "hold_the_corner", "Hold the Corner", 1, "You held a corner for ninety seconds once. You've worked out how.", { clash = { willpower = { base = 1 } } }, "For a break's survivor who goes back to look at what they did." },
			{ "breakwater", "Breakwater", 3, "The push you gave back when the Gate broke, on purpose this time.", { fight = { base = 2 }, heads = 1 }, "For someone who came through a break and got people out of an incident (C-rank and up)." },
			{ "carry_out", "Carry Out", 2, "You've carried someone out. You know exactly how heavy a person is.", { clash = { strength = { base = 1 }, vitality = { base = 1 } } }, "Only for someone who has saved a life at an incident (D-rank and up)." },
			{ "stand_over", "Stand Over", 2, "You stood over a stranger until help came. Some part of you never stood down.", { toughness = 0.98, heads = 1 }, "For someone who has saved a life, and stayed (D-rank and up)." },
			{ "sealed_calm", "Sealed Calm", 3, "A Red Gate has no way out. You stopped looking, and something went quiet.", { sanity = 4, toughness = 0.97 }, "Only for the survivors of a Red Gate (C-rank and up)." },
			{ "red_hour", "Red Hour", 4, "The hour the Gate turned red is still in you, and it comes when called.", { fight = { coinPower = 1 } }, "For a Red Gate's survivor who has made peace with it (B-rank and up)." },
			{ "last_one_out", "Last One Out", 6, "What you did when everyone else was down. You've never done it in front of anyone.", { fight = { coins = 1, base = 3 } }, "For an S-rank who walked out of a Red Gate." },
			{ "hollow_echo", "Hollow Echo", 5, "A way of moving you saw once, in a place that shouldn't have been there.", { fight = { base = 3 }, clash = { intelligence = { base = 2 } } }, "Only for the survivors of a Double Dungeon (A-rank and up)." },
		},
	},
	{
		id = "tq_beast", name = "Monster Studies",
		blurb = "Most monsters of a kind fight the same way. Now and then one doesn't, and a Hunter who lives through it brings something back.",
		list = {
			{ "wolfs_circle", "Wolf's Circle", 1, "A dire wolf circles. You watched one long enough to learn why.", { clash = { agility = { base = 1 } } }, "Watch how a pack's leader moves, in a raid or a break." },
			{ "spiders_line", "Spider's Line", 1, "A broodmother's web holds by tension. So does yours.", { clash = { intelligence = { base = 1 } } }, "A raid in a spider nest, and a careful look at the web." },
			{ "harpys_dive", "Harpy's Dive", 2, "Up, then down, with all your weight.", { clash = { agility = { base = 2 } } }, "A raid where harpies had the high ground (D-rank and up)." },
			{ "mantis_draw", "Mantis Draw", 3, "No swing. The blade is in one place, then another.", { fight = { base = 2 } }, "A blade mantis that nearly had you (C-rank and up)." },
			{ "nagas_coil", "Naga's Coil", 3, "A sea-serpent's circles, taken for your own.", { fight = { base = 1 }, heads = 2 }, "A flooded Gate and the thing that ruled it (C-rank and up)." },
			{ "golems_patience", "Golem's Patience", 2, "The golem waited through forty blows. You learned what it was waiting for.", { toughness = 0.97 }, "A crystal golem that wouldn't move (D-rank and up)." },
			{ "basilisks_stare", "Basilisk's Stare", 4, "Not the stone. The moment before it.", { clash = { willpower = { base = 2 } }, heads = 2 }, "A basilisk's den (B-rank and up)." },
			{ "drakes_breath", "Drake's Breath", 4, "Mana shaped low and wide, the way a marsh drake breathes.", { fight = { base = 2 }, heads = 1 }, "A marsh drake, studied from too close (B-rank and up)." },
			{ "lycans_second_wind", "Lycan's Second Wind", 5, "The white lycan's last minute, which should have been its weakest.", { fight = { base = 3 }, toughness = 0.95 }, "The white lycan of a high Gate (A-rank and up)." },
		},
	},
	{
		id = "tq_abroad", name = "Exchange Arts",
		blurb = "The Association's exchange list sends a few Hunters abroad every spring for a season with a foreign school. Each school teaches its first art to a guest, and its second only to one who comes back.",
		list = {
			{ "kogetsu_ebb", "Kogetsu First Form: Ebb", 2, "A year of one form, in a hall that smelled of cedar and floor polish.", { fight = { base = 1 }, clash = { agility = { base = 1 } } }, "An exchange season at the Kogetsu school in Kanazawa (D-rank and up)." },
			{ "kogetsu_flood_tide", "Kogetsu Final Form: Flood Tide", 6, "They show it to visitors once. They showed it to you twice.", { fight = { coins = 1, base = 2 } }, "A return to the Kogetsu school, for an S-rank." },
			{ "foundry_hook", "Foundry Hook", 1, "One punch, thrown with the floor. The Foundry doesn't teach a second until the first is right.", { clash = { strength = { base = 2 } } }, "An exchange season at the Foundry, a guild gym in Pittsburgh." },
			{ "freight_line", "Freight Line", 4, "The heavy style's whole argument, in one straight line.", { fight = { base = 2 }, clash = { strength = { base = 1 } } }, "A return to the Foundry (B-rank and up)." },
			{ "nine_bends_palm", "Nine Bends Palm", 2, "The hand stops. The push arrives afterwards.", { fight = { base = 1 }, heads = 1 }, "An exchange season with the Nine Bends lineage, on the upper Yangtze (D-rank and up)." },
			{ "river_returns", "River Returns", 4, "Yield nine times. Then don't.", { toughness = 0.95, heads = 1 }, "A return to the Nine Bends lineage (B-rank and up)." },
			{ "monsoon_breath", "Monsoon Breath", 1, "In for the rain, out for the flood, on a rooftop in Pune at five in the morning.", { yearly = { sanity = 1 }, sanity = 2 }, "An exchange season learning the Monsoon Breath in Pune." },
			{ "still_water_form", "Still Water Form", 3, "The breath held at the bottom, where everything pools.", { yearly = { vitality = 3, sanity = 1 } }, "A return to the rooftop in Pune (C-rank and up)." },
			{ "lantern_oath", "Lantern Oath", 2, "The first vow of the Lantern Order, said aloud in a cold hall in Bruges.", { clash = { willpower = { base = 1 } }, toughness = 0.98 }, "An exchange season with the Lantern Order in Bruges (D-rank and up)." },
			{ "vigil_of_the_order", "Vigil of the Order", 5, "A whole night's vigil, held in one breath.", { toughness = 0.94, fight = { base = 2 } }, "A return to the Lantern Order (A-rank and up)." },
		},
	},
}

-- ── building it ──
local traits: { [string]: any } = {}
local order: { string } = {}
local list: { any } = {}
local bySlug: { [string]: any } = {}

for _, g in GROUPS do
	for i, t in g.list do
		local slug, name, tier, flavour, effects, hint = t[1], t[2], t[3], t[4], t[5], t[6]
		local id = "sk_tq_" .. slug
		local mv = moveOf[id]
		local live = if mv then string.format(" In the city: %s [%s], %s-rank and up.", mv.name, mv.slot, RANK_LETTER[mv.tier] or "E") else ""
		local def: any = {
			name = name,
			desc = string.format("Technique (%s), taught, never bought: %s %s%s", g.name, flavour, summary(effects), live),
			category = "skill",
			technique = g.id,
			techniqueGroup = g.name,
			tier = tier,
			step = i,
			hint = hint,
		}
		for k, v in effects do
			def[k] = v
		end
		traits[id] = def
		table.insert(order, id)
		local entry = { slug = slug, id = id, move = "tq_" .. slug, name = name, tier = tier, group = g.id, groupName = g.name, hint = hint }
		table.insert(list, entry)
		bySlug[slug] = entry
	end
end

return {
	traits = traits,
	order = order,
	-- for the cards (Events/Technique_*.luau), the live city's progression panel, the tests and the docs
	groups = GROUPS,
	list = list,
	bySlug = bySlug,
	summary = summary,
}
