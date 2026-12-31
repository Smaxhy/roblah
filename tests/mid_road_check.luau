--[[
	THE MIDDLE OF THE ROAD, from D-rank to B-rank, as one Hunter lives it: every Gate on the whole server, gone into by
	the doors at the last one's end; every third time home for a year, its cards, and out into the street, where whoever
	is theirs may be waiting (LifePeople, RoadOut). Nobody fights in here (what stands up falls): what is written down is
	what the player meets for the FIRST time: a place, a foe, a move, a choice, a person. Ten minutes at a time.
		lune run tests/mid_road_check [life] [loud]     loud: a Gate at a time, with all that is said in it
	The minutes are tests/first_hour_check's (a Gate's seconds by its rank, the ways between them); a land's first job
	is LAND seconds of play.
	WHAT IT HOLDS (docs/EARLY_MID.md 5): every ten minutes from D-rank to B-rank bring something new of at least three of
	the five kinds (one more Gate with its own foes is two of them, and not enough); no kind of place comes twice; whoever got away comes for one of theirs well before
	B-rank; and each land somebody tells them about is there when they go.
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local Loader = require("./loader")
local LAND, LEVEL_MOVES = 300, { -- (Hunter/Milestones: the levels that change what they can do, not only what they wear)
	[20] = "a beast of their own to ride (V), and Read the Blow: a perfect dodge gives Focus",
	[30] = "Field Pack: one more potion in every Gate",
	[37] = "their class's set: its first bonus",
	[40] = "First Strike: the first hit on an unhurt foe does more",
	[42] = "their class's set: three pieces change how they fight",
}
local LIFE = tonumber(process.args[1]) or 1
local LOUD = process.args[2] ~= nil
local GATE, SLOW, FAST = { 77, 104, 225, 280 }, 1.6, 1.25
local LETTER = { "E", "D", "C", "B", "A", "S" }
-- (Hunter XP a Gate, bounties and all, by rank: tests/first_hour_check's gateXp)
local PAY = {}

Rig.run("mid_road_check", { seed = 23 + LIFE, hunters = { { "Hana", 501, 0 } }, maxSeconds = 40000 }, function(t)
	local h, S, check, wait, sim, HW = t.h, t.S, t.check, t.wait, t.sim, t.HW
	local hana = t.who[1]
	local p, session = hana.p, hana.session
	local D, G = S.HunterLive.dungeons, S.HunterLive.gates
	local V3 = t.Vector3
	local Types = h.require(h.sharedRoot.Games.BitLeveling.DungeonTypes)
	local WaysOn = h.require(h.sharedRoot.Hunter.WaysOn)
	local Turns = D.Turns or t.Dungeon.Turns
	local Prog = h.require(h.sharedRoot.Hunter.Progression)
	local progress = S.HunterLive.progress
	local Monsters = h.require(h.sharedRoot.Hunter.Monsters)

	-- ── a life of its own, up to twelve ──
	local life: any = nil
	local at = 0 -- (seconds of play)
	local new: { any } = {}
	local seen: { [string]: number } = {}
	-- (kind: place, foe, move, choice, person, thing)
	local function met(kind: string, id: string, words: string?): boolean
		local key = kind .. "|" .. id
		-- (what they want needn't be new, only be there: each ten minutes says once what it is)
		if kind == "want" then
			key ..= "|" .. at // 600
		end
		seen[key] = (seen[key] or 0) + 1
		if seen[key] > 1 then
			return false
		end
		table.insert(new, { t = at, kind = kind, id = id, what = words or id })
		return true
	end
	local function people()
		for _, r in life.relations or {} do
			if r.alive ~= false then
				met("person", tostring(r.id), string.format("%s %s", tostring(r.kind), tostring(r.first or r.name)))
			end
		end
	end
	local function cards()
		t.answer(life, function(id: string, title: string)
			met("card", id, title)
			if string.sub(id, 1, 5) == "ga_c_" then
				met("own", "chase", "it has somebody of theirs: " .. title)
				met("choice", "chase", "alone, with help, or give it what it wants")
			elseif string.sub(id, 1, 7) == "ga_den_" then
				met("own", "den", "its den: " .. title)
			elseif string.find(id, "exam", 1, true) and string.sub(id, 1, 3) == "aw_" then
				met("foe", id, title)
			end
		end)
	end
	-- (the first eight minutes: born, twelve birthdays and Rank Day, as many minutes as first_hour_check counts)
	local Miles = h.require(h.sharedRoot.Hunter.Milestones)
	local function wanted(extra: any?): any
		local g = sim.pack.opening.nextGoal(sim, life, extra)
		-- (the next rank is always there: something to want is what comes besides it)
		if g and g.id ~= "rankup" and g.id ~= "letter" and g.id ~= "between" and g.id ~= "live" then
			met("want", "goal " .. g.id, g.text)
		end
		return g
	end
	life = t.grown(hana, 7000 + LIFE * 131, 12, { chosenClass = "fighter" }, function(id: string, title: string)
		life = hana.life
		at = math.min(12, life.age or 0) / 12 * 7.5 * 60
		if met("card", id, title) then
			met("choice", "card " .. id, title)
		end
		people()
		wanted()
	end)
	if HW.playerRank(sim, life) ~= 1 then
		life.form = "hunter_e"
	end
	life.flags.awakened, life.flags.licensed, life.flags.leveler = true, true, nil
	print(string.format("  (%s, %d years old, year %s, %s)", life.first, life.age, tostring(life.year), tostring(life.origin)))
	people()

	local gates, xpAt = 0, 0
	local since = 0
	local names: { [string]: string } = {}
	-- (a goal's name stands where a person's does)
	local NOBODY = { ["Your life"] = true, ["This Gate"] = true }
	for _, d in h.require(h.serverRoot.HunterLive.DungeonGoals).DEFS do
		NOBODY[d.name] = true
	end
	-- ── what the player was told ──
	local STORY: { string } = {}
	-- ── their points, spent as they come: the biggest star in reach first (client/UI/ProgressionPanel) ──
	local function spend()
		local st = session.profile.Data.hlProg
		local class = life.gw and life.gw.class or "fighter"
		for _ = 1, 40 do
			local best, worth = nil, -1
			if st and Prog.available(st, class) > 0 then
				for id, node in Prog.nodes do
					if (node.tree == class or node.tree == "general") and (Prog.canAllocate(st, class, id)) then
						local w = (if node.subclass then 9 elseif node.kind == "keystone" then 6 elseif node.kind == "notable" then 4 else 1) + (if node.tree == class then 0.5 else 0) - #id / 100
						if w > worth or w == worth and id < best then
							best, worth = id, w
						end
					end
				end
			end
			if not best or not hana.call("hwProgChart", { star = best }).ok then
				return
			end
			local node = Prog.nodes[best]
			if node.subclass then
				met("choice", "subclass", "a subclass: " .. node.name)
			elseif node.kind == "keystone" or node.kind == "notable" then
				met("move", "star " .. best, "a star: " .. node.name)
			end
		end
	end
	local function told()
		for i = since + 1, #h.pushes do
			local e = h.pushes[i]
			local d = e.payload
			if e.player == p and type(d) == "table" then
				if d.fx == "story" and type(d.line) == "string" then
					if d.tone ~= "info" and d.who and #d.who > 0 and not NOBODY[d.who] and not string.find(d.who, "^The ") and not string.find(d.who, "^Because") and not string.find(d.who, "^Wave") and not string.find(d.who, "^Round") and not string.find(d.who, "^Radio") and not (life.ga and d.who == S.Content.gotAway.of(life).name) then
						met("person", "said " .. d.who, d.who .. ": " .. string.sub(d.line, 1, 60))
					end
					table.insert(STORY, (if d.who and d.who ~= "" then d.who .. ": " else "") .. d.line)
				elseif d.toast then
					table.insert(STORY, "[toast] " .. tostring(d.toast))
				elseif type(d.notice) == "table" then
					table.insert(STORY, "[notice] " .. tostring(d.notice.title) .. " " .. tostring(d.notice.text))
				end
			end
		end
		since = #h.pushes
	end
	local function heal()
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			hum.Health = hum.MaxHealth
		end
	end
	local function look(inst: any)
		local room = inst.rooms[inst.at]
		for _, m in room.monsters or {} do
			if not m.model or not m.model.Parent then
				continue
			end
			local id = (m.model and m.model:GetAttribute("Kind")) or (m.def and m.def.id) or "?"
			local def = Monsters.DEFS[id]
			met(if m.ga then "own" elseif m.boss then "boss" elseif m.mid then "guardian" else "foe", tostring(id), tostring((m.boss or m.ga) and m.model:GetAttribute("BossName") or def and def.name or id))
		end
		if room.event then
			met("event", room.event)
		end
		if room.turn then
			local d = Turns.DEFS[room.turn.id]
			local own = room.turn.own
			met("turn", if own then "own_" .. tostring(inst.theme) else room.turn.id, tostring(own and own.name or d and d.name or room.turn.id))
		end
	end
	local walked = 0
	local function through(inst: any)
		for _ = 1, 2500 do
			if inst.done and not (inst.ga and not inst.ga.over) then
				break
			end
			walked += 1
			heal()
			local pw = S.HunterLive.power and S.HunterLive.power.powers
			local offer = pw and pw.view(p)
			if offer and offer.open then
				met("choice", "gatepower", "one of three powers for this Gate")
				pw.pick(p, 1)
			end
			local room = inst.rooms[inst.at]
			local c = room.layout.center
			local out = room.layout.exitCF
			if room.task and room.task.id == "sleepers" and out then
				t.put(p, if room.state == "active" then out.Position + out.LookVector * 8 + V3.new(0, 3, 0) else (room.layout.near or c):Lerp(c, 0.3) + V3.new(0, 3, 0))
			else
				t.put(p, V3.new(c.X, (room.layout.floorY or c.Y) + 3, c.Z))
			end
			if room.state == "active" and not room.holdUntil then
				look(inst)
				if room.task and room.task.id ~= "clear" then
					room.task.over = true -- (what a goal asks for is gate_goals_check's)
				end
				for _, m in table.clone(room.monsters) do
					if D.hpOf(m) > 0 and not m.ga then
						m.hum.Health = 0
					elseif m.ga and D.hpOf(m) > 0 then
						m.hum.Health = math.max(1, m.hum.Health - m.hum.MaxHealth * 0.02)
					end
				end
			end
			wait(0.3)
		end
		return inst.done
	end
	local function goIn(inc: any): any
		for _ = 1, 8 do
			t.put(p, inc.pos + V3.new(22, 3, 0))
			local r = hana.call("hwRespond", { id = inc.id })
			wait(1.2)
			if not D.of(p) then
				r = hana.call("raidChoice", { mode = "solo" })
				wait(1.2)
			end
			if D.of(p) then
				break
			end
			if LOUD then
				print("   (not in yet: " .. tostring(r and (r.error or r.ok)) .. " " .. tostring(life.pending) .. ")")
			end
			wait(1.5)
		end
		return D.of(p)
	end
	local function setLevel(rank: number)
		-- (what a Gate pays, by first_hour_check: so that the gifts of the levels come when they come)
		local pay = PAY[rank] or 0
		progress.grant(p, session, pay, "gate")
	end
	do
		local X = Prog.XP
		local KILLS, BIG, CASTS, CR = { 33, 64, 70, 110 }, { 3, 3, 7, 10 }, { 137, 135, 380, 480 }, { 4, 3, 7, 12 }
		for r = 1, 4 do
			PAY[r] = X.kill[r] * (KILLS[r] * X.dungeonKill[r] * 0.77 + BIG[r]) + CASTS[r] * X.share[r] + CR[r] * X.crystal[r]
		end
	end
	-- ── the book: a Gate at a time ──
	local clockWas = os.clock()
	local function write(r: any)
		if not LOUD then
			return
		end
		print(string.format("min %3d  Gate %2d  %s level %d  %s / %s  way %s  goal %s  turns %s  own monster at %s   (%d s)", r.at / 60, r.g, LETTER[r.rank], r.level, tostring(r.place), tostring(r.layout), tostring(r.way), tostring(r.goal), r.turns, tostring(r.ga), os.clock() - clockWas))
		clockWas = os.clock()
		local by: { [string]: { string } } = {}
		for i = r.n0 + 1, r.n1 do
			by[new[i].kind] = by[new[i].kind] or {}
			table.insert(by[new[i].kind], new[i].what)
		end
		for _, kind in { "place", "move", "choice", "shape", "way", "goal", "event", "turn", "mood", "foe", "guardian", "boss", "own", "person", "rank" } do
			if by[kind] then
				print("      new " .. kind .. ": " .. table.concat(by[kind], " | "))
			end
		end
		print("      NEXT GOAL: " .. tostring(r.next))
		if r.home then
			print("      at home: " .. table.concat(r.home, " | "))
		end
		if LOUD then
			for _, s in r.story do
				print("          " .. string.sub(s, 1, 170))
			end
		end
	end
	local rank = 1
	at = 8 * 60
	local function walkOn()
		for _ = 1, 20 do
			life.pending, life.battle, life.run = nil, nil, nil
			local r = hana.call("hwWalk", { on = true })
			wait(0.5)
			if r and r.ok ~= false then
				wait(0.5)
				t.outside(hana)
				return
			end
			wait(1)
		end
	end
	-- in the street, for as long as it takes somebody to walk up: who is it, and what do they want?
	local People, Lands = S.HunterLive.people, S.Content.roads
	local DONE = { sky = { "sky_quest", 1 }, jeju = { "first_jeju", true }, steppe = { "steppe_job", true }, kettle = { "first_kettlehorn", true } }
	local lands = {}
	local function street(): number
		local took = 0
		People.nextFor[p] = nil
		local keep = S.HunterLive.power and S.HunterLive.power.keep
		for _ = 1, 50 do
			wait(0.5)
			if keep and keep.asking(p) then
				met("choice", "keep" .. Prog.levelOf(progress.xpOf(session)) // 10, "a power to keep for life: one of three")
				keep.pick(p, 1)
				took += 8
			end
			-- (they have the time: nobody waits for a turn here that a player would have walked off)
			if not People.live[p] and People.nextFor[p] then
				People.nextFor[p] = math.min(People.nextFor[p], 0)
			end
			local one = People.live[p]
			if one and one.prompts and not one.done then
				t.put(p, one.at + V3.new(0, 3, 5))
				wait(0.2)
				met("person", "street " .. one.want.key, one.want.name .. ", in the street: " .. tostring(one.want.open))
				one.prompts[1].Triggered:Fire(p)
				wait(0.3)
				took += 12
				local go = one.want.travel
				if go then
					local id = string.sub(one.want.key, 6)
					local r = hana.call("lifeTalk", { key = one.want.key, n = 1 })
					-- (a day boat casts off a few seconds later)
					local there = nil
					for _ = 1, 40 do
						wait(0.5)
						there = S.HunterLive.travel.where(p)
						if there == Lands.byId[id].name then
							break
						end
					end
					lands[id] = r.ok and there == Lands.byId[id].name
					met("place", "land " .. id, "OUT OF THE CITY: " .. tostring(there))
					met("choice", "land " .. id, "go there now, or not today")
					life.flags[DONE[id][1]] = DONE[id][2]
					wait(6)
					took += LAND
					hana.call("hwWalk", { on = false })
					session.citySpot = nil
					cards()
					walkOn()
				elseif one.want.choices then
					hana.call("lifeTalk", { key = one.want.key, n = 1 })
				end
				cards()
				break
			end
		end
		if LOUD and not People.live[p] then
			local ch = p.Character
			local near = 1e9
			for _, inc in S.HunterLive.incidents or {} do
				near = math.min(near, (inc.pos - ch.HumanoidRootPart.Position).Magnitude)
			end
			local want = sim.pack.lifeStreet.next(sim, life, {})
			print("      nobody came. A Gate at", near // 1, "home", ch:GetAttribute("AtHome"), "inside", p:GetAttribute("PlaceInside"), "word", want and want.key)
		end
		return took
	end
	walkOn()
	local rows = {}
	local inst: any = nil
	local toB = 0
	while gates < 26 and toB < 1 do
		gates += 1
		local n0 = #new
		table.clear(STORY)
		told()
		table.clear(STORY)
		local level = Prog.levelOf(progress.xpOf(session))
		local way = nil
		if not inst then
			local inc = G.next.find(p, nil, true)
			if not inc then
				check(false, "a Gate for them", gates)
				break
			end
			inst = goIn(inc)
			if not inst then
				check(false, "in at Gate " .. gates, tostring(life.pending))
				break
			end
		end
		way = inst.way and inst.way.id
		if way then
			met("way", way, WaysOn.words(way, inst.way.who and inst.way.who.name))
		end
		met("place", tostring(inst.theme), Types.title(inst.theme) or tostring(inst.theme))
		met("shape", tostring(inst.layout.kind))
		if inst.mood then
			met("mood", inst.mood.id, inst.mood.name or inst.mood.id)
		end
		if inst.goal then
			met("goal", inst.goal.id, inst.goal.name)
		end
		local secs = (if gates == 1 then 95 else GATE[rank]) * (if gates <= 6 then SLOW else FAST)
		local from = at
		local ok = through(inst)
		at = from + secs
		for _, a in inst.allies or {} do
			met("person", "ally " .. tostring(a.ally and a.ally.name), "beside you: " .. tostring(a.ally and a.ally.name))
		end
		if not ok then
			check(false, "Gate " .. gates .. " is cleared", tostring(inst.rooms[inst.at].state))
			break
		end
		local was = Prog.levelOf(progress.xpOf(session))
		setLevel(rank)
		-- (what the results plate says is next on the road: Milestones.WANTS, HaulCard)
		local next = Miles.want((Prog.levelOf(progress.xpOf(session))), "fighter")
		if next then
			met("want", "level " .. next.level, string.format("Level %d: %s", next.level, next.text))
		end
		for l = was + 1, Prog.levelOf(progress.xpOf(session)) do
			if LEVEL_MOVES[l] then
				met("move", "level" .. l, LEVEL_MOVES[l])
			end
		end
		for _, id in inst.turns or {} do
			local slot = string.match(id, "^made_(%u)$")
			if slot then
				met("move", slot, "their " .. slot .. " move, and a hall made for it")
			end
		end
		spend()
		wait(3)
		told()
		local ways = inst.ways
		local goal = nil
		pcall(function()
			local extra = nil
			pcall(function()
				extra = h.require(h.serverRoot.Opening).extraOf(session, life)
			end)
			goal = wanted(extra)
		end)
		table.insert(rows, { g = gates, rank = rank, at = from, level = level, place = Types.title(inst.theme), layout = inst.layout.kind, way = way, goal = inst.goal and inst.goal.id, turns = table.concat(inst.turns or {}, ","), ga = life.ga and life.ga.met, n0 = n0, n1 = #new, story = table.clone(STORY), next = goal and (goal.id .. ": " .. tostring(goal.text)) })
		-- on: by one of the doors, or home
		life.stats.strength = math.min(sim:statCap(life, "strength"), (life.stats.strength or 0) + 3)
		if gates % 3 ~= 0 and ways and not life.flags.hw_reassess_waiting then
			local book = HW.state(life).ways or { seen = {} }
			local which = if (book.seen[ways[1].id] or 0) <= (book.seen[ways[2].id] or 0) then 1 else 2
			G.next.go(p, inst.nextGate, nil, which)
			wait(1)
			at += 14
			inst = D.of(p)
		else
			at += 10
			D.leave(p)
			wait(2)
			hana.call("hwWalk", { on = false })
			wait(0.3)
			told()
			local b0 = #new
			cards()
			if not life.flags.hw_reassess_waiting then
				life.stats.vitality = sim:maxHealthOf(life)
				Loader.ageUp(sim, life)
			end
			sim:advance(life, sim.newReport(), true)
			cards()
			for _ = 1, 5 do
				sim:advance(life, sim.newReport(), true)
				cards()
			end
			people()
			local list = {}
			for i = b0 + 1, #new do
				if new[i].kind == "card" then
					table.insert(list, new[i].what)
				end
			end
			rows[#rows].home = list
			at += 25 + 8 * #list
			walkOn()
			at += street()
			inst = nil
		end
		people()
		rows[#rows].n1 = #new
		write(rows[#rows])
		local now = HW.playerRank(sim, life)
		if now > rank then
			rank = now
			met("rank", LETTER[rank], LETTER[rank] .. "-rank")
		end
		if rank >= 4 then
			toB += 1
		end
	end
	-- ── ten minutes at a time ──
	local GROUP = { place = "place", boss = "foe", guardian = "foe", own = "foe", foe = nil, move = "move", way = "choice", choice = "choice", person = "person", rank = "move", want = "want" }
	local from, to = nil, nil
	for _, e in new do
		if e.kind == "rank" then
			from = if e.id == "D" then e.t else from
			to = if e.id == "B" then e.t else to
		end
	end
	check(from and to, "from D-rank to B-rank", tostring(from) .. " " .. tostring(to))
	if not from or not to then
		return
	end
	print(string.format("D-rank at minute %.0f, B-rank at minute %.0f, %d Gates", from / 60, to / 60, gates))
	local thin = ""
	local dull = ""
	for ten = 0, to // 600 do
		local by: any = { place = {}, foe = {}, move = {}, choice = {}, person = {}, want = {} }
		for _, e in new do
			local g = GROUP[e.kind]
			if g and e.t // 600 == ten then
				table.insert(by[g], e.what)
			end
		end
		print(string.format("  minutes %d to %d", ten * 10, ten * 10 + 10))
		for _, g in { "place", "foe", "move", "choice", "person", "want" } do
			print(string.format("    %-7s %s", g, if #by[g] > 0 then table.concat(by[g], " | ") else "-"))
		end
		-- (the last ten end where they are B)
		local kinds, lacks = 0, ""
		for g, list in by do
			kinds += if #list > 0 and g ~= "want" then 1 else 0
			if #list == 0 and (g == "choice" or g == "person" or g == "want") then
				lacks ..= " " .. g
			end
		end
		if (ten + 1) * 600 <= to and lacks ~= "" then
			dull ..= string.format(" %d-%d without%s;", ten * 10, ten * 10 + 10, lacks)
		end
		if (ten + 1) * 600 <= to and kinds < 3 then
			thin ..= string.format(" %d-%d", ten * 10, ten * 10 + 10)
		end
	end
	check(thin == "", "every ten minutes bring something new of three kinds or more: a place, a foe, a move, a choice, a person", thin)
	check(dull == "", "and in every ten of them a choice, a person and a thing to want", dull)
	local twice, places = "", {}
	for _, r in rows do
		if places[r.place] then
			twice ..= string.format(" %s (Gates %d and %d)", r.place, places[r.place], r.g)
		end
		places[r.place] = r.g
	end
	check(twice == "", #rows .. " Gates, and no place twice", twice)
	local chase, c = nil, nil
	for _, e in new do
		chase = if e.kind == "own" and e.id == "chase" then e.t else chase
		c = if e.kind == "rank" and e.id == "C" then e.t else c
	end
	-- (its third meeting is three Gates after the second, GotAway; the card is there the next year at home)
	check(chase and c and to - chase >= 20 * 60, "whoever got away comes for somebody of theirs with twenty minutes to go to B-rank, or more", tostring(chase) .. " " .. tostring(to))
	local went, lost = 0, ""
	for id, ok in lands do
		went += 1
		lost ..= if ok then "" else " " .. id
	end
	check(went >= 3 and lost == "", went .. " lands somebody told them about, and each was there", lost)
end)
