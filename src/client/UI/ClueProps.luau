--[[
	THINGS TO LOOK AT (client/UI/PlayedLook): the small things that lie about in a card's picture when
	you look round it. A spot of such a card names one (`prop = "kettle"`, one of ClueProps.ids()); it
	stands on the floor at its place, on a stand of its own where it needs one, a little bigger than life
	so it reads on a phone.

		ClueProps.build(b, name, x, y, z) -> height     b = HunterProps.new(world, seed, env)
		                                                y = the floor there; height of where to look
		ClueProps.has(name) -> boolean      ClueProps.ids() -> { name }
]]

local Props = require(script.Parent:WaitForChild("HunterProps"))

local ClueProps = {}
local rgb = Props.rgb
local M = Enum.Material
local V3 = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad

local WOOD, PALE, INK = rgb(150, 104, 66), rgb(236, 230, 216), rgb(44, 46, 56)
local STEEL, BRASS = rgb(150, 158, 170), rgb(206, 164, 78)
local RED, BLUE, GREEN, YELLOW = rgb(204, 74, 62), rgb(66, 120, 206), rgb(96, 158, 84), rgb(238, 200, 74)

-- a little round table: what lies on it is at eye height; -> the height of its top
local function stand(b: any, x: number, y: number, z: number, h: number?): number
	local top = h or 1.9
	b:cyl(x, y + 0.08, z, 1.1, 0.16, WOOD, M.Wood)
	b:cyl(x, y + top / 2, z, 0.26, top, WOOD, M.Wood)
	b:cyl(x, y + top, z, 1.9, 0.18, Props.light(WOOD, 0.12), M.Wood)
	return y + top + 0.09
end
-- a sheet of paper with a few lines of writing on it, leaning towards you
local function sheet(b: any, x: number, y: number, z: number, w: number, h: number, color: any, lines: number)
	local cf = CF(x, y + h * 0.46, z) * ANG(rad(-22), rad(8), 0)
	b:at(cf, w, h, 0.06, color, M.SmoothPlastic)
	for i = 1, lines do
		b:at(cf * CF(-w * 0.06, h * (0.36 - i * 0.62 / (lines + 0.4)), 0.05), w * (if i == lines then 0.44 else 0.7), 0.07, 0.03, Props.light(INK, 0.3), M.SmoothPlastic)
	end
end

local BUILD: { [string]: (any, number, number, number) -> number } = {}

-- ── things that light ──
BUILD.torch = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:cylX(x + 0.1, t + 0.24, z, 0.36, 1.1, RED, M.SmoothPlastic, { yaw = 28 })
	b:cylX(x - 0.5, t + 0.24, z + 0.32, 0.56, 0.36, STEEL, M.Metal, { yaw = 28 })
	b:ball(x - 0.66, t + 0.24, z + 0.41, 0.42, rgb(255, 244, 206), M.Neon)
	return t + 0.3 - y
end
BUILD.candle = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:cyl(x, t + 0.06, z, 0.9, 0.12, BRASS, M.Metal)
	b:cyl(x, t + 0.5, z, 0.34, 0.8, PALE, M.SmoothPlastic)
	b:flame(x, t + 0.92, z, 0.3, 0.56, rgb(255, 168, 70), rgb(255, 240, 190))
	b:box(x + 0.62, t + 0.1, z + 0.3, 0.6, 0.16, 0.36, RED, M.SmoothPlastic, { yaw = 20 })
	return t + 0.7 - y
end
BUILD.lantern = function(b, x, y, z)
	local t = stand(b, x, y, z, 1.4)
	b:cyl(x, t + 0.12, z, 0.9, 0.24, INK, M.Metal)
	b:cyl(x, t + 0.62, z, 0.66, 0.8, rgb(255, 214, 130), M.Neon, { t = 0.15 })
	b:cyl(x, t + 1.12, z, 0.86, 0.22, INK, M.Metal)
	b:rod(V3(x - 0.36, t + 1.2, z), V3(x, t + 1.66, z), 0.08, INK, M.Metal)
	b:rod(V3(x + 0.36, t + 1.2, z), V3(x, t + 1.66, z), 0.08, INK, M.Metal)
	return t + 0.8 - y
end

-- ── paper ──
BUILD.note = function(b, x, y, z)
	local t = stand(b, x, y, z)
	sheet(b, x, t, z, 1.0, 1.0, rgb(250, 236, 168), 3)
	return t + 0.5 - y
end
BUILD.letters = function(b, x, y, z)
	local t = stand(b, x, y, z)
	for i = 0, 3 do
		b:box(x + (i % 2) * 0.08 - 0.04, t + 0.08 + i * 0.13, z, 1.3, 0.12, 0.8, if i % 2 == 0 then PALE else rgb(214, 224, 238), M.SmoothPlastic, { yaw = i * 9 - 12 })
	end
	b:box(x, t + 0.6, z, 1.36, 0.08, 0.14, RED, M.Fabric, { yaw = 14 })
	b:box(x, t + 0.6, z, 0.14, 0.08, 0.86, RED, M.Fabric, { yaw = 14 })
	return t + 0.5 - y
end
BUILD.ticket = function(b, x, y, z)
	local t = stand(b, x, y, z)
	local cf = CF(x, t + 0.36, z) * ANG(rad(-24), rad(-10), rad(4))
	b:at(cf, 1.5, 0.72, 0.06, rgb(246, 206, 120), M.SmoothPlastic)
	b:at(cf * CF(-0.42, 0, 0.05), 0.42, 0.42, 0.03, RED, M.SmoothPlastic)
	for i = -1, 1 do
		b:at(cf * CF(0.3, i * 0.18, 0.05), 0.72, 0.07, 0.03, INK, M.SmoothPlastic)
	end
	return t + 0.4 - y
end
BUILD.photo = function(b, x, y, z)
	local t = stand(b, x, y, z)
	local cf = CF(x, t + 0.62, z) * ANG(rad(-12), rad(8), 0)
	b:at(cf, 1.3, 1.24, 0.12, BRASS, M.Metal)
	b:at(cf * CF(0, 0, 0.07), 1.06, 1.0, 0.04, rgb(150, 190, 214), M.SmoothPlastic)
	-- (two people in it, one small)
	b:at(cf * CF(-0.2, -0.26, 0.1), 0.42, 0.46, 0.03, BLUE, M.SmoothPlastic)
	b:at(cf * CF(-0.2, 0.12, 0.1), 0.26, 0.26, 0.03, rgb(232, 194, 160), M.SmoothPlastic)
	b:at(cf * CF(0.26, -0.34, 0.1), 0.3, 0.3, 0.03, RED, M.SmoothPlastic)
	b:at(cf * CF(0.26, -0.08, 0.1), 0.2, 0.2, 0.03, rgb(232, 194, 160), M.SmoothPlastic)
	return t + 0.62 - y
end
BUILD.book = function(b, x, y, z)
	local t = stand(b, x, y, z)
	for _, s in { -1, 1 } do
		b:at(CF(x + s * 0.44, t + 0.14, z) * ANG(rad(-14), 0, rad(s * 9)), 0.86, 0.12, 1.1, PALE, M.SmoothPlastic)
		for i = 0, 2 do
			b:at(CF(x + s * 0.44, t + 0.22, z - 0.26 + i * 0.26) * ANG(rad(-14), 0, rad(s * 9)), 0.6, 0.04, 0.08, INK, M.SmoothPlastic)
		end
	end
	b:box(x, t + 0.05, z, 1.9, 0.06, 1.2, RED, M.Leather)
	return t + 0.3 - y
end

-- ── things somebody wears ──
BUILD.boots = function(b, x, y, z)
	for i, s in { -0.42, 0.42 } do
		local tilt = if i == 2 then 16 else 0
		b:box(x + s, y + 0.62, z, 0.56, 1.2, 0.62, INK, M.Leather, { yaw = tilt })
		b:box(x + s, y + 0.2, z + 0.36, 0.58, 0.4, 0.9, INK, M.Leather, { yaw = tilt })
		b:box(x + s, y + 0.04, z + 0.2, 0.66, 0.1, 1.3, rgb(196, 170, 120), M.Sand, { yaw = tilt })
	end
	return 0.8
end
BUILD.shoe = function(b, x, y, z)
	b:box(x, y + 0.22, z, 1.4, 0.36, 0.6, rgb(120, 60, 52), M.Leather, { yaw = -18 })
	b:box(x - 0.4, y + 0.46, z + 0.13, 0.6, 0.3, 0.56, rgb(120, 60, 52), M.Leather, { yaw = -18 })
	b:box(x - 0.58, y + 0.06, z + 0.18, 0.24, 0.3, 0.4, INK, M.SmoothPlastic, { yaw = -18 })
	return 0.5
end
BUILD.coat = function(b, x, y, z)
	b:cyl(x, y + 0.08, z, 1.2, 0.16, WOOD, M.Wood)
	b:cyl(x, y + 2.2, z, 0.2, 4.4, WOOD, M.Wood)
	b:rod(V3(x - 0.7, y + 4.1, z), V3(x + 0.7, y + 4.1, z), 0.14, WOOD, M.Wood)
	b:box(x, y + 2.9, z + 0.2, 1.5, 2.2, 0.5, rgb(74, 88, 118), M.Fabric)
	b:box(x - 0.86, y + 2.9, z + 0.2, 0.4, 1.9, 0.46, rgb(66, 78, 106), M.Fabric, { roll = -6 })
	b:box(x + 0.86, y + 2.9, z + 0.2, 0.4, 1.9, 0.46, rgb(66, 78, 106), M.Fabric, { roll = 6 })
	b:box(x + 0.34, y + 2.5, z + 0.48, 0.5, 0.42, 0.06, rgb(60, 70, 96), M.Fabric)
	return 2.8
end
BUILD.cape = function(b, x, y, z)
	b:cyl(x, y + 0.08, z, 1.2, 0.16, WOOD, M.Wood)
	b:cyl(x, y + 1.9, z, 0.2, 3.8, WOOD, M.Wood)
	b:rod(V3(x - 0.6, y + 3.6, z), V3(x + 0.6, y + 3.6, z), 0.14, WOOD, M.Wood)
	b:box(x, y + 2.3, z + 0.18, 1.5, 2.5, 0.16, RED, M.Fabric)
	b:box(x, y + 2.7, z + 0.28, 0.62, 0.62, 0.06, YELLOW, M.Fabric, { roll = 45 })
	return 2.6
end
BUILD.cap = function(b, x, y, z)
	local t = stand(b, x, y, z, 1.5)
	b:blob(x, t + 0.24, z, 1.2, 0.8, 1.2, rgb(104, 116, 96), M.Fabric)
	b:box(x, t + 0.12, z + 0.62, 0.9, 0.1, 0.6, rgb(84, 96, 78), M.Fabric)
	return t + 0.3 - y
end
BUILD.helmet = function(b, x, y, z)
	local t = stand(b, x, y, z, 1.5)
	b:blob(x, t + 0.5, z, 1.3, 1.2, 1.3, STEEL, M.Metal)
	b:box(x, t + 0.36, z + 0.6, 0.94, 0.26, 0.12, INK, M.SmoothPlastic)
	b:box(x, t + 1.02, z, 0.16, 0.2, 1.1, RED, M.SmoothPlastic)
	return t + 0.5 - y
end

BUILD.sword = function(b, x, y, z)
	-- (cut out of a cereal box)
	local t = stand(b, x, y, z)
	local cf = CF(x, t + 0.5, z) * ANG(rad(-14), 0, rad(-32))
	b:at(cf * CF(0, 0.34, 0), 0.34, 1.3, 0.07, rgb(244, 196, 84), M.SmoothPlastic)
	b:at(cf * CF(0, 0.5, 0.05), 0.2, 0.5, 0.03, RED, M.SmoothPlastic)
	b:at(cf * CF(0, -0.3, 0), 0.9, 0.18, 0.08, BLUE, M.SmoothPlastic)
	b:at(cf * CF(0, -0.56, 0), 0.22, 0.44, 0.08, WOOD, M.SmoothPlastic)
	return t + 0.6 - y
end
BUILD.leaf = function(b, x, y, z)
	-- (made of green paper)
	local t = stand(b, x, y, z)
	b:blob(x - 0.1, t + 0.4, z, 1.1, 0.62, 0.08, GREEN, M.SmoothPlastic, { roll = 34 })
	b:rod(V3(x - 0.6, t + 0.1, z + 0.06), V3(x + 0.34, t + 0.68, z + 0.06), 0.06, Props.dark(GREEN, 0.3), M.SmoothPlastic)
	return t + 0.42 - y
end

-- ── things for the kitchen ──
BUILD.kettle = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:blob(x, t + 0.46, z, 1.2, 1.0, 1.1, RED, M.Metal)
	b:cyl(x, t + 0.96, z, 0.4, 0.12, INK, M.Metal)
	b:rod(V3(x + 0.5, t + 0.5, z), V3(x + 0.98, t + 0.86, z), 0.2, RED, M.Metal)
	b:rod(V3(x - 0.42, t + 0.9, z), V3(x, t + 1.36, z), 0.1, INK, M.Metal)
	b:rod(V3(x + 0.42, t + 0.9, z), V3(x, t + 1.36, z), 0.1, INK, M.Metal)
	return t + 0.6 - y
end
BUILD.cup = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:cyl(x, t + 0.06, z, 1.1, 0.1, PALE, M.SmoothPlastic)
	b:cyl(x, t + 0.42, z, 0.66, 0.66, rgb(120, 170, 190), M.SmoothPlastic)
	b:cyl(x, t + 0.74, z, 0.54, 0.04, rgb(110, 70, 40), M.SmoothPlastic)
	b:box(x + 0.42, t + 0.42, z, 0.2, 0.36, 0.12, rgb(120, 170, 190), M.SmoothPlastic)
	return t + 0.5 - y
end
BUILD.lunchbox = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:box(x, t + 0.26, z, 1.3, 0.5, 0.9, GREEN, M.SmoothPlastic, { yaw = 14 })
	b:box(x, t + 0.56, z, 1.36, 0.12, 0.96, Props.light(GREEN, 0.25), M.SmoothPlastic, { yaw = 14 })
	b:rod(V3(x - 0.7, t + 0.7, z + 0.3), V3(x + 0.5, t + 0.74, z - 0.14), 0.08, WOOD, M.Wood)
	b:rod(V3(x - 0.66, t + 0.7, z + 0.46), V3(x + 0.54, t + 0.74, z + 0.02), 0.08, WOOD, M.Wood)
	return t + 0.4 - y
end
BUILD.jar = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:cyl(x, t + 0.5, z, 0.86, 0.96, rgb(186, 214, 224), M.Glass, { t = 0.35 })
	b:cyl(x, t + 0.32, z, 0.7, 0.56, BRASS, M.Metal)
	b:cyl(x, t + 1.04, z, 0.92, 0.18, RED, M.SmoothPlastic)
	return t + 0.5 - y
end
BUILD.tin = function(b, x, y, z)
	local t = stand(b, x, y, z, 1.5)
	b:cyl(x, t + 0.3, z, 1.1, 0.56, BLUE, M.Metal)
	b:cyl(x, t + 0.34, z, 1.13, 0.14, YELLOW, M.Metal)
	b:cyl(x + 0.5, t + 0.2, z + 0.62, 1.12, 0.12, BLUE, M.Metal, { roll = 74 })
	return t + 0.4 - y
end
BUILD.fish = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:box(x, t + 0.06, z, 1.8, 0.1, 1.1, PALE, M.SmoothPlastic, { yaw = 10 })
	b:blob(x - 0.1, t + 0.26, z, 1.3, 0.34, 0.5, rgb(96, 140, 166), M.Metal, { yaw = 10 })
	b:box(x + 0.66, t + 0.26, z - 0.12, 0.36, 0.1, 0.56, rgb(78, 118, 144), M.Metal, { yaw = 10 })
	b:ball(x - 0.54, t + 0.34, z + 0.24, 0.12, INK, M.SmoothPlastic)
	return t + 0.4 - y
end

-- ── things that hold things ──
BUILD.box = function(b, x, y, z)
	local c = rgb(188, 142, 94)
	b:box(x, y + 0.7, z, 2, 1.4, 1.5, c, M.SmoothPlastic, { yaw = 8 })
	b:box(x, y + 0.75, z + 0.77, 0.3, 1.5, 0.05, rgb(226, 196, 140), M.SmoothPlastic, { yaw = 8 })
	b:at(CF(x - 1.16, y + 1.62, z + 0.16) * ANG(0, rad(8), rad(38)), 0.9, 0.08, 1.5, Props.light(c, 0.1), M.Wood)
	b:at(CF(x + 1.16, y + 1.62, z - 0.16) * ANG(0, rad(8), rad(-38)), 0.9, 0.08, 1.5, Props.light(c, 0.1), M.Wood)
	return 1.4
end
BUILD.bag = function(b, x, y, z)
	b:box(x, y + 0.76, z, 1.6, 1.4, 0.9, rgb(86, 98, 74), M.Fabric, { yaw = -12 })
	b:box(x, y + 1.36, z + 0.06, 1.66, 0.5, 1.0, rgb(70, 82, 60), M.Fabric, { yaw = -12 })
	b:box(x + 0.02, y + 0.6, z + 0.5, 0.9, 0.7, 0.24, rgb(100, 112, 86), M.Fabric, { yaw = -12 })
	b:box(x + 0.02, y + 1.18, z + 0.62, 0.22, 0.24, 0.08, BRASS, M.Metal, { yaw = -12 })
	return 1.1
end
BUILD.bucket = function(b, x, y, z)
	b:cyl(x, y + 0.6, z, 1.3, 1.2, rgb(90, 146, 196), M.Metal)
	b:cyl(x, y + 1.2, z, 1.14, 0.06, rgb(170, 214, 240), M.Glass)
	b:rod(V3(x - 0.66, y + 1.2, z), V3(x, y + 1.72, z), 0.08, STEEL, M.Metal)
	b:rod(V3(x + 0.66, y + 1.2, z), V3(x, y + 1.72, z), 0.08, STEEL, M.Metal)
	for i, h in { 2.3, 3.5, 4.9 } do
		b:blob(x + 0.06, y + h, z, 0.2, 0.36 + i * 0.05, 0.2, rgb(170, 214, 240), M.Glass)
	end
	return 1.3
end
BUILD.tank = function(b, x, y, z)
	-- (an animal's glass box: straw, a dish, and nobody in it)
	local t = stand(b, x, y, z, 1.5)
	b:box(x, t + 0.6, z, 2.3, 1.2, 1.2, rgb(196, 220, 228), M.Glass, { t = 0.55 })
	b:box(x, t + 0.14, z, 2.2, 0.24, 1.1, rgb(214, 184, 110), M.Grass)
	b:cyl(x + 0.5, t + 0.32, z + 0.1, 0.6, 0.14, PALE, M.SmoothPlastic)
	b:box(x - 0.9, t + 1.4, z, 1.5, 0.1, 1.26, STEEL, M.Metal, { roll = 24 })
	return t + 0.6 - y
end

-- ── the rest of a life ──
BUILD.phone = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:box(x, t + 0.24, z, 1.3, 0.44, 0.9, rgb(66, 120, 116), M.SmoothPlastic, { yaw = 10 })
	b:disc(x, t + 0.36, z + 0.48, 0.5, 0.06, PALE, M.SmoothPlastic, { yaw = 10 })
	b:box(x, t + 0.62, z, 1.5, 0.2, 0.34, rgb(50, 96, 92), M.SmoothPlastic, { yaw = 10 })
	b:box(x - 0.62, t + 0.54, z + 0.1, 0.32, 0.26, 0.4, rgb(50, 96, 92), M.SmoothPlastic, { yaw = 10 })
	b:box(x + 0.62, t + 0.54, z - 0.1, 0.32, 0.26, 0.4, rgb(50, 96, 92), M.SmoothPlastic, { yaw = 10 })
	return t + 0.4 - y
end
BUILD.key = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:disc(x - 0.42, t + 0.44, z, 0.62, 0.12, BRASS, M.Metal)
	b:disc(x - 0.42, t + 0.44, z + 0.06, 0.28, 0.06, INK, M.SmoothPlastic)
	b:box(x + 0.24, t + 0.44, z, 0.9, 0.14, 0.12, BRASS, M.Metal)
	b:box(x + 0.5, t + 0.3, z, 0.14, 0.26, 0.12, BRASS, M.Metal)
	b:box(x + 0.26, t + 0.32, z, 0.12, 0.2, 0.12, BRASS, M.Metal)
	return t + 0.44 - y
end
BUILD.clock = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:disc(x, t + 0.62, z, 1.2, 0.3, RED, M.Metal)
	b:disc(x, t + 0.62, z + 0.16, 1.0, 0.06, PALE, M.SmoothPlastic)
	b:box(x, t + 0.8, z + 0.22, 0.08, 0.36, 0.04, INK, M.SmoothPlastic)
	b:box(x + 0.14, t + 0.62, z + 0.22, 0.3, 0.08, 0.04, INK, M.SmoothPlastic)
	b:ball(x - 0.4, t + 1.24, z, 0.36, BRASS, M.Metal)
	b:ball(x + 0.4, t + 1.24, z, 0.36, BRASS, M.Metal)
	return t + 0.62 - y
end
BUILD.bell = function(b, x, y, z)
	-- (a bus's: a brass dome on its board, and the red button that rings it)
	local t = stand(b, x, y, z)
	b:box(x, t + 0.64, z - 0.1, 1.3, 1.28, 0.2, Props.light(WOOD, 0.2), M.Wood)
	b:disc(x, t + 0.82, z + 0.06, 0.92, 0.16, BRASS, M.Metal)
	b:disc(x, t + 0.82, z + 0.18, 0.66, 0.14, Props.light(BRASS, 0.2), M.Metal)
	b:ball(x, t + 0.82, z + 0.28, 0.24, STEEL, M.Metal)
	b:disc(x, t + 0.24, z + 0.06, 0.32, 0.16, RED, M.SmoothPlastic)
	return t + 0.7 - y
end
BUILD.sign = function(b, x, y, z)
	-- (off the front of a bus: a dark box, a lit 14, and the handle that turns it)
	local t = stand(b, x, y, z, 1.6)
	b:box(x, t + 0.6, z, 2.3, 1.16, 0.5, INK, M.SmoothPlastic)
	b:box(x, t + 0.6, z + 0.26, 2.04, 0.9, 0.04, rgb(24, 26, 34), M.SmoothPlastic)
	b:box(x - 0.46, t + 0.6, z + 0.3, 0.13, 0.6, 0.04, YELLOW, M.Neon)
	b:box(x + 0.02, t + 0.75, z + 0.3, 0.13, 0.3, 0.04, YELLOW, M.Neon)
	b:box(x + 0.22, t + 0.56, z + 0.3, 0.52, 0.12, 0.04, YELLOW, M.Neon)
	b:box(x + 0.34, t + 0.6, z + 0.3, 0.13, 0.6, 0.04, YELLOW, M.Neon)
	b:cylX(x + 1.3, t + 0.6, z, 0.14, 0.4, STEEL, M.Metal)
	b:box(x + 1.5, t + 0.42, z, 0.13, 0.48, 0.13, STEEL, M.Metal)
	return t + 0.6 - y
end
BUILD.radio = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:box(x, t + 0.46, z, 1.7, 0.9, 0.6, rgb(160, 110, 70), M.Wood)
	b:disc(x - 0.4, t + 0.46, z + 0.31, 0.6, 0.05, INK, M.Fabric)
	b:box(x + 0.4, t + 0.6, z + 0.32, 0.6, 0.26, 0.04, rgb(250, 226, 160), M.Neon)
	b:cylX(x + 0.4, t + 0.26, z + 0.34, 0.18, 0.4, BRASS, M.Metal)
	b:rod(V3(x + 0.7, t + 0.9, z), V3(x + 1.1, t + 1.9, z), 0.05, STEEL, M.Metal)
	return t + 0.5 - y
end
BUILD.umbrella = function(b, x, y, z)
	b:cyl(x, y + 0.7, z, 0.9, 1.4, rgb(90, 96, 112), M.Metal)
	b:rod(V3(x, y + 0.3, z), V3(x + 0.34, y + 3.1, z), 0.36, YELLOW, M.Fabric)
	b:rod(V3(x + 0.34, y + 3.1, z), V3(x + 0.4, y + 3.6, z), 0.12, WOOD, M.Wood)
	b:rod(V3(x + 0.4, y + 3.6, z), V3(x + 0.72, y + 3.66, z), 0.12, WOOD, M.Wood)
	return 2.3
end
BUILD.tortoise = function(b, x, y, z)
	b:blob(x, y + 0.5, z, 1.5, 1.0, 1.2, rgb(122, 112, 66), M.Slate)
	b:blob(x, y + 0.68, z, 1.1, 0.76, 0.86, rgb(150, 138, 82), M.Slate)
	b:ball(x - 0.86, y + 0.5, z + 0.2, 0.42, GREEN, M.SmoothPlastic)
	b:ball(x - 1.0, y + 0.58, z + 0.38, 0.1, INK, M.SmoothPlastic)
	for _, p in { { -0.5, 0.5 }, { 0.5, 0.5 }, { 0.5, -0.4 } } do
		b:box(x + p[1], y + 0.14, z + p[2], 0.32, 0.28, 0.34, Props.dark(GREEN, 0.15), M.SmoothPlastic)
	end
	return 0.7
end
BUILD.lettuce = function(b, x, y, z)
	for i, p in { { -1.5, 0.3, 0.5 }, { -0.6, -0.2, 0.42 }, { 0.3, 0.25, 0.5 }, { 1.2, -0.1, 0.36 } } do
		b:blob(x + p[1], y + 0.1, z + p[2], p[3] * 1.5, 0.16, p[3] * 1.2, if i % 2 == 0 then rgb(150, 204, 96) else rgb(120, 184, 84), M.Grass)
	end
	return 0.5
end
BUILD.collar = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:cyl(x, t + 0.14, z, 1.1, 0.24, RED, M.Leather)
	b:cyl(x, t + 0.16, z, 0.86, 0.26, Props.light(WOOD, 0.12), M.Wood)
	b:disc(x, t + 0.12, z + 0.62, 0.4, 0.06, BRASS, M.Metal)
	return t + 0.3 - y
end
BUILD.stone = function(b, x, y, z)
	-- (a stone with a face drawn on it)
	local t = stand(b, x, y, z)
	b:blob(x, t + 0.36, z, 1.2, 0.8, 0.9, rgb(140, 144, 150), M.Slate)
	b:ball(x - 0.2, t + 0.46, z + 0.4, 0.13, INK, M.SmoothPlastic)
	b:ball(x + 0.2, t + 0.46, z + 0.4, 0.13, INK, M.SmoothPlastic)
	b:box(x, t + 0.26, z + 0.44, 0.34, 0.06, 0.05, INK, M.SmoothPlastic)
	return t + 0.4 - y
end
BUILD.medal = function(b, x, y, z)
	local t = stand(b, x, y, z)
	b:box(x, t + 0.6, z, 1.2, 1.2, 0.14, rgb(60, 66, 90), M.Fabric, { pitch = -12 })
	b:box(x, t + 0.84, z + 0.1, 0.34, 0.5, 0.05, BLUE, M.Fabric, { pitch = -12 })
	b:disc(x, t + 0.46, z + 0.2, 0.5, 0.08, BRASS, M.Metal)
	return t + 0.6 - y
end
BUILD.board = function(b, x, y, z)
	-- (a board game, half played)
	local t = stand(b, x, y, z, 1.5)
	b:box(x, t + 0.16, z, 2, 0.3, 1.6, rgb(216, 170, 104), M.Wood)
	for i = -2, 2 do
		b:box(x + i * 0.36, t + 0.32, z, 0.03, 0.02, 1.44, INK, M.SmoothPlastic)
		b:box(x, t + 0.32, z + i * 0.3, 1.8, 0.02, 0.03, INK, M.SmoothPlastic)
	end
	for i, p in { { -2, -1 }, { -1, 0 }, { 0, 1 }, { 1, 0 }, { 0, -1 }, { 2, 2 }, { -1, 2 } } do
		b:cyl(x + p[1] * 0.36, t + 0.38, z + p[2] * 0.3, 0.3, 0.12, if i % 2 == 0 then INK else PALE, M.SmoothPlastic)
	end
	return t + 0.5 - y
end
BUILD.drum = function(b, x, y, z)
	b:cyl(x, y + 0.9, z, 1.9, 1.6, RED, M.SmoothPlastic)
	b:cyl(x, y + 1.72, z, 1.96, 0.12, PALE, M.SmoothPlastic)
	b:cyl(x, y + 0.14, z, 1.96, 0.12, STEEL, M.Metal)
	b:rod(V3(x - 0.7, y + 1.86, z + 0.3), V3(x + 0.5, y + 1.98, z - 0.2), 0.1, WOOD, M.Wood)
	b:rod(V3(x - 0.5, y + 1.86, z - 0.3), V3(x + 0.7, y + 1.98, z + 0.26), 0.1, WOOD, M.Wood)
	return 1.4
end
BUILD.pipe = function(b, x, y, z)
	b:cyl(x, y + 2.6, z, 0.5, 5.2, STEEL, M.Metal)
	b:cyl(x, y + 1.9, z, 0.74, 0.3, Props.dark(STEEL, 0.2), M.Metal)
	b:disc(x, y + 1.9, z + 0.5, 0.8, 0.12, RED, M.Metal)
	b:cyl(x, y + 1.9, z + 0.3, 0.2, 0.2, STEEL, M.Metal, { pitch = 90 })
	b:blob(x + 0.36, y + 1.2, z + 0.2, 0.2, 0.44, 0.2, rgb(170, 214, 240), M.Glass)
	b:blob(x + 0.3, y + 0.04, z + 0.4, 1.6, 0.12, 1.0, rgb(150, 196, 226), M.Glass)
	return 1.9
end
BUILD.toy = function(b, x, y, z)
	-- (a bear, sitting)
	local c = rgb(176, 126, 80)
	b:blob(x, y + 0.6, z, 1.0, 1.2, 0.9, c, M.Fabric)
	b:ball(x, y + 1.42, z, 0.86, c, M.Fabric)
	b:ball(x - 0.32, y + 1.8, z, 0.32, c, M.Fabric)
	b:ball(x + 0.32, y + 1.8, z, 0.32, c, M.Fabric)
	b:ball(x, y + 1.34, z + 0.36, 0.34, Props.light(c, 0.35), M.Fabric)
	b:ball(x - 0.16, y + 1.54, z + 0.38, 0.1, INK, M.SmoothPlastic)
	b:ball(x + 0.16, y + 1.54, z + 0.38, 0.1, INK, M.SmoothPlastic)
	b:blob(x - 0.3, y + 0.2, z + 0.5, 0.4, 0.4, 0.7, c, M.Fabric)
	b:blob(x + 0.3, y + 0.2, z + 0.5, 0.4, 0.4, 0.7, c, M.Fabric)
	return 1.2
end
BUILD.ball = function(b, x, y, z)
	b:ball(x, y + 0.6, z, 1.2, YELLOW, M.SmoothPlastic)
	b:blob(x, y + 0.6, z + 0.02, 1.24, 0.24, 1.24, RED, M.SmoothPlastic)
	return 0.8
end
BUILD.flowers = function(b, x, y, z)
	local t = stand(b, x, y, z, 1.5)
	b:cyl(x, t + 0.4, z, 0.6, 0.8, rgb(120, 170, 190), M.SmoothPlastic)
	for i, p in { { -0.3, 1.3 }, { 0.05, 1.5 }, { 0.34, 1.24 }, { -0.05, 1.12 } } do
		b:rod(V3(x, t + 0.7, z), V3(x + p[1], t + p[2], z + 0.1), 0.06, GREEN, M.Grass)
		b:ball(x + p[1], t + p[2], z + 0.12, 0.34, if i % 2 == 0 then YELLOW else rgb(238, 160, 180), M.SmoothPlastic)
	end
	return t + 1 - y
end
BUILD.footprints = function(b, x, y, z)
	for i = 0, 4 do
		b:blob(x - 1.4 + i * 0.7, y + 0.04, z + (if i % 2 == 0 then 0.2 else -0.2), 0.6, 0.06, 0.3, rgb(110, 84, 60), M.Mud, { yaw = 8 })
	end
	return 0.4
end
BUILD.tape = function(b, x, y, z)
	-- (police tape across nothing in particular)
	for _, s in { -1.1, 1.1 } do
		b:cyl(x + s, y + 0.06, z, 0.7, 0.12, INK, M.Metal)
		b:cyl(x + s, y + 1.3, z, 0.14, 2.5, STEEL, M.Metal)
	end
	for i = 0, 4 do
		b:box(x - 0.88 + i * 0.44, y + 2.2, z + 0.1, 0.44, 0.3, 0.05, if i % 2 == 0 then YELLOW else INK, M.SmoothPlastic)
	end
	return 1.9
end
BUILD.crystal = function(b, x, y, z)
	b:crystals(x, z, 5, rgb(110, 190, 255), 1.2, y)
	return 0.9
end
BUILD.bed = function(b, x, y, z)
	b:box(x, y + 0.7, z, 3, 0.5, 1.7, PALE, M.Fabric)
	b:box(x, y + 0.36, z, 3.1, 0.3, 1.8, WOOD, M.Wood)
	b:box(x - 1.1, y + 1.05, z, 0.7, 0.3, 1.2, rgb(250, 250, 250), M.Fabric)
	b:box(x + 0.4, y + 1.0, z, 2.1, 0.16, 1.74, BLUE, M.Fabric)
	return 1.2
end

function ClueProps.has(name: any): boolean
	return type(name) == "string" and BUILD[name] ~= nil
end
function ClueProps.ids(): { string }
	local out = {}
	for id in BUILD do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end
function ClueProps.build(b: any, name: string, x: number, y: number, z: number): number
	local build = BUILD[name]
	if not build then
		return 1
	end
	b:push("Clue_" .. name)
	local ok, h = pcall(build, b, x, y, z)
	b:pop()
	if not ok then
		warn("[ClueProps] " .. name .. ": " .. tostring(h))
	end
	return if ok and type(h) == "number" then h else 1
end

return ClueProps
