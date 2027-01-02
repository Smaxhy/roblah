--[[
	SAGA: YOUR OWN GUILD (ORIGINAL GAME CONTENT). A Hunter founds a guild in a rented room
	and takes it, or fails to take it, to a tower. Guilds, raid rights, the Association's
	auctions and emergency Gates follow canon; the guild, its rival (the Ironvale Guild) and
	every person in it are this game's own. No canon guild is involved.

	Chain: sg_guild_01 (opener) > 02 > 03 > 04 > 05 > 06 > 07 (or 07x, the collapse) > 08.
	Follow-ups are weight 0 and reached only by `schedule`; each one re-checks its `when`.
	The other road (a later life's guild isn't the last one's): b2 > b3 > b4 > b5 > b6 > 08 (or 07x).
	Variety.road says which one a guild takes, when its first year is over.
	Fates: fate_guild_master, fate_guild_fell.
]]

local HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
local MID_UP = { "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

-- a follow-up beat: never drawn at random, shown at most once (even if two paths schedule
-- it), and never in a world that was rewritten (there are no guilds there)
local function beat(e)
	e.weight = 0
	e.once = true
	local w = e.when or {}
	w.minAge = w.minAge or 18
	w.notFlags = w.notFlags or {}
	table.insert(w.notFlags, "world_rewritten")
	table.insert(w.notFlags, "done_" .. e.id)
	e.when = w
	local function mark(r)
		if r then
			r.setFlags = r.setFlags or {}
			table.insert(r.setFlags, "done_" .. e.id)
		end
	end
	mark(e.result)
	for _, c in e.choices or {} do
		mark(c.result)
		mark(c.win)
		mark(c.lose)
	end
	return e
end

return {
	{
		id = "sg_guild_01",
		title = "A Guild of Your Own",
		text = "You've raided under other people's names for long enough. A registration form for a new guild is on your table: a name, a master, three licensed members and a fee to the Association. The fee is the easy part. The hard part is everything after.",
		weight = 4,
		once = true,
		when = { minAge = 22, maxAge = 45, minYear = 3, form = MID_UP, flags = { "licensed" }, notFlags = { "sg_career_arc", "world_rewritten" } },
		choices = {
			{
				label = "Found it with your own savings",
				hint = "50 {currency}. Nobody owns a piece of you.",
				requires = { min = { money = 50 } },
				result = { money = -50, setFlags = { "sg_career_arc", "sgg_on", "sgg_own" }, schedule = { event = "sg_guild_02", inYears = 1 }, codex = { "lore_rights" }, log = "You registered the {last} Guild in a rented room above a phone shop. Three members, one desk, and a sign you painted yourself." },
			},
			{
				label = "Take an investor's money",
				hint = "A crystal-trading firm will pay for everything. They'd like a say.",
				-- (the guild is still yours: the firm owns a share, not the name)
				result = { money = 10, setFlags = { "sg_career_arc", "sgg_on", "sgg_own", "sgg_investor" }, schedule = { event = "sg_guild_02", inYears = 1 }, codex = { "lore_rights" }, log = "The firm paid the fee, the rent and a year of salaries. Their man sits in on your meetings and takes notes." },
			},
			{ label = "Not yet", result = { log = "You put the form in a drawer. It's still there. (DO, then Guild: found it any time.)" } },
		},
	},
	-- FOUNDING ONE WHEN YOU CHOOSE (the DO tab's "Found a guild", Activities.luau bl_found_guild):
	-- the same form, never by chance, as often as you put it off
	{
		id = "sg_guild_found",
		title = "A Guild of Your Own",
		text = "The Association's clerk hands you the form: a name, a master, three licensed members and a fee. The fee is the easy part. The hard part is everything after.",
		weight = 0,
		-- (not while on another guild's payroll: that guild's strike list is yours)
		when = { minAge = 20, flags = { "licensed" }, notFlags = { "sgg_on", "world_rewritten" }, career = { "none", "collection_crew", "freelance_hunter", "assoc_surveillance", "assoc_staff", "police", "paramedic", "office", "construction", "reporter", "researcher", "shop" } },
		choices = {
			{
				label = "Found it with your own savings",
				hint = "50 {currency}. Nobody owns a piece of you.",
				requires = { min = { money = 50 } },
				result = { money = -50, setFlags = { "sg_career_arc", "sgg_on", "sgg_own" }, schedule = { event = "sg_guild_02", inYears = 1 }, codex = { "lore_rights" }, log = "You registered the {last} Guild in a rented room above a phone shop. Three members, one desk, and a sign you painted yourself." },
			},
			{
				label = "Take an investor's money",
				hint = "A crystal-trading firm pays for it all. They'd like a say.",
				result = { money = 10, setFlags = { "sg_career_arc", "sgg_on", "sgg_own", "sgg_investor" }, schedule = { event = "sg_guild_02", inYears = 1 }, codex = { "lore_rights" }, log = "The firm paid the fee, the rent and a year of salaries. Their man sits in on your meetings and takes notes." },
			},
			{ label = "Not yet", result = { log = "You fold the form and keep it. The desk will be there." } },
		},
	},
	-- ══ THE OTHER ROAD: small Gates, a landlord, and a street that needs somebody ══
	beat({
		id = "sg_guild_b2",
		title = "The First Call",
		text = "The phone rings for the first time. It's not a raid. It's the noodle shop downstairs: there's something in the cellar, about so big, and it's eaten the onions. The Association would take a week. Your three members already have their coats on.",
		tags = { "danger" },
		when = { flags = { "sgg_on" }, form = HUNTERS },
		choices = {
			{
				label = "Go down first",
				clash = { stat = "strength", foe = "What's in the cellar", enemy = "gate_d", coins = 3, base = 12, coinPower = 5, fight = true, fixed = true },
				win = { strength = 2, charisma = 1, money = { 4, 10 }, setFlags = { "sgg_rep", "sgg_street" }, schedule = { event = "sg_guild_b3", inYears = 1 }, log = "It was bigger than 'about so big'. They paid you in noodles, for life, and told everyone on the street." },
				lose = { vitality = { -36, -16 }, setFlags = { "sgg_shaky", "sgg_street" }, schedule = { event = "sg_guild_b3", inYears = 1 }, cause = "Killed in a cellar, on their guild's first call", log = "It got out through the kitchen. You got it in the end, in the road, in front of everybody." },
			},
			{
				label = "Charge them properly",
				hint = "A guild is a business.",
				result = { money = { 12, 20 }, intelligence = 1, schedule = { event = "sg_guild_b3", inYears = 1 }, log = "You sent a bill with a stamp on it. They paid. They cross the road now when they see you." },
			},
			{
				label = "Lure it out with onions",
				clash = { stat = "intelligence", foe = "Something that likes onions", coins = 2, base = 9, coinPower = 4, fixed = true },
				win = { intelligence = 2, luck = 1, setFlags = { "sgg_rep", "sgg_street" }, schedule = { event = "sg_guild_b3", inYears = 1 }, log = "It followed you all the way back into the Gate. You shut it with one onion to spare." },
				lose = { vitality = { -20, -8 }, setFlags = { "sgg_street" }, schedule = { event = "sg_guild_b3", inYears = 1 }, log = "It liked onions. It liked you more. You still can't eat soup without looking behind you." },
			},
		},
	}),
	beat({
		id = "sg_guild_b3",
		title = "Nobody Else Would Have Him",
		text = "The only one who came to your open day is sixty-one. He carried other people's bags through Gates for forty years, and last month the orb gave him a rank, by mistake or by kindness. Every guild in the city has said no. He's ironed his shirt.",
		when = { flags = { "sgg_on" } },
		choices = {
			{ label = "Put him on the strike team", hint = "He knows every way out of a Gate.", result = { luck = 2, charisma = 1, setFlags = { "sgg_old_hand" }, schedule = { event = "sg_guild_b4", inYears = 1 }, log = "He can't lift much. He hasn't once led anyone the wrong way. He knew which walls were hollow by the sound of his own boots." } },
			{ label = "Ask him to teach the others", result = { intelligence = 2, setFlags = { "sgg_old_hand", "sgg_star" }, schedule = { event = "sg_guild_b4", inYears = 1 }, log = "He started with how to pack a bag. They laughed. By the third week nobody was laughing, and nobody was getting hurt." } },
			{ label = "Say no, kindly", result = { sanity = -3, schedule = { event = "sg_guild_b4", inYears = 1 }, log = "He thanked you for your time. He left his number, in case you ever needed a bag carried." } },
		},
	}),
	beat({
		id = "sg_guild_b4",
		title = "Thirty Days",
		text = "A letter from the landlord. The whole building's been sold: you, the phone shop, and the noodles. Thirty days. In your place there'll be a parking garage with a waterfall. The noodle lady reads it twice and asks if the waterfall would be hot.",
		when = { flags = { "sgg_on" } },
		choices = {
			{
				label = "Buy the building",
				hint = "60 {currency}. All three floors, and the damp.",
				requires = { min = { money = 60 } },
				result = { money = -60, charisma = 2, setFlags = { "sgg_house" }, schedule = { event = "sg_guild_b5", inYears = 1 }, log = "You own a building. It leaks on two floors and sings on the third. Everybody's rent is the same as it was." },
			},
			{
				label = "Get the whole street to sign",
				clash = { stat = "charisma", foe = "A parking garage", coins = 2, base = 9, coinPower = 4 },
				win = { charisma = 3, setFlags = { "sgg_house", "sgg_street" }, schedule = { event = "sg_guild_b5", inYears = 1 }, log = "Eleven hundred names, and one paw. The council looked at it, and then out of the window, where all eleven hundred were." },
				lose = { sanity = -3, money = -10, schedule = { event = "sg_guild_b5", inYears = 1 }, log = "It went to a vote, and lost by two. You carried the noodle lady's pots to the new place yourselves." },
			},
			{ label = "Move out to the edge of the city", result = { money = -5, willpower = 1, setFlags = { "sgg_edge" }, schedule = { event = "sg_guild_b5", inYears = 1 }, log = "It used to be a bus garage. You can park a bus in the meeting room. There's more sky than you know what to do with, and the Gates out there had nobody at all." } },
		},
	}),
	beat({
		id = "sg_guild_b5",
		title = "A Very Good Offer",
		text = "A woman in a white coat puts a folder on your desk. Her guild has two hundred Hunters, its own hospital, and a canteen with a pianist. They want all of you. Every name's in there already, with a number next to it. Yours has the most zeros.",
		when = { flags = { "sgg_on" } },
		choices = {
			{ label = "Show everyone the folder", result = { charisma = 2, sanity = 2, setFlags = { "sgg_told" }, schedule = { event = "sg_guild_b6", inYears = 1 }, log = "You put it on the table and went out for an hour. When you came back it was under the short leg of the desk. Two had gone. The rest had made soup." } },
			{ label = "Ask for something else instead", hint = "Beds in that hospital.", result = { intelligence = 2, setFlags = { "sgg_beds" }, schedule = { event = "sg_guild_b6", inYears = 1 }, log = "'We're not for sale,' you said. 'But we do get hurt.' She laughed. Then she crossed out all the zeros and wrote 'six beds, always'." } },
			{ label = "Sell", hint = "60 {currency}, and the sign comes down.", result = { money = 60, sanity = -4, setFlags = { "fate_guild_fell" }, clearFlags = { "sgg_on" }, log = "The pianist's very good. Your old members sit at four different tables. Somebody kept the sign. Nobody will say who." } },
		},
	}),
	beat({
		id = "sg_guild_b6",
		title = "The Night Nobody Came",
		text = "It opens at the end of your own street, in the rain, on a holiday. Every big guild's line is ringing out. The Association says forty minutes. You count: there are seven of you. Then the noodle lady comes out with a ladle, and behind her there's everybody.",
		tags = { "danger" },
		when = { flags = { "sgg_on" }, form = HUNTERS },
		choices = {
			{
				label = "Seven at the front. Go.",
				clash = { stat = "strength", foe = "A Gate on your own street", enemy = "gate_b", coins = 3, base = 15, coinPower = 6, fight = true, fixed = true },
				win = { strength = 4, charisma = 3, money = { 20, 60 }, setFlags = { "sgg_top" }, schedule = { event = "sg_guild_08", inYears = 1 }, log = "Forty minutes later the Association came round the corner at a run, and stopped. You were all eating noodles on the curb. Nobody had told them it was finished." },
				lose = { vitality = { -90, -40 }, sanity = -6, setFlags = { "sgg_falling" }, schedule = { event = "sg_guild_07x", inYears = 1 }, cause = "Killed holding the end of their own street", log = "You held it for thirty-one minutes. The corner shop isn't there now, and nor are some of the people who stood with you." },
			},
			{
				label = "Use the street: every door, every pot",
				clash = { stat = "intelligence", foe = "A Gate on your own street", coins = 3, base = 11, coinPower = 5, fixed = true },
				win = { intelligence = 3, charisma = 3, setFlags = { "sgg_top" }, schedule = { event = "sg_guild_08", inYears = 1 }, log = "They came out of the Gate into fishing nets, hot broth, and two hundred people who knew every alley. Your guild's the only one in the city with a ladle on its badge." },
				lose = { vitality = { -60, -30 }, sanity = -8, setFlags = { "sgg_falling" }, schedule = { event = "sg_guild_07x", inYears = 1 }, cause = "Killed holding the end of their own street", log = "You should never have let them stand there. None of them has ever said so." },
			},
			{ label = "Get everybody out, and let the street go", result = { willpower = 2, sanity = -3, schedule = { event = "sg_guild_08", inYears = 1 }, log = "Nobody was hurt. Not one. It took two years to build it back, and everyone who lives there built a bit, and it's a little crooked, and it's yours." } },
		},
	}),
	beat({
		id = "sg_guild_02",
		title = "The First Gate",
		text = "The {last} Guild's first purchase: the raid rights to a C-rank Gate in an underpass. Your three members are looking at you the way you used to look at your old raid leaders. Now you're the one who has to be right.",
		tags = { "danger" },
		when = { flags = { "sgg_on" }, form = HUNTERS },
		choices = {
			{
				label = "Lead from the front",
				clash = { stat = "strength", foe = "A C-rank dungeon", enemy = "gate_c", coins = 3, base = 13, coinPower = 5, fight = true, fixed = true },
				win = { strength = 2, charisma = 2, money = { 10, 25 }, setFlags = { "sgg_rep" }, schedule = { event = "sg_guild_03", inYears = 1 }, log = "Nobody got hurt. You sold the crystals that night and paid everyone before you paid yourself. Word gets around about things like that." },
				lose = { vitality = { -44, -20 }, sanity = -4, setFlags = { "sgg_shaky" }, schedule = { event = "sg_guild_03", inYears = 1 }, cause = "Killed leading their guild's first raid", log = "You got everyone out, barely. One of the three handed in their notice the next week." },
			},
			{
				label = "Plan it to the minute",
				hint = "Maps, timings, a fallback for every chamber.",
				clash = { stat = "intelligence", foe = "A C-rank dungeon's layout", coins = 2, base = 10, coinPower = 4, fixed = true },
				win = { intelligence = 2, money = { 8, 20 }, setFlags = { "sgg_rep" }, schedule = { event = "sg_guild_03", inYears = 1 }, log = "It went exactly the way you drew it. Your members started calling you 'the planner', and they meant it kindly." },
				lose = { vitality = { -30, -12 }, sanity = -3, setFlags = { "sgg_shaky" }, schedule = { event = "sg_guild_03", inYears = 1 }, cause = "Killed leading their guild's first raid", log = "The third chamber wasn't on your map. You improvised. It was ugly." },
			},
			{
				label = "Hire a veteran to lead it",
				hint = "10 {currency}. Safe, and not quite yours.",
				requires = { min = { money = 10 } },
				result = { money = { -6, 4 }, schedule = { event = "sg_guild_03", inYears = 1 }, log = "The veteran did the job well, and made sure everyone knew whose job it had been." },
			},
		},
	}),
	beat({
		id = "sg_guild_03",
		title = "The Rookie",
		text = "A B-rank rookie, measured last month, is being chased by every guild in the city. They came to your open day anyway, because 'the big guilds put rookies on porter duty for a year'. The Ironvale Guild has offered them twice what you can.",
		when = { flags = { "sgg_on" } },
		choices = {
			{
				label = "Offer a real share and a real role",
				clash = { stat = "charisma", foe = "Ironvale's offer", coins = 2, base = 8, coinPower = 3 },
				win = { charisma = 2, setFlags = { "sgg_star" }, schedule = { event = "sg_guild_04", inYears = 1 }, log = "They signed with you, on the back of a takeaway menu, then properly the next day." },
				lose = { sanity = -2, schedule = { event = "sg_guild_04", inYears = 1 }, log = "They signed with Ironvale. They looked sorry about it." },
			},
			{
				label = "Match Ironvale's money",
				hint = "40 {currency}.",
				requires = { min = { money = 40 } },
				result = { money = -40, setFlags = { "sgg_star" }, schedule = { event = "sg_guild_04", inYears = 1 }, log = "You matched it. Your accountant made a noise you'd never heard a person make." },
			},
			{ label = "Let them go", result = { schedule = { event = "sg_guild_04", inYears = 1 }, log = "You wished them luck. You meant it, and it still stung." } },
		},
	}),
	beat({
		id = "sg_guild_04",
		title = "Ironvale",
		text = "The Ironvale Guild has started buying the raid rights to every Gate your team bids on, at a loss, a day before the auction closes. Someone is telling them your bids. Your members are getting restless: no Gates, no pay.",
		when = { flags = { "sgg_on" } },
		choices = {
			{
				label = "Outbid them",
				hint = "40 {currency}. See who blinks.",
				requires = { min = { money = 40 } },
				result = { money = -40, setFlags = { "sgg_held", "met_npc_jaehyuk_nam" }, addRelation = { kind = "rival", name = "Jaehyuk Nam", bond = 22, roster = "npc_jaehyuk_nam" }, schedule = { { event = "sg_guild_05", inYears = 1 }, { event = "ns_jaehyuk_nam_1", inYears = 1 }, { event = "ns_jaehyuk_nam_1_k", inYears = 1 } }, log = "You won three auctions in a row and lost money on all of them. Ironvale blinked first. After the third, Jaehyuk Nam, Ironvale's A-rank Mage, who has never lost a raid bid, found you in the corridor. 'Somebody is feeding us your numbers,' he said. 'I don't like winning like that. I'll beat you properly.'" },
			},
			{
				label = "Report it to the Association",
				clash = { stat = "intelligence", foe = "A pattern nobody wants to see", coins = 2, base = 9, coinPower = 4 },
				win = { intelligence = 2, setFlags = { "sgg_clean" }, schedule = { event = "sg_guild_05", inYears = 1 }, codex = { "lore_kha" }, log = "The Association found the pattern and fined Ironvale. Their bids got very ordinary, very fast." },
				lose = { sanity = -3, schedule = { event = "sg_guild_05", inYears = 1 }, log = "No proof. The Association thanked you for your report." },
			},
			{
				label = "Find the leak yourself",
				clash = { stat = "intelligence", foe = "Someone careful", coins = 2, base = 8, coinPower = 3 },
				win = { intelligence = 1, willpower = 1, setFlags = { "sgg_leak_found" }, schedule = { event = "sg_guild_05", inYears = 1 }, log = "You fed three different bids to three different people and watched which one Ironvale matched." },
				lose = { sanity = -2, schedule = { event = "sg_guild_05", inYears = 1 }, log = "You suspected everyone for a month. It did nothing for morale." },
			},
		},
	}),
	beat({
		id = "sg_guild_05",
		title = "The Leak",
		text = "Your vice-master puts a phone on your desk: months of messages, from someone inside the {last} Guild to an Ironvale officer. Your bids. Your raid schedule. The name on the account is someone who's been with you since the room above the phone shop.",
		when = { flags = { "sgg_on" } },
		choices = {
			{ label = "Talk to them alone; give a second chance", result = { charisma = 1, sanity = -3, setFlags = { "sgg_forgave" }, schedule = { event = "sg_guild_06", inYears = 1 }, log = "They cried. They said Ironvale had bought up their family's debts. You believed them, mostly." } },
			{ label = "Hand everything to the Association", result = { willpower = 2, setFlags = { "sgg_clean" }, schedule = { event = "sg_guild_06", inYears = 1 }, log = "The Surveillance Team took the phone and your statement. Ironvale's officer lost their license. So did your founding member." } },
			{ label = "Bury it, to protect the guild's name", result = { sanity = -5, setFlags = { "sgg_buried" }, schedule = { event = "sg_guild_06", inYears = 1 }, log = "You moved them to a desk with no access to anything and told nobody why. The secret sat in the office like a smell." } },
			{
				label = "Buy out the investor who placed them",
				hint = "60 {currency}. The firm's man brought them in.",
				requires = { flags = { "sgg_investor" }, min = { money = 60 } },
				result = { money = -60, setFlags = { "sgg_free" }, clearFlags = { "sgg_investor" }, schedule = { event = "sg_guild_06", inYears = 1 }, log = "The firm had placed them. You paid the firm back every won, with interest, and changed the locks." },
			},
		},
	}),
	beat({
		id = "sg_guild_06",
		title = "Guild War",
		text = "It stops being about auctions. In a B-rank Gate your team held the rights to, Ironvale Hunters were waiting in the second chamber. Nobody admits anything. Two of your people are in hospital. Your members want an answer, and the city's guild forums are calling it a war.",
		tags = { "danger" },
		when = { flags = { "sgg_on" }, form = HUNTERS },
		choices = {
			{
				label = "Answer them in the field",
				hint = "B-rank Hunters, and they'll be ready.",
				clash = { stat = "strength", foe = "Ironvale's strike team", enemy = "rogue_hunter", coins = 3, base = 20, coinPower = 6, fight = true, fixed = true },
				win = { strength = 3, charisma = 2, setFlags = { "sgg_won" }, schedule = { event = "sg_guild_07", inYears = 1 }, log = "You met their strike team at the next Gate and made them leave it. Nobody died. Everybody understood." },
				lose = { vitality = { -80, -36 }, sanity = -6, setFlags = { "sgg_falling" }, schedule = { event = "sg_guild_07x", inYears = 1 }, cause = "Killed in a guild war", log = "Ironvale was ready for you." },
			},
			{
				label = "Take it to the Association",
				hint = "Only works if they already have something on Ironvale.",
				requires = { flags = { "sgg_clean" } },
				result = { intelligence = 1, setFlags = { "sgg_won" }, schedule = { event = "sg_guild_07", inYears = 1 }, log = "With the leak already on file, the Association didn't need convincing. Ironvale lost its raid rights for a year, and half its members." },
			},
			{
				label = "Keep your people together and working",
				clash = { stat = "willpower", foe = "A guild that wants to give up", coins = 3, base = 10, coinPower = 3 },
				win = { willpower = 3, charisma = 1, setFlags = { "sgg_won" }, schedule = { event = "sg_guild_07", inYears = 1 }, log = "You visited both of them in hospital every day and took every small Gate going. Ironvale ran out of money before you ran out of nerve." },
				lose = { sanity = -8, setFlags = { "sgg_falling" }, schedule = { event = "sg_guild_07x", inYears = 1 }, log = "People started leaving, one apologetic message at a time." },
			},
		},
	}),
	beat({
		id = "sg_guild_07",
		title = "The Emergency Gate",
		text = "The Association calls: an A-rank Gate is close to breaking beside a hospital, and the big guilds are all committed elsewhere. Take it, and the {last} Guild gets the tax break and the headlines. Fail, and there won't be a {last} Guild.",
		tags = { "danger" },
		when = { flags = { "sgg_on" }, form = HUNTERS },
		choices = {
			{
				label = "Take it",
				hint = "An A-rank boss room.",
				clash = { stat = "strength", foe = "An A-rank Gate", enemy = "gate_a", coins = 4, base = 28, coinPower = 8, fight = true, fixed = true },
				win = { strength = 4, charisma = 3, money = { 40, 120 }, setFlags = { "sgg_top" }, schedule = { event = "sg_guild_08", inYears = 1 }, log = "You cleared it with six hours to spare. The hospital sent the guild a cake shaped like a Gate. It was on the news for a week." },
				lose = { vitality = { -130, -60 }, sanity = -8, setFlags = { "sgg_falling" }, schedule = { event = "sg_guild_07x", inYears = 1 }, cause = "Killed leading an emergency A-rank raid", log = "A bigger guild had to come and finish it. The headlines were theirs." },
			},
			{
				label = "Take it with a coalition of small guilds",
				clash = { stat = "charisma", foe = "Five guild masters in one room", coins = 3, base = 10, coinPower = 4 },
				win = { charisma = 3, money = { 20, 60 }, setFlags = { "sgg_top" }, schedule = { event = "sg_guild_08", inYears = 1 }, log = "Five small guilds, one plan, your name at the top of it. You cleared it together, and the others still send you new-year cards." },
				lose = { sanity = -6, money = -10, setFlags = { "sgg_falling" }, schedule = { event = "sg_guild_07x", inYears = 1 }, log = "The coalition fell apart over who'd lead. The Gate went to someone else, and so did half your members." },
			},
			{ label = "Turn it down", result = { sanity = -2, schedule = { event = "sg_guild_08", inYears = 2 }, log = "You said your people weren't ready. It was true, and it cost you. The {last} Guild grew the slow way after that." } },
		},
	}),
	beat({
		id = "sg_guild_07x",
		title = "The Collapse",
		text = "Members leaving, raid rights going to other guilds, rent due on a floor you can't fill. The {last} Guild is dying, and everyone in it knows.",
		when = { flags = { "sgg_on" } },
		choices = {
			{ label = "Close it with dignity", result = { sanity = -4, willpower = 2, setFlags = { "fate_guild_fell" }, clearFlags = { "sgg_on" }, log = "You paid every member their last share, closed the account and took the sign down yourself." } },
			{
				label = "Put everything you have into saving it",
				hint = "30 {currency}, and a lot of luck.",
				requires = { min = { money = 30 } },
				clash = { stat = "luck", foe = "A guild's last month", coins = 2, base = 8, coinPower = 3 },
				win = { money = -30, sanity = 2, clearFlags = { "sgg_falling" }, schedule = { event = "sg_guild_08", inYears = 1 }, log = "A big contract came in the week your savings ran out. It worked, somehow. You never quite believed it." },
				lose = { money = -30, sanity = -6, setFlags = { "fate_guild_fell" }, clearFlags = { "sgg_on" }, log = "It wasn't enough. It was never going to be enough." },
			},
			{ label = "Fold it into a bigger guild", result = { money = { 10, 30 }, setFlags = { "fate_guild_fell" }, clearFlags = { "sgg_on" }, log = "The {last} Guild became a branch office of someone else's. You kept a desk, and the sign, which nobody else wanted." } },
		},
	}),
	beat({
		id = "sg_guild_08",
		title = "Guild Master",
		text = "The {last} Guild has a floor in a tower in {district} now, a waiting list of rookies and a seat on the city's guild council. A magazine wants to photograph you in front of your own sign.",
		when = { flags = { "sgg_on" } },
		choices = {
			{ label = "Lead it for the rest of your career", result = { charisma = 3, sanity = 5, setFlags = { "fate_guild_master" }, log = "You stopped raiding every Gate and started choosing which ones were worth your people. That turned out to be the harder job." } },
			{ label = "Give the field to your vice-master", result = { intelligence = 2, sanity = 6, setFlags = { "fate_guild_master" }, log = "Your vice-master leads the strike teams now. You do the auctions, the contracts and the funerals, and you're good at all three." } },
			{ label = "Keep going through the Gate first", result = { strength = 2, sanity = 2, setFlags = { "fate_guild_master" }, log = "Guild master on paper, first through the Gate in practice. Your vice-master despairs of you." } },
		},
	}),
	{
		id = "sg_guild_09",
		title = "The Last Briefing",
		text = "Your last raid briefing as guild master. The room is full of Hunters who weren't born when you painted the first sign above the phone shop.",
		weight = 4,
		once = true,
		when = { minAge = 58, flags = { "fate_guild_master" }, notFlags = { "world_rewritten" } },
		result = { sanity = 5, charisma = 1, log = "You went through the plan, wished them luck and told them to come home. They clapped. You pretended something was in your eye." },
	},
}
