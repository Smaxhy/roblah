--[[
	A YEAR WORTH PRESSING FOR (Games/BitLeveling/Birthday.luau, Events/Birthdays*.luau): what is put away on one birthday
	opens on the next of the nine, for real; the years ahead always say something before you press; what they promise is
	true (the ages are the activities' own); nothing of a Hunter at seven; an old save without any of it loads and plays.
		lune run tests/birthday_check
]]
local process = require("@lune/process")
local V = require("./variety_lib")
local ctx = V.boot()
local pack, sim = ctx.pack, ctx.sim
local B = pack.birthday
local fails = 0
local function check(ok: boolean, what: string, got: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or got == nil then "" else "  (" .. tostring(got) .. ")"))
	if not ok then
		fails += 1
	end
end

print("1. the cards and what they put away")
do
	local bad, asked = {}, {}
	for shelf, ids in B.B.CARDS do
		for _, id in ids do
			local e = sim.eventsById[id]
			if not e then
				table.insert(bad, id .. ": no card")
				continue
			end
			local free = 0
			for _, c in e.choices do
				local key = string.match((c.result.setFlags or {})[1] or "", "^bdi_(.+)$")
				if not key or not B.GIFTS[key] then
					table.insert(bad, id .. ": an answer puts nothing away")
				else
					asked[key] = true
				end
				free += if c.requires then 0 else 1
				if shelf == "kid" and string.find(string.lower(e.text .. c.label .. c.hint .. c.result.log .. B.GIFTS[key].text .. B.GIFTS[key].wait), "hunter") then
					table.insert(bad, id .. ": a Hunter at seven")
				end
			end
			if free < 2 then
				table.insert(bad, id .. ": fewer than two answers anyone can give")
			end
		end
	end
	for key, g in B.GIFTS do
		if not asked[key] then
			table.insert(bad, key .. ": nobody can put it away")
		end
		if not (g.wait and g.title and g.text and next(g.result)) or #g.wait > 44 then
			table.insert(bad, key .. ": words or a reward missing, or too long a wait line")
		end
	end
	check(#bad == 0, "every answer puts something away, and everything that opens is worth something", table.concat(bad, "; "))
	local wrong = {}
	for _, o in B.B.OPENS do
		for _, id in o.ids do
			local a = pack.activities.byId and pack.activities.byId[id]
			if not a then
				for _, x in pack.activities.list or pack.activities do
					if type(x) == "table" and x.id == id then
						a = x
					end
				end
			end
			if not a or (a.minAge or 0) ~= o.age then
				table.insert(wrong, string.format("%s: said %d, is %s", id, o.age, tostring(a and a.minAge)))
			end
		end
	end
	check(#wrong == 0, "what an age is said to open opens at that age", table.concat(wrong, "; "))
end

print("2. six lives, year by year")
do
	local quiet, opened, put, years, hunterKid, grew = {}, 0, 0, 0, {}, 0
	local early = {}
	local ageUp = sim.ageUp
	local data = V.newProfile("Han")
	sim.ageUp = function(self: any, life: any, ...)
		local said = B.ahead(self, life)
		years += 1
		if #said == 0 and life.age < 79 then
			table.insert(quiet, tostring(life.age))
		end
		for _, a in said do
			if a.left < 1 then
				table.insert(early, a.text)
			end
			if life.age < 12 and string.find(string.lower(a.text), "hunter") then
				table.insert(hunterKid, a.text)
			end
		end
		local before = if life.bd and life.bd.last then life.bd.last.age else nil
		local r, err = ageUp(self, life, ...)
		if life.bd and life.bd.last and life.bd.last.age ~= before then
			opened += 1
		end
		if life.bd and life.bd.grew and life.bd.grew.age == life.age then
			grew += 1
		end
		return r, err
	end
	for l = 1, 6 do
		local life = V.startLife(ctx, data, 9100 + l * 7919, {})
		V.playLife(ctx, life, 77 + l, {})
		V.recordDeath(ctx, data, life)
		for id in life.history do
			if string.sub(id, 1, 3) == "bd_" then
				put += 1
			end
		end
	end
	sim.ageUp = ageUp
	check(#quiet == 0, string.format("%d years, and every one had something ahead before the press", years), table.concat(quiet, " "))
	check(#early == 0, "nothing ahead is already here", early[1])
	check(#hunterKid == 0, "no Hunter in the years ahead before twelve", hunterKid[1])
	check(put >= 24, string.format("%d things put away in six lives", put))
	check(opened >= put * 0.6, string.format("%d of them opened (the rest were still shut when the life ended)", opened))
	check(grew >= 30, string.format("%d grown years added something of their own", grew))
end

print("3. it opens on its day, and not twice; an old save")
do
	local data = V.newProfile("Seo")
	local life = V.startLife(ctx, data, 4242, {})
	life.age = 13
	life.flags.bdi_k_coins = true
	life.bd = nil
	local money = life.money
	local report = { entries = {} }
	life.age = 9
	B.collect(life)
	check(life.bd.put[1] ~= nil and life.bd.put[1].opens == 14, "put away at nine, it opens at fourteen", life.bd.put[1] and life.bd.put[1].opens)
	life.age = 14
	life.queue, life.pending = {}, nil
	B.year(sim, life, report)
	check(life.money > money and #life.bd.put == 0, "on the day it is in your hand", life.money - money)
	check(B.view(sim, life).opened ~= nil, "and the screen can say so")
	local again = life.money
	B.year(sim, life, report)
	check(life.money == again, "once")
	life.bd = nil
	check(type(B.view(sim, life).ahead) == "table", "a save from before has years ahead as well")
end
print(if fails == 0 then "\nall held" else string.format("\n%d check(s) failed", fails))
process.exit(if fails == 0 then 0 else 1)
