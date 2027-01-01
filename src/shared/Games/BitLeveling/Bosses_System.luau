--[[
	THE SYSTEM (BitLeveling, ORIGINAL GAME CONTENT): who is at the end of the dungeon beneath (BeneathGate.luau). Merged
	into BOSSES by Bosses.luau. It runs itself (own = "system": server/HunterLive/Beneath/Fight), body and arena are
	BossScenes' row, `at` below are where its phases end.
]]
return {
	the_system = {
		name = "THE SYSTEM", title = "World Administrator", enemy = "gate_s", rank = 6, own = "system",
		hp = 7400, coins = 6, base = 104, coinPower = 15, temper = "cunning",
		cause = "Corrected by THE SYSTEM",
		moves = {
			{ id = "execution", name = "Execution Protocol", text = "draws lines over the floor, and a blade comes down on every one", power = 66, weight = 10, heavy = true },
			{ id = "authority", name = "Authority", text = "takes the ground's pull away, and gives it back all at once", power = 44, weight = 7, target = "all", status = "tremor" },
		},
		phases = {
			{ at = 0.78, line = "The guardians are down. It looks at you for the first time.", base = 8, power = 8 },
			{ at = 0.2, line = "Something in it gives way.", base = 11, power = 11 },
		},
		barks = { start = { "*two white eyes open in the dark*" }, hurt = { "*a ring behind it stops, and starts again*" }, phase = { "*it corrects itself*" } },
	},
}
