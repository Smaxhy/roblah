-- The Arch Monarch against a colosseum's own boss: a few blows, Z, all six elements, the comet, Six Living Lands.
return {
	seconds = 50,
	warm = 9,
	seed = 77,
	hunter = { first = "Rowan", class = "fighter", monarch = "furnace", tier = 3, arch = true },
	place = { gate = { rank = 6, dungeon = "colosseum", boss = true } },
	camera = { zoom = 17, pitch = -10 },
	timeline = {
		{ t = -9, look = { at = "foe", pitch = -9, pace = 3 } },
		{ t = 0, move = "foe", stop = 9 },
		{ t = 1.6, blows = 5, every = 0.34 },
		{ t = 4, press = "Z" },
		{ t = 7, press = "Q" },
	},
}
