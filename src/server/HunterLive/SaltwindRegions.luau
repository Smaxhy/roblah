--[[
	SALTWIND, THE OPEN GROUND (BitLeveling, server): what stands in each of the island's places. Where
	the ground is and which way the paths run is SaltwindIsland's; the mountain and its halls are
	SaltwindNest's. One function a place, each in a group of its own, so a place can be told from the
	others by its first glance and by its name in the explorer.

		Regions.build(B, ctx)      ctx = { land, sign, KINDS, inside, lagoon, paths }
		Regions.ship(B, cf, o)     a trawler of thirty-odd parts (the Marigold, the relief boats)

	Everything is parts. Only what is walked on or hidden behind is solid; nothing small casts a shadow.
]]

local Land = require(script.Parent:WaitForChild("IslandLand"))
local Props = require(script.Parent:WaitForChild("IslandProps"))
local Ground = require(script.Parent:WaitForChild("IslandGround"))
local Nest = require(script.Parent:WaitForChild("SaltwindNest"))

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local pi = math.pi
local hash = Land.hash
local comb, spire, clutch = Nest.comb, Nest.spire, Nest.clutch
local GLASS, RESIN, WAX = Nest.GLASS, Nest.RESIN, Nest.WAX
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local WOOD, DARKWOOD = C(140, 104, 74), C(84, 62, 48)
local SANDROCK, DARKROCK, CHALK = C(168, 142, 116), C(92, 86, 92), C(236, 232, 220)
local SALT = M.Salt or M.Marble

local Regions: any = {}

-- ── a trawler ───────────────────────────────────────────────────────────
-- cf: the middle of her keel, looking the way she sails (-Z). o = { hull, trim, name, sign, bare = no nets }
-- Her deck is flat and open from the wheelhouse to the bow: eighteen studs across, sixty long
function Regions.ship(B: any, cf: CFrame, o: any)
	local R = cf.Rotation
	local function put(name: string, p: Vector3, size: Vector3, col: Color3, mat: any, solid: boolean?, turn: CFrame?, more: any?): BasePart
		return B.put(name, cf:PointToWorldSpace(p), size, col, mat, solid, R * (turn or CFrame.identity), more)
	end
	local hull, trim = o.hull or C(226, 170, 62), o.trim or C(240, 238, 230)
	local low = hull:Lerp(C(120, 44, 40), 0.75)
	put("ShipKeel", V(0, 2, 2), V(15, 5, 58), low, M.Metal, true)
	put("ShipHull", V(0, 7.4, 2), V(19, 6.4, 62), hull, M.Metal, true, nil, { shadow = true })
	-- (her bow: two turned blocks, so it has an edge; her stern is square)
	put("ShipBow", V(0, 7.6, -30), V(13.4, 6.8, 13.4), hull, M.Metal, true, A(0, pi / 4, 0), { shadow = true })
	put("ShipBow", V(0, 2.4, -27), V(10, 5, 10), low, M.Metal, true, A(0, pi / 4, 0))
	put("ShipStripe", V(0, 10.2, 2), V(19.4, 1, 62.4), trim, M.SmoothPlastic)
	put("ShipDeck", V(0, 10.9, 1), V(18, 0.6, 62), C(160, 126, 92), M.WoodPlanks, true)
	put("ShipDeck", V(0, 10.9, -30), V(12, 0.6, 12), C(160, 126, 92), M.WoodPlanks, true, A(0, pi / 4, 0))
	for s = -1, 1, 2 do
		put("ShipRail", V(s * 9.2, 13.4, 3), V(0.7, 4.4, 60), trim:Lerp(BLACK, 0.08), M.Metal, true)
		put("ShipRail", V(s * 5, 13.4, -31.6), V(0.7, 4.4, 13), trim:Lerp(BLACK, 0.08), M.Metal, true, A(0, s * pi / 4, 0))
		put("ShipFender", V(s * 9.9, 7, -8), V(1.6, 4, 4), C(46, 46, 50), M.Rubber or M.Fabric)
		put("ShipFender", V(s * 9.9, 7, 14), V(1.6, 4, 4), C(46, 46, 50), M.Rubber or M.Fabric)
		put("LifeRing", V(s * 6.2, 16, 9.8), V(3.4, 3.4, 0.7), C(240, 116, 50), M.SmoothPlastic, false, A(0, 0, pi / 4))
	end
	put("ShipRail", V(0, 13.4, 32.8), V(18, 4.4, 0.7), trim:Lerp(BLACK, 0.08), M.Metal, true)
	-- the wheelhouse, two floors of it, with a band of glass all round the upper one
	put("Wheelhouse", V(0, 15.6, 17), V(13, 9, 14), C(240, 238, 230), M.Metal, true, nil, { shadow = true })
	put("Wheelhouse", V(0, 22.6, 16), V(11, 5, 11), C(240, 238, 230), M.Metal, true)
	put("BridgeGlass", V(0, 23, 16), V(11.4, 2.6, 11.4), C(60, 92, 110), M.Glass)
	put("WheelRoof", V(0, 25.6, 16), V(12.6, 0.9, 12.6), hull, M.Metal, true)
	put("ShipDoor", V(-2.4, 14.6, 9.9), V(4, 7, 0.5), hull:Lerp(BLACK, 0.25), M.Metal)
	put("ShipLight", V(3.4, 17, 9.8), V(1.6, 1.4, 0.8), C(255, 214, 140), M.Neon)
	-- (round things standing up: a cylinder's own axis is its X)
	put("Funnel", V(0, 21, 26.4), V(20, 5, 5), hull:Lerp(C(120, 44, 40), 0.7), M.Metal, false, A(0, 0, pi / 2), { shape = Enum.PartType.Cylinder })
	put("FunnelBand", V(0, 28, 26.4), V(1.6, 5.4, 5.4), trim, M.Metal, false, A(0, 0, pi / 2), { shape = Enum.PartType.Cylinder })
	put("Mast", V(0, 26, -4), V(1, 30, 1), C(70, 74, 82), M.Metal, true)
	put("Boom", V(0, 24, -14), V(0.8, 0.8, 24), C(70, 74, 82), M.Metal, false, A(0.42, 0, 0))
	put("MastLamp", V(0, 41.6, -4), V(1.6, 1.6, 1.6), C(255, 206, 120), M.Neon)
	for s = -1, 1, 2 do
		put("Stay", V(s * 4.4, 25.6, -4), V(0.3, 31, 0.3), C(60, 60, 66), M.Metal, false, A(0, 0, s * 0.29))
	end
	put("Winch", V(0, 12.4, -20), V(6, 2.6, 2.6), C(66, 74, 84), M.Metal, true, nil, { shape = Enum.PartType.Cylinder })
	if not o.bare then
		for k = 0, 2 do
			put("Net", V(-5 + k * 4.6, 12.2, 26 + (k % 2) * 2), V(5, 2.6, 4.4), ({ C(74, 128, 120), C(196, 108, 72), C(92, 116, 136) })[k + 1], M.Fabric, false, A(0.1, k, 0.1))
		end
	end
	if o.name then
		for s = -1, 1, 2 do
			local plate = put("NamePlate", V(s * 9.65, 8, -18), V(0.4, 2.6, 15), hull:Lerp(BLACK, 0.3), M.SmoothPlastic)
			if o.sign then
				pcall(o.sign, plate, if s == 1 then Enum.NormalId.Right else Enum.NormalId.Left, o.name, trim, hull:Lerp(BLACK, 0.3), Vector2.new(600, 104))
			end
		end
	end
end

function Regions.build(B: any, ctx: any)
	local land, sign, KINDS, inside = ctx.land, ctx.sign, ctx.KINDS, ctx.inside
	local function on(x: number, z: number, up: number?): Vector3
		return V(x, land.top(x, z) + (up or 0), z)
	end
	-- (how far the nearest open path's edge is)
	local function clear(x: number, z: number): number
		local d = math.huge
		for _, p in land.paths do
			if not p.cave then
				d = math.min(d, (Land.onPath(p, x, z)) - p.w / 2)
			end
		end
		return d
	end
	local function level(x: number, z: number, w: number): boolean
		local y = land.ledge(x, z)
		for i = -1, 1, 2 do
			for k = -1, 1, 2 do
				if land.ledge(x + i * w, z + k * w) ~= y then
					return false
				end
			end
		end
		return true
	end

	-- ═══ 1. THE LANDING ═══
	B.group("Harbour")
	Props.pier(B, V(60, 5, 760), V(60, 5, 908), 24)
	Props.pier(B, V(49, 5, 880), V(-16, 5, 880), 13)
	Props.pier(B, V(71, 5, 828), V(128, 5, 828), 13)
	Props.boat(B, V(-22, -1, 862), pi / 2, C(168, 72, 60))
	Props.boat(B, V(116, -1, 846), pi / 2, C(60, 110, 104))
	Props.boat(B, V(-34, -1, 912), 0.5, C(56, 92, 120))
	for k = 0, 5 do
		Props.lantern(B, V(if k % 2 == 0 then 71 else 49, 5, 772 + k * 25), C(255, 214, 140), if k % 2 == 0 then 34 else nil)
	end
	Props.crates(B, V(52, 5, 846), 0.3, 3)
	Props.crates(B, V(68, 5, 796), 1.1, 2)
	Props.crates(B, V(118, 5, 829), 0.2, 3)
	-- the quay's crane: a lattice mast, its jib out over the water
	Props.crane(B, on(126, 752), 0.95, 38, 44, C(222, 156, 52))
	-- two long sheds with their doors open, nets drying between them
	for k, p in { { 184, 716, 0.16 }, { 214, 650, 0.3 } } do
		local at = on(p[1], p[2])
		local cf = CFrame.new(at) * A(0, p[3], 0)
		local tone = if k == 1 then C(92, 132, 142) else C(176, 98, 74)
		B.put("Footing", at + V(0, 0.4, 0), V(48, 3, 26), C(128, 122, 116), M.Slate, true, A(0, p[3], 0))
		B.put("Shed", cf:PointToWorldSpace(V(0, 9, -1)), V(46, 16, 22), tone, M.WoodPlanks, true, A(0, p[3], 0), { shadow = true })
		for s = -1, 1, 2 do
			B.put("ShedRoof", cf:PointToWorldSpace(V(0, 19.4, s * 6.2)), V(50, 1.4, 15), C(96, 92, 96):Lerp(BLACK, if s == 1 then 0 else 0.12), M.CorrodedMetal, true, A(0, p[3], 0) * A(s * 0.42, 0, 0), { shadow = true })
		end
		for q = -1, 1 do
			B.put("ShedDoor", cf:PointToWorldSpace(V(q * 14, 6.6, 10.3)), V(9, 11, 0.7), if q == 0 then C(30, 32, 38) else tone:Lerp(WHITE, 0.4), M.WoodPlanks, false, A(0, p[3], 0))
		end
	end
	Props.nets(B, on(144, 694), on(180, 680), { C(74, 128, 120), C(196, 108, 72), C(92, 116, 136) })
	-- the fish market under its awnings, on the way up from the quay: nobody packed the trays
	for k, p in { { 104, 742, 0.3 }, { 98, 716, 0.2 }, { 44, 728, pi - 0.1 }, { 44, 702, pi + 0.1 }, { 102, 690, 0 } } do
		if clear(p[1], p[2]) > 3 then
			Props.stall(B, on(p[1], p[2]), p[3] + pi / 2, ({ C(206, 84, 70), C(66, 122, 150), C(226, 168, 72), C(88, 146, 108) })[(k - 1) % 4 + 1], ({ { C(236, 142, 116), C(196, 206, 214) }, { C(246, 190, 90), C(236, 142, 116), C(150, 190, 120) }, { C(196, 206, 214), C(226, 120, 100) } })[k % 3 + 1])
		end
	end
	for k, p in { { 116, 726 }, { 120, 722 }, { 36, 716 }, { 32, 744 }, { 90, 758 } } do
		Props.barrel(B, on(p[1], p[2]), ({ C(142, 96, 62), C(92, 116, 136) })[k % 2 + 1])
	end
	-- rowing boats drawn up on the sand, crab pots where the boats tie up, and a cart nobody pushed home
	Props.rowboat(B, on(-22, 772), 0.5, C(190, 78, 62), 0.1)
	Props.rowboat(B, on(-40, 764), 0.9, C(66, 122, 150), -0.08)
	Props.rowboat(B, V(78, -1, 868), 0.08, C(226, 168, 72))
	for k, p in { { 69, 858, 0.2 }, { 69.2, 853, 0.5 }, { 50.6, 812, 0.1 }, { 122, 831.4, 0.3 }, { 7, 883, 0.4 } } do
		Props.crabpot(B, V(p[1], 5, p[2]), p[3], ({ C(74, 128, 120), C(196, 108, 72), C(92, 116, 136) })[k % 3 + 1])
	end
	Props.handcart(B, on(92, 700), 0.7)
	for _, s in { -1, 1 } do
		B.put("Buoy", V(60 + s * 66, 2, 1000), V(5, 8, 5), if s == 1 then C(222, 74, 60) else C(66, 170, 110), M.Metal, false, A(0.1, 0.4, 0.08))
		B.put("BuoyLamp", V(60 + s * 66, 7.4, 1000), V(2, 3, 2), C(255, 230, 150), M.Neon)
	end
	Props.sign(B, V(60, 5, 782), 0, "SALTWIND  ·  RELIEF LANDING", sign)

	-- ═══ the upper town, and the camp in its square ═══
	B.group("Town")
	local WALLS = { C(240, 228, 202), C(226, 206, 178), C(214, 222, 216), C(236, 214, 190) }
	local ROOFS = { C(172, 88, 64), C(62, 98, 124), C(150, 74, 58), C(76, 112, 104) }
	for k, h in {
		{ -62, 552, 1.5 }, { -66, 620, 1.3 }, { -20, 668, 0.5 }, { 136, 662, -0.5 }, { 178, 594, -1.4 }, { 180, 524, -1.6 }, { 140, 452, -2.5 }, { -34, 446, 2.6 }, { 232, 566, -1.3 },
		{ 228, 476, -2 }, { 112, 386, -2.7 }, { -24, 372, 2.4 }, { 128, 726, -0.3 }, { 250, 420, -2.2 }, { -122, 548, 1.5 }, { 4, 718, 0.4 },
	} do
		local x, z = h[1], h[2]
		if land.isLand(x, z) and clear(x, z) > 15 then
			Props.house(B, on(x, z), h[3], { w = 26 + (k % 3) * 4, d = 20, h = 13 + (k % 4) * 3, wall = WALLS[k % 4 + 1], roof = ROOFS[(k * 3) % 4 + 1], broken = k % 5 == 2, boarded = k % 3 ~= 0, chimney = k % 2 == 0, lit = k % 7 == 3 })
		end
	end
	-- the chapel: its bell hangs in the open, over the whole town
	do
		local at = on(-100, 384)
		local cf = CFrame.new(at) * A(0, -0.59, 0)
		local rot = A(0, -0.59, 0)
		local stone, slate = C(244, 238, 222), C(66, 96, 116)
		Props.house(B, at, -0.59, { w = 46, d = 28, h = 20, wall = stone, roof = slate, boarded = true })
		for s = -1, 1, 2 do
			for q = -1, 1 do
				B.put("Buttress", cf:PointToWorldSpace(V(q * 15, 7, s * 15.4)), V(3.4, 15, 4), stone:Lerp(BLACK, 0.1), M.Limestone, true, rot * A(s * -0.12, 0, 0))
			end
		end
		B.put("RoseWindow", cf:PointToWorldSpace(V(23.3, 14, 0)), V(0.6, 7, 7), C(120, 196, 206), M.Neon, false, rot * A(pi / 4, 0, 0))
		B.put("BellTower", cf:PointToWorldSpace(V(-29, 21, 0)), V(15, 42, 15), stone:Lerp(C(214, 200, 176), 0.4), M.Limestone, true, rot, { shadow = true })
		B.put("TowerBand", cf:PointToWorldSpace(V(-29, 41.4, 0)), V(17, 2, 17), slate, M.Slate, true, rot)
		for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			B.put("BelfryPost", cf:PointToWorldSpace(V(-29 + s[1] * 6, 48, s[2] * 6)), V(2.4, 12, 2.4), stone, M.Limestone, false, rot)
		end
		B.put("BelfryBeam", cf:PointToWorldSpace(V(-29, 53.4, 0)), V(12, 1.4, 1.6), DARKWOOD, M.Wood, false, rot)
		B.drum("Bell", cf:PointToWorldSpace(V(-29, 49.6, 0)), 7, 6.4, C(206, 156, 72), M.Metal, false, { role = "bell_great" })
		B.put("Spire", cf:PointToWorldSpace(V(-29, 55, 0)), V(17, 2.4, 17), slate, M.Slate, false, rot)
		B.put("Spire", cf:PointToWorldSpace(V(-29, 60.4, 0)), V(11, 9, 11), slate, M.Slate, false, rot * A(0, pi / 4, 0), { shadow = true })
		B.put("Spire", cf:PointToWorldSpace(V(-29, 68.6, 0)), V(5.4, 9, 5.4), slate:Lerp(BLACK, 0.12), M.Slate, false, rot)
		B.put("Finial", cf:PointToWorldSpace(V(-29, 75, 0)), V(0.9, 5, 0.9), C(222, 174, 88), M.Metal, false, rot)
	end
	for k = 0, 13 do
		local a = k / 14 * pi * 2 + 0.2
		local x, z = 60 + math.cos(a) * 78, 560 + math.sin(a) * 74
		if clear(x, z) > 5 and k % 4 ~= 0 then
			Props.barricade(B, on(x, z), -a - pi / 2, 16)
		end
	end
	Props.tent(B, on(98, 590), -0.7, C(236, 240, 236), true)
	Props.tent(B, on(26, 606), 0.5, C(96, 124, 112))
	Props.tent(B, on(8, 556), 1.3, C(96, 124, 112))
	Props.tent(B, on(110, 540), -1.7, C(96, 124, 112))
	Props.crates(B, on(36, 524), 0.6, 3)
	Props.crates(B, on(96, 512), -0.4, 3)
	Props.crates(B, on(122, 566), 0.9, 2)
	for k, p in { { 48, 600 }, { 74, 598 } } do
		B.put("FireBasket", on(p[1], p[2], 2.2), V(4.4, 4.6, 4.6), C(50, 46, 44), M.Metal, false, A(0, 0, pi / 2), { shape = Enum.PartType.Cylinder, role = "fire_basket" })
	end
	B.put("WeaponRack", on(112, 574, 2.6), V(9, 5, 2), WOOD, M.Wood, true, A(0, 1.2, 0), { role = "weapon_rack" })
	B.put("WeaponRack", on(16, 540, 2.6), V(9, 5, 2), WOOD, M.Wood, true, A(0, -0.4, 0), { role = "weapon_rack" })
	Props.flag(B, on(84, 604), 22, -0.4, C(206, 84, 70))
	Props.flag(B, on(40, 618), 22, 0.5, C(66, 122, 150))
	for k, p in { { 100, 616, 0.2 }, { 22, 632, -0.5 }, { -18, 580, 1.2 }, { 132, 600, 1.7 } } do
		if clear(p[1], p[2]) > 4 then
			B.put("LogPile", on(p[1], p[2], 1.4), V(11, 3, 4), C(150, 112, 78), M.Wood, true, A(0, p[3], 0), { role = "stick_bundle", shadow = k == 1 })
		end
	end
	Props.lantern(B, on(30, 572), C(255, 214, 140), 46)
	Props.lantern(B, on(86, 556), C(255, 214, 140), 46)
	-- the radio van's mast and the map table under its awning
	do
		local at = on(20, 582)
		B.put("RadioVan", at + V(-14, 5, 4), V(9, 8, 18), C(92, 116, 104), M.Metal, true, A(0, 0.3, 0), { shadow = true })
		for k = 0, 3 do
			B.put("VanWheel", (CFrame.new(at + V(-14, 1.4, 4)) * A(0, 0.3, 0)):PointToWorldSpace(V((k % 2) * 8 - 4, 0, math.floor(k / 2) * 11 - 5.5)), V(1.6, 2.9, 2.9), C(38, 38, 44), M.Rubber or M.Fabric, false, A(0, 0.3, 0))
		end
		B.put("VanGlass", at + V(-16, 6.6, -4.2), V(7.6, 3, 2.6), C(60, 92, 110), M.Glass, false, A(0, 0.3, 0))
		B.put("VanMast", at + V(-14, 18, 8), V(0.7, 24, 0.7), C(70, 74, 82), M.Metal)
		B.put("VanDish", at + V(-14, 27, 7), V(5, 5, 0.8), C(226, 226, 220), M.Metal, false, A(-0.6, 0.5, 0))
		B.put("MapTable", at + V(0, 3, -4), V(9, 0.6, 5.4), WOOD, M.WoodPlanks, true, A(0, 0.2, 0))
		B.put("TableLeg", at + V(0, 1.4, -4), V(7, 2.8, 0.7), DARKWOOD, M.Wood, false, A(0, 0.2, 0))
		B.put("Map", at + V(0, 3.36, -4), V(7.4, 0.1, 4.4), C(226, 214, 180), M.Fabric, false, A(0, 0.2, 0))
	end
	B.drum("Well", on(76, 496, 1.6), 10, 3.6, C(150, 144, 136), M.Slate, true)
	local line = on(196, 634)
	for e = -1, 1, 2 do
		B.put("WashPost", line + V(e * 14, 4.6, 0), V(0.7, 9.4, 0.7), C(96, 72, 54), M.Wood)
	end
	B.put("WashLine", line + V(0, 8.6, 0), V(28.4, 0.25, 0.25), C(214, 204, 180), M.Fabric)
	for k = 0, 4 do
		B.put("Washing", line + V(k * 5 - 10, 6.4, 0), V(3.4, 4.4, 0.3), ({ C(238, 236, 226), C(196, 92, 84), C(96, 134, 176) })[k % 3 + 1], M.Fabric, false, A(0.1, 0.2, 0.04 * (k - 2)))
	end
	Props.sign(B, on(80, 452), 0.1, "GLASS GATE  ↑     GLASSWOOD, CAPE  →", sign)
	Props.sign(B, on(-20, 530), 1.4, "←  SALT FLATS AND THE CLIFFS", sign)
	-- the quay: a wall of cut stone over the lagoon, bollards on it, steps down to where the street was
	for k = 0, 9 do
		local z = 500 + k * 26
		local x = -154 + math.sin(k * 0.7) * 5
		if clear(x, z) > 4 and land.isLand(x, z) then
			B.put("QuayStone", on(x, z, 0.8), V(8, 2.6, 25), C(150, 144, 136):Lerp(BLACK, hash(k, 4) * 0.12), M.Limestone, true, A(0, 0.05 * math.sin(k), 0))
			if k % 2 == 0 then
				B.put("Bollard", on(x - 1, z, 3.2), V(2.4, 3.4, 2.4), C(52, 54, 60), M.Metal, true)
				B.put("BollardCap", on(x - 1, z, 5), V(3.2, 0.8, 3.2), C(66, 68, 76), M.Metal, false, A(0, 0.6, 0))
			end
		end
	end

	-- ═══ 2. THE DROWNED TOWN ═══
	-- (it stands on the lagoon's floor: ground at -14, water at -0.5, so only roofs and the tower show)
	B.group("Drowned")
	local FADED = { C(150, 168, 164), C(174, 170, 150), C(134, 156, 162), C(168, 150, 140) }
	local SLATES = { C(92, 116, 120), C(118, 92, 86), C(84, 108, 98) }
	for k, h in {
		{ -312, 590, 0.15 }, { -366, 566, 0.1 }, { -512, 548, -0.05 }, { -578, 566, -0.1 }, { -640, 588, -0.2 }, { -304, 712, 2.95 }, { -362, 746, 3.05 }, { -580, 752, 3.25 }, { -642, 722, 3.4 },
		{ -540, 514, 0.02 }, { -400, 792, 3.1 },
	} do
		local at = V(h[1], land.ledge(h[1], h[2]), h[2])
		local w, d, tall = 28 + (k % 3) * 4, 22, 14 + (k % 3) * 2.4 + (if at.Y > -10 then -6 else 0)
		Props.house(B, at, h[3], { w = w, d = d, h = tall, wall = FADED[k % 4 + 1], roof = SLATES[k % 3 + 1], broken = k % 3 == 1, door = C(70, 82, 78) })
		local cf = CFrame.new(at) * A(0, h[3], 0)
		for q = -1, 1, 2 do
			-- (weed hanging from the eaves, silt against the door)
			B.put("Weed", cf:PointToWorldSpace(V(q * w * 0.33, tall - 2.4, d / 2 + 1.2)), V(6 + (k % 2) * 3, 7, 0.8), C(74, 112, 74), M.LeafyGrass, false, A(0, h[3], 0.05 * q))
		end
		B.put("Silt", cf:PointToWorldSpace(V(3, 0.9, d / 2 + 3.6)), V(w * 0.7, 2.6, 7), C(136, 130, 106), M.Ground, false, A(0, h[3], 0) * A(0.14, 0, 0.03))
	end
	-- the harbour church: its clock stopped when the water came; the tower stands forty studs out of it
	do
		local at = V(-470, land.ledge(-470, 790), 790)
		local stone, slate = C(178, 184, 176), C(78, 104, 112)
		Props.house(B, at + V(20, 0, 0), pi, { w = 48, d = 26, h = 19, wall = stone, roof = slate, broken = true })
		local t = at + V(-16, 0, 2)
		B.put("BellTower", t + V(0, 28, 0), V(17, 58, 17), stone, M.Limestone, true, nil, { shadow = true })
		B.put("TideMark", t + V(0, 13, 0), V(17.4, 3, 17.4), C(92, 120, 88), M.LeafyGrass)
		for k = 0, 1 do
			B.put("TowerBand", t + V(0, 38 + k * 19, 0), V(19, 1.8, 19), stone:Lerp(BLACK, 0.18), M.Limestone, true)
		end
		for _, s in { { 0, -1 }, { 0, 1 }, { 1, 0 }, { -1, 0 } } do
			local side = V(s[1], 0, s[2])
			B.put("ClockFace", t + V(0, 48, 0) + side * 8.6, V(if s[1] == 0 then 9 else 0.6, 9, if s[1] == 0 then 0.6 else 9), C(236, 232, 214), M.SmoothPlastic, false, if s[1] == 0 then A(0, 0, pi / 4) else A(pi / 4, 0, 0))
			B.put("ClockHand", t + V(0, 49.4, 0) + side * 9, V(0.8, 5, 0.8), C(40, 44, 50), M.Metal, false, A(0.4 * s[1], 0, 0.4 * s[2]))
		end
		B.put("Spire", t + V(0, 60, 0), V(19, 5, 19), slate, M.Slate, true)
		B.put("Spire", t + V(0, 66.4, 0), V(12, 10, 12), slate, M.Slate, false, A(0, pi / 4, 0), { shadow = true })
		B.put("Spire", t + V(0, 75.4, 0), V(6, 10, 6), slate:Lerp(BLACK, 0.12), M.Slate)
	end
	-- its square: a compass laid in the stones, lamps that lean, a tram nobody drove home
	for k = 0, 7 do
		local a = k / 8 * pi * 2
		B.put("Compass", V(-470 + math.cos(a) * 17, -13.86 + (k % 2) * 0.03, 664 + math.sin(a) * 17), V(if k % 2 == 0 then 30 else 20, 0.3, 5), if k % 2 == 0 then C(188, 180, 154) else C(96, 128, 132), M.Marble, false, A(0, -a, 0))
	end
	for k = 0, 9 do
		local x = -292 - k * 38
		local z = 652 + (if k % 2 == 0 then 24 else -26) + math.sin(k) * 4
		if math.abs(x + 470) > 74 then
			local lean = (hash(k, 6) - 0.5) * 0.36
			local foot = V(x, land.ledge(x, z), z)
			B.put("LanternPost", foot + V(0, 7, 0), V(1, 16, 1), C(60, 82, 80), M.CorrodedMetal, false, A(0, 0, lean))
			B.put("StreetLamp", foot + V(-lean * 15.6, 15.2, 0), V(3, 2.6, 3), C(150, 190, 178), M.Glass, false, A(0, 0, lean))
		end
	end
	do
		local cf = CFrame.new(-346, -10.4, 688) * A(0.03, 0.5, 0.16)
		B.put("Tram", cf.Position, V(9.4, 9, 30), C(176, 104, 84), M.CorrodedMetal, true, cf.Rotation, { shadow = true })
		B.put("TramBand", cf:PointToWorldSpace(V(0, 1.8, 0)), V(9.8, 3, 26), C(52, 74, 78), M.Glass, false, cf.Rotation)
		B.put("TramRoof", cf:PointToWorldSpace(V(0, 5, 0)), V(8.4, 1.4, 31), C(206, 200, 178), M.CorrodedMetal, false, cf.Rotation)
	end
	Props.boat(B, V(-586, -15, 660), 1.1, C(120, 92, 82), 0.42)
	Props.boat(B, V(-420, -15, 598), 2.2, C(86, 112, 116), -0.36)
	-- (an anchor as tall as a man's house, and kelp on every slope down)
	do
		local cf = CFrame.new(-556, -7, 706) * A(0.2, 0.7, 0.5)
		B.within("GreatAnchor", function()
			B.put("AnchorMesh", cf.Position, V(12.4, 17.4, 3.4), C(92, 74, 64), M.CorrodedMetal, false, cf.Rotation, { ghost = true, role = "anchor" })
			B.put("Anchor", cf.Position, V(2.2, 17, 2.2), C(92, 74, 64), M.CorrodedMetal, true, cf.Rotation, { cover = true })
			B.put("Anchor", cf:PointToWorldSpace(V(0, 5.6, 0)), V(10, 1.8, 1.8), C(92, 74, 64), M.CorrodedMetal, false, cf.Rotation, { cover = true })
			for s = -1, 1, 2 do
				B.put("Anchor", cf:PointToWorldSpace(V(s * 4.4, -6.4, 0)), V(9.4, 2.4, 2.4), C(92, 74, 64), M.CorrodedMetal, false, cf.Rotation * A(0, 0, s * 0.62), { cover = true })
			end
		end)
	end
	local CORAL = { C(238, 128, 118), C(244, 178, 96), C(196, 122, 196), C(120, 206, 196) }
	for k = 1, 84 do
		local a, r = k * 2.399, 0.5 + 0.48 * hash(k, 12)
		local x, z = land.settle(-470 + math.cos(a) * 290 * r, 660 + math.sin(a) * 210 * r, 6)
		local y = land.ledge(x, z)
		if y < 0 and clear(x, z) > 3 and (x + 470) ^ 2 + (z - 660) ^ 2 > 82 ^ 2 then
			if k % 3 == 0 then
				local col = CORAL[k // 3 % 4 + 1]
				for q = 0, 2 do
					local b = q * 2.1 + k
					local at = V(x + math.cos(b) * 1.9, y + 2 + q * 0.7, z + math.sin(b) * 1.9)
					B.put("Coral", at, V(2.4, 5.2 + q, 2.2), col:Lerp(WHITE, q * 0.14), M.Limestone, false, A(0.3 * math.cos(b), b, 0.3 * math.sin(b)), Props.kit(q < 2 and B.close(at, 26), "coral_branch"))
				end
			else
				local tall = math.min(11, 3 - y)
				for q = 0, 1 do
					local at, tint = V(x + q * 2.2, y + tall / 2 - 0.4, z + q), C(66, 118, 78):Lerp(C(120, 140, 70), hash(k, q) * 0.5)
					local lean = A(0.12 * math.sin(k), a + q, 0.14 * math.cos(k * 2))
					if B.close(at, 26) then
						B.put("Kelp", at, V(tall + 1, 0.9, 1.1), tint, M.LeafyGrass, false, lean * A(0, 0, pi / 2), { role = "kelp_strand" })
					else
						B.put("Kelp", at, V(1.7, tall, 0.5), tint, M.LeafyGrass, false, lean)
					end
				end
			end
		end
	end
	-- THE MARIGOLD, aground on the bar's inner side with her bow in the lagoon
	Regions.ship(B, CFrame.new(-600, -4, 836) * A(0, -0.64, 0) * A(-0.12, 0, 0.2), { hull = C(226, 170, 62), name = "MARIGOLD", sign = sign })

	-- ═══ 3. THE SALT FLATS ═══
	B.group("Flats")
	local BRINE = { C(240, 170, 188), C(150, 206, 230), C(180, 230, 214), C(236, 242, 246), C(248, 198, 172) }
	for i = 0, 6 do
		for j = 0, 5 do
			local x, z = -1236 + i * 84 + (j % 2) * 20, -146 + j * 80
			if level(x, z, 39) and land.kindAt(x, z) == "salt" and land.ledge(x, z) == 10 then
				local far = math.huge
				for _, q in { { 0, 0 }, { -30, 0 }, { 30, 0 }, { 0, -30 }, { 0, 30 }, { 26, 26 }, { -26, -26 }, { 26, -26 }, { -26, 26 } } do
					far = math.min(far, clear(x + q[1], z + q[2]))
				end
				if far > 5 then
					local n = hash(i, j, 33)
					B.put("Brine", V(x, 10.14 + n * 0.05, z), V(66, 0.34, 62), BRINE[(i * 2 + j * 3) % 5 + 1], M.SmoothPlastic, false, nil, { shine = 0.22 })
					for s = -1, 1, 2 do
						B.put("SaltBank", V(x + s * 34, 10.5, z), V(3.4, 1.4, 68), C(238, 235, 229), SALT, false)
						B.put("SaltBank", V(x, 10.52, z + s * 32), V(66, 1.4, 3.4), C(232, 229, 225), SALT, false)
					end
					if n > 0.5 then
						-- (raked into cones, left standing)
						for q = 0, 2 do
							local at = V(x - 20 + q * 12, 12, z + 14 - q * 3)
							B.put("SaltCone", at, V(7, 4.2, 7), C(254, 252, 248), SALT, false, A(0, q * 0.7, 0), Props.kit(B.close(at), "wax_swell"))
							B.put("SaltCone", at + V(0, 2.6, 0), V(3.8, 3, 3.8), C(254, 252, 248), SALT, false, A(0, q * 0.7 + 0.7, 0), Props.kit(B.close(at), "wax_swell"))
						end
					end
				end
			end
		end
	end
	-- the windmills that lift the brine: white towers, four sails each, all turned to the sea wind
	for k, p in { { -960, 292 }, { -1150, 190 }, { -1196, 16 }, { -960, -110 }, { -770, 60 }, { -1090, 330 } } do
		if land.isLand(p[1], p[2]) and clear(p[1], p[2]) > 12 then
			Props.mill(B, on(p[1], p[2]), (hash(k, 8) - 0.5) * 0.7, { h = 34 + (k % 3) * 3, roll = 0.35 + k, cap = if k % 2 == 0 then C(176, 88, 66) else C(82, 116, 134) })
		end
	end
	-- the salt works: a long blue shed, a chimney, a conveyor up to its roof, mountains of white
	do
		local at = on(-852, 340)
		local tone = C(116, 156, 170)
		B.put("Footing", at + V(0, 0.4, 0), V(40, 3, 74), C(150, 146, 142), M.Slate, true)
		B.put("Shed", at + V(0, 12, 0), V(36, 22, 70), tone, M.WoodPlanks, true, nil, { shadow = true })
		for s = -1, 1, 2 do
			B.put("ShedRoof", at + V(s * 9.6, 27, 0), V(23, 1.6, 75), C(186, 92, 68):Lerp(BLACK, if s == 1 then 0 else 0.12), M.CorrodedMetal, true, A(0, 0, -s * 0.44), { shadow = true })
			for q = -2, 2 do
				B.put("ShedPost", at + V(s * 18.3, 12, q * 15), V(0.9, 22, 2), C(236, 232, 222), M.Wood)
			end
		end
		B.put("ShedGable", at + V(0, 27.4, 35.2), V(17, 8, 0.8), tone:Lerp(WHITE, 0.25), M.WoodPlanks)
		B.put("ShedDoor", at + V(0, 9, 35.4), V(16, 16, 0.8), C(34, 38, 46), M.WoodPlanks)
		Props.sign(B, at + V(24, 0, 44), 0.2, "SALTWIND SALT  ·  SINCE THE FIRST BOATS", sign)
		B.put("Chimney", at + V(-10, 34, -26), V(6.4, 46, 6.4), C(168, 98, 78), M.Brick, true, nil, { shadow = true })
		B.put("ChimneyLip", at + V(-10, 57.6, -26), V(8, 2, 8), C(120, 74, 62), M.Brick)
		local from, to = on(-790, 372, 1), at + V(14, 26, 14)
		B.put("Conveyor", (from + to) / 2, V(6, 1.6, (to - from).Magnitude), C(72, 80, 90), M.Metal, false, CFrame.lookAt(Vector3.zero, to - from), { shadow = true })
		B.put("ConveyorLeg", V((from.X + to.X) / 2, (from.Y + to.Y) / 4 + 5, (from.Z + to.Z) / 2), V(2, (from.Y + to.Y) / 2 - 9, 2), C(72, 80, 90), M.Metal)
		for k, h in { { -784, 380, 17 }, { -806, 398, 13 }, { -900, 372, 19 }, { -914, 330, 14 }, { -900, 292, 16 }, { -800, 306, 10 } } do
			if land.isLand(h[1], h[2]) and clear(h[1], h[2]) > h[3] * 0.4 then
				local foot = on(h[1], h[2])
				local w = h[3]
				B.put("SaltHeap", foot + V(0, w * 0.18, 0), V(w * 1.6, w * 0.46, w * 1.5), C(250, 248, 242), SALT, true, A(0, k, 0), { shadow = true, role = "snow_drift" })
				B.put("SaltHeap", foot + V(0, w * 0.5, 0), V(w * 1.12, w * 0.44, w * 1.06), C(254, 252, 248), SALT, true, A(0, k + 0.7, 0), { role = "wax_swell" })
				B.put("SaltTop", foot + V(0, w * 0.84, 0), V(w * 0.62, w * 0.42, w * 0.6), WHITE, SALT, true, A(0, k + 0.3, 0), { role = "wax_swell" })
			end
		end
	end
	-- the little railway: from the works out over the pans, an engine and four wagons stopped on it
	do
		local line2 = { { -884, 262 }, { -960, 226 }, { -1080, 214 }, { -1176, 116 } }
		local done = 0
		for i = 1, #line2 - 1 do
			local a, b = V(line2[i][1], 10.5, line2[i][2]), V(line2[i + 1][1], 10.5, line2[i + 1][2])
			local dir = (b - a).Unit
			local side = V(dir.Z, 0, -dir.X)
			local rot = CFrame.lookAt(Vector3.zero, dir)
			for s = -1, 1, 2 do
				B.put("Rail", (a + b) / 2 + side * s * 2.4 + V(0, 0.35, 0), V(0.5, 0.5, (b - a).Magnitude + 1), C(120, 92, 82), M.CorrodedMetal, false, rot)
			end
			for k = 0, math.floor((b - a).Magnitude / 8) do
				B.put("Sleeper", a + dir * k * 8 - V(0, 0.1, 0), V(7.4, 0.5, 1.6), C(120, 98, 80), M.Wood, false, rot)
			end
			if i == 2 then
				for k = 0, 4 do
					local at = a + dir * (24 + k * 17)
					if k == 0 then
						B.put("Engine", at + V(0, 4.4, 0), V(6, 5, 12), C(66, 116, 98), M.Metal, true, rot, { shadow = true })
						B.put("EngineCab", at - dir * 4 + V(0, 8.6, 0), V(6.6, 6, 5.4), C(66, 116, 98), M.Metal, true, rot)
						B.put("EngineRoof", at - dir * 4 + V(0, 12, 0), V(7.6, 0.9, 6.6), C(226, 206, 150), M.Metal, false, rot)
						B.drum("EngineStack", at + dir * 3.4 + V(0, 9, 0), 2, 5, C(46, 50, 54), M.Metal)
						B.put("EngineLamp", at + dir * 6.2 + V(0, 5.4, 0), V(1.8, 1.8, 0.8), C(255, 220, 150), M.Neon, false, rot)
					else
						B.put("Wagon", at + V(0, 3.6, 0), V(6.4, 4.4, 12), C(150, 112, 78), M.WoodPlanks, true, rot, { shadow = true, role = "mine_cart" })
						if k ~= 3 then
							B.put("WagonLoad", at + V(0, 6, 0), V(5.2, 2.4, 10), C(252, 250, 246), SALT, false, rot, { role = "ore_heap" })
						end
					end
					B.put("Axle", at + V(0, 1.4, 0), V(5.6, 1.5, 9), C(50, 52, 58), M.Metal, false, rot)
					done += 1
				end
			end
		end
		-- poles beside it, their wire sagging away to the sea
		local prev = nil
		for k = 0, 6 do
			local x, z = -900 - k * 52, 286 - k * 28
			if land.isLand(x, z) and clear(x, z) > 3 then
				local foot = on(x, z)
				B.put("Pole", foot + V(0, 11, 0), V(1, 23, 1), C(128, 104, 84), M.Wood)
				B.put("PoleArm", foot + V(0, 20.4, 0), V(1, 1, 7), C(128, 104, 84), M.Wood, false, A(0, 0.5, 0))
				local top = foot + V(0, 21, 0)
				if prev then
					local mid = (prev + top) / 2 - V(0, 3, 0)
					for _, q in { { prev, mid }, { mid, top } } do
						B.put("Wire", (q[1] + q[2]) / 2, V(0.2, 0.2, (q[2] - q[1]).Magnitude), C(60, 60, 66), M.Metal, false, CFrame.lookAt(Vector3.zero, q[2] - q[1]))
					end
				end
				prev = top
			else
				prev = nil
			end
		end
	end
	-- birds in the pink pans: they don't mind any of it
	for k = 1, 11 do
		local x, z = -1190 + hash(k, 41) * 380, -120 + hash(k, 42) * 380
		if land.kindAt(x, z) == "salt" and clear(x, z) > 8 then
			local at, t = on(x, z), hash(k, 43) * 6
			local f = CFrame.new(at) * A(0, t, 0)
			B.put("BirdLeg", f:PointToWorldSpace(V(0, 2, 0)), V(0.25, 4.2, 0.25), C(226, 110, 120), M.SmoothPlastic)
			B.put("BirdBody", f:PointToWorldSpace(V(0, 4.7, 0.3)), V(1.6, 1.7, 3), C(248, 156, 168), M.SmoothPlastic, false, A(0, t, 0) * A(0.16, 0, 0))
			B.put("BirdNeck", f:PointToWorldSpace(V(0, 6.2, -1.3)), V(0.5, 3, 0.5), C(248, 156, 168), M.SmoothPlastic, false, A(0, t, 0) * A(-0.2, 0, 0))
			B.put("BirdHead", f:PointToWorldSpace(V(0, 7.7, -1.5)), V(0.7, 0.7, 1.5), C(250, 170, 180), M.SmoothPlastic, false, A(0, t, 0) * A(0.4, 0, 0))
		end
	end
	for k = 1, 9 do
		local a = k / 9 * pi * 2 + 0.3
		local x, z = -880 + math.cos(a) * 112, 140 + math.sin(a) * 118
		if land.isLand(x, z) and clear(x, z) > 6 then
			spire(B, on(x, z), 17 + (k % 3) * 10, 0.2)
		end
	end
	-- Gull Hill: the radio mast and its hut
	B.group("Gull")
	local mast = on(-1088, -196)
	for k = 0, 5 do
		local w = 11 - k * 1.7
		for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			B.put("Mast", mast + V(s[1] * (w / 2 - 0.5), 6 + k * 12, s[2] * (w / 2 - 0.5)), V(0.9, 12.4, 0.9), if k % 2 == 0 then C(214, 82, 66) else C(240, 240, 236), M.Metal, k == 0, A(s[2] * 0.07, 0, -s[1] * 0.07))
		end
		B.put("MastBrace", mast + V(0, 12 + k * 12, 0), V(w, 0.7, w), C(120, 124, 130), M.Metal)
	end
	B.put("MastLight", mast + V(0, 73.4, 0), V(2.4, 2.4, 2.4), C(255, 90, 80), M.Neon)
	B.put("RelayHut", on(-1054, -186, 5), V(14, 10, 12), C(206, 206, 196), M.Concrete, true, A(0, 0.2, 0), { shadow = true })
	B.put("RelayRoof", on(-1054, -186, 10.6), V(16, 1.2, 14), C(96, 100, 106), M.Metal, false, A(0, 0.2, 0))
	B.put("RelayDoor", on(-1054, -186, 4.4) + V(0, 0, 6.2), V(4, 7.4, 0.5), C(92, 120, 132), M.Metal, false, A(0, 0.2, 0))

	-- ═══ 4. THE LIGHTHOUSE CAPE ═══
	B.group("Cape")
	Props.lighthouse(B, on(1190, 744), 78, C(196, 70, 58), false)
	Props.house(B, on(1130, 764), 0.3, { w = 28, d = 20, h = 13, wall = C(250, 248, 240), roof = C(196, 84, 66), chimney = true, lit = true })
	B.put("KeeperShed", on(1108, 736, 4), V(11, 9, 9), C(116, 156, 170), M.WoodPlanks, true, A(0, 0.5, 0), { shadow = true })
	B.put("KeeperRoof", on(1108, 736, 9), V(13, 1, 11), C(96, 92, 96), M.CorrodedMetal, false, A(0, 0.5, 0) * A(0.12, 0, 0))
	-- a white fence to the edge of the chalk, and the flag nobody has taken in
	for k = 0, 15 do
		local a = -1.1 + k * 0.17
		local x, z = 1152 + math.cos(a) * 66, 738 + math.sin(a) * 60
		if land.isLand(x, z) and land.ledge(x, z) > 40 and clear(x, z) > 2 then
			local a2 = a + 0.17
			local x2, z2 = 1152 + math.cos(a2) * 66, 738 + math.sin(a2) * 60
			if land.isLand(x2, z2) and math.abs(land.ledge(x2, z2) - land.ledge(x, z)) < 5 then
				Props.fence(B, on(x, z), on(x2, z2), C(246, 244, 238), false)
			end
		end
	end
	Props.flag(B, on(1164, 716), 30, 0.14, C(214, 82, 66))
	Props.scatter(land, 780, 520, 1320, 860, 130, 71, function(x, z, y)
		return y > 24 and land.kindAt(x, z) == "chalk"
	end, function(x, y, z, h)
		if h < 0.6 then
			Props.tuft(B, V(x, y, z), 3 + h * 2, C(134, 176, 90), ({ C(248, 226, 120), C(240, 240, 232), C(238, 136, 150), C(168, 150, 226) })[math.floor(h * 97) % 4 + 1])
		elseif h < 0.84 then
			Props.rocks(B, V(x, y, z), 6 + h * 6, CHALK, nil)
		else
			Props.bush(B, V(x, y, z), 7 + h * 4, C(120, 160, 84))
		end
	end)
	-- the beach under it: painted huts in a row, boats turned over, one kite left in the sand
	local PAINT = { C(238, 120, 110), C(250, 206, 110), C(112, 190, 196), C(180, 206, 140), C(226, 156, 190), C(140, 164, 220) }
	local huts = 0
	for k = 0, 9 do
		local x, z = 746 + k * 19, 704 + k * 13.6
		local gx, gz = x + 14, z - 20
		if land.isLand(gx, gz) and clear(gx, gz) > 9 and level(gx, gz, 6) then
			huts += 1
			local at, turn = on(gx, gz), 0.6
			local f = CFrame.new(at) * A(0, turn, 0)
			local tint = PAINT[huts % 6 + 1]
			B.put("Footing", at + V(0, 0.2, 0), V(12, 2, 11), WOOD, M.WoodPlanks, true, A(0, turn, 0))
			B.put("BeachHut", f:PointToWorldSpace(V(0, 5.4, 0)), V(10, 9, 9), tint, M.WoodPlanks, true, A(0, turn, 0), { shadow = true })
			for s = -1, 1, 2 do
				B.put("HutRoof", f:PointToWorldSpace(V(s * 2.9, 11, 0)), V(7.4, 0.8, 11), WHITE:Lerp(BLACK, if s == 1 then 0.04 else 0.14), M.Wood, false, A(0, turn, 0) * A(0, 0, -s * 0.7))
				B.put("HutStripe", f:PointToWorldSpace(V(s * 3.6, 5, 4.7)), V(1.1, 8, 0.4), WHITE, M.Wood, false, A(0, turn, 0))
			end
			B.put("HutDoor", f:PointToWorldSpace(V(0, 4.6, 4.7)), V(3.8, 7, 0.5), tint:Lerp(BLACK, 0.35), M.Wood, false, A(0, turn, 0))
		end
	end
	for k, p in { { 860, 776, 0.4 }, { 834, 800, 1.2 }, { 912, 806, 2.2 } } do
		if land.isLand(p[1], p[2]) then
			local f = CFrame.new(on(p[1], p[2], 1.6)) * A(0, p[3], pi)
			local tint = PAINT[k * 2]
			B.put("Dinghy", f.Position, V(5.4, 3, 12), tint, M.WoodPlanks, true, f.Rotation)
			B.put("DinghyBow", f:PointToWorldSpace(V(0, 0, -7)), V(3.9, 2.9, 3.9), tint, M.WoodPlanks, false, f.Rotation * A(0, pi / 4, 0))
			B.put("DinghyKeel", f:PointToWorldSpace(V(0, -1.7, -1)), V(0.7, 0.8, 14), tint:Lerp(BLACK, 0.4), M.Wood, false, f.Rotation)
		end
	end
	Props.arch(B, V(1296, 0, 604), 74, 62, 1.35, CHALK, C(146, 184, 96))
	Props.stack(B, V(1290, 0, 890), 40, 92, CHALK, C(146, 184, 96))
	Props.stack(B, V(1226, 0, 948), 26, 56, CHALK:Lerp(BLACK, 0.06), C(146, 184, 96))
	Props.stack(B, V(1074, 0, 936), 32, 48, CHALK, nil)

	-- ═══ 5. THE GLASSWOOD ═══
	B.group("Glasswood")
	local PANE = { C(140, 226, 212), C(120, 200, 220), C(176, 196, 238), C(196, 240, 214) }
	-- (beside a way it is a cluster of real crystals, each with its faces; out in the wood a turned block)
	local function crystal(at: Vector3, w: number, h: number, tint: Color3, turn: number, glass: boolean?, lean: number?)
		local o = if glass then { clear = 0.2, shadow = true } else { shine = 0.24 }
		if B.close(at) then
			B.put("GlassCrown", at, V(w * 0.8, h * 1.3, w * 0.76), tint, if glass then M.Glass else M.SmoothPlastic, false, A(0, turn, 0) * A(0, 0, lean or 0), Props.kit(true, "crystal_shard", o))
		else
			B.put("GlassCrown", at, V(w, h, w * 0.9), tint, if glass then M.Glass else M.SmoothPlastic, false, A(pi / 4 * 0.8, turn, 0.34), o)
		end
	end
	local function glassTree(at: Vector3, h: number, n: number)
		local t = n * 40
		local tint = PANE[math.floor(n * 97) % 4 + 1]
		local bark = C(96, 150, 156):Lerp(C(150, 190, 196), hash(at.X, at.Z, 3))
		local near = B.close(at)
		-- (a stem: square out in the wood, round with roots beside a way)
		local function stem(mid: Vector3, w: number, tall: number, rot: CFrame, shadow: boolean?)
			if near then
				B.put("Trunk", mid, V(tall, w, w), bark, M.SmoothPlastic, true, rot * A(0, 0, pi / 2), { shine = 0.14, shadow = shadow, shape = Enum.PartType.Cylinder, role = "tree_trunk" })
			else
				B.put("Trunk", mid, V(w, tall, w), bark, M.SmoothPlastic, true, rot, { shine = 0.14, shadow = shadow })
			end
		end
		if n < 0.36 then
			-- (a fir: three turned panes up a straight stem)
			stem(at + V(0, h * 0.24, 0), h * 0.08, h * 0.54, A(0, t, 0))
			for k = 1, 3 do
				local w = h * (0.52 - k * 0.12)
				B.put("GlassCrown", at + V(0, h * (0.26 + k * 0.2), 0), V(w, h * (if near then 0.31 else 0.24), w), tint:Lerp(WHITE, (k - 1) * 0.16), if k == 1 then M.Glass else M.SmoothPlastic, false, if near then A(0, t + k * 0.7, 0) else A(0.12, t + k * 0.7, 0.1), Props.kit(near, "pine_tier", if k == 1 then { clear = 0.16, shadow = true } else { shine = 0.22 }))
			end
		elseif n < 0.74 then
			-- (a broad one: crystals on bent arms, or one round crown of panes)
			local lean = (hash(at.Z, at.X) - 0.5) * 0.3
			stem(at + V(-lean * h * 0.2, h * 0.28, 0), h * 0.095, h * 0.62, A(0, t, lean))
			local top = at + V(-lean * h * 0.5, h * 0.64, 0)
			if near and n < 0.55 then
				B.put("GlassCrown", top + V(0, h * 0.1, 0), V(h * 0.62, h * 0.44, h * 0.58), tint, M.SmoothPlastic, false, A(0, t, 0), { shine = 0.22, shadow = true, role = "foliage_mass" })
				B.put("GlassCrown", top + V(math.cos(t) * h * 0.2, h * 0.3, math.sin(t) * h * 0.2), V(h * 0.3, h * 0.24, h * 0.3), tint:Lerp(WHITE, 0.3), M.SmoothPlastic, false, A(0, t + 1, 0), { shine = 0.24, role = "crown_block" })
			else
				crystal(top + V(0, h * 0.06, 0), h * 0.4, h * 0.34, tint, t, true)
				crystal(top + V(math.cos(t) * h * 0.2, h * 0.12, math.sin(t) * h * 0.2), h * 0.25, h * 0.22, tint:Lerp(WHITE, 0.3), -t, false, -0.6)
				crystal(top + V(math.cos(t + 2.4) * h * 0.21, h * 0.02, math.sin(t + 2.4) * h * 0.21), h * 0.22, h * 0.2, tint:Lerp(C(90, 130, 170), 0.3), -t - 2.4, false, -0.75)
			end
		else
			-- (a giant: a stem like a tower, four great panes, each a floor of its own)
			if near then
				B.put("Trunk", at + V(0, h * 0.44, 0), V(h * 0.92, h * 0.1, h * 0.1), bark, M.SmoothPlastic, true, A(0, t, 0) * A(0, 0, pi / 2), { shine = 0.14, shadow = true, shape = Enum.PartType.Cylinder, role = "tree_giant" })
			else
				stem(at + V(0, h * 0.44, 0), h * 0.09, h * 0.92, A(0, t, 0), true)
			end
			for k = 0, 3 do
				local w = h * ({ 0.44, 0.58, 0.4, 0.22 })[k + 1]
				local a = t + k * 0.9
				B.put("GlassCrown", at + V(math.cos(a) * h * 0.08, h * (0.44 + k * 0.15), math.sin(a) * h * 0.08), V(w, h * (if near then 0.13 else 0.055), w * 0.86), tint:Lerp(WHITE, k * 0.12), if k == 1 then M.Glass else M.SmoothPlastic, false, A(if near then 0 else 0.1, a, if near then 0 else -0.09), Props.kit(near, if k == 3 then "crown_block" else "foliage_mass", if k == 1 then { clear = 0.18, shadow = true } else { shine = 0.24 }))
			end
			B.put("GlassTip", at + V(0, h * 0.98, 0), V(h * 0.06, h * 0.2, h * 0.06), C(200, 255, 236), M.Neon, false, A(0.3, t, 0.3))
		end
	end
	Props.scatter(land, 430, -620, 1300, 330, 330, 11, function(x, z, y)
		return y >= 8 and land.kindAt(x, z) == "glass"
	end, function(x, y, z, h)
		-- (at the wood's edge the trees are still half alive)
		local edge = x < 560 or z > 230
		if edge and h < 0.6 then
			Props.leafy(B, V(x, y, z), 20 + h * 14, C(92, 146, 96))
			if h > 0.22 then
				crystal(V(x, y + 24 + h * 6, z), 9, 7, PANE[1], h * 30)
			end
		elseif h < 0.86 then
			local n = hash(x, z, 47)
			glassTree(V(x, y, z), if n > 0.74 then 46 + h * 26 else 22 + h * 20, n)
		else
			spire(B, V(x, y, z), 12 + (h - 0.86) * 90, 0.22)
		end
	end)
	Props.scatter(land, 430, -620, 1300, 330, 150, 57, function(x, z, y)
		return y >= 8 and land.kindAt(x, z) == "glass"
	end, function(x, y, z, h)
		if h < 0.6 then
			Props.fern(B, V(x, y, z), 6 + h * 8, C(110, 190, 176):Lerp(C(120, 150, 190), h), 3)
		else
			B.put("Shard", V(x, y + 1, z), V(1.2, 3.4 + h * 3, 1), PANE[math.floor(h * 97) % 4 + 1], M.SmoothPlastic, false, A(0.5, h * 30, 0.4), { shine = 0.3 })
			B.put("Shard", V(x + 1.6, y + 0.6, z + 1), V(1, 2.4 + h * 2, 0.8), PANE[math.floor(h * 53) % 4 + 1], M.SmoothPlastic, false, A(-0.4, h * 20, 0.6), { shine = 0.3 })
		end
	end)
	for k = 1, 11 do
		local a = k / 11 * pi * 2
		local x, z = 820 + math.cos(a) * (if k % 3 == 0 then 52 else 64), -60 + math.sin(a) * (if k % 3 == 0 then 52 else 64)
		if clear(x, z) > 4 then
			if k % 3 == 0 then
				clutch(B, on(x, z), 5)
			else
				spire(B, on(x, z), 22 + (k % 3) * 12, 0.18)
			end
		end
	end
	-- the brood's nest in the middle of it: a paper bell the size of a house, half sunk in glass
	for k = 0, 4 do
		B.drum("PaperBell", on(866, -96, 5 + k * 7), 40 - math.abs(k - 1.3) * 8, 7.4, WAX:Lerp(C(232, 206, 160), (k % 2) * 0.35 + 0.2), M.Fabric, true, { shadow = true })
	end
	B.put("BellMouth", on(850, -84, 8), V(13, 13, 5), C(255, 190, 90), M.Neon, false, A(0, 0.93, 0) * A(0, 0, pi / 4))

	-- the fallen crown: a ring of pillars, most of them down
	B.group("Crown")
	local kx, kz = 860, -440
	for k = 1, 14 do
		local a = k / 14 * pi * 2
		if clear(kx + math.cos(a) * 66, kz + math.sin(a) * 64) > 5 then
			local at = on(kx + math.cos(a) * 66, kz + math.sin(a) * 64)
			local h = if k % 3 == 0 then 12 elseif k % 5 == 0 then 22 else 40
			-- (standing ones fluted, with a foot and a head; broken ones with their stump torn)
			B.put("Pillar", at + V(0, h / 2, 0), V(h, 9, 9), C(214, 200, 168):Lerp(C(150, 146, 130), hash(k, 2) * 0.4), M.Limestone, true, A(0, -a, 0) * A(0, 0, pi / 2), { shadow = true, role = if h == 40 then "column_round" else "column_broken" })
			if h == 40 then
				B.put("Capital", at + V(0, h + 1.5, 0), V(13, 3, 13), C(226, 210, 172), M.Limestone, false, A(0, -a, 0), { role = "capital_block" })
				if k % 2 == 0 and (k + 1) % 3 ~= 0 and (k + 1) % 5 ~= 0 then
					local b = (k + 0.5) / 14 * pi * 2
					B.put("Lintel", on(kx + math.cos(b) * 66, kz + math.sin(b) * 64, h + 5), V(34, 5, 9), C(206, 190, 154), M.Limestone, false, A(0, -b + pi / 2, 0.02), { shadow = true })
				end
			elseif k % 3 == 0 then
				B.put("FallenDrum", at + V(math.cos(a) * -13, 3.6, math.sin(a) * -13), V(22, 8.4, 8.4), C(196, 184, 154), M.Limestone, true, A(0, -a, 0.05), { role = "column_drum" })
				B.put("RuinBlock", on(kx + math.cos(a + 0.2) * 48, kz + math.sin(a + 0.2) * 48, 2), V(11, 7, 7), C(206, 192, 160), M.Limestone, true, A(0, a * 3, 0), { role = "ruin_block" })
			end
		end
	end
	for k = 0, 3 do
		B.put("Dais", on(kx, kz - 10, 0.7 + k * 1.3), V(40 - k * 8, 1.6, 40 - k * 8), C(222, 208, 176), M.Limestone, true, A(0, k * 0.2, 0), { role = "dais_step" })
	end
	B.put("CrownStone", on(kx, kz - 10, 14), V(5, 17, 5), C(120, 226, 214), M.Neon, false, A(0.1, 0.6, 0.12))

	-- ═══ 6. THE HIVE CLIFFS ═══
	B.group("Cliffside")
	-- (where the face is at a height: in from outside until the rock is there)
	local function wallAt(t: number, y: number): (number?, number?, Vector3?)
		local dir = V(math.cos(t) / 360, 0, math.sin(t) / 220).Unit
		local ex, ez = -560 + 360 * math.cos(t), -560 + 220 * math.sin(t)
		for k = 0, 34 do
			local r = 66 - k * 3
			local x, z = ex + dir.X * r, ez + dir.Z * r
			if land.ledge(x, z) > y then
				return x + dir.X * 1.6, z + dir.Z * 1.6, dir
			end
		end
		return nil, nil, nil
	end
	local honey = C(210, 156, 80)
	for k = 0, 33 do
		local t = math.rad(14 + k * 4.7)
		for tier = 0, 2 do
			local n = hash(k, tier, 61)
			local y = 40 + tier * 30 + n * 17
			local x, z, dir = wallAt(t + (tier - 1) * 0.03, y + 6)
			if x and dir and n > 0.24 and land.ledge(x + dir.X * 8, z + dir.Z * 8) < y - 9 then
				local out = V(x, y, z)
				local face = CFrame.lookAt(Vector3.zero, dir)
				local w = 15 + n * 10
				for q = 0, 1 do
					B.put("CliffComb", out, V(w, w * 0.5, 9), honey:Lerp(C(120, 82, 44), hash(tier, k) * 0.45), M.SmoothPlastic, false, face * A(0, 0, q * pi / 3 + pi / 6))
				end
				local lit = hash(k, tier, 62) > 0.62
				B.put("CombMouth", out + dir * 4.6, V(w * 0.44, w * 0.44, 1), if lit then C(255, 190, 90) else C(64, 42, 30), if lit then M.Neon else M.SmoothPlastic, false, face * A(0, 0, pi / 4))
				if hash(tier, k, 63) > 0.6 then
					local len = 10 + n * 20
					B.put("HoneyRun", out - V(0, w * 0.3 + len / 2, 0) + dir * 0.6, V(2.4, len, 1), C(240, 170, 66), M.Neon, false, face)
				end
			end
		end
	end
	-- paper bells hung from beams off the cliff's edge
	for k, deg in { 34, 58, 82, 104, 128, 150 } do
		local x, z, dir = wallAt(math.rad(deg), 118)
		if x and dir then
			local rim = V(x, land.ledge(x - dir.X * 14, z - dir.Z * 14), z)
			local face = CFrame.lookAt(Vector3.zero, dir)
			local hang = rim + dir * 17
			B.put("BellBeam", rim + dir * 6 + V(0, 2, 0), V(4, 4, 34), DARKWOOD, M.Wood, false, face)
			B.put("BellCord", hang - V(0, 7, 0), V(1.4, 20, 1.4), C(150, 118, 78), M.Fabric)
			for q = 0, 3 do
				B.drum("PaperBell", hang - V(0, 20 + q * 6, 0), ({ 13, 22, 25, 16 })[q + 1] + (k % 3) * 2, 6.4, WAX:Lerp(C(232, 206, 160), (q % 2) * 0.35 + 0.2), M.Fabric, false, { shadow = q == 1 })
			end
			B.put("BellMouth", hang - V(0, 42, 0), V(7, 1.4, 7), C(255, 190, 90), M.Neon, false, A(0, pi / 4, 0))
		end
	end
	-- on top: chimneys of wax round the swarm's high ground
	B.group("CliffTop")
	for k = 0, 12 do
		local a = k / 13 * pi * 2 + 0.2
		local x, z = -545 + math.cos(a) * 124, -566 + math.sin(a) * 112
		if land.isLand(x, z) and land.ledge(x, z) > 118 and clear(x, z) > 12 then
			local at, tall = on(x, z), 26 + (k * 7) % 4 * 8
			local tone = WAX:Lerp(C(150, 100, 56), hash(k, 71) * 0.6)
			B.drum("WaxTower", at + V(0, tall * 0.24, 0), 19, tall * 0.5, tone, M.SmoothPlastic, true, { shadow = true })
			B.drum("WaxTower", at + V(1, tall * 0.62, 0.6), 14, tall * 0.34, tone:Lerp(WHITE, 0.08), M.SmoothPlastic, true, { shadow = true })
			B.drum("WaxTower", at + V(0.4, tall * 0.9, 1), 9, tall * 0.28, tone:Lerp(WHITE, 0.14), M.SmoothPlastic, false)
			B.drum("TowerLip", at + V(0.4, tall * 1.05, 1), 7, 1.2, C(255, 190, 90), M.Neon)
			B.put("TowerMouth", at + V(math.cos(a) * -9.4, tall * 0.3, math.sin(a) * -9.4), V(5.4, 7.4, 1.4), C(64, 42, 30), M.SmoothPlastic, false, A(0, -a + pi / 2, 0))
		end
	end
	for k = 1, 9 do
		local a = k / 9 * pi * 2 + 0.6
		local x, z = -540 + math.cos(a) * 96, -560 + math.sin(a) * 90
		if land.ledge(x, z) > 118 and clear(x, z) > 6 then
			if k % 2 == 0 then
				clutch(B, on(x, z), 5)
			else
				comb(B, on(x, z), -a - pi / 2, 9, true)
			end
		end
	end

	-- ═══ the gorge ═══
	B.group("Gorge")
	local gorge: any = nil
	for _, p in land.paths do
		if p.id == "gorge" then
			gorge = p
		end
	end
	local ROCK = { C(168, 142, 116), C(120, 92, 74) }
	for i = 2, #gorge.nodes - 1 do
		local a, b = gorge.nodes[i], gorge.nodes[i + 1]
		local flat = V(b[1] - a[1], 0, b[3] - a[3])
		local dir, len = flat.Unit, flat.Magnitude
		local side = V(dir.Z, 0, -dir.X)
		for k = 1, math.floor(len / 27) do
			local t = (k - 0.5) / math.floor(len / 27)
			local mx, mz = a[1] + flat.X * t, a[3] + flat.Z * t
			for s = -1, 1, 2 do
				local n = hash(k * s, i, 21)
				-- (out from the middle to where the wall starts)
				local r = 20
				local foot = land.top(mx + side.X * s * 14, mz + side.Z * s * 14)
				while r < 76 and land.ledge(mx + side.X * s * r, mz + side.Z * s * r) < foot + 11 do
					r += 4
				end
				local wx, wz = mx + side.X * s * r, mz + side.Z * s * r
				local rim = land.ledge(wx + side.X * s * 5, wz + side.Z * s * 5)
				if r >= 76 or rim < foot + 11 or land.roofed(wx, wz) then
					continue
				end
				local turn = math.atan2(dir.X, dir.Z)
				local tall = (rim - foot) * (0.42 + n * 0.5)
				if n < 0.74 then
					local rock = ROCK[1]:Lerp(ROCK[2], n * 0.6)
					local at = V(wx - side.X * s * 1.5, foot + tall / 2 - 1, wz - side.Z * s * 1.5)
					-- (a buttress of the wall, its layers and clefts towards the way)
					B.put("Boulder", at, V(15 + hash(i, s, k) * 12, tall + 2, 9 + n * 7), rock, M.Sandstone, true, A(0, turn + (hash(s, k, i) - 0.5) * 0.5 + (if s == 1 then -pi / 2 else pi / 2), 0), { shadow = true, role = "cliff_bare" })
					if n > 0.3 then
						B.put("Moss", at + V(0, tall / 2 + 1.3, 0), V(9 + n * 7, 1.2, 12 + hash(i, s, k) * 9), C(128, 150, 84), M.Grass, false, A(0, turn + (hash(s, k, i) - 0.5) * 0.5, 0))
					end
				end
				if n > 0.5 and land.ledge(wx + side.X * s * 3 + dir.X * 8, wz + side.Z * s * 3 + dir.Z * 8) >= rim - 1 then
					local long = (rim - foot) * (0.35 + hash(i, s, 6 + k) * 0.35)
					B.put("Vine", V(wx - side.X * s * 0.8 + dir.X * 8, rim - long / 2 + 0.6, wz - side.Z * s * 0.8 + dir.Z * 8), V(1.2, long, 2.2), C(88, 128, 70):Lerp(C(60, 96, 58), n * 0.4), M.LeafyGrass, false, A(0, turn, 0))
				end
				if n > 0.62 and k % 2 == 0 then
					local cx, cz = mx + side.X * s * 19, mz + side.Z * s * 19
					if i > 5 then
						clutch(B, V(cx, land.top(cx, cz), cz), 3)
					else
						Props.rocks(B, V(cx, land.top(cx, cz), cz), 7 + n * 6, C(172, 148, 122), if k % 2 == 0 then C(120, 158, 88) else nil)
					end
				end
			end
			-- (a stream down its middle: it comes from the cliffs and ends in the lagoon)
			local y = select(2, Land.onPath(gorge, mx, mz))
			local bend = math.sin((mx + mz) * 0.03) * 7
			B.put("Stream", V(mx + side.X * bend, y + 0.12, mz + side.Z * bend), V(7 + (k % 2) * 2, 0.3, len / math.floor(len / 27) * 1.16), C(120, 206, 220), M.SmoothPlastic, false, CFrame.lookAt(Vector3.zero, V(b[1] - a[1], b[2] - a[2], b[3] - a[3])) * A(0, 0.1 * math.sin(k * 1.7), 0), { shine = 0.18, clear = 0.12 })
		end
	end
	for k = 1, 8 do
		local a = k / 8 * pi * 2
		local x, z = -300 + math.cos(a) * 50, -140 + math.sin(a) * 50
		if k % 2 == 0 and clear(x, z) > -14 and land.isLand(x, z) then
			-- (as low as the lowest ground along its foot)
			local low = land.top(x, z)
			for s = -1, 1, 2 do
				low = math.min(low, land.top(x - math.sin(a) * 11 * s, z + math.cos(a) * 11 * s))
			end
			comb(B, V(x, low, z), -a + pi / 2, 6, k == 4)
		end
	end
	-- the spring behind which the cave is
	B.put("Spring", V(-408.6, 26.2, 178), V(16, 31.8, 3.6), C(150, 214, 228), M.Glass, false, A(0, -pi / 2, 0), { clear = 0.2, role = "waterfall" })
	B.put("Pool", V(-398, land.top(-398, 178) + 0.25, 178), V(20, 0.6, 26), C(96, 190, 200), M.SmoothPlastic, false, nil, { clear = 0.16, shine = 0.16 })

	-- ═══ the downs: wind towers over the road, a farm, walls, the old stones ═══
	B.group("Downs")
	for _, p in { { -150, 260 }, { 96, 200 }, { -110, -30 }, { 220, 60 } } do
		if clear(p[1], p[2]) > 14 and level(p[1], p[2], 8) then
			Props.mill(B, on(p[1], p[2]), 0.3, { h = 32, w = 14, roll = 0.35 + p[1], wall = C(240, 230, 206), cap = C(150, 78, 58), cloth = C(228, 150, 110), door = C(96, 66, 50) })
		end
	end
	if clear(150, 140) > 16 then
		Props.house(B, on(150, 140), 2.2, { w = 32, d = 20, h = 12, wall = C(236, 214, 190), roof = C(140, 116, 78), chimney = true, boarded = true })
		Props.crates(B, on(172, 160), 0.5, 2)
	end
	for _, w in { { 110, 96, 206, 80 }, { 206, 80, 226, 190 }, { 60, 230, 150, 250 }, { -190, 190, -150, 110 }, { 280, 60, 330, -40 } } do
		Props.wall(B, land, w[1], w[2], w[3], w[4], C(160, 150, 138))
	end
	for k = 0, 6 do
		local a = k / 7 * pi * 2
		local x, z = 250 + math.cos(a) * 26, -110 + math.sin(a) * 26
		if land.isLand(x, z) and clear(x, z) > 6 then
			B.put("WardStone", on(x, z, 6), V(5, 13 + (k % 3) * 3, 3.4), C(132, 134, 138), M.Slate, true, A(0.04, -a, 0.05 * (k % 2)), { shadow = true })
		end
	end

	-- ═══ along the ways ═══
	B.group("Wayside")
	Props.trail(B, land, {
		step = 30, stone = C(150, 138, 124), skip = { town = true, quay = true, street = true, flats = true },
		turf = function(x: number, z: number): Color3?
			local kind = land.kindAt(x, z) or "grass"
			local K = KINDS[kind]
			if kind == "sand" or kind == "salt" or kind == "seabed" then
				return nil -- (loose ground has no edge to it)
			end
			return K.top:Lerp(K.alt, 0.3 + hash(x, z, 9) * 0.5)
		end,
		grow = function(at: Vector3, h: number, x: number, z: number)
			local kind = land.kindAt(x, z)
			if kind == "glass" then
				if h < 0.5 then
					Props.fern(B, at, 5 + h * 7, C(110, 190, 176), 3)
				else
					B.put("Shard", at + V(0, 1.2, 0), V(1.2, 3 + h * 3, 1), C(150, 226, 220), M.SmoothPlastic, false, A(0.4, h * 30, 0.3), { shine = 0.3 })
				end
			elseif kind == "sand" or kind == "seabed" then
				-- (on dry sand, and flat under both its ends)
				if h < 0.3 then
					return
				end
				local here, turn, half = land.ledge(x, z), h * 19, 3 + h * 3
				local ex, ez = math.cos(turn) * half, -math.sin(turn) * half
				if here < 1 or math.abs(land.ledge(x + ex, z + ez) - here) > 0.6 or math.abs(land.ledge(x - ex, z - ez) - here) > 0.6 then
					return
				end
				if h > 0.55 then
					-- (a whole dead tree the sea has peeled)
					local long = 5 + h * 6
					B.put("Driftwood", at + V(0, 0.7, 0), V(1.2, long, 1.2), C(186, 170, 144), M.Wood, false, A(0, h * 19, 0) * A(0, 0, pi / 2 - 0.06), { role = "tree_dead" })
				else
					B.put("Driftwood", at + V(0, 0.4, 0), V(5 + h * 6, 0.9, 1.1), C(168, 146, 118), M.Wood, false, A(0.05, h * 19, 0.08), { role = "branch_bare" })
				end
			elseif kind == "ash" or kind == "ember" or kind == "slope" then
				Props.rocks(B, at, 3 + h * 4, DARKROCK, nil, false)
			elseif kind == "hive" then
				if h < 0.4 then
					B.put("Resin", at + V(0, 0.5, 0), V(4 + h * 5, 1.4, 4), RESIN:Lerp(C(90, 60, 30), 0.3), M.SmoothPlastic, false, A(0, h * 20, 0))
				else
					Props.rocks(B, at, 3 + h * 3, C(190, 140, 86), nil, false)
				end
			elseif kind == "salt" then
				B.put("SaltCone", at + V(0, 0.8, 0), V(2.6 + h * 2, 2.2, 2.6 + h * 2), C(254, 252, 248), SALT, false, A(0, h * 9, 0))
			else
				Props.tuft(B, at, 2.6 + h * 2, if kind == "chalk" then C(140, 180, 92) else C(124, 164, 80), if h > 0.6 then (if h > 0.8 then C(248, 226, 120) else C(240, 240, 232)) else nil)
			end
		end,
	})

	-- ═══ the rest of the green ═══
	B.group("Litter")
	Ground.litter(B, land, { every = 68, wide = 130, KINDS = KINDS })
	B.group("Green")
	Props.scatter(land, -1330, -1230, 1330, 1000, 420, 23, function(x, z, y)
		return y > 0 and y < 6 and inside(x, z) > 14
	end, function(x, y, z, h)
		if h < 0.62 then
			Props.palm(B, V(x, y, z), 20 + h * 14)
		else
			Props.rocks(B, V(x, y, z), 6 + h * 9, C(140, 124, 112))
		end
	end)
	Props.scatter(land, -1100, -1150, 1000, 700, 520, 31, function(x, z, y)
		local kind = land.kindAt(x, z)
		return y >= 8 and y < 90 and (kind == "grass" or kind == "ruin" or kind == "slope")
	end, function(x, y, z, h)
		if h < 0.4 then
			Props.pine(B, V(x, y, z), 20 + h * 30, C(74, 116, 78))
		elseif h < 0.64 then
			Props.leafy(B, V(x, y, z), 17 + h * 12, C(122, 150, 72))
		elseif h < 0.86 then
			Props.bush(B, V(x, y, z), 7 + h * 5, C(112, 146, 74))
		else
			Props.rocks(B, V(x, y, z), 8 + h * 8, C(150, 134, 116), C(126, 158, 88))
		end
	end)

	-- ═══ the coast: coves, arches, stacks; the sea cave's landing ═══
	B.group("Coast")
	Props.boat(B, V(-158, -1.6, -996), 0.7, C(86, 112, 116), 0.2)
	Props.crates(B, on(-96, -936), 0.4, 3)
	Props.lantern(B, on(-136, -930), C(255, 206, 130), 40)
	Props.arch(B, V(-250, 0, -1180), 72, 54, 0.4, C(132, 120, 116), C(116, 158, 84))
	Props.arch(B, V(1330, 0, -160), 66, 50, 1.4, C(110, 130, 140), C(132, 170, 158))
	Props.stack(B, V(-560, 0, -1176), 52, 96, C(120, 110, 112), C(116, 158, 84))
	Props.stack(B, V(-636, 0, -1190), 32, 58, C(130, 118, 116), C(116, 158, 84))
	Props.stack(B, V(-1330, 0, 250), 44, 40, C(226, 220, 212), nil)
	Props.stack(B, V(-1290, 0, -230), 38, 74, C(168, 142, 118), C(150, 160, 96))
	Props.stack(B, V(300, 0, 960), 30, 44, SANDROCK, C(116, 158, 84))
	Props.stack(B, V(900, 0, -1010), 44, 84, C(120, 110, 112), C(116, 158, 84))
end

return Regions
