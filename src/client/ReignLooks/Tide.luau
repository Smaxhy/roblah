--[[
	THE TIDE, DRAWN (Hunter/ReignsMore: tidewall). A ring of water round the owner whose height IS the
	tide: up to the chest at high water, a wet line on the ground at low. That is the beat to read.
]]
local V = Vector3.new
local WATER = Color3.fromRGB(72, 160, 196)
local DEEP = Color3.fromRGB(30, 84, 122)
local FOAM = Color3.fromRGB(224, 242, 246)

return function(G: any): any
	local X = G.X
	local world: any = {}
	function world.water(d)
		local h = G.of(d, 0)
		if h and h.level then
			h.level, h.way, h.t0 = d.h or 0, d.way or 1, os.clock()
			h.untilT = os.clock() + 9
			return
		end
		local n = if G.few(d) then 6 else 12
		local parts = {}
		for i = 1, n do
			table.insert(parts, G.solid({ As = if i % 2 == 0 then "blade" else "edge", Size = V(2.5, 1, 0.8), CFrame = CFrame.new(0, -500, 0), Color = if i % 3 == 0 then DEEP else WATER, Material = Enum.Material.Glass, Transparency = 0.35 }, 900))
		end
		local e = G.stand(d, 0, parts, 8, function(x, dt, t)
			local r = G.root(d)
			if not r then
				return
			end
			local now = math.clamp(x.level + x.way * (os.clock() - x.t0) * 13.6, 0, 100)
			x.show += (now - x.show) * math.min(1, dt * 8)
			local k = x.show / 100
			local g = r.Position - V(0, 3, 0)
			for i, p in x.parts do
				local a = i / #x.parts * math.pi * 2 + t * 0.35
				local tall = math.max(0.15, 0.25 + k * 3.4 + math.sin(t * 3 + i * 1.8) * 0.18 * (0.4 + k))
				G.size(p, V(2.5, tall, 0.8))
				G.put(p, CFrame.lookAt(g + V(math.cos(a) * 3.9, tall / 2, math.sin(a) * 3.9), g + V(0, tall / 2, 0)))
				-- (white when it can be turned)
				p.Color = if now >= 86 or now <= 14 then FOAM elseif i % 3 == 0 then DEEP else WATER
			end
		end)
		e.level, e.way, e.t0, e.show = d.h or 0, d.way or 1, os.clock(), d.h or 0
	end
	function world.out(d)
		G.goneAll(d, 0.5)
	end
	-- a wall of water that runs, leans and falls over
	local function wall(d: any, slot: number, from: Vector3, dir: Vector3, len: number, w: number, tall: number, time: number)
		local n = if G.few(d) then 3 else 6
		local side = V(-dir.Z, 0, dir.X)
		local parts = {}
		for i = 1, n * 2 do
			local crest = i > n
			table.insert(parts, G.solid({ As = if crest then "rod" else "sheet", Size = V(w / n + 0.6, if crest then tall * 0.16 else tall, if crest then tall * 0.16 else tall * 0.5), CFrame = CFrame.new(0, -500, 0), Color = if crest then FOAM elseif i % 2 == 0 then DEEP else WATER, Material = if crest then Enum.Material.SmoothPlastic else Enum.Material.Glass, Transparency = if crest then 0.1 else 0.3 }, time + 1))
		end
		G.stand(d, slot, parts, time, function(h, _dt, t)
			local k = math.min(1, t / time)
			local up = math.sin(math.min(1, k * 1.25) * math.pi * 0.8)
			for i, p in h.parts do
				local j = (i - 1) % n + 1
				local off = j - (n + 1) / 2
				local at = from + dir * (len * k - math.abs(off) * 0.8) + side * off * (w / n)
				G.put(p, CFrame.lookAt(at, at + dir) * CFrame.Angles(-0.35 - k * 0.5, 0, 0) * CFrame.new(0, if i > n then tall * up - 0.2 else tall * (up - 0.5), if i > n then -0.6 else 0))
			end
		end)
	end
	local serial = 0
	local function slot(): number
		serial += 1
		return 500000 + serial % 6
	end
	function world.wave(d)
		local at, dir = G.K.v3(d.at), G.K.v3(d.dir)
		wall(d, slot(), at - V(0, 3, 0), dir, 19, 11, 5, 0.42)
		X.dust(G.lookAt(d, at, "water"), at + dir * 15, 5, { t0 = 0.3 })
		G.sound("wind.burst", at, 0.5, 0.7)
	end
	function world.drag(d)
		local at = G.K.v3(d.at)
		X.gather(G.lookAt(d, at, "water"), at, 0.35, { R = d.radius or 16 })
	end
	function world.breaks(d)
		local at = G.K.v3(d.at)
		local P = G.lookAt(d, at, "water")
		if d.high then
			X.blow(P, at, 4, { R = d.radius })
			X.shockwall(P, at, d.radius or 16)
		else
			X.gather(P, at, 0.2, { R = 20 })
			X.blow(P, at, 4, { R = d.radius, t0 = 0.15 })
		end
		G.sound("wind.big", at, 0.8, 0.7)
	end
	local moves: any = {
		undertow = function(d, I)
			local P = G.look(I)
			if d.high then
				wall(d, slot(), I.ground(I.at), I.dir, I.radius, 13, 7, 0.4)
				X.blow(P, I.at + I.dir * 13, 3, { dir = I.dir, t0 = 0.25 })
			else
				wall(d, slot(), I.ground(I.at + I.dir * I.radius), -I.dir, I.radius - 4, 13, 2.6, 0.4)
				X.gather(P, I.at + I.dir * 4, 0.35, { R = 16 })
			end
		end,
		again = function(_d, I)
			X.blow(G.look(I), I.at, 3, { R = I.radius })
		end,
		ride = function(d, I)
			local P = G.look(I)
			if d.high then
				wall(d, slot(), I.ground(I.at), I.dir, (I.to - I.at).Magnitude + 5, 11, 6, 0.4)
				X.blow(P, I.to, 4, { R = 10, t0 = 0.3 })
			else
				X.smear(P, I.at - V(0, 2, 0), I.to - V(0, 2, 0))
				X.ring(P, I.to, 6)
			end
		end,
		maelstrom = function(d, I, T)
			local left = d.left or 6
			T.stand(d, "edge", T.edge(I, I.at, I.radius, left), left)
			local parts = {}
			local n = if G.few(d) then 9 else 20
			local g = I.ground(I.at)
			for i = 1, n do
				table.insert(parts, G.solid({ As = "rod", Size = V(5, 0.7, 1), CFrame = CFrame.new(0, -500, 0), Color = if i % 4 == 0 then FOAM elseif i % 2 == 0 then DEEP else WATER, Material = Enum.Material.Glass, Transparency = 0.25 }, left + 1))
			end
			T.stand(d, "pool", parts, left, function(h, _dt, t)
				for i, p in h.parts do
					local u = i / n
					local r = I.radius * (0.18 + 0.78 * u)
					local a = i * 2.399 + t * (4.4 - 3 * u)
					G.put(p, CFrame.new(g + V(math.cos(a) * r, 0.3 + u * u * 3 * math.min(1, t * 3), math.sin(a) * r)) * CFrame.Angles(0, -a + math.pi / 2 + 0.25, 0) * CFrame.Angles(0.45 * u, 0, 0))
				end
			end)
			X.blow(G.look(I), I.at, 3, { R = I.radius * 0.6 })
		end,
		prison = function(d, I, T)
			local left = d.left or 3
			local mid = CFrame.new(I.at + V(0, 1.5, 0))
			local ball = G.solid({ Shape = Enum.PartType.Ball, Size = Vector3.one * 9, CFrame = mid, Color = WATER, Material = Enum.Material.Glass, Transparency = 0.82 }, left + 1)
			-- (the water itself is strokes that run round it: a blue ball is a blue ball)
			local core = G.solid({ Shape = Enum.PartType.Ball, Size = Vector3.one * 8.6, CFrame = mid, Color = WATER, Transparency = 0 }, left + 1)
			pcall(function()
				(require((script.Parent :: any).Parent.FxFigure) :: any).dress(core, "orb", { WATER, FOAM, DEEP }, G.look(I).low == true)
			end)
			T.stand(d, "ball", { ball, core }, left, function(h, _dt, t)
				G.size(h.parts[1], Vector3.one * (9 * math.min(1, t / 0.15) + math.sin(t * 6) * 0.35))
				G.put(h.parts[2], mid * CFrame.Angles(t * 1.3, t * 2.1, t * 0.7))
			end)
			X.blow(G.look(I), I.at, 2)
		end,
		burst = function(d, I, T)
			T.drop(d.n, "ball", 0.05)
			X.blow(G.look(I), I.at, 4, { R = I.radius })
		end,
		dome = function(d, I)
			local P = G.look(I)
			X.dome(P, I.at, I.radius, d.left or 9)
			X.ring(P, I.at, I.radius)
		end,
	}
	local crown: any = {
		ebb = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 2
			X.dim(P, 0.4, time)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
			X.gather(P, I.at, time, { R = I.radius, big = 1.8 })
		end,
		flood = function(d, I)
			-- (four walls of sea as high as the houses, from every side, over the middle and out)
			local P = G.look(I)
			local g = I.ground(I.at)
			for i = 1, 4 do
				local a = i / 4 * math.pi * 2 + 0.4
				local dir = V(math.cos(a), 0, math.sin(a))
				wall(d, slot(), g - dir * I.radius * 0.9, dir, I.radius * 0.9, I.radius * 1.1, 22, 0.75)
			end
			X.blow(P, I.at, 6, { t0 = 0.55 })
			X.shockwall(P, I.at, I.radius, { t0 = 0.6 })
		end,
	}
	-- (a high collar like a wave about to break, all of it leaning one way)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		local n = 5 + tier * 2
		for i = 1, n do
			local k = (i - (n + 1) / 2) / (n / 2)
			local h = 1.7 + (k + 1) * 0.95
			local cf = CFrame.new(k * 1.3, 1.1, 0.72 - math.abs(k) * 0.42) * CFrame.Angles(math.rad(-14), 0, -k * 0.35 - 0.12)
			D.leaf(V(0.9, h, 0.34), cf * CFrame.new(0, h * 0.42, 0), if i % 2 == 0 then DEEP else WATER, WATER, Enum.Material.Glass)
			-- (foam along the top of it, thicker where it is about to break)
			for b = 1, if k > 0.2 then 2 else 1 do
				local s = 0.36 + (k + 1) * 0.1 - b * 0.06
				D.add("ball", V(s, s, s), cf * CFrame.new((b - 1) * 0.3, h * 0.92 - (b - 1) * 0.2, -0.08), FOAM, Enum.Material.SmoothPlastic)
			end
		end
		-- (and the water that runs off the back)
		for i = 1, 4 do
			local h = 3.2 - (i % 2) * 0.7
			D.leaf(V(0.8, h, 0.18), CFrame.new((i - 2.5) * 0.52, 0.9 - h / 2, 0.7) * CFrame.Angles(math.rad(12), 0, (i - 2.5) * 0.08), WATER, DEEP, Enum.Material.Glass, true)
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "water" }
end
