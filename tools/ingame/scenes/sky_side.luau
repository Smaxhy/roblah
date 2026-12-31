-- The Shattered Sky: how a rider sits on the Longwake, seen from the side: standing, then at a gallop.
local V = require("@lune/roblox").Vector3
local QUAY = V.new(2700, 700, -11500)
return {
	seconds = 5, warm = 22, seed = 82, far = 1500,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 14, rank = 1 },
	place = { setup = function(K)
		K.h.admin({ op = "shattered", to = "low" })
	end },
	camera = { zoom = 13, pitch = -3 },
	timeline = {
		{ t = -3.5, press = "V" }, -- (after the film of the first visit)
		{ t = -2.5, look = { yaw = 180, pitch = -3, pace = 9 } },
		{ t = 1.4, move = { to = QUAY + V.new(60, 3, 24), stop = 6 } },
	},
	music = false,
}
