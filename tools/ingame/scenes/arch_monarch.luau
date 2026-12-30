-- The Arch Monarch's form in a real Gate: the Seraph Engine's hall, S rank. A few plain blows, Z, all six
-- elements, a string that sends the feathers, the comet, and with six wings lit the Six Living Lands.
-- (a Mage's distance: from right under the boss its own mountain and waves would be hidden, for they part
-- before whoever casts them)
local TO = { to = "boss", stop = 24 }
local BACK = { to = "boss", away = 27 }
return {
	seconds = 44,
	warm = 3.4,
	seed = 77,
	hunter = { first = "Rowan", class = "fighter", monarch = "furnace", tier = 3, arch = true, met = true },
	place = { gate = { rank = 6, dungeon = "celestial", layout = "climb", boss = true }, ordinary = true, powers = 5, moments = false, tough = 2.6 },
	camera = { zoom = 22, pitch = -17 },
	timeline = {
		-- (a little from above and to one side, so that the wings don't cover the boss)
		{ t = -3.4, look = { at = "boss", pitch = -17, off = 20, pace = 3 } },
		{ t = 0, move = TO },
		{ t = 0.6, lock = true },
		{ t = 2.2, blows = 4, every = 0.36 },
		{ t = 3.8, blow = "heavy" },
		{ t = 4.6, move = { side = 1 }, long = 0.2 },
		{ t = 4.65, press = "C" },
		{ t = 5.5, cast = "Z", tries = 1 },
		-- (its eight beams once, its wheel at the end: in between it has other attacks to show)
		{ t = 7, boss = { own = false } },
		{ t = 7.4, move = BACK, long = 1 },
		{ t = 7.8, cast = "Q" },
		{ t = 10, move = BACK, long = 1 },
		{ t = 10.4, cast = "Q" },
		{ t = 12.4, move = BACK, long = 1 },
		{ t = 12.8, cast = "E" },
		{ t = 15, move = BACK, long = 1 },
		{ t = 15.4, cast = "E" },
		{ t = 17.4, move = { side = -1 }, long = 0.2 },
		{ t = 17.45, press = "C" },
		{ t = 18.2, move = BACK, long = 1 },
		{ t = 18.6, cast = "R" },
		{ t = 21.6, move = BACK, long = 1 },
		{ t = 22, cast = "R" },
		{ t = 24.4, move = BACK, long = 1 },
		{ t = 24.8, blows = 5, every = 0.36 },
		{ t = 27.2, move = BACK, long = 1 },
		{ t = 27.6, cast = "T" },
		{ t = 29.4, press = "T" },
		{ t = 30.4, move = { to = "boss", away = 32 }, long = 1.2 },
		{ t = 30.45, press = "C" },
		{ t = 31.8, cast = "G" },
		-- (the last beat of the Lands fells the boss, not the first)
		{ t = 31.8, boss = { least = 0.08 } },
		{ t = 36.6, boss = { health = 0.01 } },
		{ t = 42, move = { ahead = 1 }, long = 0.5 },
	},
	music = { bpm = 132, hit = 5.5, ["end"] = 37.3, parts = { { t = 0, level = 1 }, { t = 5.5, level = 2 }, { t = 18.6, level = 2 }, { t = 31.8, level = 3 }, { t = 41, level = 1 } } },
}
