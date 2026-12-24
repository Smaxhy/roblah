--[[
	STANDING STONES, DRAWN (Hunter/ReignsMore: sentinel). Real slabs: they come up through the street
	with a jolt, lean, lose chips when struck, and tumble end over end when they are kicked.
]]
local V = Vector3.new
local ROCK = Color3.fromRGB(126, 114, 100)
local DARK = Color3.fromRGB(84, 76, 70)
local PALE = Color3.fromRGB(176, 160, 136)

return function(G: any): any
	local X = G.X
	local world: any = {}
	function world.stone(d)
		local at = G.K.v3(d.at)
		local y = d.floor or at.Y - 3
		local g = V(at.X, y, at.Z)
		local turn = d.n * 1.3
		local base = CFrame.new(g) * CFrame.Angles(0, turn, 0)
		-- (one tall split rock in two shades, and two that came up beside it)
		local lean = base * CFrame.new(0, 3.6, 0) * CFrame.Angles(0.07, 0, -0.06)
		local rest = { lean * CFrame.new(-1.1, 0, 0), lean * CFrame.new(1.1, -0.3, 0), base * CFrame.new(1.9, 1.7, 0.5) * CFrame.Angles(0.1, 0.4, -0.2), base * CFrame.new(-1.8, 1.2, -0.4) * CFrame.Angles(0, -0.5, 0.24) }
		local size = { V(2.2, 8.4, 2.4), V(2.2, 7.6, 2.8), V(2.2, 4.2, 2.2), V(2, 3.2, 2.1) }
		local col = { ROCK, DARK, DARK, PALE }
		local as = { "blade", "edge", "stone", "stone" }
		local parts = {}
		for i = 1, 4 do
			table.insert(parts, G.solid({ As = as[i], Size = size[i], CFrame = rest[i] - V(0, 9, 0), Color = col[i], Material = Enum.Material.Slate }, (d.left or 22) + 2))
		end
		local h = G.stand(d, d.n, parts, d.left or 22, function(h, _dt, t)
			local k = math.min(1, t / 0.14)
			for i, p in h.parts do
				G.put(p, rest[i] - V(0, (1 - k * k) * 8, 0))
			end
			if k >= 1 then
				h.step = nil
			end
		end)
		h.at, h.rest = g, rest
		X.dust(G.lookAt(d, g, "earth"), g, 5)
		G.sound("earth.crack", g, 0.45, 0.95)
	end
	function world.chip(d)
		local at = G.K.v3(d.at)
		local h = G.of(d, d.n)
		if h and h.rest then
			-- (each blow it takes, it leans further)
			for i, p in h.parts do
				h.rest[i] *= CFrame.Angles(0.07, 0, 0.05)
				G.put(p, h.rest[i])
			end
		end
		X.sparks(G.lookAt(d, at, "earth"), at + V(0, 2, 0), 3)
		G.sound("earth.crack", at, 0.4, 1.3)
	end
	function world.fell(d)
		G.goneAll(d, 0.5)
	end
	function world.broke(d)
		for i, id in d.ids or {} do
			local h = G.of(d, id)
			if h and h.at and i <= 4 then
				X.blow(G.lookAt(d, h.at, "earth"), h.at, 3, { spikes = "stone" })
				G.sound("earth.burst", h.at, 0.5, 1)
			end
		end
		G.goneAll(d, 0.05)
	end
	function world.thrown(d)
		local to = G.K.v3(d.to)
		for i, id in d.ids or {} do
			local h = G.of(d, id)
			if h and h.at and i <= 4 then
				X.missile(G.lookAt(d, to, "earth"), h.at + V(0, 3, 0), to, 0.26, "rock", { size = 3.4, arc = V(0, 5, 0) })
			end
		end
		G.goneAll(d, 0.02)
		X.blow(G.lookAt(d, to, "earth"), to, math.min(4, 2 + #(d.ids or {})), { t0 = 0.26, spikes = "stone" })
		G.sound("earth.burst", to, 0.6, 0.9)
	end
	local function peaks(I: any, n: number, r: number, tall: number, life: number, inner: number): { BasePart }
		local parts = {}
		for i = 1, n do
			local a = i * 2.399
			local far = inner + (r - inner) * math.sqrt(i / n)
			local p = I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * far)
			local h = tall * (0.6 + (i * 7 % 5) * 0.13)
			G.leaf(function(size: Vector3, cf: CFrame, color: Color3, as: string): BasePart
				local q = G.solid({ As = as, Size = size, CFrame = cf, Color = color, Material = Enum.Material.Slate }, life + 1)
				table.insert(parts, q)
				return q
			end, V(h * 0.62, h, h * 0.42), CFrame.new(p + V(0, h * 0.44, 0)) * CFrame.Angles((i % 3 - 1) * 0.14, a, (i % 2 - 0.5) * 0.2), if i % 2 == 0 then ROCK else DARK, PALE)
		end
		return parts
	end
	local function rising(rest: { CFrame }, up: number, time: number): any
		return function(h: any, _dt: number, t: number)
			local k = math.min(1, t / time)
			for i, p in h.parts do
				G.put(p, rest[i] - V(0, (1 - (1 - (1 - k) ^ 3)) * up, 0))
			end
		end
	end
	local function where(parts: { BasePart }): { CFrame }
		local out = {}
		for i, p in parts do
			out[i] = G.at(p)
		end
		return out
	end
	local moves: any = {
		mark = function(d, I, T)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, 0.4), 0.4)
			X.gather(G.look(I), I.at, d.time or 0.25, { R = 8 })
		end,
		fist = function(_d, I)
			X.blow(G.look(I), I.at, 4, { R = I.radius, spikes = "stone" })
		end,
		cliff = function(_d, I)
			X.blow(G.look(I), I.at, 3, { R = 9, spikes = "stone", dir = I.dir })
		end,
		range = function(_d, I)
			local P = G.look(I)
			X.wave(P, I.at, I.dir, (I.to - I.at).Magnitude, 9)
			for i = 1, 4 do
				X.spikes(P, I.at:Lerp(I.to, i / 4), 6, "stone", { t0 = i * 0.06, rings = { { 1, 6, 1 } } })
			end
			X.dust(P, I.to, 8)
		end,
		shackles = function(d, I, T)
			local g = I.ground(I.at)
			local parts = {}
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				table.insert(parts, G.solid({ As = if i % 2 == 0 then "blade" else "edge", Size = V(2.1, 4, 1.5), CFrame = CFrame.lookAt(g + V(math.cos(a) * 1.9, 1.3, math.sin(a) * 1.9), g + V(0, 2.6, 0)) * CFrame.Angles(math.rad(-20), 0, 0), Color = if i % 2 == 0 then ROCK else DARK, Material = Enum.Material.Slate }, (d.left or 4) + 1))
			end
			T.stand(d, "shackles", parts, d.left or 4, rising(where(parts), 5, 0.14))
			X.blow(G.look(I), I.at, 3, { R = 7, spikes = "stone" })
		end,
		throne = function(_d, I)
			X.blow(G.look(I), I.at, 3, { R = 10, spikes = "stone" })
		end,
	}
	local crown: any = {
		shake = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 2.2
			X.dim(P, 0.5, time)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
			for i = 0, 3 do
				X.dust(P, I.at, 16 + i * 10, { t0 = i * time / 4 })
			end
			X.gather(P, I.at, time, { R = 45, big = 1.6 })
		end,
		peaks = function(d, I, T)
			local P = G.look(I)
			local parts = peaks(I, if P.low then 7 else 12, I.radius * 0.8, 26, 2.4, 16)
			T.stand(d, "peaks", parts, 2.2, rising(where(parts), 30, 0.22))
			X.blow(P, I.at, 5, { spikes = "stone" })
		end,
		down = function(d, I, T)
			T.drop(d.n, "peaks", 0.25)
			X.blow(G.look(I), I.at, 6, { spikes = "stone" })
		end,
	}
	-- (one shoulder is a cliff, the other is not: a lopsided, very heavy shape)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		for i = 1, 2 + tier do
			local h = 3.7 - i * 0.42
			D.leaf(V(1.5, h, 1.1), CFrame.new(1 + (i - 1) * 0.44, 0.9 + h * 0.36 - i * 0.1, 0.5 - (i % 2) * 0.6) * CFrame.Angles(math.rad((i % 2) * 12 - 6), i % 2 * 0.5 - 0.25, -math.rad(4 + i * 8)), if i % 2 == 0 then DARK else ROCK, PALE, Enum.Material.Slate)
		end
		D.leaf(V(1.4, 1.3, 1.4), CFrame.new(-1.5, 1.1, 0) * CFrame.Angles(0, 0, math.rad(38)), ROCK, DARK, Enum.Material.Slate)
		-- (scree down the back)
		for i = 1, 5 do
			D.leaf(V(1, 1.7 - (i % 2) * 0.4, 0.5), CFrame.new((i - 3) * 0.52, -0.7 - (i % 2) * 0.35, 0.72) * CFrame.Angles(0.14, 0, (i - 3) * 0.12), if i % 2 == 0 then DARK else ROCK, if i % 2 == 0 then ROCK else PALE, Enum.Material.Slate, true)
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "earth", spikes = "stone" }
end
