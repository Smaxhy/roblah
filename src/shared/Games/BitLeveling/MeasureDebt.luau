--[[
	ACT 2 OF THE MONARCHS AGAINST THE MEASURE: THE DEBT (BitLeveling, ORIGINAL GAME CONTENT; docs/ENDGAME_ARCS.md).
	What the Weigher could not weigh is written down as owed. The street forgets your name for a second, and at
	night something with a book walks up and reads your moves out loud.

		the morning     td_name     (Events/Measure_Act2) dealt once, after act 1, to rank S and up or an upgraded class
		                a choice that is remembered: td_called, td_copied or td_waited (HELP says what each does)
		the way in      td_ledger   the year after, or from the Hunter record (the same button as act 1's)
		the Gate        measure_2   three halls; in each the Clerk holds one of your moves (HunterLive/Measure/Ledger);
		                            then THE AUDITOR (HunterLive/Measure/Auditor)
		afterwards      td_page     four crossed-out names, and a knock on the door
		the raid        td_again -> measure_2r, as often as you like, alone or with the party

	MeasureArc merges `gates` into its own and asks year() here. What is kept is the life's own flags (td_*).
	The numbers are the same for everybody (tests/scale_fixed_check).
]]
local M: any = {}

M.LIVE = false -- (false: no card, no button, no year of it)
M.RANK = 6 -- (S)
M.PLACE = "ledgerhall"
M.BOSS = "measure_auditor"

local TRIAL = { tier = 2, hp = 1.4, dmg = 1.4, lead = 4.6, line = "Every book in here is a Hunter it has collected. One of them is open, and it's yours." }
local RAID = { tier = 2, hp = 1.5, dmg = 1.55, lead = 5.2, line = "It has turned to a new page for you. It wrote small, to get everything on." }

-- (`takes`: which of your moves the Clerk holds in there, by its key)
local STAGES = {
	{
		name = "The Reading Room", goal = "names", foes = 8, alive = 4, hp = 1, kind = "measure_clerk", takes = "E",
		say = "It has one of your moves. Four books here are open. Stand by the lit one until its name is back.",
		tip = "Go to the book with the light over it and stay close. It counts even while you fight.",
	},
	{
		name = "The Interest", goal = "interest", foes = 5, alive = 5, hp = 0.9, kind = "measure_weight", takes = "R",
		say = "It says you owe. Everything you bring down pays some of it back.",
		tip = "Bring them down with something different each time: a new move pays double.",
	},
	{
		name = "The Fair Copy", goal = "lines", foes = 9, alive = 4, hp = 0.9, kind = "measure_rod", takes = "T",
		say = "It is writing on this floor. There's a gap in every line.",
		tip = "The lines come down the hall one after another. Stand in the gap and let them pass.",
	},
	{ name = "The Last Desk" },
}
M.BOSS_TIPS = {
	"It writes down the last three moves you used. Use one of those again and it answers with your own move.",
	"Four different moves in a row fill its page. While it turns the page it stands open.",
	"At the end it reads your own fight back to you. Where you struck, wait. Where you waited, strike.",
}

local function gate(id: string, title: string, trial: any, beats: any): any
	return {
		id = id, measure = true, safe = true, own = "auditor", act = 2, theme = M.PLACE, title = title,
		bossName = "The Auditor", bossTitle = "It has you in writing", bossKind = "measure_auditor", bossScale = 2.2,
		trial = trial, stages = STAGES, rooms = STAGES, beats = beats,
	}
end
M.gates = {
	measure_2 = gate("measure_2", "The Debt", TRIAL, {
		enter = {
			{ who = "Warden Seo", line = "Those aren't books, {you}. Read a spine. They're names, all the way up." },
			{ who = "Warden Seo", line = "It took a move off you. You can feel where it was, can't you? Then go and get it back." },
		},
		cleared = {
			[1] = { { who = "Warden Seo", line = "Four people just woke up somewhere and remembered who they are. Keep going." } },
			[3] = { { who = "Warden Seo", line = "One desk left. There's a lamp on. It's still writing." } },
		},
		boss = { { who = "{boss}", line = "*it turns to a clean page, and writes your name at the top*", tone = "boss" } },
		phase = {
			[2] = { { who = "Warden Seo", line = "It's got a second pen! It'll answer you twice now. Don't repeat yourself!" } },
			[3] = { { who = "Warden Seo", line = "It's reading you back from the start. So don't be who you were!" } },
		},
		won = { { who = "Warden Seo", line = "It's all coming off the pages, {you}. All of them. There's one it couldn't let go of. Four names." } },
		lost = { { who = "Warden Seo", line = "Out you come. It closed your book. It didn't get to write the last line." } },
		fled = { { who = "Warden Seo", line = "Everything it took is yours again out here. Go back when you're ready." } },
	}),
	measure_2r = gate("measure_2r", "The Auditor, Again", RAID, {
		enter = { { who = "Warden Seo", line = "The lamp's on again. New books on the bottom shelf, {you}. It never stops." } },
		boss = { { who = "{boss}", line = "*it finds your page without looking*", tone = "boss" } },
		won = { { who = "Warden Seo", line = "Crossed it out again. You've got better handwriting than it has." } },
		lost = { { who = "Warden Seo", line = "We've got you. It wrote that one down in capitals." } },
		fled = { { who = "Warden Seo", line = "It'll keep your page. It keeps everybody's." } },
	}),
}
do
	local again = {}
	for i, s in STAGES do
		again[i] = table.clone(s)
		if s.foes then
			again[i].foes = s.foes + 2
		end
	end
	M.gates.measure_2r.stages, M.gates.measure_2r.rooms, M.gates.measure_2r.raidOf = again, again, "measure_2"
end

M.HELP = {
	td_called = "Everybody you rang says your name back: in the first hall two of the four books are open already.",
	td_copied = "Your moves are on your arm in ink: what the Clerk takes from you comes back much stronger.",
	td_waited = "You saw how it writes: the Auditor's answers come slower.",
}
M.PICKS = { "td_called", "td_copied", "td_waited" }
-- (what comes back is this much stronger, for the rest of the Gate; with a copy)
M.BACK, M.COPIED = 1.3, 1.55

-- what it leaves behind, one for each class (Hunter/Measure/Arms)
M.ARM = {
	fighter = "ml_last_word", tanker = "ml_closed_book", assassin = "ml_two_nibs", ranger = "ml_strike_out", mage = "ml_open_page", healer = "ml_reading_lamp",
}
M.STARS = 3
M.BEST = 5

local function flags(life: any): any
	return if type(life) == "table" and type(life.flags) == "table" then life.flags else {}
end
function M.pick(life: any): string?
	local f = flags(life)
	for _, id in M.PICKS do
		if f[id] then
			return id
		end
	end
	return nil
end
-- where a life is in it: "name" (the morning is still to come), "ledger" (go in), "again" (the raid)
function M.at(life: any): string
	if flags(life).td_paid then
		return "again"
	end
	return if M.pick(life) then "ledger" else "name"
end
M.CARD = { name = "td_name", ledger = "td_ledger", again = "td_again" }

local function waiting(life: any, id: string): boolean
	if life.pending == id then
		return true
	end
	for _, s in life.scheduled or {} do
		if s.event == id then
			return true
		end
	end
	return false
end
-- the year turns (MeasureArc.year calls it, for whoever may: `may`): the morning once, a year after the
-- Weigher at the earliest; the way in the year after; what was on the last page when it is over
function M.year(life: any)
	life.scheduled = life.scheduled or {}
	life.history = life.history or {}
	local at = M.at(life)
	if at == "name" and not waiting(life, "td_name") then
		-- (not in the same year as the act before it)
		if life.age > (tonumber(life.history.tm_date) or tonumber(life.history.tm_date_quiet) or life.age) then
			table.insert(life.scheduled, { event = "td_name", age = life.age })
		end
	elseif at == "again" and not life.history.td_page and not waiting(life, "td_page") then
		table.insert(life.scheduled, { event = "td_page", age = life.age })
	elseif at == "ledger" and not waiting(life, "td_ledger") and life.age - (tonumber(life.history.td_ledger) or -10) >= 3 then
		table.insert(life.scheduled, { event = "td_ledger", age = life.age })
	end
end

return M
