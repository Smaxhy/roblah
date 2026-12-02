--[[
	THE HUNTER'S CHAPTERS: HOW IT ENDED (ORIGINAL GAME CONTENT; Chapter_Kit.luau builds them).
	Rank is fixed at awakening (canon), and the Association never sends a Hunter more than one
	rank above their licence, so an E-rank's campaign ends at chapter 4, a D's at 6, a C's at 8,
	a B's at 10. Some time after that last chapter, the news brings the rest of it: the Long
	Hall opened, other Hunters went in, and the Wren Team came home. An A- or S-rank who
	finished chapter 12 gets the long table instead. A life on canon's line that let the world
	be rewritten never had Gates; it gets a stranger who feels familiar.
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))

local told = {}
for r = 1, 4 do
	local last = C.lastFor(r)
	for _, e in C.coda({
		key = "told_" .. C.LETTER[r],
		title = "How It Ended",
		chance = 0.5,
		when = { flags = { "hc_done_" .. last }, form = C.FORMS[r], district = C.KOREA, notFlags = { "hc_told" } },
		text = "Years after your last Gate on the trail, the news comes on an ordinary afternoon: an S-rank Gate on the street where the Wren Team went in, a joint raid of the city's best, and at dusk seven people walking out of it, squinting, as if they've been gone a few weeks. Your phone rings. It's Doyeon, crying too hard to speak, and then a second voice comes on the line. 'Are you the one who found my pin?' says Jiwon Seonu.",
		choices = {
			{
				label = "Go to the street",
				result = { charisma = 2, sanity = 6, setFlags = { "hc_told" }, meet = { who = "jiwon", kind = "friend", bond = 50, age = { 26, 27 } }, codex = { "lx_hc_wren_home" }, log = "You got there before the helicopters left. Jiwon shook your hand with both of hers. 'Everyone keeps telling me what you did,' she said. 'Tell me yourself. Slowly. I've got time now.'" },
			},
			{
				label = "Just listen to her voice",
				result = { sanity = 8, setFlags = { "hc_told" }, codex = { "lx_hc_wren_home" }, log = "You listened to her talk, about the hall and the shelves and the Warden made of keys, until your phone died. Then you sat in the dark kitchen and laughed until you couldn't." },
			},
		},
	}) do
		table.insert(told, e)
	end
end

return C.join(
	told,
	C.coda({
		key = "table",
		title = "The Long Table",
		chance = 0.6,
		when = { flags = { "hc_done_12" }, district = C.KOREA },
		text = "The Kestrel Guild's long table has seven more chairs than it used to, which is too many for the room, so they've knocked through into the noodle shop's storeroom. Jiwon Seonu sits at the head of it and asks everyone, one by one, what she missed. When she gets to you, she doesn't ask anything. She just says, 'The next one?', and waits.",
		choices = {
			{ label = "Say yes", result = { charisma = 2, willpower = 2, setFlags = { "hc_next" }, log = "'Good,' Jiwon said. 'There's a Gate in a car park I don't like the look of.' Down the table, Doyeon put her head in her hands and laughed." } },
			{ label = "Say not yet", result = { sanity = 6, log = "'Not yet's an answer,' Jiwon said. 'I gave it to my brother for years.' She passed you the noodles, and the evening went on without any Gates in it at all." } },
		},
	}),
	C.coda({
		key = "rewritten",
		era = "rewritten",
		title = "The Wren Club",
		chance = 0.5,
		when = { flags = { "hc_seen_1_open" } },
		text = "In a world that never had Gates, there's a hiking club that meets on Saturday mornings outside a noodle shop: seven of them, the Wren Club, with a small bird stitched on their rucksacks, and an eighth woman with her wrist in a cast who always says she'll come next time. You walk past them one ordinary morning and stop, as if someone had called your name.",
		choices = {
			{ label = "Say hello", result = { sanity = 4, charisma = 1, log = "The woman with the cast looked up and gave you the polite smile people give strangers, and then, for a second, a real one. 'Have we met?' she said. 'I feel as if we've met.'" } },
			{ label = "Let them go", result = { sanity = 2, log = "You let them go up the hill without you. The feeling stayed with you all day, like a word on the tip of your tongue." } },
		},
	})
)
