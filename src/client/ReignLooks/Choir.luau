--[[
	ON THE BEAT, DRAWN (Hunter/ReignsMore: choirwarden). The beat is a ring on the ground that closes on
	your feet and touches them exactly on it: nothing has to be heard. Each voice is a slim robed singer
	standing behind you.
]]
local V = Vector3.new
local ROBE = Color3.fromRGB(196, 150, 178)
local PALE = Color3.fromRGB(246, 232, 240)
local BRASS = Color3.fromRGB(206, 170, 104)

return function(G: any): any
	local X = G.X
	-- one of the choir, standing at the origin facing -Z, `s` times a person: a robe in two folds,
	-- two sleeves held together, a round head
	local function singer(i: number, s: number): { any }
		local a, b = if i % 2 == 0 then ROBE else PALE, if i % 2 == 0 then PALE else ROBE
		return {
			{ "blade", V(0.7, 3.1, 0.9) * s, CFrame.new(-0.35 * s, 0, 0), a },
			{ "edge", V(0.7, 3.1, 0.9) * s, CFrame.new(0.35 * s, 0, 0), b },
			{ "rod", V(1, 0.3, 0.3) * s, CFrame.new(0, 0.5 * s, -0.42 * s), a },
			{ "ball", V(0.74, 0.74, 0.74) * s, CFrame.new(0, 1.55 * s, 0), PALE },
		}
	end
	local world: any = {}
	function world.beat(d)
		if not G.me(d.player) then
			return -- (nobody else needs your beat)
		end
		local h = G.of(d, 0)
		local every, first = d.every or 0.9, os.clock() + (d.next or 0)
		if h and h.first then
			h.first, h.untilT = first, os.clock() + 10
			return
		end
		local n = if G.low() then 8 else 14
		local parts = {}
		for _ = 1, n do
			table.insert(parts, G.solid({ Size = V(1, 0.12, 0.28), CFrame = CFrame.new(0, -500, 0), Color = PALE, Material = Enum.Material.Neon }, 900))
		end
		local e = G.stand(d, 0, parts, 9, function(x, _dt, t)
			local r = G.root(d)
			if not r then
				return
			end
			local u = ((os.clock() - x.first) % every) / every -- (0: the beat)
			local R = 2 + 7 * (1 - u)
			local on = u < 0.3 or u > 0.84
			local g = r.Position - V(0, 2.92, 0)
			for i, p in x.parts do
				local a = i / n * math.pi * 2
				G.size(p, V(R * math.pi * 2 / n * 0.62, 0.12, if on then 0.5 else 0.2))
				G.put(p, CFrame.new(g + V(math.cos(a) * R, 0, math.sin(a) * R)) * CFrame.Angles(0, -a + math.pi / 2, 0))
				p.Color = if on then BRASS else PALE
				p.Transparency = if on then 0 else 0.5 + 0.4 * (1 - u)
			end
		end)
		e.first = first
	end
	function world.hush(d)
		G.gone(d, 0, 0.4)
		G.gone(d, 1, 0.4)
	end
	function world.voices(d)
		local n = math.min(d.count or 0, if G.few(d) then 3 else 6)
		if n <= 0 then
			G.gone(d, 1, 0.4)
			return
		end
		local parts, rest, stood = {}, {}, {}
		for i = 1, n do
			for _, r in singer(i, 1) do
				table.insert(parts, G.solid({ As = r[1], Size = r[2], CFrame = CFrame.new(0, -500, 0), Color = r[4], Material = Enum.Material.Fabric, Transparency = 0.1 }, 60))
				table.insert(rest, { i, r[3] })
			end
		end
		G.stand(d, 1, parts, 40, function(h, _dt, t)
			local r = G.root(d)
			if r then
				for i = 1, n do
					local a = math.rad(90 + (i - (n + 1) / 2) * 30)
					local at = (r.CFrame * CFrame.new(math.cos(a) * 4.4, -1.4 + math.sin(t * 2 + i) * 0.12, math.sin(a) * 4.4)).Position
					stood[i] = CFrame.lookAt(at, at + r.CFrame.LookVector)
				end
				for j, p in h.parts do
					G.put(p, stood[rest[j][1]] * rest[j][2])
				end
			end
		end)
		local r = G.root(d)
		if r and d.up then
			G.sound("holy.ding", r.Position, 0.35, 0.8 + n * 0.12)
		end
	end
	function world.sing(d)
		local at = G.K.v3(d.at)
		local P = G.lookAt(d, at, "holy", ROBE)
		for i = 1, math.min(4, d.count or 1) do
			X.ring(P, at + V(0, i * 0.8, 0), (d.radius or 10) * (0.5 + i * 0.13), { t0 = i * 0.05 })
		end
		X.blow(P, at, math.min(5, 1 + (d.count or 1)), { R = d.radius, spikes = "petal" })
		G.sound("holy.choir", at, 0.6, 1)
	end
	local moves: any = {
		note = function(d, I)
			local P = G.look(I, if d.k == 2 then BRASS else ROBE)
			-- (rings that fly, wide side first)
			for i = 0, 2 do
				X.ring(P, I.at:Lerp(I.to, 0.25 + i * 0.25) + V(0, 1, 0), 2 + i, { up = true, t0 = i * 0.03 })
			end
			X.blow(P, I.to, 3, { R = I.radius, t0 = 0.08, spikes = "petal" })
		end,
		step = function(d, I)
			local P = G.look(I, if d.full then BRASS else ROBE)
			X.ring(P, I.at, 5)
			X.ring(P, I.to, I.radius, { t0 = 0.06 })
			X.blow(P, I.to, if d.full then 4 else 3, { R = I.radius, t0 = 0.05 })
		end,
		ring = function(d, I)
			local P = G.look(I, ROBE)
			X.shockwall(P, I.at, I.radius)
			X.ring(P, I.at, I.radius)
			if d.k == 1 then
				X.blow(P, I.at, 3, { R = I.radius * 0.6 })
			end
		end,
		chord = function(d, I, T)
			-- (five strings drawn tight round it, from the ground to over its head)
			local left = d.left or 4
			local parts = {}
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				local g = I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * 3)
				table.insert(parts, T.bar(g, g + V(-math.cos(a) * 2.2, 10, -math.sin(a) * 2.2), 0.16, BRASS, left, Enum.Material.Metal))
			end
			T.stand(d, "chord", parts, left)
			X.blow(G.look(I, ROBE), I.at, 3, { R = 7 })
		end,
		again = function(d, I)
			local P = G.look(I, BRASS)
			X.ring(P, I.at + V(0, (d.k or 1) - 1, 0), 5 + (d.k or 1))
			X.core(P, I.at + V(0, 1, 0), 2 + (d.k or 1) * 0.5)
		end,
		heroes = function(_d, I)
			local P = G.look(I, ROBE)
			X.shafts(P, I.at, 9)
			X.blow(P, I.at, 3, { R = 11, spikes = "petal" })
		end,
	}
	local crown: any = {
		rise = function(d, I, T)
			local time = d.time or 4
			X.dim(G.look(I), 0.4, time)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
		end,
		join = function(d, I, T)
			-- (a row more of the choir each beat, round the whole place, facing in)
			local P = G.look(I, ROBE)
			local n = if P.low then 5 else 9
			local k = d.k or 1
			local parts = {}
			for i = 1, n do
				local a = (i + k * 0.25) / n * math.pi * 2
				local p = I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * I.radius * 0.85)
				local cf = CFrame.lookAt(p + V(0, 4.2, 0), V(I.at.X, p.Y + 4.2, I.at.Z))
				for _, r in singer(i + k, 2.8) do
					table.insert(parts, G.solid({ As = r[1], Size = r[2], CFrame = cf * r[3], Color = r[4], Material = Enum.Material.Fabric, Transparency = 0.06 }, 5))
				end
			end
			T.stand(d, "row" .. k, parts, 4.6 - k * 0.9)
			X.shockwall(P, I.at, I.radius * (0.3 + k * 0.16))
			X.ring(P, I.at, I.radius * (0.3 + k * 0.16))
			G.sound("holy.chime", I.at, 0.6, 0.7 + k * 0.1)
		end,
		last = function(_d, I)
			local P = G.look(I, BRASS)
			for i = 0, 3 do
				X.ring(P, I.at + V(0, 2 + i * 3, 0), I.radius * (1 - i * 0.18), { t0 = i * 0.05 })
			end
			X.shafts(P, I.at, I.radius * 0.7)
			X.blow(P, I.at, 6, { spikes = "petal" })
		end,
	}
	-- (long robes, and rings of brass standing round the shoulders like a bell seen from below)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		local n = 10
		for ring = 1, tier do
			for i = 1, n do
				local a = i / n * math.pi * 2
				local r = 1.5 + ring * 0.34
				D.add("rod", V(r * 0.68, 0.2, 0.2), CFrame.new(math.cos(a) * r, 1.6 - ring * 0.5, math.sin(a) * r) * CFrame.Angles(0, -a + math.pi / 2, 0), if ring == 2 then PALE else BRASS)
			end
		end
		-- (three bells hang from it behind, and organ pipes stand up between the shoulders)
		for i = 1, 3 do
			local x = (i - 2) * 1.1
			D.add("rod", V(0.62, 0.8, 0.62), CFrame.new(x, 0.35 - (i % 2) * 0.2, 1.5), BRASS)
			D.add("disc", V(0.86, 0.16, 0.86), CFrame.new(x, -0.05 - (i % 2) * 0.2, 1.5), PALE)
		end
		local many = 3 + tier * 2
		for i = 1, many do
			local x = (i - (many + 1) / 2)
			local h = 3.6 - math.abs(x) * 0.5
			D.add("rod", V(0.34, h, 0.34), CFrame.new(x * 0.4, 0.6 + h / 2, 0.86), if i % 2 == 0 then PALE else BRASS)
		end
		for i = 1, 4 do
			D.leaf(V(0.9, 3.6, 0.14), CFrame.new((i - 2.5) * 0.56, -1, 0.7) * CFrame.Angles(math.rad(10), 0, (i - 2.5) * 0.08), if i % 2 == 0 then ROBE else PALE, ROBE, Enum.Material.Fabric, true)
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "holy", spikes = "petal" }
end
