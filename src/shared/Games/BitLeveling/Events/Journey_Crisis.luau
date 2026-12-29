--[[
	THE HUNTER'S JOURNEY: THE NATIONAL CRISES' CARDS (BitLeveling, ORIGINAL GAME CONTENT).
	Six Gate disasters of this game's own, in canon's background (JourneyQuests.CRISES): the
	player is one of the many Hunters who answered the call, never the one who changed canon.

	When the Journal opens a crisis quest (m_cr_<id>), it sets jr_on_m_cr_<id>, and the call
	comes (jr_cr_<id>, always, once). Answering sets jra_<id> (the quest's goal); winning the boss
	room sets jrw_<id> too (the quest's bonus: a legendary arm). Staying out of it brings a
	second call two years later (jr_cr_<id>_b); staying out of that too lets the crisis pass
	(jrx_<id>: the quest lapses).

	Every card here: no canon person or guild, nobody hurt on the page in any detail.
]]

local C = require(script.Parent:WaitForChild("Chapter_Kit"))
local D = require(script.Parent.Parent:WaitForChild("JourneyQuests"))

local BOSS = {
	sevenbridge = "ice_elf_warchief",
	irontide = "hive_matron",
	tidewall = "wyvern_queen",
	lamplight = "lich_archivist",
	glasswood = "dragonkin_tyrant",
	hollowcourt = "hollow_king",
}
local STAGE = {
	sevenbridge = "Ice elf raiders",
	irontide = "Iron-shelled beetles",
	tidewall = "Wyvern hatchlings",
	lamplight = "The walking dead",
	glasswood = "Glass-scaled drakes",
	hollowcourt = "The court's knights",
}
local HOLD = {
	sevenbridge = { "vitality", "Hold the bank while the ice is broken", "Stand on the bank and keep the raiders off the crews breaking the ice. The cars come off one by one." },
	irontide = { "strength", "Hold the ring road", "Shoulder to shoulder with the construction crews and their machines. Nothing gets past the ring road." },
	tidewall = { "agility", "Carry people out of the harbour", "The water is rising. Get the people in the low streets up the hill before it reaches them." },
	lamplight = { "willpower", "Hold a shelter in the dark", "Keep the lamps lit at a school shelter until the national strike teams arrive." },
	glasswood = { "intelligence", "Map the spread", "Walk the edge of the glass with a reader and tell the Association where to draw the line." },
	hollowcourt = { "willpower", "Keep the way out", "Stand at the Gate's mouth and call the way out to the people inside, over and over, so they don't forget it." },
}
local THANKS = {
	sevenbridge = "The last car came off the seventh bridge at dawn. Somebody from the Association shook your hand without taking their glove off.",
	irontide = "The tide broke on the ring road and rolled back. By evening the crews were already selling the shells for scrap.",
	tidewall = "The harbour town walked out dry. Eleven hours, they said. You gave them twelve.",
	lamplight = "The lights came back on street by street, and every one of them had people under it.",
	glasswood = "The glass stopped spreading at the line you helped draw. The forest beyond it is still glass, and very quiet.",
	hollowcourt = "The court fell. Everybody who went in remembered the way out, this time.",
}

local events = {}
for _, cr in D.CRISES do
	local id = cr.id
	local r = cr.rank
	local lower = C.LETTER[r]
	local halls = { "halls_" .. lower, "halls_" .. lower }
	local hold = HOLD[id]
	local pay = C.share(r, 0.6)
	local function choices(second: boolean): { any }
		return {
			{
				label = "Answer the call: the boss room",
				hint = "Go in with the strike teams, to the thing at its heart.",
				go = true,
				halls = halls,
				battle = BOSS[id],
				stageName = STAGE[id],
				clash = C.monster(r, 1.0),
				win = { money = pay, setFlags = { "jra_" .. id, "jrw_" .. id }, codex = { "lx_jr_cr_" .. id }, log = THANKS[id] .. " You were in the room when it ended." },
				lose = { vitality = C.HURT(r, 0.7), setFlags = { "jra_" .. id }, codex = { "lx_jr_cr_" .. id }, log = "You were carried out before the end. The strike teams finished it. Nobody says you didn't answer.", cause = "Killed answering " .. cr.name },
				fled = { setFlags = { "jra_" .. id }, codex = { "lx_jr_cr_" .. id }, log = "You pulled out when it went bad, and got two others out with you. The strike teams finished it." },
			},
			{
				label = hold[2],
				hint = hold[3],
				clash = C.check(hold[1], r, r * 3, cr.name),
				win = { money = C.share(r, 0.3), setFlags = { "jra_" .. id }, codex = { "lx_jr_cr_" .. id }, log = THANKS[id] },
				lose = { vitality = C.HURT(r, 0.45), setFlags = { "jra_" .. id }, codex = { "lx_jr_cr_" .. id }, log = "It went badly where you stood, and you stood there anyway until someone relieved you.", cause = "Killed answering " .. cr.name },
			},
			if second
				then { label = "Let it pass", hint = "The national teams will close it without you.", result = { setFlags = { "jrx_" .. id }, log = "You watched it on the news. The national teams closed it. You'll always wonder." } }
				else { label = "Not this time", hint = "If it isn't closed, the call will come again.", result = { schedule = { event = "jr_cr_" .. id .. "_b", inYears = 2 }, log = "You stayed out of it. The news ran it all night." } },
		}
	end
	local when = { flags = { "licensed", "jr_on_m_cr_" .. id }, notFlags = { "jra_" .. id, "jrx_" .. id, "world_rewritten" }, minAge = 18, maxAge = 80 }
	table.insert(events, {
		id = "jr_cr_" .. id,
		title = "National Crisis: " .. cr.name,
		text = cr.text,
		art = "gate_street",
		tags = { "danger", "gate" },
		once = true,
		always = true,
		weight = 1,
		when = when,
		choices = choices(false),
	})
	table.insert(events, {
		id = "jr_cr_" .. id .. "_b",
		title = "National Crisis: " .. cr.name .. ", Still Open",
		text = "It isn't over. " .. cr.text,
		art = "gate_street",
		tags = { "danger", "gate" },
		once = true,
		weight = 0,
		when = when,
		choices = choices(true),
	})
end

-- the Journal itself: a notebook from the family, at seven (the first page's codex entry)
table.insert(events, {
	id = "jr_notebook",
	title = "A Notebook",
	text = "Someone in the family gives you a notebook with a hard cover and your name on the front. \"Every Hunter keeps one,\" they say. \"Even the ones who never go in.\"",
	once = true,
	always = true,
	rests = true,
	weight = 1,
	-- (one of the ways a first notebook comes: VarietyData's JOURNAL come first, at 6-9)
	group = "journal_intro",
	when = { minAge = 9, maxAge = 11 },
	choices = {
		{ label = "Write your name on the first page", result = { intelligence = 1, codex = { "lx_jr_journal" }, log = "You wrote your name, very carefully, and then the date, and then nothing else for a long time." } },
		{ label = "Draw a Gate on the first page", result = { willpower = 1, codex = { "lx_jr_journal" }, log = "You drew a Gate the way it looks on the news: a blue tear in the air. It didn't look right. You kept trying." } },
	},
})

return events
