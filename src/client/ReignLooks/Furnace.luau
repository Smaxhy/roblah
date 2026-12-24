--[[
	WALKING FIRES, DRAWN (Hunter/ReignsMore: emberwright). Each is a small heap of black cinder with
	tongues of flame standing in it, that rocks as it walks and grows when two of them meet.
]]
local V = Vector3.new
local CINDER = Color3.fromRGB(38, 30, 30)
local RED = Color3.fromRGB(214, 62, 22)
local HOT = Color3.fromRGB(255, 158, 62)
local IRON = Color3.fromRGB(66, 60, 62)

return function(G: any): any
	local X = G.X
	local world: any = {}
	local GROW = { 1, 1.35, 1.75, 2.3 }
	function world.fire(d)
		local at = G.K.v3(d.at)
		local y = d.floor or at.Y - 3
		local few = G.few(d)
		local parts, rest = {}, {}
		local function add(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material)
			table.insert(rest, { size, cf })
			table.insert(parts, G.solid({ As = if mat == Enum.Material.Neon then nil else "stone", Size = size, CFrame = CFrame.new(0, -500, 0), Color = color, Material = mat }, (d.left or 18) + 4))
		end
		for i = 1, if few then 2 else 4 do
			local a = i * 1.7
			add(V(1.7, 1.1, 1.5), CFrame.new(math.cos(a) * 0.9, 0.4, math.sin(a) * 0.9) * CFrame.Angles(0.3 * i, a, 0.2), CINDER, Enum.Material.Slate)
		end
		for i = 1, if few then 3 else 5 do
			local a = i / (if few then 3 else 5) * math.pi * 2
			local h = 2.6 - (i % 3) * 0.6
			add(V(0.55, h, 0.55), CFrame.new(math.cos(a) * 0.55, h * 0.5 + 0.3, math.sin(a) * 0.55) * CFrame.Angles(math.sin(a) * 0.22, a, -math.cos(a) * 0.22), if i % 2 == 0 then HOT else RED, Enum.Material.Neon)
		end
		local cindersN = if few then 2 else 4
		local ground = V(at.X, y, at.Z)
		local h = G.stand(d, d.n, parts, d.left or 18, function(x, dt, t)
			x.pos = x.pos:Lerp(x.to, math.min(1, dt * 5))
			x.k += (GROW[math.clamp(x.size, 1, 4)] - x.k) * math.min(1, dt * 6)
			local base = CFrame.new(x.pos) * CFrame.Angles(0, t * 0.7, 0)
			for i, p in x.parts do
				local s, cf = rest[i][1], rest[i][2]
				if i > cindersN then
					-- (a tongue licks: longer, shorter, never the same as its neighbour)
					local lick = 0.8 + 0.3 * math.sin(t * 9 + i * 2.1)
					G.size(p, V(s.X, s.Y * lick, s.Z) * x.k)
					G.put(p, base * CFrame.new(cf.Position * x.k) * cf.Rotation)
				else
					G.size(p, s * x.k)
					G.put(p, base * CFrame.new(cf.Position * x.k) * cf.Rotation)
				end
			end
		end)
		h.pos, h.to, h.size, h.k = ground, ground, d.size or 1, 0.2
		G.sound("fire.whoosh", at, 0.3, 1.2)
	end
	function world.walk(d)
		for _, m in d.to or {} do
			local h = G.of(d, m[1])
			if h and h.to then
				h.to = V(m[2], h.to.Y, m[3])
			end
		end
	end
	function world.grow(d)
		local h = G.of(d, d.n)
		if h and h.pos then
			h.size = d.size or 1
			X.sparks(G.lookAt(d, h.pos, "fire"), h.pos + V(0, 1, 0), 3 + h.size)
		end
	end
	function world.out(d)
		G.goneAll(d, 0.35)
	end
	function world.called(d)
		local to = G.K.v3(d.to)
		local n = 0
		for _, id in d.ids or {} do
			local h = G.of(d, id)
			if h and h.pos then
				n += 1
				local from = h.pos + V(0, 1, 0)
				X.tail(G.lookAt(d, to, "fire"), function(t: number): Vector3
					local k = math.min(1, t / 0.22)
					return from:Lerp(to, k * k) + V(0, math.sin(k * math.pi) * 5, 0)
				end, 0.34, { w = 0.9 })
				G.gone(d, id, 0.06)
			end
		end
		if n > 0 then
			X.blow(G.lookAt(d, to, "fire"), to, math.min(4, 1 + n), { t0 = 0.22, ground = false })
			G.sound("fire.whoosh", to, 0.6, 0.8)
		end
	end
	local moves: any = {
		needle = function(_d, I)
			local P = G.look(I)
			X.beam(P, I.at + V(0, 1, 0), I.to + V(0, 1, 0), 0.7, { hold = 0.08, wind = 0 })
		end,
		wings = function(d, I)
			local P = G.look(I)
			local side = V(-I.dir.Z, 0, I.dir.X)
			for _, s in { -1, 1 } do
				X.tail(P, function(t: number): Vector3
					local k = math.min(1, t / 0.2)
					return I.at:Lerp(I.to, k) + side * s * (1.5 + 4 * math.sin(k * math.pi)) + V(0, 2 + 5 * math.sin(k * math.pi), 0)
				end, 0.45, { w = 1.1 })
			end
			X.blow(P, I.to, if (d.size or 0) >= 3 then 4 else 3, { R = I.radius * 0.8, t0 = 0.16 })
		end,
		mark = function(d, I, T)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, 1.2), 1.2)
			X.gather(G.look(I), I.at + V(0, 20, 0), d.time or 0.5, { R = 14 })
		end,
		ember = function(_d, I)
			local P = G.look(I)
			-- (a coal, and the flame it drags)
			X.missile(P, I.at + V(0, 34, 0), I.at, 0.14, "rock", { size = 0.9 })
			X.missile(P, I.at + V(0.5, 36, 0.3), I.at, 0.15, "seed", { size = 1.9 })
			X.blow(P, I.at, 2, { t0 = 0.14 })
		end,
		cage = function(d, I, T)
			-- (bars of hot iron, dropped point down round it)
			local parts = {}
			local n = if G.few(d) then 6 else 9
			for i = 1, n do
				local a = i / n * math.pi * 2
				local p = I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * I.radius * 0.6)
				table.insert(parts, T.bar(p + V(0, 9, 0), p, 0.4, if i % 3 == 0 then RED else IRON, d.left or 2.4, if i % 3 == 0 then Enum.Material.Neon else Enum.Material.Metal))
			end
			T.stand(d, "bars", parts, d.left or 2.4)
			X.blow(G.look(I), I.at, 3, { R = I.radius * 0.8 })
		end,
		swallow = function(_d, I)
			X.gather(G.look(I), I.at + V(0, 1, 0), 0.4, { R = 16 })
		end,
		breath = function(d, I)
			local P = G.look(I)
			local n = 5 + math.min(6, d.size or 0)
			for i = 1, n do
				local a = (i - (n + 1) / 2) / n * 1.5
				local dir = V(I.dir.X * math.cos(a) - I.dir.Z * math.sin(a), 0, I.dir.X * math.sin(a) + I.dir.Z * math.cos(a))
				X.line(P, I.at + V(0, 1.4, 0) + dir * 2, I.at + V(0, 1, 0) + dir * I.radius, 1.4, 0.2, 0.36, { t0 = i % 3 * 0.04 })
			end
			X.wave(P, I.at, I.dir, I.radius, 9)
			X.blow(P, I.at + I.dir * I.radius * 0.6, 3 + (if (d.size or 0) >= 4 then 1 else 0), { dir = I.dir, along = true })
		end,
	}
	local crown: any = {
		open = function(d, I, T)
			local P = G.look(I)
			local left = d.left or 6
			X.dim(P, 0.6, left)
			-- (one fire as tall as a house: iron ribs open round it as it grows)
			local parts, rest = {}, {}
			local n = if P.low then 8 else 14
			for i = 1, n do
				local a = i / n * math.pi * 2
				local rib = i % 2 == 0
				local h = if rib then 16 else 22
				table.insert(rest, { a, h, rib })
				table.insert(parts, G.solid({ As = if not rib then nil elseif i % 4 == 0 then "blade" else "edge", Size = V(if rib then 2.6 else 1.6, h, if rib then 1.4 else 1.6), CFrame = CFrame.new(0, -500, 0), Color = if rib then IRON elseif i % 4 == 1 then HOT else RED, Material = if rib then Enum.Material.Metal else Enum.Material.Neon }, left + 1))
			end
			local g = I.ground(I.at)
			T.stand(d, "furnace", parts, left, function(h, _dt, t)
				local k = math.clamp(t / left, 0, 1)
				for i, p in h.parts do
					local a, tall, rib = rest[i][1], rest[i][2], rest[i][3]
					local r = if rib then 5 + 9 * k else 2.5 + 3 * k
					local lick = if rib then 1 else 0.75 + 0.3 * math.sin(t * 7 + i * 1.7)
					local out = V(math.cos(a + t * 0.25), 0, math.sin(a + t * 0.25))
					local h2 = tall * lick * (0.35 + 0.65 * math.min(1, t * 1.5))
					G.size(p, V(if rib then 2.6 else 1.6, h2, if rib then 1.4 else 1.6))
					G.put(p, CFrame.lookAt(g + out * r + V(0, h2 / 2, 0), g + V(0, h2 / 2, 0)) * CFrame.Angles(math.rad(if rib then 14 + 16 * k else -7), 0, 0))
				end
			end)
			for i = 1, math.floor(left) do
				X.shockwall(P, I.at, 14 + (I.radius * 0.8 - 14) * i / left, { t0 = i - 0.5 })
			end
			X.blow(P, I.at, 5)
		end,
		burst = function(d, I, T)
			T.drop(d.n, "furnace", 0.15)
			X.blow(G.look(I), I.at, 6)
		end,
	}
	-- (two iron vents over the shoulders, open and hot inside, and plates down the arms' sides)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		for _, s in { -1, 1 } do
			for i = 1, tier do
				local h = 2.7 - i * 0.35
				local cf = CFrame.new(s * (0.4 + i * 0.42), 0.5, 0.9) * CFrame.Angles(math.rad(16), 0, s * -math.rad(4 + i * 12))
				D.add("rod", V(0.66, h, 0.66), cf * CFrame.new(0, h / 2, 0), IRON)
				D.add("disc", V(0.86, 0.22, 0.86), cf * CFrame.new(0, h - 0.1, 0), CINDER)
				D.add("disc", V(0.86, 0.16, 0.86), cf * CFrame.new(0, h * 0.45, 0), CINDER)
				D.add("ball", V(0.7, 0.7, 0.7), cf * CFrame.new(0, h + 0.12, 0), HOT, Enum.Material.Neon)
			end
			D.leaf(V(1.1, 1.5, 0.5), CFrame.new(s * 1.55, 1.15, 0) * CFrame.Angles(0, 0, s * -math.rad(62)), IRON, CINDER)
		end
		-- (a grate in the back, and the coals behind it)
		D.add("disc", V(1.7, 1.7, 0.3), CFrame.new(0, 0.1, 0.6), CINDER)
		D.add("ball", V(1.1, 1.1, 1.1), CFrame.new(0, 0.1, 0.62), RED, Enum.Material.Neon)
		for i = 1, 3 do
			D.add("rod", V(1.6, 0.14, 0.14), CFrame.new(0, 0.62 - i * 0.26, 0.82), IRON)
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "fire", spikes = "stone" }
end
