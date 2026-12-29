--[[
	HELD WINTER, DRAWN (Hunter/ReignsMore: rimeblade). Clear hard ice in slabs that lean in on a foe,
	whiter the more it holds; when it breaks they fly out flat. Pale, never neon.
]]
local V = Vector3.new
local ICE = Color3.fromRGB(150, 206, 238)
local PALE = Color3.fromRGB(226, 242, 250)
local DEEP = Color3.fromRGB(64, 104, 150)

return function(G: any): any
	local X = G.X
	local world: any = {}
	function world.ice(d)
		local at = G.K.v3(d.at)
		local y = d.floor or at.Y - 3
		local size = math.clamp(d.size or 1, 0.8, 4)
		local n = if G.few(d) then 4 else 7
		local parts, rest = {}, {}
		for i = 1, n do
			local a = i / n * math.pi * 2 + d.n
			local h = (3.2 + (i * 7 % 5) * 0.5) * (0.6 + size * 0.4)
			local out = V(math.cos(a), 0, math.sin(a))
			local cf = CFrame.lookAt(V(at.X, y, at.Z) + out * (1.3 + size * 0.7), V(at.X, y, at.Z)) * CFrame.Angles(math.rad(-16), 0, math.rad((i % 3 - 1) * 9)) * CFrame.new(0, h * 0.42, 0)
			table.insert(rest, cf)
			table.insert(parts, G.solid({ As = if i % 2 == 0 then "blade" else "edge", Size = V(1.3 + size * 0.45, h * 1.12, 0.6), CFrame = cf, Color = if i % 3 == 0 then PALE elseif i % 3 == 1 then ICE else DEEP, Material = Enum.Material.Glass, Transparency = 0.25 }, (d.left or 4) + 3))
		end
		G.stand(d, d.n, parts, (d.left or 4) + 6, function(h, _dt, t)
			local k = math.clamp(t / 0.16, 0, 1)
			for i, p in h.parts do
				G.put(p, rest[i] - V(0, (1 - k * k) * 4, 0))
			end
			if k >= 1 then
				h.step = nil
			end
		end)
		G.sound("frost.crackle", at, 0.35, 1.1)
	end
	function world.thaw(d)
		G.goneAll(d, 0.6)
	end
	world["break"] = function(d)
		G.goneAll(d, 0.05)
		if d.at then
			local at = G.K.v3(d.at)
			local full = d.full or 0
			X.blow(G.lookAt(d, at, "frost"), at, if full > 0.7 then 4 elseif full > 0.3 then 3 else 2, { spikes = "ice", ground = false })
			G.sound("frost.shatter", at, 0.4 + full * 0.4, 0.9)
		end
	end
	local moves: any = {
		cut = function(_d, I)
			local P = G.look(I)
			X.cut(P, I.at + I.dir * 7 + V(0, 1, 0), V(-I.dir.Z, 0.12, I.dir.X).Unit, I.radius * 0.95, 1.1, 0.34)
			X.spikes(P, I.at + I.dir * 9, 6, "ice", { t0 = 0.08, rings = { { 1, 9, 1 } } })
		end,
		road = function(d, I, T)
			local P = G.look(I)
			X.smear(P, I.at, I.to)
			-- (the road: plates of ice down the way you ran)
			local len = (I.to - I.at).Magnitude
			local n = math.clamp(math.floor(len / (if P.low then 7 else 4.5)), 1, 9)
			local parts = {}
			for i = 0, n do
				local p = I.ground(I.at + I.dir * len * i / n) + V(0, 0.08, 0)
				table.insert(parts, G.solid({ As = "disc", Size = V(6 + i % 3, 0.16, 5.4), CFrame = CFrame.lookAt(p, p + I.dir) * CFrame.Angles(0, (i % 3 - 1) * 0.22, 0), Color = if i % 2 == 0 then ICE else PALE, Material = Enum.Material.Ice, Transparency = 0.15 }, (d.left or 5) + 1))
			end
			T.stand(d, "road", parts, d.left or 5)
			X.spikes(P, I.to, 5, "ice")
		end,
		snow = function(d, I, T)
			local P = G.look(I)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, d.left or 6), d.left or 6)
			X.blow(P, I.at, 3, { R = I.radius * 0.7, spikes = "ice" })
			for k = 0, math.floor((d.left or 6) / 1.5) do
				X.skyRain(P, I.at, I.radius, math.floor(7 * P.q) + 1, { t0 = k * 1.5 })
			end
		end,
		clear = function(d, I, T)
			T.drop(d.n, "edge", 0.3)
			X.blow(G.look(I), I.at, 4, { R = I.radius, spikes = "ice" })
		end,
		coffin = function(_d, I)
			local P = G.look(I)
			X.gather(P, I.at + V(0, 2, 0), 0.2, { R = 9 })
			X.spikes(P, I.at, 5, "ice", { inward = true, life = 1.4, tall = 1.5, t0 = 0.12 })
		end,
		mantle = function(_d, I)
			local P = G.look(I)
			X.ring(P, I.at, 9)
			X.spikes(P, I.at, 7, "ice", { life = 0.7 })
		end,
	}
	local crown: any = {
		coming = function(d, I, T)
			local P = G.look(I)
			X.dim(P, 0.6, d.time or 1.2)
			X.gather(P, I.at + V(0, 3, 0), d.time or 1.2, { R = 45, big = 1.8 })
			T.stand(d, "edge", T.edge(I, I.at, I.radius, d.time or 1.2), d.time or 1.2)
		end,
		winter = function(d, I)
			-- (the white goes out along the ground, and stays)
			local P = G.look(I)
			X.shockwall(P, I.at, I.radius * 0.8)
			X.spikes(P, I.at, 26, "ice", { life = d.left or 3.5, rings = { { 0.45, 8, 0.8 }, { 1, 16, 1.2 } } })
		end,
		shatter = function(_d, I)
			X.blow(G.look(I), I.at, 6, { spikes = "ice" })
		end,
	}
	-- (long icicles over the shoulders, and a frozen scarf down the back)
	local function form(_ch, root, tier)
		local out, D = G.dresser(root)
		for i = 1, 2 + tier do
			for _, s in { -1, 1 } do
				local h = 1.5 + (2 + tier - i) * 0.5
				D.leaf(V(0.52, h, 0.4), CFrame.new(s * (0.55 + i * 0.3), 0.95, 0.45) * CFrame.Angles(math.rad(12), 0, s * -math.rad(8 + i * 13)) * CFrame.new(0, h * 0.5, 0), if i % 2 == 0 then PALE else ICE, if i % 2 == 0 then ICE else DEEP, Enum.Material.Glass)
			end
		end
		-- (the scarf: three lengths of it, frozen where they blew)
		D.add("rod", V(1.7, 0.42, 0.42), CFrame.new(0, 0.95, 0.35), PALE, Enum.Material.Ice)
		for i = 1, 3 do
			local h = 3.6 - i * 0.7
			D.leaf(V(0.66, h, 0.14), CFrame.new(-0.5 + i * 0.42, 0.9 - h / 2, 0.7 + i * 0.1) * CFrame.Angles(math.rad(16 + i * 4), 0, math.rad(i * 7 - 4)), if i % 2 == 0 then ICE else PALE, if i % 2 == 0 then PALE else ICE, Enum.Material.Ice, true)
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "frost", spikes = "ice" }
end
