--[[
	A SHAPE OF STARS, DRAWN (Hunter/ReignsMore: arcanist). Each star is a small eight-sided stone that
	hangs over the street with a thin thread down to it; lines run round the outline, so you see what
	a foe has to be inside of.
]]
local V = Vector3.new
local STAR = Color3.fromRGB(236, 224, 255)
local INK = Color3.fromRGB(96, 74, 160)
local PAPER = Color3.fromRGB(228, 214, 184)
local OUTLINE = 600000 -- (one outline a Hunter)

return function(G: any): any
	local X = G.X
	local world: any = {}
	function world.star(d)
		local at = G.K.v3(d.at)
		local y = d.floor or at.Y - 3
		local top = V(at.X, y + 5.5, at.Z)
		local left = d.left or 16
		local parts = {
			G.solid({ Size = V(1.1, 1.1, 1.1), CFrame = CFrame.new(top), Color = STAR, Material = Enum.Material.Neon }, left + 1),
			G.solid({ Size = V(1.1, 1.1, 1.1), CFrame = CFrame.new(top), Color = STAR, Material = Enum.Material.Neon }, left + 1),
			G.solid({ As = "rod", Size = V(0.1, 5.2, 0.1), CFrame = CFrame.new(at.X, y + 2.6, at.Z), Color = INK, Transparency = 0.3 }, left + 1),
		}
		local h = G.stand(d, d.n, parts, left, function(x, _dt, t)
			local s = if t < 0.2 then 2.4 - t * 7 else 1
			local cf = CFrame.new(top + V(0, math.sin(t * 1.7 + d.n) * 0.2, 0)) * CFrame.Angles(0.6, t * 0.9, 0.6)
			for i = 1, 2 do
				x.parts[i].Size = Vector3.one * s
				x.parts[i].CFrame = if i == 1 then cf else cf * CFrame.Angles(math.pi / 4, 0, math.pi / 4)
			end
		end)
		h.at = V(at.X, y, at.Z)
		G.sound("holy.ding", at, 0.35, 1 + (d.n % 5) * 0.12)
	end
	function world.shape(d)
		local pts = {}
		for _, id in d.ids or {} do
			local h = G.of(d, id)
			if h and h.at then
				table.insert(pts, h.at)
			end
		end
		if #pts < 2 then
			G.gone(d, OUTLINE, 0.2)
			return
		end
		local parts = {}
		for i = 1, if #pts == 2 then 1 else #pts do
			local a, b = pts[i], pts[i % #pts + 1]
			local len = (b - a).Magnitude
			if len > 0.5 then
				table.insert(parts, G.solid({ As = if #pts >= 3 then nil else "rodZ", Size = V(if #pts >= 3 then 0.3 else 0.16, 0.12, len), CFrame = CFrame.lookAt((a + b) / 2 + V(0, 0.12, 0), b + V(0, 0.12, 0)), Color = if #pts >= 3 then STAR else INK, Material = if #pts >= 3 then Enum.Material.Neon else Enum.Material.SmoothPlastic, Transparency = 0.15 }, 20))
			end
		end
		G.stand(d, OUTLINE, parts, 18, nil)
	end
	function world.gone(d)
		G.goneAll(d, 0.3)
	end
	function world.blot(d)
		for _, id in d.ids or {} do
			local h = G.of(d, id)
			if h and h.at then
				X.sparks(G.lookAt(d, h.at, "void"), h.at + V(0, 5, 0), 4)
				G.sound("frost.shatter", h.at, 0.4, 1.4)
			end
		end
		G.goneAll(d, 0.08)
	end
	function world.cut(d)
		local at = G.K.v3(d.at)
		X.cut(G.lookAt(d, at, "arcane"), at, V(1, 0.3, 0).Unit, 2.6, 0.3, 0.18)
	end
	function world.closed(d)
		G.goneAll(d, 0.12)
		G.gone(d, OUTLINE, 0.12)
		local pts, mid = {}, V(0, 0, 0)
		for _, p in d.targets or {} do
			local v = G.K.v3(p)
			table.insert(pts, v)
			mid += v / #d.targets
		end
		if #pts < 3 then
			return
		end
		local P = G.lookAt(d, mid, "arcane")
		local r = 0
		for i, a in pts do
			local b = pts[i % #pts + 1]
			X.line(P, a + V(0, 0.4, 0), b + V(0, 0.4, 0), 1.6, 0.1, 0.35)
			X.line(P, a + V(0, 0.4, 0), mid + V(0, 0.4, 0), 0.9, 0.1, 0.3, { t0 = 0.06 })
			r = math.max(r, (a - mid).Magnitude)
		end
		X.blow(P, mid, math.min(5, #pts), { t0 = 0.1, R = r, spikes = "crystal" })
		G.sound("holy.swell", mid, 0.6, 0.9)
	end
	-- a page of writing on the ground: rows of short bars inside a ring
	local function script_(I: any, r: number, life: number, n: number): { BasePart }
		local parts = {}
		local g = I.ground(I.at)
		for i = 1, n do
			local a = i / n * math.pi * 2
			local far = r * (if i % 2 == 0 then 0.94 else 0.8)
			table.insert(parts, G.solid({ As = if i % 3 == 0 then nil else "rod", Size = V(r * (0.12 + (i * 5 % 3) * 0.05), 0.1, r * 0.03 + 0.15), CFrame = CFrame.new(g + V(math.cos(a) * far, 0.12, math.sin(a) * far)) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = if i % 3 == 0 then STAR else INK, Material = if i % 3 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic }, life + 1))
		end
		return parts
	end
	local function turning(I: any, speed: number): any
		local rest: any = nil
		local g: any = nil
		return function(h: any, _dt: number, t: number)
			if not rest then
				rest, g = {}, I.ground(I.at)
				for i, p in h.parts do
					rest[i] = CFrame.new(g):ToObjectSpace(G.at(p))
				end
			end
			for i, p in h.parts do
				G.put(p, CFrame.new(g) * CFrame.Angles(0, t * speed * (if i % 2 == 0 then 1 else -1), 0) * rest[i])
			end
		end
	end
	local moves: any = {
		line = function(_d, I)
			local P = G.look(I)
			X.beam(P, I.at + V(0, 1, 0), I.to + V(0, 1, 0), 0.3, { hold = 0.2, wind = 0 })
			X.split(P, I.at + V(0, 1, 0), I.to + V(0, 1, 0), { t0 = 0.12 })
		end,
		turn = function(_d, I)
			local P = G.look(I)
			X.shafts(P, I.at, 3)
			X.blow(P, I.to, 3, { R = I.radius, spikes = "crystal" })
		end,
		beam = function(d, I)
			local P = G.look(I)
			X.beam(P, I.at + V(0, 3, 0), I.to, 0.6, { hold = 0.08, wind = 0 })
			if (d.k or 1) <= 3 then
				X.core(P, I.to, 2.5)
			end
		end,
		seal = function(d, I, T)
			T.stand(d, "script", script_(I, I.radius, 1.1, if G.few(d) then 10 else 20), 1.1, turning(I, 1.4))
			X.gather(G.look(I), I.at, 1, { R = 12 })
		end,
		margin = function(d, I, T)
			T.stand(d, "script", script_(I, I.radius, d.left or 8, if G.few(d) then 10 else 20), d.left or 8, turning(I, 0.25))
			X.ring(G.look(I), I.at, I.radius)
		end,
	}
	local crown: any = {
		write = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 2
			X.dim(P, 0.7, time)
			T.stand(d, "script", script_(I, I.radius * 0.9, time, if P.low then 16 else 36), time, turning(I, 0.12))
			-- (six stars at the edge, and the lines from each to the next, one after another)
			local g = I.ground(I.at)
			for i = 1, 6 do
				local function edge(turn: number): Vector3
					local a = i / 6 * math.pi * 2 + turn
					return g + V(math.cos(a), 0, math.sin(a)) * I.radius * 0.95
				end
				local p = edge(0)
				T.stand(d, "s" .. i, {
					G.solid({ Size = Vector3.one * 3, CFrame = CFrame.new(p + V(0, 13, 0)) * CFrame.Angles(0.6, i, 0.6), Color = STAR, Material = Enum.Material.Neon }, time + 1),
					G.solid({ As = "rod", Size = V(0.2, 13, 0.2), CFrame = CFrame.new(p + V(0, 6.5, 0)), Color = INK }, time + 1),
				}, time)
				local t0 = i * time / 7
				X.line(P, p + V(0, 0.4, 0), edge(math.pi / 3) + V(0, 0.4, 0), 0.2, 1, time - t0, { t0 = t0 })
				X.line(P, p + V(0, 0.4, 0), edge(math.pi * 2 / 3) + V(0, 0.4, 0), 0.2, 0.8, time - t0, { t0 = t0 + 0.1 })
			end
		end,
		page = function(d, I, T)
			T.drop(d.n, "script", 0.2)
			local P = G.look(I)
			X.shafts(P, I.at, I.radius * 0.8)
			X.blow(P, I.at, 6, { spikes = "crystal" })
		end,
	}
	-- (long loose pages standing up behind the shoulders like an open book)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		local DIM = Color3.fromRGB(196, 178, 146)
		for _, s in { -1, 1 } do
			for i = 1, 2 + tier do
				local cf = CFrame.new(s * 0.35, 1, 0.8) * CFrame.Angles(math.rad(8), s * math.rad(10 + i * 9), -s * math.rad(18 + i * 13))
				local h = 3.6 - i * 0.2
				-- (a page folded down its middle: two halves, one in the light and one in the shade)
				for _, half in { -1, 1 } do
					local c = if i % 2 == 0 then PAPER else DIM
					D.add("sheet", V(0.6, h, 0.14), cf * CFrame.new(s * 0.45 + half * 0.285, 1.8, 0.05) * CFrame.Angles(0, half * math.rad(14), 0), if half == s then c else c:Lerp(INK, 0.14), Enum.Material.SmoothPlastic)
				end
				D.add(if s == 1 then "blade" else "edge", V(1.15, 0.7, 0.14), cf * CFrame.new(s * 0.45, 1.8 + h / 2 + 0.35, 0.06), if i % 2 == 0 then DIM else PAPER, Enum.Material.SmoothPlastic)
				-- (what is written on them)
				for k = 1, 2 do
					D.add("rod", V(0.74 - (k + i) % 3 * 0.16, 0.08, 0.08), cf * CFrame.new(s * 0.45, 2.9 - k * 0.55, -0.07), INK, Enum.Material.SmoothPlastic)
				end
			end
		end
		-- (the spine, and the star that keeps the place)
		D.add("rod", V(0.5, 2.6, 0.5), CFrame.new(0, 0.6, 0.85), INK, Enum.Material.Fabric)
		D.add("ball", V(0.8, 0.8, 0.8), CFrame.new(0, 3.9, 0.9), STAR, Enum.Material.Neon)
		for i = 1, 4 do
			D.leaf(V(0.34, 0.9, 0.2), CFrame.new(0, 3.9, 0.9) * CFrame.Angles(0, 0, i * math.pi / 2) * CFrame.new(0, 0.55, 0), STAR, INK, Enum.Material.SmoothPlastic)
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "arcane", spikes = "crystal" }
end
