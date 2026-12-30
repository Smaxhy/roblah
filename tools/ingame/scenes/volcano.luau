-- THE GREAT VOLCANO FILM (client/Films), as client/Cinematics plays it for whoever has never seen Kettlehorn.
local quiet = require("./rank_s").quiet
return {
	seconds = 17, warm = 1, seed = 77, far = 2600, farFx = 2600,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, monarch = "furnace", tier = 3 },
	-- (the film is up 0.4 s in, the sea cracks 3 s later, the mountain breaks the water at 5.4 and erupts at 8.9;
	-- at 13.1 all of it is stone)
	music = { bpm = 104, hit = 8.9, ["end"] = 13.1, parts = { { t = 3.4, level = 1 }, { t = 5.4, level = 2 }, { t = 8.9, level = 3 } } },
	camera = { zoom = 15, pitch = -8, yaw = 180 },
	place = { setup = function(K: any)
		quiet(K)
	end },
	timeline = {
		{ t = -0.6, call = function(K: any)
			local C = K.h.require(K.h.clientRoot.Cinematics)
			K.h.vtask.spawn(function()
				local from = K.h.now()
				print("  the film played: " .. tostring(C.film("volcano")), K.h.now() - from)
			end)
		end },
	},
}
