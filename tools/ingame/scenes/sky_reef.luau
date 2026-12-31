-- The Shattered Sky: Glasswater Reach. Salt Berth, then the three mirrors of Reef Door, turned one after the other.
return {
	seconds = 24, warm = 9, seed = 84, far = 9000,
	hunter = { first = "Rowan", class = "ranger", gender = "m", age = 16, rank = 3 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "reef" })
	end },
	camera = { zoom = 24, pitch = -9 },
	timeline = {
		{ t = -5, look = { yaw = 40, pitch = -8, pace = 9 } },
		{ t = 0, look = { yaw = 100, pitch = -8, pace = 0.6 } },
		{ t = 5, call = function(K)
			K.h.vtask.spawn(function()
				local X = K.HL.arcs.sky
				local life = X.L.lifeOf(X.S.sessions[K.me])
				life.flags.sky_quest, life.flags.sky_step = 3, 1
				X.put(K.me, "I28", 74, 34, X.land.world(X.land.BY.I28.x, X.land.BY.I28.y, X.land.BY.I28.z))
			end)
		end },
		{ t = 5.4, look = { yaw = 60, pitch = -10, pace = 9 } },
		{ t = 8, call = function(K) K.HL.arcs.sky.deeds.use(K.me, "mirror", 1) end },
		{ t = 9, call = function(K) K.HL.arcs.sky.deeds.use(K.me, "mirror", 1) end },
		{ t = 10, call = function(K) K.HL.arcs.sky.deeds.use(K.me, "mirror", 1) end },
		{ t = 12, call = function(K)
			local X = K.HL.arcs.sky
			X.put(K.me, "I28", -22, -62, X.land.world(X.land.BY.I28.x + 62, X.land.BY.I28.y, X.land.BY.I28.z + 22))
			for _ = 1, 5 do X.deeds.use(K.me, "mirror", 2) end
		end },
		{ t = 15, call = function(K)
			local X = K.HL.arcs.sky
			X.put(K.me, "I28", -56, 40, X.land.world(X.land.BY.I28.x - 12, X.land.BY.I28.y, X.land.BY.I28.z - 74))
			for _ = 1, 2 do X.deeds.use(K.me, "mirror", 3) end
		end },
		{ t = 18, look = { yaw = 200, pitch = -6, pace = 1.4 } },
	},
	music = false,
}
