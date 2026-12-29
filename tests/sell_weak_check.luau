--!nocheck
--[[ The bag's one press, "sell the weaker ones": what goes, what never goes, and what it pays.
     lune run tests/sell_weak_check ]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local bad = 0
local function check(ok, what)
	if ok then print("  ok    " .. what) else bad += 1 print("  FAIL  " .. what) end
end
local src = fs.readFile("src/shared/Engine/Sim.luau")
local a = string.find(src, "function Sim:weakGear", 1, true)
local b = string.find(src, "-- a bigger bag: more room in the stash", a, true)
local chunk = string.sub(src, a, b - 1)
local Sim = require("@lune/luau").load("local Sim = {}\nlocal function newReport() return {} end\n" .. chunk .. "\nreturn Sim")()
local function w(power, extra)
	local t = { slot = "weapon", name = "w", value = 10, weapon = { base = "b", power = power, enchants = {} } }
	for k, v in extra or {} do t.weapon[k] = v end
	return t
end
local gear = {
	mine = w(100), weak1 = w(40), weak2 = w(60), strong = w(160), same = w(100), shiny = w(20, { shiny = true }),
	["ench+keen3"] = w(20), levelled = w(20), saved = w(20), keep = w(20),
	coat = { slot = "armor", name = "coat", value = 90 }, rag = { slot = "armor", name = "rag", value = 5 }, ring = { slot = "ring", name = "ring", value = 1 },
}
gear.keep.keep = true
local sim = setmetatable({ pack = { gear = gear }, gearValue = function(_, id) return gear[id].value end, push = function(_, _, r, e) r[1] = e end }, { __index = Sim })
local function life()
	return { alive = true, money = 100, gear = { weapon = "mine", armor = "coat" }, weaponXp = { levelled = 40 }, loadouts = { ["1"] = { weapon = "saved" } },
		stash = { "weak1", "strong", "weak2", "same", "shiny", "ench+keen3", "levelled", "saved", "keep", "rag", "ring" } }
end
local l = life()
local ids, pay = sim:weakGear(l)
check(table.concat(ids, ",") == "weak1,weak2,rag" and pay == 25, "only what is weaker than what you carry: " .. table.concat(ids, ",") .. " for " .. pay)
check(#l.stash == 11 and l.money == 100, "asking what is weak sells nothing")
local rep = sim:sellWeak(l)
check(rep ~= nil and l.money == 125, "the money is what the button said")
check(table.concat(l.stash, ",") == "strong,same,shiny,ench+keen3,levelled,saved,keep,ring", "stronger, equal, shiny, enchanted, levelled, saved and kept ones stay, and a slot you wear nothing in")
local none, why = sim:sellWeak(l)
check(none == nil and type(why) == "string" and l.money == 125, "a second press sells nothing more")
local dead = life() dead.alive = false
check(sim:sellWeak(dead) == nil and #dead.stash == 11, "not in a life that is over")
local busy = life() busy.run = {}
check(sim:sellWeak(busy) == nil and #busy.stash == 11, "not in the middle of a fight")
print(if bad == 0 then "sell_weak_check: all good" else "sell_weak_check: " .. bad .. " failed")
process.exit(if bad == 0 then 0 else 1)
