--[[
	WHAT YOU CARRY IN (BitLeveling, ORIGINAL GAME CONTENT): pack.carry. Your life goes into the Gate
	with you: one thing of it each time, said in one line at the door, and it counts.

		door   what it is ("Mina is keeping you a plate."), and what it does ("Blows hurt you less.")
		edge   a small share, the whole Gate (server/HunterLive/Power adds it under its own caps).
		       A thing you let go wrong by your own answers takes a little; nothing you only left alone does
		turn   once a Gate, when your Health is under LOW: what it says, and it gets you up
		       (server/HunterLive/Dungeon, D.took)

	One at a time, and another the next time (api.pick), so no two runs begin alike. The door line is
	said when the thing is new this year; the turn is always said.

	AND BACK: a Gate that nearly kept you counts as a close one (life.carry.close). At the third the
	people at home say something (Returns: rt_close), and the answer is what you carry from then on:
	a promise (good in a Gate of your rank or under it, a weight in one over it), their names sewn
	in your coat, or somebody has to.

	life.carry = { n = Gates gone into, said = { [key] = age }, now = key?, over = true?, close = n,
	vow = "promise" | "coat" | "must"?, who = first name }. Plain data. tests/carry_check.luau.
]]

local C = {}
C.LOW = 0.35 -- (Health share under which it gets you up, once a Gate)
C.CLOSE = 3 -- (close ones before anybody says something)
C.EVERY = 6 -- (and years before they say it: never the first years)

local GUARD, LESS = "Blows hurt you less.", "Blows hurt you more."
local MANA, SLOW = "Mana comes back faster.", "Mana comes back slower."
local HEAL, FIND = "Healing does you more good.", "You find more."

-- in order: what a life has made of itself first
C.LIST = {
	{ k = "promise", vow = true, door = "You promised {who}: only the ones you can win. This is one.", gives = GUARD, edge = { guardPts = 0.05 }, turn = "You promised {who}. Up.", heal = 0.3 },
	{ k = "broke", door = "You promised {who} you wouldn't go into one like this.", gives = SLOW, edge = { mana = -0.08 }, tone = "danger" },
	{ k = "coat", vow = true, door = "Their names are sewn in your coat. You can feel them with your thumb.", gives = HEAL, edge = { heal = 0.08 }, turn = "Your hand finds the names in your coat. Up.", heal = 0.35 },
	{ k = "must", vow = true, door = "Somebody has to. You said so, to {who}, and you went.", gives = MANA, edge = { mana = 0.08 }, turn = "Somebody has to.", heal = 0.15, mana = 0.5 },
	{ k = "lost", door = "This one's for {who}.", gives = MANA, edge = { mana = 0.06 }, turn = "{who} would have got up. So you do.", heal = 0.2, mana = 0.3 },
	{ k = "letter", door = "{who}'s letter is in your inside pocket. 'You said, mind your head.'", gives = HEAL, edge = { heal = 0.08 }, turn = "'Mind your head.' You mind it. Up.", heal = 0.25 },
	{ k = "row", door = "You left in the middle of a row. You keep thinking of what you should have said.", gives = SLOW, edge = { mana = -0.06 }, tone = "danger" },
	{ k = "child", door = "There's a drawing in your pocket, from {who}. It's you, with a very big head.", gives = GUARD, edge = { guardPts = 0.04 }, turn = "You've got a drawing to take home to {who}.", heal = 0.25 },
	{ k = "supper", door = "{who} is keeping you a plate. You said seven o'clock.", gives = GUARD, edge = { guardPts = 0.04 }, turn = "Supper's getting cold. Up.", heal = 0.25 },
	{ k = "tired", door = "You had four hours' sleep, on a chair.", gives = LESS, edge = { guardPts = -0.04 }, tone = "danger" },
	{ k = "fit", door = "You've slept, you've eaten, you've run. Your legs know it.", gives = HEAL, edge = { heal = 0.08 }, turn = "Your legs aren't done. They tell you so.", heal = 0.2 },
	{ k = "crowd", door = "There's a crowd at the tape today. They've got your name on a bedsheet.", gives = MANA, edge = { mana = 0.06 }, turn = "You can hear them from in here. They're still shouting.", heal = 0.1, mana = 0.5 },
	{ k = "watched", door = "A man by the tape writes down the time you went in. He's not from the Association.", gives = "You find less.", edge = { fortune = -0.05 }, tone = "danger" },
	{ k = "owing", door = "You owe the bank. You look twice in every corner.", gives = FIND, edge = { fortune = 0.06 } },
	{ k = "coin", door = "{who} lent you a lucky coin. 'I want that back,' said {who}.", gives = FIND, edge = { fortune = 0.05 }, turn = "{who} wants that coin back.", heal = 0.2 },
	-- (from school, for the next Gate only: AfterSchool)
	{ k = "tune", pocket = true, door = "You've still got {who}'s tune in your head. All the wrong notes too.", gives = HEAL, edge = { heal = 0.08 }, turn = "BAAARP, goes the tune in your head. Up.", heal = 0.25 },
	{ k = "window", pocket = true, door = "It's six o'clock. Somewhere far away, {who} is opening a window.", gives = MANA, edge = { mana = 0.04 }, turn = "From very far away, through a wall and a Gate: BAAARP. Up.", heal = 0.4, mana = 0.5 },
	{ k = "soup", pocket = true, door = "You're full of {who}'s soup. You're humming.", gives = GUARD, edge = { guardPts = 0.05 }, turn = "The soup says 'mmm.' It means: up.", heal = 0.25 },
}
C.KEY = {}
for _, row in C.LIST do
	C.KEY[row.k] = row
end

local KIN = { mother = 1, father = 1, parent = 1, grandparent = 1, sibling = 1, partner = 1, child = 1, guardian = 1 }
local FRIEND = { friend = 1, best_friend = 1, childhood_friend = 1, mentor = 1 }

function C.install(pack: any): any
	local api: any = { LIST = C.LIST, KEY = C.KEY, LOW = C.LOW, CLOSE = C.CLOSE }
	pack.carry = api

	local function state(life: any): any
		local st = life.carry
		if type(st) ~= "table" then
			st = { n = 0, said = {}, close = 0 }
			life.carry = st
		end
		st.said = if type(st.said) == "table" then st.said else {}
		return st
	end
	api.state = state
	-- whose: the one of these you're closest to
	local function near(life: any, kinds: any, want: ((any) -> boolean)?): any?
		local best = nil
		for _, r in life.relations or {} do
			if r.alive and kinds[r.kind] and r.userId == nil and (r.age or 0) >= 4 and (want == nil or want(r)) and (best == nil or (r.bond or 0) > (best.bond or 0)) then
				best = r
			end
		end
		return best
	end
	-- everything this life could bring, and whose it is
	function api.all(life: any, over: boolean?): { any }
		local st = state(life)
		local L = type(life.loops) == "table" and life.loops or nil
		local bar = L and L.bar or {}
		local out: { any } = {}
		local function add(k: string, who: string?)
			table.insert(out, { k = k, who = who or st.who or "them" })
		end
		if type(st.pocket) == "table" and C.KEY[st.pocket.k] then
			add(st.pocket.k, st.pocket.who)
		end
		if st.vow == "promise" then
			add(if over then "broke" else "promise")
		elseif st.vow then
			add(st.vow)
		end
		for _, r in life.relations or {} do
			if not r.alive and r.goneAt and life.age - r.goneAt <= 2 and (r.bond or 0) >= 50 and (KIN[r.kind] or FRIEND[r.kind] or r.fell) then
				add("lost", r.first)
				break
			end
		end
		if st.letter then
			add("letter", st.letter) -- (from somebody you let out of a cage: MemoryGates)
		end
		local kin = near(life, KIN)
		if kin and (bar.home or 50) < 30 then
			add("row")
		elseif kin and (bar.home or 0) >= 60 then
			local kid = near(life, KIN, function(r)
				return r.kind == "child" and r.age <= 14
			end)
			add(if kid then "child" else "supper", (kid or kin).first)
		end
		if (bar.body or 50) < 30 then
			add("tired")
		elseif (bar.body or 0) >= 66 then
			add("fit")
		end
		if (bar.name or 0) >= 45 then
			add("crowd")
		end
		if (bar.trouble or 0) >= 35 then
			add("watched")
		end
		if L and (L.debt or 0) > 0 then
			add("owing")
		end
		local pal = near(life, FRIEND, function(r)
			return (r.bond or 0) >= 70
		end)
		if pal then
			add("coin", pal.first)
		end
		return out
	end
	local function words(row: any, text: string): string
		return (string.gsub(text, "{who}", row.who))
	end
	-- going in: one of them, another than last time. rank: the Gate's, mine: yours.
	-- -> { who, line, tone }? when it's new this year
	function api.enter(life: any, rank: number?, mine: number?): any?
		if type(life) ~= "table" or (life.age or 0) < 12 then
			return nil
		end
		local st = state(life)
		local all = api.all(life, (rank or 1) > (mine or 1))
		st.now, st.name, st.used = nil, nil, nil
		if #all == 0 then
			return nil
		end
		-- (a promise broken is always felt; the rest take turns)
		local pocket = C.KEY[all[1].k].pocket
		local pick = if all[1].k == "broke" or pocket then all[1] else all[1 + st.n % #all]
		st.n += 1
		st.now, st.name = pick.k, pick.who
		local row = C.KEY[pick.k]
		if pocket then
			st.pocket = nil
		elseif st.said[pick.k] == life.age then
			return nil
		end
		st.said[pick.k] = life.age
		return { who = "Your life", line = words(pick, row.door) .. " " .. row.gives, tone = row.tone or "good" }
	end
	function api.leave(life: any)
		if type(life) == "table" and type(life.carry) == "table" then
			life.carry.now, life.carry.name, life.carry.used = nil, nil, nil
		end
	end
	-- nearly gone, once a Gate: -> { line, heal, mana }? and it was a close one
	function api.turn(life: any): any?
		local st = type(life) == "table" and life.carry
		if type(st) ~= "table" or st.used then
			return nil
		end
		st.used = true
		if st.closeAt ~= life.age then
			st.closeAt = life.age
			st.close = (st.close or 0) + 1
		end
		local row = st.now and C.KEY[st.now]
		if not row or not row.turn then
			return nil
		end
		return { who = "Your life", line = words({ who = st.name or "them" }, row.turn), heal = row.heal or 0, mana = row.mana or 0, tone = "good" }
	end

	local loops = pack.lifeLoops
	if loops and loops.edge then
		local edge = loops.edge
		loops.edge = function(life: any): any?
			local e = edge(life)
			local row = type(life.carry) == "table" and life.carry.now and C.KEY[life.carry.now]
			if not row or not row.edge then
				return e
			end
			local out = table.clone(e or {})
			for k, v in row.edge do
				out[k] = (tonumber(out[k]) or 0) + v
			end
			return out
		end
	end

	local story = pack.lifeStory
	if story then
		local year = story.year
		story.year = function(sim: any, life: any, report: any, ...)
			year(sim, life, report, ...)
			local st = state(life)
			for _, r in life.relations or {} do
				if not r.alive and not r.goneAt then
					r.goneAt = if st.seen then life.age else -99
				end
			end
			st.seen = true
			-- (three close ones: somebody at home has been counting too)
			local kin = near(life, KIN)
			local back = pack.returns
			if back and kin and not st.told and (st.close or 0) >= C.CLOSE and life.age >= 20 then
				st.told = life.age
				st.who = kin.first
				back.add(life, { t = "close", k = "third", who = kin.first, age = life.age, said = life.age, due = life.age })
			end
		end
		local after = story.afterChoice
		story.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any, ...)
			after(sim, life, event, choice, report, ...)
			if event and event.id == "rt_close" then
				state(life).vow = ({ "promise", "coat", "must" })[table.find(event.choices, choice) or 0]
			end
		end
	end
	return api
end

return C
