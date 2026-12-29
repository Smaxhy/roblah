--[[
	WHAT THE DO TAB LISTS (the user: "remove most of these, fix DO"). Of the 480-odd activities
	in the content, the DO tab shows a small set that matters for the story, the stats and the
	Hunter path, under four headings. Everything else stays in the content (cards, quests and
	tests still use it) and is only left off the list (`unlisted`, Engine/View).

		grow     the stats: train, run, study, a quiet hour (MP), the Hunter gym and mana drills
		         once awakened, school exams, university, the class skills ("Learn ...")
		hunter   the Hunter path: the news and the museum as a child, the safety course, the mana
		         screening and the academy, the licence, the roster, the guild's strike list, the
		         practice Gate, selling crystals
		life     people and money: meet people, visit family, odd jobs, shifts, overtime, a risky
		         job, the shops
		health   a doctor, a Hunter Healer, a weekend of sleep

	A few are listed only at some ages (the children's ones), `ages = { from, to }`.
	`tools/do_counts.luau` counts what the DO tab shows by age, before and after.
]]

local DoList = {}

DoList.groups = {
	order = { "grow", "hunter", "life", "health" },
	grow = "Grow",
	hunter = "Hunter",
	life = "Life & Money",
	health = "Health",
}
-- each heading's emblem (the client's own drawings)
DoList.emblems = { grow = "stat.strength", hunter = "misc.fight", life = "tab.people", health = "stat.health" }

-- the class skills ("Learn ...") list two at a time, the ones you can learn now first: a
-- Fighter at 30 has six or seven open, and the tab stays short (Engine/View)
DoList.caps = { learn = 2 }

-- THE WHOLE LIST STAYS SHORT: at most this many (the shop aside). A Hunter at university and
-- at the academy in the same years would see 26; past the limit the least needed are left off
-- for that year, in this order (the first here is the first to go), ones that can't be done
-- right now before ones that can. Nothing else is ever left off.
DoList.max = 24
DoList.trimOrder = {
	"bl_watch_news", "bl_gate_drill", "odd_jobs", "ac_sleep", "reflect", "double_shift", "risky_job",
	"bl_found_guild", "mingle", "drills", "ac_lectures", "ac_academy_class", "bl_part_time", "study",
}
-- entries = { { id, enabled, shop? } } as listed; returns the ids left off: { [id] = true }
function DoList.trim(entries: { any }, max: number?, order: { string }?): { [string]: boolean }
	local cap = max or DoList.max
	local out: { [string]: boolean } = {}
	local n = 0
	local byId: { [string]: any } = {}
	for _, e in entries do
		if not e.shop then
			n += 1
			byId[e.id] = e
		end
	end
	if n <= cap then
		return out
	end
	for pass = 1, 2 do
		for _, id in order or DoList.trimOrder do
			local e = byId[id]
			if n > cap and e and not out[id] and (pass == 2 or not e.enabled) then
				out[id] = true
				n -= 1
			end
		end
	end
	return out
end

-- id -> heading, or { heading, from, to } for one listed only between two ages
DoList.keep = {
	-- grow
	train = "grow",
	drills = "grow",
	study = "grow",
	reflect = "grow",
	bl_hunter_gym = "grow",
	bl_mana_control = "grow",
	ac_exams = "grow",
	ac_uni_apply = "grow",
	ac_lectures = "grow",
	ac_thesis = "grow",
	-- hunter
	bl_watch_news = { "hunter", 8, 17 },
	ac_museum = { "hunter", 8, 11 },
	bl_gate_drill = { "hunter", 10, 17 },
	ac_mana_screen = "hunter",
	ac_academy_exam = "hunter",
	ac_academy_class = "hunter",
	ac_academy_grad = "hunter",
	bl_register = "hunter",
	bl_roster = "hunter",
	bl_roster_up = "hunter",
	bl_guild_raid = "hunter",
	bl_guild_raid_up = "hunter",
	bl_found_guild = "hunter",
	bl_licence = "hunter",
	bl_licence_up = "hunter",
	bl_practice_E = "hunter",
	bl_practice_D = "hunter",
	bl_practice_C = "hunter",
	bl_practice_B = "hunter",
	bl_practice_A = "hunter",
	bl_practice_S = "hunter",
	bl_sell_crystals = "hunter",
	-- life
	mingle = "life",
	visit_family = "life",
	odd_jobs = { "life", 10, 14 },
	bl_part_time = "life",
	double_shift = "life",
	risky_job = "life",
	shop = "life",
	-- health
	healer = "health",
	ac_sleep = "health", -- (free rest: a way to get your health back with no money)
	bl_healer = "health",
}

-- THE GAINS, SOFTENED (the user: "nerf the buffs you get"): what an activity adds to a stat is
-- about half what it was, never below +1 (+2~4 -> +1~2, +1~3 -> +1~2, +1 stays +1). Losses,
-- money and Vitality stay as they were: Vitality is your health (a heal is Vitality coming
-- back), and halving it cut how long lives last (60 headless lives: reaching 50 fell from 91%
-- to 81%).
DoList.GAIN = 0.5
local STATS = { "strength", "agility", "intelligence", "charisma", "luck", "willpower" }
local function half(n: number): number
	if n <= 0 then
		return n
	end
	return math.max(1, math.floor(n * DoList.GAIN + 0.5))
end
local function softenResult(r: any)
	if type(r) ~= "table" then
		return
	end
	for _, key in STATS do
		local v = r[key]
		if type(v) == "number" then
			if not (key == "vitality" and v > 4) then
				r[key] = half(v)
			end
		elseif type(v) == "table" and type(v[1]) == "number" and type(v[2]) == "number" then
			if not (key == "vitality" and v[2] > 4) then
				r[key] = { half(v[1]), half(v[2]) }
			end
		end
	end
end
DoList.softenResult = softenResult

-- Marks a list of activities: a kept one gets its heading (`doGroup`) and its ages
-- (`listFrom`, `listTo`); the class skills ("learn_...") are kept under grow, two at a time
-- (`listCap`); the rest are `unlisted`. Every activity's gains are softened.
function DoList.apply(list: { any })
	for _, act in list do
		-- (once: a pack built twice in one place shares these tables)
		if not act.softened then
			act.softened = true
			softenResult(act.result)
			softenResult(act.win)
		end
		local k = DoList.keep[act.id]
		if k == nil and type(act.id) == "string" and string.sub(act.id, 1, 6) == "learn_" then
			k = "grow"
			act.listCap = "learn"
		end
		if k == nil then
			act.unlisted = true
		elseif type(k) == "table" then
			act.doGroup = k[1]
			act.listFrom = k[2]
			act.listTo = k[3]
		else
			act.doGroup = k
		end
	end
	return list
end

return DoList
