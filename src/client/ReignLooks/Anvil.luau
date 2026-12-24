--[[
	THE HEAT, DRAWN (Hunter/ReignsMore: iron_breaker). A black square hammer that falls out of the air,
	and iron that goes from dark to orange. The glow is on the iron, never on the air round it.
]]
local V = Vector3.new
local IRON = Color3.fromRGB(58, 56, 62)
local STEEL = Color3.fromRGB(92, 88, 94)
local WARM = Color3.fromRGB(196, 84, 40)
local HOT = Color3.fromRGB(255, 160, 80)

return function(G: any): any
	local X = G.X
	local serial = 0
	-- a hammer: a block and its handle, coming down on `at` in `time`
	local function hammer(at: Vector3, s: number, time: number, life: number, color: Color3): ({ BasePart }, any)
		local parts = {
			G.solid({ Size = V(3.4, 2.4, 2.4) * s, CFrame = CFrame.new(0, -500, 0), Color = IRON, Material = Enum.Material.Metal }, life + 1),
			G.solid({ Size = V(3.5, 0.5, 2.5) * s, CFrame = CFrame.new(0, -500, 0), Color = color, Material = Enum.Material.Neon }, life + 1),
			G.solid({ Size = V(0.5, 0.5, 6) * s, CFrame = CFrame.new(0, -500, 0), Color = Color3.fromRGB(94, 70, 54), Material = Enum.Material.Wood }, life + 1),
		}
		return parts, function(h: any, _dt: number, t: number)
			local k = math.min(1, t / time)
			-- (an arc, the way an arm brings it down)
			local cf = CFrame.new(at + V(0, 1.2 * s, 0)) * CFrame.new(0, 0, 6 * s) * CFrame.Angles(math.rad(100 * (1 - k * k)), 0, 0) * CFrame.new(0, 0, -6 * s)
			h.parts[1].CFrame = cf
			h.parts[2].CFrame = cf * CFrame.new(0, -0.98 * s, 0)
			h.parts[3].CFrame = cf * CFrame.new(0, 0, 4 * s)
		end
	end
	local world: any = {}
	function world.hammer(d)
		local at = G.K.v3(d.at)
		serial += 1
		local s = 0.7 + (d.full or 40) / 170
		local parts, step = hammer(V(at.X, at.Y - 2.8, at.Z), s, 0.11, 0.34, if (d.full or 0) > 85 then HOT else WARM)
		G.stand(d, 700000 + serial % 4, parts, 0.34, step)
		X.blow(G.lookAt(d, at, "fire"), at, if (d.full or 0) > 60 then 3 else 2, { t0 = 0.1 })
		G.sound("shield.bang", at, 0.6, 0.7)
	end
	function world.steam(d)
		local at = G.K.v3(d.at)
		local P = G.lookAt(d, at, "wind")
		X.dust(P, at, 6 + (d.full or 0) / 14)
		X.ring(P, at, 11)
		X.cool(P, at, 6, 1.2)
		G.sound("fire.sizzle", at, 0.7, 0.8)
	end
	-- (their own iron: three plates on the back that change colour, whatever they wear)
	function world.glow(d)
		if (d.how or 0) == 0 or not G.root(d) then
			G.gone(d, 0, 0.6)
			return
		end
		local parts = {}
		for i = 1, 3 do
			table.insert(parts, G.solid({ Size = V(1.5 - i * 0.22, 0.5, 0.2), CFrame = CFrame.new(0, -500, 0), Color = if d.how == 2 then HOT else WARM, Material = Enum.Material.Neon }, 60))
		end
		G.stand(d, 0, parts, 60, function(h, _dt, t)
			local root = G.root(d)
			if root then
				for i, p in h.parts do
					p.CFrame = root.CFrame * CFrame.new(0, 1.1 - i * 0.62, 0.66)
					p.Transparency = (if d.how == 2 then 0.1 else 0.4) + math.sin(t * 6 + i) * 0.1
				end
			end
		end)
	end
	local moves: any = {
		blow = function(d, I, T)
			local at = I.ground(I.at + I.dir * 7)
			local parts, step = hammer(at, 0.8 + (d.k or 1) * 0.15, 0.1, 0.3, WARM)
			T.stand(d, "h", parts, 0.3, step)
			X.blow(G.look(I), at, 1 + (d.k or 1), { t0 = 0.09, dir = I.dir })
		end,
		ring = function(_d, I)
			local P = G.look(I)
			for i = 0, 2 do
				X.ring(P, I.at + V(0, 1, 0), I.radius * (0.55 + i * 0.22), { t0 = 0.08 + i * 0.06 })
			end
		end,
		leap = function(_d, I)
			local P = G.look(I)
			X.dust(P, I.at, 5)
			X.smear(P, I.at, I.to, { bend = V(0, 14, 0), n = 6, w = 1.4 })
		end,
		land = function(_d, I)
			X.blow(G.look(I), I.at, 4, { R = I.radius, spikes = "plate" })
		end,
		quake = function(d, I, T)
			X.blow(G.look(I), I.at, 4, { R = I.radius * 0.8 })
			if (d.full or 0) > 5 then
				-- (cracks full of heat, that go dark by themselves)
				local parts = {}
				local n = if G.few(d) then 5 else 9
				for i = 1, n do
					local a = i / n * math.pi * 2
					local len = I.radius * (0.5 + (i % 3) * 0.16)
					local g = I.ground(I.at + V(math.cos(a), 0, math.sin(a)) * len * 0.6)
					table.insert(parts, G.solid({ Size = V(len, 0.14, 0.55), CFrame = CFrame.new(g + V(0, 0.07, 0)) * CFrame.Angles(0, -a + (i % 2 - 0.5) * 0.3, 0), Color = WARM, Material = Enum.Material.Neon }, 4))
				end
				T.stand(d, "cracks", parts, 3.2, function(h, _dt, t)
					for _, p in h.parts do
						p.Color = WARM:Lerp(IRON, math.clamp(t / 3.2, 0, 1))
					end
				end)
			end
		end,
		chains = function(d, I, T)
			local P = G.look(I)
			for i, p in T.points(d) do
				for k = 1, if P.low then 2 else 3 do
					local a = k * 2.1 + i
					T.stand(d, "c" .. i .. k, { T.bar(I.ground(p + V(math.cos(a), 0, math.sin(a)) * 7), p + V(0, 1.5, 0), 0.45, if k == 2 then IRON else WARM, d.left or 5, Enum.Material.Metal) }, d.left or 5)
				end
			end
			X.blow(P, I.at, 3, { R = I.radius })
		end,
		unbending = function(_d, I)
			local P = G.look(I)
			X.plates(P, I.at, I.dir, 6, { life = 0.6 })
			X.blow(P, I.at, 3, { R = 10, spikes = "plate" })
		end,
	}
	local crown: any = {
		glow = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 2.2
			X.dim(P, 0.5, time)
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
			-- (the street as an anvil: a square plate under everyone, warming)
			local g = I.ground(I.at)
			local side = I.radius * 1.2
			local face = G.solid({ Size = V(side, 0.4, side), CFrame = CFrame.new(g + V(0, 0.05, 0)), Color = IRON, Material = Enum.Material.Metal }, time + 1.5)
			T.stand(d, "anvil", { face }, time + 0.8, function(h, _dt, t)
				h.parts[1].Color = IRON:Lerp(WARM, math.clamp(t / time, 0, 1) ^ 2)
			end)
			local parts, step = hammer(g, 11, 0.24, time + 0.9, HOT)
			T.stand(d, "hammer", parts, time + 0.6, function(h, dt, t)
				-- (it hangs up there, then it falls)
				step(h, dt, math.max(0.02, t - time + 0.24))
			end)
			X.gather(P, I.at, time, { R = 45, big = 1.8 })
		end,
		fall = function(d, I, T)
			T.drop(d.n, "edge", 0.1)
			X.blow(G.look(I), I.at, 6, { spikes = "plate" })
		end,
	}
	-- (an anvil's horn on each shoulder, square and level: as wide as a door)
	local function form(_ch, root, tier)
		local out = {}
		for _, s in { -1, 1 } do
			table.insert(out, G.piece(root, V(1.7 + tier * 0.12, 0.7, 1.5), CFrame.new(s * 1.45, 1.35, 0), IRON))
			table.insert(out, G.piece(root, V(1.1, 0.45, 1.05), CFrame.new(s * 1.35, 0.85, 0), IRON))
			table.insert(out, G.piece(root, V(0.9, 0.4, 0.6), CFrame.new(s * (2.45 + tier * 0.1), 1.45, 0) * CFrame.Angles(0, 0, s * 0.12), STEEL))
			table.insert(out, G.piece(root, V(1.3, 0.1, 0.24), CFrame.new(s * 1.45, 1.72, 0), WARM, Enum.Material.Neon))
		end
		for i = 1, tier + 1 do
			table.insert(out, G.piece(root, V(2.2 - i * 0.2, 0.5, 0.26), CFrame.new(0, -0.9 - i * 0.52, -0.62), if i % 2 == 0 then IRON else STEEL))
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "fire", spikes = "plate" }
end
