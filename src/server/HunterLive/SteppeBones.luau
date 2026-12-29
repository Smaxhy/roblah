--[[
	THE RIB ROAD OF THE HOLLOW STEPPE (BitLeveling, server): the road through the dead giant. Numbers and words:
	Hunter/SteppeRules.BONES; the bones themselves: Hunter/SteppeLand.BONES, Hunter/SteppeLook; what is seen of it:
	client/SteppeBonesView.

	  the birds    they sit up on the ribs. Come under them and dust falls first, then they do
	  the breath   now and then a wind runs through the giant, from the first rib to the skull: whoever rides in it is
	               carried along
	  the nest     in the skull sits their mother. Ended, she leaves what she carried home: once a day in full

		Bones.install(X) -> B
		B.fall(k)            the birds over perch k come now (the mod menu, tests)
		B.wake()             the mother comes
		B.breathe()          the wind runs
		B.step(now, dt)  B.idle(now)
]]
local Bones = {}

function Bones.install(X: any): any
	local Land, Kit, E, L, S = X.land, X.Kit, X.E, X.L, X.S
	local D = X.rules.BONES
	local Npcs = S.HunterLive.npcs
	local rng = Random.new()
	local B: any = { gangs = {}, perches = {}, blown = {} }

	local function near(x: number, z: number, reach: number): (any, any)
		local best, bd = nil, reach
		for p, root in X.here do
			if root.Parent then
				local ax, az = Land.of(root.Position)
				local d = math.sqrt((ax - x) ^ 2 + (az - z) ^ 2)
				local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if d < bd and h and h.Health > 0 then
					best, bd = p, d
				end
			end
		end
		return best, if best then X.here[best] else nil
	end
	local function tellNear(x: number, z: number, reach: number, d: any)
		for _, p in X.near(Land.at(x, z, 0), reach) do
			X.tell(p, { bones = d })
		end
	end
	local function spare(_: any, p: any, hum: any): boolean
		return X.fell(p, hum)
	end

	-- ── a gang: some of them, and what happens when the last one falls ──
	local function gang(list: { any }, done: (any, number, number) -> ()): any
		local g: any = { list = {}, by = {}, done = done, at = { 0, 0 }, since = os.clock() }
		B.incident = B.incident or E.ownIncident()
		for _, q in list do
			local ok, m = pcall(Npcs.spawnMonster, q.rank, Land.at(q.x, q.z, q.up or 3), B.incident, q.kind, true)
			if ok and m then
				m.steppe = g
				m.onLethal = spare
				m.home = Land.at(q.x, q.z, 0)
				m.def.speed = math.max(m.def.speed or 16, 30)
				m.baseSpeed, m.hum.WalkSpeed = m.def.speed, m.def.speed
				m.def.aggro = math.max(m.def.aggro or 90, 170)
				g.at = { q.x, q.z }
				table.insert(g.list, m)
			end
		end
		if #g.list > 0 then
			table.insert(B.gangs, g)
		end
		return g
	end
	local function clear(g: any)
		for _, m in g.list do
			pcall(Npcs.removeMonster, m)
		end
		g.list = {}
	end
	local function stepGangs(now: number)
		for k = #B.gangs, 1, -1 do
			local g = B.gangs[k]
			for i = #g.list, 1, -1 do
				local m = g.list[i]
				local r = m.model and m.model.PrimaryPart
				if m.removed or m.hum.Health <= 0 or not r or not r.Parent then
					table.remove(g.list, i)
					if r and r.Parent and not m.removed then
						local at = r.Position
						local x, z = Land.of(at)
						g.at = { x, z }
						L.fx("kill", { at = { at.X, at.Y, at.Z }, rank = m.rank, kind = m.kind })
						if rng:NextNumber() < 0.2 then
							pcall(L.dropCrystal, at, m.rank, Land.ORIGIN.Y + (Land.y(x, z)))
						end
						task.delay(0.6, function()
							pcall(Npcs.removeMonster, m)
						end)
					end
				else
					local x, z, y = Land.of(r.Position)
					if y < Land.FALL + 60 then
						m.hum.Health = 0
					else
						g.at = { x, z }
					end
				end
			end
			if #g.list == 0 then
				table.remove(B.gangs, k)
				g.done(g, g.at[1], g.at[2])
			elseif near(g.at[1], g.at[2], 260) then
				g.since = now
			elseif now - g.since > 12 then
				-- (nobody is left for them: they fly back up)
				clear(g)
				table.remove(B.gangs, k)
			end
		end
	end
	-- who had a hand in it and is still about
	local function winners(g: any, x: number, z: number): { any }
		local out = {}
		for p in g.by do
			local r = X.here[p]
			if p.Parent and r and r.Parent then
				local ax, az = Land.of(r.Position)
				if math.sqrt((ax - x) ^ 2 + (az - z) ^ 2) < 420 then
					table.insert(out, p)
				end
			end
		end
		return out
	end

	-- ── the birds on the ribs ──
	for k, d in D.perches do
		local x, z, t = Land.boneRoad(d)
		B.perches[k] = { x = x, z = z, turn = t, calm = 0 }
	end
	function B.fall(k: number): boolean
		local q = B.perches[k]
		if not q or q.busy then
			return false
		end
		q.busy, q.calm = true, os.clock() + D.calm
		tellNear(q.x, q.z, 480, { dust = { q.x, q.z }, up = 150, secs = D.told })
		task.delay(D.told, function()
			q.busy = nil
			if next(X.here) == nil then
				return
			end
			local C = D.birds
			local list = {}
			for i = 1, C.n do
				local a = i / C.n * 6.28 + rng:NextNumber()
				list[i] = { kind = C.kind, rank = C.rank, x = q.x + math.cos(a) * 22, z = q.z + math.sin(a) * 22, up = C.up }
			end
			gang(list, function(g, x, z)
				for _, p in winners(g, x, z) do
					local worth = X.worth(p, "birds" .. k)
					X.pay(p, { money = C.pay * worth, xp = C.xp * worth, title = "THE RIBS ARE EMPTY", text = "No bird sits up there now", key = "birds" })
				end
			end)
		end)
		return true
	end

	-- ── the mother in the skull ──
	B.nest = { calm = 0 }
	function B.wake(): boolean
		local q, N, at = B.nest, D.nest, Land.SKULL
		if q.busy or q.gang then
			return false
		end
		q.busy = true
		tellNear(at.x, at.z, 520, { nest = { at.x, at.z }, secs = N.told })
		task.delay(N.told, function()
			q.busy = nil
			if next(X.here) == nil then
				return
			end
			local list = { { kind = N.kind, rank = N.rank, x = at.x, z = at.z, up = 18 } }
			for i = 1, N.with do
				table.insert(list, { kind = D.birds.kind, rank = D.birds.rank, x = at.x + (i * 2 - 3) * 26, z = at.z + 30, up = 30 })
			end
			q.gang = gang(list, function(g, x, z)
				q.gang, q.calm = nil, os.clock() + N.calm
				for _, p in winners(g, x, z) do
					local session, life = X.sessionOf(p)
					if not session or not life then
						continue
					end
					local own, worth = X.rank(p), X.worth(p, "nest")
					local cash = math.max(1, math.floor(Kit.data().MISSION_PAY[own] * N.pay * worth + 0.5))
					local had = S.opened and S.opened.have(life)
					E.give(p, session, { xp = math.floor(X.rules.XP[own] * N.xp * worth + 0.5), money = 0, shards = 0, why = "event", stats = {} })
					Kit.grant(L, p, {
						money = cash, loot = { rank = own, chance = N.chance * worth, minStars = N.stars },
						log = "You ended the nest in the giant's skull on the Hollow Steppe.",
					}, "What she carried home: " .. Kit.cash(S, cash), nil, { title = "THE NEST", what = "hoard", rank = own }, had)
					if X.play then
						X.play.count(p, "bones")
					end
				end
			end)
			if #q.gang.list == 0 then
				q.gang = nil
			end
		end)
		return true
	end

	-- ── the breath ──
	function B.breathe(): boolean
		if B.wind then
			return false
		end
		local W = D.breath
		B.wind = { t0 = os.clock() + W.told }
		local x, z = Land.boneRoad((W.from + W.to) / 2)
		tellNear(x, z, 1500, { breath = W.told })
		return true
	end
	local function stepBreath(now: number)
		local W = D.breath
		if not B.wind then
			local x, z = Land.boneRoad((W.from + W.to) / 2)
			if not B.nextAt then
				B.nextAt = now + 12
			elseif now >= B.nextAt and near(x, z, 1100) then
				B.breathe()
			end
			return
		end
		local d = W.from + (now - B.wind.t0) * W.speed
		if d > W.to then
			B.wind, B.nextAt = nil, now + W.every
			B.blown = {}
			return
		elseif d < W.from then
			return
		end
		local x, z = Land.boneRoad(d)
		for p, root in X.here do
			local w = L.walking[p]
			if w and root.Parent and root.AssemblyLinearVelocity.Magnitude > 14 and now >= (B.blown[p] or 0) then
				local ax, az, y = Land.of(root.Position)
				if math.sqrt((ax - x) ^ 2 + (az - z) ^ 2) < W.reach and y - (Land.y(ax, az)) < 70 then
					B.blown[p] = now + 1
					w.rush, w.rushEnd = W.boost, now + W.seconds
					pcall(L.refreshSpeed, p)
					task.delay(W.seconds + 0.05, function()
						if L.walking[p] == w and (w.rushEnd or 0) <= os.clock() then
							pcall(L.refreshSpeed, p)
						end
					end)
					X.tell(p, { gust = 0, secs = W.seconds })
				end
			end
		end
	end

	local lookAt = 0
	function B.step(now: number, dt: number)
		if #B.gangs > 0 then
			stepGangs(now)
		end
		stepBreath(now)
		if now < lookAt then
			return
		end
		lookAt = now + 0.3
		for k, q in B.perches do
			if now >= q.calm and not q.busy then
				local p = near(q.x, q.z, D.reach)
				if p and not (X.play and X.play.racers[p]) then
					B.fall(k)
				end
			end
		end
		if now >= B.nest.calm and not B.nest.busy and not B.nest.gang and near(Land.SKULL.x, Land.SKULL.z, D.nest.reach) then
			B.wake()
		end
		local _ = dt
	end
	function B.idle(_now: number)
		for _, g in B.gangs do
			clear(g)
		end
		B.gangs, B.wind, B.nextAt, B.blown = {}, nil, nil, {}
		B.nest.gang = nil
	end
	return B
end

return Bones
