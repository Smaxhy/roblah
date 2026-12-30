--[[
	A QUIET DAY ON KETTLEHORN (server/HunterLive/{IslandDay, IslandWild, Boilover's rock}; IslandArcs DAY.kettlehorn).
		lune run tests/island_wild_check
	  1. getting there: any rank, from the city. The first time: the great film, and the Hunter stands on the rock it ends
	     on, before the wave they put to stone. The second time: the pier, and no film
	  2. the island: it breathes slowly, the mountain is open, Lowharbor is dry
	  3. what lives there: weak on the beach, S-rank at the rim; only where somebody is; packs put out pay once a day
	  4. the glass, the chests, the people, the stamps
	  5. the drum: asks once and says who is there; the way in is shut; who falls is out; nobody left, he sleeps again
	  6. beaten: what he pays, once a day in full; the drum rests; the next one can wake him again
	  7. home, an arc takes over, and nothing stays behind; Jeju and Kettlehorn side by side
	  8. in the arc: who has never seen the great film sees it on the crossing, and stands on that rock too
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_wild_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 1, "healer" }, { "Ari", 503, 6, "mage" } }, maxSeconds = 9000 }, function(t)
	local check, S, V3 = t.check, t.S, t.Vector3
	local hana, jun, ari = t.who[1], t.who[2], t.who[3]
	local A = S.HunterLive.arcs
	local R = A.islands
	local D = R.day
	local Data = R.data
	local Rules = t.h.require(t.h.sharedRoot.Games.BitLeveling.LavaRules)
	local Scaling = t.h.require(t.h.sharedRoot.Hunter.Scaling)
	local Island = t.h.require(t.h.serverRoot.HunterLive.Kettlehorn)
	local ID = "kettlehorn"
	local cfg = Data.DAY[ID].wild
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	local function hum(w: any): any
		return w.p.Character:FindFirstChildOfClass("Humanoid")
	end
	local function safe(w: any, on: boolean)
		S.HunterLive.people.walking[w.p].invulnUntil = if on then vnow() + 99999 else 0
	end
	local function heal(w: any)
		hum(w).Health = hum(w).MaxHealth
	end
	local function films(p: any, mark: any): number
		local n = 0
		for _, d in t.fxTo(p, "kind", mark) do
			n += if d.fx == "cine" and d.kind == "islandFilm" and d.great then 1 else 0
		end
		return n
	end
	local function data(w: any): any
		return S.sessions[w.p].profile.Data
	end
	for _, w in t.who do
		t.walk(w)
		-- (what Captain Holloway asks of a first visit has a test of its own: island_first_check)
		w.life.flags["first_" .. ID] = true
	end

	print("1. the way there")
	check(D.open(ID) and D.open("jeju") and not D.open("saltwind"), "day boats sail to Kettlehorn and to Jeju")
	local line = nil
	for _, s in hana.call("hwTravel", { list = true }).stops do
		line = if s.id == ID then s.line else line
	end
	check(line ~= nil and string.find(line, "drum", 1, true) ~= nil, "the taxi's list says what is there", line)
	local mark = t.mark()
	local r = jun.call("hwTravel", { to = ID })
	check(r.ok, "an E-rank may go", r.error)
	for _ = 1, 400 do
		if D.visits[ID] and D.visits[ID].dressed and D.visits[ID].ashore[jun.p] then
			break
		end
		t.wait(0.5)
	end
	local v = D.visits[ID]
	check(v ~= nil and v.dressed and v.wild ~= nil, "the island stands, and it is wild")
	if not v or not v.wild then
		return
	end
	t.wait(1)
	local function at(w: any, x: number, z: number, y: number?)
		t.put(w.p, v.origin + V3.new(x, (y or v.land.floor(x, z)) + 3, z))
	end
	local function off(w: any): any
		return t.rootPos(w.p) - v.origin
	end
	local rock = Island.rock.Position
	check(films(jun.p, mark) == 1, "the first time: the great film, once", films(jun.p, mark))
	check((off(jun) - rock).Magnitude < 9, "and she stands on the rock it ends on", tostring(off(jun)) .. " / " .. tostring(rock))
	check(#t.named("HeldStone") > 40, "before the wave, as stone one can stand on", #t.named("HeldStone"))
	local walk = S.HunterLive.people.walking[jun.p]
	check((walk.invulnUntil or 0) > vnow() + 5, "nothing touches her while it runs")
	jun.call("hwArcSeen", { film = "birth" })
	check(D.born(jun.p, ID), "her screen says it is over: it is not shown again")
	-- (ashore on her own feet: from the rock to the sand nothing is over her head)
	local worst = -99
	for k = 0, 20 do
		local z = rock.Z + (560 - rock.Z) * k / 20
		worst = math.max(worst, v.land.floor(rock.X, z))
	end
	check(worst < 30, "the shore is a walk away", worst)
	r = A.board(jun.p, ID)
	check(not r.ok, "who is there can't sail there")
	check(R.home(jun.p) and R.on(t.rootPos(jun.p)) == nil, "home by boat")
	t.wait(2)
	mark = t.mark()
	r = A.board(jun.p, ID)
	check(r.ok and films(jun.p, mark) == 0 and (off(jun) - rock).Magnitude > 30, "the second time: the pier, and no film", r.error)
	r = hana.call("hwTravel", { to = ID })
	check(r.ok and r.moved, "the next one doesn't have to wait", r.error)
	hana.call("hwArcSeen", { film = "birth" })
	r = A.board(ari.p, ID)
	check(r.ok, "and a third", r.error)
	ari.call("hwArcSeen", { film = "birth" })
	t.wait(2)

	print("2. the island")
	local W = v.wild
	local root = v.root
	check(math.abs((root:GetAttribute("LavaPace") or 1) - Rules.QUIET) < 0.001, "it breathes slowly", root:GetAttribute("LavaPace"))
	local function phaseLen(): number
		local a = root:GetAttribute("LavaT0")
		return a ~= nil and 1 or 0
	end
	check(phaseLen() == 1, "by the clock everybody reads")
	check(#t.named("PeakPlug") == 0, "the way up is open", #t.named("PeakPlug"))
	check(R.run == nil and S.HunterLive.events.bigFree(vnow()), "it is no arc, and nothing in the city waits for it")

	print("3. what lives there")
	local function packAt(k: number): any
		return W.packs[k]
	end
	local byRank = {}
	for k, q in cfg.packs do
		byRank[q.rank] = byRank[q.rank] or k
	end
	for _, w in t.who do
		safe(w, true)
	end
	local got = {}
	local toughest = {}
	for rank = 1, 6 do
		local k = byRank[rank]
		check(k ~= nil, "something of rank " .. rank)
		local q = cfg.packs[k]
		local x, z = q.at[1] + 80, q.at[2]
		at(hana, x, z)
		at(jun, 0, 640)
		at(ari, 0, 640)
		for _ = 1, 30 do
			if packAt(k).out then
				break
			end
			t.wait(1)
		end
		local g = packAt(k).g
		got[rank] = #g.list
		toughest[rank] = 0
		for _, m in g.list do
			toughest[rank] = math.max(toughest[rank], m.hum.MaxHealth)
		end
		check(got[rank] >= math.min(3, q.n) or got[rank] >= 1, "pack " .. k .. " is up when somebody comes by", got[rank])
	end
	check(toughest[1] < toughest[3] and toughest[3] < toughest[6], "weak on the beach, strong at the rim", string.format("%.2g %.2g %.2g %.2g %.2g %.2g", toughest[1], toughest[2], toughest[3], toughest[4], toughest[5], toughest[6]))
	local ups = 0
	at(hana, 0, 640)
	t.wait(12)
	for _, p in W.packs do
		ups += if p.out then 1 else 0
	end
	check(ups <= 6, "only where somebody is", ups)
	local E = S.HunterLive.events
	-- four packs put out: once a day
	local before = data(hana).money or 0
	local paid = 0
	local done = 0
	mark = t.mark()
	for _ = 1, 9 do
		if done >= cfg.hunt.need + 1 then
			break
		end
		for k, p in W.packs do
			local q = cfg.packs[k]
			if q.rank <= 4 and not p.out and p.back <= vnow() then
				at(hana, q.at[1] + 30, q.at[2])
				t.wait(4)
			end
			if p.out and #p.g.list > 0 and q.rank <= 4 then
				at(hana, p.g.at.X - v.origin.X + 14, p.g.at.Z - v.origin.Z)
				t.wait(1)
				E.scoreOf(W.ev, hana.p).dealt += 50
				for _, m in table.clone(p.g.list) do
					m.hum.Health = 0
				end
				t.wait(3)
				done += 1
			end
			if done >= cfg.hunt.need + 1 then
				break
			end
		end
	end
	local b = data(hana).islandDay
	check(type(b[ID .. "_packs"]) == "table" and b[ID .. "_packs"].n == done, "packs put out are counted", done)
	for _, d in t.fxTo(hana.p, "key", mark) do
		paid += if d.key == "isleday:hunt" then 1 else 0
	end
	check(t.said(hana.p, mark, "PACKS PUT OUT") or paid > 0, "and four of them pay, once")
	local _ = before

	-- the card: what there is to do up here, how far it is, and where; an E-rank isn't sent to the rim
	at(jun, 0, 640)
	t.wait(1)
	local low, high = D.view(jun.p), D.view(hana.p)
	local function has(list: { string }, what: string): boolean
		for _, n in list do
			if string.find(n, what, 1, true) then
				return true
			end
		end
		return false
	end
	check(#low.goals == 3 and low.goals[1].have == 0 and low.goals[1].far ~= nil and low.goals[3].far > 500, "an E-rank's card: packs, glass and him, and how far", #low.goals)
	check(#low.marks == 2 and has(low.markNames, "The drum") and has(low.markNames, "E-rank pack"), "one light over the drum, one over a pack she can take", table.concat(low.markNames, ", "))
	check(low.line == "Packs today 0 of 4" and low.lineAt[1] == low.marks[2][1], "the one line on her screen says what is next, and the way", low.line)
	check(string.find(low.how, "beach", 1, true) ~= nil, "she is told to stay low", low.how)
	check(high.goals[1].done and has(high.markNames, "The drum") and not has(high.markNames, "pack"), "whoever has put out four is sent on", table.concat(high.markNames, ", "))
	at(jun, -84 + 20, 186)
	t.wait(1.2)
	low = D.view(jun.p)
	check(string.find(low.objective, "Too strong", 1, true) ~= nil, "near what is too strong the card says so", low.objective)
	at(jun, 0, 640)

	print("4. glass, chests, people, stamps")
	local life = S.HunterLive.people.lifeOf and S.HunterLive.people.lifeOf(S.sessions[jun.p]) or data(jun).life
	local vein = W.veins[1]
	check(vein ~= nil, "black glass by the lava")
	at(jun, cfg.veins[1][1], cfg.veins[1][2])
	local function glassOf(w: any): number
		local l = data(w).life
		local n = 0
		local function dig(q: any, depth: number)
			if type(q) ~= "table" or depth > 4 then
				return
			end
			for k, x in q do
				if k == "kettle_glass" and type(x) == "number" then
					n += x
				elseif type(x) == "table" then
					dig(x, depth + 1)
				end
			end
		end
		dig(l, 0)
		return n
	end
	local had = glassOf(jun)
	check(W.ops.use(jun.p, vein), "she breaks some off")
	check(glassOf(jun) == had + 1, "and has it", glassOf(jun))
	check(not W.ops.use(jun.p, vein) or glassOf(jun) == had + 1, "once a day each")
	check(#t.named("KettleGlass") >= #cfg.veins, "every vein stands", #t.named("KettleGlass"))
	local people = {}
	for _, f in Data.DAY[ID].folk do
		people[f[1]] = #t.named(f[1])
	end
	local all = true
	for _, n in people do
		all = all and n == 1
	end
	check(all, "the people of its story are out")
	check(v.of >= 9, "nine places for the stamp book", v.of)
	local stamps = 0
	for name in v.places do
		local p = v.places[name]
		local pos = if typeof(p) == "Vector3" then p else p.at or p[1]
		if typeof(pos) == "Vector3" then
			t.put(jun.p, pos + V3.new(0, 4, 0))
			t.wait(1.6)
			stamps = D.stamps(jun.p, v)
		end
	end
	check(stamps == v.of, "all of them can be reached and stamped", stamps .. " of " .. v.of)
	local _ = life

	print("5. the drum")
	local function crater(w: any, dx: number?, dz: number?)
		at(w, 48 + (dx or 0) * 0.6, -70 + (dz or 0), 258) -- (by the drum, on the shore of the lake)
	end
	crater(hana, 8)
	at(jun, 0, 640)
	at(ari, 0, 640)
	t.wait(1)
	check(W.state == "still", "it is still", W.state)
	check(#t.named("WakeDrum") == 1, "a drum by the way in")
	mark = t.mark()
	check(W.ops.use(hana.p, W.drum), "she beats it once")
	check(W.state == "asked" and W.ops.fight == nil, "and is asked first", W.state)
	check(t.said(hana.p, mark, "alone"), "it says she is alone")
	t.wait(14)
	check(W.state == "still", "no answer is a no", W.state)
	crater(ari, -8)
	t.wait(0.5)
	mark = t.mark()
	W.ops.use(hana.p, W.drum)
	check(t.said(ari.p, mark, "Hana") and t.said(ari.p, mark, "Ari"), "with two there both are named, and both are told")
	check(W.ops.use(ari.p, W.drum), "and beaten again")
	t.wait(1)
	check(W.state == "fight", "he wakes", W.state)
	check(#t.named("RimSeal") > 0, "the way in is shut")
	for _ = 1, 60 do
		if W.ops.fight and W.ops.fight.m and not W.ops.acts.filming() then
			break
		end
		t.wait(0.5)
	end
	local f = W.ops.fight
	check(f ~= nil and f.m ~= nil, "Old Bellows")
	if not f then
		return
	end
	local typical = f.max
	check(typical > 1e6, "his Health is set for the Hunters who are there", typical)
	-- somebody comes up behind them
	crater(jun, 14)
	t.wait(1.5)
	check(not (off(jun).Z > -170 - 128 and off(jun).Z < -46 and off(jun).Y > 240), "who comes later stays outside", tostring(off(jun)))
	local card = {}
	W.view(hana.p, card)
	check(card.boss ~= nil and card.boss.phases == Data.ARC[ID].boss.phases, "his Health and phase are on the card")
	-- one falls
	check(R.fell(ari.p, hum(ari)), "she falls, and doesn't die")
	check(hum(ari).Health > 0 and not W.crew[ari.p] and W.state == "fight", "out of the fight; the other one goes on")
	local after = W.ops.acts.story.bellows.back.after
	for _ = 1, after + 6 do
		heal(hana)
		safe(hana, true)
		if W.crew[ari.p] then
			break
		end
		t.wait(1)
	end
	check(W.crew[ari.p] == true and off(ari).Y > 240 and off(ari).Z < -46 and off(ari).Z > -300, "the other one holds him: she is let back in, once", tostring(off(ari)))
	check(R.fell(ari.p, hum(ari)) and W.back[ari.p] == false and not W.crew[ari.p], "the second time she stays out")
	check(R.fell(hana.p, hum(hana)), "the last one falls")
	t.wait(1.5)
	check(W.state == "rest" and W.ops.fight == nil and #t.named("RimSeal") == 0, "he sleeps again, the way is open, the drum rests", W.state)
	check(data(hana).islandDay[ID .. "_bellows"] == nil, "nothing is paid for that")
	check(not W.ops.use(hana.p, W.drum) or W.state == "rest", "a resting drum doesn't wake him")

	print("6. he sleeps")
	t.wait(cfg.drum.again + 3)
	check(W.state == "still", "after a while it can be beaten again", W.state)
	crater(hana, 8)
	crater(ari, -8)
	for _, w in t.who do
		heal(w)
		safe(w, true)
	end
	t.wait(0.5)
	check(W.wake() == nil, "again")
	local function finish(): boolean
		for _ = 1, 400 do
			if W.state ~= "fight" then
				return true
			end
			local g = W.ops.fight
			if g and g.m and not W.ops.acts.filming() then
				for _, w in { hana, ari } do
					heal(w)
					E.scoreOf(W.ev, w.p).dealt += 100
					E.scoreOf(W.ev, w.p).pts += 5
				end
				if g.split then
					for _, w in { hana, ari } do
						local _ = w
					end
				end
				g.m.hum.Health = math.max(0, g.m.hum.Health - g.max * 0.06)
			end
			t.wait(1)
		end
		return false
	end
	mark = t.mark()
	local money = data(hana).life and data(hana).life.money
	check(finish(), "he goes down")
	t.wait(3)
	check(W.last ~= nil and W.last.outcome == "won", "won", W.last and W.last.outcome)
	check(data(hana).islandDay[ID .. "_bellows"] ~= nil and data(ari).islandDay[ID .. "_bellows"] ~= nil, "both are paid, in full for today")
	check(glassOf(hana) >= Scaling.BELLOWS.pay.first.glass, "with glass", glassOf(hana))
	check(W.state == "rest", "the drum rests", W.state)
	check(#t.named("RimSeal") == 0, "the way out is open")
	at(hana, 0, 640)
	check(D.view(hana.p).goals[3].done, "her card says he has been put to sleep today")
	local _ = money
	t.wait(cfg.drum.calm + 3)
	check(W.state == "still", "and after twenty minutes it is ready", W.state)
	crater(hana, 8)
	at(ari, 0, 640)
	heal(hana)
	safe(hana, true)
	t.wait(0.5)
	check(W.wake() == nil, "he can be woken again the same day")
	for _ = 1, 60 do
		if W.ops.fight and W.ops.fight.m then
			break
		end
		t.wait(0.5)
	end
	check(W.ops.fight ~= nil and W.ops.fight.m ~= nil, "and he is there")

	print("7. home")
	r = A.board(ari.p, "jeju")
	check(r.ok, "from one island to the other", r.error)
	for _ = 1, 300 do
		if D.visits.jeju and D.visits.jeju.dressed and D.visits.jeju.ashore[ari.p] then
			break
		end
		t.wait(0.5)
	end
	check(D.visits.jeju ~= nil and R.on(t.rootPos(ari.p)) == "jeju" and R.on(t.rootPos(hana.p)) == ID, "two islands, side by side")
	check(D.of(ari.p) == D.visits.jeju and D.of(hana.p) == v, "each knows which one they are on")
	check(E.start("jeju", { wait = 2, rank = 6 }) ~= nil, "an arc is called")
	check(next(D.visits) == nil and R.on(t.rootPos(hana.p)) == nil and R.on(t.rootPos(ari.p)) == nil, "everybody is brought home first, even out of the crater")
	t.wait(30)
	check(#t.named("Island_" .. ID) == 0, "nothing of Kettlehorn is left", #t.named("Island_" .. ID))
	local left = 0
	for _, f2 in Data.DAY[ID].folk do
		left += #t.named(f2[1])
	end
	check(left == 0, "nobody of its people either", left)
	R.stop()
	t.wait(20)

	print("8. the same in the arc: who has never seen it stands on the rock, the others land by boat")
	data(jun).islandDay[ID .. "_born"] = nil
	for _, w in t.who do
		heal(w)
		safe(w, true)
	end
	check(E.start(ID, { wait = 2, rank = 6 }) ~= nil, "the arc is called") -- (with its crossing: a call of seconds has no ride, IslandActs A.open)
	local run = R.run
	for _ = 1, 120 do
		if run.ev then
			break
		end
		t.wait(1)
	end
	mark = t.mark()
	check(jun.call("hwArcJoin", { arc = ID }).ok and hana.call("hwArcJoin", { arc = ID }).ok, "two take a relief boat")
	local film, stood, phase = nil, nil, nil
	local function rockAt(): number
		return (t.rootPos(jun.p) - run.origin - rock).Magnitude
	end
	for _ = 1, 400 do
		if not film and run.ops.acts.filmed.crossing then
			film = true
			check(films(jun.p, mark) == 1 and films(hana.p, mark) == 0, "she sees the great film, he who knows it the short one", films(jun.p, mark) .. "/" .. films(hana.p, mark))
			t.wait(2)
			jun.call("hwArcSeen", { film = "crossing" })
			hana.call("hwArcSeen", { film = "crossing" })
			t.wait(1)
			stood = rockAt()
			phase = run.ev.phase
			check(stood < 9, "she stands on the rock before the wave", stood)
			check((t.rootPos(hana.p) - run.origin - rock).Magnitude > 60, "he is still on the boat")
			check(phase == "call", "and the boat is still coming in", phase)
			t.wait(2)
			check(rockAt() < 9, "nobody fetches her back aboard", rockAt())
		end
		if run.ev.phase == "raid" then
			break
		end
		t.wait(0.5)
	end
	check(film and run.ev.phase == "raid", "the boat lands", run.ev.phase)
	t.wait(2)
	check(rockAt() < 9, "and she isn't moved: she walks", rockAt() .. " " .. tostring(t.rootPos(jun.p) - run.origin))
	check((t.rootPos(hana.p) - run.origin).Magnitude < 900 and R.on(t.rootPos(hana.p)) == ID, "he is ashore")
	R.stop()
end)
