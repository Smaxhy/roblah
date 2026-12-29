--[[
	THE SUN, DRAWN (Hunter/ReignsMore: exorcist). One small real sun over a street: low and orange in
	the morning, high and pale at noon, with slow vanes turning round it. The only bright thing is it.
]]
local V = Vector3.new
local MORNING = Color3.fromRGB(255, 146, 74)
local NOON = Color3.fromRGB(255, 240, 200)
local GOLD = Color3.fromRGB(220, 178, 96)
local LINEN = Color3.fromRGB(240, 232, 214)

return function(G: any): any
	local X = G.X
	local world: any = {}
	function world.sun(d)
		local at = G.K.v3(d.at)
		local y = d.floor or at.Y - 3
		local h = G.of(d, d.n)
		if h and h.want then
			h.want, h.day, h.stamp, h.untilT = V(at.X, y, at.Z), d.h or 12, os.clock(), os.clock() + (d.left or 14) + 1
			return
		end
		local n = if G.few(d) then 4 else 8
		local parts = { G.solid({ Shape = Enum.PartType.Ball, Size = Vector3.one * 3, CFrame = CFrame.new(0, -500, 0), Color = MORNING, Material = Enum.Material.Neon }, 80) }
		for i = 1, n do
			table.insert(parts, G.solid({ As = if i % 4 < 2 then "blade" else "edge", Size = V(0.6, if i % 2 == 0 then 1.7 else 2.6, 0.26), CFrame = CFrame.new(0, -500, 0), Color = GOLD, Material = Enum.Material.Metal }, 80))
		end
		local e = G.stand(d, d.n, parts, d.left or 14, function(x, dt, t)
			x.pos = x.pos:Lerp(x.want, math.min(1, dt * 6))
			local day = math.clamp(x.day + (os.clock() - x.stamp) * 8.8, 0, 100) / 100
			local s = 2.4 + day * 2.6
			local c = x.pos + V(0, 8 + day * 9, 0)
			G.size(x.parts[1], Vector3.one * s)
			G.put(x.parts[1], CFrame.new(c))
			x.parts[1].Color = MORNING:Lerp(NOON, day)
			for i = 2, #x.parts do
				local a = (i - 2) / (#x.parts - 1) * math.pi * 2 + t * (0.3 + day)
				G.put(x.parts[i], CFrame.new(c) * CFrame.Angles(0.35, 0, a) * CFrame.new(0, s * 0.5 + 1.6, 0))
			end
		end)
		e.pos, e.want, e.day, e.stamp = V(at.X, y, at.Z), V(at.X, y, at.Z), d.h or 12, os.clock()
		X.gather(G.lookAt(d, at, "holy"), V(at.X, y + 8, at.Z), 0.3, { R = 7 })
		G.sound("holy.rise", at, 0.45, 1)
	end
	function world.set(d)
		G.goneAll(d, 0.7)
	end
	function world.beam(d)
		local at = G.K.v3(d.at)
		local h = G.of(d, d.n)
		local from = if h and h.pos then h.pos + V(0, 12, 0) else at + V(0, 16, 0)
		local P = G.lookAt(d, at, "holy")
		X.beam(P, from, at, 0.6 + (d.h or 0) / 60, { hold = 0.12, wind = 0 })
		X.blow(P, at, if (d.h or 0) >= 80 then 4 else 3)
		G.sound("holy.swell", at, 0.6, 1.1)
	end
	function world.noon(d)
		local at = G.K.v3(d.at)
		local P = G.lookAt(d, at, "holy")
		X.shafts(P, at, d.radius or 13)
		X.ring(P, at, d.radius or 13)
		G.sound("holy.chime", at, 0.6, 1.2)
	end
	local moves: any = {
		ray = function(d, I)
			local P = G.look(I)
			X.beam(P, I.at + V(0, 1.4, 0), I.to + V(0, 1, 0), 0.7, { hold = 0.1, wind = 0 })
			if d.sun then
				X.beam(P, G.K.v3(d.sun) + V(0, 14, 0), I.to + V(0, 1, 0), 1, { hold = 0.12, t0 = 0.08, wind = 0 })
			end
			X.blow(P, I.to, 3, { R = 7, t0 = 0.1 })
		end,
		step = function(_d, I)
			local P = G.look(I)
			X.shafts(P, I.at, 4)
			X.shafts(P, I.to, I.radius)
			X.blow(P, I.to, 3, { R = I.radius })
		end,
		beam = function(d, I)
			local P = G.look(I)
			X.beam(P, I.at + V(0, 13, 0), I.to, 0.7, { hold = 0.08, wind = 0 })
			X.core(P, I.to, 3)
			if (d.k or 1) % 2 == 0 then
				X.sparks(P, I.to, 4)
			end
		end,
		chains = function(d, I, T)
			local P = G.look(I)
			for i, p in T.points(d) do
				for k = 1, if P.low then 1 else 3 do
					local a = k * 2.1 + i
					T.stand(d, "c" .. i .. "_" .. k, { T.bar(p + V(math.cos(a) * 4, 13, math.sin(a) * 4), p + V(0, 0.5, 0), 0.26, GOLD, d.left or 5, Enum.Material.Metal) }, d.left or 5)
				end
				X.ring(P, p, 4)
			end
			X.blow(P, I.at, 3, { R = I.radius })
		end,
		halo = function(_d, I)
			local P = G.look(I)
			X.shafts(P, I.at, I.radius)
			X.ring(P, I.at, I.radius)
		end,
	}
	local crown: any = {
		rise = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 1.5
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time + 5), time + 5)
			X.gather(P, I.at + V(0, 40, 0), time, { R = 45, big = 2.2 })
		end,
		noon = function(d, I, T)
			local P = G.look(I)
			local left = d.left or 5
			-- (as wide as a house, and three rings of vanes that turn against each other)
			local parts = { G.solid({ Shape = Enum.PartType.Ball, Size = Vector3.one * 20, CFrame = CFrame.new(I.at + V(0, 46, 0)), Color = NOON, Material = Enum.Material.Neon }, left + 2) }
			local n = if P.low then 8 else 20
			for i = 1, n do
				table.insert(parts, G.solid({ As = if i % 4 < 2 then "blade" else "edge", Size = V(2.8, if i % 2 == 0 then 13 else 8, 1.2), CFrame = CFrame.new(0, -500, 0), Color = GOLD, Material = Enum.Material.Metal }, left + 2))
			end
			T.stand(d, "sun", parts, left, function(h, _dt, t)
				local c = I.at + V(0, 46 - math.max(0, t - left + 1) * 30, 0)
				G.put(h.parts[1], CFrame.new(c))
				G.size(h.parts[1], Vector3.one * (20 * math.min(1, 0.2 + t * 4) + math.sin(t * 5) * 0.8))
				for i = 1, n do
					local way = if i % 2 == 0 then 1 else -1
					G.put(h.parts[i + 1], CFrame.new(c) * CFrame.Angles(0.5 * way, 0, i / n * math.pi * 2 + t * 0.5 * way) * CFrame.new(0, 17 + (i % 2) * 3, 0))
				end
			end)
			for i = 0, math.floor(left) - 1 do
				X.shafts(P, I.at, I.radius * 0.8, { t0 = i })
				X.shockwall(P, I.at, I.radius * (0.4 + i * 0.12), { t0 = i })
			end
			X.blow(P, I.at, 6)
		end,
		dusk = function(d, I, T)
			T.drop(d.n, "edge", 0.6)
			X.ring(G.look(I, MORNING), I.at, I.radius * 0.7)
		end,
	}
	-- (a tall broken disc of gold behind the head, linen hanging from it; nothing near the face)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		local n = 6 + tier * 2
		local c = CFrame.new(0, 2, 0.95)
		for i = 1, n do
			local a = i / n * math.pi * 2
			local h = if i % 2 == 0 then 2.1 else 1.2
			D.leaf(V(0.5, h, 0.18), c * CFrame.Angles(0, 0, a) * CFrame.new(0, 1.72 + h / 2, 0), GOLD, NOON)
			-- (the ring they stand on)
			D.add("rod", V(3.3 * math.pi / n, 0.2, 0.2), c * CFrame.Angles(0, 0, a) * CFrame.new(0, 1.64, 0), GOLD)
		end
		D.add("ball", V(2, 2, 2), c, MORNING:Lerp(NOON, 0.4), Enum.Material.Neon)
		for i = 1, 2 + tier do
			local x = (i - (3 + tier) / 2) * 0.62
			local h = 3.6 + (i % 2) * 0.7
			D.leaf(V(0.84, h, 0.12), CFrame.new(x, 1 - h / 2, 0.7) * CFrame.Angles(math.rad(13), 0, x * 0.12), if i % 2 == 0 then LINEN else GOLD, LINEN, Enum.Material.Fabric, true)
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "holy" }
end
