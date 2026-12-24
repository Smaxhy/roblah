--[[
	THE LONG BREATH, DRAWN (Hunter/ReignsMore: marksman). Long thin things: a shaft that stays in the
	ground, a line that crosses the whole street, and nothing at all until it lands.
]]
local V = Vector3.new
local WOOD = Color3.fromRGB(214, 226, 214)
local FLETCH = Color3.fromRGB(86, 156, 128)
local TIP = Color3.fromRGB(60, 70, 74)

return function(G: any): any
	local X = G.X
	-- an arrow standing where it landed, `s` times a real one
	local function arrow(at: Vector3, s: number, lean: CFrame, life: number): { BasePart }
		local cf = CFrame.new(at) * lean
		return {
			G.solid({ Size = V(0.24, 6, 0.24) * s, CFrame = cf * CFrame.new(0, 3 * s, 0), Color = WOOD, Material = Enum.Material.Wood }, life + 1),
			G.solid({ Size = V(1, 1.4, 0.08) * s, CFrame = cf * CFrame.new(0, 5.4 * s, 0), Color = FLETCH, Material = Enum.Material.Fabric }, life + 1),
			G.solid({ Size = V(0.08, 1.4, 1) * s, CFrame = cf * CFrame.new(0, 5.4 * s, 0), Color = FLETCH, Material = Enum.Material.Fabric }, life + 1),
			G.solid({ Size = V(0.5, 0.7, 0.5) * s, CFrame = cf * CFrame.new(0, 0.2 * s, 0), Color = TIP, Material = Enum.Material.Metal }, life + 1),
		}
	end
	local function drive(h: any, _dt: number, t: number)
		-- (down out of the sky and quivering)
		h.rest = h.rest or (function()
			local out = {}
			for i, p in h.parts do
				out[i] = p.CFrame
			end
			return out
		end)()
		local k = math.min(1, t / 0.09)
		for i, p in h.parts do
			p.CFrame = h.rest[i] * CFrame.new(0, (1 - k) * 46, 0) * CFrame.Angles(if k >= 1 then math.sin(t * 60) * 0.05 * math.max(0, 1 - t * 3) else 0, 0, 0)
		end
	end
	local serial = 0
	local world: any = {}
	function world.loosed(d)
		local at = G.K.v3(d.at)
		local P = G.lookAt(d, at, "wind")
		X.line(P, at + V(0, 2, 0), at + V(0, 40, 0), 0.4, 0.05, 0.24)
	end
	function world.falls(d)
		local at = G.K.v3(d.at)
		serial += 1
		local g = V(at.X, at.Y - 2.6, at.Z)
		G.stand(d, 900000 + serial % 6, arrow(g, 1.3, CFrame.Angles(0.16, serial, 0), 1.6), 1.6, drive)
		X.blow(G.lookAt(d, at, "wind"), at, 2, { t0 = 0.08 })
		G.sound("arrow.hit", at, 0.6, 0.9)
	end
	local moves: any = {
		arrow = function(d, I)
			local P = G.look(I)
			X.beam(P, I.at + V(0, 1, 0), I.to + V(0, 1, 0), if d.full then 1.5 else 0.7, { hold = if d.full then 0.14 else 0.08, wind = 1 })
			if d.full then
				X.ring(P, I.at + I.dir * 5, 5, { up = true })
				X.ring(P, I.at + I.dir * 14, 7, { up = true, t0 = 0.05 })
			end
		end,
		leap = function(_d, I)
			local P = G.look(I)
			X.dust(P, I.at, 6)
			X.smear(P, I.at, I.to)
		end,
		shot = function(_d, I)
			X.missile(G.look(I), I.at + V(0, 3, 0), I.to, 0.09, "arrow", { size = 1.4 })
		end,
		up = function(d, I, T)
			local P = G.look(I)
			X.line(P, I.at + V(0, 2, 0), I.at + V(0, 70, 0), 0.8, 0.1, 0.4)
			T.stand(d, "edge", T.edge(I, I.to, I.radius, d.time or 1.1), d.time or 1.1)
		end,
		down = function(d, I)
			X.skyRain(G.look(I), I.at, I.radius, math.floor(9 * G.look(I).q) + 2)
			if d.k == 2 then
				X.blow(G.look(I), I.at, 4, { R = I.radius * 0.8 })
			end
		end,
		pin = function(d, I, T)
			local g = I.ground(I.at)
			local n = if G.few(d) then 3 else 6
			for i = 1, n do
				local a = i / n * math.pi * 2
				T.stand(d, "pin" .. i, arrow(g + V(math.cos(a) * 2.4, 0, math.sin(a) * 2.4), 1, CFrame.Angles(math.sin(a) * 0.5, 0, -math.cos(a) * 0.5), d.left or 5), d.left or 5, drive)
			end
			X.blow(G.look(I), I.at, 3, { R = 8, t0 = 0.08 })
		end,
		eye = function(_d, I)
			local P = G.look(I)
			X.gather(P, I.at + V(0, 2, 0), 0.35, { R = 12 })
			X.ring(P, I.at, 10, { t0 = 0.3 })
		end,
	}
	local crown: any = {
		dark = function(d, I, T)
			local P = G.look(I)
			local time = d.time or 1.8
			X.dim(P, 0.6, time)
			X.beam(P, I.at + V(0, 2, 0), I.at + V(0, 90, 0), 1.6, { hold = 0.3 })
			T.stand(d, "edge", T.edge(I, I.at, I.radius, time), time)
			X.gather(P, I.at + V(0, 60, 0), time, { R = 40, big = 1.6 })
		end,
		fall = function(d, I, T)
			-- (one great arrow each, and they stay standing in the street)
			local P = G.look(I)
			local pts = T.points(d)
			if #pts == 0 then
				pts = { I.at + I.dir * 10 }
			end
			for i, p in pts do
				if i <= (if P.low then 5 else 10) then
					local big = if i == 1 then 4 else 2.6
					T.stand(d, "a" .. i, arrow(I.ground(p), big, CFrame.Angles(0.12 * (i % 3 - 1), i, 0.1), 2.4), 2.4, drive)
				end
				if i <= 4 then
					X.blow(P, p, 4, { t0 = 0.09 })
				end
			end
			X.blow(P, I.at, 6, { t0 = 0.09, quiet = true })
		end,
	}
	-- (a tall fan of long arrows over one shoulder and a half cape: height, and one straight line)
	local function form(_ch, root, tier)
		local out = {}
		for i = 1, 3 + tier do
			local a = math.rad(-34 + i * 9)
			local cf = CFrame.new(0.55, 0.2, 0.85) * CFrame.Angles(0, 0, a)
			table.insert(out, G.piece(root, V(0.13, 4.6, 0.13), cf * CFrame.new(0, 1.7, 0), WOOD, Enum.Material.Wood))
			table.insert(out, G.piece(root, V(0.5, 0.8, 0.07), cf * CFrame.new(0, 3.6, 0), if i % 2 == 0 then FLETCH else WOOD, Enum.Material.Fabric))
		end
		for i = 1, 3 do
			table.insert(out, G.piece(root, V(0.62, 2.8 - i * 0.4, 0.1), CFrame.new(-1.15 + i * 0.5, -0.1 + i * 0.12, 0.72) * CFrame.Angles(math.rad(12), 0, math.rad(6)), if i == 2 then FLETCH else TIP, Enum.Material.Fabric))
		end
		return out
	end
	return { world = world, moves = moves, crown = crown, form = form, element = "wind" }
end
