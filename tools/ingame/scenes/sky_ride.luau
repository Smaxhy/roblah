-- The Shattered Sky: Kessa lends her beast, over the grass to the first road, from stone to stone, and the bundle.
local V = require("@lune/roblox").Vector3
local QUAY = V.new(2700, 700, -11500)
return {
	seconds = 22, warm = 16, seed = 78, far = 9000,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 14, rank = 1 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "low" })
	end },
	camera = { zoom = 19, pitch = -10 },
	timeline = {
		{ t = -13, look = { yaw = 100, pitch = -9, pace = 9 } },
		{ t = -4, move = { to = QUAY + V.new(-107, 3, 5), stop = 2 } },
		{ t = 2.2, call = function(K)
			K.HL.arcs.sky.play.talk(K.me, "Kessa")
		end },
		{ t = 4.2, look = { yaw = 262, pitch = -9, pace = 2.4 } },
		{ t = 4.6, move = { to = QUAY + V.new(70, 3, 24), stop = 6 } },
		{ t = 8.3, move = { to = QUAY + V.new(196, 3, 52), stop = 6 } },
		{ t = 9.5, look = { yaw = 268, pitch = -14, pace = 2 } },
		{ t = 11.2, hold = "Space" },
		{ t = 12, move = { ahead = 1, side = 0 } },
		{ t = 19, letgo = "Space" },
		{ t = 20.6, stop = true },
	},
	music = false,
}
