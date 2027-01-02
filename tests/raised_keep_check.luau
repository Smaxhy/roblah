--!nocheck
--[[
	WHO A GRAVECALLER KEEPS (Hunter/Graves, server/HunterLive/Risen, Hunter/Progression), on the live server:
	  1. saved and loaded: an old save with one that walked along, a new one there and back, junk, too many
	  2. the lineup: in, out, one for another, full, half of them great ones at most, FILL, its places by rank, never somebody who isn't kept
	  3. the chance: less for stronger ones, least for bosses, what is shown is what is rolled, a failed try
	     helps the next and a good one uses that up, a great one can be tried twice
	  4. the MP: by number and strength, half out of a fight, empty: the weakest first and one at a time, and
	     back again when there is some
	  5. called and sent back, in a Gate's fight and in the street; what the client can ask for
	  6. one that comes along out of a card (Games/BitLeveling/MonarchTales)
	Run: lune run tests/raised_keep_check
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local R = require("./sub_rig").new()
local env, V3, player, session, PW = R.env, R.V3, R.player, R.session, R.PW
local Loader, shared = env.Loader, env.shared
local Graves = Loader.require(shared.Hunter.Graves)
local P = Loader.require(shared.Hunter.Progression)
local U = PW.risen
local tick, foe, kill = R.tick, R.foe, R.kill
local failed = 0
local function check(ok, name, extra)
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if extra ~= nil then " (" .. tostring(extra) .. ")" else ""))
	if not ok then
		failed += 1
	end
	return ok
end
local function ask(o)
	return R.S.handlers.hwRisen(player, session, o)
end
local function raise()
	return R.S.handlers.hwRaise(player, session, {})
end
local function rec()
	return session.profile.Data.hlProg
end
local function there(v)
	return serde.decode("json", serde.encode("json", v))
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
local function fall(n, kind, o)
	o = o or {}
	local ms = {}
	for i = 1, n do
		local a = i / n * math.pi * 2
		table.insert(ms, foe(V3.new(math.cos(a) * 9, 0, math.sin(a) * 9), { kind = kind or "orc", hp = 1000, rank = o.rank, boss = o.boss, mid = o.mid, elite = o.elite }))
	end
	for _, m in ms do
		if o.name then
			m.model:SetAttribute("BossName", o.name)
		end
		kill(m)
	end
	tick(0.3)
	R.clear()
end
local function standing()
	local n = 0
	for _, r in U.of(player).list do
		n += if r.body then 1 else 0
	end
	return n
end
local function one(id, r, o)
	o = o or {}
	return { id = id, k = o.k or "orc", r = r, n = o.n or ("Orc " .. id), s = 1, g = o.g, e = o.e, kills = o.kills or 0 }
end

print("1. saved and loaded")
do
	local old = Graves.clean({ list = { { id = 4, k = "hollow_king", r = 5, g = 2, n = "Old Marrow", s = 2, kills = 33 }, { id = 7, k = "lich", r = 4, g = 1, n = "The Clerk", s = 1.4, kills = 0 } }, walk = 7 })
	check(#old.list == 2 and #old.line == 1 and old.line[1] == 7 and old.list[1].kills == 33, "an old save: everybody is there, and the one that walked along is the lineup")
	local none = Graves.clean({ list = { { id = 4, k = "lich", r = 5, g = 2, n = "A", s = 2 } } })
	check(#none.list == 1 and #none.line == 0, "an old save with nobody walking: an empty lineup")
	local k = Graves.clean({ list = { one(1, 4), one(2, 5, { g = 2 }), one(3, 3, { e = true, kills = 61 }) }, line = { 3, 2 }, luck = { 2, 1 }, away = true })
	local back = Graves.clean(there(k))
	check(serde.encode("json", back) == serde.encode("json", k), "a new one: the same after a save and a load")
	local many, line = {}, {}
	for i = 1, 60 do
		table.insert(many, one(i, 4))
		table.insert(line, i)
	end
	local big = Graves.clean({ list = many, line = line })
	check(#big.list == Graves.SLOTS[3] and #big.line == Graves.MOST, "never more than fit", #big.list .. ", " .. #big.line)
	local junk = true
	for _, x in { 5, "x", {}, { list = "x", line = 4, luck = "no" }, { list = { 1, "a", {}, { k = 4 }, { k = "../x" }, { k = "orc", id = "q", r = 1e9, s = 0 / 0, n = 5, kills = -4 } }, line = { 99, "a", {} }, luck = { 1e9, -3 } } } do
		local ok, c = pcall(Graves.clean, x)
		junk = junk and ok and #c.line <= 1 and c.luck[1] <= Graves.LUCKY and c.luck[2] >= 0
		for _, e in if ok then c.list else {} do
			junk = junk and e.r <= 6 and e.r >= 1 and e.s == e.s and e.kills >= 0
		end
	end
	check(junk, "junk comes back clean")
	local twice = Graves.clean({ list = { one(3, 4), one(3, 5) }, line = { 3, 3 } })
	check(twice.list[1].id ~= twice.list[2].id and #twice.line == 1, "two with one number: each gets its own")
	-- on the server: kept, left, back
	R.be("gravecaller", 0, 6)
	U.roll = function()
		return 0
	end
	rec().graves = nil
	fall(1, "orc", { rank = 4 })
	raise()
	tick(1)
	local v = ask({}).graves
	check(#v.list == 0 and #v.now == 1, "an ordinary one is with you for now")
	local kp = ask({ op = "keep", id = v.now[1].raised })
	check(kp.ok and #kp.graves.list == 1 and #kp.graves.now == 0 and #rec().graves.line == 1, "KEEP: it's yours, and in the lineup")
	local saved = there(rec())
	R.be("gravecaller", 0, 6)
	session.profile.Data.hlProg = P.clean(saved)
	tick(2)
	foe(V3.new(0, 0, -20))
	tick(2)
	check(#rec().graves.list == 1 and standing() == 1, "you leave and come back: it stands beside you again", standing())
	R.clear()
end

print("2. the lineup")
do
	local k = Graves.clean({ list = { one(1, 4), one(2, 4), one(3, 4), one(4, 4), one(5, 5, { g = 1 }), one(6, 5, { g = 2 }) } })
	check(Graves.put(k, 1, 3) and Graves.put(k, 5, 3) and Graves.put(k, 2, 3) and #k.line == 3, "three places, three in them")
	local ok, why = Graves.put(k, 3, 3)
	check(not ok and why == "Your lineup is full.", "full: nobody is thrown out without being asked", why)
	check(Graves.put(k, 3, 3, 1) and table.find(k.line, 3) and not table.find(k.line, 1) and #k.line == 3, "one for another: in the same place")
	ok, why = Graves.put(k, 6, 3)
	check(not ok and why == "Only 1 guardian or boss fits in your lineup." and table.find(k.line, 5) and #k.line == 3, "three places: a second great one is told why not, and the first one stays", why)
	check(not Graves.put(k, 6, 3, 3) and table.find(k.line, 3), "nor in an ordinary one's place")
	check(Graves.put(k, 6, 3, 5) and table.find(k.line, 6) and not table.find(k.line, 5), "in the first one's place: when you say so")
	check(#k.line == 3 and not Graves.put(k, 6, 3) and not Graves.put(k, 77, 3) and not Graves.put(k, 4, 3, 77) and #k.line == 3, "twice, nobody, for nobody: nothing changes")
	check(Graves.take(k, 3) and not Graves.take(k, 3) and #k.line == 2, "out, once")
	-- the places: by rank, whatever upgrade was bought; a Monarch has all six
	local by = {}
	for rank = 1, 6 do
		table.insert(by, Graves.places(rank))
		check(Graves.opens(Graves.places(rank)) <= rank, "rank " .. rank .. " really has the places the window names")
	end
	check(table.concat(by, ",") == "3,3,4,4,5,6" and Graves.places(2, true) == 6 and Graves.greats(6) == 3, "3, 4, 5 and from S-rank 6; a Monarch 6", table.concat(by, ","))
	for _, c in { { 6, 0, 6 }, { 6, 1, 6 }, { 6, 3, 6 }, { 5, 0, 5 }, { 5, 2, 5 }, { 4, 0, 4 }, { 2, 0, 3 } } do
		R.be("gravecaller", c[2], c[1])
		local v = ask({}).graves
		check(v.places == c[3] and v.greats == math.max(1, c[3] // 2), string.format("on the server: rank %d, upgrade %d", c[1], c[2]), v.places .. " places, " .. v.greats .. " great ones")
	end
	-- a Monarch by the mod menu (the path, whatever was charted), and a rank from it that the body doesn't say yet
	R.be("gravecaller", 3, 6)
	player.Character:SetAttribute("Rank", 1)
	check(ask({}).graves.places == 6, "a rank just given counts at once, not when the body says it")
	player.Character:SetAttribute("Rank", 6)
	R.be("emberwright", 3, 6)
	R.rig.life.flags.crownPath = "gravecaller"
	local mo = ask({})
	check(mo.ok and mo.graves.places == 6, "a Monarch who only took this path has six", mo.graves and mo.graves.places)
	R.rig.life.flags.crownPath = nil
	-- six presses, as the window sends them; then FILL
	R.be("gravecaller", 0, 6)
	local list = {}
	for i = 1, 9 do
		table.insert(list, one(i, if i == 9 then 2 else 6, { g = if i >= 4 and i <= 7 then (if i == 4 then 1 else 2) else nil }))
	end
	rec().graves = Graves.clean({ list = list })
	local all = true
	for i = 1, 6 do
		all = ask({ op = "in", id = i }).ok and all
	end
	check(all and #rec().graves.line == 6, "one after another: all six go in", table.concat(rec().graves.line, ","))
	local no7 = ask({ op = "in", id = 7 })
	check(not no7.ok and no7.error == "Only 3 guardians or bosses fit in your lineup." and #no7.graves.line == 6, "a fourth great one: why not", no7.error)
	local nf = ask({ op = "fill" })
	check(not nf.ok and nf.error == "Your lineup is full.", "FILL, full: why not", nf.error)
	ask({ op = "out", id = 1 })
	ask({ op = "out", id = 4 })
	local fl = ask({ op = "fill" })
	check(fl.ok and table.concat(fl.graves.line, ",") == "2,3,5,6,7,1", "FILL: the strongest that fit, nobody thrown out", table.concat(fl.graves.line, ","))
	tick(1)
	foe(V3.new(0, 0, -25))
	tick(3)
	check(standing() == 6, "and all six stand", standing())
	-- saved with six, and a life at a lower rank: it loads, three come, and nobody is lost
	local six = there(rec())
	R.be("gravecaller", 0, 2)
	session.profile.Data.hlProg = P.clean(six)
	local low = ask({}).graves
	check(#low.list == 9 and low.places == 3 and #low.line <= 3 and #rec().graves.line == 6, "a new life at D-rank: three places, and the six wait for the rank", table.concat(low.line, ","))
	R.clear()
	R.be("gravecaller", 0, 2)
	-- the server
	rec().graves = Graves.clean({ list = { one(1, 2), one(2, 2), one(3, 2), one(4, 2) }, line = { 1, 2, 3 } })
	tick(1)
	foe(V3.new(0, 0, -25))
	tick(3)
	check(standing() == 3, "the lineup stands", standing())
	local r = ask({ op = "in", id = 4 })
	check(not r.ok and r.graves ~= nil, "the server says no to a fourth", r.error)
	r = ask({ op = "in", id = 4, out = 2 })
	tick(3)
	local names = {}
	for _, x in U.of(player).list do
		if x.body then
			table.insert(names, x.e.n)
		end
	end
	table.sort(names)
	check(r.ok and table.concat(names, ",") == "Orc 1,Orc 3,Orc 4", "one for another: one goes, the other comes", table.concat(names, ","))
	r = ask({ op = "free", id = 4 })
	tick(1)
	check(r.ok and #r.graves.list == 3 and standing() == 2, "let go: gone from the list, the lineup and your side", standing())
	local wrong = true
	for _, o in { { op = "in", id = 4 }, { op = "in", id = 2, out = 88 }, { op = "in", id = 2, out = {} }, { op = "out", id = 2 }, { op = "free", id = "1" }, { op = "keep", id = 1e9 }, { op = "in", id = 0 / 0 }, { op = "sell", id = 1 } } do
		local ok2, a = pcall(ask, o)
		wrong = wrong and ok2 and a.ok == false
	end
	check(wrong and #rec().graves.list == 3 and #rec().graves.line == 2, "a wrong ask changes nothing")
	R.clear()
end

print("3. the chance")
do
	local falls, last = true, 2
	for r = 1, 6 do
		local c = Graves.chance({ r = r }, 3, 0, 0)
		falls = falls and c <= last
		last = c
	end
	check(falls and Graves.chance({ r = 6 }, 3, 0, 0) < Graves.chance({ r = 3 }, 3, 0, 0), "the stronger against you, the lower")
	local same = { r = 4 }
	local a, b, c, d = Graves.chance(same, 4), Graves.chance({ r = 4, e = true }, 4), Graves.chance({ r = 4, g = 1 }, 4), Graves.chance({ r = 4, g = 2 }, 4)
	check(a > b and b > c and c > d and d >= 0.08, "an elite less, a guardian less again, a boss least", string.format("%.2f %.2f %.2f %.2f", a, b, c, d))
	check(Graves.chance({ r = 1 }, 6) == 1 and Graves.chance({ r = 6, g = 2 }, 1) == 0.08, "never hopeless, and the weak ones always", Graves.chance({ r = 6, g = 2 }, 1))
	check(Graves.chance({ r = 6, g = 2 }, 6, 0, 1) > Graves.chance({ r = 6, g = 2 }, 6, 0, 0) and Graves.chance(same, 4, 0, 99) <= 1, "a failed try helps the next")
	check(Graves.chance({ r = 6, g = 2 }, 6, 3) > Graves.chance({ r = 6, g = 2 }, 6, 0), "and so does a class upgrade")
	-- shown = rolled
	R.be("gravecaller", 0, 3)
	rec().graves = nil
	tick(1)
	local sides, said = {}, 0
	for _, by in { -0.005, 0.005 } do
		rec().graves = nil
		fall(1, "orc", { rank = 3 })
		local st = U.of(player)
		local x = st.echoes[#st.echoes]
		local shown = U.chance(player, x)
		said = shown
		U.roll = function()
			return shown + by
		end
		local before = #st.list
		raise()
		tick(0.5)
		table.insert(sides, #st.list - before)
		ask({ op = "away" })
		R.be("gravecaller", 0, 3)
		tick(1)
	end
	check(sides[1] == 1 and sides[2] == 0 and said < 1, "what the sign says is what is rolled", string.format("%d, %d at %.2f", sides[1], sides[2], said))
	rec().graves = nil
	U.roll = function()
		return 0.999
	end
	fall(1, "orc", { rank = 3 })
	local st = U.of(player)
	raise()
	tick(0.5)
	local miss = told("raiseMiss")
	check(miss and miss.n == 1 and #st.echoes == 0 and rec().graves and rec().graves.luck[1] == 1, "it fails: you're told once, and it's remembered", string.format("%s, %d lights, luck %s", tostring(miss and miss.n), #st.echoes, serde.encode("json", rec().graves or {})))
	fall(1, "orc", { rank = 3 })
	local now = U.chance(player, st.echoes[1])
	check(now > Graves.chance(st.echoes[1].e, 3, 0, 0), "the next sign says more", now .. " " .. serde.encode("json", st.echoes[1].e))
	U.roll = function()
		return 0
	end
	raise()
	tick(0.5)
	check(#st.list == 1 and (not rec().graves or rec().graves.luck[1] == 0), "it works: the luck is used up")
	-- a boss: twice
	U.roll = function()
		return 0.999
	end
	fall(1, "hollow_king", { rank = 6, boss = true, name = "Old Marrow" })
	raise()
	tick(1.2)
	local left = #st.echoes
	raise()
	tick(1.2)
	check(left == 1 and #st.echoes == 0, "a great one can be tried twice, and then it's gone", left .. ", " .. #st.echoes)
	U.roll = math.random
	local n, N = 0, 4000
	for _ = 1, N do
		n += if U.roll() < Graves.chance({ r = 6, g = 2 }, 6) then 1 else 0
	end
	check(math.abs(n / N - Graves.chance({ r = 6, g = 2 }, 6)) < 0.04, "over four thousand tries it is as often as it says", n / N)
	U.roll = function()
		return 0
	end
	R.clear()
end

print("4. the MP")
do
	check(Graves.drain({ r = 6 }, 4) > Graves.drain({ r = 3 }, 4) and Graves.drain({ r = 4, g = 2 }, 4) > Graves.drain({ r = 4, g = 1 }, 4) and Graves.drain({ r = 4, g = 1 }, 4) > Graves.drain({ r = 4 }, 4), "the stronger asks more")
	check(math.abs(Graves.drain({ r = 4 }, 4, true) * 2 - Graves.drain({ r = 4 }, 4)) < 1e-9, "half of it out of a fight")
	R.be("gravecaller", 0, 6)
	rec().graves = Graves.clean({ list = { one(1, 2), one(2, 6), one(3, 6, { g = 2, k = "hollow_king", n = "Old Marrow" }) }, line = { 1, 2, 3 } })
	tick(1)
	foe(V3.new(0, 0, -25), { hp = 1e9, dmg = 0 })
	tick(3)
	local full = U.drain(player)
	local want = 0
	for _, e in rec().graves.list do
		want += Graves.drain(e, 6)
	end
	check(standing() == 3 and math.abs(full - want) < 1e-6, "all three are paid for", string.format("%.4f of the bar a second", full))
	check(full < 0.014, "and it is less than comes back by itself")
	-- hold the bar at nothing
	local gone = {}
	for _ = 1, 90 do
		R.S.HunterLive.mana(player, session).cur = 0
		tick(0.1)
		for _, r in U.of(player).list do
			if r.tired and not table.find(gone, r.e.n) then
				table.insert(gone, r.e.n)
			end
		end
	end
	check(table.concat(gone, ",") == "Orc 1,Orc 2,Old Marrow", "empty: the weakest first, one after another", table.concat(gone, ","))
	check(#rec().graves.list == 3 and #rec().graves.line == 3, "and nobody is lost by it")
	tick(40)
	check(standing() >= 1, "with MP again they come back by themselves", standing())
	R.clear()
end

print("5. called and sent back")
do
	R.be("gravecaller", 0, 6)
	rec().graves = Graves.clean({ list = { one(1, 5), one(2, 5) }, line = { 1, 2 } })
	tick(1)
	local a = ask({ op = "toggle" })
	tick(3)
	local up = standing()
	check(up == 2, "called with nobody to fight: they come all the same", up .. " " .. tostring(a.on))
	tick(30)
	check(standing() == 2, "and they stay", standing())
	local b = ask({ op = "toggle" })
	tick(2)
	check(b.ok and b.on == false and standing() == 0 and U.drain(player) == 0, "sent back: into the ground, and no MP", standing())
	foe(V3.new(0, 0, -25))
	tick(4)
	check(standing() == 0, "sent back is sent back, in a fight too", standing())
	local c = ask({ op = "toggle" })
	tick(3)
	check(c.ok and c.on and standing() == 2, "and they come when you call", standing())
	check(ask({ op = "toggle" }).ok and not ask({ op = "toggle" }).ok, "not more often than they can move")
	R.clear()
	rec().graves = nil
	R.be("gravecaller", 0, 6)
	tick(1)
	local e = ask({ op = "toggle" })
	check(e.ok == false and e.empty == true and type(e.error) == "string", "nobody kept: it says how", e.error)
	R.be("emberwright", 0, 6)
	check(ask({ op = "toggle" }).ok == false and ask({}).ok == false, "and nobody else has any of this")
end

print("6. one that comes along")
do
	R.be("gravecaller", 0, 6)
	rec().graves = nil
	local life = R.rig.life
	life.flags.mo_grave_joined = true
	tick(1)
	local v = ask({}).graves
	check(#v.list == 1 and v.list[1].name == "The Last Watch" and #v.line == 1, "the Last Watch is one of yours", #v.list)
	ask({ op = "free", id = v.list[1].id })
	check(#ask({}).graves.list == 0, "let go is let go")
	life.flags.mo_grave_joined, life.flags.mo_grave_joined_here = nil, nil
end
print(if failed == 0 then "raised_keep_check: all held" else "raised_keep_check: " .. failed .. " FAILED")
process.exit(if failed == 0 then 0 else 1)
