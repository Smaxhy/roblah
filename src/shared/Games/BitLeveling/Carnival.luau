--[[
	THE NIGHT CARNIVAL (BitLeveling, ORIGINAL GAME CONTENT): pack.carnival. A story as long as a life. A fair
	nobody asked for comes to an empty lot when you are six; the grown-ups who go in come home without one
	word; and at the end somebody has to say what happens to it. Sixty cards, about fifty of them in one life,
	from six to the middle fifties. Five ends, one hidden.

	WHO GETS IT       about one life in four, decided on its first day, and none of the three after one that had it (as no main
	                  story does). It is the long story of the life it's in: MainStories and the knot stay away.
	WHEN A CARD COMES in its own year or, if that year had no room, as soon as one does. Nothing is ever lost: the card the
	                  story stands at is asked for again every year until it's answered. Two a year at most.
	YEARS THAT WERE SKIPPED (straight to Rank Day at twelve) are remembered, not played: skipTo.
	THE GATE          only a grown Hunter with a licence goes in, and there's an answer without a fight every time.
	                  Everybody else reads the card as it looks from the tape (`out`).

	THE DATA (CarnivalData_1 .. 3), a card:
		id, age (when it's due), art, special?, title, text
		back      what you did, said before the text: { "flag" or { flags }, words }, in order, every one that's true
		out       { text, [n] = result }: the same card for somebody with no licence
		choices   { label, result, set = flag(s), str, agi, int, cha, hp = points, bond = { iva = 2 },
		            needs = { flags } (not shown without them), who = "hunter" | "civ" | "low" | "high",
		            to = the next card, after = years }
		fight     { gate, name, label, hint, win = { words, as }, lose = { words, as } }: a Gate a Hunter may walk
		          into; it goes on as answer number `as`
		ending    this card is the last one, and which end it is (CarnivalEnds)
	Every flag is cv_<name> in life.flags. {cvBack}, {cvSince}, {cvTale}, {cvSen} and {cvBy} are filled in here.

		life.cv = { at = the card it stands at, due, last = your age at the last answer, y = the last year seen,
		            sent, fin = the end, finAt, by = the answer it ended on, told = true }
		data.carnival = { met = true?, rest = lives since one that had it, e, a, by, n, read = true? }: what the next life hears
]]

local CV = {}
CV.PRE = "cv_"
CV.FIRST = "cv_c01"
-- how often: a player's first life, their second.. without it; and once they've had it, after three others
CV.ODDS = { fresh = { 0.27, 0.4, 0.5, 0.6 }, again = 0.7 }
CV.REST = 3
CV.BOND = 3 -- (the story counts bonds in ones; the people list in hundreds)
CV.LETTER = { "e", "d", "c", "b", "a", "s" }
CV.TOKENS = { cvBack = 1, cvSince = 1, cvTale = 1, cvSen = 1, cvBy = 1 }
CV.STATS = { str = "strength", agi = "agility", int = "intelligence", cha = "charisma", hp = "vitality" }
CV.SAME_DAY = { c01 = true, a29 = true } -- (the next card is the same afternoon: it comes straight after)
CV.GROWN = 18
-- (its own places: client/UI/HunterScenes builds each, client/SceneArt draws the plain picture)
CV.SCENES = { "clock_shop", "clock_tower", "mask_shop", "carnival_lot", "carnival", "carnival_gate", "carnival_bus", "carnival_tent", "carnival_maze", "empty_lot", "sky_rail" }

-- (a year holds three things from thirteen on, LifeStory.BUDGET: one of them can be kept for the second card)
function CV.keeps(life: any): boolean
	return (life.age or 0) >= 13
end

local function list(v: any): { any }
	return if type(v) == "table" then v elseif v == nil then {} else { v }
end

-- ── the cards ── (CarnivalDeck: once, for Events/Carnival_Cards and for install)
-- meta[card id] = { c = the data, n = { [choice] = the data's choice }, fight = choice number? }
function CV.build(data: { any }, K: any, C: any, ends: any, foe: (number) -> any): ({ any }, { [string]: any })
	local cards, meta = {}, {}
	local LOW, HIGH = { "hunter_e", "hunter_d" }, { "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
	local ALL = table.move(HIGH, 1, #HIGH, #LOW + 1, table.clone(LOW))
	local WHO = {
		hunter = { flags = { "licensed" }, form = ALL }, civ = { notFlags = { "licensed" } },
		low = { flags = { "licensed" }, form = LOW }, high = { flags = { "licensed" }, form = HIGH },
	}
	local function result(c: any, o: any, words: string): any
		local r: any = { log = words, setFlags = {} }
		for _, f in list(o.set) do
			table.insert(r.setFlags, CV.PRE .. f)
		end
		for k, stat in CV.STATS do
			r[stat] = o[k]
		end
		local e = c.ending and ends[c.ending]
		if e then
			table.insert(r.setFlags, CV.PRE .. "end_" .. c.ending)
			r.page = e.told
			r.mark = e.place
			r.door = table.clone(e.door)
		end
		return r
	end
	local function put(id: string, c: any, text: string, words: any, fight: number?)
		local rows, nums, hidden, extra = {}, {}, {}, nil
		if fight then
			local l, w = CV.LETTER[fight], c.fight
			local function to(x: any): any
				return result(c, c.choices[x[2]], x[1])
			end
			table.insert(rows, { w.label, false, w.hint })
			table.insert(nums, { win = w.win[2], lose = w.lose[2] })
			extra = { [1] = {
				go = true, halls = { "halls_" .. l }, battle = foe(fight), stageName = w.name, clash = C.monster(fight, 0.85), story = w.gate,
				win = to(w.win), lose = to(w.lose), fled = to(w.lose),
			} }
			extra[1].lose.vitality = C.HURT(fight, 0.4)
		end
		for i, o in c.choices do
			local need = nil
			if o.who or o.needs then
				need = table.clone(WHO[o.who] or {})
				need.flags = table.clone(need.flags or {})
				for _, f in o.needs or {} do
					table.insert(need.flags, CV.PRE .. f)
				end
				need.flags = if #need.flags > 0 then need.flags else nil
			end
			table.insert(rows, { o[1], result(c, o, words[i] or o[2]), nil, need })
			table.insert(nums, i)
			hidden[#rows] = need ~= nil or nil
		end
		-- (a card that talks of a Gate says when it's this story's own, and never comes once the Gates are gone)
		local gate = c.age >= CV.GROWN and string.find(text, "Gate", 1, true) ~= nil
		local card = K.card(id, c.art, c.title, (if c.back then "{cvBack}" else "") .. text, rows, { gate = gate, choice = extra })
		card.special = c.special
		for i in hidden do
			card.choices[i].hide = true
		end
		table.insert(cards, card)
		meta[id] = { c = c, n = nums, fight = if fight then 1 else nil }
	end
	for _, c in data do
		local id = CV.PRE .. c.id
		if c.fight then
			for r = 1, 6 do
				put(id .. "_" .. CV.LETTER[r], c, c.text, {}, r)
			end
		else
			put(id, c, c.text, {})
		end
		if c.out then
			put(id .. "_t", c, c.out.text or c.text, c.out)
		end
	end
	return cards, meta
end

-- years in words: "a year", "seven years"
local function yearsOf(MS: any, n: number): string
	return if n <= 1 then "a year" else MS.years(n) .. " years"
end

function CV.install(pack: any, deck: any): any
	local Engine = script.Parent.Parent.Parent:WaitForChild("Engine")
	local HW = require(Engine:WaitForChild("HunterWorld")) :: any
	local MS = require(script.Parent:WaitForChild("MainStories")) :: any
	local People, Ends = deck.people, deck.ends
	local META, byId = deck.meta, {}
	for _, c in deck.data do
		byId[c.id] = c
	end
	local api: any = { DATA = deck.data, META = META, byId = byId, PEOPLE = People, ENDS = Ends.ENDS, ORDER = Ends.ORDER }
	pack.carnival = api
	local story, variety = pack.lifeStory, pack.variety

	-- ── who gets it ──
	local function hash(s: string): number
		local h = 5381
		for i = 1, #s do
			h = (h * 33 + string.byte(s, i)) % 2147483647
		end
		-- (the last letters of an id are nearly the same from one life to the next: stirred)
		h = (h * 48271) % 2147483647
		return (h * 48271) % 2147483647
	end
	-- can this life have it? (it has to be small still, and grow up with the Gates open)
	function api.fits(life: any): boolean
		return life.ls ~= nil and (life.age or 0) <= 6 and (life.year or 0) - (life.age or 0) + 12 >= 0
	end
	function api.wants(life: any): boolean
		if life.flags.cv_on then
			return true
		end
		local met = variety and variety.metIn and variety.metIn(life, CV.FIRST) or nil
		local odds = if met then 0 else tonumber(life.cvOdds) or CV.ODDS.fresh[1]
		return hash("carnival" .. tostring(life.id)) % 10000 < odds * 10000
	end
	-- is this life's long story the Carnival? (MainStories, Tales and Story ask)
	function api.has(life: any): boolean
		return type(life.cv) == "table" and life.cv.at ~= nil
	end
	function api.running(life: any): boolean
		return api.has(life) and life.cv.fin == nil and life.flags.world_rewritten ~= true
	end
	function api.begin(life: any)
		life.cv = { at = "c01", due = byId.c01.age, y = life.age }
		life.flags.cv_on = true
	end

	-- ── who you are, and which of its cards that is ──
	-- 1 (E) .. 6 (S), or nil: a grown Hunter with a licence
	function api.rank(life: any): number?
		local form = life.flags.licensed and (life.age or 0) >= CV.GROWN and pack.forms[life.form or ""]
		local r = form and tonumber(form.hunterRank)
		return if r and r >= 1 then math.min(6, r) else nil
	end
	function api.cardOf(life: any, c: any): string
		local r = api.rank(life)
		if c.out and not r then
			return CV.PRE .. c.id .. "_t"
		end
		return CV.PRE .. c.id .. (if c.fight then "_" .. CV.LETTER[r or 1] else "")
	end
	local function flag(life: any, f: string): boolean
		return life.flags[CV.PRE .. f] == true
	end
	local function all(life: any, need: any): boolean
		for _, f in list(need) do
			if not flag(life, f) then
				return false
			end
		end
		return true
	end
	-- an answer this life can give
	local function can(life: any, o: any): boolean
		local r = api.rank(life)
		local who = o.who == nil or (o.who == "civ" and not life.flags.licensed) or (o.who == "hunter" and r ~= nil) or (o.who == "low" and r ~= nil and r <= 2) or (o.who == "high" and r ~= nil and r >= 3)
		return who and all(life, o.needs)
	end

	-- ── the six ──
	function api.rel(life: any, who: string): any
		for _, rel in life.relations do
			if rel.roster == "npc_cv_" .. who then
				return rel
			end
		end
		return nil
	end
	local ROLE: { [string]: string } = {}
	for _, d in People.CAST do
		ROLE[string.sub(d.id, 8)] = d.role
	end
	local function meet(sim: any, life: any, c: any)
		for _, who in People.ORDER do
			local p = People.LIFE[who]
			if p.card == c.id and not api.rel(life, who) then
				local rel = sim:addRelation(life, { roster = "npc_cv_" .. who, kind = p.kind, bond = p.bond, age = life.age + p.older })
				rel.role = ROLE[who]
				rel.metAt = life.age
				rel.bnG = p.trade -- (Bonds: known from the first day, whatever their part in it becomes)
				rel.hold = true -- (until it's over: they don't drift off, or go into Gates with you)
				if People.BEFORE[who] and (life.year or 0) < 0 then
					rel.role, rel.rank, rel.class = People.BEFORE[who], 0, nil
				end
			end
		end
	end
	-- (the Gates open: whoever is a Hunter in this story is one from now on)
	local function ranks(life: any)
		for who, words in People.BEFORE do
			local rel = api.rel(life, who)
			if rel and rel.role == words and (life.year or 0) >= 0 then
				rel.role = ROLE[who]
				for _, d in People.CAST do
					if d.id == rel.roster then
						rel.rank, rel.class = table.find({ "E", "D", "C", "B", "A", "S" }, d.rank) or 0, d.class
					end
				end
			end
		end
	end
	-- what an answer did to one of them, said once: in the list, and on Your life's page
	local function settled(sim: any, life: any, f: string, report: any)
		for who, words in People.ROLES do
			if words[f] then
				local rel = api.rel(life, who)
				if rel then
					rel.role = words[f]
				end
				for _, t in People.TOLD[who] do
					if t[1] == f and story and story.page then
						story.page(sim, life, t[2])
					end
				end
			end
		end
		local lost = People.LOST[f]
		local rel = lost and api.rel(life, lost[1])
		if rel and rel.alive then
			local extra = {}
			sim:relationDied(life, rel, extra, lost[2])
			for _, e in extra do
				sim:push(life, report, e)
			end
		end
	end
	local function bonds(life: any, o: any)
		for who, n in o.bond or {} do
			local rel = api.rel(life, who)
			if rel and rel.alive then
				rel.bond = math.clamp((rel.bond or 50) + n * CV.BOND, 0, 100)
			end
		end
	end

	-- ── an answer, and what comes of it ──
	local function nextOf(life: any, o: any): any
		-- (the gauge is only for a Hunter: someone who isn't one any more goes on from the hearing)
		local n = byId[o.to]
		return if n and n.id == "a02" and not api.rank(life) then byId.a06 else n
	end
	local function settle(sim: any, life: any, c: any, o: any, report: any)
		local st = life.cv
		meet(sim, life, c)
		bonds(life, o)
		for _, f in list(o.set) do
			settled(sim, life, f, report)
		end
		st.last, st.sent = life.age, nil
		local n = nextOf(life, o)
		if n then
			local gap = tonumber(o.after) or 1
			st.at = n.id
			-- (a story running late makes up the time: a year between is let go, and half of a longer wait)
			local late = life.age > c.age
			st.due = math.max(n.age, life.age + (if gap <= 0 or (late and gap <= 1) then 0 else math.max(1, gap // 2)))
		else
			st.fin, st.finAt, st.by = c.ending, life.age, list(o.set)[1]
			for i, who in People.ORDER do
				local rel = api.rel(life, who)
				if rel then
					rel.hold, rel.spared = nil, life.age + i * 3 -- (nor all in the one year, once it is)
				end
			end
		end
	end

	-- ── the years nobody played ──
	-- (straight to Rank Day, or a long jump: what those years held is remembered. It takes the plain answers,
	-- never one that costs somebody their life, and stops at the first card that's about now)
	function api.skipTo(sim: any, life: any, report: any)
		local st, n = life.cv, 0
		local first, last = nil, nil
		while st.fin == nil and st.at and byId[st.at].age < life.age and n < 80 do
			n += 1
			local c = byId[st.at]
			if c.ending then
				break -- (the last word is yours)
			end
			local open = {}
			for _, o in c.choices do
				local dear = false
				for _, f in list(o.set) do
					dear = dear or People.LOST[f] ~= nil
				end
				if can(life, o) and not dear then
					table.insert(open, o)
				end
			end
			local o = open[hash(tostring(life.id) .. c.id) % math.max(1, #open) + 1]
			if not o then
				break
			end
			for _, f in list(o.set) do
				life.flags[CV.PRE .. f] = true
			end
			first, last = first or o[2], o[2]
			settle(sim, life, c, o, report)
			st.due = byId[st.at] and byId[st.at].age or st.due
		end
		if first and first ~= last then
			local words = "The fair in the empty lot was there all through those years. " .. first .. " " .. last
			sim:push(life, report, { kind = "log", text = words })
			if story and story.page then
				story.page(sim, life, words)
			end
		end
	end

	-- ── once a year ──
	local function isAt(id: any, c: any): boolean
		return type(id) == "string" and META[id] ~= nil and META[id].c == c
	end
	-- the card it stands at is on its way: in hand, in the year's line, or put off to another year. (Your rank
	-- went up meanwhile, or your licence went: it's that card now)
	local function onItsWay(life: any, c: any, id: string): boolean
		if isAt(life.pending, c) or (life.battle and isAt(life.battle.eventId, c)) then
			return true
		end
		for i, q in life.queue do
			if isAt(q, c) then
				life.queue[i] = id
				return true
			end
		end
		local found = false
		for i = #life.scheduled, 1, -1 do
			local s = life.scheduled[i]
			if isAt(s.event, c) then
				if found then
					table.remove(life.scheduled, i)
				else
					found = true
					local w = life.ls and life.ls.wait
					if s.event ~= id and w and w[s.event] then
						w[id], w[s.event] = w[s.event], nil
					end
					s.event = id
				end
			end
		end
		return found
	end
	function api.year(sim: any, life: any, report: any)
		if not life.alive or not life.ls then
			return
		end
		if life.cv == nil then
			if not (api.fits(life) and api.wants(life)) then
				return
			end
			api.begin(life)
		end
		local st = life.cv
		if not api.has(life) then
			return
		end
		ranks(life)
		local was = tonumber(st.y) or life.age
		st.y = life.age
		if st.fin then
			-- a year later: what it left behind, once, and the city's papers say so
			if not st.told and life.age > st.finAt then
				st.told = true
				local e = Ends.ENDS[st.fin]
				local a = e and e.after[st.by]
				if a then
					sim:push(life, report, { kind = "event", title = "The Night Carnival, a year on", text = a[1] })
					sim:highlight(life, a[1])
					if story and story.page then
						story.page(sim, life, a[1])
					end
					if life.gw then
						HW.addNews(life, "local", a[2], if st.fin == "rain" then "plain" else "good")
					end
				end
			end
			return
		end
		-- (the Gates were taken out of the world: so was the fair, until they come back)
		if life.flags.world_rewritten then
			return
		end
		if life.age - was >= 3 then
			api.skipTo(sim, life, report)
		end
		local c = byId[st.at]
		if not c or life.age < (st.due or 0) then
			return
		end
		local id = api.cardOf(life, c)
		if not onItsWay(life, c, id) then
			table.insert(life.scheduled, { event = id, age = life.age })
		end
		st.sent = life.age
	end
	-- the answer to one of its cards
	function api.afterChoice(sim: any, life: any, event: any, choice: any, report: any)
		local m = event and META[event.id]
		local st = life.cv
		if not m or not life.alive or not api.has(life) or st.fin or m.c.id ~= st.at then
			return
		end
		local pick: any = nil
		for i, c in event.choices do
			if c == choice then
				pick = m.n[i]
			end
		end
		if type(pick) == "table" then
			local won = report and report.clash and report.clash.won
			if won == nil then
				return -- (it's only begun)
			end
			pick = if won then pick.win else pick.lose
		end
		local o = pick and m.c.choices[pick]
		if not o then
			return
		end
		settle(sim, life, m.c, o, report and report.report or report)
		-- the next one is this same year: straight after, or last in line. Never a third
		if st.fin or life.flags.world_rewritten or st.due > life.age or st.pair == life.age then
			return
		end
		local day = CV.SAME_DAY[m.c.id]
		if day or #life.queue <= 1 or CV.keeps(life) then
			local n = byId[st.at]
			local id = api.cardOf(life, n)
			if not onItsWay(life, n, id) then
				st.pair, st.sent = life.age, life.age
				table.insert(life.queue, if day then 1 else #life.queue + 1, id)
			end
		end
	end

	-- ── what a card says of what you did ──
	local function since(life: any): string
		local st = life.cv
		return yearsOf(MS, (life.age or 0) - (st and st.last or life.age or 0))
	end
	function api.back(life: any): string
		local c = api.has(life) and byId[life.cv.at]
		local out = {}
		for _, b in c and c.back or {} do
			if all(life, b[1]) then
				table.insert(out, (string.gsub(b[2], "{cvSince}", (since(life)))))
			end
		end
		return if #out > 0 then table.concat(out, " ") .. " " else ""
	end
	function api.fillTokens(_sim: any, life: any, ctx: any)
		local gates = (life.year or 0) >= 0
		ctx.cvBack = api.back(life)
		ctx.cvSince = since(life)
		ctx.cvTale = if gates then "Gate" else "rescue"
		ctx.cvSen = if gates then "is a Hunter. Sen" else "works nights on the rescue crew. Sen"
		ctx.cvBy = life.cvBy or "Somebody"
	end
	if variety then
		local merged = table.clone(variety.TOKENS or {})
		for k, v in CV.TOKENS do
			merged[k] = v
		end
		variety.TOKENS = merged
		local tokens = variety.tokens
		variety.tokens = function(sim: any, life: any, ctx: any, text: string?)
			tokens(sim, life, ctx, text)
			if text == nil or string.find(text, "{cv", 1, true) then
				api.fillTokens(sim, life, ctx)
			end
		end
	end

	-- ── the year ──
	if story then
		local year, after, budget = story.year, story.afterChoice, story.budget
		story.year = function(sim: any, life: any, report: any, ...)
			-- (before the rest of the year: whose life this is has to be known when the other stories are dealt)
			api.year(sim, life, report)
			year(sim, life, report, ...)
			-- (and the life after one that saw the end of it meets what was left, once)
			local left = life.cvNext
			if type(left) == "string" and not life.cvRead and life.age >= Ends.NEXT_AGE[1] and life.age <= Ends.NEXT_AGE[2] then
				life.cvRead = true
				table.insert(life.scheduled, { event = "cv_next_" .. left, age = life.age })
			end
		end
		story.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any, ...)
			after(sim, life, event, choice, report, ...)
			api.afterChoice(sim, life, event, choice, report)
		end
		-- (a year with two of its cards has room for one other fewer, so it's no fuller than any other)
		story.budget = function(life: any): number
			local n = budget(life)
			local c = CV.keeps(life) and api.running(life) and life.cv.due <= life.age and byId[life.cv.at] or nil
			local gap = c and tonumber(c.choices[1].after) or 1
			return if c and (gap <= 0 or (gap <= 1 and life.age > c.age)) then n - 1 else n
		end
	end
	-- (one long story to a life: while this is it, the main stories aren't dealt)
	local main = pack.mainStories
	if main then
		local year = main.year
		main.year = function(sim: any, life: any, ...)
			if api.has(life) then
				return
			end
			return year(sim, life, ...)
		end
	end
	-- a Gate that breaks in your street doesn't take one of the six while the story still needs them
	local function needed(life: any, rel: any): boolean
		return api.has(life) and (rel.hold == true or (type(rel.spared) == "number" and life.age < rel.spared))
	end
	api.needed = needed
	if pack.fallout and pack.fallout.yours then
		local yours = pack.fallout.yours
		pack.fallout.yours = function(life: any, ...): { any }
			local out = {}
			for _, rel in yours(life, ...) do
				if not needed(life, rel) then
					table.insert(out, rel)
				end
			end
			return out
		end
	end

	if type(pack.scenes) == "table" then
		for _, id in CV.SCENES do
			if not table.find(pack.scenes, id) then
				table.insert(pack.scenes, id)
			end
		end
	end

	-- ── the six, in the people list ── (they're in pack.party.cast: Interactions)
	pack.relationKinds.aunt = pack.relationKinds.aunt or { name = "Aunt" } -- (not `family`: she isn't of the house you live in)

	-- ── when the life is over ──
	function api.epilogue(_sim: any, life: any): { string }
		local out = {}
		if not api.has(life) then
			return out
		end
		local st = life.cv
		local e = st.fin and Ends.ENDS[st.fin]
		if e then
			table.insert(out, e.told)
			for _, who in People.ORDER do
				for _, t in People.TOLD[who] do
					if flag(life, t[1]) then
						table.insert(out, t[2])
					end
				end
			end
		elseif st.last then
			local at = byId[st.at]
			for _, s in Ends.STOPPED do
				if at and at.age <= byId[s[1]].age then
					table.insert(out, (string.gsub(s[2], "{first}", tostring(life.first))))
					break
				end
			end
		end
		return out
	end
	local acts = pack.story
	if acts and acts.epilogue then
		local epilogue = acts.epilogue
		acts.epilogue = function(sim: any, life: any, ...): { string }
			local out = epilogue(sim, life, ...)
			for _, line in api.epilogue(sim, life) do
				table.insert(out, line)
			end
			return out
		end
	end
	local world = pack.hunterWorld
	if world and type(world.fates) == "table" then
		-- (above what an arc leaves, below a saga: the highest that fits is what a life is filed under)
		local at = #world.fates + 1
		for i, f in world.fates do
			if (f.priority or 0) < 53 then
				at = i
				break
			end
		end
		for i, id in Ends.ORDER do
			local f = Ends.ENDS[id].fate
			table.insert(world.fates, at + i - 1, { id = f[1], name = f[2], canon = true, rarity = f[3], priority = if i == #Ends.ORDER then 54 else 53, desc = f[4], epitaph = f[5], hint = f[6], when = { flags = { CV.PRE .. "end_" .. id } } })
		end
	end

	-- ── from one life to the next ──
	local legacy = pack.legacy
	if legacy then
		local onStart, onEnd = legacy.onLifeStart, legacy.onLifeEnd
		local wrapped = setmetatable({}, { __index = legacy })
		function wrapped.onLifeStart(sim: any, life: any, data: any, report: any): { string }
			local lines = onStart(sim, life, data, report)
			local left = type(data) == "table" and data.carnival or nil
			local e = type(left) == "table" and Ends.ENDS[left.e] or nil
			if e and not left.read and (life.age or 0) == 0 then
				left.read = true -- (one life hears it: the one after)
				life.cvNext, life.cvBy = left.e, tostring(left.by)
				if type(life.stats) == "table" and type(life.stats[e.gift]) == "number" then
					life.stats[e.gift] += 1
				end
				if type(lines) == "table" then
					table.insert(lines, e.next)
				end
				-- (its words on the wall are the same story: this child is told once, not twice)
				local old = life.marksOld
				local m = type(old) == "table" and old[#old]
				if m and e.place and m.text == e.place.text then
					old.read = true
				end
			end
			-- (how likely this one is to have it: nobody waits for it for ever)
			if type(data) == "table" and (life.age or 0) == 0 then
				local rest = type(left) == "table" and tonumber(left.rest) or nil
				local met = type(left) == "table" and left.met == true
				life.cvOdds = if met then (if rest and rest < CV.REST then 0 else CV.ODDS.again) else CV.ODDS.fresh[math.clamp((rest or 0) + 1, 1, #CV.ODDS.fresh)]
			end
			-- (whose life this is, is known from its first day: someone who goes straight to twelve has it too)
			if life.cv == nil and (life.age or 0) == 0 and api.fits(life) and api.wants(life) then
				api.begin(life)
			end
			return lines
		end
		function wrapped.onLifeEnd(sim: any, life: any, data: any): { string }
			local lines = onEnd(sim, life, data)
			local st = life.cv
			if type(data) == "table" then
				local old = if type(data.carnival) == "table" then data.carnival else {}
				if api.has(life) and st.last then
					old.met, old.rest = true, 0
				else
					old.rest = math.min(9, (tonumber(old.rest) or 0) + 1)
				end
				if api.has(life) and st.fin then
					old.e, old.a, old.by, old.n, old.read = st.fin, st.by, tostring(life.first) .. " " .. tostring(life.last), (tonumber(old.n) or 0) + 1, nil
				end
				data.carnival = old
			end
			return lines
		end
		pack.legacy = wrapped
	end
	return api
end

-- (after Family: nobody of the six dies of old age while the story isn't over)
function CV.late(pack: any)
	local api = pack.carnival
	if api and pack.family and pack.family.fades then
		local fades = pack.family.fades
		pack.family.fades = function(sim: any, life: any, rel: any): boolean
			return api.needed(life, rel) or fades(sim, life, rel)
		end
	end
	-- (and an aunt can be asked for what you'd ask a grandparent for)
	for id, it in pack.interactions or {} do
		local kinds = type(it) == "table" and it.kinds
		if type(kinds) == "table" and table.find(kinds, "grandparent") and not table.find(kinds, "aunt") and id ~= "bl_grand_story" then
			local more = table.clone(kinds)
			table.insert(more, "aunt")
			it.kinds = more
		end
	end
end

return CV
