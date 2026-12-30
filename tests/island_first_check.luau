--[[
	THE FIRST QUIET VISIT TO AN ISLAND (server/HunterLive/IslandFirst; Games/BitLeveling/IslandArcs DAY.<id>.first).
		lune run tests/island_first_check
	  1. every island with day boats has one: who asks, what for, a thing to do at once, a weapon at the end; short words
	  2. Jeju, a D-rank: greeted once, the card says what is next and where; nobody is talked to out of turn; the basket
	     in time, and too late; the way can be done on foot in three minutes
	  3. Kettlehorn, a C-rank: after the great film, from the rock: under the wave, one pack of their own strength, black
	     glass, Doctor Crewe. What is done ahead of its turn counts
	  4. once a life: the second visit is as it always was
]]
local Rig = require("./work_rig")

Rig.run("island_first_check", { hunters = { { "Dan", 501, 2, "fighter" }, { "Cleo", 502, 3, "mage" } }, maxSeconds = 4000 }, function(t)
	local check, S, V3 = t.check, t.S, t.Vector3
	local dan, cleo = t.who[1], t.who[2]
	local R = S.HunterLive.arcs.islands
	local A = S.HunterLive.arcs
	local D, Data = R.day, R.data
	local WALK = 16 -- studs a second, without a sprint or a mount

	print("1. what they ask")
	for id, day in Data.DAY do
		if type(day) == "table" and day.races then
			local f = day.first
			check(f ~= nil, id .. ": somebody has something for a first visit")
			if f then
				check(#f.steps >= 3 and #f.steps <= 4, id .. ": three or four things to do", #f.steps)
				check(#f.hello <= 150, id .. ": said in one breath", #f.hello)
				check(string.find(f.hello, "weapon", 1, true) ~= nil and f.pay.stars >= 2, id .. ": and what it is worth is said at once")
				local known = false
				for _, q in day.folk do
					known = known or q[1] == f.from
				end
				check(known, id .. ": by somebody who lives there", f.from)
				for _, s in f.steps do
					local found = s.folk == nil
					for _, q in day.folk do
						found = found or q[1] == s.folk
					end
					check(found and #s.say <= 80 and #(s.line or s.name) <= 22, id .. ": " .. s.name, #s.say .. " " .. #(s.line or ""))
				end
			end
		end
	end

	local function ashore(w: any, id: string): any
		A.board(w.p, id)
		for _ = 1, 400 do
			if D.visits[id] and D.visits[id].dressed and D.visits[id].ashore[w.p] then
				break
			end
			t.wait(0.5)
		end
		return D.visits[id]
	end
	local function person(v: any, name: string): any
		for _, f in v.day.folk do
			if f[1] == name then
				return f
			end
		end
		error(name)
	end
	local function greeted(w: any, mark: any): number
		local n = 0
		for _, d in t.pushesTo(w.p, mark) do
			n += if type(d) == "table" and type(d.notice) == "table" and d.notice.key == "isleday:first" then 1 else 0
		end
		return n
	end
	local function to(w: any, at: any)
		t.put(w.p, V3.new(at[1], at[2], at[3]) + V3.new(0, 2, 0))
	end
	for _, w in t.who do
		t.walk(w)
	end

	local function listed(w: any, id: string): string
		for _, s in w.call("hwTravel", { list = true }).stops do
			if s.id == id then
				return s.line
			end
		end
		return ""
	end
	for _, id in { "jeju", "kettlehorn" } do
		check(string.find(listed(dan, id), Data.DAY[id].first.call, 1, true) == 1, "the taxi's list tells who has never been to " .. id .. " what waits there", listed(dan, id))
	end

	print("2. Jeju, a D-rank")
	do
		local mark = t.mark()
		local v = ashore(dan, "jeju")
		check(v ~= nil and v.first ~= nil, "he is ashore")
		t.wait(3)
		check(greeted(dan, mark) == 1, "the harbormaster speaks to him, once", greeted(dan, mark))
		local card = D.view(dan.p)
		check(card.goals ~= nil and #card.goals == 3 and card.line == "To Auntie Song" and card.lineAt ~= nil and #card.marks == 1, "the card says what is next and where", card.line)
		local far = V3.new(card.lineAt[1], card.lineAt[2], card.lineAt[3])
		local total = (far - t.rootPos(dan.p)).Magnitude
		local ko, song = person(v, "Harbormaster Ko"), person(v, "Auntie Song")
		check(D.talk(dan.p, v, ko) == ko[3], "the harbormaster has no basket yet")
		to(dan, card.lineAt)
		check(D.talk(dan.p, v, song) == v.day.first.steps[1].talk, "Auntie Song gives it to him")
		check(D.talk(dan.p, v, song) == song[3], "only one")
		card = D.view(dan.p)
		check(card.line == "See the Dawn Crown" and card.goals[1].done and card.progress.have == 1, "then the Dawn Crown", card.line)
		local at = V3.new(card.lineAt[1], card.lineAt[2], card.lineAt[3])
		total += (at - far).Magnitude
		to(dan, card.lineAt)
		t.wait(2)
		card = D.view(dan.p)
		check(card.line == "Basket to Ko" and D.stamps(dan.p, v) >= 1, "seen, and stamped", card.line)
		check((card.left or 0) > 60 and card.left <= 75, "while it's fresh: the clock is on the card", card.left)
		local back = V3.new(card.lineAt[1], card.lineAt[2], card.lineAt[3])
		check((back - at).Magnitude / 75 < 26, "in time for a mount or a good runner", (back - at).Magnitude / 75)
		total += (back - at).Magnitude
		check(total / WALK < 180, "three minutes, even at a walk", total / WALK)
		mark = t.mark()
		check(D.talk(dan.p, v, ko) == v.day.first.steps[3].talk, "in time: the good words")
		t.wait(1)
		check(t.said(dan.p, mark, "FIRST DAY ON JEJU"), "and the locker is open")
		check(dan.life.flags.first_jeju == true, "his life knows it")
		check(D.view(dan.p).goals == nil and D.view(dan.p).progress.label == "Stamps", "the card is the stamp book's again")
		mark = t.mark()
		t.wait(3)
		check(greeted(dan, mark) == 0 and D.talk(dan.p, v, ko) == ko[3], "nobody asks again")

		-- (another one lets it get warm)
		v = ashore(cleo, "jeju")
		t.wait(2)
		D.talk(cleo.p, v, song)
		t.put(cleo.p, v.places["Dawn Crown"] + V3.new(0, 3, 0))
		t.wait(80)
		check(D.view(cleo.p).left == nil and D.view(cleo.p).line == "Basket to Ko", "after that the clock is gone, not the errand")
		check(D.talk(cleo.p, v, ko) == v.day.first.steps[3].lateTalk and cleo.life.flags.first_jeju == true, "late is all right too, for a lesser weapon")
		check(v.first.late[cleo.p] == nil and v.first.got[cleo.p] == nil, "and nothing is kept about it")
		R.home(dan.p)
		R.home(cleo.p)
		t.wait(2)
		check(string.find(listed(dan, "jeju"), Data.DAY.jeju.word, 1, true) == 1, "and the list says its usual word to him now", listed(dan, "jeju"))
	end

	print("3. Kettlehorn, a C-rank")
	do
		local mark = t.mark()
		local v = ashore(cleo, "kettlehorn")
		check(v ~= nil and v.wild ~= nil, "she is ashore")
		t.wait(3)
		check(greeted(cleo, mark) == 0 and D.view(cleo.p).line ~= "Under the wave", "nobody talks over the great film")
		cleo.call("hwArcSeen", { film = "birth" })
		S.HunterLive.people.walking[cleo.p].invulnUntil = math.huge
		t.wait(3)
		check(greeted(cleo, mark) == 1, "Captain Holloway does, after it", greeted(cleo, mark))
		local card = D.view(cleo.p)
		check(card.line == "Under the wave" and #card.goals == 4, "first: under the wave she stopped", card.line)
		local total, from = 0, t.rootPos(cleo.p)
		local function on(): string
			local c = D.view(cleo.p)
			if c.lineAt then
				local at = V3.new(c.lineAt[1], c.lineAt[2], c.lineAt[3])
				print(string.format("  ..    %s: %.0f studs", c.line, (at - from).Magnitude))
				total += (at - from).Magnitude
				from = at
				to(cleo, c.lineAt)
			end
			return c.line
		end
		on()
		t.wait(2)
		card = D.view(cleo.p)
		check(card.line == "Put out one pack" and card.lineAt ~= nil, "then one pack", card.line)
		check((card.how or "") ~= "" and card.warn == nil, "one she can take", card.how)
		on()
		for _ = 1, 12 do
			t.wait(1)
			local any = false
			for _, p in v.wild.packs do
				any = any or p.out
			end
			if any then
				break
			end
		end
		local best, far = nil, math.huge
		for _, p in v.wild.packs do
			if p.out and #p.g.list > 0 and (p.g.at - from).Magnitude < far then
				best, far = p, (p.g.at - from).Magnitude
			end
		end
		check(best ~= nil and far < 90, "it stands where the light is", far)
		if best then
			S.HunterLive.events.scoreOf(v.wild.ev, cleo.p).dealt += 50
			for _, m in table.clone(best.g.list) do
				m.hum.Health = 0
			end
			t.wait(3)
		end
		card = D.view(cleo.p)
		check(card.line == "Break black glass" and card.goals[2].done, "then the glass", card.line)
		on()
		local near, d = nil, math.huge
		for k, q in v.wild.veins do
			local p = v.day.wild.veins[k]
			local m = (v.at(p[1], p[2], 2) - from).Magnitude
			if m < d then
				near, d = q, m
			end
		end
		check(near ~= nil and v.wild.ops.use(cleo.p, near), "she breaks some off", d)
		card = D.view(cleo.p)
		check(card.line == "To Doctor Crewe", "then back to the pier with it", card.line)
		on()
		print(string.format("  ..    all of it: %.0f studs, %.0f s at a walk", total, total / WALK))
		check(total / WALK < 150, "short enough for three minutes with a fight in it", total / WALK)
		mark = t.mark()
		check(D.talk(cleo.p, v, person(v, "Doctor Crewe")) == v.day.first.steps[4].talk, "Doctor Crewe has seen nothing like it")
		t.wait(1)
		check(t.said(cleo.p, mark, "FIRST DAY ON KETTLEHORN") and cleo.life.flags.first_kettlehorn == true, "and her crate is open")

		-- somebody who goes their own way first
		mark = t.mark()
		v = ashore(dan, "kettlehorn")
		dan.call("hwArcSeen", { film = "birth" })
		S.HunterLive.people.walking[dan.p].invulnUntil = math.huge
		t.wait(3)
		v.first.did(dan.p, "vein")
		v.first.did(dan.p, "pack")
		card = D.view(dan.p)
		check(card.line == "Under the wave" and card.progress.have == 2, "what is done ahead of its turn counts", card.progress.have)
		to(dan, card.lineAt)
		t.wait(2)
		check(D.view(dan.p).line == "To Doctor Crewe", "and only what is left is asked for", D.view(dan.p).line)
	end

	print("4. the second time")
	do
		R.home(cleo.p)
		t.wait(2)
		local mark = t.mark()
		local r = A.board(cleo.p, "kettlehorn")
		t.wait(3)
		check(r.ok and r.toast ~= nil and greeted(cleo, mark) == 0, "the captain's usual word, and no errand", r.toast)
		check(D.view(cleo.p).line ~= "Under the wave", "the card is the island's own")
	end
end)
