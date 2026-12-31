--[[
	FLIGHT (client/Movement, Slipstream, SkyEdge; server/HunterLive/FarSight). The owner, Dec 29: "flight
	sometimes bugs especially on saltwind".
	  1. every player's computer knows every place there is to fly over, the islands too, at their real size
	  2. nowhere over an island, at any height, does the wind at the edge of the sky touch a flyer; well off
	     its beaches it brings them back to THAT island, never toward the city
	  3. the light and the name of the place are the island's own while they are over it
	  4. the map is loaded ahead of whoever is fast, and of nobody who walks
	  5. a flyer flies: laid out behind the head, one arm ahead at full speed, upright while it hangs there.
	     Never the falling pose, no steps, no hard landing at the end; and the others see it too
	Run: lune run tests/flight_check
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local V3 = require("@lune/roblox").Vector3

Rig.run("flight_check", { hunters = { { "Hana", 501, 6, "mage" } } }, function(t)
	local check = t.check
	local rs = t.h.dm:GetService("ReplicatedStorage")
	local Client = t.h.clientRoot
	local SkyEdge = t.h.require(Client.SkyEdge)
	local WorldLight = t.h.require(Client.WorldLight)
	local IslandArcs = t.h.require(t.h.serverRoot.HunterLive.IslandArcs)
	local Map = t.h.require(t.h.serverRoot.HunterLive.Map)
	local folder = rs:FindFirstChild("BitLevelingCity")

	print("1. the list of places")
	local known = {}
	for _, c in if folder then folder.Districts:GetChildren() else {} do
		known[c.Name] = { c:GetAttribute("Center"), c:GetAttribute("Size") }
	end
	local lost = {}
	for _, r in Map.routes do
		local k = known[r.id]
		if not k or (k[1] - r.center).Magnitude > 0.1 or (k[2] - r.size).Magnitude > 0.1 then
			table.insert(lost, r.id)
		end
	end
	check(folder ~= nil and #Map.routes >= 9 and #lost == 0, "every far place, the islands too, is on every player's computer", folder and table.concat(lost, ", "))

	print("2. the wind")
	local list = SkyEdge.places()
	check(list and #list >= 10, "the wind knows them", list and #list)
	for id, at in IslandArcs.SITE do
		local def = nil
		for _, r in Map.routes do
			def = if r.arc == id then r else def
		end
		local half = def.size / 2
		local pushed, n = 0, 0
		for i = -10, 10 do
			for j = -10, 10 do
				for _, y in { 6, 120, 420, 690 } do
					n += 1
					local v = V3.new(60, 0, 0)
					local w = SkyEdge.turn(at + V3.new(half.X * i / 10, y, half.Z * j / 10), v, 60)
					if (w - v).Magnitude > 0.01 then
						pushed += 1
					end
				end
			end
		end
		check(pushed == 0, string.format("%s: free flight everywhere over it (%d looks)", id, n), pushed .. " pushed")
		-- off its four sides: brought back to it
		local wrong = {}
		for _, d in { V3.new(1, 0, 0), V3.new(-1, 0, 0), V3.new(0, 0, 1), V3.new(0, 0, -1) } do
			local out = at + V3.new(d.X * (half.X + 420), 90, d.Z * (half.Z + 420))
			local w = SkyEdge.turn(out, d * 60, 60)
			if w:Dot(d) > -5 then
				-- (halfway to another island it takes you on to that one: its beach is the nearer, and the wind does go there)
				local function off(at_: any, half_: any): number
					return math.max(0, math.abs(out.X - at_.X) - half_.X, math.abs(out.Z - at_.Z) - half_.Z)
				end
				local on = false
				for _, r in Map.routes do
					local at2 = r.arc and r.arc ~= id and IslandArcs.SITE[r.arc]
					if at2 and off(at2, r.size / 2) < off(at, half) then
						on = on or w:Dot(V3.new(at2.X - out.X, 0, at2.Z - out.Z).Unit) > 5
					end
				end
				if not on then
					table.insert(wrong, tostring(d))
				end
			end
		end
		check(#wrong == 0, id .. ": well off its beaches the wind brings them back to it", table.concat(wrong, " / "))
		-- 3. the light
		local seen = WorldLight.placeAt(at + V3.new(0, 80, 0), { { id = def.id, center = known[def.id][1], half = known[def.id][2] / 2 } }, 2600)
		check(seen == id, id .. ": its own light and name", seen)
	end
	local city = SkyEdge.turn(V3.new(900, 200, -900), V3.new(0, 0, -70), 70)
	check((city - V3.new(0, 0, -70)).Magnitude < 0.01, "and over the city nothing has changed")

	print("4. the map ahead")
	do
		local Far = t.h.require(t.h.serverRoot.HunterLive.FarSight)
		local here = V3.new(10, 90, 10)
		local fly, boost, walk, fall = Far.ahead(here, V3.new(0, 0, -60)), Far.ahead(here, V3.new(200, 20, 0)), Far.ahead(here, V3.new(16, 0, 16)), Far.ahead(here, V3.new(0, -150, 0))
		check(fly and fly.Z < -170 and boost and boost.X > 400 and boost.X < 512 and walk == nil and fall == nil, "a flyer's and a rider's next streets are loaded early, a walker's aren't asked for", tostring(fly) .. " " .. tostring(boost) .. " " .. tostring(walk))
	end

	print("5. the body")
	do
		local L0 = t.h.require(Client.Locomotion)
		local function run(fly: any, seconds: number, L: any?, more: any?)
			local L = L or L0.new(0.3)
			local clock, events, body, arms = 0, 0, nil, nil
			for _ = 1, math.floor(seconds * 60) do
				clock += 1 / 60
				local s = { fwd = 50, side = 0, vy = 0, yaw = 0, grounded = false, fly = fly }
				for k, v in more or {} do
					s[k] = v
				end
				L0.step(L, s, 1 / 60, clock)
				for _, e in L.events do
					events += if e[1] == "land" or not more or not more.grounded then 1 else 0
				end
				body, arms = L0.pose(L, clock)
			end
			return L, body, arms, events
		end
		local L, body, arms, ev = run({ k = 1 }, 1.5)
		check(arms.ra[1] < -12 and arms.la[1] < -12 and body.neck[1] < -20 and math.abs(body.root[1]) < 6, "on the way: the arms back along the body, the head up", string.format("%.0f %.0f %.0f %.0f", arms.ra[1], arms.la[1], body.neck[1], body.root[1]))
		check(ev == 0, "nobody takes a step in the air", ev)
		local _, body2, arms2 = run({ k = 1, boost = true }, 1.5)
		check(arms2.ra[1] > 120 and arms2.la[1] < -10, "at full speed one arm goes ahead", string.format("%.0f %.0f", arms2.ra[1], arms2.la[1]))
		local _, body3, arms3 = run({ k = 0 }, 1.5, nil, { fwd = 0 })
		check(arms3.ra[2] > 18 and arms3.ra[2] < 45 and body3.rl[1] > 12, "it hangs upright and easy when it stops", string.format("%.0f %.0f", arms3.ra[2], body3.rl[1]))
		-- a dive, right down to the ground, then on foot
		local L4 = run({ k = 1 }, 1, nil, { vy = -120 })
		local _, _, _, ev4 = run(nil, 0.5, L4, { vy = 0, grounded = true, fwd = 0 })
		check(ev4 == 0 and L4.fly < 0.02 and L4.air < 0.05, "a landing out of a dive is a landing, not a crash", ev4 .. " " .. L4.fly)
		-- skimming the ground is still flying
		local L5, _, arms5 = run({ k = 1 }, 1, nil, { grounded = true })
		check(L5.air > 0.9 and arms5.ra[1] < -12, "close over the ground it still flies")
		-- and what falls still falls
		local L6, _, arms6 = run(nil, 0.8, nil, { vy = -60, fwd = 0 })
		check(L6.fly == 0 and arms6.ra[2] > 30, "who falls, falls")
	end
end)
