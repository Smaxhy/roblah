--[[
	SALTWIND PLAYED AS A STORY (server/HunterLive/IslandActs; Games/BitLeveling/IslandStory).
		lune run tests/island_acts_check
	  1. act one, the crossing, by a crew: the boat and her people, the ones in the water, one goes over the
	     side, one comes late, one goes home; the film; the pier by the most votes; the landing held
	  2. the same alone, by the cape: quicker, somebody else to meet, the pier empty; the arc ends early
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_acts_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 6, "healer" }, { "Ari", 503, 6, "mage" }, { "Bo", 504, 6, "tanker" } }, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari, bo = t.who[1], t.who[2], t.who[3], t.who[4]
	local A, E = S.HunterLive.arcs, S.HunterLive.events
	local Vector3 = t.Vector3
	local R = A.islands
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	local Story = t.h.require(t.h.sharedRoot.Games.BitLeveling.IslandStory)
	local T = Story.ARC.saltwind
	for _, w in t.who do
		t.walk(w)
	end
	-- (every film the server sent somebody)
	local function films(p: any, mark: any): { any }
		local out = {}
		for _, d in t.fxTo(p, "kind", mark) do
			if d.fx == "cine" and d.kind == "islandFilm" then
				table.insert(out, d)
			end
		end
		return out
	end
	local function said(name: string): string?
		for _, m in t.named(name) do
			local g = m:FindFirstChild("Saying", true)
			if g then
				return g.Line.Text
			end
		end
		return nil
	end
	local function sail(who: { any }, opts: any?): any
		local o = { wait = 2, rank = 6 }
		for k, v in opts or {} do
			o[k] = v
		end
		check(E.start("saltwind", o) ~= nil, "Saltwind is called from the mod menu")
		for _ = 1, 90 do
			if R.run and R.run.ev then
				break
			end
			t.wait(1)
		end
		local run = R.run
		if not run or not run.ev then
			return nil
		end
		for _, w in who do
			local r = w.call("hwArcJoin", { arc = "saltwind" })
			check(r.ok, w.name .. " takes the boat", r.error)
		end
		return run
	end
	local function kill(list: any)
		for _, m in table.clone(list) do
			if m.hum.Health > 0 then
				m.hum.Health = 0
			end
		end
	end
	local function view(w: any): any
		local v = {}
		R.run.ev.view = nil
		E.KINDS.saltwind.view(R.run.ev, w.p, v)
		return v
	end
	local function safe(w: any): boolean
		return (S.HunterLive.people.walking[w.p].invulnUntil or 0) > vnow()
	end
	-- (nothing of the story is left: the boat, the rafts, the people, the boards)
	local function left(): string
		local out = {}
		for _, name in { "RideBoat", "Adrift", "LandBoard", "DeckRadio", "LeftBehind", "CapeBoat", "Relief Hunter", "Captain Ros", "Miss Maud", "Tilda", "Doctor Corin", "Old Hollis", "Min", "Birk" } do
			local n = #t.named(name)
			if n > 0 then
				table.insert(out, name .. " x" .. n)
			end
		end
		return table.concat(out, ", ")
	end

	print("1. the crossing, by a crew")
	local m0 = t.mark()
	local run = sail({ hana, jun, bo })
	if not run then
		check(false, "the island stands")
		return
	end
	local ops, ev, X = run.ops, run.ev, run.ops.acts
	check(#t.named("RideBoat") == 1 and X.riding() and ev.phase == "call", "they stand on the deck of a boat, and the operation waits")
	check(#t.fxTo(hana.p, "sea", m0) == 1, "her own screen has the sea go by")
	local deckY = t.rootPos(hana.p).Y
	check(deckY > 8 and deckY < 12 and A.onIsland(t.rootPos(hana.p)), "on her deck, in the island's own water", deckY)
	local folk = 0
	for _, id in { "ros", "maud", "tilda", "corin" } do
		folk += if X.who[id] and X.who[id].r.model.Parent then 1 else 0
	end
	check(folk == 4, "four people with a name sail with them", folk)
	check(string.find(tostring(view(hana).objective), "Talk to the people on deck", 1, true) ~= nil, "the HUD says what there is to do", view(hana).objective)
	local heard: { [string]: boolean } = {}
	local function listen(seconds: number)
		for _ = 1, seconds do
			t.wait(1)
			for _, name in { "Captain Ros", "Miss Maud", "Tilda", "Doctor Corin", "DeckRadio", "Citizen", "Old Hollis" } do
				local line = said(name)
				if line then
					heard[line] = true
				end
			end
		end
	end
	-- Bo stops to talk to Tilda; he falls over the side
	local talk = X.who.tilda.thing
	t.put(bo.p, talk.at + Vector3.new(-3, 0, 0))
	check(ops.use(bo.p, talk) and said("Tilda") == T.ride.talk.tilda[1], "somebody who is spoken to answers", said("Tilda"))
	t.put(bo.p, run.origin + Vector3.new(90, 0, 1560))
	listen(2)
	check(t.rootPos(bo.p).Y > 8 and math.abs(t.rootPos(bo.p).X - run.origin.X - 60) < 12, "over the side: they have him back on deck")
	listen(16)
	check(X.sail(vnow()) > 50, "nobody is hurried")
	-- the people in the water
	listen(7)
	local inWater = 0
	for _, f in t.named("Adrift") do
		inWater += 1
	end
	check(inWater == 1 and string.find(tostring(view(hana).objective), "People in the water", 1, true) ~= nil and #view(hana).marks == 1, "somebody drifts by, and everyone is told where", view(hana).objective)
	local function ring(w: any): boolean
		for _, th in ops.things do
			if th.part.Name == "Ring" and not th.used and th.at then
				t.put(w.p, Vector3.new(run.origin.X + 60 + (if th.at.X > run.origin.X + 60 then 7 else -7), deckY, math.clamp(th.at.Z, run.origin.Z + 1535, run.origin.Z + 1568)))
				if ops.use(w.p, th) then
					return true
				end
			end
		end
		return false
	end
	check(not ring(hana), "too far off yet for a throw")
	local got, late = 0, nil
	for k = 1, 22 do
		if k == 3 then
			late = ari.call("hwArcJoin", { arc = "saltwind" })
		elseif k == 9 then
			R.home(jun.p, "Jun goes home.")
		end
		-- (the last one is let go by)
		if got < 3 and ring(if k % 2 == 0 then hana else bo) then
			got += 1
		end
		listen(1)
		if X.filmed.crossing then
			break
		end
	end
	check(late and late.ok and t.rootPos(ari.p).Y > 8 and string.find(late.toast, "aboard the Tern", 1, true) ~= nil, "Ari comes a little late: on the deck with the others", late and (late.error or late.toast))
	check(not A.onIsland(t.rootPos(jun.p)), "Jun goes home from the boat")
	check(got == 3 and X.count.water == 3, "three of the four are hauled aboard", got .. " / " .. tostring(X.count.water))
	check(#t.fxTo(hana.p, "ring", m0) == 3 and #t.fxTo(bo.p, "ring", m0) == 3, "everyone sees each ring fly")
	local wet = 0
	for _, f in ops.acts.boat().adrift do
		wet += if f.state == "saved" and f.r.model.PrimaryPart.CFrame.Position.Y > 8 then 1 else 0
	end
	check(wet == 3, "they stand on deck", wet)
	-- the choice
	check(X.vote(hana.p, "cape") and X.vote(bo.p, "pier"), "one is for the cape, one for the pier")
	local m1 = t.mark()
	for _ = 1, 12 do
		if #films(hana.p, m1) > 0 or X.filmed.crossing then
			break
		end
		listen(1)
	end
	local seen = #films(hana.p, m0) == 1 and #films(bo.p, m0) == 1 and #films(ari.p, m0) == 1 and #films(jun.p, m0) == 0
	check(seen, "the island comes out of the haze: everyone aboard sees the same film, once")
	local f1 = films(hana.p, m0)[1] or {}
	check(f1.film == "crossing" and f1.hold <= Story.FILM_MOST and f1.title == "SALTWIND ISLAND", "eight seconds at most, with its name", f1.hold)
	check(X.filming() and safe(hana) and safe(ari), "nobody can be hurt while it runs")
	local leftAt = X.sail(vnow())
	listen(6)
	check(math.abs(X.sail(vnow()) - leftAt) < 1.5, "and the ride's own clock waits for it", leftAt .. " / " .. X.sail(vnow()))
	listen(3)
	check(not X.filming() and X.vote(ari.p, "pier"), "Ari is for the pier")
	check(string.find(tostring(view(ari).objective), "THE PIER 2, THE CAPE 1", 1, true) ~= nil, "the HUD counts", view(ari).objective)
	local m2 = t.mark()
	for _ = 1, 30 do
		if not X.riding() then
			break
		end
		listen(1)
	end
	check(not X.riding() and ev.phase == "raid" and ops.stage == 1 and X.landed == "pier", "she lands where most of them said: the pier")
	check(#t.fxTo(hana.p, "curtain", m2) == 1, "the screen goes dark for the step ashore")
	local lines = 0
	for _ in heard do
		lines += 1
	end
	check(lines >= 8, "between them they said what is known", lines)
	t.wait(3)
	check((t.rootPos(hana.p) - run.entry).Magnitude < 20 and (t.rootPos(ari.p) - run.entry).Magnitude < 20, "they stand on the pier")
	check(#t.named("RideBoat") == 0 and #t.named("Adrift") == 0 and #t.named("Relief Hunter") == 0 and #t.named("Miss Maud") == 0, "the boat is gone, and Miss Maud with it", left())
	check(#t.named("Doctor Corin") == 1 and #t.named("Tilda") == 1 and #t.named("Captain Ros") == 1, "the others are ashore")
	check((X.who.corin.at - run.camp).Magnitude < 40, "the doctor is in the camp")
	-- the people on the pier
	check(string.find(tostring(view(hana).objective), "Help the people on the pier aboard (0 of 4)", 1, true) ~= nil, "first the people who waited there", view(hana).objective)
	check(#ev.monsters == 0, "the first wave isn't here yet")
	local helped = 0
	for _, one in table.clone(X.folk) do
		if helped < 3 then
			t.put(hana.p, one.at + Vector3.new(2, 3, 1))
			helped += if ops.use(hana.p, one.thing) then 1 else 0
		end
	end
	check(helped == 3 and X.count.pier == 3, "three of the four are helped aboard", helped)
	t.wait(7)
	for _ = 1, 14 do
		if #ev.monsters > 0 then
			break
		end
		t.wait(1)
	end
	local first = #ops.groups.camp.list
	check(first >= 11 + 2 * 2 + 1 + 4 - 1, "the swarm saw the boat: the first wave is bigger by four", first)
	-- somebody falls on the way up
	check(R.fell(bo.p, bo.p.Character:FindFirstChildOfClass("Humanoid")) and A.onIsland(t.rootPos(bo.p)), "a fall in the landing: the medics bring him round")
	local waves = {}
	for _ = 1, 160 do
		if ops.stage ~= 1 then
			break
		end
		waves[ev.data.wave] = math.max(waves[ev.data.wave] or 0, #ops.groups.camp.list)
		kill(ops.groups.camp.list)
		t.wait(1)
	end
	check(ops.stage == 2 and X.act == 2, "four waves broken: act one is over")
	check((waves[2] or 99) <= 11 + 2 * 2 + 2 - 4 + 1, "and the second wave was smaller by four", waves[2])
	check(X.saved.pier and X.saved.water and not X.gone.pier, "who was saved is remembered")
	-- what the act leaves them with: seen on them at once, once for a record
	t.wait(2)
	local gear = (hana.life.gear or {}).neck
	check(gear == "wr_tern_whistle", "Captain Ros hangs a whistle round her neck, and she wears it", gear)
	local shown = false
	for _, q in hana.p.Character:GetDescendants() do
		shown = shown or q:GetAttribute("Accessory") == "acc_cord_choker" or q.Name == "acc_cord_choker"
	end
	check(shown or (S.HunterLive.people.walking[hana.p].dress or ""):find("tern_whistle") ~= nil or (S.HunterLive.people.walking[hana.p].dress or ""):find("acc_cord_choker") ~= nil, "and it shows on her body")
	check((jun.life.gear or {}).neck ~= "wr_tern_whistle", "Jun went home: nothing for him")
	check(string.find(X.sofar(), "3 of 4 from the pier", 1, true) and string.find(X.sofar(), "3 of 4 from the water", 1, true) and string.find(X.sofar(), "landed at the pier", 1, true) ~= nil, "and whoever comes late is told: " .. tostring(X.sofar()))
	local r3 = jun.call("hwArcJoin", { arc = "saltwind" })
	check(r3.ok and (t.rootPos(jun.p) - run.camp).Magnitude < 30 and string.find(r3.toast, "3 of 4", 1, true) ~= nil, "Jun comes back: he is put down in the camp, with the others", r3.error or r3.toast)
	check(#t.named("Citizen") == 0 or #X.folk == 0, "nobody is left standing on the pier")
	R.stop()
	t.wait(6)
	check(left() == "" and R.run == nil, "called off: nothing of the story is left", left())
	check(#t.h.errors == 0, "no errors", t.h.errors[1])

	print("2. the crossing, alone, by the cape")
	t.wait(5)
	local m4 = t.mark()
	run = sail({ hana })
	if not run then
		check(false, "the island stands again")
		return
	end
	ops, ev, X = run.ops, run.ev, run.ops.acts
	local began = vnow()
	check(#t.named("LandBoard") == 0, "no boards on deck")
	check(not hana.call("hwArcPick", { id = "moon" }).ok, "nowhere else can be picked")
	check(hana.call("hwArcPick", { id = "cape" }).ok and X.boat().votes[hana.p] == "cape", "she chooses at once, on the card")
	local mine = 0
	for _ = 1, 60 do
		if ring(hana) then
			mine += 1
		end
		if X.filmed.crossing then
			break
		end
		t.wait(1)
	end
	check(mine == 4, "alone she can reach all four in the water", mine)
	check(#films(hana.p, m4) == 1, "she sees the film")
	for _ = 1, 30 do
		if not X.riding() then
			break
		end
		t.wait(1)
	end
	check(X.landed == "cape" and vnow() - began < 68, "and lands without waiting for anybody", vnow() - began)
	t.wait(3)
	local cape = run.at(906, 838, 4, 2)
	check((t.rootPos(hana.p) - cape).Magnitude < 14, "at the cape")
	check(#t.named("LeftBehind") == 1 and X.gone.pier == true, "nobody is on the pier any more: a suitcase and a lamp")
	local old = X.folk[1]
	check(old ~= nil and #t.named("Old Hollis") == 1, "an old man with a lamp is on the sand")
	t.put(hana.p, old.at + Vector3.new(2, 3, 0))
	check(ops.use(hana.p, old.thing) and X.saved.hollis == true, "she helps him aboard")
	t.wait(20)
	check(#ev.monsters == 0 and ops.stage == 1, "the first wave waits for her")
	t.put(hana.p, run.camp + Vector3.new(120, 4, 0))
	t.wait(3)
	check(#ev.monsters > 0, "until she is there")
	check(#t.named("Old Hollis") == 0, "the old man is away")
	check(E.start("islandNext") ~= nil and ops.stage == 2, "the mod menu goes on to act two")
	check(E.start("islandEnd") ~= nil, "and ends it")
	t.wait(6)
	check(left() == "" and R.run == nil, "nothing of the story is left", left())

	print("3. called off on the boat; nobody aboard")
	run = sail({ hana, bo })
	t.wait(30)
	check(#t.named("Adrift") > 0, "people are in the water")
	R.stop()
	t.wait(4)
	check(left() == "" and not A.onIsland(t.rootPos(hana.p)) and not A.onIsland(t.rootPos(bo.p)), "everyone is home, and nothing is left at sea", left())
	run = sail({ hana })
	t.wait(10)
	R.home(hana.p, "Home again.")
	for _ = 1, 120 do
		if run.ev.phase == "raid" then
			break
		end
		t.wait(1)
	end
	check(run.ev.phase == "raid" and run.ops.acts.landed == "pier", "everybody left the boat: she still lands, at the pier")
	R.stop()
	t.wait(4)
	check(left() == "", "nothing is left", left())
	check(#t.h.errors == 0, "no errors", t.h.errors[1])
end)
