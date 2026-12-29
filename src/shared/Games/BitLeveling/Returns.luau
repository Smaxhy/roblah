--[[
	WHO COMES BACK (BitLeveling, ORIGINAL GAME CONTENT): pack.returns. Two things a Gate does to a
	life, told over years instead of once (the cards are Events/Returns_Cards, rt_...):

		kid     a child you carried out grows up. What you said when they asked you to sign decides
		        who they are when they come back: your apprentice and then the one who comes for you;
		        the nurse who has you in for a night; or somebody else's team leader
		left    somebody was hurt where you walked away. The one who belongs to them is the clerk at
		        the window you need. How you answered them the first time decides how it goes
		chair   somebody on your team didn't come out (Party.fall). Their table is still laid. Go,
		        pay, or stay away: ten years on it's three different cards

	Every card says what you did and how old you were. A thread is { t, k, who, where, kid, age (when
	it happened), said (when you last answered), step, due }: plain data in life.back.list, saved with
	the life; life.back.now is the one the card on the screen is about. One card in two years at most.
	Nobody young is in it alone with anything bad; the children are looked after, and grown before
	they go anywhere near a Gate. tests/returns_check.luau.
]]

local MS = require(script.Parent:WaitForChild("MainStories"))
local Memory = require(script.Parent:WaitForChild("Memory"))

local R = {}
R.TOKENS = { rtWho = 1, rtWhere = 1, rtKid = 1, rtAt = 1, rtSaid = 1, rtSaidN = 1, rtDid = 1, rtLesson = 1 }
R.GAP = 2
R.CAP = 12

-- which older card starts a thread, and what each of its answers makes of it
R.START = {
	mem_saved_kid = { t = "kid", k = { "signed", "nurse", "shut" }, wait = { 3, 5, 5 } },
	mem_left_1 = { t = "left", k = { "yes", "scared", "lied" }, wait = { 4, 4, 4 } },
	mem_left_2 = { t = "left", k = { "went", "bought", "cut" }, wait = { 4, 4, 4 } },
}
-- the cards, and what an answer leads to: { k, years on } or nothing (that's the end of it)
R.NEXT = {
	rt_kid_first = { { "count", 14 }, { "home", 14 }, { "laugh", 14 } },
	rt_chair = { { "went", 10 }, { "paid", 10 }, { "away", 10 } },
}
R.CARD = {
	kid = { signed = "rt_kid_first", nurse = "rt_kid_ward", shut = "rt_kid_list", count = "rt_kid_comes", home = "rt_kid_comes", laugh = "rt_kid_comes" },
	left = { yes = "rt_left_kind", scared = "rt_left_kind", went = "rt_left_kind", lied = "rt_left_cold", bought = "rt_left_cold", cut = "rt_left_cold" },
	close = { third = "rt_close" },
	gate = { hurt = "rt_g_hurt", tea = "rt_g_tea", letter = "rt_g_letter", bench = "rt_g_bench", film = "rt_g_film", worry = "rt_g_worry", school = "rt_g_school", class = "rt_g_class" }, -- (MemoryGates)
	chair = { new = "rt_chair", went = "rt_chair_went", paid = "rt_chair_paid", away = "rt_chair_away" },
}
-- what you did, in the middle of a sentence: "At thirty you ..."
local DID = {
	yes = "said so, to their face", scared = "told them you'd been scared", went = "went and told them so",
	lied = "told them you didn't remember", bought = "bought the photo, and hid it", cut = "saw the photo, and got a haircut",
}
local LESSON = {
	count = "'Three people and a cat,' {rtWho} is saying. 'Nobody moves till I've counted.'",
	home = "'Everybody goes home tonight,' {rtWho} tells the team. 'That's the whole job.'",
	laugh = "Their helmet's on backwards. {rtWho} sees you looking. 'It helped last time.'",
}
local FOREST = {
	redforest_saved = { k = "saved", what = "a Hunter with frost in their eyebrows" },
	redforest_lost = { k = "left", what = "a best friend" },
}
local KIDS = { "Bom", "Sori", "Haram", "Dal", "Nuri", "Garam", "Byeol", "Maru" }

function R.install(pack: any): any
	local api: any = { START = R.START, NEXT = R.NEXT, CARD = R.CARD }
	pack.returns = api
	local story = pack.lifeStory

	local function state(life: any): any
		if type(life.back) ~= "table" then
			life.back = { list = {}, at = -9 }
		end
		return life.back
	end
	api.state = state
	local function waiting(life: any): boolean
		local function own(id: any): boolean
			return type(id) == "string" and string.sub(id, 1, 3) == "rt_"
		end
		if own(life.pending) then
			return true
		end
		for _, id in life.queue do
			if own(id) then
				return true
			end
		end
		for _, x in life.scheduled do
			if own(x.event) then
				return true
			end
		end
		return false
	end
	function api.add(life: any, th: any)
		local st = state(life)
		table.insert(st.list, th)
		while #st.list > R.CAP do
			table.remove(st.list, 1)
		end
		return th
	end

	function api.year(sim: any, life: any)
		if not life.alive or life.age < 13 then
			return
		end
		local st = state(life)
		-- (somebody on your team who didn't come out: once each)
		for _, rel in life.relations do
			if rel.fell and not rel.alive and not rel.satFor and rel.userId == nil then
				rel.satFor = true
				if (rel.age or 0) >= 24 and (rel.age or 0) <= 62 and life.age - rel.fell <= 3 then
					api.add(life, { t = "chair", k = "new", who = rel.first, kid = KIDS[(rel.id or 1) % #KIDS + 1], age = rel.fell, said = rel.fell, due = life.age })
				end
			end
		end
		-- (the red forest: whoever you brought out of it, and whoever stayed behind, are remembered
		-- like anybody from a Gate, by name; the server keeps the counts: server/HunterLive)
		for flag, m in FOREST do
			local n = tonumber(life.flags[flag]) or 0
			if n > (st[flag] or 0) then
				pack.memory.add(sim, life, { k = m.k, what = m.what, where = "the red forest" })
			end
			st[flag] = n
		end
		if life.age - st.at < R.GAP or waiting(life) then
			return
		end
		-- (what won't keep goes first: a leg up on two pillows is this year's news)
		local order = {}
		for _, soon in { true, false } do
			for i, th in st.list do
				if (th.till ~= nil) == soon then
					th.k = if soon and life.age > th.till then nil else th.k
					table.insert(order, i)
				end
			end
		end
		for _, i in order do
			local th = st.list[i]
			local id = th.k and th.due <= life.age and (life.age >= 18 or th.t == "gate") and R.CARD[th.t] and R.CARD[th.t][th.k]
			if id and not (id == "rt_kid_comes" and life.age < 40) and not (life.history and life.history[id]) and sim.eventsById[id] then
				st.now = i
				st.at = life.age
				table.insert(life.scheduled, { event = id, age = life.age })
				return
			end
		end
	end

	local function indexOf(event: any, choice: any): number?
		for i, c in event.choices do
			if c == choice then
				return i
			end
		end
		return nil
	end
	function api.afterChoice(sim: any, life: any, event: any, choice: any)
		local start = event and R.START[event.id]
		if start then
			local x = life.mem and Memory.byN(life, life.mem.now)
			local i = indexOf(event, choice)
			if x and i and start.k[i] then
				api.add(life, { t = start.t, k = start.k[i], who = x.who, where = x.where, age = x.age, said = life.age, due = life.age + start.wait[i] })
			end
			return
		end
		if not event or string.sub(event.id, 1, 3) ~= "rt_" then
			return
		end
		local st = state(life)
		local th = st.now and st.list[st.now]
		if not th then
			return
		end
		local go = R.NEXT[event.id]
		local i = indexOf(event, choice)
		local nxt = go and i and go[i]
		if nxt then
			th.k, th.said, th.due = nxt[1], life.age, life.age + nxt[2]
		else
			th.k = nil
		end
	end

	function api.fillTokens(sim: any, life: any, ctx: any)
		local st = life.back
		local th = st and st.now and st.list[st.now]
		ctx.rtWho = th and th.who or "somebody you knew"
		ctx.rtWhere = th and th.where or "a Gate"
		ctx.rtKid = th and th.kid or "Bom"
		ctx.rtAt = "at " .. MS.years(th and th.age or life.age)
		ctx.rtSaid = "at " .. MS.years(th and th.said or life.age)
		ctx.rtSaidN = MS.years(th and th.said or life.age)
		ctx.rtDid = th and DID[th.k] or "said nothing"
		ctx.rtLesson = string.gsub(th and LESSON[th.k] or LESSON.home, "{rtWho}", ctx.rtWho)
	end

	if story then
		local year = story.year
		story.year = function(sim: any, life: any, report: any, ...)
			year(sim, life, report, ...)
			api.year(sim, life)
		end
		local after = story.afterChoice
		story.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any, ...)
			-- (before the memory it's about moves on)
			api.afterChoice(sim, life, event, choice)
			after(sim, life, event, choice, report, ...)
		end
		local fill = story.fillTokens
		story.fillTokens = function(sim: any, life: any, ctx: any, ...)
			fill(sim, life, ctx, ...)
			api.fillTokens(sim, life, ctx)
		end
	end
	if pack.variety then
		local merged = table.clone(pack.variety.TOKENS or {})
		for k, v in R.TOKENS do
			merged[k] = v
		end
		pack.variety.TOKENS = merged
	end
	return api
end

return R
