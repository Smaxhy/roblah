--[[
	THE LIFE'S MAIN STORIES (BitLeveling, ORIGINAL GAME CONTENT): pack.mainStories. Twelve long
	stories (MainData_1 .. ), each with a goal, somebody against you, a turn in the middle and
	three or four ends that leave the life in a different place. A grown life has one running at a
	time, about eight years long, and under them all one KNOT: the story that ties its family to
	its rival, from fifteen to fifty-eight.

	A STORY IS SEVEN BEATS. Each beat is a card, ms_<story>_<beat>; a beat with a place (`at`) is
	somebody standing there in the walked city for a year first (LifeStreet: api.want / api.answer),
	and only then a card, so nobody misses their story by not walking. A Gate beat has a card for
	each rank and one for somebody without a licence, whose way through has no fight in it.

	THE DATA:
		id, title, goal, against, from, to (the ages it can start), knot = true
		host, foe   { name, kind } or a role of the life's cast: "elder", "rival", "pal"
		place       where it all happens (a mark of the map: MainStories.PLACE)
		cut         { beat, line }: the one moment worth a film
		beats       { id, title, text, art, choices = { { label, log, effects?, hint?, needs? } },
		              age? (a knot's: how old), at?, who? ("host", "foe"), open? (over their head),
		              turn = true, last = true, ghost? (the text once the elder is dead)
		              gate = <story Gate>, go, foes = { boss, name }, win, lose = { log, effects },
		              civ = <the choice without a fight>, more = { choices } }
		              because, class, lo, hi, why: what you did and who you are (MainTurns says)
		effects     what any result may carry, and f = "x" (needs = "x" on a later choice asks for
		            it; the sixth field, a flag that takes it away), ending = "x" (told[x] is said when the
		            life is over)
	Nothing else in the game waits on a story, and a story nobody answers lets go by itself.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local Conditions = require(Engine:WaitForChild("Conditions"))

local MS = {}

MS.PLACE = {
	market_gate = "the market gate", plaza = "the plaza", hq_entrance = "the Association's steps", harbor_cranes = "the harbour cranes",
	pond = "the park pond", tv_tower = "the TV tower", school = "the school gate", forge = "the forge",
}
MS.LETTER = { "e", "d", "c", "b", "a", "s" }
MS.CLASSES = { "fighter", "tanker", "mage", "assassin", "ranger", "healer" }
MS.OPEN = 1 -- the years somebody stands waiting in the city before the card comes
MS.REST = 3 -- the years between one story and the next
MS.LAST_START = 62
MS.MOST = 2 -- (long stories in one life, and the knot: more, and the next lives would hear them again)
MS.FIRST, MS.SECOND = { 22, 25 }, { 36, 41 } -- (the age each begins at, a throw between the two)
MS.TOKENS = { msWhy = 1, msWhyK = 1, lsElder = 1, lsElderWho = 1, lsElderWhoC = 1 }
MS.WHO = { mother = "your mum", father = "your dad", grandmother = "your grandma", grandfather = "your grandpa", guardian = "the one who raised you", aunt = "your aunt", uncle = "your uncle" }

-- an age in words: "nineteen", "forty-three"
local ONES = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen" }
local TENS = { [2] = "twenty", [3] = "thirty", [4] = "forty", [5] = "fifty", [6] = "sixty", [7] = "seventy", [8] = "eighty", [9] = "ninety" }
function MS.years(n: number): string
	if ONES[n] then
		return ONES[n]
	end
	local t = TENS[n // 10]
	return if not t then tostring(n) elseif n % 10 == 0 then t else t .. "-" .. ONES[n % 10]
end

local function seedOf(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end

-- every card of every story, and what each one is: used by Events/Main_Cards and by install
function MS.build(data: { any }, K: any, C: any, foes: { any }, turns: any?): ({ any }, { [string]: any })
	local cards, meta = {}, {}
	for _, s in data do
		local over = turns and turns[s.id] or {}
		s.why = over.why or {}
		for _, b in s.beats do
			for k, v in over[b.id] or {} do
				b[k] = v
			end
		end
	end
	local function result(story: any, r: any, log: string): any
		local out = {}
		for k, v in r or {} do
			out[k] = v
		end
		out.log = log
		if out.f then
			out.setFlags = { "ms_" .. story.id .. "_" .. out.f }
			out.f = nil
		end
		if out.door then
			local d = table.clone(out.door)
			d.why = d.why or story.why[r.ending] or ("of " .. story.title)
			if d.open == false then
				d.shut, d.open = true, nil
			end
			out.door = d
		end
		return out
	end
	local function choice(story: any, c: any): any
		local needs = nil
		if c[5] then
			needs = { flags = {} }
			for _, f in (if type(c[5]) == "table" then c[5] else { c[5] }) do
				table.insert(needs.flags, "ms_" .. story.id .. "_" .. f)
			end
		end
		-- (the sixth field: a flag that takes this answer away again, so there are never more than three)
		if c[6] then
			needs = needs or {}
			needs.notFlags = { "ms_" .. story.id .. "_" .. c[6] }
		end
		return { c[1], result(story, c[3], c[2]), c[4], needs, hide = needs ~= nil }
	end
	-- (the way only a class has: nobody else sees it)
	local function classWays(story: any, b: any, list: { any })
		for _, class in MS.CLASSES do
			local c = b.class and b.class[class]
			if c then
				local x = choice(story, c)
				x[4], x.hide = { flags = { "class_" .. class, "licensed" } }, true
				table.insert(list, x)
			end
		end
	end
	for _, s in data do
		for n, b in s.beats do
			local base = "ms_" .. s.id .. "_" .. b.id
			local function put(id: string, text: string, choices: { any }, extra: any)
				local card = K.card(id, b.art, b.title, (if b.because then (if s.knot then "{msWhyK}" else "{msWhy}") else "") .. text, choices, extra)
				for i, c in choices do
					card.choices[i].hide = c.hide or nil
				end
				table.insert(cards, card)
				local ends = {}
				for i, c in choices do
					ends[i] = c[2] and c[2].ending or nil
				end
				for _, c in card.choices do
					for _, k in { "result", "win", "lose", "fled" } do
						if type(c[k]) == "table" then
							c[k].ending = nil
						end
					end
				end
				meta[id] = { story = s.id, beat = n, ends = ends, gate = b.gate, turn = b.turn == true, go = extra.go }
			end
			if b.gate then
				for r = 1, 6 do
					local l = MS.LETTER[r]
					local out = { [1] = {
						go = true, halls = { "halls_" .. l }, battle = foes[r], stageName = b.foes[2], clash = C.monster(r, 0.85), story = b.gate,
						win = result(s, b.win[2], b.win[1]), lose = result(s, b.lose[2], b.lose[1]), fled = result(s, b.lose[2], b.lose[1]),
					} }
					out[1].lose.vitality = C.HURT(r, 0.4)
					local list = { { b.go, false, b.hint } }
					for _, c in b.more or {} do
						table.insert(list, choice(s, c))
					end
					table.insert(list, choice(s, b.civ))
					classWays(s, b, list)
					put(base .. "_" .. l, b.text, list, { gate = true, choice = out, go = 1 })
				end
				local list = { choice(s, b.civ) }
				for _, c in b.more or {} do
					table.insert(list, choice(s, c))
				end
				if #list < 2 then
					-- (there are always two answers: the other one is to stand back, and it's allowed)
					table.insert(list, choice(s, { "Stand back. Let the guilds.", (b.away or "You kept behind the tape with everybody else, and held somebody's shopping. It was done by dark. You heard about it from three people, all different."), table.clone(b.lose[2] or {}) }))
				end
				put(base .. "_n", b.text, list, { gate = true }) -- (n: no licence)
			else
				local list = {}
				for _, c in b.choices do
					table.insert(list, choice(s, c))
				end
				put(base, b.text, list, { gate = true })
				for _, k in { "lo", "hi" } do
					local v = b[k]
					if v then
						-- (their own answer takes the place of the plain one that comes to the same)
						local more = table.clone(list)
						more[v.drop or #more] = choice(s, v.choice)
						put(base .. "_" .. k, v.text, more, { gate = true })
					end
				end
				if b.ghost then
					put(base .. "_g", b.ghost, list, { gate = true })
				end
			end
		end
	end
	return cards, meta
end

function MS.install(pack: any, data: { any }, meta: { [string]: any }): any
	local api: any = { DATA = data, META = meta, CLASSES = MS.CLASSES, byId = {}, PLACE = MS.PLACE, turns = {} }
	pack.mainStories = api
	for _, s in data do
		api.byId[s.id] = s
		s.flags = {}
		local function take(r: any)
			if type(r) == "table" and r.f then
				s.flags[r.f] = true
			end
		end
		for _, b in s.beats do
			for _, list in { b.choices or {}, b.more or {}, { b.civ, b.lo and b.lo.choice, b.hi and b.hi.choice } } :: { any } do
				for _, c in list do
					take(c[3])
				end
			end
			take(b.win and b.win[2])
			take(b.lose and b.lose[2])
		end
	end
	-- (the front door films these: one a story, at its turn)
	for id, m in meta do
		if m.turn then
			api.turns[id] = { story = m.story, line = api.byId[m.story].cut and api.byId[m.story].cut[2] or "" }
		end
	end
	local story = pack.lifeStory

	local function state(life: any): any
		if type(life.ms) ~= "table" then
			life.ms = { done = {}, n = 0 }
		end
		return life.ms
	end
	local function hunter(life: any): string?
		return if life.flags.licensed then string.match(tostring(life.form), "^hunter_(%a)$") else nil
	end
	local function elder(sim: any, life: any): any?
		local s = life.ms
		return s and s.elder and sim:relationById(life, s.elder) or nil
	end
	-- who a beat's person is: { name, kind }
	function api.who(sim: any, life: any, s: any, which: string?): (string, string, any?)
		local w = if which == "foe" then s.foe else s.host
		if type(w) == "table" then
			return w[1], w[2], nil
		end
		local rel = if w == "elder" then elder(sim, life) else story.cast(sim, life, w)
		return if rel then rel.first else "Somebody", if rel and (rel.rank or 0) > 0 then "hunter" else "civilian", rel
	end
	local function cardOf(sim: any, life: any, s: any, b: any): string
		local id = "ms_" .. s.id .. "_" .. b.id
		if b.gate then
			return id .. "_" .. (hunter(life) or "n")
		elseif b.ghost then
			local e = elder(sim, life)
			return if e and e.alive then id else id .. "_g"
		end
		local h = hunter(life)
		if h then
			return id .. (if b.lo and (h == "e" or h == "d") then "_lo" elseif b.hi and (h == "a" or h == "s") then "_hi" else "")
		end
		return id
	end
	api.cardOf = cardOf

	-- ── why it's like this: the first thing you did that this beat remembers, and when ──
	-- (the line, whether it helps in the Gate)
	function api.because(sim: any, life: any, s: any, b: any): (string?, boolean)
		local at = life.ms and life.ms.at or {}
		for _, x in b.because or {} do
			local when = at[s.id .. "_" .. x[1]]
			if when then
				local line = string.gsub(string.gsub(x[2], "{at}", "at " .. MS.years(when)), "{years}", MS.years(when))
				return line, x[3] == true
			end
		end
		return nil, false
	end
	-- (when each answer was given: kept from the moment it's given)
	local function note(life: any, s: any)
		local st = state(life)
		st.at = st.at or {}
		for f in s.flags do
			local key = s.id .. "_" .. f
			if life.flags["ms_" .. key] and not st.at[key] then
				st.at[key] = life.age
			end
		end
	end

	-- ── the deal ──
	-- (never one of this player's last three lives' while there's another; what's never been seen
	-- first; no order: a throw. late: a life's second story, from the ones a longer life can tell)
	local FIRST: { [string]: { string } } = {}
	for id, m in api.META do
		if m.story and string.sub(id, 1, #m.story + 5) == "ms_" .. m.story .. "_1" then
			FIRST[m.story] = FIRST[m.story] or {}
			table.insert(FIRST[m.story], id)
		end
	end
	local function pick(sim: any, life: any, list: { any }, late: boolean?): any?
		local best, ws, old, far = {}, {}, nil, 1
		for _, s in list do
			-- (whichever telling of it they had: a first card may be a rank's own)
			local seen = nil
			for _, id in FIRST[s.id] or {} do
				local n = pack.variety and pack.variety.metIn(life, id)
				seen = if n and (seen == nil or n < seen) then n else seen
			end
			if not (seen and seen <= 3) then
				table.insert(best, s)
				table.insert(ws, (if seen then 1 else 4) * (if late ~= nil and (s.to >= 50) == late then 1000 else 1))
			elseif seen > far then
				old, far = s, seen -- (the longest ago, and never the last life's)
			end
		end
		if #best == 0 then
			return old
		end
		local i = Rng.weighted({ rng = Rng.seed(seedOf(tostring(life.id) .. ":main:" .. tostring(life.age))) }, ws)
		return best[i or 1]
	end
	-- the age the next one begins at (nil: this life has had its share)
	local function nextStart(life: any, st: any): (number?, number)
		local n = 0
		for _, d in st.done do
			local s = api.byId[d.id]
			n += if s and not s.knot then 1 else 0
		end
		if n >= MS.MOST then
			return nil, n
		end
		local span = if n == 0 then MS.FIRST else MS.SECOND
		local at = Rng.int({ rng = Rng.seed(seedOf(tostring(life.id) .. ":start:" .. n)) }, span[1], span[2])
		return math.max(at, st.rest or 0), n
	end
	local function knotFits(sim: any, life: any): boolean
		local st = state(life)
		for _, rel in life.relations or {} do
			if rel.alive and rel.userId == nil and MS.WHO[rel.kind] and (rel.age or 0) >= 38 then
				st.elder = rel.id
				return story.cast(sim, life, "rival") ~= nil
			end
		end
		return false
	end
	local function start(sim: any, life: any, slot: string, s: any)
		local st = state(life)
		st[slot] = { id = s.id, i = 1, due = if s.knot then math.max(life.age, s.beats[1].age) else life.age, age = life.age }
	end
	local function beatOf(cur: any): (any?, any?)
		local s = cur and api.byId[cur.id]
		return s, s and s.beats[cur.i] or nil
	end
	local function waiting(life: any, id: string): boolean
		if life.pending == id or table.find(life.queue, id) then
			return true
		end
		for _, x in life.scheduled do
			if x.event == id then
				return true
			end
		end
		return false
	end
	local function step(sim: any, life: any, slot: string)
		local st = state(life)
		local cur = st[slot]
		local s, b = beatOf(cur)
		if not s or not b then
			st[slot] = nil
			return
		end
		if life.age < cur.due then
			return
		end
		-- (the Gates have gone, and with them what the story was about: it's left where it was)
		if life.flags.world_rewritten then
			st[slot] = nil
			return
		end
		local id = cardOf(sim, life, s, b)
		if b.at and not cur.open then
			cur.open = life.age
			return
		end
		if cur.sent then
			-- (asked, and never shown: three years on, it lets go)
			if not waiting(life, id) and life.age - cur.sent >= 1 then
				cur.sent = nil
			end
			return
		end
		if b.at and life.age - cur.open < MS.OPEN then
			return
		end
		cur.sent = life.age
		table.insert(life.scheduled, { event = id, age = life.age })
	end
	function api.year(sim: any, life: any)
		if not life.alive or not life.ls or (life.year or 0) < 0 then
			return
		end
		local st = state(life)
		if life.flags.world_rewritten and not st.cur and not st.knot then
			return
		end
		if not st.knot and not st.knotDone and life.age >= 14 and life.age <= 18 and knotFits(sim, life) then
			local list = {}
			for _, s in data do
				if s.knot then
					table.insert(list, s)
				end
			end
			local s = pick(sim, life, list)
			if s then
				start(sim, life, "knot", s)
			end
		end
		local from, told = nextStart(life, st)
		if not st.cur and from and life.age >= from and life.age <= MS.LAST_START and not life.flags.world_rewritten then
			local list = {}
			for _, s in data do
				if not s.knot and life.age >= s.from and life.age <= s.to and not api.had(life, s.id) and (s.only == nil or (s.only == "hunter") == (hunter(life) ~= nil)) then
					table.insert(list, s)
				end
			end
			local s = pick(sim, life, list, told > 0)
			if s then
				start(sim, life, "cur", s)
			end
		end
		-- (one beat a year between the two: the one that has waited longer)
		local a, b = st.cur, st.knot
		if a and b and life.age >= a.due and life.age >= b.due and not a.open and not b.open and not a.sent and not b.sent then
			if a.due <= b.due then
				step(sim, life, "cur")
			else
				step(sim, life, "knot")
			end
			return
		end
		if a then
			step(sim, life, "cur")
		end
		if b then
			step(sim, life, "knot")
		end
	end
	function api.had(life: any, id: string): boolean
		for _, d in state(life).done do
			if d.id == id then
				return true
			end
		end
		return false
	end

	-- ── an answer moves it on ──
	function api.afterChoice(sim: any, life: any, event: any, choice: any)
		local m = event and meta[event.id]
		if not m or not life.alive then
			return
		end
		local st = state(life)
		for _, slot in { "cur", "knot" } do
			local cur = st[slot]
			if cur and cur.id == m.story and cur.i == m.beat then
				local s = api.byId[m.story]
				note(life, s)
				local e = nil
				for i, c in event.choices do
					if c == choice then
						e = m.ends[i]
					end
				end
				if s.beats[cur.i].last or e then
					table.insert(st.done, { id = s.id, e = e, age = life.age })
					st[slot] = nil
					if slot == "knot" then
						st.knotDone = life.age
					else
						st.rest = life.age + MS.REST
					end
					return
				end
				cur.i += 1
				cur.open, cur.sent = nil, nil
				local nxt = s.beats[cur.i]
				cur.due = math.max(life.age + 1, nxt.age or 0)
				return
			end
		end
	end

	-- ── in the city: who is standing where, and what an answer does ──
	local function openBeat(life: any): (any?, any?, any?, string?)
		local st = life.ms
		for _, slot in { "cur", "knot" } do
			local cur = st and st[slot]
			local s, b = beatOf(cur)
			if s and b and b.at and cur.open and life.age >= cur.due then
				return s, b, cur, slot
			end
		end
		return nil, nil, nil, nil
	end
	api.openBeat = openBeat
	function api.want(sim: any, life: any): any?
		local s, b = openBeat(life)
		if not s then
			return nil
		end
		local id = cardOf(sim, life, s, b)
		local ev = sim.eventsById[id]
		if not ev or life.battle or life.pending == id then
			return nil
		end
		local name, kind, rel = api.who(sim, life, s, b.who)
		local list = {}
		for i, c in ev.choices do
			if c.requires == nil or (Conditions.check(c.requires, life, sim.pack)) then
				table.insert(list, { i = i, label = sim:render(life, c.label), go = c.go == true or nil })
			end
		end
		return {
			key = "main:" .. id, name = name, kind = kind, seed = if rel then "rel" .. tostring(rel.id) else "ms" .. s.id .. tostring(b.who or "host"),
			open = sim:render(life, b.open or "Have you got a minute?"), a = "Talk", place = b.at,
			text = sim:render(life, ev.text), choices = list, main = { title = s.title, goal = sim:render(life, s.goal) },
		}
	end
	-- the same card, answered on the spot. go: it's a Gate, and the server takes you in
	function api.answer(sim: any, life: any, id: string, n: number, report: any): (string?, any?)
		local s, b = openBeat(life)
		if not s or cardOf(sim, life, s, b) ~= id or life.battle or life.battleWith or life.run or life.duel then
			return nil, nil
		end
		local ev = sim.eventsById[id]
		local c = ev and ev.choices[n]
		if not c then
			return nil, nil
		end
		for i = #life.scheduled, 1, -1 do
			if life.scheduled[i].event == id then
				table.remove(life.scheduled, i)
			end
		end
		local at = table.find(life.queue, id)
		if at then
			table.remove(life.queue, at)
		end
		if c.go then
			return nil, { go = id, index = n }
		end
		-- (a card already waiting in the life steps aside, and is the next one after)
		local held = life.pending
		life.pending = id
		local rep, why = sim:choose(life, n)
		if held then
			if life.pending == nil then
				life.pending = held
			elseif life.pending ~= held then
				table.insert(life.queue, 1, held)
			end
		end
		if not rep then
			if life.pending == id then
				life.pending = held
			end
			return tostring(why), nil
		end
		if report then
			for _, e in rep.entries do
				table.insert(report.entries, e)
			end
		end
		return if c.result and type(c.result.log) == "string" then sim:render(life, c.result.log) else nil, nil
	end

	-- ── inside its Gate ── (server/HunterLive/Dungeon: on the way in, and when it's over)
	-- what you did is said first; and where it helps, blows hurt a little less and Mana comes back a
	-- little faster, through the same small cap as everything from the life (Power LIFE_EDGE)
	local inGate: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	api.HELP = { guardPts = 0.04, mana = 0.05 }
	function api.enter(sim: any, life: any, gate: string): any?
		for _, slot in { "cur", "knot" } do
			local s, b = beatOf(life.ms and life.ms[slot])
			if s and b and b.gate == gate then
				local line, help = api.because(sim, life, s, b)
				inGate[life] = help or nil
				return line and { who = "Because", line = sim:render(life, line), tone = if help then "good" else "info" } or nil
			end
		end
		return nil
	end
	-- the blade in a teammate's hand, in any Gate of yours: you were paid not to notice the bad ones
	-- (one snaps, the next time you go in with somebody, once), or you put an end to them (theirs is
	-- lent, and holds). -> "snap" | "lent", what they say, why
	api.BLADE = { snap = 0.6, lent = 1.12 }
	function api.blade(life: any): (string?, string?, string?)
		local st = life.ms
		if type(st) ~= "table" then
			return nil, nil, nil
		end
		local ended = nil
		for _, d in st.done do
			if d.id == "fake" then
				ended = d
			end
		end
		local share = st.at and st.at.fake_share
		if share and not st.snapped and (ended == nil or ended.e == "bird") then
			st.snapped = life.age
			return "snap", "My sword! It's just come off in my hand. It was new. It's got a little gold bird on it.", "You took money to keep quiet about those, at " .. MS.years(share) .. "."
		end
		if ended and ended.e ~= "bird" then
			local first = st.lent == nil
			st.lent = st.lent or life.age
			return "lent", if first then "It's an ugly one, isn't it? It's lent. I've got to bring it back." else nil, if first then "Bad blades stopped being sold when you were " .. MS.years(ended.age) .. "." else nil
		end
		return nil, nil, nil
	end
	-- THE LONG NIGHT's Gate (LifeStory.crewOf): who came says what they're doing about it, and does
	-- it; the empty place is said too. -> lines for the way in, or nil when this isn't that night
	local function nightOf(life: any): any?
		local b = life.battle
		local crew = life.ls and life.ls.crew
		return if b and type(b.eventId) == "string" and string.sub(b.eventId, 1, 9) == "ls_night_" and type(crew) == "table" then crew else nil
	end
	function api.night(life: any): { any }?
		local crew = nightOf(life)
		if not crew then
			return nil
		end
		local lines = {}
		for i, k in crew.key or {} do
			if i <= 2 then
				table.insert(lines, { who = k.name, line = k.says, tone = "good" })
			end
		end
		if crew.gap then
			table.insert(lines, { who = "The empty place", line = crew.gap, tone = "danger" })
		end
		return lines
	end
	function api.leave(life: any)
		inGate[life] = nil
	end
	if pack.lifeLoops and pack.lifeLoops.edge then
		local edge = pack.lifeLoops.edge
		pack.lifeLoops.edge = function(life: any): any?
			local e = edge(life)
			local crew = nightOf(life)
			if not inGate[life] and not crew then
				return e
			end
			local out = table.clone(e or {})
			if crew then
				for _, k in crew.key or {} do
					local stat = if k.help == "mana" then "mana" else "guardPts"
					out[stat] = (tonumber(out[stat]) or 0) + (if stat == "mana" then 0.05 else 0.03)
				end
				return out
			end
			for k, v in api.HELP do
				out[k] = (tonumber(out[k]) or 0) + v
			end
			return out
		end
	end

	-- ── on the screen, and at the end ──
	function api.view(sim: any, life: any): any?
		local st = life.ms
		local s, b, cur = nil, nil, nil
		if st then
			s, b, cur = openBeat(life)
			if not s then
				cur = st.cur or st.knot
				s, b = beatOf(cur)
			end
		end
		if not s or not cur or (cur.i == 1 and not cur.open and not cur.sent) then
			return nil
		end
		local ok, v = pcall(function()
			local here = b.at ~= nil and cur.open ~= nil
			return {
				title = s.title, goal = sim:render(life, s.goal), against = sim:render(life, s.against), step = cur.i, of = #s.beats,
				place = if here then MS.PLACE[b.at] else nil, at = if here then b.at else nil, who = if here then (api.who(sim, life, s, b.who)) else nil,
			}
		end)
		return if ok then v else nil
	end
	function api.goal(sim: any, life: any): any?
		local s, b, cur = openBeat(life)
		if not s then
			return nil
		end
		-- (the same person in the same place as last time: "again", or it reads as if you'd never been)
		local last = s.beats[cur.i - 1]
		local again = if last and last.at == b.at and last.who == b.who then " again" else ""
		return {
			id = "ms_" .. s.id .. "_" .. b.id, text = string.format("Meet %s at %s%s", (api.who(sim, life, s, b.who)), MS.PLACE[b.at] or "the plaza", again),
			why = s.title .. ". " .. sim:render(life, s.goal) .. ".", progress = (cur.i - 1) / #s.beats, main = true,
		}
	end
	function api.epilogue(sim: any, life: any): { string }
		local out = {}
		for _, d in (life.ms and life.ms.done) or {} do
			local s = api.byId[d.id]
			local line = s and s.told and s.told[d.e]
			if line then
				local ok, t = pcall(function()
					return sim:render(life, line)
				end)
				table.insert(out, if ok then t else line)
			end
		end
		return out
	end

	-- ── the hooks ──
	if story then
		local year = story.year
		story.year = function(sim: any, life: any, report: any, ...)
			year(sim, life, report, ...)
			api.year(sim, life)
		end
		local after = story.afterChoice
		story.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any, ...)
			after(sim, life, event, choice, report, ...)
			api.afterChoice(sim, life, event, choice)
		end
		local fill = story.fillTokens
		story.fillTokens = function(sim: any, life: any, ctx: any, ...)
			fill(sim, life, ctx, ...)
			local e = elder(sim, life)
			ctx.lsElder = if e then e.first else "your family"
			for token, cur in { msWhy = life.ms and life.ms.cur or false, msWhyK = life.ms and life.ms.knot or false } :: any do
				ctx[token] = ""
				local s, b = beatOf(cur or nil)
				local line = s and b and api.because(sim, life, s, b)
				if line then
					ctx[token] = string.gsub(line, "{lsRival}", tostring(ctx.lsRival or "Your rival")) .. " "
				end
			end
			local w = e and MS.WHO[e.kind] or "your family"
			ctx.lsElderWho = w
			ctx.lsElderWhoC = string.upper(string.sub(w, 1, 1)) .. string.sub(w, 2)
		end
		local goal = story.goal
		story.goal = function(sim: any, life: any, ...)
			return api.goal(sim, life) or goal(sim, life, ...)
		end
	end
	if pack.variety then
		local merged = table.clone(pack.variety.TOKENS or {})
		for k, v in MS.TOKENS do
			merged[k] = v
		end
		pack.variety.TOKENS = merged
	end
	if pack.lifeStreet then
		table.insert(pack.lifeStreet.sources, 1, api.want)
		pack.lifeStreet.answers.main = function(sim: any, life: any, id: string, n: number, report: any)
			return api.answer(sim, life, id, n, report)
		end
	end
	return api
end

return MS
