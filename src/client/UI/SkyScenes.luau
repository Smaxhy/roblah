--[[
	THE SHATTERED SKY'S PLACES (BitLeveling; Games/BitLeveling/SkyStory.luau names them as its cards' `art`):
	eleven sets for client/UI/HunterScenes, from the same props (HunterProps) and to the same rules: you in the lane
	at x -6..4, the camera on +Z, nothing in the air but islands, clouds and what flies, no big neon.

		skyc_quay     Soft Quay: planks, bollards, a coiled rope, the far islands and the whale behind
		skyc_whale    on the whale's back: benches, a rail, its tail, clouds going by below
		skyc_forge    Tovan's: the kiln, the anvil, a tray of pins, red rock
		skyc_grove    the hanging groves: big stems, round fruit, a fence with a gate
		skyc_stones   stepping stones out into the air, the last one with a pale mark
		skyc_reef     the glass reef: shallow water, coral, the arch with legs
		skyc_snow     the white islands: soot on the snow, a mast with a red flag
		skyc_office   the ward office: map drawers, a long desk, a board of roofs
		skyc_court    the Noon Works: brass ground, the wheel, the seat at its foot
		skyc_field    the upside-down fields: grass above and grass below
		skyc_herd     the whales, all of them, far out

	add(SCENES, ID, kit) puts them in HunterScenes' own tables; kit = { Props, SKY }.
]]

local SkyScenes = {}

local M = Enum.Material
local V3 = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad

function SkyScenes.add(SCENES: { [string]: any }, ID: { [string]: any }, kit: any)
	local Props, SKY = kit.Props, kit.SKY
	local rgb, dark, light = Props.rgb, Props.dark, Props.light
	local ROCK, ROCK2, PLANK, ROPE, IRON = rgb(52, 70, 128), rgb(38, 48, 96), rgb(150, 112, 78), rgb(214, 190, 140), rgb(56, 62, 80)
	local CORAL, TEAL, PALE, BRASS = rgb(238, 98, 96), rgb(44, 178, 188), rgb(232, 242, 250), rgb(204, 160, 78)
	local BLUE, CLOUD = rgb(58, 104, 190), rgb(238, 244, 252)
	local DAY = { ambient = { 142, 154, 176 }, color = { 255, 246, 228 }, dir = { -0.35, -1, -0.55 } }
	local AIR = { { 58, 118, 214 }, { 196, 224, 248 } }

	-- ── what's out there ──
	-- a far island: its green top, and rock in three steps below it, each smaller
	local function island(b: any, x: number, y: number, z: number, w: number, top: Color3, rock: Color3?)
		local c = rock or ROCK
		b:push("Island")
		b:cyl(x, y, z, w, w * 0.07, top, M.Grass, { name = "Top" })
		b:cyl(x, y - w * 0.11, z, w * 0.94, w * 0.16, c, M.Slate, { name = "Rock" })
		b:cyl(x + w * 0.03, y - w * 0.26, z, w * 0.62, w * 0.18, dark(c, 0.14), M.Slate, { name = "Rock" })
		b:cyl(x - w * 0.02, y - w * 0.42, z, w * 0.3, w * 0.2, dark(c, 0.26), M.Slate, { name = "Rock" })
		b:pop()
	end
	-- a bank of cloud
	local function cloud(b: any, x: number, y: number, z: number, w: number, c: Color3?)
		for i, p in { { 0, 0, 1 }, { -0.42, -0.06, 0.62 }, { 0.4, -0.05, 0.7 } } do
			b:blob(x + p[1] * w, y + p[2] * w, z + i * 0.3, w * p[3], w * 0.3 * p[3], w * 0.4 * p[3], c or CLOUD, M.SmoothPlastic, { name = "Cloud" })
		end
	end
	-- the sea of clouds below an edge, and the islands over it
	local function air(b: any, o: any?)
		o = o or {}
		local tone = o.cloud or CLOUD
		for i = 0, 6 do
			cloud(b, -48 + i * 16 + b.r(-3, 3), (o.low or -5.4) + b.r(-0.8, 0.8), -40 - (i % 3) * 7, b.r(17, 24), if i % 2 == 0 then tone else dark(tone, 0.05))
		end
		for _, p in o.isles or { { -27, 6.4, -44, 14 }, { 13, 4.4, -52, 11 }, { 31, 8.4, -46, 13 } } do
			island(b, p[1], p[2], p[3], p[4], o.top or rgb(108, 178, 112), o.rock)
		end
	end
	-- the ground you stand on: a slab with an edge at its back, and the rock's lip below
	local function ledge(b: any, c: Color3, mat: any, back: number?, rock: Color3?)
		local z0 = back or -7
		b:ground(0, (z0 + 10) / 2, 140, 10 - z0, c, mat, { name = "Ground" })
		b:box(0, -1.4, z0 - 0.4, 140, 2.4, 1, rock or ROCK, M.Slate, { name = "Lip" })
	end
	-- the whale, seen from its side: a long blue back, a pale belly, its fin and tail, the deck on top
	local function whale(b: any, x: number, y: number, z: number, s: number, deck: boolean?)
		b:push("Whale")
		b:blob(x, y, z, 15 * s, 4.6 * s, 4.4 * s, BLUE, M.SmoothPlastic, { name = "Body" })
		b:blob(x - 0.5 * s, y - 0.75 * s, z + 0.5 * s, 13 * s, 3.4 * s, 3.8 * s, rgb(206, 222, 240), M.SmoothPlastic, { name = "Belly" })
		b:blob(x + 7.4 * s, y + 0.3 * s, z, 6 * s, 1.7 * s, 1.7 * s, BLUE, M.SmoothPlastic, { name = "Tail" })
		for _, k in { -1, 1 } do
			b:at(CF(x + 10.6 * s, y + 0.9 * s, z + k * 0.9 * s) * ANG(rad(k * 24), rad(-k * 28), rad(16)), 3 * s, 0.3 * s, 1.7 * s, dark(BLUE, 0.12), M.SmoothPlastic, { name = "Fluke" })
		end
		b:at(CF(x - 2.6 * s, y - 1.7 * s, z + 2.2 * s) * ANG(rad(34), 0, rad(-20)), 3.4 * s, 0.3 * s, 2 * s, dark(BLUE, 0.16), M.SmoothPlastic, { name = "Fin" })
		b:ball(x - 6 * s, y - 0.1 * s, z + 1.5 * s, 0.4 * s, rgb(22, 26, 40), M.SmoothPlastic, { name = "Eye" })
		if deck then
			b:box(x - 0.6 * s, y + 2.3 * s, z, 6.4 * s, 0.3 * s, 2.6 * s, PLANK, M.WoodPlanks, { name = "Deck" })
			for i = 0, 3 do
				b:box(x - 3.6 * s + i * 2 * s, y + 2.9 * s, z + 1.2 * s, 0.16 * s, 1 * s, 0.16 * s, ROPE, M.Wood, { name = "Post" })
			end
			b:box(x - 0.6 * s, y + 3.3 * s, z + 1.2 * s, 6.2 * s, 0.14 * s, 0.14 * s, ROPE, M.Wood, { name = "Rail" })
		end
		b:pop()
	end
	-- a small house of the sky: a round foot, a colored roof, a lit door
	local function hut(b: any, x: number, z: number, w: number, wall: Color3, roof: Color3)
		b:push("Hut")
		b:box(x, 2.3, z, w, 4.6, w * 0.7, wall, M.Plaster, { name = "Wall" })
		b:box(x, 0.4, z + 0.1, w + 0.4, 0.8, w * 0.7 + 0.4, ROCK, M.Slate, { name = "Foot" })
		for _, k in { -1, 1 } do
			b:at(CF(x + k * w * 0.29, 5.6, z) * ANG(0, 0, rad(-k * 34)), w * 0.74, 0.4, w * 0.86, roof, M.WoodPlanks, { name = "Roof" })
		end
		b:wedge(CF(x + w * 0.25, 5.5, z) * ANG(0, rad(90), 0), w * 0.66, 1.8, w * 0.5, wall, M.Plaster, { name = "Gable" })
		b:wedge(CF(x - w * 0.25, 5.5, z) * ANG(0, rad(-90), 0), w * 0.66, 1.8, w * 0.5, wall, M.Plaster, { name = "Gable" })
		b:box(x - w * 0.18, 1.9, z + w * 0.36, 1.6, 3, 0.2, dark(roof, 0.3), M.Wood, { name = "Door" })
		b:box(x + w * 0.24, 2.8, z + w * 0.36, 1.3, 1.3, 0.2, if b.night then rgb(255, 214, 150) else rgb(150, 198, 226), M.Glass, { name = "Window" })
		b:pop()
	end
	-- rope fences between posts, along an edge
	local function ropes(b: any, x0: number, x1: number, z: number, n: number, c: Color3)
		b:push("Ropes")
		for i = 0, n do
			local x = x0 + (x1 - x0) * i / n
			b:cyl(x, 1.3, z, 0.4, 2.6, c, M.Wood, { name = "Post" })
			b:ball(x, 2.7, z, 0.55, CORAL, M.SmoothPlastic, { name = "Knob" })
			if i < n then
				local x2 = x0 + (x1 - x0) * (i + 1) / n
				for _, y in { 2.2, 1.2 } do
					b:rod(V3(x, y, z), V3((x + x2) / 2, y - 0.4, z), 0.13, ROPE, M.Fabric, { name = "Rope" })
					b:rod(V3((x + x2) / 2, y - 0.4, z), V3(x2, y, z), 0.13, ROPE, M.Fabric, { name = "Rope" })
				end
			end
		end
		b:pop()
	end
	local function planks(b: any, z0: number, z1: number, c: Color3)
		for i = -11, 11 do
			b:box(i * 3, 0.03, (z0 + z1) / 2, 2.8, 0.08, z1 - z0, if i % 2 == 0 then c else dark(c, 0.07), M.WoodPlanks, { name = "Plank" })
		end
	end
	local function coil(b: any, x: number, z: number, y: number?)
		for i = 0, 2 do
			b:cyl(x, (y or 0) + 0.25 + i * 0.4, z, 2.2 - i * 0.2, 0.36, if i % 2 == 0 then ROPE else dark(ROPE, 0.12), M.Fabric, { name = "Coil" })
		end
		b:cyl(x, (y or 0) + 1.5, z, 0.9, 0.06, rgb(70, 54, 44), M.Fabric, { name = "Coil" })
	end
	local function put(id: string, kind: string, build: any)
		SCENES[id] = { kind = kind, time = "day", build = build }
		ID[id] = { id }
	end

	-- ── SOFT QUAY ──
	put("skyc_quay", "city", function(b, e)
		ledge(b, PLANK, M.WoodPlanks, -6.4)
		planks(b, -6.4, 8, PLANK)
		air(b)
		whale(b, 14, 9.6, -30, 0.85, true)
		ropes(b, -22, -7, -6, 4, PLANK)
		ropes(b, 7.4, 22, -6, 4, PLANK)
		hut(b, -14.5, -2.6, 6, rgb(226, 214, 192), CORAL)
		-- the crane that lifts the freight, its hook over the edge
		b:push("Crane")
		b:cyl(11.6, 3.4, -3.8, 0.7, 6.8, IRON, M.Metal, { name = "Mast" })
		b:rod(V3(11.6, 6.6, -3.8), V3(5.6, 8, -5), 0.45, BLUE, M.Metal, { name = "Arm" })
		b:rod(V3(5.8, 7.9, -5), V3(5.8, 4.6, -5), 0.1, ROPE, M.Fabric, { name = "Rope" })
		b:box(5.8, 3.7, -5, 1.8, 1.8, 1.8, rgb(178, 132, 84), M.WoodPlanks, { name = "Crate" })
		b:pop()
		coil(b, 9, 0.4)
		coil(b, -8.4, -1.4)
		for i, x in { 15.2, 17.4, 16.2 } do
			b:box(x, if i == 3 then 2.9 else 1, -1.6, 2, 1.9, 2, if i == 2 then TEAL else rgb(178, 132, 84), M.WoodPlanks, { name = "Crate" })
		end
		return { at = { -1.6, 0.8 }, yaw = 0.42, pose = e.pose or "stand", light = DAY, sky = AIR }
	end)

	-- ── ON THE WHALE ──
	put("skyc_whale", "city", function(b, e)
		b:ground(0, 0.6, 44, 9.4, PLANK, M.WoodPlanks, { name = "Deck" })
		planks(b, -4, 5.2, PLANK)
		-- its back goes on past the deck, to the tail on the right
		b:blob(0, -4.2, -1.6, 96, 8, 17, BLUE, M.SmoothPlastic, { name = "Back" })
		b:blob(24, 1.4, -13, 24, 4.4, 6, BLUE, M.SmoothPlastic, { name = "Tail" })
		for _, k in { -1, 1 } do
			b:at(CF(35, 5.2, -15 + k * 3.4) * ANG(rad(k * 26), rad(-k * 34), rad(30)), 11, 1, 6, dark(BLUE, 0.1), M.SmoothPlastic, { name = "Fluke" })
		end
		air(b, { low = -7, isles = { { -30, 3.4, -46, 13 }, { 4, 7.6, -60, 10 } } })
		ropes(b, -21, 21, -3.8, 8, rgb(226, 214, 192))
		for _, x in { -14.5, -9, 8 } do
			b:box(x, 1.3, -1.6, 4, 0.35, 1.4, CORAL, M.Wood, { name = "Bench" })
			b:box(x, 2.3, -2.3, 4, 1.4, 0.25, CORAL, M.Wood, { name = "Bench" })
			for _, k in { -1.6, 1.6 } do
				b:box(x + k, 0.6, -1.6, 0.3, 1.2, 1.2, IRON, M.Metal, { name = "Leg" })
			end
		end
		-- the mast with the blue flag, and the pilot's bell
		b:cyl(-3.8, 4.6, -3.2, 0.45, 9.2, rgb(226, 214, 192), M.Wood, { name = "Mast" })
		for i = 0, 2 do
			b:at(CF(-2.4 + i * 1.7, 8.1 + (if i == 1 then 0.2 else 0), -3.2) * ANG(0, rad(if i % 2 == 0 then 12 else -14), 0), 1.8, 1.9 - i * 0.4, 0.14, BLUE, M.Fabric, { name = "Flag" })
		end
		b:cyl(3.6, 1.5, -3, 0.35, 3, IRON, M.Metal, { name = "Post" })
		b:cyl(3.6, 3.2, -3, 1.1, 0.9, BRASS, M.Metal, { name = "Bell" })
		return { at = { -1.4, 0.9 }, yaw = 0.4, pose = e.pose or "stand", light = DAY, sky = AIR }
	end)

	-- ── TOVAN'S FORGE ──
	put("skyc_forge", "city", function(b, e)
		local RED, RED2 = rgb(152, 78, 62), rgb(112, 54, 52)
		ledge(b, rgb(128, 92, 82), M.Slate, -8, RED2)
		air(b, { cloud = rgb(250, 226, 208), rock = RED2, top = rgb(204, 126, 78) })
		-- the kiln: a round of brick with a hot mouth, a chimney
		b:push("Kiln")
		b:blob(8.6, 2.6, -4.6, 9, 8.6, 6.4, RED, M.Brick, { name = "Kiln" })
		b:cyl(8.6, 0.5, -4.6, 8.6, 1, RED2, M.Slate, { name = "Foot" })
		b:cyl(8.6, 8.2, -5, 2.2, 4.6, RED2, M.Brick, { name = "Chimney" })
		b:cyl(8.6, 10.4, -5, 2.7, 0.5, IRON, M.Metal, { name = "Rim" })
		b:blob(8.4, 2.2, -1.75, 3.5, 3.6, 1.2, rgb(44, 26, 30), M.Slate, { name = "Mouth" })
		b:pop()
		b:fire(8.4, 1, -1.2, 2, 2.4, rgb(255, 132, 50))
		-- the anvil on its block, the bench with its tray of brass pins
		b:cyl(3.8, 0.8, -1.4, 1.7, 1.6, rgb(96, 66, 46), M.Wood, { name = "Block" })
		b:box(3.8, 2.05, -1.4, 1.1, 0.9, 0.9, IRON, M.Metal, { name = "Anvil" })
		b:box(4, 2.7, -1.4, 2.9, 0.5, 1.1, dark(IRON, 0.1), M.Metal, { name = "Anvil" })
		b:table(-11, -3, 9, 2.6, rgb(120, 82, 56), 3)
		for i = 0, 5 do
			b:cyl(-14 + i * 0.8, 3.5, -2.7, 0.24, 0.9, BRASS, M.Metal, { name = "Pin" })
		end
		b:box(-8.6, 3.4, -3, 2.4, 0.5, 1.6, IRON, M.Metal, { name = "Tray" })
		for i = 0, 3 do
			b:rod(V3(-14.6 + i * 2.1, 8.4, -6.4), V3(-14.6 + i * 2.1, 5.6 - (i % 2) * 0.6, -6.4), 0.2, IRON, M.Metal, { name = "Tool" })
			b:box(-14.6 + i * 2.1, 5.3 - (i % 2) * 0.6, -6.4, 1, 0.7, 0.4, if i % 2 == 0 then BRASS else IRON, M.Metal, { name = "Tool" })
		end
		b:box(-11.4, 8.5, -6.5, 9, 0.35, 0.35, rgb(96, 66, 46), M.Wood, { name = "Beam" })
		for _, x in { -15.7, -7.1 } do
			b:cyl(x, 4.3, -6.6, 0.5, 8.6, rgb(96, 66, 46), M.Wood, { name = "Post" })
		end
		b:rock(17.5, -4, 6, 6, RED2)
		b:motes(12, 3, 14, 2, 9, -4, 1, rgb(255, 170, 90))
		return { at = { -2.4, 0.8 }, yaw = 0.5, pose = e.pose or "stand", light = { ambient = { 134, 116, 118 }, color = { 255, 222, 188 }, dir = { -0.35, -1, -0.55 } }, sky = { { 96, 108, 176 }, { 250, 206, 172 } } }
	end)

	-- ── THE HANGING GROVES ──
	put("skyc_grove", "city", function(b, e)
		local GREEN, STEM = rgb(66, 134, 104), rgb(92, 72, 122)
		ledge(b, GREEN, M.Grass, -9, rgb(58, 52, 104))
		air(b, { top = rgb(92, 160, 120), rock = rgb(74, 66, 128), cloud = rgb(226, 226, 250) })
		-- big stems with leaf roofs, and fruit on their strings
		for i, p in { { -15, -6, 9.6 }, { 6.6, -8, 10.4 }, { 17, -6, 9 } } do
			b:push("Stem")
			b:rod(V3(p[1], 0, p[2]), V3(p[1] + 0.8, p[3] * 0.5, p[2]), 1.5, STEM, M.Wood, { name = "Stem" })
			b:rod(V3(p[1] + 0.8, p[3] * 0.48, p[2]), V3(p[1] - 0.4, p[3] * 0.82, p[2]), 1.2, STEM, M.Wood, { name = "Stem" })
			for k = 0, 4 do
				local a = k / 5 * math.pi * 2 + i
				b:blob(p[1] - 0.4 + math.cos(a) * 3.2, p[3] * 0.84 + (k % 2) * 0.5, p[2] + math.sin(a) * 1.8, 5.4, 1.5, 3.4, if k % 2 == 0 then GREEN else light(GREEN, 0.16), M.Grass, { name = "Leaf" })
			end
			for k = -1, 1 do
				local fx, fy = p[1] - 0.4 + k * 2.7, p[3] * 0.84 - 2.6 - (k % 2) * 0.9
				b:rod(V3(fx, p[3] * 0.84, p[2] + 1.6), V3(fx, fy, p[2] + 1.6), 0.09, dark(GREEN, 0.3), M.Fabric, { name = "String" })
				b:ball(fx, fy - 0.6, p[2] + 1.6, 1.5, ({ CORAL, rgb(248, 178, 86), rgb(176, 122, 220) })[k + 2], M.SmoothPlastic, { name = "Fruit" })
			end
			b:pop()
		end
		-- the fence round the flowers, its gate with a brass hinge
		b:push("Fence")
		for i = 0, 8 do
			if i ~= 4 then
				b:box(-10 + i * 1.6, 1.1, -3.2, 0.3, 2.2, 0.25, PALE, M.Wood, { name = "Picket" })
			end
		end
		b:box(-7.8, 1.5, -3.3, 4.6, 0.22, 0.2, PALE, M.Wood, { name = "Rail" })
		b:box(0.6, 1.5, -3.3, 4.8, 0.22, 0.2, PALE, M.Wood, { name = "Rail" })
		b:at(CF(-4.2, 1.2, -2.8) * ANG(0, rad(34), 0), 2.3, 2.1, 0.2, PALE, M.Wood, { name = "Gate" })
		b:cyl(-5.2, 1.2, -3.1, 0.35, 0.7, BRASS, M.Metal, { name = "Hinge" })
		b:pop()
		for i = 1, 16 do
			local x, z = -10 + i * 0.85, -4.6 - (i % 3) * 0.8
			b:rod(V3(x, 0, z), V3(x, 1.2 + (i % 2) * 0.5, z), 0.1, dark(GREEN, 0.2), M.Grass, { name = "Stalk" })
			b:ball(x, 1.4 + (i % 2) * 0.5, z, 0.62, ({ rgb(255, 214, 120), rgb(214, 146, 240), CORAL })[i % 3 + 1], M.SmoothPlastic, { name = "Flower" })
		end
		b:motes(14, -14, 14, 1, 8, -6, 2, rgb(255, 232, 160))
		return { at = { -1.2, 0.9 }, yaw = 0.45, pose = e.pose or "stand", light = { ambient = { 134, 140, 170 }, color = { 244, 236, 220 }, dir = { -0.35, -1, -0.55 } }, sky = { { 86, 96, 196 }, { 214, 204, 244 } } }
	end)

	-- ── THE STEPPING STONES ──
	put("skyc_stones", "city", function(b, e)
		ledge(b, rgb(112, 172, 116), M.Grass, -3.4)
		air(b, { isles = { { -26, 7, -40, 15 }, { 9, 5, -56, 12 }, { 30, 9.6, -44, 14 } } })
		-- stones out into the air, each a bit higher and further; a pale mark on the last near one
		for i = 0, 6 do
			local x, y, z = 5 + i * 3.6, 0.3 + i * 0.72, -4.6 - i * 3.4
			b:push("Stone")
			b:cyl(x, y, z, 3.4, 0.5, rgb(112, 172, 116), M.Grass, { name = "Top" })
			b:cyl(x, y - 0.65, z, 3, 0.9, ROCK, M.Slate, { name = "Rock" })
			b:cyl(x + 0.1, y - 1.5, z, 1.7, 0.9, ROCK2, M.Slate, { name = "Rock" })
			b:cyl(x, y + 0.28, z, if i == 0 then 1.7 else 1, 0.06, PALE, M.SmoothPlastic, { name = "Mark" })
			b:pop()
		end
		-- the last plank, a post with a lamp, a sign without a word
		for i = 0, 4 do
			b:box(3.4, 0.14, 1 - i * 1.1, 3.2, 0.2, 0.95, if i % 2 == 0 then PLANK else dark(PLANK, 0.08), M.WoodPlanks, { name = "Plank" })
		end
		b:cyl(-6.6, 2.4, -2.4, 0.4, 4.8, PLANK, M.Wood, { name = "Post" })
		b:box(-6.6, 4.4, -2.2, 3, 1.2, 0.25, BLUE, M.Wood, { name = "Board" })
		b:at(CF(-6.1, 4.4, -2) * ANG(0, 0, rad(45)), 0.7, 0.7, 0.1, PALE, M.SmoothPlastic, { name = "Point" })
		ropes(b, -22, -9, -2.8, 3, PLANK)
		b:tree(-15, -1.2, 9)
		for i = 1, 14 do
			b:wedge(CF(-19 + i * 1.5, 0.45, 2.6 - (i % 4) * 0.9) * ANG(0, i, 0), 0.12, 0.9, 0.5, rgb(126, 190, 118), M.Grass, { name = "Blade" })
		end
		b:rock(-20, 0.4, 3, 1.6, ROCK)
		return { at = { -1.8, 0.8 }, yaw = 0.62, pose = e.pose or "stand", light = DAY, sky = AIR }
	end)

	-- ── THE GLASS REEF ──
	put("skyc_reef", "city", function(b, e)
		local SEA = rgb(64, 206, 220)
		b:ground(0, -6, 140, 32, SEA, M.Glass, { name = "Water", refl = 0.12 })
		b:blob(-3, -0.35, 1, 24, 1, 6.4, rgb(224, 232, 214), M.Sand, { name = "Bank" })
		for i = 0, 7 do
			b:box(-32 + i * 9 + b.r(-2, 2), 0.05, -8 + (i % 4) * 2.4, b.r(4, 8), 0.05, 0.35, rgb(176, 244, 248), M.SmoothPlastic, { name = "Ripple" })
		end
		-- the arch with legs: two striped towers, a bridge between them, a pearl in it
		local AX, AZ = 12, -21
		b:push("Arch")
		for _, k in { -1, 1 } do
			for i = 0, 4 do
				b:cyl(AX + k * 5.2, 1 + i * 1.8, AZ, 2.6 - i * 0.16, 1.8, if i % 2 == 0 then PALE else CORAL, M.SmoothPlastic, { name = "Tower" })
			end
			b:cyl(AX + k * 5.2, 10, AZ, 2.7, 0.5, dark(TEAL, 0.2), M.SmoothPlastic, { name = "Ring" })
			b:blob(AX + k * 5.2, 11.2, AZ, 1.7, 2.6, 1.7, TEAL, M.SmoothPlastic, { name = "Point" })
			b:blob(AX + k * 5.2, 0.4, AZ + 1, 3.6, 1.6, 3.4, rgb(48, 78, 150), M.Slate, { name = "Foot" })
		end
		for i = 0, 6 do
			local a = math.pi * (i / 6)
			b:at(CF(AX - math.cos(a) * 4.8, 8 + math.sin(a) * 3, AZ) * ANG(0, 0, math.pi / 2 - a), 2.9, 1.1, 1.5, if i % 2 == 0 then CORAL else PALE, M.SmoothPlastic, { name = "Bow" })
		end
		b:rod(V3(AX, 10.6, AZ), V3(AX, 8.6, AZ), 0.12, BRASS, M.Metal, { name = "Chain" })
		b:ball(AX, 7.9, AZ, 1.5, rgb(236, 240, 252), M.SmoothPlastic, { name = "Pearl" })
		b:pop()
		-- corals: fans, horns and round ones
		for i, p in { { -17, -5, 1.3 }, { -12.4, -3.6, 0.9 }, { -9.6, -6.4, 1.1 }, { 17.6, -4, 1 }, { 20.6, -6, 1.3 } } do
			local c = ({ CORAL, rgb(250, 170, 110), rgb(182, 120, 220) })[i % 3 + 1]
			b:push("Coral")
			for k = -2, 2 do
				b:rod(V3(p[1], 0, p[2]), V3(p[1] + k * 1 * p[3], (4 - math.abs(k) * 0.7) * p[3], p[2]), 0.45 * p[3], c, M.SmoothPlastic, { name = "Horn" })
				b:ball(p[1] + k * 1 * p[3], (4 - math.abs(k) * 0.7) * p[3], p[2], 0.75 * p[3], light(c, 0.25), M.SmoothPlastic, { name = "Tip" })
			end
			b:pop()
		end
		for _, p in { { -14, -1, 2 }, { 14.6, -1.6, 1.6 } } do
			b:blob(p[1], 0.4, p[2], p[3] * 1.4, p[3], p[3] * 1.2, rgb(182, 120, 220), M.SmoothPlastic, { name = "Round" })
		end
		air(b, { low = -8, isles = { { -26, 8.4, -46, 15 }, { 28, 7, -50, 12 } }, top = SEA, rock = rgb(44, 66, 150) })
		return { at = { -2, 0.9 }, yaw = 0.5, pose = e.pose or "stand", light = DAY, sky = { { 46, 122, 214 }, { 190, 234, 246 } } }
	end)

	-- ── THE WHITE ISLANDS ──
	put("skyc_snow", "city", function(b, e)
		local ICE, SNOW = rgb(150, 196, 232), rgb(236, 242, 250)
		ledge(b, SNOW, M.Snow, -8, ICE)
		air(b, { top = SNOW, rock = rgb(98, 136, 190), cloud = rgb(220, 232, 246) })
		for _, p in { { -17, -5, 8, 3 }, { 13, -6.4, 10, 3.6 }, { 21, -3, 7, 2.4 }, { -9, -7, 6, 1.8 } } do
			b:drift(p[1], p[2], p[3], p[3] * 0.6, p[4])
		end
		for i, p in { { -13.4, -5, 7 }, { -11.6, -5.6, 4.6 }, { 9.4, -6.6, 6 }, { 16.8, -5, 8.4 }, { 18.8, -5.6, 5 } } do
			b:spire(p[1], p[2], p[3], if i % 2 == 0 then ICE else light(ICE, 0.25))
		end
		-- soot on the snow, in a long line, and the pipe it came out of
		for i = 0, 6 do
			b:blob(-6 + i * 2.3, 0.05, -2.6 - math.sin(i) * 0.7, 2.2 - (i % 3) * 0.4, 0.14, 1.1, rgb(66, 66, 78), M.Slate, { name = "Soot" })
		end
		b:push("Pipe")
		b:cylX(11.4, 1.5, -2.6, 2.6, 5, IRON, M.Metal, { name = "Pipe" })
		b:cylX(8.8, 1.5, -2.6, 3, 0.6, BRASS, M.Metal, { name = "Rim" })
		b:cylX(8.5, 1.5, -2.6, 2.1, 0.2, rgb(24, 24, 32), M.SmoothPlastic, { name = "Hole" })
		b:pop()
		-- the marker mast with its red flag
		b:cyl(-6, 4.4, -4.4, 0.4, 8.8, IRON, M.Metal, { name = "Mast" })
		b:at(CF(-4.6, 7.9, -4.4) * ANG(0, rad(12), 0), 2.6, 1.6, 0.14, CORAL, M.Fabric, { name = "Flag" })
		b:weatherIn(-20, 20, -10, 4, 0.5, 11, 40)
		return { at = { -1.6, 0.9 }, yaw = 0.45, pose = e.pose or "stand", light = { ambient = { 156, 166, 188 }, color = { 240, 244, 252 }, dir = { -0.35, -1, -0.55 } }, sky = { { 112, 150, 206 }, { 222, 234, 246 } } }
	end)

	-- ── THE WARD OFFICE ──
	put("skyc_office", "city", function(b, e)
		b:room(80, -8, 14, rgb(74, 102, 142), rgb(142, 106, 76), { floorMat = M.WoodPlanks })
		-- a round window with an island in it
		b:push("RoundWindow")
		b:disc(9.4, 6.6, -7.6, 7, 0.4, BRASS, M.Metal, { name = "Frame" })
		b:disc(9.4, 6.6, -7.45, 6.2, 0.4, rgb(140, 192, 238), M.SmoothPlastic, { name = "Sky" })
		b:blob(8.6, 7, -7.2, 2.8, 0.5, 0.2, rgb(108, 178, 112), M.SmoothPlastic, { name = "ViewTop" })
		b:blob(8.7, 6.3, -7.22, 2.2, 1.3, 0.2, ROCK, M.SmoothPlastic, { name = "ViewRock" })
		b:blob(11, 4.9, -7.2, 2, 0.6, 0.2, CLOUD, M.SmoothPlastic, { name = "ViewCloud" })
		b:box(9.4, 6.6, -7.1, 0.2, 6.2, 0.14, BRASS, M.Metal, { name = "Bar" })
		b:pop()
		-- the wall of map drawers, one left open
		b:push("Drawers")
		b:box(-13.4, 3.6, -6.6, 11, 7.2, 2, rgb(104, 72, 50), M.Wood, { name = "Case" })
		for i = 0, 3 do
			for k = 0, 4 do
				local open = i == 1 and k == 2
				b:box(-17 + i * 2.5, 1.1 + k * 1.3, -5.5 + (if open then 0.7 else 0), 2.3, 1.1, if open then 1.6 else 0.2, if open then BRASS else rgb(150, 108, 74), M.Wood, { name = "Drawer" })
				b:ball(-17 + i * 2.5, 1.1 + k * 1.3, -5.3 + (if open then 1.5 else 0), 0.26, BRASS, M.Metal, { name = "Knob" })
			end
		end
		for i = 0, 3 do
			b:cylX(-15.6 + i * 1.6, 7.6 + (i % 2) * 0.5, -6.4, 0.55, 3, if i % 2 == 0 then rgb(238, 228, 204) else rgb(214, 198, 168), M.SmoothPlastic, { name = "Map" })
		end
		b:pop()
		-- the board of roofs: rows of small houses, some without a color
		b:box(0, 7, -7.7, 8.4, 5, 0.25, rgb(44, 58, 84), M.SmoothPlastic, { name = "Board" })
		for i = 0, 4 do
			for k = 0, 2 do
				local c = if (i + k * 2) % 4 == 0 then rgb(112, 124, 148) else ({ CORAL, TEAL, rgb(248, 196, 100) })[(i + k) % 3 + 1]
				b:box(-3 + i * 1.5, 5.4 + k * 1.5, -7.5, 0.8, 0.5, 0.12, PALE, M.SmoothPlastic, { name = "House" })
				b:at(CF(-3 + i * 1.5, 5.85 + k * 1.5, -7.5) * ANG(0, 0, rad(45)), 0.62, 0.62, 0.1, c, M.SmoothPlastic, { name = "Roof" })
			end
		end
		-- the long desk: the ledger, an ink pot, a brass weight, a lamp
		b:table(8.6, -2, 11, 3, rgb(120, 82, 56), 3)
		b:at(CF(7, 3.32, -1.8) * ANG(0, rad(8), 0), 2.6, 0.24, 1.8, rgb(244, 236, 216), M.SmoothPlastic, { name = "Ledger" })
		b:at(CF(7, 3.2, -1.8) * ANG(0, rad(8), 0), 2.8, 0.2, 2, BLUE, M.Fabric, { name = "Cover" })
		b:cyl(9.4, 3.5, -2, 0.6, 0.7, rgb(36, 42, 66), M.Glass, { name = "Ink" })
		b:cyl(11, 3.4, -1.7, 0.8, 0.5, BRASS, M.Metal, { name = "Weight" })
		b:cyl(12.6, 4.1, -2.4, 0.25, 1.7, BRASS, M.Metal, { name = "LampPost" })
		b:cyl(12.6, 5.1, -2.4, 1.5, 0.7, TEAL, M.Glass, { name = "LampShade" })
		b:cyl(12.6, 4.7, -2.4, 1.1, 0.12, rgb(255, 226, 170), M.Neon, { name = "LampLight" })
		b:chair(8.4, -4.6, 0, BLUE)
		b:plant(-6.4, -5.8, 4.4)
		return { at = { -2, 0.8 }, yaw = 0.5, pose = e.pose or "stand", light = { ambient = { 138, 138, 150 }, color = { 255, 236, 208 }, dir = { -0.25, -1, -0.7 } }, sky = SKY.inside }
	end)

	-- ── THE NOON WORKS ──
	put("skyc_court", "city", function(b, e)
		local SUN, SUN2, INK = rgb(214, 172, 104), rgb(158, 112, 74), rgb(38, 40, 62)
		ledge(b, SUN, M.Sandstone, -11, SUN2)
		for i = -7, 7 do
			b:box(i * 5, 0.03, -1, 0.3, 0.06, 18, SUN2, M.SmoothPlastic, { name = "Seam" })
		end
		-- the great wheel that lifts the water, and the seat at its foot
		b:push("Wheel")
		local cx, cy, R = 8.4, 8.6, 8.2
		for i = 0, 15 do
			local a, a2 = i / 16 * math.pi * 2, (i + 1) / 16 * math.pi * 2
			b:rod(V3(cx + math.cos(a) * R, cy + math.sin(a) * R, -11), V3(cx + math.cos(a2) * R, cy + math.sin(a2) * R, -11), 0.9, BRASS, M.Metal, { name = "Rim" })
			b:at(CF(cx + math.cos(a) * (R + 0.6), cy + math.sin(a) * (R + 0.6), -10.8) * ANG(0, 0, a), 1.2, 1.5, 0.8, if i % 2 == 0 then INK else TEAL, M.Metal, { name = "Bucket" })
			if i % 2 == 0 then
				b:rod(V3(cx, cy, -11), V3(cx + math.cos(a) * R, cy + math.sin(a) * R, -11), 0.4, dark(BRASS, 0.2), M.Metal, { name = "Spoke" })
			end
		end
		b:disc(cx, cy, -10.5, 2.6, 0.8, INK, M.Metal, { name = "Hub" })
		b:disc(cx, cy, -10, 1.3, 0.4, rgb(255, 226, 150), M.SmoothPlastic, { name = "Eye" })
		for _, k in { -1, 1 } do
			b:rod(V3(cx, cy, -9.9), V3(cx + k * 6, 0, -9.4), 0.9, INK, M.Metal, { name = "Leg" })
		end
		b:pop()
		b:push("Seat")
		for i = 0, 2 do
			b:box(8.4, 0.35 + i * 0.7, -5.6 - i * 0.7, 9 - i * 1.6, 0.7, 4.4 - i * 1.2, if i % 2 == 0 then SUN2 else SUN, M.Sandstone, { name = "Step" })
		end
		b:box(8.4, 4.4, -8, 4.6, 5, 0.8, INK, M.Slate, { name = "Back" })
		b:box(8.4, 7, -7.9, 5.2, 0.5, 1, BRASS, M.Metal, { name = "Top" })
		b:pop()
		-- four red steps on the ground, and the water running back
		for i = 0, 3 do
			b:at(CF(-13 + i * 3.2, 0.08, -4 - (i % 2) * 1.6) * ANG(0, rad(-20), 0), 2.2, 0.1, 1.3, rgb(214, 70, 66), M.SmoothPlastic, { name = "Step" })
		end
		b:box(-9, 0.09, -8.4, 27, 0.12, 1.5, rgb(74, 186, 220), M.Glass, { name = "Water" })
		for _, z in { -7.5, -9.3 } do
			b:box(-9, 0.35, z, 27, 0.7, 0.4, SUN2, M.Sandstone, { name = "Bank" })
		end
		for _, x in { -19.5, -14.2, 19.5 } do
			b:cyl(x, 4.4, -10, 1.6, 8.8, SUN2, M.Sandstone, { name = "Pillar" })
			b:cyl(x, 9, -10, 2.2, 0.7, BRASS, M.Metal, { name = "Cap" })
		end
		air(b, { cloud = rgb(252, 236, 206), top = rgb(222, 184, 110), rock = SUN2, isles = { { -25, 8, -46, 13 } } })
		return { at = { -2.4, 0.9 }, yaw = 0.55, pose = e.pose or "stand", light = { ambient = { 150, 138, 124 }, color = { 255, 238, 200 }, dir = { -0.2, -1, -0.5 } }, sky = { { 88, 134, 206 }, { 252, 226, 172 } } }
	end)

	-- ── THE UPSIDE-DOWN FIELDS ──
	put("skyc_field", "city", function(b, e)
		local WHEAT, FIELD = rgb(232, 190, 96), rgb(116, 176, 104)
		ledge(b, FIELD, M.Grass, -17)
		air(b, { isles = { { 0, 4, -60, 12 } } })
		-- the field above: its own ground, its own rows, hanging down
		b:push("Above")
		b:blob(3, 13.2, -21, 62, 5.6, 14, ROCK, M.Slate, { name = "Rock" })
		b:box(3, 10.4, -19, 56, 0.5, 9, FIELD, M.Grass, { name = "Grass" })
		for i = 0, 25 do
			for k = 0, 1 do
				b:wedge(CF(-22 + i * 2 + k * 0.8, 9.4, -16 - k * 3) * ANG(math.pi, i * 0.7, 0), 0.24, 1.7, 0.8, if (i + k) % 3 == 0 then dark(WHEAT, 0.1) else WHEAT, M.Grass, { name = "Wheat" })
			end
		end
		b:pop()
		for i = 0, 25 do
			for k = 0, 1 do
				b:wedge(CF(-22 + i * 1.8 + k * 0.8, 0.95, -4.6 - k * 2.6) * ANG(0, i * 0.9, 0), 0.24, 1.9, 0.8, if (i + k) % 3 == 0 then dark(WHEAT, 0.1) else WHEAT, M.Grass, { name = "Wheat" })
			end
		end
		-- the seam between them: a tall frame with a rope through it
		b:push("Frame")
		for _, k in { -1, 1 } do
			b:cyl(8.4 + k * 2.4, 5.2, -14, 0.7, 10.4, BLUE, M.Metal, { name = "Post" })
			b:cyl(8.4 + k * 2.4, 0.5, -14, 1.6, 1, ROCK2, M.Slate, { name = "Foot" })
		end
		b:rod(V3(8.4, 10.4, -14), V3(8.4, 0.6, -14), 0.24, ROPE, M.Fabric, { name = "Rope" })
		for i = 1, 3 do
			b:cyl(8.4, i * 2.6, -14, 1.7, 0.2, PLANK, M.Wood, { name = "Rung" })
		end
		b:pop()
		hut(b, -13, -7.6, 5, rgb(232, 222, 200), CORAL)
		return { at = { -1.6, 0.9 }, yaw = 0.48, pose = e.pose or "stand", light = DAY, sky = { { 74, 128, 214 }, { 228, 232, 236 } } }
	end)

	-- ── THE HERD ──
	put("skyc_herd", "city", function(b, e)
		ledge(b, rgb(112, 172, 116), M.Grass, -4)
		air(b, { cloud = rgb(255, 226, 206), isles = { { -30, 9, -58, 10 } } })
		whale(b, 10, 7.2, -24, 1, false)
		whale(b, -13, 9.6, -36, 0.8, false)
		whale(b, 25, 11.4, -44, 0.7, false)
		whale(b, 1, 12.4, -52, 0.5, false)
		-- (a young one close by its side)
		whale(b, 0.6, 4.6, -19, 0.34, false)
		ropes(b, -22, -8, -3.4, 4, PLANK)
		b:rock(15, -2.6, 3, 1.5, ROCK)
		coil(b, 9.6, 0.6)
		for i = 1, 16 do
			b:wedge(CF(-20 + i * 2.4, 0.45, 2.4 - (i % 4) * 1.1) * ANG(0, i, 0), 0.12, 0.9, 0.5, rgb(140, 196, 118), M.Grass, { name = "Blade" })
		end
		return { at = { -3.4, 0.8 }, yaw = 0.62, pose = e.pose or "stand", light = { ambient = { 146, 136, 150 }, color = { 255, 222, 186 }, dir = { -0.45, -0.8, -0.55 } }, sky = { { 82, 106, 190 }, { 255, 204, 164 } } }
	end)
end

return SkyScenes
