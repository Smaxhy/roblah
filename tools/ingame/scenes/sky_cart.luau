-- The Shattered Sky: Vesper Groves. Tassel Wharf, then Miri's wind cart between the trees, a bird, the lit bell.
return {
	seconds = 28, warm = 9, seed = 85, far = 9000,
	hunter = { first = "Rowan", class = "healer", gender = "f", age = 18, rank = 4 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "fruit" })
	end },
	camera = { zoom = 24, pitch = -9 },
	timeline = {
		{ t = -5, look = { yaw = 60, pitch = -8, pace = 9 } },
		{ t = 0, look = { yaw = 130, pitch = -7, pace = 0.6 } },
		{ t = 5, call = function(K)
			K.h.vtask.spawn(function()
				local X = K.HL.arcs.sky
				local life = X.L.lifeOf(X.S.sessions[K.me])
				life.flags.sky_quest, life.flags.sky_step = 6, 1
				local I = X.land.BY.I40
				X.put(K.me, "I40", 146, 68, X.land.world(I.x, I.y, I.z + 60))
			end)
		end },
		{ t = 5.4, look = { yaw = 84, pitch = -12, pace = 9 } },
		{ t = 6.4, move = { ahead = 0.55, side = 0 } },
		{ t = 13, move = { ahead = 0, side = 0 } },
		{ t = 13.5, look = { yaw = 100, pitch = 8, pace = 2 } },
		{ t = 18, call = function(K)
			local D = K.HL.arcs.sky.deeds
			local a = D.at[K.me]
			D.use(K.me, "bell", a and a.bell or 1)
		end },
		{ t = 21, look = { yaw = 84, pitch = -12, pace = 3 } },
		{ t = 21.5, move = { ahead = 0.55, side = 0 } },
	},
	music = false,
}
