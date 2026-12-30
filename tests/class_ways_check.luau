--[[
	EACH CLASS'S OWN WAY, AND MP THAT MATTERS (Hunter/ClassWays; server/HunterLive/Ways), on the live
	server: lune run tests/class_ways_check
	  1. MP: a bar is about one round of moves; it comes back slowly, slower while casting; it is earned
	     by string ends, dodges, parries, broken guards, kills and potions; under a fifth a string's
	     end gives double; with none left a Q goes off for half and anything else says what to do;
	     nothing asks more than a full bar has
	  2. every step of every class's way does what its line says, and comes at its rank
	  3. beside others: a Tanker's guard covers a friend, a Healer keeps one standing
	scaling_check has what it all comes to in a boss fight.
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ players = 2 })
local env = rig.env
local check, L, shared, S = env.check, env.Loader, env.shared, env.S
local C = L.require(shared.Hunter.ClassWays)
local Abilities = rig.Abilities
local PW = S.HunterLive.power
local W, X, H = PW.ways, PW.traits, PW.playHelpers
local player, send = rig.player, env.serverLog.onServer
local strikePlayer = S.HunterLive.buffs.strikePlayer
local V3, CF = env.roblox.Vector3, env.roblox.CFrame
local AIM = { 3000, 4, 2990 }

local function clock(n: number)
	for _ = 1, math.floor(n / 0.1 + 0.5) do
		env.tick(0.1)
	end
end
local function hum(): any
	return player.Character:FindFirstChildOfClass("Humanoid")
end
local function home()
	player.Character:PivotTo(CF.new(3000, 4, 3000))
end
-- (a weapon with no passive of its own, so what shows is the class's)
local function hero(class: string, rank: number, up: number?)
	rig.dress({ class = class, rank = rank, kind = "typical", grade = math.min(rank, 4), up = up })
	for _ = 1, 3 do
		env.tick(0.5)
	end
	home()
	X.clear(player)
end
local function foe(d: number?): any
	local m = rig.dummy(rig.o.rank, d or 5)
	m.hum.MaxHealth, m.hum.Health = 1e7, 1e7
	return m
end
local function lost(m: any): number
	return m.hum.MaxHealth - m.hum.Health
end
local function mana(): any
	return H.mana(player)
end
local function setMana(share: number)
	local m = mana()
	m.cur = m.max * share
end
local function unit(): number
	return PW.unit(rig.life, "attack") * 1.3
end
-- what reaches the player's own screen while `fn` runs
local function heard(fn: () -> ()): { any }
	local from = #env.serverLog.one + 1
	fn()
	local out = {}
	for i = from, #env.serverLog.one do
		local e = env.serverLog.one[i]
		if type(e.data) == "table" then
			table.insert(out, e.data)
		end
	end
	return out
end
local function gain(fn: () -> ()): number -- in shares of the bar
	local m = mana()
	local was = m.cur
	fn()
	return (m.cur - was) / m.max
end
local function last(m: any, o: any?)
	local q = { first = true, last = true, amount = 1, light = true, fresh = 1 }
	for k, v in o or {} do
		q[k] = v
	end
	X.landed(player, rig.life, m, q)
end
local function near(a: number, b: number, by: number?): boolean
	return math.abs(a - b) <= (by or 0.002)
end

print("1. MP")
do
	hero("fighter", 3)
	local m = foe()
	local E = C.EARN
	local f = C.earned(1, mana().faster or 0)
	setMana(0.5)
	local v = C.of.fighter.v
	check(near(gain(function() last(m) end), E.ender * v.enderMp * f), "a string's end gives MP (a Fighter's half again)")
	check(near(gain(function() last(m, { light = false, heavy = true }) end), E.heavy * v.enderMp * f), "a heavy finish more")
	check(near(gain(function() last(m, { flail = true }) end), 0), "swinging past the end of a string gives nothing")
	check(near(gain(function() X.slipped(player, rig.life) end), E.dodge * f), "a perfect dodge")
	check(near(gain(function() X.parried(player, rig.life) end), E.parry * f), "a parry")
	check(near(gain(function() W.guardBroken(player, m) end), E.guard * f), "a broken guard")
	check(near(gain(function() X.killed(player, rig.life, { elite = true }) end), E.elite * f), "an elite down")
	setMana(C.LOW * 0.5)
	local msgs = heard(function()
		check(near(gain(function() last(m) end), E.ender * v.enderMp * f * C.LOW_GAIN), "running low, a string's end gives double")
	end)
	local said = false
	for _, d in msgs do
		said = said or (d.mp and d.mp.low == true and d.mp.n > 0)
	end
	check(said, "and the screen is told")
	env.tick(0.3)
	check(player.Character:GetAttribute("ManaLow") == true, "the bar says it is low before it is empty")
	-- (it comes back by itself, slowly, slower after a move)
	clock(5)
	setMana(0.4)
	local calm = gain(function()
		env.tick(1)
	end)
	H.walking[player].castAt = env.now()
	local busy = gain(function()
		env.tick(1)
	end)
	check(calm > 0 and calm < 0.03 and near(busy / calm, C.CAST_REGEN, 0.05), string.format("by itself %.1f%% of the bar a second, a third of that while casting", calm * 100))
	-- (Hollow)
	local function q(share: number): number
		m = foe()
		clock(12)
		home()
		setMana(share)
		send(player, "skill", { slot = "Q", aim = AIM })
		clock(1.5)
		return lost(m)
	end
	local full, empty = q(1), q(0)
	check(empty > full * 0.3 and empty < full * 0.65, string.format("with no MP a Q goes off hollow: %.0f%% of it", empty / full * 100))
	clock(12)
	setMana(0)
	msgs = heard(function()
		send(player, "skill", { slot = "R", aim = AIM })
	end)
	local why, need = nil, nil
	for _, d in msgs do
		for _, x in d do
			if type(x) == "string" and string.find(x, "last blow of a string", 1, true) then
				why = x
			elseif type(x) == "table" and type(x.text or x.why or x[2]) == "string" and string.find(tostring(x.text or x.why or x[2]), "last blow of a string", 1, true) then
				why = x.text or x.why or x[2]
			end
		end
		need = need or (d.noMana and d.noMana.need)
	end
	check(need ~= nil and why ~= nil, "an R is refused and says what to do: " .. tostring(why))
	-- (nothing is out of reach of a full bar)
	local dear = {}
	for _, class in Rig.CLASSES do
		rig.dress({ class = class, rank = 5, kind = "best", up = 2 })
		clock(1)
		for _, slot in { "Q", "E", "R", "T", "G" } do
			env.tick(1)
			clock(9)
			setMana(1)
			local took = false
			for _, d in heard(function()
				foe()
				send(player, "skill", { slot = slot, aim = AIM })
			end) do
				took = took or type(d.cooldown) == "table"
			end
			if not took then
				table.insert(dear, class .. " " .. slot .. " " .. tostring(player.Character:GetAttribute("AbilityId" .. slot)))
			end
		end
	end
	check(#dear == 0, "a full bar casts every move on every class's bar, SS tier and all", table.concat(dear, ", "))
end

print("2. the ways")
local function step1(class: string, rank: number, fn: () -> (any, string))
	hero(class, rank)
	local ok, good, what = pcall(fn)
	check(ok and good, class .. " " .. Rig.LETTER[rank] .. ": " .. tostring(if ok then what else good))
end
local AB = { id = "x1", mana = 100, mult = 2, element = "none" }
local AB2 = { id = "x2", mana = 100, mult = 2, element = "none" }
local AB3 = { id = "x3", mana = 100, mult = 2, element = "none" }

step1("fighter", 1, function()
	local m, v = foe(), C.of.fighter.v
	local c0, m0 = X.cost(player, rig.life, AB, "R")
	last(m)
	local c1, m1 = X.cost(player, rig.life, AB, "R")
	clock(v.window + 0.2)
	local c2 = X.cost(player, rig.life, AB, "R")
	X.moved(player, rig.life, m, { ab = AB, amount = 1, slot = "R" })
	return near(c1, c0 * (1 - v.cheaper), 1) and near(m1 - m0, v.moment) and c2 == c0 and near(X.hitEdge(player, rig.life, m, { last = true }), v.fury), "a move after a string's end is cheaper and harder, for two seconds; nothing more yet but its Fury"
end)
-- (FURY: built by strings, guards broken and blows taken; harder and less hurt; gone when the fight stops)
step1("fighter", 1, function()
	local m, v = foe(), C.of.fighter.v
	clock(v.furyFor + 1)
	local function edge(): number
		return X.hitEdge(player, rig.life, m, { move = true })
	end
	local calm, first = edge(), X.struck(player, rig.life, m, 100)
	last(m)
	W.guardBroken(player, m)
	local three = edge()
	for _ = 1, 9 do
		last(m)
	end
	local full, less = edge(), X.struck(player, rig.life, m, 100)
	clock(v.furyFor + 0.2)
	local gone, again = edge(), X.struck(player, rig.life, m, 100)
	return calm == 0 and first == 100 and near(three, v.fury * 3) and near(full, v.fury * v.furyMost) and near(less, 100 * (1 - v.furyGuard * v.furyMost)) and gone == 0 and again == 100,
		string.format("Fury: %d%% harder and %d%% less hurt at its fullest, and gone %d seconds after the last", v.fury * v.furyMost * 100, v.furyGuard * v.furyMost * 100, v.furyFor)
end)
step1("fighter", 1, function()
	local m, v = foe(), C.of.fighter.v
	clock(v.furyFor + 1)
	local ch = player.Character
	last(m)
	local ready = ch:GetAttribute("WayName") == C.of.fighter.name and ch:GetAttribute("WayStacks") == 1
	env.tick(v.window + 0.3)
	local shown = ch:GetAttribute("WayName") == "Fury" and ch:GetAttribute("WayStacks") == 1 and ch:GetAttribute("WayMost") == v.furyMost
	env.tick(v.furyFor)
	return ready and shown and ch:GetAttribute("WayStacks") == 0, "the screen says when a Follow Through is ready, else how much Fury there is"
end)
step1("fighter", 2, function()
	local m, v = foe(), C.of.fighter.v
	clock(v.furyFor + 1) -- (calm: no Fury left from before)
	X.moved(player, rig.life, m, { ab = AB, amount = 1, slot = "R" })
	local a = X.hitEdge(player, rig.life, m, { last = true })
	last(m)
	return near(a, v.ender) and near(X.hitEdge(player, rig.life, m, { last = true }), v.fury), "after a move, one string's end hits harder"
end)
step1("fighter", 4, function()
	local m, v = foe(), C.of.fighter.v
	H.cools[player] = H.cools[player] or {}
	H.cools[player].R = env.now() + 8
	setMana(0.3)
	local g = gain(function() W.guardBroken(player, m) end)
	return near(H.cools[player].R - env.now(), 8 - v.sooner, 0.1) and g > C.EARN.guard + v.mana * 0.7, "a broken guard brings the R sooner and MP with it"
end)
step1("fighter", 6, function()
	local m, v = foe(), C.of.fighter.v
	for _ = 1, v.echoEvery do
		last(m)
		X.cast(player, rig.life, AB, "Q", nil)
	end
	local was = lost(m)
	X.moved(player, rig.life, m, { ab = AB, amount = 1000, slot = "Q" })
	clock(1)
	return lost(m) - was >= 390, "every third move after a string strikes again"
end)
step1("assassin", 1, function()
	local m, v = foe(), C.of.assassin.v
	local calm = W.haste(player, rig.life)
	X.cast(player, rig.life, AB, "E", nil)
	local s = X.swing(player, rig.life, {})
	local on = W.haste(player, rig.life)
	setMana(0.5)
	local g = gain(function() last(m, { last = false, back = true }) end)
	clock(v.last + 0.2)
	return calm == 0 and on == v.haste and s.backCrit == v.crit and g >= v.behindMp * 0.8 and W.haste(player, rig.life) == 0, "an E starts a rush: quicker, surer from behind; blows from behind give MP"
end)
step1("assassin", 1, function()
	local v = C.of.assassin.v
	local m = foe(6)
	local boss, far = rig.dummy(1, 9, "orc", true), rig.dummy(1, v.goneNear + 12, "orc", true)
	local other = rig.dummy(1, 10, "orc", true)
	boss.boss = true
	other.target = {} -- (after somebody else)
	local at = player.Character.PrimaryPart and player.Character.PrimaryPart.Position or V3.new(3000, 4, 3000)
	X.cast(player, rig.life, AB, "E", nil)
	local function lost_(q: any): boolean
		return (q.lureUntil or 0) > env.now() + 0.5
	end
	local gone = lost_(m) and (m.lureAt - at).Magnitude < 2
	local rest = lost_(boss) or lost_(far) or lost_(other)
	clock(v.gone + 0.2)
	return gone and not rest and (m.lureUntil or 0) <= env.now(), "an E, and what was after them goes for where they stood; a boss doesn't, nor who is after somebody else"
end)
step1("assassin", 2, function()
	H.cools[player] = H.cools[player] or {}
	H.cools[player].E = env.now() + 6
	X.slipped(player, rig.life)
	local a = H.cools[player].E - env.now()
	H.cools[player].E = env.now() + 6
	X.killed(player, rig.life, {})
	return a <= 0.01 and H.cools[player].E - env.now() <= 0.01 and W.haste(player, rig.life) > 0, "a perfect dodge or a kill brings E back, and starts a rush"
end)
step1("assassin", 4, function()
	local m = foe()
	local a = X.hitEdge(player, rig.life, m, { move = true, back = true })
	X.cast(player, rig.life, AB, "E", nil)
	return a == 0 and X.hitEdge(player, rig.life, m, { move = true, back = true }) == C.of.assassin.more.behindMove, "in a rush a move from behind hits harder"
end)
step1("assassin", 6, function()
	local m, v = foe(), C.of.assassin.v
	X.cast(player, rig.life, AB, "E", nil)
	for _ = 1, v.shadowEvery - 1 do
		last(m, { last = false, back = true })
	end
	local was = lost(m)
	last(m, { last = false, back = true })
	return lost(m) - was > unit() * v.shadow * 0.6, "every fourth blow from behind in a rush lands twice"
end)
step1("ranger", 1, function()
	local m, v = foe(24), C.of.ranger.v
	local a = X.hitEdge(player, rig.life, m, { dist = 24 })
	local b = X.hitEdge(player, rig.life, m, { dist = 24 })
	local c = X.hitEdge(player, rig.life, m, { dist = 24 })
	setMana(0.4)
	local g = gain(function() last(m, { last = false }) end)
	local close = 0
	for _ = 1, 4 do
		close += X.hitEdge(player, rig.life, m, { dist = 8 })
	end
	return a == 0 and b == 0 and c == v.edge and g > v.mp * 0.8 and close == 0 and (m.spotUntil or 0) == 0, "the third hit from afar finds the weak spot and gives MP; up close it never does"
end)
step1("ranger", 2, function()
	local m, v = foe(24), C.of.ranger.v
	X.slipped(player, rig.life)
	return X.hitEdge(player, rig.life, m, { dist = 24 }) == v.edge, "after a perfect dodge the next one finds it at once"
end)
step1("ranger", 4, function()
	local m, v = foe(24), C.of.ranger.v
	local was = X.edge(player, rig.life, m, 24)
	X.slipped(player, rig.life)
	X.hitEdge(player, rig.life, m, { dist = 24 })
	last(m, { last = false })
	return near(X.edge(player, rig.life, m, 24) - was, v.open), "it stays open for everyone"
end)
step1("ranger", 6, function()
	local m = foe(24)
	local b = rig.Npcs.spawnMonster(6, V3.new(3000, 1, 2962), 1, "orc", true)
	b.rank = 6
	b.hum.MaxHealth, b.hum.Health = 1e7, 1e7
	X.slipped(player, rig.life)
	X.hitEdge(player, rig.life, m, { dist = 24 })
	last(m, { last = false })
	clock(0.3)
	return lost(b) > unit() * 0.3, "and what found it flies on into the next"
end)
step1("mage", 1, function()
	local v = C.of.mage.v
	local function press(ab: any, slot: string)
		X.cast(player, rig.life, ab, slot, nil)
	end
	press(AB, "Q")
	press(AB2, "E")
	local _, two = X.cost(player, rig.life, AB3, "R")
	local _, same = X.cost(player, rig.life, AB2, "E")
	press(AB3, "R")
	local c3, three = X.cost(player, rig.life, AB, "R")
	setMana(0.4)
	local g = gain(function() last(foe(), { last = false }) end)
	return near(two, 2 * v.each) and same == 0 and near(three, 3 * v.each) and c3 == 100 and g > v.blowMp * 0.8, "different moves in a row grow stronger, the same twice doesn't; a staff blow gives MP"
end)
step1("mage", 2, function()
	local v = C.of.mage.v
	for i, ab in { AB, AB2, AB3 } do
		X.cast(player, rig.life, ab, ({ "Q", "E", "T" })[i], nil)
	end
	return X.cost(player, rig.life, AB, "R") == math.floor(100 * (1 - v.cheaper) + 0.5) and X.cost(player, rig.life, AB, "Q") == 100, "three threads make an R or an ultimate cheaper"
end)
step1("mage", 2, function()
	local m, v = foe(), C.of.mage.v
	for i, ab in { AB, AB2, AB3 } do
		X.cast(player, rig.life, ab, ({ "Q", "E", "T" })[i], nil)
	end
	local big = { id = "x4", mana = 100, mult = 2, element = "frost", radius = 9 }
	X.cast(player, rig.life, big, "R", nil)
	X.moved(player, rig.life, m, { ab = big, amount = 1, slot = "R" })
	local was = lost(m)
	clock(v.fieldFor + 0.5)
	local got = (lost(m) - was) / unit() / 1.3
	local after = lost(m)
	clock(2)
	X.cast(player, rig.life, AB, "Q", nil)
	X.cast(player, rig.life, AB, "R", nil)
	X.moved(player, rig.life, m, { ab = AB, amount = 1, slot = "R" })
	local slow = (m.slowUntil or 0) > env.now() - 4
	clock(2)
	return near(got, v.field * v.fieldFor, v.field * v.fieldFor * 0.35) and slow and lost(m) - after < unit(), string.format("at three threads a big spell leaves its ground charged: %.1f blows over %d seconds on what stands there, slowed; a spell without the threads doesn't", got, v.fieldFor)
end)
step1("mage", 4, function()
	local m, v = foe(), C.of.mage.v
	m.exposedUntil, m.slowUntil, m.frozenUntil = 0, 0, 0
	setMana(0.4)
	X.cast(player, rig.life, AB, "Q", nil)
	local a = gain(function() X.moved(player, rig.life, m, { ab = AB, amount = 1, slot = "Q" }) end)
	m.slowUntil = env.now() + 5
	X.cast(player, rig.life, AB2, "R", nil)
	local b = gain(function() X.moved(player, rig.life, m, { ab = AB2, amount = 1, slot = "R" }) end)
	return a == 0 and b * mana().max > 100 * v.back * 0.8, "a move on something already slowed gives MP back"
end)
step1("mage", 6, function()
	local m, v = foe(), C.of.mage.v
	for i, ab in { AB, AB2, AB3 } do
		X.cast(player, rig.life, ab, ({ "Q", "E", "T" })[i], nil)
	end
	X.cast(player, rig.life, AB, "G", nil)
	local was = lost(m)
	X.moved(player, rig.life, m, { ab = AB, amount = 1000, slot = "G" })
	clock(1)
	return lost(m) - was >= 1000 * v.echo - 5, "an ultimate at three threads goes off again"
end)
step1("tanker", 1, function()
	local m, v = foe(), C.of.tanker.v
	setMana(0.4)
	local g = gain(function() W.blocked(player, rig.life, m, hum().MaxHealth * v.full) end)
	local was = lost(m)
	last(m, { light = false, heavy = true })
	local first = lost(m) - was
	clock(1)
	last(m, { light = false, heavy = true })
	return g > v.blockMp * 0.8 and first > unit() * v.most * 0.7 and lost(m) - was < first * 1.05, string.format("a stopped blow fills the Grudge, a heavy finish lets it go (%.1f blows)", first / unit())
end)
step1("tanker", 1, function()
	local m, v = foe(), C.of.tanker.v
	last(m, { last = false })
	local by, left = H.provokedBy(m)
	local other = {}
	local n = foe(8)
	H.provoke(n, other, 9) -- (another Tanker's)
	last(n, { last = false })
	local kept = H.provokedBy(n) == other
	hero("fighter", 1)
	local f = foe()
	last(f, { last = false })
	return by == player and near(left, v.hold, 0.2) and kept and H.provokedBy(f) == nil, "what a Tanker strikes comes for them, not what another holds; nobody else's blow does that"
end)
step1("tanker", 1, function()
	local BossMind = L.require(env.server.HunterLive.BossMind)
	local boss, v = foe(), C.of.tanker.v
	boss.mind, boss.mid = BossMind.new(nil, "orcs", 1), true
	last(boss, { last = false, amount = 100 })
	return near(BossMind.threatOf(boss.mind, player, env.now()), 100 * (v.threat - 1), 1) and H.provokedBy(boss) == nil, "a guardian minds them more, and isn't dragged about"
end)
step1("tanker", 4, function()
	local m, v = foe(8), C.of.tanker.v
	W.blocked(player, rig.life, m, hum().MaxHealth * v.full * 2)
	X.cast(player, rig.life, AB, "R", nil)
	X.moved(player, rig.life, m, { ab = AB, amount = 1, slot = "R" })
	return lost(m) > unit() * 3 and near((player.Character:GetAttribute("Barrier") or 0) / hum().MaxHealth, v.barrier, 0.02), "let go at full by an R: a barrier on everyone near"
end)
step1("tanker", 6, function()
	local m, v = foe(), C.of.tanker.v
	W.blocked(player, rig.life, m, hum().MaxHealth * v.full * 2)
	hum().Health = hum().MaxHealth * 0.5
	last(m, { light = false, heavy = true })
	return near(hum().Health / hum().MaxHealth, 0.5 + v.mend, 0.01) and lost(m) > unit() * v.big * 0.7, "at S it holds more and mends"
end)
local function me(): any
	return { player = player, hum = hum(), root = player.Character.HumanoidRootPart }
end
local function heal(share: number)
	H.as(player, H.healPlayer, me(), share)
end
step1("healer", 1, function()
	local m, v = foe(10), C.of.healer.v
	hum().Health = hum().MaxHealth
	heal(0.15)
	clock(0.4)
	local light = lost(m)
	clock(v.wearyFor + 1)
	hum().Health = hum().MaxHealth * 0.3
	heal(0.2)
	local one = hum().Health / hum().MaxHealth - 0.3
	heal(0.2)
	local two = hum().Health / hum().MaxHealth - 0.3 - one
	return light > unit() * 1 and near(one / 0.2, v.own, 0.05) and near(two / one, 1 - v.weary, 0.05), string.format("healing past full strikes the nearest foe (%.1f blows); on themself a heal does less, a second one so soon less still (%.3f, then %.3f)", light / unit(), one, two)
end)
step1("healer", 1, function()
	local m, v = foe(10), C.of.healer.v
	for _ = 1, 5 do
		last(m)
	end
	local marks = m.model:GetAttribute("DawnMarks")
	local was = lost(m)
	hum().Health = hum().MaxHealth * 0.3
	setMana(0.4)
	local g = gain(function() heal(0.06) end)
	return marks == v.marks and lost(m) - was > unit() * v.burst * v.marks * 0.7 and g > v.burstMp * 2 and m.model:GetAttribute("DawnMarks") == 0, "string ends leave marks, a heal bursts them for damage and MP"
end)
-- (a cast's lights are the cast's: past its lid on that foe, Scaling.whole, they fly and add nothing)
for _, who in { { 5, 0 }, { 6, 0 }, { 6, 3 } } do
	local rank, crowned = who[1], who[2] == 3
	step1("healer", rank, function()
		if crowned then
			hero("healer", rank, 3)
		end
		local m = foe(10)
		local Scaling = L.require(shared.Hunter.Scaling)
		local most = if rank == 5 then Scaling.RANKED_MOST else Scaling.LIGHT_MOST.s
		-- what one heal throws: how many lights flew, how many numbers were said, what it cost the foe
		local function thrown(cast: any?): (number, number, number)
			clock(3)
			hum().Health = hum().MaxHealth
			local at, was = #env.serverLog.all + 1, lost(m)
			H.nextOf = cast
			H.as(player, H.healPlayer, me(), 0.15)
			clock(0.4)
			local flew, said = 0, 0
			for i = at, #env.serverLog.all do
				local e = env.serverLog.all[i]
				if e.fx == "dmg" and e.kind == "monster" then
					said += 1
				elseif e.fx == "proc" and e.kind == "chain" then
					flew += 1
				end
			end
			return flew, said, lost(m) - was
		end
		local f0, s0, free = thrown(nil)
		local open, tight, full = {}, { [m] = most - 1000 }, { [m] = most }
		local f1, s1, first = thrown(open)
		local f2, s2, near_ = thrown(tight)
		local f3, s3, none = thrown(full)
		local f4, _, after = thrown(nil)
		local flies = f0 > 0 and f1 > 0 and f2 > 0 and f3 > 0 and f4 > 0 and s0 > 0 and s1 > 0 and s2 > 0
		local text = string.format("%d alone, %d in a cast, %d with 1,000 left, %d with none (%d flew, %d numbers), %d by another heal after", free, first, near_, none, f3, s3, after)
		if crowned then
			return flies and near(near_, free, free * 0.3) and near(none, free, free * 0.3) and s3 > 0, "a Monarch's lights have no lid: " .. text
		end
		return flies and near(first, free, free * 0.3) and (open[m] or 0) > 0 and near(near_, 200, 3) and none == 0 and s3 == 0 and near(after, free, free * 0.3), "a cast's lights count into its lid, and past it they fly without a number: " .. text
	end)
end
step1("healer", 2, function()
	local v = C.of.healer.v
	hum().Health = hum().MaxHealth * 0.2
	heal(0.2)
	return near(hum().Health / hum().MaxHealth, 0.2 + 0.2 * (1 + v.more) * v.own, 0.03), "someone nearly down is healed half as much again"
end)
step1("healer", 6, function()
	local v = C.of.healer.v
	local list = {}
	foe(200)
	for i = 1, 3 do
		list[i] = rig.Npcs.spawnMonster(6, V3.new(2996 + i * 3, 1, 2990), 1, "orc", true)
		list[i].rank = 6
		list[i].hum.MaxHealth, list[i].hum.Health = 1e7, 1e7
	end
	hum().Health = hum().MaxHealth
	heal(0.15)
	clock(0.4)
	return lost(list[1]) > 0 and lost(list[2]) > 0 and lost(list[3]) > 0 and v.chain == 3, "the light strikes three at once"
end)

print("3. beside others")
do
	local friend = env.players[2]
	local function copy(t: any): any
		if type(t) ~= "table" then
			return t
		end
		local out = {}
		for k, x in t do
			out[k] = copy(x)
		end
		return out
	end
	hero("fighter", 2)
	env.setLife(2, copy(rig.life))
	env.sessions[2].openingFinished = true
	local walked = S.handlers.hwWalk(friend, env.sessions[2], { on = true })
	assert(walked and walked.ok, tostring(walked and walked.error))
	for _ = 1, 4 do
		env.tick(0.5)
	end
	local function beside(d: number): any
		friend.Character:PivotTo(CF.new(3000 + d, 4, 3000))
		local h = friend.Character:FindFirstChildOfClass("Humanoid")
		h.Health = h.MaxHealth
		return h
	end
	local w2 = H.walking[friend]
	hero("tanker", 2)
	local m = foe(5)
	local function took(amount: number, d: number, guard: boolean): number
		clock(C.of.fighter.v.furyFor + 0.3) -- (a pack's blows don't all land at once; and the friend, a Fighter, is calm again)
		local h = beside(d)
		w2.invulnUntil = 0
		H.walking[player].blocking = guard
		return strikePlayer(m, friend, h.MaxHealth * amount) / h.MaxHealth
	end
	local plain, held, far = took(0.2, 6, false), took(0.2, 6, true), took(0.2, 40, true)
	check(plain > 0 and near(held / plain, 1 - C.of.tanker.v.coverCut, 0.03) and near(far / plain, 1, 0.03), string.format("a friend behind a Tanker's guard takes %.0f%% less; far from it, all of it (%.3f, %.3f, %.3f)", (1 - held / plain) * 100, plain, held, far))
	H.walking[player].blocking = false
	hero("healer", 4)
	m = foe(5)
	clock(0.7)
	local h = beside(8)
	w2.invulnUntil = 0
	h.Health = h.MaxHealth * 0.1 -- (no one blow fells anyone from full)
	strikePlayer(m, friend, h.MaxHealth * 50)
	local up = h.Health / h.MaxHealth
	w2.invulnUntil = 0
	h.Health = h.MaxHealth
	check(near(up, C.of.healer.v.save, 0.02), string.format("a blow that would fell a friend near a B-rank Healer leaves them at %.0f%%", up * 100))
	check(W.saved(friend, h) == false, "once in " .. C.of.healer.v.saveCd .. " seconds")
end
check(#C.problems() == 0, "every class has a way", table.concat(C.problems(), ", "))
if env.fails() > 0 then
	print(string.format("\n%d check(s) failed.", env.fails()))
	process.exit(1)
end
print("\nclass_ways_check: all held.")
