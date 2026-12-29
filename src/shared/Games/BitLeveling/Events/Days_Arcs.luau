--[[
	DAYS: THE BIG DAYS AND THE LONG STORIES (BitLeveling, ORIGINAL GAME CONTENT). The days a life
	remembers: the year after Rank Day, Licence Day and its first-day nerves, being a Leveler (the
	orb that couldn't find the top of you) as you grow; and the quieter side of this game's own
	arcs, Saltwind Island and the Old Crowns, the years after: the people, the places, what stays.

	The arc cards wait on the arcs' own flags (Events/WS_Island.luau, Events/WS_Crowns.luau), so
	they only come to a life that lived the arc. Built with Events/Npc_Kit.luau (Kit.world); every
	name here is the game's own, and nothing here is a canon place, monster or person.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))
local chk = K.check
local HUNTERS = K.HUNTERS

return K.worlds({
	-- ── Rank Day, after ───────────────────────────────────────────────────
	{
		id = "da_rank_after_e", title = "The Year After Rank Day", weight = 4, once = true, tags = { "self", "school" },
		when = { minAge = 13, maxAge = 14, form = "hunter_e", minYear = 2 },
		text = "An E on your card. At school some kids act like it's a joke. Your old taekwondo teacher says E is where everyone real starts.",
		choices = {
			{ label = "Train like it matters", result = { strength = 1, agility = 1, willpower = 2, log = "Every morning before school. The jokes stopped when you started beating them at the bleep test." } },
			{ label = "Laugh along", result = { charisma = 2, log = "'E for Excellent,' you said. It stuck. People liked you for it." } },
		},
	},
	{
		id = "da_rank_after_none", title = "No Light at All", weight = 4, once = true, tags = { "self", "school" },
		when = { minAge = 13, maxAge = 15, form = "human", minYear = 2 },
		text = "The orb stayed dark for you on Rank Day, like it does for most people. Half your class did glow. The lunch table feels different now.",
		choices = {
			{ label = "Find your own thing", result = { intelligence = 2, willpower = 1, log = "Robotics club. By spring you'd built something no Hunter could: a drone that found lost cats." } },
			{ label = "Stay close to your friends", result = { charisma = 2, sanity = 2, log = "They didn't care. Of course they didn't care. You'd been silly to worry." } },
		},
	},
	{
		id = "da_rank_family_party", title = "The Rank Day Party", weight = 3, once = true, tags = { "family" },
		when = { minAge = 12, maxAge = 13, hasRelation = "mother", form = { "hunter_c", "hunter_b", "hunter_a", "hunter_s" }, minYear = 3 },
		text = "{mother} has invited the whole street to celebrate your rank. There's a banner. There's a cake shaped like a sword. There are cousins you've never met.",
		choices = {
			{ label = "Enjoy it", result = { charisma = 2, sanity = 3, relationBond = { kind = "mother", amount = 6 }, log = "You ate three slices of sword. {mother} cried in the kitchen, happy." } },
			{ label = "Ask for something smaller", result = { relationBond = { kind = "mother", amount = 2 }, sanity = 1, log = "Just family, just dinner. {mother} understood. Mostly." } },
		},
	},
	-- ── Licence Day ───────────────────────────────────────────────────────
	{
		id = "da_licence_day", title = "A New Photo", weight = 5, once = true, tags = { "hunter", "self" },
		when = { form = HUNTERS, flags = { "licensed" }, minAge = 16, maxAge = 30, minYear = 2 },
		text = "The Association sends you a new licence in a plain brown envelope: a new photo, your rank, the same number. The number is yours for life. The card feels heavier than it should.",
		choices = {
			{ label = "Frame the envelope", result = { sanity = 3, log = "The licence goes in your wallet. The envelope goes on the wall." } },
			{ label = "Call home first", result = { charisma = 1, sanity = 2, log = "Nobody picked up the first time. The second time, everybody did, all at once." } },
			{ label = "Go straight to the board", result = { willpower = 2, money = 1, log = "You had a job by that same afternoon: a crystal count. Boring. Brilliant." } },
		},
	},
	{
		id = "da_licence_first_gate_nerves", title = "The Night Before", weight = 4, once = true, tags = { "hunter", "self" },
		when = { form = HUNTERS, flags = { "licensed" }, minAge = 16, minYear = 2 },
		text = "Tomorrow is your first real Gate. Your bag has been packed for three days. You've checked it nine times. It's two in the morning.",
		choices = {
			{ label = "Check the bag again", result = { intelligence = 1, sanity = -1, log = "Everything was there. It had been there all nine times." } },
			{ label = "Go for a walk", result = { sanity = 3, log = "The streets were empty and quiet. By the time you got home, you could sleep." } },
			{ label = "Text the team", result = { charisma = 2, log = "Everyone was awake. Everyone was nervous. That helped more than you'd think." } },
		},
	},
	{
		id = "da_licence_renewal", title = "Renewal Day", weight = 3, once = true, tags = { "hunter", "work" },
		when = { form = HUNTERS, minAge = 26 },
		text = "Licence renewal: a fitness test, an eye test, and a form asking you to list 'all monsters fought' in a box the size of a stamp.",
		choices = {
			{ label = "Ace the fitness test", clash = chk("vitality", 2, 5, 2, "an examiner with a stopwatch"),
				win = { vitality = 2, sanity = 1, log = "Best time in the room. The examiner wrote 'show-off' in the margin, smiling." },
				lose = { vitality = 1, log = "You passed, just. Time to stretch more." } },
			{ label = "Write 'lots' in the box", result = { charisma = 1, log = "They accepted it. Apparently everyone writes 'lots'." } },
		},
	},
	-- ── the Leveler ───────────────────────────────────────────────────────
	{
		id = "da_leveler_secret", title = "The Card That Says Unbounded", weight = 4, once = true, tags = { "self" },
		when = { flags = { "leveler" }, minAge = 13, maxAge = 18 },
		text = "Your card still says UNBOUNDED under the E. You keep it face down in your wallet. A classmate has noticed you never show it.",
		choices = {
			{ label = "Show them", clash = chk("charisma", 2, 4, 2, "a classmate's questions"),
				win = { charisma = 2, sanity = 2, log = "'So nobody knows how far you'll go?' they said. 'That's the coolest thing I've ever heard.'" },
				lose = { sanity = -1, log = "They told everyone. It was a strange week. Then the next thing happened, and they forgot." } },
			{ label = "Keep it to yourself", result = { willpower = 2, log = "One day it'll show on its own. Until then, it's yours." } },
		},
	},
	{
		id = "da_leveler_retest", title = "Another Retest", weight = 3, once = true, tags = { "self" },
		when = { flags = { "leveler" }, minAge = 14, form = HUNTERS },
		text = {
			"Retest day. The same orb, the same tired technician, the same light climbing up past where it should stop. 'Still can't find the top,' she says. 'See you next year.'",
			"The Association's yearly retest. The technician has started bringing you a coffee. 'Let's see what you've done this time.'",
		},
		choices = {
			{ label = "Ask what she thinks", result = { intelligence = 1, sanity = 2, log = "'I think you should keep going,' she said. 'And eat breakfast.'" } },
			{ label = "Push yourself harder", result = { strength = 1, agility = 1, willpower = 1, log = { "You trained all winter. The light climbed a little higher.", "Harder, longer, earlier. The orb noticed." } } },
		},
	},
	-- ── Saltwind Island, after ────────────────────────────────────────────
	{
		id = "da_isle_ferry", title = "Going Home by Sea", weight = 4, once = true, tags = { "people", "story" },
		when = { flags = { "ws_isle_end" }, minAge = 13, minYear = 3 },
		text = "A boat is taking the Saltwind families home. Only them: the island's closed to everybody else. They're standing on the deck with plants, and suitcases, and each other.",
		choices = {
			{ label = "Carry the heavy ones aboard", result = { sanity = 4, charisma = 1, setFlags = { "da_isle_visited" }, log = "Forty-one suitcases, a piano stool and a goat. The last one off the gangplank was you. They'd tried quite hard to keep you." } },
			{ label = "Wave from the pier", result = { sanity = 2, log = "The whole boat waved back. Somebody threw a tangerine. You caught it." } },
		},
	},
	{
		id = "da_isle_glass_market", title = "Glass from the Island", weight = 3, once = true, tags = { "people", "story" },
		when = { flags = { "ws_isle_end" }, minAge = 13, minYear = 3 },
		text = "Islanders sell jewellery made from the swarm's broken wing-glass at a market stall: thin as paper, blue as the sea. The money goes to rebuilding.",
		choices = {
			{ label = "Buy a pendant", requires = { min = { money = 1 } }, result = { money = -1, sanity = 3, luck = 1, log = "It catches the light like water. People ask about it all the time." } },
			{ label = "Volunteer at the stall", result = { charisma = 2, log = "You sold forty pendants in a weekend and heard forty island stories." } },
		},
	},
	{
		id = "da_isle_hunter_memorial", title = "The Island's Memorial", weight = 3, once = true, tags = { "hunter", "story" },
		when = { flags = { "ws_isle_landed" }, form = HUNTERS, minAge = 18 },
		text = "A year after the landing, the islanders unveil a stone by the harbour with the relief force's names. Yours is on it. So are some who didn't come home.",
		choices = {
			{ label = "Say a few words", clash = chk("charisma", 2, 5, 2, "a harbour full of faces"),
				win = { charisma = 2, sanity = 3, log = "You kept it short. You said their names. The whole harbour said them back." },
				lose = { sanity = 2, log = "You couldn't get the words out. An old woman held your hand until you could." } },
			{ label = "Stand at the back", result = { sanity = 2, willpower = 1, log = "You stood with the others who'd been there. Nobody needed to talk." } },
		},
	},
	-- ── the Old Crowns, after ─────────────────────────────────────────────
	{
		id = "da_crown_sky_clear", title = "The Clear Sky", weight = 4, once = true, tags = { "people", "story" },
		when = { flags = { "ws_crown_on" }, minAge = 13 },
		text = "A year since the three crowns of light faded from the sky. Kids in the park still look up before they play, just to check.",
		choices = {
			{ label = "Look up with them", result = { sanity = 3, log = "Blue, empty, ordinary. The best sky in the world." } },
			{ label = "Start a game instead", result = { charisma = 2, sanity = 2, log = "Tag, then hide and seek. By the end nobody was looking up at all." } },
		},
	},
	{
		id = "da_crown_rebuild", title = "The Town That Became a Forest", weight = 3, once = true, tags = { "people", "story" },
		when = { flags = { "ws_crown_on" }, minAge = 16 },
		text = "One of the towns the Thorn Mother turned to forest has decided to keep some of it. A volunteer crew is building a school around a giant tree.",
		choices = {
			{ label = "Join the crew", result = { strength = 2, sanity = 3, setFlags = { "da_crown_tree_school" }, log = "The classroom has a tree trunk in the middle of it. The kids love it." } },
			{ label = "Send money for books", requires = { min = { money = 1 } }, result = { money = -1, charisma = 1, sanity = 2, log = "They sent a photo: a shelf full of books, under green leaves." } },
		},
	},
	{
		id = "da_crown_shelter_reunion", title = "The Shelter Reunion", weight = 3, once = true, tags = { "people", "story" },
		when = { flags = { "ws_crown_shelter" }, minAge = 16 },
		text = "The people you sheltered with during the war meet every year now, in the same basement, with better food.",
		choices = {
			{ label = "Bring a dish", result = { charisma = 2, sanity = 4, log = "Somebody brought the same tinned peaches you all ate that night. Everyone laughed until they cried." } },
			{ label = "Bring the old torch", result = { sanity = 3, log = "You put it on the table, switched on. Nobody needed it. Everybody looked at it." } },
		},
	},
	-- ── family that matters ───────────────────────────────────────────────
	{
		id = "da_fam_sibling_gate_worry", title = "{sibling} Won't Pick Up", weight = 4, once = true, tags = { "family", "people" },
		when = { hasRelation = "sibling", minAge = 18, flags = { "ws_fam_hunter_line" } },
		text = "{sibling} went into a Gate this morning. It should have closed by noon. It's nine at night and their phone goes straight to voicemail.",
		choices = {
			{ label = "Go to the Gate site", requires = { form = HUNTERS }, clash = K.monster(2, 0.8, "a Gate that stayed open too long", "strength"),
				win = { relationBond = { kind = "sibling", amount = 15 }, willpower = 2, log = "You went in after them. They were fine, stuck behind a fallen tunnel, furious their phone had died. You'd never hugged them so hard." },
				lose = { vitality = K.hurt(2, 0.5), relationBond = { kind = "sibling", amount = 12 }, log = "You got knocked about getting to them, but you got to them. They carried you out, for once." } },
			{ label = "Wait by the phone", result = { sanity = -3, relationBond = { kind = "sibling", amount = 6 }, log = "At 1 a.m. it rang. 'Phone died. Sorry. I'm fine.' You sat on the kitchen floor and breathed." } },
		},
	},
	{
		id = "da_fam_parent_proud", title = "{father} Keeps a Scrapbook", weight = 3, once = true, tags = { "family", "people" },
		when = { hasRelation = "father", form = HUNTERS, minAge = 20 },
		text = "Visiting home, you find a scrapbook on the shelf. Every newspaper clipping with your name in it, cut out neatly, with the date written underneath.",
		choices = {
			{ label = "Tell them you saw it", result = { relationBond = { kind = "father", amount = 12 }, sanity = 3, log = "They went red and said it was 'for the records'. They added a clipping while you watched." } },
			{ label = "Put it back quietly", result = { sanity = 4, log = "You never said. But you sent home every clipping after that." } },
		},
	},
})
