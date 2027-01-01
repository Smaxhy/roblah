--[[
	SOMEBODY TELLS YOU ABOUT A PLACE (Games/BitLeveling/RoadOut, server/HunterLive/RoadOut, LifePeople), on the whole
	server: who comes, when, and never too often; one press and you are there; "Not today" keeps it in NEXT GOAL; the
	first job of a land counts as a Gate won, once.
		lune run tests/road_out_check
]]
local Rig = require("./work_rig")
Rig.run("road_out_check", { hunters = { { "Hana", 501, 2, "fighter" } }, maxSeconds = 1200 }, function(t)
	local h, S, check, wait, sim, HW = t.h, t.S, t.check, t.wait, t.sim, t.HW
	local hana = t.who[1]
	local p, session = hana.p, hana.session
	local pack = sim.pack
	local Roads, R = pack.roads, pack.roads.R
	local People, Out = S.HunterLive.people, S.HunterLive.roads
	check(Roads and Out and Out.open, "the lands somebody tells you about are in")

	-- ── 1. the words ──
	local bad = nil
	for _, d in R.LIST do
		if #d.open > 34 or #d.text > 215 or #d.go[1] > 22 or #d.go[2] > 62 or #d.goal > 36 or #d.why > 98 or not string.find(d.no, "{who}", 1, true) or not sim.pack.forms then
			bad = d.id
		end
		if not S.HunterLive.travel.byId[d.to] then
			bad = d.id .. " (no boat goes to " .. d.to .. ")"
		end
	end
	check(bad == nil, #R.LIST .. " lands, each with short words, and each one the travel desk knows", bad)

	-- ── 2. who, and when ──
	local life = t.grown(hana, 7131, 15)
	life.form = "hunter_e"
	life.flags.awakened, life.flags.licensed, life.flags.class_fighter = true, true, true
	life.pending, life.queue = nil, {}
	-- (the Journal's count of Gates won: what NEXT GOAL reads too)
	local function setWon(n: number)
		life.jr = life.jr or {}
		life.jr.c = life.jr.c or {}
		life.jr.c.w = { n }
	end
	setWon(8)
	check(Roads.want(sim, life) == nil, "nobody sends an E-rank away from their first Gates")
	life.form = "hunter_d"
	setWon(3)
	check(Roads.want(sim, life) == nil, "nor somebody with three Gates won")
	setWon(4)
	local w = Roads.want(sim, life)
	check(w and w.key == "road:sky" and w.travel == "shattered", "a D-rank with four Gates won hears of the islands in the air", w and w.key)
	local rel = w and sim:relationById(life, w.rel)
	check(rel and rel.first == w.name and string.find(w.text, rel.first, 1, true), "from somebody of their own: " .. tostring(w and w.name) .. " (" .. tostring(w and w.role) .. ")")

	-- (somebody of a main story is there in every year of it, and goes first; but at the sixth Gate this waits no longer)
	local every = pack.lifeStreet.sources
	local line = table.clone(every)
	table.insert(line, 2, function(): any?
		return { key = "main:test", name = "Someone", kind = "civilian", open = "Hello.", a = "Talk" }
	end)
	pack.lifeStreet.sources = line
	life.rd = nil
	setWon(R.BY - 1)
	local before = pack.lifeStreet.next(sim, life, {})
	setWon(R.BY)
	local by = pack.lifeStreet.next(sim, life, {})
	check(before and before.key == "main:test" and by and by.key == "road:sky", "by the sixth Gate at the latest it goes before everybody", tostring(before and before.key) .. ", then " .. tostring(by and by.key))
	pack.lifeStreet.sources = every
	setWon(4)

	-- ── 3. in the street: they come over, and one press goes ──
	local function meet(): any
		life.pending, life.battle, life.run = nil, nil, nil
		People.drop(p)
		People.nextFor[p], People.skip[p] = 0, nil
		for _ = 1, 60 do
			local one = People.live[p]
			if one then
				return one
			end
			People.nextFor[p] = 0
			wait(0.5)
		end
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		print("  nobody came: at", root and root.Position, "walking", People.walking[p] ~= nil, "home", ch and ch:GetAttribute("AtHome"), "inside", p:GetAttribute("PlaceInside"), "boats", Out.open("shattered"), "word", (pack.lifeStreet.next(sim, life, {}) or {}).key)
		return nil
	end
	-- (whoever else has a word for them waits: this looks at the ones who know a land)
	local sources = pack.lifeStreet.sources
	pack.lifeStreet.sources = { Roads.want }
	t.walk(hana)
	check(t.outside(hana), "out of their front door")
	local since = t.mark()
	local one = meet()
	check(one and one.want.key == "road:sky", "they stand in the street", one and one.want.key)
	if not one then
		return
	end
	t.put(p, one.at + t.Vector3.new(0, 3, 5))
	wait(0.3)
	one.prompts[1].Triggered:Fire(p)
	wait(0.2)
	local talk = nil
	for _, d in t.fxTo(p, "lifeTalk", since) do
		talk = if d.lifeTalk.title then d.lifeTalk else talk
	end
	check(talk and talk.title == "Islands in the air" and #talk.choices == 2 and talk.face, "a panel with their face, their words and two answers", talk and talk.title)
	local r = hana.call("lifeTalk", { key = one.want.key, n = 2 })
	check(r.ok and string.find(tostring(r.text), rel.first, 1, true), "\"Not today\": they have a word for that", r.error or r.text)
	local goal = pack.opening.nextGoal(sim, life, { level = 20 })
	check(goal and goal.id == "road_sky" and goal.action == "roadOut", "and NEXT GOAL keeps it, one tap away", goal and goal.id)
	setWon(4 + R.APART - 1)
	check(Roads.want(sim, life) == nil, "nobody comes about it again in the next Gates")
	setWon(4 + R.APART)
	w = Roads.want(sim, life)
	check(w and w.key == "road:sky", "a few Gates later somebody does, once more")
	-- (now they say yes)
	one = meet()
	t.put(p, one.at + t.Vector3.new(0, 3, 5))
	wait(0.3)
	one.prompts[1].Triggered:Fire(p)
	wait(0.2)
	r = hana.call("lifeTalk", { key = one.want.key, n = 1 })
	wait(1)
	local here = S.HunterLive.travel.where(p)
	check(r.ok and r.went and here == "The Shattered Sky", "\"Go up there now\": on the quay", tostring(here) .. " " .. tostring(r.error))
	check(life.flags.sky_seen == true, "with the first look at it")

	-- ── 4. the first job counts ──
	local counts = HW.state(life).counts
	counts.raids, counts.won = 7, 7
	local need = pack.opening.rankUp(sim, life)
	life.flags.sky_quest = 1
	since = t.mark()
	wait(16)
	check(counts.won == 8, "the first job done counts as a Gate won", counts.won)
	local after = pack.opening.rankUp(sim, life)
	check(need and after and after.left == need.left - 1, "one Gate less to the next rank", after and after.left)
	check(t.said(p, since, "THAT COUNTS AS A GATE") and t.said(p, since, R.byId.sky.back), "it is said, and whoever sent them has a word about it")
	wait(8)
	check(counts.won == 8, "once a life", counts.won)
	goal = pack.opening.nextGoal(sim, life, { level = 20 })
	check(goal and goal.id ~= "road_sky", "and NEXT GOAL goes on to something else", goal and goal.id)

	-- ── 5. the others, and not when no boat goes ──
	setWon(4 + R.APART * 2)
	w = Roads.want(sim, life)
	check(w and w.key == "road:jeju", "the next is Jeju", w and w.key)
	life.form = "hunter_c"
	life.flags.first_jeju = true
	w = Roads.want(sim, life)
	check(w and w.key == "road:steppe", "a C-rank hears of the Hollow Steppe", w and w.key)
	life.flags.steppe_job = true
	w = Roads.want(sim, life)
	check(w and w.key == "road:kettle", "and of Kettlehorn", w and w.key)
	local open = Out.open
	Out.open = function(id: string)
		return id ~= "kettlehorn" and open(id)
	end
	S.HunterLive.arcs.sky.home(p)
	wait(1)
	People.drop(p)
	People.nextFor[p], People.skip[p] = 0, nil
	wait(6)
	check(People.live[p] == nil, "nobody sends them where no boat goes today")
	Out.open = open
	life.flags.first_kettlehorn = true
	check(Roads.want(sim, life) == nil, "who has been everywhere is left alone")
	-- (a life from before all this, that did those jobs long ago)
	local was = life.rd
	life.rd = nil
	check(#Roads.done(sim, life) == 0 and #Roads.done(sim, life) == 0, "what a life did out there before this came isn't told as news")
	life.rd = was
	pack.lifeStreet.sources = sources
	-- NEXT GOAL's own way there, from the life screen
	life.flags.steppe_job, life.rd.now = nil, "steppe"
	hana.call("hwWalk", { on = false })
	wait(0.5)
	life.pending, life.queue = nil, {}
	hana.call("hwWalk", { on = true, to = "road" })
	wait(1.5)
	check(S.HunterLive.travel.where(p) == "The Hollow Steppe", "a tap on NEXT GOAL goes from the life screen straight there", S.HunterLive.travel.where(p))
end)
