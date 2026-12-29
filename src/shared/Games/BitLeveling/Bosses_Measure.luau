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
}
