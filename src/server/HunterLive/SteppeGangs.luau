--[[
	A FEW OF THEM TOGETHER (BitLeveling, server): what comes at one place of the Hollow Steppe, who had a hand in it, and
	what happens when the last one falls. The birds of the Rib Road, the moths of the canyon and what guards the herd.

		local G = Gangs.new(X)
		G.make({ { kind, rank, x, z, up? } }, done) -> gang     done(gang, x, z) once all of them are down
		G.step(now)            ten times a second
		G.away(gang)           they go, and nobody is paid (done isn't called)
		G.close()              all of them
		G.near(x, z, reach) -> player?, root?     the nearest who is on their feet
		G.winners(gang, x, z) -> { player }       whoever struck one of them and is still about
	Nobody dies by them (X.fell). With nobody within 260 studs for twelve seconds they go home.
]]
local Gangs = {}
Gangs.FAR, Gangs.WAIT = 260, 12

function Gangs.new(X: any): any
	local Land, E, L, S = X.land, X.E, X.L, X.S
	local Npcs = S.HunterLive.npcs
	local rng = Random.new()
	local G: any = { list = {} }
	local incident: any = nil

	function G.near(x: number, z: number, reach: number): (any, any)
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
	local function spare(_: any, p: any, hum: any): boolean
		return X.fell(p, hum)
	end
	function G.make(list: { any }, done: (any, number, number) -> ()): any
		local g: any = { list = {}, by = {}, done = done, at = { 0, 0 }, since = os.clock() }
		incident = incident or E.ownIncident()
		for _, q in list do
			local ok, m = pcall(Npcs.spawnMonster, q.rank, Land.at(q.x, q.z, q.up or 3), incident, q.kind, true)
			if ok and m then
				m.steppe = g
				m.onLethal = spare
				m.home = Land.at(q.x, q.z, q.hang or 0)
				m.def.speed = math.max(m.def.speed or 16, 30)
				m.baseSpeed, m.hum.WalkSpeed = m.def.speed, m.def.speed
				m.def.aggro = math.max(m.def.aggro or 90, q.aggro or 170)
				g.at = { q.x, q.z }
				table.insert(g.list, m)
			end
		end
		if #g.list > 0 then
			table.insert(G.list, g)
		end
		return g
	end
	function G.away(g: any)
		for _, m in g.list do
			pcall(Npcs.removeMonster, m)
		end
		g.list = {}
		local k = table.find(G.list, g)
		if k then
			table.remove(G.list, k)
		end
		if g.gone then
			g.gone()
		end
	end
	function G.close()
		for k = #G.list, 1, -1 do
			G.away(G.list[k])
		end
	end
	function G.step(now: number)
		for k = #G.list, 1, -1 do
			local g = G.list[k]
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
						if rng:NextNumber() < 0.2 and Land.solid(x, z) then
							pcall(L.dropCrystal, at, m.rank, Land.ORIGIN.Y + (Land.y(x, z)))
						end
						task.delay(0.6, function()
							pcall(Npcs.removeMonster, m)
						end)
					end
				else
					local x, z, y = Land.of(r.Position)
					if y < Land.FALL + 40 then
						-- (it fell out of the land)
						m.hum.Health = 0
					else
						g.at = { x, z }
					end
				end
			end
			if #g.list == 0 then
				table.remove(G.list, k)
				g.done(g, g.at[1], g.at[2])
			elseif G.near(g.at[1], g.at[2], Gangs.FAR) then
				g.since = now
			elseif now - g.since > Gangs.WAIT then
				G.away(g)
			end
		end
	end
	function G.winners(g: any, x: number, z: number): { any }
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
	return G
end

return Gangs
