--!nocheck
--[[
	THE GRAVECALLER: what you beat gets up and fights for you (Hunter/Graves, server/HunterLive/Risen,
	server/HunterLive/PlaysGrave, server/HunterLive/Reigns/Grave), on the live server:
	  1. the rules: how many, how strong, how long; whatever was saved comes back clean
	  2. an echo: who leaves one, for whom, and for how long
	  3. raising: that very monster, all of them at once, never more than fit
	  4. the army: it strikes, holds, takes blows, follows, is never lost, is in nobody's way
	  5. the great ones: kept for good, three at a time, back on their feet after a rest (the lineup and the
	     chance: tests/raised_keep_check)
	  6. the Vigil: candles, and nobody stays down
	  7. every move of theirs with an army and without one
	  8. what it costs a server that is full
	Run: lune run tests/necro_check [a section, or several: 3,4]
]]
local process = require("@lune/process")
local R = require("./sub_rig").new()
local env, V3, player, session, PW, Npcs = R.env, R.V3, R.player, R.session, R.PW, R.Npcs
local Loader, shared = env.Loader, env.shared
local Graves = Loader.require(shared.Hunter.Graves)
local Monsters = Loader.require(shared.Hunter.Monsters)
local P = Loader.require(shared.Hunter.Progression)
local U = PW.risen
U.roll = function() -- (whether one gets up at all is rolled: tests/raised_keep_check. Here they all do)
	return 0
end
local os = { clock = env.now } -- (the server's own clock)
local tick, foe, kill = R.tick, R.foe, R.kill
local failed = 0
local ONE = if process.args[1] and process.args[1] ~= "--" then process.args[1] else nil
local function want(n)
	return ONE == nil or string.find("," .. ONE .. ",", "," .. n .. ",", 1, true) ~= nil
end
local function check(ok, name, extra)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if not ok and extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
	return ok
end
local function raise()
	return R.S.handlers.hwRaise(player, session, {})
end
local function army()
	return U.of(player).list
end
-- `n` of them fall round the Hunter
local function fall(n, kind, o)
	local ms = {}
	for i = 1, n do
		local a = i / n * math.pi * 2
		o = o or {}
		table.insert(ms, foe(V3.new(math.cos(a) * 9, 0, math.sin(a) * 9), { kind = kind or "orc", hp = 1000, boss = o.boss, mid = o.mid, elite = o.elite }))
	end
	for _, m in ms do
		if o and o.name then
			m.model:SetAttribute("BossName", o.name)
		end
		kill(m)
	end
	tick(0.3)
	R.clear()
	return ms
end
local function told(key)
	for i = #env.serverLog.one, 1, -1 do
		local d = env.serverLog.one[i].data
		if type(d) == "table" and d[key] ~= nil then
			return d[key]
		end
	end
	return nil
end
local function dealt(from)
	local t = 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "dmg" and e.kind == "monster" then
			t += e.amount
		end
	end
	return t
end

print("1. the rules")
if want(1) then
	local ok = true
	for r = 1, 6 do
		for t = 0, 3 do
			local n = Graves.cap(r, t, t == 3)
			ok = ok and n >= 2 and n <= 12 and (r == 1 or n >= Graves.cap(r - 1, t, t == 3)) and (t == 0 or n > Graves.cap(r, t - 1, false))
		end
	end
	check(ok, "an army grows with the rank and with every upgrade, 2 to 12", Graves.cap(1) .. " " .. Graves.cap(6, 3, true))
	check(Graves.cap(6) * Graves.BODIES >= Graves.BODIES and Graves.BODIES <= 60, "a server never holds more than " .. Graves.BODIES)
	local bad = {}
	for kind, d in Monsters.DEFS do
		local dps, hp = Graves.share({ k = kind, r = d.rank }, d.rank)
		if not (dps > 0 and hp > 0) then
			table.insert(bad, kind)
		end
	end
	check(#bad == 0, "every kind has its share", table.concat(bad, ", "))
	local own = Graves.share({ k = "orc", r = 6 }, 6)
	check(Graves.share({ k = "orc", r = 3 }, 6) < own * 0.7 and Graves.share({ k = "orc", r = 6, e = true }, 6) > own * 1.2 and Graves.share({ k = "orc", r = 6, g = 2 }, 6) > own * 2.5,
		"one of a lower rank does less, an elite more, a boss far more")
	-- (what was saved: junk out, the rest as it was, twice the same)
	local dirty = { walk = 2, list = {
		{ id = 2, k = "hollow_king", r = 6, g = 2, n = "The Hollow King", s = 1.6, l = "hollow_king", kills = 31 },
		{ id = 2, k = "orc", r = 99, g = 7, n = string.rep("x", 90), s = 0 / 0, kills = -4 },
		{ k = "../../x" }, { k = 5 }, "no", { id = 4, k = "orc", n = "" }, { k = "a" }, { k = "b" }, { k = "c" }, { k = "d" },
	} }
	local c = Graves.clean(dirty)
	local again = Graves.clean(c)
	check(#c.list == 7 and c.line[1] == 2 and #c.line == 1 and c.list[1].n == "The Hollow King" and c.list[1].kills == 31 and c.list[2].id ~= 2 and c.list[2].r == 6 and #c.list[2].n <= 40 and c.list[2].s == 1,
		"a save with rubbish in it comes back clean", #c.list)
	local function flat(v)
		local out = {}
		for _, e in v.list do
			table.insert(out, table.concat({ e.id, e.k, e.r, tostring(e.g), e.n, e.s, tostring(e.l), e.kills }, "|"))
		end
		return table.concat(out, "\n") .. table.concat(v.line, ",")
	end
	check(flat(c) == flat(again), "and cleaned twice it is the same")
	local st = P.newState()
	st.graves = dirty
	local s = P.clean(st)
	check(s.graves and #s.graves.list == 7 and P.clean(P.newState()).graves == nil and P.clean({ graves = 7 }).graves == nil, "it is saved with the Hunter's record, and cleaned with it")
	check(#Graves.clean({ list = {}, walk = 3 }).list == 0 and #Graves.clean({ list = {}, walk = 3 }).line == 0, "nobody can walk with you who isn't kept")
	-- a save is plain data: nothing in it a data store would choke on
	local plain = true
	for _, e in s.graves.list do
		for k, v in e do
			plain = plain and type(k) == "string" and (type(v) == "string" or type(v) == "number" or type(v) == "boolean")
		end
	end
	check(plain, "and it is plain data")
end

print("2. an echo")
if want(2) then
	R.be("emberwright", 0, 6)
	fall(2)
	check(U.of(player) == nil and not raise().ok, "nobody else leaves a trace for any other Hunter")
	R.be("gravecaller", 0, 6)
	fall(1)
	local st = U.of(player)
	check(st and #st.echoes == 1 and st.echoes[1].e.k == "orc", "one falls beside a Gravecaller: its echo stands there", st and #st.echoes)
	local e = told("echo")
	check(e and #e.at == 3 and e.left == Graves.WAIT[1], "and they are told where, and how long", e and e.left)
	tick(Graves.WAIT[1] + 0.5)
	check(#st.echoes == 0 and not raise().ok, "after that it is gone")
	local far = foe(V3.new(Graves.NEAR + 30, 0, 0), { hp = 100 })
	kill(far)
	tick(0.3)
	check(#st.echoes == 0, "one that fell far away leaves none")
	R.clear()
	for _, why in { "summoned", "npcHunter", "rival", "watcher", "only" } do
		local m = foe(V3.new(0, 0, -8), { hp = 100 })
		m[why] = if why == "only" then function() return true end else true
		m.endless = true
		m.hum.Health = 0
		U.fell(m)
		m.only = nil
	end
	check(#st.echoes == 0, "nor does anything that was called up, or that is a Hunter", #st.echoes)
	R.clear()
	-- (one another Hunter finished: it lies there all the same)
	local m = foe(V3.new(0, 0, -8), { hp = 100 })
	m.hum.Health = 0
	tick(0.4)
	check(#st.echoes == 1, "whoever put it down, it can be raised")
	-- (in another room it isn't theirs)
	R.clear()
	st.echoes = {}
	local o = foe(V3.new(0, 0, -8), { hp = 100 })
	o.dungeon = 991
	o.hum.Health = 0
	tick(0.4)
	check(#st.echoes == 0, "in another Gate it isn't")
	R.clear()
	fall(Graves.ECHOES + 4)
	check(#st.echoes == Graves.ECHOES, "never more than " .. Graves.ECHOES .. " at once", #st.echoes)
end

print("3. raising")
if want(3) then
	R.be("gravecaller", 0, 6)
	fall(3, "orc")
	local from = #env.serverLog.all + 1
	local res = raise()
	local list = army()
	check(res.ok and res.n == 3 and #list == 3, "one press, and all three stand", res.n)
	tick(0.4)
	local same, dyed, group, shown = true, true, true, true
	for _, r in list do
		same = same and r.model:GetAttribute("Kind") == "orc" and r.kind == "orc"
		dyed = dyed and r.model:GetAttribute("MonsterTint") == "risen" and r.model:GetAttribute("RisenBy") == player.UserId
		shown = shown and r.model.Parent == Npcs.folder and table.find(Npcs.monsters, r) == nil
		for _, d in r.model:GetDescendants() do
			if d:IsA("BasePart") and d.CollisionGroup ~= "Raised" then
				group = false
			end
		end
	end
	check(same, "the very monster that fell")
	check(dyed, "in the color of the grave, and it says whose it is")
	check(shown, "among the city's bodies, but none of its foes")
	check(group, "and it is never in a Hunter's way")
	local said = 0
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "risen" and e.what == "raise" then
			said += 1
			check(#e.to == 3, "one move for all of them, drawn once", #e.to)
		end
	end
	check(said == 1, "everybody sees it once", said)
	-- (full: a better one takes the weakest one's place, and one no better mends)
	fall(6, "orc")
	raise()
	tick(0.4)
	local cap = Graves.cap(6, 0, false)
	check(#army() == cap, "never more than fit", #army() .. "/" .. cap)
	army()[1].hum.Health = 10
	fall(1, "orc")
	raise()
	check(#army() == cap and army()[1].hum.Health > 100, "one too many mends the one that needs it most", army()[1].hum.Health)
	fall(1, "grave_knight", { elite = true })
	raise()
	local best = false
	for _, r in army() do
		best = best or (r.kind == "grave_knight" and r.e.e == true)
	end
	check(#army() == cap and best, "a stronger one takes the weakest one's place")
	-- another class now: theirs are gone, and nothing breaks
	R.be("emberwright", 0, 6)
	tick(1)
	check(U.of(player) == nil, "whoever stops being a Gravecaller keeps nobody")
end

print("4. the army")
if want(4) then
	R.be("gravecaller", 0, 6)
	fall(4)
	raise()
	tick(1.5)
	local m = foe(V3.new(0, 0, -22), { kind = "orc", dmg = 300 })
	local from = #env.serverLog.all + 1
	local hp0 = {}
	for i, r in army() do
		hp0[i] = r.hum.Health
	end
	tick(8)
	local mine = dealt(from)
	check(mine > 0 and mine > U.of(player).power * 0.5, "they go and strike by themselves", mine)
	local pv = Npcs.provoked and Npcs.provoked[m]
	check(pv and pv.responder and pv.responder.risen, "whoever they strike turns to them")
	local hurt = false
	for i, r in army() do
		hurt = hurt or r.hum.Health < hp0[i]
	end
	check(hurt, "and it hurts them, not you")
	check(R.hum.Health > R.hum.MaxHealth * 0.9, "you stand there whole", R.hum.Health / R.hum.MaxHealth)
	-- what you strike, they strike
	local b = foe(V3.new(26, 0, -16), { kind = "orc" })
	local c = foe(V3.new(-26, 0, -16), { kind = "orc" })
	tick(0.5)
	PW.playHelpers.hurt(c, 10, R.rig.life)
	U.order(player, c, 6)
	tick(1)
	local on = 0
	for _, r in army() do
		on += if r.target == c then 1 else 0
	end
	check(on == #army(), "pointed at one, all of them go for it", on .. "/" .. #army())
	local _ = b
	R.clear()
	-- a blow meant for you: some of it lands on whoever stands beside you
	tick(4)
	local P2 = PW.plays
	local r1 = army()[1]
	r1.model:PivotTo(R.CF.new(R.root.Position + V3.new(4, 0, 0)))
	local was = r1.hum.Health
	local x = foe(V3.new(3, 0, -5))
	local got = P2.struck(player, x, 1000)
	check(math.abs(got - 1000 * (1 - Graves.WALL)) < 1, "part of a blow meant for you goes to one of yours", got)
	local lost = 0
	for _, r in army() do
		lost += r.hum.MaxHealth - r.hum.Health
	end
	check(lost > 0 and r1.hum.Health <= was, "and it feels it", lost)
	R.clear()
	-- where you go, they go
	tick(1)
	local there = R.HOME + V3.new(0, 0, 220)
	player.Character:PivotTo(R.CF.new(there))
	tick(1.5)
	local near, all = 0, 0
	for _, r in army() do
		all += 1
		local p = U.posOf(r)
		near += if p and (p - there).Magnitude < 30 then 1 else 0
	end
	-- (in the streets with nobody to fight they may be under the ground: a foe brings them up)
	foe(V3.new(0, 0, 200))
	tick(2)
	near = 0
	for _, r in army() do
		local p = U.posOf(r)
		near += if p and (p - there).Magnitude < 45 then 1 else 0
	end
	check(near == all and all > 0, "two hundred studs off, all of them are there", near .. "/" .. all)
	R.clear()
	player.Character:PivotTo(R.CF.new(R.HOME))
	-- nothing to fight in the streets: they go down, and cost nothing
	tick(14)
	local bodies = 0
	for _, r in army() do
		bodies += if r.body then 1 else 0
	end
	check(bodies == 0 and #army() == all, "in the streets they wait under the ground", bodies)
	local f = foe(V3.new(0, 0, -30))
	tick(1)
	bodies = 0
	for _, r in army() do
		bodies += if r.body then 1 else 0
	end
	check(bodies == all, "and come up when there is a fight", bodies .. "/" .. all)
	-- one that can't get there (it runs against a wall) comes up beside its foe
	local moveTo = env.METHODS.MoveTo
	env.METHODS.MoveTo = function() end
	local moved = U.count.moved
	for _, r in army() do
		r.hum:SetAttribute("Goal", nil)
	end
	tick(6)
	env.METHODS.MoveTo = moveTo
	check(U.count.moved > moved, "stuck against something, they come up on the other side", U.count.moved - moved)
	local _ = f
	-- through a door: another room, the same army
	R.clear()
	local w = PW.playHelpers.walking[player]
	w.dungeon = 4242
	tick(0.4)
	bodies = 0
	for _, r in army() do
		bodies += if r.body then 1 else 0
	end
	check(bodies == 0, "at a Gate's door they go down")
	tick(2)
	bodies = 0
	for _, r in army() do
		bodies += if r.body and r.dungeon == 4242 then 1 else 0
	end
	check(bodies == all, "and stand behind you in there", bodies .. "/" .. all)
	tick(12)
	bodies = 0
	for _, r in army() do
		bodies += if r.body then 1 else 0
	end
	check(bodies == all, "in a Gate they stay up all the time", bodies .. "/" .. all)
	w.dungeon = nil
	tick(1)
	-- one that hasn't noticed anybody is theirs when it is near, and left alone when it is far
	R.clear()
	local s = foe(V3.new(0, 0, -76))
	s.unaware = true
	tick(0.6) -- (it walks about: a moment later it may be near)
	local at = false
	for _, r in army() do
		at = at or r.target == s
	end
	check(not at, "nobody wakes one that is far off")
	-- it falls: gone, its bones apart, its body kept for the next
	local r2 = army()[1]
	local n0 = #army()
	tick(1)
	local reused = U.count.reused
	U.struck(r2, 1e9)
	check(#army() == n0 - 1 and r2.body == nil, "a blow too many, and it goes to pieces")
	R.clear()
	fall(1)
	raise()
	check(U.count.reused > reused, "the next of its kind gets its body")
	R.hum.Health = 0
	tick(1)
	check(pcall(tick, 1), "its Hunter falls: nothing breaks")
	R.hum.Health = R.hum.MaxHealth
end

print("5. the great ones")
if want(5) then
	R.be("gravecaller", 0, 6)
	local rec = session.profile.Data.hlProg
	rec.graves = nil
	fall(1, "hollow_king", { boss = true, name = "Old Marrow" })
	local st = U.of(player)
	check(st.echoes[1] and st.echoes[1].e.g == 2 and st.echoes[1].till - os.clock() > Graves.WAIT[1], "a boss leaves an echo too, and it stands longer")
	raise()
	tick(1)
	local _, great = U.standing(st)
	check(great and great.e.n == "Old Marrow" and great.model:GetAttribute("Great") == "Old Marrow" and not great.model:GetAttribute("Boss"), "it stands up with its own name, and nobody takes it for the boss")
	local rec2 = session.profile.Data.hlProg
	check(rec2.graves and #rec2.graves.list == 1 and rec2.graves.line[1] == rec2.graves.list[1].id, "and it is kept at once")
	check(great.size <= Graves.TALL + 0.01, "no taller than a street can take", great.size)
	-- another: both walk (they used to throw each other out)
	fall(1, "lich", { mid = true, name = "The Clerk" })
	raise()
	tick(1)
	local _, g2, n = U.standing(st)
	check(n == 2 and #rec2.graves.list == 2 and #rec2.graves.line == 2, "a second great one stands beside the first, both kept", n)
	local hud = told("risen")
	check(g2 and hud and hud.great and hud.great.more == 1, "the line on screen names one and says how many more", hud and hud.great and hud.great.more)
	-- (the window)
	local v = R.S.handlers.hwRisen(player, session, {})
	check(v.ok and #v.graves.list == 2 and v.graves.slots == Graves.SLOTS[0] and v.graves.list[2].up and v.graves.line[1] == v.graves.list[1].id and v.graves.list[1].name == "Old Marrow" and v.graves.places == 6 and v.graves.greats == 3, "the window shows both, and six places without any upgrade")
	local c = R.S.handlers.hwRisen(player, session, { op = "out", id = rec2.graves.list[2].id })
	tick(1)
	local _, g3, n3 = U.standing(st)
	check(c.ok and n3 == 1 and g3.e.n == "Old Marrow", "taken out: the other one stays", g3 and g3.e.n)
	-- it falls: it rests, and is back
	g3.hum.Health = 50
	U.struck(g3, 1e6)
	tick(1)
	check(g3.body == nil and g3.fallen and #rec2.graves.list == 2, "it falls: it rests, and is never lost")
	foe(V3.new(0, 0, -30))
	tick(Graves.REST + 1)
	local _, g4 = U.standing(st)
	check(g4 and g4.body ~= nil and g4.hum.Health > g4.hum.MaxHealth * 0.5, "and stands up again by itself")
	R.clear()
	-- every place taken: it walks with you all the same, and stays for good once one has made way
	local many = rec2.graves.list
	for id = 3, Graves.SLOTS[0] do
		table.insert(many, { id = id, k = "orc", r = 4, n = "Orc " .. id, s = 1, kills = 0 })
	end
	fall(1, "bone_drake", { boss = true, name = "Fourth" })
	raise()
	tick(0.5)
	local _, g5 = U.standing(st)
	local v2 = R.S.handlers.hwRisen(player, session, {})
	check(#many == Graves.SLOTS[0] and U.fresh(st) and g5.e.n == "Fourth" and v2.graves.now[1].name == "Fourth", "no room: it walks with you all the same, and the window says so", #many)
	local no = R.S.handlers.hwRisen(player, session, { op = "keep", id = v2.graves.now[1].raised })
	local go_ = R.S.handlers.hwRisen(player, session, { op = "free", id = 3 })
	local sw = R.S.handlers.hwRisen(player, session, { op = "keep", id = v2.graves.now[1].raised })
	tick(1)
	local g6 = false
	for _, r in army() do
		g6 = g6 or (r.e.n == "Fourth" and r.body ~= nil)
	end
	check(not no.ok and go_.ok and sw.ok and #many == Graves.SLOTS[0] and many[#many].n == "Fourth" and g6 and not U.fresh(st), "let one go, and it stays for good", many[#many].n)
	for _, op in { { op = "in", id = 88 }, { op = "free" }, { op = "keep", id = 1 }, { op = {}, id = {} }, "x" } do
		local r = R.S.handlers.hwRisen(player, session, op)
		check(r.ok == false and type(r.error) == "string", "a wrong ask changes nothing")
	end
	local fr = R.S.handlers.hwRisen(player, session, { op = "out", id = rec2.graves.list[1].id })
	R.S.handlers.hwRisen(player, session, { op = "out", id = many[#many].id })
	tick(1)
	local _, g7 = U.standing(st)
	check(fr.ok and g7 == nil and #many == Graves.SLOTS[0], "nobody comes along when you say so")
	-- the same one again is the one you know
	rec2.graves.list[1].kills = 90
	fall(1, "hollow_king", { boss = true, name = "Old Marrow" })
	raise()
	tick(0.5)
	local _, g8 = U.standing(st)
	check(#rec2.graves.list == Graves.SLOTS[0] and g8.e == rec2.graves.list[1] and g8.e.kills == 90, "met again, it is the one you know")
	-- saved and loaded: the same ones, the same one walking
	R.S.handlers.hwRisen(player, session, { op = "in", id = rec2.graves.list[1].id })
	local json = require("@lune/serde")
	local saved = json.decode("json", json.encode("json", rec2.graves))
	R.be("gravecaller", 0, 6)
	local rec3 = session.profile.Data.hlProg
	rec3.graves = saved
	session.profile.Data.hlProg = P.clean(rec3)
	tick(2)
	foe(V3.new(0, 0, -20))
	tick(1.5)
	local _, g9 = U.standing(U.of(player))
	check(#session.profile.Data.hlProg.graves.list == Graves.SLOTS[0] and g9 and g9.e.n == "Old Marrow" and g9.body ~= nil, "saved and loaded, it stands behind you again", g9 and g9.e.n)
	-- SIX CALLED, SIX COME: three of them great ones
	R.clear()
	local six = {}
	for i, k in { "orc", "grave_knight", "goblin", "hollow_king", "lich", "bone_drake" } do
		table.insert(six, { id = i, k = k, r = 6, n = "Six " .. i, s = 1.4, g = if i > 3 then (if i == 5 then 1 else 2) else nil, kills = 0 })
	end
	R.be("gravecaller", 3, 6)
	session.profile.Data.hlProg.graves = Graves.clean({ list = six, line = { 1, 2, 3, 4, 5, 6 } })
	PW.playHelpers.walking[player].dungeon = 4242
	tick(4)
	local function up6()
		local k, great = 0, 0
		for _, r in army() do
			k += if r.body then 1 else 0
			great += if r.body and r.e.g then 1 else 0
		end
		return k, great
	end
	local k6, great6 = up6()
	check(k6 == 6 and great6 == 3, "six in the lineup: all six stand, three of them great ones", k6 .. ", " .. great6)
	local from, m6 = #env.serverLog.all + 1, foe(V3.new(0, 0, -24), { kind = "orc" })
	m6.dungeon = 4242
	local hits = {}
	for _, r in army() do
		hits[r] = r.model:GetAttribute("Attacking") or 0
	end
	tick(14)
	local struck, lazy = 0, ""
	for r, was in hits do
		local n = r.model and (r.model:GetAttribute("Attacking") or 0) - was or 0
		struck += if n > 0 then 1 else 0
		lazy ..= if n > 0 then "" else string.format(" %s (%.0f studs off, %s)", r.kind, r.model and (U.posOf(r) - m6.model.PrimaryPart.Position).Magnitude or -1, tostring(r.moving ~= nil))
	end
	check(struck == 6 and dealt(from) > 0, "and every one of them fights", struck .. lazy)
	-- a fourth raised just now: three great ones stay the most; the weakest chosen one rests, and you are told
	m6.hum.Health = 0
	R.clear()
	local b4 = foe(V3.new(0, 0, -12), { kind = "stone_giant", hp = 1000, boss = true })
	b4.dungeon = 4242
	b4.model:SetAttribute("BossName", "Old Cairn")
	kill(b4)
	tick(0.3)
	raise()
	local said = told("raised")
	tick(1.5)
	k6, great6 = up6()
	local v6 = R.S.handlers.hwRisen(player, session, {}).graves
	local rests = nil
	for _, x in v6.list do
		rests = if x.waits then x.name else rests
	end
	check(great6 == 3 and k6 == 6 and said and said.great == "Old Cairn" and said.rests == rests and rests ~= nil and #v6.line == 6, "a fourth great one: the weakest rests for it, and it is said", tostring(rests))
	PW.playHelpers.walking[player].dungeon = nil
	tick(1)
	PW.playHelpers.walking[player].dungeon = 4243
	tick(4)
	k6, great6 = up6()
	check(k6 == 6 and not U.list(player)[1].e.waits and #U.of(player).guests == 0, "and out of that Gate the chosen six are back", k6)
	PW.playHelpers.walking[player].dungeon = nil
	-- it gets better with what it beats
	local e9 = g9.e
	local dps0 = Graves.share(e9, 6)
	e9.kills = 400
	check(Graves.grade(400) == 3 and Graves.share(e9, 6) > dps0 and Graves.share(e9, 6) < dps0 * 1.2, "what it beats makes it better, a little")
	R.clear()
end

print("6. the Vigil")
if want(6) then
	R.be("gravecaller", 1, 6)
	local st = PW.reigns.of(player)
	check(st and st.id == "grave" and st.tier == 1, "S+ wakes it", st and st.id)
	fall(2)
	check(st.n == 2, "each fall lights a candle", st.n)
	R.be("gravecaller", 2, 6)
	st = PW.reigns.of(player)
	fall(5)
	raise()
	tick(1)
	local m = foe(V3.new(0, 0, -9))
	tick(0.3)
	local from = #env.serverLog.all + 1
	local life = R.rig.life
	local w = PW.playHelpers.walking[player]
	st.n = 3
	w.blowId, w.blowEnd = (w.blowId or 0) + 1, "heavy"
	PW.plays.onHurt(player, m, 10000, true)
	tick(0.6)
	local n = 0
	for i = from, #env.serverLog.all do
		n += if env.serverLog.all[i].fx == "reign" and env.serverLog.all[i].ev == "blown" then 1 else 0
	end
	check(st.n == 0 and n == 1, "a heavy string's end blows them out", st.n)
	check(dealt(from) > 10000 * 0.17 * 3 * 0.8, "and each is a blow from one of yours", dealt(from))
	-- while two burn nobody stays down
	st.n, st.lastAt = 3, os.clock()
	local r1 = army()[1]
	local n0 = #army()
	U.struck(r1, 1e9)
	check(#army() == n0 and r1.fallen, "two candles: whoever falls is only down")
	tick(3.6)
	check(r1.body ~= nil and not r1.fallen, "and up again in three seconds")
	st.n = 0
	U.struck(r1, 1e9)
	check(#army() == n0 - 1, "with none, it is gone")
	st.n, st.lastAt = 4, os.clock()
	R.clear()
	tick(11)
	check(st.n < 4, "ten quiet seconds: the first one goes out", st.n)
	local _ = life
	R.be("gravecaller", 3, 6)
	st = PW.reigns.of(player)
	check(st.rule.max[3] == 8, "the crown has eight")
	fall(12)
	raise()
	tick(0.5)
	check(#army() == Graves.cap(6, 3, true) and #army() == Graves.cap(6, 3, false) + 2, "and two more places", #army())
	R.clear()
end

print("7. the moves")
if want(7) then
	local bad, quiet = {}, {}
	local n = 0
	for _, with in { true, false } do
		R.be("gravecaller", 3, 6)
		for _, ab in R.A.list do
			local mine = ab.subclass == "gravecaller" or string.find(ab.play or "", "^reign_grave") ~= nil
			if mine and not ab.inForm then
				n += 1
				R.clear()
				if with and #U.list(player) < 6 then
					fall(12)
					raise()
					tick(0.6)
				elseif not with then
					for i = #army(), 1, -1 do
						U.struck(army()[i], 1e12)
					end
					local reign = PW.reigns.of(player)
					if reign then
						reign.n = 0
					end
				end
				player.Character:PivotTo(R.CF.new(R.HOME))
				foe(V3.new(0, 0, -10))
				foe(V3.new(4, 0, -13), { kind = "goblin" })
				foe(V3.new(-5, 0, -11), { kind = "ghoul" })
				tick(0.2)
				local from, warned = #env.serverLog.all + 1, #(env.serverLog.warns or {})
				local ok, err = pcall(function()
					R.press(ab.slot, ab.id)
					for k = 1, 10 do
						tick(0.5)
						R.hum.Health = R.hum.MaxHealth
						if k % 3 == 0 and PW.plays.waiting(player, ab.slot) then
							env.serverLog.onServer(player, "skill", { slot = ab.slot, aim = { 3000, 4, 2990 } })
						end
					end
				end)
				if not ok or #(env.serverLog.warns or {}) > warned then
					table.insert(bad, ab.id .. ": " .. tostring(err or env.serverLog.warns[#env.serverLog.warns]))
				end
				local seen = false
				for i = from, #env.serverLog.all do
					seen = seen or env.serverLog.all[i].ability == ab.id
				end
				if not seen then
					table.insert(quiet, ab.id)
				end
			end
		end
	end
	check(n >= 60 and #bad == 0, n / 2 .. " moves, with an army and alone: none breaks", table.concat(bad, "; "))
	check(#quiet == 0, "and none goes unseen", table.concat(quiet, ", "))
	-- trade places: you stand where it stood
	R.be("gravecaller", 0, 6)
	fall(1)
	raise()
	tick(1)
	local r = army()[1]
	foe(V3.new(0, 0, -40))
	r.model:PivotTo(R.CF.new(R.HOME + V3.new(0, 0, -20)))
	R.press("E", "sc_gravecaller_trade_places", R.HOME + V3.new(0, 0, -20))
	tick(0.2)
	check((R.root.Position - (R.HOME + V3.new(0, 0, -20))).Magnitude < 7 and (U.posOf(r) - R.HOME).Magnitude < 9, "trade places: you there, it here",
		tostring(R.root.Position) .. " / " .. tostring(U.posOf(r)))
	-- the drink: they lose a little, you gain
	tick(2)
	R.hum.Health = R.hum.MaxHealth * 0.3
	R.press("T", "sc_gravecaller_last_breath")
	tick(0.5)
	check(R.hum.Health > R.hum.MaxHealth * 0.36, "the drink mends you", R.hum.Health / R.hum.MaxHealth)
	-- one bursts, and its bones come back
	local r2 = army()[1]
	R.press("R", "sc_gravecaller_burst_bones", R.HOME + V3.new(0, 0, -30))
	tick(0.8)
	check(r2.body == nil and #army() == 1, "one bursts")
	tick(5)
	check(r2.body ~= nil, "and crawls back together")
	R.clear()
end

print("8. what it costs")
if want(8) then
	R.be("gravecaller", 3, 6)
	fall(12, "grave_knight")
	raise()
	fall(1, "hollow_king", { boss = true, name = "Heavy" })
	raise()
	tick(1)
	for i = 1, 10 do
		foe(V3.new(i * 5 - 25, 0, -20), { kind = "orc" })
	end
	tick(1)
	local n = 0
	for _, r in army() do
		n += if r.body then 1 else 0
	end
	local t0 = os.clock
	local clock = t0()
	local real = require("@lune/datetime")
	-- (ten times twenty of them, and the quickest twenty: other programs on the same computer only ever add. On a very
	-- busy one it is tried up to fifty times)
	local ms, k = math.huge, 0
	for i = 1, 50 do
		if i > 10 and ms < 6 then
			break
		end
		local a = real.now().unixTimestampMillis
		for _ = 1, 20 do
			k += 1
			U.step(clock + k * 0.26)
		end
		ms = math.min(ms, (real.now().unixTimestampMillis - a) / 20)
	end
	check(n >= 10 and ms < 6, string.format("%d bodies among 10 foes: one look at them takes %.2f ms here, four times a second", n, ms), ms)
	check(U.room() >= Graves.LEAST and U.room() <= Graves.BODIES, "and a server full of Gravecallers shares " .. Graves.BODIES)
	local built = U.count.built
	for _ = 1, 3 do
		for i = #army(), 1, -1 do
			if not army()[i].e.g then
				U.struck(army()[i], 1e12)
				tick(0.1)
			end
		end
		PW.reigns.of(player).n = 0
		fall(8, "grave_knight")
		raise()
	end
	check(U.count.built - built <= 10, "bodies are used again", U.count.built - built)
	R.clear()
end

print(if failed == 0 then "necro_check: all held" else "necro_check: " .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
