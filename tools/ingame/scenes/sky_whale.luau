-- The Shattered Sky: Tidehome lies at the first wharf; you walk over its deck, and it takes you up and over to Rivet Market.
local V = require("@lune/roblox").Vector3
local QUAY = V.new(2700, 700, -11500)
return {
	seconds = 30, warm = 16, seed = 80, far = 9000,
	hunter = { first = "Rowan", class = "ranger", gender = "f", age = 15, rank = 2 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "whale" })
	end },
	camera = { zoom = 26, pitch = -12 },
	timeline = {
		{ t = -14, look = { yaw = 96, pitch = -10, pace = 9 } },
		{ t = -6, move = { to = QUAY + V.new(-196, 3, 0), stop = 2 } },
		{ t = 0.5, move = { to = QUAY + V.new(-262, 3, 0), stop = 1 } },
		{ t = 2.4, call = function(K)
			K.h.vtask.spawn(function()
				K.HL.arcs.sky.whale.board(K.me, "I01")
			end)
		end },
		{ t = 7, look = { yaw = 200, pitch = -14, pace = 0.7 } },
		{ t = 16, look = { yaw = 60, pitch = -20, pace = 0.5 } },
	},
	music = false,
}
