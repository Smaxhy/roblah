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
	-- (act 4, The Climb)
	measure_long = {
		name = "Long and Short", title = "One rule, broken in two", enemy = "gate_s", rank = 6, own = "twins",
		hp = 3400, coins = 5, base = 84, coinPower = 14, temper = "cunning",
		cause = "Caught between Long and Short",
		moves = {
			{ id = "whole", name = "One Again", text = "stand together, and strike as one straight through the room", power = 60, weight = 10, heavy = true },
			{ id = "lanes", name = "From Here To There", text = "reaches right across the room", power = 36, weight = 6, target = "all", status = "tremor" },
		},
		phases = {
			{ at = 0.5, line = "They pass one another in the middle of the room. The small one has the long arm now.", base = 8, power = 8 },
			{ at = 0.1, line = "They stand back to back, and begin to call it out.", base = 10, power = 10 },
		},
		barks = { start = { "*two halves of one ruler turn to face you*" }, hurt = { "*both of them flinch*" }, phase = { "*they trade*" } },
	},
	measure_crown = {
		name = "The Empty Crown", title = "There's nobody in it, and it looks like you", enemy = "gate_s", rank = 6, own = "crown",
		hp = 3450, coins = 5, base = 86, coinPower = 14, temper = "cunning",
		cause = "Outlived by an Empty Crown",
		moves = {
			{ id = "mine", name = "Yours", text = "does what you do when you mean it", power = 62, weight = 10, heavy = true },
			{ id = "edict", name = "Edict", text = "cuts half the room away with the back of a hand", power = 36, weight = 6, target = "all", status = "tremor" },
		},
		phases = {
			{ at = 0.5, line = "It turns to look at the lamp, and it blows it out.", base = 8, power = 8 },
			{ at = 0.1, line = "It takes the crown off its own head, and there is nothing under it.", base = 10, power = 10 },
		},
		barks = { start = { "*it stands the way you stand*" }, hurt = { "*it rings, like something hollow*" }, phase = { "*the light goes*" } },
	},
	measure_gatewright = {
		name = "The Gatewright", title = "It built every Gate you ever walked into", enemy = "gate_s", rank = 6, own = "gatewright",
		hp = 3500, coins = 5, base = 88, coinPower = 14, temper = "cunning",
		cause = "Built over by the Gatewright",
		moves = {
			{ id = "through", name = "Through And Through", text = "strikes into one Gate, and out of all of them", power = 62, weight = 10, heavy = true },
			{ id = "keystone", name = "Keystone", text = "pulls the stones out of the ceiling", power = 36, weight = 6, target = "all", status = "tremor" },
		},
		phases = {
			{ at = 0.5, line = "It rolls its sleeves up. It has only been measuring until now.", base = 8, power = 8 },
			{ at = 0.1, line = "This room was never finished.", base = 10, power = 10 },
		},
		barks = { start = { "*it puts the hammer down, and picks up a bigger one*" }, hurt = { "*stone chips*" }, phase = { "*three Gates open at once*" } },
	},
	-- (act 5: MeasureEnd.luau. Its body and its four stages: server/HunterLive/Measure/End)
	measure_end = {
		name = "The Measure", title = "It has never been counted", enemy = "gate_s", rank = 6, own = "end",
		hp = 4200, coins = 6, base = 92, coinPower = 15, temper = "cunning",
		cause = "Counted out by the Measure",
		moves = {
			{ id = "count", name = "Be This Many", text = "calls a number, and waits to see who isn't in it", power = 58, weight = 10, heavy = true },
			{ id = "tip", name = "The Low Side", text = "tips the whole room", power = 38, weight = 7, target = "all", status = "tremor" },
		},
		phases = {
			{ at = 0.75, line = "It opens a drawer with your name on it, and looks what's inside.", base = 8, power = 8 },
			{ at = 0.45, line = "The floor of the room was one side of a scale all along.", base = 10, power = 10 },
			{ at = 0.15, line = "It looks at you, and it can't find a number.", base = 12, power = 12 },
		},
		barks = { start = { "*it tries on your face*" }, hurt = { "*a number falls off it, and breaks*" }, phase = { "*every drawer in the wall slides open*" } },
	},
}
