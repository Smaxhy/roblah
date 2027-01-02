--[[
	THE SKYLINE'S STREAMED SETS (BitLeveling, ORIGINAL): the near ground of a view, built when the
	camera goes there and dropped a little after it leaves (BackdropSkyline keeps two at most).
	The near buildings, lamps, signals, cars and props carry the live city's world-kit roles
	(WorldRole and WorldTurn, as server/HunterLive/Map.luau sets them) under a folder marked
	ClientScene, so client/KitDresser lays the Blender meshes on them once the kit is here; without
	it they read as parts.

		Sets.make(name, B, parent, ctx) -> set   -- { folder, gates = { GateVfx }, sirens, fires, ... }
	ctx: { GateVfx (client/GateVfx or nil), lite }
	The sets: street (a shopping street down to the river, a Gate cordoned off at its end), rooftop,
	park, window, playground, harbour, hill (the lookout), and the moods' own: break (on the
	street), boss (a colossus on the horizon), sgate (a giant Gate over the river), and the
	twists': festival (lanterns, fireworks), cranes, motes.
]]

local Plan = require(script.Parent:WaitForChild("Plan"))

local Sets = {}

local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material

local DARK = rgb(40, 42, 46)
local METAL = M.Metal
local NEON_SIGNS = { rgb(255, 70, 90), rgb(80, 230, 170), rgb(90, 170, 255), rgb(255, 200, 70), rgb(240, 120, 255), rgb(255, 140, 60) }
-- the shop signs' words (generic shop kinds, no names; the Hunter ones are this game's)
local SHOP_WORDS = { "카페", "분식", "편의점", "서점", "헌터 장비", "마석 상회", "세탁소", "꽃집", "치킨", "수리점", "학원", "약국", "문구", "빵집" }

local function role(p: BasePart, name: string, turn: number?): BasePart
	p:SetAttribute("WorldRole", name)
	if turn and turn ~= 0 then
		p:SetAttribute("WorldTurn", turn)
	end
	return p
end
local function covered(p: BasePart): BasePart
	p:SetAttribute("WorldCover", true)
	return p
end
local function model(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- a vertical sign's words, one letter a line
local function vertical(s: string): string
	local out = {}
	for _, c in utf8.codes(s) do
		local ch = utf8.char(c)
		if ch ~= " " then
			table.insert(out, ch)
		end
	end
	return table.concat(out, "\n")
end

-- ── a near building, the way the live city builds one (Map.building): its mass (the facade's
-- host), window bands on the faces that show, a parapet, a roof unit, a blade sign, a shopfront
-- face: the side toward the street ("e" +X, "w" -X, "n" -Z, "s" +Z)
local FACES = {
	n = { dir = V(0, 0, -1), turn = 0 },
	s = { dir = V(0, 0, 1), turn = 180 },
	e = { dir = V(1, 0, 0), turn = -90 },
	w = { dir = V(-1, 0, 0), turn = 90 },
}
local WINDOWS = { office = "windows_office", apartment = "windows_apartment", brick = "windows_brick", shops = "windows_apartment" }
function Sets.building(B: any, parent: Instance, x: number, z: number, w: number, d: number, h: number, opts: any?): Model
	local o = opts or {}
	local rng = B.rng
	local m = model(o.name or "Building", parent)
	local look = o.look or "apartment"
	local wall = o.color or B.WALLS[rng:NextInteger(1, #B.WALLS)]
	local glass = look == "office"
	local base = B:at(x, 0, z)
	local mass = role(B:part(m, V(w, h, d), base * CFrame.new(0, h / 2, 0), wall, if glass then M.Glass else M.Concrete, { Name = "Mass", Reflectance = if glass then 0.15 else 0 }), "facade_" .. look)
	mass:SetAttribute("WorldHost", true)
	local faces = o.faces or { o.front or "e" }
	local storey = 9
	local floors = math.min(math.floor(h / storey), if B.lite then 4 else 8)
	for f = 1, floors do
		local y = f * storey - 4
		local kind = if f == 1 and look ~= "office" then "windows_shop" else WINDOWS[look] or "windows_apartment"
		for _, fk in faces do
			local F = FACES[fk]
			local ns = fk == "n" or fk == "s"
			local size = if ns then V(w + 0.2, 2.6, 0.2) else V(0.2, 2.6, d + 0.2)
			local out = F.dir * (if ns then d / 2 else w / 2)
			local band = role(B:part(m, size, base * CFrame.new(out.X, y, out.Z), rgb(30, 38, 50), M.Glass, { Name = "Band" }), kind, F.turn)
			B:window(band, if f == 1 then rgb(255, 226, 170) else nil, if f == 1 then 0.75 else 1)
		end
	end
	role(B:part(m, V(w + 1, 1, d + 1), base * CFrame.new(0, h + 0.5, 0), rgb(70, 70, 74), M.Slate, { Name = "Roof" }), "roof_parapet")
	if rng:NextNumber() < 0.6 then
		role(B:part(m, V(6, 4, 6), base * CFrame.new(rng:NextNumber(-w / 4, w / 4), h + 3, rng:NextNumber(-d / 4, d / 4)), rgb(150, 150, 154), METAL, { Name = "Unit" }), "roof_unit")
	end
	-- the shopfront: an awning, a door, the shop's lit glass
	local front = o.front or "e"
	local F = FACES[front]
	local ns = front == "n" or front == "s"
	local depth = if ns then d / 2 else w / 2
	if o.shop ~= false then
		local len = if ns then w else d
		local aw = math.min(len - 4, 18)
		local fo = F.dir * (depth + 2)
		role(B:part(m, if ns then V(aw, 0.4, 4) else V(4, 0.4, aw), base * CFrame.new(fo.X, 9, fo.Z), o.awning or NEON_SIGNS[rng:NextInteger(1, #NEON_SIGNS)]:Lerp(rgb(255, 255, 255), 0.2), M.Fabric, { Name = "Awning" }), "awning", F.turn)
		local dp = F.dir * (depth + 0.1)
		role(B:part(m, if ns then V(5, 7.5, 0.3) else V(0.3, 7.5, 5), base * CFrame.new(dp.X, 4, dp.Z), rgb(60, 80, 96), M.Glass, { Name = "Door", Transparency = 0.3 }), "door_shop", F.turn)
	end
	-- a blade sign up the street face, its words down it, lit after dark
	if o.sign ~= false and h > 22 then
		local c = NEON_SIGNS[rng:NextInteger(1, #NEON_SIGNS)]
		local tall = math.min(h * 0.5, 22)
		local along = if ns then V(w / 2 - 3, 0, 0) else V(0, 0, d / 2 - 3) * (if rng:NextNumber() < 0.5 then 1 else -1)
		local at = F.dir * (depth + 1.4) + along
		local sign = role(B:part(m, if ns then V(0.6, tall, 2.8) else V(2.8, tall, 0.6), base * CFrame.new(at.X, h * 0.5 + 4, at.Z), c, M.SmoothPlastic, { Name = "Sign" }), "sign_blade", F.turn)
		B:glow(sign, c)
		local word = o.word or SHOP_WORDS[rng:NextInteger(1, #SHOP_WORDS)]
		for _, face in (if ns then { Enum.NormalId.Right, Enum.NormalId.Left } else { Enum.NormalId.Front, Enum.NormalId.Back }) do
			local l = B:text(sign, face, vertical(word), rgb(255, 255, 255), nil, Vector2.new(60, 60 * math.max(2, utf8.len(word) or 2)))
			l.Font = Enum.Font.GothamBold
		end
	end
	-- the parts-only look of a facade (the kit's mesh draws these itself): a cornice and corners
	local trim = wall:Lerp(rgb(0, 0, 0), 0.2)
	covered(B:part(m, V(w + 1.4, 1.2, d + 1.4), base * CFrame.new(0, h - 0.4, 0), trim, M.Concrete, { Name = "Cornice" }))
	return m
end

-- a parked car, as the live city's: a body with its role, a cabin, four wheels
function Sets.car(B: any, parent: Instance, x: number, z: number, yaw: number, color: Color3, kind: string?): Model
	local m = model("Car", parent)
	local base = B:at(x, 0, z, yaw)
	role(B:part(m, V(6.4, 2.4, 13), base * CFrame.new(0, 2, 0), color, M.SmoothPlastic, { Name = "Body" }), kind or "car_sedan")
	covered(B:part(m, V(5.6, 2, 7), base * CFrame.new(0, 4, 0.6), rgb(40, 48, 60), M.Glass, { Name = "Cabin" }))
	for _, sx in { -2.9, 2.9 } do
		for _, sz in { -4.2, 4.2 } do
			local wh = role(B:part(m, V(1, 2.4, 2.4), base * CFrame.new(sx, 1.2, sz), rgb(20, 20, 22), M.SmoothPlastic, { Name = "Wheel" }), "wheel")
			wh.Shape = Enum.PartType.Cylinder
		end
	end
	return m
end

-- a lamp post (its head lit after dark, warm or the mana lamps' blue)
function Sets.lampPost(B: any, parent: Instance, x: number, z: number, facing: number)
	local m = model("Lamp", parent)
	role(B:part(m, V(0.5, 14, 0.5), B:at(x, 7.6, z), rgb(40, 42, 46), METAL, { Name = "Pole" }), "lamp_street", math.deg(facing))
	local head = B:part(m, V(1.6, 0.8, 2.6), B:at(x + math.sin(facing) * 1.4, 14.6, z + math.cos(facing) * 1.4), rgb(70, 70, 74), M.SmoothPlastic, { Name = "Head" })
	table.insert(B.reg.lamps, head)
end

local function cordon(B: any, parent: Instance, points: { Vector3 })
	local prev = nil
	for _, at in points do
		role(B:part(parent, V(0.45, 3.2, 0.45), B:at(at.X, 1.6, at.Z), rgb(196, 198, 204), METAL, { Name = "CordonPost" }), "cordon_post")
		if prev then
			local a, b = B:point(prev.X, 2.7, prev.Z), B:point(at.X, 2.7, at.Z)
			role(B:part(parent, V(0.12, 0.3, (b - a).Magnitude - 0.4), CFrame.lookAt((a + b) / 2, b), rgb(180, 30, 40), M.Fabric, { Name = "CordonBelt" }), "cordon_belt")
		end
		prev = at
	end
end

-- mana crystals: a cluster of glowing shards (the Gate's spill, or a crystal shop's window)
function Sets.crystals(B: any, parent: Instance, x: number, z: number, n: number, size: number?)
	local rng = B.rng
	local s = size or 1
	for _ = 1, n do
		local h = rng:NextNumber(2, 5) * s
		local p = role(B:part(parent, V(h * 0.35, h, h * 0.35), B:at(x + rng:NextNumber(-3, 3) * s, h * 0.4, z + rng:NextNumber(-3, 3) * s) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6.28), rng:NextNumber(-0.4, 0.4)), rgb(110, 220, 255), M.Neon, { Name = "Crystal", Transparency = 0.1 }), "crystal_shard")
		table.insert(B.reg.mana, { p = p, on = rgb(120, 230, 255), off = rgb(110, 220, 255), offMat = M.Neon, offT = 0.1 })
	end
end

-- ── the street: shops both sides, wires overhead, a Gate cordoned off where it meets the river ──
local function street(B: any, f: Instance, ctx: any): any
	local s = Plan.SETS.street
	local rng = B.rng
	local set: any = { gates = {}, sirens = {}, smoke = {}, lights = {} }
	local cx = s.x
	local z0, z1 = 300, 940 -- the river end, the far end
	-- the road, its lines, the pavements and their kerbs
	local len = z1 - z0
	local road = B:part(f, V(30, 0.4, len), B:at(cx, 0.2, (z0 + z1) / 2), rgb(46, 48, 52), M.Asphalt, { Name = "Road" })
	table.insert(B.reg.ground, road)
	for _, dx in { -0.4, 0.4 } do
		B:part(f, V(0.3, 0.1, len), B:at(cx + dx, 0.45, (z0 + z1) / 2), rgb(240, 190, 40), M.SmoothPlastic, { Name = "Centre" })
	end
	for k = 0, 6 do
		B:part(f, V(2.6, 0.1, 8), B:at(cx - 12 + k * 4, 0.45, 880), rgb(236, 236, 230), M.SmoothPlastic, { Name = "Crossing" })
	end
	for _, side in { -1, 1 } do
		B:part(f, V(10, 0.8, len), B:at(cx + side * 20, 0.4, (z0 + z1) / 2), rgb(150, 146, 138), M.Concrete, { Name = "Pavement" })
		role(B:part(f, V(0.8, 1.2, len), B:at(cx + side * 15.4, 0.2, (z0 + z1) / 2), rgb(120, 120, 120), M.Concrete, { Name = "Curb" }), "curb", 90)
	end
	-- the buildings: near ones in full, the far ones (toward the river) simpler
	local bf = Instance.new("Folder")
	bf.Name = "Buildings"
	bf.Parent = f
	for _, side in { -1, 1 } do
		local z = z1 - 10
		local i = 0
		while z > z0 + 40 do
			local d = rng:NextNumber(46, 70)
			local w = rng:NextNumber(34, 50)
			local h = rng:NextNumber(26, 64)
			local x = cx + side * (25 + w / 2)
			local near = z > 560
			if near or not B.lite then
				Sets.building(B, bf, x, z - d / 2, w, d, h, {
					front = if side < 0 then "e" else "w",
					faces = if near then { if side < 0 then "e" else "w", "s" } else { if side < 0 then "e" else "w" },
					look = if i % 3 == 0 then "brick" elseif i % 3 == 1 then "apartment" else "shops",
					sign = near or rng:NextNumber() < 0.5,
				})
			end
			z -= d + rng:NextNumber(4, 10)
			i += 1
		end
	end
	-- lamps both sides, signals at the crossing, wires on concrete poles
	local lit = 0
	for z = 900, z0 + 40, -44 do
		Sets.lampPost(B, f, cx - 17, z, math.rad(90))
		Sets.lampPost(B, f, cx + 17, z - 22, math.rad(-90))
		-- (the nearest few cast real light on the shopfronts after dark)
		if lit < (if B.lite then 2 else 5) then
			lit += 1
			for _, side in { -1, 1 } do
				local host = B:part(f, V(0.4, 0.4, 0.4), B:at(cx + side * 15, 13.5, z - (if side > 0 then 22 else 0)), rgb(0, 0, 0), M.SmoothPlastic, { Name = "LampLight", Transparency = 1 })
				local light = Instance.new("PointLight")
				light.Color = rgb(255, 206, 150)
				light.Range = 26
				light.Brightness = 0
				light.Shadows = false
				light.Parent = host
				table.insert(set.lights, light)
			end
		end
	end
	for _, side in { -1, 1 } do
		local green = side > 0
		role(B:part(f, V(0.55, 17, 0.55), B:at(cx + side * 16.5, 8.5, 872), DARK, METAL, { Name = "Signal" }), if green then "traffic_signal_green" else "traffic_signal_red", if side > 0 then 180 else 0)
		local lamp = B:part(f, V(1.2, 1.2, 0.6), B:at(cx + side * 16.5, 15, 871.4), if green then rgb(60, 255, 140) else rgb(255, 60, 50), M.Neon, { Name = "SignalLight" })
		local _ = lamp
	end
	local poles = {}
	for z = 920, z0 + 60, -56 do
		local pole = B:column(f, 0.9, 26, B:at(cx + 18.5, 13, z), rgb(170, 168, 160), M.Concrete, { Name = "UtilityPole" })
		B:part(f, V(5, 0.4, 0.4), B:at(cx + 18.5, 24, z), rgb(60, 60, 64), METAL, { Name = "Crossarm" })
		table.insert(poles, z)
		local _ = pole
	end
	-- the wires: three sagging between each pair of poles, some across the street
	if not B.lite then
		for i = 1, #poles - 1 do
			for k = -1, 1 do
				local a = B:point(cx + 18.5 + k * 2, 23.8, poles[i])
				local b = B:point(cx + 18.5 + k * 2, 23.8, poles[i + 1])
				local mid = (a + b) / 2 - Vector3.new(0, 2.2, 0)
				for _, pair in { { a, mid }, { mid, b } } do
					local p, q = pair[1], pair[2]
					B:part(f, V(0.15, 0.15, (q - p).Magnitude), CFrame.lookAt((p + q) / 2, q), rgb(20, 20, 22), M.SmoothPlastic, { Name = "Wire" })
				end
			end
			if i % 2 == 1 then
				local a = B:point(cx + 18.5, 23.5, poles[i])
				local b = B:point(cx - 25, 20, poles[i] - 6)
				B:part(f, V(0.15, 0.15, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), rgb(20, 20, 22), M.SmoothPlastic, { Name = "Wire" })
			end
		end
	end
	-- the street's furniture: parked cars, a taxi, a bus shelter, a vending machine, bins
	local cars = { { -11, 820, "car_sedan", rgb(236, 236, 236) }, { 11, 760, "car_hatch", rgb(30, 32, 36) }, { -11, 700, "car_suv", rgb(120, 124, 130) }, { 11, 900, "car_sedan", rgb(230, 140, 40) } }
	for i, c in cars do
		if (not B.lite or i <= 2) and not (ctx.arrival and c[2] < 800) then
			Sets.car(B, f, cx + c[1], c[2], 0, c[4], c[3])
		end
	end
	local taxi = B:part(f, V(2.6, 1, 0.8), B:at(cx + 11, 6.1, 900), rgb(240, 240, 200), M.SmoothPlastic, { Name = "TaxiSign" })
	B:glow(taxi, rgb(255, 236, 160))
	role(B:part(f, V(4.6, 0.5, 12), B:at(cx - 20, 7.4, 790), rgb(70, 76, 86), METAL, { Name = "Shelter" }), "bus_shelter", 90)
	local vend = role(B:part(f, V(3.2, 6.2, 2.4), B:at(cx + 22, 3.4, 850) * CFrame.Angles(0, math.rad(-90), 0), rgb(200, 40, 50), M.SmoothPlastic, { Name = "Vending" }), "vending_machine")
	local _ = vend
	role(B:part(f, V(1.5, 2.5, 1.5), B:at(cx - 18, 2, 860), rgb(46, 84, 64), METAL, { Name = "Bin" }), "trash_bin")
	role(B:part(f, V(0.9, 2.2, 0.9), B:at(cx + 17, 1.9, 740), rgb(200, 40, 34), M.SmoothPlastic, { Name = "Hydrant" }), "hydrant")
	-- the Gate at the river end, cordoned off; mana crystals at its foot; the Association's vans
	-- (before the Gates: an ordinary street)
	local gz = 650
	set.focus = B:point(cx + 4, 19, gz)
	if ctx.noGate or ctx.arrival then
		return set
	end
	if ctx.GateVfx then
		local ok, gate = pcall(ctx.GateVfx.new, f, B:at(cx + 4, 19, gz) * CFrame.Angles(0, math.rad(-8), 0), 15, { rank = 3, quality = if B.lite then "lite" else "full" })
		if ok and gate then
			gate:open(1.2)
			table.insert(set.gates, gate)
			set.streetGate = gate
		end
	end
	local ring = {}
	for k = 0, 8 do
		local a = math.rad(200 + k * 17.5)
		table.insert(ring, V(cx + 4 + math.cos(a) * 26, 0, gz + math.sin(a) * -26 + 10))
	end
	cordon(B, f, ring)
	Sets.crystals(B, f, cx - 6, gz + 4, if B.lite then 4 else 8, 1.2)
	Sets.crystals(B, f, cx + 14, gz - 2, if B.lite then 3 else 6, 1)
	for k = -1, 1, 2 do
		role(B:part(f, V(10, 3, 0.5), B:at(cx + k * 11, 2, gz + 30), if k > 0 then rgb(240, 140, 30) else rgb(240, 240, 240), M.SmoothPlastic, { Name = "Barrier" }), "barrier_panel")
	end
	local board = role(B:part(f, V(16, 4, 0.4), B:at(cx, 6, gz + 31), rgb(20, 30, 60), M.SmoothPlastic, { Name = "Warning" }), "sign_frame")
	B:text(board, Enum.NormalId.Back, "GATE ZONE  통제 구역", rgb(255, 220, 90), rgb(20, 30, 60), Vector2.new(480, 120))
	for i, at in { { -9, gz + 52 }, { 12, gz + 64 } } do
		if not B.lite or i == 1 then
			Sets.car(B, f, cx + at[1], at[2], math.rad(if i == 1 then 20 else -14), rgb(236, 238, 242), "car_van")
			local bar = B:part(f, V(4, 0.7, 1.2), B:at(cx + at[1], 5.6, at[2]) * CFrame.Angles(0, math.rad(if i == 1 then 20 else -14), 0), rgb(40, 90, 230), M.Neon, { Name = "LightBar" })
			table.insert(set.sirens, { p = bar, a = rgb(40, 90, 255), b = rgb(255, 40, 50), phase = i * 0.4, always = true })
			local stripe = B:part(f, V(6.5, 0.8, 13.1), B:at(cx + at[1], 2.4, at[2]) * CFrame.Angles(0, math.rad(if i == 1 then 20 else -14), 0), rgb(40, 90, 200), M.SmoothPlastic, { Name = "Stripe" })
			local _ = stripe
		end
	end
	set.dronesAt = B:point(cx + 4, 40, gz + 10)
	return set
end

-- ── the arrival: the same street closed off before a great Gate, where the opening is filmed. The
-- middle of the road is kept clear from the cordon (z 760) to the Gate (z 650): nothing parks,
-- drives or stands there but the actors; the vans are up on the pavements, their bars turning ──
local function arrival(B: any, f: Instance, ctx: any): any
	local own = table.clone(ctx)
	own.arrival = true
	local set = street(B, f, own)
	local s = Plan.SETS.arrival
	local cx, gz = s.x, 650
	if ctx.GateVfx then
		local ok, gate = pcall(ctx.GateVfx.new, f, B:at(cx, 20.5, gz), 20, { rank = 6, quality = if ctx.near then "full" else "lite", fine = true })
		if ok and gate then
			gate:open(0.6)
			table.insert(set.gates, gate)
			set.streetGate = gate
		end
	end
	Sets.crystals(B, f, cx - 17, gz + 5, if B.lite then 5 else 9, 1.3)
	Sets.crystals(B, f, cx + 17, gz + 4, if B.lite then 5 else 9, 1.3)
	-- the road cracked round its foot
	for k = 1, (if B.lite then 4 else 8) do
		local x, z = B.rng:NextNumber(-13, 13), gz + B.rng:NextNumber(4, 18)
		role(B:part(f, V(B.rng:NextNumber(4, 8), 0.1, B.rng:NextNumber(4, 8)), B:at(cx + x, 0.47, z) * CFrame.Angles(0, B.rng:NextNumber(0, 6), 0), rgb(24, 24, 30), M.SmoothPlastic, { Name = "Scorch" }), "scorch_mark")
		local _ = k
	end
	-- the cordon: panels at the sides, a belt across the middle a child can duck under
	local line = 760
	for _, dx in { -13.4, 13.4 } do
		role(B:part(f, V(10, 3, 0.5), B:at(cx + dx, 2, line), if dx > 0 then rgb(240, 140, 30) else rgb(240, 240, 240), M.SmoothPlastic, { Name = "Barrier" }), "barrier_panel")
	end
	cordon(B, f, { V(cx - 8, 0, line), V(cx - 2.7, 0, line), V(cx + 2.7, 0, line), V(cx + 8, 0, line) })
	local board = role(B:part(f, V(9, 3.4, 0.4), B:at(cx - 20, 4.4, line - 4) * CFrame.Angles(0, math.rad(24), 0), rgb(20, 30, 60), M.SmoothPlastic, { Name = "Warning" }), "sign_frame")
	B:text(board, Enum.NormalId.Back, "GATE ZONE", rgb(255, 220, 90), rgb(20, 30, 60), Vector2.new(480, 180))
	for i, at in { { -21, 776, 4 }, { 21, 779, -5 } } do
		local turn = math.rad(at[3])
		Sets.car(B, f, cx + at[1], at[2], turn, rgb(236, 238, 242), "car_van")
		local bar = B:part(f, V(4, 0.7, 1.2), B:at(cx + at[1], 5.6, at[2]) * CFrame.Angles(0, turn, 0), rgb(40, 90, 230), M.Neon, { Name = "LightBar" })
		table.insert(set.sirens, { p = bar, a = rgb(40, 90, 255), b = rgb(255, 40, 50), phase = i * 0.4, always = true })
	end
	set.dronesAt = nil
	set.focus = B:point(cx, 19, gz)
	return set
end

-- ── the pad: the roof of a tower over the river, at night, the whole city below. A landing circle,
-- low walls of glass, a guild's banner poles, two chairs somebody carried up ──
local function pad(B: any, f: Instance, ctx: any): any
	local s = Plan.SETS.pad
	local set: any = { gates = {}, lights = {} }
	local x, z, h = s.x, s.z, 300
	B:part(f, V(60, h, 60), B:at(x, h / 2 - 0.6, z), rgb(40, 46, 58), M.Glass, { Name = "Tower", Reflectance = 0.1 })
	B:part(f, V(64, 2, 64), B:at(x, h - 1, z), rgb(58, 60, 66), M.Concrete, { Name = "Deck" })
	B:column(f, 40, 0.3, B:at(x, h + 0.1, z), rgb(44, 48, 56), M.Asphalt, { Name = "Pad" })
	B:column(f, 34, 0.32, B:at(x, h + 0.12, z), rgb(210, 214, 220), M.SmoothPlastic, { Name = "PadRing" })
	B:column(f, 32, 0.34, B:at(x, h + 0.14, z), rgb(52, 56, 66), M.Asphalt, { Name = "PadInner" })
	for _, e in { { -5, 0, 1.6, 14 }, { 5, 0, 1.6, 14 }, { 0, 0, 8.6, 1.6 } } do
		B:part(f, V(e[3], 0.1, e[4]), B:at(x + e[1], h + 0.36, z + e[2]), rgb(210, 214, 220), M.SmoothPlastic, { Name = "Mark" })
	end
	-- the edge: glass between slim posts, a warm line of light along its foot
	for _, e in { { 0, -31, 62, false }, { 0, 31, 62, false }, { -31, 0, 62, true }, { 31, 0, 62, true } } do
		local size = if e[4] then V(0.3, 3, e[3]) else V(e[3], 3, 0.3)
		B:part(f, size, B:at(x + e[1], h + 1.7, z + e[2]), rgb(150, 180, 210), M.Glass, { Name = "Rail", Transparency = 0.72 })
		local strip = B:part(f, if e[4] then V(0.4, 0.25, e[3]) else V(e[3], 0.25, 0.4), B:at(x + e[1] * 0.985, h + 0.35, z + e[2] * 0.985), rgb(255, 206, 140), M.SmoothPlastic, { Name = "Strip" })
		B:glow(strip, rgb(255, 206, 140), 0.1)
	end
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local lamp = B:part(f, V(0.7, 0.5, 0.7), B:at(x + math.cos(a) * 21.5, h + 0.4, z + math.sin(a) * 21.5), rgb(90, 200, 255), M.SmoothPlastic, { Name = "PadLight" })
		B:glow(lamp, rgb(110, 210, 255))
	end
	-- banner poles at the back, the stair's little house, two chairs and a crate between them
	for _, dx in { -20, 20 } do
		B:part(f, V(0.4, 20, 0.4), B:at(x + dx, h + 10, z + 27), rgb(60, 62, 68), METAL, { Name = "Pole" })
		B:part(f, V(5, 12, 0.2), B:at(x + dx + (if dx > 0 then -2.8 else 2.8), h + 13.6, z + 27), rgb(44, 52, 78), M.Fabric, { Name = "Banner" })
	end
	B:part(f, V(12, 9, 9), B:at(x - 22, h + 4.5, z + 24), rgb(120, 124, 132), M.Concrete, { Name = "Stair" })
	local door = B:part(f, V(4, 7, 0.3), B:at(x - 22, h + 3.6, z + 19.4), rgb(50, 60, 76), METAL, { Name = "StairDoor" })
	local _ = door
	local over = B:part(f, V(4, 0.3, 0.6), B:at(x - 22, h + 7.6, z + 19.2), rgb(255, 222, 170), M.SmoothPlastic, { Name = "DoorLight" })
	B:glow(over, rgb(255, 222, 170))
	set.focus = B:point(x, h, z)
	set.floor = h + 0.3
	local _c = ctx
	return set
end

-- ── the rooftop: an old block's roof west of downtown, before dawn. The camera stands at its
-- north-east corner over a sea of lower roofs, the towers beyond; the roof's own things (a
-- rooftop room, tanks, laundry, pots) are behind it or at the edge of the shot ──
local function rooftop(B: any, f: Instance, ctx: any): any
	local s = Plan.SETS.rooftop
	local rng = B.rng
	local set: any = { gates = {} }
	local h = 70
	local x, z = s.x + 6, s.z + 16
	Sets.building(B, f, x, z, 70, 56, h, { look = "brick", front = "n", faces = { "n", "e" }, sign = false, shop = false, color = rgb(150, 110, 92) })
	-- the low walls round the roof
	for _, e in { { 0, -28, 70, 1 }, { 0, 28, 70, 1 }, { -35, 0, 1, 56 }, { 35, 0, 1, 56 } } do
		B:part(f, V(math.max(1, e[3]), 3, math.max(1, e[4])), B:at(x + e[1], h + 1.5, z + e[2]), rgb(160, 150, 140), M.Concrete, { Name = "Parapet" })
	end
	B:part(f, V(69, 0.4, 55), B:at(x, h + 0.2, z), rgb(70, 120, 90), M.SmoothPlastic, { Name = "RoofPaint" })
	-- the rooftop room (a little house on the roof, its window lit)
	local room = model("RoofRoom", f)
	B:part(room, V(16, 9, 12), B:at(x - 18, h + 4.5, z + 12), rgb(226, 220, 206), M.Concrete, { Name = "Room" })
	B:part(room, V(18, 1, 14), B:at(x - 18, h + 9.5, z + 12) * CFrame.Angles(0, 0, math.rad(-4)), rgb(60, 130, 90), M.CorrodedMetal, { Name = "RoomRoof" })
	local win = B:part(room, V(5, 3, 0.3), B:at(x - 14, h + 5, z + 5.9), rgb(40, 44, 50), M.Glass, { Name = "RoomWindow" })
	B:window(win, rgb(255, 214, 150), 0.2)
	B:part(room, V(3, 7, 0.3), B:at(x - 22, h + 3.6, z + 5.9), rgb(70, 90, 120), M.SmoothPlastic, { Name = "RoomDoor" })
	-- tanks (the green and blue rooftop tanks), units, a dish, an antenna
	for i, t in { { -22, 22, rgb(70, 150, 90) }, { -8, 21, rgb(70, 120, 190) } } do
		if not B.lite or i == 1 then
			B:column(f, 6, 7, B:at(x + t[1], h + 3.6, z + t[2]), t[3], M.SmoothPlastic, { Name = "Tank" })
		end
	end
	for _, u in { { -26, -4 }, { -14, 0 }, { 6, 18 } } do
		role(B:part(f, V(5, 3.6, 4), B:at(x + u[1], h + 1.8, z + u[2]), rgb(196, 198, 200), METAL, { Name = "Unit" }), "roof_unit")
	end
	B:column(f, 5, 0.4, B:at(x - 28, h + 4, z + 22) * CFrame.Angles(0, math.rad(-30), math.rad(-35)), rgb(220, 222, 226), METAL, { Name = "Dish" })
	B:part(f, V(0.3, 16, 0.3), B:at(x + 30, h + 8, z - 24), rgb(60, 62, 66), METAL, { Name = "Antenna" })
	-- the laundry line and the pots of the roof garden (the pots along the north wall, at the
	-- shot's left)
	local la, lb = B:point(x + 2, h + 5.2, z + 8), B:point(x + 20, h + 5.2, z + 8)
	for _, p in { la, lb } do
		B:part(f, V(0.3, 5.2, 0.3), CFrame.new(p - Vector3.new(0, 2.6, 0)), rgb(120, 120, 124), METAL, { Name = "LinePost" })
	end
	B:part(f, V(0.1, 0.1, (lb - la).Magnitude), CFrame.lookAt((la + lb) / 2, lb), rgb(220, 220, 220), M.SmoothPlastic, { Name = "Line" })
	for k, c in { rgb(240, 240, 236), rgb(120, 160, 220), rgb(230, 190, 90) } do
		local at = la:Lerp(lb, k / 4)
		B:part(f, V(0.1, 3, 2.6), CFrame.lookAt(at - Vector3.new(0, 1.5, 0), lb - Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, math.rad(90), 0), c, M.Fabric, { Name = "Laundry" })
	end
	for k = 0, (if B.lite then 2 else 5) do
		role(B:part(f, V(3, 2, 3), B:at(x + 16 - k * 4.2, h + 1, z - 25), rgb(150, 90, 60), M.SmoothPlastic, { Name = "Pot" }), "planter")
		role(B:ball(f, 3.4, B:at(x + 16 - k * 4.2, h + 3.2, z - 25), rgb(64, 116, 58), M.Grass, { Name = "Plant" }), "shrub")
	end
	-- the neighbours' roofs below, out toward the towers (north-east): lower than this one, a tank
	-- on some, a sign lit on one or two
	local around = if B.lite then 6 else 12
	for k = 1, around do
		local a = math.rad(-125 + (k - 0.5) * 110 / around) + rng:NextNumber(-0.08, 0.08)
		local r = rng:NextNumber(66, 150)
		local nh = h - rng:NextNumber(10, 30)
		local nx, nz = x + 26 + math.cos(a) * r, z - 24 + math.sin(a) * r
		Sets.building(B, f, nx, nz, rng:NextNumber(30, 46), rng:NextNumber(30, 46), nh, { look = if k % 2 == 0 then "brick" else "apartment", front = "s", faces = { "s", "w" }, shop = false, sign = rng:NextNumber() < 0.3 })
		if rng:NextNumber() < 0.5 then
			B:column(f, 5, 6, B:at(nx + rng:NextNumber(-8, 8), nh + 3, nz + rng:NextNumber(-8, 8)), if k % 3 == 0 then rgb(70, 120, 190) else rgb(70, 150, 90), M.SmoothPlastic, { Name = "Tank" })
		end
	end
	set.focus = B:point(x, h, z)
	local _ = ctx
	return set
end

-- ── the riverside park: the railing on the water, benches, trees, the bike path ──
local function park(B: any, f: Instance, ctx: any): any
	local s = Plan.SETS.park
	local set: any = { gates = {} }
	local x0, x1 = s.x - 160, s.x + 200
	local zRail = 196
	for x = x0, x1, 12 do
		B:part(f, V(0.4, 3.2, 0.4), B:at(x, 1.6, zRail), rgb(70, 74, 80), METAL, { Name = "RailPost" })
	end
	B:part(f, V(x1 - x0, 0.4, 0.4), B:at((x0 + x1) / 2, 3.2, zRail), rgb(90, 94, 100), METAL, { Name = "Rail" })
	B:part(f, V(x1 - x0, 0.3, 0.3), B:at((x0 + x1) / 2, 1.8, zRail), rgb(90, 94, 100), METAL, { Name = "Rail" })
	B:part(f, V(x1 - x0, 0.3, 6), B:at((x0 + x1) / 2, 0.5, 222), rgb(70, 110, 170), M.SmoothPlastic, { Name = "BikePath" })
	for x = x0 + 20, x1, if B.lite then 80 else 46 do
		Sets.lampPost(B, f, x, 212, math.rad(180))
	end
	for k, x in { s.x - 120, s.x + 30, s.x + 150 } do
		if not B.lite or k ~= 2 then
			role(B:part(f, V(10, 1.6, 3), B:at(x, 0.8, 228), rgb(110, 80, 56), M.Wood, { Name = "Bench" }), "bench_park")
		end
	end
	-- (the trees stand clear of where the riverside view's camera glides)
	for k, dx in { -260, 150, -180, 230, 300, -150, 360, 420 } do
		if B.lite and k > 4 then
			break
		end
		local tx = s.x + dx + B.rng:NextNumber(-8, 8)
		local tz = 236 + B.rng:NextNumber(0, 10)
		local tree = model("Tree", f)
		role(B:column(tree, 1.6, 9, B:at(tx, 4.5, tz), rgb(90, 66, 46), M.Wood, { Name = "Trunk" }), "tree_trunk")
		for j = 0, 1 do
			role(B:ball(tree, 9 - j * 2, B:at(tx + B.rng:NextNumber(-1, 1), 10 + j * 3, tz), rgb(60 + j * 10, 116 + j * 10, 60), M.Grass, { Name = "Leaves" }), "foliage")
		end
	end
	set.focus = B:point(s.x, 2, zRail)
	local _ = ctx
	return set
end

-- ── the window: the frame of a tall room's glass, high over the south bank ──
local function window(B: any, f: Instance, ctx: any): any
	local s = Plan.SETS.window
	local set: any = { gates = {} }
	local x, y, z = s.x, 228, s.z - 10
	local frame = rgb(24, 26, 30)
	-- the room: floor to ceiling glass, a dark floor, a sofa's back, a lamp
	B:part(f, V(90, 3, 60), B:at(x, y - 1.5, z + 30), rgb(52, 48, 46), M.Wood, { Name = "Floor" })
	B:part(f, V(90, 2, 60), B:at(x, y + 22, z + 30), rgb(210, 206, 200), M.SmoothPlastic, { Name = "Ceiling" })
	B:part(f, V(22, 3.2, 3), B:at(x - 14, y + 1.6, z + 18), rgb(70, 64, 70), M.Fabric, { Name = "Sofa" })
	B:part(f, V(22, 1.4, 6), B:at(x - 14, y + 0.7, z + 21), rgb(80, 74, 80), M.Fabric, { Name = "Seat" })
	B:part(f, V(0.4, 9, 0.4), B:at(x + 20, y + 4.5, z + 14), rgb(40, 40, 44), METAL, { Name = "LampStand" })
	local shade = B:part(f, V(2.4, 2, 2.4), B:at(x + 20, y + 9.5, z + 14), rgb(240, 220, 180), M.SmoothPlastic, { Name = "LampShade" })
	B:glow(shade, rgb(255, 214, 160), 0.1)
	B:part(f, V(90, 1.2, 1.2), B:at(x, y + 0.6, z), frame, METAL, { Name = "Sill" })
	B:part(f, V(90, 1, 1), B:at(x, y + 14, z), frame, METAL, { Name = "Transom" })
	for _, dx in { -36, -12, 12, 36 } do
		B:part(f, V(1.2, 22, 1.2), B:at(x + dx, y + 10, z), frame, METAL, { Name = "Mullion" })
	end
	role(B:part(f, V(3, 2.4, 3), B:at(x - 30, y + 1.2, z + 4), rgb(230, 230, 226), M.SmoothPlastic, { Name = "Pot" }), "planter")
	role(B:ball(f, 3.6, B:at(x - 30, y + 4, z + 4), rgb(60, 110, 60), M.Grass, { Name = "Plant" }), "shrub")
	set.focus = B:point(x, y + 8, z)
	local _ = ctx
	return set
end

-- ── the playground among the estate's slabs ──
local function playground(B: any, f: Instance, ctx: any): any
	local s = Plan.SETS.playground
	local set: any = { gates = {} }
	local x, z = s.x, s.z
	B:part(f, V(70, 0.6, 60), B:at(x + 10, 0.3, z - 20), rgb(196, 120, 90), M.SmoothPlastic, { Name = "SoftFloor" })
	-- the slide: a tower, steps, the slide down
	B:part(f, V(6, 6, 6), B:at(x + 20, 3, z - 30), rgb(240, 200, 60), M.SmoothPlastic, { Name = "SlideTower" })
	B:part(f, V(7, 0.6, 7), B:at(x + 20, 9, z - 30), rgb(220, 70, 70), M.SmoothPlastic, { Name = "SlideRoof" })
	B:wedge(f, V(3.6, 6, 12), B:at(x + 20, 3, z - 21) * CFrame.Angles(0, math.pi, 0), rgb(70, 160, 220), M.SmoothPlastic, { Name = "Slide" })
	-- the swings
	for _, sx in { -1, 1 } do
		B:part(f, V(0.5, 9, 0.5), B:at(x - 10 + sx * 7, 4.5, z - 16), rgb(70, 140, 200), METAL, { Name = "SwingLeg" })
	end
	B:part(f, V(15, 0.5, 0.5), B:at(x - 10, 9, z - 16), rgb(70, 140, 200), METAL, { Name = "SwingBar" })
	for _, sx in { -3, 3 } do
		B:part(f, V(2.4, 0.3, 1.2), B:at(x - 10 + sx, 2.6, z - 16), rgb(240, 200, 60), M.SmoothPlastic, { Name = "Seat" })
		B:part(f, V(0.12, 6.4, 0.12), B:at(x - 10 + sx, 5.8, z - 16), rgb(150, 150, 154), METAL, { Name = "Chain" })
	end
	B:part(f, V(14, 0.8, 14), B:at(x + 2, 0.5, z - 44), rgb(226, 206, 150), M.Sand, { Name = "Sandpit" })
	role(B:part(f, V(10, 1.6, 3), B:at(x - 20, 0.8, z - 40), rgb(110, 80, 56), M.Wood, { Name = "Bench" }), "bench_park")
	for k, t in { { -30, -10 }, { 40, -6 }, { 34, -52 } } do
		if not B.lite or k == 1 then
			local tree = model("Tree", f)
			role(B:column(tree, 1.4, 8, B:at(x + t[1], 4, z + t[2]), rgb(90, 66, 46), M.Wood, { Name = "Trunk" }), "tree_trunk")
			role(B:ball(tree, 9, B:at(x + t[1], 10, z + t[2]), rgb(70, 126, 64), M.Grass, { Name = "Leaves" }), "foliage")
		end
	end
	Sets.lampPost(B, f, x + 30, z - 12, math.rad(180))
	set.focus = B:point(x, 4, z - 30)
	local _ = ctx
	return set
end

-- ── the harbour where the river meets the sea: cranes, containers, a ship, a lighthouse ──
local function harbour(B: any, f: Instance, ctx: any): any
	local s = Plan.SETS.harbour
	local rng = B.rng
	local set: any = { gates = {} }
	local x, z = s.x, s.z
	B:part(f, V(800, 3, 260), B:at(x + 100, 0, z + 20), rgb(130, 132, 134), M.Concrete, { Name = "Quay" })
	local colors = { rgb(200, 70, 50), rgb(40, 110, 170), rgb(220, 170, 40), rgb(60, 140, 90), rgb(180, 180, 184), rgb(150, 60, 120) }
	local stacks = if B.lite then 8 else 18
	for k = 1, stacks do
		local cxk = x - 120 + (k % 6) * 46 + rng:NextNumber(-3, 3)
		local czk = z - 30 + math.floor(k / 6) * 26
		local levels = rng:NextInteger(1, 3)
		for l = 0, levels - 1 do
			role(B:part(f, V(20, 8.5, 8), B:at(cxk, 5.8 + l * 8.6, czk), colors[rng:NextInteger(1, #colors)], M.CorrodedMetal, { Name = "Container" }), "shipping_container")
		end
	end
	-- two gantry cranes on the quay's edge, booms out over the water
	for k = 0, (if B.lite then 0 else 1) do
		local m = model("Crane", f)
		local cxk = x + 160 + k * 110
		local red, white = rgb(200, 50, 40), rgb(230, 230, 230)
		for _, dz in { -14, 14 } do
			for _, dx in { -10, 10 } do
				role(B:part(m, V(3, 90, 3), B:at(cxk + dx, 46, z - 80 + dz), if k == 0 then red else white, METAL, { Name = "Leg" }), "crane_mast")
			end
		end
		role(B:part(m, V(4, 5, 150), B:at(cxk, 92, z - 130), if k == 0 then white else red, METAL, { Name = "Boom" }), "crane_jib", 90)
		B:blinker(B:part(m, V(2, 2, 2), B:at(cxk, 96, z - 204), rgb(255, 40, 36), M.Neon, { Name = "Aviation" }))
	end
	-- the ship moored along the quay
	B:part(f, V(220, 22, 34), B:at(x + 200, 6, z - 165), rgb(40, 52, 90), M.SmoothPlastic, { Name = "Hull" })
	B:part(f, V(30, 26, 30), B:at(x + 290, 30, z - 165), rgb(236, 236, 236), M.SmoothPlastic, { Name = "Bridge" })
	local bw = B:part(f, V(30.4, 2.4, 30.4), B:at(x + 290, 36, z - 165), rgb(40, 50, 60), M.Glass, { Name = "BridgeWindows" })
	B:window(bw, rgb(255, 226, 170), 0.3)
	for k = 0, (if B.lite then 3 else 7) do
		role(B:part(f, V(20, 8.5, 8), B:at(x + 120 + k * 21, 21.5, z - 165 + (k % 2) * 9 - 4), colors[(k % #colors) + 1], M.CorrodedMetal, { Name = "Container" }), "shipping_container")
	end
	-- the lighthouse on the breakwater
	B:part(f, V(14, 4, 300), B:at(x - 360, 1, z - 240), rgb(150, 150, 150), M.Concrete, { Name = "Breakwater" })
	for k = 0, 4 do
		B:column(f, 10 - k * 0.6, 8, B:at(x - 360, 7 + k * 8, z - 380), if k % 2 == 0 then rgb(230, 230, 230) else rgb(200, 50, 50), M.SmoothPlastic, { Name = "Lighthouse" })
	end
	local beacon = B:ball(f, 6, B:at(x - 360, 50, z - 380), rgb(255, 240, 200), M.SmoothPlastic, { Name = "Beacon" })
	B:glow(beacon, rgb(255, 236, 180))
	set.focus = B:point(x, 10, z)
	local _ = ctx
	return set
end

-- ── the hill's lookout: its railing, a lamp, a bench, a viewing scope ──
local function hill(B: any, f: Instance, ctx: any): any
	local s = Plan.SETS.hill
	local H = Plan.HILL
	local set: any = { gates = {} }
	local function groundY(x: number, z: number): number
		local R = H.r
		local r2 = (x - H.x) ^ 2 + (z - H.z) ^ 2
		return H.top - R + math.sqrt(math.max(0, R * R - r2))
	end
	local x, z = s.x, s.z
	local y = groundY(x, z)
	B:part(f, V(60, 1.2, 26), B:at(x, y + 0.2, z), rgb(150, 140, 124), M.Wood, { Name = "Deck" })
	for dx = -28, 28, 7 do
		B:part(f, V(0.4, 3.4, 0.4), B:at(x + dx, y + 2.3, z - 12.5), rgb(60, 62, 66), METAL, { Name = "RailPost" })
	end
	B:part(f, V(58, 0.4, 0.4), B:at(x, y + 4, z - 12.5), rgb(80, 82, 86), METAL, { Name = "Rail" })
	Sets.lampPost(B, f, x - 26, z - 8, math.rad(180))
	role(B:part(f, V(10, 1.6, 3), B:at(x + 12, y + 1.6, z + 6), rgb(110, 80, 56), M.Wood, { Name = "Bench" }), "bench_park")
	B:part(f, V(0.6, 4, 0.6), B:at(x - 8, y + 2.8, z - 9), rgb(60, 62, 66), METAL, { Name = "ScopePost" })
	B:part(f, V(1.6, 1.4, 3), B:at(x - 8, y + 5.2, z - 9.4) * CFrame.Angles(math.rad(-10), 0, 0), rgb(60, 110, 170), METAL, { Name = "Scope" })
	for k, t in { { -40, 8 }, { 40, -4 } } do
		if not B.lite or k == 1 then
			local tree = model("Tree", f)
			local ty = groundY(x + t[1], z + t[2])
			role(B:column(tree, 2, 12, B:at(x + t[1], ty + 6, z + t[2]), rgb(90, 66, 46), M.Wood, { Name = "Trunk" }), "tree_trunk")
			role(B:ball(tree, 16, B:at(x + t[1], ty + 16, z + t[2]), rgb(52, 96, 54), M.Grass, { Name = "Leaves" }), "foliage")
		end
	end
	set.focus = B:point(x, y, z)
	local _ = ctx
	return set
end

-- ── a Dungeon Break on the street: the road torn up, a wreck, smoke, fire, sirens ──
local function breakSet(B: any, f: Instance, ctx: any): any
	local s = Plan.SETS.street
	local rng = B.rng
	local set: any = { gates = {}, sirens = {}, fires = {} }
	local cx = s.x
	-- the road broken open in front of the Gate
	for k = 1, (if B.lite then 4 else 7) do
		local z = 690 + k * 11 + rng:NextNumber(-3, 3)
		B:part(f, V(rng:NextNumber(8, 14), 1.2, rng:NextNumber(6, 10)), B:at(cx + rng:NextNumber(-10, 10), 0.8, z) * CFrame.Angles(math.rad(rng:NextNumber(-22, 22)), rng:NextNumber(0, 6), math.rad(rng:NextNumber(-22, 22))), rgb(52, 54, 58), M.Asphalt, { Name = "Slab" })
	end
	for k = 1, (if B.lite then 4 else 9) do
		role(B:part(f, V(1, 1, 1) * rng:NextNumber(1.6, 3.6), B:at(cx + rng:NextNumber(-14, 14), 0.9, 680 + rng:NextNumber(0, 90)) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)), rgb(120, 116, 110), M.Concrete, { Name = "Rubble" }), "rubble_chunk")
	end
	for k = 1, 3 do
		role(B:part(f, V(rng:NextNumber(8, 14), 0.1, rng:NextNumber(8, 14)), B:at(cx + rng:NextNumber(-10, 10), 0.46, 700 + k * 18) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), rgb(24, 22, 22), M.SmoothPlastic, { Name = "Scorch" }), "scorch_mark")
	end
	local wreck = role(B:part(f, V(6.4, 3, 13), B:at(cx - 6, 2.2, 744) * CFrame.Angles(math.rad(12), math.rad(38), math.rad(-16)), rgb(60, 56, 54), M.CorrodedMetal, { Name = "Wreck" }), "car_wreck")
	role(B:part(f, V(0.5, 14, 0.5), B:at(cx + 13, 1.2, 760) * CFrame.Angles(math.rad(80), math.rad(20), 0), rgb(40, 42, 46), METAL, { Name = "FallenLamp" }), "lamp_fallen")
	for k = -1, 1, 2 do
		role(B:part(f, V(10, 3.2, 2), B:at(cx + k * 9, 1.6, 800) * CFrame.Angles(0, math.rad(k * 10), 0), rgb(220, 220, 214), M.Concrete, { Name = "Jersey" }), "barrier_jersey")
	end
	role(B:part(f, V(30, 0.4, 0.1), B:at(cx, 3, 806), rgb(250, 210, 40), M.Fabric, { Name = "Tape" }), "tape_barrier")
	-- the emergency vehicles, their bars flashing
	local vans = { { -10, 830, -25, rgb(236, 238, 242), "car_police" }, { 10, 850, 30, rgb(200, 40, 36), "car_van" } }
	for i, v in vans do
		if not B.lite or i == 1 then
			Sets.car(B, f, cx + v[1], v[2], math.rad(v[3]), v[4], v[5])
			local bar = B:part(f, V(4, 0.7, 1.2), B:at(cx + v[1], 5.6, v[2]) * CFrame.Angles(0, math.rad(v[3]), 0), rgb(255, 40, 50), M.Neon, { Name = "LightBar" })
			table.insert(set.sirens, { p = bar, a = rgb(255, 40, 50), b = rgb(40, 90, 255), phase = i * 0.37 })
		end
	end
	-- smoke rising from the wreck, the Gate and a shopfront on fire
	local function smoke(at: Vector3, big: number)
		local host = B:part(f, V(4, 1, 4), CFrame.new(at), rgb(0, 0, 0), M.SmoothPlastic, { Name = "SmokeSource", Transparency = 1 })
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Color = ColorSequence.new(rgb(46, 44, 46), rgb(96, 92, 96))
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6 * big), NumberSequenceKeypoint.new(1, 30 * big) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) })
		pe.Lifetime = NumberRange.new(7, 10)
		pe.Speed = NumberRange.new(6, 10)
		pe.SpreadAngle = Vector2.new(12, 12)
		pe.Acceleration = Vector3.new(2, 1.2, 0)
		pe.Rate = if B.lite then 3 else 6
		pe.RotSpeed = NumberRange.new(-20, 20)
		pe.Rotation = NumberRange.new(0, 360)
		pe.LightInfluence = 1
		pe.Parent = host
	end
	smoke(B:point(cx - 6, 4, 744), 1)
	smoke(B:point(cx + 30, 12, 700), 1.3)
	if not B.lite then
		smoke(B:point(cx - 34, 30, 620), 1.8)
	end
	local fire = B:part(f, V(10, 6, 0.6), B:at(cx + 25.2, 4, 700) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 120, 30), M.SmoothPlastic, { Name = "Fire", Transparency = 1 })
	local fe = Instance.new("ParticleEmitter")
	fe.Texture = "rbxasset://textures/particles/fire_main.dds"
	fe.Color = ColorSequence.new(rgb(255, 200, 80), rgb(255, 70, 20))
	fe.LightEmission = 1
	fe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 1) })
	fe.Lifetime = NumberRange.new(0.8, 1.3)
	fe.Speed = NumberRange.new(5, 9)
	fe.Rate = 26
	fe.Parent = fire
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 130, 50)
	light.Range = 40
	light.Brightness = 3
	light.Parent = fire
	table.insert(set.fires, { p = fire, light = light })
	set.focus = B:point(cx + 4, 19, 650)
	set.dronesAt = B:point(cx + 4, 50, 700)
	local _ = ctx
	local _w = wreck
	return set
end

-- ── a world boss: a colossus standing in the haze past the north-west hills ──
local function boss(B: any, f: Instance, ctx: any): any
	local set: any = { gates = {} }
	local x, z = -1400, -1850
	local stone = rgb(24, 22, 30)
	local base = B:at(x, 0, z, math.rad(-20))
	local function p(size: Vector3, cf: CFrame, name: string, color: Color3?, mat: Enum.Material?): BasePart
		return B:part(f, size, base * cf, color or stone, mat or M.Slate, { Name = name })
	end
	for _, s in { -1, 1 } do
		p(V(150, 520, 170), CFrame.new(s * 120, 260, 0) * CFrame.Angles(0, 0, math.rad(s * 3)), "Leg")
		p(V(120, 440, 130), CFrame.new(s * 330, 600, 10) * CFrame.Angles(math.rad(-6), 0, math.rad(s * 10)), "Arm")
		p(V(180, 130, 200), CFrame.new(s * 250, 860, 0), "Shoulder")
		B:wedge(f, V(60, 150, 90), base * CFrame.new(s * 260, 990, -20), stone, M.Slate, { Name = "Spike" })
		p(V(26, 230, 26), CFrame.new(s * 90, 1130, 0) * CFrame.Angles(0, 0, math.rad(s * -28)), "Horn")
	end
	p(V(440, 420, 230), CFrame.new(0, 700, 0), "Torso")
	p(V(160, 160, 160), CFrame.new(0, 990, -10), "Head")
	local core = p(V(90, 90, 10), CFrame.new(0, 740, 118), "Core", rgb(190, 70, 255), M.Neon)
	local _ = core
	for _, s in { -1, 1 } do
		p(V(48, 16, 6), CFrame.new(s * 40, 1000, 82), "Eye", rgb(255, 70, 60), M.Neon)
	end
	local mist = B:part(f, V(700, 10, 400), base * CFrame.new(0, 40, 0), rgb(0, 0, 0), M.SmoothPlastic, { Name = "MistSource", Transparency = 1 })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(rgb(90, 60, 130), rgb(40, 30, 60))
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 120), NumberSequenceKeypoint.new(1, 320) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(10, 14)
	pe.Speed = NumberRange.new(20, 40)
	pe.Rate = 2
	pe.Parent = mist
	set.focus = B:point(x, 800, z)
	local _c = ctx
	return set
end

-- ── an S-rank Gate: a giant one standing over the river ──
local function sgate(B: any, f: Instance, ctx: any): any
	local set: any = { gates = {} }
	if ctx.GateVfx then
		local cf = CFrame.lookAt(B:point(0, 330, -60), B:point(-80, 300, 900))
		local ok, gate = pcall(ctx.GateVfx.new, f, cf, 230, { rank = 6, quality = if B.lite then "lite" else "full", thick = 16, split = 4 })
		if ok and gate then
			gate:open(2.4)
			table.insert(set.gates, gate)
		end
	end
	-- its light on the water
	for k = -2, 2 do
		B:reflection(f, k * 40, 0, 360, 14, rgb(90, 160, 255))
	end
	set.focus = B:point(0, 330, -60)
	set.helisAt = B:point(0, 330, -60)
	return set
end

-- ── the festival: lanterns along both banks, fireworks over the river ──
local function festival(B: any, f: Instance, ctx: any): any
	local set: any = { gates = {}, fireworks = nil }
	local colors = { rgb(255, 196, 110), rgb(120, 200, 255), rgb(255, 130, 190), rgb(255, 230, 120) }
	local n = if B.lite then 16 else 40
	for k = 0, n - 1 do
		local side = if k % 2 == 0 then -1 else 1
		local x = -1400 + (k / n) * 2900
		local lantern = B:ball(f, 3.2, B:at(x, 9, side * 205), colors[(k % #colors) + 1], M.Neon, { Name = "Lantern" })
		local _ = lantern
	end
	local host = B:part(f, V(1, 1, 1), B:at(0, 320, -40), rgb(0, 0, 0), M.SmoothPlastic, { Name = "Fireworks", Transparency = 1 })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(rgb(255, 220, 120), rgb(120, 190, 255))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 7), NumberSequenceKeypoint.new(1, 2) })
	pe.Transparency = NumberSequence.new(0, 1)
	pe.Lifetime = NumberRange.new(1.4, 2)
	pe.Speed = NumberRange.new(50, 80)
	pe.Drag = 1.6
	pe.Acceleration = Vector3.new(0, -20, 0)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rate = 0
	pe.Parent = host
	set.fireworks = { host = host, emitter = pe }
	local _ = ctx
	return set
end

-- ── a booming city: cranes over towers going up ──
local function cranes(B: any, f: Instance, ctx: any): any
	local set: any = { gates = {} }
	local sites = { { 900, -560, 210 }, { -650, -820, 260 }, { 1400, -1000, 190 } }
	for k, site in sites do
		if B.lite and k > 2 then
			break
		end
		local x, z, h = site[1], site[2], site[3]
		local m = model("Crane", f)
		-- the tower going up: its floors' slabs and a skeleton of columns
		for y = 0, h - 30, 30 do
			B:part(m, V(44, 2, 44), B:at(x, y + 30, z), rgb(150, 150, 146), M.Concrete, { Name = "FloorSlab" })
		end
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				role(B:part(m, V(2, h - 30, 2), B:at(x + sx * 20, (h - 30) / 2 + 15, z + sz * 20), rgb(200, 160, 40), METAL, { Name = "Scaffold" }), "scaffold_pole")
			end
		end
		role(B:part(m, V(4, h + 60, 4), B:at(x + 30, (h + 60) / 2, z), rgb(230, 200, 40), METAL, { Name = "Mast" }), "crane_mast")
		role(B:part(m, V(120, 4, 4), B:at(x + 50, h + 58, z), rgb(230, 200, 40), METAL, { Name = "Jib" }), "crane_jib")
		B:blinker(B:part(m, V(2.4, 2.4, 2.4), B:at(x + 30, h + 64, z), rgb(255, 40, 36), M.Neon, { Name = "Aviation" }))
	end
	local _ = ctx
	return set
end

-- ── an awakening wave, a mana boom: motes of mana rising over the city ──
local function motes(B: any, f: Instance, ctx: any): any
	local set: any = { gates = {} }
	local host = B:part(f, V(2000, 10, 1400), B:at(0, 60, -700), rgb(0, 0, 0), M.SmoothPlastic, { Name = "Motes", Transparency = 1 })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(rgb(120, 220, 255), rgb(190, 160, 255))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 0) })
	pe.Lifetime = NumberRange.new(8, 12)
	pe.Speed = NumberRange.new(6, 14)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.SpreadAngle = Vector2.new(20, 20)
	pe.Rate = if B.lite then 20 else 50
	pe.Parent = host
	local _ = ctx
	return set
end

local MAKERS = {
	street = street,
	arrival = arrival,
	pad = pad,
	rooftop = rooftop,
	park = park,
	window = window,
	playground = playground,
	harbour = harbour,
	hill = hill,
	["break"] = breakSet,
	boss = boss,
	sgate = sgate,
	festival = festival,
	cranes = cranes,
	motes = motes,
}
Sets.NAMES = {}
for name in MAKERS do
	table.insert(Sets.NAMES, name)
end
table.sort(Sets.NAMES)

function Sets.make(name: string, B: any, parent: Instance, ctx: any): any?
	local maker = MAKERS[name]
	if not maker then
		return nil
	end
	local f = Instance.new("Folder")
	f.Name = "Set_" .. name
	-- (client/KitDresser dresses what the client built itself, its parts hidden for the meshes)
	f:SetAttribute("ClientScene", true)
	local ok, set = pcall(maker, B, f, ctx or {})
	if not ok then
		f:Destroy()
		warn("[BitLeveling] skyline set " .. name .. " failed: " .. tostring(set))
		return nil
	end
	set.name = name
	set.folder = f
	f.Parent = parent
	return set
end

function Sets.drop(set: any)
	if not set then
		return
	end
	for _, g in set.gates or {} do
		pcall(function()
			g:destroy()
		end)
	end
	pcall(function()
		set.folder:Destroy()
	end)
end

return Sets
