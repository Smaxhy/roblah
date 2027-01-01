--[[
	THE ARCH MONARCH (Hunter/ArchMonarch, server/HunterLive/Arch), on the live server:
	  1. who: what is missing is named; nobody gets there without all of it; six bosses light six wings
	  2. the form: the first time asks for the film, then it comes; its keys, its time, flight, its end
	  3. every key holds two elements and turns over; each lights its wing; six make G the six lands
	  4. what each move is worth on an S Gate's boss, and that the small ones are moved, frozen, mended
	  5. a whole form against a boss, next to the crown's own: two and a half times as much a second (the owner, December
	     30: "the arch monarch mode needs to be stronger", and again on January 1), and for a minute
	  6. a wing strikes with every blow, each time another; less than half of a blow gets through; the wings shut once
	  7. with THE SYSTEM's weapon in hand the two are one (ArchMonarch.MERGE): next to the best other weapon there is, as
	     far along, about a third more; a giant one with every fourth blow; and it is over when the form is
	Run: lune run tests/arch_check [1..7] [class]
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local ONE = if process.args[1] and process.args[1] ~= "--" then process.args[1] else nil
local function want(n: number): boolean
	return ONE == nil or string.find("," .. ONE .. ",", "," .. n .. ",", 1, true) ~= nil
end
local CLASS = process.args[2] or "mage"
local rig = Rig.new({ cframe = true })
local env, A = rig.env, rig.Abilities
local Arch = env.Loader.require(env.shared.Hunter.ArchMonarch)
local Forms = env.Loader.require(env.shared.Hunter.Forms)
local Subs = env.Loader.require(env.shared.Hunter.Subclasses)
local player, session = rig.player, rig.session
local send = env.serverLog.onServer
local PW = env.S.HunterLive.power
local F = PW.reigns.forms
local HEALTH = (function(): number
	local M = env.Loader.require(env.shared.Hunter.Monsters)
	local SC = env.Loader.require(env.shared.Hunter.Scaling)
	local TUNE = env.Loader.require(env.server.HunterLive.Dungeon).TUNING
	return M.RANK_HP[6] * TUNE.CURVE_HP[6] * (SC.BOSS.kind[1] + SC.BOSS.kind[2]) / 2 * TUNE.BOSS_HP[6]
end)()
local failed = 0
local function check(ok: any, name: string, extra: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
end
local function tick(n: number)
	for _ = 1, math.max(1, math.floor(n * 10 + 0.5)) do
		env.tick(0.1)
	end
end
local SUB: string = nil :: any
for s, r in A.Reign.byId do
	if Subs.byId[s].class == CLASS and Forms.REIGN[r.id] then
		SUB = s
	end
end
local hum: any, root: any
local WEAPON: string? = nil -- (section 7: what is in their hand)
local function be()
	rig.onDress = function(_life, st, _o)
		local P = rig.P
		local goal, was = Subs.byId[SUB].node, st.alloc[CLASS] or {}
		st.alloc[CLASS] = {}
		local from: { [string]: any }, queue = {}, {}
		for _, id in P.trees[CLASS].nodes do
			if P.nodes[id].root then
				from[id] = true
				table.insert(queue, id)
			end
		end
		while #queue > 0 and not from[goal] do
			local at = table.remove(queue, 1) :: string
			for _, id in P.nodes[at].links do
				if not from[id] and (id == goal or not Subs.byNode[id]) and P.nodes[id].tree == CLASS then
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
			P.allocate(st, CLASS, id)
		end
		for _ = 1, 4 do
			for _, id in was do
				if P.canAllocate(st, CLASS, id) then
					P.allocate(st, CLASS, id)
				end
			end
		end
	end
	rig.dress({ class = CLASS, rank = 6, kind = "typical", up = 3, sub = SUB, level = Arch.NEED.level, weapon = WEAPON, wlevel = if WEAPON then 20 else nil }) -- (nobody has it before)
	F.wake(session)
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
	hum = player.Character:FindFirstChildOfClass("Humanoid")
	root = player.Character:FindFirstChild("HumanoidRootPart")
	hum.Health = hum.MaxHealth
	PW.reigns.clear(player)
	tick(4)
end
be()
local life = rig.session.life or env.S.lifeOf and env.S.lifeOf(session)
local function lifeOf(): any
	return session.life or (session.profile and session.profile.Data and session.profile.Data.life) or life
end
local AIM = { 3000, 4, 2985 }
local function att(name: string): any
	return player.Character:GetAttribute(name)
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
local function mark(): number
	return #env.serverLog.all + 1
end
local function rest()
	table.clear(PW.playHelpers.cools[player] or {})
	full()
end
local function on()
	F.gauge(session, 100)
	local r = z()
	tick(1.5)
	return r
end

print(string.format("(an S Gate's boss: %.0f)", HEALTH))
print("1. who")
if want(1) then
	local l: any = { flags = {} }
	local list, all = Arch.needs(l, 1, 0, false)
	check(#list == 4 and not all, "four things are asked for, and named", #list)
	_, all = Arch.needs({ flags = { leveler = true } }, 700, 3, true)
	check(all, "the Leveler, level 700, a crown at SSS+, and the Measure over: enough")
	for i = 1, 4 do
		_, all = Arch.needs({ flags = { leveler = i ~= 1 or nil } }, if i == 2 then 699 else 900, if i == 3 then 2 else 3, i ~= 4)
		check(not all, "without " .. list[i].say .. ": no")
	end
	check(not F.arch.awake(session) and F.tierOf(session) == 3 and att("ArchQuest") == nil, "a Monarch who isn't the Leveler has no such thing", F.tierOf(session))
	-- everything there: six bosses light six wings
	local ready = F.arch.ready
	F.arch.ready = function()
		return list, true
	end
	tick(1.5)
	check(att("ArchQuest") == 0, "ready: the client is told no wing is lit", tostring(att("ArchQuest")))
	F.gauge(session, 100)
	z()
	tick(1.5)
	check(att("UpForm") == 3, "their crown's own form is on", tostring(att("UpForm")))
	local from = mark()
	for i = 1, 6 do
		local m = rig.dummy(6, 5)
		m.boss = true
		m.hum.Health = 1
		rest()
		if not F.of(session) then
			F.gauge(session, 100)
			z()
			tick(1.5)
		end
		for _ = 1, 14 do
			if m.hum.Health > 0 then
				local mp = m.model and m.model.PrimaryPart and m.model.PrimaryPart.Position -- (it walks about)
				send(player, "attack", { aim = if mp then { mp.X, mp.Y, mp.Z } else AIM })
				tick(0.8)
			end
		end
		check(Arch.lit(lifeOf()) == i, "boss " .. i .. " lights wing " .. i, Arch.lit(lifeOf()))
	end
	check(said(from, "wing") ~= nil, "and it is seen")
	F.arch.ready = ready
	tick(3)
	check(F.arch.awake(session) and F.tierOf(session) == 4 and att("FormTier") == 4, "the sixth: the Arch Monarch is awake", tostring(att("FormTier")))
	check(att("CrownTitle") == Arch.TITLE, "and is called so", tostring(att("CrownTitle")))
end

F.arch.open(session)
tick(2)
print("2. the form")
if want(2) then
	-- (away from everybody)
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3400))
	if F.of(session) then
		F.stop(player, session, "over")
	end
	tick(1)
	F.gauge(session, 100)
	local r = z()
	check(r.ok and r.film == "sixwings" and att("UpForm") == nil, "the first time, nobody near: the film", tostring(r.film))
	local hp = hum.Health
	local m0 = rig.dummy(6, 5) -- (somebody comes by)
	env.S.HunterLive.buffs.strikePlayer(m0, player, hum.MaxHealth * 0.3)
	check(hum.Health >= hp, "nothing can touch them while it plays")
	local was: { [string]: any } = {}
	for _, slot in { "Q", "E", "R", "T", "G" } do
		was[slot] = att("AbilityId" .. slot)
	end
	local from = mark()
	r = z()
	check(r.ok and not r.film and att("UpForm") == 4 and said(from, "go") ~= nil, "again: it comes over them", r.error)
	tick(1.6)
	for slot, id in { Q = Arch.MOVE.sand, E = Arch.MOVE.ice, R = Arch.MOVE.fire, T = Arch.DIVE, G = Forms.REIGN[A.Reign.byId[SUB].id].ult } do
		check(att("AbilityId" .. slot) == id, slot .. " is " .. A.byId[id].name, att("AbilityId" .. slot))
	end
	check(att("ArchLit") == "000000", "no wing is lit yet", att("ArchLit"))
	check(att("CanFly") == true, "they can fly, a " .. CLASS .. " or not")
	check(Arch.FORM.time >= 60, "it lasts a minute", Arch.FORM.time)
	tick(Arch.FORM.time + 1)
	check(att("UpForm") == nil and att("ArchLit") == nil and said(from, "end") ~= nil, "over when its time is up")
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
	for slot, id in was do
		check(att("AbilityId" .. slot) == id, slot .. " is what it was", att("AbilityId" .. slot))
	end
end

local worth: { [string]: number } = {}
print("3 and 4. its moves")
if want(3) or want(4) then
	local life_ = lifeOf()
	life_.hlArch = { open = true, seen = true }
	rest()
	on()
	local m = rig.dummy(6, 5)
	m.exposedUntil = 0
	local function cast(slot: string, wait: number, twice: number?): number
		rest()
		local from = mark()
		send(player, "skill", { slot = slot, aim = AIM })
		if twice then
			tick(twice)
			send(player, "skill", { slot = slot, aim = AIM })
		end
		tick(wait)
		return dealt(from)
	end
	local lit = 0
	for _, slot in { "Q", "E", "R" } do
		for i, kind in Arch.KEYS[slot] do
			if not F.of(session) then
				on()
			end
			check(att("AbilityId" .. slot) == Arch.MOVE[kind], slot .. " holds " .. A.byId[Arch.MOVE[kind]].name, att("AbilityId" .. slot))
			local d = cast(slot, if slot == "R" then 5.6 else 3.6)
			lit += 1
			worth[kind] = d / HEALTH * 100
			local _, n = string.gsub(att("ArchLit") or "", "1", "")
			check(d > 0 and n == lit, string.format("%s lands, and its wing is lit (%d)", Arch.WORD[kind], lit), string.format("%.0f, %s", d, tostring(att("ArchLit"))))
			local _ = i
		end
	end
	check(att("AbilityIdG") == Arch.LANDS, "all six: G is Six Living Lands", att("AbilityIdG"))
	worth.dive = cast("T", 2, 0.9) / HEALTH * 100
	check(worth.dive > 0, "the comet lands")
	-- (and whoever came down stands beside the boss, on every side of it and at a wall too, never inside it)
	local FB = env.Loader.require(env.shared.Hunter.FoeBody)
	-- (a small one is thrown aside by it: a big one, that stays where it stands)
	local size, box = m.def.size, m.model.PrimaryPart.Size
	m.def.size, m.model.PrimaryPart.Size = 4, env.roblox.Vector3.new(7, 9, 6)
	cast("T", 2, 0.9)
	local me = player.Character.PrimaryPart.Position
	local gap = FB.off(m, me)
	check(gap >= 1.2 and gap < 6, "and its Hunter stands right beside the boss, not inside it", gap)
	local V3 = env.roblox.Vector3.new
	local mid, back = m.model.PrimaryPart.Position, V3(0, 0, 1)
	local free = function(_a: any, _d: any, far: number): number
		return far
	end
	for _, off in { V3(0, -2, 0), V3(1, -2, 0), V3(0, -2, -1), V3(-1, -2, 1) } do
		local at = FB.beside({ m }, mid + off, back, free)
		local g = FB.off(m, at)
		check(g >= FB.ROOM - 0.01 and g < FB.ROOM + 1.2 and at.Y == (mid + off).Y, "a landing at " .. tostring(off) .. " is set beside it", g)
	end
	local east = FB.beside({ m }, mid, back, function(_a: any, d: any, far: number): number
		return if d.X > 0.6 then far else 0
	end)
	check(FB.off(m, east) >= FB.ROOM - 0.01 and east.X > mid.X, "with walls all round but one side, on that side", east)
	local far = mid + V3(40, 0, 0)
	check(FB.beside({ m }, far, back, free) == far, "and where nobody stands nothing is moved")
	m.def.size, m.model.PrimaryPart.Size = size, box
	player.Character:PivotTo(env.roblox.CFrame.new(3000, 4, 3000))
	check((PW.playHelpers.cools[player].G or 0) <= env.now(), "and the lands are ready at once")
	local from = mark()
	worth.lands = cast("G", 6) / HEALTH * 100
	local n = 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "play" and e.play == "arch" and e.ev == "strike" then
			n += 1
		end
	end
	check(n == 6, "six lands strike", n)
	check(att("ArchLit") == "000000" and att("AbilityIdG") ~= Arch.LANDS, "spent: the wings are dark, and G is the crown's own", att("AbilityIdG"))
	for _, k in { "sand", "stone", "ice", "water", "fire", "leaf", "dive", "lands" } do
		print(string.format("          %-6s %5.1f of a hundred of an S Gate's boss", k, worth[k]))
	end
	for _, k in Arch.KINDS do
		check(worth[k] > 5 and worth[k] < 18, k .. ": worth 5 to 18 of a hundred", worth[k])
	end
	check(worth.dive > 10 and worth.dive < 26, "the comet: 10 to 26", worth.dive)
	check(worth.lands > 25 and worth.lands < 58, "the six lands: 25 to 58", worth.lands)
	-- the end of a string
	if not F.of(session) then
		on()
	end
	from = mark()
	for _ = 1, 8 do
		send(player, "attack", { aim = AIM })
		tick(0.5)
	end
	tick(1)
	check(said(from, "volley") ~= nil, "the end of a string sends feathers after them")
end

print("5. a whole form")
local fight: (boolean) -> (number, number)
if want(5) or want(7) then
	lifeOf().hlArch = { open = true, seen = true }
	function fight(arch: boolean): (number, number)
		lifeOf().hlArch = if arch then { open = true, seen = true } else nil
		if F.of(session) then
			F.stop(player, session, "over")
		end
		tick(2)
		for _, m in env.S.HunterLive.monsters or {} do
			m.hum.Health = 0
		end
		local m = rig.dummy(6, 5)
		m.exposedUntil = 0
		full()
		F.gauge(session, 100)
		z()
		local from = mark()
		local t = 0
		local mr = m.model.PrimaryPart
		-- (whoever a move has carried off walks back, as anybody would, at their own pace: without this a Fighter hit the
		-- air from a hundred studs away for most of the form, in both halves. AIM's own fifteen studs, through the foe)
		local function walk(step: number): { number }
			local ch = player.Character
			local root = ch.HumanoidRootPart
			local off = env.roblox.Vector3.new(mr.Position.X - root.Position.X, 0, mr.Position.Z - root.Position.Z)
			local far = off.Magnitude
			if far < 0.5 then
				return AIM
			end
			local dir = off.Unit
			if far > 6 then
				local at = root.Position + dir * math.min(far - 5, hum.WalkSpeed * step)
				ch:PivotTo(env.roblox.CFrame.new(at)) -- (the aim turns them, as everywhere in here)
			end
			local to = root.Position + dir * 15
			return { to.X, 4, to.Z }
		end
		while t < 60 and (F.of(session) or t < 2) do
			local got = false
			local aim = walk(0.4)
			for _, slot in { "G", "R", "E", "Q", "T" } do
				if not got and (PW.playHelpers.cools[player][slot] or 0) <= env.now() and t > 1.3 then
					send(player, "skill", { slot = slot, aim = aim })
					got = true
				end
			end
			send(player, "attack", { aim = aim })
			hum.Health = hum.MaxHealth
			tick(0.4)
			t += 0.4
		end
		return dealt(from) / HEALTH * 100, t
	end
end
if want(5) then
	local a, ta = fight(false)
	local b, tb = fight(true)
	print(string.format("          the crown's form: %.0f of a hundred in %.0f s; the Arch Monarch's: %.0f in %.0f s", a, ta, b, tb))
	check(b > a * 1.6, "worth far more than a crown's", b / a)
	-- (1.9 to 2.7 until January 1, when the owner asked for more again: every class at least 2.2. An Assassin's own crown
	-- does the least of all, so theirs is the most times that: measured at 2.9)
	print(string.format("          x%.2f a second", (b / tb) / (a / ta)))
	check(b / tb > a / ta * 2.2, "well over twice as much each second", (b / tb) / (a / ta))
	check(b / tb < a / ta * (if CLASS == "assassin" then 3.3 else 2.95), "and no more than that by far", (b / tb) / (a / ta))
end

print("6. its wings strike, and hold")
if want(6) then
	lifeOf().hlArch = { open = true, seen = true }
	if F.of(session) then
		F.stop(player, session, "over")
	end
	tick(3)
	local near = rig.dummy(6, 6)
	local far = rig.dummy(6, 18, nil, true)
	local side = rig.dummy(6, 6, nil, true)
	side.model:PivotTo(env.roblox.CFrame.new(3000, 1, 3014)) -- (behind them)
	for _, m in { near, far, side } do
		m.exposedUntil = 0
		m.hum.MaxHealth, m.hum.Health = 1e8, 1e8 -- (nobody falls: with the first one down the Hunter walked on to the next, and out of reach of the one behind)
	end
	full()
	on()
	tick(0.5)
	local from = mark()
	for _ = 1, 24 do
		send(player, "attack", { aim = AIM })
		tick(0.35)
	end
	local kinds, n, round = {}, 0, 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "reign" and e.how == "cut" then
			n += 1
			kinds[e.kind] = true
			round += if e.last then 1 else 0
		end
	end
	local six = 0
	for _ in kinds do
		six += 1
	end
	check(n >= 10 and six == 6, "a wing strikes with every blow, all six in turn", n .. " blows, " .. six .. " elements")
	check(round >= 2, "the last of a string goes all the way round", round)
	check(far.hum.Health < far.hum.MaxHealth and side.hum.Health < side.hum.MaxHealth, "whoever stands behind the first is cut too, and at the end of a string whoever stands behind you", string.format("%.0f, %.0f, %s %s", far.hum.MaxHealth - far.hum.Health, side.hum.MaxHealth - side.hum.Health, tostring(far.model.PrimaryPart.Position), tostring(side.model.PrimaryPart.Position)))
	-- (what gets through: the same blow with it and without)
	local strike = env.S.HunterLive.buffs.strikePlayer
	-- (the most of eight: a Healer's shield and a Tanker's guard take the first ones whole)
	local function blow(share: number): number
		local most = 0
		for _ = 1, 8 do
			tick(1)
			hum.Health = hum.MaxHealth
			local was = hum.Health
			strike(near, player, hum.MaxHealth * share)
			most = math.max(most, was - hum.Health)
		end
		return most
	end
	local with = blow(0.3)
	F.stop(player, session, "over")
	tick(0.5)
	local without = blow(0.3)
	-- (less for a class whose form guards them as well)
	check(without > 0 and with / without < Arch.STAND.through + 0.06 and Arch.STAND.through <= 0.4, "four tenths of a blow get through at most", string.format("%.2f", with / math.max(1, without)))
	-- (and the wings shut once)
	full()
	on()
	tick(1)
	from = mark()
	for _ = 1, 60 do
		hum.Health = math.max(1, hum.MaxHealth * 0.02)
		strike(near, player, hum.MaxHealth * 3)
		if said(from, "bud") then
			break
		end
		tick(0.6)
	end
	check(said(from, "bud") ~= nil and hum.Health >= hum.MaxHealth * 0.55, "where they would have fallen the wings shut round them", hum.Health / hum.MaxHealth)
	local h0 = hum.Health
	strike(near, player, hum.MaxHealth)
	check(hum.Health >= h0, "nothing gets in while they are shut")
	tick(3)
	from = mark()
	local fell = false
	for _ = 1, 8 do
		hum.Health = math.max(1, hum.MaxHealth * 0.02)
		strike(near, player, hum.MaxHealth * 3)
		fell = fell or hum.Health <= 0
		tick(0.6)
	end
	check(said(from, "bud") == nil, "once in each form")
end

print("7. one with the weapon")
if want(7) then
	local Weapons, Gate = rig.Weapons, env.Loader.require(env.shared.Games.BitLeveling.BeneathGate)
	local FULL = { { id = "keen", lv = 5 }, { id = "infuse", param = "fire", lv = 5 }, { id = "ruin", lv = 5 }, { id = "precision", lv = 5 }, { id = "gatebreaker", lv = 5 }, { id = "momentum", lv = 5 } }
	local FIVE = table.clone(FULL)
	table.remove(FIVE)
	-- (the best other one of the class, as tests/strongest_check 3 finds it)
	local OTHER = { fighter = "aegis", tanker = "voidmoon_glaive", assassin = "night_needle", ranger = "starbind_bolas", mage = "first_word_quill", healer = "eclipse_mirror" }
	local function hold(gear: string)
		WEAPON = gear
		be()
	end
	hold(Weapons.gearId(OTHER[CLASS], 5, true, FULL))
	local a, ta = fight(true)
	check(att("ArchArm") == nil, "any other weapon stays what it is")
	F.stop(player, session, "over")
	local own = Gate.ARM[CLASS]
	hold(Weapons.gearId(own, 5, false, FIVE))
	local from = mark()
	local b, tb = fight(true)
	local n, arm, marks, odd = 0, nil, 0, 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "reign" and e.how == "giant" then
			n += 1
			arm = e.arm
		elseif e.fx == "reign" and e.how == "armHit" then
			marks += 1
			odd += if table.find(Arch.KINDS, e.kind) and type(e.at) == "table" then 0 else 1
		end
	end
	local hue = att("ArchHue")
	print(string.format("          %s: %.0f of a hundred in %.0f s; %s: %.0f in %.0f s, and %d giant ones", OTHER[CLASS], a, ta, own, b, tb, n))
	print(string.format("          x%.2f a second", (b / tb) / (a / ta)))
	check(b / tb > a / ta * 1.22 and b / tb < a / ta * 1.6, "about a third more with it than with the best other there is", (b / tb) / (a / ta))
	check(n >= 8 and arm == own, "every fourth blow calls down a giant one", n)
	check(marks >= n * 4 and marks < n * 5.5 and odd == 0, "every blow that strikes leaves the weapon's own mark, in an element's color", string.format("%d marks, %d giants, %d odd", marks, n, odd))
	check(table.find(Arch.KINDS, hue or "") ~= nil, "everybody is told which element they used last", hue)
	F.stop(player, session, "over")
	on()
	check(att("ArchHue") == nil, "a new form begins without one", att("ArchHue"))
	check(att("ArchArm") == own and PW.wings[lifeOf()] == Arch.MERGE.gear, "its name is on them for everybody to see", att("ArchArm"))
	lifeOf().gear.weapon = Weapons.gearId(OTHER[CLASS], 5, true, FULL)
	tick(0.3)
	check(att("ArchArm") == nil and PW.wings[lifeOf()] == 1, "another one taken in the middle of it: apart again")
	lifeOf().gear.weapon = Weapons.gearId(own, 5, false, FIVE)
	tick(0.3)
	check(att("ArchArm") == own, "and back")
	F.stop(player, session, "over")
	check(att("ArchArm") == nil and PW.wings[lifeOf()] == nil and PW.room(lifeOf()) == env.Loader.require(env.shared.Hunter.Scaling).ROOM.over, "and with the form it is over", att("ArchArm"))
end

print(if failed == 0 then "ALL OK" else failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
