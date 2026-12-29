--[[
	THE NUMBER OVER YOUR HEAD, PLAYED (Games/BitLeveling/MeasureArc, server/HunterLive/Measure): from the
	morning's card to the reward, on the live server.
	  1. who gets the card: rank A and up or an upgraded class, once; a B-rank Hunter never
	  2. alone: the morning, a choice that is kept, the exam centre from the Hunter record's button, the three
	     halls, the Weigher, his piece for the class, the title, the date
	  3. each hall asks what it says: the wrong order calls another and never fails; the scales hang level down
	     the middle, tip at the edge, drop nobody out of the world and come back; the ruler's stretches are marked
	     first, most of the floor is always there, and none of it ends anybody
	  4. the Weigher: level pans open him, uneven ones strike the heavier half and only that half; nobody hangs in
	     a pan longer than he may; an empty pan opens him; the last tenth comes once
	  5. with two, and the raid as often as you like (a star more each time)
	Run: lune run tests/measure_act1_check          (part=halls | boss | two | menu)
]]
local process = require("@lune/process")
local Rig = require("./work_rig")
local only = nil
for _, a in process.args do
	only = string.match(a, "^part=(.+)$") or only
end
Rig.run("measure_act1_check", { maxSeconds = 60000, hunters = { { "Kai", 711, 6, "fighter" }, { "Mira", 712, 5, "mage" }, { "Noa", 713, 4, "assassin" } } }, function(t)
	local check, S, sim = t.check, t.S, t.sim
	local V = t.Vector3
	local HL = S.HunterLive
	local D = HL.dungeons
	local Arc = t.h.require(t.h.sharedRoot.Games.BitLeveling.MeasureArc)
	local Halls = t.h.require(t.h.serverRoot.HunterLive.Measure.Halls)
	local TUNE = t.h.require(t.h.serverRoot.HunterLive.Measure.Weigher).TUNE
	local kai, mira, noa = t.who[1], t.who[2], t.who[3]
	local clock = t.h.now
	local function hum(w: any): any
		return w.p.Character and w.p.Character:FindFirstChildOfClass("Humanoid")
	end
	local function heal(w: any)
		local h = hum(w)
		if h then
			h.Health = h.MaxHealth
		end
	end
	local function clear(w: any)
		D.leave(w.p)
		t.wait(6)
		local l = w.life
		l.battle, l.battleWith, l.battleDone, l.pending, l.run, l.queue = nil, nil, nil, nil, nil, {}
	end
	local function alive(room: any): { any }
		local out = {}
		for _, m in room.monsters or {} do
			if D.hpOf(m) > 0 then
				table.insert(out, m)
			end
		end
		return out
	end
	-- (a blow as HunterLive's hurt lands one, without a weapon's ceiling: the Gate's say first)
	local function strike(m: any, amount: number, life: any)
		local through = m.guard(m, amount, false, life)
		if through > 0 then
			m.hum.Health = math.max(0, m.hum.Health - through)
		end
	end
	local function fell(m: any, w: any)
		m.inertUntil = 0
		strike(m, m.hum.MaxHealth * 3, w.life)
	end

	print("1. who gets the card")
	do
		if not Arc.LIVE then
			print("  (the act is still off: played here all the same)")
			Arc.LIVE = true
		end
		local function dealt(w: any, up: boolean?): boolean
			w.life.scheduled, w.life.history.tm_number = {}, nil
			w.life.flags.upgraded_1 = up or nil
			S.Content.story.year(sim, w.life, sim.newReport())
			for _, s in w.life.scheduled do
				if s.event == "tm_number" then
					return true
				end
			end
			return false
		end
		check(dealt(kai), "an S-rank Hunter's year brings the morning")
		check(dealt(mira), "an A-rank's too")
		check(not dealt(noa), "a B-rank's doesn't")
		check(dealt(noa, true), "unless the class is upgraded")
		noa.life.flags.upgraded_1 = nil
		for _, w in t.who do
			w.life.scheduled = {}
		end
		local r = noa.call("hwMeasure")
		check(r and r.ok == false and noa.life.pending == nil, "and the button says no to a B-rank", r and r.error)
	end

	-- the way in: the button, the card, GO IN
	local function goIn(w: any, first: number?): any
		clear(w)
		t.walk(w)
		local r = w.call("hwMeasure")
		if not (r and r.ok) then
			check(false, "the button opens its card", r and r.error)
			return nil
		end
		if w.life.pending == "tm_number" then
			w.call("choose", { index = first or 1 })
			t.wait(0.5)
			w.life.pending = nil
			w.call("hwMeasure")
		end
		w.card = w.life.pending
		w.call("choose", { index = 1 })
		t.wait(1)
		local inst = D.of(w.p)
		check(inst ~= nil, "GO IN opens the Gate (" .. tostring(w.card) .. ")")
		return inst
	end
	local function waitFor(secs: number, fn: () -> any): any
		for _ = 1, math.floor(secs / 0.1) do
			local x = fn()
			if x then
				return x
			end
			t.wait(0.1)
		end
		return nil
	end

	-- ── the halls ──
	local function waiting(w: any, inst: any)
		local room = inst.rooms[1]
		t.put(w.p, room.layout.center + V.new(0, 3, 0))
		waitFor(12, function()
			return room.trial and #alive(room) > 0
		end)
		local T = room.trial
		check(T ~= nil and T.goal == "order" and #alive(room) >= 4, "the Waiting Hall fills", T and #alive(room))
		local list = alive(room)
		table.sort(list, function(a, b)
			return (a.tmNumber or 0) < (b.tmNumber or 0)
		end)
		local n0 = #list
		check(T.low == list[1], "the smallest number is the one that's lit")
		fell(list[#list], w)
		t.wait(0.6)
		check(T.wrong == 1 and #alive(room) == n0 and not inst.done, "the wrong one calls another, and that is all", string.format("%d wrong, %d left of %d", T.wrong, #alive(room), n0))
		for _ = 1, 60 do
			heal(w)
			local low = T.low
			if room.state == "cleared" or inst.at > 1 or #alive(room) == 0 then
				break
			end
			if low and D.hpOf(low) > 0 then
				fell(low, w)
			end
			t.wait(1.1)
		end
		check(T.wrong == 1, "in order, it calls nobody", T.wrong)
		check(waitFor(12, function()
			return room.state == "cleared" or inst.at > 1
		end), "and the hall is done", room.state)
	end
	local function balance(w: any, inst: any)
		local room = inst.rooms[2]
		local L = room.layout
		t.put(w.p, (L.near or L.center) * 1 + V.new(0, 3, 0))
		local pit = L.pits and L.pits[1]
		check(pit ~= nil and pit.whole, "the Balance: the floor ends from wall to wall")
		if not pit then
			return
		end
		local shore = V.new(L.center.X, L.floorY + 3, pit.z1 + 14)
		t.put(w.p, shore)
		waitFor(14, function()
			heal(w)
			return room.trial and room.trial.bridges
		end)
		local T = room.trial
		if not T or not T.bridges then
			check(false, "its scales are up", room.state)
			return
		end
		local far = true
		for _, m in alive(room) do
			far = far and m.home.Z < pit.z0
		end
		check(#T.bridges == 3 and far and #alive(room) >= 5, "three scales for bridges, and everything waits on the other side", #T.bridges .. " " .. #alive(room))
		local b = T.bridges[1]
		local mid = b.at.Position
		-- (stand still, and see what it does)
		local function stand(x: number, secs: number, k: number?): boolean
			for _ = 1, math.floor(secs * 10) do
				heal(w)
				t.put(w.p, mid + V.new(x, 3, 0))
				t.wait(0.1)
				if b.overUntil then
					return true
				end
			end
			return false
		end
		check(not stand(0, 6), "down the middle it never tips")
		local t0 = clock()
		check(stand(Halls.SCALE.wide / 2 - 1, 6), "at the edge it does")
		check(clock() - t0 > 1.8, "after a fair while", clock() - t0)
		check(b.floor.CanCollide == false, "and there is nothing to stand on")
		-- (down they go)
		local h = hum(w)
		h.Health = h.MaxHealth
		local before = h.Health
		t.put(w.p, mid + V.new(6, -13, 0))
		t.wait(0.8)
		local root = w.p.Character.PrimaryPart
		local z, y = root.Position.Z, root.Position.Y
		check((z > pit.z1 or z < pit.z0) and y > L.floorY - 1, "a fall puts you back on firm ground", string.format("z %.0f (hole %.0f to %.0f) y %.1f", z, pit.z0, pit.z1, y - L.floorY))
		check(h.Health < before and h.Health > before * 0.8 and w.life.alive, "for a little Health", h.Health / before)
		check(waitFor(5, function()
			return b.floor.CanCollide and not b.overUntil
		end), "and it hangs level again")
		-- two, one each side
		local pull = D.classTrial.measure.halls.scales.load
		local two, on = pull(b, { { at = mid + V.new(8, 3, 0) }, { at = mid + V.new(-8, 3, 10) } })
		local one = pull(b, { { at = mid + V.new(8, 3, 0) } })
		check(on == 2 and math.abs(two) < 0.01 and one > 0.5, "two people, one each side, hang it level", string.format("%.2f %.2f", two, one))
		-- over, and down with them
		t.put(w.p, V.new(L.center.X, L.floorY + 3, pit.z0 - 16))
		for _ = 1, 40 do
			heal(w)
			for _, m in alive(room) do
				fell(m, w)
			end
			t.wait(0.6)
			if room.state == "cleared" or inst.at > 2 then
				break
			end
		end
		check(room.state == "cleared" or inst.at > 2, "the hall is done from the other side", room.state)
	end
	local function ruler(w: any, inst: any)
		local room = inst.rooms[3]
		local L = room.layout
		t.put(w.p, L.center + V.new(0, 3, 0))
		waitFor(14, function()
			heal(w)
			return room.trial and room.trial.bands
		end)
		local T = room.trial
		if not T or not T.bands then
			check(false, "the Ruled Floor wakes", room.state)
			return
		end
		local most, worst, crossed, unmarked = 0, 1, {}, 0
		local h = hum(w)
		local seen: { [any]: number } = {}
		local n0 = #t.h.pushes
		for _ = 1, 700 do
			local now = clock()
			local out = 0
			for i, b in T.bands do
				if b.outUntil > now then
					out += 1
					crossed[i] = true
					if not seen[b] then
						seen[b] = now
						if b.hot and b.hot - now < Halls.RULER.warn - 0.4 then
							unmarked += 1
						end
					end
				else
					seen[b] = nil
				end
			end
			most = math.max(most, out)
			-- (the worst Hunter there is: stands on whatever is crossed out)
			for _, b in T.bands do
				if b.outUntil > now then
					t.put(w.p, V.new(L.center.X, L.floorY + 3, b.z))
				end
			end
			worst = math.min(worst, h.Health / h.MaxHealth)
			if h.Health / h.MaxHealth < 0.16 then
				heal(w)
			end
			if _ % 20 == 0 then
				local l = alive(room)
				if l[1] then
					fell(l[1], w)
				end
			end
			t.wait(0.1)
			if room.state == "cleared" or inst.at > 3 then
				break
			end
		end
		local n = 0
		for _ in crossed do
			n += 1
		end
		check(n >= 4, "stretch after stretch is crossed out", n)
		check(unmarked == 0, "each marked first", unmarked)
		check(most <= Halls.RULER.gone and most * 2 < Halls.RULER.n, "and more than half of the floor is always there", most)
		check(w.life.alive and not inst.done, "standing on every one of them doesn't end anybody", worst)
		local told = 0
		for i = n0 + 1, #t.h.pushes do
			local p = t.h.pushes[i].payload
			if type(p) == "table" and p.fx == "telegraph" and p.shape == "line" and p.source == "hazard" then
				told += 1
			end
		end
		check(told >= n, "the marks were sent", told)
		check(room.state == "cleared" or inst.at > 3, "ten of them down, and the hall is done", room.state .. " " .. tostring(T.fell) .. "/" .. tostring(T.want))
	end
	t.waitFor, t.goIn = waitFor, goIn

	-- ── the Weigher ── (a way to fight: side(k) -> which side to stand on; who gets hurt is counted)
	local function toBoss(w: any, inst: any): any
		local room = inst.rooms[#inst.rooms]
		for _ = 1, 100 do
			heal(w)
			if inst.boss and not room.holdUntil then
				return inst.boss
			end
			if inst.at >= #inst.rooms then
				t.put(w.p, room.layout.center + V.new(0, 3, 10))
			else
				local r = inst.rooms[inst.at]
				t.put(w.p, r.layout.center + V.new(0, 3, 0))
			end
			t.wait(0.5)
		end
		return inst.boss
	end
	local function weigher(w: any, inst: any, more: { any }?)
		local boss = toBoss(w, inst)
		local g = boss and boss.weigh
		check(g ~= nil and boss.own == "weigher", "the Weigher comes out, and runs himself", boss and tostring(boss.own))
		if not g then
			return
		end
		local room = inst.rooms[#inst.rooms]
		local all = { w }
		table.move(more or {}, 1, #(more or {}), 2, all)
		local function at(side: number, off: number?): any
			return g.at + g.right * (side * 14) + g.face * (off or 6) + V.new(0, 3, 0)
		end
		-- level pans
		local function both(k: number)
			t.put(w.p, at(1))
			strike(boss.m, boss.maxHp * k, w.life)
			t.put(w.p, at(-1))
			strike(boss.m, boss.maxHp * k, w.life)
		end
		t.put(w.p, at(1))
		strike(boss.m, boss.maxHp * 0.02, w.life)
		check(g.R > 0 and g.L == 0, "a blow from the right lands in the right pan", string.format("%.0f %.0f", g.L, g.R))
		t.wait(0.4)
		check((boss.m.model:GetAttribute("Tilt") or 0) > 0.4, "and the beam leans that way", boss.m.model:GetAttribute("Tilt"))
		t.put(w.p, at(-1))
		strike(boss.m, boss.maxHp * 0.02, w.life)
		local hp0 = D.hpOf(boss.m)
		check(waitFor(40, function()
			heal(w)
			return (g.level or 0) >= 1 or (g.struck or 0) >= 1
		end) and (g.level or 0) == 1, "level: he can't strike, and stands open", string.format("level %s struck %s", tostring(g.level), tostring(g.struck)))
		check((boss.m.exposedUntil or 0) > clock(), "open is open")
		check(D.hpOf(boss.m) <= hp0, "he never heals", D.hpOf(boss.m) - hp0)
		-- uneven: the heavier half is struck, and only that one
		t.wait(4)
		t.put(w.p, at(1))
		strike(boss.m, boss.maxHp * 0.03, w.life)
		local struck = waitFor(40, function()
			heal(w)
			return (g.struck or 0) >= 1
		end)
		check(struck and boss.m.model:GetAttribute("WeigherSide") == "R", "uneven: he strikes the heavier half", boss.m.model:GetAttribute("WeigherSide"))
		local mark = nil
		for i = #t.h.pushes, math.max(1, #t.h.pushes - 40), -1 do
			local p = t.h.pushes[i].payload
			if type(p) == "table" and p.fx == "telegraph" and p.shape == "line" and (p.width or 0) >= 30 then
				mark = p
				break
			end
		end
		check(mark ~= nil and mark.time >= 1.25, "the whole half is marked, a second and a quarter at least", mark and mark.time)
		if mark then
			local x = mark.at[1] + 0
			local rel = (V.new(x, 0, mark.at[3]) - V.new(g.at.X, 0, g.at.Z)):Dot(g.right)
			check(rel - mark.width / 2 >= -0.5, "and nothing over the line", rel - mark.width / 2)
		end
		local h = hum(w)
		h.Health = h.MaxHealth
		t.put(w.p, at(-1, 30))
		t.wait(0.05)
		-- ── to 60%: the pan
		for _, x in all do
			heal(x)
		end
		strike(boss.m, D.hpOf(boss.m) - boss.maxHp * 0.585, w.life)
		waitFor(10, function()
			heal(w)
			return boss.phase == 2 and not room.holdUntil
		end)
		check(boss.phase == 2, "at 60% he changes", boss.phase)
		local longest, was, held = 0, 0, 0
		local function hang(help: boolean, secs: number): string?
			local n = g.weighed or 0
			g.freed = nil
			for _ = 1, math.floor(secs * 10) do
				for _, x in all do
					heal(x)
				end
				if g.held then
					was += 0.1
					longest = math.max(longest, was)
					held += 1
					if help and held % 4 == 0 then
						strike(boss.m, boss.maxHp * 0.001, w.life)
					end
				else
					was = 0
					if (g.weighed or 0) > n and g.freed then
						return g.freed
					end
					-- (stands still under it)
					t.put(w.p, at(-1, 26))
				end
				t.wait(0.1)
			end
			return nil
		end
		check(hang(true, 60) == "broke", "caught in a pan: three blows break the chain", g.freed)
		local root = w.p.Character.PrimaryPart
		check(not root.Anchored and root.Position.Y < room.layout.floorY + 8, "and you are back on the floor", root.Position.Y - room.layout.floorY)
		check(hang(false, 60) == "dropped", "nobody hits: he puts you down himself", g.freed)
		check(longest <= TUNE.pan.hang + 0.5, "nobody hangs longer than he may", longest)
		check(not w.p.Character.PrimaryPart.Anchored and w.life.alive, "alive, and free")
		-- (out from under it)
		local n = g.empty or 0
		local stood, out, seen, story, began = false, nil :: any, nil, {}, os.clock()
		for _ = 1, 900 do
			for _, x in all do
				heal(x)
			end
			-- (stands still, sees the mark, and steps out from under it)
			local did = boss.m.model:GetAttribute("WeigherDoes")
			if did ~= "pan" then
				stood = true
			end
			-- (and stays out: what he does is said until just before it lands)
			-- (one step, 28 studs, and stands there: his left and right turn with him)
			if not out and did == "pan" and stood then
				out = at(1, 26)
			end
			if did ~= seen then
				seen = did
				table.insert(story, string.format("%s at %.1f", tostring(did), os.clock() - began))
			end
			t.put(w.p, out or at(-1, 26))
			t.wait(0.1)
			if (g.empty or 0) > n or g.held then
				break
			end
		end
		check((g.empty or 0) > n, "stepped out of: the pan comes down empty, and opens him", string.format("held %s after %.1f s; %s; out %s", tostring(g.held ~= nil), os.clock() - began, table.concat(story, ", "), tostring(out)))
		-- ── the last tenth
		t.wait(3)
		local hp = D.hpOf(boss.m)
		strike(boss.m, hp - boss.maxHp * 0.095, w.life)
		waitFor(12, function()
			heal(w)
			return g.counted
		end)
		check(g.counted and boss.m.model:GetAttribute("PansOff") == true, "the last tenth: his pans come off", boss.phase)
		strike(boss.m, boss.maxHp, w.life)
		check(D.hpOf(boss.m) > 0, "nothing brings him down before his count is seen", D.hpOf(boss.m))
		local learns = boss.rules -- (server/HunterLive/BossRules)
		if learns then
			check(learns.learns == true and learns.last == nil and learns.own == nil, "he learns, as they all do; the rest is his own")
		end
		-- (the count, walked: the other half each time)
		local C = TUNE.count
		h = hum(w)
		h.Health = h.MaxHealth
		local first = nil
		for _ = 1, math.floor((C.n * C.step + 0.6) * 10) do
			local tilt = boss.m.model:GetAttribute("Tilt") or 0
			first = first or tilt
			t.put(w.p, at(if tilt > 0 then -1 else 1, 12))
			t.wait(0.1)
		end
		check(h.Health / h.MaxHealth > 0.35, "stepped over on the count, you walk out of it", h.Health / h.MaxHealth)
		check(waitFor(6, function()
			return (boss.m.exposedUntil or 0) > clock() + 1
		end), "and after nought he is open")
		both(0.002)
		check(not inst.done, "he is still standing")
	end
	t.weigher, t.waiting, t.balance, t.ruler = weigher, waiting, balance, ruler
	local function down(w: any, inst: any)
		local boss = inst.boss
		for _, x in t.who do
			if inst.players[x.p] == "in" then
				heal(x)
			end
		end
		fell(boss.m, w)
		waitFor(15, function()
			return inst.done
		end)
		check(inst.done and inst.state == "won", "the Weigher falls, and it is won", inst.state)
		t.wait(1.5)
	end
	local function has(w: any, class: string, stars: number): boolean
		return table.find(w.life.stash or {}, string.format("w_%s_%d", Arc.ARM[class], stars)) ~= nil
	end

	if only == nil or only == "halls" or only == "boss" then
		print("2. alone")
		kai.life.flags.tm_told, kai.life.flags.tm_wrote, kai.life.flags.tm_quiet = nil, nil, nil
		local v = HL.upgrades.view(kai.session)
		check(v.measure and v.measure.at == "number", "the Hunter record has the button", v.measure and v.measure.button)
		local inst = goIn(kai)
		if inst then
			check(kai.life.flags.tm_told == true and inst.measureHelp == "tm_told", "the choice of that morning is kept, and is worth something in there", inst.measureHelp)
			check(inst.theme == "examhall" and #inst.rooms == 4, "the folded exam centre: three halls and the room behind them", tostring(inst.theme) .. " " .. #inst.rooms)
			if only ~= "boss" then
				print("3. the halls")
				waiting(kai, inst)
				balance(kai, inst)
				ruler(kai, inst)
			else
				for i = 1, 3 do
					for _ = 1, 80 do
						heal(kai)
						if inst.at > i or inst.rooms[i].state == "cleared" then
							break
						end
						t.put(kai.p, inst.rooms[i].layout.center + V.new(0, 3, if i == 2 then -60 else 0))
						for _, m in alive(inst.rooms[i]) do
							fell(m, kai)
						end
						t.wait(0.5)
					end
				end
			end
			print("4. the Weigher")
			weigher(kai, inst)
			down(kai, inst)
			check(has(kai, "fighter", Arc.STARS), "his piece for the class", table.concat(kai.life.stash or {}, " "))
			check(kai.life.flags.title_uncounted == true and kai.life.flags.tm_weighed == true, "the title, and the act is done")
			clear(kai)
			kai.life.scheduled = {}
			S.Content.story.year(sim, kai.life, sim.newReport())
			local date = false
			for _, s in kai.life.scheduled do
				date = date or s.event == "tm_date"
			end
			check(date, "and the year after there is the date")
		end
	end
	if only == nil or only == "two" then
		print("5. the raid, with a friend")
		kai.life.flags.tm_told, kai.life.flags.tm_weighed = true, true
		mira.life.flags.tm_told = true
		clear(kai)
		clear(mira)
		t.walk(mira)
		kai.call("crewInvite", { userId = mira.p.UserId })
		local crew = mira.call("crewRespond", { userId = kai.p.UserId, accept = true })
		check(crew and crew.ok ~= false, "a crew of two", crew and crew.error)
		local wins = tonumber(kai.life.flags.tm_wins) or 0
		local inst = goIn(kai)
		check(kai.card == "tm_again" and inst and inst.story == "measure_1r", "afterwards the button opens the raid", kai.card)
		if inst then
			local r = mira.call("battleJoin", { host = kai.p.UserId, carried = true })
			check(r and r.ok and r.dungeon, "Mira goes in after them", r and r.error)
			t.wait(1)
			for i = 1, 3 do
				for _ = 1, 100 do
					heal(kai)
					heal(mira)
					if inst.at > i or inst.rooms[i].state == "cleared" then
						break
					end
					local c = inst.rooms[i].layout.center + V.new(0, 3, if i == 2 then -60 else 0)
					t.put(kai.p, c)
					t.put(mira.p, c + V.new(4, 0, 0))
					for _, m in alive(inst.rooms[i]) do
						fell(m, kai)
					end
					t.wait(0.5)
				end
			end
			local n = 0
			for _, st in inst.players do
				n += if st == "in" then 1 else 0
			end
			check(n == 2, "both of them are in it", n)
			weigher(kai, inst, { mira })
			down(kai, inst)
			check((tonumber(kai.life.flags.tm_wins) or 0) == wins + 1, "a win more", kai.life.flags.tm_wins)
			check(has(kai, "fighter", if wins > 0 then Arc.STARS + 1 else Arc.STARS), "a star more on the piece", table.concat(kai.life.stash or {}, " "))
			check(has(mira, "mage", Arc.STARS), "and the friend has one for their own class", table.concat(mira.life.stash or {}, " "))
		end
		clear(kai)
		local again = goIn(kai)
		check(again ~= nil, "and it opens again, as often as you like")
	end

	if only == nil or only == "menu" then
		print("6. the mod menu, and how hard he hits")
		S.Config.admin = S.Config.admin or {}
		S.Config.admin.users = S.Config.admin.users or {}
		table.insert(S.Config.admin.users, kai.p.UserId)
		t.walk(kai)
		clear(kai)
		local function op(to: string): string?
			t.wait(1.5)
			local r = kai.call("admin", { op = "measure", to = to })
			return if r and r.ok then nil else tostring(r and r.error)
		end
		local err = op("card")
		check(err == nil and kai.life.pending == "tm_number", "THE CARD: the morning is up", err or kai.life.pending)
		local n0 = #t.h.pushes
		err = op("halls")
		local inst = D.of(kai.p)
		check(err == nil and inst and inst.story == "measure_1" and inst.at == 1, "THE HALLS: you stand in the exam centre", err)
		local film = 0
		for i = n0 + 1, #t.h.pushes do
			local p = t.h.pushes[i].payload
			if type(p) == "table" and p.fx == "cine" and p.kind == "measureCentre" then
				film += 1
			end
		end
		check(film == 1, "with its opening, once", film)
		err = op("boss")
		inst = D.of(kai.p)
		check(err == nil and inst and inst.at == #inst.rooms, "THE WEIGHER: straight to him", err)
		local boss = inst and toBoss(kai, inst)
		check(boss and boss.own == "weigher" and boss.weigh ~= nil, "and he runs himself there too", boss and boss.own)
		if boss then
			-- (stood still under everything he throws, an S-rank's full bar: no one blow is the end, and it isn't a pat)
			local h, big, took, hits = hum(kai), 0, 0, 0
			for _ = 1, 700 do
				heal(kai)
				local was = h.Health
				t.wait(0.1)
				local lost = (was - h.Health) / h.MaxHealth
				if lost > 0.005 then
					big, took, hits = math.max(big, lost), took + lost, hits + 1
				end
				if inst.done then
					break
				end
			end
			check(hits >= 6 and big <= TUNE.most.strike[2] + 0.02 and took / hits > 0.1 and kai.life.alive, "no blow is ever a whole bar, and none is a pat", string.format("%d blows, %.0f%% on average, %.0f%% the worst", hits, took / math.max(1, hits) * 100, big * 100))
			print(string.format("        %d blows in 70 s, %.0f%% of an S-rank's bar on average, %.0f%% the worst", hits, took / math.max(1, hits) * 100, big * 100))
			local own = 0
			for i = n0 + 1, #t.h.pushes do
				local p = t.h.pushes[i].payload
				if type(p) == "table" and p.fx == "telegraph" and p.own == "weigher" then
					own += 1
				end
			end
			check(own >= hits, "his marks are drawn his way", own)
		end
		err = op("raid")
		inst = D.of(kai.p)
		check(err == nil and inst and inst.story == "measure_1r", "THE RAID, out of the one Gate and into the next", err)
		clear(kai)
	end
end)
