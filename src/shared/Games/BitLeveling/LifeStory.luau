--[[
	ONE LIFE, ONE STORY (BitLeveling, ORIGINAL GAME CONTENT): pack.lifeStory. The spine every
	other story hangs off.

	THE CHAPTERS. A life has eight, tied to its age and to the day the orb reads it (CHAPTERS):
		1 Small Things   2 The Orb   3 A Door of Your Own   4 First Through the Door
		5 A Name People Say   6 What It Costs   7 The Long Night   8 What You Leave
	Each has a name and a line (a Hunter's, everyone else's, and a world's with no Gates), two
	STEPS (small things the player can really do, shown as NEXT GOAL), scenes, and a TURNING
	POINT: the card that ends it. Doing the steps brings the turning point sooner and pays; not
	doing them never blocks a life, it comes anyway, later.

	THE CAST. Four people run through all of it: the friend, the rival, the mentor (the made
	people of Variety.luau, who are in every life now) and one person at home. A life is dealt
	one family story of five (Events/Life_Family), one rival story of three (Life_Rival), one
	promise scene of six, one cost of five and city scenes of thirteen, leaning away from what
	this player met in recent lives, so two lives of the same rank tell different stories.
	The older arcs hang off it: the opening mystery pays off in chapter 6, Saltwind falls in 3 or
	4 and the Old Crowns in 5, the question the life is about (Story.luau) runs under all of it.

	CAUSE AND EFFECT. Memory.luau keeps who was helped, walked past, owed and lost, from choices
	and from the Gates. They come back as cards (Events/Life_Echoes), at the tape of a later
	Gate, and all together on the long night: {lsCrew} is who this life helped.

	THE DIRECTOR (api.direct, once a year, after the year's cards are drawn). A year is at most
	three cards (two for a child, one for a baby). The story's own come first, then things that
	were due, then Gates, then chance. What doesn't fit waits for next year. At most ONE card a
	year asks for a plain Gate, and two in any five years (GATE_CAP). A new side story doesn't
	start while two are still going, and in the year of a big arc nothing else comes.

	THE STATE (life.ls, plain data): ch (the chapter), at (a<n> -> the age it began), kin / kinLine,
	rivalLine, plan (this chapter's scenes: { k, at, last, turn }), steps, pages (the Story so
	far), gates (the ages Gates were asked for), used (city scenes met), crew.

	HOOKS (all wrapped here, none in the engine but one line in Sim:ageUp for the director):
	pack.variety (birth, tokens), pack.story (year, epilogue), pack.worldStory.afterChoice,
	pack.opening (check, view, nextGoal), pack.legacy (the box), pack.allyOf.
	tests/life_story_check.luau holds all of it; docs/STORY.md says why.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local Conditions = require(Engine:WaitForChild("Conditions"))
local Effects = require(Engine:WaitForChild("Effects"))
local Memory = require(script.Parent:WaitForChild("Memory"))
local Opening = require(script.Parent:WaitForChild("Opening"))
local OpeningData = require(script.Parent:WaitForChild("OpeningData"))

local LS = {}

LS.TOKENS = {
	lsPal = 1, lsRival = 1, lsMentor = 1, lsKin = 1, lsKinWho = 1, lsKinWhoC = 1, lsKinA = 1, lsKinB = 1, lsKinC = 1, lsPromise = 1, lsRank = 1, lsAgo = 1, lsAgoWords = 1,
	lsCrew = 1, lsCrewShort = 1, lsDid = 1, lsHurt = 1, lsBox = 1, lsHeir = 1, lsHeirC = 1, lsRivalThing = 1,
}

-- h: a licensed Hunter; c: everyone else; q: a world with no Gates in it
LS.CHAPTERS = {
	{ id = "small", h = "Small Things", line = { h = "You're small. The world is one street long.", late = "You're small. The world is one street long, and the sky is only the sky." } },
	{ id = "orb", h = "The Orb", late = "Before the Sky Opened", line = { h = "A ball of glass is about to tell everyone what you're worth. It'll be wrong about most of it.", late = "Nobody has heard of a Gate yet. You're growing up anyway." } },
	{ id = "door", h = "A Door of Your Own", line = { h = "Somebody hands you something, and says: this is yours to look after." } },
	{ id = "first", h = "First Through the Door", c = "First Pay", line = { h = "You know how to do this. You've never done it. Those are different things.", c = "You've got a key, a bag by the door, and somebody who wants the same chair." } },
	{ id = "name", h = "A Name People Say", line = { h = "People have started saying your name when you aren't there. One of them can't stop." } },
	{ id = "cost", h = "What It Costs", line = { h = "Everybody pays for it in the end. It isn't always you who gets the bill." } },
	{ id = "night", h = "The Long Night", line = { h = "There's a red circle on the map, and it's your street. Who's coming?", q = "The river's a hand's width from the top. Who's coming?" } },
	{ id = "leave", h = "What You Leave", line = { h = "One box in the hall won't go anywhere sensible. Somebody has to have it." } },
}
local N = #LS.CHAPTERS
LS.N = N

-- how many cards a year may hold, and Gates among them
LS.BUDGET = { { upTo = 3, n = 1 }, { upTo = 12, n = 2 }, { upTo = 999, n = 3 } }
-- (the family's place: this many years after the last card about them, one of theirs goes before whatever can wait a
-- year. With the Night Carnival, the Shattered Sky and the school's short stories in the same years, one of the
-- family's stood in line and none came in six years of ten between sixteen and eighteen)
LS.HOME = { { upTo = 12, n = 99 }, { upTo = 21, n = 2 }, { upTo = 999, n = 4 } }
LS.GATE_CAP = { perYear = 1, window = 5, inWindow = 2 }
LS.MAX_THREADS = 2

local RIVAL_LINES = { "mirror", "easy", "wound", "nice" }
local RIVAL_THING = { mirror = "the results list, with both your names on it", easy = "half of a test, folded very small", wound = "a bus ticket, from the night of the flood", nice = "your old soup flask, very clean" }
local BOX_KIN = { shop = "The ladle from the shop.", nights = "Forty notes from a fridge.", two = "A stub of chalk.", gran = "The queen of hearts, bent to fit a slipper.", money = "A stapler.", band = "A pair of silver trousers." }
local CITY = { "lc_stairs", "lc_maps", "lc_crocodile", "lc_soup", "lc_porters", "lc_wedding", "lc_q_lift", "lc_lamp", "lc_q_form", "lc_first_day", "lc_q_piano", "lc_radio", "lc_q_night_school" }
LS.CITY = CITY

local function djb(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 4294967296
	end
	return h
end
local function starts(s: any, p: string): boolean
	return type(s) == "string" and string.sub(s, 1, #p) == p
end
local function cap(s: string): string
	return (string.gsub(s, "^%l", string.upper))
end

-- a Hunter with a licence ("h"), a world with no Gates ("q"), or everyone else ("c")
function LS.path(life: any): string
	local f = life.flags or {}
	if f.world_rewritten then
		return "q"
	elseif f.licensed and (life.age or 0) >= 16 and starts(life.form, "hunter_") then -- (a grown Hunter's cards)
		return "h"
	end
	return "c"
end
local function letterOf(life: any): string?
	return string.match(tostring(life.form), "^hunter_(%a)$")
end

-- the age each chapter begins at: the orb's year moves the ones after it
function LS.ages(life: any): { number }
	local R = Opening.rankDayAge(life)
	if R <= 15 then
		return { 0, R, 16, 18, 23, 31, 41, 56 }
	end
	return { 0, 12, R, R + 2, math.max(23, R + 6), math.max(31, R + 12), math.max(41, R + 20), math.max(56, R + 29) }
end
function LS.late(life: any): boolean
	return Opening.rankDayAge(life) > 15
end

function LS.install(pack: any): any
	local api: any = { TOKENS = LS.TOKENS, CHAPTERS = LS.CHAPTERS, N = N, path = LS.path, ages = LS.ages, GATE_CAP = LS.GATE_CAP, CITY = CITY }
	pack.lifeStory = api
	local memory = Memory.install(pack)
	local byId: { [string]: any } = {}
	for _, e in pack.events or {} do
		byId[e.id] = e
	end

	-- NOTHING HURTS ANYONE BEFORE 13: a card that can take a life (a result with a `cause`) never
	-- comes by itself to a child, whatever age its own file says
	for _, e in pack.events or {} do
		local deadly = false
		for _, c in e.choices or {} do
			for _, r in { c.result or false, c.win or false, c.lose or false, c.fled or false } do
				if type(r) == "table" and (r.cause ~= nil or r.die ~= nil) then
					deadly = true
				end
			end
		end
		if deadly and (e.weight or 10) > 0 and ((e.when and e.when.minAge) or 0) < 13 then
			e.when = table.clone(e.when or {})
			e.when.minAge = 13
		end
	end

	local function fits(life: any, id: string?): boolean
		local e = id and byId[id]
		if not e or (life.history and life.history[id]) then
			return false
		end
		return e.when == nil or Conditions.check(e.when, life, pack, { noChance = true }) == true
	end
	-- (a story an earlier life of yours had: a new one comes first while there is one, and of the old
	-- ones the one that's longest ago)
	local function stale(life: any, id: string): number
		local ago = pack.variety and pack.variety.metIn and pack.variety.metIn(life, id)
		if not ago then
			return if life.stale and life.stale[id] then 0.08 else 1
		end
		return 0.002 * math.min(ago, 7) ^ 3
	end

	-- ── the cast ──
	local ROLE_KIND = { pal = "friend", rival = "rival", mentor = "mentor" }
	local function madeRel(life: any, role: string): any
		for _, rel in life.relations or {} do
			if rel.made == role then
				return rel
			end
		end
		return nil
	end
	-- who plays a role right now ("pal", "rival", "mentor", "kin"): their relation, or nil
	function api.cast(sim: any, life: any, role: string): any
		local ls = life.ls
		if role == "kin" then
			return if ls and ls.kin then sim:relationById(life, ls.kin) else nil
		end
		local rel = madeRel(life, role)
		if rel and rel.alive then
			return rel
		end
		-- (someone else has taken the place of a friend or a mentor who is gone)
		local stand = ls and ls.stand and ls.stand[role] and sim:relationById(life, ls.stand[role])
		return if stand and stand.alive then stand else rel
	end
	local function alive(sim: any, life: any, role: string): any
		local rel = api.cast(sim, life, role)
		return if rel and rel.alive then rel else nil
	end
	-- the person is in the life from now on (their own meeting card is not needed any more)
	local function ensure(sim: any, life: any, role: string): any
		local rel = alive(sim, life, role)
		if rel then
			return rel
		end
		local ls = life.ls
		if madeRel(life, role) == nil and life.vary and life.vary.people and life.vary.people[role] then
			rel = sim:addRelation(life, { kind = ROLE_KIND[role], made = role, bond = 50 })
			life.flags["vp_" .. role .. "_met"] = true
			for i = #life.scheduled, 1, -1 do
				if starts(life.scheduled[i].event, "vp_" .. role .. "_") then
					table.remove(life.scheduled, i)
				end
			end
			return rel
		end
		-- (they're gone: the closest one of the same kind takes the place)
		local best = nil
		for _, r in life.relations do
			if r.alive and r.userId == nil and r.kind == ROLE_KIND[role] and (best == nil or (r.bond or 0) > (best.bond or 0)) then
				best = r
			end
		end
		if best then
			ls.stand = ls.stand or {}
			ls.stand[role] = best.id
		end
		return best
	end
	api.ensure = ensure -- (Childhood: the friend at five, the rival at eleven)

	-- ── the deal at birth ──
	local function relOfKind(life: any, kinds: { string }): any
		for _, k in kinds do
			for _, r in life.relations or {} do
				if r.alive and r.kind == k and r.userId == nil then
					return r
				end
			end
		end
		return nil
	end
	local function dealKin(sim: any, life: any, ls: any)
		local o = life.origin
		local parent = relOfKind(life, if Rng.chance(ls, 0.5) then { "mother", "father" } else { "father", "mother" })
		local sib = relOfKind(life, { "sibling" })
		-- (her story says "she": only somebody you call Gran)
		local gran = nil
		for _, r in life.relations or {} do
			if gran == nil and r.alive and r.kind == "grandparent" and r.userId == nil and not (pack.family and starts(pack.family.call(life, r), "Grandpa")) then
				gran = r
			end
		end
		local list, ws = {}, {}
		local function offer(line: string, rel: any, w: number)
			if rel then
				table.insert(list, { line, rel })
				table.insert(ws, w * stale(life, "lsk_" .. line .. "_1"))
			end
		end
		-- (four of these can be a new life's, and each is about a quarter of them: tests/life_story_check asks
		-- that few lives share a family, a rival and a cost)
		offer("band", parent, if o == "wealthy" then 1 elseif o == "road" then 4 else 1.6)
		offer("shop", parent, if o == "shop" then 4 elseif o == "ordinary" or o == "harbor" or o == "porter" then 1 else 0)
		offer("nights", parent, if o == "single" or o == "father" then 4 elseif o == "ordinary" or o == "harbor" then 1 else 0)
		offer("two", sib, if o == "doctor" or o == "military" or o == "crowd" then 4 else 2.6)
		offer("gran", gran, if o == "grandparents" then 6 else 0.8)
		offer("money", parent or relOfKind(life, { "grandparent" }), if o == "wealthy" then 6 else 0)
		if #list == 0 and life.age == 0 then
			-- (nobody any of these is about: there's an older brother or sister after all)
			offer("two", sim:addRelation(life, { kind = "sibling", age = { 2, 5 }, bond = 60 }), 1)
		end
		local total = 0
		for _, w in ws do
			total += w
		end
		if total <= 0 and life.age == 0 and #list > 0 then
			list, ws = {}, {}
			offer("two", sib or sim:addRelation(life, { kind = "sibling", age = { 2, 5 }, bond = 60 }), 1)
		end
		local i = Rng.weighted(ls, ws)
		local pick = i and list[i]
		if pick then
			ls.kinLine, ls.kin = pick[1], pick[2].id
			life.flags["lsk_" .. pick[1]] = true
		end
	end

	local plan: (any, any, number) -> ()
	local makeSteps: (any, any, number) -> ()

	function api.deal(sim: any, life: any)
		local ls: any = { v = 1, rng = Rng.seed(djb(tostring(life.id) .. ":lifestory") + 53), ch = 0, at = {}, plan = {}, steps = {}, pages = {}, gates = {}, used = {} }
		life.ls = ls
		dealKin(sim, life, ls)
		local ws = {}
		for i, line in RIVAL_LINES do
			ws[i] = stale(life, "lsr_" .. line .. "_1")
		end
		ls.rivalLine = RIVAL_LINES[Rng.weighted(ls, ws) or 1]
		-- (the last bus at eight, and what came of it at thirteen: a secret some friends have)
		life.flags.ls_station = if Rng.chance(ls, 0.4 * stale(life, "station_key")) then true else nil
		return ls
	end

	-- ── the scenes of a chapter ──
	-- k: what it is (resolve below), at: the age it's due, last: the latest it comes, turn: it
	-- ends the chapter
	local function slot(ls: any, k: string, at: number, last: number?, turn: boolean?)
		table.insert(ls.plan, { k = k, at = at, last = last or at, turn = turn or nil })
	end
	local function inLine(life: any, prefix: string): boolean
		for _, s in life.scheduled or {} do
			if starts(s.event, prefix) then
				return true
			end
		end
		for _, id in life.queue or {} do
			if starts(id, prefix) then
				return true
			end
		end
		return false
	end
	function plan(_sim: any, life: any, n: number)
		local ls = life.ls
		local late = LS.late(life)
		local a = LS.ages(life)[n]
		local r = function(lo: number, hi: number): number
			return a + Rng.int(ls, lo, hi)
		end
		ls.plan = {}
		if n == 1 then
			slot(ls, "kin1", r(5, 7))
			-- (by ten: the year of eleven is the race's, Childhood)
			slot(ls, "promise", 9, math.min(10, r(10, 11)), true)
		elseif n == 2 then
			if not life.flags.ls_promised and not inLine(life, "ls_promise_") then
				-- (a childhood that was skipped: the promise is made now. One a life: the first one may be standing in line)
				slot(ls, "promise", a + 1)
			end
			if late then
				slot(ls, "rival1", r(1, 2), a + 3, true)
			else
				slot(ls, "walk", a)
				slot(ls, "rival1", a + 1, r(2, 3), true)
			end
		elseif n == 3 then
			if late then
				slot(ls, "walk", a)
			end
			slot(ls, "kin2", a)
			slot(ls, "door", a + 1, a + 1, true)
		elseif n == 4 then
			slot(ls, "pocket", a)
			slot(ls, "city", r(1, 2))
			slot(ls, "rival2", a + 3, r(3, 4), true)
		elseif n == 5 then
			slot(ls, "city", r(1, 2))
			slot(ls, "city", r(3, 4))
			slot(ls, "rival3", a + 5, r(5, 6), true)
		elseif n == 6 then
			slot(ls, "kin3", r(1, 2))
			slot(ls, "city", r(3, 4))
			slot(ls, "cost", a + 5, r(5, 7), true)
		elseif n == 7 then
			slot(ls, "city", r(2, 3))
			slot(ls, "forecast", r(4, 5))
			slot(ls, "city", r(6, 7))
			slot(ls, "night", a + 8, r(8, 11), true)
		elseif n == 8 then
			slot(ls, "rivalEnd", r(1, 3))
			slot(ls, "box", if late then a + 3 else r(4, 5))
			slot(ls, "last", if late then a + 4 else a + 6, if late then a + 6 else r(7, 10), true)
		end
		table.sort(ls.plan, function(x: any, y: any)
			return x.at < y.at
		end)
	end

	-- the crew: who comes on the long night, and why (from this life's own people and memories)
	-- (an age in words: "nineteen")
	local ONES = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen" }
	local TENS = { [2] = "twenty", [3] = "thirty", [4] = "forty", [5] = "fifty", [6] = "sixty", [7] = "seventy", [8] = "eighty", [9] = "ninety" }
	local function years(n: number): string
		if ONES[n] then
			return ONES[n]
		end
		local t = TENS[n // 10]
		return if not t then tostring(n) elseif n % 10 == 0 then t else t .. "-" .. ONES[n % 10]
	end
	local function crewOf(sim: any, life: any): any
		local asked = life.flags.ls_fc_people == true
		local list = {}
		local seen: { [string]: boolean } = {}
		local function come(name: string?, why: string, rel: any?)
			if name and not seen[name] and #list < 24 then
				seen[name] = true
				table.insert(list, { name = name, why = why, rel = if rel then rel.id else nil })
			end
		end
		local quiet = life.flags.world_rewritten == true
		local pal, rival, mentor = alive(sim, life, "pal"), alive(sim, life, "rival"), alive(sim, life, "mentor")
		-- KEY: who does one thing only they can do, that night and in its Gate (at most three; the
		-- edge is MainStories.night). GAP: the empty place, whose it was, and when you emptied it
		local key: { any } = {}
		local function hand(rel: any, does: string, says: string, help: string)
			if #key < 3 then
				table.insert(key, { name = rel.first, does = does, says = says, help = help })
			end
		end
		if pal and (pal.bond or 0) >= 35 then
			come(pal.first, "who promised", pal)
			hand(pal, "led the children out by the way only you two know", "I've got the children. Our way. You know the one.", "guard")
		end
		if rival and life.flags.ls_rival_ally then
			come(rival.first, "already arguing about where to stand", rival)
			hand(rival, "held the left all night, and argued the whole time", "I'm on the left. You always forget your left.", "guard")
		elseif rival and life.flags.ls_rival_even then
			come(rival.first, "who says they were just passing", rival)
			hand(rival, "held the left all night, and never mentioned it again", "I was passing. I'm on the left. Don't make it a thing.", "guard")
		end
		-- (family comes because it's family: it doesn't make a street of it)
		local kin = alive(sim, life, "kin")
		local home = 0
		if kin and (kin.age or 30) >= 16 and (kin.bond or 0) >= 50 and not seen[kin.first] then
			come(kin.first, "with everybody's coats", kin)
			hand(kin, "counted everybody, twice, out loud", "Everybody's coat is on somebody. Go. I'm counting.", "mana")
			home = 1
		end
		for _, x in Memory.find(life, { k = { "saved", "debt", "kind" } }) do
			local rel = x.rel and sim:relationById(life, x.rel)
			local grown = not x.kid or life.age - x.age >= 9
			local near = rel ~= nil or (asked and x.n % 3 ~= 0) or (x.n % 4 == 0)
			if grown and near and (rel == nil or rel.alive) then
				local why = if x.k == "saved" then "who you got out of " .. (x.where or "a Gate")
					elseif x.k == "debt" then "who carried you out of " .. (x.where or "a Gate") .. ", once"
					else (x.what or "someone you helped")
				come(x.who, why, rel)
			end
		end
		if mentor and (mentor.age or 0) < 80 then
			come(mentor.first, "with a whistle", mentor)
			hand(mentor, "blew the whistle, and the whole street turned round", "One whistle, stop. Two, run. Like I taught you.", "mana")
		end
		if life.flags.gd_member and not quiet then
			come("half your guild", "in odd socks")
		end
		-- (it's people that count: a guild is its job, and everyone who holds something against you
		-- is somebody who told somebody else not to come)
		local hands = #list + (if life.flags.ls_fc_drill then 1 else 0) + (if life.flags.ls_fc_doors then 1 else 0)
		if life.flags.gd_member and not quiet then
			hands -= 1
		end
		hands -= #Memory.find(life, { k = "grudge" }) + home
		local size = if hands >= 6 then "many" elseif #list - home >= 2 then "few" else "none"
		local gap = nil
		local function whenHurt(who: string): string
			local x = Memory.find(life, { k = "grudge", who = who })[1]
			return if x then "at " .. years(x.age) else "years ago"
		end
		if rival and life.flags.ls_rival_enemy then
			gap = string.format("Nobody's on the left. That was %s's place. You sent them away %s.", rival.first, whenHurt(rival.first))
		end
		for _, th in (life.back and life.back.list) or {} do
			if gap == nil and th.t == "chair" and th.k == "away" then
				gap = string.format("Nobody's come from %s's house. You stayed away, at %s.", th.who, years(th.said))
			end
		end
		if gap == nil and pal and (pal.bond or 0) < 35 then
			gap = string.format("%s isn't here. You stopped ringing, and so did they.", pal.first)
		end
		-- the words
		local names = {}
		for i = 1, math.min(3, #list) do
			table.insert(names, list[i].name)
		end
		local short = if #names == 0 then "nobody" elseif #names == 1 then names[1] else table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
		local text
		if size == "none" then
			text = if #list == 1 then string.format("You look round. There's %s. And there's you. That's everyone.", list[1].name)
				elseif #list == 2 then string.format("You look round. There's %s, and %s. And there's you. That's everyone.", list[1].name, list[2].name)
				else "You look round for the others. There's a dog, and a street light, and you."
		else
			local parts = {}
			local used = 0
			for i = 1, math.min(3, #list) do
				local bit = list[i].name .. ", " .. list[i].why .. "."
				if used + #bit <= (if gap then 110 else 170) then
					used += #bit
					table.insert(parts, bit)
				end
			end
			text = "You look round. " .. table.concat(parts, " ")
			local more = #list - #parts
			if more > 0 then
				text ..= string.format(" And %d more behind them.", more)
			end
		end
		if gap then
			text ..= " " .. gap
		end
		-- (what the first two of them did, for the end of whatever you chose)
		local did = ""
		for i = 1, math.min(2, #key) do
			did ..= " " .. key[i].name .. " " .. key[i].does .. "."
		end
		return { size = size, text = text, short = short, list = list, key = key, gap = gap, did = did }
	end
	api.crewOf = crewOf

	-- one of the ways a scene can happen (<id>, <id>_2, <id>_3: Events/Life_Chapters, Life_More), leaning away from recent lives'
	local function oneOf(life: any, id: string): string?
		local ids, ws = {}, {}
		for _, x in { id, id .. "_2", id .. "_3" } do
			if fits(life, x) then
				table.insert(ids, x)
				table.insert(ws, stale(life, x))
			end
		end
		return ids[Rng.weighted(life.ls, ws) or 1]
	end
	local function goneOrGrudge(rel: any): boolean
		return rel == nil or not rel.alive
	end
	-- a scene's key as a card this life can have right now (nil: it passes)
	local function resolve(sim: any, life: any, k: string): string?
		local ls = life.ls
		local f = life.flags
		local path = LS.path(life)
		if k == "kin1" or k == "kin2" or k == "kin3" then
			local line = ls.kinLine
			if not line then
				return nil
			end
			local rel = api.cast(sim, life, "kin")
			if goneOrGrudge(rel) then
				return if life.age >= 10 and k ~= "kin1" and fits(life, "lsk_gone") then "lsk_gone" else nil
			end
			local base = "lsk_" .. line .. "_" .. string.sub(k, 4)
			for _, id in { base, base .. "a", base .. "b" } do
				if fits(life, id) then
					return id
				end
			end
			return nil
		elseif k == "promise" then
			if life.flags.ls_promised or inLine(life, "ls_promise_") or not ensure(sim, life, "pal") then
				return nil
			end
			local ids, ws = {}, {}
			for i = 1, 6 do
				local id = "ls_promise_" .. i
				if fits(life, id) then
					table.insert(ids, id)
					table.insert(ws, stale(life, id))
				end
			end
			return ids[Rng.weighted(ls, ws) or 1]
		elseif k == "walk" then
			local pal = ensure(sim, life, "pal")
			local day = life.gw and life.gw.rankDay
			local r = day and day.rank
			if not pal or not r then
				return nil
			end
			-- (the friend is read the same week: what they got is part of the story)
			local id
			if r >= 3 then
				id, pal.rank = "ls_walk_high", 1
			elseif Rng.chance(ls, 0.5) then
				id, pal.rank = "ls_walk_low", 3
			else
				id, pal.rank = "ls_walk_same", r
			end
			return oneOf(life, id)
		elseif k == "rival1" or k == "rival2" or k == "rival3" then
			local rival = if k == "rival1" then ensure(sim, life, "rival") else alive(sim, life, "rival")
			local id = "lsr_" .. ls.rivalLine .. "_" .. string.sub(k, 6)
			return if rival and fits(life, id) then id else nil
		elseif k == "rivalEnd" then
			if not alive(sim, life, "rival") then
				return nil
			end
			for _, id in { "lsr_end_ally", "lsr_end_even", "lsr_end_enemy" } do
				if fits(life, id) then
					return oneOf(life, id)
				end
			end
			return nil
		elseif k == "door" or k == "pocket" then
			ensure(sim, life, "mentor")
			local id = "ls_" .. k .. "_" .. (if path == "h" then "h" elseif path == "q" or life.year < 1 then "q" else "c")
			return oneOf(life, id)
		elseif k == "city" then
			local ids, ws = {}, {}
			for _, id in CITY do
				if fits(life, id) then
					table.insert(ids, id)
					table.insert(ws, stale(life, id))
				end
			end
			return ids[Rng.weighted(ls, ws) or 1]
		elseif k == "cost" then
			local ids, ws = {}, {}
			local function offer(id: string, w: number)
				if w > 0 and fits(life, id) then
					table.insert(ids, id)
					table.insert(ws, w * stale(life, id))
				end
			end
			local pal, mentor, kin = alive(sim, life, "pal"), alive(sim, life, "mentor"), alive(sim, life, "kin")
			-- (what it costs comes from how you've lived: who you're close to, how many Gates, how home is)
			local hunts = path == "h" and math.min(1.5, ((life.gw and life.gw.counts and life.gw.counts.raids) or 0) / 8) or 0
			local bar = type(life.loops) == "table" and life.loops.bar or {}
			offer("ls_cost_pal", if pal then (if (pal.bond or 0) >= 70 then 1.6 else 0.9) else 0)
			-- (someone who put a rookie on the tape goes back in for people, too)
			offer("ls_cost_mentor", if mentor and path == "h" and (life.history.ls_door_h or life.history.ls_door_h_2 or life.history.ls_door_h_3) then 1.2 else 0)
			offer("ls_cost_street", 1)
			offer("ls_cost_hand", if path == "h" and kin then 0.6 + hunts else 0)
			offer("ls_cost_seat", if kin then 0.8 + hunts * 0.6 + (if (bar.home or 50) < 45 then 0.8 else 0) else 0)
			offer("ls_cost_two", if kin then (if f.ls_rival_ally then 2 else 1) else 0)
			if #ids == 0 then
				offer("ls_cost_quiet", if ensure(sim, life, "pal") then 1 else 0)
			end
			return ids[Rng.weighted(ls, ws) or 1]
		elseif k == "cost2" then
			local id = tostring(ls.cost) .. "_2"
			local needs = if ls.cost == "ls_cost_pal" or ls.cost == "ls_cost_quiet" then "pal" elseif ls.cost == "ls_cost_two" or ls.cost == "ls_cost_seat" then "kin" else nil
			return if (needs == nil or alive(sim, life, needs)) and fits(life, id) then id else nil
		elseif k == "forecast" then
			local id = if path == "q" then "ls_forecast_q" else "ls_forecast"
			return oneOf(life, id)
		elseif k == "night" then
			local pk = if f.ls_pk_whistle then "whistle" elseif f.ls_pk_empty then "empty" else "photo"
			local id = if path == "h" then "ls_night_" .. tostring(letterOf(life)) .. "_" .. pk elseif path == "q" then "ls_night_q_" .. pk else "ls_night_civ_" .. pk
			if not fits(life, id) then
				return nil
			end
			local crew = crewOf(sim, life)
			ls.crew = crew
			f.ls_crew_many = if crew.size == "many" then true else nil
			f.ls_crew_few = if crew.size == "few" then true else nil
			f.ls_crew_none = if crew.size == "none" then true else nil
			-- who gets hurt when there aren't enough hands
			local hurt = nil
			for i = #crew.list, 1, -1 do
				if crew.list[i].name ~= "half your guild" then
					hurt = crew.list[i].name
					break
				end
			end
			ls.hurt = if crew.size == "none" then nil else hurt
			return id
		elseif k == "morning" then
			for _, id in { "ls_morning_many", "ls_morning_few", "ls_morning_none" } do
				if fits(life, id) then
					return oneOf(life, id)
				end
			end
			return nil
		elseif k == "box" then
			f.ls_has_pal = if alive(sim, life, "pal") then true else nil
			return oneOf(life, "ls_box")
		elseif k == "last" then
			return oneOf(life, "ls_last")
		end
		return nil
	end

	-- ── the steps: small things to do, two a chapter ──
	local STAT_WORD = { strength = "Strength", agility = "Agility", intelligence = "Intelligence", charisma = "Charisma", willpower = "Willpower", vitality = "Vitality" }
	local function talkedSince(rel: any, from: number): boolean
		for _, at in rel.talked or {} do
			if at >= from then
				return true
			end
		end
		return false
	end
	-- how far a step is: have, need
	function api.progress(sim: any, life: any, s: any): (number, number)
		if s.k == "talk" then
			local rel = s.rel and sim:relationById(life, s.rel)
			return if rel and talkedSince(rel, s.from) then 1 else 0, 1
		elseif s.k == "people" then
			local n = 0
			for _, rel in life.relations do
				if talkedSince(rel, s.from) then
					n += 1
				end
			end
			return n, s.need
		elseif s.k == "do" then
			local n = 0
			for _, at in life.actUsed or {} do
				if at >= s.from then
					n += 1
				end
			end
			return n, s.need
		elseif s.k == "stat" then
			return life.stats[s.key] or 0, s.need
		elseif s.k == "job" then
			return if life.career then math.min(s.need, (life.career.years or 0) + 1) else 0, s.need
		elseif s.k == "promote" then
			return if life.career and ((life.career.rank or 1) > (s.base or 1) or life.career.id ~= s.job) then 1 else 0, 1
		elseif s.k == "money" then
			return math.max(0, life.money or 0), s.need
		elseif s.k == "gate" then
			return math.max(Opening.gatesCleared(life), (life.tally and life.tally.bossesBeaten) or 0), s.need
		elseif s.k == "guild" then
			local gd = life.gd
			return if (gd and gd.guild ~= nil) or life.flags.gd_member or life.flags.sgg_own then 1 else 0, 1
		end
		return 1, 1
	end
	function makeSteps(sim: any, life: any, n: number)
		local ls = life.ls
		ls.steps = {}
		local path = LS.path(life)
		local from = life.age
		local function talk(role: string, why: string): any
			local rel = alive(sim, life, role)
			if not rel or rel.userId then
				return nil
			end
			return { k = "talk", rel = rel.id, from = from, text = "Spend time with " .. rel.first, why = why .. " People tab." }
		end
		local function stat(add: number, why: string): any
			-- (the one this life leans on: what it's already good at opens doors later)
			local best, v = "strength", -1
			for _, key in { "strength", "agility", "intelligence", "charisma", "willpower" } do
				if (life.stats[key] or 0) > v then
					best, v = key, life.stats[key] or 0
				end
			end
			local need = math.min(sim:statCap(life, best), v + add)
			return if need > v then { k = "stat", key = best, need = need, text = string.format("Raise %s to %d", STAT_WORD[best], need), why = why } else nil
		end
		local a: any, b: any = nil, nil
		if n == 1 then
			a = { k = "do", need = 3, from = 5, text = "Try 3 different things in DO", why = "You don't know what you're good at yet." }
			b = talk("kin", "They've had a long week.")
		elseif n == 2 then
			a = talk("pal", "You promised.")
			b = stat(2, "The orb reads what's there. So put something there.")
		elseif n == 3 then
			a = talk("kin", "They've been trying to tell you something.")
			b = if path == "h" then stat(3, "Nobody hands you a bag you can't lift.") else { k = "job", need = 1, text = "Get a job", why = "DO, then Work. Somebody has to pay for dinner." }
		elseif n == 4 then
			a = talk("mentor", "They never ring. That doesn't mean they don't wait.")
			b = if path == "h" and select(1, api.progress(sim, life, { k = "gate", need = 1 })) < 1 then { k = "gate", need = 1, text = "Clear your first Gate", why = (alive(sim, life, "mentor") and alive(sim, life, "mentor").first or "Your mentor") .. " will be at the tape. Enter City, find a Gate, step out of the red marks." }
				elseif path == "h" then stat(4, "There's one place on the team, and two names.")
				else { k = "job", need = 2, text = "Keep a job for 2 years", why = "Anyone can start one." }
		elseif n == 5 then
			local inGuild = select(1, api.progress(sim, life, { k = "guild" })) == 1
			a = if path == "h" and not inGuild then { k = "guild", need = 1, text = "Join a guild, or found one", why = "A name needs somewhere to hang its coat. Invites come in ALERTS." }
				elseif life.career then { k = "promote", need = 1, base = life.career.rank or 1, job = life.career.id, text = "Get promoted, or move on", why = "They already say your name. Make it cost them." }
				else { k = "people", need = 3, from = from, text = "See 3 of your people", why = "People tab. A name is made of people saying it." }
			b = talk("rival", "Better to know what they're up to.")
		elseif n == 6 then
			a = talk("kin", "Go while it's nothing. Don't wait till it's something.")
			b = { k = "people", need = 3, from = from, text = "See 3 of your people", why = "People tab. You'll want to have done it." }
		elseif n == 7 then
			a = { k = "people", need = 4, from = from, text = "See 4 of your people", why = "People tab. Whoever you keep is who comes." }
			b = stat(4, if path == "q" then "It's a lot of sandbags." else "It'll come at night, and it'll be big.")
		elseif n == 8 then
			a = { k = "people", need = 2, from = from, text = "Visit 2 old friends", why = "People tab. There's nothing you have to do there." }
			b = talk("pal", "It's been too long. It's always been too long.")
		end
		for _, s in { a or false, b or false } do
			if s then
				table.insert(ls.steps, s)
			end
		end
		if #ls.steps == 0 then
			table.insert(ls.steps, { k = "people", need = 1, from = from, text = "See one of your people", why = "People tab." })
		end
	end

	local STEP_PAY = { { sanity = 2, luck = 1 }, { sanity = 2, charisma = 1 }, { sanity = 2, willpower = 1 }, { sanity = 2, intelligence = 1 } }
	local function stepsDone(ls: any): boolean
		for _, s in ls.steps or {} do
			if not s.done then
				return false
			end
		end
		return true
	end
	local function checkSteps(sim: any, life: any, report: any)
		local ls = life.ls
		for i, s in ls.steps or {} do
			if not s.done then
				local have, need = api.progress(sim, life, s)
				if have >= need then
					s.done = life.age
					if report then
						local pay = table.clone(STEP_PAY[(ls.ch + i) % #STEP_PAY + 1])
						local text = string.format("%s: done.", s.text)
						pay.log = text
						local before = #report.entries
						Effects.apply(sim, life, pay, report)
						for j = #report.entries, before + 1, -1 do
							if report.entries[j].text == text then
								report.entries[j].celebrate = "goal"
								report.entries[j].banner = text
								break
							end
						end
					end
				end
			end
		end
	end

	-- ── a chapter begins ──
	function api.chapterName(life: any, n: number): string
		local c = LS.CHAPTERS[n]
		local path = LS.path(life)
		if LS.late(life) and c.late then
			return c.late
		end
		return (c :: any)[path] or c.h
	end
	function api.chapterLine(life: any, n: number): string
		local l: any = LS.CHAPTERS[n].line
		if LS.late(life) and l.late then
			return l.late
		end
		return l[LS.path(life)] or l.h
	end
	local function begin(sim: any, life: any, n: number, report: any?)
		local ls = life.ls
		ls.ch = n
		ls.at["a" .. n] = life.age
		ls.turned = nil
		if n == 2 or n == 3 then
			ensure(sim, life, "pal")
		end
		plan(sim, life, n)
		makeSteps(sim, life, n)
		if report then
			sim:push(life, report, { kind = "chapter", word = "Chapter", num = tostring(n), index = n, title = api.chapterName(life, n), text = api.chapterLine(life, n) })
		end
	end
	-- a life from before this existed, or one that starts grown: it joins at its own chapter
	local function join(sim: any, life: any): any
		local ls = life.ls
		if type(ls) ~= "table" then
			ls = api.deal(sim, life)
		end
		if (ls.ch or 0) == 0 then
			local a = LS.ages(life)
			local n = 1
			for i = 1, N do
				if life.age >= a[i] then
					n = i
				end
			end
			begin(sim, life, n, nil)
			for i = #ls.plan, 1, -1 do
				-- (what's behind it stays behind it)
				if ls.plan[i].last < life.age then
					table.remove(ls.plan, i)
				end
			end
		end
		return ls
	end
	api.join = join

	-- ── once a year ──
	local function queued(life: any, id: string): boolean
		if life.pending == id or table.find(life.queue, id) then
			return true
		end
		for _, s in life.scheduled do
			if s.event == id then
				return true
			end
		end
		return false
	end
	local function memWaiting(life: any): boolean
		if starts(life.pending, "mem_") then
			return true
		end
		for _, id in life.queue do
			if starts(id, "mem_") then
				return true
			end
		end
		for _, s in life.scheduled do
			if starts(s.event, "mem_") then
				return true
			end
		end
		return false
	end
	local ECHO = {
		saved = { "mem_saved_1", "mem_saved_3", "mem_saved_2", "mem_saved_4" }, left = { "mem_left_1", "mem_left_2" }, debt = { "mem_debt_1", "mem_debt_2" },
		passed = { "mem_passed_1", "mem_passed_2" }, kind = { "mem_kind_1", "mem_kind_2", "mem_kind_3", "mem_kind_4", "mem_kind_5" },
		grudge = { "mem_grudge_1", "mem_grudge_2" }, lost = { "mem_lost_1", "mem_lost_2", "mem_lost_3" },
		savedKid = { "mem_saved_kid", "mem_saved_kid_2" }, kindKid = { "mem_kind_kid", "mem_kind_kid_2" },
	}
	-- (which way somebody comes back: one this player never had, or the one from longest ago. What an earlier life had just
	-- before this one doesn't come at all: there are others to remember)
	local function back(life: any, ways: { string }): string?
		local ids = {}
		for _, id in ways do
			if fits(life, id) then
				table.insert(ids, id)
			end
		end
		if #ids > 0 and pack.variety and pack.variety.least then
			ids = pack.variety.least(life, ids)
			if (pack.variety.metIn(life, ids[1]) or 9) <= 1 then
				return nil
			end
		end
		return if #ids > 0 then ids[Rng.int(life.ls, 1, #ids)] else nil
	end
	local function echo(sim: any, life: any): boolean
		local ls = life.ls
		local m = Memory.state(life)
		if life.age < 14 or memWaiting(life) or life.age - (m.echoAge or -9) < 2 or not Rng.chance(ls, 0.6) then
			return false
		end
		for _, x in Memory.find(life, { unused = true, minAgo = 1 }) do
			local ago = life.age - x.age
			local id = nil
			local own = x.k == "grudge" or x.k == "lost" or x.k == "passed"
			local rel = x.rel and sim:relationById(life, x.rel)
			if x.rel and not own then
				id = nil -- (someone you see every week doesn't stop you in a market)
			elseif x.k == "grudge" and rel and not rel.alive then
				id = nil
			elseif x.kid and ago >= 8 then
				id = back(life, ECHO.savedKid)
			elseif x.kid and x.k == "kind" and ago >= 1 and ago <= 6 then
				id = back(life, ECHO.kindKid)
			elseif not x.kid and ago >= 2 then
				id = back(life, ECHO[x.k] or {})
			end
			if id then
				m.now = x.n
				m.echoAge = life.age
				x.used = life.age
				table.insert(life.scheduled, { event = id, age = life.age })
				return true
			end
		end
		return false
	end

	-- the older arcs are part of the same story: how each ended is a line on its chapter's page
	local ISLE = { "Saltwind: you got thirty children off the island.", "Saltwind: the pier was lost. The radio still works." }
	local CROWN = { "The Old Crowns came. You were the voice that warned your younger self.", "The Old Crowns came. You walked between the dark shelters all night." }
	local function arcPages(sim: any, life: any)
		local ls = life.ls
		local f = life.flags
		ls.told = ls.told or {}
		local function tell(key: string, line: string?)
			if line and line ~= "" and not ls.told[key] then
				ls.told[key] = life.age
				api.page(sim, life, line)
			end
		end
		if f.ot_done and life.op and life.op.thread then
			local t = OpeningData.THREADS[life.op.thread]
			local k = life.op.keep and OpeningData.KEEPSAKES[life.op.keep]
			tell("ot", t.name .. ": you got to the end of it." .. (if k then " You kept " .. string.lower(k.name) .. "." else ""))
		end
		if f.ws_isle_end then
			if f.ws_salt_3 and not ls.told.isle then
				-- (whoever went comes home: it's a rescue, whatever became of the pier)
				tell("islePal", (if f.ws_isle_sealed then "{lsPal} came home on the ferry with thirty children" else "{lsPal} came home in a life raft") .. ", and no hat.")
			end
			tell("isle", if f.ws_isle_sealed then ISLE[1] else ISLE[2])
		end
		if f.ws_crown_end then
			tell("crown", if f.ws_crown_sealed then CROWN[1] else CROWN[2])
		end
		for _, id in (pack.story and pack.story.arcOrder) or {} do
			if f["arc_" .. id .. "_done"] and not ls.told["arc_" .. id] then
				ls.told["arc_" .. id] = life.age
				for _, e in pack.story.arcs[id].endings do
					if f[e.flag] and e.line and e.line ~= "" then
						api.page(sim, life, e.line)
						break
					end
				end
			end
		end
	end

	function api.year(sim: any, life: any, report: any)
		if not life.alive then
			return
		end
		local ls = join(sim, life)
		arcPages(sim, life)
		memory.digest(sim, life)
		-- someone of the four has died since last year: the life remembers
		ls.gone = ls.gone or {}
		for _, role in { "pal", "rival", "mentor", "kin" } do
			local rel = if role == "kin" then api.cast(sim, life, "kin") else madeRel(life, role)
			if rel and not rel.alive and not ls.gone["r" .. rel.id] then
				ls.gone["r" .. rel.id] = life.age
				if #Memory.find(life, { k = "lost", rel = rel.id }) == 0 then
					memory.add(sim, life, { k = "lost", rel = rel.id, by = "years" })
				end
			end
		end
		-- the next chapter: at its age, once this one has turned (or its time is long up)
		local a = LS.ages(life)
		local n = ls.ch
		if n < N and life.age >= a[n + 1] then
			begin(sim, life, n + 1, report)
		end
		-- its scenes: at most one of its own a year, the turning point sooner when the steps are done
		local done = stepsDone(ls)
		for i, s in ls.plan do
			local due = life.age >= s.last or (life.age >= s.at and (not s.turn or done))
			if due then
				table.remove(ls.plan, i)
				local id = resolve(sim, life, s.k)
				if id and not queued(life, id) then
					if s.k == "city" then
						table.insert(ls.used, id)
					elseif s.k == "cost" then
						ls.cost = id
						ls.costAge = life.age
						slot(ls, "cost2", life.age + 2)
					end
					table.insert(life.scheduled, { event = id, age = life.age })
				end
				if s.turn then
					ls.turned = life.age
				end
				return
			end
		end
		echo(sim, life)
	end

	-- ── the director: what a year holds ──
	local BIG = { "ws_isle_", "ws_crown_" }
	local MUST = { "bd_", "ga_", "cv_", "sy_", "ws_isle_", "ws_crown_", "cn_", "aw_", "rd_", "ls_", "lsk_", "lsr_", "ms_", "mk_", "ws_fam_", "fyl_", "fyb_", "ot_", "sp_", "station_", "llw_rev_", "lls_results", "llt_", "sg_mon_", "mr_rakan_", "mr_sillad_", "mr_querehsha_", "mr_legia_", "mr_tarnak_", "tl_", "ch_echo_", "tide_" } -- (the last six but one: a crown and its reign, eighteen years of it. It waited behind the small stories and never ended. tl_: a story you play, dealt for these very years: Tales. ch_echo_: what you did as a child, back again: Childhood. tide_: the boat in your lunchbox at three: with one place a year for all that was due, the next part of it came when you were thirteen. ga_: the one that got away has somebody of yours: it waits for no small story, GotAwayCards)
	-- (of those, the ones that lose nothing by waiting a year, when it's already a full one)
	local PATIENT = { "ot_", "sp_", "lsr_", "lsk_", "ls_", "ms_", "tl_", "ch_echo_", "tide_" }
	-- (and the story that began over your cot: its second part is about Rank Day, so it's told that year)
	local PRESSING = { "ls_walk_", "ls_night_", "ls_morning_", "ot_locket_1", "ot_letter_1", "ot_licence_1", "ot_mark_1", "ot_compass_1" }
	local LONG = { "cv_", "sy_", "ms_", "mk_" }
	local RIGHT = { "cn_", "ws_", "ot_", "aw_", "rd_", "sp_", "ls", "station_" }
	local STORY = { "ws_salt_", "lc_", "mem_", "rt_", "bn_lost", "fo_" }
	-- (a card about somebody close, Bonds: it takes the room that's left once everything that was due has
	-- had its turn, and none at all in a year with a card in line that can open or shut a door. A door is
	-- what makes this life another one. After three years in line it has its turn all the same, and after
	-- five it's let go: Bonds deals it again if the two of you are still where it finds you. The day
	-- somebody Bound dies waits for nothing)
	local GIVES_WAY = { "bn_" }
	local function has(t: any, depth: number): boolean
		if type(t) ~= "table" or depth > 6 then
			return false
		end
		if type(t.door) == "table" then
			return true
		end
		for _, v in t do
			if has(v, depth + 1) then
				return true
			end
		end
		return false
	end
	-- a card that comes to every life by itself, or another telling of one (Variety.retell: "<id>_r2")
	local function alwaysComes(id: string): boolean
		local e = byId[id]
		local base = e and not e.always and string.match(id, "^(.+)_r%d$")
		local first = base and byId[base] or e
		return first ~= nil and first.always == true
	end
	-- (asked in play, not at load: Ways hangs most of the doors on the cards after this file is done)
	local opens: { [string]: boolean } = {}
	function api.opensDoor(id: string): boolean
		if opens[id] == nil then
			opens[id] = byId[id] ~= nil and has(byId[id].choices, 0)
		end
		return opens[id]
	end
	local GATES = { "hw_", "bl_practice_", "ws_inv_", "ws_far_", "jr_cr_", "tq_beast_" }
	local TIMED = { "tq_year_", "ws_case_", "ws_far_", "arc_" } -- (they say how long it's been)
	local FLAVOUR = { "vi_", "vn_", "vb_", "vg_", "ve_", "vw_", "vj_", "acx_" }
	local function any(id: string, list: { string }): boolean
		for _, p in list do
			if starts(id, p) then
				return true
			end
		end
		return false
	end
	-- does this card ask for a plain Gate?
	function api.asksGate(id: string): boolean
		return any(id, GATES) and not (starts(id, "ws_far_") and string.find(id, "_thanks", 1, true) ~= nil)
	end
	function api.isOwn(id: string): boolean
		return any(id, { "ls_", "lsk_", "lsr_", "lc_", "mem_", "rt_", "wy_", "ms_", "mk_", "bn_", "fy_", "fyl_", "fyb_", "fo_", "cv_", "sy_" })
	end
	-- a Gate card that isn't coming: the year forgets it was about to
	local function dropGate(life: any, id: string)
		life.flags["hw_on_" .. id] = nil
		if life.gw and life.gw.byEvent then
			life.gw.byEvent[id] = nil
		end
	end
	-- (the life's own yearly card, LifeLoops: it is no story, and never takes a story's place)
	local function isLoop(id: string): boolean
		return pack.lifeLoops ~= nil and pack.lifeLoops.META[id] ~= nil
	end
	-- something new, in turn: somebody (the next part of a person you've met, before a new one), then
	-- something that happens in the city or at home
	local TURN = { { "ns_", "nm_" }, { "wl_" } }
	local isNew = {}
	for i, set in TURN do
		isNew[i] = {}
		for k, want in set do
			isNew[i][k] = function(e: any): boolean
				return string.sub(e.id, 1, 3) == want
			end
		end
	end
	local function turnOf(life: any): number
		return (life.ls.news or 0) % #TURN + 1
	end
	local function threadsRunning(sim: any, life: any): number
		local ix = sim.focusIndex
		if not ix then
			return 0
		end
		local seen, n = {}, 0
		for _, s in life.scheduled do
			if (s.age or 0) <= life.age + 5 and type(s.event) == "string" and not any(s.event, MUST) and not api.isOwn(s.event) and not any(s.event, FLAVOUR) and not isLoop(s.event) then
				local t = ix.threadOf[s.event] or s.event
				if not seen[t] then
					seen[t] = true
					n += 1
				end
			end
		end
		return n
	end
	api.threadsRunning = threadsRunning
	function api.budget(life: any): number
		for _, row in LS.BUDGET do
			if life.age <= row.upTo then
				return row.n
			end
		end
		return 3
	end
	-- which cards to look for when nothing new has come for three years
	-- (Sim.ageUp asks for one of them on top of the year's own)
	function api.people(_sim: any, life: any): any
		local ls = life.ls
		if not ls or life.age < 14 or life.age - (ls.began or 0) < 3 then
			return nil
		end
		return isNew[turnOf(life)]
	end
	-- (the same questions Sim.advance asks before it shows a card)
	local function stillFits(sim: any, life: any, e: any): boolean
		if e.story and life.story ~= e.story then
			return false
		end
		local had = e.group and life.groups and life.groups[e.group]
		if had ~= nil and had ~= e.id then
			return false
		end
		return e.when == nil or (Conditions.check(e.when, life, sim.pack, { noChance = true }))
	end
	-- is this card the next part of something the life is in the middle of? (Engine/Focus knows which
	-- cards are one story; the signs before Saltwind are asked for one by one, WorldStory)
	local function underWay(sim: any, life: any): (string) -> boolean
		local ix, told = sim.focusIndex, {}
		for id in (ix and life.history) or {} do
			local t = ix.threadOf[id]
			if t then
				told[t] = true
			end
		end
		return function(id: string): boolean
			local t = ix and ix.threadOf[id]
			return (t ~= nil and told[t] == true) or starts(id, "ws_salt_")
		end
	end
	-- (how many years something may stand in line before it has begun. Five years on, whoever it was
	-- about has moved on, and there is always another; one of the family's is about how things are at
	-- home now, and Family.luau finds the next one. What has begun is told, however long it takes)
	LS.LET_GO = { family = 3, other = 5 }
	function api.direct(sim: any, life: any)
		local ls = life.ls
		if not ls or not life.alive or #life.queue == 0 then
			return
		end
		local going = underWay(sim, life)
		local must, story, due, gates, chance, loops, close = {}, {}, {}, {}, {}, {}, {}
		local door = false
		local gone, line = {}, {} :: { [string]: boolean }
		local big = false
		local deals = ls.wait or {}
		local seen: { [string]: boolean } = {}
		for _, id in life.queue do
			local e = byId[id]
			-- (a card that waited, and was asked for again meanwhile, is still one card)
			if not e or seen[id] then
				continue
			end
			-- (nothing comes twice in a life: only Gates, which are never the same one, and grief)
			if life.history and life.history[id] and (e.once or (e.weight or 10) > 0) and not e.always and not api.asksGate(id) then
				continue
			end
			seen[id] = true
			door = door or api.opensDoor(id)
			-- (a card whose time has gone, or the twin of one that came: it used to stand in line for
			-- years, take a year's place, and then not come at all. It gets one more year, then goes)
			if not any(id, MUST) and not api.asksGate(id) and not isLoop(id) and not stillFits(sim, life, e) then
				if not deals[id] then
					table.insert(gone, id)
				end
				continue
			end
			-- (one city scene and one of who you've turned out to be in line at a time: there's always another)
			local one = if starts(id, "lc_") then "lc_" elseif starts(id, "wy_") then "wy_" else nil
			if one then
				if line[one] and not deals[id] then
					continue
				end
				line[one] = true
			end
			if any(id, BIG) then
				big = true
				table.insert(must, id)
			elseif api.asksGate(id) then
				table.insert(gates, id)
			elseif any(id, MUST) or alwaysComes(id) then
				table.insert(must, id)
			elseif any(id, STORY) then
				table.insert(story, id)
			elseif any(id, GIVES_WAY) then
				table.insert(close, id)
			elseif isLoop(id) then
				table.insert(loops, id)
			elseif (e.weight or 10) <= 0 then
				table.insert(due, id)
			else
				table.insert(chance, id)
			end
		end
		local limit = if big then 1 else api.budget(life)
		local out = {}
		local patient = {}
		for _, id in must do
			-- (a card that always comes needn't come this very year: a fourth one waits for the next)
			if (any(id, PATIENT) and not any(id, PRESSING)) or not any(id, MUST) then
				table.insert(patient, id)
			else
				table.insert(out, id)
			end
		end
		-- (a birthday you put something away on, Birthday.luau: on top of what the year holds. It took a place, and a
		-- third of the small stories of the world were never told: tests/lore_check)
		for _, id in must do
			if starts(id, "bd_") and not big then
				limit += 1
				break
			end
		end
		local wait: { [string]: number } = {}
		local function later(id: string)
			local n = (deals[id] or 0) + 1
			local e = byId[id]
			-- (a small thing that has waited four years has had its moment)
			if n > 4 and (any(id, FLAVOUR) or starts(id, "tq_year_")) then -- (an anniversary told five years late isn't one)
				return
			end
			if n > (if starts(id, "fy_") then LS.LET_GO.family else LS.LET_GO.other) and not any(id, MUST) and not going(id) and id ~= "bn_lost" then
				return
			end
			if e and life.gw and life.gw.byEvent and life.gw.byEvent[id] then
				-- (a card about this year's own news can't wait: it goes, and its slot with it)
				dropGate(life, id)
				return
			end
			wait[id] = n
			for _, s in life.scheduled do
				if s.event == id then
					return
				end
			end
			table.insert(life.scheduled, { event = id, age = life.age + 1 })
		end
		-- (four that come by their own right in one year: the family's big day is next year's)
		for i = #out, 1, -1 do
			if #out > 3 and starts(out[i], "fyb_") then
				later(table.remove(out, i) :: string)
			end
		end
		for _, id in gone do
			later(id)
		end
		-- (one place is kept for what has stood in line four years: with two long stories and a
		-- chapter's own, the patient ones filled every year of someone's thirties)
		local stood = 0
		for _, list in { due, story } do
			for _, id in list do
				stood = math.max(stood, deals[id] or 0)
			end
		end
		local kept = if stood >= 4 then 1 else 0
		-- (the last queued is the chapter's own: it goes before the mystery and the question; what has
		-- waited two years goes before them all, and still a year holds what it holds)
		local order: { [string]: number } = {}
		for i, id in patient do
			-- (a short story from school is only true till you're eighteen: in its last year it goes before what can
			-- come next year just as well. In a life with the Night Carnival it stood in line and was never told)
			local last = starts(id, "tl_") and byId[id] and byId[id].when and byId[id].when.maxAge
			order[id] = i + (if (deals[id] or 0) >= 2 then 100 * deals[id] else 0) + (if last and life.age >= last then 10000 else 0)
		end
		table.sort(patient, function(x: string, y: string): boolean
			return order[x] < order[y]
		end)
		-- (THE FAMILY'S PLACE: LS.HOME. The next part of their own story first, whatever has waited longest after it)
		local child = pack.childhood
		local function ofHome(id: string): boolean
			return starts(id, "ot_") or (child ~= nil and child.isHome ~= nil and child.isHome(id))
		end
		if not big and #out < limit then
			local gap = 99
			for i = #LS.HOME, 1, -1 do
				gap = if life.age <= LS.HOME[i].upTo then LS.HOME[i].n else gap
			end
			local owed = life.age - (ls.homeAt or 0) >= gap
			for _, id in out do
				owed = owed and not ofHome(id)
			end
			local from, at, most = nil, 0, -1
			for k, list in { patient, due, story, close, loops, chance } do
				for i, id in list do
					local theirs = starts(id, "ot_") and life.age >= 13
					if ofHome(id) and (owed or (theirs and (deals[id] or 0) >= 1)) then
						local n = (deals[id] or 0) + (if theirs then 1000 elseif k < 5 then 100 elseif k == 5 then 50 else 0)
						if n > most then
							from, at, most = list, i, n
						end
					end
				end
			end
			if from then
				-- (in a year with a card of a long story it comes on top of what the year holds: that story took the
				-- place, and what else stands in line shouldn't wait longer for it. A year still has no more than three
				-- besides the ones that come to a life by their own right)
				table.insert(out, table.remove(from, at) :: string)
				local long, right = false, false
				for _, id in out do
					long = long or any(id, LONG)
					right = right or any(id, RIGHT)
				end
				if long and right then
					limit += 1
				end
			end
		end
		for i = #patient, 1, -1 do
			local id = patient[i]
			if #out < limit - (if (deals[id] or 0) >= 2 then 0 else kept) then
				table.insert(out, id)
			else
				later(id)
			end
		end
		local room = math.max(0, limit - #out)
		-- (the life's own card has its place kept once it has waited two years, or one when it's a
		-- turning point: the long stories used to take every one for ten years. Sooner than that and
		-- the long stories don't get told: tests/lore_check counts them)
		local mine = loops[1]
		local own = not big and mine ~= nil and room > 0 and (deals[mine] or 0) >= (if starts(mine, "llt_") then 1 else 2)
		if own then
			room -= 1
		end
		-- the ones that have waited longest first
		local function patience(id: string): number
			-- (the next part of a story goes before the first part of another. One of the family's own,
			-- Family.luau: there's one every few years, and it goes before what has only just come up)
			return (deals[id] or 0) + (if any(id, TIMED) then 3 elseif any(id, FLAVOUR) then -1 elseif going(id) or starts(id, "fy_") or starts(id, "wy_") then 3 else 0)
		end
		local function longest(x: string, y: string): boolean
			local wx, wy = patience(x), patience(y)
			return if wx ~= wy then wx > wy else x < y
		end
		table.sort(due, longest)
		table.sort(story, longest)
		-- (what has waited three years goes before anything newer, small or big, or it would stand
		-- behind them for good)
		local late: { string } = {}
		for _, list in { due, story } do
			for i = #list, 1, -1 do
				if (deals[list[i]] or 0) >= 3 then
					table.insert(late, table.remove(list, i) :: string)
				end
			end
		end
		table.sort(late, longest)
		-- (pack.fallout) the roster hasn't asked about a Gate for three years: this one's place is kept free
		-- of what has only just come up, or a full life would fill it every year and nobody would ever have
		-- to choose. What has stood in line for three years itself goes first, for one year more
		local asked = if #gates > 0 and room > 0 and pack.fallout and pack.fallout.due(life, if #late >= room then 1 else 0) then 1 else 0
		room -= asked
		for _, id in late do
			if room > 0 then
				room -= 1
				table.insert(out, id)
			else
				later(id)
			end
		end
		for i = #close, 1, -1 do
			if room > 0 and (deals[close[i]] or 0) >= 3 then
				room -= 1
				table.insert(out, table.remove(close, i) :: string)
			end
		end
		for _, id in story do
			if room > 0 then
				room -= 1
				table.insert(out, id)
			else
				later(id)
			end
		end
		-- a Gate gets its turn before the last thing that was due (and never two)
		local g = nil
		room += asked
		if #gates > 0 then
			local recent = 0
			for _, at in ls.gates do
				if life.age - at < LS.GATE_CAP.window then
					recent += 1
				end
			end
			local rank = function(id: string): number
				return if starts(id, "hw_break") then 5 elseif starts(id, "ws_inv_") then 4 elseif starts(id, "hw_red") or starts(id, "hw_double") then 4 elseif starts(id, "ws_far_") then 3 elseif starts(id, "hw_city") then 3 elseif starts(id, "hw_raid") then 2 else 1
			end
			for _, id in gates do
				local score = rank(id) - (if string.sub(id, 1, 7) == ls.lastGate then 3 else 0)
				if g == nil or score > g.score then
					g = { id = id, score = score }
				end
			end
			if room <= 0 or recent >= LS.GATE_CAP.inWindow then
				g = nil
			end
			for _, id in gates do
				if g == nil or id ~= g.id then
					dropGate(life, id)
				end
			end
		end
		if g then
			room -= 1
			table.insert(ls.gates, life.age)
			while #ls.gates > 8 do
				table.remove(ls.gates, 1)
			end
			ls.lastGate = string.sub(g.id, 1, 7)
			local slotOf = life.gw and life.gw.byEvent and life.gw.byEvent[g.id]
			memory.atGate(sim, life, slotOf)
		end
		-- (something new, when nothing new has come for three years: it goes before what has been
		-- waiting, or the waiting never leaves it any room)
		local full = threadsRunning(sim, life) >= LS.MAX_THREADS
		local ix = sim.focusIndex
		local began = nil
		-- (and nothing new begins while four things are still standing in line)
		if room > 0 and not full and #due + #late < 4 and api.people(sim, life) then
			for _, want in TURN[turnOf(life)] do
				for _, id in chance do
					if began == nil and string.sub(id, 1, 3) == want then
						began = id
					end
				end
			end
			if began then
				room -= 1
				ls.began = life.age
				ls.news = (ls.news or 0) + 1
				table.insert(out, began)
			end
		end
		for _, id in due do
			if room > 0 then
				room -= 1
				table.insert(out, id)
			else
				later(id)
			end
		end
		for _, id in close do
			if room > 0 and not door then
				room -= 1
				table.insert(out, id)
			else
				later(id)
			end
		end
		if g then
			table.insert(out, g.id)
		end
		-- chance: what's left of the room, and nothing that starts another long story just now
		for _, id in chance do
			if id == began then
				continue
			end
			local opener = ix and ix.threadOf[id] ~= nil and not (life.focus and life.focus.thread == ix.threadOf[id])
			if (room > 0 and not (full and opener)) or (#out == 0 and not (full and opener)) then
				room -= 1
				table.insert(out, id)
			end
		end
		-- a thin year has room for one more small thing (never a Gate, or the start of a long story)
		if life.age >= 13 and not big and #out < 2 then
			life.queue = {}
			sim:rollEvents(life, 3)
			for _, id in life.queue do
				local e = byId[id]
				local again = life.history and life.history[id] ~= nil
				local opener = ix and ix.threadOf[id] ~= nil and full
				if #out < 2 and e and not again and not seen[id] and not opener and not api.asksGate(id) then
					table.insert(out, id)
				end
			end
		end
		-- the life's own card comes last: where a story left room for it, or when it has waited a year
		for i, id in loops do
			if i == 1 and not big and (own or #out < limit or ((deals[id] or 0) >= 1 and #out < (if life.age <= 12 then 2 else 3))) then
				table.insert(out, id)
			else
				later(id)
			end
		end
		for _, id in out do
			if ofHome(id) then
				ls.homeAt = life.age
			end
		end
		ls.wait = if next(wait) then wait else nil
		life.queue = out
	end

	-- ── after a card ──
	local function resultOf(choice: any, report: any): any
		local won = report and report.clash and report.clash.won
		if choice.win or choice.lose then
			if won == true then
				return choice.win
			elseif won == false then
				return choice.lose
			end
			return nil
		end
		return choice.result
	end
	-- own: a scene of the chapters themselves (the epilogue tells those first)
	function api.page(sim: any, life: any, text: string, own: boolean?)
		local ls = life.ls
		local ok, words = pcall(function()
			return sim:render(life, text)
		end)
		table.insert(ls.pages, { ch = ls.ch, age = life.age, text = if ok then words else text, own = own or nil })
		-- (sixty of them are kept. It was always the oldest that went, so a long life forgot its whole childhood: now it's
		-- the oldest small one of the chapter that has the most, and every chapter keeps what it began with)
		while #ls.pages > 60 do
			local many: { [number]: number }, most = {}, nil
			for _, p in ls.pages do
				many[p.ch] = (many[p.ch] or 0) + 1
			end
			for ch, n in many do
				if most == nil or n > many[most] or (n == many[most] and ch < most) then
					most = ch
				end
			end
			local at, seen = nil, 0
			for i, p in ls.pages do
				if p.ch == most then
					seen += 1
					at = at or i
					if seen > 1 and not p.own then
						at = i
						break
					end
				end
			end
			table.remove(ls.pages, at or 1)
		end
	end
	function api.afterChoice(sim: any, life: any, event: any, choice: any, report: any)
		local ls = life.ls
		if not ls or not event or not choice then
			return
		end
		local rep = if type(report) == "table" and type(report.entries) == "table" then report else nil
		-- (a Gate someone came to because of you: how it went, with them there)
		local gslot = life.gw and life.gw.byEvent and life.gw.byEvent[event.id]
		if gslot and gslot.ally then
			memory.afterGate(sim, life, gslot.ally, report and report.clash and report.clash.won, rep)
		end
		-- (any card in the game may write a memory, a person or a page: the keys are what count)
		local result = resultOf(choice, report)
		if type(result) == "table" then
			-- (the page first: it may be about someone who's about to go)
			if type(result.page) == "string" then
				api.page(sim, life, result.page, starts(event.id, "ls"))
			end
			memory.applyResult(sim, life, event, result, rep)
		end
		if starts(event.id, "ls_night_") and life.alive then
			-- the morning is the same night's
			local id = resolve(sim, life, "morning")
			if id then
				table.insert(life.queue, 1, id)
			end
		end
	end

	-- ── the goal on the screen ──
	local TEASE = {
		promise = "{lsPal} has something to ask you.", walk = "The orb is waiting.", rival1 = "Somebody new is watching you.", door = "Somebody is about to trust you with something.",
		rival2 = "{lsRival} wants the same thing you do.", rival3 = "You haven't heard the last of {lsRival}.", cost = "Something's coming that nobody can train for.",
		night = "The red circle is still on the map.", last = "There are small feet on the stairs.",
	}
	function api.goal(sim: any, life: any): any
		local ls = life.ls
		if not ls or (ls.ch or 0) == 0 or not life.alive then
			return nil
		end
		local n = ls.ch
		local open = {}
		for _, s in ls.steps or {} do
			if not s.done then
				table.insert(open, s)
			end
		end
		local head = string.format("Chapter %d • %s. ", n, api.chapterName(life, n))
		-- (a step nobody gets round to in four years is let go: the story moves, and so does the goal)
		if #open > 0 and not ls.turned and life.age - (ls.at["a" .. n] or life.age) <= 4 or (n == 1 and #open > 0 and not ls.turned) then
			if n == 1 and life.age < 5 then
				return { id = "ch1_grow", text = "Grow up a little", why = head .. "Every year brings new cards.", progress = life.age / 5, chapter = 1 }
			end
			-- (a step nobody gets round to makes way for the other one every few years)
			local s = open[1 + math.floor((life.age - (ls.at["a" .. n] or life.age)) / 2) % #open]
			local have, need = api.progress(sim, life, s)
			return { id = "ch" .. n .. "_" .. s.k, text = s.text, why = head .. s.why, progress = math.clamp(have / math.max(1, need), 0, 1), chapter = n }
		end
		local turn = nil
		for _, s in ls.plan do
			if s.turn then
				turn = s
			end
		end
		if turn then
			local ok, words = pcall(function()
				return sim:render(life, TEASE[turn.k] or "Something is about to change.")
			end)
			local left = turn.at - life.age
			return { id = "ch" .. n .. "_turn", text = if left > 2 then "Live a little. Age up." else "Age up", why = head .. (if ok then words else "Something is about to change."), progress = 1, chapter = n }
		end
		return nil
	end

	-- the Story so far: one entry a chapter ({ heading, text })
	function api.storyPages(life: any): { { string } }
		local ls = life.ls
		local out = {}
		if not ls then
			return out
		end
		for n = 1, N do
			local lines = {}
			for _, p in ls.pages do
				if p.ch == n then
					table.insert(lines, p.text)
				end
			end
			if #lines > 0 then
				table.insert(out, { string.format("Chapter %d • %s", n, api.chapterName(life, n)), table.concat(lines, " ") })
			end
		end
		return out
	end
	-- { title, why, next } for the top of the Goals sheet
	function api.header(sim: any, life: any): { string }?
		local ls = life.ls
		if not ls or (ls.ch or 0) == 0 then
			return nil
		end
		local g = pack.opening and pack.opening.nextGoal(sim, life, nil)
		return { string.format("Chapter %d • %s", ls.ch, api.chapterName(life, ls.ch)), api.chapterLine(life, ls.ch), (g and g.text) or "Age up." }
	end
	function api.view(sim: any, life: any): any
		local ls = life.ls
		if not ls or (ls.ch or 0) == 0 then
			return nil
		end
		local people = {}
		for _, role in { "kin", "pal", "rival", "mentor" } do
			local rel = api.cast(sim, life, role)
			if rel then
				table.insert(people, { role = role, id = rel.id, name = rel.first, alive = rel.alive })
			end
		end
		local steps = {}
		for _, s in ls.steps or {} do
			table.insert(steps, { text = s.text, why = s.why, done = s.done ~= nil })
		end
		return { n = ls.ch, of = N, name = api.chapterName(life, ls.ch), line = api.chapterLine(life, ls.ch), steps = steps, people = people, turned = ls.turned ~= nil }
	end

	-- ── the words ──
	local function boxWords(life: any): string
		local ls = life.ls
		local f = life.flags
		local bits = {}
		local thread = life.op and life.op.thread and OpeningData.THREADS[life.op.thread]
		if thread then
			table.insert(bits, cap(thread.item) .. ".")
		end
		if ls.kinLine and BOX_KIN[ls.kinLine] then
			table.insert(bits, BOX_KIN[ls.kinLine])
		end
		if f.ls_pk_photo then
			table.insert(bits, "A photo with a thumb over half of it.")
		elseif f.ls_pk_whistle then
			table.insert(bits, "The second whistle.")
		elseif f.ls_pk_empty then
			table.insert(bits, "A pocket, cut off a bag. Empty.")
		end
		if f.ls_cs_sign then
			table.insert(bits, "A street sign.")
		end
		return if #bits > 0 then table.concat(bits, " ") else "A key to nowhere. A torch."
	end
	function api.fillTokens(sim: any, life: any, ctx: any)
		local ls = life.ls or {}
		local f = life.flags or {}
		local people = life.vary and life.vary.people or {}
		local function name(role: string, default: string): string
			local rel = if life.ls then api.cast(sim, life, role) else nil
			return if rel then rel.first elseif people[role] then people[role].first else default
		end
		ctx.lsPal = name("pal", "your friend")
		ctx.lsRival = name("rival", "your rival")
		ctx.lsMentor = name("mentor", "your mentor")
		local kin = if life.ls then api.cast(sim, life, "kin") else nil
		ctx.lsKin = if kin then kin.first else "someone at home"
		local word = nil
		if kin then
			word = if kin.kind == "grandparent" then "grandmother" elseif kin.kind == "mother" or kin.kind == "father" then kin.kind else nil
		end
		ctx.lsKinWho = if word then "your " .. word else ctx.lsKin
		ctx.lsKinWhoC = cap(ctx.lsKinWho)
		-- (the first time a later card says it: "your mum Chaewon", "your sister Yejun". Years have gone by)
		ctx.lsKinA = if kin and pack.family then pack.family.whose(life, kin) else ctx.lsKin
		ctx.lsKinB = cap(ctx.lsKinA)
		-- (and what you call them: Mum, Gran, Yejun)
		ctx.lsKinC = if kin and pack.fallout then pack.fallout.callName(life, kin) else ctx.lsKin
		ctx.lsPromise = if f.ls_p_together then "stick together" elseif f.ls_p_out then "get out of here" elseif f.ls_p_street then "look after the street" else "do something that mattered"
		local day = life.gw and life.gw.rankDay
		local r = (day and day.rank) or tonumber(table.find({ "e", "d", "c", "b", "a", "s" }, letterOf(life) or "")) or 1
		ctx.lsRank = ({ "an E", "a D", "a C", "a B", "an A", "an S" })[r]
		local ago = life.age - (ls.costAge or life.age - 2)
		ctx.lsAgoWords = if ago <= 1 then "a year" else (({ "one", "two", "three", "four", "five", "six" })[ago] or tostring(ago)) .. " years"
		ctx.lsAgo = cap(ctx.lsAgoWords) .. " late"
		local crew = ls.crew
		ctx.lsCrew = if crew then crew.text else "You look round for the others."
		ctx.lsDid = if crew then crew.did or "" else ""
		ctx.lsCrewShort = if crew then crew.short else "Everyone"
		ctx.lsHurt = ls.hurt or name("neighbor", "The man opposite")
		ctx.lsBox = if life.ls then boxWords(life) else ""
		local heir = nil
		for _, rel in life.relations or {} do
			if rel.alive and rel.kind == "child" then
				heir = rel.first
				break
			end
		end
		ctx.lsHeir = heir or "the kid downstairs"
		ctx.lsHeirC = cap(ctx.lsHeir)
		ctx.lsRivalThing = RIVAL_THING[ls.rivalLine or "mirror"]
		-- (Saltwind: somebody you know is out there)
		if f.ws_salt_3 then
			ctx.firstSignal = if f.ws_salt_whistle then "Behind her, very faint, somebody is blowing a whistle. You know that whistle. You gave it to " .. ctx.lsPal .. "."
				else ctx.lsPal .. " is out there. Their phone rings, and rings."
		end
		-- (cards that name a rank or a guild master outside a Gate: never a bare {token})
		ctx.gRank = ctx.gRank or (({ "E", "D", "C", "B", "A", "S" })[r] .. "-rank")
		ctx.gdMaster = ctx.gdMaster or "Master Han"
		ctx.gdRival = ctx.gdRival or "Ironvale"
	end

	-- ── the end: the epilogue, and the box ──
	function api.epilogue(_sim: any, life: any): { string }
		local ls = life.ls
		local out = {}
		if not ls or #ls.pages == 0 then
			return out
		end
		-- (the promise, the family, the turn, the cost, the night, the end: a line each, at most five)
		local picks = {}
		for _, n in { 1, 5, 6, 7, 8 } do
			local last = nil
			for _, p in ls.pages do
				if p.ch == n and p.own then
					last = p.text
				end
			end
			if last then
				table.insert(picks, last)
			end
		end
		for _, line in picks do
			table.insert(out, line)
		end
		return out
	end

	-- ── hooks ──
	local variety = pack.variety
	if variety then
		local merged = table.clone(variety.TOKENS or {})
		for _, set in { LS.TOKENS, Memory.TOKENS } do
			for token in set do
				merged[token] = 1
			end
		end
		variety.TOKENS = merged
		local atBirth, tokens = variety.atBirth, variety.tokens
		variety.atBirth = function(sim: any, life: any, opts: any, report: any)
			atBirth(sim, life, opts, report)
			api.deal(sim, life)
			join(sim, life)
		end
		variety.tokens = function(sim: any, life: any, ctx: any, text: string?)
			tokens(sim, life, ctx, text)
			if text == nil or string.find(text, "{mem", 1, true) then
				memory.fillTokens(sim, life, ctx)
			end
			-- ({g...}: a Gate's or a guild's word on a card shown outside one; {firstSignal}: Saltwind)
			if text == nil or string.find(text, "{ls", 1, true) or string.find(text, "{m", 1, true) or string.find(text, "{rt", 1, true) or string.find(text, "{g", 1, true) or string.find(text, "{firstSignal", 1, true) then
				api.fillTokens(sim, life, ctx)
			end
		end
	end
	local story = pack.story
	if story then
		local year, epilogue = story.year, story.epilogue
		story.year = function(sim: any, life: any, report: any)
			if year then
				year(sim, life, report)
			end
			api.year(sim, life, report)
		end
		if epilogue then
			story.epilogue = function(sim: any, life: any): { string }
				local out = api.epilogue(sim, life)
				for _, line in epilogue(sim, life) or {} do
					table.insert(out, line)
				end
				return out
			end
		end
	end
	local ws = pack.worldStory
	if ws and ws.afterChoice then
		local after = ws.afterChoice
		ws.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any)
			api.afterChoice(sim, life, event, choice, report)
			after(sim, life, event, choice, report)
		end
	end
	local opening = pack.opening
	if opening then
		local check, view, nextGoal = opening.check, opening.view, opening.nextGoal
		opening.check = function(sim: any, life: any, report: any)
			check(sim, life, report)
			if life.alive and life.ls and (life.ls.ch or 0) > 0 then
				memory.digest(sim, life)
				checkSteps(sim, life, report)
			end
		end
		opening.view = function(sim: any, life: any): any
			local v = view(sim, life)
			local mine = api.view(sim, life)
			if mine then
				v = v or {}
				v.chapter = mine
			end
			return v
		end
		-- the first steps teach the game and stay; after them the chapter says what's next
		-- (and a Hunter's first Gate, a new rank's letter: nothing else is as near or worth as much)
		local MIDDLE = { claim = true, sponsor = true, arm = true, job = true, rep = true }
		local TEACH = { over = true, open = true, year = true, ["do"] = true, upgrade = true, letter = true }
		-- (one this year)
		local function hunted(life: any): boolean
			local h = life.gw and life.gw.history
			local last = h and h[#h]
			return last ~= nil and last.year == life.year and last.role ~= "declined" and last.role ~= "evacuated" and last.role ~= "filmed"
		end
		opening.nextGoal = function(sim: any, life: any, extra: any?): any
			local g = nextGoal(sim, life, extra)
			if TEACH[g.id] or not life.ls then
				return g
			end
			local R = Opening.rankDayAge(life)
			-- the first Gate: what a new licence is for, for its first years, whatever age it came at. Who
			-- hasn't gone in by then has other plans, and hears of it again now and then, till twenty
			if life.flags.licensed and life.ls.lic == nil then
				life.ls.lic = life.age
			end
			if g.id == "gate" and (life.age <= (life.ls.lic or 0) + 2 or (life.age < 20 and (life.age <= R + 2 or life.age % 4 == 0))) then
				return g
			end
			-- A chapter errand must not replace the next walk or the first five
			-- Gate shortcuts. Returning players keep the usual chapter goals.
			if g.guideStep or (g.id == "rank" and (R - (life.age or 0) <= 1 or not (life.kid and life.kid.again))) then
				return g
			end
			-- Leave the free license in reach on Rank Day. A civilian who ages
			-- on gets their story back.
			if g.id == "licence" and (not life.flags.rd_licence_offered or (life.age == R and not (life.kid and life.kid.again))) then
				return g
			end
			if g.id == "points" and type(extra) == "table" and (extra.free or 0) >= 3 then
				return g
			end
			-- (how far the next rank is: in a year you've been in a Gate, when that's what you're doing.
			-- A year starts with something of your life's own: nobody is sent into Gates by a strip)
			if g.id == "rankup" and (g.progress or 0) < 1 and hunted(life) then
				return g
			end
			-- (a land one of their own told them about: the year they heard of it and the next, and in any year of Gates)
			if g.action == "roadOut" and (hunted(life) or life.age - ((life.rd and tonumber(life.rd.age)) or -9) <= 1) then
				return g
			end
			if (MIDDLE[g.id] or string.sub(g.id, 1, 7) == "licence" and life.flags.licensed) and hunted(life) then
				return g -- (what a Hunter's middle years have besides Gates: Opening.midGoal)
			end
			if g.id == "form" and hunted(life) then
				return g -- (the small quest that wakes an S-rank's form: Hunter/Forms.QUEST)
			end
			local mine = api.goal(sim, life)
			if mine then
				return mine
			end
			if g.id == "rankup" and life.age % 5 == 0 then
				return g
			end
			-- between two chapters: somebody you've not seen for longest, then the old goals in turn;
			-- never the same Gate errand
			if life.age % 3 ~= 0 then
				local best, since = nil, -1
				for _, rel in life.relations do
					if rel.alive and rel.userId == nil and rel.kind ~= "acquaintance" and (rel.age or 0) >= 6 then
						local at = 0
						for _, x in rel.talked or {} do
							at = math.max(at, x)
						end
						if life.age - at > since then
							best, since = rel, life.age - at
						end
					end
				end
				if best and since >= 2 then
					return { id = "between", text = "Spend time with " .. best.first, why = string.format("It's been %s. People tab.", if since >= life.age then "too long" else Memory.ago(since):gsub(" ago", "")) }
				end
			end
			if g.id == "gate" or g.id == "gates3" or g.id == "rankup" or (g.id == "guild" and life.flags.sgg_own)
				or (LS.path(life) ~= "h" and string.find(g.text, "License", 1, true) ~= nil) then
				local a = LS.ages(life)
				local nxt = life.ls and a[(life.ls.ch or 0) + 1]
				return { id = "between", text = "Live a little", why = if nxt then string.format("Your next chapter starts around age %d. See people, train, work.", nxt) else "You've earned it." }
			end
			return g
		end
	end
	-- who stands beside you on the long night (choice.with = "crew"): the strongest who came
	local allyOf = pack.allyOf
	pack.allyOf = function(sim: any, life: any, key: any): any
		if key == "crew" then
			local best = nil
			for _, c in (life.ls and life.ls.crew and life.ls.crew.list) or {} do
				local rel = c.rel and sim:relationById(life, c.rel)
				if rel and rel.alive and (rel.rank or 0) > 0 and (best == nil or (rel.rank or 0) > (best.rank or 0)) then
					best = rel
				end
			end
			return best and best.id
		end
		return if allyOf then allyOf(sim, life, key) else key
	end
	-- the box in the hall goes to somebody: the next life finds it
	local legacy = pack.legacy
	if legacy then
		local onStart, onEnd = legacy.onLifeStart, legacy.onLifeEnd
		local wrapped = setmetatable({}, { __index = legacy })
		function wrapped.onLifeStart(sim: any, life: any, data: any, report: any): { string }
			local lines = onStart(sim, life, data, report)
			local box = type(data) == "table" and data.lifeBox or nil
			if type(box) == "table" and life.age == 0 and life.ls then
				data.lifeBox = nil
				pcall(Effects.apply, sim, life, { luck = 1, log = string.format("There's an old box by the shelter door with a card on it: 'Take one if you need one.' It was %s's. %s", tostring(box.who), tostring(box.what)) }, report)
			end
			return lines
		end
		function wrapped.onLifeEnd(sim: any, life: any, data: any): { string }
			local lines = onEnd(sim, life, data)
			if type(data) == "table" and life.ls and (life.flags.ls_box_family or life.flags.ls_box_pal or life.flags.ls_box_street) then
				data.lifeBox = { who = life.first, what = boxWords(life) }
			end
			return lines
		end
		pack.legacy = wrapped
	end
	return api
end

return LS
