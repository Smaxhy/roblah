--[[
	HUNGER, DRAWN (Hunter/ReignsMore: wildheart). Fur, horn and bone: three curved tears for a claw,
	and a body that hunches, with a mane and a tail, once the beast is out.
]]
local V = Vector3.new
local FUR = Color3.fromRGB(104, 72, 48)
local DARK = Color3.fromRGB(58, 42, 34)
local HORN = Color3.fromRGB(228, 212, 180)
local AMBER = Color3.fromRGB(236, 150, 70)

return function(G: any): any
	local X = G.X
	-- three tears side by side, the middle one longest
	local function claws(P: any, at: Vector3, dir: Vector3, L: number, w: number, tilt: number, o: any?)
		local side = V(-dir.Z, 0, dir.X)
		local way = (side + V(0, tilt, 0)).Unit
		local off = way:Cross(dir)
		for i = -1, 1 do
			X.cut(P, at + off * i * 1.7, way, L * (if i == 0 then 1 else 0.78), w, 0.26, { t0 = ((o and o.t0) or 0) + (i + 1) * 0.02, hue = AMBER })
		end
	end
	-- a mane, a hunched back and a tail over a body
	local function beast(root: BasePart, n: number): { BasePart }
		local out, D = G.dresser(root)
		for i = 1, n do
			local a = (i - (n + 1) / 2) * math.rad(210 / n)
			-- (two rings of it: long dark fur, and a shorter one in front with the light in its ends)
			local h = 2.3 + (i * 5 % 3) * 0.45
			D.leaf(V(1, h, 0.4), CFrame.new(0, 1.2, 0.5) * CFrame.Angles(math.rad(24), 0, -a) * CFrame.new(0, 0.6 + h / 2, 0), if i % 2 == 0 then DARK else FUR, FUR, Enum.Material.Fabric)
			if i % 2 == 1 then
				D.leaf(V(0.7, h * 0.62, 0.3), CFrame.new(0, 1.25, 0.2) * CFrame.Angles(math.rad(20), 0, -a) * CFrame.new(0, 0.7 + h * 0.3, 0), AMBER, FUR, Enum.Material.Fabric)
			end
		end
		for i = 1, 4 do
			D.add(if i == 4 then "stone" else "rod", V(0.62 - i * 0.07, 1.1, 0.62 - i * 0.07), CFrame.new(math.sin(i) * 0.25, -0.9 - i * 0.35, 0.7 + i * 0.5) * CFrame.Angles(math.rad(62 - i * 14), 0, 0), if i == 4 then AMBER else FUR, Enum.Material.Fabric)
		end
		for _, s in { -1, 1 } do
			-- (horns, forward; and hands that end in claws)
			D.add("rod", V(0.36, 1.1, 0.36), CFrame.new(s * 0.62, 2.4, -0.1) * CFrame.Angles(math.rad(-24), 0, -s * math.rad(34)), HORN, Enum.Material.SmoothPlastic)
			D.leaf(V(0.36, 1.3, 0.34), CFrame.new(s * 1.02, 3.2, -0.55) * CFrame.Angles(math.rad(-54), 0, 0), HORN, HORN:Lerp(DARK, 0.3), Enum.Material.SmoothPlastic)
			for k = 0, 2 do
				D.add(if s == 1 then "fang" else "tooth", V(0.22, 1.1, 0.2), CFrame.new(s * (1.25 + k * 0.22), -1.45, -0.4) * CFrame.Angles(math.rad(30), 0, 0), HORN, Enum.Material.SmoothPlastic)
			end
		end
		return out
	end
	local world: any = {}
	function world.pounce(d)
		local at = G.K.v3(d.at)
		local P = G.lookAt(d, at, "physical", AMBER)
		claws(P, at + V(0, 1, 0), V(0, 0, 1), 8, 1.1, 0.8)
		X.blow(P, at, 3, { R = d.radius, t0 = 0.08 })
		G.sound("beast.attack", at, 0.7, 0.95)
	end
	function world.claw(d)
		local at = G.K.v3(d.at)
		claws(G.lookAt(d, at, "physical", AMBER), at + V(0, 1, 0), V(0, 0, 1), 3.4, 0.4, if (d.player + math.floor(os.clock() * 5)) % 2 == 0 then 0.9 else -0.9)
	end
	function world.shape(d)
		if not d.on then
			G.gone(d, 0, 0.3)
			return
		end
		local r = G.root(d)
		if not r then
			return
		end
		-- (the form's own pieces are already on them)
		if r.Parent and r.Parent:FindFirstChild("ReignFormLook") then
			return
		end
		local parts = beast(r, if G.few(d) then 5 else 7)
		-- (welded to the body, kept with the other effects)
		local home = G.solid({ Size = V(0.1, 0.1, 0.1), CFrame = r.CFrame, Transparency = 1 }, 0.1).Parent
		for _, p in parts do
			p.Parent = home
			G.K.debris(p, 45)
		end
		G.stand(d, 0, parts, 40, nil)
		X.blow(G.lookAt(d, r.Position, "physical", AMBER), r.Position - V(0, 2.5, 0), 3)
		G.sound("beast.growl", r.Position, 0.8, 0.8)
	end
	local moves: any = {
		claw = function(d, I)
			claws(G.look(I, AMBER), I.at + I.dir * 6 + V(0, 1, 0), I.dir, 7 + (d.k or 1), 0.5 + (d.k or 1) * 0.12, if (d.k or 1) % 2 == 0 then 0.8 else -0.8)
		end,
		leap = function(_d, I)
			local P = G.look(I, AMBER)
			X.dust(P, I.at, 5)
			X.smear(P, I.at, I.to, { bend = V(0, 9, 0), n = 7 })
		end,
		land = function(_d, I)
			local P = G.look(I, AMBER)
			X.blow(P, I.at, 4, { R = I.radius })
			claws(P, I.at + V(0, 2, 0), I.dir, 9, 1, 0.9)
		end,
		prey = function(d, I, T)
			-- (a jaw closing round it: two rows of teeth on the ground)
			local g = I.ground(I.at)
			local parts, rest = {}, {}
			for i = 1, 8 do
				local a = i / 8 * math.pi * 2 + 0.2
				local out = V(math.cos(a), 0, math.sin(a))
				local cf = CFrame.lookAt(g + out * 3.4 + V(0, 1, 0), g + V(0, 2.6, 0)) * CFrame.Angles(math.rad(-46), 0, 0)
				table.insert(rest, cf)
				table.insert(parts, G.solid({ As = if i % 2 == 0 then "blade" else "edge", Size = V(0.95, 3, 0.6), CFrame = cf, Color = HORN, Material = Enum.Material.SmoothPlastic }, (d.left or 7) + 1))
			end
			T.stand(d, "jaw", parts, d.left or 7, function(h, _dt, t)
				local k = math.min(1, t / 0.12)
				for i, p in h.parts do
					G.put(p, rest[i] * CFrame.new(0, 0, (1 - k) * 4) * CFrame.Angles(math.rad((1 - k) * 60 + math.sin(t * 3) * 4), 0, 0))
				end
			end)
			X.blow(G.look(I, AMBER), I.at, 2)
		end,
		roar = function(_d, I)
			local P = G.look(I, AMBER)
			for i = 0, 2 do
				X.ring(P, I.at + V(0, 2 - i, 0), I.radius * (0.5 + i * 0.25), { t0 = i * 0.07 })
			end
			X.shockwall(P, I.at, I.radius)
			X.dust(P, I.at, I.radius * 0.6)
		end,
		beast = function(_d, I)
			X.blow(G.look(I, AMBER), I.at, 4, { spikes = "bone" })
		end,
	}
	local crown: any = {
		loose = function(d, I, T)
			local P = G.look(I, AMBER)
			X.dim(P, 0.5, d.left or 3.5)
			X.blow(P, I.at, 5, { spikes = "bone" })
			T.stand(d, "edge", T.edge(I, I.at, I.radius, d.left or 3.5), d.left or 3.5)
		end,
		run = function(d, I, T)
			-- (from foe to foe, faster than you can see: the streak and the tears it leaves)
			local P = G.look(I, AMBER)
			local pts = T.points(d)
			local from = I.at + V(math.cos(d.k * 2) * 14, 0, math.sin(d.k * 2) * 14)
			for i, p in pts do
				if i > (if P.low then 3 else 6) then
					break
				end
				X.smear(P, from + V(0, 1, 0), p + V(0, 1, 0), { n = 4 })
				claws(P, p + V(0, 1, 0), (p - from).Magnitude > 1 and ((p - from) * V(1, 0, 1)).Unit or V(0, 0, 1), 7, 0.9, if i % 2 == 0 then 0.8 else -0.8, { t0 = i * 0.03 })
				from = p
			end
			X.dust(P, from, 5)
		end,
		stop = function(d, I, T)
			T.drop(d.n, "edge", 0.2)
			X.blow(G.look(I, AMBER), I.at, 6, { spikes = "bone" })
		end,
	}
	local function form(_ch, root, tier)
		return beast(root, 5 + tier * 2)
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "physical", spikes = "bone" }
end
