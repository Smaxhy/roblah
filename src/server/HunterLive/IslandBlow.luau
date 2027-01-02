--[[
	ACT THREE, THE ERUPTION (BitLeveling, server; a part of IslandActs, for an island whose story has `blow`:
	Games/BitLeveling/KettlehornStory). The plug in the south face goes (film), and the hole it leaves is the way up.

	  the island   isn't what it was: the plug and the rope bridge are gone, a causeway of cold lava lies over the river,
	               the drowned town is dry for good (HunterLive/IslandLava.erupt, Kettlehorn.change)
	  the rocks    every quarter of a minute one comes down the whole way, `warn` seconds after you are told. The middle
	               of the way is its own; at the edges you are safe. What stands on the way is run over too. At its foot
	               it breaks, and who rode it gets up
	  the keepers  two with a name stand on the way: Rivermaw before the first heart, the Glazier before the second

		IslandBlow.install(ctx, A, help) -> W
		W.step(now), W.hold(dt), W.keeper(k, heart) -> bool, W.lord(pos?) -> { m, name, at, phase, phases }?
		W.view(player, v) -> bool, W.over(), W.clear()
	The clients draw the rock by the same sum: { fx = "isle", roll = { from, to, warn, speed, n } } (client/LavaWorld).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blow = {}
local V = Vector3.new
Blow.TICK = 0.1

function Blow.install(c: any, A: any, h: any): any
	local T = A.story and A.story.blow
	local function nothing() end
	if not T then
		return { state = "none", step = nothing, hold = nothing, view = nothing, clear = nothing, over = nothing, lord = nothing, keeper = function()
			return false
		end }
	end
	local R, run, ops = c.R, c.run, c.ops
	local Kit, ashore = c.Kit, c.ashore
	local Story = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("IslandStory")) :: any
	local W: any = { state = "in", keepers = {}, rocks = 0, hit = 0, riders = 0 }
	W.T = T
	local total = Story.along(T.way, math.huge)
	W.total = total

	local function onWay(pos: Vector3): (boolean, number, number, Vector3)
		local p = pos - run.origin
		local s, side, y, dir = Story.beside(T.way, p.X, p.Y - 3, p.Z)
		return side < T.wide * 2.2 and p.Y - 3 - y < 16 and p.Y - 3 - y > -9, s, side, dir
	end
	W.onWay = onWay

	-- ── the keepers ──
	function W.keeper(k: number, heart: any): boolean
		for _, q in T.keepers do
			if q.heart == k then
				local g = heart.group
				local m = ops.spawnIn(g, q.kind, g.at + V(0, 2, 6), math.min(6, ops.ev.rank + 1), { must = true })
				if not m then
					return false
				end
				m.elite, m.keeper = true, true
				m.hum.MaxHealth *= q.hp * (1 + 0.55 * math.max(0, #ashore() - 1)) * (T.keep or 1)
				m.hum.Health = m.hum.MaxHealth
				m.def.dmg *= 1.2
				m.def.aggro = 110
				pcall(function()
					m.model:SetAttribute("Boss", true)
					m.model:SetAttribute("BossName", q.name)
					m.model:SetAttribute("Title", "KEEPER OF THE WAY")
					m.hum.DisplayName = q.name
				end)
				table.insert(W.keepers, { m = m, name = q.name, heart = heart })
				h.note(string.format("%s. %s", q.name, q.line))
				return true
			end
		end
		return false
	end
	function W.lord(pos: Vector3?): any
		if not pos then
			return nil
		end
		for _, q in W.keepers do
			local root = not Kit.gone(q.m.model) and q.m.hum.Health > 0 and q.m.model.PrimaryPart
			if root and (root.Position - pos).Magnitude < 130 then
				return { m = q.m, name = q.name, at = root.Position, phase = if q.m.hum.Health < q.m.hum.MaxHealth * 0.5 then 2 else 1, phases = 2 }
			end
		end
		return nil
	end

	-- ── the rocks ──
	local function roll(now: number)
		local top, low = -1, math.huge
		for _, p in ashore() do
			local root = Kit.rootOf(p)
			if root then
				local on, s = onWay(root.Position)
				if on then
					top, low = math.max(top, s), math.min(low, s)
				end
			end
		end
		if top < 0 then
			W.next = now + 3 -- (nobody is on it)
			return
		end
		local from, to = math.min(total - 6, top + T.ahead), math.max(0, low - 34)
		if from - top < 24 then
			-- (they are nearly up: it starts at the rim, and they are told all the same)
			from = total - 6
		end
		if from - to < 20 then
			W.next = now + 4
			return
		end
		W.rocks += 1
		W.rock = { from = from, to = to, t0 = now + T.warn, done = {} }
		h.everyone({ fx = "isle", roll = { from = from, to = to, warn = T.warn, speed = T.speed, n = W.rocks } })
		if W.rocks <= 2 then
			h.note(T.say)
		end
	end
	local function burst(f: any)
		local _, p = Story.along(T.way, f.to)
		local at = run.origin + p
		h.everyone({ fx = "isle", roll = { over = true, at = h.v3(at) } })
		-- who rode it down
		W.g = W.g or c.group("riders", at, 130)
		W.g.at = at
		if c.alive(W.g.list) < 3 then
			local m = ops.spawnIn(W.g, "kk_tumbler", at + V(0, 2, 0))
			if m then
				W.riders += 1
			end
		end
	end
	local function stepRock(now: number)
		local f = W.rock
		if not f then
			if now >= W.next and ops.stage == 3 then
				roll(now)
			end
			return
		end
		if now < f.t0 then
			return
		end
		local front = f.from - (now - f.t0) * T.speed
		for _, p in ashore() do
			local root = Kit.rootOf(p)
			if root and not f.done[p] then
				local on, s, side, dir = onWay(root.Position)
				if on and s <= f.from and s >= front - 4 and s <= front + T.speed * 0.3 + 6 and side < T.wide / 2 + 1.5 and s >= f.to - 4 then
					f.done[p] = true
					-- (down the way and to the nearer edge)
					local _, mid = Story.along(T.way, s)
					local out = V(root.Position.X - run.origin.X - mid.X, 0, root.Position.Z - run.origin.Z - mid.Z)
					out = if out.Magnitude > 0.5 then out.Unit else V(-dir.Z, 0, dir.X)
					local push = out * 40 - dir * 30
					if A.lava.hurt(p, T.hurt, { fx = "isle", thrown = { push.X, 34, push.Z } }) then
						W.hit += 1
					end
				end
			end
		end
		for _, g in ops.groups do
			for _, m in g.list or {} do
				local body = m.model and m.model.PrimaryPart
				if body and m.hum.Health > 0 and not f.done[m] and not m.keeper then
					local on, s, side = onWay(body.CFrame.Position)
					if on and s >= front - 4 and s <= f.from and side < T.wide / 2 + 2 then
						f.done[m] = true
						m.hum.Health = math.max(1, m.hum.Health - m.hum.MaxHealth * T.crush)
						m.busyUntil = math.max(m.busyUntil or 0, now + 1.6)
					end
				end
			end
		end
		if front <= f.to then
			W.rock, W.next = nil, now + T.every
			burst(f)
		end
	end
	local function loop()
		while R.run == run and not run.over and W.state == "climb" do
			if not A.filming() then
				local ok, err = pcall(stepRock, os.clock())
				if not ok and not W.warned then
					W.warned = true
					warn("[IslandBlow] " .. tostring(err))
				end
			end
			task.wait(Blow.TICK)
		end
	end

	function W.step(now: number)
		if W.state == "in" and ops.stage == 3 and run.root and run.land then
			W.state, W.next = "climb", now + T.first
			A.light("eruption")
			A.film("eruption")
			-- (behind the film: when it is over, the way is there)
			A.lava.erupt()
			task.spawn(loop)
		end
	end
	function W.hold(dt: number)
		if W.next then
			W.next += dt
		end
		if W.rock then
			W.rock.t0 += dt
		end
	end
	function W.over()
		if W.state == "in" and ops.stage >= 3 then
			-- (skipped: what it does to the island it does all the same)
			A.lava.erupt()
		end
		W.state, W.rock = "over", nil
		if W.g then
			c.drop(W.g)
		end
	end
	function W.view(player: any, v: any): boolean
		local f = W.rock
		if W.state ~= "climb" or not f then
			return false
		end
		local root = Kit.rootOf(player)
		if not root then
			return false
		end
		local on, s, side = onWay(root.Position)
		if not on or s > f.from + 10 or s < f.to - 10 then
			return false
		end
		v.objective = if side < T.wide / 2 + 1.5 then T.say else "Good. Stay at the edge until it has gone by."
		return true
	end
	function W.clear()
		W.state, W.rock = "over", nil
	end
	return W
end

return Blow
