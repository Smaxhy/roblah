--[[
	SALTWIND FROM THE MOD MENU (server/AdminTools: Latest `isle`, two rows of the page "New"): whoever tests alone
	is at any of its four acts, and at any of its five films, with one press each.
		lune run tests/island_menu_check [jeju | kettlehorn]     (only part 5, only part 6)
	  1. from act to act, forward: the same island goes on. Each press ends where that act begins, with the
	     tester standing there
	  2. each film is shown to them, in its own place in the story
	  3. an act that is over already: the island starts again
	  4. a press nobody waits for (they leave, it is called off): nothing goes on by itself, nothing is left
	  5. Jeju by its own row: from act to act, and its films
	  6. Kettlehorn by its row: the film and then the rock, a quiet day, Old Bellows at once, and its four acts
]]
local Rig = require("./work_rig")
local ONLY = require("@lune/process").args[1]

Rig.run("island_menu_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 2, "healer" } }, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun = t.who[1], t.who[2]
	local A = S.HunterLive.arcs
	local R = A.islands
	t.walk(hana)
	t.walk(jun)
	local function press(w: any, p: any): any
		p.op = p.op or "isle"
		local r = nil
		repeat
			r = S.handlers.admin(w.p, w.session, p)
			if r.error == "Slow down a little." then
				t.wait(1)
			end
		until r.error ~= "Slow down a little."
		return r
	end
	local function stage(): number
		local run = R.run
		return if not (run and run.ev) then -1 elseif run.ev.phase == "call" then 0 else run.ops.stage or 0
	end
	local function until_(what: () -> any, most: number): boolean
		for _ = 1, most * 2 do
			if what() then
				return true
			end
			t.wait(0.5)
		end
		return false
	end
	local function ashore(w: any): boolean
		return A.onIsland(t.rootPos(w.p)) == true
	end
	local function films(mark: any): { [string]: number }
		local out = {}
		for _, d in t.fxTo(hana.p, "kind", mark) do
			if d.fx == "cine" and d.kind == "islandFilm" then
				out[d.film] = (out[d.film] or 0) + 1
			end
		end
		return out
	end
	-- (nobody dies of the test itself)
	local function safe()
		local w = S.HunterLive.people.walking[hana.p]
		if w then
			w.invulnUntil = os.clock() + 900
		end
	end

	print("1. the rows")
	do
		local rows = {}
		for _, a in S.handlers.adminState(hana.p, hana.session, {}).admin.catalog.menu.actions do
			rows[a.id] = a
		end
		check(rows.newIsle and #rows.newIsle.chips == 5 and rows.newIsle.g == "new", "four acts in the page New")
		check(rows.newIsleFilm and #rows.newIsleFilm.chips == 5, "and five films")
		check(rows.newJeju and rows.newJeju.p.arc == "jeju" and #rows.newJeju.chips == 5 and rows.newJejuFilm and #rows.newJejuFilm.chips == 5, "and Jeju's: its acts and its films")
		check(rows.newKettle and rows.newKettle.p.op == "kettle" and #rows.newKettle.chips == 8 and rows.newKettleFilm and #rows.newKettleFilm.chips == 5, "and Kettlehorn's: the film, a quiet day, the boss, its acts and its films")
	end

	local r: any = nil
	if not ONLY then
	print("2. from act to act")
	local m0 = t.mark()
	r = press(hana, { act = 1 })
	check(r.ok, "act one: " .. tostring(r.toast or r.error))
	check(until_(function()
		return ashore(hana)
	end, 150) and stage() == 0 and R.run.ops.acts.riding(), "aboard the Tern, on the way out", stage())
	check(until_(function()
		safe()
		return films(m0).crossing
	end, 150), "and the island comes out of the haze by itself")
	local first = R.run
	r = press(hana, { act = 2 })
	check(r.ok and until_(function()
		safe()
		return stage() == 1
	end, 60) and R.run == first and R.run.ops.acts.landed ~= nil, "act two: ashore, on the same island", stage())
	r = press(hana, { film = "tide" })
	check(r.ok and until_(function()
		safe()
		return films(m0).tide
	end, 90) and stage() == 2 and R.run == first, "its film: the bay runs dry", stage())
	r = press(hana, { act = 3 })
	check(r.ok and until_(function()
		safe()
		return stage() == 3 and films(m0).wings
	end, 90) and R.run == first, "act three: the way down, and the wings over the crater", stage())
	local front = R.run.ops.front
	check(until_(function()
		safe()
		return front and (t.rootPos(hana.p) - front).Magnitude < 60
	end, 20), "she stands where it goes down")
	r = press(hana, { act = 4 })
	check(r.ok and until_(function()
		safe()
		return stage() == 4 and R.run.ops.front and (t.rootPos(hana.p) - R.run.ops.front).Magnitude < 90
	end, 60) and R.run == first, "act four: down in the hall", stage())
	r = press(hana, { film = "home" })
	check(r.ok and until_(function()
		safe()
		return films(m0).home
	end, 90) and R.run == first and first.over == "won", "won: the pier at dawn", first.over)

	print("3. what is over starts again")
	t.wait(12)
	local m1 = t.mark()
	r = press(hana, { film = "away" })
	check(r.ok and until_(function()
		safe()
		return films(m1).away
	end, 260) and R.run ~= first and R.run.over == "lost", "lost: the last boat, on a new island", R.run and R.run.over)
	t.wait(12)

	print("4. nobody waits for it")
	r = press(hana, { act = 4 })
	check(r.ok, "act four, from the start again")
	until_(function()
		return stage() >= 0
	end, 120)
	R.stop()
	t.wait(20)
	check(R.run == nil and not ashore(hana) and #t.named("Island_saltwind") == 0, "called off at once: nothing goes on by itself, nothing is left")
	check(press(jun, { act = 9 }).ok ~= nil, "a number it doesn't know is the nearest one")
	R.stop()
	t.wait(4)
	end

	if ONLY ~= "kettlehorn" then
	print("5. Jeju")
		local m2 = t.mark()
		r = press(hana, { arc = "jeju", act = 1 })
		check(r.ok and string.find(r.toast, "Mandarin", 1, true) ~= nil, "act one: " .. tostring(r.toast or r.error))
		check(until_(function()
			return ashore(hana)
		end, 150) and R.run.arc == "jeju" and stage() == 0 and R.run.ops.acts.riding(), "aboard the Mandarin", stage())
		check(until_(function()
			safe()
			return films(m2).crossing
		end, 150), "and the mountain opens by itself")
		check(press(hana, { arc = "saltwind", act = 1 }).ok ~= true, "not two islands at once")
		local run = R.run
		for _, q in { { 2, 1 }, { 3, 3 }, { 4, 4 } } do
			local act, want = q[1], q[2]
			t.wait(2)
			r = press(hana, { arc = "jeju", act = act })
			check(r.ok and until_(function()
				safe()
				return stage() == want
			end, 90) and R.run == run, "act " .. act .. ": the same island goes on", stage())
			if act == 3 then
				check(until_(function()
					safe()
					return films(m2).stair
				end, 30), "and the mountain splits")
			end
		end
		R.stop()
		t.wait(6)
		check(R.run == nil and #t.named("Island_jeju") == 0, "called off: nothing is left")
		local m3 = t.mark()
		r = press(hana, { arc = "jeju", film = "grey" })
		check(r.ok and until_(function()
			safe()
			return films(m3).grey
		end, 200) and stage() == 2 and R.run.ops.acts.grey.state == "out", "the gray, at once", stage())
		R.stop()
		t.wait(4)
		local m4 = t.mark()
		r = press(hana, { arc = "jeju", act = 4, all = true })
		check(r.ok and until_(function()
			safe()
			return stage() == 4 and R.run.ops.fight ~= nil
		end, 260), "the drake, with everybody saved", stage())
		local X = R.run.ops.acts
		t.wait(3)
		check(X.sixth.part ~= nil and X.sixth.part:GetAttribute("State") == "stands" and X.sixth.ward.finale ~= nil, "the sixth grandfather stands in the crater", X.sixth.part and X.sixth.part:GetAttribute("State"))
		check(until_(function()
			safe()
			return X.last.used.people
		end, 40) and X.who.boram ~= nil and X.who.ko ~= nil, "and they come to help")
		r = press(hana, { arc = "jeju", film = "home", all = true })
		check(r.ok and until_(function()
			safe()
			return films(m4).home
		end, 90) and R.run.over == "won", "won: snow on the quay", R.run and R.run.over)
		t.wait(12)
		local m5 = t.mark()
		r = press(hana, { arc = "jeju", film = "away" })
		check(r.ok and until_(function()
			safe()
			return films(m5).away
		end, 260) and R.run.over == "lost", "lost: the last ferry", R.run and R.run.over)
		R.stop()
		t.wait(4)
	end
	if ONLY ~= "jeju" then
		print("6. Kettlehorn")
		local D = R.day
		local Island = t.h.require(t.h.serverRoot.HunterLive.Kettlehorn)
		local function there(w: any): any
			local v = D.visits.kettlehorn
			return v and v.dressed and v.ashore[w.p] and v or nil
		end
		local function great(mark: any): number
			local n = 0
			for _, d in t.fxTo(hana.p, "kind", mark) do
				n += if d.fx == "cine" and d.great then 1 else 0
			end
			return n
		end
		local m6 = t.mark()
		r = press(hana, { op = "kettle", to = "walk" })
		check(r.ok and until_(function()
			return there(hana)
		end, 200), "a quiet day: " .. tostring(r.toast or r.error))
		check(great(m6) == 0, "and no film")
		local v = D.visits.kettlehorn
		m6 = t.mark()
		r = press(hana, { op = "kettle", to = "film" })
		t.wait(1)
		check(r.ok and great(m6) == 1 and (t.rootPos(hana.p) - v.origin - Island.rock.Position).Magnitude < 9, "the film, and the rock it ends on", r.error)
		r = press(hana, { op = "kettle", to = "bellows" })
		check(r.ok and until_(function()
			safe()
			return v.wild.state == "fight" and v.wild.ops.fight ~= nil
		end, 30), "Old Bellows wakes for whoever pressed", r.error)
		check(D.visits.kettlehorn == v, "on the same island")
		for _, q in { { 1, 0 }, { 2, 1 }, { 3, 3 }, { 4, 4 } } do
			local act, want = q[1], q[2]
			t.wait(2)
			r = press(hana, { arc = "kettlehorn", act = act })
			check(r.ok and until_(function()
				safe()
				return stage() == want and ashore(hana)
			end, 260), "act " .. act, stage())
		end
		check(next(D.visits) == nil, "the quiet day is over when the story begins")
		check(press(hana, { op = "kettle", to = "walk" }).ok ~= true, "and there is none while it runs")
		check(until_(function()
			safe()
			return R.run.ops.fight ~= nil
		end, 120), "and he is there")
		R.stop()
		t.wait(6)
		check(R.run == nil and #t.named("Island_kettlehorn") == 0, "called off: nothing is left")
	end
	check(#t.h.errors == 0, "no errors", t.h.errors[1])
end)
