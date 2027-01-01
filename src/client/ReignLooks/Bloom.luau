--[[
	LIVING ROOTS, DRAWN (Hunter/Reign: lifebinder). Wood and leaf, petals where it gives back.
]]
local V = Vector3.new
local BARK = Color3.fromRGB(92, 70, 48)
local DEEP = Color3.fromRGB(66, 49, 36) -- (the other side of a root, and what lies in its shadow)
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
		-- (a leaf lies along its way, flat, and runs out to a point. A root does it both ways at once, as thick as it is
		-- wide where it starts, in a rough bark without a grain: flat and of grained wood,
		-- and as long as a Monarch's are, they were boards somebody had laid out)
		local LAID = CFrame.Angles(-math.pi / 2, 0, 0)
		local function add(size: Vector3, cf: CFrame, color: Color3)
			local s = V(size.X * (if color == LEAF then 1.7 else 1.25), size.Z, size.Y * (if color == LEAF then 0.4 else 1))
			local own = cf * LAID
			if color == BARK then
				local thick, long = math.max(size.X, size.Y) * 1.4, size.Z * 1.25
				s = V(thick, long, thick * 0.9)
				-- (out of the floor: the cut end stays under it and the point comes up. Each on another of its
				-- corners, so that no two lie alike)
				local rise = math.min(0.35, 1.25 * thick / long)
				own = cf * CFrame.new(0, math.sin(rise) * long / 2 - thick * 0.5, size.Z * 0.12) * CFrame.Angles(rise, 0, 0) * LAID * CFrame.Angles(0, (#parts % 4) * math.pi / 2 + 0.5, 0)
				table.insert(parts, solid({ Size = s, As = "stone", CFrame = own - V(0, 5, 0), Color = if #parts % 3 == 1 then DEEP else BARK:Lerp(DEEP, 0.5), Material = Enum.Material.Slate }, left + 3))
				table.insert(rest, own)
				return
			end
			table.insert(parts, solid({ Size = s, As = if #parts % 2 == 0 then "blade" else "edge", CFrame = own - V(0, 5, 0), Color = color, Material = Enum.Material.Grass }, left + 3))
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
				if wide or (color == BARK and not few) then
					-- (a root bends on its way: a thick length, then a thinner one off to one side, no two as long as each
					-- other. The ends of all of them lie on the edge of it)
					local bend = CFrame.Angles(0, (if i % 2 == 0 then 1 else -1) * (if wide then 0.17 + (i % 5) * 0.05 else 0.4 + (i % 3) * 0.12), 0):VectorToWorldSpace(dir)
					local part, k = 0.5 + ((i * 5) % 7 - 3) * 0.03, if wide then 1 else 0.62
					local knee = V(at.X, y, at.Z) + dir * (r - len * part)
					local near, far = mid - dir * len * 0.2, knee + bend * len * part * 0.5
					add(V(1.5, 1.4, len * 0.6) * V(k, k, 1), CFrame.lookAt(near, near + dir) * roll, color)
					add(V(1.05, 1, len * part) * V(k, k, 1), CFrame.lookAt(far, far + bend) * roll, color)
				else
					add(V(0.7, 0.7, len), CFrame.lookAt(mid, mid + dir) * roll, color)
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
