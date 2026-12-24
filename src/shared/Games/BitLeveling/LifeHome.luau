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
			table.insert(life.scheduled, { event = "llh_match", age = life.age + 2 })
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
	function LH.inherit(sim: any, parent: any, heir: any)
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
	end
	api.inherit = LH.inherit -- (called where an heir's life begins: init.luau)
end

return LH
