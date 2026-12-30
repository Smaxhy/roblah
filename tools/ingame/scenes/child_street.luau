-- A childhood moment at five: a game in the street (client/Childhood). V=1..3 tag, the ball, the floor is lava;
-- BACK=a one more game, b home
local process = require("@lune/process")
local v = tonumber(process.env.V) or 1
return {
	seconds = 90, warm = 0, tail = 3, seed = 12,
	hunter = { first = "Rowan", seed = 77 },
	child = { age = 5, id = "ch_street_" .. v },
	step = function(_K, _t, _dt, X, hop)
		X.choose = process.env.BACK or "a"
		if X.climbing then
			hop()
		end
	end,
}
