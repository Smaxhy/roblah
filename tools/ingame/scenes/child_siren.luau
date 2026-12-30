-- A childhood moment at eight: the siren (client/Childhood). V=1..3 which street, WHO=a|b|door who you go back for
local process = require("@lune/process")
local v = tonumber(process.env.V) or 1
return {
	seconds = 95, warm = 0, tail = 4, seed = 11,
	hunter = { first = "Rowan", seed = 77 },
	child = { age = 8, id = "ch_siren_" .. v },
	step = function(_K, _t, _dt, X)
		X.choose = process.env.BACK or "a"
	end,
}
