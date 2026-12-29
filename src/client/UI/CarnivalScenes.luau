--[[
	THE NIGHT CARNIVAL'S PLACES (BitLeveling; Games/BitLeveling/Carnival.luau names them as its cards' `art`):
	ten sets for client/UI/HunterScenes, built from the same props (HunterProps) and to the same rules: you in
	the lane at x -6..4, the camera on +Z, nothing hanging in the air without something holding it, no big neon.

		clock_shop     Iva's: a wall of clocks, the bench, the window with a red roof in it
		clock_tower    behind the town clock's face: the glass, the hands, the wheels
		mask_shop      Pell's: faces on the wall, one on the stand, pots of paint
		carnival_lot   the empty lot by day, with a big top half up, a broken wheel and a sign
		carnival       the fair at night: the big top, the wheel, the booths, bulbs from pole to pole
		carnival_gate  a Gate where the ticket booth was ("bus": and what's coming out of it)
		carnival_tent  the ring: canvas, king poles, twelve seats and one, puppets on their strings
		carnival_maze  doors, and doors behind the doors
		empty_lot      grass, one chair, a booth with a lamp in it, the town behind
		sky_rail       the last station: a platform in a meadow, and a train where no rail goes

	add(SCENES, ID, kit) puts them in HunterScenes' own tables; kit = { Props, SKY, streetGround, shopRow }.
]]

local CarnivalScenes = {}

local M = Enum.Material
local V3 = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad

function CarnivalScenes.add(SCENES: { [string]: any }, ID: { [string]: any }, kit: any)
	local Props, SKY = kit.Props, kit.SKY
	local rgb, mix, dark, light = Props.rgb, Props.mix, Props.dark, Props.light
	local P = Props.P
	local PLUM, CRIMSON, GOLD, TEAL, CREAM = rgb(92, 46, 108), rgb(178, 40, 54), rgb(216, 172, 78), rgb(54, 142, 144), rgb(242, 230, 204)
	local BRASS, WOOD, IRON = rgb(196, 152, 72), rgb(104, 70, 46), rgb(50, 48, 56)
	local BULB = rgb(255, 214, 140)
	local NIGHT = { ambient = { 84, 78, 112 }, color = { 206, 170, 190 }, dir = { -0.3, -1, -0.7 } }
	local NIGHT_SKY = { { 12, 8, 30 }, { 66, 40, 86 } }
	local TENT = { ambient = { 128, 104, 110 }, color = { 255, 214, 170 }, dir = { -0.25, -1, -0.7 } }

	-- ── the shapes a fair is made of ──
	-- a flat three-cornered cloth: two wedges, their tall sides together
	local function tri(b: any, p1: Vector3, p2: Vector3, p3: Vector3, color: Color3, mat: any?, o: any?)
		local ab, ac, bc = p2 - p1, p3 - p1, p3 - p2
		local x, y, z = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if x > y and x > z then
			p3, p1 = p1, p3
		elseif y > z and y > x then
			p1, p2 = p2, p1
		end
		ab, ac, bc = p2 - p1, p3 - p1, p3 - p2
		local right = ac:Cross(ab).Unit
		local up = bc:Cross(right).Unit
		local back = bc.Unit
		local h = math.abs(ab:Dot(up))
		b:wedge(CFrame.fromMatrix((p1 + p2) / 2, right, up, back), 0.12, h, math.abs(ab:Dot(back)), color, mat or M.Fabric, o)
		b:wedge(CFrame.fromMatrix((p1 + p3) / 2, -right, up, -back), 0.12, h, math.abs(ac:Dot(back)), color, mat or M.Fabric, o)
	end
	-- a round tent seen from the front: a striped wall, a striped roof up to its mast, points along the eave
	local function bigTop(b: any, x: number, z: number, w: number, wall: number, peak: number, c1: Color3, c2: Color3, o: any?)
		o = o or {}
		b:push("BigTop")
		local n = o.n or 12
		local R = w / 2
		local top = V3(x, peak, z)
		local function at(i: number, k: number, y: number): Vector3
			local a = math.pi * (i / n)
			return V3(x - math.cos(a) * R * k, y, z + math.sin(a) * R * 0.55 * k)
		end
		for i = 0, n - 1 do
			local c = if i % 2 == 0 then c1 else c2
			local p, q = at(i, 1, 0), at(i + 1, 1, 0)
			local mid = (p + q) / 2
			local door = o.door ~= false and math.abs(i - (n - 1) / 2) < 1
			if not door then
				b:at(CFrame.lookAt(V3(mid.X, wall / 2, mid.Z), V3(mid.X, wall / 2, mid.Z) + (q - p):Cross(V3(0, 1, 0))), (q - p).Magnitude + 0.05, wall, 0.2, dark(c, 0.08), M.Fabric, { name = "Canvas" })
			end
			local e1, e2 = at(i, 1.06, wall), at(i + 1, 1.06, wall)
			if not (o.half and i >= n * 0.62) then
				tri(b, e1, e2, top, c, M.Fabric, { name = "Roof" })
			end
			-- the points along the eave
			tri(b, e1 + V3(0, 0.05, 0.1), e2 + V3(0, 0.05, 0.1), (e1 + e2) / 2 + V3(0, -wall * 0.2, 0.12), if i % 2 == 0 then c2 else c1, M.Fabric, { name = "Eave" })
			if o.lit then
				b:ball(e1.X, e1.Y + 0.1, e1.Z + 0.25, 0.42, BULB, M.Neon, { name = "Bulb" })
			end
		end
		if o.door ~= false then
			-- the way in: warm behind, and the two flaps tied back
			local p, q = at(n / 2 - 1, 1, 0), at(n / 2 + 1, 1, 0)
			local ww = (q - p).Magnitude
			b:box(x, wall * 0.46, p.Z - 0.5, ww, wall * 0.92, 0.2, if o.lit then rgb(150, 84, 52) else rgb(44, 26, 34), M.SmoothPlastic, { name = "Within" })
			for _, s in { -1, 1 } do
				tri(b, V3(x + s * ww / 2, 0, p.Z + 0.3), V3(x + s * ww / 2, wall, p.Z + 0.3), V3(x + s * ww * 0.12, wall, p.Z + 0.5), if s < 0 then c1 else c2, M.Fabric, { name = "Flap" })
			end
		end
		-- the mast and its flag
		b:rod(V3(x, peak - 1, z), V3(x, peak + 3, z), 0.25, BRASS, M.Metal, { name = "Mast" })
		tri(b, V3(x + 0.1, peak + 2.9, z), V3(x + 0.1, peak + 1.6, z), V3(x + 2.8, peak + 2.2, z), GOLD, M.Fabric, { name = "Flag" })
		b:pop()
	end
	-- the wheel: a rim of bars, spokes, cars that hang from it, two legs down to the ground. broken: a gap
	local function wheel(b: any, x: number, z: number, R: number, lit: boolean, broken: boolean?)
		b:push("Wheel")
		local cy = R + 1.6
		local n = 12
		local function on(i: number, k: number, dz: number): Vector3
			local a = i / n * math.pi * 2 + 0.2
			return V3(x + math.cos(a) * R * k, cy + math.sin(a) * R * k, z + dz)
		end
		local steel = if lit then rgb(150, 92, 128) else rgb(122, 104, 112)
		for i = 0, n - 1 do
			local gone = broken and (i == 1 or i == 2)
			if not gone then
				b:rod(on(i, 1, 0), on(i + 1, 1, 0), 0.34, steel, M.Metal, { name = "Rim" })
				b:rod(on(i, 0.74, 0), on(i + 1, 0.74, 0), 0.18, dark(steel, 0.15), M.Metal, { name = "Rim" })
			end
			if not (broken and i == 2) then
				b:rod(V3(x, cy, z), on(i, 1, 0), 0.2, dark(steel, 0.2), M.Metal, { name = "Spoke" })
				local p = on(i, 1, 0.5)
				if i % 2 == 0 then
					local c = ({ CRIMSON, TEAL, GOLD })[(i // 2) % 3 + 1]
					b:rod(p, p - V3(0, 0.9, 0), 0.12, IRON, M.Metal, { name = "Hanger" })
					b:box(p.X, p.Y - 1.75, p.Z, 1.7, 1.1, 1.2, c, M.SmoothPlastic, { name = "Car" })
					b:box(p.X, p.Y - 0.85, p.Z, 1.9, 0.2, 1.4, dark(c, 0.3), M.SmoothPlastic, { name = "CarRoof" })
				end
				if lit then
					b:ball(p.X, p.Y, p.Z - 0.1, 0.5, if i % 2 == 0 then BULB else rgb(255, 150, 170), M.Neon, { name = "Bulb" })
				end
			end
		end
		b:disc(x, cy, z + 0.4, R * 0.28, 0.6, GOLD, M.Metal, { name = "Hub" })
		for _, s in { -1, 1 } do
			b:rod(V3(x, cy, z + 0.7), V3(x + s * R * 0.62, 0, z + 1.6), 0.5, IRON, M.Metal, { name = "Leg" })
		end
		b:box(x, 0.3, z + 1.2, R * 1.5, 0.6, 2.4, dark(WOOD, 0.2), M.WoodPlanks, { name = "Platform" })
		b:pop()
	end
	-- bulbs on a wire from pole to pole
	local function bulbs(b: any, from: Vector3, to: Vector3, n: number, sag: number, lit: boolean, poles: boolean?)
		b:push("Bulbs")
		local last = from
		for i = 1, n do
			local u = i / n
			local p = from:Lerp(to, u) - V3(0, math.sin(u * math.pi) * sag, 0)
			b:rod(last, p, 0.07, IRON, M.SmoothPlastic, { name = "Wire" })
			if i < n then
				b:ball(p.X, p.Y - 0.25, p.Z, 0.44, if lit then (if i % 3 == 0 then rgb(255, 170, 170) else BULB) else rgb(120, 112, 104), if lit then M.Neon else M.Glass, { name = "Bulb" })
			end
			last = p
		end
		if poles then
			for _, p in { from, to } do
				b:cyl(p.X, p.Y / 2, p.Z, 0.35, p.Y, dark(WOOD, 0.1), M.Wood, { name = "Pole" })
				b:ball(p.X, p.Y + 0.15, p.Z, 0.55, GOLD, M.Metal, { name = "Knob" })
			end
		end
		b:pop()
	end
	-- a booth: a painted counter, two posts, a pointed striped top, prizes on its shelf
	local function booth(b: any, x: number, z: number, w: number, c: Color3, lit: boolean)
		b:push("Booth")
		b:box(x, 1.6, z, w, 3.2, 2.2, c, M.WoodPlanks, { name = "Counter" })
		b:box(x, 3.3, z + 0.1, w + 0.4, 0.25, 2.6, CREAM, M.Wood, { name = "Top" })
		for i = 0, 2 do
			b:at(CF(x - w / 3 + i * w / 3, 1.6, z + 1.13) * ANG(0, 0, rad(45)), 1, 1, 0.08, GOLD, M.SmoothPlastic, { name = "Diamond" })
		end
		b:box(x, 4.6, z - 1.5, w, 6.4, 0.2, dark(c, 0.35), M.Wood, { name = "Back" })
		b:box(x, 5, z - 1.1, w - 0.4, 0.2, 0.9, WOOD, M.Wood, { name = "Shelf" })
		for i = 0, 3 do
			local px = x - w / 2 + 1 + i * (w - 2) / 3
			b:blob(px, 5.7, z - 1, 1, 1.2, 0.9, ({ TEAL, GOLD, CREAM, CRIMSON })[i + 1], M.Fabric, { name = "Prize" })
			b:ball(px, 6.5, z - 1, 0.7, ({ GOLD, CREAM, CRIMSON, TEAL })[i + 1], M.Fabric, { name = "Prize" })
		end
		for _, s in { -1, 1 } do
			b:box(x + s * (w / 2 - 0.15), 5.4, z + 0.9, 0.3, 4.4, 0.3, GOLD, M.Wood, { name = "Post" })
		end
		local n = 6
		for i = 0, n - 1 do
			local x0, x1 = x - w * 0.56 + i * w * 1.12 / n, x - w * 0.56 + (i + 1) * w * 1.12 / n
			tri(b, V3(x0, 7.5, z + 1.6), V3(x1, 7.5, z + 1.6), V3(x, 10.4, z - 0.4), if i % 2 == 0 then c else CREAM, M.Fabric, { name = "Roof" })
			tri(b, V3(x0, 7.55, z + 1.68), V3(x1, 7.55, z + 1.68), V3((x0 + x1) / 2, 6.7, z + 1.7), if i % 2 == 0 then CREAM else c, M.Fabric, { name = "Eave" })
		end
		b:ball(x, 6.6, z + 0.6, 0.7, if lit then BULB else rgb(150, 140, 128), if lit then M.Neon else M.Glass, { name = "Lamp" })
		b:rod(V3(x, 6.9, z + 0.6), V3(x, 8.4, z + 0.6), 0.08, IRON, M.Metal, { name = "Cord" })
		b:pop()
	end
	-- a clock on a wall: its rim, its face, its marks, and its hands at a quarter to eight or later
	local function clock(b: any, x: number, y: number, z: number, d: number, rim: Color3, face: Color3, mins: number?)
		b:push("Clock")
		b:disc(x, y, z, d, 0.35, rim, M.Wood, { name = "Rim" })
		b:disc(x, y, z + 0.12, d * 0.82, 0.3, face, M.SmoothPlastic, { name = "Face" })
		for i = 0, (if d > 2 then 11 else 3) do
			local a = i / (if d > 2 then 12 else 4) * math.pi * 2
			b:at(CF(x + math.sin(a) * d * 0.34, y + math.cos(a) * d * 0.34, z + 0.29) * ANG(0, 0, -a), d * 0.03 + 0.03, d * 0.08, 0.04, rgb(40, 34, 34), M.SmoothPlastic, { name = "Mark" })
		end
		local m = mins or 58
		for i, h in { { (7 + m / 60) / 12, 0.2, 0.07 }, { m / 60, 0.32, 0.045 } } do
			local a = h[1] * math.pi * 2
			b:at(CF(x, y, z + 0.31 + i * 0.02) * ANG(0, 0, -a) * CF(0, d * h[2] / 2, 0), math.max(0.07, d * h[3]), d * h[2], 0.04, rgb(30, 26, 30), M.Metal, { name = "Hand" })
		end
		b:disc(x, y, z + 0.36, d * 0.08 + 0.05, 0.08, BRASS, M.Metal, { name = "Pin" })
		b:pop()
	end
	-- a toothed wheel facing you
	local function gear(b: any, x: number, y: number, z: number, d: number, teeth: number, c: Color3)
		b:push("Gear")
		b:disc(x, y, z, d * 0.88, 0.4, c, M.Metal, { name = "Wheel" })
		b:disc(x, y, z + 0.06, d * 0.6, 0.4, dark(c, 0.32), M.Metal, { name = "Web" })
		for i = 0, teeth - 1 do
			local a = i / teeth * math.pi * 2
			b:at(CF(x + math.cos(a) * d * 0.46, y + math.sin(a) * d * 0.46, z) * ANG(0, 0, a), d * 0.12, d * 1.2 / teeth, 0.38, c, M.Metal, { name = "Tooth" })
		end
		for i = 0, 1 do
			b:at(CF(x, y, z + 0.1) * ANG(0, 0, i * math.pi / 2 + 0.4), d * 0.66, d * 0.09, 0.4, c, M.Metal, { name = "Arm" })
		end
		b:disc(x, y, z + 0.18, d * 0.2, 0.4, light(c, 0.25), M.Metal, { name = "Hub" })
		b:pop()
	end
	-- a mask: a face, a brow, two eyes to look through, and what its mouth does (1 a smile, 0 nothing, -1 the other)
	local function mask(b: any, x: number, y: number, z: number, s: number, c: Color3, mouth: number, trim: Color3)
		b:push("Mask")
		b:blob(x, y, z, 1.5 * s, 2 * s, 0.7 * s, c, M.SmoothPlastic, { name = "Face" })
		b:blob(x, y + 0.72 * s, z + 0.1, 1.2 * s, 0.4 * s, 0.6 * s, trim, M.SmoothPlastic, { name = "Brow" })
		for _, k in { -1, 1 } do
			b:blob(x + k * 0.32 * s, y + 0.2 * s, z + 0.3 * s, 0.36 * s, 0.24 * s, 0.16 * s, rgb(24, 18, 26), M.SmoothPlastic, { name = "Eye" })
			b:at(CF(x + k * 0.22 * s, y - (0.5 - 0.02 * mouth) * s, z + 0.3 * s) * ANG(0, 0, k * mouth * 0.5), 0.46 * s, 0.12 * s, 0.1 * s, rgb(120, 28, 40), M.SmoothPlastic, { name = "Mouth" })
			b:blob(x + k * 0.5 * s, y - 0.18 * s, z + 0.22 * s, 0.26 * s, 0.26 * s, 0.14 * s, mix(c, CRIMSON, 0.45), M.SmoothPlastic, { name = "Cheek" })
		end
		b:pop()
	end
	-- a work lamp with an arm, on a bench
	local function benchLamp(b: any, x: number, y: number, z: number, c: Color3)
		b:cyl(x, y + 0.12, z, 1, 0.24, c, M.Metal, { name = "LampFoot" })
		b:rod(V3(x, y + 0.2, z), V3(x - 0.6, y + 1.9, z), 0.14, c, M.Metal, { name = "LampArm" })
		b:rod(V3(x - 0.6, y + 1.9, z), V3(x + 0.8, y + 2.7, z + 0.2), 0.14, c, M.Metal, { name = "LampArm" })
		b:cyl(x + 0.9, y + 2.5, z + 0.2, 1.1, 0.6, c, M.Metal, { name = "LampShade" })
		b:cyl(x + 0.9, y + 2.18, z + 0.2, 0.8, 0.1, BULB, M.Neon, { name = "LampLight" })
	end
	-- a chair of the fair: a high back with a curve to it, gold knobs
	local function seat(b: any, x: number, z: number, yaw: number, c: Color3, hook: boolean?)
		b:push("Seat")
		local at = CF(x, 0, z) * ANG(0, rad(yaw), 0)
		b:at(at * CF(0, 1.5, 0), 1.9, 0.3, 1.8, c, M.Fabric, { name = "Cushion" })
		b:at(at * CF(0, 1.28, 0), 2.1, 0.2, 2, WOOD, M.Wood, { name = "Frame" })
		b:at(at * CF(0, 3, 0.85), 1.9, 2.8, 0.22, c, M.Fabric, { name = "Back" })
		b:at(at * CF(0, 4.5, 0.85), 2.1, 0.3, 0.3, GOLD, M.Wood, { name = "Rail" })
		for _, s in { -1, 1 } do
			b:at(at * CF(s * 0.95, 2.35, 0.85), 0.2, 4.6, 0.26, WOOD, M.Wood, { name = "Post" })
			b:at(at * CF(s * 0.95, 0.64, -0.8), 0.2, 1.28, 0.2, WOOD, M.Wood, { name = "Leg" })
			local k = at * CF(s * 0.95, 4.8, 0.85)
			b:ball(k.X, k.Y, k.Z, 0.4, GOLD, M.Metal, { name = "Knob" })
		end
		if hook then
			local h = at * CF(0, 3.6, 0.68)
			b:disc(h.X, h.Y, h.Z + 0.3, 0.7, 0.1, BRASS, M.Metal, { name = "Hook" })
			b:rod(V3(h.X, h.Y, h.Z + 0.4), V3(h.X, h.Y - 0.7, h.Z + 0.75), 0.14, BRASS, M.Metal, { name = "Hook" })
		end
		b:pop()
	end
	-- the booth somebody sits in at night: boards, a window with a counter, a pointed roof, its lamp
	local function watchBooth(b: any, x: number, z: number, lit: boolean)
		b:push("WatchBooth")
		local c = rgb(126, 52, 62)
		b:box(x, 1.6, z, 5, 3.2, 3.4, c, M.WoodPlanks, { name = "Boards" })
		b:box(x, 7.1, z, 5, 1.2, 3.4, c, M.WoodPlanks, { name = "Boards" })
		b:box(x, 4.8, z - 1.55, 5, 3.6, 0.3, dark(c, 0.3), M.WoodPlanks, { name = "Boards" })
		for _, s in { -1, 1 } do
			b:box(x + s * 2.3, 4.8, z + 1.5, 0.4, 3.6, 0.4, GOLD, M.Wood, { name = "Post" })
			b:box(x + s * 2.35, 4.8, z, 0.3, 3.6, 3, dark(c, 0.2), M.WoodPlanks, { name = "Boards" })
		end
		b:box(x, 3.3, z + 1.7, 5.4, 0.25, 1, CREAM, M.Wood, { name = "Counter" })
		for i = 0, 3 do
			local x0, x1 = x - 3 + i * 1.5, x - 1.5 + i * 1.5
			tri(b, V3(x0, 7.7, z + 2.1), V3(x1, 7.7, z + 2.1), V3(x, 10.4, z), if i % 2 == 0 then CRIMSON else CREAM, M.Fabric, { name = "Roof" })
		end
		b:rod(V3(x, 7, z + 0.4), V3(x, 6.2, z + 0.4), 0.08, IRON, M.Metal, { name = "Cord" })
		b:ball(x, 5.9, z + 0.4, 0.8, if lit then BULB else rgb(170, 160, 140), if lit then M.Neon else M.Glass, { name = "Lamp" })
		b:cyl(x + 1.4, 3.75, z + 1.7, 0.5, 0.7, rgb(120, 150, 160), M.Metal, { name = "Flask" })
		b:cyl(x + 0.6, 3.6, z + 1.8, 0.45, 0.4, CREAM, M.SmoothPlastic, { name = "Cup" })
		b:pop()
	end
	local function meadow(b: any, c: Color3)
		b:ground(0, -9, 140, 34, if b.winter then P.snow else c, if b.winter then M.Snow else M.Grass, { name = "Grass" })
		local r = b.r
		for i = 1, 26 do
			local x, z = -16 + i * 1.24 + r(-0.5, 0.5), r(-11, 2.6)
			if not (z > -1.4 and z < 2 and x > -7 and x < 5) and not b.winter then
				local h = r(0.7, 1.5)
				b:wedge(CF(x, h / 2, z) * ANG(0, r(0, 3), 0), 0.12, h, 0.5, mix(c, rgb(170, 180, 90), r(0, 0.5)), M.Grass, { name = "Blade" })
			end
		end
	end

	-- ── IVA'S CLOCK SHOP ──
	SCENES.clock_shop = {
		kind = "city",
		time = "inside",
		build = function(b, e)
			local r = b.r
			b:room(80, -8, 14, rgb(96, 116, 108), rgb(126, 92, 66), { floorMat = M.WoodPlanks })
			-- the window on the lot: a red roof in it that wasn't there this morning
			b:window(-9, 6.4, -7.4, 9.6, 6.6, { frame = rgb(226, 214, 190) })
			for i = 0, 3 do
				tri(b, V3(-11.6 + i * 1.3, 4.9, -7.32), V3(-10.3 + i * 1.3, 4.9, -7.32), V3(-9, 7.2, -7.32), if i % 2 == 0 then CRIMSON else CREAM, M.SmoothPlastic, { name = "ViewRoof" })
				b:box(-10.95 + i * 1.3, 4.2, -7.33, 1.3, 1.4, 0.04, if i % 2 == 0 then dark(CRIMSON, 0.2) else CREAM, M.SmoothPlastic, { name = "ViewWall" })
			end
			b:box(-9, 2.9, -6.8, 10.6, 0.3, 1.4, rgb(226, 214, 190), M.Wood, { name = "Sill" })
			b:plant(-13.6, -5.4, 2.6)
			-- the wall of clocks: no two the same, and all of them say it's nearly eight
			clock(b, 0.4, 7.5, -7.4, 3.4, WOOD, CREAM)
			clock(b, 4.2, 8.5, -7.4, 2.2, BRASS, rgb(250, 248, 240), 57)
			clock(b, 3.6, 5.7, -7.4, 1.7, CRIMSON, CREAM, 59)
			clock(b, 7.4, 7.3, -7.4, 3, rgb(60, 74, 96), rgb(236, 240, 244))
			clock(b, 10.6, 8.7, -7.4, 1.8, TEAL, CREAM, 56)
			clock(b, 11, 6.1, -7.4, 1.6, WOOD, rgb(250, 244, 220))
			-- the tall one by the wall, its pendulum behind the glass
			b:push("TallClock")
			b:box(14.6, 1, -6.6, 3.2, 2, 2, dark(WOOD, 0.1), M.Wood, { name = "Base" })
			b:box(14.6, 5, -6.6, 2.4, 6, 1.6, WOOD, M.Wood, { name = "Case" })
			b:box(14.6, 5, -5.76, 1.5, 4.6, 0.1, rgb(60, 44, 36), M.SmoothPlastic, { name = "Glass" })
			b:rod(V3(14.6, 7.2, -5.66), V3(14.9, 3.9, -5.66), 0.1, BRASS, M.Metal, { name = "Rod" })
			b:disc(14.95, 3.7, -5.62, 0.9, 0.12, BRASS, M.Metal, { name = "Bob" })
			b:box(14.6, 9.4, -6.6, 3, 2.8, 1.9, WOOD, M.Wood, { name = "Hood" })
			b:pop()
			clock(b, 14.6, 9.4, -5.6, 2.2, BRASS, CREAM)
			-- the bench: a clock in pieces, its wheels laid out in order, the lamp over them
			b:push("Bench")
			b:box(6.6, 2.7, -4.2, 11, 0.4, 3, rgb(150, 108, 72), M.WoodPlanks, { name = "Top" })
			b:box(6.6, 1.3, -4.4, 10.4, 2.6, 2.4, dark(WOOD, 0.05), M.Wood, { name = "Drawers" })
			for i = 0, 5 do
				b:box(2.6 + (i % 3) * 3.4 + 0.6, 1.9 - (i // 3) * 1.1, -3.16, 3, 0.9, 0.1, WOOD, M.Wood, { name = "Drawer" })
				b:ball(2.6 + (i % 3) * 3.4 + 0.6, 1.9 - (i // 3) * 1.1, -3.06, 0.24, BRASS, M.Metal, { name = "Knob" })
			end
			b:pop()
			for i = 0, 3 do
				b:cyl(2.8 + i * 1.15, 2.98, -3.7 + (i % 2) * 0.5, 0.9 - i * 0.14, 0.12, if i % 2 == 0 then BRASS else rgb(180, 184, 190), M.Metal, { name = "Wheel" })
			end
			gear(b, 8.4, 3.7, -4.6, 1.6, 10, BRASS)
			b:box(8.4, 2.98, -4.6, 1.4, 0.2, 0.8, WOOD, M.Wood, { name = "Stand" })
			b:box(10.8, 3.4, -4.6, 1.8, 1, 1.2, rgb(172, 128, 84), M.Wood, { name = "ClockBox" })
			b:box(10.8, 3.95, -4.6, 2, 0.14, 1.4, dark(WOOD, 0.1), M.Wood, { name = "Lid" })
			benchLamp(b, 6, 2.9, -4.8, TEAL)
			-- the stove with the kettle on it
			b:push("Stove")
			b:box(-3.4, 1.5, -6.4, 3, 3, 2.2, rgb(60, 62, 70), M.Metal, { name = "Body" })
			b:box(-3.4, 1.4, -5.26, 1.6, 1.1, 0.08, rgb(255, 150, 70), M.Neon, { name = "Fire" })
			b:box(-3.4, 1.4, -5.2, 1.7, 0.14, 0.08, IRON, M.Metal, { name = "Bar" })
			b:cyl(-3.4, 8.6, -6.9, 0.7, 11, rgb(60, 62, 70), M.Metal, { name = "Pipe" })
			b:blob(-3.1, 3.6, -6, 1.5, 1.2, 1.3, CRIMSON, M.Metal, { name = "Kettle" })
			b:rod(V3(-2.4, 3.6, -6), V3(-1.8, 4.1, -5.9), 0.2, CRIMSON, M.Metal, { name = "Spout" })
			b:pop()
			-- the lamp over it all
			b:rod(V3(2, 14, -3), V3(2, 11.4, -3), 0.08, IRON, M.Metal, { name = "Cord" })
			b:wedge(CF(2, 11.2, -2.6) * ANG(0, 0, 0), 2.2, 0.8, 0.9, TEAL, M.Metal, { name = "Shade" })
			b:wedge(CF(2, 11.2, -3.4) * ANG(0, math.pi, 0), 2.2, 0.8, 0.9, TEAL, M.Metal, { name = "Shade" })
			b:ball(2, 10.8, -3, 0.6, BULB, M.Neon, { name = "Lamp" })
			b:shelf(21, -6.6, 6, 9, { goods = { rgb(172, 128, 84), CREAM, TEAL, rgb(120, 60, 60) } })
			b:shelf(-20, -6.6, 6, 9, { goods = { rgb(172, 128, 84), CREAM, rgb(90, 100, 130) } })
			local _ = r
			return { at = { -3.4, 0.6 }, yaw = 0.32, pose = e.pose or "stand", light = { ambient = { 146, 134, 122 }, color = { 255, 226, 188 }, dir = { -0.35, -1, -0.7 } }, sky = SKY.inside }
		end,
	}

	-- ── BEHIND THE TOWN CLOCK ──
	SCENES.clock_tower = {
		kind = "city",
		time = "inside",
		build = function(b, e)
			b:room(80, -8, 16, rgb(96, 74, 70), rgb(96, 74, 56), { floorMat = M.WoodPlanks, wallMat = M.Brick, rail = false })
			-- the face from behind: panes of milky glass, the marks and the hands dark against the town's light
			local x, y, R = 3.2, 5.7, 4.7
			b:disc(x, y, -7.5, R * 2 + 1.3, 0.5, rgb(66, 50, 46), M.Wood, { name = "Ring" })
			b:disc(x, y, -7.3, R * 2 + 0.4, 0.4, BRASS, M.Metal, { name = "Ring" })
			b:disc(x, y, -7.16, R * 2 - 0.3, 0.3, rgb(250, 232, 192), M.SmoothPlastic, { name = "Glass" })
			for i = 0, 11 do
				local a = i / 12 * math.pi * 2
				b:at(CF(x + math.sin(a) * R * 0.8, y + math.cos(a) * R * 0.8, -6.98) * ANG(0, 0, -a), if i % 3 == 0 then 0.5 else 0.26, 1.2, 0.06, rgb(70, 48, 44), M.Metal, { name = "Mark" })
				b:at(CF(x + math.sin(a + 0.26) * R * 0.5, y + math.cos(a + 0.26) * R * 0.5, -7) * ANG(0, 0, -a - 0.26), 0.07, R * 0.95, 0.04, rgb(176, 146, 104), M.Metal, { name = "Lead" })
			end
			-- (seen from behind, eight o'clock is on the other side)
			b:at(CF(x, y, -6.9) * ANG(0, 0, 4 / 12 * math.pi * -2) * CF(0, R * 0.26, 0), 0.55, R * 0.52, 0.08, rgb(34, 26, 30), M.Metal, { name = "Hand" })
			b:at(CF(x, y, -6.86) * CF(0, R * 0.38, 0), 0.38, R * 0.76, 0.08, rgb(34, 26, 30), M.Metal, { name = "Hand" })
			-- the works in front of it: a shaft out of the middle, and the wheels that turn it
			b:rod(V3(x, y, -6.9), V3(x, y, -3.6), 0.5, rgb(120, 122, 130), M.Metal, { name = "Shaft" })
			gear(b, x, y, -4.4, 1.7, 10, BRASS)
			gear(b, x + 2.1, y + 1, -4.3, 2.8, 14, rgb(160, 120, 62))
			gear(b, x + 4.9, y + 0.2, -4.4, 3, 14, BRASS)
			gear(b, x + 6.3, y - 2.5, -4.3, 3, 14, rgb(160, 120, 62))
			b:push("Frame")
			for _, fx in { x + 1.4, x + 7.4 } do
				b:box(fx, 3.6, -5.4, 0.5, 7.2, 0.5, dark(WOOD, 0.2), M.Wood, { name = "Post" })
			end
			b:box(x + 4.4, 0.4, -4.8, 8, 0.8, 2.4, dark(WOOD, 0.1), M.Wood, { name = "Bed" })
			b:rod(V3(x - 0.4, 6.9, -5.4), V3(x + 7.6, 6.9, -5.4), 0.4, dark(WOOD, 0.2), M.Wood, { name = "Brace" })
			b:pop()
			-- the key in the works, on its cord
			b:disc(x + 6.3, y - 2.5, -3.7, 0.9, 0.16, GOLD, M.Metal, { name = "Key" })
			b:box(x + 6.3, y - 3.4, -3.7, 0.24, 1.4, 0.16, GOLD, M.Metal, { name = "Key" })
			b:box(x + 6.6, y - 3.9, -3.7, 0.5, 0.2, 0.16, GOLD, M.Metal, { name = "Key" })
			-- beams, the bell rope, a ladder up to the bell
			for _, bx in { -13, 14 } do
				b:rod(V3(bx, 0, -7), V3(bx, 16, -7), 1, dark(WOOD, 0.25), M.Wood, { name = "Beam" })
			end
			b:rod(V3(-13, 11.6, -6.6), V3(14, 13.4, -6.6), 0.9, dark(WOOD, 0.25), M.Wood, { name = "Beam" })
			for _, s in { -0.9, 0.9 } do
				b:rod(V3(-9.6 + s, 0, -4.8), V3(-9.6 + s, 16, -7), 0.28, WOOD, M.Wood, { name = "Ladder" })
			end
			for i = 1, 9 do
				b:rod(V3(-10.5, i * 1.5, -4.8 - i * 0.2), V3(-8.7, i * 1.5, -4.8 - i * 0.2), 0.2, WOOD, M.Wood, { name = "Rung" })
			end
			b:rod(V3(-6.4, 16, -5), V3(-6.4, 3, -5), 0.22, rgb(200, 178, 130), M.Fabric, { name = "Rope" })
			b:cyl(-6.4, 2.7, -5, 0.5, 1.2, CRIMSON, M.Fabric, { name = "Tassel" })
			-- a lamp and a flask on a crate: somebody sits up here
			b:box(-13.6, 1.1, -3.6, 2.8, 2.2, 2.4, rgb(150, 110, 70), M.WoodPlanks, { role = "crate" })
			b:cyl(-13.9, 2.7, -3.6, 0.9, 1, IRON, M.Metal, { name = "Lantern" })
			b:ball(-13.9, 2.7, -3.1, 0.6, BULB, M.Neon, { name = "Lantern" })
			b:cyl(-12.9, 2.6, -3.4, 0.5, 0.8, TEAL, M.Metal, { name = "Flask" })
			return { at = { -3.4, 0.4 }, yaw = 0.3, pose = e.pose or "stand", light = { ambient = { 120, 104, 100 }, color = { 255, 218, 170 }, dir = { -0.2, -0.8, -0.8 } }, sky = SKY.inside }
		end,
	}

	-- ── PELL'S MASKS ──
	SCENES.mask_shop = {
		kind = "city",
		time = "inside",
		build = function(b, e)
			b:room(80, -8, 14, rgb(104, 72, 112), rgb(112, 80, 60), { floorMat = M.WoodPlanks })
			-- the wall of faces: rails with one on every hook
			for row = 0, 1 do
				b:box(1, 9.6 - row * 3.2, -7.3, 21, 0.24, 0.24, BRASS, M.Metal, { name = "Rail" })
			end
			local faces = { CREAM, rgb(230, 170, 150), TEAL, rgb(240, 240, 236), GOLD, rgb(200, 120, 150), rgb(150, 190, 170), rgb(236, 206, 170) }
			for i = 0, 11 do
				local row = i % 2
				local mx = -8.4 + (i // 2) * 3.7 + row * 1.2
				b:rod(V3(mx, 9.5 - row * 3.2, -7.1), V3(mx, 8.9 - row * 3.2, -7), 0.08, IRON, M.Metal, { name = "Hook" })
				mask(b, mx, 7.95 - row * 3.2, -7, 0.95, faces[i % #faces + 1], if i % 5 == 3 then -1 elseif i % 5 == 4 then 0 else 1, ({ CRIMSON, GOLD, PLUM })[i % 3 + 1])
			end
			-- the bench: the one being worked on, on its stand; pots, brushes in a jar, a knife, a strip of old paper
			b:push("Bench")
			b:box(6.4, 2.7, -4, 11.4, 0.4, 3.2, rgb(168, 124, 84), M.WoodPlanks, { name = "Top" })
			for _, lx in { 1.2, 11.6 } do
				b:box(lx, 1.3, -4, 0.5, 2.6, 2.8, WOOD, M.Wood, { name = "Leg" })
			end
			b:box(6.4, 0.9, -4.6, 10, 0.3, 1.8, WOOD, M.Wood, { name = "Under" })
			for i = 0, 3 do
				b:cylX(3 + i * 2.2, 1.5, -4.6, 0.8, 1.8, ({ CRIMSON, TEAL, GOLD, CREAM })[i + 1], M.Fabric, { yaw = 90, name = "Roll" })
			end
			b:pop()
			b:cyl(5.4, 3.1, -4.2, 1.3, 0.4, WOOD, M.Wood, { name = "StandFoot" })
			b:cyl(5.4, 3.7, -4.2, 0.3, 1.2, WOOD, M.Wood, { name = "Stand" })
			mask(b, 5.4, 5, -4, 1.15, CREAM, 0, GOLD)
			for i = 0, 4 do
				b:cyl(8 + i * 0.85, 3.25, -3.5 + (i % 2) * 0.6, 0.65, 0.7, rgb(226, 222, 214), M.SmoothPlastic, { name = "Pot" })
				b:cyl(8 + i * 0.85, 3.62, -3.5 + (i % 2) * 0.6, 0.5, 0.06, ({ CRIMSON, GOLD, TEAL, PLUM, rgb(30, 28, 32) })[i + 1], M.SmoothPlastic, { name = "Paint" })
			end
			b:cyl(2.4, 3.4, -4.4, 0.9, 1, rgb(150, 180, 190), M.Glass, { t = 0.25, name = "Jar" })
			for i = 0, 4 do
				b:rod(V3(2.4 + (i - 2) * 0.1, 3.1, -4.4), V3(2.4 + (i - 2) * 0.32, 5 - math.abs(i - 2) * 0.2, -4.5), 0.09, ({ WOOD, CRIMSON, GOLD, TEAL, WOOD })[i + 1], M.Wood, { name = "Brush" })
			end
			b:box(3.9, 2.96, -3.2, 1.6, 0.04, 0.8, rgb(250, 240, 210), M.SmoothPlastic, { yaw = 14, name = "Paper" })
			benchLamp(b, 10.6, 2.9, -4.9, BRASS)
			-- a mirror to try them in, a rack of scraps, a stool
			b:push("Mirror")
			b:box(-11.8, 5.4, -6.9, 4, 8, 0.3, GOLD, M.Wood, { name = "Frame" })
			b:box(-11.8, 5.4, -6.7, 3.3, 7.2, 0.1, rgb(180, 200, 214), M.Glass, { refl = 0.25, name = "Mirror" })
			b:box(-11.8, 0.6, -6.6, 4.4, 1.2, 1.2, WOOD, M.Wood, { name = "Foot" })
			b:pop()
			for i = 0, 5 do
				b:box(15.4 + i * 0.75, 7 - (i % 3) * 0.3, -6.9, 0.6, 5 + (i % 3) * 0.6, 0.12, ({ CRIMSON, CREAM, TEAL, PLUM, GOLD, rgb(110, 130, 90) })[i + 1], M.Fabric, { name = "Scrap" })
			end
			b:rod(V3(14.8, 10, -6.9), V3(19.8, 10, -6.9), 0.2, WOOD, M.Wood, { name = "Rack" })
			b:cyl(-6.6, 1.1, -3.6, 1.8, 2.2, dark(WOOD, 0.1), M.Wood, { name = "Stool" })
			b:shelf(-20, -6.6, 6, 9, { goods = { CRIMSON, CREAM, TEAL, GOLD, PLUM } })
			return { at = { -2.8, 0.6 }, yaw = 0.34, pose = e.pose or "stand", light = { ambient = { 140, 122, 128 }, color = { 255, 224, 190 }, dir = { -0.35, -1, -0.7 } }, sky = SKY.inside }
		end,
	}

	-- ── THE LOT, WITH A FAIR HALF UP ON IT ──
	SCENES.carnival_lot = {
		kind = "city",
		time = "day",
		build = function(b, e)
			local r = b.r
			local mud = if b.winter then P.snow else rgb(120, 104, 78)
			b:ground(0, 1.5, 140, 8, if b.winter then P.snow else P.paving, if b.winter then M.Snow else M.Concrete, { name = "Pavement" })
			b:box(0, 0.15, -2.6, 140, 0.5, 0.6, if b.winter then rgb(220, 226, 236) else P.curb, M.Concrete, { role = "curb", turn = 90 })
			b:ground(0, -19, 140, 32, mud, if b.winter then M.Snow else M.Ground, { name = "Lot" })
			-- tracks where the wagons came in, and nobody saw them
			for _, dz in { -5, -6.6 } do
				b:box(-4, 0.02, dz, 44, 0.04, 0.5, dark(mud, 0.3), M.Ground, { yaw = 4, name = "Track" })
			end
			bigTop(b, 0.5, -19, 22, 5, 12.4, CRIMSON, CREAM, { half = true, lit = false })
			wheel(b, 15.5, -19, 5, false, true)
			b:cyl(9.8, 0.35, -9.6, 3, 0.7, rgb(122, 104, 112), M.Metal, { roll = 6, name = "FallenCar" })
			-- ropes and pegs to the half that's up; the canvas still to go lies rolled beside it
			for i = 0, 3 do
				local px = -13.6 + i * 2.2
				b:rod(V3(px, 0.2, -10.4), V3(px + 3.2, 5, -14.4), 0.1, rgb(214, 196, 150), M.Fabric, { name = "Rope" })
				b:rod(V3(px, 0, -10.4), V3(px - 0.2, 0.9, -10.2), 0.24, WOOD, M.Wood, { name = "Peg" })
			end
			for i = 0, 2 do
				b:cylX(6.6, 0.7 + (if i == 2 then 1.1 else 0), -11 + (if i == 2 then 0.7 else i * 1.4), 1.3, 6, if i % 2 == 0 then CRIMSON else CREAM, M.Fabric, { name = "Canvas" })
			end
			-- the fence along the front, with a gap, and the sign in it
			for i = 0, 15 do
				local fx = -24 + i * 3
				if fx < -3 or fx > 6 then
					b:box(fx, 1.7, -3.6, 0.3, 3.4, 0.3, rgb(120, 116, 110), M.Wood, { name = "Post" })
					b:box(fx + 1.5, 2.6, -3.6, 3, 0.4, 0.14, rgb(150, 144, 134), M.Wood, { name = "FenceBoard" })
					b:box(fx + 1.5, 1.4, -3.6, 3, 0.4, 0.14, rgb(150, 144, 134), M.Wood, { name = "FenceBoard" })
				end
			end
			b:push("Sign")
			for _, s in { -1, 1 } do
				b:box(5.2 + s * 1.7, 2.6, -4.2, 0.3, 5.2, 0.3, WOOD, M.Wood, { name = "Post" })
			end
			b:box(5.2, 4.2, -4, 4.4, 2.9, 0.2, CREAM, M.Wood, { name = "Board" })
			b:box(5.2, 5.5, -3.88, 4.4, 0.3, 0.08, CRIMSON, M.SmoothPlastic, { name = "Edge" })
			-- (a grown-up, a child, and a line through the child)
			b:blob(4.3, 4.9, -3.86, 0.5, 0.5, 0.1, IRON, M.SmoothPlastic, { name = "Head" })
			b:box(4.3, 3.9, -3.86, 0.6, 1.5, 0.06, IRON, M.SmoothPlastic, { name = "Figure" })
			b:blob(6, 4.4, -3.86, 0.42, 0.42, 0.1, IRON, M.SmoothPlastic, { name = "Head" })
			b:box(6, 3.7, -3.86, 0.5, 0.9, 0.06, IRON, M.SmoothPlastic, { name = "Figure" })
			b:at(CF(6, 4, -3.78) * ANG(0, 0, rad(40)), 2, 0.24, 0.05, CRIMSON, M.SmoothPlastic, { name = "Line" })
			b:pop()
			-- the town behind it
			kit.shopRow(b, -34, -60, 60, { tall = 0.6 })
			if b.rain then
				for _, pz in { { -7, -6.4 }, { 3.4, -7.4 }, { -1.2, 2.6 } } do
					b:cyl(pz[1], if pz[2] > 0 then 0.03 else 0.05, pz[2], 4, 0.05, rgb(96, 108, 124), M.Glass, { refl = 0.3, name = "Puddle" })
				end
			end
			b:lamp(-12.4, -2, 0)
			b:weatherIn(-22, 22, -14, 6, 0.5, 11, 34)
			local _ = r
			return { at = { -3.4, 1.2 }, yaw = 0.3, pose = e.pose or (if b.rain then "umbrella" else "stand") }
		end,
	}

	-- ── THE FAIR AT NIGHT ──
	SCENES.carnival = {
		kind = "city",
		time = "night",
		build = function(b, e)
			b.night = true
			b:ground(0, -12, 140, 36, if b.winter then P.snow else rgb(92, 74, 74), if b.winter then M.Snow else M.Ground, { name = "Lot" })
			b:box(0, 0.02, -4, 90, 0.04, 7, if b.winter then P.snowShade else rgb(132, 104, 84), M.Ground, { name = "Path" })
			bigTop(b, 3.6, -20, 20, 5.2, 11.4, CRIMSON, CREAM, { lit = true })
			wheel(b, -11, -23, 5.6, true)
			booth(b, -14.4, -6.6, 5.6, PLUM, true)
			booth(b, 10.8, -6.4, 6, TEAL, true)
			-- a wooden horse on its pole, off the ride for the night
			b:push("Horse")
			b:cyl(5, 0.25, -5.4, 2.6, 0.5, GOLD, M.Metal, { name = "Base" })
			b:cyl(5, 3.6, -5.4, 0.28, 7, BRASS, M.Metal, { name = "Pole" })
			b:blob(5, 2.9, -5.4, 3, 1.5, 1.3, CREAM, M.SmoothPlastic, { name = "Body" })
			b:at(CF(3.7, 3.9, -5.4) * ANG(0, 0, rad(35)), 0.8, 1.9, 0.7, CREAM, M.SmoothPlastic, { name = "Neck" })
			b:blob(2.95, 4.75, -5.4, 1.3, 0.7, 0.7, CREAM, M.SmoothPlastic, { name = "Head" })
			b:at(CF(4.05, 4.2, -5.4) * ANG(0, 0, rad(35)), 0.3, 1.9, 0.3, CRIMSON, M.Fabric, { name = "Mane" })
			b:box(5.1, 3.7, -5.4, 1.2, 0.4, 1.4, PLUM, M.Fabric, { name = "Saddle" })
			for i, lx in { 4.1, 4.4, 5.8, 6.1 } do
				b:at(CF(lx, 1.8, -5.4 + (if i % 2 == 0 then 0.35 else -0.35)) * ANG(0, 0, rad(if i <= 2 then -12 else 12)), 0.36, 1.7, 0.34, CREAM, M.SmoothPlastic, { name = "Leg" })
			end
			b:rod(V3(6.4, 3.2, -5.4), V3(7.2, 2.1, -5.4), 0.34, CRIMSON, M.Fabric, { name = "Tail" })
			b:pop()
			bulbs(b, V3(-18, 8.6, -4), V3(-3, 8.8, -9), 9, 1.2, true, true)
			bulbs(b, V3(-3, 8.8, -9), V3(15.4, 8.6, -4), 11, 1.4, true, false)
			b:cyl(15.4, 4.3, -4, 0.35, 8.6, dark(WOOD, 0.1), M.Wood, { name = "Pole" })
			for i = 0, 2 do
				b:cyl(-4.6 + i * 0.5, 0.55 + (i % 2) * 0.05, -4.6 - i * 0.5, 0.9, 1.1, ({ CRIMSON, GOLD, TEAL })[i + 1], M.SmoothPlastic, { name = "Drum" })
			end
			b:weatherIn(-20, 20, -12, 6, 0.5, 11, 26)
			return { at = { -3.4, 0.9 }, yaw = 0.34, pose = e.pose or "walk", light = NIGHT, sky = NIGHT_SKY }
		end,
	}

	-- ── A GATE WHERE THE TICKET BOOTH WAS ──
	SCENES.carnival_gate = {
		kind = "hunter",
		time = "night",
		build = function(b, e, variant)
			b.night = true
			local bus = variant == "bus"
			b:ground(0, -12, 140, 36, if b.winter then P.snow else rgb(80, 68, 72), if b.winter then M.Snow else M.Ground, { name = "Lot" })
			bigTop(b, -11, -24, 20, 5.4, 12.6, dark(CRIMSON, 0.25), dark(CREAM, 0.3), { lit = false })
			wheel(b, -23, -26, 6, false, true)
			booth(b, 18.4, -11, 6, dark(PLUM, 0.2), false)
			b:gate(6.4, 5.6, -11, 5, { rim = rgb(255, 190, 90), swirl = rgb(150, 30, 90) })
			-- the booth, in two halves, one each side of it
			for _, s in { -1, 1 } do
				local bx = 6.4 + s * 6.2
				b:push("HalfBooth")
				b:at(CF(bx, 2, -10.4) * ANG(0, 0, rad(-s * 7)), 2.6, 4, 2.4, rgb(126, 52, 62), M.WoodPlanks, { name = "Boards" })
				b:at(CF(bx - s * 0.3, 4.3, -10.3) * ANG(0, 0, rad(-s * 7)), 3, 0.3, 2.9, CREAM, M.Wood, { name = "Counter" })
				b:at(CF(bx - s * 0.9, 6, -10.6) * ANG(0, 0, rad(-s * 7)), 0.35, 3.4, 0.35, GOLD, M.Wood, { name = "Post" })
				tri(b, V3(bx - s * 2, 7.6, -9.6), V3(bx + s * 1.3, 7.2, -9.6), V3(bx - s * 1.2, 9.6, -10.8), CRIMSON, M.Fabric, { name = "Roof" })
				b:pop()
			end
			for i = 0, 5 do
				b:box(2.4 + i * 1.6, 0.1, -7.6 + (i % 3) * 0.7, 0.5, 0.05, 0.9, if i % 2 == 0 then CREAM else GOLD, M.SmoothPlastic, { yaw = i * 40, name = "Ticket" })
			end
			if bus then
				-- the last bus, coming out with nobody on it
				b:push("LastBus")
				b:box(6.4, 3.9, -8.6, 5.4, 5.4, 6, TEAL, M.SmoothPlastic, { name = "Front" })
				b:box(6.4, 6.75, -8.6, 5, 0.4, 5.8, dark(TEAL, 0.2), M.SmoothPlastic, { name = "RoofTop" })
				b:box(6.4, 4.9, -5.56, 4.7, 2.2, 0.1, rgb(255, 232, 180), M.Glass, { name = "Windscreen" })
				b:box(6.4, 6.3, -5.56, 3.4, 0.5, 0.1, rgb(255, 176, 60), M.Neon, { name = "Destination" })
				b:box(6.4, 3, -5.55, 5.4, 0.35, 0.1, CREAM, M.SmoothPlastic, { name = "Stripe" })
				for _, s in { -1, 1 } do
					b:disc(6.4 + s * 1.9, 2.1, -5.5, 0.8, 0.12, rgb(255, 246, 220), M.Neon, { name = "Headlight" })
					b:box(6.4 + s * 2, 0.9, -6.4, 0.9, 1.8, 1.8, rgb(24, 24, 28), M.SmoothPlastic, { name = "Tyre" })
					b:rod(V3(6.4 + s * 2.7, 5, -5.8), V3(6.4 + s * 3.5, 5.5, -5.4), 0.12, IRON, M.Metal, { name = "Arm" })
					b:box(6.4 + s * 3.5, 5, -5.4, 0.5, 1, 0.15, IRON, M.SmoothPlastic, { name = "Mirror" })
				end
				b:box(6.4, 1.4, -5.5, 5.5, 0.5, 0.3, rgb(60, 62, 68), M.Metal, { name = "Bumper" })
				b:box(6.4, 3.9, -5.54, 0.12, 2, 0.12, rgb(60, 62, 68), M.Metal, { name = "Wiper", roll = 50 })
				b:pop()
				b:box(-7, 0.3, -5, 7, 0.6, 5, rgb(206, 184, 132), M.Sand, { name = "SandBed" })
				b:box(-7, 0.5, -2.5, 7.4, 1, 0.4, WOOD, M.Wood, { name = "Edge" })
			else
				b:cordon({ V3(-12, 0, -4.6), V3(-6.4, 0, -4), V3(-1, 0, -4.2), V3(3.4, 0, -5) })
				b:cordon({ V3(10.4, 0, -4.8), V3(15, 0, -4.2) })
			end
			b:floodlight(-8.6, -7.4, V3(6, 5, -11))
			bulbs(b, V3(-15, 9.4, -9), V3(-3, 8.6, -12), 7, 1.2, false, true)
			b:barrier(-12.6, -7.4, 5, 8)
			b:weatherIn(-20, 20, -10, 6, 0.5, 11, 26)
			return { at = { -3.2, 0.9 }, yaw = 0.42, pose = e.pose or "stand", light = { ambient = { 92, 80, 112 }, color = { 226, 180, 176 }, dir = { -0.4, -0.9, -0.8 } }, sky = NIGHT_SKY }
		end,
	}

	-- ── INSIDE THE BIG TOP ──
	SCENES.carnival_tent = {
		kind = "hunter",
		time = "inside",
		build = function(b, e)
			b:box(0, -0.5, -1, 100, 1, 20, rgb(150, 116, 82), M.Sand, { name = "Sawdust" })
			-- the canvas: stripes to the roof, gathered at the king poles
			for i = 0, 25 do
				local x = -43.75 + i * 3.5
				b:box(x, 6.4, -9.4 - math.abs(x) * 0.03, 3.52, 12.8, 0.3, if i % 2 == 0 then dark(CRIMSON, 0.12) else rgb(214, 196, 166), M.Fabric, { name = "Canvas" })
				if math.abs(x) < 26 then
					tri(b, V3(x - 1.76, 10, -9), V3(x + 1.76, 10, -9), V3(x, 8.5, -8.9), if i % 2 == 0 then GOLD else PLUM, M.Fabric, { name = "Swag" })
				end
			end
			for _, px in { -10.6, 11.6 } do
				b:cyl(px, 7, -6.6, 0.7, 14, CREAM, M.Wood, { name = "KingPole" })
				for i = 0, 4 do
					b:cyl(px, 1.4 + i * 2.8, -6.6, 0.76, 0.7, CRIMSON, M.Wood, { name = "Band" })
				end
			end
			-- the ring, its curb painted in turn
			for i = 0, 12 do
				local a = math.pi * (i / 12)
				local at = V3(1.5 - math.cos(a) * 8.6, 0.45, -3 - math.sin(a) * 3.4)
				b:at(CFrame.lookAt(at, at + V3(math.sin(a) * 8.6, 0, -math.cos(a) * 3.4)), 0.8, 0.9, 1.2 + math.sin(a) * 1.1, if i % 2 == 0 then CRIMSON else GOLD, M.SmoothPlastic, { name = "Curb" })
			end
			-- the seats: a row of copies, and the one with a hook on it
			for i = 0, 4 do
				seat(b, -4.4 + i * 2.5 + (if i > 2 then 1.4 else 0), -7.6, 180, if i % 2 == 0 then PLUM else TEAL)
			end
			seat(b, 3.6, -3.4, 172, CRIMSON, true)
			-- the puppets, hung from a bar between the poles
			b:rod(V3(-10.6, 12.4, -6.2), V3(11.6, 12.4, -6.2), 0.3, WOOD, M.Wood, { name = "Bar" })
			for i, px in { -7.8, 7.4, 9.6 } do
				b:push("Puppet")
				local c = ({ TEAL, PLUM, GOLD })[i]
				local y = 5.2 + (i % 2) * 0.5
				b:blob(px, y + 1.5, -5.6, 1, 1.1, 0.9, CREAM, M.SmoothPlastic, { name = "Head" })
				b:blob(px, y + 2.05, -5.6, 1.05, 0.5, 0.95, dark(c, 0.4), M.Fabric, { name = "Cap" })
				b:box(px, y + 0.3, -5.6, 0.9, 1.3, 0.6, c, M.Fabric, { name = "Coat" })
				for _, s in { -1, 1 } do
					b:rod(V3(px + s * 0.45, y + 0.8, -5.6), V3(px + s * 1.1, y + (if i == 2 then 0.2 else 1.6), -5.4), 0.24, c, M.Fabric, { name = "Sleeve" })
					b:rod(V3(px + s * 0.22, y - 0.3, -5.6), V3(px + s * 0.3, y - 1.6, -5.5), 0.26, IRON, M.Fabric, { name = "Leg" })
					b:rod(V3(px + s * 1.1, y + (if i == 2 then 0.2 else 1.6), -5.4), V3(px + s * 0.8, 12.3, -6.2), 0.05, rgb(236, 226, 200), M.SmoothPlastic, { name = "String" })
				end
				b:rod(V3(px, y + 2.2, -5.6), V3(px, 12.3, -6.2), 0.05, rgb(236, 226, 200), M.SmoothPlastic, { name = "String" })
				b:pop()
			end
			-- three lamps over the ring, from the same bar
			for i, lx in { -2.8, 1.5, 5.8 } do
				b:rod(V3(lx, 12.3, -6.1), V3(lx, 8.4, -5.6), 0.07, IRON, M.Metal, { name = "Cord" })
				b:cyl(lx, 8.3, -5.6, 1.4, 0.5, BRASS, M.Metal, { name = "Shade" })
				b:cyl(lx, 8, -5.6, 1, 0.12, BULB, M.Neon, { name = "Lamp" })
				local _ = i
			end
			-- a painted star under them, a hoop, a drum
			b:cyl(1.5, 0.03, -4.4, 5, 0.06, PLUM, M.SmoothPlastic, { name = "Spot" })
			b:cyl(1.5, 0.06, -4.4, 4.2, 0.06, dark(GOLD, 0.1), M.SmoothPlastic, { name = "Spot" })
			b:cyl(-9, 0.9, -3.8, 2, 1.8, CRIMSON, M.SmoothPlastic, { name = "Drum" })
			b:cyl(-9, 1.85, -3.8, 2.1, 0.14, CREAM, M.SmoothPlastic, { name = "Drum" })
			b:cyl(-9, 0.15, -3.8, 2.1, 0.2, GOLD, M.Metal, { name = "Drum" })
			return { at = { -3.6, 0.8 }, yaw = 0.42, pose = e.pose or "stand", light = TENT, sky = SKY.inside }
		end,
	}

	-- ── DOORS ──
	SCENES.carnival_maze = {
		kind = "hunter",
		time = "inside",
		build = function(b, e)
			-- a chequered floor, and the dark between one door and the next
			b:box(0, -0.5, -3, 100, 1, 26, rgb(40, 32, 46), M.SmoothPlastic, { name = "Floor" })
			for i = 0, 11 do
				for j = 0, 3 do
					if (i + j) % 2 == 0 then
						b:box(-16.5 + i * 3, 0.02, 2 - j * 3, 3, 0.04, 3, rgb(196, 176, 150), M.Marble, { name = "Tile" })
					end
				end
			end
			for i = 0, 16 do
				b:box(-48 + i * 6, 7, -15.4, 6.05, 14, 0.3, if i % 2 == 0 then rgb(58, 34, 66) else rgb(72, 42, 78), M.Fabric, { name = "Canvas" })
			end
			-- a door in its frame, standing by itself on a step: open, shut or ajar, and what's behind it
			local function door(x: number, z: number, h: number, yaw: number, c: Color3, open: number, glow: Color3?)
				b:push("Door")
				local at = CF(x, 0, z) * ANG(0, rad(yaw), 0)
				local w = h * 0.5
				b:at(at * CF(0, 0.15, 0), w + 1.2, 0.3, 1.6, dark(WOOD, 0.15), M.Wood, { name = "Step" })
				for _, s in { -1, 1 } do
					b:at(at * CF(s * (w / 2 + 0.2), h / 2 + 0.3, 0), 0.4, h, 0.6, GOLD, M.Wood, { name = "Jamb" })
				end
				b:at(at * CF(0, h + 0.45, 0), w + 1.1, 0.5, 0.8, GOLD, M.Wood, { name = "Lintel" })
				b:at(at * CF(0, h + 0.95, 0) * ANG(0, 0, rad(45)), 0.7, 0.7, 0.3, c, M.SmoothPlastic, { name = "Crown" })
				b:at(at * CF(0, h / 2 + 0.3, -0.24), w, h, 0.08, if glow then glow else rgb(20, 16, 26), M.SmoothPlastic, { name = "Beyond" })
				local leaf = at * CF(-w / 2, 0, 0.1) * ANG(0, -rad(open), 0)
				b:at(leaf * CF(w / 2, h / 2 + 0.3, 0), w, h, 0.22, c, M.Wood, { name = "Leaf" })
				for _, q in { 0.28, 0.72 } do
					b:at(leaf * CF(w / 2, h * q + 0.3, 0.12), w * 0.64, h * 0.3, 0.06, dark(c, 0.2), M.Wood, { name = "Panel" })
				end
				local k = leaf * CF(w * 0.86, h * 0.48, 0.28)
				b:ball(k.X, k.Y, k.Z, 0.4, BRASS, M.Metal, { name = "Handle" })
				b:pop()
			end
			door(4.4, -4.6, 8, -8, CRIMSON, 78, rgb(255, 226, 170))
			door(-8.6, -6.4, 7.6, 14, TEAL, 0)
			door(10.6, -7.6, 7.6, -16, PLUM, 24, rgb(120, 84, 130))
			door(-1.4, -10.4, 7, 4, rgb(196, 160, 92), 0)
			door(-14.6, -10.6, 7, 20, rgb(160, 62, 90), 40, rgb(84, 60, 110))
			door(16.6, -11.4, 7, -20, rgb(60, 96, 120), 0)
			door(7.6, -12.8, 6, -4, rgb(118, 128, 84), 0)
			door(-6.2, -13, 6, 6, rgb(178, 110, 60), 60, rgb(120, 84, 130))
			-- a coat on a stand, with nobody in it
			b:push("Coat")
			b:cyl(0.6, 2.9, -6.8, 0.22, 5.8, BRASS, M.Metal, { name = "Stand" })
			b:cyl(0.6, 0.12, -6.8, 1.7, 0.24, BRASS, M.Metal, { name = "Foot" })
			b:box(0.6, 3.5, -6.6, 1.7, 2.6, 0.8, rgb(66, 78, 104), M.Fabric, { name = "Coat" })
			b:rod(V3(-0.1, 4.6, -6.6), V3(-0.7, 2.9, -6.4), 0.44, rgb(66, 78, 104), M.Fabric, { name = "Sleeve" })
			b:rod(V3(1.3, 4.6, -6.6), V3(1.9, 2.9, -6.4), 0.44, rgb(66, 78, 104), M.Fabric, { name = "Sleeve" })
			b:box(0.6, 4.86, -6.6, 1.2, 0.3, 0.7, CREAM, M.Fabric, { name = "Collar" })
			b:pop()
			-- lanterns on hooks along a wire between two of the frames
			bulbs(b, V3(-13.4, 10.4, -9), V3(13.8, 10.4, -9), 9, 1.2, true, true)
			return { at = { -3.6, 0.8 }, yaw = 0.42, pose = e.pose or "stand", light = { ambient = { 116, 100, 124 }, color = { 255, 216, 186 }, dir = { -0.35, -0.9, -0.8 } }, sky = SKY.inside }
		end,
	}

	-- ── THE EMPTY LOT ──
	SCENES.empty_lot = {
		kind = "city",
		time = "dusk",
		build = function(b, e)
			local lit = b.night or b.dusk
			meadow(b, rgb(104, 128, 76))
			-- the ring where the tent stood: nothing grows in it
			b:cyl(6, 0.02, -6, 11, 0.05, if b.winter then P.snowShade else rgb(134, 116, 86), M.Ground, { name = "Ring" })
			seat(b, 5.4, -5, 196, CRIMSON, true)
			watchBooth(b, -10.4, -7.4, lit)
			for i = 0, 11 do
				local fx = -26 + i * 4.6
				b:box(fx, 1.6, -15, 0.3, 3.2, 0.3, rgb(120, 110, 98), M.Wood, { name = "Post" })
				b:box(fx + 2.3, 2.4, -15, 4.6, 0.3, 0.14, rgb(144, 132, 116), M.Wood, { name = "FenceBoard" })
				b:box(fx + 2.3, 1.2, -15, 4.6, 0.3, 0.14, rgb(144, 132, 116), M.Wood, { name = "FenceBoard" })
			end
			kit.shopRow(b, -27, -60, 60, { tall = 0.4 })
			b:tree(14.6, -10.6, 9)
			-- red flowers by the ring; two of the old pegs
			if not b.winter then
				for i = 0, 8 do
					local a = i / 9 * math.pi * 2
					local fx, fz = 6 + math.cos(a) * 6.2, -6 + math.sin(a) * 4.4
					if fz > -9 then
						b:rod(V3(fx, 0, fz), V3(fx, 1, fz), 0.1, rgb(84, 124, 62), M.Grass, { name = "Stem" })
						b:blob(fx, 1.2, fz, 0.6, 0.5, 0.6, CRIMSON, M.SmoothPlastic, { name = "Flower" })
						b:ball(fx, 1.35, fz + 0.18, 0.22, GOLD, M.SmoothPlastic, { name = "Flower" })
					end
				end
			end
			b:rod(V3(-3.4, 0, -4), V3(-3.6, 0.9, -3.8), 0.24, WOOD, M.Wood, { name = "Peg" })
			b:rod(V3(12, 0, -4.4), V3(12.2, 0.9, -4.2), 0.24, WOOD, M.Wood, { name = "Peg" })
			b:weatherIn(-20, 20, -12, 6, 0.5, 11, 26)
			return { at = { -2.6, 0.8 }, yaw = 0.44, pose = e.pose or "stand" }
		end,
	}

	-- ── THE LAST STATION ──
	SCENES.sky_rail = {
		kind = "city",
		time = "night",
		build = function(b, e)
			b.night = true
			local r = b.r
			meadow(b, rgb(70, 98, 78))
			-- one rail line through the grass, its sleepers, and where it stops
			for i = 0, 11 do
				b:box(-4 + i * 1.7, 0.12, -5.4, 0.5, 0.24, 3, dark(WOOD, 0.1), M.Wood, { name = "Sleeper" })
			end
			for _, dz in { -0.9, 0.9 } do
				b:box(5.4, 0.34, -5.4 + dz, 20, 0.2, 0.2, rgb(150, 154, 166), M.Metal, { name = "Rail" })
			end
			b:push("Buffer")
			for _, dz in { -0.9, 0.9 } do
				b:rod(V3(-4.6, 0, -5.4 + dz), V3(-4.6, 2, -5.4 + dz), 0.36, IRON, M.Metal, { name = "Post" })
			end
			b:box(-4.6, 2, -5.4, 0.5, 0.6, 2.8, CRIMSON, M.Wood, { name = "Beam" })
			b:pop()
			-- the platform, its bench, its clock on a post, its signal: green for go
			b:box(-12, 0.6, -6.4, 11, 1.2, 5, rgb(150, 136, 124), M.Brick, { name = "Platform" })
			b:box(-12, 1.26, -4.1, 11, 0.14, 0.5, CREAM, M.SmoothPlastic, { name = "Edge" })
			b:push("Shelter")
			for _, px in { -16.4, -8.4 } do
				b:cyl(px, 4.4, -7.6, 0.36, 6.4, TEAL, M.Metal, { name = "Post" })
			end
			for i = 0, 7 do
				b:wedge(CF(-16.6 + i * 1.2, 7.9, -7) * ANG(0, math.pi, 0), 1.22, 0.9, 3.6, if i % 2 == 0 then CRIMSON else CREAM, M.Fabric, { name = "Canopy" })
			end
			b:box(-12.4, 2.4, -8, 5, 0.3, 1.5, WOOD, M.Wood, { name = "Bench" })
			b:box(-12.4, 3.4, -8.7, 5, 1.4, 0.2, WOOD, M.Wood, { name = "Bench" })
			for _, s in { -2, 2 } do
				b:box(-12.4 + s, 1.8, -8, 0.3, 1.2, 1.3, IRON, M.Metal, { name = "Leg" })
			end
			b:pop()
			b:cyl(-6.9, 4, -6, 0.3, 5.6, IRON, M.Metal, { name = "ClockPost" })
			clock(b, -6.9, 7.4, -6, 2.2, IRON, rgb(252, 240, 206), 59)
			b:push("Signal")
			b:cyl(9.6, 3.6, -8, 0.4, 7.2, IRON, M.Metal, { name = "Post" })
			b:box(9.6, 6.6, -7.8, 1, 2.2, 0.6, IRON, M.Metal, { name = "Head" })
			b:ball(9.6, 7.1, -7.45, 0.55, rgb(120, 40, 44), M.Glass, { name = "Red" })
			b:ball(9.6, 6.2, -7.45, 0.6, rgb(120, 255, 180), M.Neon, { name = "Green" })
			b:pop()
			-- the train in the sky: an engine and four cars, climbing, with the tents folded on the last two. It's far
			-- off and above the hills: the smoke and the ring of cold stars go with it
			local dir = V3(14, 3.4, 0).Unit
			for i = 0, 5 do
				local at = V3(-1 + i * 3.05, 10.6 + i * 0.74, -40)
				local cf = CFrame.lookAt(at, at + V3(0, 0, -1)) * ANG(0, 0, 0) * ANG(0, 0, math.atan2(dir.Y, dir.X))
				local c = if i == 5 then IRON elseif i % 2 == 0 then CRIMSON else PLUM
				b:at(cf, 2.7, 1.5, 1.4, c, M.SmoothPlastic, { name = "Carriage" })
				b:at(cf * CF(0, 0.85, 0), 2.8, 0.22, 1.5, GOLD, M.SmoothPlastic, { name = "CarriageTop" })
				if i >= 2 and i < 5 then
					for k = -1, 1 do
						b:at(cf * CF(k * 0.8, 0.12, 0.74), 0.5, 0.55, 0.06, BULB, M.Neon, { name = "CarriageWindow" })
					end
				elseif i < 2 then
					b:at(cf * CF(0, 1.3, 0), 2.2, 0.8, 1.1, if i == 0 then CREAM else CRIMSON, M.Fabric, { name = "FoldedTent" })
				else
					b:at(cf * CF(0.8, 1.4, 0), 0.4, 1.1, 0.4, IRON, M.Metal, { name = "Funnel" })
					b:at(cf * CF(1.46, -0.1, 0.3), 0.3, 0.5, 0.5, rgb(255, 246, 214), M.Neon, { name = "HeadLamp" })
				end
				for k = -1, 1, 2 do
					local w = cf * CF(k * 0.8, -0.95, 0.6)
					b:disc(w.X, w.Y, w.Z, 0.7, 0.2, BRASS, M.Metal, { name = "Wheel" })
				end
			end
			for i = 0, 15 do
				local a = i / 16 * math.pi * 2
				b:ball(7 + math.cos(a) * 14, 12.4 + math.sin(a) * 3.6 + math.cos(a) * 3.2, -44, r(0.26, 0.5), rgb(214, 232, 255), M.Neon, { name = "Star" })
			end
			-- hills, so the sky has an edge
			for i, hx in { -34, -14, 8, 30 } do
				b:blob(hx, 0, -46, 34, 12 + (i % 2) * 5, 14, rgb(44, 48, 78), M.Grass, { name = "Hill" })
			end
			b:weatherIn(-20, 20, -12, 6, 0.5, 11, 26)
			return { at = { -1.4, 0.8 }, yaw = 0.5, pose = e.pose or "stand", light = { ambient = { 92, 98, 132 }, color = { 190, 200, 236 }, dir = { -0.3, -1, -0.6 } }, sky = { { 10, 12, 40 }, { 62, 58, 110 } } }
		end,
	}

	for id, set in {
		clock_shop = { "clock_shop" }, clock_tower = { "clock_tower" }, mask_shop = { "mask_shop" }, carnival_lot = { "carnival_lot" },
		carnival = { "carnival" }, carnival_gate = { "carnival_gate" }, carnival_bus = { "carnival_gate", "bus" }, carnival_tent = { "carnival_tent" },
		carnival_maze = { "carnival_maze" }, empty_lot = { "empty_lot" }, sky_rail = { "sky_rail" },
	} do
		ID[id] = set
	end
end

return CarnivalScenes
