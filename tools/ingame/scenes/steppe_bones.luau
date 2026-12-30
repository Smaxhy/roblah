-- The Hollow Steppe: the Rib Road at a gallop: the giant breathes, the birds come down, the skull at the end.
return {
	seconds = 22, warm = 4, seed = 77, far = 3000,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, rank = 5 },
	place = { setup = function(K)
		K.h.admin({ op = "steppe", to = "bones" })
	end },
	camera = { zoom = 24, pitch = -8 },
	timeline = {
		{ t = -3.6, look = { at = function(K)
			local L = K.HL.arcs.steppe.land
			local x, z = L.boneRoad(300)
			return L.at(x, z, 10)
		end, pitch = -4, pace = 9 } },
		{ t = -3.2, press = "V" },
		{ t = 0, call = function(K)
			K.HL.arcs.steppe.bones.breathe()
		end },
		{ t = 0.4, move = { ahead = 1, side = 0 }, long = 9 },
		{ t = 9.6, blows = 8, every = 0.4 },
		{ t = 14, call = function(K)
			local X = K.HL.arcs.steppe
			local x, z = X.land.boneRoad(1350)
			X.put(K.me, x, z, X.land.at(X.land.SKULL.x, X.land.SKULL.z))
		end },
		{ t = 14.1, look = { at = function(K)
			local L = K.HL.arcs.steppe.land
			return L.at(L.SKULL.x, L.SKULL.z, 60)
		end, pitch = 6, pace = 9 } },
		{ t = 15, move = { ahead = 1, side = 0 } },
	},
	music = false,
}
