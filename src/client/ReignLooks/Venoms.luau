--[[
	THE MIX, DRAWN (Hunter/ReignsMore: venom_dancer). The three venoms are told apart by shape over a
	foe's head: WILT a drooping leaf, NUMB a flat ring of beads, SCALD a drop standing on its point.
	Mixed, they run together.
]]
local V = Vector3.new
local COLOR: { [string]: Color3 } = { wilt = Color3.fromRGB(150, 206, 82), numb = Color3.fromRGB(112, 176, 206), scald = Color3.fromRGB(232, 176, 60) }
local KIND = { "wilt", "numb", "scald" }
local SKIN = Color3.fromRGB(52, 74, 48)
local BONE = Color3.fromRGB(206, 206, 170)

return function(G: any): any
	local X = G.X
	local world: any = {}
	function world.sick(d)
		local at = G.K.v3(d.at)
		local up = 4.8 + (d.size or 1) * 1.2
		local c = COLOR[d.kind] or COLOR.wilt
		local parts, rest = {}, {}
		local function add(as: string, size: Vector3, cf: CFrame)
			table.insert(parts, G.solid({ As = as, Size = size, CFrame = CFrame.new(at + V(0, up, 0)) * cf, Color = c }, (d.left or 10) + 1))
			table.insert(rest, cf)
		end
		if d.kind == "numb" then
			for i = 1, 6 do
				local a = i / 6 * math.pi * 2
				add("ball", V(0.48, 0.48, 0.48), CFrame.new(math.cos(a) * 1.1, 0, math.sin(a) * 1.1))
			end
		elseif d.kind == "scald" then
			add("ball", V(1, 1, 1), CFrame.identity)
			add("blade", V(0.46, 1.3, 0.7), CFrame.new(-0.23, 0.85, 0))
			add("edge", V(0.46, 1.3, 0.7), CFrame.new(0.23, 0.85, 0))
		else
			add("rod", V(0.2, 1.4, 0.2), CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, 0.3))
			add("blade", V(0.6, 1.4, 0.2), CFrame.new(0.55, 0.5, 0) * CFrame.Angles(0, 0, -2.2))
			add("edge", V(0.6, 1.4, 0.2), CFrame.new(-0.65, 0.3, 0) * CFrame.Angles(0, 0, 2.2))
		end
		G.stand(d, d.n, parts, d.left or 10, function(h, _dt, t)
			local base = CFrame.new(at + V(0, up + math.sin(t * 2) * 0.15, 0)) * CFrame.Angles(0, t * 1.1, 0)
			for i, p in h.parts do
				G.put(p, base * rest[i])
			end
		end)
		X.sparks(G.lookAt(d, at, "venom", c), at + V(0, 1, 0), 2.5)
	end
	function world.off(d)
		G.goneAll(d, 0.4)
	end
	function world.waste(d)
		-- (it runs off: a grey drip, nothing else)
		G.goneAll(d, 0.5)
		X.dust(G.lookAt(d, G.K.v3(d.at), "earth"), G.K.v3(d.at), 2)
	end
	function world.mix(d)
		G.goneAll(d, 0.05)
		local at = G.K.v3(d.at)
		if d.kind == "burst" then
			X.blow(G.lookAt(d, at, "venom", COLOR.scald), at, 4, { R = 12, spikes = "thorn" })
		elseif d.kind == "melt" then
			local P = G.lookAt(d, at, "venom", COLOR.scald)
			X.blow(P, at, 3, { ground = false })
			X.cool(P, at, 6, 1.4)
		else
			local P = G.lookAt(d, at, "venom", COLOR.numb)
			X.blow(P, at, 3, { ground = false })
			X.ring(P, at + V(0, 3, 0), 5)
		end
		G.sound("fire.sizzle", at, 0.6, 1.2)
	end
	local moves: any = {
		sting = function(d, I)
			local k = (d.k or 1) % 3 + 1
			X.missile(G.look(I, COLOR[KIND[k]]), I.at + V((k - 2) * 1.2, 1 + (k % 2) * 0.6, 0), I.to + V(0, 0.6, 0), 0.08, "shard", { size = 0.8 })
		end,
		waltz = function(_d, I)
			local P = G.look(I, COLOR.numb)
			local side = V(-I.dir.Z, 0, I.dir.X)
			for _, s in { -1, 1 } do
				X.tail(P, function(t: number): Vector3
					local k = math.min(1, t / 0.22)
					return I.at:Lerp(I.to, k) + side * s * math.sin(k * math.pi * 3) * 3 + V(0, 1, 0)
				end, 0.45, { w = 0.8 })
			end
		end,
		garden = function(d, I, T)
			local left = d.left or 7
			T.stand(d, "edge", T.edge(I, I.at, I.radius, left), left)
			local parts, rest = {}, {}
			local n = if G.few(d) then 5 else 10
			for i = 1, n do
				local a = i * 2.399
				local g = I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * I.radius * math.sqrt(i / n) * 0.9)
				local h = 2.4 + i % 3
				for _, row in { { V(0.3, h, 0.3), h / 2, SKIN, Enum.Material.Grass, "rod" }, { V(1.8, 0.4, 1.8), h, SKIN:Lerp(COLOR[KIND[i % 3 + 1]], 0.4), Enum.Material.Fabric, "disc" }, { V(1.1, 1.1, 1.1), h + 0.35, COLOR[KIND[i % 3 + 1]], Enum.Material.Fabric, "ball" } } :: { any } do
					local cf = CFrame.new(g + V(0, row[2], 0)) * CFrame.Angles(0.15, a, 0.1)
					table.insert(rest, cf)
					table.insert(parts, G.solid({ As = row[5], Size = row[1], CFrame = cf, Color = row[3], Material = row[4] }, left + 1))
				end
			end
			T.stand(d, "garden", parts, left, function(h, _dt, t)
				local k = math.min(1, t / 0.3)
				for i, p in h.parts do
					G.put(p, rest[i] * CFrame.new(0, -(1 - k) * 5, 0) * CFrame.Angles(math.sin(t * 1.8 + i) * 0.05, 0, 0))
				end
			end)
		end,
		open = function(d, I)
			local P = G.look(I, COLOR[d.kind])
			X.ring(P, I.at, I.radius)
			X.petals(P, I.at, I.radius, math.floor(8 * P.q) + 2)
		end,
		coils = function(d, I, T)
			local g = I.ground(I.at)
			local parts, rest = {}, {}
			for i = 1, if G.few(d) then 8 else 14 do
				local a = i * 0.9
				local r = 2.6 - i * 0.05
				local cf = CFrame.new(g + V(math.cos(a) * r, 0.5 + i * 0.42, math.sin(a) * r)) * CFrame.Angles(0, -a, 0.2)
				table.insert(rest, cf)
				table.insert(parts, G.solid({ As = "rodZ", Size = V(0.95, 0.95, 2.8), CFrame = cf, Color = if i % 3 == 0 then COLOR.wilt else SKIN }, 3))
			end
			T.stand(d, "coils", parts, 2, function(h, _dt, t)
				for i, p in h.parts do
					G.put(p, rest[i] - V(0, (1 - math.clamp((t - i * 0.015) / 0.1, 0, 1)) * 8, 0))
				end
			end)
			X.blow(G.look(I), I.at, 3, { R = 7, spikes = "thorn" })
		end,
		blood = function(_d, I)
			local P = G.look(I)
			X.gather(P, I.at + V(0, 1, 0), 0.2, { R = 7 })
			X.blow(P, I.at, 3, { R = 10, t0 = 0.18, spikes = "thorn" })
		end,
	}
	local crown: any = {
		mist = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 1.6
			X.dim(P, 0.6, time)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
			-- (low banks of mist rolling in from the edge)
			local parts = {}
			local n = if P.low then 8 else 18
			for i = 1, n do
				local bank = G.solid({ Size = V(7 + i % 4 * 2, 2, 7 + i % 4 * 2), CFrame = CFrame.new(I.at), Transparency = 1 }, time + 3)
				X.fog(P, bank, (COLOR.wilt :: Color3):Lerp(SKIN, 0.4 + (i % 3) * 0.15), 9, { thick = 0.55, rate = 6 })
				table.insert(parts, bank)
			end
			local g = I.ground(I.at)
			T.stand(d, "mist", parts, time + 1.8, function(h, _dt, t)
				local k = math.min(1, t / time)
				for i, p in h.parts do
					local r = I.radius * (1 - 0.6 * k) * (0.5 + 0.5 * (i / n))
					local a = i * 2.399 + t * 0.2
					G.put(p, CFrame.new(g + V(math.cos(a) * r, 1.4, math.sin(a) * r)))
				end
			end)
		end,
		fall = function(d, I, T)
			local P = G.look(I, COLOR[d.kind])
			X.skyRain(P, I.at, I.radius, math.floor(16 * P.q))
			for i, p in T.points(d) do
				if i <= 4 then
					X.blow(P, p, 3, { t0 = 0.1, ground = false })
				end
			end
			if d.k == 3 then
				X.blow(P, I.at, 6, { spikes = "thorn" })
			else
				X.shockwall(P, I.at, I.radius * (0.4 + (d.k or 1) * 0.2))
			end
		end,
	}
	-- (a snake's hood spread wide behind the head, and three vials on the hip)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		local n = 4 + tier * 2
		for i = 1, n do
			local k = (i - (n + 1) / 2) / (n / 2)
			local h = 3.2 - math.abs(k) * 1.2
			D.leaf(V(0.92, h, 0.2), CFrame.new(k * 1.15, 1.1, 0.78 - math.abs(k) * 0.34) * CFrame.Angles(math.rad(-8), k * -0.5, -k * 0.5) * CFrame.new(0, h * 0.42, 0), if i % 2 == 0 then SKIN else (COLOR.wilt :: Color3):Lerp(SKIN, 0.45), SKIN, Enum.Material.SmoothPlastic)
		end
		for i, kind in KIND do
			D.add("rod", V(0.38, 0.8, 0.38), CFrame.new(1.16, -0.95, -0.55 + i * 0.44), COLOR[kind], Enum.Material.Glass)
			D.add("ball", V(0.26, 0.26, 0.26), CFrame.new(1.16, -0.48, -0.55 + i * 0.44), BONE, Enum.Material.SmoothPlastic)
			-- (and one of each hangs in the hood, where its eyes would be)
			D.add("ball", V(0.44, 0.44, 0.44), CFrame.new((i - 2) * 0.62, 3.25 - math.abs(i - 2) * 0.35, 0.52), COLOR[kind], Enum.Material.Glass)
		end
		-- (its tail, down the back and round)
		for i = 1, 5 do
			D.add(if i == 5 then "stone" else "rod", V(0.62 - i * 0.07, 1, 0.62 - i * 0.07), CFrame.new(math.sin(i * 0.9) * 0.4, 0.8 - i * 0.62, 0.7 + i * 0.08) * CFrame.Angles(math.rad(8), 0, math.cos(i * 0.9) * -0.5), if i % 2 == 0 then (COLOR.wilt :: Color3):Lerp(SKIN, 0.45) else SKIN, Enum.Material.SmoothPlastic)
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "venom", spikes = "thorn" }
end
