--[[
	MY PLACES ON THE LIVE SERVER (server/HunterLive/PlaceRooms, server/HunterEstate).
		lune run tests/places_live_check
	  1. you arrive at home; out onto the street in front of that very door, for every home
	  2. buying a place: it shows on the lot's record for every client, scaffolding first
	  3. every kind of place: in by its door, its prompts, out onto the street before it
	  4. a caller by hand: two bits of work in order, the whole reward; from away half; trouble
	  5. two players: each one's own building, the finest one's for who has none; a visitor sees the
	     owner's inside, can't touch his things, and is put out when it is sold
	  6. rooms, trophies, a weapon on the rack; saved and loaded; a second life
	Exit code 1 on any failure.
]]
local serde = require("@lune/serde")
local process = require("@lune/process")
local Rig = require("./work_rig")
local finished = false
Rig.run("places_live_check", { hunters = { { "Hana", 501, 4, "fighter" }, { "Jun", 502, 2, "mage" } } }, function(t)
	local check, S, sim, h = t.check, t.S, t.sim, t.h
	local V3 = t.Vector3
	local hana, jun = t.who[1], t.who[2]
	for _, w in t.who do
		local raw = w.call
		w.call = function(...)
			t.wait(0.35)
			return raw(...)
		end
	end
	local P, A = sim.pack.estate.Property, sim.pack.estate.Assets
	local api = S.HunterLive.homes
	check(api ~= nil and api.enter ~= nil, "the places are installed")
	local Map = h.require(h.serverRoot.HunterLive.Map)
	local n = 0
	for _ in Map.lots do
		n += 1
	end
	check(n == 24 and Map.lots.corner_shop ~= nil, "twenty-four lots stand in the city, the corner shop's among them", n)
	local pub = h.dm:GetService("ReplicatedStorage"):FindFirstChild("HunterPlaces")
	check(pub ~= nil and pub:GetAttribute("at_cafe") ~= nil and pub:GetAttribute("at_home_rooftop") ~= nil, "the clients are told where")
	local least = math.huge
	local order = sim.pack.homes.order
	for a = 1, #order do
		for b = a + 1, #order do
			local x, y = Map.lots[order[a]], Map.lots[order[b]]
			least = math.min(least, if x and y then (x.door.CFrame.Position - y.door.CFrame.Position).Magnitude else 0)
		end
	end
	check(least >= 25, "every home has a front door of its own, well apart", least)
	local function trigger(w: any, room: any, name: string, pick: ((any) -> boolean)?): boolean
		for _, d in room.model:GetDescendants() do
			if d:IsA("ProximityPrompt") and d.Name == name and (not pick or pick(d)) then
				d.Triggered:Fire(w.p)
				return true
			end
		end
		return false
	end
	-- (the owner: "front door alos brings me to my life not the city")
	local function noLife(root: any): boolean
		for _, d in root:GetDescendants() do
			if d:IsA("ProximityPrompt") and (d.Name == "LifePrompt" or string.find(string.lower(d.ActionText .. " " .. d.ObjectText), "my life", 1, true)) then
				return false
			end
		end
		return true
	end
	local function near(w: any, at: any, reach: number): boolean
		local r = t.rootPos(w.p)
		return r ~= nil and (V3.new(r.X - at.X, 0, r.Z - at.Z)).Magnitude <= reach and math.abs(r.Y - at.Y) < 6
	end

	print("1. home")
	hana.life.money = 9e6
	jun.life.money = 9e6
	local r = t.walk(hana)
	check(r and r.ok and api.at(hana.p) and api.at(hana.p).id == "home", "you arrive at home", r and r.error)
	t.walk(jun)
	for _, id in sim.pack.homes.order do
		api.leave(hana.p)
		hana.life.home = { id = id }
		local ok, why = api.enter(hana.p)
		check(ok, id .. ": in", why)
		local have = api.inside[hana.p]
		if have then
			check(#have.plan.spots == P.spotsIn("home", have.tier), id .. ": its set spots", #have.plan.spots)
			check(noLife(have.room.model), id .. ": no door in it leads to your life")
			check(trigger(hana, have.room, "LeavePrompt"), id .. ": the front door")
			local cf = api.homeStreet(hana.life)
			check(api.at(hana.p) == nil and near(hana, cf.Position, 2) and near(hana, Map.lots[id].door.CFrame.Position, 9), id .. ": out onto the street at its own front door")
			Map.lots[id].door:FindFirstChild("PlacePrompt").Triggered:Fire(hana.p)
			check(api.at(hana.p) and api.at(hana.p).id == "home" and api.at(hana.p).mine, id .. ": and in again by it")
		end
	end
	for id, lot in Map.lots do
		if not noLife(lot.door) then
			check(false, id .. ": its street door leads to your life")
		end
	end
	-- a rented room: its door is the first house's
	api.leave(hana.p)
	hana.life.home = nil
	Map.lots.home_rooftop.door:FindFirstChild("PlacePrompt").Triggered:Fire(hana.p)
	check(api.at(hana.p) and api.at(hana.p).tier == 0 and api.at(hana.p).mine, "a rented room is behind the first house's door")
	local mk = t.mark()
	Map.lots.home_estate.door:FindFirstChild("PlacePrompt").Triggered:Fire(hana.p)
	check(#t.fxTo(hana.p, "openPlaces", mk) == 1 and api.at(hana.p).id == "home", "an estate that is nobody's: its price")

	print("1b. living there")
	hana.life.home = { id = "home_townhouse" }
	hana.life.age = math.max(hana.life.age, 30)
	hana.life.relations = hana.life.relations or {}
	local kin = { id = 9901, name = "Bo Han", first = "Bo", kind = "partner", alive = true, bond = 60, age = 31 }
	table.insert(hana.life.relations, kin)
	api.enter(hana.p)
	local home = api.inside[hana.p].room
	check(home.live and home.live:FindFirstChild("Person") ~= nil, "somebody is at home")
	local function push(name: string, key: string, what: string)
		local mk2 = t.mark()
		check(trigger(hana, home, name) and #t.fxTo(hana.p, key, mk2) == 1, what)
	end
	push("LookPrompt", "openWardrobe", "the wardrobe opens your clothes")
	push("StorePrompt", "openGear", "the chest opens your things")
	push("BoardPrompt", "openPlaces", "the board opens what comes next")
	check(home.model:FindFirstChild("NextHome", true) ~= nil, "a model of the next home stands on it")
	check(trigger(hana, home, "RestPrompt") and P.sleep(hana.life) ~= nil and hana.life.estate.slept == true, "the bed: well rested for the next Gate")
	local mkTalk = t.mark()
	check(trigger(hana, home, "KinPrompt", function(d)
		return d.ObjectText == "Bo Han"
	end) and kin.bond > 60, "an hour with Bo", kin.bond)
	-- (sitting down is a panel: Bo's words, and what you say back. server/HunterLive/HomeTable)
	do
		local said = t.fxTo(hana.p, "lifeTalk", mkTalk)
		local talk = said[1] and (said[1].lifeTalk or said[1])
		check(#said == 1 and type(talk) == "table" and type(talk.text) == "string" and #talk.choices >= 1, "Bo's words open as a panel", #said)
		if type(talk) == "table" and talk.choices then
			local other = jun.call("lifeTalk", { key = talk.key, n = 1 })
			check(not (other and other.ok), "nobody else can answer for her")
			local r1 = hana.call("lifeTalk", { key = talk.key, n = #talk.choices })
			check(r1 and r1.ok and type(r1.text) == "string", "and you say something back", r1 and (r1.error or r1.text))
			local r2 = hana.call("lifeTalk", { key = talk.key, n = 1 })
			check(not (r2 and r2.ok), "once")
		end
	end
	-- the bank's letters: there while you owe, and a press pays what you can
	hana.life.loops.debt, hana.life.money = 40, 500
	api.tick()
	check(trigger(hana, home, "BankPrompt") and hana.life.loops.debt == 0 and hana.life.money == 460, "the letters by the door: the bank is paid", tostring(hana.life.loops.debt) .. " " .. tostring(hana.life.money))
	hana.life.money = 9e6
	local res = hana.call("plParty", {})
	check(res and res.ok and home.live:FindFirstChild("PartyLantern", true) ~= nil and kin.bond >= 67, "a party: lanterns, guests, everybody closer", res and res.error)
	api.enter(jun.p, hana.p)
	local worth = jun.life.money
	trigger(jun, home, "RoomPrompt")
	check(P.home(hana.life).rooms == 0 and jun.life.money == worth and P.home(jun.life).rooms == 0, "a guest can't build in her house")
	api.leave(jun.p)
	local had = hana.life.money
	check(trigger(hana, home, "RoomPrompt", function(d)
		return d:GetAttribute("Room") == 3
	end) and P.home(hana.life).rooms == 0, "the rooms come in their order")
	check(trigger(hana, home, "RoomPrompt", function(d)
		return d:GetAttribute("Room") == 1
	end) and P.home(hana.life).rooms == 1 and hana.life.money == had - P.ROOMS[1].price and api.inside[hana.p].room.rooms == 1, "the sign in the empty room builds the study", had - hana.life.money)
	api.sync(hana.p)
	check(string.find(pub:FindFirstChild("501"):GetAttribute("Owns"), "home_townhouse=2,", 1, true) ~= nil, "and everybody sees it from the street")
	api.leave(hana.p)
	hana.life.flags.homeTier = nil
	hana.life.home = { id = sim.pack.homes.order[2] }

	print("2. buying, going there, walking in and out")
	for _, a in A.LIST do
		if P.PLACES[a.id] then
			local id = a.id
			hana.life.money = 9e6
			hana.life.gd = hana.life.gd or { guild = "skyforge" }
			local res = hana.call("asBuy", { id = id })
			check(res and res.ok, id .. ": bought", res and res.error)
			if res and res.ok then
				api.sync(hana.p)
				local row = pub:FindFirstChild("501")
				check(row and string.find(row:GetAttribute("Owns") or "", id .. "=1,%d%d%d%d%d") ~= nil, id .. ": everybody can see it, with its scaffolding", row and row:GetAttribute("Owns"))
				local go = hana.call("plGo", { id = id })
				local lot = Map.lots[id]
				check(go and go.ok and near(hana, lot.door.CFrame.Position, 9), id .. ": GO THERE stands you before its door", go and go.error)
				lot.door:FindFirstChild("PlacePrompt").Triggered:Fire(hana.p)
				local at = api.at(hana.p)
				check(at and at.id == id and at.mine, id .. ": in by its door")
				local have = api.inside[hana.p]
				if have then
					check(noLife(have.room.model) and noLife(lot.door), id .. ": its doors lead in, and out to the street")
					check(trigger(hana, have.room, "DeskPrompt") and trigger(hana, have.room, "StepPrompt"), id .. ": the day book and the work are there")
					check(have.model:FindFirstChild("Person", true) ~= nil, id .. ": somebody works there")
					check(trigger(hana, have.room, "LeavePrompt") and near(hana, lot.door.CFrame.Position, 9), id .. ": and out onto the street before it")
				end
				check(next(api.rooms) == nil or api.at(hana.p) == nil, id .. ": the empty inside is taken away")
			end
		end
	end
	for _, id in { "workshop", "cafe", "guild_tower" } do
		hana.life.money = 9e6
		local res = hana.call("asBuy", { id = id })
		check(res and res.ok and A.tierOf(hana.life, id) == 2, id .. ": upgraded", res and res.error)
		api.go(hana.p, id)
		api.enter(hana.p, nil, id)
		check(api.inside[hana.p] and api.inside[hana.p].tier == 2 and api.inside[hana.p].plan.w > 42, id .. ": and it is bigger inside")
	end

	print("3. work by hand")
	local life = hana.life
	local o = P.record(life, "cafe")
	o.calls, o.trouble = { 1, 2 }, 1
	api.leave(hana.p)
	api.enter(hana.p, nil, "cafe")
	local room = api.inside[hana.p].room
	check(room.live and room.live:FindFirstChild("Trouble") ~= nil, "the trouble lies there")
	local mark = t.mark()
	check(trigger(hana, room, "TalkPrompt") and #t.fxTo(hana.p, "openPlaces", mark) == 1, "a caller by the door, who can be talked to")
	local money = life.money
	res = hana.call("plAnswer", { id = "cafe", call = 1, pick = "b" })
	check(res and res.ok and life.money == money and hana.p:GetAttribute("PlaceStep") == 1, "standing there you do it yourself: nothing is paid yet", res and res.error)
	local function step(k: number)
		return trigger(hana, room, "StepPrompt", function(d)
			return d:GetAttribute("Step") == k
		end)
	end
	step(2)
	check(life.money == money, "the second bit of work first: nothing")
	step(1)
	check(hana.p:GetAttribute("PlaceStep") == 2 and life.money == money, "the first bit")
	step(2)
	check(life.money == money + P.reward(life, "cafe", "pay", true).money and #(o.calls or {}) == 1 and hana.p:GetAttribute("PlaceStep") == nil, "the second: the whole reward", life.money - money)
	money = life.money
	step(1)
	step(2)
	check(life.money == money, "nothing for doing it again")
	check(trigger(hana, room, "FixPrompt") and o.trouble == nil and life.money == money, "the trouble is put right by hand, free")
	t.wait(1.2)
	check(room.live and room.live:FindFirstChild("Trouble") == nil, "and it is gone")
	check(trigger(hana, room, "UsePrompt") and hana.p:GetAttribute("PlaceStep") == 1, "a shift at the till")
	step(1)
	step(2)
	check(o.shift == life.age and life.money > money, "is paid once a year")
	api.leave(hana.p)
	money = life.money
	res = hana.call("plAnswer", { id = "cafe", call = 1, pick = "a" })
	check(res and res.ok and o.calls == nil and life.money - money <= P.reward(life, "cafe", "good", false).money, "from the street: word is sent, half is paid", res and res.error)
	res = hana.call("plAnswer", { id = "cafe", call = 1, pick = "a" })
	check(res and not res.ok, "and not twice", res and res.toast)
	res = hana.call("plPlan", { id = "cafe", key = "high" })
	check(res and res.ok and o.plan == "high" and res.assets.my.places.cafe.plan == "high", "the year's decision")

	print("4. two players")
	check(api.finest("cafe") == hana.p, "Hana's cafe is the finest here")
	api.leave(jun.p)
	Map.lots.cafe.door:FindFirstChild("PlacePrompt").Triggered:Fire(jun.p)
	local at = api.at(jun.p)
	check(at and at.owner == hana.p and not at.mine, "Jun has none: he walks into hers")
	local hers = api.inside[jun.p].room
	Map.lots.cafe.door:FindFirstChild("PlacePrompt").Triggered:Fire(hana.p)
	check(api.inside[hana.p] and api.inside[hana.p].room == hers, "and they stand in the same room")
	o.trouble = 2
	t.wait(1.2)
	money = jun.life.money
	trigger(jun, hers, "FixPrompt")
	trigger(jun, hers, "UsePrompt")
	trigger(jun, hers, "StepPrompt")
	check(o.trouble == 2 and jun.life.money == money and jun.p:GetAttribute("PlaceStep") == nil, "a visitor can't do her work or spend for her")
	res = jun.call("plFix", { id = "cafe" })
	check(res and not res.ok, "nor from a message", res and res.toast)
	res = hana.call("asSell", { id = "cafe" })
	t.wait(1.3)
	check(res and res.ok and api.at(jun.p) == nil and api.at(hana.p) == nil and near(jun, Map.lots.cafe.door.CFrame.Position, 9), "sold: both are on the street before it", res and res.error)
	jun.call("asBuy", { id = "cafe" })
	Map.lots.cafe.door:FindFirstChild("PlacePrompt").Triggered:Fire(jun.p)
	check(api.at(jun.p) and api.at(jun.p).mine, "his own, now")
	mark = t.mark()
	api.leave(jun.p)
	Map.lots.studio.door:FindFirstChild("PlacePrompt").Triggered:Fire(jun.p)
	check(api.at(jun.p) and api.at(jun.p).owner == hana.p, "and hers where he has none")
	api.leave(jun.p)

	-- a party guest: into the very place she is in, even where he has one of his own
	local crew = { id = "c1", members = { 501, 502 } }
	S.Crews = S.Crews or {}
	local realCrew = S.Crews.crewOf
	res = jun.call("plVisit", { user = 501 })
	check(res and not res.ok, "nobody visits who isn't in the party", res and res.error)
	S.Crews.crewOf = function(uid)
		return if uid == 501 or uid == 502 then crew else nil
	end
	hana.call("asBuy", { id = "cafe" })
	api.enter(hana.p, nil, "cafe")
	res = jun.call("asView", {})
	check(res and #res.assets.my.party == 1 and res.assets.my.party[1].user == 501, "MY PLACES lists who of the party is in the city")
	res = jun.call("plVisit", { user = 501 })
	check(res and res.ok and api.at(jun.p) and api.at(jun.p).owner == hana.p and api.at(jun.p).id == "cafe" and api.inside[jun.p].room == api.inside[hana.p].room, "a guest: he stands beside her in her cafe, not in his own", res and res.error)
	-- she leaves the game while he is inside
	api.leave(hana.p)
	api.enter(hana.p)
	res = jun.call("plVisit", { user = 501 })
	check(res and res.ok and api.at(jun.p).id == "home" and api.at(jun.p).owner == hana.p, "a guest at her home", res and res.error)
	local session = S.sessions[hana.p]
	local before = serde.encode("json", hana.life.estate)
	S.sessions[hana.p] = nil
	api.forget(hana.p)
	t.wait(1.6)
	local r = t.rootPos(jun.p)
	check(api.at(jun.p) == nil and r and r.Y > -100, "she leaves the game while he is inside: he is out on the street, not under the city", r and r.Y)
	check(next(api.rooms) == nil, "and her rooms are taken away")
	S.sessions[hana.p] = session
	check(serde.encode("json", hana.life.estate) == before and api.enter(hana.p) and api.at(hana.p).mine, "she comes back: she owns what she owned, and is let in")
	api.leave(hana.p)
	S.Crews.crewOf = realCrew

	print("4b. too little money")
	local function poor(action: string, payload: any, what: string)
		jun.life.money = 1
		local was = serde.encode("json", { jun.life.estate, jun.life.home or 0, jun.life.flags.homeTier or 0 })
		local x = jun.call(action, payload)
		check(x and x.ok == false and type(x.error) == "string" and jun.life.money == 1 and serde.encode("json", { jun.life.estate, jun.life.home or 0, jun.life.flags.homeTier or 0 }) == was, what .. ": refused with a reason, nothing changed", x and (x.error or x.toast))
	end
	poor("asBuy", { id = "holdings" }, "a building")
	poor("asBuy", { id = "cafe" }, "a finer cafe")
	poor("plHome", { id = sim.pack.homes.order[5] }, "a home")
	poor("plRoom", {}, "a room")
	poor("plFinish", {}, "doing the home up")
	poor("plDecor", { id = "cafe", spot = 1, item = "f_statue" }, "a statue")
	P.record(jun.life, "cafe").trouble = 1
	poor("plFix", { id = "cafe" }, "a repair")
	P.record(jun.life, "cafe").trouble = nil

	print("5. what stands there")
	life.money = 9e6
	life.gear.weapon = "w_crystal_longsword_2"
	P.trophy(life, "goblin")
	res = hana.call("plDecor", { id = "home", spot = 1, item = "w_crystal_longsword_2" })
	check(res and res.ok, "a weapon on the rack at home", res and res.error)
	res = hana.call("plDecor", { id = "home", spot = 2, item = "t_goblin" })
	check(res and res.ok and #res.assets.my.trophies >= 1 and #res.assets.my.weapons >= 1, "a trophy beside it", res and res.error)
	api.enter(hana.p)
	room = api.inside[hana.p].room
	-- (the weapon itself is drawn by whoever looks at it, client/WeaponRacks: tests/weapon_racks_check)
	local pieces, blade = 0, false
	for _, d in room.live:GetDescendants() do
		if d.Name == "SetPiece" then
			pieces += 1
		elseif d:GetAttribute("Hang") == "w_crystal_longsword_2" then
			blade = d:HasTag("WeaponRack")
		end
	end
	check(pieces == 2 and blade, "both stand there, the real weapon among them", pieces .. " / " .. tostring(blade))
	local rack = room.plan.rackPart
	check(rack and string.find(rack:GetAttribute("Hang") or "", "w_crystal_longsword_2", 1, true) == 1, "and what you own hangs on the rack at home", rack and rack:GetAttribute("Hang"))
	for _ = 1, 3 do
		hana.call("plRoom", {})
	end
	t.wait(1.3)
	check(P.home(life).rooms == 3 and api.inside[hana.p] and api.inside[hana.p].room.rooms == 3 and api.forgeTier(hana.p) >= 2, "three rooms added while you stand there: the home is built again around you")
	-- how it is done up and its colours: at once, round everybody who is in it
	local wasParts = #api.inside[hana.p].model:GetDescendants()
	local okJ, whyJ = api.enter(jun.p, hana.p, "home")
	local stood = hana.p.Character:FindFirstChild("HumanoidRootPart").CFrame.Position
	local won = life.money
	res = hana.call("plFinish", {})
	t.wait(0.1)
	local in1 = api.inside[hana.p]
	check(res and res.ok and P.finishOf(life) == 1 and life.money == won - P.FINISH[1].price, "the home is done up, for its price", res and res.error)
	check(in1 and #in1.model:GetDescendants() > wasParts + 10, "it shows at once")
	check((hana.p.Character:FindFirstChild("HumanoidRootPart").CFrame.Position - stood).Magnitude < 2, "and you stand where you stood")
	check(not okJ or (api.inside[jun.p] and api.inside[jun.p].room == in1.room and not api.inside[jun.p].mine), "a guest stays inside with you", whyJ)
	res = hana.call("plLook", { look = "night" })
	t.wait(0.1)
	local wall = api.inside[hana.p] and api.inside[hana.p].model:FindFirstChild("Wall")
	check(res and res.ok and P.lookOf(life) == "night" and wall and wall.Color.B > wall.Color.R, "its colours change at once, for nothing", res and res.error)
	res = hana.call("plLook", { look = "rainbow" })
	check(res and not res.ok and P.lookOf(life) == "night", "only colours from the list", res and res.error)
	hana.call("plFinish", {})
	hana.call("plFinish", {})
	res = hana.call("plFinish", {})
	check(res and not res.ok and P.finishOf(life) == 3, "three steps, no more", res and res.error)
	api.leave(jun.p)
	S.HunterForge.openFor(hana.p)
	local v = hana.call("fgOpen", {})
	check(v and v.forge and v.forge.away ~= nil or v.forge.at ~= nil, "and the forge answers")
	res = hana.call("plHome", { id = sim.pack.homes.order[6] })
	check(res and res.ok and P.home(life).tier == 6 and P.home(life).rooms == 3, "a new home: the rooms move with you", res and res.error)
	t.wait(1.3)
	check(api.inside[hana.p] and api.inside[hana.p].tier == 6, "and you stand in it")
	api.leave(hana.p)
	check(near(hana, Map.lots.home_estate.door.CFrame.Position, 9), "the estate has a lot of its own")
	res = hana.call("plSellHome", {})
	check(res and res.ok and life.home == nil and P.home(life).tier == 0, "sold: a rented room again", res and res.error)

	print("5b. old saves with houses and buildings")
	local mine, roomsWas = life.estate, life.flags.homeTier
	for _, id in sim.pack.homes.order do
		local old = { home = { id = id, since = 24 }, flags = { homeTier = 2 }, estate = { owned = { workshop = { tier = 2 }, cafe = { tier = 1 }, guild_tower = { tier = 3 }, clinic = { tier = 1, shut = true } }, relics = { deep_heart = true } } }
		local back = serde.decode("json", serde.encode("json", old))
		for k, v in back do
			if k == "flags" then
				life.flags.homeTier = v.homeTier
			else
				life[k] = v
			end
		end
		local paid = life.money
		P.migrate(life)
		P.migrate(life)
		check(P.home(life).id == id and P.home(life).rooms == 2 and P.tier(life, "workshop") == 2 and P.tier(life, "cafe") == 1 and P.tier(life, "guild_tower") == 3 and P.record(life, "clinic") ~= nil and life.estate.relics.deep_heart and life.money >= paid, id .. ": the house, its rooms, all four buildings and the relic are still theirs")
	end
	check(api.enter(hana.p, nil, "guild_tower") and api.inside[hana.p].tier == 3, "and the old guild tower opens at its tier")
	api.leave(hana.p)
	life.home, life.estate, life.flags.homeTier = nil, mine, roomsWas

	print("6. saved, and the next life")
	local ok, text = pcall(serde.encode, "json", life.estate)
	check(ok, "what is owned can be saved", text)
	if ok then
		life.estate = serde.decode("json", text)
		check(P.tier(life, "workshop") == 2 and P.decorOf(life, "home")[2] == "t_goblin" and api.enter(hana.p, nil, "workshop"), "and loaded: the workshop opens")
	end
	life.alive = false
	t.wait(1.3)
	check(api.at(hana.p) == nil, "a life that is over stands in nobody's rooms")
	finished = true
end)
if not finished then
	print("places_live_check: DID NOT FINISH")
	process.exit(1)
end
