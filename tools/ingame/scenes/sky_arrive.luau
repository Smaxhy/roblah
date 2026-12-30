-- The Shattered Sky: what you see the first time you come (client/SkyFilm), then the quay as it is.
return {
	seconds = 16, warm = 16, seed = 79, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 14, rank = 1 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "low" })
	end },
	camera = { zoom = 16, pitch = -10 },
	timeline = {
		{ t = -13, look = { yaw = 100, pitch = -9, pace = 9 } },
		{ t = -1.2, call = function(K)
			-- (it waits for the ground: never inside the picture's own step)
			K.h.vtask.spawn(function()
				K.h.admin({ op = "shattered", to = "film" })
			end)
		end },
	},
	music = false,
}
