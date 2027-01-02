--[[
	HOW YOU DO IT, AND WHAT IT OPENS (BitLeveling, ORIGINAL GAME CONTENT): pack.ways.

	THREE WAYS (life.wy.heart, nerve, word; -12 .. 12): kind or hard, bold or careful, straight or
	crooked. Only what a player DOES moves them: a choice on a card (way = { heart = 1 }; the older
	cards' in WaysData.CARDS; what a choice remembers, Memory.KINDS, when it says no way itself), and
	what they do in a Gate (api.deed). From 4 (and again from 8) it's who they are: a word on the
	Your life page, a small help in a Gate, cards only they get (Events/Ways_Cards), another price,
	and the last line of the life. No side is better: each gives something and costs something
	(WaysData.ENDS says both).

	DOORS (life.wy.doors): what a choice opened or shut: { n, k, id?, open, name, line, why, age,
	district?, felt?, city? }. Everything that asks "may I?" reads them, and says why:
		job       open: hired whatever your numbers (Sim:careerState). Shut: they ask for Charisma.
		guild     one rank less, and no numbers (Guilds.canApply); shut: one rank more
		shop      a tenth off, and you may pay later (Sim:priceFor, Sim:buyGear); shut: a bit dearer
		district  the same, only in that district
		person    they come to your Gates (Memory.atGate, the long night); shut: they don't
		exam      read again sooner (HunterWorld: re-assessment); shut: more is asked
		heirloom  a weapon out of the family's wardrobe, once you have a licence
	A SHUT DOOR IS NEVER THE END: there's always a dearer or a longer way, and after SOFTEN years
	it's forgotten. Within two years of opening or shutting, the life says so (api.year: the door
	is "felt"), with its reason: "Because you ...".

	BEFORE YOU PRESS: api.weight(result) says what KIND of thing a choice may do ("Somebody will
	remember this"), worked out from the result, never written by hand (Engine/Report.stakesOf).

	Everything here is plain data, saved with the life; a life from before it starts with nothing.
	tests/life_choice_check.luau.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local Conditions = require(Engine:WaitForChild("Conditions"))
local Crafting = require(script.Parent:WaitForChild("Crafting"))
local D = require(script.Parent:WaitForChild("WaysData"))

local Ways = {}

Ways.ORDER = { "heart", "nerve", "word" }
Ways.MAX = 12
Ways.AT = 4 -- from here it's who you are
Ways.DEEP = 8
Ways.CAP = 14 -- doors kept
Ways.SOFTEN = 8 -- years a shut door stays shut
Ways.OFF, Ways.MORE = 0.1, 0.08 -- a friendly shop, and one that isn't
Ways.KINDS = { job = 1, guild = 1, person = 1, district = 1, shop = 1, exam = 1, heirloom = 1 }
-- what a memory says about whoever made it (a choice that names its own way says it better)
local OF_MEMORY = { saved = { heart = 1, nerve = 1 }, kind = { heart = 1 }, left = { heart = -1, nerve = -1 }, passed = { nerve = -1 }, grudge = { heart = -1 } }
-- what's done in a Gate (server/HunterLive/Dungeon), each once a year
Ways.DEEDS = {
	helped = { heart = 1 }, -- you helped someone up
	left = { heart = -1, nerve = -1 }, -- you walked out while they were still in there
	paid = { word = 1 }, -- you paid what you owed
	alone = { nerve = 1 }, -- you cleared one by yourself
}
local LETTER = { h = "heart", n = "nerve", w = "word" }

local function parse(s: string?): any?
	if not s or s == "" then
		return nil
	end
	local out: any = {}
	for key, n in string.gmatch(s, "([hnw])(%-?%d+)") do
		out[LETTER[key]] = tonumber(n)
	end
	return out
end
Ways.parse = parse

function Ways.state(life: any): any
	local w = life.wy
	if type(w) ~= "table" then
		w = { v = 1, n = 0, heart = 0, nerve = 0, word = 0, doors = {}, year = {} }
		life.wy = w
	end
	return w
end
-- which end of a way a life has come to: 1, -1 or 0 (deep: a long way along)
function Ways.side(life: any, way: string): (number, boolean)
	local v = (type(life.wy) == "table" and life.wy[way]) or 0
	return if v >= Ways.AT then 1 elseif v <= -Ways.AT then -1 else 0, math.abs(v) >= Ways.DEEP
end
-- the newest door that fits, or nil
function Ways.door(life: any, k: string, q: any?): any?
	local doors = type(life.wy) == "table" and life.wy.doors or {}
	for i = #doors, 1, -1 do
		local d = doors[i]
		if d.k == k and (q == nil or ((q.id == nil or d.id == q.id) and (q.role == nil or d.role == q.role) and (q.district == nil or d.district == q.district) and (q.open == nil or d.open == q.open))) then
			return d
		end
	end
	return nil
end

function Ways.install(pack: any): any
	local api: any = { ORDER = Ways.ORDER, ENDS = D.ENDS, DEEDS = Ways.DEEDS, side = Ways.side, door = Ways.door, state = Ways.state, AT = Ways.AT }
	pack.ways = api
	local byId: { [string]: any } = {}
	for _, e in pack.events or {} do
		byId[e.id] = e
	end

	-- the older cards say which way they lean too (one place to read: the result itself)
	local missing = {}
	for id, rows in D.CARDS do
		local e = byId[id]
		if not e then
			table.insert(missing, id)
			continue
		end
		for i, row in rows do
			local c = e.choices and e.choices[i]
			if c and row then
				for _, key in { "result", "win", "lose" } do
					if type(c[key]) == "table" and not (key == "lose" and row[2]) then
						local r = table.clone(c[key])
						r.way = r.way or parse(row[1])
						r.door = r.door or row[2]
						c[key] = r
					end
				end
			elseif not c then
				table.insert(missing, id .. " " .. i)
			end
		end
	end
	api.missing = missing
	-- (a card may write its way short, "h1 w-1", as the main stories do. As words it counted for nothing)
	for _, e in pack.events or {} do
		for _, c in e.choices or {} do
			for _, key in { "result", "win", "lose" } do
				local r = c[key]
				if type(r) == "table" and type(r.way) == "string" then
					r = table.clone(r)
					r.way = parse(r.way)
					c[key] = r
				end
			end
		end
	end

	-- ── moving ──
	local function wayOf(result: any): any?
		if type(result.way) == "table" then
			return result.way
		end
		if type(result.remember) == "table" and OF_MEMORY[result.remember.k] then
			return OF_MEMORY[result.remember.k]
		end
		-- (nothing says so, and still it shows: how it left somebody, and what it cost at home. Half
		-- a step each, so it's years of small things that make a name, never one card)
		local bond, loop = 0, if type(result.loop) == "table" then result.loop else {}
		if type(result.person) == "table" then
			bond += tonumber(result.person.bond) or 0
		end
		if type(result.relationBond) == "table" then
			bond += tonumber(result.relationBond.amount) or 0
		end
		local heart = if bond >= 6 or (loop.home or 0) >= 6 then 0.5 elseif bond <= -5 or (loop.home or 0) <= -6 then -0.5 else nil
		local word = if (loop.trouble or 0) >= 6 then -0.5 elseif (loop.trouble or 0) <= -6 then 0.5 else nil
		return if heart or word then { heart = heart, word = word } else nil
	end
	api.wayOf = wayOf
	-- returns the word a life has just come to ("Kind"), if it has
	function api.lean(life: any, fx: any): string?
		local w = Ways.state(life)
		local word = nil
		for _, way in Ways.ORDER do
			local n = fx[way]
			if type(n) == "number" and n ~= 0 then
				local before = Ways.side(life, way)
				w[way] = math.clamp((w[way] or 0) + n, -Ways.MAX, Ways.MAX)
				local after = Ways.side(life, way)
				if after ~= before and after ~= 0 then
					word = D.ENDS[way][after].word
				end
			end
		end
		return word
	end
	-- something done in a Gate or the city: each kind counts once a year
	function api.deed(life: any, key: string): string?
		local fx = Ways.DEEDS[key]
		if not fx or not life or not life.alive or (life.age or 0) < 13 then
			return nil
		end
		local w = Ways.state(life)
		w.year = w.year or {}
		if w.year[key] == life.age then
			return nil
		end
		w.year[key] = life.age
		w.tell = api.lean(life, fx) or w.tell
		return w.tell
	end

	-- ── doors ──
	local function words(sim: any, life: any, text: string): string
		local ok, out = pcall(function()
			-- (it's told years after its card, on its own: Mum is Mum here, not Chaewon)
			return sim:render(life, (string.gsub(text, "{lsKin}", "{lsKinC}")))
		end)
		return if ok then out else text
	end
	function api.open(sim: any, life: any, spec: any): any?
		if type(spec) ~= "table" or not Ways.KINDS[spec.k] then
			return nil
		end
		local w = Ways.state(life)
		local d: any = {
			k = spec.k, id = spec.id, role = spec.role, open = spec.shut ~= true, age = life.age,
			name = words(sim, life, spec.name), line = words(sim, life, spec.line), why = words(sim, life, spec.why),
			district = if spec.k == "district" then life.district else nil,
		}
		-- (the same door the other way round: the newer one is the one that counts)
		for i = #w.doors, 1, -1 do
			local o = w.doors[i]
			if o.k == d.k and o.id == d.id and o.role == d.role and (d.k ~= "person" or d.role or o.name == d.name) and o.district == d.district and (o.open ~= d.open or d.k ~= "shop") then
				table.remove(w.doors, i)
			end
		end
		w.n += 1
		d.n = w.n
		table.insert(w.doors, d)
		while #w.doors > Ways.CAP do
			table.remove(w.doors, 1)
		end
		-- (a person is remembered: they come to a Gate, or don't, for the same reason)
		if d.k == "person" and pack.memory then
			local x = pack.memory.add(sim, life, { k = if d.open then "kind" else "grudge", who = d.role or d.name, what = "who knows you well", where = "home", by = "door" })
			x.why = d.why
			d.mem = x.n
		end
		return d
	end
	function api.because(d: any): string
		return "Because " .. d.why .. "."
	end

	-- ── what they do ──
	-- a job: ok, why (nil: nothing to say about it)
	function api.job(sim: any, life: any, id: string, def: any): (boolean?, string?)
		local d = Ways.door(life, "job", { id = id })
		local crooked = Ways.side(life, "word") < 0 and (id == "police" or id == "assoc_staff" or id == "assoc_surveillance")
		if d and d.open then
			-- (they'd have you whatever your numbers; what the work itself needs still counts)
			local req = def.requires and table.clone(def.requires) or nil
			if req then
				req.min = nil
			end
			local ok, why = Conditions.check(req, life, pack, { noChance = true })
			return ok, if ok then api.because(d) else why
		elseif (d and not d.open) or (crooked and not d) then
			local need = math.min(60, 24 + math.floor((life.age or 20) / 5))
			if (life.stats.charisma or 0) < need then
				return false, string.format("%s Charisma %d would talk them round.", if d then api.because(d) else "They've heard about you.", need)
			end
		end
		return nil, nil
	end
	-- a guild: how many ranks more (or less) it asks, whether it still asks for numbers, and why
	function api.guild(life: any): (number, boolean, string?)
		local d = Ways.door(life, "guild")
		if not d then
			return 0, true, nil
		end
		return if d.open then -1 else 1, not d.open, api.because(d)
	end
	-- prices: what comes off (below 0: what goes on), and why
	function api.off(life: any, what: string?): (number, string?)
		local n, why = 0, nil
		local shop = Ways.door(life, "shop")
		if shop then
			n += if shop.open then Ways.OFF else -Ways.MORE
			why = shop
		end
		local here = Ways.door(life, "district", { district = life.district })
		if here then
			n += if here.open then Ways.OFF * 0.6 else -Ways.MORE
			why = why or here
		end
		if what == "weapon" and Ways.side(life, "word") < 0 then
			n += 0.08
			if not why then
				return n, "You know a man who knows a man."
			end
		end
		return math.clamp(n, -0.12, 0.2), why and api.because(why) or nil
	end
	-- pay later: how much a shop would let this life owe (0: cash only)
	function api.slate(life: any): (number, string?)
		local L = life.loops
		local shop = Ways.door(life, "shop")
		local s = Ways.side(life, "word")
		if type(L) ~= "table" or (L.debt or 0) > 0 or (life.age or 0) < 18 or s < 0 or (shop and not shop.open) then
			return 0, nil
		end
		if s > 0 then
			return math.max(1, math.floor((L.unit or 6) * 1.5)), "Your word's good here."
		elseif shop then
			return math.max(1, math.floor(L.unit or 6)), api.because(shop)
		end
		return 0, nil
	end
	-- being read again: how much of the usual is asked, and how likely the call is
	function api.exam(life: any): (number, number, any?)
		local d = Ways.door(life, "exam")
		if not d then
			return 1, 1, nil
		end
		return if d.open then 0.7 else 1.25, if d.open then 2.5 else 1, d
	end
	-- a small help in a Gate, from who you are (Power.merged keeps every key under its cap)
	function api.edge(life: any): any
		local out: any = {}
		local h, n = Ways.side(life, "heart"), Ways.side(life, "nerve")
		if h > 0 then
			out.heal = 0.05
		elseif h < 0 then
			out.fortune = 0.04
		end
		if n > 0 then
			out.mana = 0.05
		elseif n < 0 then
			out.guardPts = 0.03
		end
		return out
	end

	-- ── before you press: what kind of thing this may do ──
	function api.weight(result: any): string?
		if type(result) ~= "table" then
			return nil
		end
		if type(result.door) == "table" then
			return if result.door.k == "person" then "Somebody will remember this" elseif result.door.shut then "This may close a door" else "This may open a door"
		end
		if type(result.remember) == "table" or type(result.person) == "table" and result.person.bond ~= nil and math.abs(result.person.bond) >= 8 then
			return "Somebody will remember this"
		end
		if type(result.mark) == "table" then
			return "The city will remember this"
		end
		if type(result.way) == "table" then
			for _, n in result.way do
				if math.abs(n) >= 2 then
					return "People will hear how you did this"
				end
			end
		end
		return nil
	end

	local function tellWord(sim: any, life: any, report: any, word: string)
		for _, way in Ways.ORDER do
			for _, side in { 1, -1 } do
				local e = D.ENDS[way][side]
				if e.word == word and Ways.side(life, way) == side then
					sim:push(life, report, { kind = "log", thread = "you", text = string.format("%s, they call you now. %s %s", word, e.line, e.gives) })
				end
			end
		end
	end

	-- ── after a choice ──
	function api.applyResult(sim: any, life: any, _event: any, result: any, report: any)
		if type(result) ~= "table" or not life.alive then
			return
		end
		local way = wayOf(result)
		local word = way and api.lean(life, way)
		if word and report then
			tellWord(sim, life, report, word)
		end
		if result.mark and pack.marks then
			pack.marks.add(sim, life, result.mark)
		end
		if result.door then
			api.open(sim, life, result.door)
		end
	end

	-- ── once a year: what a door means is felt, and what's old is let go ──
	local function wardrobe(sim: any, life: any, d: any): any?
		local C = Crafting
		local rank = tonumber(table.find({ "e", "d", "c", "b", "a", "s" }, string.match(tostring(life.form), "^hunter_(%a)$") or "")) or 0
		if d.given or rank < 1 or not life.flags.licensed then
			return nil
		end
		local id = C.weaponFor(life, rank)
		local extra = {}
		if id and sim:giveGear(life, id, extra) then
			d.given = id
			return pack.gear[id]
		end
		return nil
	end
	function api.year(sim: any, life: any, report: any)
		local w = life.wy
		if type(w) ~= "table" or not life.alive then
			return
		end
		local function say(text: string, tone: string?)
			if report then
				sim:push(life, report, { kind = "log", thread = "people", tone = tone, text = text })
			end
		end
		for i = #w.doors, 1, -1 do
			local d = w.doors[i]
			if not d.open and life.age - d.age >= Ways.SOFTEN then
				table.remove(w.doors, i)
				say(d.name .. ": they've let it go. It's been years.")
			end
		end
		if w.tell and report then
			tellWord(sim, life, report, w.tell)
			w.tell = nil
		end
		-- (one a year, the oldest first: news about you, not a list)
		for _, d in w.doors do
			if d.k == "heirloom" and not d.given then
				local got = wardrobe(sim, life, d)
				if got then
					d.felt = life.age
					say(string.format("%s %s It's %s. It's yours now.", d.line, api.because(d), got.name))
					return
				end
			elseif not d.felt and life.age > d.age then
				d.felt = life.age
				-- ("Dad comes when you ask", not "Dad: Dad comes when you ask")
				local own = string.sub(d.line, 1, #d.name) == d.name
				say(string.format("%s%s %s", if own then "" else d.name .. ": ", d.line, api.because(d)))
				return
			end
		end
	end

	-- ── who's offered what: a card only this kind of person gets ──
	-- (Ways_Cards: when.way = { heart = 4 }; Engine/Conditions reads it through api.fits)
	function api.fits(life: any, want: any): boolean
		for way, n in want do
			local v = (type(life.wy) == "table" and life.wy[way]) or 0
			if (n > 0 and v < n) or (n < 0 and v > n) then
				return false
			end
		end
		return true
	end
	local OWN = {}
	for _, e in pack.events or {} do
		if string.sub(e.id, 1, 3) == "wy_" then
			table.insert(OWN, e)
		end
	end
	table.sort(OWN, function(a, b)
		return a.id < b.id
	end)
	api.CARDS = OWN
	api.EVERY = 3
	function api.offer(sim: any, life: any): boolean
		local w = Ways.state(life)
		if life.age < 16 or life.age - (w.offerAge or -9) < api.EVERY then
			return false
		end
		local st = w
		st.rng = st.rng or Rng.seed((#tostring(life.id) * 977 + (life.year or 0) * 13 + life.age) * 31 + 7)
		local ids, ws = {}, {}
		for _, e in OWN do
			if not (life.history and life.history[e.id]) and Conditions.check(e.when, life, pack, { noChance = true }) then
				table.insert(ids, e.id)
				-- (one of the last three lives' isn't asked again: nobody asks, this time)
				local ago = pack.variety and pack.variety.metIn and pack.variety.metIn(life, e.id)
				table.insert(ws, if ago and ago <= 3 then 0 elseif ago then 0.2 else 1)
			end
		end
		local id = ids[Rng.weighted(st, ws) or 0]
		if not id then
			return false
		end
		w.offerAge = life.age
		table.insert(life.scheduled, { event = id, age = life.age })
		return true
	end

	-- ── the page, and the end ──
	function api.view(life: any): (any, any)
		local w = life.wy
		if type(w) ~= "table" then
			return nil, nil
		end
		local ways = {}
		for _, way in Ways.ORDER do
			local side, deep = Ways.side(life, way)
			if side ~= 0 then
				local e = D.ENDS[way][side]
				table.insert(ways, { key = way, word = e.word, line = if deep then e.deep else e.line, gives = e.gives, costs = e.costs })
			end
		end
		local doors = {}
		for i = #w.doors, math.max(1, #w.doors - 7), -1 do
			local d = w.doors[i]
			table.insert(doors, { kind = d.k, open = d.open, name = d.name, line = d.line, why = api.because(d), age = d.age })
		end
		return if #ways > 0 then ways else nil, if #doors > 0 then doors else nil
	end
	function api.ending(life: any): string?
		local w = life.wy
		if type(w) ~= "table" then
			return nil
		end
		local best = {}
		for _, way in Ways.ORDER do
			local side = Ways.side(life, way)
			if side ~= 0 then
				table.insert(best, { way = way, n = math.abs(w[way]), key = way .. (if side > 0 then "+" else "-") })
			end
		end
		table.sort(best, function(a, b)
			if a.n ~= b.n then
				return a.n > b.n
			end
			return a.way < b.way
		end)
		local two = {}
		for i = 1, math.min(2, #best) do
			table.insert(two, best[i])
		end
		table.sort(two, function(a, b)
			return a.way < b.way
		end)
		local key = ""
		for _, x in two do
			key ..= x.key
		end
		return D.LAST[key]
	end
	-- ── into the life ──
	local loops = pack.lifeLoops
	if loops and loops.edge then
		local edge = loops.edge
		loops.edge = function(life: any): any?
			local out = table.clone(edge(life) or {})
			for k, v in api.edge(life) do
				out[k] = (out[k] or 0) + v
			end
			return out
		end
	end
	if loops and loops.view then
		local view = loops.view
		loops.view = function(sim: any, life: any): any?
			local v = view(sim, life)
			if v then
				v.ways, v.doors = api.view(life)
			end
			return v
		end
	end
	local story = pack.story
	if story then
		local year, epilogue = story.year, story.epilogue
		story.year = function(sim: any, life: any, report: any)
			if year then
				year(sim, life, report)
			end
			if life.alive then
				api.year(sim, life, report)
				api.offer(sim, life)
			end
		end
		story.epilogue = function(sim: any, life: any): { string }
			local out = if epilogue then epilogue(sim, life) or {} else {}
			local line = api.ending(life)
			if line then
				table.insert(out, 1, line)
			end
			return out
		end
	end
	local ws = pack.worldStory
	if ws and ws.afterChoice then
		local after = ws.afterChoice
		ws.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any)
			local result = choice and choice.result
			if choice and (choice.win or choice.lose) then
				local won = report and report.clash and report.clash.won
				result = if won == true then choice.win elseif won == false then choice.lose else nil
			end
			-- (before the rest: a name on a card about someone is still theirs)
			if result then
				api.applyResult(sim, life, event, result, if type(report) == "table" and type(report.entries) == "table" then report else nil)
			end
			after(sim, life, event, choice, report)
		end
	end
	return api
end

return Ways
