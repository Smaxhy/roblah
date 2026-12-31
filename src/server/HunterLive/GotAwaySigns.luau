--[[
	WHAT IT LEFT IN A HALL (server/HunterLive/GotAway): a piece of wall with its marks on it, a guild's flag it
	tore down, and somebody it left alive, sitting against it. Each of the twelve leaves marks of its own.

		Signs.build(row, base) -> Model     base: on the floor, looking at whoever comes in
		Signs.person(model, row, at, up)    whoever it left: sitting, or on their feet again
]]
local V3, F, A, rgb, M = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material
local STONE, DARK, POLE = rgb(108, 106, 112), rgb(34, 30, 36), rgb(92, 70, 52) -- art: a wall, a cut in it, a flag's pole
local Signs = {}

-- how its marks look on a stone: a list of { x, y, long, turn } cuts, and what else it leaves
Signs.MARKS = {
	latchkey = { cuts = { { -2, 5.4, 4.6, 14 }, { -0.9, 5.2, 5, 14 }, { 0.2, 5, 4.6, 14 }, { 1.3, 1.6, 5, 82 } }, flag = rgb(58, 86, 140) },
	threecount = { cuts = { { -1.6, 4.6, 4.4, 0 }, { 0, 4.6, 4.4, 0 }, { 1.6, 4.6, 4.4, 0 } }, stripes = true, flag = rgb(52, 74, 130) },
	thankyou = { cuts = {}, nails = true, flag = rgb(126, 66, 116), half = true },
	shears = { cuts = { { 0, 6.2, 5.6, 90 }, { 0, 4.8, 5.6, 90 }, { 0, 3.4, 5.6, 90 } }, tape = true, flag = rgb(150, 96, 176), half = true },
	sayagain = { cuts = { { -0.6, 5.6, 2.2, 40 }, { 0.6, 5.6, 2.2, -40 }, { 0, 4.2, 2.4, 0 } }, hole = true, flag = rgb(62, 58, 84) },
	doorstep = { cuts = {}, flat = true, flag = rgb(178, 74, 58) },
	sevenlights = { cuts = { { -0.7, 5, 5, 8 }, { 0.7, 5, 5, -8 } }, wax = true, flag = rgb(214, 208, 196) },
	raincoat = { cuts = {}, wet = true, flag = rgb(226, 184, 66) },
	nobody = { cuts = { { -2.2, 4.4, 4, 24 }, { -1.1, 4.5, 4.2, 20 }, { 0, 4.6, 4.4, 16 }, { 1.1, 4.7, 4.7, 12 }, { 2.2, 4.8, 5, 6 } }, flag = rgb(120, 140, 170), half = true },
	tumbledown = { cuts = { { -2, 4.6, 2.8, 40 }, { -0.7, 4.6, 2.8, -40 }, { 0.6, 4.6, 2.8, 40 }, { 1.9, 4.6, 2.8, -40 } }, buttons = true, flag = rgb(206, 62, 62) },
	nib = { cuts = {}, words = "NIB\nWAS\nHERE", flag = rgb(96, 138, 78) },
	sunday = { cuts = { { -1.5, 5.6, 3.6, -10 }, { -0.4, 5.8, 3.8, -10 }, { 0.7, 5.6, 3.6, -10 } }, flat = true, flag = rgb(86, 122, 190) },
}

local function part(m: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, class: string?): any
	local p = Instance.new((class or "Part") :: any) :: any
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
-- one cut: deep in the middle, thin at both ends
local function cut(m: Instance, face: CFrame, c: any)
	local at = face * F(c[1], c[2], 0) * A(0, 0, math.rad(c[4]))
	local long = c[3]
	for s = -1, 1, 2 do
		part(m, "Cut", V3(0.12, long / 2, 0.34), at * F(0, s * long / 4, -0.02) * A(0, math.rad(90), if s > 0 then 0 else math.pi), DARK, M.Slate, "WedgePart")
	end
end

-- somebody it left alive: any of the city's people, sitting with their back to the stone (DungeonFriends seats people the same way)
local LOOKS = {
	{ skin = "tan", hairDye = "chestnut", eyeShape = "round", top = "assoc_field", topColor = "navy", bottom = "cargo", bottomColor = "charcoal", shoes = "hightops", trim = "sky" },
	{ skin = "fair", hairDye = "silver", eyeShape = "gentle", top = "cardigan", topColor = "gold", bottom = "slacks", bottomColor = "slate", shoes = "loafers", trim = "cream" },
}

function Signs.build(row: any, base: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "GotAwaySign"
	m:SetAttribute("GotAway", row.id)
	local w = Signs.MARKS[row.id] or Signs.MARKS.latchkey
	-- the stone: two pieces of a wall that isn't there any more, the top broken on a slant
	local lean = if w.flat then -28 else -7
	local stone = base * F(0, 0, 2.6) * A(math.rad(lean), 0, 0)
	local wall = part(m, "Wall", V3(8, 7.4, 1.5), stone * F(0, 3.6, 0), STONE, M.Slate)
	wall.CanCollide = true
	part(m, "WallTop", V3(1.5, 2.2, 5), stone * F(-1.5, 8.4, 0) * A(0, math.rad(90), 0), STONE, M.Slate, "WedgePart")
	part(m, "WallTop", V3(1.5, 1.3, 3), stone * F(2.5, 7.95, 0) * A(0, math.rad(-90), 0), STONE, M.Slate, "WedgePart")
	for i = 1, 5 do
		part(m, "Rubble", V3(1.3 - i * 0.12, 0.9, 1.1), base * F(-3.6 + i * 1.5, 0.35, 1.2 - (i % 2) * 1.3) * A(i * 0.4, i * 1.1, 0.3), STONE, M.Slate, if i % 2 == 0 then "WedgePart" else nil)
	end
	local face = stone * F(0, 0, -0.78)
	for _, c in w.cuts do
		cut(m, face, c)
	end
	if w.stripes then
		for i = -1, 1 do
			part(m, "Stripe", V3(0.7, 1.2, 0.08), face * F(i * 1.6, 1.5, 0), rgb(236, 232, 220), M.Sandstone)
		end
	elseif w.nails then
		for i = 0, 7 do
			local n = part(m, "Nail", V3(0.5, 0.2, 0.2), face * F(-2.6 + (i % 4) * 1.7, 5.6 - math.floor(i / 4) * 2.2, -0.2) * A(0, math.rad(90), 0), rgb(176, 178, 186), M.Metal)
			n.Shape = Enum.PartType.Cylinder
		end
	elseif w.tape then
		part(m, "Tape", V3(0.5, 6, 0.06), face * F(-3.3, 4, 0), rgb(246, 226, 140), M.Fabric)
	elseif w.hole then
		local h = part(m, "Hole", V3(0.3, 2, 2), face * F(0, 2.4, 0) * A(0, math.rad(90), 0), rgb(12, 10, 16), M.Slate)
		h.Shape = Enum.PartType.Cylinder
	elseif w.wax then
		for i = 0, 6 do
			local b = part(m, "Wax", V3(0.5, 0.7, 0.4), face * F(-2.1 + i * 0.7, 1.7, 0), rgb(244, 232, 204), M.SmoothPlastic)
			b.Shape = Enum.PartType.Ball
		end
	elseif w.wet then
		for i = -1, 1, 2 do
			local b = part(m, "Wet", V3(0.12, 3.4, 3.4), face * F(i * 1.9, 4 + i * 0.8, 0) * A(0, math.rad(90), 0), rgb(58, 74, 92), M.Glass)
			b.Shape = Enum.PartType.Cylinder
			b.Transparency = 0.25
		end
	elseif w.buttons then
		for i = -1, 1, 2 do
			local b = part(m, "Button", V3(0.2, 1, 1), face * F(i * 1.1, 1.9, 0) * A(0, math.rad(90), 0), if i > 0 then rgb(90, 170, 240) else rgb(206, 62, 62), M.SmoothPlastic)
			b.Shape = Enum.PartType.Cylinder
		end
	end
	if w.words then
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 1
		local t = Instance.new("TextLabel")
		t.Size, t.BackgroundTransparency, t.Text, t.TextScaled = UDim2.fromScale(1, 1), 1, w.words, true
		t.Font, t.TextColor3 = Enum.Font.Creepster, DARK
		t.Parent = g
		g.Parent = wall
	end
	-- the flag: a bent pole, and the cloth as it was left
	local pole = base * F(5.4, 0, 1.4) * A(0, 0, math.rad(-11))
	local p = part(m, "Pole", V3(10, 0.4, 0.4), pole * F(0, 5, 0) * A(0, 0, math.rad(90)), POLE, M.Wood)
	p.Shape = Enum.PartType.Cylinder
	local long = if w.half then 2.4 else 4.6
	part(m, "Flag", V3(3.2, long, 0.14), pole * F(1.8, 9.6 - long / 2, 0), w.flag, M.Fabric)
	-- (torn: two points hang down, not a hem)
	part(m, "Flag", V3(0.14, 1.8, 1.6), pole * F(1, 9.6 - long - 0.9, 0) * A(0, math.rad(90), math.pi), w.flag, M.Fabric, "WedgePart")
	part(m, "Flag", V3(0.14, 1.1, 1.6), pole * F(2.6, 9.6 - long - 0.55, 0) * A(0, math.rad(-90), math.pi), w.flag, M.Fabric, "WedgePart")
	-- and whoever it left
	Signs.person(m, row, base * F(-2.2, 0, 0.7), false)
	-- (their lantern: in a dark hall it is what you see first)
	local at = base * F(-4.4, 0, -0.9)
	part(m, "Lantern", V3(0.9, 0.24, 0.9), at * F(0, 0.12, 0), DARK, M.Metal)
	local glass = part(m, "LanternGlass", V3(0.62, 0.8, 0.62), at * F(0, 0.64, 0), rgb(255, 214, 140), M.Neon)
	part(m, "Lantern", V3(0.8, 0.2, 0.8), at * F(0, 1.14, 0), DARK, M.Metal)
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color, l.Shadows = 20, 1.5, rgb(255, 214, 150), false
	l.Parent = glass
	return m
end
-- them, on the floor with their back to the stone, or on their feet again
function Signs.somebody(m: Instance, at: CFrame, look: any, seated: boolean)
	local Friends = require(script.Parent:WaitForChild("DungeonFriends")) :: any
	if Friends.person then
		Friends.person(m, at, look or LOOKS[1], if seated then 0.1 else 1.5, if seated then 78 else 0)
	end
end
function Signs.person(m: Instance, row: any, at: CFrame, up: boolean)
	local was = m:FindFirstChild("Person")
	if was then
		was:Destroy()
	end
	Signs.somebody(m, at, LOOKS[#row.id % #LOOKS + 1], not up)
end

-- everything it ever took, in a heap by its den's back wall, with yours on top (keep: life.ga)
function Signs.heap(row: any, base: CFrame, keep: any): Model
	local m = Instance.new("Model")
	m.Name = "GotAwayHeap"
	local w = Signs.MARKS[row.id] or Signs.MARKS.latchkey
	local seed = #row.name
	for i = 1, 3 do
		part(m, "Heap", V3(13 - i * 3.4, 1.5, 9 - i * 2.2), base * F(0, i * 1.4 - 0.7, 0) * A(0, i * 0.5, 0), rgb(92 + i * 8, 76 + i * 6, 62), M.Fabric)
	end
	-- (flags of other guilds, boxes, shields, bags: what a life carries)
	local TONES = { rgb(178, 74, 58), rgb(58, 100, 150), rgb(214, 170, 70), rgb(88, 134, 82), rgb(132, 86, 142), w.flag }
	for i = 1, 14 do
		seed = (seed * 73 + 19) % 997
		local a = i / 14 * math.pi * 2
		local up = 0.6 + (i % 4) * 1.05
		local r = 6.4 - (i % 4) * 1.35
		local at = base * F(math.cos(a) * r, up, math.sin(a) * r * 0.65) * A(seed % 7 * 0.3, a, seed % 5 * 0.25)
		if i % 3 == 0 then
			local d = part(m, "Shield", V3(0.4, 2.6, 2.6), at, TONES[i % #TONES + 1], M.Metal)
			d.Shape = Enum.PartType.Cylinder
		elseif i % 3 == 1 then
			part(m, "Box", V3(2, 1.5, 1.6), at, rgb(150, 110, 70), M.WoodPlanks)
			part(m, "BoxBand", V3(2.06, 0.3, 1.66), at, TONES[i % #TONES + 1], M.Metal)
		else
			part(m, "Banner", V3(2.4, 3.6, 0.16), at, TONES[i % #TONES + 1], M.Fabric)
		end
	end
	-- yours
	local k = keep.took and keep.took.k or "ribbon"
	local top = base * F(0, 5.2, 0)
	part(m, "Cushion", V3(3, 0.7, 2.4), top * F(0, -0.3, 0), rgb(120, 36, 52), M.Fabric)
	if k == "charm" then
		local c = part(m, "Yours", V3(0.35, 1.5, 1.5), top * F(0, 0.9, 0) * A(0, math.rad(90), 0), rgb(255, 214, 120), M.Neon)
		c.Shape = Enum.PartType.Cylinder
	elseif k == "prize" then
		part(m, "Yours", V3(1.5, 1.5, 1.5), top * F(0, 1, 0) * A(0.6, 0.7, 0), rgb(120, 220, 255), M.Neon)
	else
		part(m, "Yours", V3(1.1, 0.24, 2.2), top * F(0, 0.4, 0), rgb(236, 74, 70), M.Fabric)
		part(m, "Yours", V3(0.5, 0.9, 0.7), top * F(0, 0.6, 0), rgb(255, 214, 120), M.Metal)
	end
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color = 16, 1.4, rgb(255, 224, 160)
	l.Parent = m:FindFirstChild("Yours")
	return m
end

return Signs
