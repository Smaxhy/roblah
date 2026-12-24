--[[
	YOUR OWN SERVER, FROM INSIDE THE GAME (server/FriendServers in the whole server).
		lune run tests/friends_live_check
	tests/friends_server_check moves players between small servers; this one runs the real server
	with the city up and a TeleportService that refuses:
	  - two Hunters walking the city press through it; a Gate or a fight says no, and why
	  - the move fails: both stand where they stood, in the same life, and can go on playing
	  - a journey to another place that fails: the fare comes back on the life they have now
	  - friends who came together: one crew, each still ages up alone, years can be skipped
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("friends_live_check", { hunters = { { "Hana", 501, 4, "fighter" }, { "Jun", 502, 3, "healer" } } }, function(t)
	local check, S = t.check, t.S
	local hana, jun = t.who[1], t.who[2]
	local first = S.FriendServers
	check(first ~= nil, "it is installed")
	local studio = hana.call("fsState", {})
	check(studio and studio.ok and type(studio.cant) == "string", "in Studio it says so: " .. tostring(studio and studio.cant))
	local calls, mode = 0, "refuse"
	local TS = { TeleportInitFailed = { Connect = function() end } }
	function TS:TeleportAsync(_, list)
		calls += #list
		t.wait(0.2)
		if mode == "refuse" then
			error("HTTP 500")
		end
	end
	local F = t.h.require(t.h.serverRoot.FriendServers).install(S, {
		studio = false, placeId = 77, jobId = "live", TeleportService = TS,
		MemoryStoreService = {}, MessagingService = {}, HttpService = { GenerateGUID = function()
			return "guid-" .. math.random(1, 1e9)
		end },
		newOptions = function(dest)
			return dest
		end,
	})

	t.walk(hana)
	t.walk(jun)
	local Map = t.h.require(t.h.serverRoot.HunterLive.Map)
	-- (the rig has no ground of its own: a flat street, so that where she stood can be kept)
	local street = (Map.home or Map.spawns[1]).Y - 3
	Loader.globals.TestRaycast = function(from, dir)
		if from.Y > street and from.Y + dir.Y < street then
			return { Position = t.Vector3.new(from.X, street, from.Z), Normal = t.Vector3.new(0, 1, 0), Distance = from.Y - street }
		end
		return nil
	end
	local stand = (Map.home or Map.spawns[1]) + t.Vector3.new(14, 3, 9)
	S.HunterLive.homes.leave(hana.p) -- (a day starts at home: out of the door)
	t.put(hana.p, stand)
	t.wait(0.3)
	local r1 = hana.call("fsAsk", { userId = 502 })
	check(r1 and r1.ok, "Hana asks Jun", r1 and r1.error)
	local s1 = jun.call("fsState", {})
	check(s1.asks[1] and s1.asks[1].name == "Hana", "Jun has it in the window")
	local r2 = jun.call("fsAnswer", { group = s1.asks[1].group, yes = true })
	check(r2 and r2.ok, "Jun says yes", r2 and r2.error)

	-- Hana is in a Gate: no
	local inc = S.HunterLive.spawn({ kind = "gate", rank = 2 })
	t.wait(1.5)
	t.put(jun.p, inc.pos + t.Vector3.new(6, 3, 6))
	jun.call("hwRespond", { id = inc.id })
	t.wait(0.6)
	jun.call("raidChoice", { mode = "solo" })
	t.wait(1)
	check(S.HunterLive.dungeons.of(jun.p) ~= nil, "(Jun is in a Gate)")
	hana.life.money = 4321
	hana.life.pending = nil
	local mark = t.mark()
	local before = hana.life
	local r3 = hana.call("fsPlay")
	t.wait(12)
	check(r3 and r3.ok and r3.stayed and calls == 3, "the teleport was refused three times, for Hana alone", calls)
	check(S.HunterLive.dungeons.of(jun.p) ~= nil and S.sessions[jun.p] ~= nil, "Jun is still in his Gate")
	local now = S.sessions[hana.p]
	check(now and now.profile.Data.life and now.profile.Data.life.money == 4321 and S.moving[hana.p] == nil, "Hana has her life")
	local _ = before
	local at = t.rootPos(hana.p)
	check(at and (at - stand).Magnitude < 6, "and stands where she stood", at and tostring(at))
	-- (off a roof there is ground under her: that is a jump)
	t.put(hana.p, at - t.Vector3.new(0, 20, 0))
	Loader.globals.TestRaycast = function(from)
		return { Position = from - t.Vector3.new(0, 3, 0), Normal = t.Vector3.new(0, 1, 0), Distance = 3 }
	end
	t.wait(1)
	local low = t.rootPos(hana.p)
	check(low and math.abs(low.Y - at.Y + 20) < 3, "a jump off a roof is left alone", low and tostring(low))
	Loader.globals.TestRaycast = nil
	-- her computer has no street yet: she drops through it, and is put back on it
	t.put(hana.p, at - t.Vector3.new(0, 60, 0))
	t.wait(1.5)
	local up = t.rootPos(hana.p)
	check(up and math.abs(up.Y - at.Y) < 6, "falling through a street that isn't there yet, she is put back on it", up and tostring(up))
	local on, texts = false, 0
	for _, d in t.fxTo(hana.p, "friendTrip", mark) do
		on = d.friendTrip.on
		texts += if d.friendTrip.text and not d.friendTrip.on then 1 else 0
	end
	check(not on and texts == 1, "told once, the cover is gone", texts)
	local again = hana.call("fsState", {})
	check(again and again.ok and again.group and again.group.leader, "and she can press PLAY again")

	-- another city that is its own place
	local T = S.HunterLive.travel
	t.h.Config.travel = t.h.Config.travel or { places = {} }
	local far = nil
	for _, c in hana.call("hwWorldTravel", { list = true }).travel.cities do
		if c.mode == "closed" and not c.special then
			far = far or c
		end
	end
	t.h.Config.travel.places = t.h.Config.travel.places or {}
	t.h.Config.travel.places[far.id] = 78
	t.wait(10)
	local fare = T.fareFor(hana.p, T.byId[far.id])
	S.sessions[hana.p].profile.Data.life.money = 9000
	local r4 = hana.call("hwWorldTravel", { to = far.id })
	t.wait(5)
	check(fare > 0 and r4 and not r4.ok, "the plane to " .. far.name .. " doesn't leave", r4 and r4.error)
	check(S.sessions[hana.p].profile.Data.life.money == 9000, "and the fare is back", S.sessions[hana.p].profile.Data.life.money)
	-- it leaves, and fails at the last moment
	mode = "yes"
	t.wait(12)
	local r5 = hana.call("hwWorldTravel", { to = far.id })
	check(r5 and r5.ok and S.moving[hana.p] ~= nil and S.sessions[hana.p] == nil, "it leaves: her save is let go", r5 and r5.error)
	local r6 = hana.call("hwWork", { op = "view" })
	check(r6 and not r6.ok, "nothing is done to a life on its way", r6 and r6.error)
	F.failed(hana.p, "Unauthorized", "no", 78, nil)
	t.wait(3)
	check(S.sessions[hana.p] and S.sessions[hana.p].profile.Data.life.money == 9000, "it failed after all: the life, and the fare", S.sessions[hana.p] and S.sessions[hana.p].profile.Data.life.money)

	-- together
	S.Crews.gather(501, { 501, 502 }, 502)
	local crew = S.Crews.crewOf(502)
	check(crew and crew.leader == 501 and #crew.members == 2 and crew.syncAge == false, "one crew, Hana leads it, and each ages up alone")
	-- their guild is on the other side too: it's in its owner's save
	S.guildArrive(jun.p)
	check(S.cityGuild(jun.p) == nil, "Jun arrives before the owner of the guild")
	S.sessions[hana.p].profile.Data.guild = { v = 1, name = "Amber Falcons", made = 1, named = 0, drawn = 0, members = { ["502"] = "Jun" } }
	S.guildArrive(hana.p)
	t.wait(1)
	local g = S.cityGuild(hana.p)
	check(g and g.owner == hana.p and g.name == "Amber Falcons" and S.cityGuild(jun.p) == g, "she arrives: the same guild, and both are in it")
	check(S.guildLogoOk and S.guildLogoOk(g.logo), "with a logo that every server can check")
end)
