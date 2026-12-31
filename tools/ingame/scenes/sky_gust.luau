-- The Shattered Sky: the wind over Split Needle. From fir to fir; once in the open, and the wind takes you back. Then Rusk's slips.
return {
	seconds = 30, warm = 17, seed = 88, far = 9000,
	hunter = { first = "Rowan", class = "ranger", gender = "f", age = 24, rank = 6 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "frost" })
	end },
	camera = { zoom = 24, pitch = -12 },
	timeline = {
		{ t = -3, look = { yaw = 40, pitch = -8, pace = 9 } },
		{ t = 0, look = { yaw = 120, pitch = -8, pace = 0.7 } },
		{ t = 4, call = function(K)
			K.h.vtask.spawn(function()
				local X = K.HL.arcs.sky
				local life = X.L.lifeOf(X.S.sessions[K.me])
				life.flags.sky_quest, life.flags.sky_step = 7, 1
				local I = X.land.BY.I48
				X.put(K.me, "I48", -60, 13, X.land.world(I.x, I.y, I.z))
			end)
		end },
		{ t = 4.6, look = { yaw = 337, pitch = -12, pace = 9 } },
		{ t = 12.4, move = { ahead = 1, side = 0 } },
		{ t = 14, move = { ahead = 0, side = 0 } },
		{ t = 18, call = function(K)
			K.h.vtask.spawn(function()
				local X = K.HL.arcs.sky
				local life = X.L.lifeOf(X.S.sessions[K.me])
				life.flags.sky_quest, life.flags.sky_step = 9, 1
				local I = X.land.BY.I51
				X.put(K.me, "I51", 14, 128, X.land.world(I.x + 14, I.y, I.z + 158))
			end)
		end },
		{ t = 18.6, look = { yaw = 180, pitch = -8, pace = 9 } },
		{ t = 19, move = { ahead = 0.7, side = 0 } },
		{ t = 20, move = { ahead = 0, side = 0 } },
		{ t = 23, call = function(K)
			K.h.vtask.spawn(function()
				local X = K.HL.arcs.sky
				local I = X.land.BY.I51
				X.put(K.me, "I51", 30, -112, X.land.world(I.x + 30, I.y, I.z - 142))
			end)
		end },
		{ t = 23.5, look = { yaw = 0, pitch = -8, pace = 9 } },
		{ t = 27, call = function(K)
			local D = K.HL.arcs.sky.deeds
			local a = D.at[K.me]
			D.use(K.me, "slip", a and a.right or 1)
		end },
	},
	music = false,
}
