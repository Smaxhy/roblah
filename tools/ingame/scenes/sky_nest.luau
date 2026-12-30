-- The Shattered Sky: an island of Downnest with its beasts on it, fought on foot by an E-rank Hunter.
return {
	seconds = 26, warm = 10, seed = 81, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 13, rank = 1 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "nest" })
	end },
	camera = { zoom = 21, pitch = -16 },
	timeline = {
		{ t = -3, look = { yaw = 100, pitch = -15, pace = 9 } },
		{ t = 0, move = { ahead = 1, side = 0 }, long = 2.4 },
		{ t = 2.6, blows = 60, every = 0.38 },
		{ t = 9, press = "Q" }, { t = 14, press = "E" }, { t = 20, press = "Q" },
	},
	music = false,
}
