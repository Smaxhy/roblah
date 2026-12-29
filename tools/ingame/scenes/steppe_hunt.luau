-- The Hollow Steppe: something runs in the deep grass beside you, and then it doesn't hide any more.
return {
	seconds = 20, warm = 4, seed = 77, far = 3000,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, rank = 3 },
	place = { setup = function(K)
		K.h.admin({ op = "steppe", to = "hunt" })
	end },
	camera = { zoom = 24, pitch = -16 },
	timeline = {
		{ t = -3.6, look = { yaw = -78, pitch = -14, pace = 9 } },
		{ t = -3.2, press = "V" },
		{ t = 0, move = { ahead = 1, side = 0 }, long = 6.4 },
		{ t = 7, blows = 14, every = 0.4 },
	},
	music = false,
}
