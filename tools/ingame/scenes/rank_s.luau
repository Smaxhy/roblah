-- YOUR RANK RISES TO S, in the city: a stair out of black water, and your stone at the top of it.
-- out on the street, and whatever the way here set off (a rank, a crown) is over and forgotten
local function quiet(K: any)
	K.h.admin({ op = "spot", id = "hq_entrance" })
	-- (the powers they would have picked long ago)
	for i = 1, 4 do
		K.h.call("hwPower", { pick = (i - 1) % 3 + 1 })
		K.h.wait(0.3)
	end
	local C = K.h.require(K.h.clientRoot.Cinematics)
	for _ = 1, 40 do
		K.h.wait(0.5)
		if not C.showing() and not C.returning() then
			break
		end
	end
	-- (and what it told you has gone from the screen)
	K.h.wait(9)
	C.forget()
end
return {
	quiet = quiet,
	seconds = 9, warm = 1, seed = 77,
	hunter = { first = "Rowan", class = "fighter", gender = "m", age = 27, preset = "typicalA" },
	place = { setup = quiet },
	timeline = {
		{ t = 1, admin = { op = "rank", rank = 6 } },
	},
	camera = { zoom = 14, pitch = -8 },
}
