--[[
	THE SHATTERED SKY, A LIFE'S STORY (BitLeveling, ORIGINAL GAME CONTENT): pack.skyStory. The long story that goes
	with the land of that name (docs/HANDOFF.md 39). At fourteen you sort ropes on the lowest island after school;
	then you find out why sixty islands never stop climbing, and at the end you say what they do with the wind that
	is left. Forty-five cards, about thirty-seven of them in one life, from fourteen to fifty-seven. Five ends, one hidden.

	WHO GETS IT       a life with no other long story (the Night Carnival, a main story, the knot): whoever has been
	                  to the Shattered Sky (flags.sky_seen) by seventeen, and about one in four of the rest. None of the two
	                  lives after one that had it. From then on MainStories stays away, as it does for the Carnival.
	WHEN A CARD COMES in its own year or, if that year had no room, as soon as one does. The card the story stands at is
	                  asked for again every year until it's answered. Two a year at most.
	NOTHING IN IT needs a licence or a rank: it is told the same to everybody.

	THE DATA (SkyStoryData_1, _2), a card: as in Carnival.luau, without `out`, `fight` and `who`:
		id, age, art, special?, title, text, back = { { flag(s), words } }, ending?
		choices = { label, result, set, str, agi, int, cha, hp, bond, needs = { flags }, to, after }
	Every flag is sy_<name> in life.flags; one that starts with @ is a flag of the game's own (what you did in the land).
	{syBack} and {syBy} are filled in here.

		life.sy = { at = the card it stands at, due, last, y, sent, pair, fin, finAt, by, told }
		data.skyStory = { met, rest, e, a, by, n, read }: what the next life hears
]]

local SY = {}
SY.PRE = "sy_"
SY.FIRST_AGE, SY.LAST_AGE = 14, 17 -- (it begins in one of these years)
SY.ODDS = { fresh = 0.36, again = 0.4 } -- (of the lives without the Carnival)
SY.REST = 2
SY.BOND = 3
SY.TOKENS = { syBack = 1, syBy = 1 }
SY.STATS = { str = "strength", agi = "agility", int = "intelligence", cha = "charisma", hp = "vitality" }
-- (its own places: client/UI/SkyScenes builds each)
SY.SCENES = { "skyc_quay", "skyc_whale", "skyc_forge", "skyc_grove", "skyc_stones", "skyc_reef", "skyc_snow", "skyc_office", "skyc_court", "skyc_field", "skyc_herd" }

local function list(v: any): { any }
	return if type(v) == "table" then v elseif v == nil then {} else { v }
end
local function name(f: string): string
	return if string.sub(f, 1, 1) == "@" then string.sub(f, 2) else SY.PRE .. f
end

-- ── the cards ── meta[card id] = { c = the data, n = { [choice] = the data's choice } }
function SY.build(data: { any }, K: any, ends: any): ({ any }, { [string]: any })
	local cards, meta = {}, {}
	for _, c in data do
		local rows, nums = {}, {}
		local e = c.ending and ends[c.ending]
		for i, o in c.choices do
			local r: any = { log = o[2], setFlags = {} }
			for _, f in list(o.set) do
				table.insert(r.setFlags, name(f))
			end
			for k, stat in SY.STATS do
				r[stat] = o[k]
			end
			if e then
				table.insert(r.setFlags, SY.PRE .. "end_" .. c.ending)
				r.page, r.mark, r.door = e.told, e.place, table.clone(e.door)
			end
			local need = nil
			if o.needs then
				need = { flags = {} }
				for _, f in o.needs do
					table.insert(need.flags, name(f))
				end
			end
			table.insert(rows, { o[1], r, nil, need })
			table.insert(nums, i)
		end
		local card = K.card(SY.PRE .. c.id, c.art, c.title, (if c.back then "{syBack}" else "") .. c.text, rows)
		card.special = c.special
		for i, o in c.choices do
			card.choices[i].hide = o.needs ~= nil or nil
		end
		table.insert(cards, card)
		meta[SY.PRE .. c.id] = { c = c, n = nums }
	end
	return cards, meta
end

function SY.install(pack: any, deck: any): any
	local Engine = script.Parent.Parent.Parent:WaitForChild("Engine")
	local HW = require(Engine:WaitForChild("HunterWorld")) :: any
	local People, Ends = deck.people, deck.ends
	local META, byId = deck.meta, {}
	for _, c in deck.data do
		byId[c.id] = c
	end
	local api: any = { DATA = deck.data, META = META, byId = byId, PEOPLE = People, ENDS = Ends.ENDS, ORDER = Ends.ORDER }
	pack.skyStory = api
	local story, variety = pack.lifeStory, pack.variety

	-- ── who gets it ──
	local function hash(s: string): number
		local h = 5381
		for i = 1, #s do
			h = (h * 33 + string.byte(s, i)) % 2147483647
		end
		h = (h * 48271) % 2147483647
		return (h * 48271) % 2147483647
	end
	function api.fits(life: any): boolean
		local age = life.age or 0
		local ms = life.ms
		return life.ls ~= nil and age >= SY.FIRST_AGE and age <= SY.LAST_AGE and (life.year or 0) >= 0
			and not life.flags.world_rewritten
			and not (pack.carnival and pack.carnival.has(life))
			and not (type(ms) == "table" and (ms.cur or ms.knot or ms.knotDone))
	end
	function api.wants(life: any): boolean
		local odds = tonumber(life.syOdds) or SY.ODDS.fresh
		if odds > 0 and life.flags.sky_seen then
			return true -- (they've been up there: it's their story)
		end
		local met = variety and variety.metIn and variety.metIn(life, SY.PRE .. "t01") or nil
		return not met and hash("shattered" .. tostring(life.id)) % 10000 < odds * 10000
	end
	function api.has(life: any): boolean
		return type(life.sy) == "table" and byId[life.sy.at] ~= nil
	end
	function api.running(life: any): boolean
		return api.has(life) and life.sy.fin == nil
	end
	function api.begin(life: any)
		life.sy = { at = "t01", due = byId.t01.age, y = life.age }
		life.flags.sy_on = true
	end

	local function flag(life: any, f: string): boolean
		return life.flags[name(f)] == true
	end
	local function all(life: any, need: any): boolean
		for _, f in list(need) do
			if not flag(life, f) then
				return false
			end
		end
		return true
	end

	-- ── the six ──
	function api.rel(life: any, who: string): any
		for _, rel in life.relations do
			if rel.roster == "npc_sy_" .. who then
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
				local rel = sim:addRelation(life, { roster = "npc_sy_" .. who, kind = p.kind, bond = p.bond, age = life.age + p.older })
				rel.role = ROLE[who]
				rel.metAt = life.age
				rel.bnG = p.trade -- (Bonds: known from the first day)
				rel.hold = true -- (until it's over: they don't drift off, or go into Gates with you)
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
				rel.bond = math.clamp((rel.bond or 50) + n * SY.BOND, 0, 100)
			end
		end
	end

	-- ── an answer, and what comes of it ──
	local function settle(sim: any, life: any, c: any, o: any, report: any)
		local st = life.sy
		meet(sim, life, c)
		bonds(life, o)
		for _, f in list(o.set) do
			settled(sim, life, f, report)
		end
		st.last, st.sent = life.age, nil
		local n = byId[o.to]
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
	-- a long jump: what those years held is remembered. It takes the plain answers, never one that costs somebody
	-- their life, and stops at the first card that's about now, or at the last
	function api.skipTo(sim: any, life: any, report: any)
		local st, n = life.sy, 0
		local first, last = nil, nil
		while st.fin == nil and st.at and byId[st.at].age < life.age and n < 60 do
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
				if all(life, o.needs) and not dear then
					table.insert(open, o)
				end
			end
			local o = open[hash(tostring(life.id) .. c.id) % math.max(1, #open) + 1]
			if not o then
				break
			end
			for _, f in list(o.set) do
				life.flags[name(f)] = true
			end
			first, last = first or o[2], o[2]
			settle(sim, life, c, o, report)
			st.due = byId[st.at] and byId[st.at].age or st.due
		end
		if first and first ~= last then
			local words = "All through those years you went up to the Shattered Sky. " .. first .. " " .. last
			sim:push(life, report, { kind = "log", text = words })
			if story and story.page then
				story.page(sim, life, words)
			end
		end
	end

	-- ── once a year ──
	-- the card it stands at is on its way: in hand, in the year's line, or put off to another year
	local function onItsWay(life: any, id: string): boolean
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
	function api.year(sim: any, life: any, report: any)
		if not life.alive or not life.ls then
			return
		end
		if life.sy == nil then
			if not (api.fits(life) and api.wants(life)) then
				return
			end
			api.begin(life)
		end
		local st = life.sy
		if not api.has(life) then
			return
		end
		local was = tonumber(st.y) or life.age
		st.y = life.age
		if st.fin then
			-- a year later: what it left behind, once, and the city's papers say so
			if not st.told and life.age > st.finAt then
				st.told = true
				local e = Ends.ENDS[st.fin]
				local a = e and e.after[st.by]
				if a then
					sim:push(life, report, { kind = "event", title = "The Shattered Sky, a year on", text = a[1] })
					sim:highlight(life, a[1])
					if story and story.page then
						story.page(sim, life, a[1])
					end
					if life.gw then
						HW.addNews(life, "local", a[2], "good")
					end
				end
			end
			return
		end
		if life.age - was >= 3 then
			api.skipTo(sim, life, report)
		end
		local c = byId[st.at]
		if not c or life.age < (st.due or 0) then
			return
		end
		local id = SY.PRE .. c.id
		if not onItsWay(life, id) then
			table.insert(life.scheduled, { event = id, age = life.age })
		end
		st.sent = life.age
	end
	-- the answer to one of its cards
	function api.afterChoice(sim: any, life: any, event: any, choice: any, report: any)
		local m = event and META[event.id]
		local st = life.sy
		if not m or not life.alive or not api.has(life) or st.fin or m.c.id ~= st.at then
			return
		end
		local o = nil
		for i, c in event.choices do
			if c == choice then
				o = m.c.choices[m.n[i]]
			end
		end
		if not o then
			return
		end
		settle(sim, life, m.c, o, report and report.report or report)
		-- the next one can be this same year: last in line. Never a third
		if st.fin or st.due > life.age or st.pair == life.age then
			return
		end
		local id = SY.PRE .. st.at
		if not onItsWay(life, id) then
			st.pair, st.sent = life.age, life.age
			table.insert(life.queue, id)
		end
	end

	-- ── what a card says of what you did ──
	function api.back(life: any): string
		local c = api.has(life) and byId[life.sy.at]
		local out = {}
		for _, b in c and c.back or {} do
			if all(life, b[1]) then
				table.insert(out, b[2])
			end
		end
		return if #out > 0 then table.concat(out, " ") .. " " else ""
	end
	if variety then
		local merged = table.clone(variety.TOKENS or {})
		for k, v in SY.TOKENS do
			merged[k] = v
		end
		variety.TOKENS = merged
		local tokens = variety.tokens
		variety.tokens = function(sim: any, life: any, ctx: any, text: string?)
			tokens(sim, life, ctx, text)
			if text == nil or string.find(text, "{sy", 1, true) then
				ctx.syBack, ctx.syBy = api.back(life), life.syBy or "Somebody"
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
			local left = life.syNext
			if type(left) == "string" and not life.syRead and life.age >= Ends.NEXT_AGE[1] and life.age <= Ends.NEXT_AGE[2] then
				life.syRead = true
				if Ends.ENDS[left] then
					table.insert(life.scheduled, { event = "sy_next_" .. left, age = life.age })
				end
			end
		end
		story.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any, ...)
			after(sim, life, event, choice, report, ...)
			api.afterChoice(sim, life, event, choice, report)
		end
		-- (a year with two of its cards has room for one other fewer, so it's no fuller than any other)
		story.budget = function(life: any): number
			local n = budget(life)
			local c = api.running(life) and life.sy.due <= life.age and byId[life.sy.at] or nil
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
	function api.needed(life: any, rel: any): boolean
		return api.has(life) and (rel.hold == true or (type(rel.spared) == "number" and life.age < rel.spared))
	end
	if pack.fallout and pack.fallout.yours then
		local yours = pack.fallout.yours
		pack.fallout.yours = function(life: any, ...): { any }
			local out = {}
			for _, rel in yours(life, ...) do
				if not api.needed(life, rel) then
					table.insert(out, rel)
				end
			end
			return out
		end
	end
	if type(pack.scenes) == "table" then
		for _, id in SY.SCENES do
			if not table.find(pack.scenes, id) then
				table.insert(pack.scenes, id)
			end
		end
	end

	-- ── when the life is over ──
	function api.epilogue(_sim: any, life: any): { string }
		local out = {}
		if not api.has(life) then
			return out
		end
		local st = life.sy
		local e = st.fin and Ends.ENDS[st.fin]
		if e then
			table.insert(out, e.told)
			for _, who in People.ORDER do
				for _, t in People.TOLD[who] do
					if flag(life, t[1]) then
						table.insert(out, t[2])
						break -- (one outcome each: Kessa's falling out isn't one)
					end
				end
			end
		elseif st.last then
			local at = byId[st.at]
			for _, s in Ends.STOPPED do
				if at.age <= byId[s[1]].age then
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
		local at = #world.fates + 1
		for i, f in world.fates do
			if (f.priority or 0) < 53 then
				at = i
				break
			end
		end
		for i, id in Ends.ORDER do
			local f = Ends.ENDS[id].fate
			table.insert(world.fates, at + i - 1, { id = f[1], name = f[2], canon = true, rarity = f[3], priority = if i == #Ends.ORDER then 54 else 53, desc = f[4], epitaph = f[5], hint = f[6], when = { flags = { SY.PRE .. "end_" .. id } } })
		end
	end

	-- ── from one life to the next ──
	local legacy = pack.legacy
	if legacy then
		local onStart, onEnd = legacy.onLifeStart, legacy.onLifeEnd
		local wrapped = setmetatable({}, { __index = legacy })
		function wrapped.onLifeStart(sim: any, life: any, data: any, report: any): { string }
			local lines = onStart(sim, life, data, report)
			local left = type(data) == "table" and type(data.skyStory) == "table" and data.skyStory or nil
			local e = left and Ends.ENDS[left.e] or nil
			if left and e and not left.read and (life.age or 0) == 0 then
				left.read = true -- (one life hears it: the one after)
				life.syNext, life.syBy = left.e, tostring(left.by)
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
			if left and left.met then
				life.syOdds = if (tonumber(left.rest) or 0) < SY.REST then 0 else SY.ODDS.again
			end
			return lines
		end
		function wrapped.onLifeEnd(sim: any, life: any, data: any): { string }
			local lines = onEnd(sim, life, data)
			local st = life.sy
			if type(data) == "table" then
				local old = if type(data.skyStory) == "table" then data.skyStory else {}
				if api.has(life) and st.last then
					old.met, old.rest = true, 0
				else
					old.rest = math.min(9, (tonumber(old.rest) or 0) + 1)
				end
				if api.has(life) and st.fin then
					old.e, old.a, old.by, old.n, old.read = st.fin, st.by, tostring(life.first) .. " " .. tostring(life.last), (tonumber(old.n) or 0) + 1, nil
				end
				data.skyStory = old
			end
			return lines
		end
		pack.legacy = wrapped
	end
	return api
end

-- (after Family: nobody of the six dies of old age while the story isn't over)
function SY.late(pack: any)
	local api = pack.skyStory
	if api and pack.family and pack.family.fades then
		local fades = pack.family.fades
		pack.family.fades = function(sim: any, life: any, rel: any, ...)
			return api.needed(life, rel) or fades(sim, life, rel, ...)
		end
	end
end

return SY
