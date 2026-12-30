--[[
	THE RELIEF BOAT A CREW SAILS ON (BitLeveling, shared): act one of an island's story (server/HunterLive/
	IslandActs) is played on her deck, its film is shot on a copy of her, and the films of the end build
	one of their own (client/SaltwindFilm).

		Boat.build(B, cf, o)     B: IslandLand's builder (or anything with its put); cf: her middle at the keel, sailing toward -Z
		                         o = { hull, trim, name, sign, deck = 11.2 }
	Her deck is flat and open from the bow back to the wheelhouse, with a bulwark all round. Her sides are
	plates that follow a curve and rise to the bow. (Regions.ship is the wreck on the reef: a sister, plainer.)
]]
local Boat = {}
local V, A = Vector3.new, CFrame.Angles
local C = Color3.fromRGB
local M = Enum.Material
local CYL = Enum.PartType.Cylinder
local pi = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

-- half her width at the rail, and how far the rail has risen there: from the stern to the stem
local LINE = { { 33.5, 7.8, 0.5 }, { 22, 9.4, 0.1 }, { 4, 9.7, 0 }, { -12, 9.2, 0.2 }, { -22, 7, 0.8 }, { -30, 3.9, 1.6 }, { -37, 0.35, 2.6 } }
Boat.LINE = LINE
Boat.TIP = -37

function Boat.build(B: any, cf: CFrame, o: any)
	local R = cf.Rotation
	local top = o.deck or 11.2
	local hull, trim = o.hull or C(58, 104, 150), o.trim or C(240, 238, 230)
	local low, wood, iron = C(132, 52, 46), C(166, 130, 94), C(66, 74, 84)
	local function put(name: string, p: Vector3, size: Vector3, col: Color3, mat: any, solid: boolean?, turn: CFrame?, more: any?): BasePart
		return B.put(name, cf:PointToWorldSpace(p), size, col, mat, solid, R * (turn or CFrame.identity), more)
	end
	-- a plate from a to b, its upper edge along that line, `tall` high; lean: how far its foot is drawn in
	local function plate(name: string, a: Vector3, b: Vector3, tall: number, thick: number, lean: number, col: Color3, mat: any, solid: boolean?, more: any?): BasePart
		local along = b - a
		local mid = (a + b) / 2
		local face = CFrame.lookAt(Vector3.zero, along)
		local turn = face * A(0, 0, lean)
		return put(name, mid - turn:VectorToWorldSpace(V(0, tall / 2, 0)), V(thick, tall, along.Magnitude + 0.5), col, mat, solid, turn, more)
	end
	for s = -1, 1, 2 do
		for k = 1, #LINE - 1 do
			local p, q = LINE[k], LINE[k + 1]
			local a, b = V(s * p[2], top + p[3], p[1]), V(s * q[2], top + q[3], q[1])
			local fine = k >= 4
			-- (her side, painted; the boot stripe; the bulwark you lean on; its wooden cap)
			plate("ShipHull", a - V(0, 0.5, 0), b - V(0, 0.5, 0), 8 + (p[3] + q[3]) / 2, 0.9, s * (if fine then 0.2 else 0.08), hull, M.Metal, false, { shadow = true })
			plate("ShipStripe", a + V(s * 0.12, 0.25, 0), b + V(s * 0.12, 0.25, 0), 0.9, 1, 0, trim, M.SmoothPlastic)
			plate("ShipRail", a + V(0, 3.2, 0), b + V(0, 3.2, 0), 3.4, 0.55, 0, trim:Lerp(BLACK, 0.05), M.Metal, true)
			plate("ShipCap", a + V(0, 3.55, 0), b + V(0, 3.55, 0), 0.4, 1.1, 0, wood:Lerp(BLACK, 0.2), M.Wood)
		end
		for _, z in { 26, 12, -4 } do
			put("ShipFender", V(s * 10.1, 6.4, z), V(1.5, 3.6, 3.6), C(44, 44, 50), M.Rubber or M.Fabric, false, nil, { shape = CYL })
		end
		-- (what turns her deck into a bow: a flat triangle at each side, plate by plate)
		for k = 4, #LINE - 1 do
			local p, q = LINE[k], LINE[k + 1]
			local wide, long = p[2] - q[2], p[1] - q[1]
			put("ShipDeck", V(s * (q[2] + wide / 2), top - 0.3, (p[1] + q[1]) / 2), V(0.6, long, wide), wood, M.WoodPlanks, true, CFrame.fromMatrix(Vector3.zero, V(0, s, 0), V(0, 0, -1), V(-s, 0, 0)), { wedge = true })
		end
	end
	for k = 4, #LINE - 1 do
		local p, q = LINE[k], LINE[k + 1]
		put("ShipDeck", V(0, top - 0.3, (p[1] + q[1]) / 2), V(q[2] * 2, 0.6, p[1] - q[1]), wood, M.WoodPlanks, true)
	end
	put("ShipRail", V(0, 12.5, 33.6), V(15.6, 3.9, 0.55), trim:Lerp(BLACK, 0.05), M.Metal, true)
	put("ShipHull", V(0, 7.4, 33.2), V(15, 7, 0.9), hull, M.Metal, false)
	put("ShipKeel", V(0, 2.6, 6), V(14, 4, 54), low, M.Metal, true)
	put("ShipDeck", V(0, top - 0.3, 10.7), V(18.6, 0.6, 45.6), wood, M.WoodPlanks, true)
	for k = -2, 2 do
		put("DeckSeam", V(k * 3.4, top + 0.02, 6), V(0.14, 0.06, 54 - math.abs(k) * 5), wood:Lerp(BLACK, 0.35), M.SmoothPlastic)
	end
	-- the wheelhouse: a white house with a door, a bridge over it with glass all round, a roof that hangs over
	local house = C(242, 240, 232)
	put("Wheelhouse", V(0, 15.7, 18), V(12.6, 9, 13), house, M.Metal, true, nil, { shadow = true })
	put("WheelBand", V(0, 11.9, 18), V(12.9, 1.4, 13.3), hull, M.Metal)
	put("Wheelhouse", V(0, 21.2, 17.4), V(11, 2, 11), house, M.Metal, true)
	put("BridgeGlass", V(0, 23.6, 17.4), V(10.6, 3, 10.6), C(64, 100, 122), M.Glass, false, nil, { clear = 0.18 })
	for x = -1, 1, 2 do
		for _, z in { 12.2, 17.4, 22.6 } do
			put("WheelPost", V(x * 5.3, 23.6, z), V(0.5, 3, 0.5), house, M.Metal)
		end
		put("WheelPost", V(x * 1.8, 23.6, 12.1), V(0.4, 3, 0.4), house, M.Metal)
	end
	put("WheelRoof", V(0, 25.5, 16.8), V(12.8, 0.8, 13.4), hull, M.Metal, true, A(0.03, 0, 0))
	put("WheelVisor", V(0, 25.1, 9.8), V(12.4, 0.35, 2.2), hull:Lerp(BLACK, 0.2), M.Metal, false, A(-0.35, 0, 0))
	put("ShipDoor", V(-2.6, 14.8, 11.4), V(3.6, 6.8, 0.4), hull:Lerp(BLACK, 0.22), M.Metal)
	put("DoorPane", V(-2.6, 16.6, 11.15), V(1.9, 1.7, 0.2), C(255, 224, 168), M.Glass)
	put("ShipLight", V(3.2, 17.6, 11.2), V(1.1, 1.1, 0.7), C(255, 214, 140), M.Neon)
	for _, x in { 3.4, -5.4 } do
		-- (a life ring on the wall: orange, and the wall in the middle of it)
		if x > 0 then
			put("LifeRing", V(x, 14.4, 11.3), V(0.5, 3.2, 3.2), C(240, 112, 48), M.SmoothPlastic, false, A(0, pi / 2, 0), { shape = CYL })
			put("RingMiddle", V(x, 14.4, 11.2), V(0.5, 1.7, 1.7), house, M.SmoothPlastic, false, A(0, pi / 2, 0), { shape = CYL })
		end
	end
	put("Funnel", V(0, 22, 27.4), V(17, 4.4, 4.4), low, M.Metal, true, A(0, 0, pi / 2), { shape = CYL })
	put("FunnelBand", V(0, 28.4, 27.4), V(1.6, 4.8, 4.8), trim, M.Metal, false, A(0, 0, pi / 2), { shape = CYL })
	put("FunnelTop", V(0, 30.6, 27.4), V(0.6, 5, 5), C(40, 40, 46), M.Metal, false, A(0, 0, pi / 2), { shape = CYL })
	-- the mast, its stays, the boom swung up out of the way, a lamp, a pennant
	put("Mast", V(0, 26.2, 7.6), V(30, 0.9, 0.9), C(92, 70, 52), M.Wood, true, A(0, 0, pi / 2), { shape = CYL })
	put("CrossTree", V(0, 34, 7.6), V(9, 0.5, 0.5), C(92, 70, 52), M.Wood, false, nil, { shape = CYL })
	put("Boom", V(0, 24.6, -2.4), V(0.6, 0.6, 22), C(92, 70, 52), M.Wood, false, A(0.62, 0, 0))
	put("MastLamp", V(0, 41.8, 7.6), V(1.3, 1.3, 1.3), C(255, 206, 120), M.Neon, false, nil, { shape = Enum.PartType.Ball })
	local function rope(a: Vector3, b: Vector3)
		put("Stay", (a + b) / 2, V(0.18, 0.18, (b - a).Magnitude), C(74, 66, 58), M.Fabric, false, CFrame.lookAt(Vector3.zero, b - a))
	end
	for s = -1, 1, 2 do
		rope(V(0, 40, 7.6), V(s * 9.4, top + 3.6, 4))
		rope(V(0, 40, 7.6), V(s * 9.2, top + 3.6, 14))
	end
	rope(V(0, 40.6, 7.6), V(0, top + 6, Boat.TIP + 0.6))
	rope(V(0, 40.6, 7.6), V(0, 31.4, 27.4))
	put("Pennant", V(0, 40, 9.7), V(0.12, 1.5, 3.6), C(255, 196, 104), M.Fabric, false, A(0, 0, 0), { wedge = true })
	-- the foredeck: a winch with its drum, the anchor by the stem, a hatch with a tarpaulin, nets and pots aft
	put("Winch", V(0, 12.4, -25.4), V(3.6, 2, 2), iron, M.Metal, true, nil, { shape = CYL })
	put("WinchFoot", V(0, 11.7, -25.4), V(4.4, 1, 1.4), iron:Lerp(BLACK, 0.3), M.Metal, true)
	put("Anchor", V(0, 13.2, -31.4), V(3, 3.6, 1.2), iron, M.Metal, false, A(0.5, 0, 0), { role = "anchor", ghost = true })
	put("Hatch", V(0, 11.8, 7.6), V(5, 1.2, 4.4), wood:Lerp(BLACK, 0.25), M.WoodPlanks, true)
	put("CrabPot", V(6.4, 12.4, 28.4), V(3.4, 2.4, 3.4), C(214, 148, 74), M.Fabric, false, A(0, 0.4, 0), { role = "crab_pot" })
	put("CrabPot", V(-6.2, 12.4, 29.4), V(3.4, 2.4, 3.4), C(92, 150, 142), M.Fabric, false, A(0, -0.3, 0), { role = "crab_pot" })
	if o.name then
		for s = -1, 1, 2 do
			local board = put("NamePlate", V(s * 10.05, 9.2, -5), V(0.3, 2.1, 12), hull:Lerp(BLACK, 0.3), M.SmoothPlastic, false, A(0, 0, s * 0.08))
			if o.sign then
				pcall(o.sign, board, if s == 1 then Enum.NormalId.Right else Enum.NormalId.Left, o.name, trim, hull:Lerp(BLACK, 0.3), Vector2.new(600, 104))
			end
		end
	end
end
-- one of the boxes she carries for a nurse: white boards, two iron bands, a cross on every side, a lid
-- (server/HunterLive/IslandActs stands them on deck; what isn't put out in time burns them)
-- (ice: a fish box full of it, a white star on each side, frost over the lid)
function Boat.box(parent: any, stands: CFrame, s: number, ice: boolean?): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = "ReliefBox"
	local function part(name: string, size: Vector3, at: CFrame, color: Color3, mat: any, solid: boolean?): BasePart
		local p = Instance.new("Part")
		p.Name, p.Anchored = name, true
		p.CanCollide, p.CanQuery, p.CanTouch = solid == true, solid == true, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = size, at, color, mat
		p.Parent = m
		return p
	end
	m.PrimaryPart = part("BoxBody", V(s, s * 0.76, s), stands * CFrame.new(0, s * 0.38, 0), if ice then C(98, 156, 186) else C(232, 232, 224), M.WoodPlanks, true)
	for _, y in { 0.12, 0.62 } do
		part("BoxBand", V(s + 0.12, 0.24, s + 0.12), stands * CFrame.new(0, s * y, 0), C(96, 104, 112), M.Metal)
	end
	local lid = part("BoxLid", V(s + 0.24, 0.34, s + 0.24), stands * CFrame.new(0, s * 0.76 + 0.17, 0), C(214, 216, 210), M.WoodPlanks)
	if ice then
		for k = 0, 4 do
			part("BoxIce", V(s * 0.34, s * 0.22, s * 0.3), stands * CFrame.new(((k * 7) % 5 / 4 - 0.5) * s * 0.7, s * 0.86, (k / 4 - 0.5) * s * 0.66) * A(k * 0.7, k * 1.9, k * 0.4), C(214, 240, 250), M.Ice)
		end
	end
	for side = 0, 3 do
		local face = stands * A(0, side * pi / 2, 0) * CFrame.new(0, s * 0.38, -s / 2 - 0.05)
		for k = 0, if ice then 2 else 1 do
			local turn = if ice then A(0, 0, k * pi / 3) else A(0, 0, k * pi / 2)
			part("BoxCross", V(s * 0.4, s * (if ice then 0.06 else 0.11), 0.1), face * turn, if ice then C(238, 248, 252) else C(52, 148, 190), M.SmoothPlastic)
		end
	end
	m.Parent = parent
	return m, lid
end
-- half the deck's width at z (where feet can be)
function Boat.half(z: number): number
	for k = 1, #LINE - 1 do
		local p, q = LINE[k], LINE[k + 1]
		if z <= p[1] and z >= q[1] then
			return p[2] + (q[2] - p[2]) * (p[1] - z) / (p[1] - q[1])
		end
	end
	return 0
end
return Boat
