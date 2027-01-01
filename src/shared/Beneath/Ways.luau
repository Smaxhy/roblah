--[[
	THE WAY DOWN (docs/DUNGEON_BENEATH.md): the three stretches before the plate, as sums. The server stands its blocks
	on them (server/HunterLive/Beneath/Place), every client lays its stone over them (client/Beneath/Place). Everything is
	told from the Gate's own origin: the hall's near wall on its floor, and the walk goes along -Z.

		Ways.plan(seed) -> P
		  P.blocks    { { name, size, cf, zone, round?, floor?, look? } }   what stops you and what you stand on
		                round: a cylinder that stands (size = across, high, across); floor: the fall net counts it
		  P.plinths   { { zone, top = CFrame (a statue stands here, looking so), foot = Vector3, wakes? = k, tall } }
		                wakes: the k-th of them that steps down
		  P.air       { Vector3 }           where the stone eyes hang in the Well
		  P.pulls     { { cf, size, G, max, push?, zone, up? } }   the pull in there (client/Beneath/Gravity):
		                G: what you fall by in there, studs a second a second, up is more than 0 (the world's own is -196)
		  P.steps     { { at = Vector3, zone, lift? } }   the way, step by step: the pale lights stand on these (lift: in a
		                column that carries you up)
		  P.rooms     { { center, size, floorY, height, near } } x 3
		  P.entry, P.exit, P.doors = { cf (their foot, between the two), wide, high, box = { cf, size } }, P.plate = Vector3
]]
local Ways = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

Ways.HALL = { wide = 156, long = 360, high = 190 }
Ways.WELL = { wide = 300, from = -384, to = -700, ledge = 46, down = -186, top = 210, deep = 520, G = -78, max = 62 }
Ways.GALLERY = { wide = 196, from = -724, long = 600, high = 300, deep = 150 }
Ways.DOORS = { wide = 60, high = 90, at = 596, floor = 40 }
Ways.PLATE = Vector3.new(0, 0, -2700) -- (1,200 studs of nothing between the doors and its edge)
Ways.OPEN = { wide = 30, high = 40 } -- the ways through

-- the Well's stones: x, y, z, how far from the middle to the edge
Ways.STONES = {
	{ 22, -6, -458, 13 }, { 64, -14, -482, 12 }, { 102, -24, -516, 14 }, { 112, -35, -562, 12 }, { 90, -47, -604, 13 }, { 46, -58, -630, 12 },
	{ -2, -68, -622, 17 }, { -50, -80, -604, 12 }, { -94, -92, -574, 14 }, { -114, -105, -528, 12 }, { -96, -118, -482, 13 }, { -52, -130, -464, 12 },
	{ -10, -142, -490, 15 }, { 12, -154, -536, 12 }, { -4, -165, -580, 13 }, { 6, -176, -624, 12 },
}

local function h(i: number, j: number?): number
	local s = math.sin(i * 127.1 + (j or 0) * 311.7 + 0.137) * 43758.5453
	return s - math.floor(s)
end
Ways.h = h

function Ways.plan(seed: number?): any
	local sd = (tonumber(seed) or 0) % 1000
	local P: any = { blocks = {}, plinths = {}, air = {}, pulls = {}, steps = {}, rooms = {} }
	local function put(zone: number, name: string, size: Vector3, cf: CFrame, o: any?): any
		local b = o or {}
		b.zone, b.name, b.size, b.cf = zone, name, size, cf
		table.insert(P.blocks, b)
		return b
	end
	-- a floor with its top at y: from x0 to x1, from z0 to z1
	local function floor(zone: number, name: string, x0: number, x1: number, y: number, z0: number, z1: number, thick: number?, o: any?): any
		local t = thick or 6
		local b = o or {}
		b.floor = true
		return put(zone, name, V(math.abs(x1 - x0), t, math.abs(z1 - z0)), CF((x0 + x1) / 2, y - t / 2, (z0 + z1) / 2), b)
	end
	-- a wall across the walk at z (its face), from -w to w, y0 to y1, with a way through at height y
	local function across(zone: number, z: number, thick: number, w: number, y0: number, y1: number, way: { number }?)
		local mid = z - thick / 2
		if not way then
			put(zone, "Wall", V(w * 2, y1 - y0, thick), CF(0, (y0 + y1) / 2, mid), { look = "end" })
			return
		end
		local half, y, top = way[2] / 2, way[1], way[1] + way[3]
		for s = -1, 1, 2 do
			put(zone, "Wall", V(w - half, y1 - y0, thick), CF(s * (half + w) / 2, (y0 + y1) / 2, mid), { look = "side" })
		end
		put(zone, "Wall", V(way[2], y1 - top, thick), CF(0, (top + y1) / 2, mid), { look = "over" })
		if y - y0 > 1 then
			put(zone, "Wall", V(way[2], y - y0, thick), CF(0, (y0 + y) / 2, mid), { look = "under" })
		end
	end
	local function step(zone: number, x: number, y: number, z: number, lift: boolean?)
		table.insert(P.steps, { at = V(x, y, z), zone = zone, lift = lift })
	end
	local GO = Ways.OPEN

	-- ═════ 1. THE HALL NOBODY BUILT ═════
	local H = Ways.HALL
	local w = H.wide / 2
	floor(1, "HallFloor", -w - 4, w + 4, 0, 0, -H.long - 24, 8)
	across(1, 6, 6, w + 4, -8, H.high)
	for s = -1, 1, 2 do
		put(1, "Wall", V(6, H.high + 8, H.long), CF(s * (w + 3), H.high / 2 - 4, -H.long / 2), { look = "long" })
	end
	across(1, -H.long, 6, w + 4, -8, H.high, { 0, GO.wide, GO.high })
	-- (the short way between the hall and the Well)
	for s = -1, 1, 2 do
		put(1, "Jamb", V(5, GO.high + 4, 12), CF(s * (GO.wide / 2 + 2.5), GO.high / 2 - 2, -H.long - 12))
	end
	put(1, "Lintel", V(GO.wide + 10, 5, 12), CF(0, GO.high + 2.5, -H.long - 12))
	for k = 0, 6 do
		for s = -1, 1, 2 do
			local at = V(s * 42, 0, -46 - k * 44)
			put(1, "Pillar", V(12, H.high, 12), CF(at + V(0, H.high / 2, 0)), { round = true, look = "pillar", n = k * 2 + (if s > 0 then 1 else 0) })
			put(1, "PillarFoot", V(18, 2.4, 18), CF(at + V(0, 1.2, 0)), { round = true, look = "none" })
		end
	end
	-- twelve statues; eight of them may step down, which ones is dealt with the Gate. The first four stand far apart
	do
		local list = {}
		for k = 0, 5 do
			for s = -1, 1, 2 do
				table.insert(list, { s = s, k = k, at = V(s * 43, 0, -68 - k * 44) })
			end
		end
		local wakes: { [number]: number } = {}
		local flip = if h(sd, 1) < 0.5 then 0 else 1
		-- (k 0 to 5 down the hall, and the side)
		for n, q in { { 1, 0 }, { 2, 1 }, { 3, 0 }, { 5, 1 }, { 4, 0 }, { 1, 1 }, { 5, 0 }, { 3, 1 } } do
			wakes[q[1] * 2 + (q[2] + flip) % 2 + 1] = n
		end
		for i, q in list do
			put(1, "Plinth", V(11, 6, 11), CF(q.at + V(0, 3, 0)), { floor = true, look = "plinth", n = i })
			table.insert(P.plinths, { zone = 1, top = CF(q.at + V(0, 6, 0)) * A(0, q.s * math.pi / 2, 0) * A(0, (h(i, sd) - 0.5) * 0.2, 0), foot = q.at + V(-q.s * 9, 0, 0), wakes = wakes[i], tall = 7.5, i = i })
		end
	end
	for k = 0, 3 do
		step(1, 0, 0, -60 - k * 84)
	end
	step(1, 0, 0, -H.long - 12)
	table.insert(P.rooms, { center = V(0, 0, -H.long / 2), size = Vector2.new(H.wide, H.long), floorY = 0, height = 160, near = V(0, 0, -4) })
	P.entry, P.exit = CFrame.lookAt(V(0, 3.5, -16), V(0, 3.5, -60)), V(0, 0, -5)

	-- ═════ 2. THE WELL ═════
	local W = Ways.WELL
	w = W.wide / 2
	local z0, z1 = W.from, W.to
	floor(2, "WellLedge", -34, 34, 0, z0, z0 - W.ledge, 9, { look = "ledge" })
	across(2, z0 + 6, 6, w, -W.deep, W.top, { 0, GO.wide, GO.high })
	across(2, z1, 6, w, -W.deep, W.top, { W.down, GO.wide, GO.high })
	for s = -1, 1, 2 do
		put(2, "Wall", V(6, W.deep + W.top, z0 - z1), CF(s * (w + 3), (W.top - W.deep) / 2, (z0 + z1) / 2), { look = "well" })
	end
	for i, q in Ways.STONES do
		put(2, "Stone", V(q[4] * 2, 7, q[4] * 2), CF(q[1], q[2] - 3.5, q[3]), { round = true, floor = true, look = "stone", n = i })
		step(2, q[1], q[2], q[3])
	end
	floor(2, "WellLedge", -34, 34, W.down, z1 + W.ledge - 2, z1, 9, { look = "ledge" })
	step(2, 0, W.down, z1 + 20)
	table.insert(P.pulls, { zone = 2, cf = CF(0, (W.top - W.deep) / 2, (z0 + z1) / 2), size = V(W.wide, W.deep + W.top, z0 - z1), G = W.G, max = W.max })
	-- (the eyes hang beside the way, over the stones: 4, 9 and 13, and more for more of you)
	for _, q in { { 4, -26, 15 }, { 9, 24, 14 }, { 13, 20, 17 }, { 7, -24, 18 }, { 11, 26, 16 }, { 15, -24, 15 }, { 2, 20, 18 }, { 6, -22, 16 } } do
		local s = Ways.STONES[q[1]]
		table.insert(P.air, V(s[1] + q[2] * (if s[1] > 0 then 1 else -1) * 0.5, s[2] + q[3], s[3] + q[2] * 0.6))
	end
	table.insert(P.rooms, { center = V(0, W.down, (z0 + z1) / 2 + 2), size = Vector2.new(W.wide, z0 - z1 + 16), floorY = W.down, height = 380, near = V(0, 0, z0 - 12) })

	-- ═════ 3. THE TURNED GALLERY ═════
	local G = Ways.GALLERY
	w = G.wide / 2
	local b = W.down -- (its lowest floor)
	local function at(x: number, y: number, s: number): Vector3
		return V(x, b + y, G.from - s)
	end
	local function ledge(name: string, x0: number, x1: number, y: number, s0: number, s1: number, thick: number?, o: any?): any
		return floor(3, name, x0, x1, b + y, G.from - s0, G.from - s1, thick, o)
	end
	local function plinth(x: number, y: number, s: number, turn: number, k: number?)
		put(3, "Plinth", V(10, 5, 10), CF(at(x, y + 2.5, s)), { floor = true, look = "plinth", n = #P.plinths + 1 })
		table.insert(P.plinths, { zone = 3, top = CF(at(x, y + 5, s)) * A(0, turn, 0), foot = at(x, y, s - 9), wakes = k, tall = 7.5, i = #P.plinths + 1 })
	end
	-- (a column: where you stand on, how high it takes you, which way it sets you down)
	local function column(x: number, s: number, y0: number, y1: number, wide: number, push: Vector3, G0: number?)
		table.insert(P.pulls, { zone = 3, cf = CF(at(x, (y0 + y1) / 2, s)), size = V(wide, y1 - y0, wide), G = G0 or 52, max = if (G0 or 1) < 0 then 24 else 34, up = (G0 or 1) > 0, top = b + y1, push = push })
	end
	-- the way in and the two long walls
	floor(3, "GalleryWay", -GO.wide / 2, GO.wide / 2, b, z1, G.from, 9)
	for s = -1, 1, 2 do
		put(3, "Jamb", V(5, GO.high + 4, 12), CF(s * (GO.wide / 2 + 2.5), b + GO.high / 2 - 2, z1 - 12))
		put(3, "Wall", V(6, G.high + G.deep, G.long), CF(s * (w + 3), b + (G.high - G.deep) / 2, G.from - G.long / 2), { look = "gallery" })
	end
	put(3, "Lintel", V(GO.wide + 10, 5, 12), CF(0, b + GO.high + 2.5, z1 - 12))
	across(3, G.from + 6, 6, w, b - G.deep, b + G.high, { b, GO.wide, GO.high })

	ledge("GalleryFloor", -46, 46, 0, 0, 104, 10, { look = "ledge" })
	plinth(-34, 0, 40, -math.pi / 2, 1)
	plinth(34, 0, 62, math.pi / 2, 4)
	step(3, 0, b, G.from - 30)
	step(3, 0, b, G.from - 84, true)
	column(0, 84, -4, 62, 30, V(0, 0, -26))
	-- up: the landing under the great stair that hangs from the other hall's floor
	ledge("Landing", -50, 50, 50, 106, 150, 9, { look = "ledge" })
	plinth(-38, 50, 130, -math.pi / 2, 2)
	step(3, 20, b + 50, G.from - 130)
	-- the colonnade that stands on the side wall: you walk on its pillars
	for k = 0, 3 do
		local s = 164 + k * 22
		local y = 53 + k * 3
		ledge("WallPillar", 38, w, y, s - 6, s + 6, 12, { look = "sidepillar", n = k })
		step(3, 58, b + y, G.from - s)
	end
	ledge("Landing", 36, w, 62, 242, 282, 9, { look = "ledge" })
	step(3, 54, b + 62, G.from - 262)
	step(3, 19, b + 62, G.from - 262, true)
	column(19, 262, 50, 124, 32, V(-26, 0, 0))
	ledge("Landing", -76, 0, 112, 240, 286, 9, { look = "ledge" })
	step(3, -36, b + 112, G.from - 262)
	plinth(-66, 112, 250, -math.pi / 2, 5)
	-- steps that hang, each a little lower than the last (a hand wide apart: you walk them, nobody trips)
	for k = 0, 4 do
		ledge("HungStep", -54, -26, 109.5 - k * 2.4, 286.3 + k * 12.8, 298.8 + k * 12.8, 4, { look = "hungstep", n = k })
	end
	step(3, -40, b + 104.5, G.from - 318)
	ledge("Landing", -76, -8, 98, 350, 394, 9, { look = "ledge" })
	plinth(-66, 98, 372, -math.pi / 2, 3)
	step(3, -36, b + 98, G.from - 372)
	step(3, 9, b + 98, G.from - 372, true)
	column(9, 372, 86, 156, 32, V(26, 0, 0))
	ledge("Landing", 27, 92, 144, 350, 396, 9, { look = "ledge" })
	step(3, 60, b + 144, G.from - 374)
	-- and down again, slowly, to the doors
	local D = Ways.DOORS
	column(60, 413, D.floor - 2, 168, 34, V(0, 0, 0), -30)
	ledge("DoorsFloor", -w - 3, w + 3, D.floor, 394, G.long, 10)
	step(3, 60, b + D.floor, G.from - 413)
	step(3, 20, b + D.floor, G.from - 480)
	for k = 0, 2 do
		for s = -1, 1, 2 do
			local p = at(s * 62, D.floor, 454 + k * 44)
			put(3, "Pillar", V(14, G.high - D.floor, 14), CF(p + V(0, (G.high - D.floor) / 2, 0)), { round = true, look = "pillar", n = 20 + k * 2 + (if s > 0 then 1 else 0) })
			put(3, "PillarFoot", V(21, 2.4, 21), CF(p + V(0, 1.2, 0)), { round = true, look = "none" })
		end
	end
	plinth(-60, D.floor, 432, -math.pi / 2, 6)
	plinth(-60, D.floor, 476, -math.pi / 2, nil)
	plinth(60, D.floor, 476, math.pi / 2, nil)
	plinth(-60, D.floor, 520, -math.pi / 2, nil)
	plinth(60, D.floor, 520, math.pi / 2, 7)
	-- the wall with the doors in it
	local foot = b + D.floor
	local zd = G.from - D.at
	local frame = D.wide / 2 + 1
	for s = -1, 1, 2 do
		put(3, "Wall", V(w - frame, G.high + G.deep, 8), CF(s * (w + frame) / 2, b + (G.high - G.deep) / 2, zd - 4), { look = "doorside" })
	end
	put(3, "Wall", V(frame * 2, b + G.high - foot - D.high, 8), CF(0, (foot + D.high + b + G.high) / 2, zd - 4), { look = "doorover" })
	put(3, "Doors", V(frame * 2, D.high, 6), CF(0, foot + D.high / 2, zd - 5), { look = "doors" })
	step(3, 0, foot, zd + 22)
	P.doors = { cf = CF(0, foot, zd), wide = D.wide, high = D.high, box = { cf = CF(0, foot + 13, zd + 19), size = V(72, 34, 36) } }
	table.insert(P.rooms, { center = V(0, b, G.from - G.long / 2 + 4), size = Vector2.new(G.wide, G.long + 20), floorY = b, height = 280, near = V(0, b, G.from - 10) })

	P.plate = Ways.PLATE
	return P
end

return Ways
