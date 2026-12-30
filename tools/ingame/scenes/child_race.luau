-- A childhood moment at eleven: a race, and the shape far off (client/Childhood). V=1..3 the bell, the climb,
-- Lantern Night; BACK=a help them up, b the bell, wait: neither
local process = require("@lune/process")
local v = tonumber(process.env.V) or 1
return {
	seconds = 110, warm = 0, tail = 3, seed = 13,
	hunter = { first = "Rowan", seed = 77 },
	child = { age = 11, id = "ch_race_" .. v },
	step = function(_K, _t, _dt, X, hop)
		X.choose = process.env.BACK or "a"
		if X.climbing then
			hop()
		end
	end,
}
