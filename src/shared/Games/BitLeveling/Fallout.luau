--[[
	WHAT YOUR CHOICES DO (BitLeveling, ORIGINAL GAME CONTENT): pack.fallout. A Gate you say no to
	doesn't wait for you. Somebody else clears it and it costs them something, or nobody does, and it
	breaks in a street with people in it.

		BEFORE   every Gate you could take says in one line what is at stake: how many people live
		         there, how long it holds, who of yours is near it ({gStake}); and what's likely if you
		         don't go ({gSkip}). Both come from the same numbers that decide it afterwards
		THE NO   api.afterGate (Engine/HunterWorld.afterChoice): the Gate is decided again without you.
		         Somebody you know is near and nobody has gone: one last card first (hw_call_<L>)
		THE DAY  a break has people in it with names (fo_now_...), shakes the city, is on the news
		LATER    fo_... cards bring it back by name, the bad and the good, one in two years at most, and
		         each says why it came ({foWhy})
		STREETS  a city is calm, uneasy or in chaos (api.order): prices, curfew, school; it calms down
		         by itself, and faster when you clear Gates
		DAYS     what that does to everybody's days, at any age from five (fo_d_..., api.days): a class
		         with eleven children in it, a curfew, somebody of yours who goes away till it's over

	FAIR: nothing here is ever about a Gate more than one rank over yours, one you never answered, a
	life under sixteen, or a player who sleeps or is away. Who went in within two years is let off
	lightly: others cover for them, and nobody they know dies.

		GIVEN UP a third Gate you let break in one district, and its streets are fenced off (said before,
		         on the News and on the card). Gates cleared there open them again (api.given)

	life.fo = { n, list = { thread }, by = { [event id] = thread n }, now, streets = { [district] =
	{ u, why } }, alive, lost, hurt, went = { ages }, streak, at, fell = { [district] = how many },
	given = { n, place, district, age, left }, back = { place, age } }: plain data, saved with the life.
	A thread: { n, k = let | left | ran | there | came | others | called, place, city, district, rank,
	age, day, dead, hurt, who = { f, l, w }, near = { id, name, who, fate }, soft, used, mood }.
	Its dice are its own (seeded by the life and the Gate): the life's own fall as they always did.
	The words and numbers are FalloutData, the cards Events/Fallout_*. tests/fallout_check.luau.
]]

local Engine = script.Parent.Parent.Parent:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local HW = require(Engine:WaitForChild("HunterWorld")) :: any
local Memory = require(script.Parent:WaitForChild("Memory"))
local D = require(script.Parent:WaitForChild("FalloutData")) :: any

local F = {}
F.CAP = 26
F.GAP = 2 -- (years between two cards that bring something back)
F.EACH = 2 -- (and one deed comes back this often, no more)
F.PATIENCE = 5 -- (years a card may stand in line in a full life before it's let go)
F.ADULT = 16 -- (before this nobody is asked to go, so nobody is asked why they didn't)
F.TOKENS = {
	foPlace = 1, foPlaceC = 1, foGate = 1, foGateC = 1, foAgo = 1, foWho = 1, foF = 1, foWhat = 1, foToll = 1, foNth = 1, foDay = 1, foHurt = 1, foHurtP = 1, foDead = 1, foDeadC = 1,
	foNear = 1, foNearC = 1, foNearF = 1, foTeam = 1, foTeamC = 1, foWhy = 1, foWhyS = 1, foCity = 1, foCall = 1, foYears = 1, foMany = 1,
}

local LETTERS = { "E", "D", "C", "B", "A", "S" }
local LATER: { [string]: boolean } = {}
for _, m in D.LATER do
	LATER[m.id] = true
end

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end
-- (stirred: "near12" and "gate12" are always the same step apart, and seeds a step apart roll alike. Who
-- was near a Gate and whether somebody else cleared it were one roll that way: the last call never came)
local function dice(life: any, salt: string): any
	local h = hash(tostring(life.id) .. ":" .. tostring(life.bornYear) .. ":" .. salt)
	for _ = 1, 3 do
		h = bit32.bxor(h, bit32.rshift(h, 15)) * 48271 % 2147483647
	end
	local st = { rng = Rng.seed(h) }
	Rng.next(st)
	return st
end
local function capital(s: string): string
	return (string.gsub(s, "^%l", string.upper))
end
local function comma(n: number): string
	local s = tostring(math.floor(n))
	local out = string.gsub(string.reverse(s), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(out), "^,", ""))
end
local function num(n: number): string
	return D.NUM[n] or comma(n)
end
local function nth(n: number): string
	return D.NTH[n] or (tostring(n) .. "th")
end
local function fill(line: string, t: any): string
	return (string.gsub(line, "{(%w+)}", function(k: string): string
		return if t[k] ~= nil then tostring(t[k]) else "{" .. k .. "}"
	end))
end

-- what people call the place afterwards: "a market street in Dadar" is Dadar, "a covered passage in
-- the old town" is the covered passage in the old town. And the Gate: the Dadar Gate
function F.short(place: any): string
	if type(place) ~= "string" or place == "" then
		return "the end of the street"
	end
	place = string.match(place, "^([^,]+)") or place
	local tail = nil
	for _, word in { " in ", " at ", " off ", " behind ", " by ", " outside ", " on ", " toward ", " towards ", " to ", " near ", " under ", " below ", " along " } do
		local from = 1
		while true do
			local a, b = string.find(place, word, from, true)
			if not a then
				break
			end
			local rest = string.sub(place, b + 1)
			if tail == nil or #rest < #tail then
				tail = rest
			end
			from = b
		end
	end
	local last = tail and string.match(tail, "(%S+)$")
	if tail and last and string.find(last, "^%u") and not string.find(last, "Gate", 1, true) and not string.find(tail, "^an? ") then
		return tail
	end
	return (string.gsub(string.gsub(place, "^an? ", "the "), "^(%l%S* %l)", function(s: string): string
		return if string.sub(s, 1, 4) == "the " then s else "the " .. s
	end))
end
function F.gateName(short: string): string
	local name = string.gsub(short, "^the ", "")
	local last = string.match(name, "(%S+)$") or ""
	if string.find(name, "^%u") and (string.find(last, "^%u") or string.find(last, "-", 1, true)) and not string.find(name, "'s ", 1, true) and not string.find(name, "Gate", 1, true) then
		return "the " .. name .. " Gate"
	end
	return "the Gate at " .. short
end

function F.state(life: any): any
	local st = life.fo
	if type(st) ~= "table" then
		st = { v = 1, n = 0, list = {}, by = {}, streets = {}, alive = 0, lost = 0, hurt = 0, went = {}, streak = 0, at = -9 }
		life.fo = st
	end
	return st
end
function F.byN(life: any, n: any): any
	for _, th in (type(life.fo) == "table" and life.fo.list) or {} do
		if th.n == n then
			return th
		end
	end
	return nil
end

function F.install(pack: any): any
	local api: any = { state = F.state, byN = F.byN, short = F.short, gateName = F.gateName, D = D, TOKENS = F.TOKENS, GAP = F.GAP, CAP = F.CAP, EACH = F.EACH }
	pack.fallout = api
	local state = F.state

	local function hard(life: any): any
		return D.DIFF[life.difficulty or "normal"] or D.DIFF.normal
	end
	local function relOf(life: any, id: any): any
		for _, rel in life.relations or {} do
			if rel.id == id then
				return rel
			end
		end
		return nil
	end
	-- a grown-up with a name from where this happened, and one thing about them
	local function stranger(life: any, d: any, country: string?, kid: boolean?): any
		local names = pack.names or {}
		names = (names.byCountry and country and names.byCountry[country]) or names
		local taken: { [string]: boolean } = { [life.first or ""] = true }
		for _, rel in life.relations or {} do
			taken[rel.first] = true
		end
		local usedWhat: { [string]: boolean } = {}
		for _, th in state(life).list do
			if th.who then
				taken[th.who.f] = true
				usedWhat[th.who.w or ""] = true
			end
		end
		local function pick(list: { string }, used: { [string]: boolean }): string
			local got = Rng.pick(d, list)
			for _ = 1, 12 do
				if not used[got] then
					break
				end
				got = Rng.pick(d, list)
			end
			return got
		end
		return { f = pick(names.first or { "Sam" }, taken), l = Rng.pick(d, names.last or { "Lee" }), w = pick(if kid then D.KID else D.WHAT, usedWhat), kid = kid or nil }
	end
	api.stranger = stranger

	-- ── who of yours is near it ──
	-- where somebody is when a Gate opens, and whether they're a child. (The one place that knows:
	-- a family with homes and jobs of its own can wrap this and answer better.)
	function api.placeOf(_sim: any, _life: any, rel: any): (string, boolean)
		local age = rel.age or 30
		if age < 6 then
			return "nursery", true
		elseif age < 19 then
			return "school", age < 18
		elseif (rel.rank or 0) > 0 then
			return "hunter", false
		end
		return if age < 66 then "work" else "home", false
	end
	-- "your mother", "your friend Joon", "your sister Mina" (or just the name, when nothing says which)
	function api.called(life: any, rel: any): string
		local kind = rel.kind
		if kind == "mother" or kind == "father" then
			return "your " .. kind
		elseif kind == "friend" then
			return "your friend " .. rel.first
		elseif kind == "grandparent" then
			local word = api.callName(life, rel)
			return if word == "Gran" or word == "Grandpa" then "your " .. string.lower(word) else word
		end
		local names = pack.names or {}
		names = (names.byCountry and life.bornCountry and names.byCountry[life.bornCountry]) or names
		local body = type(rel.look) == "table" and rel.look.body or nil
		local f = body == "feminine" or (body ~= "masculine" and names.f ~= nil and table.find(names.f, rel.first) ~= nil)
		local m = body == "masculine" or (body ~= "feminine" and names.m ~= nil and table.find(names.m, rel.first) ~= nil)
		if kind == "sibling" and f ~= m then
			return "your " .. (if f then "sister " else "brother ") .. rel.first
		elseif kind == "child" and f ~= m then
			return "your " .. (if f then "daughter " else "son ") .. rel.first
		end
		return rel.first
	end
	-- and what you call them when you're talking to them: Mum, Gran, Joon (Family.call)
	function api.callName(life: any, rel: any): string
		local fam = pack.family
		return if fam and fam.isKin(rel) then fam.call(life, rel) else rel.first
	end
	-- who of yours is in that city at all: family first, the closest of them first (Family.there knows
	-- who moved away), then friends, a mentor, and people you know well
	function api.yours(life: any, district: string): { any }
		local list, seen = {}, {}
		-- (who took the six o'clock train is out of reach till it's over: api.days)
		local away = type(life.fo) == "table" and life.fo.away or nil
		if type(away) == "table" and away.id ~= nil then
			seen[away.id] = true
		end
		local fam = pack.family
		for _, rel in if fam then fam.there(life, district) else {} do
			if not rel.fell and rel.userId == nil and not seen[rel.id] then
				table.insert(list, rel)
			end
			seen[rel.id] = true
		end
		for _, rel in life.relations or {} do
			local def = pack.relationKinds[rel.kind]
			local kin = fam ~= nil and fam.isKin(rel)
			local close = rel.kind ~= "rival" and (rel.bond or 0) >= (if rel.kind == "acquaintance" then 45 else 20)
			if rel.alive and rel.userId == nil and not rel.fell and def and close and not kin and not seen[rel.id] and (def.family or district == life.district) then
				table.insert(list, rel)
			end
		end
		return list
	end
	-- somebody close died this year already: once is enough
	function api.mourning(life: any): boolean
		if state(life).close == life.age then
			return true
		end
		for _, rel in life.relations or {} do
			if not rel.alive and type(rel.fy) == "table" and rel.fy.gone == life.age then
				return true
			end
		end
		return false
	end
	-- one person you know near this Gate, or nil. The same Gate always gives the same answer. `out`:
	-- it has broken already (then it's likelier: the whole city's in it)
	function api.near(sim: any, life: any, inc: any, out: boolean?): any?
		if inc.near ~= nil then
			return inc.near or nil
		end
		if not inc.urban or (inc.pop or 0) < 0.3 then
			return nil
		end
		local list = api.yours(life, inc.district or life.district)
		local w = {}
		for _, rel in list do
			local def = pack.relationKinds[rel.kind] or {}
			table.insert(w, math.max(10, rel.bond or 0) * (if def.family then 2.5 else 1))
		end
		local d = dice(life, "near" .. tostring(inc.key or inc.n))
		if #list == 0 or not Rng.chance(d, (if out then 1.9 else 1) * math.min(0.36, 0.1 + 0.045 * #list)) then
			return nil
		end
		local rel = list[Rng.weighted(d, w) or 1]
		local how, minor = api.placeOf(sim, life, rel)
		return { id = rel.id, how = how, minor = minor or nil, name = api.callName(life, rel), who = api.called(life, rel), w = Rng.pick(d, D.FARWORD) }
	end
	function api.nearLine(near: any): string
		return fill(D.NEAR[near.how] or D.NEAR.home, { W = capital(near.who), w = near.w or "two streets away" })
	end

	-- ── the line before you choose ──
	local function people(inc: any): number
		local n = (inc.pop or 0.5) * 4600
		return if n >= 1000 then math.floor(n / 500 + 0.5) * 500 elseif n >= 200 then math.floor(n / 50 + 0.5) * 50 else 0
	end
	api.people = people
	function api.stake(sim: any, life: any, inc: any, near: any): string
		local n = people(inc)
		local S = D.STAKE
		local out = {}
		if near == nil then
			near = api.near(sim, life, inc)
		end
		if inc.out then
			table.insert(out, fill(S.out, { n = comma(math.max(200, n)) }))
		elseif near then
			-- (somebody of yours is there: that says it better than a number, and the card stays short)
			table.insert(out, fill(S.hold, { days = num(math.max(2, math.floor((inc.breakDays or 6) + 0.5))) }))
		else
			table.insert(out, fill(if n >= 1000 then S.many elseif n > 0 then S.some else S.none, { n = comma(n) }))
			table.insert(out, fill(S.hold, { days = num(math.max(2, math.floor((inc.breakDays or 6) + 0.5))) }))
		end
		if near then
			table.insert(out, api.nearLine(near))
		end
		-- (streets that are given up already, or would be after this one)
		if not inc.out and inc.urban and api.fair(sim, life, inc) then
			local g = api.given(life, inc.district)
			if g then
				out[1] = fill(if g.left <= 1 then S.win else S.winning, { place = g.place, n = num(g.left - 1) })
			elseif api.brink(life, inc.district) then
				table.insert(out, S.brink)
			end
		end
		return table.concat(out, " ")
	end

	-- did they go in lately? (then the others cover for them)
	function api.share(life: any): boolean
		for _, age in (type(life.fo) == "table" and life.fo.went) or {} do
			if life.age - age <= 2 then
				return true
			end
		end
		return false
	end
	-- is it theirs to answer for at all?
	function api.fair(sim: any, life: any, inc: any): boolean
		local prank = HW.playerRank(sim, life)
		return prank > 0 and life.flags.licensed == true and (life.age or 0) >= F.ADULT and (inc.readRank or 1) <= prank + 1
	end
	-- how likely it is that somebody else clears it, 0 to 1. `did`: what you did about it
	local HELPS = { held = 0.35, helped = 0.4, reported = 0.4 }
	function api.others(sim: any, life: any, inc: any, did: string?): number
		local r = math.clamp(inc.readRank or 1, 1, 6)
		local cfg = HW.config(pack)
		local _, mode = HW.modeOf(sim, life)
		local def = pack.districts[inc.district or life.district] or {}
		local fail = (1 - D.OTHERS[r]) / math.clamp(HW.capacityFor(cfg, mode, def, 0), 0.6, 1.8) ^ 0.5
		fail *= hard(life).fail * (HELPS[did or ""] or 1)
		if inc.owner and inc.owner ~= "own" and inc.owner ~= "player" then
			fail *= 0.75 -- (a guild that paid for the licence means to use it)
		end
		-- (each one left in a row makes the list of who to ring shorter; going in fills it again)
		fail *= 0.75 + 0.25 * math.min(4, state(life).streak or 0)
		if api.share(life) then
			fail *= 0.55
		end
		return 1 - math.clamp(fail, 0.03, 0.85)
	end
	function api.skip(sim: any, life: any, inc: any): string
		if not api.fair(sim, life, inc) then
			return if HW.playerRank(sim, life) > 0 and life.age >= F.ADULT then D.FAR else D.SKIP[1].line
		end
		local p = api.others(sim, life, inc, nil)
		local line = D.SKIP[#D.SKIP].line
		for _, row in D.SKIP do
			if p >= row.at then
				line = row.line
				break
			end
		end
		return if (state(life).streak or 0) >= 2 then D.SHORT .. " " .. line else line
	end

	-- what of a Gate is kept with its card until it's answered
	local KEEP = {
		"n", "key", "rank", "readRank", "kind", "place", "placeName", "urban", "pop", "district", "city", "country", "env", "monster", "breakDays", "owner", "ownerName",
		"ownerShort", "guild", "dungeon", "theme", "auction", "outcome", "broke", "casualties", "hunterLosses", "raidDay", "responseDay", "foundDay", "year", "day", "tone", "plus",
		"rival", "bigHunt", "odd", "unseen", "vis",
	}
	-- (HunterWorld.queueCard) the card's two lines, and the Gate behind it
	function api.dress(sim: any, life: any, inc: any, slot: any, situation: string)
		local t = slot.tokens
		if situation == "red" or situation == "double" then
			return
		end
		local src: any = {}
		for _, k in KEEP do
			src[k] = inc[k]
		end
		local near = api.near(sim, life, inc, situation == "break")
		src.near = near
		src.held = inc.held ~= nil or nil -- (the news waited for your answer)
		slot.src = src
		t.gStake = api.stake(sim, life, if situation == "break" then { pop = inc.pop, out = true } else inc, near or false)
		t.gSkip = api.skip(sim, life, inc)
		if situation == "call" and near then
			local days = math.max(2, math.floor((inc.breakDays or 6) + 0.5))
			t.foDay = num(math.max(2, days - 1))
			t.foNear, t.foNearC, t.foNearF = near.who, capital(near.who), near.name
			t.foGate = F.gateName(F.short(inc.placeName))
			t.foCall = fill(D.CALL[near.how] or D.CALL.home, { W = capital(near.who), w = near.who, f = near.name })
		end
	end

	-- ── a deed that's kept ──
	local function add(life: any, th: any): any
		local st = state(life)
		st.n += 1
		th.n, th.age, th.used = st.n, life.age, 0
		table.insert(st.list, th)
		if #st.list > F.CAP then
			local drop = 1
			for i, x in st.list do
				if x.used >= F.EACH or x.k == "called" then
					drop = i
					break
				end
			end
			table.remove(st.list, drop)
		end
		return th
	end
	api.add = add
	local function about(life: any, slot: any, k: string): any
		local s = slot.src
		local days = math.clamp(math.floor((s.breakDays or 6) + 0.5), 2, 10)
		return { k = k, place = F.short(s.placeName), city = s.city, district = s.district or life.district, at = s.place, urban = s.urban == true or nil, rank = math.clamp(s.rank or 1, 1, 6), day = days }
	end
	function api.toll(th: any): string
		local dead, hurt = th.dead or 0, th.hurt or 0
		if th.near and th.near.fate == "dead" then
			return if dead <= 1 then "One person died: " .. th.near.who .. "." else capital(num(dead)) .. " people died. One of them was " .. th.near.who .. "."
		end
		if dead <= 0 then
			return if hurt <= 0 then "Nobody was hurt." elseif hurt == 1 then "Nobody died. One person is in hospital." else "Nobody died. " .. capital(num(hurt)) .. " people are in hospital."
		end
		local who = if th.who then th.who.f .. " " .. th.who.l .. ", who " .. th.who.w else nil
		if dead == 1 then
			return "One person died" .. (if who then ": " .. who .. "." else ".")
		end
		return capital(num(dead)) .. " people died." .. (if who then " One of them was " .. who .. "." else "")
	end

	-- ── the streets ──
	function api.level(u: number): number
		return if u >= D.CHAOS then 2 elseif u >= D.UNEASY then 1 else 0
	end
	-- how the life's city is: 0 calm, 1 uneasy, 2 chaos; and the Gate it's because of
	function api.order(life: any, district: string?): (number, any)
		local s = type(life.fo) == "table" and life.fo.streets[district or life.district] or nil
		-- (with a part of it given up, a district is never quite calm)
		local g = api.given(life, district)
		if g and (not s or s.u < D.UNEASY) then
			s = { u = D.UNEASY, why = g.place }
		end
		return if s then api.level(s.u) else 0, s
	end
	function api.orderView(life: any): any
		local n, s = api.order(life)
		local g = api.given(life)
		return {
			level = n, word = D.LEVEL[n], line = if g then api.givenLine(life, g) else D.LEVEL_LINE[n], why = s and s.why and F.gateName(s.why) or nil,
			left = s and math.floor(s.u + 0.5) or 0, given = g and g.place or nil,
		}
	end
	-- STREETS GIVEN UP: the part of a district round one place, after Gate upon Gate that this life let
	-- break there. One at a time in a life. It's the last thing that can happen to a street, so it's said
	-- before: on the News after the one before, and on the card of the one that would do it (api.brink)
	function api.given(life: any, district: string?): any
		local g = type(life.fo) == "table" and life.fo.given or nil
		return if type(g) == "table" and g.district == (district or life.district) then g else nil
	end
	local function fell(life: any, district: string): number
		local st = state(life)
		st.fell = if type(st.fell) == "table" then st.fell else {}
		return st.fell[district] or 0
	end
	function api.brink(life: any, district: string?): boolean
		return state(life).given == nil and fell(life, district or life.district) >= hard(life).give - 1
	end
	local function more(n: number): string
		return capital(num(n)) .. (if n == 1 then " more Gate" else " more Gates")
	end
	function api.givenLine(life: any, g: any, short: boolean?): string
		local def = pack.districts[g.district] or {}
		return fill(if g.district ~= life.district then D.GIVEN.far elseif short then D.GIVEN.left else D.GIVEN.line, { place = g.place, More = more(g.left), city = def.name or "the city" })
	end
	function api.shake(sim: any, life: any, district: string, n: number, why: string?, report: any, tell: boolean?)
		local st = state(life)
		local s = st.streets[district] or { u = 0 }
		local before = api.level(s.u)
		s.u = math.clamp(s.u + n, 0, 100)
		if why and n > 0 then
			s.why = why
		end
		st.streets[district] = if s.u > 0 then s else nil
		local after = api.level(s.u)
		if after ~= before and tell and report and district == life.district then
			local def = pack.districts[district] or {}
			local line = if after > before then D.TURN.up[after] elseif after == 0 then D.TURN.down[1] else D.TURN.down[2]
			sim:push(life, report, { kind = "log", thread = "people", tone = if after > before then "danger" else "good", text = fill(line, { city = def.name or "The city" }) })
		end
	end

	-- ── the Gate, decided without you ──
	local function say(sim: any, life: any, report: any, text: string, tone: string?)
		if report then
			sim:push(life, report, { kind = "log", thread = "people", tone = tone, text = text })
		end
	end
	-- the board and the news say how it really ended (they were written before you answered)
	local function record(sim: any, life: any, slot: any, outcome: string, dead: number)
		local gw = life.gw
		local s = slot.src
		local where = s.district or life.district
		local before, was = HW.severity(s), s.outcome
		s.outcome, s.casualties, s.broke = outcome, dead, string.sub(outcome, 1, 5) == "break"
		slot.inc.outcome, slot.inc.dead, slot.inc.broke = outcome, dead, s.broke
		local stillLost = false
		for _, r in gw.recent or {} do
			if r.n == s.n then
				gw.counts.breaks = math.max(0, gw.counts.breaks + (if s.broke then 1 else 0) - (if r.broke then 1 else 0))
				r.outcome, r.dead, r.broke, r.fo = outcome, dead, s.broke, true
			elseif r.outcome == "zone_lost" and r.district == where then
				stillLost = true
			end
		end
		-- (a city that was going to be lost to this one isn't)
		if was == "zone_lost" and not s.broke and not stillLost and gw.lost then
			gw.lost[where] = nil
		end
		local left = (gw.damage[where] or 0) - before + HW.severity(s)
		gw.damage[where] = if left > 0 then left else nil
		local old = nil
		for _, x in gw.news or {} do
			if x.n ~= nil and x.n == s.n then
				old = x
			end
		end
		if old or s.broke or s.held then
			local text, tone = HW.headline(s, HW.config(pack), nil, life)
			if old then
				old.text, old.tone = text, tone
			else
				HW.addNews(life, "local", text, tone, { n = s.n })
			end
		end
	end
	-- the News says under it what you did, and who it cost (client/UI/HunterBoard)
	local function byline(life: any, s: any, k: string, th: any)
		local who = th and th.who and th.who.f .. " " .. th.who.l or nil
		local line = fill(D.NEWS[k] or D.NEWS.let, { who = who or "Somebody else" })
		if th and (th.dead or 0) > 0 and who and k ~= "came" and k ~= "others" then
			line ..= " " .. fill(D.NEWS.one, { who = if th.near and th.near.fate == "dead" then th.near.who else who .. ", who " .. th.who.w })
		elseif th and who and (th.live or 0) > 0 then
			-- (what you stopped, by place and name)
			local n = if th.live == 1 then "One person is" else capital(num(th.live)) .. " people are"
			local known = who .. ", who " .. th.who.w
			line ..= " " .. fill(if th.live == 1 then D.NEWS.alone else D.NEWS.alive, { n = n, who = known }) .. (if th.live > 1 then " " .. fill(D.NEWS.is, { who = known }) else "")
		end
		local found = false
		for _, x in (life.gw and life.gw.news) or {} do
			if x.n ~= nil and x.n == s.n then
				x.you, found = line, true
			end
		end
		if not found and (th and (th.live or 0) > 0) then
			HW.addNews(life, "local", fill(if s.held then D.NEWS.held else D.NEWS.shut, { Gate = capital(F.gateName(F.short(s.placeName))) }), "good", { n = s.n })
			life.gw.news[#life.gw.news].you = line
		end
	end
	local function front(life: any, id: string, th: any)
		local st = state(life)
		st.by[id] = th and th.n or nil
		for i = #life.queue, 1, -1 do
			if life.queue[i] == id then
				table.remove(life.queue, i)
			end
		end
		table.insert(life.queue, 1, id)
	end
	api.front = front
	local function had(life: any, id: string): boolean
		return life.history ~= nil and life.history[id] ~= nil
	end
	local function headline(life: any, line: string, you: string, tone: string)
		HW.addNews(life, "local", line, tone, {})
		life.gw.news[#life.gw.news].you = you
	end
	-- one more that you let go broke in this district
	local function giveUp(sim: any, life: any, th: any, report: any)
		local st = state(life)
		local n, need = fell(life, th.district) + 1, hard(life).give
		st.fell[th.district] = n
		if st.given ~= nil then
			return -- (one at a time: this one was behind the fence)
		elseif n < need then
			if n == need - 1 then
				say(sim, life, report, fill(D.GIVEN.warn, { place = th.place }), "danger")
			end
			return
		end
		st.given = { n = th.n, place = th.place, district = th.district, age = life.age, left = hard(life).win }
		-- (the whole district is in chaos while it happens; it calms down to uneasy, and no further)
		api.shake(sim, life, th.district, math.max(0, D.GIVEN.shake - (st.streets[th.district] or { u = 0 }).u), th.place, report, true)
		local t = { place = th.place, k = num(n) }
		headline(life, fill(D.GIVEN.news, t), fill(D.GIVEN.you, t), "danger")
		local id = D.GIVE_CARDS.up
		if api.has(id) and not had(life, id) then
			-- (the fence goes up a year later: the day it broke has a card of its own)
			-- (and it goes before a smaller one of ours that was waiting: never two of them in one year)
			for i = #life.scheduled, 1, -1 do
				local old = life.scheduled[i].event
				if type(old) == "string" and LATER[old] then
					local x = F.byN(life, st.by[old])
					if x then
						x.used = math.max(0, (x.used or 1) - 1)
					end
					st.by[old] = nil
					table.remove(life.scheduled, i)
				end
			end
			st.by[id] = th.n
			table.insert(life.scheduled, { event = id, age = life.age + 1 })
		else
			say(sim, life, report, fill(D.GIVEN.news, t), "danger")
		end
	end
	-- a Gate you cleared there: one nearer to taking the fence down. -> the card for the day it's gone
	local function winBack(sim: any, life: any, th: any, report: any): string?
		local st = state(life)
		local at = th.district or life.district
		local g = api.given(life, at)
		if not g then
			local n = fell(life, at)
			st.fell[at] = if n > 1 then n - 1 else nil
			return nil
		end
		g.left -= 1
		if g.left > 0 then
			say(sim, life, report, fill(D.GIVEN.one, { place = g.place, More = more(g.left) }), "good")
			return nil
		end
		st.given, st.back = nil, { place = g.place, age = life.age }
		if type(st.fell) == "table" then
			st.fell[at] = nil
		end
		th.opened, th.shut = g.place, math.max(1, life.age - g.age)
		headline(life, fill(D.GIVEN.won, { place = g.place }), D.GIVEN.wonYou, "good")
		-- (nobody asks about the fence once it's gone)
		for _, list in { life.queue, life.scheduled } do
			for i = #list, 1, -1 do
				local id = if type(list[i]) == "table" then list[i].event else list[i]
				if table.find(D.GIVE_ONLY, id) then
					table.remove(list, i)
					st.by[id] = nil
				end
			end
		end
		local id = D.GIVE_CARDS.back
		if api.has(id) and not had(life, id) then
			return id
		end
		say(sim, life, report, fill(D.GIVEN.won, { place = g.place }), "good")
		api.shake(sim, life, at, -20, nil, report, true)
		return nil
	end
	local function count(d: any, range: any, by: number): number
		return math.floor(Rng.roll(d, range) * by + Rng.next(d))
	end

	-- somebody else went. You hear who, when, and what it cost them
	local function cleared(sim: any, life: any, slot: any, k: string, report: any)
		local s = slot.src
		local d = dice(life, "them" .. tostring(s.n))
		local r = math.clamp(s.readRank or 1, 1, 6)
		local fair = api.fair(sim, life, s)
		record(sim, life, slot, "cleared", 0)
		-- (a friend of yours with a licence, near enough in rank)
		local pal = nil
		if fair and Rng.chance(d, 0.35) then
			for _, rel in life.relations do
				if rel.alive and rel.userId == nil and not rel.fell and rel.kind ~= "rival" and (rel.age or 0) >= 20 and (rel.age or 0) <= 60 and (rel.rank or 0) >= r and (rel.bond or 0) >= 35 then
					pal = rel
					break
				end
			end
		end
		local cost = D.COST[r]
		local roll = Rng.next(d)
		local how = if not fair or pal then nil elseif roll < cost[1] * hard(life).dead then "died" elseif roll < cost[1] + cost[2] then "hurt" else nil
		local th = about(life, slot, "others")
		th.who = if pal then { f = pal.first, l = pal.last, w = "went instead of you" } else stranger(life, d, s.country)
		th.pal = pal and pal.id or nil
		th.cost = how
		th.team = s.ownerName or s.guild or "a team off the roster"
		th.day = math.max(1, math.min(th.day - 1, Rng.int(d, 1, math.max(1, th.day - 1))))
		th.from = k
		local words = { day = num(th.day), who = th.who.f .. (if pal then "" else " " .. th.who.l), team = th.team, Team = capital(th.team) }
		local pool = if how == "died" then D.CLEARED_DIED elseif how == "hurt" then D.CLEARED_HURT else D.CLEARED
		say(sim, life, report, if pal then fill(D.CLEARED_FRIEND, words) else fill(Rng.pick(d, pool), words), if how == "died" then "bad" else nil)
		if pal then
			pal.bond = math.clamp((pal.bond or 50) - 3, 0, 100)
		end
		if fair then
			byline(life, s, "others", th)
		end
		if fair and (how or pal or Rng.chance(d, 0.4)) then
			add(life, th)
		elseif fair and pack.memory and Rng.chance(d, 0.35) then
			pack.memory.add(sim, life, { k = "passed", where = s.placeName or th.place, by = "gate" })
		end
		return nil
	end

	-- somebody close is gone. (Never two in one year: api.mourning)
	function api.lose(sim: any, life: any, rel: any, near: any, th: any, s: any, report: any)
		state(life).close = life.age
		local extra = {}
		sim:relationDied(life, rel, extra, string.format("%s died when %s broke.", capital(near.who), F.gateName(th.place)))
		for _, e in extra do
			if report then
				sim:push(life, report, e)
			end
		end
		if pack.memory then
			pack.memory.add(sim, life, { k = "lost", rel = rel.id, where = s.placeName or th.place, by = "gate" })
		end
	end
	-- it broke in their city, and they're fine: one of them rings (not every time: once in three years)
	function api.rings(sim: any, life: any, district: string, report: any)
		local st = state(life)
		local list = if pack.family then pack.family.there(life, district) else {}
		if #list == 0 or life.age - (st.rang or -9) < 3 then
			return
		end
		st.rang = life.age
		local rel = list[1]
		if (rel.age or 0) >= 12 then
			say(sim, life, report, fill(D.RINGS[1 + hash(tostring(life.id) .. "rings" .. life.age) % #D.RINGS], { W = capital(api.called(life, rel)), f = api.callName(life, rel) }))
		end
	end

	-- nobody went. o: { k, did, warned?, fate?, report }
	local function broke(sim: any, life: any, slot: any, o: any)
		local s = slot.src
		local st = state(life)
		local d = dice(life, "broke" .. tostring(s.n))
		local h = hard(life)
		local soft = api.share(life)
		local th = about(life, slot, o.k)
		local pop = math.max(0.12, s.pop or 0.5) * (if s.urban then 1 else 0.4)
		local ease = (if soft then 0.5 else 1) * (if o.warned then 0.6 else 1)
		th.dead = o.dead or count(d, D.DEAD[th.rank], pop * h.dead * ease)
		th.hurt = math.max(1, count(d, D.HURT[th.rank], pop * (if o.warned then 0.7 else 1)))
		th.who = stranger(life, d, s.country)
		th.soft = soft or nil
		th.did = o.did
		th.guild = (slot.guild and true) or nil
		th.film = (o.did == "filmed") or nil
		-- (a second one within a few years)
		for _, x in st.list do
			if (x.k == "let" or x.k == "left") and x.dead ~= nil and life.age - x.age <= 6 then
				th.again = true
			end
		end
		local near = s.near
		local rel = near and relOf(life, near.id)
		if near and rel and rel.alive then
			local fate = o.fate
			if fate == nil then
				local bad = Rng.next(d)
				local die = if near.minor or soft or api.mourning(life) then 0 else 0.3 * h.close
				fate = if bad < die then "dead" elseif bad < die + 0.42 then (if near.minor then "shaken" elseif near.how == "hunter" then "alone" else "hurt") else "missed"
			end
			th.near = { id = near.id, name = near.name, who = near.who, how = near.how, minor = near.minor, fate = fate }
			if fate == "dead" then
				th.dead += 1
				api.lose(sim, life, rel, near, th, s, o.report)
			end
		elseif s.urban and not slot.guild then
			-- (nobody was near enough to be warned about, so nobody's hurt: but home rings)
			api.rings(sim, life, th.district, o.report)
		end
		record(sim, life, slot, if th.dead > th.rank * 2 then "break_spread" else "break_contained", th.dead)
		add(life, th)
		byline(life, s, th.k, th)
		st.lost += th.dead
		st.hurt += th.hurt
		api.shake(sim, life, th.district, D.SHAKE[th.rank] * (if s.urban then 1 else 0.5) * (if soft then 0.7 else 1), th.place, o.report, true)
		if (o.k == "let" or o.k == "left") and s.urban and not soft then
			giveUp(sim, life, th, o.report)
		end
		-- (nobody died where you walked past: the older cards tell that one, Memory's "left")
		if th.near and th.near.fate == "missed" then
			say(sim, life, o.report, fill(Rng.pick(d, D.MISSED), { W = capital(th.near.who), f = th.near.name }))
		end
		local id = api.dayAfter(life, th)
		if id and o.later then
			-- (you're out in the city: it's the next thing your life tells you)
			st.by[id] = th.n
			table.insert(life.scheduled, { event = id, age = life.age + 1 })
		elseif id then
			front(life, id, th)
		else
			say(sim, life, o.report, fill(D.BROKE_PLAIN, { Gate = capital(F.gateName(th.place)), nth = nth(th.day), toll = api.toll(th) }), "bad")
		end
		return th
	end

	-- which card tells the day after: what's special about it first, then one this life hasn't had
	function api.dayAfter(life: any, th: any): string?
		local open, best = {}, nil
		local d = dice(life, "card" .. tostring(th.n))
		for _, row in D.NOW do
			local fresh = not (life.history and life.history[row.id]) and api.has(row.id)
			local ok = fresh and (row.fate == nil or (th.near ~= nil and th.near.fate == row.fate)) and (row.film == nil or th.film == true) and (row.again == nil or th.again == true)
				and (row.field == nil or not th.urban) and (row.street == nil or th.urban == true) and (row.rank == nil or th.rank >= row.rank)
				and (row.dead == nil or (if row.dead == 0 then th.dead == 0 else th.dead >= row.dead)) and (row.guild == nil or th.guild == true) and (row.k == nil or th.k == row.k)
			if ok then
				if row.first and best == nil then
					best = row.id
				elseif not row.first then
					table.insert(open, row.id)
				end
			end
		end
		return best or Rng.pick(d, open)
	end

	-- you said no, or walked away from it
	local function letGo(sim: any, life: any, slot: any, k: string, did: string, report: any)
		local s = slot.src
		local p = api.others(sim, life, s, did)
		state(life).streak = (state(life).streak or 0) + 1
		if Rng.chance(dice(life, "gate" .. tostring(s.n)), p) then
			return cleared(sim, life, slot, k, report)
		end
		-- (somebody you know is near it: it's day five, and the phone's in your hand)
		local rel = s.near and relOf(life, s.near.id)
		local id = "hw_call_" .. LETTERS[math.clamp(s.readRank or 1, 1, 6)]
		if rel and rel.alive and api.has(id) and not slot.last then
			local inc = table.clone(s)
			HW.queueCard(sim, life, id, inc, "raider")
			local mine = life.gw.byEvent[id]
			mine.last, mine.k, mine.guild = true, k, slot.guild
			front(life, id, nil)
			return nil
		end
		return broke(sim, life, slot, { k = k, did = did, report = report })
	end

	-- somebody you know was near it, and nothing happened to them
	local function kept(sim: any, life: any, th: any, near: any, report: any)
		local rel = near and relOf(life, near.id)
		if not near or not rel or not rel.alive or th.near then
			return
		end
		th.near = { id = near.id, name = near.name, who = near.who, how = near.how, minor = near.minor, fate = "safe" }
		rel.bond = math.clamp((rel.bond or 50) + 5, 0, 100)
		say(sim, life, report, fill(D.CAME_NEAR[near.how] or D.CAME_NEAR.home, { W = capital(near.who), w = near.who, f = near.name }), "good")
	end

	-- you went in
	local function came(sim: any, life: any, slot: any, won: any, report: any, sent: boolean?)
		local s = slot.src
		local st = state(life)
		local d = dice(life, "came" .. tostring(s.n))
		st.streak = 0
		table.insert(st.went, life.age)
		while #st.went > 6 do
			table.remove(st.went, 1)
		end
		record(sim, life, slot, "cleared", 0)
		if won ~= true then
			if not sent then
				byline(life, s, if slot.last then "late" else "came", nil)
			end
			return
		end
		local r = math.clamp(s.rank or 1, 1, 6)
		local n = math.max(1, count(d, D.SAVES[r], math.max(0.2, s.pop or 0.5)))
		st.alive += n
		api.shake(sim, life, s.district or life.district, -(8 + 3 * r), nil, report, true)
		if sent then
			return -- (you paid for it, and waited outside: people are alive, and nobody saw your face)
		end
		local th = about(life, slot, "came")
		th.live = n
		th.who = stranger(life, d, s.country, Rng.chance(d, 0.35))
		byline(life, s, if slot.last then "late" else "came", th)
		kept(sim, life, th, s.near, report)
		local card = winBack(sim, life, th, report)
		local mine = 0
		for _, x in st.list do
			mine += if x.k == "came" then 1 else 0
		end
		if th.near or th.opened or mine < 5 or Rng.chance(d, 0.3) then
			add(life, th)
		end
		if card then
			front(life, card, th)
		end
	end

	-- IN THE WALKED CITY (server/HunterLive/CityOrder): a Gate you cleared there, or a broken street you
	-- held. It counts as going in, it calms your own city, and the people of that street are alive
	-- because of it. A whole evening of Gates is one deed a year, not fifty. -> how many people
	-- o = { place, rank, broke?, n?, near?, report? }. (n: which Gate. One you walked into ends twice, in
	-- the city and on your life's own card: it counts once, and whoever says it last adds what it knows)
	F.LIVE = 3 -- (this many a year count in full; after that it's one each)
	local ended: { [any]: { any } } = setmetatable({}, { __mode = "k" }) :: any
	function api.live(sim: any, life: any, o: any): number
		if not life.alive or life.flags.world_rewritten then
			return 0
		end
		local done = ended[life] or {}
		ended[life] = done
		for _, x in done do
			if o.n ~= nil and x.n == o.n then
				local had = x.th.near
				kept(sim, life, x.th, o.near, o.report)
				if x.th.near ~= had and x.th.n == nil then
					add(life, x.th)
				end
				return 0
			end
		end
		local st = state(life)
		local L = if type(st.live) == "table" and st.live.age == life.age then st.live else { age = life.age, n = 0 }
		L.n += 1
		st.live = L
		st.streak = 0
		local r = math.clamp(math.floor(tonumber(o.rank) or 1), 1, 6)
		local d = dice(life, "live" .. life.age .. ":" .. L.n)
		local n = if L.n <= F.LIVE then math.max(1, count(d, D.SAVES[r], if o.broke then 1 else 0.6)) else 1
		st.alive += n
		api.shake(sim, life, life.district, -(8 + 3 * r), nil, o.report, true)
		local th = { k = "came", place = F.short(o.place), district = life.district, urban = true, rank = r, day = 1, live = n, who = stranger(life, d, nil, Rng.chance(d, 0.35)) }
		if L.n == 1 then
			table.insert(st.went, life.age)
			while #st.went > 6 do
				table.remove(st.went, 1)
			end
			byline(life, { n = o.n, placeName = o.place, held = o.broke }, if o.broke then "stood" else "came", th)
		end
		kept(sim, life, th, o.near, o.report)
		local card = if L.n <= F.LIVE then winBack(sim, life, th, o.report) else nil
		local mine = 0
		for _, x in st.list do
			mine += if x.k == "came" then 1 else 0
		end
		if (th :: any).near or (th :: any).opened or L.n == 1 and (mine < 5 or Rng.chance(d, 0.3)) then
			add(life, th)
		end
		if card then
			-- (you're out in the city: it's the next thing your life tells you)
			st.by[card] = (th :: any).n
			table.insert(life.scheduled, { event = card, age = life.age + 1 })
		end
		if o.n ~= nil then
			table.insert(done, { n = o.n, th = th })
			if #done > 8 then
				table.remove(done, 1)
			end
		end
		return n
	end

	-- A GATE IN THE WALKED CITY THAT YOU LEAVE TO OTHERS (server/HunterLive/CityOrder; the button is on the
	-- Gate's own card, client/UI/EnterGate). What the card says first:
	-- o = { n, place, rank, pop, owner?, inside? }
	--   -> { line, near (who of yours), nearLine, skip (does somebody else go?), odds (0 to 1), fair }
	local function liveInc(life: any, o: any): any
		local r = math.clamp(math.floor(tonumber(o.rank) or 1), 1, 6)
		return { n = o.n, key = "live" .. tostring(o.n), placeName = o.place, urban = true, pop = o.pop or 0.5, rank = r, readRank = r, district = life.district, owner = o.owner, near = o.near }
	end
	function api.liveStake(sim: any, life: any, o: any): any
		local inc = liveInc(life, o)
		local n = people(inc)
		local near = api.near(sim, life, inc)
		return {
			line = fill(if n >= 1000 then D.STAKE.many elseif n > 0 then D.STAKE.some else D.STAKE.none, { n = comma(n) }),
			near = near, nearLine = near and api.nearLine(near) or nil,
			skip = if o.inside then D.LIVE.inside else api.skip(sim, life, inc),
			odds = api.others(sim, life, inc, nil), fair = api.fair(sim, life, inc),
		}
	end
	function api.liveLeave(life: any): string
		local st = state(life)
		st.streak = (st.streak or 0) + 1
		return D.LIVE.press[if st.streak >= 3 then 2 else 1]
	end
	-- and how it ended. o = the same, and { near, broke?, held? (Hunters held the street), dead?, by? (who
	-- went), lost? (they never came out) } -> { title, text, tone, th }, or nil
	function api.liveLeft(sim: any, life: any, o: any): any
		if not life.alive or life.flags.world_rewritten then
			return nil
		end
		local s = liveInc(life, o)
		local d = dice(life, "leftlive" .. tostring(o.n))
		local gate = capital(F.gateName(F.short(o.place)))
		local slot = { src = s, inc = {} }
		if not o.broke then
			local cost, roll = D.COST[s.rank], Rng.next(d)
			local how = if o.lost or roll < cost[1] * hard(life).dead then "died" elseif roll < cost[1] + cost[2] then "hurt" else nil
			local th = about(life, slot, "others")
			th.who, th.cost, th.team, th.day, th.from = stranger(life, d, nil), how, o.by or "a team off the roster", 1, "let"
			HW.addNews(life, "local", fill(D.NEWS.shut, { Gate = gate }), "good", { n = s.n })
			byline(life, s, "others", th)
			if how or Rng.chance(d, 0.3) then
				add(life, th)
			end
			local words = { Gate = gate, who = th.who.f .. " " .. th.who.l, Team = capital(th.team) }
			local line = if o.lost then D.LIVE.never elseif how == "died" then D.LIVE.died elseif how == "hurt" then D.LIVE.hurt else Rng.pick(d, D.LIVE.shut)
			return { title = D.LIVE.titles.others, text = fill(line, words), tone = if how == "died" then "danger" elseif how == "hurt" then "warning" else "good", th = th }
		end
		-- (its card said who of yours is near. In the life somebody rings before it can cost you them; here
		-- they ring too, but there's less time: so it's rarer)
		local rel, fate = o.near and relOf(life, o.near.id), nil
		if rel and rel.alive then
			local bad = Rng.next(d)
			local die = if o.near.minor or o.held or api.share(life) or api.mourning(life) then 0 else 0.18 * hard(life).close
			fate = if bad < die then "dead" elseif bad < die + 0.42 then (if o.near.minor then "shaken" elseif o.near.how == "hunter" then "alone" else "hurt") else "missed"
		end
		local th = broke(sim, life, slot, { k = "let", did = "live", dead = o.dead, warned = o.held, fate = fate, later = true })
		local text = fill(D.LIVE.broke, { Gate = gate, toll = api.toll(th) })
		local after = th.near and D.LIVE.near[th.near.fate]
		if after then
			text ..= " " .. fill(after, { W = capital(th.near.who), f = th.near.name })
		end
		return { title = D.LIVE.titles.broke, text = text, tone = "danger", th = th }
	end

	-- (HunterWorld.afterChoice, before the record is written) what your answer does to the Gate
	-- (true: it's remembered here, by its own names; Memory.luau leaves it alone)
	function api.afterGate(sim: any, life: any, event: any, choice: any, slot: any, won: any, report: any): boolean?
		local s = slot.src
		if type(s) ~= "table" or not life.alive or type(choice) ~= "table" then
			return nil
		end
		local kind = string.match(event.id, "^hw_(%a+)_")
		local did = choice.hw
		if (tonumber(s.n) or 1) < 0 then
			-- (a Gate of the walked city: what becomes of it is seen there)
			if won == true and (kind == "raid" or did == "entered") then
				api.live(sim, life, { n = s.n, place = s.placeName, rank = s.rank, near = s.near, report = report })
			end
			return true
		end
		slot.guild = slot.guild or string.match(event.id, "_guild$") ~= nil or nil
		local fair = api.fair(sim, life, s)
		if kind == "call" then
			if did == "raided" then
				came(sim, life, slot, if won == false then nil else true, report)
			else
				broke(sim, life, slot, { k = slot.k or "let", did = did, warned = did == "warned", fate = if did == "warned" then "rang" else nil, report = report })
			end
		elseif kind == "raid" then
			if did == "declined" then
				if fair then
					letGo(sim, life, slot, "let", did, report)
				else
					cleared(sim, life, slot, "let", report)
				end
			else
				came(sim, life, slot, won, report, not choice.go and (string.find(event.id, "_own$") or string.find(event.id, "_lic$")) ~= nil)
			end
		elseif kind == "city" then
			if did == "entered" and won == true then
				came(sim, life, slot, won, report)
			elseif (did == "evacuated" or did == "filmed") and fair then
				letGo(sim, life, slot, "left", did, report)
			else
				return api.stoodBy(sim, life, slot, did, won, report)
			end
		elseif kind == "break" then
			return api.inTheStreet(sim, life, slot, did, won, fair, report)
		end
		return true
	end

	-- a Gate in front of you that isn't yours to clear: what you did still counts
	function api.stoodBy(sim: any, life: any, slot: any, did: string, won: any, report: any): boolean?
		local s = slot.src
		local st = state(life)
		local d = dice(life, "by" .. tostring(s.n))
		local useful = did == "reported" or ((did == "held" or did == "helped") and won ~= false)
		local fine = if useful then Rng.chance(d, api.others(sim, life, s, did)) else s.broke ~= true
		local th = about(life, slot, if did == "reported" then "called" else "stood")
		local r = th.rank
		if useful then
			st.alive += math.max(1, count(d, D.SAVES[r], (s.pop or 0.5) * 0.4))
		end
		if did ~= "reported" and useful and api.fair(sim, life, s) then
			st.streak = 0
		end
		if fine then
			record(sim, life, slot, "cleared", 0)
			if useful then
				byline(life, s, if did == "reported" then "called" else "stood", nil)
				say(sim, life, report, fill(Rng.pick(d, if did == "reported" then D.CALLED_FINE else D.STAYED_FINE), { day = num(math.max(1, th.day - 2)) }), "good")
				if did == "reported" then
					th.who = stranger(life, d, s.country)
					add(life, th)
				end
			end
			return true -- (it ended well: there's nobody anybody walked past)
		end
		local far = (s.readRank or 1) > HW.playerRank(sim, life) + 1 and HW.playerRank(sim, life) > 0
		th.dead = if useful then 0 else math.min(s.casualties or 0, count(d, D.DEAD[r], (s.pop or 0.5) * hard(life).dead))
		th.hurt = math.max(1, count(d, D.HURT[r], (s.pop or 0.5) * (if useful then 0.4 else 1)))
		th.who = stranger(life, d, s.country)
		record(sim, life, slot, "break_contained", th.dead)
		if useful then
			byline(life, s, if did == "reported" then "called" else "stood", th)
		end
		api.shake(sim, life, th.district, D.SHAKE[r] * 0.6, th.place, report, true)
		say(sim, life, report, fill(if useful then D.STAYED_BROKE elseif far then D.BROKE_FAR else D.BROKE_PLAIN, { Gate = capital(F.gateName(th.place)), nth = nth(th.day), toll = api.toll(th), rank = HW.rankWord(r) }), if useful then nil else "bad")
		return if useful then true else nil
	end

	-- it's already out in the street: who stayed, and who ran
	function api.inTheStreet(sim: any, life: any, slot: any, did: string, won: any, fair: boolean, report: any): boolean?
		local s = slot.src
		local st = state(life)
		local d = dice(life, "street" .. tostring(s.n))
		local r = math.clamp(s.rank or 1, 1, 6)
		local near = s.near
		local rel = near and relOf(life, near.id)
		if (did == "fought" or did == "held" or did == "helped") and won ~= false then
			st.streak = 0
			table.insert(st.went, life.age)
			st.alive += math.max(1, count(d, D.SAVES[r], (s.pop or 0.5) * 0.7))
			api.shake(sim, life, s.district or life.district, -8, nil, report, true)
			if near and rel and rel.alive then
				rel.bond = math.clamp((rel.bond or 50) + 5, 0, 100)
				say(sim, life, report, fill(D.STREET_SAFE[1 + hash("safe" .. tostring(s.n)) % #D.STREET_SAFE], { W = capital(near.who), w = near.who, f = near.name }), "good")
			end
		elseif near and rel and rel.alive and Rng.chance(d, if fair and did == "fled" then 0.42 else 0.2) then
			-- (you were in it, and so were they: hurt, or somebody got them out; and the worst only for
			-- a grown-up, when a Hunter who could have gone in ran, and it's a strong one)
			local die = if near.minor or not fair or did ~= "fled" or r < 3 or api.share(life) or api.mourning(life) then 0 else 0.22 * hard(life).close
			local th = about(life, slot, if fair and did == "fled" then "ran" else "there")
			th.dead, th.hurt = math.max(0, math.min(s.casualties or 0, D.DEAD[r][2])), math.max(1, count(d, D.HURT[r], s.pop or 0.5))
			th.who = stranger(life, d, s.country)
			th.near = { id = near.id, name = near.name, who = near.who, how = near.how, minor = near.minor, fate = if Rng.chance(d, die) then "dead" elseif near.minor then "shaken" else "hurt" }
			st.streak = (st.streak or 0) + (if fair and did == "fled" then 1 else 0)
			if fair and did == "fled" then
				st.lost += th.dead
				st.hurt += th.hurt
			end
			add(life, th)
			byline(life, s, th.k, th)
			if th.near.fate == "dead" then
				th.dead += 1
				api.lose(sim, life, rel, near, th, s, report)
				if api.has("fo_now_gone") and not (life.history and life.history.fo_now_gone) then
					front(life, "fo_now_gone", th)
				end
			else
				say(sim, life, report, fill(if near.minor then D.STREET_SHAKEN else D.STREET_HURT, { W = capital(near.who), w = near.who, f = near.name }), "bad")
			end
			return true
		elseif near and rel and rel.alive then
			say(sim, life, report, fill(D.MISSED[1 + hash("missed" .. tostring(s.n)) % #D.MISSED], { W = capital(near.who), f = near.name }))
			if not (did == "fled" and fair) then
				return nil
			end
		end
		if did == "fled" and fair then
			-- (nobody has to win. But who has a licence and ran is asked about it)
			local th = about(life, slot, "ran")
			th.dead = math.min(math.max(s.casualties or 0, 0), count(d, D.DEAD[r], (s.pop or 0.5) * hard(life).dead * (if api.share(life) then 0.5 else 1)))
			th.hurt = math.max(1, count(d, D.HURT[r], s.pop or 0.5))
			th.who = stranger(life, d, s.country)
			st.streak = (st.streak or 0) + 1
			st.lost += th.dead
			st.hurt += th.hurt
			add(life, th)
			byline(life, s, "ran", th)
			say(sim, life, report, api.toll(th), if th.dead > 0 then "bad" else nil)
			return true
		end
		return nil
	end

	-- ── years later ──
	local byId: { [string]: any } = {}
	for _, e in pack.events or {} do
		byId[e.id] = e
	end
	function api.has(id: string): boolean
		return byId[id] ~= nil
	end
	local function waiting(life: any): boolean
		local function own(id: any): boolean
			return type(id) == "string" and string.sub(id, 1, 3) == "fo_"
		end
		if own(life.pending) then
			return true
		end
		for _, id in life.queue do
			if own(id) then
				return true
			end
		end
		local wait = type(life.ls) == "table" and type(life.ls.wait) == "table" and life.ls.wait or nil
		for i = #life.scheduled, 1, -1 do
			local id = life.scheduled[i].event
			if own(id) then
				if not wait or (wait[id] or 0) < F.PATIENCE then
					return true
				end
				-- (a full life had no room for it all these years: it won't come, and another may)
				table.remove(life.scheduled, i)
				wait[id] = nil
				local st = state(life)
				local th = F.byN(life, st.by[id])
				if th then
					th.used = math.max(0, (th.used or 1) - 1)
				end
				st.by[id] = nil
			end
		end
		return false
	end
	-- does this card fit this deed, now?
	function api.fits(life: any, th: any, m: any): boolean
		local years = life.age - th.age
		if (if type(m.k) == "table" then table.find(m.k, th.k) == nil else m.k ~= th.k) or years < (m.from or 1) or years > (m.to or 99) then
			return false
		end
		if life.age < (m.minAge or 18) or life.age > (m.maxAge or 199) or (th.rank or 1) < (m.rank or 1) then
			return false
		end
		-- (somebody of yours who died there has cards of their own)
		local mine = if th.near and th.near.fate == "dead" then 1 else 0
		if m.dead and (th.dead or 0) - mine < m.dead or m.cost and th.cost ~= m.cost or m.whole and (th.cost ~= nil or th.pal ~= nil) then
			return false
		end
		if m.gone and (mine == 0 or relOf(life, th.near.id) == nil) then
			return false
		end
		if m.given then
			local g = state(life).given
			if type(g) ~= "table" or g.n ~= th.n then
				return false
			end
		end
		if m.lets then
			local n = 0
			for _, x in state(life).list do
				n += if x.k == "let" or x.k == "others" then 1 else 0
			end
			if n < m.lets then
				return false
			end
		end
		-- (you had said something before, and then you let this one go; or you said it then, and have kept it)
		if m.after or m.kept then
			local since, ok = th.said or th.age, m.kept ~= nil
			if m.kept and life.age - since < m.kept then
				return false
			end
			for _, x in state(life).list do
				if x == th then
					continue
				elseif m.after then
					ok = ok or (x.mood == m.after and x.n < th.n and (x.said or x.age) <= th.age)
				elseif x.age >= since and (x.k == "let" or x.k == "left" or x.k == "ran" or x.k == "others") then
					return false
				end
			end
			if not ok then
				return false
			end
		end
		if m.kid ~= nil and ((th.who and th.who.kid) == true) ~= m.kid or m.mood ~= nil and th.mood ~= m.mood or m.pal and not th.pal then
			return false
		end
		if m.near then
			local rel = th.near and relOf(life, th.near.id)
			if not rel or not rel.alive or (m.near ~= true and th.near.fate ~= m.near) then
				return false
			end
		end
		if m.urban and not th.urban or m.poor and (life.money or 0) > (if pack.lifeLoops then pack.lifeLoops.sum(life, 1) else 20) then
			return false
		end
		return not (m.licensed and not life.flags.licensed)
	end
	function api.later(sim: any, life: any): boolean
		local st = state(life)
		if life.age - (st.at or -9) < F.GAP or waiting(life) then
			return false
		end
		local ids, ths, w = {}, {}, {}
		for _, m in D.LATER do
			if byId[m.id] and not (life.history and life.history[m.id]) and not (life.stale and life.stale[m.id] and #st.list > 3) then
				for _, th in st.list do
					if (th.used or 0) < F.EACH and life.age - (th.back or th.age) >= 1 and api.fits(life, th, m) then
						table.insert(ids, m.id)
						table.insert(ths, th)
						-- (what won't keep goes first; a loss is told before a small thing)
						table.insert(w, (m.w or 1) * (if m.to and m.to - (life.age - th.age) <= 1 then 4 else 1))
					end
				end
			end
		end
		local d = dice(life, "later" .. tostring(life.age))
		local i = Rng.weighted(d, w)
		if not i or not Rng.chance(d, 0.75) then
			return false
		end
		local th = ths[i]
		st.at = life.age
		th.used = (th.used or 0) + 1
		th.back = life.age
		st.by[ids[i]] = th.n
		table.insert(life.scheduled, { event = ids[i], age = life.age })
		return true
	end

	-- WHAT IT DOES TO EVERYBODY'S DAYS (D.DAYS): it needs no deed of yours. A Gate broke in your streets this
	-- year (broke), or the city is uneasy or in chaos, or it's quiet at last. One every other year at
	-- most, each once in a life, and not in a year when a deed of yours comes back
	function api.days(life: any, broke: boolean): boolean
		local st = state(life)
		local lv, s = api.order(life)
		if lv == 2 then
			st.loud = { d = life.district, why = s and s.why or nil }
		end
		if life.age - (st.day or -9) < 2 or waiting(life) then
			return false
		end
		local quiet = lv == 0 and type(st.loud) == "table" and st.loud.d == life.district
		local d = dice(life, "days" .. tostring(life.age))
		local rows, w, who = {}, {}, nil
		for _, m in D.DAYS do
			local now = if quiet then m.quiet == true elseif m.quiet then false else (m.level ~= nil and lv >= m.level) or (m.broke == true and (broke or lv > 0))
			if not now or life.age < m.min or life.age > m.max or not byId[m.id] or (life.history and life.history[m.id]) or (life.stale and life.stale[m.id]) then
				continue
			end
			if m.near then
				-- (family who live here, and could take a train)
				local list = {}
				for _, rel in api.yours(life, life.district) do
					if D.LEAVES[rel.kind] then
						table.insert(list, rel)
					end
				end
				who = if #list > 0 then Rng.pick(d, list) else nil
				if who == nil then
					continue
				end
			end
			table.insert(rows, m)
			table.insert(w, m.w or 1)
		end
		local i = Rng.weighted(d, w)
		if not i or not Rng.chance(d, if quiet then 1 else 0.6) then
			return false
		end
		local m = rows[i]
		st.day = life.age
		st.next = { id = m.id, quiet = quiet or nil, near = m.near and who.id or nil, why = if quiet then st.loud.why elseif s and s.why then s.why else st.lastBreak }
		if quiet then
			st.loud = nil
		end
		table.insert(life.scheduled, { event = m.id, age = life.age })
		return true
	end
	-- and somebody who went away comes home when it's over
	local function home(sim: any, life: any, report: any)
		local st = state(life)
		if type(st.away) ~= "table" or (api.order(life) > 0 and life.age < (st.away.till or 0)) then
			return
		end
		local rel = relOf(life, st.away.id)
		st.away = nil
		if rel and rel.alive then
			rel.bond = math.clamp((rel.bond or 50) + 6, 0, 100)
			say(sim, life, report, fill(D.HOME, { W = capital(api.called(life, rel)), f = api.callName(life, rel) }), "good")
		end
	end

	function api.year(sim: any, life: any, report: any)
		if not life.alive or life.flags.world_rewritten then
			return
		end
		local st = state(life)
		-- (every city calms down, year by year; the Gates that broke near you without you count a little)
		for id, s in table.clone(st.streets) do
			api.shake(sim, life, id, -hard(life).heal, nil, report, id == life.district)
			if s.u <= 0 then
				st.streets[id] = nil
			end
		end
		local world = 0
		for _, r in (life.gw and life.gw.recent) or {} do
			if r.year == life.year and r.district == life.district and r.broke and not r.fo then
				world += 3 + 3 * (r.trueRank or r.rank or 1)
				st.lastBreak = r.place
			end
		end
		if world > 0 then
			api.shake(sim, life, life.district, math.min(18, world), st.lastBreak, report, true)
		end
		if api.order(life) == 2 then
			sim:changeSanity(life, -2, nil)
		end
		home(sim, life, report)
		if not api.later(sim, life) then
			api.days(life, world > 0)
		end
		api.ask(sim, life)
	end

	-- THE ROSTER ASKS: a Hunter with a licence who hasn't been asked about a Gate for some years is, in
	-- any job. So what you do about Gates is a choice in every life. The card is the roster's own (or
	-- your guild's, or your licence desk's), and the Gate is as real as any (HunterWorld.seekRaid)
	-- (is it time? Then its Gate has a place in the year before what can wait: LifeStory. more: how many
	-- years longer it should be, in a life that's full)
	function api.due(life: any, more: number?): boolean
		local st = type(life.fo) == "table" and life.fo or nil
		return st ~= nil and type(st.asked) == "number" and life.flags.licensed == true and life.age >= F.ADULT and life.age <= D.ASK.last and life.age - st.asked >= D.ASK.gap + (more or 0)
	end
	function api.ask(sim: any, life: any): boolean
		local st = state(life)
		local A = D.ASK
		if life.flags.licensed ~= true or life.age < F.ADULT or life.age > A.last or HW.playerRank(sim, life) <= 0 then
			return false
		end
		st.asked = st.asked or life.age - A.gap + 1
		if life.age - st.asked < A.gap or #life.queue >= A.room then
			return false
		end
		local d = dice(life, "ask" .. life.age)
		if not Rng.chance(d, A.odds) then
			return false
		end
		return HW.seekRaid(sim, life, { offset = Rng.pick(d, A.offset) })
	end

	-- (HunterWorld.onShow) the card that's coming up is about this deed
	function api.onShow(sim: any, life: any, event: any)
		local slot = life.gw and life.gw.byEvent and life.gw.byEvent[event.id]
		if slot and slot.src and api.fair(sim, life, slot.src) then
			-- (asked: a card that found no room in its year didn't ask anybody)
			state(life).asked = life.age
		end
		if string.sub(event.id, 1, 3) == "fo_" then
			local st = state(life)
			st.now = st.by[event.id]
			st.by[event.id] = nil
			st.card = event.id
			local day = string.sub(event.id, 1, 5) == "fo_d_"
			-- (a card about the days: what api.days found, or how the streets are now)
			local _, s = api.order(life)
			st.today = if not day then nil elseif type(st.next) == "table" and st.next.id == event.id then st.next else { id = event.id, why = s and s.why or st.lastBreak }
			if not day and string.sub(event.id, 1, 7) ~= "fo_now_" then
				st.at = life.age -- (two years apart from when you read it, not from when it was dealt)
			end
		end
	end
	function api.afterChoice(sim: any, life: any, event: any, choice: any, report: any)
		if not event or string.sub(event.id, 1, 3) ~= "fo_" or not life.alive then
			return
		end
		local st = state(life)
		local th = F.byN(life, st.now)
		local i = table.find(event.choices or {}, choice)
		local fx = i and D.AFTER[event.id] and D.AFTER[event.id][i]
		if type(fx) ~= "table" then
			return
		end
		local rep = if type(report) == "table" and type(report.entries) == "table" then report else nil
		if th then
			th.mood = fx.mood or th.mood
			th.said = life.age
			if fx.over then
				th.used = F.EACH
			end
			local rel = fx.near and th.near and relOf(life, th.near.id) or fx.pal and th.pal and relOf(life, th.pal)
			if rel and rel.alive then
				rel.bond = math.clamp((rel.bond or 50) + (fx.near or fx.pal), 0, 100)
			end
		end
		-- (a card about the days, and somebody of yours in it: closer, further, or on the six o'clock train)
		local kin = th == nil and type(st.today) == "table" and st.today.near and relOf(life, st.today.near) or nil
		if kin and kin.alive then
			kin.bond = math.clamp((kin.bond or 50) + (fx.near or 0), 0, 100)
			if fx.away then
				st.away = { id = kin.id, till = life.age + fx.away }
			end
		end
		if fx.calm then
			api.shake(sim, life, (th and th.district) or life.district, -fx.calm, nil, rep, true)
		end
		st.alive += fx.alive or 0
		st.streak = fx.streak or st.streak
	end

	-- ── the words ──
	-- why a card came, as its last sentence. `named`: the card has said which Gate already, so a long
	-- name isn't said twice ("the Dadar Gate" is; "the Gate at the old warehouse district" isn't)
	function api.why(life: any, th: any, named: boolean?): string
		local ago = life.age - th.age
		local when = if ago <= 0 then "" else ", " .. Memory.ago(ago)
		local at = F.gateName(th.place or "the end of the street")
		local short = named == true and string.sub(at, 1, 9) == "the Gate "
		if th.k == "came" then
			return "Because you went in" .. (if short then "" else "to " .. at) .. when .. "."
		elseif th.k == "left" then
			return "Because you walked away from " .. (if short then "that Gate" else at) .. when .. "."
		elseif th.k == "ran" then
			return "Because you ran when " .. (if short then "it" else at) .. " broke" .. when .. "."
		elseif th.k == "there" then
			return "Because you were there when " .. (if short then "it" else at) .. " broke" .. when .. "."
		elseif th.k == "called" then
			return "Because you rang " .. (if short then "it in" else "in " .. at) .. when .. "."
		end
		return "Because you let " .. (if short then "that Gate" else at) .. " go" .. when .. (if th.k == "others" and th.who then ", and " .. th.who.f .. " went." else ".")
	end
	-- and why a day is like that
	function api.since(today: any): string
		return if today.why then fill(if today.quiet then D.SINCE.quiet else D.SINCE.now, { gate = F.gateName(today.why) }) else D.SINCE.many
	end
	function api.fillTokens(_sim: any, life: any, ctx: any)
		-- (a Gate card from before this: it says nothing where it knows nothing)
		ctx.gStake = ctx.gStake or ""
		ctx.gSkip = ctx.gSkip or "There'll be other Gates."
		local th = type(life.fo) == "table" and F.byN(life, life.fo.now) or nil
		local def = pack.districts[(th and th.district) or life.district] or {}
		local who = (th and th.who) or { f = "Somebody", l = "", w = "lived there" }
		local near = th and th.near
		local ago = if th then life.age - th.age else 0
		local today = if th == nil and type(life.fo) == "table" and type(life.fo.today) == "table" then life.fo.today else nil
		local kin = today and today.near and relOf(life, today.near) or nil
		if kin then
			near = { who = api.called(life, kin), name = api.callName(life, kin) }
		end
		local own = th and D.WHY[life.fo.card]
		local t: any = {
			foPlace = th and (th.opened or th.place) or "the end of the street", foGate = F.gateName(th and th.place or "the end of the street"), foAgo = Memory.ago(ago), foWho = if who.l ~= "" then who.f .. " " .. who.l else who.f, foF = who.f, foWhat = who.w,
			foToll = if th then api.toll(th) else "Nobody was hurt.", foNth = nth(th and th.day or 6), foDay = num(th and th.day or 6), foHurt = num(th and th.hurt or 1), foDead = num(th and th.dead or 1),
			foNear = near and near.who or "somebody you know", foNearF = near and near.name or "somebody you know", foTeam = th and th.team or "another team",
			foWhy = if own then fill(own, { ago = Memory.ago(life.age - (th.said or th.age)) }) elseif th then api.why(life, th) elseif today then api.since(today) else "", foWhyS = if th then api.why(life, th, true) else "", foCity = def.name or "The city", foCall = "", foYears = num(math.max(1, th and th.opened and ago <= 1 and th.shut or ago)),
			foMany = more(math.max(1, type(life.fo) == "table" and type(life.fo.given) == "table" and life.fo.given.left or 1)),
		}
		t.foPlaceC, t.foGateC, t.foDeadC, t.foNearC, t.foTeamC = capital(t.foPlace), capital(t.foGate), capital(t.foDead), capital(t.foNear), capital(t.foTeam)
		t.foHurtP = if (th and th.hurt or 1) == 1 then "One person is in hospital" else capital(t.foHurt) .. " people are in hospital"
		for k, v in t do
			-- (a Gate's own card has its words already)
			if ctx[k] == nil then
				ctx[k] = v
			end
		end
	end

	-- ── the page, and the end ──
	-- one deed as two short lines: what you did, and what came of it
	local DID = {
		let = "You let %s go.", left = "You walked away from %s.", ran = "You ran when %s broke.", there = "You were there when %s broke.", came = "You went into %s.",
		called = "You rang in %s.", others = "You let %s go.",
	}
	function api.deed(life: any, th: any): any
		local out = "It was shut in time."
		if th.k == "others" then
			out = th.who.f .. (if th.pal then "" else " " .. th.who.l) .. " went. " .. (if th.cost == "died" then th.who.f .. " didn't come out." elseif th.cost == "hurt" then th.who.f .. " was hurt." else "Nobody was hurt.")
		elseif th.k == "came" then
			local n = th.live or 1
			out = (if n == 1 then "One person is" else capital(num(n)) .. " people are") .. " alive." .. (if th.near then " One of them is " .. th.near.who .. "." else "")
			if th.opened then
				out ..= " " .. fill(D.GIVEN.deed, { place = th.opened })
			end
		elseif th.k ~= "called" then
			out = "It broke. " .. api.toll(th)
			local near = th.near
			if near and near.fate == "rang" then
				out ..= " " .. capital(near.who) .. " got out, because you rang."
			elseif near and (near.fate == "hurt" or near.fate == "alone") then
				out ..= " " .. capital(near.who) .. " was hurt."
			end
		end
		return { age = th.age, did = string.format(DID[th.k] or DID.let, F.gateName(th.place)), came = out, tone = if th.k == "came" or th.k == "called" then "good" elseif th.cost == "died" or (th.dead or 0) > 0 then "bad" else nil }
	end
	-- WHAT YOUR CHOICES DID (client/UI/ChoicesPage.luau). Never empty: before the first Gate it says
	-- what will be written here
	function api.view(life: any): any
		local st = type(life.fo) == "table" and life.fo or nil
		local def = pack.districts[life.district] or {}
		local v = api.orderView(life)
		local streets: { any } = { { name = def.name or "Your city", here = true, level = v.level, word = v.word, line = D.LEVEL_LINE[v.level], why = v.why } }
		local last = {}
		if st then
			local g = if type(st.given) == "table" then st.given else nil
			if g then
				table.insert(streets, { name = "Round " .. g.place, level = 2, given = true, word = "given up", line = api.givenLine(life, g, true) })
			end
			local ids = {}
			for id, s in st.streets or {} do
				if id ~= life.district and api.level(s.u) > 0 and pack.districts[id] then
					table.insert(ids, id)
				end
			end
			table.sort(ids)
			for i = 1, math.min(3, #ids) do
				local n, s = api.order(life, ids[i])
				table.insert(streets, { name = pack.districts[ids[i]].name, level = n, word = D.LEVEL[n], line = D.LEVEL_LINE[n], why = s and s.why and F.gateName(s.why) or nil })
			end
			for i = #st.list, math.max(1, #st.list - 5), -1 do
				table.insert(last, api.deed(life, st.list[i]))
			end
		end
		return { alive = st and st.alive or 0, lost = st and st.lost or 0, hurt = st and st.hurt or 0, streets = streets, last = last, empty = if #last == 0 then (if (life.age or 0) < F.ADULT then D.EMPTY.kid else D.EMPTY.grown) else nil }
	end
	-- somebody helped up in the street (server/HunterLive/Downed) is one of the lives you saved
	function api.helped(life: any)
		local st = F.state(life)
		st.alive = (tonumber(st.alive) or 0) + 1
	end
	-- one line in the summary of the whole life
	function api.ending(life: any): string?
		local st = type(life.fo) == "table" and life.fo or nil
		if not st then
			return nil
		end
		local a, l = st.alive or 0, st.lost or 0
		local E = D.END
		-- (and the streets that were given up: still, or not any more)
		local g = if type(st.given) == "table" then st.given else nil
		local b = if type(st.back) == "table" then st.back else nil
		local tail = if g then fill(D.GIVEN.stays, { place = g.place }) elseif b then fill(D.GIVEN.back, { place = b.place }) else nil
		if a <= 0 and l <= 0 then
			return tail
		end
		local line = if l <= 0 then E.only elseif a <= 0 then E.none elseif a >= l * 3 then E.more elseif l >= a * 3 then E.less else E.both
		return fill(line, { a = if a == 1 then "One person is" else capital(num(a)) .. " people are", L = if l == 1 then "One person" else capital(num(l)) .. " people", lt = if l == 1 then "that one's name" else "their names" }) .. (if tail then " " .. tail else "")
	end

	-- ── in the walked city ──
	-- somebody who's alive because of you comes up and says so (LifeStreet stands them there). Each of
	-- them once, and one a year of the life: a thank-you a street would be a queue
	local street = pack.lifeStreet
	if street and street.sources then
		local function met(life: any, th: any): boolean
			local ago = life.age - th.age
			return th.k == "came" and th.urban == true and th.who ~= nil and th.met == nil and (not th.who.kid or ago >= 10)
		end
		table.insert(street.sources, math.min(2, #street.sources + 1), function(_sim: any, life: any): any?
			local st = type(life.fo) == "table" and life.fo or nil
			if not st or st.metAt == life.age or life.flags.world_rewritten then
				return nil
			end
			for i = #st.list, 1, -1 do
				local th = st.list[i]
				if met(life, th) then
					local open = D.STREET.open
					return { key = "saved:" .. th.n, name = th.who.f, kind = "civilian", seed = th.who.f .. th.who.l, open = open[1 + th.n % #open], a = "Talk" }
				end
			end
			return nil
		end)
		street.answers.saved = function(sim: any, life: any, id: string): string?
			local st = state(life)
			local th = F.byN(life, tonumber(id))
			if not th or not met(life, th) or st.metAt == life.age then
				return nil
			end
			-- (nobody says what somebody else has said: each line once before any comes again)
			local say, n = D.STREET.say, st.met or 0
			local text = say[1 + (hash(tostring(life.id)) + n) % #say]
			st.met, st.metAt, th.met = n + 1, life.age, life.age
			sim:changeSanity(life, 3, nil)
			return fill(text, { foF = th.who.f, foWhat = th.who.w }) .. " " .. api.why(life, th)
		end
	end

	-- ── hooks ──
	-- prices, while the city's like that (every shop asks Ways.off, and says why)
	local ways = pack.ways
	if ways and ways.off then
		local off = ways.off
		ways.off = function(life: any, what: string?): (number, string?)
			local n, why = off(life, what)
			local level, s = api.order(life)
			local g = api.given(life)
			if level > 0 then
				n = math.clamp(n - math.max(D.PRICE[level], if g then D.PRICE.given else 0), -0.22, 0.2)
				if n < 0 or not why then
					why = if g then fill(D.GIVEN.price, { place = g.place }) elseif s and s.why then "Prices are up since " .. F.gateName(s.why) .. " broke." else "Prices are up. Half the shops are shut."
				end
			end
			return n, why
		end
	end
	local loops = pack.lifeLoops
	if loops and loops.view then
		local view = loops.view
		loops.view = function(sim: any, life: any): any?
			local v = view(sim, life)
			if v then
				v.choices = api.view(life)
			end
			return v
		end
	end
	local st0 = pack.story
	if st0 then
		local epilogue = st0.epilogue
		st0.epilogue = function(sim: any, life: any): { string }
			local out = if epilogue then epilogue(sim, life) or {} else {}
			local line = api.ending(life)
			if line then
				table.insert(out, math.min(2, #out + 1), line)
			end
			return out
		end
	end
	local variety = pack.variety
	if variety then
		local merged = table.clone(variety.TOKENS or {})
		for k, v in F.TOKENS do
			merged[k] = v
		end
		merged.gStake, merged.gSkip = 1, 1
		variety.TOKENS = merged
		local tokens = variety.tokens
		variety.tokens = function(sim: any, life: any, ctx: any, text: string?)
			tokens(sim, life, ctx, text)
			if text == nil or string.find(text, "{fo", 1, true) or string.find(text, "{gS", 1, true) then
				api.fillTokens(sim, life, ctx)
			end
		end
	end
	local story = pack.lifeStory
	if story then
		local year, after = story.year, story.afterChoice
		story.year = function(sim: any, life: any, report: any, ...)
			year(sim, life, report, ...)
			api.year(sim, life, report)
		end
		story.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any, ...)
			after(sim, life, event, choice, report, ...)
			api.afterChoice(sim, life, event, choice, report)
		end
	end
	return api
end

return F
