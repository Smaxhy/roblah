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
	local rng = Random.new()
	local B: any = { perches = {}, blown = {} }

	local G = (require(script.Parent:WaitForChild("SteppeGangs")) :: any).new(X)
	B.gangs = G.list
	local near, winners = G.near, G.winners
	local function tellNear(x: number, z: number, reach: number, d: any)
		for _, p in X.near(Land.at(x, z, 0), reach) do
			X.tell(p, { bones = d })
		end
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
			G.make(list, function(g, x, z)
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
			q.gang = G.make(list, function(g, x, z)
				q.gang, q.calm = nil, os.clock() + N.calm
				for _, p in winners(g, x, z) do
					X.prize(p, "nest", N, "You ended the nest in the giant's skull on the Hollow Steppe.", "What she carried home", "THE NEST")
					if X.play then
						X.play.count(p, "bones")
					end
				end
			end)
			if #q.gang.list == 0 then
				q.gang = nil
			else
				q.gang.gone = function()
					q.gang = nil
				end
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
		G.step(now)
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
		G.close()
		B.wind, B.nextAt, B.blown = nil, nil, {}
		B.nest.gang = nil
	end
	return B
end

return Bones
