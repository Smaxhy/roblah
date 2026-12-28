--[[
	JEJU, ACT THREE: THE SIXTH GRANDFATHER (server/HunterLive/IslandSixth, IslandActs; Games/BitLeveling/IslandStory,
	ARC.jeju.sixth).
		lune run tests/island_sixth_check
	  1. a crew: dusk, the film, everyone safe while it runs; the vote: a woken grandfather gives his heart and goes
	     dark; he walks where somebody walks with him, stops alone, for enemies and for a magma heart; the fire is
	     told before it comes: behind him and at the edge nothing happens, in the middle it burns; what lives in fire
	     stands still; the hearts break, he comes up last, and stands in the crater as one more shelter
	  2. let him sleep: nobody goes dark, the fire comes all the way
	  3. nobody says a word and they go up; called off in the middle: nothing is left
	With `crew`: a full test server (fifteen): all see the film, all have a word, all fit behind him when the fire comes.
]]
local Rig = require("./work_rig")
local Loader = require("./loader")
local CREW = require("@lune/process").args[1] == "crew"
local HUNTERS = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 6, "healer" }, { "Ari", 503, 6, "mage" } }
if CREW then
	for i = 4, 15 do -- (the test server lets no more in at once)
		HUNTERS[i] = { "Crew" .. i, 500 + i, 6, ({ "fighter", "healer", "mage", "ranger", "tank", "assassin" })[i % 6 + 1] }
	end
end

Rig.run("island_sixth_check", { hunters = HUNTERS, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari = t.who[1], t.who[2], t.who[3]
	local A, E = S.HunterLive.arcs, S.HunterLive.events
	local Vector3 = t.Vector3
	local R = A.islands
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	local Story = t.h.require(t.h.sharedRoot.Games.BitLeveling.IslandStory)
	local T = Story.ARC.jeju.sixth
	for _, w in t.who do
		t.walk(w)
	end
	local function isle(p: any, key: string, mark: any): { any }
		local out = {}
		for _, d in t.fxTo(p, key, mark) do
			if d.fx == "isle" then
				table.insert(out, d)
			end
		end
		return out
	end
	local function films(p: any, mark: any): number
		local n = 0
		for _, d in t.fxTo(p, "kind", mark) do
			n += if d.fx == "cine" and d.kind == "islandFilm" and d.film == "stair" then 1 else 0
		end
		return n
	end
	local function safe(w: any): boolean
		return (S.HunterLive.people.walking[w.p].invulnUntil or 0) > vnow()
	end
	local function land(who: { any }): any
		check(E.start("jeju", { wait = 2, rank = 6 }) ~= nil, "Jeju is called from the mod menu")
		for _ = 1, 90 do
			if R.run and R.run.ev then
				break
			end
			t.wait(1)
		end
		local run = R.run
		for _, w in who do
			local r = w.call("hwArcJoin", { arc = "jeju" })
			check(r.ok, w.name .. " takes the ferry", r.error)
		end
		E.start("islandNext")
		for _ = 1, 20 do
			if run.ev.phase == "raid" then
				break
			end
			t.wait(1)
		end
		t.wait(3)
		E.start("islandNext") -- (the landing holds)
		t.wait(1)
		E.start("islandNext") -- (four grandfathers are awake)
		t.wait(2)
		check(run.ops.stage == 3 and run.ops.acts.act == 3, "act three", run.ops.stage)
		return run
	end
	local function view(w: any): any
		local v = {}
		R.run.ev.view = nil
		E.KINDS.jeju.view(R.run.ev, w.p, v)
		return v
	end
	local function hum(w: any): any
		return w.p.Character:FindFirstChildOfClass("Humanoid")
	end
	-- (where somebody stands on the stair: `s` studs up it, `side` beside its middle; can they be hurt)
	local function put(w: any, s: number, side: number, open: boolean?)
		local W = R.run.ops.acts.sixth
		local at, dir = W.stair(s)
		t.put(w.p, at + Vector3.new(-dir.Z * side, 3, dir.X * side))
		S.HunterLive.people.walking[w.p].invulnUntil = if open then 0 else vnow() + 60
	end
	local function clear()
		for _, g in R.run.ops.groups do
			for _, m in table.clone(g.list or {}) do
				pcall(function()
					m.hum.Health = 0
				end)
			end
		end
	end
	local function filmed(run: any)
		for _ = 1, 30 do
			if run.ops.acts.filmed.stair and not run.ops.acts.filming() then
				break
			end
			t.wait(0.5)
		end
		t.wait(0.6)
	end
	local function left(): string
		local out = {}
		for _, name in { "Sixth", "SixthPlace", "SixthBoard", "Mason Ko", "Boram" } do
			local n = #t.named(name)
			if n > 0 then
				table.insert(out, name .. " x" .. n)
			end
		end
		return table.concat(out, ", ")
	end

	if CREW then
		print(#t.who .. " of them")
		local m = t.mark()
		local run = land(t.who)
		local W = run.ops.acts.sixth
		filmed(run)
		local saw = 0
		for _, w in t.who do
			saw += films(w.p, m)
		end
		check(saw == #t.who, "all of them see the film", saw)
		for i, w in t.who do
			put(w, 84 + 2.2 * i, if i % 2 == 0 then 5 else -5)
		end
		t.wait(1.2)
		for i, w in t.who do
			W.vote(w.p, if i <= 8 then "wake" else "sleep")
		end
		t.wait(2)
		check(W.state == "walks", "eight to seven: he gets his heart", W.state)
		-- (they walk close behind him, four abreast)
		local function behind(open: boolean?)
			for i, w in t.who do
				local row, col = (i - 1) // 4, (i - 1) % 4
				put(w, math.max(2, W.at - 4 - 3.2 * row), -5.4 + 3.6 * col, open)
			end
		end
		local s0 = W.at
		for _ = 1, 40 do
			if W.fire and W.at > s0 + 20 then
				break
			end
			behind()
			clear()
			t.wait(0.5)
		end
		check(W.at > s0 + 20, "he walks at the head of all of them", W.at - s0)
		for _ = 1, 60 do
			if not W.fire then
				break
			end
			behind()
			t.wait(0.5)
		end
		for _ = 1, 80 do
			if W.fire then
				break
			end
			behind()
			clear()
			t.wait(0.5)
		end
		behind(true)
		local hid, burnt = W.hid, W.burnt
		local told = 0
		for _, w in t.who do
			told += if string.find(view(w).objective, "behind him", 1, true) then 1 else 0
		end
		for _ = 1, 40 do
			if not W.fire then
				break
			end
			t.wait(0.5)
		end
		check(W.burnt == burnt and W.hid == hid + #t.who, "the fire breaks on his hands: all of them stand dry behind him", string.format("%d burnt, %d behind him, %d told", W.burnt - burnt, W.hid - hid, told))
		R.stop()
		t.wait(6)
		check(left() == "", "nothing is left", left())
		return
	end

	print("1. a crew")
	local m0 = t.mark()
	local run = land({ hana, jun, ari })
	local ops, X = run.ops, run.ops.acts
	local W = X.sixth
	check(#t.named("Sixth") == 1 and #t.named("SixthBoard") == 2, "a sixth stone grandfather at the foot of the stair, and two boards", left())
	for _ = 1, 10 do
		if X.filmed.stair then
			break
		end
		t.wait(0.5)
	end
	check(films(hana.p, m0) == 1 and films(ari.p, m0) == 1 and safe(hana) and safe(jun), "everyone sees the film, and nobody can be hurt")
	filmed(run)
	check(W.state == "ask" and W.askAt == nil and W.fire == nil, "nothing is asked, and no fire comes, before somebody is there", W.state)
	local lit = 0
	for _, w in ops.wards do
		lit += if w.lit then 1 else 0
	end
	check(lit == 4, "four grandfathers are awake", lit)
	local hp0 = ops.effect("hp", 1)
	put(hana, 100, 4)
	put(jun, 96, 4)
	put(ari, 92, 4)
	t.wait(1.2)
	local v = view(hana)
	check(W.askAt ~= nil and string.find(v.objective, "has no heart", 1, true) ~= nil and #v.marks == 2, "now they are asked", v.objective)
	check(W.vote(hana.p, "wake") and W.vote(jun.p, "sleep") and W.vote(ari.p, "wake"), "each has a word")
	t.wait(2)
	check(W.state == "walks" and X.chose.sixth == "wake" and X.gone.ward == true, "two to one: he has a heart", W.state)
	lit = 0
	for _, w in ops.wards do
		lit += if w.lit and not w.sixth then 1 else 0
	end
	check(lit == 3 and math.abs(ops.effect("hp", 1) - hp0 - X.story.sixth.back) < 0.001 and X.story.sixth.back >= 0.05, "one grandfather is dark again, and the drake has it back, and a little more", ops.effect("hp", 1) - hp0)
	check(#t.named("SixthBoard") == 0, "the boards are gone")
	-- he walks with somebody
	clear()
	t.wait(4)
	clear()
	local s0 = W.at
	for _ = 1, 8 do
		put(hana, W.at + 6, 3)
		t.wait(0.5)
	end
	check(W.at > s0 + 12 and W.part:GetAttribute("State") ~= "sleeps", "he walks beside her", W.at - s0)
	for _, w in t.who do
		put(w, 4, 3)
	end
	t.wait(1)
	local s1 = W.at
	t.wait(3)
	check(math.abs(W.at - s1) < 0.5 and W.stopped == "alone", "nobody near him: he waits", W.stopped)
	-- the fire: told, held behind him, burns before him
	for _ = 1, 40 do
		if not W.fire then
			break
		end
		t.wait(0.5)
	end
	local m1 = t.mark()
	for _ = 1, 80 do
		if W.fire then
			break
		end
		put(hana, W.at - 12, 0, true)
		put(jun, W.at + 40, 0, true)
		put(ari, W.at + 40, 9.5, true)
		clear()
		t.wait(0.5)
	end
	check(W.fire ~= nil and W.fire.stops == true and #isle(hana.p, "fire", m1) == 1, "fire on the stair: everybody is told, and he is in its way")
	for _, w in t.who do
		hum(w).Health = hum(w).MaxHealth
	end
	local vh, vj = view(hana), view(jun)
	check(string.find(vh.objective, "Stay behind him", 1, true) ~= nil and string.find(vj.objective, "Get behind him, or to the edge", 1, true) ~= nil, "each is told what to do", vj.objective)
	for _ = 1, 16 do
		if not W.fire then
			break
		end
		put(hana, W.at - 12, 0, true)
		put(jun, W.at + 40, 0, true)
		put(ari, W.at + 40, 9.5, true)
		t.wait(0.5)
	end
	check(W.hid >= 1 and #isle(hana.p, "burnt", m1) == 0, "behind him: nothing", W.hid)
	check(#isle(jun.p, "burnt", m1) == 1, "in the middle of the stair: burnt and thrown aside", #isle(jun.p, "burnt", m1))
	check(#isle(ari.p, "burnt", m1) == 0, "at the edge: nothing")
	-- the hearts, one after the other
	for _, h in ops.hearts do
		local s = (W.where(h.at))
		for _ = 1, 240 do
			clear()
			put(hana, W.at + 4, 4)
			if W.at > s - T.short - 2 then
				break
			end
			t.wait(0.5)
		end
		put(hana, W.at + 4, 4)
		t.wait(1)
		check(W.stopped == "held" or W.fire ~= nil, "a magma heart is in his way: he stops", W.stopped)
		h.broken = true
	end
	put(hana, W.total - 80, 3)
	t.wait(1.2)
	check(ops.stage == 3 and W.hurry ~= nil, "the way is clear: the crew waits for him, and he hurries", ops.stage)
	for _ = 1, 100 do
		if ops.stage == 4 then
			break
		end
		clear()
		put(hana, math.min(W.at + 6, W.total), 3)
		t.wait(0.5)
	end
	check(ops.stage == 4 and W.top == true and X.saved.sixth == true, "he is at the top: into the crater", W.at)
	t.wait(3)
	check(W.ward.finale ~= nil and W.placed == true and (W.part.CFrame.Position - W.ward.finale).Magnitude < 12, "he stands there as one more shelter")
	check(string.find(tostring(X.sofar()), "the sixth grandfather", 1, true) ~= nil, "whoever comes late is told: " .. tostring(X.sofar()))
	check((hana.life.gear or {}).wrists == "wr_stone_cuff", "Mason Ko's cuff on her wrist", tostring((hana.life.gear or {}).wrists))
	R.stop()
	t.wait(6)
	check(left() == "" and R.run == nil, "called off: nothing is left", left())

	print("2. let him sleep")
	run = land({ hana, jun })
	ops, X = run.ops, run.ops.acts
	W = X.sixth
	filmed(run)
	put(hana, 100, 4)
	put(jun, 96, 4)
	t.wait(1.2)
	W.vote(hana.p, "sleep")
	W.vote(jun.p, "sleep")
	t.wait(2)
	check(W.state == "alone" and X.chose.sixth == "sleep" and not X.gone.ward, "the others stay awake", W.state)
	m1 = t.mark()
	for _ = 1, 120 do
		if #isle(jun.p, "burnt", m1) > 0 then
			break
		end
		clear()
		put(hana, 200, 9.5, true)
		put(jun, 160, 0, true)
		t.wait(0.5)
	end
	check(#isle(jun.p, "burnt", m1) == 1 and #isle(hana.p, "burnt", m1) == 0, "the fire comes all the way: the edge is the only place")
	for _, h in ops.hearts do
		h.broken = true
	end
	t.wait(2.5)
	check(ops.stage == 4 and not X.saved.sixth, "nobody waits for him", ops.stage)
	R.stop()
	t.wait(6)
	check(left() == "", "nothing is left", left())

	print("3. up without a word; called off in the middle")
	run = land({ hana })
	W = run.ops.acts.sixth
	filmed(run)
	run.ops.hearts[1].broken = true
	t.wait(2)
	check(W.state == "alone" and run.ops.acts.chose.sixth == "none", "they went on: he sleeps", W.state)
	R.stop()
	t.wait(6)
	run = land({ hana })
	W = run.ops.acts.sixth
	filmed(run)
	put(hana, 100, 4)
	t.wait(1.2)
	W.vote(hana.p, "wake")
	t.wait(3)
	check(W.state == "walks", "alone: her word is the crew's", W.state)
	R.home(hana.p, "Home.")
	t.wait(3)
	R.stop()
	t.wait(6)
	check(left() == "" and R.run == nil, "called off while he walks: nothing is left", left())
	local bad = nil
	for _, e in t.h.errors do
		bad = bad or not string.find(tostring(e), "AllyMoves", 1, true) and e or nil -- (see tests/island_grey_check)
	end
	check(bad == nil, "no errors", bad)
end)
