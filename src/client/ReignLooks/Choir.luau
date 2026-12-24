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
	local world: any = {}
	function world.beat(d)
		if not G.me(d.player) then
			return -- (nobody else needs your beat)
		end
		local h = G.of(d, 0)
		local every, first = d.every or 0.9, os.clock() + (d.next or 0)
		if h and h.first then
			h.first, h.left = first, (h.t or 0) + 9
			return
		end
		local n = if G.low() then 8 else 14
		local parts = {}
		for _ = 1, n do
			table.insert(parts, G.solid({ Size = V(1, 0.12, 0.28), CFrame = CFrame.new(0, -500, 0), Color = PALE, Material = Enum.Material.Neon }, 900))
		end
		local e = G.stand(d, 0, parts, 9, function(x, _dt, t)
			x.t = t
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
				p.Size = V(R * math.pi * 2 / n * 0.62, 0.12, if on then 0.5 else 0.2)
				p.CFrame = CFrame.new(g + V(math.cos(a) * R, 0, math.sin(a) * R)) * CFrame.Angles(0, -a + math.pi / 2, 0)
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
		local parts = {}
		for i = 1, n do
			table.insert(parts, G.solid({ Size = V(0.9, 2.7, 0.7), CFrame = CFrame.new(0, -500, 0), Color = if i % 2 == 0 then ROBE else PALE, Material = Enum.Material.Fabric, Transparency = 0.15 }, 60))
			table.insert(parts, G.solid({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.72, CFrame = CFrame.new(0, -500, 0), Color = PALE, Transparency = 0.1 }, 60))
		end
		G.stand(d, 1, parts, 40, function(h, _dt, t)
			local r = G.root(d)
			if r then
				for i = 1, n do
					local a = math.rad(90 + (i - (n + 1) / 2) * 30)
					local at = (r.CFrame * CFrame.new(math.cos(a) * 4.4, -1.4 + math.sin(t * 2 + i) * 0.12, math.sin(a) * 4.4)).Position
					local cf = CFrame.lookAt(at, at + r.CFrame.LookVector)
					h.parts[i * 2 - 1].CFrame = cf
					h.parts[i * 2].CFrame = cf * CFrame.new(0, 1.75, 0)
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
				table.insert(parts, G.solid({ Size = V(2.4, 8, 2), CFrame = CFrame.lookAt(p + V(0, 4, 0), V(I.at.X, p.Y + 4, I.at.Z)), Color = if (i + k) % 2 == 0 then ROBE else PALE, Material = Enum.Material.Fabric, Transparency = 0.1 }, 5))
				table.insert(parts, G.solid({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = CFrame.new(p + V(0, 9.1, 0)), Color = PALE }, 5))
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
		local out = {}
		local n = 8
		for ring = 1, tier do
			for i = 1, n do
				local a = i / n * math.pi * 2
				local r = 1.5 + ring * 0.34
				table.insert(out, G.piece(root, V(r * 0.72, 0.16, 0.16), CFrame.new(math.cos(a) * r, 1.5 - ring * 0.5, math.sin(a) * r) * CFrame.Angles(0, -a + math.pi / 2, 0), if ring == 2 then PALE else BRASS))
			end
		end
		for i = 1, 4 do
			table.insert(out, G.piece(root, V(0.6, 3, 0.1), CFrame.new((i - 2.5) * 0.58, -1.2, 0.72) * CFrame.Angles(math.rad(10), 0, (i - 2.5) * 0.07), if i % 2 == 0 then ROBE else PALE, Enum.Material.Fabric))
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "holy", spikes = "petal" }
end
