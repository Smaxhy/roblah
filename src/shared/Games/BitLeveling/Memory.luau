--[[
	WHAT A LIFE REMEMBERS (BitLeveling, ORIGINAL GAME CONTENT): pack.memory. One small list per
	life instead of hundreds of loose flags: who was saved, who was walked past, who pulled you
	out, who was lost, and where. Later cards ask for a memory and say its name.

	A MEMORY (life.mem.list): { n, k, who, rel?, what?, where?, age, by?, kid?, used? }
		k      saved   someone you got out of a Gate, or a street
		       left    someone was hurt where you walked away
		       debt    someone pulled YOU out: you owe them
		       passed  a team that went in without you
		       kind    someone you helped, with no monster in it
		       grudge  someone who holds something against you
		       lost    someone who died
		       deed    something you did that people talk about (no name needed)
		n is a serial, age when it happened, used the age it last came back.

	WRITING ONE. A choice's result says so:
		remember = { k = "kind", what = "the lift", where = "the lift", kid = true }
		           who: a name; or a cast role ("pal", "rival", "mentor", "kin"); or nothing
		           (someone new, with a name from where the life lives)
		person = { role = "pal", bond = 10, kind = "friend", dies = "...", rank = 3 }
		           what the choice did to someone: a cast role, or "mem" (the one this card is
		           about: they become one of your people, `kind`)
		page = "..."    a line for the Story so far (LifeStory keeps it)
	Gate and city results write their own: every new entry in life.gw.history (the cards', the
	raids', and the walked city's) is read once (Memory.digest) and may leave a person behind.

	READING ONE. Memory.find(life, { k = , unused = , minAgo = , kid = }) gives the list, newest
	first. A card in Events/Life_Echoes.luau (mem_...) is ABOUT one: LifeStory queues it with
	life.mem.now set, and {memWho} {memWhere} {memWhat} {memAgo} are filled from it.

	AT A GATE. Someone remembered can be there: Memory.atGate picks one for a Gate card and says
	so on it, and Memory.afterGate makes it count (they get you out if it goes wrong, once).

	Everything here is plain data (it is saved with the life). tests/life_story_check.luau.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))

local Memory = {}

Memory.CAP = 40
Memory.TOKENS = { memWho = 1, memWhere = 1, memWhat = 1, memAgo = 1, memWhereC = 1, memAgoC = 1 }
Memory.KINDS = { saved = 1, left = 1, debt = 1, passed = 1, kind = 1, grudge = 1, lost = 1, deed = 1 }

-- who a Gate leaves in your life: the words for them, and whether they were a child then
local SAVED = {
	{ what = "a kid with one shoe", kid = true },
	{ what = "a kid holding a goldfish in a bag", kid = true },
	{ what = "a schoolkid in the wrong uniform", kid = true },
	{ what = "a bus driver who wouldn't leave the bus" },
	{ what = "a nurse on her day off" },
	{ what = "a man carrying his neighbor's cat" },
	{ what = "a baker with flour on both hands" },
	{ what = "a delivery rider who had stopped to help" },
	{ what = "a woman in a wedding coat, late for her sister" },
	{ what = "an old man who went back for his radio" },
	{ what = "a student with all of her books" },
	{ what = "a busker who saved the guitar first" },
}
local LEFT = { "a brother", "a father", "a best friend", "a sister", "a neighbor" }

local NUM = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve" }
function Memory.ago(years: number): string
	if years <= 0 then
		return "this year"
	elseif years == 1 then
		return "last year"
	end
	return (NUM[years] or tostring(years)) .. " years ago"
end

function Memory.state(life: any): any
	local m = life.mem
	if type(m) ~= "table" then
		m = { v = 1, n = 0, hn = (life.gw and life.gw.hn) or 0, list = {} }
		life.mem = m
	end
	return m
end

-- the list, newest first, that fits `q` ({ k = "saved" | { ... }, unused, minAgo, kid, rel, who })
function Memory.find(life: any, q: any?): { any }
	local out = {}
	local m = life.mem
	if type(m) ~= "table" then
		return out
	end
	q = q or {}
	for i = #m.list, 1, -1 do
		local x = m.list[i]
		local ok = true
		if q.k ~= nil then
			ok = if type(q.k) == "table" then table.find(q.k, x.k) ~= nil else x.k == q.k
		end
		if ok and q.unused and x.used then
			ok = false
		end
		if ok and q.minAgo and life.age - x.age < q.minAgo then
			ok = false
		end
		if ok and q.kid ~= nil and (x.kid == true) ~= q.kid then
			ok = false
		end
		if ok and q.rel ~= nil and x.rel ~= q.rel then
			ok = false
		end
		if ok and q.who ~= nil and x.who ~= q.who then
			ok = false
		end
		if ok then
			table.insert(out, x)
		end
	end
	return out
end

function Memory.byN(life: any, n: any): any
	for _, x in (life.mem and life.mem.list) or {} do
		if x.n == n then
			return x
		end
	end
	return nil
end

function Memory.install(pack: any): any
	local api: any = { find = Memory.find, state = Memory.state, ago = Memory.ago, byN = Memory.byN, TOKENS = Memory.TOKENS }
	pack.memory = api

	local function relOf(sim: any, life: any, id: any): any
		return if id ~= nil then sim:relationById(life, id) else nil
	end
	-- a cast role ("pal", "rival", "mentor", "kin") as a person in this life (LifeStory deals them)
	local function castOf(sim: any, life: any, role: any): any
		local ls = pack.lifeStory
		return if ls and type(role) == "string" then ls.cast(sim, life, role) else nil
	end
	-- a name nobody in this life has yet
	local function newName(sim: any, life: any): string
		local st = { rng = Rng.seed((Memory.state(life).n + 1) * 7919 + #tostring(life.id) * 31 + (life.age or 0) * 101) }
		local names = pack.names or {}
		local country = life.bornCountry
		if names.byCountry and country and names.byCountry[country] then
			names = names.byCountry[country]
		end
		local list = names.first or { "Sam" }
		local taken = { [life.first] = true }
		for _, rel in life.relations do
			taken[rel.first] = true
		end
		for _, x in Memory.state(life).list do
			if x.who then
				taken[x.who] = true
			end
		end
		for _ = 1, 30 do
			local first = Rng.pick(st, list)
			if not taken[first] then
				return first
			end
		end
		return Rng.pick(st, list)
	end

	-- remember something. spec: see the header. Returns the memory.
	function api.add(sim: any, life: any, spec: any): any
		local m = Memory.state(life)
		local rel = spec.rel and relOf(sim, life, spec.rel) or castOf(sim, life, spec.who)
		-- (one of the family is what you call them: Dad, not Daisuke)
		local who = if rel then (if pack.fallout then pack.fallout.callName(life, rel) else rel.first) elseif spec.k == "deed" and spec.who == nil then nil else (spec.who or newName(sim, life))
		m.n += 1
		local x = {
			n = m.n, k = spec.k, who = who, rel = if rel then rel.id else nil, what = spec.what, where = spec.where,
			age = life.age, by = spec.by, kid = spec.kid,
		}
		table.insert(m.list, x)
		-- (the oldest that already came back goes first; then the oldest)
		if #m.list > Memory.CAP then
			local drop = 1
			for i, y in m.list do
				if y.used then
					drop = i
					break
				end
			end
			table.remove(m.list, drop)
		end
		return x
	end

	-- ── what a choice wrote: remember, person (the page is LifeStory's) ──
	function api.applyResult(sim: any, life: any, event: any, result: any, report: any)
		if type(result) ~= "table" or not life.alive then
			return
		end
		local p = result.person
		if type(p) == "table" then
			local now = life.mem and Memory.byN(life, life.mem.now)
			local rel = if p.role == "mem" then now and relOf(sim, life, now.rel) else castOf(sim, life, p.role)
			if p.role == "mem" and now and not rel and p.kind then
				-- the one this card is about becomes one of your people
				local age = if now.kid then math.max(16, life.age - now.age + 9) else math.clamp(life.age + (now.n % 9) - 4, 20, 75)
				rel = sim:addRelation(life, { kind = p.kind, name = now.who, bond = p.bond or 60, age = age, rank = p.rank, hunter = if p.rank then true else nil })
				if rel then
					now.rel = rel.id
					rel.memory = now.n
				end
			elseif rel and rel.alive then
				if p.bond then
					rel.bond = math.clamp((rel.bond or 50) + p.bond, 0, 100)
				end
				if p.rank then
					rel.rank = math.clamp(p.rank, 0, 6)
				end
				local family = pack.relationKinds[rel.kind] and pack.relationKinds[rel.kind].family
				if p.kind and not family and rel.userId == nil then
					rel.kind = p.kind
				end
				if p.dies and rel.userId == nil then
					local extra = {}
					sim:relationDied(life, rel, extra, sim:render(life, p.dies))
					for _, e in extra do
						if report then
							sim:push(life, report, e)
						end
					end
					api.add(sim, life, { k = "lost", rel = rel.id, by = event and event.id, where = p.where })
				end
			end
		end
		local r = result.remember
		if type(r) == "table" and Memory.KINDS[r.k] then
			local spec = table.clone(r)
			spec.by = event and event.id
			api.add(sim, life, spec)
		end
	end

	-- ── what the Gates left behind ──
	local WON = { helped = true, held = true, fought = true }
	local WALKED = { evacuated = true, fled = true, filmed = true }
	-- one Gate entry as a memory (or nothing: most Gates are just work)
	function api.fromGate(sim: any, life: any, h: any): any
		local st = { rng = Rng.seed((h.hn or 1) * 6151 + (life.age or 0) * 13 + #tostring(life.id)) }
		local where = if type(h.place) == "string" and h.place ~= "" then h.place else "the break in " .. ((sim:districtDef(life) or {}).name or "town")
		local street = h.kind == "city" or h.kind == "break" or h.kind == "incident"
		local ls = pack.lifeStory
		if life.age < 13 then
			return nil
		end
		-- (Fallout.luau knows how that Gate ended, and remembers it by its own names)
		if h.fo and (h.role == "declined" or WALKED[h.role]) then
			return nil
		end
		if WON[h.role] and h.won ~= false and street and Rng.chance(st, 0.6) then
			local s = Rng.pick(st, SAVED)
			return api.add(sim, life, { k = "saved", what = s.what, kid = s.kid, where = where, by = h.ev or h.kind })
		elseif h.won == false and life.alive and Rng.chance(st, 0.7) then
			return api.add(sim, life, { k = "debt", what = "who carried you out", where = where, by = h.ev or h.kind })
		elseif WALKED[h.role] and h.won ~= true and street and Rng.chance(st, 0.4) then
			return api.add(sim, life, { k = "left", what = Rng.pick(st, LEFT), where = where, by = h.ev or h.kind })
		elseif h.role == "declined" and Rng.chance(st, 0.2) then
			local r = ls and ls.cast(sim, life, "rival")
			return api.add(sim, life, { k = "passed", who = if r and r.alive then "rival" else nil, where = where, by = h.ev or h.kind })
		end
		return nil
	end
	-- the entries since the last look (at most one new person a year: a life isn't a crowd)
	function api.digest(sim: any, life: any)
		local gw = life.gw
		local m = Memory.state(life)
		if not gw or type(gw.history) ~= "table" or (gw.hn or 0) <= m.hn then
			return
		end
		for _, h in gw.history do
			if type(h.hn) == "number" and h.hn > m.hn and m.gateAge ~= life.age then
				if api.fromGate(sim, life, h) then
					m.gateAge = life.age
				end
			end
		end
		m.hn = gw.hn
	end

	-- ── at a Gate: someone you know is there, because of what you did ──
	-- (called for a Gate card about to be shown: one line on it, and who it was)
	function api.atGate(sim: any, life: any, slot: any): string?
		if type(slot) ~= "table" or type(slot.tokens) ~= "table" or slot.ally or type(slot.tokens.gScene) ~= "string" then
			return nil
		end
		local m = Memory.state(life)
		if m.allyAge and life.age - m.allyAge < 2 then
			return nil
		end
		for _, x in Memory.find(life, { k = { "saved", "debt", "kind", "grudge" } }) do
			local rel = relOf(sim, life, x.rel)
			if x.rel == nil or (rel and rel.alive and (rel.age or 0) >= 16) then
				local ago = Memory.ago(life.age - x.age)
				local line = nil
				if life.age - x.age < 1 or (x.kid and life.age - x.age < 9) then
					line = nil
				elseif x.k == "saved" then
					line = string.format("%s is already at the tape. You got them out of %s, %s.", x.who, x.where or "a Gate", ago)
				elseif x.k == "debt" then
					line = string.format("%s is here: the one who carried you out, %s.", x.who, ago)
				elseif x.k == "kind" then
					line = string.format("%s sees you and comes over. 'Whatever you need,' they say.", x.who)
				elseif x.k == "grudge" then
					line = string.format("%s is on the cordon. They see you, and look away.", x.who)
				end
				if line then
					m.allyAge = life.age
					slot.ally = { n = x.n, k = x.k }
					m.tape = { n = x.n, age = life.age } -- (and if you go in, they're in it: MemoryGates.draw)
					-- (a door this life opened: the reason goes with it)
					if x.why then
						line = if x.k == "grudge" then string.format("%s is on the cordon, and won't look at you. Because %s.", x.who, x.why) else string.format("%s is already at the tape, with a coat on. Because %s.", x.who, x.why)
					end
					-- (two people are, one is; and "somebody" starts a sentence like anybody)
					if string.find(x.who, " and ", 1, true) then
						line = string.gsub(line, "^(.- and .-) is ", "%1 are ", 1)
					end
					line = string.upper(string.sub(line, 1, 1)) .. string.sub(line, 2)
					slot.tokens.gScene = if slot.tokens.gScene == "" then line else slot.tokens.gScene .. " " .. line
					-- (the one thing that's different this time is who came: where that makes a card of six
					-- lines, how many live there is left out)
					local t, long = slot.tokens, 0
					for _, k in { "gScene", "gWarn", "gInside", "gStake" } do
						long += if type(t[k]) == "string" then #t[k] else 0
					end
					if long > 310 and type(t.gStake) == "string" then
						t.gStake = string.gsub(t.gStake, "^About [^.]- people live [^.]-%.%s*", "")
					end
					return line
				end
			end
		end
		return nil
	end
	-- how it went, with them there
	function api.afterGate(sim: any, life: any, ally: any, won: any, report: any)
		local x = type(ally) == "table" and Memory.byN(life, ally.n)
		if not x or not life.alive then
			return
		end
		local rel = relOf(sim, life, x.rel)
		local function say(text: string, deltas: any?)
			if report then
				sim:push(life, report, { kind = "log", text = text, deltas = deltas, thread = "people" })
			end
		end
		if x.k == "grudge" then
			if won == true then
				x.k, x.what = "kind", "who used to cross the road when they saw you"
				say(x.who .. " watched you hold it. They nodded, once. It isn't nothing.")
			end
			return
		end
		if won == false then
			local vital = sim.vital
			local before = life.stats[vital] or 0
			life.stats[vital] = math.min(sim:maxHealthOf(life), before + 12)
			say(x.who .. " got you out of there. Neither of you is counting any more.", { [vital] = life.stats[vital] - before })
			x.used = life.age
		elseif won == true and rel then
			rel.bond = math.clamp((rel.bond or 50) + 6, 0, 100)
		end
	end

	-- ── the words ──
	function api.fillTokens(_sim: any, life: any, ctx: any)
		local x = life.mem and Memory.byN(life, life.mem.now)
		ctx.memWho = (x and x.who) or "someone you met once"
		ctx.memWhere = (x and x.where) or "that street"
		ctx.memWhat = (x and x.what) or "someone you helped"
		ctx.memWhereC = (string.gsub(ctx.memWhere, "^%l", string.upper))
		ctx.memAgo = if x then Memory.ago(life.age - x.age) else "years ago"
		ctx.memAgoC = (string.gsub(ctx.memAgo, "^%l", string.upper))
	end
	return api
end

return Memory
