--[[
	LIVING ROOTS, DRAWN (Hunter/Reign: lifebinder). Wood and leaf, petals where it gives back.
]]
local V = Vector3.new
local BARK = Color3.fromRGB(92, 70, 48)
local LEAF = Color3.fromRGB(92, 168, 84)
local YOUNG = Color3.fromRGB(150, 208, 110)
local BLOSSOM = Color3.fromRGB(255, 206, 220)

return function(G: any): any
	local X = G.X
	local solid, stand, sound = G.solid, G.stand, G.sound
	local bloom: { [string]: (any) -> () } = {}
	function bloom.roots(d)
		local at = G.K.v3(d.at)
		local y = (d.floor or at.Y - 3) + 0.05
		local r, left = d.radius or 8, d.left or 5
		local parts, rest = {}, {}
		-- (a root lies along its way and runs out to a point; a leaf the same, flat)
		local LAID = CFrame.Angles(-math.pi / 2, 0, 0)
		local function add(size: Vector3, cf: CFrame, color: Color3, up: boolean?)
			local s = if up then size else V(size.X * (if color == LEAF then 1.7 else 1.25), size.Z, size.Y * (if color == LEAF then 0.4 else 1))
			local own = if up then cf else cf * LAID
			table.insert(parts, solid({ Size = s, As = if up then "stone" elseif #parts % 2 == 0 then "blade" else "edge", CFrame = own - V(0, 5, 0), Color = color, Material = if color == BARK then Enum.Material.Wood else Enum.Material.Grass }, left + 3))
			table.insert(rest, own)
		end
		local few = G.low() or not G.me(d.player)
		if d.to then
			-- (a path: roots down both of its sides)
			local to = G.K.v3(d.to)
			local off = V(to.X - at.X, 0, to.Z - at.Z)
			local dir = if off.Magnitude > 0.5 then off.Unit else V(0, 0, -1)
			local side = V(-dir.Z, 0, dir.X)
			local n = math.clamp(math.floor(off.Magnitude / (if few then 9 else 5)), 1, 8)
			for i = 0, n do
				for _, s in { -1, 1 } do
					local p = V(at.X, y, at.Z) + dir * (off.Magnitude * i / n) + side * s * (r * 0.75)
					add(V(0.7, 0.6, 4.4), CFrame.lookAt(p, p + dir) * CFrame.Angles(0, s * 0.3, 0), if i % 3 == 2 then LEAF else BARK)
				end
			end
		else
			-- (arms of root from the middle out: how far they go is how far it reaches)
			local wide = r > 30
			local n = if wide then (if few then 10 else 18) elseif few then 6 else 9
			for i = 1, n do
				local a = i / n * math.pi * 2 + (d.n % 7)
				local dir = V(math.cos(a), 0, math.sin(a))
				local len = r * 0.55
				local mid = V(at.X, y, at.Z) + dir * (r - len / 2)
				local roll, color = CFrame.Angles(math.rad(4), 0, (i % 3 - 1) * 0.3), if i % 3 == 0 then LEAF else BARK
				local tip = V(at.X, y, at.Z) + dir * r * 0.97
				if wide then
					-- (a long root bends on its way: a thick length, then a thinner one off to one side)
					local bend = CFrame.Angles(0, if i % 2 == 0 then 0.17 else -0.17, 0):VectorToWorldSpace(dir)
					local knee = V(at.X, y, at.Z) + dir * (r - len * 0.5)
					local near, far = mid - dir * len * 0.2, knee + bend * len * 0.25
					add(V(1.5, 1.4, len * 0.6), CFrame.lookAt(near, near + dir) * roll, color)
					add(V(1.05, 1, len * 0.5), CFrame.lookAt(far, far + bend) * roll, color)
					tip = knee + bend * len * 0.46
				else
					add(V(0.7, 0.7, len), CFrame.lookAt(mid, mid + dir) * roll, color)
				end
				if i % 2 == 0 and not few then
					add(V(0.5, 1.6, 0.5), CFrame.new(tip + V(0, 0.6, 0)) * CFrame.Angles(math.rad(14) * dir.Z, 0, -math.rad(14) * dir.X), BARK, true)
				end
			end
		end
		local origin = V(at.X, 0, at.Z)
		stand(d, d.n, parts, left, function(h, _dt, t)
			local k = math.clamp(t / 0.35, 0, 1)
			k = 1 - (1 - k) * (1 - k)
			local shift = V(0, 0, 0)
			if d.follow then
				local ch = G.K.characterOf(d.player)
				local root = ch and ch:FindFirstChild("HumanoidRootPart") :: any
				if root then
					shift = V(root.Position.X, 0, root.Position.Z) - origin
				end
			elseif k >= 1 then
				h.step = nil
			end
			for i, p in h.parts do
				G.put(p, rest[i] + shift - V(0, (1 - k) * 3, 0))
			end
		end)
		if not d.follow then
			sound("earth.scrape", at, 0.3, 1.1)
		end
	end
	function bloom.gone(d)
		for _, id in d.ids or {} do
			G.gone(d, id, 0.4)
		end
	end
	function bloom.blood(d)
		local ch = G.K.characterOf(d.player)
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: any
		if root and (d.share or 0) > 0 then
			X.sparks(G.lookAt(d, root.Position, "blood", Color3.fromRGB(190, 40, 56)), root.Position, 2.4)
		end
	end
	function bloom.barkHit(d)
		local ch = G.K.characterOf(d.player)
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: any
		if root then
			X.dust(G.lookAt(d, root.Position, "earth", BARK), root.Position, if d.gone then 6 else 3)
			sound(if d.gone then "shield.bang" else "earth.crack", root.Position, 0.4, 1.1)
		end
	end

	local moves = {
		seed = function(_d, I)
			X.missile(G.look(I), I.at + V(0, 1.5, 0), I.to + V(0, 0.5, 0), 0.18, "seed", { size = 1.2 })
		end,
		sprout = function(_d, I)
			X.blow(G.look(I), I.at, 3, { R = I.radius * 0.7, spikes = "thorn" })
		end,
		road = function(_d, I)
			local P = G.look(I)
			X.smear(P, I.at, I.to)
			for i = 0, 3 do
				X.petals(P, I.at:Lerp(I.to, i / 3), 5, math.floor(7 * P.q) + 1)
			end
		end,
		grove = function(_d, I)
			local P = G.look(I)
			X.blow(P, I.at, 4, { R = I.radius * 0.7, spikes = "petal" })
			X.petals(P, I.at, I.radius, math.floor(18 * P.q))
		end,
		reap = function(_d, I)
			local P = G.look(I)
			X.gather(P, I.at + V(0, 1, 0), 0.25, { R = I.radius })
			X.blow(P, I.at, 4, { R = I.radius * 0.8, spikes = "thorn", t0 = 0.2 })
		end,
		bound = function(d, I, T)
			local pts = T.points(d)
			for i = 2, #pts do
				T.stand(d, "tie" .. i, { T.bar(pts[i - 1], pts[i], 0.35, BARK, d.left or 4, Enum.Material.Wood) }, d.left or 4)
			end
			X.blow(G.look(I), I.at, 3, { R = I.radius * 0.7, spikes = "thorn" })
		end,
		bark = function(_d, I)
			local P = G.look(I)
			X.ring(P, I.at, 7)
			X.spikes(P, I.at, 4, "thorn", { inward = true, life = 0.6 })
		end,
		burst = function(_d, I)
			X.blow(G.look(I), I.at, 4, { R = I.radius, spikes = "thorn" })
		end,
	}
	local crown = {
		city = function(d, I, T)
			local P = G.look(I)
			X.blow(P, I.at, 6, { spikes = "thorn" })
			for i, p in T.points(d) do
				if i <= 8 then
					X.spikes(P, p, 3.5, "thorn", { life = d.left or 6, rings = { { 1, 6, 1 } }, inward = true })
				end
			end
		end,
		flower = function(_d, I)
			local P = G.look(I)
			for i = 1, math.floor(12 * P.q) + 2 do
				local a = i * 2.399
				X.petals(P, I.at + V(math.cos(a), 0, math.sin(a)) * I.radius * math.sqrt(i / 14), 7, 7)
			end
			X.blow(P, I.at, 5, { R = 20, spikes = "petal", ground = false })
		end,
	}

	local function form(_ch, root, tier)
		-- (a crown of branches, and leaves down the back like a mantle)
		local out, D = G.dresser(root)
		local n = ({ 4, 6, 8 })[tier]
		for i = 1, n do
			local a = i / n * math.pi * 2
			local cf = CFrame.new(0, 2, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.72) * CFrame.Angles(math.rad(-22), 0, 0)
			local h = if i % 2 == 0 then 1.7 else 1.15
			D.leaf(V(0.34, h, 0.24), cf * CFrame.new(0, h / 2, 0), BARK, BARK:Lerp(YOUNG, 0.35), Enum.Material.Wood)
			if i % 2 == 0 then
				D.add("ball", V(0.42, 0.42, 0.42), cf * CFrame.new(0, h + 0.08, 0), BLOSSOM, Enum.Material.SmoothPlastic)
			end
		end
		-- (long leaves underneath, young ones over them, points down)
		for row = 1, 2 do
			local many = if row == 1 then tier + 3 else tier + 2
			for i = 1, many do
				local x = (i - (many + 1) / 2) * (if row == 1 then 0.66 else 0.6)
				local h = (if row == 1 then 3.7 else 2.1) - math.abs(x) * 0.5
				D.leaf(V(0.86, h, 0.14), CFrame.new(x, 1 - h / 2, 0.62 + row * 0.12) * CFrame.Angles(math.rad(11), 0, x * 0.16), if row == 1 then LEAF:Lerp(BARK, 0.3) else LEAF, if row == 1 then LEAF else YOUNG, Enum.Material.Grass, true)
			end
		end
		return out
	end
	return { world = bloom, moves = moves, crown = crown, form = form, element = "life", spikes = "petal" }
end
