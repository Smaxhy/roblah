--[[
	THE MONARCHS AGAINST THE MEASURE (BitLeveling, ORIGINAL GAME CONTENT; the plan: docs/ENDGAME_ARCS.md).
	The orb that reads every twelve-year-old isn't a machine. It is an eye, and what looks through it counts.

	ACT 1, THE NUMBER OVER YOUR HEAD. One morning everybody in the street has a number over their head for a
	second, and yours is the highest. The exam centre is empty, and the orb in it is awake.

		the morning     tm_number   (Events/Measure_Act1) dealt once, to rank A and up or an upgraded class
		                a choice that is remembered: tm_told, tm_wrote or tm_quiet (HELP says what each does)
		the way in      tm_centre   the year after, or from the Hunter record (the button beside the Crown Gate's)
		the Gate        measure_1   three halls and THE WEIGHER (server/HunterLive/Measure)
		afterwards      tm_date     the last number is a date, a year from now
		the raid        tm_again -> measure_1r, as often as you like, alone or with the party

	What is kept is the life's own flags (tm_*), nothing else.
	`gates` are the walked ones: Spec merges them into pack.storyDungeons, HunterLive/ClassTrial reads the rest.
	  stages   the halls (their goals: server/HunterLive/Measure/Halls)      own   the boss runs itself (Measure/Weigher)
	  trial    what a hard Gate's monsters have on top of the leader's rank, and `lead`: who it was written for.
	           The same for everybody (tests/scale_fixed_check).
]]
local M: any = {}

M.LIVE = true -- (false: no card, no button, no year of it)
M.RANK = 5 -- (A)
M.PLACE = "examhall"
M.BOSS = "measure_weigher"

local TRIAL = { tier = 2, hp = 1.3, dmg = 1.3, lead = 4.2, line = "Nothing in here is alive. All of it can count, and it has counted you." }
local RAID = { tier = 2, hp = 1.4, dmg = 1.45, lead = 4.8, line = "It has weighed you before. This time it knows what to bring." }

local STAGES = {
	{
		name = "The Waiting Hall", goal = "order", foes = 7, hp = 1, kind = "measure_clerk",
		say = "Every one of them has a number. Bring them down in order, the smallest first.",
		tip = "Look at the numbers over their heads and take the smallest one next. The wrong one calls another.",
	},
	{
		name = "The Balance", goal = "scales", drop = "scales", foes = 6, hp = 1, kind = "measure_weight",
		say = "The bridges are scales. Walk down the middle, or stand one each side.",
		tip = "A bridge tips when you stay on one side of it. Keep to the line down the middle and keep moving.",
	},
	{
		name = "The Ruled Floor", goal = "ruler", foes = 10, alive = 5, hp = 0.9, kind = "measure_rod",
		say = "The floor is a ruler. Whatever it crosses out isn't there any more.",
		tip = "White crosses come up on a stretch before it goes. Step over the next long line and fight there.",
	},
	{ name = "The Weighing Room" },
}
M.BOSS_TIPS = {
	"Hit it from both sides of the white line. When the beam hangs level it can't strike you, and it stands open.",
	"In the pan? Three good blows from anybody break the chain, and so does striking it yourself.",
	"When its pans come off, only one half of the floor is safe. The beam points at the other one.",
}

local function gate(id: string, title: string, trial: any, beats: any): any
	return {
		id = id, measure = true, safe = true, own = "weigher", theme = M.PLACE, title = title,
		bossName = "The Weigher", bossTitle = "It has never once been wrong", bossKind = "measure_weigher", bossScale = 2.3,
		trial = trial, stages = STAGES, rooms = STAGES, beats = beats,
	}
end

M.gates = {
	measure_1 = gate("measure_1", "The Number Over Your Head", TRIAL, {
		enter = {
			{ who = "Warden Seo", line = "I had my hand on that orb when I was twelve, {you}. It never looked at me." },
			{ who = "Warden Seo", line = "This isn't the exam center. It's what the exam center is folded round. Go slowly." },
		},
		cleared = {
			[1] = { { who = "Warden Seo", line = "Those numbers are children. Every one of them is somebody it read." } },
			[3] = { { who = "Warden Seo", line = "There's a room ahead with nothing in it but a pair of scales. I don't like that at all." } },
		},
		boss = { { who = "{boss}", line = "*the beam swings, and stops, and one pan is lower than the other*", tone = "boss" } },
		phase = {
			[2] = { { who = "Warden Seo", line = "It isn't guessing your weight any more. It's going to take it. Keep out of those pans!" } },
			[3] = { { who = "Warden Seo", line = "It's come out wrong. It has never come out wrong before!" } },
		},
		won = { { who = "Warden Seo", line = "It wrote something down before it went, {you}. That isn't a number. That's a date." } },
		lost = { { who = "Warden Seo", line = "Got you. Up. It hasn't finished with you, and you haven't finished with it." } },
		fled = { { who = "Warden Seo", line = "You came out the way you went in. Good. Go back when you're ready." } },
	}),
	measure_1r = gate("measure_1r", "The Weigher, Again", RAID, {
		enter = { { who = "Warden Seo", line = "The orb's awake again. Same halls, {you}. It has brought more weights." } },
		boss = { { who = "{boss}", line = "*both pans come up empty, and the beam points at you*", tone = "boss" } },
		won = { { who = "Warden Seo", line = "Wrong again, then. I'm starting to enjoy this." } },
		lost = { { who = "Warden Seo", line = "We've got you. It'll keep." } },
		fled = { { who = "Warden Seo", line = "It'll still be there. It isn't going anywhere, is it?" } },
	}),
}
-- (the raid's halls are fuller)
do
	local again = {}
	for i, s in STAGES do
		again[i] = table.clone(s)
		if s.foes then
			again[i].foes = s.foes + 2
		end
	end
	M.gates.measure_1r.stages, M.gates.measure_1r.rooms, M.gates.measure_1r.raidOf = again, again, "measure_1"
end

-- (act 2, The Debt: its own file, and its own switch)
M.debt = require(script.Parent:WaitForChild("MeasureDebt")) :: any
for id, g in M.debt.gates do
	M.gates[id] = g
end

-- (act 3, Kings Without Worlds: the same)
M.kings = require(script.Parent:WaitForChild("MeasureKings")) :: any
for id, g in M.kings.gates do
	M.gates[id] = g
end

-- (act 4, The Climb: five floors, each a Gate of its own)
M.climb = require(script.Parent:WaitForChild("MeasureClimb")) :: any
for id, g in M.climb.gates do
	M.gates[id] = g
end

-- (act 5, Nobody's Number: the room the arc ends in, and the Measure itself. Only its cards open it, and they wait for LIVE)
M.last = require(script.Parent:WaitForChild("MeasureEnd")) :: any
for id, g in M.last.gates do
	M.gates[id] = g
end
-- (not the Measure's at all, but a Gate of the same make: the dungeon beneath, BeneathGate.luau)
M.beneath = require(script.Parent:WaitForChild("BeneathGate")) :: any
for id, g in M.beneath.gates do
	M.gates[id] = g
end

-- what the choice on that morning does, in there (server/HunterLive/Measure reads the flag of whoever leads)
M.HELP = {
	tm_told = "Your family counts with you: once, when you're nearly down, they call you back up.",
	tm_wrote = "Warden Seo has your list: she calls the reckoning early, and you get longer to move.",
	tm_quiet = "Nobody knows you're coming: the first hall is half empty.",
}
M.PICKS = { "tm_told", "tm_wrote", "tm_quiet" }

-- what it leaves behind, one for each class (Hunter/Measure/Arms)
M.ARM = {
	fighter = "mz_longbeam", tanker = "mz_even_ground", assassin = "mz_two_grains", ranger = "mz_plumbline", mage = "mz_awake_orb", healer = "mz_true_bell",
}
M.STARS = 3 -- (the first time; each raid that is won puts one more star on it, up to BEST)
M.BEST = 5

local function flags(life: any): any
	return if type(life) == "table" and type(life.flags) == "table" then life.flags else {}
end
function M.upgraded(life: any): boolean
	local f = flags(life)
	return f.up_monarch == true or f.upgraded_1 == true or f.upgraded_2 == true or f.upgraded_3 == true
end
function M.may(life: any, rank: number?): boolean
	return M.LIVE and type(life) == "table" and life.alive ~= false and flags(life).licensed == true and ((tonumber(rank) or 0) >= M.RANK or M.upgraded(life))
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
-- where a life is in it: "number" (the morning is still to come), "centre" (go in), "again" (the raid)
function M.at(life: any): string
	local f = flags(life)
	if f.tm_weighed then
		return "again"
	end
	return if M.pick(life) then "centre" else "number"
end
M.CARD = { number = "tm_number", centre = "tm_centre", again = "tm_again" }

-- act 2 is for whoever has brought the Weigher down, from rank S on (or an upgraded class)
function M.mayDebt(life: any, rank: number?): boolean
	return M.debt.LIVE and type(life) == "table" and life.alive ~= false and flags(life).licensed == true and flags(life).tm_weighed == true
		and ((tonumber(rank) or 0) >= M.debt.RANK or M.upgraded(life))
end
-- act 3 is for whoever has done act 2, from the same rank on
function M.mayKings(life: any, rank: number?): boolean
	return M.kings.LIVE and type(life) == "table" and life.alive ~= false and flags(life).licensed == true and flags(life).td_paid == true
		and ((tonumber(rank) or 0) >= M.kings.RANK or M.upgraded(life))
end
-- act 4 is for whoever has done act 3 and has a crown
function M.mayClimb(life: any): boolean
	return M.climb.LIVE and type(life) == "table" and life.alive ~= false and flags(life).licensed == true and flags(life).tk_plumbed == true and M.climb.crowned(life)
end
-- act 5 is for whoever has won all five floors
function M.mayEnd(life: any): boolean
	return M.last.LIVE and type(life) == "table" and life.alive ~= false and flags(life).licensed == true and M.climb.won(life) >= #M.climb.FLOORS
end
-- which act a Gate of these is from: its own table of picks, pieces and stars
function M.actOf(def: any): any
	return if def and def.act == 6 then M.beneath elseif def and def.act == 5 then M.last elseif def and def.act == 4 then M.climb elseif def and def.act == 3 then M.kings elseif def and def.act == 2 then M.debt else M
end

-- (a card waiting already?)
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

-- the year turns: the morning comes by itself, once, the first quiet year from rank A on; the exam centre's
-- card comes by itself the year after, and then every third year until somebody goes in
function M.year(life: any, rank: number)
	if not M.may(life, rank) or (life.age or 0) < 13 then
		return
	end
	life.scheduled = life.scheduled or {}
	life.history = life.history or {}
	local at = M.at(life)
	if at == "number" and not waiting(life, "tm_number") then
		table.insert(life.scheduled, { event = "tm_number", age = life.age })
	elseif at == "again" and not (life.history.tm_date or life.history.tm_date_quiet) then
		-- (what it wrote down before it went. A family you never told has found it by now)
		local id = if flags(life).tm_quiet then "tm_date_quiet" else "tm_date"
		if not waiting(life, id) then
			table.insert(life.scheduled, { event = id, age = life.age })
		end
	elseif at == "again" and M.mayClimb(life) and (life.history["tk_piece_" .. M.kings.king(life)] or not M.kings.LIVE) and life.age > (tonumber(life.history["tk_piece_" .. M.kings.king(life)]) or -1) then
		if M.mayEnd(life) and life.history.tc_top then
			M.last.year(life)
		else
			M.climb.year(life)
		end
	elseif at == "again" and life.history.td_page and M.mayKings(life, rank) then
		M.kings.year(life)
	elseif at == "again" and M.mayDebt(life, rank) then
		M.debt.year(life)
	elseif at == "centre" and not waiting(life, "tm_centre") and life.age - (tonumber(life.history.tm_centre) or -10) >= 3 then
		table.insert(life.scheduled, { event = "tm_centre", age = life.age })
	end
end

function M.install(pack: any)
	local story = pack.story
	if not story then
		return
	end
	local year = story.year
	story.year = function(sim: any, life: any, report: any)
		if year then
			year(sim, life, report)
		end
		pcall(function()
			local HW = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Engine"):WaitForChild("HunterWorld")) :: any
			M.year(life, HW.playerRank(sim, life) or 0)
		end)
	end
end

return M
