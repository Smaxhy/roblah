--[[
	ACT TWO, THE LONG BEAT (BitLeveling, server; a part of IslandActs, for an island whose arc has a boss in its middle:
	def.beat, and Games/BitLeveling/KettlehornStory `drum`). Once so many tasks are done (or after so long) the sea
	draws back from the drowned town (film), and at the end of its street sits the last drummer.

	  the bar      four beats, and a rest. He strikes on the FOURTH, always: the mark is on the ground from the second
	               on. client/LavaGauge counts the four with you. Hurt, he does two things on one beat, then faster
	  the answer   every fifth bar he asks. The four copper drums in his hall light up one after the other. Strike them
	               in that order before he starts again: he stops, and takes far more for some seconds. A wrong one, or
	               too late, and the whole hall shakes (half of it for whoever stands by a drum)
	  Sabine       went in before you and lies under one of his drums
	  the choice   when he has put down his sticks: take the drum along (Old Bellows listens to it), or break it (nothing
	               calls the rocks any more). One of two boards, the most votes
	Nobody stops him in time: he drums on, and twice as many rocks fall. The climb waits for this and no longer.

		IslandDrum.install(ctx, A, help) -> W
		W.step(now), W.hold(dt), W.waits(now) -> bool, W.lord() -> { m, name, at, phase, phases }?
		W.strike(player, k), W.vote(player, id), W.view(player, v) -> bool, W.over(), W.clear()
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Drum = {}
local V = Vector3.new
Drum.TICK = 0.05

-- what he plays, by how much of him is left: each bar one of these, in this order (two at once: both on the fourth beat)
Drum.BARS = {
	{ { "kv_one" }, { "kv_two" }, { "kv_lane" }, { "kv_close" }, { "kv_drumroll" } },
	{ { "kv_lanes" }, { "kv_one", "kv_two" }, { "kv_fan" }, { "kv_drumroll" }, { "kv_lane", "kv_close" } },
	{ { "kv_one", "kv_two" }, { "kv_lanes", "kv_one" }, { "kv_fan" }, { "kv_drumroll", "kv_two" }, { "kv_lane", "kv_close" } },
}

function Drum.install(c: any, A: any, h: any): any
	local T = A.story and A.story.drum
	local B = c.def.beat
	local function nothing() end
	if not T or not B then
		return { state = "none", step = nothing, hold = nothing, view = nothing, clear = nothing, over = nothing, lord = nothing, waits = function()
			return false
		end }
	end
	local L, R, run, ops, def, rng = c.L, c.R, c.run, c.ops, c.def, c.rng
	local Kit = c.Kit
	local ashore, near = c.ashore, c.near
	local Island = require(script.Parent:WaitForChild(def.module)) :: any
	local Attacks = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("CarnivalAttacks")) :: any
	local W: any = { state = "in", bars = 0, good = 0, bad = 0, votes = {}, boards = {}, drums = {}, landed = 0 }
	W.T = T
	local seat = nil
	local function clockNow(): number
		local ok, t = pcall(function()
			return workspace:GetServerTimeNow()
		end)
		return if ok and type(t) == "number" then t else os.clock()
	end
	local function spot(q: any, up: number?): Vector3
		return run.at(q[1], q[2], up or 0)
	end
	local function there(): { any }
		return near(seat, 120)
	end
	local function fighters(): { any }
		local out = {}
		for _, p in there() do
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			local root = Kit.rootOf(p)
			if hum and hum.Health > 0 and root and Kit.flat(root.Position, seat) < T.wide + 22 then
				table.insert(out, p)
			end
		end
		return out
	end

	-- ── the hall ──
	local function build()
		local builder, model = h.builder("DrumFight")
		W.model = model
		for k, q in T.answer.at do
			local at = V(q[1], run.land.floor(q[1], q[2]) + 0.8, q[2])
			Island.drum(builder, at, 7)
			local d: any = { k = k, at = run.origin + at }
			d.thing = c.thing({
				name = "CopperDrum", at = d.at + V(0, 5, 0), size = V(4, 3, 4), clear = 1, verb = T.answer.verb, object = T.answer.object, hold = 0, reach = 12, enabled = false,
				on = function(player)
					return W.strike(player, k)
				end,
			})
			W.drums[k] = d
		end
		local P = T.pinned
		if not A.saved[P.who] and not A.gone[P.who] then
			A.stand(P.who, spot(P.at, 0.6), spot(P.look))
			pcall(function()
				A.who[P.who].r.model:SetAttribute("Doing", "sit")
				local at = V(P.at[1], run.land.floor(P.at[1], P.at[2]) + 0.7, P.at[2])
				Island.drum(builder, at + V(0, 0, -3.4), 6.5)
			end)
			if A.who[P.who] and A.who[P.who].thing then
				A.who[P.who].thing.prompt.Enabled = false
			end
			W.pinned = c.thing({
				name = "Pinned", at = spot(P.at, 3), size = V(4, 5, 4), clear = 1, verb = P.verb, object = P.object, hold = P.hold, reach = 11,
				on = function(player, th)
					th.used = true
					th.prompt.Enabled = false
					W.pinned = nil
					A.saved[P.who] = true
					c.points(player, 3)
					A.speak(P.who, P.thanks, nil, 5)
					pcall(function()
						A.who[P.who].r.model:SetAttribute("Doing", nil)
					end)
					task.delay(5, function()
						if R.run == run and not run.over and W.state ~= "over" then
							local q = T.pinned.to or { 0, -690 }
							A.stand(P.who, spot(q), spot(T.seat))
						end
					end)
					return true
				end,
			})
		end
	end

	-- ── him ──
	local own = nil
	local function wake(now: number)
		local g = c.group("drum", seat, 150)
		W.g = g
		local m = ops.lord(B, seat + V(0, 4, 0), seat, g, {
			title = "THE DROWNED TOWN · bring a team", times = B.times or 0.42,
			take = function()
				return if W.asks then 0.5 else 1 -- (he hears nothing but the drums)
			end,
		})
		if not m then
			W.state = "over"
			return
		end
		W.m = m
		A.kin.seat(m, seat, spot(T.look))
		own = A.kin.share(m, T.share)
		W.phase = 1
		W.state, W.barAt, W.limitAt = "fight", now + 3.2, now + T.limit
		m.busyUntil, m.exposedUntil = now + 3, nil
		h.everyone({ fx = "monster", what = "burst", at = h.v3(seat + V(0, 6, 0)), r = 12, c = { 255, 178, 90 } })
		h.note(T.fight)
		if T.first and A.who[T.first[1]] then
			A.speak(T.first[1], T.first[2], nil, 5)
		end
	end
	local function beatOf(): number
		return if W.phase >= 3 then T.fast else T.beat
	end
	local function tell(m: any, at: number, beat: number, ask: boolean?)
		-- (the bar, on the shared clock: his arms and the four dots on the screen go by it)
		local t0 = clockNow() + at
		for _, x in { m.model, run.root } do
			pcall(function()
				x:SetAttribute("DrumT0", t0)
				x:SetAttribute("DrumBeat", beat)
				x:SetAttribute("DrumAsks", ask or nil)
			end)
		end
	end
	local function aim(list: { any }): any
		local p = list[rng:NextInteger(1, math.max(1, #list))]
		return p and A.kin.aim(p)
	end
	-- one bar
	local function bar(now: number)
		local m = W.m
		local who = fighters()
		if #who == 0 then
			W.barAt = now + 1
			return
		end
		local beat = beatOf()
		W.bars += 1
		if W.bars % T.answer.every == 0 then
			return W.ask(now, who)
		end
		local list = Drum.BARS[W.phase]
		W.turn = (W.turn or 0) + 1
		local play = list[(W.turn - 1) % #list + 1]
		tell(m, 0, beat)
		W.barNow = { t0 = now, beat = beat }
		local four = now + beat * 3
		W.casts = {}
		for _, id in play do
			local a = Attacks.find(id)
			table.insert(W.casts, { id = id, at = math.max(now, four - a.t), tgt = aim(who) })
		end
		W.barAt = four + T.rest * (if W.phase >= 3 then 0.8 else 1)
		-- (a second at the middle of a long one: the roll goes on for two beats more)
		if play[1] == "kv_drumroll" then
			W.barAt += beat * 0.6
		end
	end

	-- ── what he asks ──
	function W.ask(now: number, who: { any })
		local Q = T.answer
		local order = {}
		if #who <= 2 then
			-- (one or two of you: round the hall, one way or the other. Nobody can be in two places)
			local round = { 1, 2, 4, 3 }
			local from, way = rng:NextInteger(0, 3), if rng:NextNumber() < 0.5 then 1 else -1
			for i = 0, 3 do
				table.insert(order, round[(from + i * way) % 4 + 1])
			end
		else
			local left = { 1, 2, 3, 4 }
			while #left > 0 do
				table.insert(order, table.remove(left, rng:NextInteger(1, #left)))
			end
		end
		local beat = math.max(0.62, beatOf())
		local lit = 4 * beat + 0.2
		local secs = Q.seconds + (if #who <= 1 then Q.alone or 4 else 0)
		W.asks = { order = order, have = 0, from = now + lit, untilT = now + lit + secs, seconds = secs }
		W.casts = {}
		tell(W.m, 0, beat, true)
		W.m.busyUntil = math.max(W.m.busyUntil or 0, W.asks.untilT)
		W.barAt = W.asks.untilT + 1.5
		if not W.asked then
			W.asked = true
			h.note(Q.ask)
		end
		local at = {}
		for i, k in order do
			at[i] = h.v3(W.drums[k].at + V(0, 6.8, 0))
		end
		h.everyone({ fx = "isle", drum = { ask = order, at = at, beat = beat, seconds = secs } })
		task.delay(lit, function()
			if W.asks and W.state == "fight" then
				for _, d in W.drums do
					pcall(function()
						d.thing.prompt.Enabled = true
					end)
				end
			end
		end)
	end
	local function rest()
		for _, d in W.drums do
			pcall(function()
				d.thing.prompt.Enabled = false
			end)
		end
	end
	local function answered(now: number, right: boolean, player: any?)
		local Q = T.answer
		W.asks = nil
		rest()
		h.everyone({ fx = "isle", drum = { over = right } })
		local m = W.m
		if right then
			W.good += 1
			m.busyUntil = now + Q.still
			m.exposedUntil, m.exposeMult = now + Q.still, Q.open
			W.barAt = now + Q.still + 1.2
			A.kin.set(m, "Open", true)
			W.stillUntil = now + Q.still
			h.note(Q.good)
			for _, p in fighters() do
				c.points(p, 1.5)
			end
			return
		end
		W.bad += 1
		m.busyUntil = now + 1.4
		W.barAt = now + 3.4
		h.note(if player then Q.bad else Q.late or Q.bad)
		-- (the whole hall: a warning, then it shakes)
		local id = 9660000 + W.bad
		h.everyone({ fx = "telegraph", shape = "circle", at = h.v3(seat + V(0, 0.6, 0)), radius = T.wide + 4, time = 1.5, id = id, source = "boss" })
		W.shake = { at = now + 1.5, id = id }
	end
	function W.strike(player: any, k: number): boolean
		local q = W.asks
		local d = W.drums[k]
		if W.state ~= "fight" or not q or os.clock() < q.from - 0.05 then
			return false
		end
		local right = q.order[q.have + 1] == k
		h.everyone({ fx = "isle", drum = { hit = k, at = h.v3(d.at + V(0, 6.8, 0)), right = right } })
		if not right then
			-- (it only counts as wrong if it isn't the one you have just struck)
			if q.order[q.have] ~= k then
				answered(os.clock(), false, player)
			end
			return true
		end
		q.have += 1
		c.points(player, 0.5)
		if q.have >= #q.order then
			answered(os.clock(), true, player)
		end
		return true
	end
	local function shake(now: number)
		local s = W.shake
		if not s or now < s.at then
			return
		end
		W.shake = nil
		h.everyone({ fx = "telegraphEnd", id = s.id, at = h.v3(seat + V(0, 0.6, 0)), shape = "circle", radius = T.wide + 4 })
		h.everyone({ fx = "monster", what = "cv_hit", key = -W.bad, id = "kv_boil", n = 1, at = h.v3(seat), dir = { 0, 0, 1 }, by = h.v3(seat), size = 3 })
		for _, p in there() do
			local r = Kit.rootOf(p)
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if r and hum and hum.Health > 0 and Kit.flat(r.Position, seat) < T.wide + 4 then
				local safe = false
				for _, d in W.drums do
					safe = safe or Kit.flat(d.at, r.Position) < 9
				end
				pcall(L.strikePlayer, W.m, p, hum.MaxHealth * T.answer.share * (if safe then T.answer.safe else 1) * ops.effect("dmg", 1))
			end
		end
	end

	-- ── the drum itself ──
	local function count(id: string): number
		local n = 0
		for p, v in W.votes do
			n += if v == id and p.Parent then 1 else 0
		end
		return n
	end
	function W.vote(player: any, id: string): boolean
		if W.state ~= "choose" or W.votes[player] == id then
			return false
		end
		W.votes[player] = id
		W.votedAt = os.clock()
		for _, b in W.boards do
			local n = count(b.def.id)
			Kit.boardText(b.post, if n > 0 then (string.gsub(b.def.board, "\n", string.format("  •  %d\n", n), 1)) else b.def.board)
		end
		return true
	end
	local function boards()
		for k, o in T.choice do
			if type(k) == "number" then
				local q, look = spot(o.at, 4), spot(o.look, 4)
				local post, prompt = Kit.board(W.model, {
					name = "DrumBoard", at = CFrame.lookAt(q, V(look.X, q.Y, look.Z)), size = V(8, 4.4, 0.4), fixed = true, text = o.board, color = Color3.fromRGB(o.color[1], o.color[2], o.color[3]),
					action = o.verb, object = "The last drum", hold = 0.4, reach = 12,
					onUse = function(player)
						W.vote(player, o.id)
					end,
				})
				local leg = Instance.new("Part")
				leg.Name, leg.Anchored, leg.CanCollide, leg.CanTouch, leg.CanQuery = "BoardLeg", true, false, false, false
				leg.Size, leg.CFrame, leg.Color, leg.Material = V(0.4, 2.4, 0.4), CFrame.new(q - V(0, 3, 0)), Color3.fromRGB(150, 116, 80), Enum.Material.Wood
				leg.Parent = W.model
				W.boards[k] = { def = o, post = post, prompt = prompt, leg = leg }
			end
		end
	end
	local function decide()
		local take, crack = T.choice[1], T.choice[2]
		local a, b = count(take.id), count(crack.id)
		local o = if a == 0 and b == 0 then nil elseif a >= b then take else crack
		for _, q in W.boards do
			h.kill(q.post)
			h.kill(q.leg)
		end
		W.boards = {}
		A.chose.drum = if o then o.id else "none"
		local said = if o then o.said else T.choice.none
		if said then
			if not A.speak(said[1], said[2], nil, 5.5) then
				h.note(said[2])
			end
		end
		if o == take then
			A.saved.drum = true
		else
			A.gone.drum = true
		end
		if o == crack then
			A.lava.calm = true
			run.root:SetAttribute("DrumBroken", true)
		end
		W.state = "over"
		A.light(if ops.stage == 2 then "breath" else A.sky)
	end
	local function fell(now: number)
		rest()
		W.asks, W.casts, W.shake = nil, {}, nil
		W.won = true
		run.root:SetAttribute("DrumT0", nil)
		h.everyone({ fx = "isle", drum = { over = true } })
		c.E.announce(T.over.won, "good", false)
		for _, p in there() do
			c.points(p, 6)
			local life = c.lifeOf(p)
			if life and life.alive then
				ops.material(life, T.glass or 2)
				Kit.grant(L, p, { log = "You stopped the last drummer of Lowharbor." }, "FROM THE DRUM HALL  •  " .. ops.materialWords(T.glass or 2))
			end
		end
		c.drop(W.g)
		W.state, W.askAt, W.votes = "choose", now, {}
		boards()
	end
	local function lose()
		rest()
		W.asks, W.casts, W.shake = nil, {}, nil
		W.state = "over"
		A.gone.drum = true
		A.lava.rush = true
		run.root:SetAttribute("DrumT0", nil)
		h.everyone({ fx = "isle", drum = { over = false } })
		c.E.announce(T.over.lost, "danger", false)
		if W.g then
			c.drop(W.g)
		end
		A.light(if ops.stage == 2 then "breath" else A.sky)
	end
	local function sabine()
		-- (nobody lifted it off her)
		if W.pinned then
			W.pinned.used = true
			h.kill(W.pinned.part)
			W.pinned = nil
			A.gone[T.pinned.who] = true
			A.leave(T.pinned.who)
		elseif A.who[T.pinned.who] and A.saved[T.pinned.who] then
			A.back(T.pinned.who)
		end
	end

	-- ── his own clock: twenty times a second, or a beat isn't one ──
	local function beat(now: number)
		local m = W.m
		if not m or Kit.gone(m.model) or m.hum.Health <= 0 then
			fell(now)
			return
		end
		local share = m.hum.Health / math.max(1, m.hum.MaxHealth)
		local phase = if share > 0.66 then 1 elseif share > 0.33 then 2 else 3
		if phase > W.phase then
			W.phase, W.turn = phase, 0
			h.note(T.parts[phase - 1])
			c.ring(W.g, T.kin, math.min(6, 2 + #fighters()), 26, 48)
		end
		if W.stillUntil and now >= W.stillUntil then
			W.stillUntil = nil
			A.kin.set(m, "Open", nil)
		end
		shake(now)
		for i = #(W.casts or {}), 1, -1 do
			local q = W.casts[i]
			if now >= q.at then
				table.remove(W.casts, i)
				if (m.stunUntil or 0) <= now and (m.exposedUntil or 0) <= now then
					A.kin.cast(m, q.id, q.tgt, { stay = true, own = own })
					W.landed += 1
				end
			end
		end
		if W.asks then
			if now > W.asks.untilT then
				answered(now, false)
			end
		elseif now >= W.barAt then
			bar(now)
		end
		if now >= W.limitAt then
			lose()
		end
	end
	local function loop()
		while R.run == run and not run.over and W.state == "fight" do
			if not A.filming() then
				local ok, err = pcall(beat, os.clock())
				if not ok and not W.warned then
					W.warned = true
					warn("[IslandDrum] " .. tostring(err))
				end
			end
			task.wait(Drum.TICK)
		end
	end

	-- ── from one thing to the next ──
	function W.step(now: number)
		if W.state == "in" then
			if ops.stage ~= 2 or not run.root or not run.land then
				return
			end
			seat = seat or run.at(T.seat[1], T.seat[2], 0.8)
			if ops.doneCount() >= T.tasks or now - (ops.ev.stageAt or now) >= T.after then
				W.state, W.openAt, W.lostAt = "opens", now + 0.5, now + T.limit + T.grace
				c.E.announce(def.news.beat, "danger", false)
				A.light("drum")
				A.lava.drain(T.ebb)
				A.film("drum")
				build()
			end
		elseif W.state == "opens" then
			if now >= W.openAt and A.lava.drained then
				W.state, W.graceAt = "waits", now + T.grace
				h.note(T.call)
				if W.pinned then
					A.speak(T.pinned.who, T.pinned.ask, nil, 5)
				end
			end
		elseif W.state == "waits" then
			if #near(seat, T.wide + 24) > 0 then
				wake(now)
				if W.state == "fight" then
					task.spawn(loop)
				end
			elseif now >= W.graceAt and not A.lava.rush then
				A.lava.rush = true
				h.note(T.rush)
			elseif now >= W.lostAt then
				lose()
				sabine()
			end
			if W.pinned and now >= (W.cries or 0) and #near(W.pinned.at, 90) > 0 then
				W.cries = now + 16
				A.speak(T.pinned.who, T.pinned.ask, nil, 5)
			end
		elseif W.state == "choose" then
			local n, voted = 0, 0
			for _, p in near(seat, T.choice.near) do
				n += 1
				voted += if W.votes[p] then 1 else 0
			end
			if now - W.askAt > T.choice.seconds or n > 0 and voted >= n and now - (W.votedAt or now) > 1.5 then
				decide()
				A.lava.rush = nil
			end
		elseif W.state == "over" and not W.after then
			W.after = true
			sabine()
		end
	end
	function W.hold(dt: number)
		for _, k in { "openAt", "graceAt", "limitAt", "lostAt", "askAt", "barAt", "stillUntil", "cries" } do
			if W[k] then
				W[k] += dt
			end
		end
		if W.asks then
			W.asks.from += dt
			W.asks.untilT += dt
		end
		if W.shake then
			W.shake.at += dt
		end
		for _, q in W.casts or {} do
			q.at += dt
		end
	end
	function W.waits(_now: number): boolean
		return W.state == "opens" or W.state == "waits" or W.state == "fight" or W.state == "choose"
	end
	function W.lord(): any
		return if W.state == "fight" and W.m then { m = W.m, name = B.name, at = seat, phase = W.phase, phases = 3 } else nil
	end
	-- the crew has gone on (or somebody skipped it, from the mod menu)
	function W.over()
		if W.state == "in" then
			-- (never came to it)
			W.state = "over"
			if not A.saved.drum then
				A.gone.drum = true
			end
			return
		elseif W.state == "over" then
			return
		elseif W.state == "choose" then
			decide()
		else
			lose()
			A.lava.rush = nil
		end
		sabine()
		W.after = true
	end

	function W.view(player: any, v: any): boolean
		local root = Kit.rootOf(player)
		local far = root and seat and Kit.flat(root.Position, seat) or math.huge
		if W.state == "waits" or W.state == "opens" then
			-- (the tasks go on beside it: his is one mark more, and the words when somebody is close)
			table.insert(v.marks, 1, Kit.v3t(run.at(T.seat[1], T.seat[2] + 60, 6)))
			if v.markNames then
				table.insert(v.markNames, 1, B.name)
			end
			if far < 260 or ops.doneCount() >= def.need then
				v.objective = T.call
				return true
			end
			return false
		elseif W.state == "fight" and far < 190 then
			local q = W.asks
			if q then
				local now = os.clock()
				v.objective = if now < q.from then "Watch the copper drums." else string.format("%s %d of 4, %d s.", T.answer.short or "Strike them in order:", q.have, math.max(1, math.ceil(q.untilT - now)))
			elseif W.stillUntil then
				v.objective = "He has stopped. Hit him now!"
			else
				v.objective = T.fight
			end
			v.marks, v.markNames = { Kit.v3t(seat + V(0, 10, 0)) }, { B.name }
			if W.pinned then
				table.insert(v.marks, Kit.v3t(W.pinned.at + V(0, 3, 0)))
				table.insert(v.markNames, T.pinned.object)
			end
			return true
		elseif W.state == "fight" and ops.doneCount() >= def.need then
			v.objective = T.call
			v.marks, v.markNames = { Kit.v3t(run.at(T.seat[1], T.seat[2] + 60, 6)) }, { B.name }
			return true
		elseif W.state == "choose" and far < T.choice.near + 60 then
			local left = math.max(1, math.ceil(T.choice.seconds - (os.clock() - W.askAt)))
			local a, b = count("take"), count("crack")
			v.objective = string.format("%s %s%d s.", T.choice.ask, if a + b > 0 then string.format("(%d to %d) ", a, b) else "", left)
			local marks, names = {}, {}
			for _, q in W.boards do
				table.insert(marks, Kit.v3t(spot(q.def.at, 6)))
				table.insert(names, q.def.mark)
			end
			v.marks, v.markNames = marks, names
			return true
		end
		return false
	end
	function W.clear()
		W.state = "over"
		W.after = true
		rest()
		if W.model then
			h.kill(W.model)
			W.model = nil
		end
		W.drums, W.boards, W.casts, W.asks = {}, {}, {}, nil
	end
	return W
end

return Drum
