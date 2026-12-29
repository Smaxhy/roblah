--[[
	TWO CHARGES, DRAWN (Hunter/ReignsMore: tempest_weaver). A plus is an upright cross of pale bars that
	turns, a minus is one flat bar: told apart by shape, not by colour alone. Joined, they are one bolt.
]]
local V = Vector3.new
local PLUS = Color3.fromRGB(246, 226, 140)
local MINUS = Color3.fromRGB(122, 150, 255)
local WIRE = Color3.fromRGB(70, 74, 104)

return function(G: any): any
	local X = G.X
	-- (a heavy bolt is two that part and meet, never one broad ribbon)
	local function bolt(P: any, a: Vector3, b: Vector3, o: any)
		local w = o.w
		o.w = math.min(w, 0.9)
		X.bolt(P, a, b, o)
		if w > 1.2 then
			X.bolt(P, a, b, { w = math.min(0.9, w * 0.35), life = o.life * 0.8, t0 = o.t0 })
		end
	end
	local world: any = {}
	function world.charge(d)
		local at = G.K.v3(d.at)
		local up = 4.6 + (d.size or 1) * 1.2
		local plus = (d.sign or 1) > 0
		local parts = { G.solid({ Size = V(1.7, 0.42, 0.42), CFrame = CFrame.new(at + V(0, up, 0)), Color = if plus then PLUS else MINUS, Material = Enum.Material.Neon }, (d.left or 9) + 1) }
		if plus then
			table.insert(parts, G.solid({ Size = V(0.42, 1.7, 0.42), CFrame = CFrame.new(at + V(0, up, 0)), Color = PLUS, Material = Enum.Material.Neon }, (d.left or 9) + 1))
		end
		G.stand(d, d.n, parts, d.left or 9, function(h, _dt, t)
			local cf = CFrame.new(at + V(0, up + math.sin(t * 2.2) * 0.25, 0)) * CFrame.Angles(0, t * 1.6, 0)
			for _, p in h.parts do
				G.put(p, cf)
			end
		end)
		X.sparks(G.lookAt(d, at, "lightning", if plus then PLUS else MINUS), at + V(0, up, 0), 1.5)
	end
	function world.off(d)
		G.goneAll(d, 0.25)
		if d.back then
			local r = G.root(d)
			if r then
				X.sparks(G.lookAt(d, r.Position, "lightning"), r.Position, 3)
				G.sound("volt.crack", r.Position, 0.3, 1.5)
			end
		end
	end
	function world.bolts(d)
		G.goneAll(d, 0.05)
		local pts = {}
		for _, p in d.targets or {} do
			table.insert(pts, G.K.v3(p))
		end
		if #pts < 2 then
			return
		end
		local P = G.lookAt(d, pts[1], "lightning")
		for i = 1, math.min(#pts - 1, if G.few(d) then 6 else 24), 2 do
			bolt(P, pts[i] + V(0, 1.4, 0), pts[i + 1] + V(0, 1.4, 0), { w = 0.9, life = 0.22 })
			X.sparks(P, pts[i + 1] + V(0, 1, 0), 3)
		end
		G.sound("volt.crack", pts[1], 0.55, 1.1)
	end
	-- (the cloud: banks of dark smoke lit from inside, never balls)
	local function clouds(I: any, G2: any, r: number, up: number, left: number, n: number): { BasePart }
		local parts = {}
		local P = G2.look(I)
		for i = 1, n do
			local a = i * 2.399
			local far = r * math.sqrt(i / n) * 0.85
			local p = I.at + V(math.cos(a) * far, up + (i % 3) * 1.6, math.sin(a) * far)
			local wide = r * (0.34 + (i % 4) * 0.07)
			local bank = G2.solid({ Size = V(wide, 2.5, wide), CFrame = CFrame.new(p), Transparency = 1 }, left + 1)
			X.fog(P, bank, if i % 3 == 0 then Color3.fromRGB(74, 78, 104) else Color3.fromRGB(44, 46, 66), 10, { thick = 0.85 })
			table.insert(parts, bank)
		end
		return parts
	end
	local moves: any = {
		spark = function(d, I)
			local P = G.look(I)
			local path = d.path or {}
			for i = 2, #path do
				bolt(P, G.K.v3(path[i - 1]) + V(0, 1, 0), G.K.v3(path[i]) + V(0, 1, 0), { w = 1.3 - i * 0.1, life = 0.26 })
				X.core(P, G.K.v3(path[i]) + V(0, 1, 0), 2)
			end
		end,
		road = function(_d, I)
			local P = G.look(I)
			bolt(P, I.at, I.to, { w = 2, life = 0.3 })
			local side = V(-I.dir.Z, 0, I.dir.X)
			X.line(P, I.at - side * 3, I.to - side * 3, 0.7, 0.12, 0.35)
			X.line(P, I.at + side * 3, I.to + side * 3, 0.7, 0.12, 0.35)
			X.blow(P, I.to, 2)
		end,
		clouds = function(d, I, T)
			T.stand(d, "clouds", clouds(I, G, I.radius, 24, d.left or 6, if G.few(d) then 7 else 12), d.left or 6)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, d.left or 6), d.left or 6)
			X.gather(G.look(I), I.at + V(0, 24, 0), 0.6, { R = 14 })
		end,
		strike = function(_d, I, T)
			local P = G.look(I)
			local pts = T.points(_d)
			if #pts == 0 then
				pts = { I.at }
			end
			for i, p in pts do
				if i <= 5 then
					bolt(P, p + V((i % 3 - 1) * 4, 24, 3), p, { w = 1.5, life = 0.24 })
					X.blow(P, p, 2, { t0 = 0.04 })
				end
			end
		end,
		pole = function(d, I, T)
			-- (a mast of black iron with two arms: the charges come to it)
			local g = I.ground(I.at)
			T.stand(d, "pole", {
				T.bar(g, g + V(0, 9, 0), 0.5, WIRE, d.left or 6, Enum.Material.Metal),
				T.bar(g + V(-2.4, 7.6, 0), g + V(2.4, 7.6, 0), 0.36, WIRE, d.left or 6, Enum.Material.Metal),
				T.bar(g + V(0, 6.4, -2), g + V(0, 6.4, 2), 0.36, WIRE, d.left or 6, Enum.Material.Metal),
			}, d.left or 6)
			local P = G.look(I)
			bolt(P, g + V(0, 30, 0), g + V(0, 9, 0), { w = 1.6, life = 0.28 })
			X.blow(P, I.at, 3, { R = 7 })
		end,
		coil = function(d, I, T)
			X.ring(G.look(I), I.at, 9)
			local parts = {}
			local n = if G.few(d) then 5 else 9
			for i = 1, n do
				table.insert(parts, G.solid({ Size = V(1.7, 0.2, 0.2), CFrame = CFrame.new(0, -500, 0), Color = if i % 2 == 0 then PLUS else MINUS, Material = Enum.Material.Neon }, (d.left or 8) + 1))
			end
			T.stand(d, "coil", parts, d.left or 8, function(h, _dt, t)
				local r = G.root(d)
				if r then
					for i, p in h.parts do
						-- (it climbs round you in jumps, the way a spark does)
						local a = i / n * math.pi * 2 + math.floor(t * 9 + i) * 0.7
						G.put(p, CFrame.new(r.Position + V(math.cos(a) * 2.7, -2 + (i / n) * 5.4, math.sin(a) * 2.7)) * CFrame.Angles(0, -a + math.pi / 2, (i % 3 - 1) * 0.6))
					end
				end
			end)
		end,
	}
	local crown: any = {
		black = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 1.6
			X.dim(P, 1, time)
			X.gather(P, I.at + V(0, 34, 0), time, { R = 50, big = 1.8 })
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
			T.stand(d, "clouds", clouds(I, G, I.radius * 0.8, 36, time + 1, if P.low then 8 else 14), time + 1)
		end,
		["break"] = function(d, I, T)
			local P = G.look(I)
			local pts = T.points(d)
			table.insert(pts, 1, I.at)
			-- (from one to the next, there and back)
			for i = 2, #pts do
				local a, b = pts[i - 1], pts[i]
				if d.k == 2 then
					a, b = b, a
				end
				bolt(P, a + V(0, 1.5, 0), b + V(0, 1.5, 0), { w = 1.5, life = 0.3 })
			end
			for i = 1, math.min(6, #pts) do
				bolt(P, pts[i] + V(6 - i * 2, 38, 4), pts[i], { w = 2.4, life = 0.3 })
			end
			if d.k == 2 then
				X.blow(P, I.at, 6)
			else
				X.impactFrame(P, I.at, nil)
				X.shockwall(P, I.at, I.radius * 0.6)
			end
		end,
	}
	-- (a broken ring of forks behind the head, each a different length, and two wires down the back)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		local n = 3 + tier * 2
		for i = 1, n do
			local a = (i - (n + 1) / 2) * math.rad(200 / n)
			local h = 1 + (i * 3 % 4) * 0.4
			local cf = CFrame.new(0, 1.7, 0.9) * CFrame.Angles(0, 0, -a) * CFrame.new(0, 1.7 + h / 2, 0)
			D.add("rod", V(0.2, h, 0.2), cf, WIRE)
			D.add("rod", V(0.15, h * 0.55, 0.15), cf * CFrame.new(0.24, h * 0.3, 0) * CFrame.Angles(0, 0, -0.7), WIRE)
			-- (the charge on its end: gold or blue by turns)
			D.add("ball", V(0.55, 0.55, 0.55), cf * CFrame.new(0, h / 2, 0), if i % 2 == 0 then PLUS else MINUS, Enum.Material.Neon)
			if i > 1 then
				-- (and the spark that stands between two of them)
				local b = a - math.rad(200 / n)
				local p, q = CFrame.new(0, 1.7, 0.9) * CFrame.Angles(0, 0, -a) * V(0, 1.9, 0), CFrame.new(0, 1.7, 0.9) * CFrame.Angles(0, 0, -b) * V(0, 1.9, 0)
				D.add(nil, V(0.16, 0.16, (p - q).Magnitude), CFrame.lookAt((p + q) / 2, q), if i % 2 == 0 then PLUS else MINUS, Enum.Material.Neon)
			end
		end
		for _, s in { -1, 1 } do
			D.add("rod", V(0.2, 3.2, 0.2), CFrame.new(s * 0.5, -0.4, 0.75) * CFrame.Angles(math.rad(12), 0, s * 0.12), WIRE)
			D.add("ball", V(0.5, 0.5, 0.5), CFrame.new(s * 0.66, -1.95, 1.08), if s == 1 then PLUS else MINUS, Enum.Material.Neon)
			D.leaf(V(0.9, 1.5, 0.3), CFrame.new(s * 1.5, 1.2, 0) * CFrame.Angles(0, 0, s * -math.rad(56)), WIRE, WIRE:Lerp(MINUS, 0.3))
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "lightning" }
end
