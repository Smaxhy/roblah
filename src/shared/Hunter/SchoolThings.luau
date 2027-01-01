--[[
	SMALL THINGS SOMEBODY AT SCHOOL WANTS OUT OF A GATE (BitLeveling, ORIGINAL; the words: Games/BitLeveling/AfterSchool, the Gate:
	server/HunterLive/AfterSchool). Each stands on the floor, about knee high to four studs, in a ring of its own light, with its
	name over it.
		SchoolThings.build(what) -> Model     its pivot is the floor under it
		SchoolThings.COLOR[what], SchoolThings.NAMES[what]
]]
local V3, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local rad = math.rad

local Things = {}
Things.NAMES = { trumpet = "Wim's trumpet", triangle = "The triangle", mushroom = "Blue mushroom", pepper = "Pepper" }
Things.COLOR = { trumpet = { 255, 206, 92 }, triangle = { 196, 224, 255 }, mushroom = { 96, 170, 255 }, pepper = { 255, 96, 72 } }

local function part(m: Model, shape: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): BasePart
	local p = Instance.new("Part")
	p.Name = "Thing"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape == "ball" then
		if size.X ~= size.Y or size.Y ~= size.Z then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		else
			p.Shape = Enum.PartType.Ball
		end
		p.Size, p.CFrame = size, cf
	else
		-- (a rod: size is { wide, long, wide }, standing up before it is turned)
		p.Shape = Enum.PartType.Cylinder
		p.Size, p.CFrame = V3(size.Y, size.X, size.Z), cf * CFrame.Angles(0, 0, rad(90))
	end
	p.Color, p.Material = color, mat or M.SmoothPlastic
	p.Parent = m
	return p
end
local A = CFrame.Angles
local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

local MAKE: { [string]: (Model) -> () } = {
	-- lying on its case, bell up to the left: tube, bell, three valves
	trumpet = function(m)
		local gold, deep, pale = rgb(240, 186, 74), rgb(196, 138, 48), rgb(255, 236, 178)
		local lean = at(0, 1.9, 0) * A(0, 0, rad(24))
		part(m, "rod", V3(0.34, 4.4, 0.34), lean * at(0, 0.34, 0) * A(0, 0, rad(90)), gold, M.Metal)
		part(m, "rod", V3(0.34, 2.6, 0.34), lean * at(0.1, -0.5, 0) * A(0, 0, rad(90)), gold, M.Metal)
		for _, x in { -1.2, 1.4 } do
			part(m, "rod", V3(0.34, 1.1, 0.34), lean * at(x, -0.08, 0), gold, M.Metal)
		end
		-- (the bell: four rings, each wider)
		for i, w in { 0.62, 0.95, 1.4, 1.95 } do
			part(m, "rod", V3(w, 0.32, w), lean * at(-2.1 - i * 0.29, 0.34, 0) * A(0, 0, rad(90)), if i == 4 then pale else gold, M.Metal)
		end
		part(m, "rod", V3(1.5, 0.06, 1.5), lean * at(-3.44, 0.34, 0) * A(0, 0, rad(90)), deep, M.Metal)
		part(m, "rod", V3(0.6, 0.34, 0.6), lean * at(2.3, 0.34, 0) * A(0, 0, rad(90)), pale, M.Metal)
		for i = -1, 1 do
			part(m, "rod", V3(0.44, 1.5, 0.44), lean * at(0.1 + i * 0.52, 0, 0), deep, M.Metal)
			part(m, "ball", V3(0.5, 0.36, 0.5), lean * at(0.1 + i * 0.52, 0.98, 0), pale, M.Metal)
		end
		-- (a heap of music under it)
		for i = 0, 5 do
			part(m, "ball", V3(2.6 - i * 0.2, 0.36, 1.9 - i * 0.14), at(0.3 + i * 0.08, 0.12 + i * 0.22, 0) * A(0, i * 0.5, rad(3)), if i % 2 == 0 then rgb(240, 236, 222) else rgb(222, 214, 196), M.Fabric)
		end
	end,
	triangle = function(m)
		local steel, red = rgb(208, 220, 236), rgb(206, 70, 74)
		local mid = at(0, 2, 0)
		for i = 0, 2 do
			local turn = mid * A(0, 0, rad(120 * i))
			part(m, "rod", V3(0.24, 2.4, 0.24), turn * at(0, -0.75, 0) * A(0, 0, rad(90)), steel, M.Metal)
			part(m, "ball", V3(0.3, 0.3, 0.3), turn * at(1.26, -0.75, 0), steel, M.Metal)
		end
		part(m, "rod", V3(0.1, 0.9, 0.1), mid * at(0, 1.85, 0), red, M.Fabric)
		part(m, "ball", V3(0.34, 0.34, 0.34), mid * at(0, 2.3, 0), red, M.Fabric)
		part(m, "rod", V3(0.18, 1.9, 0.18), at(0.9, 0.95, 0.5) * A(rad(16), 0, rad(-12)), steel, M.Metal)
		part(m, "ball", V3(2.2, 0.4, 1.6), at(0, 0.14, 0), rgb(98, 62, 92), M.Fabric)
	end,
	-- three of them out of one root, the caps shining
	mushroom = function(m)
		local stem, cap, spot = rgb(226, 236, 246), rgb(62, 124, 236), rgb(178, 222, 255)
		for i, s in { { 0, 0, 1.25, 0 }, { 1.05, 0.35, 0.8, -14 }, { -0.85, 0.55, 0.62, 16 } } do
			local k = s[3]
			local base = at(s[1], 0, s[2]) * A(0, 0, rad(s[4]))
			part(m, "rod", V3(0.5 * k, 1.9 * k, 0.5 * k), base * at(0, 0.95 * k, 0), stem)
			part(m, "ball", V3(0.75 * k, 0.6 * k, 0.75 * k), base * at(0, 0.2 * k, 0), stem)
			part(m, "ball", V3(2.2 * k, 1.35 * k, 2.2 * k), base * at(0, 2.05 * k, 0), cap, M.Neon).Transparency = 0.08
			part(m, "ball", V3(1.95 * k, 0.3 * k, 1.95 * k), base * at(0, 1.72 * k, 0), rgb(150, 196, 255))
			for j = 0, 3 do
				local a = j * 1.7 + i
				part(m, "ball", V3(0.36, 0.2, 0.36) * k, base * at(math.cos(a) * 0.62 * k, 2.52 * k, math.sin(a) * 0.62 * k), spot, M.Neon)
			end
		end
	end,
	-- a small bush, three peppers on it, bent like horns, each with its green cap
	pepper = function(m)
		local leaf, dark, red, pale = rgb(74, 138, 78), rgb(48, 98, 62), rgb(222, 44, 36), rgb(255, 196, 170)
		for i = 0, 5 do
			local a = i * 1.05
			part(m, "ball", V3(1.7, 0.36, 0.95), at(math.cos(a) * 0.95, 0.5 + (i % 2) * 0.4, math.sin(a) * 0.95) * A(0, -a, rad(28)), if i % 2 == 0 then leaf else dark, M.Grass)
		end
		part(m, "rod", V3(0.26, 1.5, 0.26), at(0, 0.75, 0), dark)
		for _, s in { { 0, 0, 1.3, 14, 0 }, { 0.8, 0.3, 0.95, -34, 0.3 }, { -0.75, 0.15, 1, 40, 2.9 } } do
			local k = s[3]
			local base = at(s[1], 1.25, s[2]) * A(0, s[5], 0) * A(0, 0, rad(s[4]))
			part(m, "rod", V3(0.16, 0.7, 0.16) * k, base * at(0, 0.05 * k, 0), dark)
			part(m, "ball", V3(0.78, 0.34, 0.78) * k, base * at(0, 0.42 * k, 0), leaf)
			-- (six balls, each smaller and more to the side: a horn)
			for j = 0, 5 do
				local w = (0.8 - j * 0.12) * k
				part(m, "ball", V3(w, (0.9 - j * 0.03) * k, w), base * at(0.03 * j * j * k, (0.7 + j * 0.27) * k, 0) * A(0, 0, rad(-9 * j)), red)
			end
			part(m, "ball", V3(0.12, 0.5, 0.12) * k, base * at(0.02 * k, 1.05 * k, -0.33 * k), pale, M.Neon)
		end
	end,
}

function Things.build(what: string): Model
	local m = Instance.new("Model")
	m.Name = "School_" .. what
	local c = Things.COLOR[what]
	local color = rgb(c[1], c[2], c[3])
	-- (the floor under it: everything else is moved by this one)
	local root = part(m, "ball", V3(0.2, 0.2, 0.2), CFrame.identity, color)
	root.Name, root.Transparency = "Root", 1
	m.PrimaryPart = root
	MAKE[what](m)
	local ring = part(m, "rod", V3(6.4, 0.08, 6.4), at(0, 0.05, 0), color, M.Neon)
	ring.Name, ring.Transparency = "Ring", 0.72
	local mark = part(m, "ball", V3(0.2, 0.2, 0.2), at(0, 3, 0), color)
	mark.Name, mark.Transparency = "Mark", 1
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, 20, 1.1, false
	l:SetAttribute("DungeonLamp", true)
	l:SetAttribute("KeepLamp", true)
	l.Parent = mark
	local g = Instance.new("BillboardGui")
	g.Name = "Says"
	g.Size, g.StudsOffsetWorldSpace = UDim2.fromOffset(170, 26), V3(0, 2.6, 0)
	g.MaxDistance, g.LightInfluence, g.AlwaysOnTop = 220, 0, true
	local t = Instance.new("TextLabel")
	t.Name, t.Text, t.Font = "Words", Things.NAMES[what], Enum.Font.GothamBold
	t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
	t.TextColor3, t.TextStrokeTransparency = color:Lerp(Color3.new(1, 1, 1), 0.45), 0.4
	t.Parent = g
	g.Parent = mark
	return m
end

return Things
