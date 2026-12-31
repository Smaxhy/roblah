-- The Shattered Sky, looked at in ten seconds: the grass of the reef and the way's arrows, then the first shots of Breakwater's film.
return {
	seconds = 10, warm = 17, seed = 83, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "f", age = 17, rank = 3 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "reef" })
	end },
	camera = { zoom = 20, pitch = -14 },
	timeline = {
		{ t = -14, call = function(K)
			local X = K.HL.arcs.sky
			local life = X.L.lifeOf(X.S.sessions[K.me])
			life.flags.sky_quest, life.flags.sky_step = 3, 1
			X.play.point(K.me)
		end },
		{ t = -6, look = { yaw = 60, pitch = -14, pace = 9 } },
		{ t = 0, look = { yaw = 200, pitch = -18, pace = 0.9 } },
		{ t = 4, call = function(K)
			K.h.vtask.spawn(function()
				K.h.admin({ op = "shattered", to = "breakwater" })
			end)
		end },
	},
	music = false,
}
