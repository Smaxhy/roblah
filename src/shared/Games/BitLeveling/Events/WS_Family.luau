--[[
	THE WORLD'S STORY: FAMILY (BitLeveling, ORIGINAL GAME CONTENT). Family that changes what you
	are and what happens to you: bonds that make you stronger or weaker, family Hunters, an
	inheritance, family asking for help (and what happens if you don't come), and deaths that
	matter. {mother} {father} {sibling} {child} {grandparent} are the life's own.

		ws_fam_*         cards that come by themselves, if the life has the person
		ws_fam_mourn     a year after someone in the family dies (WorldStory.luau queues it):
		                 {lost}, {lostKind}
		ws_fam_mourn_hunter   the same, for one who was a Hunter: their weapon comes to you
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))

local HUNTERS = K.HUNTERS
local NOT = { "world_rewritten" }

return {
	{
		id = "ws_fam_dinner", title = "The extra bowl", weight = 3, once = true, tags = { "people", "family" }, art = "home",
		text = "Every Sunday {mother} sets one extra place. Tonight a stranger in a bus uniform sits there. ‘Your family fed me the night the first Gate opened,’ she says. ‘I’ve been trying to return the bowl for years.’",
		when = { hasRelation = "mother", minAge = 18, maxAge = 60 },
		choices = {
			{ label = "Go every week", result = { relationBond = { kind = "mother", amount = 10 }, setFlags={"sundayMina"}, willpower = 2, sanity = 5, log = "You learnt her name, Mina. She taught you how to get home from any part of the city on the last bus." } },
			{ label = "Go when you can", result = { relationBond = { kind = "mother", amount = 3 }, sanity = 2, log = "Most weeks. Not all. {mother} saves you a plate either way." } },
			{ label = "Use Sundays to train", result = { strength = 2, relationBond = { kind = "mother", amount = -8 }, log = "You got stronger. The phone stopped ringing on Sundays after a while." } },
		},
	},
	{
		id = "ws_fam_old_licence", title = "{father}'s Old Licence", weight = 3, once = true, tags = { "people", "family" }, art = "home",
		text = "In a shoebox at the back of a cupboard you find a Hunter's licence with {father}'s face on it, much younger. An E-rank, from the first years of the Gates. They never once said.",
		when = { hasRelation = "father", minAge = 12, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Ask them about it", clash = K.check("charisma", 2, 5, 3, "a story nobody tells"),
				win = { relationBond = { kind = "father", amount = 12 }, willpower = 2, setFlags = { "ws_fam_hunter_line" }, log = "They showed you a little brass bell. ‘We rang once for a living person. Twice if we needed a rope. Then the cave started ringing back.’ They put the bell away before you could touch it." },
				lose = { relationBond = { kind = "father", amount = 2 }, setFlags = { "ws_fam_hunter_line" }, log = "\"Another life,\" they said, and changed the subject. But they kept smiling for the rest of the evening." } },
			{ label = "Put it back", result = { intelligence = 1, log = "Everyone has things they don't talk about. You'll ask one day." } },
		},
	},
	{
		id = "ws_fam_sibling_wakes", title = "{sibling} Awakens", weight = 3, once = true, tags = { "people", "family" }, art = "clinic",
		text = "{sibling} comes home pale and shaking, holding a clinic paper. They've awakened. A Hunter now, just like that. The family doesn't know whether to throw a party or cry.",
		when = { hasRelation = "sibling", minAge = 13, minYear = 2, notFlags = NOT },
		choices = {
			{ label = "Train them yourself", requires = { form = HUNTERS }, result = { relationBond = { kind = "sibling", amount = 12 }, charisma = 2, willpower = 1, setFlags = { "ws_fam_hunter_line" }, log = "Every morning at six, in the park. They hated it. They got good." } },
			{ label = "Be happy for them", result = { relationBond = { kind = "sibling", amount = 6 }, sanity = 3, setFlags = { "ws_fam_hunter_line" }, log = "You threw them a party. They cried anyway. Good crying." } },
			{ label = "Feel jealous", result = { relationBond = { kind = "sibling", amount = -8 }, sanity = -4, willpower = 2, setFlags = { "ws_fam_jealous" }, log = "Why them? You didn't say it. You didn't have to." } },
		},
	},
	{
		id = "ws_fam_shop", title = "{mother} Needs Help", weight = 3, once = true, tags = { "people", "family" }, art = "market",
		text = "{mother}'s little shop is in trouble. A Gate opened on the street last year and the customers never came back. There are letters from the bank on the counter that nobody has opened.",
		when = { hasRelation = "mother", minAge = 20, maxAge = 60 },
		choices = {
			{ label = "Pay off the debt", result = { money = { -12, -4 }, relationBond = { kind = "mother", amount = 14 }, charisma = 1, log = "You paid it all. {mother} cried, then shouted at you for spending your money, then cried again." } },
			{ label = "Work in the shop on weekends", clash = K.check("charisma", 2, 6, 3, "the empty street"),
				win = { relationBond = { kind = "mother", amount = 10 }, charisma = 2, log = "You put up new signs and talked to everyone who walked past. By winter, the bell over the door was ringing again." },
				lose = { relationBond = { kind = "mother", amount = 6 }, money = { -3, -1 }, log = "It closed in the end. But you were there, every weekend, and {mother} won't forget that." } },
			{ label = "Say you can't", result = { relationBond = { kind = "mother", amount = -12 }, sanity = -5, log = "\"I understand,\" {mother} said. You both knew it wasn't true." } },
		},
	},
	{
		id = "ws_fam_trapped", title = "{sibling} Is in a Gate", weight = 2, once = true, tags = { "danger", "family", "gate" }, art = "gate_street",
		text = "The phone rings at work. A Gate opened under {sibling}'s office and the floor fell in. They're inside, with twenty others, and the rescue team is an hour away.",
		when = { hasRelation = "sibling", minAge = 18, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Go in after them", requires = { form = HUNTERS, flags = { "licensed" } }, clash = K.check("strength", 3, 10, 4, "the Gate under the office"),
				win = { relationBond = { kind = "sibling", amount = 20 }, strength = 2, willpower = 2, log = "You found them on the second level, holding a door shut with a filing cabinet. You brought out all twenty-one." },
				lose = { vitality = { -18, -6 }, killRelation = "sibling", sanity = -10, log = "You got to the second level too late for {sibling}. You carried out everyone else. It doesn't feel like enough. It never will.", cause = "Killed going into a Gate after their sibling" } },
			{ label = "Call every Hunter you know", clash = K.check("charisma", 2, 7, 3, "a city of busy phones"),
				win = { relationBond = { kind = "sibling", amount = 12 }, charisma = 2, log = "Three teams answered. They had everyone out in forty minutes. {sibling} bought them all dinner." },
				lose = { killRelation = "sibling", sanity = -10, log = "Nobody picked up in time. The rescue team came in the end. Not in time for {sibling}." } },
			{ label = "Wait at the tape", result = { sanity = -6, relationBond = { kind = "sibling", amount = 4 }, log = "Four hours at the tape. Then they walked out, grey with dust, and you ran under it." } },
		},
	},
	{
		id = "ws_fam_will", title = "The Will", weight = 2, once = true, tags = { "people", "family" }, art = "office",
		text = "{grandparent} has died, quietly, in their sleep, at a good age. At the reading of the will, the lawyer clears his throat and looks at you. There's something they wanted you to have.",
		when = { hasRelation = "grandparent", minAge = 14 },
		choices = {
			{ label = "The little house by the sea", result = { killRelation = "grandparent", money = { 15, 40 }, sanity = 3, log = "You sold it in the end. You kept the key on your key ring." } },
			{ label = "The old box in the attic", result = { killRelation = "grandparent", addTrait = "relic_ws_heirloom", willpower = 2, log = "Inside: their old watch, a photo of them at your age, and a letter that starts with your name." } },
			{ label = "Share it all with the family", result = { killRelation = "grandparent", relationBond = { kind = "family", amount = 8 }, charisma = 3, log = "Everyone got something. Nobody fought. {grandparent} would have liked that." } },
		},
	},
	{
		id = "ws_fam_feud", title = "The Long Silence", weight = 2, once = true, tags = { "people", "family" }, art = "home",
		text = "You and {sibling} haven't spoken for a year, over something about money that seems smaller every month. It's their birthday tomorrow.",
		when = { hasRelation = "sibling", minAge = 24 },
		choices = {
			{ label = "Call them", result = { relationBond = { kind = "sibling", amount = 16 }, sanity = 5, log = "They picked up on the first ring. \"I was going to call you,\" they said. \"I know,\" you said." } },
			{ label = "Send a card", result = { relationBond = { kind = "sibling", amount = 6 }, log = "Two lines, a bad joke and your name. A card came back the next week. Two lines, a worse joke." } },
			{ label = "Wait for them to call", result = { relationBond = { kind = "sibling", amount = -6 }, sanity = -3, log = "They didn't. Neither did you." } },
		},
	},
	{
		id = "ws_fam_child_hunter", title = "{child} Wants to Be a Hunter", weight = 3, once = true, tags = { "people", "family" }, art = "home",
		text = "{child} has awakened, and they want to be a Hunter. They've already got the forms. They're asking you to sign.",
		when = { hasRelation = "child", minAge = 32, minYear = 3, notFlags = NOT },
		choices = {
			{ label = "Sign, and be proud", result = { relationBond = { kind = "child", amount = 10 }, sanity = -2, setFlags = { "ws_fam_hunter_line" }, log = "You signed. Then you went into the bathroom and held on to the sink for a while." } },
			{ label = "Train them first", requires = { form = HUNTERS }, result = { relationBond = { kind = "child", amount = 14 }, willpower = 2, charisma = 1, setFlags = { "ws_fam_hunter_line" }, log = "A year of training with you before the licence. They're better than you were at their age. Much better." } },
			{ label = "Refuse", result = { relationBond = { kind = "child", amount = -14 }, log = "They signed it themselves the day they turned old enough. They didn't tell you until after." } },
		},
	},
	{
		id = "ws_fam_reunion", title = "The Family Reunion", weight = 2, once = true, tags = { "people", "family" }, art = "park",
		text = "Forty relatives in one park, three barbecues, one aunt who asks everyone when they're getting married, and a cousin you've never met who turns out to be your favourite person.",
		when = { minAge = 10 },
		choices = {
			{ label = "Play with the little cousins", result = { vitality = 1, sanity = 5, relationBond = { kind = "family", amount = 3 }, log = "You were a horse, a monster, and a Gate, in that order." } },
			{ label = "Listen to the old stories", result = { intelligence = 2, relationBond = { kind = "family", amount = 3 }, log = "Great-uncle Ho was there the day the first Gate opened. He tells it differently every year." } },
			{ label = "Hide from the aunt", result = { agility = 1, log = "Behind the barbecue, under a table, up a tree. She found you anyway." } },
		},
	},
	{
		id = "ws_fam_old_parent", title = "{father} Is Getting Old", weight = 2, once = true, tags = { "people", "family" }, art = "home",
		text = "{father} fell on the stairs last week. Nothing broken, but they're slower now, and they forget where they put their glasses. The doctor says someone should keep an eye on them.",
		when = { hasRelation = "father", minAge = 38 },
		choices = {
			{ label = "Move them in with you", result = { money = { -6, -2 }, relationBond = { kind = "father", amount = 14 }, sanity = -2, willpower = 2, log = "It's crowded. It's loud. They tell the same three stories. You wouldn't change it." } },
			{ label = "Visit every day", result = { relationBond = { kind = "father", amount = 8 }, vitality = -1, log = "Every evening after work. You learned to love the bus." } },
			{ label = "Pay for a nurse", result = { money = { -10, -4 }, relationBond = { kind = "father", amount = 2 }, log = "The nurse is very good. {father} asks for you anyway." } },
		},
	},
	-- ── a year after a death in the family (WorldStory.luau) ──
	{
		id = "ws_fam_mourn", title = "The Empty Chair", weight = 0, once = false, tags = { "people", "family" }, art = "home",
		text = "It's been a year since {lost} died. Your {lostKind}. Some days you forget, and reach for the phone to tell them something. Then you remember.",
		when = { minAge = 6 },
		choices = {
			{ label = "Visit the grave", result = { willpower = 2, sanity = 6, log = "You told them everything that's happened this year. It took a while." } },
			{ label = "Carry on what they started", result = { charisma = 2, intelligence = 1, setFlags = { "ws_fam_carried_on" }, log = "Their garden, their recipes, their way of saying good morning to everyone. You do it now." } },
			{ label = "Keep busy", result = { strength = 1, sanity = -3, log = "Work, training, more work. It helps. It doesn't." } },
		},
	},
	{
		id = "ws_fam_mourn_hunter", title = "What They Carried", weight = 0, once = false, tags = { "people", "family" }, art = "hunter_office",
		text = "A year after {lost} died, the Association sends a box. Your {lostKind} was a Hunter. Inside: their licence, their gloves, worn soft, and the weapon they carried into every Gate.",
		when = { minAge = 10 },
		choices = {
			{ label = "Carry their weapon", requires = { form = HUNTERS }, result = { loot = { chance = 1, minStars = 2 }, addTrait = "relic_ws_heirloom", willpower = 3, log = "It fits your hand like it was waiting for you." } },
			{ label = "Hang it on the wall", result = { willpower = 3, sanity = 4, log = "Above the door, where you see it every time you go out. Every time you come home." } },
			{ label = "Give it to the Association's museum", result = { charisma = 2, sanity = 2, log = "There's a little card under it now, with their name. Children press their noses to the glass." } },
		},
	},
}
