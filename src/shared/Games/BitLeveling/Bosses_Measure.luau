--[[
	THE MEASURE'S BOSSES (BitLeveling, ORIGINAL GAME CONTENT). Bosses.luau merges these. The story is
	MeasureArc.luau (docs/ENDGAME_ARCS.md); how each of them fights is its own file on the server
	(server/HunterLive/Measure), so nothing of a Gate boss's shared fight is in them.
]]
return {
	measure_weigher = {
		name = "The Weigher", title = "It has never once been wrong", enemy = "gate_s", rank = 6, own = "weigher",
		hp = 3200, coins = 5, base = 76, coinPower = 14, temper = "cunning",
		cause = "Weighed by the Weigher",
		moves = {
			{ id = "reckoning", name = "The Reckoning", text = "brings the lower pan down with everything that was in it", power = 60, weight = 10, heavy = true },
			{ id = "short_measure", name = "Short Measure", text = "swings its whole beam round the room", power = 36, weight = 6, target = "all", status = "tremor" },
		},
		phases = {
			{ at = 0.6, line = "The chains let go of the floor. It is going to weigh you by hand.", base = 8, power = 8 },
			{ at = 0.1, line = "It has come out wrong. It pulls its own pans off the beam.", base = 10, power = 10 },
		},
		barks = { start = { "*the beam swings, and stops*" }, hurt = { "*a chain sings*" }, phase = { "*every number in the room changes*" } },
	},
	measure_auditor = {
		name = "The Auditor", title = "It has you in writing", enemy = "gate_s", rank = 6, own = "auditor",
		hp = 3300, coins = 5, base = 82, coinPower = 14, temper = "cunning",
		cause = "Written off by the Auditor",
		moves = {
			{ id = "struck_out", name = "Struck Out", text = "draws one long line through the whole room, and you're on it", power = 60, weight = 10, heavy = true },
			{ id = "fine_print", name = "The Small Print", text = "writes the floor full, line under line", power = 36, weight = 6, target = "all", status = "tremor" },
		},
		phases = {
			{ at = 0.5, line = "It takes a second pen out of the spine of its book.", base = 8, power = 8 },
			{ at = 0.1, line = "It turns back to the first page, and starts to read you out loud.", base = 10, power = 10 },
		},
		barks = { start = { "*a pen scratches*" }, hurt = { "*a page tears*" }, phase = { "*every page in the room turns over*" } },
	},
	measure_plumb = {
		name = "The Plumb Line", title = "It has never leaned", enemy = "gate_s", rank = 6, own = "plumb",
		hp = 3400, coins = 5, base = 86, coinPower = 14, temper = "cunning",
		cause = "Struck through by the Plumb Line",
		moves = {
			{ id = "straight_down", name = "Straight Down", text = "comes down point first, exactly where you stand", power = 60, weight = 10, heavy = true },
			{ id = "eighths", name = "Halves And Quarters", text = "cuts the whole floor with its lines", power = 36, weight = 6, target = "all", status = "tremor" },
		},
		phases = {
			{ at = 0.6, line = "The line draws tight. It cuts the halves in half.", base = 8, power = 8 },
			{ at = 0.1, line = "It has begun to swing. It has never swung before.", base = 10, power = 10 },
		},
		barks = { start = { "*a string hums*" }, hurt = { "*brass rings on stone*" }, phase = { "*every line on the floor moves over*" } },
	},
}
