--[[
	TRAVEL BETWEEN CITIES AND COUNTRIES, AND FINDING FRIENDS (server/HunterLive/WorldTravel).
		lune run tests/world_travel_check
	  1. the list: every birth city by country, how each is reached, what it costs
	  2. a city this server has built: the fare, the move to its station, where you are after
	  3. when you can't: not walking, in a Gate, too soon, no money, not open yet
	  4. a city that is its own place: TeleportService (refused: the fare comes back)
	  5. friends: where they are, joining one here, one on another server, strangers refused
	  6. travel desks stand at the stops
]]
local Rig = require("./work_rig")

Rig.run("world_travel_check", { hunters = { { "Hana", 501, 4, "fighter" }, { "Jun", 502, 3, "healer" }, { "Ari", 503, 2, "mage" } } }, function(t)
	local check, W, S = t.check, t.W, t.S
	local hana, jun, ari = t.who[1], t.who[2], t.who[3]
	local T = S.HunterLive.travel
	local Map = t.h.require(t.h.serverRoot.HunterLive.Map)
	local Vector3 = t.Vector3
	check(T ~= nil, "world travel is installed (S.HunterLive.travel)")
	if not T then
		return
	end

	print("1. the list")
	local r0 = hana.call("hwWorldTravel", { list = true })
	check(r0 and r0.ok and r0.travel.where == "Seoul", "before walking: the list still opens, and says where you are")
	local countries, n, modes = {}, 0, {}
	for _, c in r0.travel.cities do
		countries[c.country] = true
		n += 1
		modes[c.mode] = (modes[c.mode] or 0) + 1
	end
	local nc = 0
	for _ in countries do
		nc += 1
	end
	check(n >= 30 and nc >= 11, string.format("%d cities in %d countries", n, nc))
	check((modes["local"] or 0) >= 3 and (modes.closed or 0) >= 1, string.format("%d this server has built, %d not open yet", modes["local"] or 0, modes.closed or 0))
	-- (between its arcs an island is closed, with why and when: tests/island_arcs_check; or its day boats sail,
	-- which its line says: tests/island_day_check)
	local isles, wrong, dayBoats = 0, {}, {}
	for _, c in r0.travel.cities do
		if c.special then
			isles += 1
			local shut = c.mode == "closed" and string.find(c.line, "UTC", 1, true) ~= nil
			-- (and whoever has never been there reads that it is new to them, whatever their rank: tests/island_first_check)
			local new = c.mode == "local" and string.find(c.line, "New to you. Any rank may go", 1, true) ~= nil
			local day = new or c.mode == "local" and string.find(string.lower(c.line), "day boat", 1, true) ~= nil
			-- (the big lands have no arc to wait for: server/HunterLive/Steppe)
			local open = (c.id == "steppe" or c.id == "shattered") and c.mode == "local" and string.find(c.line, "Always open", 1, true) ~= nil
			if day then
				table.insert(dayBoats, c.id)
			elseif not shut and not open then
				table.insert(wrong, c.id .. " (" .. c.mode .. "): " .. tostring(c.line))
			end
		end
	end
	check(isles >= 2 and #wrong == 0, "outside its arc an island is closed and says when it opens, or it says that day boats sail, that it is new to you, or that it is always open", table.concat(wrong, "; "))
	local strange = 0
	for _, id in dayBoats do
		strange += if id == "jeju" or id == "kettlehorn" then 0 else 1
	end
	check(strange == 0, "and only Jeju and Kettlehorn have day boats", table.concat(dayBoats, " "))
	check(W.fare("korea", "korea") < W.fare("korea", "japan"), "another country costs more than your own")

	print("2. a city this server has built")
	t.walk(hana)
	t.walk(jun)
	t.walk(ari)
	local dest = nil
	for _, c in hana.call("hwWorldTravel", { list = true }).travel.cities do
		if c.mode == "local" and c.id ~= "seoul" and not dest then
			dest = c
		end
	end
	check(dest ~= nil, "a destination: " .. tostring(dest and dest.name))
	if not dest then
		return
	end
	local here = hana.call("hwWorldTravel", { list = true }).travel
	local selfMode = nil
	for _, c in here.cities do
		if c.id == here.whereId then
			selfMode = c.mode
		end
	end
	check(selfMode == "here", "the city you're in is marked")
	local money0 = hana.life.money
	local rg = hana.call("hwWorldTravel", { to = dest.id })
	check(rg and rg.ok and rg.moved, "Hana travels to " .. dest.name, rg and rg.error)
	check(hana.life.money == money0 - dest.fare and dest.fare > 0, string.format("the fare is paid (%d million won)", dest.fare))
	local at = t.rootPos(hana.p)
	local stop = Map.stops[dest.name]
	check(stop and (at - stop.pos).Magnitude < 12, "she stands at its station")
	local wname = T.where(hana.p)
	check(wname == dest.name, "the server knows where she is: " .. tostring(wname))

	print("3. when you can't")
	local again = hana.call("hwWorldTravel", { to = "seoul" })
	check(again and again.ok == false and string.find(tostring(again.error), "next departure", 1, true), "not again straight away", again and again.error)
	t.wait(W.TRAVEL.cooldown + 1)
	local closed = nil
	for _, c in here.cities do
		if c.mode == "closed" and not closed then
			closed = c
		end
	end
	local rc = hana.call("hwWorldTravel", { to = closed.id })
	check(rc and rc.ok == false and string.find(tostring(rc.error), "isn't open yet", 1, true), closed.name .. " isn't open yet, and says so", rc and rc.error)
	hana.life.money = 0
	local rp = hana.call("hwWorldTravel", { to = "seoul" })
	check(rp and rp.ok == false and string.find(tostring(rp.error), "fare", 1, true), "no money, no ticket", rp and rp.error)
	hana.life.money = 5000
	hana.life.work = { rep = 500, grade = 0, done = 0, kinds = {}, sponsor = "skyline" }
	local half = T.fareFor(hana.p, T.byId.seoul)
	hana.life.work = nil
	check(half == math.floor(T.fareFor(hana.p, T.byId.seoul) / 2), "a sponsor's perk halves the fare abroad")
	local rs = hana.call("hwWorldTravel", { to = "seoul" })
	check(rs and rs.ok and T.where(hana.p) == "Seoul", "and back to Seoul", rs and rs.error)
	local rn = t.who[1].call("hwWorldTravel", { to = "nowhere" })
	check(rn and rn.ok == false, "an unknown place is refused")
	-- in a Gate
	local D = S.HunterLive.dungeons
	local inc = S.HunterLive.spawn({ kind = "gate", rank = 2 })
	t.wait(1.5)
	t.put(jun.p, inc.pos + Vector3.new(6, 3, 6))
	jun.call("hwRespond", { id = inc.id })
	t.wait(0.6)
	jun.call("raidChoice", { mode = "solo" })
	t.wait(1)
	check(D.of(jun.p) ~= nil, "(Jun is in a Gate)")
	local rj = jun.call("hwWorldTravel", { to = dest.id })
	check(rj and rj.ok == false and string.find(tostring(rj.error), "Gate", 1, true), "no traveling out of a Gate", rj and rj.error)

	print("4. a city that is its own place")
	t.wait(W.TRAVEL.cooldown + 1)
	t.h.Config.travel = t.h.Config.travel or { places = {} }
	local cfgPlaces = (S.Config.travel and S.Config.travel.places) or {}
	S.Config.travel = S.Config.travel or { places = cfgPlaces }
	-- (the module read Config.travel.places when it was installed: the same table)
	cfgPlaces[closed.id] = 424242
	local mode = T.modeOf(T.byId[closed.id], hana.p)
	check(mode == "place", "with a place id in Config.travel.places it's open: " .. tostring(mode))
	if mode == "place" then
		local m1 = hana.life.money
		local rt = hana.call("hwWorldTravel", { to = closed.id })
		check(rt and rt.ok == false and hana.life.money == m1, "TeleportService refuses (no such service here): told, and the fare comes back", rt and rt.error)
		local sent = nil
		local real = T.teleport
		T.teleport = function(player, placeId, jobId, data)
			sent = { player = player, placeId = placeId, jobId = jobId, data = data }
			return true, nil
		end
		local rt2 = hana.call("hwWorldTravel", { to = closed.id })
		check(rt2 and rt2.ok and rt2.teleporting and sent and sent.placeId == 424242 and sent.data.city == closed.id and sent.data.from == "Seoul", "when it works: sent to the city's place, with where from", rt2 and rt2.error)
		check(hana.life.money == m1 - T.fareFor(hana.p, T.byId[closed.id]), "and the fare is paid")
		T.teleport = real
	end
	cfgPlaces[closed.id] = nil

	print("5. friends")
	t.wait(W.TRAVEL.cooldown + 1)
	hana.call("crewInvite", { userId = ari.p.UserId })
	local rcw = ari.call("crewRespond", { userId = hana.p.UserId, accept = true })
	check(rcw and rcw.ok ~= false, "Hana and Ari are teammates", rcw and rcw.error)
	local rgo = ari.call("hwWorldTravel", { to = dest.id })
	check(rgo and rgo.ok, "Ari goes to " .. dest.name, rgo and rgo.error)
	local rf = hana.call("hwFriends", { ids = { jun.p.UserId, 999001 } })
	local rowAri, rowJun, rowFar = nil, nil, nil
	for _, f in (rf and rf.friends) or {} do
		if f.userId == ari.p.UserId then
			rowAri = f
		elseif f.userId == jun.p.UserId then
			rowJun = f
		elseif f.userId == 999001 then
			rowFar = f
		end
	end
	check(rowAri and rowAri.here and rowAri.city == dest.name and rowAri.canJoin, "the list says Ari is in " .. dest.name, rowAri and rowAri.city)
	check(rowJun and rowJun.inGate and string.find(rowJun.note, "Gate", 1, true), "and Jun is in a Gate")
	check(rowFar and rowFar.here == false, "a friend who isn't here: on another server")
	local rjs = hana.call("hwJoinFriend", { userId = jun.p.UserId })
	check(rjs and rjs.ok == false and string.find(tostring(rjs.error), "friends and teammates", 1, true), "someone who isn't a friend or teammate can't be joined", rjs and rjs.error)
	local m5 = t.mark()
	local rja = hana.call("hwJoinFriend", { userId = ari.p.UserId })
	check(rja and rja.ok and rja.moved, "Hana joins Ari", rja and rja.error)
	check((t.rootPos(hana.p) - t.rootPos(ari.p)).Magnitude < 12 and T.where(hana.p) == dest.name, "she stands beside them, in " .. dest.name)
	check(t.said(ari.p, m5, "came to find you"), "Ari is told")
	-- another server: their note says which
	t.wait(W.TRAVEL.cooldown + 1)
	cfgPlaces.tokyoplace = 777
	T.presence[999001] = { at = os.clock() + 1e6, v = { job = "job-2", place = 777, city = "Tokyo", name = "Far Friend" } }
	local rf2 = hana.call("hwFriends", { ids = { 999001 } })
	local far = nil
	for _, f in rf2.friends do
		if f.userId == 999001 then
			far = f
		end
	end
	check(far and far.city == "Tokyo" and far.name == "Far Friend" and far.here == false, "a friend on another server: their city is on the list")
	local realFriend, realTp = T.isFriend, T.teleport
	T.isFriend = function()
		return true
	end
	local rfail = hana.call("hwJoinFriend", { userId = 999001 })
	check(rfail and rfail.ok == false, "the teleport refused: told so", rfail and rfail.error)
	local sent = nil
	T.teleport = function(player, placeId, jobId, data)
		sent = { placeId = placeId, jobId = jobId, data = data }
		return true, nil
	end
	local rok = hana.call("hwJoinFriend", { userId = 999001 })
	check(rok and rok.ok and rok.teleporting and sent and sent.placeId == 777 and sent.jobId == "job-2", "when it works: sent to their server", rok and rok.error)
	-- a place that isn't this game's is never used
	t.wait(W.TRAVEL.cooldown + 1)
	T.presence[999002] = { at = os.clock() + 1e6, v = { job = "job-3", place = 31337, city = "Elsewhere", name = "X" } }
	sent = nil
	local rbad = hana.call("hwJoinFriend", { userId = 999002 })
	check(rbad and rbad.ok == false and sent == nil, "never to a place that isn't this game's")
	T.isFriend, T.teleport = realFriend, realTp

	print("6. travel desks")
	local desks, stops = 0, 0
	for _ in Map.stops do
		stops += 1
	end
	desks = #t.named("TravelDesk")
	check(desks >= 1 and desks == math.min(stops, 24), string.format("%d travel desks, one at each of the %d stops", desks, stops))
end)
