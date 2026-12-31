--[[
	HUNTER SCENES (BitLeveling): the 3D banner over every event card, one set per place the
	cards name (an event's `art`), built from real props (client/UI/HunterProps.luau) so each
	reads at a glance: a snowy street of shops with cars parked under the snow, a classroom with
	you at the board, a kitchen, a hospital ward, the Association's plaza, a Gate in the road
	behind police tape, a guild hall, a market, a rooftop, the subway, a park, a gym, a dungeon
	room, a news studio...

		HunterScenes.has(id) -> boolean            this place has its own set
		HunterScenes.ids() -> { id }               every place with its own set
		HunterScenes.kindOf(id) -> kind            home | school | city | hunter | dungeon (a set for
		                                           an id with none: its kind's set, never an empty floor)
		HunterScenes.envFor(id, card?, life?, over?) -> env   the hour, the season, the weather:
		                                           the card's words first ("snow", "midnight", "rain"),
		                                           then the life's year (BackdropSkyline/Plan, as the
		                                           backdrop behind the life screen), then the place's own
		HunterScenes.build(world, id, env, seed?) -> meta   the set, into `world` (a clone of a cached
		                                           template: each set is built once per hour and season)
		meta = { id, set, kind, time, light = { ambient, color, dir }, sky = { top, low },
		         at = { x, z }, yaw, pose, seat?, weapon, parts, ms, cached }

	Lit by a ViewportFrame's Ambient, LightColor and LightDirection only (no lights, particles or
	SurfaceGuis there): every set is designed in colour and value. The figure stands in a lane at
	x -6..4, z 0..1.5, in a pose the place gives it (Stage.diorama puts it there): walking down
	the street, at the board, sitting with a book, on guard in a Gate, shovelling snow.

	(A later job adds Rank Day's exam centre: SCENES gets an entry like the others.)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Props = require(script.Parent:WaitForChild("HunterProps"))

local HunterScenes = {}

local rgb, col, mix, dark, light = Props.rgb, Props.col, Props.mix, Props.dark, Props.light
local M = Enum.Material
local V3 = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad
local P = Props.P

-- ── the light, by the hour ──────────────────────────────────────────────────
local LIGHT = {
	day = { ambient = { 150, 150, 158 }, color = { 255, 244, 226 }, dir = { -0.45, -1, -0.65 } },
	dawn = { ambient = { 146, 136, 150 }, color = { 255, 210, 176 }, dir = { -0.9, -0.6, -0.55 } },
	dusk = { ambient = { 112, 92, 108 }, color = { 255, 168, 116 }, dir = { 0.8, -0.5, -0.55 } },
	night = { ambient = { 58, 64, 98 }, color = { 112, 124, 176 }, dir = { -0.3, -1, -0.5 } },
	inside = { ambient = { 150, 144, 138 }, color = { 255, 238, 216 }, dir = { -0.35, -1, -0.7 } },
	insideNight = { ambient = { 132, 124, 122 }, color = { 255, 222, 184 }, dir = { -0.35, -1, -0.7 } },
	dungeon = { ambient = { 74, 80, 108 }, color = { 170, 196, 255 }, dir = { -0.3, -1, -0.55 } },
}
local SKY = {
	day = { { 86, 140, 210 }, { 200, 222, 242 } },
	dawn = { { 104, 124, 184 }, { 250, 204, 176 } },
	dusk = { { 46, 40, 90 }, { 238, 138, 96 } },
	night = { { 6, 8, 22 }, { 34, 36, 72 } },
	snow = { { 160, 170, 190 }, { 222, 228, 238 } },
	rain = { { 66, 74, 90 }, { 124, 132, 148 } },
	inside = { { 18, 18, 22 }, { 40, 40, 46 } },
}
HunterScenes.LIGHT = LIGHT

-- ── the hour, the season and the weather ────────────────────────────────────
local WORDS = {
	-- (checked in order; the first that a card's title or text has wins for its kind)
	winter = { "snow", "snowy", "snowed", "snowfall", "snowman", "blizzard", "winter", "shovel", "sled", "sledge", "frost", "icicle", "freezing" },
	rain = { "rain", "rains", "raining", "rainy", "downpour", "drizzle", "storm", "typhoon", "monsoon", "umbrella", "puddle" },
	spring = { "spring", "cherry", "blossom", "blossoms", "petals" },
	autumn = { "autumn", "fallen leaves", "harvest", "chuseok", "maple", "persimmon" },
	summer = { "summer", "heatwave", "heat wave", "sweltering", "cicadas" },
	night = { "night", "midnight", "tonight", "nights", "moonlight", "after dark", "late shift", "3 a.m.", "2 a.m.", "small hours" },
	dusk = { "dusk", "sunset", "evening", "twilight" },
	dawn = { "dawn", "sunrise", "first light", "morning", "breakfast" },
}
local function hasWord(hay: string, w: string): boolean
	return string.find(hay, "%f[%w]" .. w .. "%f[%W]") ~= nil
end
local function firstOf(hay: string, list: { string }): boolean
	for _, w in list do
		if hasWord(hay, w) then
			return true
		end
	end
	return false
end
local function plain(t: any): string
	return if type(t) == "table" then tostring(t[1] or "") else tostring(t or "")
end

local Plan: any = nil
local function plan(): any
	if Plan == nil then
		Plan = false
		pcall(function()
			local mod = script.Parent.Parent:FindFirstChild("BackdropSkyline")
			mod = mod and mod:FindFirstChild("Plan")
			if mod then
				Plan = require(mod :: any)
			end
		end)
	end
	return Plan or nil
end

local function hash(text: string): number
	local h = 0
	for i = 1, #text do
		h = (h * 31 + string.byte(text, i)) % 1000003
	end
	return h
end
HunterScenes.hash = hash

-- ── the sets ────────────────────────────────────────────────────────────────
-- Each builder: (b, e, variant) -> meta. Screen-right is +X, the camera looks from +Z down the
-- lane; the back of the set is toward -Z. A phone sees about x -12..12 at the figure, a PC
-- about -22..22: what says where you are stays in the middle.

local SCENES: { [string]: any } = {}

local function streetGround(b: any, e: any, o: any?)
	o = o or {}
	local snow = b.winter
	local pave = if snow then P.snow else (o.pave or P.paving)
	-- the near pavement (you on it), the kerb, the road, the far pavement
	b:ground(0, 1.5, 140, 8, pave, if snow then M.Snow else M.Concrete, { name = "Pavement" })
	if snow and e.pose == "shovel" then
		-- the strip you've cleared so far
		b:box(-12, 0.02, 0.6, 22, 0.04, 2.6, rgb(150, 150, 150), M.Concrete, { name = "Cleared" })
	elseif not snow then
		for i = -6, 6 do
			b:box(i * 6, 0.01, 1.5, 0.12, 0.02, 8, dark(pave, 0.12), M.Concrete)
		end
	end
	b:box(0, 0.15, -2.6, 140, 0.5, 0.6, if snow then rgb(220, 226, 236) else P.curb, M.Concrete, { role = "curb", turn = 90 })
	b:box(0, -0.55, -8.6, 140, 0.9, 12, if b.rain then rgb(40, 42, 48) else P.asphalt, M.Asphalt, { name = "Road" })
	if snow then
		-- slush in the wheel tracks, snow along both edges
		b:box(0, -0.08, -4.4, 140, 0.06, 2.6, P.snowShade, M.Snow)
		b:box(0, -0.08, -13, 140, 0.06, 2.4, P.snowShade, M.Snow)
	end
	-- the centre line (two yellow), and a crossing
	for _, dz in { -0.25, 0.25 } do
		b:box(0, -0.09, -8.6 + dz, 140, 0.03, 0.18, rgb(236, 196, 50), M.SmoothPlastic)
	end
	if not o.noCrossing then
		for i = 0, 4 do
			b:box((o.crossX or 9) + i * 2.2, -0.08, -8.6, 1.2, 0.04, 11, if snow then rgb(210, 214, 222) else rgb(232, 232, 226), M.SmoothPlastic)
		end
	end
	b:ground(0, -18, 140, 7, pave, if snow then M.Snow else M.Concrete, { name = "FarPavement" })
	b:box(0, 0.15, -14.6, 140, 0.5, 0.6, if snow then rgb(220, 226, 236) else P.curb, M.Concrete)
	if b.rain then
		for _, pz in { { -6, -5 }, { 9, -11 }, { -16, 2.2 } } do
			b:cyl(pz[1], -0.02 + (if pz[2] > 0 then 0.1 else 0), pz[2], 4.6, 0.04, rgb(70, 84, 104), M.Glass, { refl = 0.3, name = "Puddle" })
		end
	end
end

local SHOP_COLORS = { rgb(196, 64, 60), rgb(46, 120, 96), rgb(40, 96, 170), rgb(226, 160, 40), rgb(120, 70, 150), rgb(214, 96, 40) }
local WALLS = { rgb(214, 206, 192), rgb(178, 160, 140), rgb(150, 118, 96), rgb(196, 200, 204), rgb(226, 220, 206), rgb(136, 140, 150) }

local function shopRow(b: any, z: number, x0: number, x1: number, o: any?)
	local r = b.r
	o = o or {}
	local x = x0
	local i = 0
	while x < x1 do
		i += 1
		local w = r(10, 15)
		local tall = r() < (o.tall or 0.5)
		local h = if tall then r(18, 28) else r(8.5, 12)
		local style = if tall then (if r() < 0.5 then "apartment" else "brick") else "shop"
		if o.offices and tall and r() < 0.5 then
			style = "office"
		end
		b:facade(x + w / 2, z - r(0, 1.2), w, h, { style = style, wall = WALLS[(i + math.floor(r() * 3)) % #WALLS + 1], awning = SHOP_COLORS[(i * 2 + math.floor(r() * 2)) % #SHOP_COLORS + 1], depth = 8 })
		x += w + r(0, 0.6)
	end
end

-- THE STREET: an everyday street of shops and flats; you walk along the near pavement
SCENES.street = {
	kind = "city",
	time = "day",
	build = function(b, e, variant)
		local r = b.r
		local night = variant == "night"
		local houses = e.block == "houses"
		streetGround(b, e, { crossX = 10, noCrossing = houses })
		if houses then
			-- a street of houses: pitched roofs, low walls and gates, a villa block or two
			local x = -62
			local i = 0
			local roofs = { rgb(64, 84, 110), rgb(150, 64, 50), rgb(70, 110, 90), rgb(110, 80, 60) }
			local walls = { rgb(232, 224, 206), rgb(214, 200, 180), rgb(236, 232, 226), rgb(200, 186, 170) }
			while x < 62 do
				i += 1
				if i % 3 == 0 then
					local w = r(13, 16)
					b:facade(x + w / 2, -21, w, r(13, 16), { style = "brick", shop = false, wall = rgb(150, 100, 80), depth = 8 })
					x += w + 1
				else
					local w = r(11, 14)
					b:house(x + w / 2, -21, w, r(6.5, 7.5), { roof = roofs[i % #roofs + 1], wall = walls[i % #walls + 1], doorX = r(-2, 2) })
					x += w + 1
				end
			end
			for k = -6, 6 do
				b:box(k * 10, 1.1, -15.8, 9, 2.2, 0.6, rgb(170, 150, 130), M.Brick, { name = "GardenWall" })
				if b.winter then
					b:box(k * 10, 2.35, -15.8, 9, 0.3, 0.7, P.snow, M.Snow)
				end
			end
		else
			shopRow(b, -21.5, -60, 60, { tall = 0.55 })
		end
		-- trees and lamps along both kerbs, a pole with its wires
		b:tree(-19, -17.2, 12)
		b:tree(5, -17.2, 11)
		b:tree(27, -17.2, 12)
		b:lamp(-10, -2.1, 0)
		b:lamp(18, -2.1, 0)
		b:lamp(-28, -15.6, 180)
		b:lamp(6, -15.6, 180)
		b:utilityPole(7.5, -1.9)
		-- parked on the far side, and one going by
		b:car(-15, -11.6, 90, rgb(236, 236, 236), "car_sedan")
		b:car(15, -11.6, 90, rgb(36, 40, 46), "car_hatch")
		b:car(-34, -5.6, -90, rgb(160, 40, 44), "car_suv")
		if not night then
			b:busStop(-33, -17)
		end
		-- the near pavement: a bin, a hydrant; a vending machine by a shop door over the road
		b:bin(11, -1.1)
		b:hydrant(-7.5, -1.3)
		b:vending(-6, -17.4, rgb(40, 110, 200))
		if b.winter then
			for i = -5, 5 do
				b:drift(i * 7.3 + r(-1.5, 1.5), -2.1, r(4.5, 6.5), 1.8, r(1.2, 1.8))
				b:drift(i * 8 + r(-2, 2), -14.2, r(5, 7), 1.8, r(1, 1.6))
			end
		end
		b:weatherIn(-22, 22, -10, 6, 0.5, 11, 36)
		local pose = e.pose or (if b.rain then "umbrella" else "walk")
		return { at = { -2.2, 0.9 }, yaw = if pose == "shovel" then 0.55 else 0.42, pose = pose }
	end,
}

-- THE NIGHT STREET: a convenience store's light on a dark corner, flats above with their windows lit
SCENES.night = {
	kind = "city",
	time = "night",
	build = function(b, e)
		streetGround(b, e, { noCrossing = true })
		shopRow(b, -21.5, -60, -9, { tall = 0.7 })
		shopRow(b, -21.5, 13, 60, { tall = 0.7 })
		-- the store on the corner: all glass and white light
		b:push("Store")
		b:box(2, 6.5, -24, 22, 13, 6, rgb(206, 208, 212), M.Concrete, { role = "facade_shops" })
		-- (the window lit from inside: four panes, each small enough to glow under the neon rule)
		for i = 0, 3 do
			b:box(-5.5 + i * 5, 2.6, -20.9, 4.7, 4.6, 0.2, rgb(226, 238, 244), M.Neon, { name = "StoreGlass" })
		end
		b:box(2, 2.6, -20.95, 20.4, 4.8, 0.1, rgb(60, 64, 70), M.Metal)
		for i = 0, 5 do
			b:box(-6 + i * 3.4, 2.4, -20.75, 2.6, 0.35, 0.1, rgb(150, 170, 190), M.SmoothPlastic)
			b:box(-6 + i * 3.4, 1.4, -20.75, 2.6, 0.35, 0.1, rgb(210, 120, 90), M.SmoothPlastic)
		end
		b:box(2, 5.4, -20.6, 22, 1.4, 0.4, rgb(40, 150, 110), M.SmoothPlastic, { name = "Fascia" })
		b:box(2, 5.4, -20.35, 22, 0.2, 0.1, rgb(240, 250, 246), M.Neon, { name = "StoreStrip" })
		b:box(-4, 5.4, -20.3, 3.2, 0.8, 0.1, rgb(255, 160, 60), M.Neon, { name = "StoreSign" })
		b:pop()
		b:facade(2, -26.5, 22, 26, { style = "apartment", wall = rgb(170, 172, 180), shop = false, depth = 6 })
		-- a table outside it, plastic chairs, the vending machines
		b:table(-3, -17.2, 3, 3, rgb(40, 120, 200), 2.4)
		b:chair(-5.3, -17.2, 90, rgb(40, 120, 200))
		b:vending(10, -17.6, rgb(200, 40, 50))
		b:vending(13.4, -17.6, rgb(240, 240, 240))
		b:lamp(-12, -2.1, 0, rgb(255, 210, 140))
		b:lamp(16, -2.1, 0, rgb(255, 210, 140))
		b:car(-20, -11.6, 90, rgb(70, 74, 84), "car_sedan")
		b:utilityPole(20, -1.9)
		b:bin(-9, -1.1)
		b:weatherIn(-22, 22, -10, 6, 0.5, 11, 30)
		return { at = { -1.8, 0.9 }, yaw = 0.35, pose = e.pose or (if b.rain then "umbrella" else "walk") }
	end,
}

-- A BACK ALLEY: a narrow way behind the shops: pipes, units, back doors, bags out for collection
SCENES.alley = {
	kind = "city",
	time = "night",
	build = function(b, e, variant)
		local r = b.r
		local wet = b.rain or variant == "hunter"
		b:ground(0, -2, 100, 20, if b.winter then P.snow else rgb(66, 64, 62), if b.winter then M.Snow else M.Concrete)
		b:box(0, 0.01, -1, 100, 0.02, 0.8, rgb(44, 44, 46), M.Concrete, { name = "Gutter" })
		-- the back walls of two blocks, and the slot between them out to a lit street
		local walls = { { -26, 26, rgb(120, 96, 84), M.Brick }, { 14, 22, rgb(130, 132, 136), M.Concrete } }
		for i, w in walls do
			b:box(w[1], 11, -8, w[2], 22, 4, w[3], w[4], { name = "BackWall" })
			local _ = i
		end
		b:box(3.5, 5, -14, 3, 10, 0.4, if b.night then rgb(255, 200, 130) else rgb(200, 210, 220), if b.night then M.Neon else M.SmoothPlastic, { name = "StreetBeyond", t = 0.2 })
		b:box(3.5, 0.02, -10, 3, 0.04, 6, rgb(90, 80, 70), M.Concrete)
		-- pipes down the walls, the units on brackets, a back door with its light
		for _, x in { -34, -21, -9, 18, 24 } do
			b:cyl(x, 9, -5.8, 0.5, 18, rgb(90, 94, 100), M.Metal)
		end
		for _, u in { { -28, 4.5 }, { -16, 6.8 }, { -4, 3.4 }, { 11, 5 }, { 21, 8.4 } } do
			b:box(u[1], u[2], -5.4, 3.2, 2.4, 1.8, rgb(214, 216, 212), M.Metal, { role = "roof_unit" })
			b:disc(u[1] - 0.6, u[2], -4.48, 1.6, 0.05, rgb(60, 62, 66), M.Metal)
		end
		b:box(-12, 2.6, -5.9, 3, 5.2, 0.3, rgb(70, 90, 80), M.Metal, { name = "BackDoor" })
		b:box(-12, 5.8, -5.6, 0.8, 0.5, 0.6, rgb(255, 226, 160), M.Neon, { name = "DoorLight" })
		-- a small lit sign (a karaoke room's) and the stairs up the side of the far block
		b:box(16, 7.4, -5.6, 1.2, 3.6, 0.3, rgb(255, 80, 150), M.Neon, { name = "Sign" })
		b:wedge(CF(26, 3, -4.8) * ANG(0, rad(-90), 0), 2.4, 6, 8, rgb(110, 112, 116), M.Metal)
		b:rod(V3(22, 3.4, -3.6), V3(30, 9.4, -3.6), 0.15, rgb(60, 62, 66), M.Metal)
		-- bags, crates, a bin, a bike
		for i = 1, 5 do
			b:blob(-24 + i * 1.3 + r(-0.3, 0.3), 0.8, -4.6 + r(-0.4, 0.4), 1.8, 1.6, 1.6, rgb(26, 28, 32), M.Plastic)
		end
		b:box(7, 1, -4.8, 2.6, 2, 2, rgb(150, 110, 70), M.WoodPlanks, { role = "crate" })
		b:box(7.3, 2.9, -4.9, 2, 1.8, 1.8, rgb(140, 104, 66), M.WoodPlanks, { role = "crate" })
		b:bin(-6.5, -4.6, rgb(56, 92, 70))
		b:box(-31, 7, -5.4, 6, 0.12, 0.12, rgb(40, 40, 40))
		for i = 0, 3 do
			b:box(-33 + i * 1.5, 6.3, -5.35, 1.1, 1.3, 0.08, ({ rgb(220, 220, 214), rgb(90, 130, 190), rgb(200, 90, 90), rgb(230, 210, 120) })[i + 1], M.Fabric)
		end
		if wet then
			b:cyl(-3, 0.03, -2.4, 5, 0.03, rgb(70, 76, 96), M.Glass, { refl = 0.35, name = "Puddle" })
			b:cyl(9, 0.03, 0.8, 3.4, 0.03, rgb(70, 76, 96), M.Glass, { refl = 0.35, name = "Puddle" })
		end
		if b.winter then
			b:drift(-18, -4.5, 8, 2, 1.4)
			b:drift(14, -4.6, 6, 2, 1.2)
		end
		b:weatherIn(-20, 20, -4, 6, 0.5, 10, 24)
		return { at = { -1.2, 0.8 }, yaw = 0.3, pose = e.pose or "stand", weapon = variant == "hunter" }
	end,
}

-- THE GATE IN THE ROAD: a Gate open in the middle of a street, the police line, the Association's van
local function gateSite(b: any, e: any, look: any, o: any?)
	o = o or {}
	local r = b.r
	streetGround(b, e, { noCrossing = true })
	shopRow(b, -21.5, -40, 42, { tall = 0.6 })
	-- the Gate, standing in the road
	local gx, gy, gz = o.gx or 8, o.gy or 6.3, -9.4
	b:gate(gx, gy, gz, o.radius or 5.6, look)
	b:crystals(gx - 4.6, gz + 1.4, 4, look.rim, 0.8)
	b:crystals(gx + 5.2, gz + 0.8, 3, look.rim, 0.7)
	-- the police line across the near lane
	local pts = {}
	for i = 0, 7 do
		table.insert(pts, V3(-20 + i * 6.2, 0, -3.6 + (if i % 2 == 0 then 0 else -0.4)))
	end
	b:cordon(pts)
	b:policeCar(-14, -8.2, 70)
	b:car(27, -10.6, -80, rgb(240, 242, 246), "car_van")
	b:box(27, 2.2, -10.6, 13.2, 0.7, 6.5, rgb(40, 90, 200), M.SmoothPlastic, { yaw = -80, name = "VanStripe" })
	b:barrier(-4, -12.6, 7, 0)
	b:barrier(20, -12.8, 7, 0)
	b:floodlight(-7, -13.2, V3(gx, gy, gz))
	b:floodlight(22, -13.4, V3(gx, gy, gz))
	for _, c in { { -9, -2.5 }, { 12, -2.6 }, { 16.5, -2.4 } } do
		b:cone(c[1], c[2])
	end
	b:board(-26, -3.2, 6, 3, rgb(244, 206, 40), rgb(30, 30, 30))
	b:lamp(-11, -2.1, 0)
	b:motes(14, gx - 9, gx + 9, 1, 12, gz - 1, gz + 6, look.rim)
	if b.winter then
		for i = -3, 3 do
			b:drift(i * 12 + r(-2, 2), -14.2, r(5, 7), 1.8, r(1, 1.6))
		end
	end
	b:weatherIn(-22, 22, -10, 6, 0.5, 11, 30)
end
local BLUE_GATE = { rim = rgb(110, 176, 255), swirl = rgb(40, 70, 190) }
SCENES.gate_street = {
	kind = "hunter",
	time = "dusk",
	build = function(b, e)
		gateSite(b, e, BLUE_GATE)
		return { at = { -4.2, 0.9 }, yaw = 0.62, pose = e.pose or "ready", weapon = true }
	end,
}
-- A RED GATE: the same road, the Gate red and the frost crept out of it
SCENES.red_gate = {
	kind = "hunter",
	time = "night",
	build = function(b, e)
		local look = { rim = rgb(255, 70, 70), swirl = rgb(150, 20, 30) }
		gateSite(b, e, look, { gx = 6 })
		-- frost round its foot, and red warning boards
		b:blob(6, 0.05, -6.4, 16, 0.25, 6, rgb(214, 230, 246), M.Ice, { name = "Frost" })
		b:crystals(1, -6, 3, rgb(200, 236, 255), 0.7)
		b:board(19, -3.2, 6, 3, rgb(200, 30, 36), rgb(255, 255, 255))
		return { at = { -4.2, 0.9 }, yaw = 0.6, pose = e.pose or "ready", weapon = true }
	end,
}

-- A GATE FOR SALE (UI/AuctionBoard): the Gate and nothing in front of it, in its rank's color, on
-- ground its own inside has already spilled over; the city stands dark behind.
-- env.lot = { id, rim, swirl, ground, glow, odd? }
SCENES.gate_lot = {
	kind = "hunter",
	time = "night",
	build = function(b, e)
		local r = b.r
		local lot = e.lot or { rim = BLUE_GATE.rim, swirl = BLUE_GATE.swirl, ground = rgb(84, 88, 104), glow = BLUE_GATE.rim }
		local ground, glow = col(lot.ground), col(lot.glow)
		b:ground(0, -8, 120, 40, mix(ground, rgb(20, 22, 32), 0.45), M.Slate)
		b:skyline(-34, -48, 48, 9, 24)
		-- what came out with it: a low swell of its own ground, broken rock at both sides
		b:blob(0, 0, -7, 26, 1.6, 11, ground, M.Slate, { name = "Spill" })
		b:blob(-9, 0, -3.4, 10, 1.1, 5, mix(ground, rgb(255, 255, 255), 0.08), M.Slate, { name = "Spill" })
		for i = 1, 7 do
			local side = if i % 2 == 0 then 1 else -1
			local s = r(1.1, 2.7)
			b:rock(side * r(6.4, 12.5), r(-10, -3), s * 1.3, s, mix(ground, rgb(255, 255, 255), r(0.04, 0.16)))
		end
		b:gate(0, 6, -8, 5.4, { rim = lot.rim, swirl = lot.swirl })
		if lot.odd then
			-- (a Double Dungeon's reading: a second, smaller one stands in its shadow)
			b:gate(7.6, 3.4, -9.6, 2.5, { rim = lot.rim, swirl = lot.swirl })
		end
		b:crystals(-6.4, -5.4, 5, glow, 1.15)
		b:crystals(6.2, -4.6, 4, glow, 0.95)
		b:crystals(-10.6, -7.6, 3, glow, 0.8)
		b:motes(18, -9, 9, 1, 12, -9, -1, col(lot.rim))
		return { at = { 0, 2 }, yaw = 0, pose = "stand", weapon = false, cam = { eye = { 3.6, 5.4, 17 }, at = { 0.2, 4.1, -8 } } }
	end,
}

-- A GATE SITE: a Gate on waste ground, fenced off by the Association: containers, tents, lights
SCENES.hunter_site = {
	kind = "hunter",
	time = "night",
	build = function(b, e)
		local r = b.r
		b:ground(0, -8, 140, 34, if b.winter then P.snow else rgb(112, 102, 90), if b.winter then M.Snow else M.Ground)
		for i = 1, 10 do
			b:blob(r(-30, 30), 0, r(-16, 2), r(3, 7), 0.4, r(2, 4), if b.winter then P.snowShade else rgb(96, 88, 78), M.Ground)
			local _ = i
		end
		-- the fence: white panels with a blue band, all along the back
		for i = -6, 6 do
			b:box(i * 6.2, 3.2, -19, 6, 6.4, 0.25, rgb(232, 234, 236), M.Metal, { role = "barrier_panel" })
			b:box(i * 6.2, 1.2, -18.85, 6, 0.9, 0.06, rgb(40, 90, 200), M.SmoothPlastic)
		end
		b:skyline(-40, -70, 70, 14, 34)
		-- the Gate, standing on the ground in the middle of it all
		local look = BLUE_GATE
		b:gate(4, 6.6, -12, 6, look)
		b:crystals(-1, -10.4, 4, look.rim, 0.9)
		b:crystals(9.5, -11, 3, look.rim, 0.8)
		-- the command post: two containers, a tent, a generator
		b:box(-22, 3.4, -13, 13, 6.8, 5.4, rgb(40, 90, 170), M.Metal, { role = "shipping_container" })
		b:box(-22, 9.9, -13.4, 12, 6.2, 5.2, rgb(220, 222, 226), M.Metal, { role = "shipping_container" })
		b:box(-22, 3.6, -10.25, 3, 1.8, 0.1, if b.night then rgb(255, 230, 180) else rgb(80, 96, 110), if b.night then M.Neon else M.Glass)
		b:push("Tent")
		b:wedge(CF(23, 5.5, -10) * ANG(0, rad(180), 0), 10, 1.5, 6, rgb(40, 96, 200), M.Fabric)
		for _, s in { -1, 1 } do
			for _, t in { -1, 1 } do
				b:box(23 + s * 4.6, 2.4, -10 + t * 2.6, 0.2, 4.8, 0.2, rgb(200, 200, 204), M.Metal)
			end
		end
		b:table(23, -10, 6, 2.2, rgb(220, 220, 216), 2.5)
		b:box(22, 3.4, -10, 2, 1.2, 0.12, rgb(80, 160, 230), M.Neon, { name = "Laptop" })
		b:pop()
		b:box(14, 1.4, -16, 3.6, 2.8, 2.2, rgb(220, 180, 40), M.Metal, { name = "Generator" })
		b:floodlight(-10, -15, V3(4, 6, -12))
		b:floodlight(17, -15.5, V3(4, 6, -12))
		local pts = {}
		for i = 0, 6 do
			table.insert(pts, V3(-16 + i * 6, 0, -5.2))
		end
		b:cordon(pts)
		b:cone(-19, -4.4)
		b:cone(21, -4.6)
		b:motes(16, -8, 16, 1, 13, -14, -4, look.rim)
		b:weatherIn(-22, 22, -10, 6, 0.5, 11, 30)
		return { at = { -4.4, 0.8 }, yaw = 0.55, pose = e.pose or "ready", weapon = true }
	end,
}

-- INSIDE A GATE: a dungeon room of rock, crystal grown out of the walls, a door at the far end
local function dungeonRoom(b: any, look: any, o: any?)
	o = o or {}
	local r = b.r
	-- (the walked dungeons' palettes are dark for real light; a ViewportFrame has none, so each is
	-- lifted toward its own light here)
	local floorC = mix(col(look.floor), col(look.light), 0.12):Lerp(Color3.new(1, 1, 1), 0.1)
	local wallC = mix(col(look.wall), col(look.light), 0.1):Lerp(Color3.new(1, 1, 1), 0.14)
	local glow = col(look.light)
	b:ground(0, -6, 140, 40, floorC, look.floorMat or M.Slate, { name = "Floor" })
	for i = 1, 8 do
		b:box(r(-30, 30), 0.02, r(-14, 3), r(3, 8), 0.06, r(2, 5), dark(floorC, r(0.1, 0.3)), look.floorMat or M.Slate, { yaw = r(0, 90), name = "Flag" })
		local _ = i
	end
	-- the pool of the Gate's light on the floor, from the way on
	b:cyl(o.archX or 6, 0.04, -9, 14, 0.04, glow, M.Neon, { t = 0.82, name = "Pool" })
	-- the walls: slabs of rock all along the back, and the roof coming down over them
	local x = -44
	while x < 44 do
		local w = r(7, 12)
		b:rock(x + w / 2, -15 - r(0, 3), w, r(10, 20), mix(wallC, dark(wallC, 0.45), r()), { mat = look.wallMat })
		x += w * 0.8
	end
	b:box(0, 13.5, -12, 140, 4, 30, dark(wallC, 0.45), look.wallMat or M.Slate, { name = "Roof" })
	for i = 1, 7 do
		b:spire(r(-26, 26), r(-12, -4), r(3, 6), dark(wallC, 0.15), { hang = true, top = 11.6 })
		local _ = i
	end
	for _, sx in { -16, -9, 13, 21 } do
		b:spire(sx + r(-1.5, 1.5), r(-9, -5), r(3.5, 6.5), mix(wallC, floorC, 0.5))
	end
	-- the Gate's own pieces (o.pieces: torches, timbers, ice, roots... by the place)
	if o.pieces then
		o.pieces(b, floorC, wallC, glow)
	end
	-- the way on: an arch of cut stone at the far end, the light past it
	if o.arch ~= false then
		local ax = o.archX or 6
		b:push("Arch")
		b:box(ax - 4, 4.8, -13, 1.8, 9.6, 1.8, light(wallC, 0.15), M.Cobblestone, { role = "arch_stone" })
		b:box(ax + 4, 4.8, -13, 1.8, 9.6, 1.8, light(wallC, 0.15), M.Cobblestone, { cover = true })
		b:box(ax, 10, -13, 10, 1.6, 2, light(wallC, 0.15), M.Cobblestone, { cover = true })
		b:box(ax, 4.6, -13.6, 6.2, 9.2, 0.3, dark(glow, 0.72), M.Neon, { name = "DoorLight", t = 0.1 })
		b:box(ax, 4.6, -13.3, 6, 9, 0.1, glow, M.Neon, { name = "DoorGlow", t = 0.8 })
		b:pop()
	end
	-- crystal grown through it, lighting it
	for _, c in { { -12, -8.5, 5, 1.1 }, { -24, -10, 4, 1 }, { 15, -9, 4, 0.9 }, { 26, -10.5, 5, 1.2 }, { -3, -11, 3, 0.7 } } do
		b:crystals(c[1], c[2], c[3], glow, c[4])
	end
	b:motes(22, -22, 22, 0.8, 10, -10, 4, light(glow, 0.3))
	-- (something watching from the dark)
	if o.eyes ~= false then
		for _, s in { -0.35, 0.35 } do
			b:box(-19 + s, 3.6, -12.5, 0.32, 0.18, 0.1, rgb(255, 60, 50), M.Neon, { name = "Eye" })
		end
	end
end
HunterScenes.dungeonRoom = dungeonRoom
SCENES.gate_cave = {
	kind = "dungeon",
	time = "dungeon",
	build = function(b, e)
		dungeonRoom(b, { floor = rgb(70, 64, 66), wall = rgb(66, 62, 74), light = rgb(96, 208, 255) })
		return { at = { -3.4, 0.8 }, yaw = 0.45, pose = e.pose or "guard", weapon = true, light = { ambient = { 104, 112, 140 }, color = { 170, 214, 255 }, dir = { -0.3, -1, -0.6 } } }
	end,
}

-- A MARKET: a row of stalls under striped canopies, their goods out, the bulbs strung over them
SCENES.market = {
	kind = "city",
	time = "day",
	build = function(b, e, variant)
		local r = b.r
		b:ground(0, -4, 140, 30, if b.winter then rgb(190, 194, 202) else rgb(132, 124, 116), M.Concrete)
		shopRow(b, -20, -60, 60, { tall = 0.3 })
		local canopies = { rgb(46, 110, 200), rgb(220, 60, 50), rgb(40, 150, 100), rgb(240, 170, 40), rgb(140, 80, 170) }
		local goods = {
			{ rgb(240, 120, 40), rgb(250, 200, 60), rgb(220, 50, 50) },
			{ rgb(110, 180, 70), rgb(70, 140, 60), rgb(200, 220, 120) },
			{ rgb(230, 230, 220), rgb(200, 90, 80), rgb(180, 140, 100) },
			{ rgb(120, 200, 240), rgb(110, 170, 255), rgb(170, 120, 255) }, -- (a crystal stall: mana stones)
		}
		local x = -40
		local i = 0
		while x < 40 do
			i += 1
			local w = r(8, 10)
			b:stall(x + w / 2, -9.5, w, canopies[i % #canopies + 1], goods[(if variant == "hunter" and i % 2 == 0 then 4 else i % 3 + 1)])
			x += w + 1.2
		end
		-- bunting strung across, crates and a hand cart out front
		for k = -1, 1, 2 do
			local a, c = V3(-30, 9.2, -6 + k), V3(30, 9.2, -6 + k)
			b:rod(a, c, 0.06, rgb(60, 60, 60))
			for j = 0, 14 do
				if b.night or b.dusk then
					-- (after dark: a string of warm bulbs instead of the flags)
					b:ball(-28 + j * 4, 8.85, -6 + k, 0.55, if j % 3 == 0 then rgb(255, 190, 120) else rgb(255, 226, 160), M.Neon, { name = "Bulb" })
				else
					b:box(-28 + j * 4, 8.7, -6 + k, 1.2, 0.9, 0.06, canopies[(j % #canopies) + 1], M.Fabric, { roll = 45 })
				end
			end
		end
		for _, c in { { -12, -4.6 }, { 13, -4.8 }, { 15.6, -4.4 } } do
			b:box(c[1], 0.9, c[2], 2.2, 1.8, 1.8, rgb(170, 130, 84), M.WoodPlanks, { role = "crate" })
			b:blob(c[1], 2, c[2], 1.8, 0.6, 1.5, ({ rgb(240, 120, 40), rgb(110, 180, 70), rgb(220, 50, 50) })[math.floor(r() * 3) + 1])
		end
		b:push("Cart")
		b:box(-19, 2, -3.8, 5, 1, 2.6, rgb(120, 90, 60), M.WoodPlanks)
		b:cylX(-19, 1.2, -2.4, 2, 0.3, rgb(40, 40, 42))
		b:rod(V3(-21.5, 2.2, -3.8), V3(-24.5, 1.2, -3.8), 0.2, rgb(110, 80, 54), M.Wood)
		b:pop()
		b:weatherIn(-22, 22, -10, 6, 0.5, 11, 26)
		return { at = { -1.6, 0.6 }, yaw = 0.2, pose = e.pose or "stand", weapon = variant == "hunter" }
	end,
}

-- A ROOFTOP: the green-painted roof of a block, a water tank, the washing out, the city beyond
SCENES.rooftop = {
	kind = "city",
	time = "dusk",
	build = function(b, e, variant)
		local r = b.r
		b:ground(0, -2, 140, 22, if b.winter then P.snow else rgb(70, 124, 96), if b.winter then M.Snow else M.SmoothPlastic, { name = "Roof" })
		-- the parapet and its rail
		b:box(0, 1.6, -7.5, 140, 3.2, 1, rgb(190, 186, 178), M.Concrete, { role = "roof_parapet" })
		b:railing(-40, 40, -7.6, 4.6, rgb(70, 76, 84))
		if b.winter then
			b:box(0, 3.35, -7.5, 140, 0.3, 1.1, P.snow, M.Snow)
		end
		-- the city beyond, and the towers far off
		b:skyline(-60, -90, 90, 26, 42, nil, -26)
		b:skyline(-110, -120, 120, 30, 60, if b.night then rgb(22, 24, 38) elseif b.dusk then rgb(110, 84, 108) else rgb(170, 182, 198), -30)
		-- the rooftop room (an oktapbang), its door and window
		b:push("RoofRoom")
		b:box(-21, 4.5, -2, 12, 9, 8, rgb(222, 218, 206), M.Concrete)
		b:box(-21, 9.2, -2, 13, 0.6, 9, rgb(60, 110, 150), M.Metal)
		b:box(-17.5, 2.6, 2.06, 2.4, 5.2, 0.12, rgb(70, 110, 140), M.Metal)
		b:box(-23, 4.4, 2.06, 3.2, 2.2, 0.12, if b.night or b.dusk then rgb(255, 210, 140) else rgb(110, 130, 150), if b.night then M.Neon else M.Glass)
		b:pop()
		-- the tank, the units, the washing
		b:cyl(19, 5, -4, 6, 6, rgb(70, 110, 170), M.Plastic, { name = "WaterTank" })
		b:box(19, 1, -4, 6.4, 2, 6.4, rgb(90, 92, 96), M.Metal)
		for i = 0, 2 do
			b:box(10 + i * 3.6, 1.3, -5.6, 3, 2.6, 2, rgb(214, 216, 212), M.Metal, { role = "roof_unit" })
		end
		b:rod(V3(-12, 6.2, -4.5), V3(6, 6.4, -4.5), 0.08, rgb(60, 60, 60))
		local cloths = { rgb(240, 240, 236), rgb(90, 140, 210), rgb(230, 120, 110), rgb(250, 220, 120), rgb(150, 200, 150) }
		for i = 0, 5 do
			b:box(-10.5 + i * 3, 5.4 + r(-0.2, 0.2), -4.5, 2, r(1.2, 2), 0.08, cloths[i % #cloths + 1], M.Fabric)
		end
		-- a plastic table, two chairs, a pot of chilli plants
		b:table(30, -1, 4, 3, rgb(230, 230, 226), 2.4)
		b:plant(-12.5, -5.6, 3)
		b:weatherIn(-22, 22, -8, 6, 0.5, 11, 30)
		return { at = { -2.4, 0.6 }, yaw = 0.25, pose = e.pose or "stand", weapon = variant == "hunter" }
	end,
}

-- A BUS STOP: the shelter, the bus pulled in behind you
SCENES.bus = {
	kind = "city",
	time = "day",
	build = function(b, e)
		streetGround(b, e, { noCrossing = true })
		shopRow(b, -21.5, -60, 60, { tall = 0.5 })
		b:bus(8, -5.8, rgb(56, 150, 90), -1)
		b:busStop(-9.5, -1.4)
		b:lamp(-24, -2.1, 0)
		b:tree(-31, -17, 12)
		b:tree(26, -17, 12)
		b:car(-26, -11.6, 90, rgb(200, 200, 204), "car_sedan")
		if b.winter then
			b:drift(-26, -2.1, 6, 1.8, 1.4)
			b:drift(24, -2.1, 6, 1.8, 1.4)
		end
		b:weatherIn(-22, 22, -10, 6, 0.5, 11, 30)
		return { at = { -1.6, 1.5 }, yaw = 0.25, pose = e.pose or (if b.rain then "umbrella" else "stand") }
	end,
}

-- INSIDE A BUS AT NIGHT, where the buses sleep: the seats in twos, the yellow poles, the straps, one lamp
-- left on, and through the windows all the others in their rows
SCENES.night_bus = {
	kind = "city",
	time = "night",
	build = function(b, e)
		local green, trim, cloth = rgb(56, 132, 88), rgb(204, 210, 206), rgb(64, 96, 168)
		local steel, yellow, black = rgb(188, 194, 202), rgb(232, 188, 62), rgb(12, 16, 32)
		b:ground(0, -1, 70, 14, rgb(78, 82, 92), M.SmoothPlastic, { name = "BusFloor" })
		for i = -16, 16 do
			b:box(i * 2, 0.02, -1, 0.1, 0.03, 14, rgb(62, 66, 74))
		end
		b:box(0, 0.04, 2.4, 70, 0.05, 0.3, yellow)
		-- the yard outside: a lamp, and the other buses
		b:box(0, 8, -30, 150, 30, 0.6, rgb(20, 26, 54), M.SmoothPlastic, { name = "NightSky" })
		b:blob(-13.4, 12.4, -24, 1.5, 1, 1.5, rgb(255, 218, 158), M.Neon, { name = "YardLamp" })
		b:rod(V3(-13.4, 0, -24.4), V3(-13.4, 12.4, -24.4), 0.3, rgb(40, 44, 58))
		for i = -3, 3 do
			local bx = i * 13.4 + 2
			b:push("OtherBus")
			b:box(bx, 4.6, -16, 12, 6.8, 4, mix(green, black, 0.42), M.SmoothPlastic)
			b:box(bx, 6, -13.96, 10.8, 2.5, 0.1, rgb(30, 42, 78), M.Glass)
			b:box(bx, 3.9, -13.94, 12, 0.36, 0.1, mix(trim, black, 0.4))
			for _, w in { -3.6, 3.6 } do
				b:disc(bx + w, 1.4, -13.9, 2.2, 0.3, rgb(16, 18, 26))
			end
			b:pop()
		end
		-- this one's side: under the windows, over them, the posts between
		b:box(0, 1.8, -5.6, 70, 3.6, 0.5, trim, M.SmoothPlastic, { name = "Side" })
		b:box(0, 3.7, -5.3, 70, 0.34, 0.4, rgb(72, 80, 90), M.Metal)
		b:box(0, 10.6, -5.6, 70, 3, 0.5, trim, M.SmoothPlastic, { name = "Side" })
		b:box(0, 3, -5.32, 70, 0.5, 0.06, green)
		for i = -5, 5 do
			b:box(i * 6.6 + 3.3, 6.4, -5.6, 0.7, 5.6, 0.5, rgb(72, 80, 90), M.SmoothPlastic, { name = "Post" })
			b:box(i * 6.6, 10.2, -5.32, 4.8, 1.3, 0.06, ({ rgb(214, 96, 84), rgb(240, 206, 110), rgb(120, 176, 226) })[i % 3 + 1])
			b:box(i * 6.6 - 1, 10.2, -5.27, 1.6, 0.7, 0.05, rgb(246, 244, 236))
		end
		-- the seats, in twos, all looking to the front
		for i = -5, 5 do
			local sx = i * 5.4 + 0.6
			b:push("Seat")
			b:box(sx, 0.7, -3.7, 0.5, 1.4, 2.4, rgb(92, 98, 108), M.Metal)
			b:box(sx, 1.65, -3.7, 2.7, 0.6, 3.1, cloth, M.Fabric)
			b:box(sx - 1.4, 3.3, -3.7, 0.5, 3.2, 3.1, dark(cloth, 0.14), M.Fabric)
			b:box(sx - 1.4, 4.98, -3.7, 0.56, 0.34, 3.16, steel, M.Metal)
			b:pop()
		end
		-- the poles and their bells, the rail with its straps
		for i = -3, 3 do
			local px = i * 7.6 + 3.4
			b:rod(V3(px, 0, -1.8), V3(px, 12, -1.8), 0.26, yellow, M.Metal, { name = "Pole" })
			b:box(px, 4.9, -1.62, 0.5, 0.7, 0.24, rgb(204, 66, 58), M.SmoothPlastic, { name = "StopBell" })
		end
		b:rod(V3(-35, 9.8, -1.8), V3(35, 9.8, -1.8), 0.2, steel, M.Metal)
		for i = -14, 14 do
			local x = i * 2.3 + 0.7
			b:box(x, 9.1, -1.8, 0.16, 1.3, 0.3, rgb(228, 230, 226), M.Fabric, { roll = b.r(-4, 4) })
			b:box(x, 8.3, -1.8, 0.8, 0.18, 0.2, rgb(228, 230, 226))
			b:box(x - 0.36, 8.5, -1.8, 0.14, 0.5, 0.2, rgb(228, 230, 226))
			b:box(x + 0.36, 8.5, -1.8, 0.14, 0.5, 0.2, rgb(228, 230, 226))
		end
		b:box(0, 12.3, -1, 70, 0.6, 12, rgb(176, 182, 184), M.SmoothPlastic, { name = "Ceiling" })
		for i = -3, 3 do
			b:box(i * 8, 11.94, -2.4, 3.4, 0.12, 0.9, if i == 1 then rgb(255, 228, 176) else rgb(112, 118, 130), if i == 1 then M.Neon else M.SmoothPlastic, { name = "Lamp" })
		end
		return { at = { -1.8, 0.8 }, yaw = 0.25, pose = e.pose or "stand", light = { ambient = { 96, 104, 140 }, color = { 200, 206, 240 }, dir = { -0.35, -1, -0.7 } } }
	end,
}

-- THE SUBWAY: a platform, its screen doors, a train in with its lights on (or, for an
-- underpass, the shuttered shops and the stairs up to the daylight)
SCENES.train = {
	kind = "city",
	time = "inside",
	build = function(b, e, variant)
		local r = b.r
		local under = variant == "underpass"
		b:ground(0, -2, 140, 26, if under then rgb(122, 118, 112) else rgb(176, 172, 164), M.Concrete, { name = "Platform" })
		for i = -10, 10 do
			b:box(i * 4, 0.01, -2, 0.08, 0.02, 26, rgb(150, 146, 140))
		end
		if under then
			-- the passage: tiled walls, the shops along it with their shutters down, the stairs
			b:box(0, 6, -9, 140, 12, 1, rgb(168, 192, 182), M.SmoothPlastic, { name = "Tiles" })
			b:box(0, 1.2, -8.4, 140, 0.3, 0.1, rgb(40, 110, 170))
			for i = -4, 4 do
				local sx = i * 9
				if i ~= 1 then
					b:box(sx, 3.4, -8.45, 7.6, 6.4, 0.2, rgb(160, 164, 170), M.Metal, { name = "Shutter" })
					for k = 0, 6 do
						b:box(sx, 0.6 + k * 0.9, -8.3, 7.6, 0.08, 0.06, rgb(120, 124, 130), M.Metal)
					end
					b:box(sx, 7.2, -8.4, 7.6, 1, 0.2, SHOP_COLORS[(i + 5) % #SHOP_COLORS + 1], M.SmoothPlastic)
				end
			end
			-- the stairs up, and the day at the top of them
			for k = 0, 7 do
				b:box(9, 0.5 + k * 1, -9 - k * 1.4, 8, 1, 1.6, rgb(190, 186, 178), M.Concrete)
			end
			b:box(9, 9, -20, 8, 8, 0.5, if b.night then rgb(30, 36, 60) else rgb(230, 236, 240), M.SmoothPlastic, { name = "DayAbove" })
		else
			-- the edge: the yellow strip, the screen doors, the train behind them
			b:box(0, 0.01, -5.4, 140, 0.03, 1.1, rgb(236, 196, 40), M.SmoothPlastic)
			b:box(0, -1, -11, 140, 2, 10, rgb(40, 40, 44), M.Concrete, { name = "Track" })
			local car = rgb(200, 204, 210)
			b:box(0, 5, -10.4, 140, 8, 6, car, M.Metal, { name = "Train" })
			b:box(0, 3, -7.35, 140, 0.6, 0.1, rgb(40, 150, 90), M.SmoothPlastic)
			for i = -7, 7 do
				b:box(i * 9.5 + 2, 6.2, -7.33, 5.4, 2.2, 0.08, rgb(255, 240, 210), M.Neon, { name = "TrainWindow" })
			end
			for i = -3, 3 do
				local dx = i * 12
				b:box(dx - 1.2, 0.2 + 4.5, -6.2, 2.6, 9, 0.12, rgb(150, 190, 210), M.Glass, { t = 0.5 })
				b:box(dx + 1.2, 0.2 + 4.5, -6.2, 2.6, 9, 0.12, rgb(150, 190, 210), M.Glass, { t = 0.5 })
				b:box(dx - 6, 4.7, -6.2, 6.4, 9.4, 0.4, rgb(220, 222, 226), M.Metal)
				b:box(dx, 9.6, -6.2, 12, 0.8, 0.5, rgb(60, 64, 70), M.Metal)
				b:box(dx, 9.6, -5.9, 2.6, 0.4, 0.06, rgb(255, 170, 60), M.Neon, { name = "DoorSign" })
			end
		end
		-- the pillars, the signs, a bench
		for _, px in { -15, 17 } do
			b:box(px, 6, -1.6, 2.6, 12, 2.6, rgb(226, 226, 220), M.SmoothPlastic, { name = "Pillar" })
			b:box(px, 1, -1.6, 2.7, 2, 2.7, rgb(90, 96, 104), M.SmoothPlastic)
		end
		b:box(-15, 8.2, -0.25, 2.4, 1.2, 0.1, rgb(30, 60, 120), M.SmoothPlastic, { name = "StationSign" })
		b:box(-15, 8.2, -0.18, 1.8, 0.25, 0.05, rgb(240, 240, 240), M.SmoothPlastic)
		b:bench(-8, -2.6, 0)
		b:bin(10, -2.6, rgb(160, 164, 170))
		local _ = r
		return { at = { -1.8, 0.8 }, yaw = 0.3, pose = e.pose or "stand", weapon = variant == "hunter", light = if under then { ambient = { 104, 108, 118 }, color = { 255, 232, 196 }, dir = { -0.35, -1, -0.45 } } else { ambient = { 150, 152, 160 }, color = { 236, 244, 255 }, dir = { -0.2, -1, -0.6 } }, sky = SKY.inside }
	end,
}

-- THE COUNTRYSIDE: a lane between paddies, hills behind, a farmhouse, poles along the road
SCENES.outskirts = {
	kind = "city",
	time = "day",
	build = function(b, e)
		local r = b.r
		local field = if b.winter then P.snow elseif e.season == "autumn" then rgb(206, 170, 70) elseif e.season == "spring" then rgb(110, 150, 120) else rgb(84, 150, 70)
		b:ground(0, 1, 140, 10, if b.winter then P.snow else rgb(120, 114, 96), if b.winter then M.Snow else M.Ground, { name = "Verge" })
		b:box(0, -0.45, -6, 140, 0.9, 5, rgb(70, 72, 76), M.Asphalt, { name = "Lane" })
		b:box(0, -0.02, -6, 140, 0.02, 0.2, rgb(236, 236, 230))
		-- the guard rail along the lane, the paddies past it
		b:box(0, 2, -3.2, 140, 0.6, 0.2, rgb(200, 204, 210), M.Metal)
		for i = -12, 12 do
			b:box(i * 5, 1.2, -3.2, 0.3, 2.4, 0.3, rgb(160, 164, 170), M.Metal)
		end
		for i = -4, 4 do
			for k = 0, 1 do
				b:box(i * 14 + r(-1, 1), -0.2, -14 - k * 10, 13, 0.6, 9, mix(field, rgb(60, 90, 110), if b.winter then 0 else k * 0.15), if b.winter then M.Snow else M.Grass)
				b:box(i * 14, 0.1, -9.4 - k * 10, 13.4, 0.3, 0.4, rgb(110, 100, 80), M.Ground)
			end
		end
		-- hills, layered, and the far mountains
		for i = -3, 3 do
			b:blob(i * 30 + r(-6, 6), 2, -60, r(40, 60), r(26, 40), 20, if b.winter then rgb(220, 226, 236) else rgb(70, 110, 80), M.Grass)
			b:blob(i * 36 + 14, 4, -90, r(60, 80), r(40, 60), 20, if b.winter then rgb(200, 210, 226) else rgb(110, 140, 150), M.Grass)
		end
		b:house(16, -28, 12, 5, { roof = rgb(50, 90, 140), wall = rgb(232, 226, 210) })
		b:house(-26, -32, 10, 4.6, { roof = rgb(170, 70, 50), wall = rgb(226, 220, 204) })
		b:tree(26, -24, 12)
		b:tree(-12, -30, 11)
		for _, px in { -30, -6, 18 } do
			b:utilityPole(px, -2.4, true)
		end
		b:weatherIn(-22, 22, -10, 6, 0.5, 11, 30)
		return { at = { -2, 1 }, yaw = 0.42, pose = e.pose or (if b.rain then "umbrella" else "walk") }
	end,
}

-- RUINS: a street after a Dungeon Break: a block fallen in, a car on its side, scorch, tape
SCENES.ruins = {
	kind = "hunter",
	time = "dusk",
	build = function(b, e)
		local r = b.r
		b:ground(0, -4, 140, 30, rgb(80, 80, 82), M.Asphalt)
		for i = 1, 6 do
			b:cyl(r(-26, 26), 0.02, r(-12, 2), r(4, 8), 0.04, rgb(30, 30, 32), M.Slate, { name = "Scorch" })
			local _ = i
		end
		-- the block that came down: what still stands, the slabs that fell, the bars out of them
		b:facade(-24, -18, 16, 20, { style = "apartment", shop = false, wall = rgb(150, 146, 140) })
		b:facade(26, -18, 14, 14, { style = "brick", shop = false, wall = rgb(130, 96, 80) })
		b:box(4, 3, -16, 18, 6, 8, rgb(120, 118, 114), M.Concrete, { name = "Stump", roll = 4 })
		for i = 1, 6 do
			b:box(r(-10, 16), r(0.6, 3), r(-12, -6), r(4, 9), r(0.8, 1.6), r(3, 6), mix(rgb(150, 146, 140), rgb(90, 88, 86), r()), M.Concrete, { yaw = r(-40, 40), roll = r(-30, 30), pitch = r(-15, 15), name = "Slab" })
			local _ = i
		end
		for i = 1, 6 do
			local a = V3(r(-8, 14), r(1, 4), r(-12, -7))
			b:rod(a, a + V3(r(-2, 2), r(1.5, 3), r(-1, 1)), 0.15, rgb(110, 80, 60), M.Metal, { name = "Rebar" })
			local _ = i
		end
		for i = 1, 8 do
			b:blob(r(-24, 24), 0.4, r(-10, 1), r(2, 5), r(1, 2.2), r(1.5, 3), rgb(120, 116, 110), M.Concrete, { name = "Rubble" })
			local _ = i
		end
		-- a car on its side, a lamp bent over
		b:push("Wreck")
		b:at(CF(16, 3.2, -6) * ANG(0, rad(80), rad(80)), 6.4, 2.4, 13, rgb(70, 74, 82), M.SmoothPlastic, { role = "car_sedan" })
		b:at(CF(14, 3.4, -6.2) * ANG(0, rad(80), rad(80)), 5.4, 1.8, 6.6, rgb(26, 28, 32), M.Glass, { cover = true })
		b:pop()
		b:rod(V3(-12, 0, -3), V3(-8, 9, -6), 0.5, rgb(52, 54, 60), M.Metal, { name = "BentLamp" })
		b:rod(V3(-8, 9, -6), V3(-4, 7.6, -7), 0.4, rgb(52, 54, 60), M.Metal)
		-- the line the police put round it
		local pts = {}
		for i = 0, 6 do
			table.insert(pts, V3(-22 + i * 7, 0, -3.4 + (if i % 2 == 0 then 0 else -0.6)))
		end
		b:cordon(pts)
		b:blob(4, 9, -16, 14, 6, 6, rgb(110, 104, 104), M.SmoothPlastic, { t = 0.55, name = "Smoke" })
		b:blob(-4, 13, -18, 18, 7, 6, rgb(96, 90, 92), M.SmoothPlastic, { t = 0.65, name = "Smoke" })
		b:weatherIn(-22, 22, -10, 6, 0.5, 11, 30)
		return { at = { -3, 0.9 }, yaw = 0.5, pose = e.pose or "stand", weapon = true }
	end,
}

-- A CHECKPOINT: the Association's barrier on the road: a booth, the arm, the scanner arch, flags
SCENES.checkpoint = {
	kind = "hunter",
	time = "day",
	build = function(b, e)
		streetGround(b, e, { noCrossing = true })
		shopRow(b, -21.5, -60, 60, { tall = 0.4 })
		b:push("Booth")
		b:box(-12, 4, -7, 6, 8, 5, rgb(236, 238, 240), M.SmoothPlastic)
		b:box(-12, 5, -4.45, 4.6, 3, 0.1, rgb(90, 130, 170), M.Glass)
		b:box(-12, 8.3, -7, 6.6, 0.6, 5.6, rgb(40, 90, 200), M.SmoothPlastic)
		b:pop()
		-- the arm across the road, striped
		b:box(-8.5, 1.8, -7, 1, 3.6, 1, rgb(220, 220, 220), M.Metal)
		for i = 0, 7 do
			b:box(-6.5 + i * 2, 3.2, -7, 2, 0.5, 0.4, if i % 2 == 0 then rgb(220, 40, 40) else rgb(245, 245, 245), M.SmoothPlastic)
		end
		-- the mana scanner: an arch with its strip of blue
		b:push("Scanner")
		for _, s in { -1, 1 } do
			b:box(14 + s * 3.4, 4, -8, 1, 8, 1.6, rgb(220, 222, 226), M.Metal)
			b:box(14 + s * 2.85, 4, -8, 0.1, 6.5, 0.4, rgb(110, 200, 255), M.Neon)
		end
		b:box(14, 8.4, -8, 7.8, 1, 1.8, rgb(220, 222, 226), M.Metal)
		b:pop()
		for i = 0, 3 do
			b:jersey(-34 + i * 6.5, -12.6, 6)
			b:jersey(22 + i * 6.5, -12.6, 6)
		end
		for _, fx in { -24, -20 } do
			b:cyl(fx, 6, -15.5, 0.25, 12, rgb(200, 200, 204), M.Metal)
			b:box(fx + 1.6, 10.6, -15.5, 3, 2, 0.1, rgb(40, 90, 200), M.Fabric)
		end
		b:floodlight(26, -6, V3(10, 2, -4))
		b:cone(-4, -2.8)
		b:cone(4, -2.8)
		b:weatherIn(-22, 22, -10, 6, 0.5, 11, 30)
		return { at = { -2.4, 0.9 }, yaw = 0.3, pose = e.pose or "stand", weapon = true }
	end,
}

-- THE RIVER: the bank by the river path, the water, a bridge across, the city on the far side
SCENES.hunter_riverside = {
	kind = "city",
	time = "dusk",
	build = function(b, e)
		local grass = if b.winter then P.snow elseif e.season == "autumn" then rgb(150, 140, 80) else rgb(96, 140, 76)
		b:ground(0, 2, 140, 9, grass, if b.winter then M.Snow else M.Grass)
		b:box(0, -0.45, -4.5, 140, 0.9, 4, rgb(150, 110, 96), M.Asphalt, { name = "Path" })
		b:box(0, -0.02, -4.5, 140, 0.02, 0.2, rgb(240, 240, 236))
		b:box(0, -0.4, -8, 140, 0.8, 3, grass, M.Grass)
		local water = if b.night then rgb(20, 26, 46) elseif b.dusk then rgb(120, 96, 120) else rgb(80, 120, 160)
		b:box(0, -1.2, -60, 300, 1, 100, water, M.Glass, { refl = 0.25, name = "River" })
		-- the far bank: the city along it, lit after dark
		b:skyline(-108, -160, 160, 12, 46)
		-- the bridge: a long deck on piers, arches under it
		b:box(0, 4.6, -56, 300, 1.4, 5, rgb(170, 170, 176), M.Concrete, { name = "Bridge" })
		b:box(0, 5.9, -53.6, 300, 1.2, 0.3, rgb(120, 124, 132), M.Metal)
		for i = -6, 6 do
			b:box(i * 24, 1.6, -56, 2.4, 5, 4, rgb(150, 150, 156), M.Concrete)
			if b.night or b.dusk then
				-- the lamps along it, and their light lying long on the water
				b:box(i * 24 + 12, 7.2, -53.6, 0.5, 0.5, 0.3, rgb(255, 210, 150), M.Neon)
				b:box(i * 24 + 12, -0.66, -34, 0.5, 0.04, 36, rgb(255, 200, 130), M.Neon, { t = if b.night then 0.55 else 0.75, name = "Glint" })
			end
		end
		b:bench(-9, -1.8, 0)
		b:lamp(14, -2.4, 180)
		b:tree(-24, -1.8, 12)
		b:tree(28, -1.8, 12)
		b:bush(5, -1.6, 4)
		b:weatherIn(-22, 22, -10, 6, 0.5, 11, 30)
		return { at = { -2, 1 }, yaw = 0.3, pose = e.pose or (if b.rain then "umbrella" else "walk") }
	end,
}

-- THE ASSOCIATION'S PLAZA: the headquarters' glass front, its crest over the doors, the flags,
-- the rankings on the big screen
SCENES.hunter_plaza = {
	kind = "hunter",
	time = "day",
	build = function(b, e)
		b:ground(0, -4, 140, 32, if b.winter then rgb(220, 224, 232) else rgb(176, 172, 166), M.Concrete, { name = "Plaza" })
		for i = -8, 8 do
			b:box(i * 6, 0.01, -4, 0.12, 0.02, 32, rgb(150, 146, 140))
		end
		-- the tower's front: a stone base, glass above, the entrance under its canopy
		b:box(0, 16, -24, 64, 32, 10, rgb(110, 140, 170), M.Glass, { role = "facade_office", name = "Tower" })
		for k = 0, 5 do
			b:box(0, 7.5 + k * 4.6, -18.9, 64, 0.4, 0.2, rgb(200, 206, 214), M.Metal)
		end
		for k = -7, 7 do
			b:box(k * 4.4, 16, -18.9, 0.3, 32, 0.2, rgb(200, 206, 214), M.Metal)
		end
		b:box(0, 3, -18.6, 64, 6, 0.6, rgb(206, 200, 190), M.Marble)
		b:box(0, 2.8, -18.2, 16, 5.6, 0.2, rgb(70, 90, 110), M.Glass, { name = "Doors" })
		b:box(0, 6.3, -16, 20, 0.6, 5, rgb(60, 64, 72), M.Metal, { role = "entrance_canopy" })
		b:crest(0, 10.6, -18.4, 6.4, rgb(214, 176, 92), rgb(24, 34, 70))
		-- the steps up to it
		for k = 0, 2 do
			b:box(0, 0.25 + k * 0.5, -14 - k * 1.3, 30, 0.5, 1.4, rgb(196, 192, 186), M.Marble)
		end
		-- the flags, and the rankings board (E to S in their colours)
		for _, fx in { -26, -21, 21, 26 } do
			b:cyl(fx, 7, -12, 0.3, 14, rgb(200, 200, 204), M.Metal)
			b:box(fx + 1.8, 12.6, -12, 3.4, 2.2, 0.1, if fx < 0 then rgb(30, 50, 120) else rgb(240, 240, 240), M.Fabric)
		end
		local ranks = { rgb(168, 174, 190), rgb(96, 214, 136), rgb(92, 164, 255), rgb(172, 116, 255), rgb(255, 152, 64), rgb(255, 72, 84) }
		local marks = {}
		for i = 1, 6 do
			table.insert(marks, { -0.38, 0.36 - i * 0.12, 0.08, 0.08, ranks[i], true })
			table.insert(marks, { -0.1 + (i % 3) * 0.04, 0.36 - i * 0.12, 0.42 - i * 0.03, 0.05, rgb(230, 236, 246) })
		end
		b:screenWall(-20, 8, -16.5, 11, 7.6, rgb(16, 26, 56), marks)
		b:planter(-11, -8, 6)
		b:planter(12, -8, 6)
		b:push("Fountain")
		b:cyl(19, 0.6, -6, 8, 1.2, rgb(200, 196, 190), M.Marble)
		b:cyl(19, 1.15, -6, 7, 0.1, rgb(110, 170, 210), M.Glass, { refl = 0.2 })
		b:cyl(19, 2.4, -6, 1, 3, rgb(200, 196, 190), M.Marble)
		b:pop()
		b:weatherIn(-22, 22, -10, 6, 0.5, 11, 26)
		return { at = { -3, 1.2 }, yaw = 0.2, pose = e.pose or "stand", weapon = true }
	end,
}

-- A PARK: grass, a path, trees by the season, a bench to sit on, the playground
SCENES.park = {
	kind = "city",
	time = "day",
	build = function(b, e)
		local r = b.r
		local grass = if b.winter then P.snow elseif e.season == "autumn" then rgb(140, 136, 80) else rgb(96, 146, 76)
		b:ground(0, -6, 140, 40, grass, if b.winter then M.Snow else M.Grass)
		b:box(0, 0.02, -1.4, 140, 0.04, 5, if b.winter then rgb(200, 206, 216) else rgb(196, 176, 150), M.Ground, { name = "Path" })
		-- the flats past the trees
		for i = -3, 3 do
			b:facade(i * 22, -44, 18, 34, { style = "apartment", shop = false, wall = rgb(226, 222, 214), depth = 8, seen = 19 })
		end
		for _, t in { { -24, -10, 13 }, { -13, -16, 12 }, { 3, -14, 13 }, { 24, -9, 12 }, { 34, -16, 12 }, { -36, -15, 12 } } do
			b:tree(t[1] + r(-1, 1), t[2], t[3])
		end
		b:bush(-6, -5, 5)
		b:bush(12, -5.6, 4)
		-- the playground: a swing frame and a slide
		b:push("Swings")
		for _, s in { -1, 1 } do
			b:rod(V3(14 + s * 3.4, 0, -6), V3(14 + s * 3, 7, -7), 0.3, rgb(220, 70, 60), M.Metal)
			b:rod(V3(14 + s * 3.4, 0, -8), V3(14 + s * 3, 7, -7), 0.3, rgb(220, 70, 60), M.Metal)
		end
		b:box(14, 7, -7, 7, 0.35, 0.35, rgb(220, 70, 60), M.Metal)
		for _, sx in { 12.8, 15.2 } do
			b:box(sx, 4.2, -7, 0.08, 5.4, 0.08, rgb(60, 60, 60))
			b:box(sx, 1.5, -7, 1.4, 0.2, 0.8, rgb(250, 200, 60))
		end
		b:pop()
		b:push("Slide")
		b:box(24, 2.6, -5, 3, 0.3, 3, rgb(60, 150, 220), M.Plastic)
		b:wedge(CF(24, 1.3, -1.5) * ANG(0, rad(180), 0), 2, 2.6, 4, rgb(250, 200, 60), M.Plastic)
		for _, s in { -1, 1 } do
			b:box(24 + s * 1.3, 1.3, -6.3, 0.25, 2.6, 0.25, rgb(60, 150, 220), M.Metal)
		end
		b:pop()
		b:bench(-3, -0.9, 0)
		b:lamp(-14, -3.4, 0)
		if b.winter then
			b:blob(-16, 1.5, -2.6, 2.6, 2.4, 2.4, P.snow, M.Snow, { name = "Snowman" })
			b:ball(-16, 3.6, -2.6, 1.8, P.snow, M.Snow)
		end
		b:weatherIn(-22, 22, -10, 6, 0.5, 11, 30)
		return { at = { -3, -0.6 }, yaw = 0, pose = e.pose or "sit", seat = 1.65 }
	end,
}

-- ── inside ──────────────────────────────────────────────────────────────────

-- HOME: a flat's kitchen: the counter along the wall, the stove, the sink under the window, the
-- fridge, the table you eat at
SCENES.home = {
	kind = "home",
	time = "inside",
	build = function(b, e)
		b:room(80, -8, 14, rgb(222, 212, 196), rgb(150, 112, 78), { floorMat = M.WoodPlanks })
		b:window(1, 6.6, -7.5, 8, 4.6)
		-- the living side: a sofa, a low table, the TV on its stand, a rug
		b:push("Living")
		b:box(-26, 0.03, -1.6, 12, 0.06, 7, rgb(170, 90, 80), M.Fabric, { name = "Rug" })
		b:box(-26, 1.3, -5.6, 11, 2.6, 3, rgb(70, 96, 130), M.Fabric, { name = "Sofa" })
		b:box(-26, 3.2, -6.8, 11, 2.4, 0.8, rgb(62, 86, 118), M.Fabric)
		b:box(-31.2, 2.4, -5.4, 1, 2, 3, rgb(62, 86, 118), M.Fabric)
		b:box(-20.8, 2.4, -5.4, 1, 2, 3, rgb(62, 86, 118), M.Fabric)
		b:blob(-28, 3, -5.8, 2, 1.6, 0.8, rgb(240, 200, 90), M.Fabric)
		b:box(-26, 1, -1.4, 6, 0.3, 3, rgb(120, 84, 58), M.Wood)
		b:box(-26, 0.5, -1.4, 5.6, 1, 2.6, rgb(100, 70, 50), M.Wood)
		b:pop()
		-- (the wall between the counter and the cupboards: tiles)
		b:box(0, 4.9, -7.42, 26, 3, 0.1, rgb(206, 220, 226), M.Slate, { name = "Tiles" })
		-- the run of cupboards, the counter, the cupboards over it
		b:push("Kitchen")
		b:box(0, 1.6, -6.3, 26, 3.2, 2.4, rgb(226, 220, 208), M.SmoothPlastic, { name = "Cabinets" })
		b:box(0, 3.3, -6.2, 26.4, 0.3, 2.7, rgb(70, 72, 78), M.Marble, { name = "Counter" })
		for i = -5, 5 do
			b:box(i * 2.4, 1.6, -5.05, 0.06, 2.8, 0.04, rgb(200, 196, 188))
		end
		b:box(-9, 8.6, -6.8, 10, 3.6, 1.4, rgb(240, 236, 228), M.SmoothPlastic)
		b:box(11, 8.6, -6.8, 8, 3.6, 1.4, rgb(240, 236, 228), M.SmoothPlastic)
		-- the stove, a pot on it, the hood
		b:box(-8, 3.5, -6.1, 4, 0.1, 2.2, rgb(30, 30, 34), M.Glass)
		b:cyl(-9, 4.1, -6.1, 1.6, 1.1, rgb(200, 60, 50), M.Metal, { name = "Pot" })
		b:box(-8, 6.4, -6.8, 4.6, 1, 1.8, rgb(190, 194, 200), M.Metal)
		-- the sink and its tap, a rice cooker, a kettle
		b:box(1, 3.42, -6.1, 4, 0.12, 1.8, rgb(170, 176, 184), M.Metal)
		b:rod(V3(1, 3.4, -6.9), V3(1, 4.6, -6.4), 0.18, rgb(190, 196, 204), M.Metal)
		b:cyl(6, 4.0, -6.2, 1.5, 1.2, rgb(240, 240, 236))
		b:cyl(-4, 3.9, -6.2, 0.9, 1, rgb(60, 140, 120))
		b:pop()
		-- the fridge, tall, a magnet or two on it
		b:box(-16, 4.6, -6, 4, 9.2, 3, rgb(220, 224, 228), M.Metal, { name = "Fridge" })
		b:box(-14.3, 6.4, -4.45, 0.2, 2.2, 0.2, rgb(150, 156, 164), M.Metal)
		b:box(-16.6, 7.4, -4.48, 0.6, 0.6, 0.05, rgb(250, 200, 60))
		b:box(-15.4, 5.6, -4.48, 1.2, 1.4, 0.05, rgb(250, 250, 246))
		-- the table, its chairs, a bowl of fruit; a clock on the wall
		b:table(10, -1, 6.4, 4, rgb(184, 146, 104), 2.7)
		b:chair(7.4, 1.6, 0)
		b:chair(12.6, 1.6, 0)
		b:blob(10, 3.15, -1, 1.6, 0.6, 1.4, rgb(240, 150, 50))
		b:disc(-3, 10.4, -7.4, 1.6, 0.15, rgb(250, 250, 246))
		b:box(-3, 10.6, -7.3, 0.08, 0.6, 0.05, rgb(30, 30, 30))
		b:plant(17, -6, 4)
		-- the lamp over the table
		b:rod(V3(10, 14, -1), V3(10, 10.2, -1), 0.06, rgb(30, 30, 30))
		b:blob(10, 9.8, -1, 2.2, 1, 2.2, rgb(255, 222, 160), if e.time == "night" then M.Neon else M.SmoothPlastic, { name = "Pendant" })
		-- the TV on its stand, by the sofa
		b:box(-14, 1.2, -6.6, 5, 2.4, 1.6, rgb(90, 64, 46), M.Wood)
		b:box(-14, 4.4, -6.9, 5.6, 3.2, 0.3, rgb(20, 20, 24), M.SmoothPlastic)
		b:box(-14, 4.4, -6.72, 5.2, 2.8, 0.05, if e.time == "night" then rgb(70, 110, 170) else rgb(30, 34, 44), M.SmoothPlastic, { name = "Screen" })
		return { at = { -3.2, 0.5 }, yaw = 0.2, pose = e.pose or "stand", light = if e.time == "night" then LIGHT.insideNight else LIGHT.inside, sky = SKY.inside }
	end,
}

-- A CLASSROOM: the board at the front (or the academy's screen), you at it; the desks
SCENES.school = {
	kind = "school",
	time = "inside",
	build = function(b, e, variant)
		local academy = variant == "academy"
		b:room(80, -8, 14, if academy then rgb(206, 212, 220) else rgb(236, 230, 210), rgb(176, 150, 112), { floorMat = M.WoodPlanks })
		if academy then
			-- the Hunter academy: a screen with a Gate on it and the ranks down its side
			local ranks = { rgb(168, 174, 190), rgb(96, 214, 136), rgb(92, 164, 255), rgb(172, 116, 255), rgb(255, 152, 64), rgb(255, 72, 84) }
			local marks = { { -0.1, 0.02, 0.26, 0.5, rgb(40, 70, 190), false }, { -0.1, 0.02, 0.16, 0.32, rgb(10, 14, 40), false } }
			for i = 1, 6 do
				table.insert(marks, { 0.3, 0.32 - i * 0.1, 0.14, 0.07, ranks[i], false })
			end
			table.insert(marks, { -0.36, 0.3, 0.18, 0.05, rgb(230, 236, 246), false })
			b:screenWall(0, 6.4, -7.3, 16, 7, rgb(24, 32, 58), marks)
			b:disc(-0.1 * 16, 6.4 + 0.02 * 7, -7.02, 4.2, 0.1, rgb(110, 176, 255), M.Neon, { t = 0.2 })
			b:disc(-0.1 * 16, 6.4 + 0.02 * 7, -6.98, 3.6, 0.1, rgb(16, 22, 60), M.Neon)
			b:weaponRack(-17, -7.2, 7)
			b:banner(15, 8, -7.3, 4, 6, rgb(30, 50, 120), rgb(214, 176, 92), rgb(214, 176, 92))
		else
			-- the board, the chalk on it, the tray
			b:push("Chalkboard")
			b:box(0, 6.2, -7.4, 18, 6.6, 0.3, rgb(120, 92, 60), M.Wood)
			b:box(0, 6.2, -7.2, 17.2, 5.8, 0.1, rgb(40, 82, 62), M.SmoothPlastic, { name = "Board" })
			for i = 0, 4 do
				b:box(-6 + (i % 2) * 1.5, 8 - i * 0.9, -7.12, 5 + (i % 3) * 1.6, 0.14, 0.03, rgb(230, 236, 230))
			end
			b:box(4.5, 7.4, -7.12, 4, 0.14, 0.03, rgb(240, 220, 120))
			b:box(4.8, 6.4, -7.12, 3.2, 0.14, 0.03, rgb(230, 236, 230))
			b:box(0, 3.25, -7, 17, 0.2, 0.6, rgb(120, 92, 60), M.Wood)
			b:pop()
			b:disc(13, 10.6, -7.4, 1.6, 0.15, rgb(250, 250, 246))
			b:box(-15, 7.6, -7.35, 5, 3.4, 0.1, rgb(196, 160, 110), M.Fabric, { name = "Notices" })
			for i = 0, 3 do
				b:box(-16.4 + (i % 2) * 2.6, 8.4 - math.floor(i / 2) * 1.6, -7.28, 1.8, 1.2, 0.03, ({ rgb(250, 250, 246), rgb(250, 220, 120), rgb(160, 210, 250), rgb(250, 180, 180) })[i + 1])
			end
		end
		-- the windows down the side, the teacher's desk, the desks of the front rows
		b:window(-31, 6.4, -7.4, 10, 5.4)
		b:window(31, 6.4, -7.4, 10, 5.4)
		b:push("TeacherDesk")
		b:box(10, 1.6, -4.2, 6, 3.2, 2.6, rgb(150, 112, 76), M.Wood)
		b:box(10, 3.3, -4.2, 6.4, 0.2, 2.8, rgb(176, 136, 96), M.Wood)
		b:box(9, 3.6, -4.2, 2, 0.4, 1.4, rgb(220, 70, 60))
		b:pop()
		for _, dx in { -19, -13, 13, 19 } do
			b:desk(dx, 1, "school", { chairBack = false, books = rgb(60, 110, 190) })
		end
		return { at = { -2.6, -4.4 }, yaw = 0.28, pose = e.pose or "present", weapon = false, light = LIGHT.inside, sky = SKY.inside, cam = { eye = { 0.4, 4.0, 6.6 }, at = { -1.2, 3.4, -4.4 } } }
	end,
}

-- A HOSPITAL WARD: beds with their rails, a curtain half drawn, the drip, a monitor's line
SCENES.clinic = {
	kind = "home",
	time = "inside",
	build = function(b, e)
		b:room(80, -8, 14, rgb(214, 228, 222), rgb(206, 208, 204), { floorMat = M.SmoothPlastic })
		b:window(-4, 6.8, -7.4, 9, 4.6)
		local function bed(x: number, z: number)
			b:push("Bed")
			b:box(x, 2, z, 4.4, 0.6, 9, rgb(170, 176, 184), M.Metal)
			b:box(x, 2.6, z, 4.2, 0.7, 8.8, rgb(244, 246, 248), M.Fabric, { name = "Mattress" })
			b:box(x, 3.0, z + 1, 4.3, 0.25, 6, rgb(150, 196, 220), M.Fabric, { name = "Blanket" })
			b:blob(x, 3.3, z - 3.4, 3, 0.8, 1.6, rgb(250, 250, 250), M.Fabric)
			b:box(x, 3.6, z - 4.4, 4.4, 3.2, 0.3, rgb(190, 196, 204), M.Metal)
			for _, s in { -1, 1 } do
				b:box(x + s * 2.3, 3.4, z + 0.5, 0.15, 0.8, 5, rgb(200, 204, 210), M.Metal)
				for _, t in { -4, 4 } do
					b:box(x + s * 2, 1, z + t, 0.2, 2, 0.2, rgb(120, 124, 130), M.Metal)
				end
			end
			b:pop()
		end
		bed(8, -2.6)
		bed(20, -2.6)
		-- the curtain on its rail between them
		b:box(14, 10.4, -2, 0.12, 0.12, 12, rgb(160, 164, 170), M.Metal)
		for k = 0, 3 do
			b:box(14 + (k % 2) * 0.3, 5.6, -6 + k * 2, 0.2, 9.4, 2.1, rgb(150, 200, 214), M.Fabric)
		end
		-- the drip, the monitor, the cabinet by the bed
		b:push("Drip")
		b:cyl(4.4, 3.6, -5, 0.15, 7.2, rgb(200, 204, 210), M.Metal)
		b:box(4.4, 0.15, -5, 1.8, 0.2, 1.8, rgb(120, 124, 130), M.Metal)
		b:box(4.4, 6.6, -4.9, 0.8, 1.2, 0.4, rgb(220, 236, 250), M.Glass, { t = 0.3 })
		b:pop()
		b:push("Monitor")
		b:box(12.4, 7, -7.1, 3, 2.2, 0.6, rgb(40, 42, 48))
		b:box(12.4, 7, -6.78, 2.6, 1.8, 0.05, rgb(14, 30, 24))
		b:box(12.4, 7.1, -6.74, 2.2, 0.12, 0.03, rgb(90, 255, 140), M.Neon)
		b:box(12.0, 6.5, -6.74, 0.8, 0.12, 0.03, rgb(255, 210, 90), M.Neon)
		b:pop()
		b:box(3.2, 1.6, -1, 2, 3.2, 2, rgb(236, 236, 232), M.SmoothPlastic)
		b:blob(3.2, 3.6, -1, 0.9, 0.9, 0.9, rgb(240, 120, 60))
		b:box(-14, 5, -7.3, 6, 6, 0.2, rgb(236, 240, 238), M.SmoothPlastic, { name = "Cabinet" })
		b:box(-14, 8.6, -7.2, 1.6, 1.6, 0.06, rgb(60, 170, 120), M.SmoothPlastic)
		b:box(-14, 8.6, -7.16, 0.4, 1.2, 0.04, rgb(250, 250, 250))
		b:box(-14, 8.6, -7.15, 1.2, 0.4, 0.04, rgb(250, 250, 250))
		b:chair(-8, -2, 0, rgb(120, 150, 170))
		return { at = { -1.4, 0.6 }, yaw = 0.28, pose = e.pose or "stand", light = LIGHT.inside, sky = SKY.inside }
	end,
}

-- AN OFFICE: desks in a row, their screens, the city through the glass behind
SCENES.office = {
	kind = "city",
	time = "inside",
	build = function(b, e, variant)
		local guild = variant == "guild"
		if guild then
			-- a guild's own office: wood panels, its banner and crest, the board of Gates
			b:room(80, -8, 14, rgb(120, 86, 60), rgb(90, 66, 50), { floorMat = M.WoodPlanks, wallMat = M.Wood })
			b:window(-14, 6.6, -7.4, 9, 5)
			b:banner(2, 7.2, -7.3, 4.4, 7, rgb(120, 30, 40), rgb(214, 176, 92), rgb(214, 176, 92))
			b:crest(10, 7.4, -7.35, 3.6, rgb(214, 176, 92), rgb(60, 24, 30))
			local dots = {}
			for i = 1, 7 do
				table.insert(dots, { -0.4 + i * 0.1, ((i * 37) % 7) / 10 - 0.3, 0.05, 0.08, ({ rgb(92, 164, 255), rgb(172, 116, 255), rgb(255, 72, 84) })[i % 3 + 1], true })
			end
			b:screenWall(20, 6.6, -7.3, 9, 6, rgb(40, 52, 60), dots)
			b:shelf(-25, -6.8, 8, 9)
			b:push("Case")
			b:box(-4, 1.8, -6, 3, 3.6, 2, rgb(80, 60, 46), M.Wood)
			b:box(-4, 4.8, -6, 2.6, 2.4, 1.8, rgb(200, 220, 236), M.Glass, { t = 0.6 })
			b:pop()
			b:crystals(-4, -6, 2, rgb(170, 120, 255), 0.5, 3.6)
			b:desk(13, -3, "office", { top = rgb(110, 76, 52), screen = rgb(60, 110, 160), noChair = true })
		else
			b:room(80, -9, 14, rgb(220, 222, 226), rgb(120, 124, 132), { floorMat = M.Carpet, rail = false })
			-- the glass wall, the city behind it
			for i = -3, 3 do
				b:window(i * 11, 6.8, -8.4, 10, 11, { frame = rgb(80, 84, 92), noBar = true })
			end
			b:desk(-14, -3.6, "office", { monX = 0.4 })
			b:desk(9, -3.6, "office", { monX = -0.6, screen = rgb(90, 160, 120) })
			b:desk(22, -3.6, "office", { monX = 0, screen = rgb(200, 150, 80) })
			b:box(-2.4, 2.4, -6.8, 4, 4.8, 2.4, rgb(140, 144, 152), M.Metal, { name = "Cabinet" })
			b:plant(-26, -5.6, 5)
			b:plant(2.4, -6.6, 4)
			b:push("Cooler")
			b:box(30, 2.4, -6.2, 2.2, 4.8, 2.2, rgb(236, 236, 232))
			b:cyl(30, 5.8, -6.2, 1.8, 2, rgb(150, 200, 236), M.Glass, { t = 0.3 })
			b:pop()
		end
		return { at = { -3.4, 0.8 }, yaw = 0.25, pose = e.pose or "stand", light = LIGHT.inside, sky = SKY.inside }
	end,
}

-- A HALL: the guild hall: pillars, banners down from the beams, the long table, the crest
SCENES.hall = {
	kind = "hunter",
	time = "inside",
	build = function(b, e)
		b:room(90, -10, 18, rgb(196, 186, 170), rgb(140, 120, 100), { floorMat = M.Marble, wallMat = M.Limestone })
		b:box(0, 0.01, -2, 30, 0.02, 14, rgb(130, 40, 48), M.Fabric, { name = "Carpet" })
		b:crest(0, 9.6, -9.4, 6, rgb(214, 176, 92), rgb(40, 30, 50))
		for _, x in { -24, -12, 12, 24 } do
			b:box(x, 8, -8.4, 2.6, 16, 2.6, rgb(220, 212, 196), M.Marble, { role = "plinth" })
			b:box(x, 0.5, -8.4, 3.4, 1, 3.4, rgb(200, 192, 176), M.Marble)
			b:box(x, 15.6, -8.4, 3.4, 0.8, 3.4, rgb(200, 192, 176), M.Marble, { role = "capital_block" })
		end
		b:banner(-18, 9, -9.3, 4, 8, rgb(30, 50, 120), rgb(214, 176, 92), rgb(214, 176, 92))
		b:banner(18, 9, -9.3, 4, 8, rgb(30, 50, 120), rgb(214, 176, 92), rgb(214, 176, 92))
		-- the long table and its chairs
		b:table(9, -4.6, 16, 4.6, rgb(110, 72, 48), 2.8)
		for i = 0, 3 do
			b:chair(3 + i * 4, -1.6, 0, rgb(90, 60, 42))
			b:chair(3 + i * 4, -7.6, 180, rgb(90, 60, 42))
		end
		-- a case with the guild's best stone in it
		b:push("Case")
		b:box(-12, 1.6, -5, 3.4, 3.2, 3.4, rgb(70, 50, 40), M.Wood)
		b:box(-12, 4.6, -5, 3, 2.8, 3, rgb(210, 226, 240), M.Glass, { t = 0.65 })
		b:pop()
		b:crystals(-12, -5, 2, rgb(255, 152, 64), 0.55, 3.3)
		b:brazier(-28, -6, rgb(255, 180, 90))
		b:brazier(28, -6, rgb(255, 180, 90))
		return { at = { -3.4, 1 }, yaw = 0.2, pose = e.pose or "stand", weapon = true, light = { ambient = { 140, 130, 124 }, color = { 255, 226, 190 }, dir = { -0.3, -1, -0.7 } }, sky = SKY.inside }
	end,
}

-- A LIBRARY: shelves along the wall, the long table, the green lamps; you with a book
SCENES.library = {
	kind = "school",
	time = "inside",
	build = function(b, e)
		b:room(80, -8, 14, rgb(170, 140, 110), rgb(120, 86, 60), { floorMat = M.WoodPlanks, wallMat = M.Wood })
		for _, x in { -26, -17, -8, 9, 18, 27 } do
			b:shelf(x, -6.8, 8.6, 11, { rows = 5 })
		end
		b:window(0.5, 7, -7.4, 7, 6)
		b:table(-1, -1.6, 12, 4, rgb(120, 84, 56), 2.7)
		for _, lx in { -5, 3 } do
			b:cyl(lx, 3.2, -2.2, 0.2, 1, rgb(200, 170, 80), M.Metal)
			b:box(lx, 3.8, -2.2, 1.8, 0.5, 0.9, rgb(40, 110, 70), M.SmoothPlastic)
			b:box(lx, 3.52, -2.2, 1.6, 0.06, 0.7, rgb(255, 236, 180), M.Neon)
		end
		b:box(4, 2.95, -1.2, 2, 0.4, 1.4, rgb(150, 50, 46))
		b:box(6.5, 2.92, -1.6, 1.6, 0.3, 1.2, rgb(46, 84, 140))
		b:chair(7, 1, 0, rgb(110, 76, 50))
		return { at = { -3.4, 0.6 }, yaw = 0.1, pose = e.pose or "read", seat = 1.7, light = LIGHT.inside, sky = SKY.inside, chair = true }
	end,
}

-- A WORKSHOP: the forge's glowing mouth, the anvil, the bench of tools, the rack
SCENES.workshop = {
	kind = "city",
	time = "inside",
	build = function(b, e)
		b:room(80, -8, 14, rgb(110, 96, 86), rgb(90, 82, 76), { floorMat = M.Concrete, wallMat = M.Brick })
		-- the forge: a brick hood, the fire in its mouth
		b:push("Forge")
		b:box(10, 2.6, -5.8, 8, 5.2, 4, rgb(120, 70, 56), M.Brick, { role = "facade_brick" })
		b:box(10, 2.6, -3.75, 3.6, 2.2, 0.1, rgb(44, 20, 14), M.SmoothPlastic, { name = "Mouth" })
		b:fire(10, 1.56, -3.62, 3.3, 2.1, rgb(255, 122, 44), rgb(255, 220, 120))
		b:cylX(10, 1.66, -3.5, 0.34, 3.1, rgb(64, 40, 30), M.Wood, { roll = 3, name = "Log" })
		b:wedge(CF(10, 7.6, -6) * ANG(0, rad(180), 0), 8, 4.8, 4, rgb(80, 60, 52), M.Brick)
		b:box(10, 11.5, -6.6, 3, 7, 2.6, rgb(80, 60, 52), M.Brick)
		b:pop()
		-- the anvil on its stump
		b:push("Anvil")
		b:cyl(3, 1, -1, 2.4, 2, rgb(110, 80, 56), M.Wood)
		b:box(3, 2.4, -1, 3.2, 0.8, 1.4, rgb(60, 62, 68), M.Metal)
		b:box(4.9, 2.6, -1, 1, 0.4, 0.8, rgb(60, 62, 68), M.Metal)
		b:box(3, 1.8, -1, 1.4, 0.6, 1, rgb(60, 62, 68), M.Metal)
		b:pop()
		-- the bench, its vice, tools hanging over it on a board
		b:box(-12, 2.6, -6, 12, 0.4, 3, rgb(140, 104, 70), M.WoodPlanks)
		b:box(-12, 1.2, -6, 11.6, 2.4, 2.6, rgb(110, 80, 56), M.Wood)
		b:box(-14, 7, -7.4, 10, 4.6, 0.2, rgb(160, 130, 96), M.Wood)
		for i = 0, 5 do
			b:box(-18 + i * 1.6, 7 + (i % 2) * 0.6, -7.2, 0.25, 2.6, 0.15, rgb(150, 154, 160), M.Metal)
		end
		b:weaponRack(24, -7.2, 7)
		b:box(-26, 1.2, -5, 3, 2.4, 3, rgb(150, 110, 70), M.WoodPlanks, { role = "crate" })
		b:crystals(-26, -5, 3, rgb(120, 200, 255), 0.6, 2.4)
		b:cyl(-20, 1.6, -2.6, 2.8, 3.2, rgb(70, 74, 82), M.Metal, { name = "Quench" })
		return { at = { -3.2, 0.8 }, yaw = 0.3, pose = e.pose or "stand", light = { ambient = { 130, 116, 108 }, color = { 255, 200, 150 }, dir = { 0.4, -1, -0.6 } }, sky = SKY.inside }
	end,
}

-- A TRAINING HALL: mats, bags hung from the beams, the weapon rack, the mirror wall
SCENES.hunter_training = {
	kind = "hunter",
	time = "inside",
	build = function(b, e)
		b:room(80, -8, 14, rgb(200, 204, 210), rgb(140, 120, 96), { floorMat = M.WoodPlanks })
		for i = -2, 2 do
			b:box(i * 6.2, 0.1, -1.5, 6, 0.2, 10, if i % 2 == 0 then rgb(40, 90, 170) else rgb(50, 110, 190), M.Fabric, { name = "Mat" })
		end
		b:box(0, 5.4, -7.35, 30, 8, 0.1, rgb(170, 196, 214), M.Glass, { refl = 0.3, name = "Mirror" })
		b:box(0, 1.2, -7.3, 30, 0.2, 0.2, rgb(150, 156, 164), M.Metal)
		b:banner(-20, 8, -7.3, 4, 6, rgb(30, 50, 120), rgb(214, 176, 92), rgb(214, 176, 92))
		-- the bags, the rack, the dumbbells, the dummy
		for _, bx in { 13, 19 } do
			b:box(bx, 12, -3, 0.15, 4, 0.15, rgb(60, 60, 60))
			b:cyl(bx, 7, -3, 2, 5.6, rgb(150, 40, 40), M.Fabric, { name = "Bag" })
		end
		b:weaponRack(-27, -7.2, 8)
		b:push("Dumbbells")
		b:box(26, 1.8, -6, 6, 0.3, 2, rgb(60, 62, 68), M.Metal)
		for i = 0, 3 do
			b:cylX(23.8 + i * 1.5, 2.4, -6, 0.9, 1.2, rgb(40, 40, 44), M.Metal)
		end
		b:box(26, 0.9, -6, 0.3, 1.8, 1.8, rgb(60, 62, 68), M.Metal)
		b:pop()
		b:push("Dummy")
		b:cyl(-12, 1.6, -4, 0.4, 3.2, rgb(92, 70, 50), M.Wood)
		b:box(-12, 3.8, -4, 1.6, 2.2, 1, rgb(196, 168, 110), M.Fabric)
		b:box(-12, 4.4, -4, 3.2, 0.3, 0.3, rgb(92, 70, 50), M.Wood)
		b:ball(-12, 5.4, -4, 1.1, rgb(204, 176, 118), M.Fabric)
		b:pop()
		return { at = { -3.2, 1 }, yaw = 0.5, pose = e.pose or "guard", weapon = true, light = LIGHT.inside, sky = SKY.inside }
	end,
}

-- AN ARENA: the stands full, the floodlights, the platform you stand on
SCENES.arena = {
	kind = "hunter",
	time = "night",
	build = function(b, e)
		local r = b.r
		b:ground(0, -4, 140, 40, rgb(60, 62, 70), M.Concrete)
		-- the platform: an octagon of steel, its edge lit
		b:cyl(0, 0.6, -1, 30, 1.2, rgb(120, 124, 134), M.DiamondPlate, { name = "Platform" })
		b:cyl(0, 1.22, -1, 28, 0.04, rgb(80, 84, 94), M.Metal)
		b:cyl(0, 1.25, -1, 29.4, 0.04, rgb(110, 176, 255), M.Neon, { t = 0.75 })
		-- the stands: rows of people in colours, going up and back
		for k = 0, 4 do
			local z = -16 - k * 3.2
			local y = 1.5 + k * 2.4
			b:box(0, y - 1, z, 140, 2, 3.2, rgb(70, 72, 80), M.Concrete)
			local x = -60
			while x < 60 do
				local c = mix(({ rgb(200, 60, 60), rgb(60, 110, 200), rgb(230, 200, 80), rgb(220, 220, 220), rgb(80, 160, 100) })[math.floor(r() * 5) + 1], rgb(40, 40, 50), 0.35)
				b:box(x + r(-0.3, 0.3), y + 0.9, z, 1.6, 1.8, 1, c, M.Fabric, { name = "Crowd" })
				x += 2.4
			end
		end
		-- the lights on their masts, a big screen, banners
		for _, lx in { -30, 30 } do
			b:box(lx, 14, -30, 1, 28, 1, rgb(60, 62, 68), M.Metal)
			b:box(lx, 27, -29.4, 6, 3, 0.4, rgb(255, 250, 230), M.Neon)
		end
		b:screenWall(0, 18, -34, 20, 8, rgb(20, 30, 60), { { -0.25, 0, 0.3, 0.6, rgb(255, 152, 64), true }, { 0.25, 0, 0.3, 0.6, rgb(92, 164, 255), true } })
		b:banner(-16, 13, -28, 4, 5, rgb(160, 30, 40), rgb(240, 200, 100))
		b:banner(16, 13, -28, 4, 5, rgb(30, 60, 150), rgb(240, 200, 100))
		return { at = { -3, 0 }, y = 1.2, yaw = 0.5, pose = e.pose or "guard", weapon = true, light = { ambient = { 120, 120, 140 }, color = { 240, 240, 255 }, dir = { -0.2, -1, -0.5 } } }
	end,
}

-- A RESTAURANT: the counter and its stools, the menu over the pass, the bowls
SCENES.diner = {
	kind = "city",
	time = "inside",
	build = function(b, e)
		b:room(80, -8, 14, rgb(226, 206, 170), rgb(150, 100, 70), { floorMat = M.WoodPlanks })
		b:box(0, 1.8, -4.4, 30, 3.6, 2.4, rgb(130, 80, 54), M.Wood, { name = "Counter" })
		b:box(0, 3.7, -4.4, 30.4, 0.3, 2.8, rgb(200, 170, 130), M.Wood)
		for i = -3, 3 do
			b:cyl(i * 4, 1.2, -2.4, 0.3, 2.4, rgb(60, 62, 66), M.Metal)
			b:cyl(i * 4, 2.5, -2.4, 1.6, 0.4, rgb(196, 50, 46), M.Fabric)
		end
		-- the pass into the kitchen, the menu boards over it, the lanterns
		b:box(0, 6.6, -7.45, 20, 3, 0.1, rgb(60, 56, 54), M.Metal, { name = "Pass" })
		for i = 0, 5 do
			b:box(-12.5 + i * 5, 10.2, -7.4, 4.4, 2.6, 0.15, rgb(40, 36, 34), M.Wood)
			b:box(-12.5 + i * 5, 10.5, -7.3, 3, 0.3, 0.04, rgb(250, 240, 220))
			b:box(-12.5 + i * 5, 9.7, -7.3, 2.2, 0.3, 0.04, rgb(250, 200, 120))
		end
		for _, bx in { -6, 2, 9 } do
			b:cyl(bx, 4.2, -4.6, 1.6, 0.8, rgb(240, 236, 226))
			b:cyl(bx, 4.6, -4.6, 1.3, 0.05, rgb(220, 140, 60))
		end
		for _, lx in { -18, 18 } do
			b:blob(lx, 9.4, -6.8, 1.6, 2.2, 1.6, rgb(230, 60, 50), M.Neon)
		end
		b:table(-24, -1, 5, 4, rgb(150, 110, 76), 2.6)
		b:table(24, -1, 5, 4, rgb(150, 110, 76), 2.6)
		return { at = { -2.6, 0.8 }, yaw = 0.25, pose = e.pose or "stand", light = LIGHT.inside, sky = SKY.inside }
	end,
}

-- A STAGE: the curtains, the spotlights, the seats' backs in front of you
SCENES.theater = {
	kind = "city",
	time = "inside",
	build = function(b, e)
		b:ground(0, -4, 140, 40, rgb(40, 30, 30), M.Carpet)
		b:box(0, 0.6, -4, 50, 1.2, 14, rgb(130, 90, 60), M.WoodPlanks, { name = "Stage" })
		b:box(0, 6, -11.5, 50, 12, 1, rgb(26, 22, 26), M.Fabric)
		for i = -8, 8 do
			if math.abs(i) > 3 then
				b:box(i * 2.6, 7.2, -9.5 + math.abs(i) * 0.15, 2.4, 13, 0.8 + (i % 2) * 0.4, rgb(160, 26, 36), M.Fabric, { name = "Curtain" })
			end
		end
		b:box(0, 13.4, -9.4, 50, 2.4, 1, rgb(140, 20, 30), M.Fabric)
		for _, sx in { -8, 0, 8 } do
			b:box(sx, 12.2, -2, 1.4, 1, 1.6, rgb(40, 40, 44), M.Metal)
			b:cyl(sx, 6.6, -2.2, 5.6, 11, rgb(255, 240, 200), M.Neon, { t = 0.93, name = "Beam" })
		end
		b:cyl(0, 1.25, -2.2, 8, 0.04, rgb(255, 240, 200), M.Neon, { t = 0.75 })
		-- a microphone on its stand
		b:cyl(3.6, 2.9, -1.2, 0.12, 3.4, rgb(30, 30, 34), M.Metal)
		b:ball(3.6, 4.7, -1.2, 0.4, rgb(40, 40, 44), M.Metal)
		-- the seats in front, their backs
		for k = 0, 1 do
			for i = -10, 10 do
				b:box(i * 2.6, 1.8 - k * 0.2, 8.6 + k * 2.6, 2.2, 3.4, 0.6, rgb(120, 20, 30), M.Fabric, { name = "Seat" })
			end
		end
		return { at = { -1.4, -1.4 }, y = 1.2, yaw = 0.15, pose = e.pose or "present", light = { ambient = { 110, 96, 100 }, color = { 255, 236, 210 }, dir = { -0.1, -1, -0.4 } }, sky = SKY.inside }
	end,
}

-- A NEWS STUDIO: the anchor desk, the wall of screens with a Gate on it, the cameras
SCENES.studio = {
	kind = "city",
	time = "inside",
	build = function(b, e)
		b:ground(0, -4, 140, 40, rgb(36, 40, 52), M.SmoothPlastic)
		b:box(0, 7, -10, 80, 14, 1, rgb(24, 30, 48), M.SmoothPlastic)
		-- the screens: a Gate on the middle one, the rankings and a map either side, a ticker
		b:screenWall(0, 6.8, -9.3, 14, 7.6, rgb(14, 22, 60), { { 0, 0, 0.42, 0.7, rgb(20, 40, 140), false }, { 0, 0, 0.26, 0.42, rgb(8, 10, 30), false } })
		b:disc(0, 6.8, -9.0, 5.6, 0.1, rgb(110, 176, 255), M.Neon, { t = 0.35 })
		b:disc(0, 6.8, -8.95, 4.4, 0.1, rgb(10, 14, 40), M.Neon)
		b:screenWall(-14, 6.8, -9.3, 10, 7.6, rgb(20, 30, 60), { { 0, 0.2, 0.8, 0.12, rgb(255, 152, 64), false }, { 0, 0, 0.6, 0.12, rgb(92, 164, 255), false }, { 0, -0.2, 0.7, 0.12, rgb(96, 214, 136), false } })
		b:screenWall(14, 6.8, -9.3, 10, 7.6, rgb(30, 40, 56), { { -0.1, 0.05, 0.5, 0.6, rgb(70, 110, 90), false }, { 0.15, 0.1, 0.06, 0.08, rgb(255, 72, 84), true } })
		b:box(0, 2.2, -9.2, 40, 1, 0.2, rgb(200, 30, 40), M.SmoothPlastic, { name = "Ticker" })
		b:box(4, 2.2, -9.05, 26, 0.3, 0.05, rgb(250, 250, 250))
		-- the anchor desk, curved round you
		b:push("AnchorDesk")
		b:box(0, 1.35, -1.6, 12, 2.7, 2.4, rgb(220, 224, 232), M.SmoothPlastic)
		b:box(0, 2.8, -1.8, 12.6, 0.3, 3.2, rgb(40, 46, 60), M.Glass)
		b:box(0, 1.4, -0.36, 10, 0.3, 0.05, rgb(90, 160, 255), M.Neon)
		b:box(-7.2, 1.35, -2.4, 3, 2.7, 2.4, rgb(220, 224, 232), M.SmoothPlastic, { yaw = -30 })
		b:pop()
		-- the cameras on their stands, a light rig over it all
		for _, cx in { -22, 22 } do
			b:push("Camera")
			b:cyl(cx, 2.4, 2, 0.4, 4.8, rgb(40, 40, 44), M.Metal)
			b:box(cx, 5.4, 2, 2.6, 2, 4, rgb(50, 52, 58), M.Metal, { yaw = if cx < 0 then -25 else 25 })
			b:box(cx, 0.15, 2, 3, 0.3, 3, rgb(40, 40, 44), M.Metal)
			b:pop()
		end
		b:box(0, 13, -4, 60, 0.4, 0.4, rgb(40, 40, 44), M.Metal)
		for _, lx in { -16, -8, 8, 16 } do
			b:box(lx, 12.2, -4, 1.6, 1.4, 1.4, rgb(40, 40, 44), M.Metal)
			b:box(lx, 11.6, -3.6, 1.2, 0.4, 0.6, rgb(255, 246, 230), M.Neon)
		end
		return { at = { -11, -0.5 }, yaw = 0.35, pose = e.pose or "present", light = { ambient = { 130, 134, 150 }, color = { 255, 246, 236 }, dir = { -0.1, -1, -0.8 } }, sky = SKY.inside }
	end,
}

-- A CAFE: the counter and its machine, the cake case, the chalk menu, a small table by the window
SCENES.cafe = {
	kind = "city",
	time = "inside",
	build = function(b, e)
		b:room(80, -8, 14, rgb(214, 200, 180), rgb(150, 116, 86), { floorMat = M.WoodPlanks, wallMat = M.Brick })
		b:window(-18, 6.4, -7.4, 10, 7)
		b:push("Counter")
		b:box(8, 1.9, -5, 16, 3.8, 2.6, rgb(90, 66, 50), M.Wood)
		b:box(8, 3.9, -5, 16.4, 0.3, 3, rgb(230, 226, 218), M.Marble)
		b:box(4, 5.1, -5.4, 3.4, 2.2, 1.8, rgb(170, 176, 184), M.Metal, { name = "Espresso" })
		b:box(4, 4.6, -4.4, 1.2, 0.2, 0.4, rgb(60, 60, 64), M.Metal)
		b:box(12, 4.9, -4.8, 5, 1.8, 2, rgb(220, 236, 246), M.Glass, { t = 0.55, name = "CakeCase" })
		for i = 0, 2 do
			b:box(10.6 + i * 1.4, 4.5, -4.8, 1, 0.7, 1, ({ rgb(240, 200, 210), rgb(120, 80, 60), rgb(250, 230, 160) })[i + 1])
		end
		b:pop()
		b:box(8, 9.4, -7.4, 10, 3.6, 0.2, rgb(36, 40, 38), M.SmoothPlastic, { name = "Menu" })
		for i = 0, 3 do
			b:box(6 + (i % 2) * 4.4, 10.4 - math.floor(i / 2) * 1.6, -7.27, 3, 0.25, 0.04, rgb(240, 240, 230))
		end
		for _, lx in { 2, 8, 14 } do
			b:rod(V3(lx, 14, -5), V3(lx, 9.4, -5), 0.06, rgb(30, 30, 30))
			b:blob(lx, 9, -5, 1.4, 1, 1.4, rgb(255, 214, 150), M.Neon, { name = "Pendant" })
		end
		b:push("Table")
		b:cyl(-5, 2.7, -1.2, 3.4, 0.2, rgb(230, 226, 218), M.Marble)
		b:cyl(-5, 1.35, -1.2, 0.3, 2.7, rgb(40, 40, 44), M.Metal)
		b:cyl(-4.2, 3.1, -1.0, 0.7, 0.6, rgb(250, 250, 246))
		b:pop()
		b:chair(-10, -1.2, -90, rgb(110, 80, 56))
		b:chair(-1.6, 0.05, 163, rgb(110, 80, 56))
		b:plant(-27, -6, 5)
		return { at = { -1.6, 0.2 }, yaw = -0.3, pose = e.pose or "sit", seat = 1.7, light = { ambient = { 150, 138, 126 }, color = { 255, 228, 196 }, dir = { -0.3, -1, -0.7 } }, sky = SKY.inside }
	end,
}

-- ── the places the cards name, onto those sets ──────────────────────────────
-- (an id with a variant is its own set: built its own way, cached on its own)
local ID = {
	street = { "street" },
	night = { "night" },
	alley = { "alley" },
	hunter_alley = { "alley", "hunter" },
	gate_street = { "gate_street" },
	red_gate = { "red_gate" },
	gate_lot = { "gate_lot" },
	hunter_site = { "hunter_site" },
	gate_cave = { "gate_cave" },
	market = { "market" },
	hunter_market = { "market", "hunter" },
	rooftop = { "rooftop" },
	hunter_rooftop = { "rooftop", "hunter" },
	bus = { "bus" },
	night_bus = { "night_bus" },
	train = { "train" },
	hunter_subway = { "train", "hunter" },
	underpass = { "train", "underpass" },
	outskirts = { "outskirts" },
	ruins = { "ruins" },
	checkpoint = { "checkpoint" },
	hunter_riverside = { "hunter_riverside" },
	hunter_plaza = { "hunter_plaza" },
	park = { "park" },
	home = { "home" },
	school = { "school" },
	hunter_school = { "school", "academy" },
	clinic = { "clinic" },
	office = { "office" },
	hunter_office = { "office", "guild" },
	hall = { "hall" },
	library = { "library" },
	workshop = { "workshop" },
	hunter_training = { "hunter_training" },
	gym = { "hunter_training" },
	arena = { "arena" },
	diner = { "diner" },
	theater = { "theater" },
	studio = { "studio" },
	cafe = { "cafe" },
	-- (the old names a card or a cutscene may still use, onto the nearest place)
	room = { "home" },
	hunter_room = { "home" },
	hunter_street = { "street" },
	plaza = { "hunter_plaza" },
	subway = { "train", "hunter" },
	docks = { "hunter_riverside" },
	lake = { "hunter_riverside" },
	bridge = { "hunter_riverside" },
	construction = { "hunter_site" },
	stairs = { "alley" },
}
-- (the Night Carnival's ten places: CarnivalScenes.luau)
require(script.Parent:WaitForChild("CarnivalScenes")).add(SCENES, ID, { Props = Props, SKY = SKY, shopRow = shopRow })
-- (the Shattered Sky's eleven: SkyScenes.luau)
require(script.Parent:WaitForChild("SkyScenes")).add(SCENES, ID, { Props = Props, SKY = SKY })
HunterScenes.ID = ID

-- the kind of a place with no set of its own, by its name
local KIND_SET = { home = "home", school = "school", city = "street", hunter = "hunter_plaza", dungeon = "gate_cave" }
function HunterScenes.kindOf(id: string?): string
	local s = string.lower(tostring(id or ""))
	local entry = ID[s]
	if entry then
		return SCENES[entry[1]].kind
	end
	if string.find(s, "gate") or string.find(s, "dungeon") or string.find(s, "cave") or string.find(s, "nest") or string.find(s, "lair") then
		return "dungeon"
	elseif string.find(s, "school") or string.find(s, "class") or string.find(s, "academy") then
		return "school"
	elseif string.find(s, "home") or string.find(s, "room") or string.find(s, "house") or string.find(s, "apartment") or string.find(s, "flat") then
		return "home"
	elseif string.find(s, "hunter") or string.find(s, "guild") or string.find(s, "assoc") then
		return "hunter"
	end
	return "city"
end

function HunterScenes.has(id: string?): boolean
	return id ~= nil and ID[id] ~= nil
end
function HunterScenes.ids(): { string }
	local out = {}
	for id in ID do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end
-- the set (and its variant) a place is drawn with
function HunterScenes.resolve(id: string?): (string, string?)
	local entry = id and ID[id]
	if entry then
		return entry[1], entry[2]
	end
	return KIND_SET[HunterScenes.kindOf(id)], nil
end

-- ── the hour, the season and the weather of one card ────────────────────────
local SEASONS = { "spring", "summer", "summer", "autumn" }
function HunterScenes.envFor(id: string?, card: any?, life: any?, over: any?): any
	local setId = HunterScenes.resolve(id)
	local set = SCENES[setId]
	local env: any = { time = nil, season = nil, weather = "clear", pose = nil }
	-- the life's year: the same hour and weather the backdrop shows
	if type(life) == "table" and not (over and over.noLife) then
		local P2 = plan()
		if P2 then
			pcall(function()
				local hw = life.hw
				local area = {
					district = hw and hw.district,
					life = { id = life.id, age = life.age, year = life.year, gateYear = hw and hw.gateYear, beforeGates = hw and hw.beforeGates, twists = life.reveal and life.reveal.twists },
				}
				local read = P2.read(area)
				if read then
					env.time = read.time
					if read.weather == "snow" or read.weather == "rain" then
						env.weather = read.weather
					end
				end
			end)
		end
		local k = hash(tostring(life.id or "") .. ":" .. tostring(life.year or life.age or 0))
		env.season = SEASONS[k % #SEASONS + 1]
	end
	-- the card's own words win
	if type(card) == "table" then
		local hay = string.lower(plain(card.title) .. " " .. plain(card.text))
		if firstOf(hay, WORDS.winter) then
			env.season, env.weather = "winter", "snow"
		elseif firstOf(hay, WORDS.rain) then
			env.weather = "rain"
		end
		if env.season ~= "winter" then
			for _, s in { "spring", "autumn", "summer" } do
				if firstOf(hay, WORDS[s]) then
					env.season = s
					break
				end
			end
		end
		for _, t in { "night", "dusk", "dawn" } do
			if firstOf(hay, WORDS[t]) then
				env.time = t
				break
			end
		end
		if hasWord(hay, "shovel") or hasWord(hay, "shovelling") or hasWord(hay, "shoveling") then
			env.pose = "shovel"
		end
	end
	if env.weather == "snow" then
		env.season = "winter"
	elseif env.season == "winter" then
		env.season = "autumn"
	end
	-- (the everyday street is shops and flats, or a street of houses: a card about the
	-- neighbours, a yard, snow to clear; else a third of the cards, by the card)
	if setId == "street" then
		local hay = if type(card) == "table" then string.lower(plain(card.title) .. " " .. plain(card.text)) else ""
		local homely = firstOf(hay, { "house", "houses", "neighbour", "neighbours", "neighbor", "neighbors", "next door", "yard", "garden", "gate of the house", "doorstep", "front door" })
		if homely or env.pose == "shovel" or (hay ~= "" and hash(hay) % 10 < 3) then
			env.block = "houses"
		else
			env.block = "shops"
		end
	end
	env.season = env.season or "summer"
	env.time = env.time or (set and set.time) or "day"
	-- a place that is always one hour keeps it outside (the arena's night match)
	if set and set.time == "dungeon" then
		env.time = "dungeon"
	end
	if type(over) == "table" then
		for k, v in over do
			if k ~= "noLife" then
				env[k] = v
			end
		end
	end
	if env.season == "winter" and env.weather ~= "snow" and not (over and over.weather) then
		env.weather = "snow"
	end
	return env
end

-- ── building, once per kind of look; copies after that ──────────────────────
local cache: { [string]: any } = {}
local cacheOrder: { string } = {}
HunterScenes.MAX_CACHED = 12
HunterScenes.stats = { builds = 0, copies = 0 }

local function lightFor(set: any, meta: any, env: any): any
	if meta.light then
		return meta.light
	end
	local t = env.time
	if set.time == "inside" then
		return if t == "night" then LIGHT.insideNight else LIGHT.inside
	end
	local l = LIGHT[t] or LIGHT.day
	if env.weather == "snow" and t ~= "night" then
		return { ambient = { 176, 180, 192 }, color = { 240, 244, 255 }, dir = l.dir }
	elseif env.weather == "rain" and t ~= "night" then
		return { ambient = { 120, 124, 136 }, color = { 200, 206, 220 }, dir = l.dir }
	end
	return l
end
local function skyFor(set: any, meta: any, env: any): any
	if meta.sky then
		return meta.sky
	end
	if set.time == "inside" or set.time == "dungeon" then
		return SKY.inside
	end
	if env.time ~= "night" and env.weather == "snow" then
		return SKY.snow
	elseif env.time ~= "night" and env.weather == "rain" then
		return SKY.rain
	end
	return SKY[env.time] or SKY.day
end

function HunterScenes.build(world: Instance, id: string?, env: any?, seed: number?): any
	local setId, variant = HunterScenes.resolve(id)
	local set = SCENES[setId] or SCENES.street
	local e = env or HunterScenes.envFor(id)
	local key = table.concat({ setId, tostring(variant), tostring(e.time), tostring(e.season), tostring(e.weather), tostring(e.pose), tostring(e.block), tostring(e.look and e.look.id), tostring(e.lot and e.lot.id) }, "|")
	local hit = cache[key]
	local t0 = os.clock()
	if not hit then
		local holder = Instance.new("Model")
		holder.Name = "Set_" .. setId
		local b = Props.new(holder, hash(key) + (seed or 0) * 0, e)
		local meta = set.build(b, e, variant) or {}
		local parts = Props.finish(b)
		meta.id = id
		meta.set = setId
		meta.variant = variant
		meta.kind = set.kind
		meta.light = lightFor(set, meta, e)
		meta.sky = skyFor(set, meta, e)
		meta.parts = parts
		meta.time = e.time
		hit = { model = holder, meta = meta, ms = (os.clock() - t0) * 1000 }
		cache[key] = hit
		table.insert(cacheOrder, key)
		HunterScenes.stats.builds += 1
		while #cacheOrder > HunterScenes.MAX_CACHED do
			local old = table.remove(cacheOrder, 1)
			local gone = cache[old]
			cache[old] = nil
			if gone and gone.model then
				pcall(function()
					gone.model:Destroy()
				end)
			end
		end
		hit.fresh = true
	else
		HunterScenes.stats.copies += 1
	end
	local copy = hit.model:Clone()
	copy.Parent = world
	local meta = table.clone(hit.meta)
	meta.cached = hit.fresh ~= true
	hit.fresh = nil
	meta.ms = (os.clock() - t0) * 1000
	meta.firstMs = hit.ms
	meta.model = copy
	return meta
end

function HunterScenes.forget()
	for _, hit in cache do
		pcall(function()
			hit.model:Destroy()
		end)
	end
	table.clear(cache)
	table.clear(cacheOrder)
end

HunterScenes.SCENES = SCENES
HunterScenes.SKY = SKY
local _ = ReplicatedStorage
local _2 = { CF, ANG, rad, V3 }

return HunterScenes
