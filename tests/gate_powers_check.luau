--[[
	A POWER FOR THIS GATE (Hunter/GatePowers; server/HunterLive/GatePowers), on the live server:
	  1. the list: every card reads in a line or two, three of different kinds, never one that would do
	     nothing for this Hunter, a deal only from the second pick on; how many a Gate gives
	  2. every power does what its card says, and nothing else sets it off
	  3. picking: one at a time, a pair is a step stronger, a pick left lying is made for them, all of it
	     gone with the Gate; Hard and Extreme bosses answer, Easy and Normal don't
		lune run tests/gate_powers_check
	Exit code 1 on any failure. (A real Gate with it: tests/gate_powers_run.)
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local rig = Rig.new({ players = 2 })
local env = rig.env
local check, L, shared, S = env.check, env.Loader, env.shared, env.S
local P = L.require(shared.Hunter.GatePowers)
local MoveIcon = require("../src/client/UI/MoveIcon")
local PW = S.HunterLive.power
local G, X, H = PW.powers, PW.traits, PW.playHelpers
local player = rig.player
local V3, CF = env.roblox.Vector3, env.roblox.CFrame

print("1. the list")
do
	local bad, seen, kinds = "", {}, {}
	for _, p in P.LIST do
		if seen[p.id] then
			bad ..= " twice:" .. p.id
		end
		seen[p.id] = true
		kinds[p.kind] = (kinds[p.kind] or 0) + 1
		if not P.KINDS[p.kind] or not MoveIcon.MARKS[p.mark] or #p.v ~= 3 then
			bad ..= " " .. p.id
		end
		for lv = 1, 3 do
			local w = P.words(p, lv)
			if #w > 118 or string.find(w, "%%s") or string.find(w, "nan") then
				bad ..= string.format(" %s(%d letters)", p.id, #w)
			end
			if lv > 1 and p.v[lv] < p.v[lv - 1] then
				bad ..= " weaker:" .. p.id
			end
		end
	end
	check(bad == "", #P.LIST .. " powers: a kind, a mark, three steps, one or two lines each", bad)
	local few = ""
	for _, k in P.ORDER do
		if (kinds[k] or 0) < 4 then
			few ..= " " .. k
		end
	end
	check(few == "", "at least four of every kind, so a pair is always within reach", few)
	local rng = env.roblox.Random and env.roblox.Random.new(5) or L.globals.Random.new(5)
	local wrong, shown, pairsSeen, rolls = "", {}, 0, 0
	for _, class in Rig.CLASSES do
		for n = 1, 400 do
			local have = {}
			for nth = 1, 4 do
				local three = P.roll({ class = class, have = have, rng = rng, nth = nth })
				rolls += 1
				local ks, deals = {}, 0
				for _, id in three do
					local p = P.byId[id]
					shown[id] = (shown[id] or 0) + 1
					if p.only and not p.only[class] then
						wrong = class .. " was shown " .. id
					end
					if p.deal then
						deals += 1
					elseif ks[p.kind] then
						wrong = "two " .. p.kind .. " at once"
					end
					ks[p.kind] = true
				end
				if #three ~= 3 or deals > 1 or (deals > 0 and nth == 1) then
					wrong = string.format("%d cards, %d deals on pick %d", #three, deals, nth)
				end
				local id = three[(n + nth) % 3 + 1]
				local _, pair = P.after(have, id)
				pairsSeen += if pair then 1 else 0
				table.insert(have, id)
			end
		end
	end
	check(wrong == "", string.format("three cards of three kinds, %d times over", rolls), wrong)
	local never = ""
	for _, p in P.LIST do
		if not shown[p.id] then
			never ..= " " .. p.id
		end
	end
	check(never == "", "every one of them comes up", never)
	check(pairsSeen / 2400 > 0.5, string.format("without trying, a run has %.1f pairs in four picks", pairsSeen / 2400))
	-- how many, and when
	local lines = {}
	for rank = 1, 6 do
		local at, taken = {}, 0
		for cleared = 0, 9 do
			if P.due(rank, cleared, taken) then
				taken += 1
				table.insert(at, tostring(cleared))
			end
		end
		table.insert(lines, Rig.LETTER[rank] .. " " .. table.concat(at, ","))
		if taken ~= P.most(rank) then
			wrong = "rank " .. rank
		end
	end
	check(wrong == "", "picks after so many halls: " .. table.concat(lines, "; "))
	check(P.level({ "bolt" }, "bolt") == 1 and P.level({ "bolt", "orbs" }, "bolt") == 2 and P.level({ "bolt", "bolt", "orbs" }, "bolt") == 3 and P.level({ "bolt", "pyre" }, "bolt") == 1 and P.level({ "glass", "fast" }, "glass") == 1, "a pair is a step stronger, taking it twice another; a deal stays what it is")
end

-- ── a Gate that isn't there, and this Hunter in it ──
local inst: any
local function clock(n: number)
	for _ = 1, math.floor(n / 0.1 + 0.5) do
		env.tick(0.1)
		if inst then
			G.step(inst, env.now())
		end
	end
end
local function hum(): any
	return player.Character:FindFirstChildOfClass("Humanoid")
end
local function home()
	player.Character:PivotTo(CF.new(3000, 4, 3000))
end
local function gate(rank: number, foeId: string?): any
	local rooms = {}
	for i = 1, 10 do
		rooms[i] = { index = i }
	end
	return { id = "test", rank = rank, rooms = rooms, at = 1, players = { [player] = "in" }, powers = true, foe = { id = foeId or "medium" } }
end
local function begin(rank: number?, foeId: string?)
	G.stop(player)
	inst = gate(rank or rig.o.rank, foeId)
	G.start(inst, player)
end
-- exactly these, whatever the three cards were
local function give(...: string)
	for _, id in { ... } do
		local r = G.runOf(player)
		r.open, r.openAt = { id, "bolt", "pyre" }, env.now()
		G.pick(player, 1)
	end
end
local function foe(d: number?, more: boolean?): any
	local m = if more then rig.Npcs.spawnMonster(rig.o.rank, V3.new(3000 + (d or 5), 1, 2994), 1, "orc", true) else rig.dummy(rig.o.rank, d or 6)
	m.rank = rig.o.rank
	m.hum.MaxHealth, m.hum.Health = 1e9, 1e9
	m.def = table.clone(m.def)
	m.def.dmg = 0
	return m
end
local function lost(m: any): number
	return m.hum.MaxHealth - m.hum.Health
end
local function unit(): number
	return PW.unit(rig.life, "attack") * 1.3
end
local function blow(m: any, o: any?)
	local q = { first = true, last = false, amount = 1000, light = true, fresh = 1 }
	for k, v in o or {} do
		q[k] = v
	end
	X.landed(player, rig.life, m, q)
end
local function near(a: number, b: number, by: number): boolean
	return math.abs(a - b) <= by
end
local function pow(id: string): any
	return player.Character:GetAttribute("Pow_" .. id)
end
local function seen(how: string, from: number): any
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "power" and e.how == how then
			return e
		end
	end
	return nil
end
local AIM = { 3000, 4, 2990 }
local function ab(id: string): any
	return { id = id, mana = 100, mult = 2, element = "none" }
end

print("2. every power does what its card says")
rig.dress({ class = "fighter", rank = 4, kind = "typical", grade = 4 })
for _ = 1, 3 do
	env.tick(0.5)
end
local tested = {}
local function power(id: string, fn: (v: number) -> (any, string?), foeId: string?)
	home()
	rig.Npcs.clear = rig.Npcs.clear
	begin(4, foeId)
	give(id)
	tested[id] = true
	hum().Health = hum().MaxHealth
	local p = P.byId[id]
	local from = #env.serverLog.all + 1
	local ok, good, what = pcall(fn, p.v[1])
	check(ok and good, string.format("%s: %s", p.name, P.words(p, 1)), if ok then what else good)
	-- (whatever a power draws says how: client/PowerFx knows it)
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "power" then
			tested["fx:" .. tostring(e.how)] = true
		end
	end
	G.stop(player)
	inst = nil
	X.clear(player)
end
power("bolt", function(v)
	local m, b = foe(), foe(5, true)
	for _ = 1, 4 do
		blow(m)
	end
	clock(0.4)
	local none = lost(m) + lost(b)
	blow(m)
	clock(0.5)
	return none == 0 and near(lost(m), unit() * v, unit() * v * 0.35) and lost(b) > unit() * v * 0.6, string.format("%.0f and %.0f of %.0f", lost(m), lost(b), unit() * v)
end)
power("orbs", function(v)
	local m = foe(30)
	X.cast(player, rig.life, ab("x1"), "Q", AIM)
	clock(0.6)
	local had, none = pow("orbs"), lost(m)
	m = foe(8)
	clock(1.2)
	return had == 2 and none == 0 and pow("orbs") == 0 and lost(m) > unit() * v * 1.3, string.format("%s sparks, %.0f", tostring(had), lost(m))
end)
power("charge", function(v)
	local m, b = foe(), foe(5, true)
	local before = X.swing(player, rig.life, {})
	for i = 1, 16 do
		player.Character:PivotTo(CF.new(3000 - math.abs(8 - i) * 3.2, 4, 3000))
		clock(0.2)
	end
	home()
	local full = pow("charge")
	local s = X.swing(player, rig.life, {})
	blow(m)
	local s2 = X.swing(player, rig.life, {})
	return (before == nil or (before.edge or 0) == 0) and full == 1 and s and near(s.edge, v, 0.001) and lost(b) > 0 and (s2 == nil or (s2.edge or 0) == 0), string.format("%s, edge %s, beside %.0f", tostring(full), tostring(s and s.edge), lost(b))
end)
power("spring", function(v)
	G.stop(player)
	local _, _, a = X.cost(player, rig.life, ab("x1"), "Q")
	G.start(inst, player)
	give("spring")
	local _, _, b = X.cost(player, rig.life, ab("x1"), "Q")
	return near(1 - b, (1 - a) * (1 - v), 0.001), string.format("%.3f, was %.3f", b, a)
end)
power("fork", function(v)
	local m, b, c = foe(), foe(5, true), foe(-7, true)
	X.cast(player, rig.life, ab("x1"), "E", AIM)
	X.moved(player, rig.life, m, { ab = ab("x1"), amount = 1000 })
	local one = lost(b)
	X.moved(player, rig.life, m, { ab = ab("x1"), amount = 1000 })
	return near(one, 1000 * v, 90) and lost(c) > 0 and lost(b) == one, string.format("%.0f, then %.0f", one, lost(b))
end)
power("pyre", function(v)
	local m, b = foe(), foe(6, true)
	X.killed(player, rig.life, m)
	clock(0.5)
	return near(lost(b), unit() * v, unit() * v * 0.35), string.format("%.0f of %.0f", lost(b), unit() * v)
end)
power("ember", function(v)
	local m = foe()
	blow(m)
	clock(1)
	local none = lost(m)
	blow(m, { last = true })
	clock(4)
	-- (burning lasts longer for some builds, and a first hit is worth more)
	return none == 0 and lost(m) > unit() * v * 0.8 and lost(m) < unit() * v * 1.7, string.format("%.0f of %.0f", lost(m), unit() * v)
end)
local function dash(id: string, v: number, ticks: number)
	local m = foe(8)
	X.dashed(player, rig.life)
	player.Character:PivotTo(CF.new(3000, 4, 2984))
	clock(0.3)
	local at = lost(m)
	clock(4)
	return at, lost(m), m
end
power("trail", function(v)
	local _, all = dash("trail", v, 6)
	return near(all, unit() * v * 6, unit() * v * 2.6), string.format("%.0f of %.0f", all, unit() * v * 6)
end)
power("ice", function(v)
	local _, all, m = dash("ice", v, 6)
	return near(all, unit() * v * 6, unit() * v * 2.6) and (m.slowUntil or 0) > env.now() - 3, string.format("%.0f of %.0f", all, unit() * v * 6)
end)
power("cut", function(v)
	local at, all = dash("cut", v, 1)
	return at > unit() * v * 0.6 and all == at, string.format("%.0f of %.0f", at, unit() * v)
end)
power("stars", function(v)
	local m = foe(10)
	X.cast(player, rig.life, ab("x1"), "R", AIM)
	clock(3)
	local none = lost(m)
	X.cast(player, rig.life, ab("x2"), "G", AIM)
	clock(4)
	return none == 0 and lost(m) > unit() * v * 3.2, string.format("%.0f of five times %.0f", lost(m), unit() * v)
end)
power("fever", function(v)
	local m = foe()
	local was = X.moment(player, rig.life)
	for _ = 1, 30 do
		blow(m)
	end
	local full = X.moment(player, rig.life) - was
	X.struck(player, rig.life, m, 10)
	local half = X.moment(player, rig.life) - was
	return near(full, v * 20, 0.001) and near(half, v * 10, 0.001), string.format("%.3f then %.3f", full, half)
end)
power("freeze", function(v)
	local m = foe()
	local was = X.edge(player, rig.life, m, 5)
	blow(m, { crit = true })
	local is = X.edge(player, rig.life, m, 5)
	return near(is - was, v, 0.001) and (m.frozenUntil or 0) > env.now() and (m.stunUntil or m.stunnedUntil or 0) >= 0, string.format("%.2f more", is - was)
end)
power("shards", function(v)
	local m = foe()
	blow(m, { last = true })
	blow(m, { last = true })
	clock(0.4)
	local none = lost(m)
	blow(m, { last = true })
	clock(0.4)
	return none == 0 and near(lost(m), unit() * v, unit() * v * 0.35), string.format("%.0f of %.0f", lost(m), unit() * v)
end)
power("calm", function(v)
	local c0 = X.cost(player, rig.life, ab("x1"), "Q")
	clock(5.4)
	local c1, m1 = X.cost(player, rig.life, ab("x1"), "Q")
	X.cast(player, rig.life, ab("x1"), "Q", AIM)
	local c2, m2 = X.cost(player, rig.life, ab("x1"), "Q")
	clock(4)
	X.struck(player, rig.life, foe(), 5)
	clock(3)
	local c3 = X.cost(player, rig.life, ab("x1"), "Q")
	return c0 > 0 and c1 == 0 and near(m1 - m2, v, 0.001) and c2 > 0 and c3 > 0, string.format("%s, %s, %s, %s", tostring(c0), tostring(c1), tostring(c2), tostring(c3))
end)
power("twice", function(v)
	local m = foe()
	X.cast(player, rig.life, ab("x1"), "Q", AIM)
	X.moved(player, rig.life, m, { ab = ab("x1"), amount = 1000 })
	local at = lost(m)
	clock(0.8)
	local q = lost(m)
	X.cast(player, rig.life, ab("x2"), "E", AIM)
	X.moved(player, rig.life, m, { ab = ab("x2"), amount = 1000 })
	clock(0.8)
	return at == 0 and near(q, 1000 * v, 90) and lost(m) == q, string.format("%.0f, and an E %.0f", q, lost(m) - q)
end)
power("mirror", function(v)
	local m = foe()
	X.slipped(player, rig.life)
	local at = lost(m)
	clock(1)
	return at == 0 and near(lost(m), unit() * v, unit() * v * 0.35), string.format("%.0f of %.0f", lost(m), unit() * v)
end)
power("hunger", function(v)
	local m = foe()
	local was = X.moment(player, rig.life)
	for _ = 1, 14 do
		X.killed(player, rig.life, m)
	end
	local full = X.moment(player, rig.life) - was
	inst.at = 9
	G.cleared(inst, inst.rooms[1], { player })
	return near(full, v * 10, 0.001) and near(X.moment(player, rig.life), was, 0.001), string.format("%.3f", full)
end)
power("mote", function(v)
	local m = foe()
	hum().Health = hum().MaxHealth * 0.4
	-- (Health comes back by itself too, a sip at a time: how big a sip is, so it can be told from the light)
	local function jump(): number
		local most, was = 0, hum().Health
		for _ = 1, 12 do
			clock(0.1)
			most, was = math.max(most, hum().Health - was), hum().Health
		end
		return most / hum().MaxHealth
	end
	local sip = jump()
	local mana = H.mana(player)
	mana.cur = 0
	X.killed(player, rig.life, m)
	local got = jump()
	return (near(got, v, 0.004) or near(got - sip, v, 0.004)) and mana.cur >= mana.max * v * 0.9, string.format("%.3f (by itself %.3f)", got, sip)
end)
power("mend", function(v)
	local m = foe()
	hum().Health = hum().MaxHealth * 0.5
	local at = hum().Health
	blow(m)
	local none = hum().Health - at
	blow(m, { last = true })
	return none == 0 and near((hum().Health - at) / hum().MaxHealth, v, 0.002), string.format("%.3f", (hum().Health - at) / hum().MaxHealth)
end)
power("answer", function(v)
	local m = foe()
	X.healed(player, rig.life, { player = player, hum = hum(), root = player.Character:FindFirstChild("HumanoidRootPart") }, 0)
	return near(lost(m), unit() * v, unit() * v * 0.35), string.format("%.0f of %.0f", lost(m), unit() * v)
end)
power("over", function(v)
	X.healed(player, rig.life, { player = player, hum = hum() }, 0.5)
	return near(player.Character:GetAttribute("Barrier"), hum().MaxHealth * v, 2), tostring(player.Character:GetAttribute("Barrier"))
end)
power("notyet", function(v)
	hum().Health = 1
	local one = X.lethal(player, rig.life, hum())
	local at = hum().Health / hum().MaxHealth
	local two = X.lethal(player, rig.life, hum())
	return one == true and near(at, v, 0.01) and two == false, string.format("%s at %.2f, then %s", tostring(one), at, tostring(two))
end)
power("shell", function(v)
	clock(0.4)
	local b = player.Character:GetAttribute("Barrier") or 0
	local m = foe()
	X.struck(player, rig.life, m, b * 3)
	local hit = lost(m)
	clock(2)
	local soon = player.Character:GetAttribute("Barrier")
	clock(9)
	return near(b, hum().MaxHealth * v, 2) and hit > 0 and soon == 0 and (player.Character:GetAttribute("Barrier") or 0) > 0, string.format("%.0f, burst %.0f, then %s", b, hit, tostring(player.Character:GetAttribute("Barrier")))
end)
power("thorn", function(v)
	local m = foe()
	X.struck(player, rig.life, m, 10)
	return near(lost(m), unit() * v, unit() * v * 0.35), string.format("%.0f of %.0f", lost(m), unit() * v)
end)
power("quake", function(v)
	local m, b = foe(), foe(9, true)
	X.cast(player, rig.life, ab("x1"), "R", AIM)
	X.moved(player, rig.life, m, { ab = ab("x1"), amount = 1000 })
	X.moved(player, rig.life, b, { ab = ab("x1"), amount = 1000 })
	clock(0.4)
	return near(lost(m), unit() * v, unit() * v * 0.35) and near(lost(b), unit() * v, unit() * v * 0.35), string.format("%.0f and %.0f of %.0f", lost(m), lost(b), unit() * v)
end)
power("wide", function(v)
	local m, b = foe(), foe(6, true)
	blow(m)
	local none = lost(b)
	blow(m, { last = true })
	return none == 0 and near(lost(b), 1000 * v, 60) and lost(m) == 0, string.format("%.0f", lost(b))
end)
power("wall", function(v)
	X.cast(player, rig.life, ab("x1"), "T", AIM)
	return near(player.Character:GetAttribute("Barrier"), hum().MaxHealth * v, 2), tostring(player.Character:GetAttribute("Barrier"))
end)
power("glass", function(v)
	local m = foe()
	G.stop(player)
	local was, took = X.moment(player, rig.life), X.struck(player, rig.life, m, 100)
	G.start(inst, player)
	give("glass")
	local more, now = X.moment(player, rig.life) - was, X.struck(player, rig.life, m, 100)
	-- (a Fighter's Fury takes a hundredth off with every blow they are dealt: without the power, one before and one after)
	G.stop(player)
	took = (took + X.struck(player, rig.life, m, 100)) / 2
	return near(more, v, 0.001) and near(now, took * 1.25, 0.5), string.format("%.3f harder; %.1f taken, %.1f without it", more, now, took)
end)
power("fast", function(v)
	local w = H.walking[player]
	return w.potions == 0 and G.dry(player) and player.Character:GetAttribute("Potions") == 0, tostring(w.potions)
end)
power("game", function(v)
	return G.has(inst, "game") and near(G.bossHp(inst), 1.25, 0.001), tostring(G.bossHp(inst))
end)
power("crowd", function()
	return G.foes(inst) == G.P and false or G.foes(inst) > 1.2, tostring(G.foes(inst))
end)
do
	local left = ""
	for _, p in P.LIST do
		if not tested[p.id] then
			left ..= " " .. p.id
		end
	end
	check(left == "", "every one of the " .. #P.LIST .. " was used", left)
end

print("3. picking")
do
	home()
	begin(5)
	local v = G.view(player)
	check(v and v.open and #v.open == 3 and #v.have == 0 and v.most == 4, "three cards as they come in")
	check(G.waiting(inst), "the first hall waits for them")
	local ok = G.pick(player, 7)
	check(not ok and G.view(player).open ~= nil, "a card that isn't there does nothing")
	check(G.pick(player, 2) and #G.view(player).have == 1 and G.view(player).open == nil and not G.waiting(inst), "one is picked, the cards go, the hall opens")
	check(not G.pick(player, 1), "no second one from the same three")
	G.cleared(inst, inst.rooms[1], { player })
	check(G.view(player).open ~= nil and not G.waiting(inst), "the next three after the first hall, and nothing waits for them")
	local r = G.runOf(player)
	r.open = { "bolt", "pyre", "mend" }
	r.have, r.lv, r.order = {}, {}, {}
	G.pick(player, 1)
	r.open, r.openAt = { "orbs", "pyre", "mend" }, env.now()
	local card = G.view(player).open[1]
	check(card.pair and card.level == 2 and not G.view(player).open[2].pair, "a card says when it makes a pair")
	G.pick(player, 1)
	check(r.lv.bolt == 2 and r.lv.orbs == 2, "a pair: both a step stronger")
	r.open, r.openAt = { "mend", "pyre", "ice" }, env.now()
	clock(46)
	check(r.open == nil and r.lv.mend == 1, "a pick left lying for 45 seconds is made for them")
	-- the clock of a first hall never waits for long
	begin(5)
	clock(9.2)
	check(not G.waiting(inst) and G.view(player).open ~= nil, "the first hall waits nine seconds at most")
	-- a life's second Gate, the first with powers in it (DungeonFirst.FROM)
	G.stop(player)
	inst = gate(1)
	inst.fresh = 2
	G.start(inst, player)
	local none = G.view(player).open
	G.cleared(inst, inst.rooms[1], { player })
	local first = G.view(player).open
	G.pick(player, 1)
	check(none == nil and first ~= nil and G.view(player).open == nil, "a life's second Gate asks nothing on the way in: its first power comes with a hall behind them")
	G.stop(player)
	inst = gate(1)
	inst.fresh, inst.lesson = 2, { at = 1, stone = {}, who = { [player] = true } }
	G.start(inst, player)
	G.cleared(inst, inst.rooms[1], { player })
	local busy = G.view(player).open
	inst.lesson.stone = nil
	clock(2.4)
	check(busy == nil and G.view(player).open ~= nil, "and where that hall opens a move: once it has been tried on the stone one, not on top of it")
	-- the boss's answer
	local hp = {}
	for _, id in { "easy", "medium", "hard", "extreme" } do
		begin(6, id)
		give("bolt", "pyre", "mend", "wide")
		table.insert(hp, G.bossHp(inst))
	end
	check(hp[1] == 1 and hp[2] == 1 and near(hp[3], 1.12, 0.001) and near(hp[4], 1.24, 0.001), string.format("four powers: the boss has %.2f, %.2f, %.2f, %.2f times the Health on Easy, Normal, Hard, Extreme", hp[1], hp[2], hp[3], hp[4]))
	-- and it's over with the Gate
	local r2 = G.runOf(player)
	r2.st.bolt = { n = 3 }
	player.Character:SetAttribute("Pow_bolt", 3)
	inst.done = true
	local m = foe()
	for _ = 1, 6 do
		blow(m)
	end
	clock(0.4)
	check(lost(m) == 0, "a Gate that is over: nothing of it works any more")
	G.stop(player)
	check(G.view(player) == nil and pow("bolt") == nil, "and nothing is left on them")
	-- two at once: each their own
	local other = env.players[2]
	inst = gate(5)
	if other.Character and H.walking[other] then
		inst.players[other] = "in"
		G.start(inst, player)
		G.start(inst, other)
		G.pick(player, 1)
		check(G.waiting(inst) and G.view(other).open ~= nil, "a friend picks their own, and is waited for")
		G.pick(other, 1)
		check(not G.waiting(inst), "both picked: go")
	end
end

if env.fails() > 0 then
	print(string.format("\n%d check(s) failed.", env.fails()))
	process.exit(1)
end
print("\ngate_powers_check: all held.")
