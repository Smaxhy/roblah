--[[
	BITLEVELING'S EVERYDAY PLACES: the 3D sets an ordinary card, a fight in the street, a year's
	vignette or a cutscene happens on (client/UI/Stage.luau builds them from these recipes; the
	recipe format is in its header). Each one `replaces` the stock sets that were made for the City
	pack, so a BitLeveling session never builds one of those: a card whose art says "alley" or
	"office", a vignette on the roof, a fight dealt among the street fights, all land here.

		hunter_street     a Seoul shop street at dusk: signs, a convenience store, poles and wires
		hunter_market     a covered night market: stalls under awnings, paper lanterns, charm stall
		hunter_alley      the lane behind the villas: red brick, gas meters, AC units, a water tank
		hunter_room       an apartment's living room: the sofa, the low table, the city in the window
		hunter_office     a guild's office after hours: desks, screens, a mana-crystal case, a banner
		hunter_training   a Hunter training hall: mats, dummies, the mana-measuring pillar, rank board
		hunter_rooftop    a rooftop room's roof at night: green water tank, laundry, a Gate far off
		hunter_riverside  the riverside park at dusk: the promenade, the river, a lit bridge
		hunter_subway     a subway platform: screen doors, the line's colour, a train standing in
		hunter_site       a site cordoned off near a Gate: scaffolding, a crane, floodlights
		hunter_plaza      the Association's plaza: white stone, a fountain, flags, a big screen
		hunter_school     a school's front yard: the cream building, the clock, the gate, a hoop

	Original places (no real brands or logos); the Gates and mana crystals are the world's own.
	tests/no_old_models_check makes sure every stock set is replaced here.
]]

local WALL = { 70, 72, 84 }

return {
	{
		id = "hunter_street",
		time = "dusk",
		ground = { color = { 44, 44, 50 }, material = "concrete", size = { 96, 34 } },
		skyline = { z = -42, rows = 2, color = { 30, 34, 52 }, lit = 0.5 },
		parts = {
			-- the pavement, the kerb and the road's yellow centre lines
			{ "box", 0, 0.12, -8, 96, 0.25, 5, { 96, 96, 104 }, "concrete" },
			{ "box", 0, 0.16, -5.4, 96, 0.3, 0.3, { 150, 150, 156 }, "concrete" },
			{ "box", 0, 0.02, 3.2, 96, 0.04, 0.18, { 230, 190, 60 }, "plastic" },
			{ "box", 0, 0.02, 3.6, 96, 0.04, 0.18, { 230, 190, 60 }, "plastic" },
			-- the shops, four storeys of them
			{ "row", "building", from = -45, to = 45, step = 9, z = -10.6, jitter = 0.4, color = WALL, h = 16, depth = 8, lit = 0.5 },
			-- shop signs over the doors and blade signs up the fronts
			{ "box", -36, 4.2, -10.4, 6, 1.2, 0.2, { 255, 120, 170 }, "neon" },
			{ "box", -27, 4.4, -10.4, 6.5, 1.2, 0.2, { 110, 190, 255 }, "neon" },
			{ "box", -18, 4.2, -10.4, 5, 1.2, 0.2, { 255, 200, 90 }, "neon" },
			{ "box", 15, 4.2, -10.4, 6, 1.2, 0.2, { 255, 150, 90 }, "neon" },
			{ "box", 24, 4.4, -10.4, 6, 1.2, 0.2, { 140, 255, 170 }, "neon" },
			{ "box", 33, 4.2, -10.4, 5.5, 1.2, 0.2, { 190, 140, 255 }, "neon" },
			{ "box", -31.5, 9, -9.9, 0.4, 6, 1.4, { 255, 90, 110 }, "neon" },
			{ "box", 28.5, 9.5, -9.9, 0.4, 7, 1.4, { 90, 200, 255 }, "neon" },
			{ "box", -13.5, 8, -9.9, 0.4, 5, 1.4, { 255, 220, 120 }, "neon" },
			-- awnings
			{ "box", -36, 3.3, -9.7, 7, 0.25, 1.6, { 170, 60, 70 }, "fabric" },
			{ "box", -18, 3.3, -9.7, 7, 0.25, 1.6, { 60, 110, 150 }, "fabric" },
			{ "box", 24, 3.3, -9.7, 7, 0.25, 1.6, { 70, 130, 90 }, "fabric" },
			-- a convenience store: its whole front lit, a band of colour over it
			{ "box", 4, 1.7, -10.45, 9, 3.2, 0.1, { 236, 244, 250 }, "neon", 0.45 },
			{ "box", 4, 3.7, -10.4, 9.4, 0.7, 0.2, { 60, 170, 120 }, "neon" },
			{ "box", 1.2, 0.5, -9.4, 1.2, 0.8, 0.8, { 230, 230, 230 }, "plastic" },
			{ "box", 6.8, 0.5, -9.4, 1.2, 0.8, 0.8, { 230, 230, 230 }, "plastic" },
			-- vending machines, a bin, crates of bottles by a door
			{ "box", -9.5, 1.1, -9.6, 1.3, 2.2, 1, { 200, 56, 60 }, "plastic" },
			{ "box", -9.5, 1.3, -9.08, 1.0, 1.4, 0.05, { 255, 230, 220 }, "neon", 0.3 },
			{ "box", -8, 1.1, -9.6, 1.3, 2.2, 1, { 60, 110, 190 }, "plastic" },
			{ "box", -8, 1.3, -9.08, 1.0, 1.4, 0.05, { 220, 240, 255 }, "neon", 0.3 },
			{ "box", 11, 0.5, -9.4, 1, 1, 1, { 50, 90, 60 }, "plastic" },
			-- utility poles and their wires, the lamps
			{ "box", -22, 6, -6.2, 0.5, 12, 0.5, { 120, 116, 110 }, "concrete" },
			{ "box", 0, 6, -6.2, 0.5, 12, 0.5, { 120, 116, 110 }, "concrete" },
			{ "box", 22, 6, -6.2, 0.5, 12, 0.5, { 120, 116, 110 }, "concrete" },
			{ "box", 0, 11.2, -6.2, 66, 0.08, 0.08, { 24, 24, 28 }, "plastic" },
			{ "box", 0, 10.6, -6.4, 66, 0.08, 0.08, { 24, 24, 28 }, "plastic" },
			{ "box", 0, 11.6, -6.0, 66, 0.08, 0.08, { 24, 24, 28 }, "plastic" },
			{ "row", "lamp", from = -33, to = 33, step = 22, z = -6.6, color = { 255, 214, 160 } },
			-- a bus shelter
			{ "box", 16, 2.6, -7.2, 5, 0.2, 1.8, { 60, 64, 72 }, "metal" },
			{ "box", 16, 1.3, -7.95, 5, 2.4, 0.1, { 150, 190, 220 }, "glass", 0.5 },
			{ "box", 16, 1.4, -7.9, 1.8, 1.6, 0.06, { 120, 200, 255 }, "neon", 0.4 },
			-- a delivery scooter at the kerb
			{ "box", -4, 0.8, -6.2, 1.8, 0.6, 0.7, { 200, 60, 50 }, "plastic" },
			{ "box", -4.6, 1.3, -6.2, 0.9, 0.6, 0.9, { 230, 230, 224 }, "plastic" },
			{ "ball", -4.8, 0.35, -6.2, 0.7, { 24, 24, 26 }, "plastic" },
			{ "ball", -3.2, 0.35, -6.2, 0.7, { 24, 24, 26 }, "plastic" },
			-- a Gate far over the roofs
			{ "ball", 22, 30, -70, 10, { 70, 140, 255 }, "neon", 0.35 },
			{ "ball", 22, 30, -70.3, 6, { 10, 20, 60 }, "neon", 0.1 },
			{ "ball", 22, 30, -70, 16, { 90, 160, 255 }, "neon", 0.88 },
			{ "glow", -24, -4, 6, { 255, 210, 150 } },
			{ "glow", 4, -6, 9, { 230, 240, 255 } },
		},
		fights = "street",
		replaces = { "street", "parking" },
	},
	{
		id = "hunter_market",
		time = "night",
		ground = { color = { 62, 58, 56 }, material = "concrete", size = { 72, 30 } },
		skyline = { z = -40, rows = 1, color = { 26, 28, 46 }, lit = 0.45 },
		parts = {
			-- the shop fronts behind the stalls, and the market's long see-through roof on its trusses
			{ "row", "building", from = -36, to = 36, step = 9, z = -14, jitter = 0.3, color = { 88, 76, 72 }, h = 12, depth = 6, lit = 0.55 },
			{ "box", 0, 9.2, -7, 72, 0.25, 11, { 160, 178, 196 }, "glass", 0.62 },
			{ "row", "pillar", from = -33, to = 33, step = 22, z = -11.8, height = 9, color = { 92, 96, 108 } },
			{ "box", -33, 9, -7, 0.3, 0.4, 11, { 92, 96, 108 }, "metal" },
			{ "box", -11, 9, -7, 0.3, 0.4, 11, { 92, 96, 108 }, "metal" },
			{ "box", 11, 9, -7, 0.3, 0.4, 11, { 92, 96, 108 }, "metal" },
			{ "box", 33, 9, -7, 0.3, 0.4, 11, { 92, 96, 108 }, "metal" },
			-- the stalls: counters, striped awnings, a bulb under each, a sign board over each
			{ "box", -16, 0.6, -9.2, 6, 1.2, 2, { 150, 110, 70 }, "wood" },
			{ "box", -16, 3.2, -8.8, 6.6, 0.2, 2.6, { 200, 70, 60 }, "fabric" },
			{ "box", -16, 4.4, -10.1, 5, 1, 0.15, { 255, 200, 120 }, "neon", 0.2 },
			{ "box", -6.5, 0.6, -9.2, 6, 1.2, 2, { 210, 210, 206 }, "plastic" },
			{ "box", -6.5, 3.2, -8.8, 6.6, 0.2, 2.6, { 60, 120, 190 }, "fabric" },
			{ "box", -6.5, 4.4, -10.1, 5, 1, 0.15, { 140, 210, 255 }, "neon", 0.2 },
			{ "box", 6.5, 0.6, -9.2, 6, 1.2, 2, { 150, 110, 70 }, "wood" },
			{ "box", 6.5, 3.2, -8.8, 6.6, 0.2, 2.6, { 230, 170, 50 }, "fabric" },
			{ "box", 6.5, 4.4, -10.1, 5, 1, 0.15, { 255, 150, 110 }, "neon", 0.2 },
			{ "box", 16, 0.6, -9.2, 6, 1.2, 2, { 70, 80, 110 }, "metal" },
			{ "box", 16, 3.2, -8.8, 6.6, 0.2, 2.6, { 70, 70, 140 }, "fabric" },
			{ "box", 16, 4.4, -10.1, 5, 1, 0.15, { 120, 190, 255 }, "neon", 0.2 },
			{ "ball", -16, 2.8, -8.6, 0.5, { 255, 220, 160 }, "neon" },
			{ "ball", -6.5, 2.8, -8.6, 0.5, { 255, 236, 200 }, "neon" },
			{ "ball", 6.5, 2.8, -8.6, 0.5, { 255, 220, 160 }, "neon" },
			{ "ball", 16, 2.8, -8.6, 0.5, { 200, 230, 255 }, "neon" },
			-- what they sell: rice cakes in red sauce, fish cakes on skewers, fruit, and at the last
			-- one little mana-crystal charms for new Hunters, glowing blue
			{ "box", -17.2, 1.35, -9, 2.2, 0.3, 1.2, { 200, 50, 40 }, "plastic" },
			{ "box", -14.6, 1.5, -9, 1.6, 0.6, 1.2, { 190, 150, 100 }, "plastic" },
			{ "ball", -8.1, 1.45, -9, 0.7, { 240, 140, 40 }, "plastic" },
			{ "ball", -7.3, 1.45, -9.2, 0.7, { 250, 160, 50 }, "plastic" },
			{ "ball", -6.5, 1.45, -9, 0.7, { 120, 180, 60 }, "plastic" },
			{ "ball", -5.7, 1.45, -9.2, 0.7, { 220, 50, 60 }, "plastic" },
			{ "ball", -4.9, 1.45, -9, 0.7, { 240, 210, 70 }, "plastic" },
			{ "box", 6.5, 1.4, -9, 4.4, 0.4, 1.2, { 230, 220, 196 }, "fabric" },
			{ "box", 15, 1.5, -9, 0.5, 0.7, 0.5, { 120, 200, 255 }, "neon", 0.1 },
			{ "box", 16, 1.5, -9, 0.5, 0.9, 0.5, { 160, 220, 255 }, "neon", 0.1 },
			{ "box", 17, 1.5, -9, 0.5, 0.6, 0.5, { 90, 170, 255 }, "neon", 0.1 },
			{ "glow", 16, -7, 6, { 110, 190, 255 } },
			-- stools by the food stall, paper lanterns hung down the lane
			{ "cyl", -19, 0.45, -6.6, 0.9, 0.9, { 210, 60, 60 }, "plastic" },
			{ "cyl", -17, 0.45, -6.4, 0.9, 0.9, { 60, 110, 200 }, "plastic" },
			{ "cyl", -13.4, 0.45, -6.6, 0.9, 0.9, { 210, 60, 60 }, "plastic" },
			{ "ball", -27, 7.2, -5.5, 1.2, { 255, 120, 90 }, "neon", 0.15 },
			{ "ball", -16.5, 7.4, -5.5, 1.2, { 255, 190, 110 }, "neon", 0.15 },
			{ "ball", -6, 7.2, -5.5, 1.2, { 255, 120, 90 }, "neon", 0.15 },
			{ "ball", 4.5, 7.4, -5.5, 1.2, { 255, 190, 110 }, "neon", 0.15 },
			{ "ball", 15, 7.2, -5.5, 1.2, { 255, 120, 90 }, "neon", 0.15 },
			{ "ball", 25.5, 7.4, -5.5, 1.2, { 255, 190, 110 }, "neon", 0.15 },
			{ "box", 0, 8.1, -5.5, 60, 0.06, 0.06, { 24, 24, 28 }, "plastic" },
			-- crates and baskets stacked at the stall ends
			{ "box", -11.1, 0.4, -8.4, 1.2, 0.8, 1, { 120, 90, 60 }, "wood" },
			{ "box", -11.1, 1.2, -8.4, 1, 0.7, 0.9, { 130, 100, 66 }, "wood" },
			{ "box", 11.1, 0.4, -8.4, 1.2, 0.8, 1, { 120, 90, 60 }, "wood" },
			{ "cyl", 0, 0.4, -8.6, 1.2, 0.8, { 170, 140, 90 }, "fabric" },
			{ "glow", -16, -6, 7, { 255, 200, 140 } },
			{ "glow", 0, -4, 9, { 255, 190, 130 } },
			{ "glow", 6.5, -6, 7, { 255, 200, 140 } },
		},
		fights = "street",
		replaces = { "market", "noodle", "arcade" },
	},
	{
		id = "hunter_alley",
		time = "night",
		ground = { color = { 46, 46, 50 }, material = "concrete", size = { 60, 26 } },
		skyline = { z = -36, rows = 1, color = { 22, 24, 38 }, lit = 0.4 },
		parts = {
			-- the villas' red-brick backs, close behind
			{ "box", 0, 6.5, -5.5, 60, 13, 1, { 128, 84, 70 }, "brick" },
			{ "box", 0, 13.1, -5.5, 60, 0.4, 1.4, { 90, 90, 94 }, "concrete" },
			-- windows behind grilles, a few lit
			{ "box", -15, 4, -4.95, 2.6, 2, 0.1, { 255, 214, 150 }, "neon", 0.25 },
			{ "box", -6, 8.5, -4.95, 2.6, 2, 0.1, { 40, 50, 70 }, "glass" },
			{ "box", 4, 4, -4.95, 2.6, 2, 0.1, { 40, 50, 70 }, "glass" },
			{ "box", 13, 8.5, -4.95, 2.6, 2, 0.1, { 200, 230, 255 }, "neon", 0.3 },
			{ "box", 22, 4, -4.95, 2.6, 2, 0.1, { 255, 214, 150 }, "neon", 0.3 },
			{ "box", -15, 4, -4.85, 2.8, 0.12, 0.1, { 60, 60, 64 }, "metal" },
			{ "box", 4, 4, -4.85, 2.8, 0.12, 0.1, { 60, 60, 64 }, "metal" },
			{ "box", 22, 4, -4.85, 2.8, 0.12, 0.1, { 60, 60, 64 }, "metal" },
			-- gas meters and pipes, AC units hung on the wall
			{ "box", -10, 2.2, -4.7, 1, 1.2, 0.6, { 190, 190, 180 }, "metal" },
			{ "box", -8.6, 2.2, -4.7, 1, 1.2, 0.6, { 190, 190, 180 }, "metal" },
			{ "box", -9.3, 6.5, -4.85, 0.25, 9, 0.25, { 210, 190, 70 }, "metal" },
			{ "box", -1, 7, -4.8, 0.3, 12, 0.3, { 120, 124, 130 }, "metal" },
			{ "box", 8, 6, -4.5, 1.8, 1.3, 0.9, { 200, 200, 196 }, "plastic" },
			{ "box", 17, 10, -4.5, 1.8, 1.3, 0.9, { 200, 200, 196 }, "plastic" },
			{ "box", -19, 10, -4.5, 1.8, 1.3, 0.9, { 200, 200, 196 }, "plastic" },
			-- a green water tank on the roof, a wall lamp, a mana lamp the ward put up
			{ "cyl", -4, 15, -6.5, 3.2, 3.4, { 60, 140, 96 }, "plastic" },
			{ "box", 1.5, 6.2, -4.7, 0.8, 0.5, 0.5, { 255, 200, 130 }, "neon" },
			{ "glow", 1.5, -2.5, 5, { 255, 200, 130 } },
			{ "box", 15, 1.6, -4.6, 0.4, 3.2, 0.4, { 60, 64, 72 }, "metal" },
			{ "box", 15, 3.4, -4.5, 0.7, 0.7, 0.7, { 120, 200, 255 }, "neon" },
			{ "glow", 15, -2.8, 5, { 120, 200, 255 } },
			-- what's left out: bags, a plastic chair, a scooter under a cover
			{ "ball", -13, 0.5, -4.4, 1.1, { 26, 26, 30 }, "plastic" },
			{ "ball", -12.2, 0.45, -4.1, 0.9, { 30, 30, 34 }, "plastic" },
			{ "box", 9.5, 0.45, -3.8, 0.9, 0.9, 0.9, { 60, 150, 90 }, "plastic" },
			{ "box", -20, 0.9, -3.8, 2.2, 1.3, 0.9, { 70, 90, 120 }, "fabric" },
			{ "cyl", 3, 0.02, -1.4, 3, 0.02, { 80, 100, 140 }, "glass", 0.5 },
		},
		fights = "street",
		replaces = { "alley" },
	},
	{
		id = "hunter_room",
		time = "inside",
		inside = true,
		ground = { color = { 160, 118, 82 }, material = "wood", size = { 40, 20 } },
		parts = {
			{ "box", 0, 6, -4.6, 40, 12, 0.6, { 220, 212, 198 }, "plastic" },
			{ "box", 0, 0.3, -4.25, 40, 0.6, 0.1, { 170, 150, 130 }, "wood" },
			-- the big window, and the city in it
			{ "box", -5, 5.4, -4.25, 8, 4.4, 0.1, { 26, 40, 80 }, "neon", 0.2 },
			{ "box", -5, 5.4, -4.15, 8.4, 0.25, 0.15, { 236, 236, 232 }, "plastic" },
			{ "box", -5, 5.4, -4.15, 0.25, 4.6, 0.15, { 236, 236, 232 }, "plastic" },
			{ "box", -5, 7.6, -4.15, 8.4, 0.25, 0.15, { 236, 236, 232 }, "plastic" },
			{ "box", -5, 3.2, -4.15, 8.4, 0.25, 0.15, { 236, 236, 232 }, "plastic" },
			{ "box", -7.6, 4.4, -4.18, 0.5, 2, 0.04, { 255, 214, 150 }, "neon", 0.2 },
			{ "box", -6.8, 4.1, -4.18, 0.5, 1.4, 0.04, { 200, 230, 255 }, "neon", 0.2 },
			{ "box", -3.2, 4.6, -4.18, 0.6, 2.4, 0.04, { 255, 220, 160 }, "neon", 0.3 },
			{ "ball", -2.2, 7, -4.18, 0.9, { 110, 170, 255 }, "neon", 0.2 },
			-- the sofa, the low table, a cushion on the floor
			{ "box", 7, 0.8, -3, 5.4, 1.1, 2, { 96, 106, 128 }, "fabric" },
			{ "box", 7, 1.9, -3.85, 5.4, 1.4, 0.5, { 86, 96, 118 }, "fabric" },
			{ "box", 4.5, 1.3, -3, 0.5, 1.2, 2, { 86, 96, 118 }, "fabric" },
			{ "box", 9.5, 1.3, -3, 0.5, 1.2, 2, { 86, 96, 118 }, "fabric" },
			{ "box", 1.5, 0.5, -1.6, 3.2, 0.2, 1.6, { 130, 92, 60 }, "wood" },
			{ "box", 1.5, 0.25, -1.6, 2.8, 0.3, 1.2, { 110, 78, 52 }, "wood" },
			{ "box", 0.8, 0.7, -1.6, 0.5, 0.3, 0.4, { 236, 236, 230 }, "plastic" },
			-- the television and its stand, the news on
			{ "box", -13, 0.6, -3.9, 5, 1.2, 1.2, { 70, 56, 46 }, "wood" },
			{ "box", -13, 2.8, -4.15, 4.6, 2.6, 0.2, { 18, 20, 28 }, "plastic" },
			{ "box", -13, 2.8, -4.03, 4.2, 2.2, 0.05, { 80, 140, 220 }, "neon", 0.35 },
			-- shelves of books, a floor lamp, a plant
			{ "box", 14, 3, -4.1, 3.6, 6, 0.9, { 150, 112, 80 }, "wood" },
			{ "box", 13.4, 2, -3.7, 2.6, 0.8, 0.3, { 200, 80, 70 }, "plastic" },
			{ "box", 14.4, 3.6, -3.7, 2.4, 0.8, 0.3, { 70, 110, 170 }, "plastic" },
			{ "box", 13.8, 5.2, -3.7, 2.8, 0.8, 0.3, { 220, 190, 90 }, "plastic" },
			{ "cyl", -17, 2.5, -3.6, 0.3, 5, { 50, 50, 54 }, "metal" },
			{ "ball", -17, 5.2, -3.6, 1.2, { 255, 220, 160 }, "neon" },
			{ "cyl", 11.5, 0.6, -3.6, 1.2, 1.2, { 200, 200, 196 }, "plastic" },
			{ "ball", 11.5, 1.9, -3.6, 1.8, { 70, 130, 80 }, "grass" },
			{ "glow", 1, -1, 9, { 255, 226, 180 } },
		},
		replaces = { "room", "stairs" },
	},
	{
		id = "hunter_office",
		time = "inside",
		inside = true,
		ground = { color = { 58, 62, 74 }, material = "fabric", size = { 50, 20 } },
		parts = {
			{ "box", 0, 6, -5, 50, 12, 0.6, { 74, 82, 98 }, "plastic" },
			-- the window band on the city at night
			{ "box", 0, 7.2, -4.65, 44, 4, 0.1, { 24, 36, 70 }, "neon", 0.2 },
			{ "row", "pillar", from = -22, to = 22, step = 11, z = -4.4, height = 12, color = { 200, 204, 212 } },
			-- desks, each with its screen lit
			{ "box", -11, 1.2, -2.6, 5, 0.2, 2, { 210, 210, 214 }, "plastic" },
			{ "box", -11, 0.6, -2.6, 4.6, 1.1, 0.2, { 150, 150, 156 }, "metal" },
			{ "box", -11, 2.3, -3.3, 2.2, 1.4, 0.15, { 20, 22, 30 }, "plastic" },
			{ "box", -11, 2.3, -3.2, 2, 1.2, 0.05, { 90, 170, 255 }, "neon", 0.3 },
			{ "box", 11, 1.2, -2.6, 5, 0.2, 2, { 210, 210, 214 }, "plastic" },
			{ "box", 11, 0.6, -2.6, 4.6, 1.1, 0.2, { 150, 150, 156 }, "metal" },
			{ "box", 11, 2.3, -3.3, 2.2, 1.4, 0.15, { 20, 22, 30 }, "plastic" },
			{ "box", 11, 2.3, -3.2, 2, 1.2, 0.05, { 140, 220, 255 }, "neon", 0.3 },
			{ "box", -11, 0.9, -0.9, 1.2, 1.6, 1.2, { 40, 42, 50 }, "fabric" },
			{ "box", 11, 0.9, -0.9, 1.2, 1.6, 1.2, { 40, 42, 50 }, "fabric" },
			-- a glass case with a mana crystal in it, lit from inside
			{ "box", 0, 1.2, -3.6, 2.4, 2.4, 1.6, { 60, 64, 76 }, "metal" },
			{ "box", 0, 3.4, -3.6, 2.2, 2, 1.4, { 170, 210, 240 }, "glass", 0.6 },
			{ "box", 0, 3.3, -3.6, 0.6, 1.4, 0.6, { 90, 170, 255 }, "neon" },
			{ "glow", 0, -2.5, 6, { 120, 190, 255 } },
			-- the guild's banner and the raid board
			{ "box", -19, 6.5, -4.6, 3.4, 7, 0.15, { 30, 40, 80 }, "fabric" },
			{ "box", -19, 7.5, -4.5, 1.6, 1.6, 0.1, { 230, 190, 90 }, "neon" },
			{ "box", 18.5, 5.5, -4.6, 6, 3.6, 0.15, { 236, 232, 222 }, "plastic" },
			{ "box", 17, 6.2, -4.5, 1.4, 1, 0.05, { 255, 120, 110 }, "plastic" },
			{ "box", 19.5, 5, -4.5, 1.8, 1.1, 0.05, { 120, 200, 255 }, "plastic" },
			{ "box", 20, 6.4, -4.5, 1.2, 0.9, 0.05, { 255, 220, 120 }, "plastic" },
			-- ceiling light strips
			{ "box", -8, 11.4, -2, 10, 0.2, 0.6, { 236, 244, 255 }, "neon" },
			{ "box", 8, 11.4, -2, 10, 0.2, 0.6, { 236, 244, 255 }, "neon" },
		},
		replaces = { "office", "library", "hall" },
	},
	{
		id = "hunter_training",
		time = "inside",
		inside = true,
		ground = { color = { 70, 74, 84 }, material = "concrete", size = { 50, 20 } },
		parts = {
			{ "box", -3.3, 0.04, 0.4, 3.2, 0.08, 4.4, { 46, 70, 110 }, "fabric" },
			{ "box", 0, 0.04, 0.4, 3.2, 0.08, 4.4, { 56, 82, 124 }, "fabric" },
			{ "box", 3.3, 0.04, 0.4, 3.2, 0.08, 4.4, { 46, 70, 110 }, "fabric" },
			{ "box", 0, 7, -5, 50, 14, 0.6, { 88, 92, 102 }, "concrete" },
			{ "box", -12, 10.5, -4.65, 6, 2.6, 0.1, { 150, 190, 240 }, "neon", 0.4 },
			{ "box", 0, 10.5, -4.65, 6, 2.6, 0.1, { 150, 190, 240 }, "neon", 0.4 },
			{ "box", 12, 10.5, -4.65, 6, 2.6, 0.1, { 150, 190, 240 }, "neon", 0.4 },
			-- the mana-measuring pillar: lay a hand on it and the crystal answers
			{ "cyl", 9, 1.6, -3, 1.8, 3.2, { 40, 44, 56 }, "metal" },
			{ "cyl", 9, 3.3, -3, 2.2, 0.3, { 200, 200, 210 }, "metal" },
			{ "ball", 9, 4.2, -3, 1.5, { 90, 170, 255 }, "neon" },
			{ "glow", 9, -3, 6, { 120, 190, 255 } },
			-- the rank board: E to S, each in its colour
			{ "box", -1, 6.4, -4.6, 8.4, 2, 0.15, { 30, 32, 40 }, "plastic" },
			{ "box", -4.2, 6.4, -4.5, 1, 1.2, 0.05, { 150, 150, 160 }, "neon" },
			{ "box", -2.95, 6.4, -4.5, 1, 1.2, 0.05, { 90, 200, 120 }, "neon" },
			{ "box", -1.7, 6.4, -4.5, 1, 1.2, 0.05, { 110, 170, 255 }, "neon" },
			{ "box", -0.45, 6.4, -4.5, 1, 1.2, 0.05, { 190, 120, 255 }, "neon" },
			{ "box", 0.8, 6.4, -4.5, 1, 1.2, 0.05, { 255, 170, 70 }, "neon" },
			{ "box", 2.05, 6.4, -4.5, 1, 1.2, 0.05, { 255, 90, 90 }, "neon" },
			-- training dummies and a rack of practice weapons
			{ "cyl", -10, 1.6, -3, 1.2, 3.2, { 150, 120, 84 }, "wood" },
			{ "ball", -10, 3.7, -3, 1, { 170, 140, 100 }, "fabric" },
			{ "box", -10, 2.4, -3, 2.4, 0.3, 0.3, { 130, 100, 70 }, "wood" },
			{ "cyl", -14, 1.6, -3.4, 1.2, 3.2, { 150, 120, 84 }, "wood" },
			{ "ball", -14, 3.7, -3.4, 1, { 170, 140, 100 }, "fabric" },
			{ "box", 15, 2.4, -4.3, 5, 0.25, 0.6, { 110, 84, 60 }, "wood" },
			{ "box", 13.6, 2.2, -4.1, 0.2, 4, 0.2, { 190, 194, 204 }, "metal" },
			{ "box", 14.6, 2.0, -4.1, 0.2, 3.6, 0.2, { 190, 194, 204 }, "metal" },
			{ "box", 15.6, 2.3, -4.1, 0.2, 4.2, 0.2, { 140, 104, 70 }, "wood" },
			{ "box", 16.6, 1.8, -4.1, 0.2, 3.2, 0.2, { 190, 194, 204 }, "metal" },
		},
		replaces = { "gym" },
	},
	{
		id = "hunter_rooftop",
		time = "night",
		ground = { color = { 70, 72, 78 }, material = "concrete", size = { 60, 24 } },
		skyline = { z = -34, rows = 2, color = { 22, 26, 42 }, lit = 0.55 },
		parts = {
			{ "box", 0, 0.6, -6, 60, 1.2, 0.6, { 96, 96, 102 }, "concrete" },
			-- the rooftop room: its door, its lit window
			{ "box", -12, 2.8, -2.5, 7, 5.6, 5, { 200, 196, 184 }, "concrete" },
			{ "box", -12, 5.75, -2.5, 7.6, 0.3, 5.6, { 70, 96, 130 }, "metal" },
			{ "box", -10, 2.2, 0.02, 1.6, 4, 0.1, { 120, 130, 140 }, "metal" },
			{ "box", -13.8, 3.2, 0.02, 2, 1.4, 0.1, { 255, 214, 150 }, "neon", 0.2 },
			-- the green water tank, the satellite dish, the antenna and its light
			{ "cyl", 11, 2.2, -3, 3.4, 4.4, { 60, 140, 96 }, "plastic" },
			{ "cyl", 11, 4.5, -3, 3.6, 0.3, { 50, 120, 82 }, "plastic" },
			{ "ball", 6.5, 1.6, -4.6, 1.8, { 220, 220, 220 }, "plastic" },
			{ "box", 15.5, 4, -4.5, 0.2, 8, 0.2, { 80, 80, 86 }, "metal" },
			{ "ball", 15.5, 8.1, -4.5, 0.35, { 255, 60, 60 }, "neon" },
			-- laundry on a line
			{ "box", -2, 3.2, -4.4, 9, 0.05, 0.05, { 40, 40, 44 }, "plastic" },
			{ "box", -5, 2.5, -4.4, 1.2, 1.4, 0.05, { 236, 236, 230 }, "fabric" },
			{ "box", -3, 2.6, -4.4, 1, 1.2, 0.05, { 120, 170, 230 }, "fabric" },
			{ "box", -0.8, 2.4, -4.4, 1.4, 1.6, 0.05, { 230, 160, 170 }, "fabric" },
			{ "box", 1.4, 2.7, -4.4, 0.9, 1, 0.05, { 236, 236, 230 }, "fabric" },
			-- pots of peppers along the wall
			{ "cyl", 3.5, 1.6, -5.4, 0.9, 0.8, { 120, 70, 50 }, "plastic" },
			{ "ball", 3.5, 2.3, -5.4, 0.9, { 70, 130, 70 }, "grass" },
			{ "cyl", 5, 1.6, -5.4, 0.9, 0.8, { 120, 70, 50 }, "plastic" },
			{ "ball", 5, 2.3, -5.4, 0.9, { 70, 130, 70 }, "grass" },
			-- a Gate far over the city, and the moon
			{ "ball", -24, 24, -90, 12, { 70, 140, 255 }, "neon", 0.35 },
			{ "ball", -24, 24, -90.3, 7, { 10, 20, 60 }, "neon", 0.1 },
			{ "ball", -24, 24, -90, 20, { 90, 160, 255 }, "neon", 0.88 },
			{ "ball", 34, 28, -100, 6, { 236, 232, 214 }, "neon" },
		},
		fights = "street",
		replaces = { "rooftop", "greenhouse" },
	},
	{
		id = "hunter_riverside",
		time = "dusk",
		ground = { color = { 80, 118, 76 }, material = "grass", size = { 80, 14 } },
		parts = {
			-- the promenade, its railing, the river
			{ "box", 0, 0.1, -9, 80, 0.3, 4, { 150, 146, 140 }, "concrete" },
			{ "box", 0, 1.1, -10.9, 80, 0.12, 0.12, { 200, 200, 206 }, "metal" },
			{ "row", "pillar", from = -36, to = 36, step = 6, z = -10.9, height = 1.1, color = { 200, 200, 206 } },
			{ "box", 0, -0.8, -50, 220, 1, 76, { 40, 80, 112 }, "glass", 0.1 },
			-- the bridge across it, lit, on its piers
			{ "box", 0, 7, -62, 220, 1.4, 4, { 90, 92, 100 }, "concrete" },
			{ "row", "pillar", from = -90, to = 90, step = 30, z = -62, height = 7, color = { 110, 112, 120 } },
			{ "box", 0, 8.1, -60.2, 220, 0.25, 0.25, { 255, 210, 140 }, "neon" },
			{ "box", 0, 8.1, -63.8, 220, 0.25, 0.25, { 120, 190, 255 }, "neon" },
			-- the far bank's towers
			{ "row", "building", from = -98, to = 98, step = 14, z = -96, jitter = 2, w = 7, color = { 40, 44, 64 }, h = 36, depth = 8, lit = 0.45 },
			-- trees, benches, a table and its umbrella, a bike
			{ "row", "tree", from = -32, to = 32, step = 16, z = -5.5, jitter = 2, color = { 64, 110, 66 } },
			{ "box", -12, 0.7, -8.2, 3, 0.25, 0.9, { 120, 90, 60 }, "wood" },
			{ "box", 12, 0.7, -8.2, 3, 0.25, 0.9, { 120, 90, 60 }, "wood" },
			{ "cyl", 20, 0.9, -7.4, 1.6, 0.15, { 230, 230, 226 }, "plastic" },
			{ "cyl", 20, 0.45, -7.4, 0.2, 0.9, { 200, 200, 200 }, "metal" },
			{ "cyl", 20, 1.8, -7.4, 0.12, 1.8, { 200, 200, 200 }, "metal" },
			{ "cyl", 20, 2.8, -7.4, 3.4, 0.2, { 70, 140, 120 }, "fabric" },
			{ "ball", -20, 0.4, -8.2, 0.8, { 30, 30, 34 }, "plastic" },
			{ "ball", -18.6, 0.4, -8.2, 0.8, { 30, 30, 34 }, "plastic" },
			{ "box", -19.3, 0.8, -8.2, 1.6, 0.15, 0.15, { 60, 120, 200 }, "metal" },
			{ "row", "lamp", from = -30, to = 30, step = 20, z = -10.2, color = { 255, 214, 160 } },
		},
		fights = "street",
		replaces = { "lake", "docks", "bridge" },
	},
	{
		id = "hunter_subway",
		time = "night",
		inside = true,
		ground = { color = { 176, 176, 170 }, material = "plastic", size = { 60, 18 } },
		parts = {
			-- the yellow edge, the screen doors, the line's colour over them
			{ "box", 0, 0.03, -3.3, 60, 0.06, 0.6, { 236, 196, 60 }, "plastic" },
			{ "box", 0, 2.6, -4.4, 60, 5.2, 0.15, { 150, 190, 210 }, "glass", 0.55 },
			{ "row", "pillar", from = -28, to = 28, step = 4, z = -4.4, height = 5.4, color = { 190, 194, 200 } },
			{ "box", 0, 5.6, -4.35, 60, 0.6, 0.3, { 60, 170, 90 }, "neon" },
			{ "box", 0, 6.4, -4.4, 60, 1, 0.4, { 200, 200, 204 }, "metal" },
			-- the train standing in, its windows lit
			{ "box", 0, 2.6, -7.2, 62, 4.6, 3.6, { 196, 200, 206 }, "metal" },
			{ "box", 0, 3.2, -5.38, 62, 1.4, 0.05, { 236, 240, 232 }, "neon", 0.25 },
			{ "box", 0, 1.2, -5.38, 62, 0.3, 0.05, { 60, 170, 90 }, "plastic" },
			-- the ceiling, its lights, the signs
			{ "box", 0, 9, -1, 60, 0.4, 14, { 120, 124, 130 }, "concrete" },
			{ "box", -10, 8.7, -1.5, 10, 0.15, 0.6, { 236, 244, 255 }, "neon" },
			{ "box", 10, 8.7, -1.5, 10, 0.15, 0.6, { 236, 244, 255 }, "neon" },
			{ "box", -16, 7.6, -2.5, 6, 1, 0.2, { 24, 40, 80 }, "plastic" },
			{ "box", -16, 7.6, -2.38, 5, 0.6, 0.05, { 236, 244, 255 }, "neon", 0.3 },
			{ "box", 16, 7.6, -2.5, 6, 1, 0.2, { 24, 40, 80 }, "plastic" },
			{ "box", 16, 7.6, -2.38, 5, 0.6, 0.05, { 236, 244, 255 }, "neon", 0.3 },
			-- tiled columns and benches
			{ "box", -22, 4.5, -2, 1.6, 9, 1.6, { 220, 216, 206 }, "plastic" },
			{ "box", 22, 4.5, -2, 1.6, 9, 1.6, { 220, 216, 206 }, "plastic" },
			{ "box", -13, 0.6, -1.6, 4, 0.3, 1, { 90, 140, 200 }, "plastic" },
			{ "box", 13, 0.6, -1.6, 4, 0.3, 1, { 90, 140, 200 }, "plastic" },
		},
		fights = "street",
		replaces = { "subway", "trainyard", "underpass", "sewer" },
	},
	{
		id = "hunter_site",
		time = "night",
		ground = { color = { 92, 84, 74 }, material = "concrete", size = { 70, 30 } },
		skyline = { z = -46, rows = 1, color = { 24, 28, 44 }, lit = 0.4 },
		parts = {
			-- scaffolding up an unfinished block
			{ "box", 0, 9, -14, 30, 18, 6, { 120, 116, 110 }, "concrete" },
			{ "row", "pillar", from = -15, to = 15, step = 5, z = -10.8, height = 18, color = { 90, 96, 110 } },
			{ "box", 0, 6, -10.8, 31, 0.25, 0.25, { 90, 96, 110 }, "metal" },
			{ "box", 0, 12, -10.8, 31, 0.25, 0.25, { 90, 96, 110 }, "metal" },
			{ "box", 0, 18, -10.8, 31, 0.25, 0.25, { 90, 96, 110 }, "metal" },
			{ "box", 0, 9, -10.6, 30, 18, 0.1, { 70, 120, 90 }, "fabric", 0.55 },
			-- a crane over it all
			{ "box", 22, 18, -18, 1.2, 36, 1.2, { 236, 190, 50 }, "metal" },
			{ "box", 12, 36, -18, 30, 1, 1, { 236, 190, 50 }, "metal" },
			{ "ball", 22, 37, -18, 0.5, { 255, 60, 60 }, "neon" },
			-- the site office (a container), barriers, cones, the floodlights
			{ "box", -18, 1.6, -6, 8, 3.2, 3, { 60, 110, 160 }, "metal" },
			{ "box", -16, 1.9, -4.45, 2, 1.2, 0.05, { 255, 220, 160 }, "neon", 0.25 },
			{ "box", -8, 0.6, -5, 4, 1.2, 0.6, { 220, 220, 214 }, "concrete" },
			{ "box", 8, 0.6, -5, 4, 1.2, 0.6, { 220, 220, 214 }, "concrete" },
			{ "box", 0, 0.9, -5.2, 6, 0.3, 0.1, { 232, 196, 60 }, "plastic" },
			{ "cyl", -4, 0.45, -3.6, 0.6, 0.9, { 255, 120, 40 }, "plastic" },
			{ "cyl", 4.5, 0.45, -3.8, 0.6, 0.9, { 255, 120, 40 }, "plastic" },
			{ "box", 14, 4, -5, 0.3, 8, 0.3, { 70, 70, 76 }, "metal" },
			{ "box", 14, 8.2, -4.8, 2, 1, 0.4, { 255, 250, 230 }, "neon" },
			{ "glow", 12, -2, 12, { 255, 250, 230 } },
			-- stacked steel, a sign on the fence
			{ "box", 9, 0.3, -8, 6, 0.6, 1.2, { 110, 70, 50 }, "metal" },
			{ "box", -26, 2, -9, 6, 2.6, 0.2, { 236, 232, 222 }, "plastic" },
			{ "box", -26, 2.4, -8.88, 5, 0.6, 0.05, { 220, 60, 50 }, "plastic" },
		},
		fights = "street",
		replaces = { "construction", "warehouse", "factory" },
	},
	{
		id = "hunter_plaza",
		time = "day",
		ground = { color = { 214, 214, 208 }, material = "marble", size = { 80, 34 } },
		parts = {
			-- the Association's glass front, its big screen, its flags
			{ "building", 0, -22, 40, 24, 12, { 150, 176, 200 }, 0.15 }, -- (taller than the card shows)
			{ "box", 0, 13, -15.9, 18, 7, 0.3, { 30, 40, 70 }, "plastic" },
			{ "box", 0, 13, -15.7, 17, 6.2, 0.05, { 90, 170, 255 }, "neon", 0.35 },
			{ "row", "pillar", from = -18, to = 18, step = 6, z = -14, height = 9, color = { 230, 230, 226 } },
			{ "box", -24, 6, -12, 0.3, 12, 0.3, { 200, 200, 206 }, "metal" },
			{ "box", -22.9, 10.5, -12, 2, 2.6, 0.06, { 30, 50, 110 }, "fabric" },
			{ "box", 24, 6, -12, 0.3, 12, 0.3, { 200, 200, 206 }, "metal" },
			{ "box", 25.1, 10.5, -12, 2, 2.6, 0.06, { 30, 50, 110 }, "fabric" },
			-- the fountain
			{ "cyl", 0, 0.5, -7, 9, 1, { 200, 200, 196 }, "marble" },
			{ "cyl", 0, 0.9, -7, 8, 0.2, { 120, 190, 230 }, "glass", 0.25 },
			{ "cyl", 0, 2, -7, 1.2, 3, { 220, 220, 216 }, "marble" },
			{ "cyl", 0, 3.8, -7, 0.4, 1.6, { 200, 230, 255 }, "glass", 0.4 },
			-- planters and trees, bollards, the far towers
			{ "row", "tree", from = -32, to = 32, step = 16, z = -9, jitter = 1, color = { 70, 130, 76 } },
			{ "row", "pillar", from = -30, to = 30, step = 5, z = -3.8, height = 0.9, color = { 160, 164, 172 } },
			{ "row", "building", from = -60, to = 60, step = 14, z = -44, jitter = 2, color = { 160, 180, 200 }, h = 28, depth = 8, lit = 0.1 },
		},
		fights = "street",
		replaces = { "plaza", "nest", "facility" },
	},
	{
		-- a school's front yard in the afternoon: the cream building and its rows of windows, the
		-- clock, the gate, the yard's painted lines, a hoop and the trees by the fence. Every card
		-- set at school lands here (before, "school" fell back to an apartment's living room)
		id = "hunter_school",
		time = "dusk",
		words = { "school", "classroom", "academy" },
		ground = { color = { 168, 120, 92 }, material = "concrete", size = { 80, 34 } },
		skyline = { z = -46, rows = 1, color = { 120, 134, 160 }, lit = 0.1 },
		parts = {
			-- the school: four storeys of cream concrete, a darker band at each floor
			{ "box", 0, 8, -16, 56, 16, 6, { 232, 222, 196 }, "concrete" },
			{ "box", 0, 16.2, -16, 57, 0.5, 6.6, { 150, 140, 126 }, "concrete" },
			{ "box", 0, 4, -12.9, 56, 0.3, 0.3, { 176, 164, 140 }, "concrete" },
			{ "box", 0, 8, -12.9, 56, 0.3, 0.3, { 176, 164, 140 }, "concrete" },
			{ "box", 0, 12, -12.9, 56, 0.3, 0.3, { 176, 164, 140 }, "concrete" },
			-- classroom windows, three floors of them (a few lit in the late sun)
			{ "row", "pillar", from = -24, to = 24, step = 4, z = -12.95, height = 0.05, color = { 232, 222, 196 } },
			{ "box", -16, 6, -12.95, 14, 2.2, 0.1, { 120, 160, 200 }, "glass" },
			{ "box", 16, 6, -12.95, 14, 2.2, 0.1, { 255, 226, 170 }, "neon", 0.35 },
			{ "box", -16, 10, -12.95, 14, 2.2, 0.1, { 255, 226, 170 }, "neon", 0.35 },
			{ "box", 16, 10, -12.95, 14, 2.2, 0.1, { 120, 160, 200 }, "glass" },
			{ "box", -16, 14, -12.95, 14, 2.2, 0.1, { 120, 160, 200 }, "glass" },
			{ "box", 16, 14, -12.95, 14, 2.2, 0.1, { 120, 160, 200 }, "glass" },
			-- the front doors under a little roof, the clock over them
			{ "box", 0, 1.7, -12.95, 6, 3.4, 0.1, { 70, 96, 120 }, "glass" },
			{ "box", 0, 3.7, -12.2, 8, 0.3, 1.8, { 150, 140, 126 }, "concrete" },
			{ "cyl", 0, 11.5, -12.8, 2.6, 0.2, { 245, 245, 240 }, "plastic" },
			{ "box", 0, 11.9, -12.65, 0.15, 0.9, 0.05, { 30, 30, 34 }, "metal" },
			{ "box", 0.3, 11.5, -12.62, 0.7, 0.12, 0.05, { 30, 30, 34 }, "metal" },
			-- the gate: two stone posts, the low wall and the open gate's rails
			{ "box", -8, 1.6, -6, 1.4, 3.2, 1.4, { 190, 184, 172 }, "concrete" },
			{ "box", 8, 1.6, -6, 1.4, 3.2, 1.4, { 190, 184, 172 }, "concrete" },
			{ "box", -8, 2.4, -5.25, 1, 1.4, 0.1, { 60, 70, 90 }, "metal" },
			{ "box", -24, 0.7, -6, 30, 1.4, 0.6, { 190, 184, 172 }, "concrete" },
			{ "box", 24, 0.7, -6, 30, 1.4, 0.6, { 190, 184, 172 }, "concrete" },
			{ "box", -24, 2.2, -6, 30, 0.12, 0.12, { 70, 110, 90 }, "metal" },
			{ "box", 24, 2.2, -6, 30, 0.12, 0.12, { 70, 110, 90 }, "metal" },
			{ "box", -11.5, 0.9, -5.6, 5, 1.8, 0.12, { 90, 96, 104 }, "metal" },
			-- the yard: painted lines, a basketball hoop, a bench, trees along the fence
			{ "box", 0, 0.03, -1, 40, 0.04, 0.2, { 245, 245, 240 }, "plastic" },
			{ "cyl", 18, 0.03, -1, 6, 0.04, { 245, 245, 240 }, "plastic", 0.5 },
			{ "box", 26, 3, -3, 0.3, 6, 0.3, { 70, 74, 84 }, "metal" },
			{ "box", 26, 5.8, -2.4, 2.2, 1.5, 0.1, { 245, 245, 240 }, "plastic" },
			{ "cyl", 26, 5.1, -1.8, 1, 0.1, { 230, 90, 40 }, "metal" },
			{ "box", -18, 0.5, -4, 4, 0.2, 1, { 150, 100, 60 }, "wood" },
			{ "box", -18, 0.25, -4, 3.6, 0.5, 0.2, { 70, 74, 84 }, "metal" },
			{ "ball", 22, 0.35, 1.5, 0.7, { 230, 120, 50 }, "plastic" },
			{ "row", "tree", from = -34, to = 34, step = 11, z = -8.5, jitter = 1, color = { 96, 150, 80 } },
			-- the neighbourhood behind it
			{ "row", "building", from = -60, to = 60, step = 12, z = -34, jitter = 2, color = { 180, 176, 170 }, h = 20, depth = 8, lit = 0.15 },
		},
	},
}
