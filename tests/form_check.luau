--[[
	THE FORM (Hunter/Forms, server/HunterLive/Forms), on the live server:
	  1. the data: every class and every Monarch named there has its own ultimate, with a play that runs
	  2. the gauge: it fills by fighting well, Z does nothing until it is full, it is empty after
	  3. every tier of every class: the bar's G is the form's own while it lasts and the old one after;
	     every blow is worth more; the ultimate does something; what a tier is worth in all
	  4. each Monarch's own
	  5. the end: its time, Z again, death, leaving the Gate, another class: nothing is left behind
	  6. what a form is worth: a boss of their own rank, fought the same way with it and without
	  7. the ring: it never decides a duel on its own
	  8. what each class can do only in it, seen in the first seconds; a plain S-rank has it, an A-rank never
	  9. outside a fight: S-rank wakes it, people look and speak, the crown's perk, the life's own thing
	Run: lune run tests/form_check [1..8] [class] [tier] [times each fight is fought: 3]
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local ONE = if process.args[1] and process.args[1] ~= "--" then process.args[1] else nil
local function want(n: number): boolean
	return ONE == nil or string.find("," .. ONE .. ",", "," .. n .. ",", 1, true) ~= nil
end
local rig = Rig.new({ cframe = true })
local env, A = rig.env, rig.Abilities
local Forms = env.Loader.require(env.shared.Hunter.Forms)
local Subs = env.Loader.require(env.shared.Hunter.Subclasses)
local COUNTER = env.Loader.require(env.shared.Hunter.ComboStrings).COUNTER -- (how long a perfect dodge holds it open, by the game's own clock)
local Reign = A.Reign
local player = rig.player
local send = env.serverLog.onServer
local PW = env.S.HunterLive.power
local reigns = PW.reigns
-- the Health of an S Gate's boss, by the game's own rule (server/HunterLive/Dungeon, spawnBoss): a boss is
-- one of its Gate's rank whatever body it wears, and its kind's size counts between BOSS.kind's two ends
local HEALTH = (function(): number
	local M = env.Loader.require(env.shared.Hunter.Monsters)
	local SC = env.Loader.require(env.shared.Hunter.Scaling)
	local TUNE = env.Loader.require(env.server.HunterLive.Dungeon).TUNING
	return M.RANK_HP[6] * TUNE.CURVE_HP[6] * (SC.BOSS.kind[1] + SC.BOSS.kind[2]) / 2 * TUNE.BOSS_HP[6]
end)()
print(string.format("(an S Gate's boss: %.0fk Health)", HEALTH / 1000))
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local hum: any, root: any
local function tick(n: number)
	for _ = 1, math.max(1, math.floor(n * 10 + 0.5)) do
		env.tick(0.1)
	end
end
local function be(sub: string?, class: string, up: number, rank: number?): any
	rig.onDress = function(_life, st, _o)
		local P = rig.P
		if not sub then
			return
		end
		local goal, was = Subs.byId[sub].node, st.alloc[class] or {}
		st.alloc[class] = {}
		local from: { [string]: any }, queue = {}, {}
		for _, id in P.trees[class].nodes do
			if P.nodes[id].root then
				from[id] = true
				table.insert(queue, id)
			end
		end
		while #queue > 0 and not from[goal] do
			local at = table.remove(queue, 1) :: string
			for _, id in P.nodes[at].links do
				if not from[id] and (id == goal or not Subs.byNode[id]) and P.nodes[id].tree == class then
					from[id] = at
					table.insert(queue, id)
				end
			end
		end
		local way, at = {}, goal
		while type(at) == "string" do
			table.insert(way, 1, at)
			at = from[at]
		end
		for _, id in way do
			P.allocate(st, class, id)
		end
		for _ = 1, 4 do
			for _, id in was do
				if P.canAllocate(st, class, id) then
					P.allocate(st, class, id)
				end
			end
		end
	end
	rig.dress({ class = class, rank = rank or 6, kind = "typical", up = up, sub = sub })
	reigns.forms.wake(rig.session) -- (the small quest that wakes it: tests/form_quest_check)
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
	hum = player.Character:FindFirstChildOfClass("Humanoid")
	root = player.Character:FindFirstChild("HumanoidRootPart")
	hum.Health = hum.MaxHealth
	reigns.clear(player)
	tick(4)
	return reigns.of(player)
end
local F = reigns.forms
local session = rig.session
local AIM = { 3000, 4, 2993 }
local function foe(): any
	local m = rig.dummy(6, 5)
	m.exposedUntil = 0
	return m
end
local function full()
	local mp = PW.playHelpers.mana(player)
	mp.cur = mp.max
	hum.Health = hum.MaxHealth
end
local function dealt(from: number): number
	local t = 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "dmg" and e.kind == "monster" then
			t += e.amount
		end
	end
	return t
end
local function said(from: number, how: string): any
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "reign" and e.ev == "form" and e.how == how then
			return e
		end
	end
	return nil
end
local function z(): any
	return env.S.handlers.hwForm(player, session)
end
local function att(name: string): any
	return player.Character:GetAttribute(name)
end
-- one ultimate, pressed again as often as it asks. How much it did
local function ult(): number
	full()
	local from = #env.serverLog.all + 1
	send(player, "skill", { slot = "G", aim = AIM })
	for _ = 1, 3 do
		tick(1.1)
		send(player, "skill", { slot = "G", aim = AIM })
	end
	tick(7)
	return dealt(from)
end

-- [class] = one of its subclasses: always the same one, the one whose crown has an ultimate of its own
-- (SUBS="horizon,choir": others in their place)
local SUBOF: { [string]: string } = {}
for id in string.gmatch("edges,furnace,venoms,mountain,sky,dawn," .. (process.env.SUBS or ""), "%a+") do
	for sub, s in Subs.byId do
		if s.monarch and s.monarch.id == id then
			SUBOF[s.class] = sub
		end
	end
end

print("1. the data")
if want(1) then
	local names: { [string]: boolean } = {}
	local n = 0
	for _, set in { Forms.CLASS, Forms.REIGN } do
		for id, r in set do
			n += 1
			local ab = A.byId[r.ult]
			check(ab ~= nil and ab.slot == "G" and ab.inForm and ab.play ~= nil and PW.plays.R[ab.play] ~= nil, id .. ": " .. r.name .. " exists and has its play", ab and ab.play)
			if ab then
				check(not names[ab.name] and #ab.desc > 40, id .. ": a name and words of its own", ab.desc)
				names[ab.name] = true
				print(string.format("          x%.1f  MP %s  rest %ss  %s", ab.mult or 0, tostring(ab.mana), tostring(ab.cd), if ab.radius then "r " .. ab.radius else "len " .. tostring(ab.range)))
			end
		end
	end
	check(n >= 12, "six classes and six Monarchs at least", n)
end

print("2. the gauge")
if want(2) then
	be(SUBOF.fighter, "fighter", 1)
	F.gauge(session, 0)
	local r = z()
	check(not r.ok and att("UpForm") == nil, "empty: Z only says how full it is", r.error)
	foe()
	local w = PW.playHelpers.walking[player]
	local t = 0
	while F.gauge(session) < 100 and t < 150 do
		send(player, "attack", { aim = AIM })
		if t % 6 < 0.5 then
			full()
			send(player, "skill", { slot = "Q", aim = AIM })
		end
		if math.floor(t) % 12 == 0 and t % 1 < 0.5 then
			w.counterStr = env.now() + COUNTER -- (a dodge at the last moment)
		end
		tick(0.5)
		t += 0.5
	end
	print(string.format("          full after %.0f s of fighting", t))
	check(t >= 30 and t <= 110, "it fills in half a minute to two minutes of good fighting", t)
	tick(1)
	check(att("FormGauge") == 100 and att("FormTier") == 1, "the client is told", tostring(att("FormGauge")))
	r = z()
	check(r.ok and att("UpForm") == 1 and F.gauge(session) == 0, "full: Z takes the form and empties it", r.error)
	local before = F.gauge(session)
	send(player, "attack", { aim = AIM })
	tick(1)
	check(F.gauge(session) == before, "and it doesn't fill while the form is on")
	tick(24)
	check(att("UpForm") == nil, "over when its time is up")
end

local CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
print("3. every class")
if want(3) then
	for _, class in CLASSES do
		for up = 0, 3 do
			local sub = if up == 0 then nil else SUBOF[class]
			if up == 3 then
				for s, r in Reign.byId do
					if Subs.byId[s].class == class and Forms.REIGN[r.id] then
						sub = s
					end
				end
			end
			be(sub, class, up)
			local reign = reigns.of(player)
			local m = foe()
			local old, oldE = att("AbilityIdG"), att("AbilityIdE")
			table.clear(PW.playHelpers.cools[player] or {}) -- (nothing rests from the one before)
			local plain = ult()
			tick(1)
			F.gauge(session, 100)
			local cool = PW.playHelpers.cools[player]
			cool.G = env.now() + 40
			local from = #env.serverLog.all + 1
			local r = z()
			local id = Forms.ultOf(class, reign and reign.id, up)
			local tag = class .. " " .. Forms.TIERS[up].mark
			check(r.ok and att("UpForm") == up and said(from, "go") ~= nil, tag .. ": Z takes it", r.error)
			check(att("AbilityIdG") == (id or old), tag .. ": G is " .. tostring(id or "what it was"), att("AbilityIdG"))
			local hp = hum.Health
			env.S.HunterLive.buffs.strikePlayer(m, player, hum.MaxHealth * 0.2)
			check(hum.Health >= hp, tag .. ": nothing hurts while it comes")
			tick(1.7)
			local power = env.S.HunterLive.upgrades and env.S.HunterLive.upgrades.formOf(session)
			if up > 0 then
				local gave = ult()
				-- (and the other keys that change from SS+ on: there, doing something, and gone after)
				for slot, key in Forms.movesOf(class, reign and reign.id, up) do
					if slot ~= "G" then
						check(att("AbilityId" .. slot) == key, tag .. ": " .. slot .. " is " .. A.byId[key].name .. " in the form", att("AbilityId" .. slot))
						full()
						table.clear(PW.playHelpers.cools[player])
						local n = #env.serverLog.all + 1
						send(player, "skill", { slot = slot, aim = AIM })
						tick(0.6)
						send(player, "skill", { slot = slot, aim = AIM })
						tick(0.6)
						send(player, "skill", { slot = slot, aim = AIM })
						tick(3)
						local d = dealt(n)
						check(d > 0, tag .. ": " .. A.byId[key].name .. " lands", d)
						print(string.format("          %s: %.1f of a hundred of the boss", A.byId[key].name, d / HEALTH * 100))
					end
				end
				-- (against one foe. It is worth a good piece of a boss, never a third of it at once)
				check(gave > HEALTH / 100 * 11 and gave < HEALTH / 100 * 34, tag .. ": its ultimate is worth 11 to 34 of a hundred of an S Gate's boss", gave / HEALTH * 100)
				print(string.format("          the everyday one %.0fk, the form's %.0fk: %.0f%% and %.0f%% of an S Gate's boss", plain / 1000, gave / 1000, plain / HEALTH * 100, gave / HEALTH * 100))
			end
			tick(30)
			check(att("UpForm") == nil and att("FormUntil") == nil and att("AbilityIdG") == old and att("AbilityIdE") == oldE and said(from, "end") ~= nil, tag .. ": all of it back after", tostring(att("AbilityIdG")))
			check((cool.G or 0) > 0, tag .. ": the everyday ultimate still rests")
			local _ = power
		end
	end
end

print("4. each Monarch's own")
if want(4) then
	local ids = {}
	for id in Forms.REIGN do
		table.insert(ids, id)
	end
	table.sort(ids)
	check(#ids == #Subs.list, "every Monarch has an ultimate only the form has", #ids)
	for _, id in ids do
		if process.args[2] and process.args[2] ~= "all" and process.args[2] ~= id then
			continue
		end
		local sub, class
		for s, r in Reign.byId do
			if r.id == id then
				sub, class = s, Subs.byId[s].class
			end
		end
		be(sub, class, 3)
		local old = att("AbilityIdG")
		foe()
		full()
		table.clear(PW.playHelpers.cools[player] or {})
		F.gauge(session, 100)
		local from = #env.serverLog.all + 1
		local r = z()
		check(r.ok and att("UpForm") == 3 and att("AbilityIdG") == Forms.REIGN[id].ult and att("AbilityIdG") ~= old, id .. ": " .. Forms.REIGN[id].name, r.error or att("AbilityIdG"))
		tick(1.7)
		local gave = ult()
		local said_: { [string]: number }, order = {}, {}
		for i = from, #env.serverLog.all do
			local e = env.serverLog.all[i]
			if e.fx == "play" and e.play == "form_reign" then
				if not said_[e.ev] then
					table.insert(order, e.ev)
				end
				said_[e.ev] = (said_[e.ev] or 0) + 1
			end
		end
		local l = {}
		for _, ev in order do
			table.insert(l, ev .. " x" .. said_[ev])
		end
		check(#order >= 2 or #order == 1 and said_[order[1]] >= 4, id .. ": it is seen from its first beat to its last", table.concat(l, ", "))
		check(gave > HEALTH / 100 * 14 and gave < HEALTH / 100 * 34, id .. ": worth 14 to 34 of a hundred of an S Gate's boss", gave / HEALTH * 100)
		print(string.format("          %s: %.0f%% of an S Gate's boss (%s)", id, gave / HEALTH * 100, table.concat(l, ", ")))
		tick(24)
		check(att("UpForm") == nil and att("AbilityIdG") == old, id .. ": all of it back after", att("AbilityIdG"))
	end
end

print("5. the end of it")
if want(5) then
	be(SUBOF.mage, "mage", 2)
	F.gauge(session, 100)
	foe()
	local old = att("AbilityIdG")
	z()
	tick(3)
	local from = #env.serverLog.all + 1
	z()
	tick(1.2)
	check(att("UpForm") == nil and dealt(from) > 0 and said(from, "finish") ~= nil, "Z again ends it in one blow", dealt(from))
	F.gauge(session, 100)
	z()
	tick(2)
	hum.Health = 0
	tick(1)
	check(F.of(session) == nil and F.gauge(session) == 0, "death ends it")
	be(SUBOF.mage, "mage", 2)
	F.gauge(session, 100)
	z()
	tick(4)
	local w = PW.playHelpers.walking[player]
	local room = w.dungeon
	w.dungeon = {}
	tick(1)
	check(att("UpForm") == nil and F.gauge(session) > 40 and att("AbilityIdG") == old, "leaving the Gate ends it, and keeps what was left", F.gauge(session))
	w.dungeon = room
	F.gauge(session, 100)
	z()
	tick(2)
	be(SUBOF.tanker, "tanker", 1)
	check(att("UpForm") == nil and F.of(session) == nil, "another class ends it")
end

-- (Lune's own CFrame.lookAt faces backwards: whoever holds a shot would loose it the wrong way)
local function facingTo(at: any, dir: any): any
	return env.roblox.CFrame.new(at) * env.roblox.CFrame.Angles(0, math.atan2(-dir.X, -dir.Z), 0)
end

-- ONE FIGHT against a boss of an S Gate, `LONG` seconds, by a Hunter who never stops: what it lost, and when
-- it fell (nil: it stood). `form`: with a full gauge at the start of it, taken two seconds in
local V3 = env.roblox.Vector3.new
local function fight(class: string, sub: string?, up: number, LONG: number, form: boolean): (number, number?)
	be(sub, class, up)
	local m = foe()
	m.boss = true
	full()
	F.gauge(session, if form then 100 else 0)
	local seen, done = #env.serverLog.all, 0
	local first = seen + 1
	local t, cools = 0, PW.playHelpers.cools[player] or {}
	table.clear(cools) -- (nothing rests from the fight before)
	local log, logT = "", 10
	-- (two moves, the form, the ultimate, then the dear R. An ultimate asks half a bar: a Hunter who
	-- starts with all three others doesn't see that much again, and never casts it)
	local next = { Q = 0.4, E = 1.2, G = 2.4, R = 3.4 }
	local tried = false
	-- (TRACE=1: how much of it was plain blows, and how much each move did, by the last one cast)
	local by: { [string]: number }, casts: { [string]: number } = {}, {}
	local onHurt = PW.plays.onHurt
	if process.env.TRACE then
		function PW.plays.onHurt(who: any, it: any, amount: number, basic: boolean)
			local key = "blows"
			if not basic then
				for k = #env.serverLog.all, first, -1 do
					local e = env.serverLog.all[k]
					if e.fx == "ability" then
						key = e.ability
						break
					end
				end
			end
			by[key] = (by[key] or 0) + amount
			return onHurt(who, it, amount, basic)
		end
	end
	local fell: number? = nil
	while t < LONG do
		hum.Health = hum.MaxHealth
		-- (it walks back to its foe and looks at it, as anybody would: a move that throws one of
		-- the two across the street would else end the fight)
		local aim = AIM
		local it = m.model and m.model.PrimaryPart
		if it then
			local off = V3(it.Position.X - root.Position.X, 0, it.Position.Z - root.Position.Z)
			local far = off.Magnitude
			if far > 0.5 then
				-- (a Ranger keeps the distance their class's own way asks for, Hunter/ClassWays:
				-- anywhere from 20 studs to well inside a bow's 86; walking costs a marksman their aim)
				local least, most = if class == "ranger" then 20 else 0, if class == "ranger" then 60 else 7
				local step = if far > most then math.min(far - most + 1, 7) elseif far < least then -math.min(least + 2 - far, 7) else 0
				local at = root.Position + off.Unit * step
				at = V3(at.X, 4, at.Z)
				root.CFrame = facingTo(at, off.Unit)
			end
			aim = { it.Position.X, 4, it.Position.Z }
		end
		if form and not tried and t >= 1.8 then
			tried = z().ok
		end
		-- (blows, and a move when it's likely to be ready: a press that can't be paid for lets go
		-- of the blow being drawn, init's Str.feint, so nobody hammers an empty key here)
		send(player, "attack", { aim = aim })
		for slot, at in next do
			if t >= at and not string.find(process.env.SKIP or "", slot, 1, true) then -- (SKIP=E: without that key, to see what it is worth)
				local was, told = cools[slot], #env.serverLog.one
				send(player, "skill", { slot = slot, aim = aim })
				cools = PW.playHelpers.cools[player] or {}
				-- (a move that waits for its key again gets it: the server tells the player so)
				local again = false
				for k = #env.serverLog.one, told + 1, -1 do
					local e = env.serverLog.one[k].data
					if e.fx == "again" and e.slot == slot then
						again = (e.left or 0) > 0
						break
					end
				end
				next[slot] = t + (if again then 0.6 elseif cools[slot] ~= was then 1.1 else 2.5)
			end
		end
		tick(0.3)
		t += 0.3
		done += dealt(seen + 1)
		seen = #env.serverLog.all
		if t >= logT then
			logT += 10
			local mp = PW.playHelpers.mana(player)
			log ..= string.format(" %.0fk/%.0f%%", done / 1000, 100 * mp.cur / mp.max)
		end
		if done >= HEALTH and not fell then
			fell = t
		end
	end
	PW.plays.onHurt = onHurt
	if process.env.TRACE then
		for i = first, #env.serverLog.all do
			local e = env.serverLog.all[i]
			if e.fx == "ability" then
				casts[e.ability] = (casts[e.ability] or 0) + 1
			end
		end
		print((if form then "with   " else "without") .. log)
		for id, amount in by do
			print(string.format("        %-34s x%-3d %4.0f%%  (%.0fk)", id, casts[id] or 0, amount / HEALTH * 100, amount / 1000))
		end
	end
	return done, fell
end

print("6. a boss of their own rank, with a form and without")
if want(6) then
	local ONLY, TIER, TIMES = process.args[2], tonumber(process.args[3]), tonumber(process.args[4]) or 3
	for _, class in CLASSES do
		if ONLY and ONLY ~= "all" and not string.find("," .. ONLY .. ",", "," .. class .. ",", 1, true) then -- (one class, or several: "fighter,mage")
			continue
		end
		for up = TIER or 0, TIER or 3 do
			local sub = if up == 0 then nil else SUBOF[class]
			-- so long is fought each time, whatever has fallen by then. The measure is when the boss falls;
			-- one that still stands at the end falls when the same pace would have done it
			local LONG = if up == 3 then 45 else 60
			-- (the middle one of each, so that one unlucky fight, out of MP or out of reach, says nothing)
			local xs, ys, each = {}, {}, ""
			-- (and where the fights of one kind are far apart, four more of each before it is judged)
			local function apart(l: { number }): boolean
				return math.max(table.unpack(l)) - math.min(table.unpack(l)) > 0.2 * math.min(table.unpack(l))
			end
			local times, i = TIMES, 0
			while i < times do
				i += 1
				local fx, fy
				local dx, dy
				dx, fx = fight(class, sub, up, LONG, false)
				dy, fy = fight(class, sub, up, LONG, true)
				xs[i], ys[i] = fx or LONG * HEALTH / math.max(1, dx), fy or LONG * HEALTH / math.max(1, dy)
				each ..= string.format(" %.0f/%.0f (%.0f/%.0f%%)", xs[i], ys[i], dx / HEALTH * 100, dy / HEALTH * 100)
				if i == TIMES and TIMES >= 3 and (apart(xs) or apart(ys)) then
					times += 4
				end
			end
			table.sort(xs)
			table.sort(ys)
			local mid = math.ceil(times / 2)
			local a, b = xs[mid], ys[mid]
			print(string.format("          %-9s %-4s %-13s an S Gate's boss alone %3.0f s, with one form %3.0f s: %2.0f%% sooner  (each fight, and how much of it in %d s:%s)", class, Forms.TIERS[up].mark, sub or "", a, b, 100 * (1 - b / a), LONG, each))
			check(b < a * 0.97, class .. " " .. Forms.TIERS[up].mark .. ": a form turns the fight", b / a)
			check(b > a * (if up == 3 then 0.45 else 0.55), class .. " " .. Forms.TIERS[up].mark .. ": and doesn't skip it", b / a)
		end
	end
end

print("7. the ring")
if want(7) then
	local Ar = env.S.HunterLive.arena
	local of = Ar.of
	be(SUBOF.fighter, "fighter", 2)
	F.gauge(session, 100)
	local duel: any = { state = "count" }
	Ar.of = function()
		return duel
	end
	tick(0.5)
	check(F.gauge(session) <= Forms.DUEL.start, "whatever you bring, it starts less than half full", F.gauge(session))
	F.gauge(session, 100)
	check(not z().ok and not att("UpForm"), "nothing before the count is over")
	duel.state = "fight"
	local m = foe()
	local from = #env.serverLog.all + 1
	local r = z()
	check(r.ok and att("UpForm") == 2, "in the fight, Z takes it", r.error)
	tick(0.6)
	local hp = hum.Health
	env.S.HunterLive.buffs.strikePlayer(m, player, hum.MaxHealth * 0.1)
	check(hum.Health < hp, "a third of a second of safety, not a second and a half")
	tick(1)
	check(dealt(from) == 0, "the blast hurts nobody", dealt(from))
	local power = env.S.HunterLive.power and F.power(F.of(session))
	check(power <= 1 + (Forms.powerOf(2, "fighter") - 1) * 0.6, "half its power (the Fighter's SS+ has none to halve)", power)
	local took = 0
	for _ = 1, 8 do
		took += Ar.fair(player, 300, 1000) -- (eight blows at the ring's cap, back to back)
	end
	check(took < 1000 * 0.95, "eight of the biggest blows in one form don't end it", took)
	Ar.of = of
	tick(0.5)
end

print("8. what each class does only in it")
if want(8) then
	be(nil, "fighter", 0, 5)
	F.gauge(session, 100)
	local r = z()
	check(not r.ok and att("UpForm") == nil and att("FormTier") == nil, "an A-rank has no form and no gauge", r.error)
	be(SUBOF.fighter, "fighter", 3, 5)
	F.gauge(session, 100)
	r = z()
	check(not r.ok and att("UpForm") == nil, "nor with upgrades their rank doesn't let count", r.error)
	local WANT = { fighter = { "wave" }, mage = { "echo" }, assassin = { "cut", "back" }, tanker = { "shield", "quake" }, ranger = { "split" }, healer = { "mend" } }
	for _, class in CLASSES do
		be(nil, class, 0)
		local m = foe()
		full()
		F.gauge(session, 100)
		local heard: { [string]: number } = {}
		local from = #env.serverLog.all + 1
		r = z()
		check(r.ok and att("UpForm") == 0, class .. ": a plain S-rank presses Z and has a form", r.error)
		hum.Health = hum.MaxHealth * 0.5
		tick(1.2)
		local slots = { "Q", "E", "R" }
		for i = 1, 14 do
			send(player, "attack", { aim = AIM })
			-- (a move lets go of the string: those whose rule is in its end only strike)
			if i % 3 == 0 and class ~= "fighter" and class ~= "tanker" then
				send(player, "skill", { slot = slots[(i // 3 - 1) % 3 + 1], aim = AIM })
			end
			if class == "assassin" and i == 6 then
				send(player, "dodge", { dir = { 0, 0, -1 }, kind = "dash" })
				root.CFrame = env.roblox.CFrame.new(3000, 4, 2985)
				tick(0.3)
				m.hum.Health = 1 -- (and the next blow fells it)
				root.CFrame = env.roblox.CFrame.new(3000, 4, 3000)
			end
			tick(0.45)
		end
		for i = from, #env.serverLog.all do
			local e = env.serverLog.all[i]
			if e.fx == "reign" and e.ev == "form" and e.how == "rule" then
				heard[e.what] = (heard[e.what] or 0) + 1
			end
		end
		for _, what in WANT[class] do
			check((heard[what] or 0) > 0, class .. ": " .. Forms.RULE[class].line .. " (" .. what .. ")")
		end
		print("          said: " .. (function()
			local l = {}
			for k, n in heard do
				table.insert(l, k .. " x" .. n)
			end
			return table.concat(l, ", ")
		end)())
		check(#Forms.RULE[class].line <= 42, class .. ": its line is short", #Forms.RULE[class].line)
		tick(Forms.TIERS[3].time + 2)
		check(att("UpForm") == nil, class .. ": over when its time is up")
	end
end

print("9. outside a fight")
if want(9) then
	local Npcs = rig.Npcs
	local City = env.Loader.require(env.shared.Games.BitLeveling.CrownCity)
	local V3 = env.roblox.Vector3
	local street = env.S.HunterLive.crownStreet
	check(street ~= nil, "the city's streets know a Monarch")
	-- (S-rank reached out here: the form wakes, and it is full)
	be(nil, "fighter", 0, 5)
	tick(3)
	F.gauge(session, 0)
	local from = #env.serverLog.all + 1
	rig.dress({ class = "fighter", rank = 6, kind = "typical", up = 0 })
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
	tick(1.5)
	check(said(from, "woke") == nil and att("FormQuest") ~= nil, "reaching S-rank: the form sleeps (tests/form_quest_check)", att("FormQuest"))
	F.wake(session)
	tick(7.5)
	check(said(from, "woke") ~= nil and F.gauge(session) == 100, "its quest done: the form wakes, full, and it shows")
	local n = 0
	for id, c in City.byId do
		n += 1
		check(City.PERKS[c.perk] ~= nil and #c.say >= 2, id .. " has words and a perk")
	end
	check(n == #Subs.list, "every Monarch", n)
	local c = Npcs.civilians[1]
	check(c ~= nil, "somebody lives here")
	local function stand(at: any)
		c.model:PivotTo(env.roblox.CFrame.new(at))
		c.state, c.target, c.until_ = "walk", at, 0
	end
	local function quiet(sub: string, class: string)
		be(sub, class, 3)
		local w = PW.playHelpers.walking[player]
		w.lastAttack = -1e9
		stand(root.Position + V3.new(2, 0, -8))
	end
	quiet("rimeblade", "assassin")
	check(att("CrownTitle") == "Monarch of the Pale Winter", "their title is on them", att("CrownTitle"))
	local before = PW.playHelpers.walking[player].baseSpeed
	local looked, spoke = false, false
	-- (whoever looked up as the form woke, a moment ago, doesn't again for up to 65 seconds: CrownStreet.LOOK_EVERY.
	-- Whether this one had depended on where they had got to by then)
	for i = 1, 720 do
		tick(0.1)
		looked = looked or c.state == "film"
		spoke = spoke or c.model.Head:FindFirstChild("Saying") ~= nil
		if i >= 120 and looked and spoke then
			break
		elseif i % 20 == 0 and not looked then
			stand(root.Position + V3.new(2, 0, -8))
		end
	end
	check(looked, "somebody near stops, steps aside and looks")
	check(spoke, "and says something")
	check(hum.WalkSpeed > before * 1.1, "road: quicker feet in the city", hum.WalkSpeed / before)
	send(player, "attack", { aim = AIM })
	tick(1.5)
	check(hum.WalkSpeed < before * 1.05, "and not in a fight", hum.WalkSpeed / before)
	local life = session.profile.Data.life
	check(life.flags.crown_winter == true and life.flags.crown_sky == nil, "the life knows whose crown it is")
	local act = nil
	for _, a in env.sim.pack.activities do
		if a.id == "bl_crown_winter" then
			act = a
		end
	end
	check(act ~= nil and (env.sim:activityState(life, act)), "and the DO tab has the one thing only they can do")
	quiet(SUBOF.healer, "healer")
	hum.Health = hum.MaxHealth * 0.5
	tick(12)
	check(hum.Health > hum.MaxHealth * 0.6, "mend: Health comes back out of a fight", hum.Health / hum.MaxHealth)
	quiet(SUBOF.fighter, "fighter")
	life = session.profile.Data.life
	local money = life.money
	for _ = 1, 60 do
		stand(root.Position + V3.new(2, 0, -8))
		tick(1)
	end
	check(life.money > money, "hands: somebody gave them something", life.money - money)
end

print("10. how much of a long fight is in the form, taken every time it is full")
if want(10) then
	-- (from an empty gauge, at a good player's pace: a string that never stops, a move whenever one is back,
	-- a dodge at the last moment every twelve seconds. Between two forms the fight has to be felt again)
	local LONG = 200
	for _, class in CLASSES do
		if process.args[2] and process.args[2] ~= "all" and process.args[2] ~= class then
			continue
		end
		local share = {}
		for up = 0, 1 do
			be(if up == 0 then nil else SUBOF[class], class, up)
			local m = foe()
			m.boss = true
			full()
			F.gauge(session, 0)
			local w = PW.playHelpers.walking[player]
			local V3 = env.roblox.Vector3.new
			local t, inside, takes, longest, since = 0, 0, 0, 0, nil
			local next, slip = { Q = 0.4, E = 1.2, R = 2, G = 3.2 }, 6
			while t < LONG do
				hum.Health = hum.MaxHealth
				local it = m.model and m.model.PrimaryPart
				local aim = AIM
				if it then
					local off = V3(it.Position.X - root.Position.X, 0, it.Position.Z - root.Position.Z)
					if off.Magnitude > 0.5 then
						local at = root.Position + (if off.Magnitude > 7 then off.Unit * math.min(off.Magnitude - 6, 7) else V3(0, 0, 0))
						root.CFrame = facingTo(V3(at.X, 4, at.Z), off.Unit)
					end
					aim = { it.Position.X, 4, it.Position.Z }
				end
				if F.gauge(session) >= 100 and z().ok then
					takes += 1
					since = t
				end
				if att("UpForm") ~= nil then
					inside += 0.3
				elseif since then
					longest, since = math.max(longest, t - since), nil
				end
				if t >= slip then
					slip += 12
					w.counterStr = env.now() + COUNTER
				end
				send(player, "attack", { aim = aim })
				for slot, at in next do
					if t >= at then
						send(player, "skill", { slot = slot, aim = aim })
						next[slot] = t + 1.7
					end
				end
				tick(0.3)
				t += 0.3
			end
			share[up] = inside / LONG
			local time = Forms.TIERS[up].time
			print(string.format("          %-9s %-3s %.0f%% of %d s in the form, %d times, %.0f s each", class, Forms.TIERS[up].mark, share[up] * 100, LONG, takes, longest))
			check(longest == 0 or math.abs(longest - time - Forms.COMING.burst) < 1, class .. " " .. Forms.TIERS[up].mark .. ": it lasts all of its " .. time .. " s", longest)
			check(takes >= 1 and share[up] < 0.45, class .. " " .. Forms.TIERS[up].mark .. ": less than half of the fight is in it", share[up])
		end
	end
end

print("11. no rung of the ladder is slower than the one under it (no form)")
if want(11) then
	-- the same boss, the same hands, no form: an upgrade that makes them slower is none
	local ONLY, FROM, TIMES = process.args[2], tonumber(process.args[3]) or 0, tonumber(process.args[4]) or 3
	-- ("subs": all paths, not one a class, from S+, since an S-rank has none; or one path's name)
	local paths: { { string } } = {}
	for _, class in CLASSES do
		if ONLY == "subs" then
			FROM = math.max(FROM, 1)
			for _, s in Subs.byClass[class] do
				table.insert(paths, { class, s.id })
			end
		elseif ONLY and Subs.byId[ONLY] then
			if Subs.byId[ONLY].class == class then
				table.insert(paths, { class, ONLY })
			end
		elseif not ONLY or ONLY == "all" or string.find("," .. ONLY .. ",", "," .. class .. ",", 1, true) then
			table.insert(paths, { class, SUBOF[class] })
		end
	end
	for _, path in paths do
		local class, sub = path[1], path[2]
		local took = {}
		for up = FROM, 3 do
			local LONG = if up == 0 then 80 else 65
			local l = {}
			for i = 1, TIMES do
				local done, fell = fight(class, if up == 0 then nil else sub, up, LONG, false)
				l[i] = fell or LONG * HEALTH / math.max(1, done)
			end
			table.sort(l)
			took[up] = l[math.ceil(TIMES / 2)]
			print(string.format("          %-9s %-13s %-4s %3.0f s  (%s)", class, sub, Forms.TIERS[up].mark, took[up], (string.gsub(table.concat(l, " "), "(%d+)%.%d+", "%1"))))
			if up > FROM then
				check(took[up] <= took[up - 1], class .. (if sub ~= SUBOF[class] then ", " .. sub else "") .. ": " .. Forms.TIERS[up].mark .. " is no slower than " .. Forms.TIERS[up - 1].mark, took[up] / took[up - 1])
			end
		end
	end
end

print(if failed == 0 then "all ok" else failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
