--[[
	NEVER STILL, DRAWN (Hunter/ReignsMore: pathfinder). Wind has no body, so it is shown by what it
	carries: two long scarves that stream when it's up and hang when it drops, thin bent lines, quills.
]]
local V = Vector3.new
local CLOTH = Color3.fromRGB(226, 236, 240)
local BLUE = Color3.fromRGB(112, 164, 196)
local QUILL = Color3.fromRGB(246, 244, 232)

return function(G: any): any
	local X = G.X
	-- a crescent of wind that flies from a to b
	local function blade(P: any, a: Vector3, b: Vector3, w: number, o: any?)
		X.airBlade(P, a + V(0, 0.6, 0), b + V(0, 0.6, 0), w, o)
	end
	local world: any = {}
	function world.blade(d)
		local a, b = G.K.v3(d.at), G.K.v3(d.to)
		blade(G.lookAt(d, a, "wind"), a, b, 5)
		G.sound("wind.burst", a, 0.4, 1.2)
	end
	function world.wind(d)
		if (d.how or 0) == 0 then
			G.gone(d, 0, 0.5)
			return
		end
		if G.of(d, 0) then
			return
		end
		local n = if G.few(d) then 3 else 6
		local parts = {}
		for i = 1, n * 2 do
			table.insert(parts, G.solid({ As = "rodZ", Size = V(0.46 - ((i - 1) // 2) * 0.05, 0.3, 1.3), CFrame = CFrame.new(0, -500, 0), Color = if i % 2 == 0 then CLOTH else BLUE, Material = Enum.Material.Fabric }, 600))
		end
		local show: { Vector3 } = {}
		G.stand(d, 0, parts, 590, function(h, dt, t)
			local r = G.root(d)
			if not r then
				return
			end
			-- (each link follows the one before it, so running really does stretch them out)
			for s = 0, 1 do
				local prev = (r.CFrame * CFrame.new(if s == 0 then -0.6 else 0.6, 1.2, 0.6)).Position
				for i = 1, n do
					local key = s * n + i
					local want = prev - r.CFrame.LookVector * 0.4 + V(0, math.sin(t * 7 + i + s * 2) * 0.16 - 0.1, 0)
					local at = (show[key] or want):Lerp(want, math.min(1, dt * 9))
					local off = at - prev
					if off.Magnitude > 1.2 then
						at = prev + off.Unit * 1.2
					end
					show[key] = at
					if (at - prev).Magnitude > 0.05 then
						G.put(h.parts[(i - 1) * 2 + s + 1], CFrame.lookAt((at + prev) / 2, at))
					end
					prev = at
				end
			end
		end)
	end
	local moves: any = {
		blade = function(d, I)
			local P = G.look(I)
			blade(P, I.at, I.to, 6)
			X.wave(P, I.at, I.dir, (I.to - I.at).Magnitude, 4, { t0 = 0.03 * (d.k or 1) })
		end,
		walk = function(_d, I)
			local P = G.look(I)
			-- (steps of air on the way)
			for i = 1, 4 do
				X.ring(P, I.at:Lerp(I.to, i / 5) + V(0, math.sin(i / 5 * math.pi) * 7, 0), 2.6, { t0 = i * 0.03 })
			end
			X.blow(P, I.to, 4, { R = I.radius, t0 = 0.12 })
		end,
		spiral = function(d, I, T)
			local left = d.left or 7
			local parts = {}
			local n = if G.few(d) then 8 else 18
			for i = 1, n do
				table.insert(parts, G.solid({ As = "rodZ", Size = V(0.2, 0.2, if i % 3 == 0 then 1.8 else 3.4), CFrame = CFrame.new(0, -500, 0), Color = if i % 3 == 0 then QUILL else CLOTH, Transparency = 0.25 }, left + 1))
			end
			T.stand(d, "spiral", parts, left, function(h, _dt, t)
				local r = G.root(d)
				if r then
					local g = r.Position - V(0, 2.6, 0)
					for i, p in h.parts do
						local u = i / n
						local rr = I.radius * (0.35 + 0.6 * u) * math.min(1, t * 3)
						local a = u * math.pi * 5 + t * (6 - 2.5 * u)
						local at = g + V(math.cos(a) * rr, u * 9, math.sin(a) * rr)
						G.put(p, CFrame.lookAt(at, at + V(-math.sin(a), 0.12, math.cos(a))))
					end
				end
			end)
			X.blow(G.look(I), I.at, 3, { R = I.radius })
		end,
		bonds = function(d, I, T)
			local left = d.left or 6
			local rope = {}
			for _ = 1, 3 do
				table.insert(rope, G.solid({ As = "rodZ", Size = V(0.18, 0.18, 1), CFrame = CFrame.new(0, -500, 0), Color = CLOTH, Material = Enum.Material.Fabric }, left + 1))
			end
			-- (three ropes from your hand to it, for as long as you hold on)
			T.stand(d, "rope", rope, left, function(h, _dt, t)
				local r = G.root(d)
				if r then
					local from = r.Position + r.CFrame.LookVector + V(0, 0.4, 0)
					for i, p in h.parts do
						local to = I.at + V(0, i * 1.3 - 1.8 + math.sin(t * 9 + i) * 0.15, 0)
						G.size(p, V(0.18, 0.18, math.max(0.2, (to - from).Magnitude)))
						G.put(p, CFrame.lookAt((from + to) / 2, to))
					end
				end
			end)
			X.blow(G.look(I), I.at, 2)
			X.ring(G.look(I), I.at, 5)
		end,
		tight = function(d, I)
			local P = G.look(I)
			X.ring(P, I.at + V(0, (d.k or 1) % 3 - 1, 0), 6 - (d.k or 1) * 0.5)
			X.sparks(P, I.at, 3 + (d.k or 1) * 0.5)
		end,
		tailwind = function(_d, I)
			local P = G.look(I)
			X.wave(P, I.at - I.dir * 8, I.dir, 26, 12)
			X.blow(P, I.at, 3, { R = 11 })
		end,
	}
	local crown: any = {
		up = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 1.8
			X.dim(P, 0.4, time)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
			X.gather(P, I.at + V(0, 36, 0), time, { R = 55, big = 1.8 })
			for i = 1, math.floor(10 * P.q) + 2 do
				local a = i * 2.399
				local p = I.at + V(math.cos(a), 0, math.sin(a)) * I.radius * math.sqrt(i / 12)
				X.line(P, p, p + V(0, 44, 0), 0.3, 0.05, 0.6, { t0 = i / 12 * time * 0.7 })
			end
		end,
		down = function(_d, I)
			-- (one column of air, and the blades it throws out along the street)
			local P = G.look(I)
			X.shafts(P, I.at, 22)
			local n = if P.low then 6 else 12
			for i = 1, n do
				local a = i / n * math.pi * 2
				local dir = V(math.cos(a), 0, math.sin(a))
				blade(P, I.at + dir * 8, I.at + dir * I.radius, 7, { t0 = 0.08 })
			end
			X.blow(P, I.at, 6)
		end,
	}
	-- (two folded wings of long white quills, swept back: thin from the front, long from the side)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		for _, s in { -1, 1 } do
			for i = 1, 3 + tier do
				local h = 2.4 + i * 0.52
				local cf = CFrame.new(s * (0.4 + i * 0.1), 1.35, 0.72) * CFrame.Angles(math.rad(64 + i * 6), 0, -s * math.rad(12 + i * 7))
				D.leaf(V(0.74, h, 0.1), cf * CFrame.new(0, h * 0.45, 0), if i % 3 == 0 then BLUE elseif i % 2 == 0 then CLOTH else QUILL, if i % 3 == 0 then CLOTH else BLUE:Lerp(CLOTH, 0.6), Enum.Material.Fabric)
			end
			-- (the short feathers over them, and the wing's own bone)
			for i = 1, 1 + tier do
				local cf = CFrame.new(s * (0.45 + i * 0.12), 1.4, 0.62) * CFrame.Angles(math.rad(50 + i * 8), 0, -s * math.rad(14 + i * 9))
				D.leaf(V(0.6, 1.5, 0.12), cf * CFrame.new(0, 0.7, 0), QUILL, CLOTH, Enum.Material.Fabric)
			end
			D.add("rod", V(0.28, 1.6, 0.28), CFrame.new(s * 0.75, 1.35, 0.6) * CFrame.Angles(math.rad(40), 0, -s * math.rad(40)), BLUE, Enum.Material.Fabric)
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "wind" }
end
