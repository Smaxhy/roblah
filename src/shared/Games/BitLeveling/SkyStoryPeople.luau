--[[
	THE SHATTERED SKY'S SIX PEOPLE (BitLeveling, ORIGINAL GAME CONTENT; SkyStory.luau brings them into a life and
	keeps them there until the story is over). Four of them stand in the land itself too (Hunter/SkyRules FOLK).
	The same shapes as CarnivalPeople: CAST, ORDER, LIFE, ROLES, TOLD, LOST. What they look like: Hunter/PersonLooks.
]]

local P = {}

P.CAST = {
	{
		id = "npc_sy_kessa", first = "Kessa", last = "Rill", gender = "f",
		role = "your friend from the quay, with one yellow glove and one green",
		personality = { "loyal", "cheerful", "proud" },
		likes = { "good boots", "music", "running" },
		dislikes = { "being pitied", "being lied to", "waiting" },
		backstory = {
			"I lose a glove a week. The wind likes the left ones.",
			"Jump late. Everybody jumps early. Early is how you meet the clouds.",
			"I count beats. Don't ask me why. All right, ask me one day.",
			"My first Longwake threw me nine times. I counted that as well.",
		},
		lines = {
			greet = { "Tap twice so I know it's you.", "You came up! Hold this rope. No, the other end." },
			accept = { "Saddle's ready. So am I." },
			refuse = { "Not without my gloves." },
			farewell = { "Land soft." },
			gift = { "Is that a glove? Is it a left one?" },
		},
		look = { preset = "student" },
		recruit = { difficulty = 5 },
	},
	{
		id = "npc_sy_varo", first = "Varo", last = "Nill", gender = "m",
		role = "the whale's pilot, with white brows and a rope belt",
		personality = { "honest", "kind", "cautious" },
		likes = { "maps", "stargazing", "quiet mornings" },
		dislikes = { "being late", "loud crowds" },
		backstory = {
			"Five minutes. Every round. She has never been late. I have. Once.",
			"I keep every list. Names, not numbers. A number never waved at me.",
			"Tap the rail before you cross. She likes to know you're there.",
			"I had a license with a gold edge. I'd give it back for the same trip again.",
		},
		lines = {
			greet = { "Ten on deck. You're nine.", "Mind the rail. It's older than me." },
			accept = { "Aboard, then." },
			refuse = { "Not off the route. Not today." },
			farewell = { "Five minutes." },
			gift = { "Good rope. I'll wear it." },
		},
		look = { preset = "office" },
		recruit = { difficulty = 5 },
	},
	{
		id = "npc_sy_tovan", first = "Tovan", last = "Ash", gender = "m",
		role = "the smith on Clinker Rise, with brass caps on his thumbs",
		personality = { "loyal", "proud", "cautious" },
		likes = { "home cooking", "good boots", "puzzles" },
		dislikes = { "show-offs", "small talk" },
		backstory = {
			"Test it. Then test it like you hate it.",
			"The thumbs? I hit them for eleven years. Then I made hats for them.",
			"A forge is a kitchen that shouts.",
			"There are three pins I'd like back. Don't ask me which.",
		},
		lines = {
			greet = { "Hot side's on the left.", "Sit. Not there. That's Tuesday's iron." },
			accept = { "I'll bring the small hammer. It's the one that matters." },
			refuse = { "Me, in the air? I'm ballast." },
			farewell = { "Mind the sparks." },
			gift = { "Oh, that's honest work, that is." },
		},
		look = { preset = "shopkeeper" },
		recruit = { difficulty = 5 },
	},
	{
		id = "npc_sy_miri", first = "Miri", last = "Sedge", gender = "f",
		role = "the medic of the hanging groves, with red braids and a green case",
		personality = { "kind", "honest", "proud" },
		likes = { "green tea", "plants", "flowers" },
		dislikes = { "paperwork", "guild politics" },
		backstory = {
			"If a meeting lasts longer than a bandage, I leave.",
			"Half of this is medicine and half of it is lunch. Don't mix up the baskets.",
			"There are homes no list has. I have a list of them.",
			"I named the bees. They don't come when I call. Neither do patients.",
		},
		lines = {
			greet = { "Show me your hands. Good. Now carry this.", "You're standing on a cure. Left a bit." },
			accept = { "Give me a minute to pack the case." },
			refuse = { "Somebody has to be here when they come." },
			farewell = { "Drink some water." },
			gift = { "Seeds! You do listen." },
		},
		look = { preset = "shopkeeper" },
		recruit = { difficulty = 5 },
	},
	{
		id = "npc_sy_nel", first = "Nel", last = "Daro", gender = "f", rank = "C", class = "mage",
		role = "a flying mage with a blue scarf round one wrist",
		personality = { "cautious", "loyal", "honest" },
		likes = { "quiet mornings", "handwritten letters", "stargazing" },
		dislikes = { "small talk", "loud crowds" },
		backstory = {
			"I'm fine up there. It's rooms I can't do.",
			"The wind asks one question at a time. People ask four.",
			"I land on roofs to look at the view. That's what I say.",
			"The scarf is how I know which way to fall.",
		},
		lines = {
			greet = { "Oh. Hello. Is this your roof?", "I was just resting. I mean looking." },
			accept = { "A short way. I can do a short way." },
			refuse = { "Not today. My hands." },
			battle = { "I've got the high side." },
			hurt = { "It's only my hands." },
			farewell = { "Watch for the scarf." },
			gift = { "It's warm. How did you know?" },
		},
		look = { preset = "student" },
		recruit = { difficulty = 5 },
	},
	{
		id = "npc_sy_rusk", first = "Rusk", last = "Edda", gender = "m",
		role = "the ward clerk, with ink on both cuffs and a short wooden leg",
		personality = { "cautious", "honest" },
		likes = { "puzzles", "green tea", "handwritten letters" },
		dislikes = { "gossip", "being late" },
		backstory = {
			"Sixty wards. Fifty-nine reports. I know exactly who.",
			"The leg is oak. It keeps better time than the other one.",
			"A wrong word in a book stays wrong for a hundred years. So I'm slow.",
			"This office raised me. That's why I sharpen its pencils.",
		},
		lines = {
			greet = { "Name, ward, and please don't lean on that.", "One moment. I'm in the middle of a comma." },
			accept = { "In ink?" },
			refuse = { "It isn't on the list." },
			farewell = { "Shut the door softly. The dust is filed." },
			gift = { "Blotting paper. The good kind." },
		},
		look = { preset = "salaryman" },
		recruit = { difficulty = 5 },
	},
}

P.ORDER = { "kessa", "varo", "tovan", "miri", "nel", "rusk" }
-- (trade: what a bond with them is good for, Bonds.TRADES)
P.LIFE = {
	kessa = { kind = "friend", older = 0, bond = 40, card = "t01", trade = "teacher" },
	varo = { kind = "acquaintance", older = 34, bond = 26, card = "t02", trade = "guard" },
	tovan = { kind = "acquaintance", older = 22, bond = 26, card = "t04", trade = "smith" },
	miri = { kind = "acquaintance", older = 12, bond = 26, card = "t04", trade = "nurse" },
	nel = { kind = "acquaintance", older = 5, bond = 24, card = "t07", trade = "scholar" },
	rusk = { kind = "acquaintance", older = 25, bond = 22, card = "a02", trade = "clerk" },
}
P.ROLES = {
	kessa = {
		k_school = "your oldest friend, who runs the riding school", rift = "who was your friend, and left both gloves on your desk",
		k_back = "your friend, who came home with two new saddles", k_left = "who sold her saddle and never writes",
	},
	varo = { v_home = "the whale's pilot, who still counts the deck", v_lost = "the whale's pilot" },
	tovan = { t_repairs = "the smith who calls every bad pin back", t_ban = "who was a smith, and carves wooden tools now" },
	miri = { m_clinic = "the medic with a garden and no fence", m_road = "the medic who lives on the whale" },
	nel = { n_ground = "who teaches riders to read the wind", n_flight = "the mage who flies the last short leg" },
	rusk = { r_open = "the clerk whose books are open to anybody", r_out = "who was the ward clerk, and signs his own name now" },
}
P.TOLD = {
	kessa = {
		{ "k_school", "Kessa opens a riding school. The first lesson is in the dark, with both feet on the floor." },
		{ "k_left", "Kessa takes her saddles to the far farms. She never writes to you again." },
		{ "k_back", "Kessa comes home with two new saddles. You are old enough to need the wider one. She never says so." },
	},
	varo = {
		{ "v_home", "Varo gives up the helm on his own terms. His old rope belt becomes the rail on the first training boat." },
		{ "v_lost", "Varo died at the berth. The pilots still tap the rail twice before a crossing, just as he did." },
	},
	tovan = {
		{ "t_repairs", "Tovan calls every bad pin back to the forge. His last job is a handle that even tired hands can turn." },
		{ "t_ban", "The smiths shut Tovan out of the forge. He spends his days carving little wooden copies of the tools he misses." },
	},
	miri = {
		{ "m_clinic", "Miri takes down her garden fence. Beds of healing flowers spread along a new public path." },
		{ "m_road", "Miri sells her orchard and takes a room on the whale. Nobody waits longer than one round for a visit." },
	},
	nel = {
		{ "n_ground", "Nel gives up long flights and teaches riders to read the wind. Her hands grow steady enough to sew." },
		{ "n_flight", "Nel forms a relay of mages. Each flies one short leg. On good days she takes the last one herself." },
	},
	rusk = {
		{ "r_open", "Rusk opens the records to anybody with a question. He gives the low shelf to the shortest readers." },
		{ "r_out", "Rusk loses his post. His letters still reach the wards, signed with his name alone." },
	},
}
-- (what the story's own answers end a life with; nothing else may, until it's over)
P.LOST = { v_lost = { "varo", "Varo Nill died at the berth, holding the rail." } }

return P
