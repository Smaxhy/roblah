--[[
	AWAKENING CARDS. Engine/HunterWorld.awakening rolls whether a life awakens (and at what
	rank and class: ORIGINAL odds; canon gives none) and queues aw_wake_<rank>. The rank is
	the rank for life (canon). aw_reawaken_<rank> is the old second awakening (by chance): it is
	no longer dealt (Rank Day and the earned re-assessment replaced both: Events/RankDay), and
	stays only for a save that had one waiting.
	Never drawn at random (weight 0).
]]

local RANKS = { "E", "D", "C", "B", "A", "S" }
local FORMS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }

local OPENINGS = {
	E = "You woke at four in the morning with a fever that wasn't a fever, and your hands felt like someone else's for a week. The Association's reading was so low the technician checked it twice: {gRank}, {gClass}. Awake, but barely.",
	D = "It happened in the middle of an ordinary day: a pressure behind your eyes, a rush, then everything sharper. At the {gCity} branch, the measurement came back {gRank}. A {gClass}. Enough to work. Not enough to be anyone.",
	C = "You fainted on the subway, and when you came to, the handrail you'd grabbed was bent in your fist. The Association's reading: {gRank}, {gClass}. The technician smiled for the first time all day. Guilds would be calling.",
	B = "You slept for three days, and woke to a room too loud, too bright and far too slow. The reading at the {gCity} branch drew a supervisor out of a meeting: {gRank}, {gClass}. A guild recruiter was waiting in the lobby when you left.",
	A = "You awakened in one night, so hard the window glass cracked. The branch had to recalibrate the device: {gRank}, {gClass}. There are maybe a few hundred like you in the country, and everyone you love will treat you differently now.",
	S = "The measuring device broke, and a second one from headquarters read {gRank}, {gClass}. Nobody spoke. The country has had only a handful of S-ranks, and now there is you. Every phone in the building has started ringing.",
}

local cards = {}
for i, L in RANKS do
	table.insert(cards, {
		id = "aw_wake_" .. L,
		title = "Awakening: {gRank}",
		-- (builds) the reading shows the build too (Hunter/Builds: {gBuild}, {gArch})
		text = OPENINGS[L] .. " It also showed your mana's shape: {gBuild}, archetype {gArch}.",
		weight = 0,
		when = { flags = { "hw_on_aw_wake_" .. L } },
		tags = { "awakening" },
		choices = {
			{
				label = "Register with the Association",
				hint = "A Hunter's licence: legal raids, guild work, and your rank on record.",
				result = { form = FORMS[i], setFlags = { "licensed", "awakened" }, clearFlags = { "hw_on_aw_wake_" .. L }, sanity = 2, codex = { "lore_awakening", "lore_ranks", "lore_classes" }, log = "You were measured, photographed and licensed: a {gRank} Hunter, {gClass}, archetype {gArch}. The card is heavier than it looks." },
			},
			{
				label = "Keep it to yourself for now",
				hint = "You're still yourself. Probably. You can register later (an activity).",
				result = { form = FORMS[i], setFlags = { "awakened", "unregistered" }, clearFlags = { "hw_on_aw_wake_" .. L }, sanity = -1, codex = { "lore_awakening" }, log = "You told nobody. You started noticing how fragile door handles are." },
			},
		},
	})
	if i > 1 then
		table.insert(cards, {
			id = "aw_reawaken_" .. L,
			title = "A Second Awakening",
			text = "It came back, the fever-that-isn't from years ago, and this time it didn't stop. When you could stand again you went straight to the Association. The old record said {gTrueRank}. The new measurement says {gRank}. The technician says reawakenings are so rare most of them are rumours.",
			weight = 0,
			when = { flags = { "hw_on_aw_reawaken_" .. L } },
			tags = { "awakening", "strange" },
			choices = {
				{
					label = "Have the Association record it",
					result = { form = FORMS[i], setFlags = { "licensed", "reawakened_public" }, clearFlags = { "hw_on_aw_reawaken_" .. L }, sanity = 4, codex = { "lore_reawakening" }, log = "Re-registered at {gRank}. The news ran a small story about it, without your name." },
				},
				{
					-- (one rank on record at a time: turning the reading down keeps the old rank,
					-- it doesn't leave a licence that says one rank on a body of another)
					label = "Keep your old rank",
					hint = "Nothing changes. Your rank stays where it was.",
					result = { clearFlags = { "hw_on_aw_reawaken_" .. L }, sanity = 1, codex = { "lore_reawakening" }, log = "You asked them not to record it. Your rank stays {gTrueRank}, on paper and in the field." },
				},
			},
		})
	end
end
return cards
