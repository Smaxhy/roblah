--[[
	DAILY GOALS (BitLeveling, ORIGINAL GAME CONTENT): three small goals a day, a reason to come
	back. pack.dailyGoals. Plain rules, no Roblox globals: server/Opening.luau counts what a player
	does and pays the rewards; the client shows them (UI/OpeningPanel, the Goals sheet).

	THE DAY is the real one (UTC, os.time() // 86400): a new day deals three new goals and every
	count starts again. The three come from POOL in an order shuffled each week, two places on
	each day, so two days in a row never deal the same three. A goal that needs a Hunter's licence
	(clear a Gate) is only dealt to a life that has one.

	REWARDS. Each goal done: +1 Mana (the profile's glow). All three: +2 Mana more and a family
	name roll. Each is paid once, the moment it's done.

	STATE (profile.dailyGoals): { day, goals = { { id, text, event, need, have, done } },
	bonusPaid }. Saved with the profile.

		DailyGoals.dayOf(now) -> number                     the real day
		DailyGoals.ensure(profile, day, info?) -> state     today's (dealt once a day)
		    info: { licensed = bool } (what the life can do)
		DailyGoals.bump(profile, day, event, n?) -> paid    counts an event; paid = { { text } }
		DailyGoals.view(profile, day, now) -> view          { goals, bonusWord, resetIn, allDone }
]]

local DailyGoals = {}

DailyGoals.POOL = {
	{ id = "years", event = "year", need = 3, text = "Live 3 years" },
	{ id = "cards", event = "card", need = 5, text = "Answer 5 cards" },
	{ id = "dos", event = "do", need = 3, text = "Do 3 things in DO" },
	{ id = "train", event = "train", need = 2, text = "Train 2 times" },
	{ id = "people", event = "people", need = 2, text = "Spend time with someone 2 times" },
	{ id = "quest", event = "quest", need = 1, text = "Claim a Journal quest" },
	{ id = "gate", event = "gate", need = 1, text = "Clear a Gate", licensed = true },
}
DailyGoals.REWARD = { glow = 1, word = "+1 Mana" }
DailyGoals.BONUS = { glow = 2, rolls = 1, word = "All three: +2 Mana and a family name roll" }

function DailyGoals.dayOf(now: number): number
	return math.floor(now / 86400)
end

-- the week's order: a small shuffle seeded by the week (the same for everyone that week)
local function weekOrder(week: number): { number }
	local order = {}
	for i = 1, #DailyGoals.POOL do
		order[i] = i
	end
	local seed = (week * 9301 + 49297) % 233280
	for i = #order, 2, -1 do
		seed = (seed * 9301 + 49297) % 233280
		local j = 1 + (seed % i)
		order[i], order[j] = order[j], order[i]
	end
	return order
end

-- the day's three, from the ones this life can do
function DailyGoals.deal(day: number, info: any?): { any }
	local licensed = type(info) == "table" and info.licensed == true
	local list = {}
	for _, i in weekOrder(math.floor(day / 7)) do
		local g = DailyGoals.POOL[i]
		if licensed or not g.licensed then
			table.insert(list, g)
		end
	end
	local out = {}
	local start = ((day % 7) * 2) % #list
	for k = 0, 2 do
		local g = list[((start + k) % #list) + 1]
		table.insert(out, { id = g.id, event = g.event, need = g.need, text = g.text, have = 0, done = false })
	end
	return out
end

function DailyGoals.ensure(profile: any, day: number, info: any?): any
	local st = profile.dailyGoals
	if type(st) ~= "table" or st.day ~= day or type(st.goals) ~= "table" then
		st = { day = day, goals = DailyGoals.deal(day, info), bonusPaid = false }
		profile.dailyGoals = st
	end
	return st
end

local function pay(profile: any, reward: any)
	if reward.glow then
		profile.glow = (tonumber(profile.glow) or 0) + reward.glow
	end
	if reward.rolls then
		profile.rolls = (tonumber(profile.rolls) or 0) + reward.rolls
	end
end

function DailyGoals.bump(profile: any, day: number, event: string, n: number?): { any }
	local paid = {}
	local st = DailyGoals.ensure(profile, day, nil)
	for _, g in st.goals do
		if g.event == event and not g.done then
			g.have = math.min(g.need, (g.have or 0) + (n or 1))
			if g.have >= g.need then
				g.done = true
				pay(profile, DailyGoals.REWARD)
				table.insert(paid, { text = string.format("%s. %s.", g.text, DailyGoals.REWARD.word) })
			end
		end
	end
	if not st.bonusPaid then
		local all = true
		for _, g in st.goals do
			if not g.done then
				all = false
			end
		end
		if all then
			st.bonusPaid = true
			pay(profile, DailyGoals.BONUS)
			table.insert(paid, { text = DailyGoals.BONUS.word .. ".", bonus = true, got = { { name = "Mana", n = DailyGoals.BONUS.glow }, { name = "Family name roll", n = DailyGoals.BONUS.rolls } } })
		end
	end
	return paid
end

function DailyGoals.view(profile: any, day: number, now: number): any
	local st = DailyGoals.ensure(profile, day, nil)
	local goals = {}
	local all = true
	for _, g in st.goals do
		table.insert(goals, { id = g.id, text = g.text, have = g.have or 0, need = g.need, done = g.done == true, rewardWord = DailyGoals.REWARD.word })
		if not g.done then
			all = false
		end
	end
	local left = math.max(0, (day + 1) * 86400 - now)
	local h, m = math.floor(left / 3600), math.floor((left % 3600) / 60)
	return {
		goals = goals,
		allDone = all,
		bonusWord = if st.bonusPaid then "All three done. Bonus paid: +2 Mana and a family name roll." else DailyGoals.BONUS.word .. ".",
		resetIn = if h > 0 then string.format("%dh %dm", h, m) else string.format("%dm", m),
	}
end

return DailyGoals
