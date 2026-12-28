--[[
	JEJU PLAYED AS A STORY (server/HunterLive/IslandActs; Games/BitLeveling/IslandStory, ARC.jeju).
		lune run tests/island_jeju_check
	  1. act one, ash on the water, by a crew: the ferry and her people, the film when the mountain opens, stones
	     that set the deck on fire (one is left to burn), somebody in a box, somebody over the rail; one comes
	     late, one goes home, one falls over the side; the quay by the most votes; the village held
	  2. the same alone, by the divers' cave: every fire put out, the heartstone in reach, a house more on fire
	  3. called off on the water; everybody leaves the boat
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_jeju_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 6, "healer" }, { "Ari", 503, 6, "mage" }, { "Bo", 504, 6, "tanker" } }, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari, bo = t.who[1], t.who[2], t.who[3], t.who[4]
	local A, E = S.HunterLive.arcs, S.HunterLive.events
	local Vector3 = t.Vector3
	local R = A.islands
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	local Story = t.h.require(t.h.sharedRoot.Games.BitLeveling.IslandStory)
	local T = Story.ARC.jeju
	for _, w in t.who do
		t.walk(w)
	end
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
	local function sail(who: { any }): any
		check(E.start("jeju", { wait = 2, rank = 6 }) ~= nil, "Jeju is called from the mod menu")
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
			local r = w.call("hwArcJoin", { arc = "jeju" })
			check(r.ok, w.name .. " takes the ferry", r.error)
		end
		return run
	end
	local function kill(list: any)
		for _, m in table.clone(list) do
			-- (some of them are gone within the same second: an ember that has burned down)
			pcall(function()
				if m.hum.Health > 0 then
					m.hum.Health = 0
				end
			end)
		end
	end
	local function view(w: any): any
		local v = {}
		R.run.ev.view = nil
		E.KINDS.jeju.view(R.run.ev, w.p, v)
		return v
	end
	local function safe(w: any): boolean
		return (S.HunterLive.people.walking[w.p].invulnUntil or 0) > vnow()
	end
	local NAMES = {}
	for _, one in T.cast do
		table.insert(NAMES, one.name)
	end
	local function left(): string
		local out = {}
		for _, name in { "RideBoat", "ReliefBox", "LandBoard", "DeckRadio", "LeftBehind", "CapeBoat", "Relief Hunter", "HouseFire", table.unpack(NAMES) } do
			local n = #t.named(name)
			if n > 0 then
				table.insert(out, name .. " x" .. n)
			end
		end
		return table.concat(out, ", ")
	end
	-- (somebody runs to the next fire on deck and puts it out)
	local function smother(ops: any, w: any): boolean
		for _, f in ops.acts.boat().fires do
			if f.state == "burns" then
				t.put(w.p, f.at + Vector3.new(1.5, 3, 1.5))
				if ops.use(w.p, f.thing) then
					return true
				end
			end
		end
		return false
	end

	print("1. ash on the water, by a crew")
	local m0 = t.mark()
	local run = sail({ hana, jun, bo })
	if not run then
		check(false, "the island stands")
		return
	end
	local ops, ev, X = run.ops, run.ev, run.ops.acts
	check(#t.named("RideBoat") == 1 and X.riding() and ev.phase == "call", "they stand on the deck of the ferry, and the operation waits")
	local seas = t.fxTo(hana.p, "sea", m0)
	check(#seas == 1 and seas[1].arc == "jeju", "her own screen has the sea go by, with ash in it")
	local deckY = t.rootPos(hana.p).Y
	check(deckY > 8 and deckY < 12 and A.onIsland(t.rootPos(hana.p)), "on her deck, in the island's own water", deckY)
	check(X.who.baek ~= nil and X.who.ko ~= nil and X.who.yuna ~= nil and X.who.boram == nil and X.who.oh == nil, "three people with a name sail with them; nobody has seen the other two yet")
	check(#t.named("ReliefBox") == #T.ride.boxes, "the nurse's boxes stand on deck", #t.named("ReliefBox"))
	check(string.find(tostring(view(hana).objective), "Talk to the people on deck", 1, true) ~= nil, "the HUD says what there is to do", view(hana).objective)
	local heard: { [string]: boolean } = {}
	local function listen(seconds: number)
		for _ = 1, seconds do
			t.wait(1)
			for _, name in { "DeckRadio", table.unpack(NAMES) } do
				local line = said(name)
				if line then
					heard[line] = true
				end
			end
		end
	end
	local talk = X.who.ko.thing
	t.put(bo.p, talk.at + Vector3.new(-2, 0, 3))
	check(ops.use(bo.p, talk) and said("Mason Ko") == T.ride.talk.ko[1], "somebody who is spoken to answers", said("Mason Ko"))
	t.put(bo.p, run.origin + Vector3.new(40, 0, 1290))
	listen(2)
	check(t.rootPos(bo.p).Y > 8 and math.abs(t.rootPos(bo.p).X - run.origin.X) < 12, "over the side: they have him back on deck")
	check(X.vote(hana.p, "cave"), "she may choose whenever she likes")
	for _ = 1, 40 do
		if X.filmed.crossing then
			break
		end
		listen(1)
	end
	local seen = #films(hana.p, m0) == 1 and #films(bo.p, m0) == 1 and #films(jun.p, m0) == 1
	check(seen, "the mountain opens: everyone aboard sees the same film, once")
	local f1 = films(hana.p, m0)[1] or {}
	check(f1.film == "crossing" and f1.story == "jeju" and f1.hold <= Story.FILM_MOST and f1.title == "JEJU", "eight seconds at most, with its name", f1.hold)
	check(X.filming() and safe(hana) and safe(jun), "nobody can be hurt while it runs")
	local leftAt = X.sail(vnow())
	listen(5)
	check(math.abs(X.sail(vnow()) - leftAt) < 1.5, "and the ride's own clock waits for it", leftAt .. " / " .. X.sail(vnow()))
	listen(4)
	check(not X.filming(), "it is over")
	-- the stones
	local m1 = t.mark()
	local late, out, told = nil, 0, false
	for k = 1, 40 do
		listen(1)
		local burning = 0
		for _, f in X.boat().fires do
			burning += if f.state == "burns" then 1 else 0
		end
		if burning > 0 and not told then
			told = true
			local v = view(hana)
			check(string.find(v.objective, "Fire on deck", 1, true) ~= nil and #v.marks >= 1 and v.markNames[1] == "Fire", "a fire on deck: everyone is told what to do and where", v.objective)
		end
		if k == 5 then
			late = ari.call("hwArcJoin", { arc = "jeju" })
		elseif k == 7 then
			R.home(jun.p, "Jun goes home.")
		end
		-- (four of the five; the last one is let burn)
		if out < 4 and told and smother(ops, if out % 2 == 0 then hana else bo) then
			out += 1
		end
		if X.boat().judged then
			break
		end
	end
	check(#X.boat().fires == #T.ride.fires and out == 4 and X.count.deck == 4, "five stones come down on her; four fires are put out", #X.boat().fires .. " / " .. out)
	check(#t.fxTo(hana.p, "stone", m1) == 5 and #t.fxTo(bo.p, "hiss", m1) == 4, "everyone sees each of them fall, and each fire go out")
	check(X.gone.medicine == true and not X.saved.medicine, "what the last one ate is gone: not all of the medicine is left")
	local burnt = 0
	for _, b in X.boat().boxes do
		burnt += if b.burnt then 1 else 0
	end
	check(burnt == 1, "one box is coal now", burnt)
	check(late and late.ok and t.rootPos(ari.p).Y > 8 and string.find(late.toast, "aboard the Mandarin", 1, true) ~= nil, "Ari comes a little late: on the deck with the others", late and (late.error or late.toast))
	check(not A.onIsland(t.rootPos(jun.p)), "Jun goes home from the boat")
	for _ = 1, 30 do
		if X.who.oh then
			break
		end
		listen(1)
	end
	check(X.who.boram ~= nil and #t.named("Boram") == 1, "somebody climbs out of a box")
	check(X.who.oh ~= nil and #t.named("Granny Oh") == 1, "and somebody comes over the rail, out of the sea")
	check(X.vote(bo.p, "quay") and X.vote(ari.p, "quay"), "the others are for the quay")
	check(string.find(tostring(view(ari).objective), "THE QUAY 2, THE CAVE 1", 1, true) ~= nil, "the HUD counts", view(ari).objective)
	local m2 = t.mark()
	for _ = 1, 30 do
		if not X.riding() then
			break
		end
		listen(1)
	end
	check(not X.riding() and ev.phase == "raid" and ops.stage == 1 and X.landed == "quay", "she lands where most of them said: the quay")
	check(#t.fxTo(hana.p, "curtain", m2) == 1, "the screen goes dark for the step ashore")
	local lines = 0
	for _ in heard do
		lines += 1
	end
	check(lines >= 7, "between them they said what is known", lines)
	t.wait(3)
	check((t.rootPos(hana.p) - run.entry).Magnitude < 20 and (t.rootPos(ari.p) - run.entry).Magnitude < 20, "they stand on the quay")
	check(#t.named("RideBoat") == 0 and #t.named("ReliefBox") == 0 and #t.named("Relief Hunter") == 0 and #t.named("Granny Oh") == 0, "the ferry is behind them, and Granny Oh is back in the sea", left())
	check(#t.named("Nurse Yuna") == 1 and #t.named("Mason Ko") == 1 and #t.named("Boram") == 1 and #t.named("Captain Baek") == 1, "the others are ashore, the girl too")
	check((X.who.yuna.at - run.camp).Magnitude < 40, "the nurse is in the camp")
	t.put(hana.p, X.who.yuna.at + Vector3.new(2, 3, 2))
	check(ops.use(hana.p, X.who.yuna.thing) and said("Nurse Yuna") == T.places.yuna.lost[1], "and she remembers the boxes that burned", said("Nurse Yuna"))
	check(string.find(tostring(view(hana).objective), "Help the people on the quay aboard (0 of 4)", 1, true) ~= nil, "first the people who waited there", view(hana).objective)
	local helped = 0
	for _, one in table.clone(X.folk) do
		if helped < 3 then
			t.put(hana.p, one.at + Vector3.new(2, 3, 1))
			helped += if ops.use(hana.p, one.thing) then 1 else 0
		end
	end
	check(helped == 3 and X.count.quay == 3, "three of the four are helped aboard", helped)
	local houses = 0
	for _, f in ops.fires do
		houses += 1
	end
	check(houses == 3 and ev.data.n == 3, "three houses burn", houses)
	for _ = 1, 25 do
		if #ops.groups.camp.list > 0 then
			break
		end
		t.wait(1)
	end
	local first = #ops.groups.camp.list
	check(first >= 9 * 2 + 2 * 2 + 5 - 1, "the swarm saw the boat: the first of it is bigger by five", first)
	check(R.fell(bo.p, bo.p.Character:FindFirstChildOfClass("Humanoid")) and A.onIsland(t.rootPos(bo.p)), "a fall in the village: the medics bring him round")
	local function village()
		for _ = 1, 160 do
			if ops.stage ~= 1 then
				break
			end
			kill(ops.groups.camp.list)
			for _, f in table.clone(ops.fires) do
				t.put(hana.p, f.at + Vector3.new(3, 2, 3))
				ops.use(hana.p, f)
			end
			t.wait(1)
		end
	end
	village()
	check(ops.stage == 2 and X.act == 2, "the fires are out and the village is held: act one is over")
	check(X.saved.quay and not X.gone.quay, "who was saved is remembered")
	t.wait(2)
	local gear = (hana.life.gear or {}).neck
	check(gear == "wr_deep_pearl_cord", "Granny Oh hangs a pearl round her neck, and she wears it", gear)
	local dress = S.HunterLive.people.walking[hana.p].dress or ""
	local shown = dress:find("deep_pearl") ~= nil
	for _, q in hana.p.Character:GetDescendants() do
		shown = shown or q:GetAttribute("Accessory") == "acc_deep_pearl" or q.Name == "acc_deep_pearl"
	end
	check(shown, "and it shows on her body")
	check((jun.life.gear or {}).neck ~= "wr_deep_pearl_cord", "Jun went home: nothing for him")
	local sofar = tostring(X.sofar())
	check(string.find(sofar, "3 of 4 from the quay", 1, true) ~= nil and string.find(sofar, "landed at the quay", 1, true) ~= nil and string.find(sofar, "Lost: the medicine", 1, true) ~= nil, "and whoever comes late is told: " .. sofar)
	local r3 = jun.call("hwArcJoin", { arc = "jeju" })
	check(r3.ok and (t.rootPos(jun.p) - run.camp).Magnitude < 30 and string.find(r3.toast, "3 of 4", 1, true) ~= nil, "Jun comes back: he is put down in the camp, with the others", r3.error or r3.toast)
	R.stop()
	t.wait(6)
	check(left() == "" and R.run == nil, "called off: nothing of the story is left", left())
	check(#t.h.errors == 0, "no errors", t.h.errors[1])

	print("2. alone, by the divers' cave")
	t.wait(5)
	local m4 = t.mark()
	run = sail({ hana })
	if not run then
		check(false, "the island stands again")
		return
	end
	ops, ev, X = run.ops, run.ev, run.ops.acts
	local began = vnow()
	check(X.vote(hana.p, "cave"), "she chooses at once")
	local mine = 0
	for _ = 1, 70 do
		t.wait(1)
		if smother(ops, hana) then
			mine += 1
		end
		if not X.riding() then
			break
		end
	end
	check(mine == 5 and X.saved.medicine == true, "alone she can put out all five: the medicine is saved", mine)
	check(#films(hana.p, m4) == 1, "she sees the film")
	check(not X.riding() and X.landed == "cave" and vnow() - began < 66, "and lands without waiting for anybody", vnow() - began)
	t.wait(3)
	local spot = run.at(-488, 634, 4, 2)
	check((t.rootPos(hana.p) - spot).Magnitude < 14, "at the divers' cave", (t.rootPos(hana.p) - spot).Magnitude)
	check(#t.named("LeftBehind") == 1 and X.gone.quay == true, "nobody is on the quay any more: a suitcase and a lamp")
	local sun = X.folk[1]
	check(sun ~= nil and #t.named("Auntie Sun") == 1, "a diver with a hurt leg sits by the water")
	t.put(hana.p, sun.at + Vector3.new(2, 3, 0))
	check(ops.use(hana.p, sun.thing) and X.saved.sun == true, "she helps her aboard")
	-- the heartstone lies in the open, and the harbour's grandfather can be woken before anything else
	local heart = nil
	for _, s in ops.stones do
		if string.find(s.name, "divers' cave", 1, true) then
			heart = s
		end
	end
	check(heart ~= nil and (heart.at - spot).Magnitude < 30, "and a heartstone lies there, with nobody guarding it", heart and (heart.at - spot).Magnitude)
	t.put(hana.p, heart.at + Vector3.new(2, 3, 0))
	check(ops.use(hana.p, heart.thing) and ops.carry[hana.p] ~= nil, "she takes it on her shoulder")
	t.wait(12)
	check(#ev.monsters == 0 and ops.stage == 1, "the village's fight waits for her")
	local g = ops.goals[1]
	t.put(hana.p, g.socket.at + Vector3.new(2, 0, 2))
	check(ops.use(hana.p, g.socket) and g.state == "done", "the harbour's grandfather is awake before the fires are out")
	t.wait(4)
	check(#ev.monsters > 0, "now they come")
	check(ev.data.n == 4, "and the village had to wait: four houses burn", ev.data.n)
	check(E.start("islandNext") ~= nil and ops.stage == 2, "the mod menu goes on to act two")
	check(E.start("islandEnd") ~= nil, "and ends it")
	t.wait(6)
	check(left() == "" and R.run == nil, "nothing of the story is left", left())

	print("3. called off on the water; nobody aboard")
	run = sail({ hana, bo })
	t.wait(38)
	check(#run.ops.acts.boat().fires > 0, "stones come down")
	R.stop()
	t.wait(4)
	check(left() == "" and not A.onIsland(t.rootPos(hana.p)) and not A.onIsland(t.rootPos(bo.p)), "everyone is home, and nothing is left at sea", left())
	run = sail({ hana })
	t.wait(10)
	R.home(hana.p, "Home again.")
	for _ = 1, 130 do
		if run.ev.phase == "raid" then
			break
		end
		t.wait(1)
	end
	check(run.ev.phase == "raid" and run.ops.acts.landed == "quay", "everybody left the boat: she still lands, at the quay")
	R.stop()
	t.wait(4)
	check(left() == "", "nothing is left", left())
	check(#t.h.errors == 0, "no errors", t.h.errors[1])
end)
