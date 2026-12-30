-- The Shattered Sky: on the first quay, the lent Longwake called, and the ring of islands before you.
return {
	seconds = 8, warm = 14, seed = 77, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 14, rank = 1 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "low" })
	end },
	camera = { zoom = 24, pitch = -8 },
	timeline = {
		{ t = -12, look = { yaw = 90, pitch = -7, pace = 9 } },
		{ t = 0.3, press = "V" },
		{ t = 3, move = { ahead = 1, side = 0 } },
	},
	music = false,
}
