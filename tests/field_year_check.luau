--[[
	A YEAR IN THE FIELD (server/HunterLive/Progress.year): a licensed Hunter who lives mostly on the life
	screens gets a little Hunter XP with every +1 YEAR, so their moves open too. Once a year of the life,
	never before the licence, and only up to Progression.XP.yearTo.
	Run: lune run tests/field_year_check
]]
local Rig = require("./work_rig")
Rig.run("field_year_check", { hunters = { { "Mina", 501, 1, "fighter" } } }, function(t)
	local check = t.check
	local P = t.h.require(t.h.sharedRoot.Hunter.Progression)
	local w = t.who[1]
	local life, data = w.life, w.session.profile.Data
	local function xp(): number
		return (data.hlProg and data.hlProg.xp) or 0
	end
	local function year(): boolean
		t.wait(1) -- (a person's pace: the server turns away a press right after a press)
		life.pending, life.queue, life.battle, life.run = nil, {}, nil, nil
		life.stats.health = 100
		local r = w.call("ageUp", {})
		return type(r) == "table" and r.ok == true
	end
	local x0, age = xp(), life.age
	check(year() and life.age == age + 1, "a year older", life.age)
	local one = xp() - x0
	check(one >= P.XP.year[1] and one <= P.XP.year[1] * 1.6, "and a little XP for it", one)
	local years = 1
	while P.levelOf(xp()) < 5 and years < 12 and life.alive do
		year()
		years += 1
	end
	check(P.levelOf(xp()) >= 5 and years >= 3, "level 5, and the Power slot, after some years of it", years)
	data.hlProg.xp = P.totalFor(P.XP.yearTo)
	local top = xp()
	year()
	check(xp() == top, "from level " .. P.XP.yearTo .. " on it is the Gates that teach", xp() - top)
	data.hlProg.xp = 0
	life.flags.licensed = nil
	year()
	check(xp() == 0, "nothing without a license", xp())
end)
