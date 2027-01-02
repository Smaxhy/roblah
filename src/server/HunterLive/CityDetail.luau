--[[
	THE CITY UP CLOSE (BitLeveling, server): what makes five minutes' walk worth it, on top of the
	blocks server/HunterLive/Map lays.

		CityDetail.forecourt(...)   the Association's front: a paved court with its seal, a lit kiosk for
		                            every board in one row, benches, hedges and flags (the owner's
		                            screenshot: boards inside the wall and in each other)
		CityDetail.landmarks(...)   a landmark for each district that had none to steer by: Hillside's
		                            pagoda, the Harbor's lighthouse, the South Bank's clock tower
		CityDetail.shopName(...)    a shop's name for its fascia: never the same one twice in a street
		CityDetail.streets(...)     street trees along the kerbs

	Nothing stands on the walking line (3 studs in from the kerb) or in a doorway. Neon only on lamps.
]]

local CityDetail = {}

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local INK, PEARL, BRASS, STONE = C(34, 44, 60), C(228, 226, 218), C(206, 164, 92), C(168, 164, 154)
local BLUE = C(52, 104, 204)

-- a small drawing board: parts round `center`
local function kit(parent: Instance, center: Vector3)
	local count = 0
	local function put(name: string, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, material: Enum.Material?, rot: CFrame?, solid: boolean?): BasePart
		local p = Instance.new("Part")
		p.Name, p.Anchored = name, true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size = V(w, h, d)
		p.CFrame = CFrame.new(center + V(x, y, z)) * (rot or CFrame.identity)
		p.Color, p.Material = color, material or M.SmoothPlastic
		p.CanCollide, p.CanQuery, p.CanTouch = solid == true, solid == true, false
		p.CastShadow = h > 2.5 and material ~= M.Neon
		p.Parent = parent
		count += 1
		return p
	end
	local function round(name: string, x: number, y: number, z: number, wide: number, h: number, color: Color3, material: Enum.Material?, solid: boolean?): BasePart
		local p = put(name, x, y, z, h, wide, wide, color, material, A(0, 0, math.pi / 2), solid)
		;(p :: any).Shape = Enum.PartType.Cylinder
		p.CastShadow = h > 2.5
		return p
	end
	return put, round, function(): number
		return count
	end
end

-- ── the Association's front ─────────────────────────────────────────────────────
-- `face`: how far north of the block's middle the tower's front stands (a negative z); `edge`: the kerb's.
-- Hands back where each board goes, in one row along the front.
function CityDetail.forecourt(parent: Instance, center: Vector3, face: number, edge: number, night: (Light) -> (), signText: any): { [string]: Vector3 }
	local m = Instance.new("Model")
	m.Name = "Forecourt"
	m.Parent = parent
	local b, round = kit(m, center)
	local mid = (face + edge) / 2
	local deep = face - edge - 7 -- (as far as the pavement people walk on)
	-- the court: pale stone, a dark border, the seal in the middle of it
	b("CourtPaving", 0, 0.66, mid + 3.5, 88, 0.1, deep, PEARL, M.Pavement)
	for s = -1, 1, 2 do
		b("CourtBorder", s * 43.4, 0.7, mid + 3.5, 1.2, 0.08, deep, INK, M.Slate)
		b("CourtLane", s * 6.2, 0.72, mid + 3.5, 0.5, 0.06, deep, BLUE, M.SmoothPlastic)
	end
	round("SealRing", 0, 0.7, mid + 2, 15, 0.12, INK, M.Slate)
	round("SealField", 0, 0.72, mid + 2, 13.6, 0.13, BLUE, M.SmoothPlastic)
	round("SealHeart", 0, 0.74, mid + 2, 9.6, 0.14, PEARL, M.Marble)
	-- (the Association's mark: a gate, a blade through it)
	for s = -1, 1, 2 do
		b("SealMark", s * 2.3, 0.83, mid + 2.2, 0.9, 0.06, 4.6, BLUE)
	end
	b("SealMark", 0, 0.83, mid + 4.2, 5.4, 0.06, 0.9, BLUE)
	b("SealBlade", 0, 0.85, mid + 1.4, 0.7, 0.06, 6.4, BRASS, M.Metal)

	-- the kiosks: a board in each, under one long eave a side, lit from above
	local spots = {}
	local order = { { "ranks", -30 }, { "hunt", -22 }, { "missions", -14 }, { "desk", 14 }, { "bench", 22 }, { "auction", 30 } }
	local line = face - 3.2
	for s = -1, 1, 2 do
		b("KioskEave", s * 22, 8.1, line - 0.4, 25.6, 0.5, 4.4, INK, M.Metal)
		b("KioskTrim", s * 22, 7.75, line - 2.5, 25.6, 0.22, 0.24, BLUE)
		b("KioskWall", s * 22, 4, line + 1.4, 25, 7.4, 0.5, C(58, 70, 92), M.SmoothPlastic)
		b("KioskStep", s * 22, 0.86, line - 0.2, 25.6, 0.36, 4, STONE, M.Slate)
		for k = -1, 2 do
			b("KioskPost", s * 22 + (k - 0.5) * 8.4, 4.4, line - 2.2, 0.5, 7.4, 0.5, INK, M.Metal)
		end
		local lamp = b("KioskLamp", s * 22, 7.7, line - 0.6, 20, 0.16, 0.5, C(255, 232, 198), M.Neon)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = C(255, 228, 188), 20, 1.4, false
		light.Parent = lamp
		night(light)
	end
	for _, o in order do
		spots[o[1]] = center + V(o[2], 4.1, line)
	end

	-- hedges with a bench before each, facing the court; flags at the court's corners
	for s = -1, 1, 2 do
		b("HedgeBed", s * 38, 1.1, mid + 2, 5, 1, 15, STONE, M.Concrete, nil, true)
		b("Hedge", s * 38, 2.3, mid + 2, 4.2, 1.8, 14.2, C(66, 118, 70), M.LeafyGrass)
		b("CourtBench", s * 33.6, 1.7, mid + 2, 2, 0.4, 11, C(142, 100, 66), M.WoodPlanks, nil, true)
		for k = -1, 1, 2 do
			b("BenchLeg", s * 33.6, 1.1, mid + 2 + k * 4, 1.6, 0.9, 0.5, INK, M.Metal)
		end
		round("FlagPole", s * 42, 15, edge + 9.4, 0.6, 29, C(206, 210, 216), M.Metal)
		b("Flag", s * 42 - s * 3.6, 25.6, edge + 9.4, 6.6, 7, 0.2, if s < 0 then BLUE else PEARL, M.Fabric)
		b("FlagBand", s * 42 - s * 3.6, 25.6, edge + 9.24, 6.7, 1.5, 0.24, if s < 0 then PEARL else BLUE, M.Fabric)
		-- low lamps down the lane to the door
		for k = 0, 2 do
			b("LanePost", s * 8.4, 1.9, edge + 10 + k * 7, 0.7, 2.6, 0.7, INK, M.Metal)
			local bulb = b("LaneLamp", s * 8.4, 3.4, edge + 10 + k * 7, 0.8, 0.5, 0.8, C(214, 232, 255), M.Neon)
			if k == 1 then
				local light = Instance.new("PointLight")
				light.Color, light.Range, light.Brightness, light.Shadows = C(190, 214, 255), 16, 1, false
				light.Parent = bulb
				night(light)
			end
		end
	end
	local _ = signText
	return spots
end

-- ── a landmark for each district ────────────────────────────────────────────────
local function landmark(folder: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	pcall(function()
		m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)
	m.Parent = folder
	return m
end

function CityDetail.landmarks(folder: Instance, Map: any, night: (Light) -> ())
	-- HILLSIDE: a five-storeyed pagoda over the roofs, on a stone terrace in the playground's block
	do
		local at = Map.blockCenter(2, 1) + V(33, 0.6, 26)
		local b = kit(landmark(folder, "HillsidePagoda"), at)
		local red, tile, cream = C(160, 58, 46), C(52, 76, 88), C(236, 222, 192)
		b("Terrace", 0, 1, 0, 25, 2, 25, STONE, M.Slate, nil, true)
		b("TerraceStep", -13.4, 0.5, 0, 2.4, 1, 9, STONE, M.Slate, nil, true)
		for k = 0, 4 do
			local w = 16 - k * 2.2
			local y = 2 + k * 15.4
			b("PagodaWall", 0, y + 5, 0, w, 13.2, w, if k % 2 == 0 then cream else C(226, 206, 172), M.SmoothPlastic, nil, true)
			for sx = -1, 1, 2 do
				for sz = -1, 1, 2 do
					b("PagodaPost", sx * (w / 2), y + 5, sz * (w / 2), 1.1, 13.2, 1.1, red, M.Wood)
				end
			end
			for turn = 0, 1 do
				b("PagodaDoor", 0, y + 4.6, 0, w * 0.42, 7, w + 0.5, C(98, 48, 40), M.Wood, A(0, turn * math.pi / 2, 0))
				-- the eave: two broad slabs, the upper one turned up at its corners by being smaller
			end
			b("PagodaEave", 0, y + 12, 0, w + 9, 1.1, w + 9, tile, M.Slate)
			b("PagodaRidge", 0, y + 13.2, 0, w + 4.4, 1.5, w + 4.4, tile:Lerp(INK, 0.25), M.Slate)
			b("PagodaRim", 0, y + 11.3, 0, w + 9.3, 0.4, w + 9.3, BRASS, M.Metal)
			b("PagodaCord", 0, y + 10.5, 0, w + 1.6, 0.8, w + 1.6, red, M.Wood)
		end
		b("Finial", 0, 87, 0, 1, 20, 1, BRASS, M.Metal)
		for k = 0, 3 do
			b("FinialRing", 0, 84 + k * 2.6, 0, 3.4 - k * 0.6, 0.5, 3.4 - k * 0.6, BRASS, M.Metal, A(0, k * 0.4, 0))
		end
		local lamp = b("PagodaLamp", -10.4, 12.7, 0, 1.6, 1.6, 1.6, C(255, 206, 130), M.Neon)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = C(255, 196, 120), 44, 1.6, false
		light.Parent = lamp
		night(light)
		Map.marks.hillside_pagoda = at + V(0, 44, 0)
		table.insert(Map.obstacles, { pos = V(at.X, 0, at.Z), r = 15 })
	end
	-- HARBOR: a banded lighthouse on the quay
	do
		local at = Map.blockCenter(12, 10) + V(-34, 0.6, 34)
		local b, round = kit(landmark(folder, "HarborLighthouse"), at)
		round("LightBase", 0, 2.4, 0, 22, 4.8, STONE, M.Slate, true)
		for k = 0, 5 do
			round("LightTower", 0, 9.4 + k * 11, 0, 15 - k * 1.3, 11, if k % 2 == 0 then C(236, 234, 226) else C(190, 62, 50), M.Concrete, true)
		end
		round("LightGallery", 0, 70.6, 0, 14, 1.8, INK, M.Metal)
		round("LightRail", 0, 71.9, 0, 13.4, 1, C(190, 62, 50), M.Metal)
		round("LightLens", 0, 76, 0, 6, 8, C(255, 226, 160), M.Neon)
		for k = 0, 5 do
			local a = k * math.pi / 3
			b("LightMullion", math.cos(a) * 3.6, 76, math.sin(a) * 3.6, 0.5, 8.4, 0.5, INK, M.Metal)
		end
		round("LightCap", 0, 81, 0, 9.4, 2, C(190, 62, 50), M.Metal)
		b("LightSpire", 0, 85, 0, 0.7, 7, 0.7, INK, M.Metal)
		b("LightDoor", 0, 7.6, -7.4, 4.2, 6.4, 1, INK, M.Wood)
		for k = 1, 4 do
			b("LightWindow", 0, 9 + k * 11, -(7.4 - k * 0.62), 1.8, 3, 0.8, C(255, 214, 140), M.SmoothPlastic)
		end
		local lens = b("LightHeart", 0, 76, 0, 1, 1, 1, C(255, 226, 160), M.Neon)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = C(255, 226, 170), 56, 2, false
		light.Parent = lens
		night(light)
		Map.marks.harbor_lighthouse = at + V(0, 60, 0)
		table.insert(Map.obstacles, { pos = V(at.X, 0, at.Z), r = 13 })
	end
	-- THE SOUTH BANK: a brick clock tower by the school, its four faces lit at night
	do
		local at = Map.blockCenter(2, 14) + V(-38, 0.6, -36)
		local b = kit(landmark(folder, "SouthClock"), at)
		local brick = C(168, 96, 74)
		b("ClockBase", 0, 3, 0, 15, 6, 15, STONE, M.Slate, nil, true)
		b("ClockShaft", 0, 33, 0, 11, 54, 11, brick, M.Brick, nil, true)
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				b("ClockPier", sx * 5.6, 33, sz * 5.6, 1.6, 54, 1.6, PEARL, M.Concrete)
			end
		end
		for _, y in { 20, 40, 60 } do
			b("ClockCourse", 0, y, 0, 12.6, 1.2, 12.6, PEARL, M.Concrete)
		end
		b("ClockHead", 0, 68, 0, 14, 15, 14, brick:Lerp(INK, 0.15), M.Brick)
		for turn = 0, 1 do
			b("ClockFace", 0, 68, 0, 9.6, 9.6, 14.5, C(248, 240, 214), M.SmoothPlastic, A(0, turn * math.pi / 2, 0))
			b("ClockHand", 0, 69.9, 0, 0.6, 4, 14.8, INK, M.Metal, A(0, turn * math.pi / 2, 0))
			b("ClockHand", 1.2, 68, 0, 2.8, 0.6, 14.8, INK, M.Metal, A(0, turn * math.pi / 2, 0))
		end
		b("ClockEave", 0, 76.4, 0, 17, 1.8, 17, PEARL, M.Concrete)
		for k = 0, 3 do
			b("ClockRoof", 0, 79.4 + k * 4.4, 0, 14 - k * 3.6, 4.4, 14 - k * 3.6, C(62, 92, 96), M.Slate)
		end
		b("ClockSpire", 0, 98, 0, 0.8, 9, 0.8, BRASS, M.Metal)
		local lamp = b("ClockLamp", 0, 58.95, -6.05, 1.4, 1, 0.8, C(255, 214, 150), M.Neon)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = C(255, 214, 150), 40, 1.6, false
		light.Parent = lamp
		night(light)
		Map.marks.south_clock = at + V(0, 60, 0)
		table.insert(Map.obstacles, { pos = V(at.X, 0, at.Z), r = 10 })
	end
end

-- ── the shops' names (the game's own, nobody's brand) ─────────────────────────────
local NAMES: { [string]: { string } } = {
	food = { "NOODLE HALL", "RED BEAN BAKERY", "HANEUL COFFEE", "MOON DUMPLING", "THE RICE BOWL", "SEAWEED & SALT", "PEAR TREE TEA", "STREET 9 GRILL", "HONEY BUN", "BLUE PLATE" },
	shop = { "PAPER CRANE BOOKS", "TIN ROBOT TOYS", "LANE 4 RECORDS", "GREEN THUMB", "THE THREAD ROOM", "CLOCK & KEY", "SUNNY PHARMACY", "NORTH WIND COATS", "OPTIC HOUSE", "LITTLE ATLAS" },
	hunter = { "GATE SUPPLY", "FIELD MEDIC", "CRYSTAL SCALE", "ROPE & LANTERN", "STEEL SOLE BOOTS", "WARD & SHIELD", "THE WHETSTONE", "RELIC PAWN" },
	home = { "CORNER MART", "WASH & FOLD", "HILLSIDE HARDWARE", "NEIGHBOR DINER", "RIVER BIKES", "DAY CARE CENTER", "SOFT LANDING BEDS", "THE BARBER" },
}
local POOL: { [string]: { string } } = {
	downtown = { "food", "shop", "hunter" }, guild = { "hunter", "food", "hunter" }, hillside = { "home", "food" }, market = { "food", "shop", "hunter" },
	southbank = { "home", "shop", "food" }, newtown = { "home", "shop" }, harbor = { "home", "hunter" },
}
local used: { [string]: number } = {}
local around: { [string]: { Vector3 } } = {} -- (the blocks a name is used in)
function CityDetail.resetNames()
	table.clear(used)
	table.clear(around)
end
function CityDetail.shopName(district: string?, i: number, j: number, k: number): string
	local pools = POOL[district or ""] or POOL.downtown
	local list = NAMES[pools[(i + j + k) % #pools + 1]]
	-- (the least used of the list, starting somewhere of this shop's own: no two alike in one street)
	local best, bestN = list[1], math.huge
	for n = 0, #list - 1 do
		local name = list[(i * 5 + j * 3 + k + n) % #list + 1]
		local n2 = used[name] or 0
		for _, q in around[name] or {} do
			if math.abs(q.X - i) <= 1 and math.abs(q.Z - j) <= 1 then
				n2 += 100
			end
		end
		if n2 < bestN then
			best, bestN = name, n2
		end
	end
	used[best] = (used[best] or 0) + 1
	around[best] = around[best] or {}
	table.insert(around[best], Vector3.new(i, 0, j))
	return best
end

-- ── the streets ───────────────────────────────────────────────────────────────
-- Trees along the kerb of the streets people walk most, between the lamps and the crossings. `edge` studs from the block's middle to its kerb.
function CityDetail.streets(m: Instance, center: Vector3, c: any, edge: number, hash: (number, number, number?) -> number)
	local id = c.district and c.district.id or ""
	if id == "harbor" then
		return
	end
	local b = kit(m, center)
	local leaf = if id == "market" then { C(214, 132, 72), C(226, 160, 84) } elseif id == "guild" then { C(86, 142, 92), C(110, 160, 100) } elseif id == "hillside" or id == "southbank" then { C(228, 168, 186), C(92, 146, 86) } else { C(84, 146, 84), C(104, 164, 92) }
	-- what a tree must not stand before or in: the block's signs and doors, and whatever stands at the kerb
	local signs: { any }, things: { BasePart } = {}, {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			if p:FindFirstChildOfClass("SurfaceGui") or p.Name == "Door" then
				table.insert(signs, { p = p, door = p.Name == "Door" })
			elseif p.CFrame.Position.Y < 14 and math.max(p.Size.X, p.Size.Z) < 20 then
				table.insert(things, p)
			end
		end
	end
	-- (how far a place along the kerb is from all that, less than nothing: taken. `along` the kerb, `kerb` its line)
	local planted = {}
	local function free(north: boolean, along: number, kerb: number, s: number): boolean
		local at = V(center.X + (if north then along else kerb), 0, center.Z + (if north then kerb else along))
		for _, e in signs do
			local d = e.p.CFrame.Position - at
			local half = (if north then e.p.Size.X else e.p.Size.Z) / 2
			local a, off = if north then d.X else d.Z, if north then d.Z else d.X
			if off > 0 and off < 26 and math.abs(a) < half + (if e.door then 1 else 3.9 * s + off * 0.12) and half > 1 then
				return false
			end
		end
		for _, p in things do
			local d = p.CFrame.Position - at
			local crown = p.CFrame.Position.Y > 8
			if math.abs(d.X) < p.Size.X / 2 + (if crown then 3 else 1.3) and math.abs(d.Z) < p.Size.Z / 2 + (if crown then 3 else 1.3) and p.CFrame.Position.Y + p.Size.Y / 2 > 1 then
				return false
			end
		end
		for _, q in planted do
			if (q - at).Magnitude < 15 then
				return false
			end
		end
		return true
	end
	-- (each tree serves the street in front of it: a block plants its north and its west kerbs, at the free place nearest to its own)
	for k, p in { { true, -34 }, { true, 10 }, { false, 16 } } :: { any } do
		if hash(c.i * 3 + k, c.j, 21) > 0.82 then
			continue
		end
		local s = 0.9 + hash(c.i, c.j * 3 + k, 22) * 0.4
		local north, kerb = p[1], -(edge - 1.2)
		local along: number? = nil
		for step = 0, 34 do
			local x = p[2] + (if step % 2 == 0 then 1 else -1) * math.ceil(step / 2) * 2
			if math.abs(x) < edge - 8 and free(north, x, kerb, s) then
				along = x
				break
			end
		end
		if not along then
			continue
		end
		local tint = leaf[(c.i + c.j + k) % #leaf + 1]
		local x, z = if north then along else kerb, if north then kerb else along
		table.insert(planted, V(center.X + x, 0, center.Z + z))
		b("StreetTrunk", x, 0.6 + 5 * s, z, 0.9 * s, 10 * s, 0.9 * s, C(98, 74, 54), M.Wood)
		-- (the world kit draws the crown as a clump of soft blocks)
		local crown = b("StreetCrown", x, 0.6 + 12.6 * s, z, 7.4 * s, 7.4 * s, 7.4 * s, tint, M.LeafyGrass, A(0.12, k * 0.7, 0.1))
		crown:SetAttribute("WorldRole", "crown_block")
	end
end

-- the plain parts of the older pieces, given the kit's meshes by name (Hunter/WorldKit): the names of
-- CityArchitecture, CityBlocks and Map that no role was given to. { role, degrees or how to turn it }
local ROLE: { [string]: { any } } = {
	["Rolling shutter"] = { "shutter_roll", "x" }, ["Sawtooth roof"] = { "roof_saw" }, ["Clerestory"] = { "windows_office" },
	["Showroom"] = { "windows_shop", "x" }, ["Atrium windows"] = { "windows_office", "x" }, ["Ticket window"] = { "windows_shop" },
	["Arcade rib"] = { "post_arcade" }, ["ArcadeColumn"] = { "post_arcade" }, ["Truss column"] = { "post_arcade" },
	["Garden bed"] = { "planter_long", "long" }, ["Boxwood"] = { "hedge_box" }, ["GardenHedge"] = { "hedge_box" }, ["Hedge"] = { "hedge_box" },
	["Paper lantern"] = { "lantern_ball" }, ["StreetTrunk"] = { "tree_trunk" }, ["TreeTrunk"] = { "tree_trunk" }, ["Turnstile"] = { "turnstile" },
	["ShopFront"] = { "sign_fascia" }, ["Arcade"] = { "sign_fascia" }, ["ShopSign"] = { "sign_fascia" }, ["Folded awning"] = { "awning", "x" },
}
function CityDetail.roles(root: Instance): number
	local n = 0
	for _, p in root:GetDescendants() do
		local def = p:IsA("BasePart") and ROLE[p.Name]
		-- (a "sign" without words on it is something else with the same name: an arcade's columns)
		if def and def[1] == "sign_fascia" and not p:FindFirstChildOfClass("SurfaceGui") then
			def = nil
		end
		if def and p:GetAttribute("WorldRole") == nil and not p:GetAttribute("WorldCover") then
			local size = (p :: BasePart).Size
			local turn = 0
			if def[2] == "x" and size.X < size.Z then
				-- (thin along X: it looks out along X, away from the middle of the building it's on)
				local host: BasePart? = nil
				for _, s in (p.Parent :: Instance):GetChildren() do
					if s:IsA("BasePart") and s:GetAttribute("WorldHost") == true then
						host = s
						break
					end
				end
				local x = (p :: BasePart).CFrame.Position.X
				local out = if host then x - host.CFrame.Position.X else 1
				-- (a market street's fronts look into the lane between them)
				if not host then
					local cell = p.Parent and p.Parent:GetAttribute("CellX")
					out = if type(cell) == "number" then cell - x else out
				end
				turn = if out > 0 then -90 else 90
			elseif def[2] == "long" and size.X > size.Z then
				turn = 90
			elseif def[1] == "sign_fascia" then
				-- (its words say which way it looks)
				local gui = p:FindFirstChildOfClass("SurfaceGui")
				turn = if not gui then 0 elseif gui.Face == Enum.NormalId.Back then 180 elseif gui.Face == Enum.NormalId.Right then -90 elseif gui.Face == Enum.NormalId.Left then 90 else 0
			end
			p:SetAttribute("WorldRole", def[1])
			if turn ~= 0 then
				p:SetAttribute("WorldTurn", turn)
			end
			n += 1
		end
	end
	return n
end

return CityDetail
