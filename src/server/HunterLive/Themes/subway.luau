--[[
	THE ENDLESS LINE (E-C, urban): a subway line that never comes out. White tiled walls with a
	coloured stripe, a platform edge down each side with its yellow line, rails down the
	middle, square pillars with station signs nobody can read, benches, a dead carriage pulled
	up against a wall, and long fluorescent tubes that flicker.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL
	local TILE, STRIPE = rgb(100, 106, 100), rgb(40, 130, 90)
	return {
		names = { halls = { "Platform Two", "The Interchange", "The Down Tunnel", "The Last Stop" }, boss = "The Depot", ["break"] = "The Collapsed Concourse" },
		floor = { rgb(60, 60, 60), M.Concrete },
		wall = { rgb(64, 72, 70), M.CeramicTiles },
		roof = { rgb(32, 34, 36), M.Concrete },
		trim = { rgb(60, 62, 66), M.Metal },
		bands = { { 10, 2.6, STRIPE, M.SmoothPlastic } },
		light = rgb(214, 236, 255),
		bright = 2.6,
		door = "bars",
		doorColor = rgb(60, 64, 70),
		arch = "arch_steel",
		hazard = { id = "rail", name = "Live rails", shape = "line", status = "stun", color = rgb(140, 200, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				local p = b:solid(V3(6, room.H, 6), CFrame.new(at + V3(0, room.H / 2, 0)), TILE, M.CeramicTiles, { name = "Pillar", role = "pier_stone" })
				b:deco(V3(6.4, 2.2, 6.4), CFrame.new(at + V3(0, 9, 0)), STRIPE, M.SmoothPlastic, { name = "Sign" })
				return p
			end,
			cover = "barrier",
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- the platform edges: a raised strip down each wall, its yellow line
			for side = -1, 1, 2 do
				b:solid(V3(8, 1.2, room.D), room:cf(side * (room.W / 2 - 4), 0.6, room.D / 2), rgb(104, 102, 98), M.Concrete, { shadow = false, name = "Platform", role = "curb" })
				b:flat(room, side * (room.W / 2 - 8.6), room.D / 2, 0.8, room.D - 2, rgb(250, 210, 40), M.SmoothPlastic)
			end
			-- the rails down the middle, on their sleepers
			for side = -1, 1, 2 do
				b:flat(room, side * 4, room.D / 2, 0.8, room.D - 2, rgb(80, 80, 86), M.Metal)
			end
			for k = 1, math.floor(room.D / 16) do
				b:flat(room, 0, k * 16 - 6, 12, 1.4, rgb(70, 60, 52), M.Wood)
			end
			-- along the walls: benches, signs, a bin; a dead carriage in some rooms
			local carriage = room.index % 2 == 0 and room.kind ~= "boss"
			local cside = if room.index % 4 == 0 then "left" else "right"
			-- (never across a way through: the other side then, or no carriage)
			local gaps = room.gaps or {}
			if #(gaps[cside] or {}) > 0 then
				cside = if cside == "left" then "right" else "left"
				carriage = carriage and #(gaps[cside] or {}) == 0
			end
			b:sides(room, 20, function(base, i, _n, side)
				if carriage and side == cside then
					return
				end
				if i % 2 == 0 then
					b:box(base * CFrame.new(0, 1.2, 0), 8, 2, 2.6, rgb(120, 80, 50), M.Wood, 3, 0, "Bench", "bench_park")
				else
					b:deco(V3(10, 3, 0.4), base * CFrame.new(0, 13, -0.4), rgb(30, 60, 120), M.SmoothPlastic, { name = "StationSign", role = "sign_box" })
					b:deco(V3(8, 1.6, 0.3), base * CFrame.new(0, 13, -0.7), rgb(240, 240, 240), M.Neon, { name = "StationSign" })
				end
			end)
			if carriage then
				local s = if cside == "left" then -1 else 1
				b:solid(V3(9, 11, room.D * 0.6), room:cf(s * (room.W / 2 - 5), 6.7, room.D / 2), rgb(118, 126, 132), M.Metal, { name = "Carriage", role = "shipping_container", turn = 90 })
				b:deco(V3(0.4, 3.4, room.D * 0.5), room:cf(s * (room.W / 2 - 9.6), 8.5, room.D / 2), rgb(255, 240, 200), M.Neon, { transparency = 0.3, name = "CarriageWindows" })
				b:deco(V3(0.4, 1.4, room.D * 0.58), room:cf(s * (room.W / 2 - 9.6), 4.4, room.D / 2), STRIPE, M.SmoothPlastic, { name = "CarriageStripe" })
			end
			b:ends(room, 22, function(base, i)
				b:deco(V3(12, 6, 0.4), base * CFrame.new(0, 14, -0.4), if i % 2 == 0 then rgb(250, 200, 50) else rgb(200, 60, 60), M.SmoothPlastic, { name = "Poster", role = "sign_box" })
			end)
			-- litter, and puddles where the water comes through
			for _ = 1, 3 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(18, room.D - 18)), r(8, 16), rgb(60, 70, 80), M.Glass, 0.3)
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a long fluorescent tube in its housing, on two rods
			local top = room.floorY + room.H
			for s = -1, 1, 2 do
				b:deco(V3(0.3, top - at.Y, 0.3), CFrame.new(at.X + s * 5, (top + at.Y) / 2, at.Z), rgb(60, 60, 64), M.Metal, { name = "Rod" })
			end
			b:deco(V3(13, 0.8, 2), CFrame.new(at + V3(0, 0.6, 0)), rgb(70, 72, 76), M.Metal, { name = "Housing" })
			return b:deco(V3(12, 0.6, 1.2), CFrame.new(at), room.S.light, M.Neon, { name = "Tube", role = "lamp_shade" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the depot: the front of a train come to a stop in the far wall, its lamps burning
			b:solid(V3(16, 15, 8), room:cf(0, 7.5, D - 4), rgb(170, 176, 180), M.Metal, { name = "TrainFront", role = "shipping_container" })
			b:deco(V3(12, 5, 0.4), room:cf(0, 10, D - 8.2), rgb(30, 40, 56), M.Glass, { name = "TrainWindow" })
			for side = -1, 1, 2 do
				b:glow(room:at(side * 5, 4, D - 8.4), 1.6, rgb(255, 250, 220), 50, 2.2, BALL, "lamp_head")
				b:solid(V3(8, 4, 3), room:cf(side * 20, 2, D - 2), rgb(250, 210, 40), M.SmoothPlastic, { name = "Buffer", role = "barrier_jersey" })
			end
			b:deco(V3(20, 2.4, 0.4), room:cf(0, 19, D - 0.4), STRIPE, M.Neon, { name = "Destination" })
			K.bossRing(b, room)
		end,
	}
end
