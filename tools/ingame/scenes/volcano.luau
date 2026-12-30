-- THE GREAT VOLCANO FILM (client/Films), as client/Cinematics plays it for whoever has never seen Kettlehorn.
local quiet = require("./rank_s").quiet
return {
	seconds = 17, warm = 1, seed = 77, far = 2600, farFx = 2600,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, monarch = "furnace", tier = 3 },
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
