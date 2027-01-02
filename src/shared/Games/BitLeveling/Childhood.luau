--[[
	A CHILDHOOD YOU PLAY (BitLeveling, ORIGINAL GAME CONTENT; docs/EARLY_MID.md part 1): pack.childhood. Moments before
	twelve that are walked, not read: a game in your street, the siren, a race. A player's first life has all three, at
	five, eight and eleven. Every later life has its own: one or two of them, at ages of its own (api.ageFor), or the
	same frame stands round every life.

	A MOMENT IS A CARD (Events/Childhood_Cards) with a place behind it (ChildhoodPlays). The card waits like any
	other (life.pending) and its choices are the endings. Played, the server watches where the child has been and
	answers the card for you with the ending you earned (server/HunterLive/Childhood). Read, skipped, or when the
	place can't be had, it is an ordinary card. So nothing can hang on it: tests and tools answer it like any card.

	WHAT A LIFE KEEPS: life.kid (plain data; an old save has none, and needs none)
		again     this player has lived before: READ IT INSTEAD is offered
		seen      the card a walk was begun for: once is enough, after that it comes as a card
		did       [moment] = { n = ending, v = version, age, who, how, hunter }
		mark      the big shape far off, at eleven, was seen
	and memories, people and pages, as every card's result writes them.

	WHO ASKS: api.did(life, "siren"); api.gotAway(sim, life) (what the One That Got Away looks like);
	the words on Rank Day (Sim.cardNote), what the friend and the rival say in the city (LifeStreet), who stands in
	a Gate with you one day (MemoryGates, by the memories left here), and two cards of its own, years later.
	tests/childhood_check.luau.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Scenes = require(Engine:WaitForChild("Scenes"))
local Conditions = require(Engine:WaitForChild("Conditions"))
local Plays = require(script.Parent:WaitForChild("ChildhoodPlays")) :: any

local C = {}
C.AGES = { street = 5, siren = 8, race = 11 }
-- (how many cards a year of childhood asks for, on top of what must be told that year. Two where a life's first
-- dream and the family's first Gate have their years; else one)
C.BUDGET = { [4] = 1, [5] = 0, [6] = 1, [7] = 1, [8] = 0, [9] = 1, [10] = 1, [11] = 0 }
C.ORDER = { "street", "siren", "race" }
C.TOKENS = { chWho = 1, chHunter = 1, chDid = 1, chRace = 1, chSaved = 1 }

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483629
	end
	-- (words that differ by one letter have to land far apart)
	for _ = 1, 3 do
		h = (h * 48271 + 11) % 2147483629
	end
	return h
end

function C.install(pack: any): any
	local api: any = { AGES = C.AGES, plays = Plays }
	pack.childhood = api
	local byId: { [string]: any } = {}
	for _, e in pack.events or {} do
		byId[e.id] = e
	end
	local story, memory = pack.lifeStory, pack.memory

	local function state(life: any): any
		local k = life.kid
		if type(k) ~= "table" then
			k = {}
			life.kid = k
		end
		if type(k.did) ~= "table" then
			k.did = {}
		end
		return k
	end
	api.state = state
	-- (somebody who has lived before: server/init, at a birth)
	function api.again(life: any)
		state(life).again = true
	end
	function api.did(life: any, moment: string): any
		local k = type(life) == "table" and life.kid
		local d = type(k) == "table" and type(k.did) == "table" and k.did[moment]
		return if type(d) == "table" then d else nil
	end
	function api.play(id: any): any
		return Plays.byId[id]
	end

	-- ── which one, and when ──
	local function fits(life: any, id: string): boolean
		local e = byId[id]
		return e ~= nil and not (life.history and life.history[id]) and (e.when == nil or Conditions.check(e.when, life, pack, { noChance = true }) == true)
	end
	-- this life's version of a moment (the ones this player met in the last lives go last)
	function api.deal(life: any, moment: string): string?
		local best, least = nil, math.huge
		for v, play in Plays[moment] or {} do
			if fits(life, play.id) then
				-- (how many lives ago they had it: the longer the better)
				local ago = pack.variety and pack.variety.metIn and pack.variety.metIn(life, play.id)
				local w = hash(tostring(life.id) .. ":" .. moment .. ":" .. v) % 1000 + (if ago then 1000 * (12 - math.min(ago, 10)) else 0)
				if w < least then
					best, least = play.id, w
				end
			end
		end
		return best
	end
	-- the age this life has that moment at; nil: this childhood goes without it
	function api.ageFor(life: any, moment: string): number?
		if not state(life).again then
			return C.AGES[moment]
		end
		local h = hash(tostring(life.id) .. ":childhood")
		local out = h % 3 + 1 -- (the one it goes without)
		if C.ORDER[out] == moment or (h // 3 % 3 == 0 and C.ORDER[(out + h // 9 % 2) % 3 + 1] == moment) then
			return nil
		end
		local turn = hash(tostring(life.id) .. ":age:" .. moment)
		return if moment == "street" then 4 + turn % 3 elseif moment == "siren" then 7 + turn % 3 else 10 + turn % 2
	end
	-- how many cards this year asks for, on top of what must be told: none beside a moment that is walked
	function api.budget(life: any): number?
		local n = C.BUDGET[life.age]
		if not n or not state(life).again then
			return n
		end
		for _, moment in C.ORDER do
			if api.ageFor(life, moment) == life.age then
				return 0
			end
		end
		return math.max(1, n)
	end
	-- is this the year of that moment? The siren needs Gates: somebody born before them waits for the first
	-- year that has any, up to ten; born earlier still, their childhood had none
	local function due(life: any, moment: string): boolean
		local age = api.ageFor(life, moment)
		if not age then
			return false
		end
		if moment == "siren" then
			return life.age >= age and life.age <= age + 2 and (life.year or 0) >= 0
		end
		return life.age == age
	end
	-- the year has been decided (LifeStory.direct): a year with a moment is that moment's
	function api.year(sim: any, life: any)
		for _, moment in C.ORDER do
			if life.alive and due(life, moment) and not api.did(life, moment) then
				local id = api.deal(life, moment)
				if id then
					for _, who in Plays.byId[id].people do
						if story and story.ensure and (who.role == "pal" or who.role == "rival") then
							story.ensure(sim, life, who.role)
						end
					end
					table.insert(life.queue, 1, id)
				end
			end
		end
	end

	-- ── the card in front of you (Engine/View): is it one to walk? ──
	local function person(sim: any, life: any, spec: any): any
		local who
		if spec.role then
			who = Scenes.who(sim, life, { role = spec.role })
			if not who.rel and spec.name then
				who = Scenes.who(sim, life, { name = spec.name, look = spec.look, age = 40 })
			end
		else
			who = Scenes.who(sim, life, { name = spec.name, look = spec.look, age = spec.age or if spec.child then 7 else 34 })
		end
		local age = if who.rel then who.rel.age else nil
		return { name = who.name, appearance = who.appearance, age = age, role = spec.role, kind = who.rel and who.rel.kind }
	end
	function api.view(sim: any, life: any, event: any): any?
		local play = Plays.byId[event.id]
		if not play then
			return nil
		end
		local k = state(life)
		if k.seen == event.id then
			return nil -- (it was begun once: now it's a card)
		end
		local people = {}
		for key, spec in play.people do
			people[key] = person(sim, life, spec)
		end
		return { moment = play.moment, v = play.v, age = api.ageOf(life, play.moment), again = k.again == true or nil, people = people, hunter = play.hunter,
			away = if play.far and (life.year or 0) >= 0 then api.gotAway(sim, life) else nil }
	end

	-- how old they are in it: as old as they are; whoever looks back at it (the mod menu) is as old as it was
	function api.ageOf(life: any, moment: string): number
		return if life.age < 12 then life.age else C.AGES[moment]
	end

	-- ── what came of it ──
	local function castName(sim: any, life: any, spec: any): string
		return Scenes.who(sim, life, if spec.role then { role = spec.role } else { name = spec.name }).name or spec.name or "somebody"
	end
	function api.after(sim: any, life: any, event: any, choice: any, report: any)
		local play = Plays.byId[event.id]
		if not play then
			return
		end
		local n = table.find(event.choices, choice) or 1
		local k = state(life)
		local key = play.ends and play.ends[n] and play.ends[n][1]
		local who = key and play.people[key]
		local d = { n = n, v = play.v, age = api.ageOf(life, play.moment), who = if who then castName(sim, life, who) else nil, role = if who then who.role else nil, how = k.how, hunter = play.hunter }
		k.did[play.moment] = d
		k.how, k.seen = nil, nil
		if type(k.back) == "table" then
			k.back[play.moment] = nil -- (played again from the mod menu: whoever was in it comes again, ChildhoodLater)
		end
		if play.moment == "siren" then
			-- (whoever came at the last moment carried you out of it: they're in one of your Gates, one day)
			local H = Plays.HUNTERS[play.hunter]
			local x = memory.add(sim, life, { k = "debt", who = H.name, what = "the night of the siren", where = "the street, on the day of the siren", by = event.id })
			x.cls, x.says = H.class, "I know you. You were this high, and you ran like the wind. Let's see it again."
			life.flags["ch_siren_" .. n], life.flags.ch_siren = true, true
		end
		if play.far and (life.year or 0) >= 0 then
			-- (the big shape with the mark on it: it has seen you too. GotAway asks for this: api.marked(life))
			k.mark = api.ageOf(life, play.moment)
			local it = api.gotAway(sim, life)
			if it.child and life.ls and story and story.page then
				story.page(sim, life, "That night the ground shook, and you both looked up. " .. it.child)
			end
		end
	end

	-- A CHILDHOOD THAT IS SKIPPED (Sim:skipChildhood) had these moments too: the one that was dealt to this year is
	-- answered as it comes, one way or another
	local AT = { [5] = "five", [8] = "eight", [9] = "nine", [10] = "ten", [11] = "eleven" }
	function api.passed(sim: any, life: any)
		local id = nil
		for _, q in life.queue do
			id = id or (Plays.byId[q] and q)
		end
		id = id or (Plays.byId[life.pending] and life.pending)
		if not id then
			return
		end
		life.queue, life.pending = {}, id
		local k = state(life)
		k.how = "skipped"
		local e, pages = byId[id], life.ls and life.ls.pages or {}
		local from, had = hash(tostring(life.id) .. ":" .. id), #pages
		for i = 0, #e.choices - 1 do
			if sim:choose(life, (from + i) % #e.choices + 1) then
				break
			end
		end
		local page = pages[had + 1]
		if page then
			k.told = k.told or {}
			table.insert(k.told, "At " .. (AT[life.age] or tostring(life.age)) .. ". " .. page.text)
		end
	end
	-- and a line for each of them, once: the same words as in the story of this life
	function api.recap(life: any): { string }
		local k = state(life)
		local told = k.told or {}
		k.told = nil
		return told
	end

	-- ── what the rest of the game says about it ──
	local DID = {
		siren = {
			"the kid who ran back for {who}", "the kid who ran back for {who}", "the kid who got everybody to hold the door",
		},
	}
	-- what you remember of the bell, by which of the four it was and how it ended ("You remember ...")
	local RACE = {
		{ "that you stopped, and it was a draw", "that it was you", "saying it out loud" },
		{ "a hand, holding on very tight", "the view, and a small voice one floor down", "two pairs of cold hands" },
		{ "one flame between the two of you", "a very wet candle", "the one that went out by itself" },
		{ "hopping", "that it was you, with both your shoes on", "slowing down" },
	}
	local function filled(d: any, text: string): string
		return (string.gsub(text, "{who}", d.who or "somebody"))
	end
	-- does that fit what happened? { "siren", 1, "pal" }: the ending, and who it was with (LifeStreet's lines)
	function api.fits(life: any, q: any): boolean
		local d = api.did(life, q[1])
		return d ~= nil and (q[2] == nil or d.n == q[2]) and (q[3] == nil or d.role == q[3]) and (q.v == nil or d.v == q.v)
	end
	-- a line under a Rank Day card (the orb's own, not the second readings')
	function api.note(life: any, card: any): string?
		if type(card.id) ~= "string" or string.sub(card.id, 1, 11) ~= "aw_rankday_" then
			return nil
		end
		local d = api.did(life, "siren")
		if d and Plays.HUNTERS[d.hunter] then
			local H = Plays.HUNTERS[d.hunter]
			return string.format(" At the back of the hall stands %s, from the day of the siren. '%s,' %s tells the tester, 'is %s.'", H.name, "That one", H.short, filled(d, DID.siren[d.n]))
		end
		return nil
	end
	-- WHO IS IN THE HALL FOR YOU on Rank Day (client/ExamHall): the friend, who is read the same day, and whoever carried you
	-- out of the siren, at the back. As they looked when you were small
	function api.guests(sim: any, life: any, card: any): any?
		if type(card.id) ~= "string" or string.sub(card.id, 1, 11) ~= "aw_rankday_" then
			return nil
		end
		local out: any = {}
		local pal = pack.lifeStory and life.ls and pack.lifeStory.cast(sim, life, "pal")
		if pal and pal.alive then
			out.friend = person(sim, life, { role = "pal" })
		end
		local d = api.did(life, "siren")
		local H = d and Plays.HUNTERS[d.hunter]
		if H then
			local look = table.clone(H.look)
			look.preset = H.preset
			out.hunter = person(sim, life, { name = H.name, look = look })
			out.hunter.class = H.class
		end
		return if next(out) then out else nil
	end
	function api.fillTokens(sim: any, life: any, ctx: any)
		local d = api.did(life, "siren")
		local H = d and Plays.HUNTERS[d.hunter]
		ctx.chHunter = if H then H.name else "the Hunter"
		ctx.chWho = if d and d.who then d.who else "nobody"
		local r = api.did(life, "race")
		ctx.chRace = r and RACE[r.v or 1] and RACE[r.v or 1][r.n] or "it differently"
		-- (whoever you went back for, when it wasn't one of the two: your own family one may be gone by then)
		local saved = d and d.n == 2 and d.who
		if saved and d.v == 3 then
			local kin = pack.lifeStory and life.ls and pack.lifeStory.cast(sim, life, "kin")
			saved = kin and kin.alive and kin.first
		end
		if not saved then
			local pal = pack.lifeStory and life.ls and pack.lifeStory.cast(sim, life, "pal")
			saved = pal and pal.first or "somebody you know"
		end
		ctx.chSaved = saved
		ctx.chDid = if d then filled(d, DID.siren[d.n]) else "the kid from the shelter"
	end

	-- WHAT THE ONE THAT GOT AWAY LOOKS LIKE (docs/EARLY_MID.md part 2). Its own module says, when it is there:
	-- pack.gotAway.look(life) -> { kind, id?, a = its bright color, child = what a child sees, mark = what you'd know it by, silent }. Until
	-- then: something of our own.
	-- The big shape you see far off at eleven is this one, so it is the same one that finds you later
	local SHAPES = { "orc_warchief", "troll_elder", "ice_bear_alpha", "lycan_packmaster", "hill_giant" }
	function api.gotAway(sim: any, life: any): any
		local own = pack.gotAway
		if type(own) == "table" and type(own.look) == "function" then
			local ok, look = pcall(own.look, life)
			if ok and type(look) == "table" and type(look.kind) == "string" then
				-- (only what can be sent, and only what a child can see: not its name)
				return { kind = look.kind, color = look.a, child = look.child, mark = look.mark, silent = look.silent }
			end
		end
		return { kind = SHAPES[hash(tostring(life.id) .. ":away") % #SHAPES + 1], color = { 120, 210, 255 } }
	end

	-- did they see it, that night at eleven? The age, or nil (an old life, or one that began later)
	function api.marked(life: any): number?
		local k = type(life) == "table" and life.kid
		return if type(k) == "table" and type(k.mark) == "number" then k.mark else nil
	end

	-- (the files whose cards are about what goes on at home)
	local HOME = { Act_Family = 1, House_Stories = 1, Life_Family = 1, Loop_Home = 1, WS_Family = 1, Family_Acts = 1, Family_Alone = 1, Family_Big = 1, Family_Days = 1, Family_Last = 1, Family_Near = 1, Family_Next = 1 }
	-- is this card about who's at home? (LifeStory keeps a place in the year for one: LS.HOME)
	function api.isHome(id: string): boolean
		local e = byId[id]
		return e ~= nil and HOME[e.source] ~= nil
	end
	-- has anything of home been told to this child yet? (LifeLoops asks: the one small card of a childhood is home's then)
	function api.home(life: any): boolean
		for id in life.history or {} do
			local e = byId[id]
			if e and HOME[e.source] then
				return true
			end
		end
		return false
	end
	-- WHO GOES FIRST. Before twelve the street, the friend and the rival are walked, and what's read is about who's at home:
	-- with one place a year it stood behind every notebook and every neighbor's cat until they were fourteen. So the first
	-- card of the family's own line (lsk_) goes before a short story's; at school the short story you play (Tales) that has
	-- been dealt does. The promise you make with your friend is a childhood's too: at nine or ten it goes before them all.
	-- (3 years of waiting is LifeStory's word for "now")
	local function first(life: any)
		local ls = life.ls
		local young = (api.budget(life) or 0) > 0
		local wants = if young then { "^ls_promise_%d$", "^lsk_%a+_1$" } elseif life.age >= 13 and life.age <= 21 then { "^tl_%a+_1$" } else {}
		if not ls then
			return
		end
		for _, want in wants do
			for _, id in life.queue do
				if string.match(id, want) and not (life.history and life.history[id]) then
					ls.wait = ls.wait or {}
					ls.wait[id] = math.max(ls.wait[id] or 0, 3)
					return
				end
			end
		end
	end
	-- and in a year with nothing of home in it, one of theirs that was in line takes the place of the smallest thing in it
	-- (never a chapter's card, the first card of how this life began, a story, or what they dream of)
	local SMALL = { vp_ = true, ve_ = true, vi_ = true, vg_ = true, vj_ = true, jr_ = true, fo_ = true, arc = true, lls = true, vb_ = true, lf_ = true }
	local TINY = {}
	for id in byId do
		if string.sub(id, 1, 9) == "fam_tiny_" then
			table.insert(TINY, id)
		end
	end
	table.sort(TINY)
	local function home(life: any, line: { string })
		local ls = life.ls
		if not ls or life.age < 2 or life.age > 10 then
			return
		end
		local place = nil
		for i, id in life.queue do
			local e = byId[id]
			if e and HOME[e.source] then
				return
			elseif SMALL[string.sub(id, 1, 3)] and not string.match(id, "^vb_%a+_1$") then
				place = i
			end
		end
		if not place then
			return
		end
		-- (and nobody walks out into the street before they've met somebody at home: Act_Family's small ones, a new one first)
		if life.age == 3 or life.age == 4 then
			local none, new, old = true, {}, {}
			for _, id in TINY do
				if life.history and life.history[id] then
					none = false
				elseif fits(life, id) then
					table.insert(if life.stale and life.stale[id] then old else new, id)
				end
			end
			local from = if #new > 0 then new else old
			if none and #from > 0 then
				table.insert(line, from[hash(tostring(life.id) .. ":tiny") % #from + 1])
			end
		end
		for _, id in line do
			local e = byId[id]
			if e and HOME[e.source] and fits(life, id) then
				local gone = life.queue[place]
				life.queue[place] = id
				ls.wait = ls.wait or {}
				ls.wait[id] = nil
				for i = #life.scheduled, 1, -1 do
					if life.scheduled[i].event == id then
						table.remove(life.scheduled, i)
					end
				end
				local g = byId[gone]
				if g and (g.weight or 10) <= 0 then
					-- (it was dealt to this life: it waits a year, as whatever finds no place does)
					ls.wait[gone] = (ls.wait[gone] or 0) + 1
					table.insert(life.scheduled, { event = gone, age = life.age + 1 })
				end
				return
			end
		end
	end

	-- ── tied in ──
	if story then
		-- FEWER CARDS TO READ BEFORE TWELVE: most years of a childhood ask for one thing, on top of what has to be
		-- told that very year (LifeStory's MUST). What doesn't fit waits for the next, as it always did
		local budget = story.budget
		story.budget = function(life: any): number
			local n = budget(life)
			local own = api.budget(life)
			if not own then
				return n
			end
			-- (a life with the Night Carnival in it has two of its cards every year from six on: the year a short story or
			-- the promise is dealt to has a place for that one too, or it would stand in line until they're fourteen)
			if own > 0 and pack.carnival and pack.carnival.has(life) then
				for _, id in life.queue do
					if string.sub(id, 1, 3) == "tl_" or string.sub(id, 1, 11) == "ls_promise_" then
						own += 1
						n += 1
						break
					end
				end
			end
			return math.min(n, own)
		end
		local direct, after, fill = story.direct, story.afterChoice, story.fillTokens
		story.direct = function(sim: any, life: any)
			first(life)
			local line = if life.age <= 10 then table.clone(life.queue) else {}
			direct(sim, life)
			home(life, line)
			local ok, why = pcall(api.year, sim, life)
			if not ok then
				warn("[Childhood] " .. tostring(why))
			end
		end
		story.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any, ...)
			local out = after(sim, life, event, choice, report, ...)
			if event and choice and life.alive then
				api.after(sim, life, event, choice, report)
			end
			return out
		end
		story.fillTokens = function(sim: any, life: any, ctx: any, ...)
			fill(sim, life, ctx, ...)
			api.fillTokens(sim, life, ctx)
		end
	end
	if pack.variety then
		local merged = table.clone(pack.variety.TOKENS or {})
		for t in C.TOKENS do
			merged[t] = 1
		end
		pack.variety.TOKENS = merged
		-- (a card's words are filled in by what they ask for: LifeStory's way)
		local tokens = pack.variety.tokens
		pack.variety.tokens = function(sim: any, life: any, ctx: any, text: string?)
			tokens(sim, life, ctx, text)
			if text == nil or string.find(text, "{ch", 1, true) then
				api.fillTokens(sim, life, ctx)
			end
		end
	end
	return api
end

return C
