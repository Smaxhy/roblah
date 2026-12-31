-- The Shattered Sky: on the first quay, the lent Longwake called, and the ring of islands before you.
return {
	seconds = 5, warm = 16, seed = 77, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 14, rank = 1 },
	place = { setup = function(K)
		local X = K.HL.arcs.sky
		X.L.lifeOf(X.S.sessions[K.me]).flags.sky_seen = true -- (no first film: this is about what comes after it)
		K.h.admin({ op = "shattered", to = "low" })
	end },
	camera = { zoom = 21, pitch = -8 },
	timeline = {
		{ t = -14, look = { yaw = 90, pitch = -7, pace = 9 } },
		{ t = -13, press = "V" },
		{ t = -10, move = { ahead = 1, side = 0 } },
		{ t = -8.2, move = { ahead = 0.35, side = -1 } },
		{ t = -7.9, move = { ahead = 0, side = 0 } },
		{ t = -7, look = { yaw = 108, pitch = 4, pace = 9 } },
		{ t = 2, look = { yaw = 84, pitch = 3, pace = 4 } },
		{ t = 4.5, look = { yaw = 66, pitch = 0, pace = 4 } },
	},
	music = false,
}
