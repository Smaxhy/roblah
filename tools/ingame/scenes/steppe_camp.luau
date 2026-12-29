-- The Hollow Steppe: through the Wind Gate, a beast called, and out over the grass at a gallop.
return {
	seconds = 24, warm = 5, seed = 77, far = 3400,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, rank = 5 },
	place = { setup = function(K)
		K.h.admin({ op = "steppe", to = "camp" })
	end },
	camera = { zoom = 20, pitch = -9 },
	timeline = {
		{ t = -4, look = { yaw = -90, pitch = -7, pace = 9 } },
		{ t = 0.6, press = "V" },
		{ t = 3.4, move = { ahead = 1, side = 0 } },
		{ t = 3.6, look = { yaw = -84, pitch = -6, pace = 2 } },
		{ t = 9, look = { yaw = -58, pitch = -7, pace = 1.4 } },
		{ t = 14, look = { yaw = -96, pitch = -5, pace = 1.4 } },
	},
	music = false,
}
