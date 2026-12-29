--[[
	HOW THE STREETS ARE (server/HunterLive/CityOrder): a part of the city where a Gate broke is uneasy or
	in chaos, looks it, and gets better with every Gate that's cleared there.
		lune run tests/streets_check
	1. a Gate somebody let go in their own life has its place in the walked city, and says which Gate
	2. the street there is dressed: wreckage, barriers, burnt ground, shut shops, a guild's patrol, fewer people
	3. nothing stands in the way of a car or of somebody walking, and both go round the wreckage
	4. Gates cleared bring it back, they calm the life's own city and count on its page
	5. a break in the street does the same, and holding it takes most of that back at once
	   A Gate you leave to others: its card says who lives there and whether somebody else would go; you
	   hear who went, or that it broke, and what that cost. Coming back counts as coming
	6. a Gate she walks into for real and clears counts once, though it ends in the city and on her card
	7. streets given up in a life are fenced off here, shut and nearly empty, for as long as it takes;
	   Gates cleared open them again
	Exit code 1 on any failure.
]]
local Rig = require("./work_rig")

Rig.run("streets_check", { hunters = { { "Mina", 501, 4, "fighter" }, { "Sol", 502, 2, "mage" } }, civilians = 40, maxSeconds = 4000 }, function(t)
	local S, sim, check, V = t.S, t.sim, t.check, t.Vector3
	local O = S.HunterLive.order
	check(O ~= nil, "the streets are looked after")
	if not O then
		return
	end
	local CO = t.h.require(t.h.serverRoot.HunterLive.CityOrder)
	local Map = t.h.require(t.h.serverRoot.HunterLive.Map)
	local City = t.h.require(t.h.serverRoot.HunterLive.CityLife)
	local Npcs = t.h.require(t.h.serverRoot.HunterLive.Npcs)
	local F = sim.pack.fallout
	local mina = t.who[1]
	local function flat(a, b)
		return V.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function parts(name)
		local out = {}
		for _, p in t.named(name) do
			if p:GetAttribute("Streets") == "harbor" then
				table.insert(out, p)
			end
		end
		return out
	end
	-- 1. (a warehouse in a life is the harbor here; any other name has one place, always the same)
	check(CO.home("the old warehouse district") == "harbor" and CO.home("the fish market") == "market" and CO.home("Dadar") == CO.home("Dadar") and Map.district(CO.home("Dadar")) ~= nil, "a life's Gate has its place in this city")
	t.walk(mina)
	-- (a walk begins at home; the street is outside it)
	S.HunterLive.homes.forget(mina.p)
	mina.p.Character:SetAttribute("AtHome", nil)
	t.put(mina.p, Map.marks.plaza + V.new(0, 4, 0))
	t.wait(5)
	check(O.level("harbor") == 0 and #parts("Barrier") == 0, "nothing happened yet: every street is calm and bare")
	F.shake(sim, mina.life, mina.life.district, 72, "the old warehouse district", nil)
	t.wait(5)
	local n, a = O.level("harbor")
	local pub = t.h.dm:GetService("ReplicatedStorage"):FindFirstChild("BitLevelingCity")
	local d = pub and pub.Districts:FindFirstChild("harbor")
	check(n == 2 and d and d:GetAttribute("Streets") == 2 and string.find(d:GetAttribute("StreetsLine"), "the Gate at the old warehouse district", 1, true) ~= nil, "she let a Gate go, and Harbor Yards says so: " .. tostring(d and d:GetAttribute("StreetsLine")))
	check(#parts("Barrier") == 0, "and nothing is put up while nobody is near")
	-- 2.
	local calm = O.people("downtown")
	t.put(mina.p, a.at + V.new(12, 4, 0))
	t.wait(25)
	local bars, burnt, cones = parts("Barrier"), parts("Scorch"), parts("Cone")
	check(#bars >= 8 and #burnt >= 2 and #cones >= 8, string.format("%d barriers, %d cones and %d burnt places round it", #bars, #cones, #burnt))
	local roles = 0
	for _, list in { bars, burnt, cones } do
		for _, p in list do
			roles += if p:GetAttribute("WorldRole") == nil then 1 else 0
		end
	end
	check(roles == 0 and burnt[1] and burnt[1]:FindFirstChild("Column") ~= nil, "each has a model of its own, and the burnt ground still smokes")
	-- (the smoke in the air is the client's: it has to know where)
	local columns = 0
	for _, g in (a.wreck and a.wreck.groups) or {} do
		for _, p in g.parts do
			columns += if p:FindFirstChild("Column") then 1 else 0
		end
	end
	local told = d:GetAttribute("StreetsAt")
	check(columns == 1 and told and flat(told, a.at) < 0.1, "a tall column stands over the wreckage, and every screen is told where the smoke is", string.format("%d columns, %s for %s", columns, tostring(told), tostring(a.at)))
	check(Map.shutterCount() > 0, "the shops round it are shut: " .. Map.shutterCount())
	check(#a.patrol >= 2 and #a.patrol <= 4, #a.patrol .. " of a guild's people walk there")
	local one = a.patrol[1]
	check(one and one.model:GetAttribute("Patrol") == "harbor" and flat(one.model.PrimaryPart.CFrame.Position, a.at) < 260, "near the place, with a name: " .. tostring(one and one.model.Name))
	check(calm == 1 and O.people("harbor") <= 0.3, "and hardly anybody else is out")
	local st = S.HunterLive.streetLife
	local me = nil
	for _, m in (st and st.here) or {} do
		me = if m.player == mina.p then m else me
	end
	check(me and me.want <= 6, "the street wants only " .. tostring(me and me.want) .. " people near her")
	-- 3. (cars keep to their lanes, 8 out from the middle of a road; people to the walking graph)
	local bad = {}
	local function toWalk(at)
		local best = math.huge
		for i, links in Map.links do
			local p = Map.waypoints[i]
			if flat(p, at) < 90 then
				for _, j in links do
					local q = Map.waypoints[j]
					local pq, pa = V.new(q.X - p.X, 0, q.Z - p.Z), V.new(at.X - p.X, 0, at.Z - p.Z)
					local k = math.clamp(pa:Dot(pq) / math.max(1e-6, pq:Dot(pq)), 0, 1)
					best = math.min(best, (pa - pq * k).Magnitude)
				end
			end
		end
		return best
	end
	for _, p in bars do
		local at = p.CFrame.Position
		local near = math.min(toWalk((p.CFrame * t.CFrame.new(-2.7, 0, 0)).Position), toWalk((p.CFrame * t.CFrame.new(2.7, 0, 0)).Position))
		local rel = at - Map.ORIGIN
		local function off(v)
			local k = math.clamp(math.floor((v - Map.line(0)) / Map.PITCH + 0.5), 0, Map.N)
			return math.abs(v - Map.line(k))
		end
		local lane = math.min(off(rel.X), off(rel.Z))
		if near < 3 or lane < Map.LANE + 5 then
			table.insert(bad, string.format("%.1f from the walk, %.1f from the road's middle", near, lane))
		end
	end
	check(#bad == 0, "no barrier stands where people walk or cars drive", bad[1])
	-- (which stretches of road are shut: from one crossing to the next)
	local function shutRoads()
		local out = {}
		for key, node in Map.roads.nodes do
			for to in node.links do
				if City.closed(key .. ">" .. to) then
					table.insert(out, { node.pos, Map.roads.nodes[to].pos })
				end
			end
		end
		return out
	end
	local w = a.wreck
	local roads = shutRoads()
	check(w and w.parts > 20 and flat(w.at, a.at) < 1 and #roads >= 2 and #roads <= 8, string.format("a street full of wreckage (%d pieces), and %d lanes past it are shut to cars", w and w.parts or 0, #roads))
	check(Npcs.dangers["streets:harbor"] ~= nil and Npcs.pathClear(a.at + V.new(60, 0, 0), a.at - V.new(60, 0, 0)) == false, "nobody walks through it")
	-- 4.
	local u0, alive0 = F.state(mina.life).streets[mina.life.district].u, F.state(mina.life).alive
	local ids = 0
	local function clear(who)
		ids += 1
		local inc = { id = 88000 + ids, key = "test" .. ids, pos = a.at, ground = a.at, label = "Pier 9 in Harbor Yards", rank = 3, monsters = {}, responders = {} }
		-- (it only has to be there while it's cleared: the city's own clock isn't what's checked)
		table.insert(S.HunterLive.incidents, inc)
		O.gateEnd({ gateKey = inc.key, rank = 3, players = { [who or mina.p] = "in" } }, "won")
		table.remove(S.HunterLive.incidents)
	end
	do
		clear()
		t.wait(4)
		local u1 = F.state(mina.life).streets[mina.life.district]
		check(u1 and u1.u < u0 - 10 and F.state(mina.life).alive > alive0, string.format("she clears one there: her own city calms (%d, was %d), and %d people are alive because of it", u1 and u1.u or 0, u0, F.state(mina.life).alive - alive0))
		local deed = F.state(mina.life).list[#F.state(mina.life).list]
		check(deed and deed.k == "came" and F.view(mina.life).last[1].did == "You went into the Harbor Yards Gate.", "and it's on her page: " .. tostring(F.view(mina.life).last[1] and F.view(mina.life).last[1].did))
		local mid, wide = F.state(mina.life).streets[mina.life.district].u, F.state(mina.life).alive
		clear(t.who[2].p)
		local now = F.state(mina.life).streets[mina.life.district].u
		check(now < mid and now > mid - 10 and F.state(mina.life).alive == wide, string.format("Sol clears the next one: that helps her city too, by less (%d, was %d), and nobody thanks her for it", now, mid))
		for _ = 1, 3 do
			clear()
		end
		t.wait(6)
		check(O.level("harbor") == 0 and #parts("Barrier") == 0 and d:GetAttribute("Streets") == 0 and d:GetAttribute("StreetsAt") == nil, "five cleared, and the barriers and the smoke are gone")
		local crew, less, all = 0, false, w and w.parts or 0
		for _ = 1, 60 do
			t.wait(5)
			if w then
				crew = math.max(crew, #w.crew)
				less = less or (w.parts < all and w.parts > 0)
				if w.state == "clear" then
					break
				end
			end
		end
		check(w and w.state == "clear" and crew >= 1 and less and #shutRoads() == 0 and Npcs.dangers["streets:harbor"] == nil, string.format("a repair crew of %d takes the wreckage away piece by piece, and the cars are back", crew))
		local came = 0
		for _, th in F.state(mina.life).list do
			came += if th.k == "came" then 1 else 0
		end
		check(came == 1, "an evening of Gates is one thing to remember, not five")
	end
	-- 5. (a real one first: the city's own Gate breaks, and is held)
	local E = S.HunterLive.events
	local site = Map.sitesIn("newtown")[1] or Map.sitesIn("downtown")[1]
	local there = Map.districtAt(site.pos).id
	local _, real = E.start("break", { site = site, rank = 1 })
	local ev = nil
	for _ = 1, 40 do
		t.wait(1)
		for _, x in E.list do
			ev = if x.kind == "break" and x.inc == real then x else ev
		end
		if ev then
			break
		end
	end
	t.wait(1)
	local _, b = O.level(there)
	check(real and b and b.level == 1 and b.why == F.gateName(F.short(real.label)), "a Gate breaks in the street, and that part of the city is uneasy since " .. tostring(b and b.why) .. " broke")
	if ev and b then
		local was = b.u
		E.finish(ev, "won")
		check(b.u < was * 0.6 and b.level == 0, string.format("it's held: calm again (%.0f, was %.0f)", b.u, was))
	end
	local at = Map.sitesIn("market")[1].pos
	local inc = { id = 88100, pos = at, ground = at, label = "the arcade in Market Street", rank = 3 }
	O.broke(inc)
	local lvl, m = O.level("market")
	check(lvl == 1 and m.why == "the Market Street Gate", "a Gate breaks in Market Street: it's uneasy since " .. tostring(m.why) .. " broke")
	local before = m.u
	O.over(inc, "won", { mina.p })
	check(m.u < before * 0.5 and O.level("market") == 0, "the Hunters there held it: most of that is taken back at once")
	O.broke(inc)
	O.broke(inc)
	check(O.hold(at) == true, "and in chaos the repair crew waits")
	local u2 = m.u
	t.wait(28)
	check(m.u < u2 - 1.5 and m.u > u2 - 4, string.format("it gets better by itself, slowly (%.0f, and %.0f half a minute later)", u2, m.u))
	-- 5b. (left to others. The dice of who goes are the test's own)
	do
		local L5, real, odds = F.D.LIVE, F.liveStake, 1
		F.liveStake = function(...)
			local s = real(...)
			s.odds = odds
			return s
		end
		local function lets()
			local n = 0
			for _, th in F.state(mina.life).list do
				n += if th.k == "let" then 1 else 0
			end
			return n
		end
		local function walkUp(i, rank)
			local g = S.HunterLive.spawn({ site = S.HunterLive.sites[i], rank = rank or 2, kind = "gate" })
			mina.life.pending, mina.life.queue = nil, {}
			t.put(mina.p, g.pos + V.new(22, 3, 0))
			t.wait(1)
			local m = t.mark()
			local r = mina.call("hwRespond", { id = g.id })
			local got = nil
			for _ = 1, 10 do
				got = t.fxTo(mina.p, "raidChoice", m)[1]
				if got then
					break
				end
				t.wait(0.2)
			end
			return g, got and got.gate, m, r
		end
		-- nobody else goes
		odds = 0
		local g, card, m, r = walkUp(3)
		local s = card and card.stake
		check(s and string.find(s.line, "people live", 1, true) ~= nil and type(s.skip) == "string" and s.leave == true, "a Gate's card says who lives there and who else would go: " .. tostring(s and s.line) .. " / " .. tostring(s and s.skip), r and (r.error or r.toast))
		local raid = g.at.raid
		local was = lets()
		local l = mina.call("gateLeave", {})
		check(l and l.ok and type(l.line) == "string" and g.broke == true and g.at.raid == nil and raid ~= nil, "she leaves it, and nobody else goes: " .. tostring(l and l.line), l and l.error)
		check(mina.call("gateLeave", {}).ok == false, "and it's left once, not twice")
		local held = 0
		for _ = 1, 100 do
			t.wait(1)
			held += 1
			if g.broken then
				break
			end
		end
		t.wait(1)
		check(held >= CO.HOLDS[1] - 3 and held <= CO.HOLDS[2] + 3, string.format("it holds for a while yet (%d s)", held))
		check(g.broken == true and t.said(mina.p, m, L5.titles.now), "it breaks, and she's told she can still go")
		t.put(mina.p, Map.marks.plaza + V.new(0, 4, 0))
		for _, x in E.list do
			if x.kind == "break" and x.inc == g then
				E.finish(x, "lost")
				break
			end
		end
		for _ = 1, 240 do
			if g.left == nil then
				break
			end
			t.wait(1)
		end
		local th = F.state(mina.life).list[#F.state(mina.life).list]
		check(g.left == nil and t.said(mina.p, m, L5.titles.broke) and lets() == was + 1 and th.k == "let", "when it's over she hears what it cost")
		check(th and (th.dead or 0) == (g.casualties or 0) and th.who ~= nil, string.format("the same number as in the news (%s), one of them by name: %s", tostring(th and th.dead), tostring(th and th.who and th.who.f)))
		local st = F.state(mina.life).streets[mina.life.district]
		check(st and st.u > 0, "her life's city is worse for it")
		local later = false
		for _, x in mina.life.scheduled do
			later = later or (type(x.event) == "string" and string.sub(x.event, 1, 3) == "fo_")
		end
		check(later or t.said(mina.p, m, "broke"), "and the next thing her life tells her is about it")
		-- somebody else goes
		odds = 1
		local g2, _, m2 = walkUp(9)
		mina.call("gateLeave", {})
		check(g2.at.raid ~= nil and g2.at.breakAt == nil, "somebody else goes: nothing about the Gate changes")
		was = lets()
		t.put(mina.p, Map.marks.plaza + V.new(0, 4, 0))
		for _ = 1, 330 do
			if g2.left == nil then
				break
			end
			t.wait(1)
		end
		check(g2.left == nil and t.said(mina.p, m2, L5.titles.others) and lets() == was, "she hears who went instead of her, and nothing is held against her")
		-- a change of mind
		local g3 = walkUp(15)
		mina.call("gateLeave", {})
		O.went(mina.p, g3)
		check(next(g3.left) == nil, "going in after all: it was never left")
		-- (a Gate that comes with a story, and one far too strong, can't be left: nobody asked her)
		local far = S.HunterLive.spawn({ site = S.HunterLive.sites[21], rank = 6, kind = "gate" })
		far.readRank = 6
		check(O.stake(mina.life, far).leave == nil and O.leave(mina.p, far) == false, "a Gate far too strong for her isn't hers to leave")
		F.liveStake = real
		t.wait(5) -- (a card that was just closed doesn't come back at once)
		mina.life.scheduled, mina.life.queue, mina.life.pending = {}, {}, nil
		F.state(mina.life).streets, F.state(mina.life).fell, F.state(mina.life).given = {}, {}, nil
	end
	-- 6. (a new year of her life: an evening's Gates are one deed)
	local D = S.HunterLive.dungeons
	mina.life.age += 1
	mina.life.pending, mina.life.queue = nil, {}
	local open = S.HunterLive.spawn({ site = S.HunterLive.sites[1], rank = 3, kind = "gate" })
	t.put(mina.p, open.pos + V.new(22, 3, 0))
	t.wait(1)
	local st6 = F.state(mina.life)
	local was, deeds = st6.alive, st6.n
	F.shake(sim, mina.life, mina.life.district, 50, "Dadar", nil)
	local damage = 0
	for _, n in mina.life.gw.damage do
		damage += n
	end
	D.forceGoal, D.forceLayout = "clear", "linear" -- (always the same Gate: the loop below only knows how to fight)
	local r = mina.call("hwRespond", { id = open.id })
	r = if D.of(mina.p) then r else mina.call("raidChoice", { mode = "solo" })
	t.wait(0.5)
	local inst = D.of(mina.p)
	check(inst ~= nil, "she walks into a Gate", r and r.error)
	if inst then
		for _ = 1, 900 do
			if inst.done then
				break
			end
			local hum = mina.p.Character:FindFirstChildOfClass("Humanoid")
			hum.Health = hum.MaxHealth
			local room = inst.rooms[inst.at]
			local c, out = room.layout.center, room.layout.exitCF
			if room.task and room.task.id == "sleepers" and out then
				t.put(mina.p, if room.state == "active" then out.Position + out.LookVector * 8 + V.new(0, 3, 0) else (room.layout.near or c):Lerp(c, 0.3) + V.new(0, 3, 0))
			else
				t.put(mina.p, V.new(c.X, (room.layout.floorY or c.Y) + 3, c.Z))
			end
			if room.state == "active" and not room.holdUntil then
				for _, m in table.clone(room.monsters) do
					if D.hpOf(m) > 0 and not (room.task and not room.task.awake) then
						m.hum.Health = 0
					end
				end
			end
			t.wait(0.3)
		end
		t.wait(3)
		local after = 0
		for _, n in mina.life.gw.damage do
			after += n
		end
		local new = st6.alive - was
		check(inst.state == "won" and st6.live and st6.live.n == 1, string.format("and clears it: that's one Gate she went into, not two (%s)", tostring(st6.live and st6.live.n)), tostring(inst.state))
		check(new >= 1 and st6.n - deeds <= 1 and st6.streets[mina.life.district].u > 50 - 2 * 17, string.format("%d people are alive because of it, once, and her city calms once (%d, was 50)", new, st6.streets[mina.life.district].u))
		check(after == damage, "and no other city of her life changes")
		local news = mina.life.gw.news[#mina.life.gw.news]
		check(news and news.you ~= nil and string.find(news.you, "You went in", 1, true) ~= nil, "the News tells it: " .. tostring(news and news.text) .. " / " .. tostring(news and news.you))
	end
	-- 7. (somebody else's life: nothing else is wrong there, and a district that's given up is never calm)
	local sol = t.who[2]
	t.walk(sol)
	S.HunterLive.homes.forget(sol.p)
	sol.p.Character:SetAttribute("AtHome", nil)
	t.put(sol.p, Map.marks.plaza + V.new(0, 4, 0))
	F.state(mina.life).streets = {} -- (Dadar, from part 6, is in the same part of this city)
	local st7 = F.state(sol.life)
	st7.streets, st7.live = {}, nil
	st7.given = { n = 0, place = "the temple stairs", district = sol.life.district, age = sol.life.age, left = 2 }
	t.wait(5)
	local n7, g = O.level("hillside")
	local d7 = pub.Districts:FindFirstChild("hillside")
	local function line7(): string
		return tostring(d7 and d7:GetAttribute("StreetsLine"))
	end
	local function posts7(): number
		local k = 0
		for _, p in t.named("Barrier") do
			k += if p:GetAttribute("Streets") == "hillside" then 1 else 0
		end
		return k
	end
	check(CO.home("the temple stairs") == "hillside" and n7 == 1 and g.given == 2 and line7() == "Given up. 2 more Gates cleared here open it again.", "streets are given up in Sol's life, and in the city they are too: " .. line7())
	local shut0 = Map.shutterCount()
	t.put(sol.p, g.at + V.new(12, 4, 0))
	t.wait(25)
	local bars7, share, shut7 = posts7(), O.people("hillside"), Map.shutterCount() - shut0
	check(bars7 >= 12 and share <= 0.22, string.format("fenced off along the kerbs (%d barriers), and hardly anybody out (%.0f%%)", bars7, share * 100))
	check(shut7 >= 6, shut7 .. " shops round it are shut")
	t.wait(200)
	check(O.level("hillside") == 1 and posts7() == bars7, "it doesn't get better by itself")
	F.live(sim, sol.life, { place = "the bathhouse", rank = 2 })
	t.wait(4)
	check(line7() == "Given up. One more Gate cleared here opens it again." and posts7() == bars7, "one Gate cleared: " .. line7())
	F.live(sim, sol.life, { place = "the bus depot", rank = 2 })
	t.wait(5)
	check(st7.given == nil and O.level("hillside") == 0 and posts7() == 0 and O.people("hillside") == 1, "and another: the fence is gone, and people are back", string.format("given %s, level %d, %d barriers, %.2f of the people, u %.0f, life %.0f, why %s", tostring(st7.given ~= nil), (O.level("hillside")), posts7(), O.people("hillside"), g.u, g.life, tostring(g.why)))
end)
