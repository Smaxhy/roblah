--[[
	THE STRONGEST WEAPONS IN THE GAME (Hunter/Measure/Arms: THE SYSTEM's six, `bn_`). Every other weapon of every
	class is held under them here, so that a later one can't pass them unseen:
	  1. on paper: each weapon there is, at every number of stars, plain and shiny, against its class's own (a
	     fifth over it or more); and every label of theirs says so (Weapons.gradeWord), none of them empty
	  2. they stay with whoever won them: not sold, listed, traded or given away; finished the day they are handed
	     over (Hunter/Forge.finished), a star more the next time, and put right once in a life from before that
	  3. in a fight, on the live server: each A and S weapon of the class, all five stars, shiny, at its last level, with
	     the six best enchants there are, against the same boss. THE SYSTEM's is about 1.3 times the best of them; and as
	     it is the day they win it (four stars, no shine) it is already over all of them
	Run: lune run tests/strongest_check [class | -] [1,2,3] [list]     about a minute a class
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local ONLY = if process.args[1] and process.args[1] ~= "-" then process.args[1] else nil
local PARTS = process.args[2] or "1,2,3"
local LIST = process.args[3] == "list"
local function want(n: number): boolean
	return string.find(PARTS, tostring(n), 1, true) ~= nil
end
local rig = Rig.new({ cframe = true })
local env, Weapons = rig.env, rig.Weapons
local L, shared, pack, sim = env.Loader, env.shared, env.pack, env.sim
local Forge = L.require(shared.Hunter.Forge)
local Scaling = L.require(shared.Hunter.Scaling)
local Arms = L.require(shared.Hunter.Measure.Arms)
local WL = L.require(shared.Hunter.WeaponLevels)
local Gate = L.require(shared.Games.BitLeveling.BeneathGate)
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end

print("1. on paper")
if want(1) then
	-- (the same hands, all that is done to a weapon done to both)
	local function worth(w: any, stars: number, shiny: boolean): number
		return 1 + Scaling.gearGroup({ rank = 6, power = Weapons.power(w.id, stars, shiny), over = w.over ~= nil, level = 0.57, enchant = 0.45, steps = 4, met = true })
	end
	local seen, near, whose, overs = 0, 0, "", 0
	for _, w in Weapons.list do
		local own = Weapons.byId[Gate.ARM[w.class]]
		if w.over then
			overs += 1
			check(own == w, w.id .. " is the one weapon above S its class has")
			continue
		end
		seen += 1
		for stars = 1, 5 do
			for _, shiny in { false, true } do
				-- (theirs never has fewer stars than it is handed over with)
				local r = worth(w, stars, shiny) / worth(own, math.max(stars, Gate.STARS), false)
				if r > near then
					near, whose = r, string.format("%s, %d stars%s", w.id, stars, if shiny then ", shiny" else "")
				end
			end
		end
	end
	check(seen > 500 and overs == 6, string.format("%d weapons looked at, six above S", seen), overs)
	-- (how fast a class strikes is not in this: a class that gains more from its weapon needs less of a number. What they do
	-- to a boss in the end is part 3)
	check(near < 0.8, string.format("none comes nearer than %.2f of its class's own at the same stars, shiny or not (%s)", near, whose), near)
	for class, id in Gate.ARM do
		local w = Weapons.byId[id]
		local best = Weapons.POWER[6] * Weapons.STARS[5].mult * Weapons.SHINY.mult
		check(Weapons.power(id, Gate.STARS, false) > best * 1.2, class .. ": the number on its card the day it is won is over the highest any other can have", Weapons.power(id, Gate.STARS, false) .. " to " .. best)
		local g = Weapons.gearId(id, 5, false)
		local def = pack.gear[g]
		check(Weapons.gradeWord(w) == "SYSTEM" and string.find(def.desc, "(SYSTEM-grade ", 1, true) ~= nil and def.weapon.word == "SYSTEM", class .. ": its card calls it by that word", def.desc)
		local life = { alive = true, gear = { weapon = g }, stash = {}, mats = nil, flags = {} }
		local v = Forge.weaponView(life, g, true)
		check(v.grade == "SYSTEM" and v.level.level == WL.MAX, class .. ": so does the Forge, at its last level", tostring(v.grade) .. " " .. tostring(v.level and v.level.level))
	end
end

print("2. theirs for good")
if want(2) then
	local serverRoot = env.server
	local items = L.require(serverRoot.AuctionHouse).Items.bind(Weapons, Forge, pack.gear)
	local Prize = L.require(serverRoot.HunterLive.Beneath.Prize)
	local class = "fighter"
	local function stars(life: any, id: string): number
		local best = 0
		for _, bag in { life.stash or {}, life.gear or {} } do
			for _, x in bag do
				local base, n = Weapons.parse(x)
				best = if base == id then math.max(best, n or 0) else best
			end
		end
		return best
	end
	local P = Prize.install({ S = env.S, sim = sim, event = env.serverLog, lifeOf = function() end, classOf = function()
		return class
	end, stars = stars })
	for c, id in Gate.ARM do
		class = c
		local life = rig.dress({ class = c, rank = 6, kind = "typical" })
		life.stash = {}
		local out = P.give(life)
		local first = Forge.finished(id, Gate.STARS, false)
		check(table.find(life.stash, first) ~= nil and type(out[1]) == "string", c .. ": handed over finished", table.concat(life.stash, " "))
		check(WL.level(life, first) == WL.MAX and #select(4, Weapons.parse(first)) == 4, c .. ": at its last level, every slot filled")
		check(sim:sellGear(life, first) == nil and table.find(life.stash, first) ~= nil, c .. ": no shop buys it")
		check(items.fromRequest({ gear = first }) == nil and items.fromRequest({ kind = "weapon", gear = first }) == nil, c .. ": no auction and no trade takes it")
		local weak = sim:weakGear(life)
		check(table.find(weak, first) == nil, c .. ": never among the weaker ones to sell")
		sim:equipGear(life, first)
		check(life.gear.weapon == first, c .. ": it goes into the hand", life.gear.weapon)
		sim:loseGear(life, "weapon", {})
		check(life.gear.weapon == first, c .. ": no story takes it")
		P.give(life)
		local _, n, _, list = Weapons.parse(life.gear.weapon)
		local have = 0
		for _, x in life.stash do
			have += if Weapons.parse(x) == id then 1 else 0
		end
		check(n == Gate.BEST and #list == 4 and have == 0, c .. ": the next time it is a star on the same one, with all that is on it", tostring(life.gear.weapon) .. ", " .. have .. " more")
		-- (a life that had one from before)
		life.flags.armFinished = nil
		local old = Weapons.gearId(id, 4, false)
		life.gear.weapon, life.weaponXp = old, {}
		Forge.finish(life)
		check(life.gear.weapon == first and WL.level(life, life.gear.weapon) == WL.MAX, c .. ": one from before is put right", life.gear.weapon)
		life.gear.weapon = old
		Forge.finish(life)
		check(life.gear.weapon == old, c .. ": once: what somebody takes off it afterwards stays off")
	end
end

print("3. in a fight")
if want(3) then
	local player = rig.player
	local send = env.serverLog.onServer
	local PW = env.S.HunterLive.power
	local CF = env.roblox.CFrame
	local STEP = 0.05
	-- damage a second on a boss six studs away: blows, and every move as soon as it is back
	local function fight(class: string, gear: string, secs: number): number
		rig.dress({ class = class, rank = 6, kind = "best", up = 3, weapon = gear, wlevel = WL.MAX })
		local m = rig.dummy(6, 6)
		m.boss, m.exposedUntil = true, 0
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		local place, mine = m.model.PrimaryPart.CFrame, CF.new(3000, 4, 3000)
		local from = #env.serverLog.all + 1
		local t = 0
		while t < secs do
			player.Character:PivotTo(mine) -- (a move that carries them off: back at once)
			m.model:PivotTo(place)
			local at = m.model.PrimaryPart.Position
			local aim = { at.X, 4, at.Z } -- (it shifts its feet: a narrow throw at where it should stand went by it)
			local cools = PW.playHelpers.cools[player] or {}
			for _, slot in { "G", "R", "E", "Q", "T" } do
				if (cools[slot] or 0) <= env.now() then
					send(player, "skill", { slot = slot, aim = aim })
					break
				end
			end
			send(player, "attack", { aim = aim })
			hum.Health = hum.MaxHealth
			env.tick(STEP)
			t += STEP
		end
		return (rig.sumDmg(from)) / secs
	end
	local BEST = { { id = "keen", lv = 5 }, { id = "infuse", param = "fire", lv = 5 }, { id = "ruin", lv = 5 }, { id = "precision", lv = 5 }, { id = "gatebreaker", lv = 5 }, { id = "momentum", lv = 5 } }
	local FIVE = table.clone(BEST)
	table.remove(FIVE)
	for _, class in Rig.CLASSES do
		if ONLY and ONLY ~= class then
			continue
		end
		local id = Gate.ARM[class]
		local own = fight(class, Weapons.gearId(id, Gate.BEST, false, FIVE), 30)
		local day = fight(class, Forge.finished(id, Gate.STARS, false), 30)
		local rows, seen = {}, 0
		for _, w in Weapons.list do
			if w.class == class and w.grade >= 5 and not w.over then
				seen += 1
				local gear = Weapons.gearId(w.id, 5, true, BEST)
				local d = fight(class, gear, 8)
				if d > day * 0.8 then
					d = fight(class, gear, 30) -- (near: looked at again, and longer)
				end
				table.insert(rows, { w.id, d, w.family })
			end
		end
		table.sort(rows, function(a, b)
			return a[2] > b[2]
		end)
		for i, r in rows do
			if LIST or i <= 3 then
				print(string.format("          %-26s %-12s %9.0f", r[1], r[3], r[2]))
			end
		end
		local top = rows[1]
		print(string.format("          %-26s %9.0f a second, and %.0f the day it is won", id, own, day))
		check(own / top[2] > 1.2, string.format("%s: %.2f times the best of %d others (%s)", class, own / top[2], seen, top[1]), own / top[2])
		check(own / top[2] < 1.5, class .. ": and no more than half again", own / top[2])
		check(day / top[2] > 1.03, string.format("%s: %.2f times it the day it is won", class, day / top[2]), day / top[2])
	end
end

print(if failed == 0 then "ALL OK" else failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
