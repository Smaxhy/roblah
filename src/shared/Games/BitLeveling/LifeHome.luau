--[[
	WHO LIVES THERE (BitLeveling, ORIGINAL GAME CONTENT): the half of the life's loops that is
	people. LifeLoops.install calls LifeHome.install(pack, api); the cards are Events/Loop_Home.

	A PARTNER is one of your people (relation kind "partner"): an adult, met on a card as an adult,
	of any gender. rel.wants is what they'd like most (LH.WANTS); it changes when it's been answered.
	Their bond settles by itself and never drops far enough to end anything: only two answers in a
	row can lead to the suitcase, and even that has "give me till spring".

	CHILDREN are relations of kind "child". What's said to them leaves marks (rel.marks: brave,
	kind, clever, steady), a dream (rel.dream), and how close they are. When one of them is the next
	life, those are the stats it starts with, and what it was told (LH.inherit).
]]
local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))

local LH = {}

LH.WANTS = {
	time = "More evenings together",
	kids = "A child in the small room",
	safe = "You, home in one piece",
	place = "A place of your own",
	dream = "A letter they're waiting for",
}
LH.DREAMS = {
	hunter = "being a Hunter", vet = "a hospital for animals", money = "a job that pays",
}
-- what a child keeps hearing afterwards, by the mark that went deepest
LH.TOLD = {
	brave = "Go first. Be scared after.", kind = "Find the one who's standing alone.", clever = "Don't guess. Go and look.",
	steady = "Be the one who's still there.", none = "Shut the door, you're letting the heat out.",
}
LH.MARKS = { brave = "willpower", kind = "charisma", clever = "intelligence", steady = "vitality" }

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end
local function dice(life: any, salt: string): any
	return { rng = Rng.seed(hash(tostring(life.id) .. ":" .. tostring(life.age) .. ":" .. salt)) }
end

function LH.install(pack: any, api: any)
	local ACTS = api.ACTS
	pack.relationKinds.partner = pack.relationKinds.partner or { name = "Partner", family = true }
	pack.relationKinds.parent = pack.relationKinds.parent or { name = "Parent", family = true }
	local ADULT = pack.meta.adultAge or 18

	local function nextWant(life: any, p: any)
		local L = life.loops
		local had = L.wants or {}
		local list = {}
		for _, k in { "time", "kids", "safe", "place", "dream" } do
			local ok = not had[k]
			if k == "kids" then
				ok = ok and #api.kids(life) == 0 and not life.flags.ll_nokids and life.age >= 24 and life.age <= 45
			elseif k == "safe" then
				ok = ok and life.flags.licensed == true
			elseif k == "place" then
				ok = ok and not life.home and (life.flags.homeTier or 0) <= 0
			end
			if ok then
				table.insert(list, k)
			end
		end
		p.wants = if #list > 0 then Rng.pick(dice(life, "want"), list) else nil
		p.wantWords = p.wants and LH.WANTS[p.wants]
	end

	local function say(sim: any, life: any, report: any, text: string, tone: string?)
		sim:push(life, report, { kind = if tone then "system" else "log", tone = tone, text = text })
	end

	-- somebody new, about your own age, and grown up
	function ACTS.meet(sim: any, life: any, _report: any)
		if life.age < 22 or api.partner(life) then
			return
		end
		local lo, hi = math.max(21, life.age - 6), life.age + 6
		local r = sim:addRelation(life, { kind = "friend", bond = 58, age = { lo, hi } })
		if r and (r.age or 0) >= 21 then
			life.loops.match = r.id
			life.flags.ll_match = true
			-- (how it is asked: the one this player hasn't met for longest)
			local ways = { "llh_match", "llh_match_2", "llh_match_3" }
			if sim.pack.variety and sim.pack.variety.least then
				ways = sim.pack.variety.least(life, ways)
			end
			table.insert(life.scheduled, { event = ways[1 + (life.age + #tostring(life.first or "")) % #ways], age = life.age + 2 })
		end
	end
	local function match(sim: any, life: any): any
		local id = life.loops.match
		local r = id and sim:relationById(life, id)
		return if r and r.alive and (r.age or 0) >= ADULT then r else nil
	end
	function ACTS.movein(sim: any, life: any, report: any)
		local r = match(sim, life)
		life.flags.ll_match = nil
		if not r or api.partner(life) or life.age < ADULT then
			return
		end
		r.kind = "partner"
		r.partnerSince = life.age
		r.bond = math.max(r.bond or 0, 70)
		life.flags.has_partner, life.flags.partnered = true, true
		nextWant(life, r)
		say(sim, life, report, r.first .. " lives with you now. Two names on the door.", "good")
		sim:highlight(life, "Made a home with " .. r.first .. ".")
	end
	function ACTS.friends(_sim: any, life: any)
		life.flags.ll_match = nil
	end
	function ACTS.marry(sim: any, life: any, report: any)
		local p = api.partner(life)
		if p and life.age >= ADULT and (p.age or 0) >= ADULT and not p.married then
			p.married, p.marriedAt = true, life.age
			life.flags.married = true
			say(sim, life, report, "You and " .. p.first .. " are married.", "good")
			sim:highlight(life, "Married " .. p.first .. ".")
		end
	end
	function ACTS.part(sim: any, life: any, report: any)
		local p = api.partner(life)
		if p then
			p.kind, p.married, p.wants, p.wantWords = "friend", nil, nil, nil
			p.former = true
			p.bond = math.max(45, p.bond or 0)
			life.flags.married, life.flags.has_partner, life.flags.partnered = nil, nil, nil
			life.loops.wants = {}
			say(sim, life, report, p.first .. " has a door of their own now. You both kept a key.")
			sim:highlight(life, p.first .. " and you went separate ways, kindly.")
		end
	end
	function ACTS.child(sim: any, life: any, report: any, _fx: any, age: string?)
		if life.age < 22 or #api.kids(life) >= 4 then
			return
		end
		local n = tonumber(age) or 0
		local r = sim:addRelation(life, { kind = "child", bond = if n > 0 then 60 else 82, age = { n, n } })
		if r then
			life.loops.kid = r.id
			say(sim, life, report, if n > 0 then string.format("%s, who's %d, lives with you now.", r.first, n) else r.first .. ". That's the name you gave them.", "good")
			sim:highlight(life, if n > 0 then "Gave " .. r.first .. " a home." else r.first .. " was born.")
		end
	end

	-- what an answer did to them (LifeLoops.apply)
	function api.applyHome(_sim: any, life: any, fx: any)
		local p, kid = api.partner(life), api.kidNow(life)
		if fx.wantMet and p then
			local L = life.loops
			L.wants = L.wants or {}
			if p.wants then
				L.wants[p.wants] = true
			end
			p.wants, p.wantWords = nil, nil
			p.wantAt = life.age + 3
		end
		if kid then
			if fx.kidTrait and LH.MARKS[fx.kidTrait] then
				kid.marks = kid.marks or {}
				kid.marks[fx.kidTrait] = (kid.marks[fx.kidTrait] or 0) + 1
			end
			if fx.kidDream and LH.DREAMS[fx.kidDream] then
				kid.dream, kid.dreamWords = fx.kidDream, LH.DREAMS[fx.kidDream]
			end
		end
	end

	-- a year under one roof
	function api.homeYear(_sim: any, life: any, raids: number, lost: number)
		local L = life.loops
		local p = api.partner(life)
		life.flags.has_partner = if p then true else nil
		life.flags.partnered = if p then true else nil
		if not p then
			life.flags.married = nil
		end
		local first = L.first
		local function talked(r: any): boolean
			for _, at in r.talked or {} do
				if at >= life.age - 1 then
					return true
				end
			end
			return false
		end
		local function settle(r: any, n: number, floor: number)
			local b = r.bond or 50
			if n < 0 then
				r.bond = if b > floor then math.max(floor, b + n) else b + (if b < floor - 6 then 0 else 1)
			else
				r.bond = math.min(100, b + n)
			end
		end
		if p then
			local n = -1 + (if first == "home" then 4 else 0) + (if talked(p) then 2 else 0)
			if p.wants == "time" and (first == "work" or first == "money" or first == "craft") then
				n -= 2
			elseif p.wants == "safe" and (raids >= 5 or lost > 0) then
				n -= 2
			end
			settle(p, n, 40)
			if p.wants == nil and life.age >= (p.wantAt or 0) then
				nextWant(life, p)
			end
		end
		for _, k in api.kids(life) do
			settle(k, -1 + (if first == "home" then 3 else 0) + (if talked(k) then 2 else 0) - (if raids >= 6 then 1 else 0), 42)
		end
	end

	-- ── the walked city and the Gates (server/HunterLive/PlaceRooms; Engine/Battle.finish) ──
	-- who is in when you come home: your partner, the children, whoever has moved in
	local function family(life: any): { any }
		local out = {}
		for _, r in life.relations do
			local k = pack.relationKinds[r.kind]
			if r.alive and k and k.family and not r.userId then
				table.insert(out, r)
			end
		end
		return out
	end
	function api.homePeople(life: any): { any }
		local out = {}
		local function add(r: any)
			table.insert(out, { id = r.id, name = r.first, age = r.age or 30, kind = r.kind })
		end
		local p = api.partner(life)
		if p then
			add(p)
		end
		for _, k in api.kids(life) do
			if (k.age or 0) >= 3 and k.age <= 20 then
				add(k)
			end
		end
		-- (the old ones till you're 24, or when they've come to live with you: Family's rel.fy.live)
		for _, r in family(life) do
			local fy = type(r.fy) == "table" and r.fy or {}
			local old = r.kind == "mother" or r.kind == "father" or r.kind == "parent" or r.kind == "grandparent" or r.kind == "guardian"
			if not fy.away and (fy.live or old and (life.flags.llh_kin_in or life.age < 24)) then
				add(r)
			end
		end
		return out
	end
	-- what they say, by how things are
	function api.homeLine(life: any, r: any): string
		local L = life.loops
		local bond = r.bond or 50
		local function one(list: { string }): string
			return list[1 + hash(tostring(r.id) .. ":" .. tostring(life.age) .. ":" .. tostring(L and L.hn or 0)) % #list]
		end
		if r.kind == "partner" then
			if bond < 44 then
				return "'There's food in the fridge.' It's said very politely."
			end
			local w = ({
				time = "'Stay a bit. The Gates will still be there at six.'",
				kids = "'I was only looking at the small room. It gets the sun.'",
				safe = "'Turn round. Show me both hands. Good.'",
				place = "'Two rooms,' they read out. 'A tree.'",
				dream = "'There's a letter. It can wait.' They haven't moved away from it.",
			})[r.wants or ""]
			return w or one({ "'You're back. Boots.'", "'There's rice. You've got dust on your ear.'", "'I heard you on the stairs. You always miss the third one.'" })
		elseif r.kind == "child" then
			local age = r.age or 8
			if bond < 45 then
				return "'Oh. Hi.' They go on drawing. It's a house with one window lit."
			elseif r.dream == "hunter" and age >= 9 and age < 18 then
				return "'Do the thing with your feet again. Slower.'"
			elseif age < 7 then
				return one({ "'Did you see a monster? What was it called? Didn't you ASK?'", "'I drew you. That's you. That's your hair.'" })
			elseif age < 13 then
				return one({ "'I told everybody you'd be back by supper. I said supper.'", "'Can I hold it? Can I hold the end of it?'" })
			elseif age < 18 then
				return "'Hi.' One headphone comes out. From them, that's a lot."
			end
			return "'I was in the area,' they say. They live an hour away."
		elseif L and L.bar.home < 40 then
			return "'We thought you were the postman.' Then, quickly: 'Come in, come in.'"
		end
		return one({ "'Have you eaten?' You have. You eat again.", "'You look thin. Sit.'", "'We saw it on the news. We weren't worried. We watched it four times.'" })
	end
	-- a word with one of them: the first in a year counts as time together
	function api.homeTalk(sim: any, life: any, id: number): string?
		api.join(sim, life)
		local r = sim:relationById(life, id)
		if not r or not r.alive then
			return nil
		end
		local text = r.first .. ": " .. api.homeLine(life, r)
		r.talked = r.talked or {}
		if r.talked.home_door ~= life.age then
			r.talked.home_door = life.age
			r.bond = math.min(100, (r.bond or 50) + 3)
			api.move(life, "home", 2)
			text ..= " (Closer)"
		end
		return text
	end
	-- at the front door before there's a home of your own
	function api.doorLine(sim: any, life: any): string?
		local L = api.join(sim, life)
		local best = nil
		for _, r in family(life) do
			if (r.age or 0) >= 3 and (best == nil or ((r.talked and r.talked.home_door) or 0) < ((best.talked and best.talked.home_door) or 0)) then
				best = r
			end
		end
		return if best and L then api.homeTalk(sim, life, best.id) else nil
	end
	-- a night in your own bed: once a year it does more than heal
	function api.homeRest(life: any): string?
		local L = life and life.loops
		if not L or L.last.bed == life.age then
			return nil
		end
		L.last.bed = life.age
		api.move(life, "body", 3)
		return "You sleep till ten, in your own bed. You feel fully healed, and better than you have for a while."
	end
	-- after a Gate: the bank's tenth, and once a year whoever noticed you were gone
	function api.afterGate(sim: any, life: any, won: boolean, report: any, gained: number): (any, string?)
		local L = api.join(sim, life)
		-- (what the bank took and what's left, for the results plate; and the word from home)
		local loan = nil
		if (L.debt or 0) > 0 and gained >= 10 then
			local n = math.min(L.debt, math.floor(gained * 0.1))
			life.money -= n
			L.debt -= n
			loan = { n = n, left = L.debt }
			sim:push(life, report, { kind = "system", tone = "neutral", text = if L.debt <= 0 then "The bank takes " .. api.say(n) .. " of that, and you're clear. You owe nobody." else "The bank takes its tenth of that: " .. api.say(n) .. ". You still owe " .. api.say(L.debt) .. ".", deltas = { money = -n } })
		end
		if L.last.gate == life.age or life.age < 12 then
			return loan, nil
		end
		L.last.gate = life.age
		local p, kid = api.partner(life), nil
		for _, k in api.kids(life) do
			if (k.age or 0) >= 3 and k.age < 18 then
				kid = k
			end
		end
		local text
		if L.bar.body < 32 then
			text = "You fell asleep on the bus home and went two stops past. You're worn out. A year of looking after yourself would put it right."
		elseif kid and (p == nil or life.age % 2 == 0) then
			kid.bond = math.min(100, (kid.bond or 50) + 1)
			text = if won then kid.first .. " met you at the door, counted your fingers, and told everybody ten." else kid.first .. " didn't ask how it went. " .. kid.first .. " just moved over and gave you half the blanket."
		elseif p then
			p.bond = math.min(100, (p.bond or 50) + 1)
			text = if won then p.first .. " had left the hall light on. It's a small bulb. You could see it from the corner." else p.first .. " looked at you, put the pan back on, and didn't say one word till you'd eaten."
		elseif L.bar.home < 40 and #family(life) > 0 then
			text = "Nobody rang to ask if you were all right. It's been a while since you rang them."
		end
		if text then
			sim:push(life, report, { kind = "log", text = text })
		end
		return loan, text
	end

	-- somebody who was sharing a home before there was anywhere to write it down
	function api.joinHome(_sim: any, life: any)
		if life.age >= ADULT and life.flags.partnered and not api.partner(life) then
			local best = nil
			for _, r in life.relations do
				if r.alive and r.kind == "acquaintance" and not r.userId and not r.roster and (r.age or 0) >= ADULT and (best == nil or (r.bond or 0) > (best.bond or 0)) then
					best = r
				end
			end
			if best and (best.bond or 0) >= 50 then
				best.kind, best.partnerSince = "partner", life.age
				best.bond = math.max(60, best.bond)
			end
		end
		local p = api.partner(life)
		if p and not p.wants then
			nextWant(life, p)
		end
	end

	-- the child you brought up, as the next life
	function LH.inherit(sim: any, parent: any, heir: any, report: any?)
		local from = nil
		for _, r in parent.relations do
			if r.kind == "child" and r.first == heir.first and (from == nil or r.age == heir.age) then
				from = r
			end
		end
		if not from then
			return
		end
		local told = nil
		local best = 0
		for mark, stat in LH.MARKS do
			local n = math.min(3, (from.marks and from.marks[mark]) or 0)
			if n > 0 and heir.stats[stat] then
				heir.stats[stat] = math.min(math.max(heir.stats[stat], sim:statCap(heir, stat)), heir.stats[stat] + 3 * n)
				if n > best or (n == best and mark < (told or "")) then
					told, best = mark, n
				end
			end
		end
		local close = (from.bond or 50) >= 65
		if close and heir.stats.luck then
			heir.stats.luck = math.min(math.max(heir.stats.luck, sim:statCap(heir, "luck")), heir.stats.luck + 3)
		end
		heir.flags[if close then "ll_raised_close" else "ll_raised_far"] = true
		heir.raised = { by = parent.first, mark = told, close = close, dream = from.dream }
		table.insert(heir.scheduled, { event = "llh_heir", age = heir.age + 1 })
		-- (whoever you shared the house with is still in it)
		local p = api.partner(parent)
		if p then
			table.insert(heir.relations, { id = heir.nextRelId, kind = "parent", first = p.first, last = p.last, age = p.age, bond = math.max(55, p.bond or 55), alive = true, look = p.look })
			heir.nextRelId += 1
		end
		-- (who comes, what's on the shelf, what the name is worth: Family)
		if pack.family and pack.family.inherit then
			pack.family.inherit(sim, parent, heir, from, report)
		end
	end
	api.inherit = LH.inherit -- (called where an heir's life begins: init.luau)
end

return LH
