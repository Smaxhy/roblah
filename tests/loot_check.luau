--[[
	LOOT AND THE TEST MENU (BitLeveling): what a chest, a crystal and a weapon cache give, said
	plainly; and the mod menu's weapons by grade and good chests.

	  1. a good chest (Engine/HunterWorld.chestResult) at every grade: more money the higher the
	     grade, always a weapon of two stars or more near its grade, the Forge's spoils; the
	     toast's label (HW.lootLabel) names the weapon
	  2. the mod menu (server/Admin): "weapon" gives a weapon of the grade asked for, of the life's
	     own class, with the stars asked for (shiny when asked), and says its name; "chest" opens
	     a good chest for them and says what was in it; a non-admin can do neither
	  3. the walked city's drops say what they are (server/HunterLive): a crystal names its grade
	     and grows with it, a weapon cache names its grade, its toast names the weapon; how
	     often a weapon comes is Hunter/Drops (tests/drops_check); the crystal and chest pay are the Forge's income table's own
	Run: lune run tests/loot_check
]]

local process = require("@lune/process")
local fs = require("@lune/fs")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local HW = Loader.require(root.Engine.HunterWorld)
local Money = Loader.require(root.Engine.Money)
local Weapons = Loader.require(root.Hunter.Weapons)
local Forge = Loader.require(root.Hunter.Forge)
local sim = Engine.new(pack)

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	if not ok then
		failures += 1
	end
end

local function hunter(seed: number, class: string?): any
	local life = sim:newLife({ seed = seed, difficulty = "normal" })
	life.age = 24
	life.form = "hunter_c"
	life.flags = life.flags or {}
	if class then
		life.flags["class_" .. class] = true
	end
	life.money = 0
	return life
end
-- the weapon that came: the one in hand or in the stash that wasn't there before
local function newOne(before: { string }, after: { string }): string?
	local count = {}
	for _, id in before do
		count[id] = (count[id] or 0) + 1
	end
	for _, id in after do
		if (count[id] or 0) > 0 then
			count[id] -= 1
		else
			return id
		end
	end
	return nil
end
local function weaponsOf(life: any): { string }
	local out = {}
	if life.gear and life.gear.weapon then
		table.insert(out, life.gear.weapon)
	end
	for _, id in life.stash or {} do
		if Weapons.parse(id) then
			table.insert(out, id)
		end
	end
	return out
end

print("1. a good chest")
local lastPay = 0
for g = 1, 6 do
	local life = hunter(100 + g)
	local had = weaponsOf(life)
	local before = #had
	local crystals0 = Forge.mats(life).crystals
	local result = HW.chestResult(g)
	check(result.money > lastPay, string.format("grade %d: %s, more than the grade below", g, Money.say(result.money)))
	lastPay = result.money
	check(result.loot and result.loot.chance == 1 and result.loot.minStars == 2 and result.loot.rank == g, "grade " .. g .. ": always a weapon of two stars or more")
	local report = sim.newReport()
	sim:applyResult(life, result, report)
	check(life.money >= result.money, "grade " .. g .. ": the money is theirs", life.money)
	local after = weaponsOf(life)
	check(#after > before, "grade " .. g .. ": the weapon is theirs (in hand or in the stash)")
	local label = HW.lootLabel(report)
	check(type(label) == "string" and #label > 3, "grade " .. g .. ": the toast can name it", label)
	local base, stars = Weapons.parse(newOne(had, after))
	local w = base and Weapons.byId[base]
	check(w and math.abs(w.grade - g) <= 1 and (stars or 0) >= 2, "grade " .. g .. ": near its grade, two stars or more", base)
	check(Forge.mats(life).crystals > crystals0, "grade " .. g .. ": the Forge's spoils too")
end
check(string.find(HW.chestResult(6).log, "billion", 1, true) == nil and string.find(HW.chestResult(6).log, "400 million won", 1, true) ~= nil, "the log says the money in words")

print("2. the mod menu: weapons by grade, good chests")
do
	-- a small server: the sessions, the handlers, a player who's an admin in Studio
	local handlers = {}
	local life = hunter(7, "mage")
	local pushed = {}
	local target = { UserId = 77, Name = "Tester" }
	local session = { openingFinished = true, profile = { Data = { life = life, links = {} } } }
	local S = {
		sim = sim, Content = pack, handlers = handlers, Engine = Engine,
		Config = { admin = { studio = true } }, sessions = { [target] = session },
		pushTo = function(_, payload)
			table.insert(pushed, payload)
		end,
		metaView = function()
			return {}
		end,
		recordDeath = function() end,
		lanternFor = function() end,
	}
	local studio = true
	Loader.globals = {
		game = {
			GetService = function(_, name)
				if name == "RunService" then
					return { IsStudio = function()
						return studio
					end }
				elseif name == "Players" then
					return { GetPlayerByUserId = function(_, id)
						return if id == 77 then target else nil
					end, GetPlayers = function()
						return { target }
					end }
				end
				return {}
			end,
			CreatorType = "Group", CreatorId = 0,
		},
		Enum = { CreatorType = { User = "User", Group = "Group" } },
	}
	local server = Loader.preload(Loader.node("src/server", "Server", nil))
	local okA, Admin = pcall(Loader.require, server.Admin)
	check(okA, "the mod menu's server loads", Admin)
	local okI, errI = pcall(function()
		Admin.install(S)
	end)
	check(okI, "and installs", errI)
	if okA and okI then
		for g = 1, 6 do
			local had = weaponsOf(life)
			local n0 = #had
			local res = handlers.admin(target, session, { op = "weapon", target = 77, grade = g, stars = 3 })
			local list = weaponsOf(life)
			local base, stars, shiny = Weapons.parse(newOne(had, list))
			local w = base and Weapons.byId[base]
			check(res.ok and #list > n0 and w and w.grade == g and stars == 3 and not shiny, string.format("a %s-rank weapon, three stars", Weapons.GRADES[g]), res.error or base)
			check(w and Weapons.classOf(base) == "mage", "of their own class", base and Weapons.classOf(base))
			check(type(res.toast) == "string" and string.find(res.toast, "Gave ", 1, true) == 1, "the toast names it", res.toast)
		end
		local had = weaponsOf(life)
		local res = handlers.admin(target, session, { op = "weapon", target = 77, grade = 6, stars = 3, shiny = true })
		local _, _, shiny = Weapons.parse(newOne(had, weaponsOf(life)))
		check(res.ok and shiny == true, "a shiny one when asked", res.error)
		local m0 = life.money
		res = handlers.admin(target, session, { op = "chest", target = 77, grade = 5 })
		check(res.ok and life.money >= m0 + HW.CHEST_PAY[5], "a good chest, opened for them", res.error)
		check(type(res.toast) == "string" and string.find(res.toast, Money.say(HW.CHEST_PAY[5]), 1, true) ~= nil, "and the toast says what was in it", res.toast)
		studio = false
		res = handlers.admin(target, session, { op = "weapon", target = 77, grade = 6 })
		check(not res.ok, "not an admin: no weapon")
	end
end

print("3. the walked city's drops")
local liveSrc = fs.readFile("src/server/HunterLive/init.luau")
local dungeonSrc = fs.readFile("src/server/HunterLive/Dungeon.luau")
local clientSrc = fs.readFile("src/client/HunterLive.luau")
check(string.find(liveSrc, 'prompt.ObjectText = HW.rankLetter(math.clamp(rank,1,6)).." • Mana crystal"', 1, true) ~= nil, "a crystal says its grade")
check(string.find(liveSrc, "c.Size = Vector3.new(0.8, 1.4, 0.8) * k", 1, true) ~= nil and string.find(liveSrc, "local k = look.size", 1, true) ~= nil and string.find(liveSrc, "local look = CRYSTAL_LOOK[r]", 1, true) ~= nil, "and grows and colours with it")
check(string.find(liveSrc, 'pp.ObjectText = HW.rankLetter(r) .. " • Weapon cache"', 1, true) ~= nil, "a weapon cache says its grade")
-- (the owner's reward card, fx "bagReward": the item's own name and picture)
check(string.find(liveSrc, "reward.gearId=e.gearId reward.item=sim.pack.gear[e.gearId].name", 1, true) ~= nil, "and its reward card names the weapon")
check(string.find(liveSrc, "A weapon! (check your life's log)", 1, true) == nil, "the old unclear toast is gone")
check(string.find(dungeonSrc, "Drops.chest(lootRank, big, life.stats.luck)", 1, true) ~= nil and string.find(dungeonSrc, "CHEST_WEAPON", 1, true) == nil, "a chest's and a hoard's weapon go by Hunter/Drops (tests/drops_check)")
check(string.find(dungeonSrc, '{fx="bagReward",big=big,summary=summary,item=awarded,gearId=gearId', 1, true) ~= nil, "a chest's reward card says what was in it")
local modSrc = fs.readFile("src/server/AdminTools/Actions.luau")
check(string.find(clientSrc, '"TEST WEAPON E"', 1, true) == nil and string.find(modSrc, 'op = "chestDrop"', 1, true) ~= nil and string.find(modSrc, 'op = "weapon"', 1, true) ~= nil, "test weapons and chests come from the mod menu, not a button on the walk's screen")
local function nums(t: { number }): string
	local out = {}
	for _, n in t do
		table.insert(out, tostring(n))
	end
	return table.concat(out, ", ")
end
check(string.find(liveSrc, "CRYSTAL_PAY = { " .. nums(Forge.INCOME.crystal) .. " }", 1, true) ~= nil, "a crystal's pay is the Forge's income table's own")

if failures > 0 then
	print(string.format("\n%d FAILED", failures))
	process.exit(1)
end
print("\nall held")
