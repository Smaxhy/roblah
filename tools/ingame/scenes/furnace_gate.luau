-- A Furnace Monarch, awake, in a hall of an S Gate: run in, strings, a dodge, the form, its five moves.
return {
	seconds = 16,
	warm = 1.5,
	seed = 77,
	hunter = { first = "Rowan", class = "fighter", monarch = "furnace", tier = 3 },
	place = { gate = { rank = 6 }, room = 2 },
	camera = { zoom = 15, pitch = -13 },
	timeline = {
		{ t = -1.5, look = { at = "foes", pitch = -12, pace = 3 } },
		{ t = 0, move = "foe", stop = 5 },
	},
}
