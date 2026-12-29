--[[
	THE NIGHT CARNIVAL'S HOST (BitLeveling, ORIGINAL GAME CONTENT). Bosses.luau merges it. It is met on the rare
	night of the last show (DungeonPlaces: lastshow); how it fights is server/HunterLive/CarnivalGuest.
]]
return {
	last_guest = {
		name = "The Last Guest", title = "It only wants you to stay", enemy = "gate_s", rank = 6, own = "guest", alone = true, place = "lastshow",
		hp = 1150, coins = 5, base = 56, coinPower = 12, temper = "cunning",
		cause = "Stayed for the last show",
		moves = {
			{ id = "saved_seat", name = "Reserved Seat", text = "saves you a seat, and pulls you into it", power = 46, weight = 10, heavy = true },
			{ id = "paper_gale", name = "Paper Gale", text = "opens both fans and blows the whole house flat", power = 26, weight = 6, target = "all", status = "tremor" },
		},
		phases = {
			{ at = 0.66, line = "Its cloak comes apart into two great fans. My finest paper wings!", base = 6, power = 6 },
			{ at = 0.33, line = "The mask splits down the middle. There is no one behind it. Who is wearing whom?", base = 8, power = 8 },
		},
		barks = { start = { "I saved you a seat." }, hurt = { "*a crack runs across the mask*" }, phase = { "No one leaves between acts." } },
	},
}
