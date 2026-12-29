--[[
	THE CLASS TRIALS' BOSSES (BitLeveling, ORIGINAL GAME CONTENT). Bosses.luau merges these.
	The keepers of the three sealed Gates behind a class upgrade (TrialGates.luau, Events/
	Trials.luau): S-rank bosses with far more in them than any Gate's, one for each step of the
	ladder (Hunter/Ladder). Nothing here is a canon monster, Monarch or person.
]]

local function phases(lines: { string }, base: number, power: number): { any }
	local out = {}
	for i, line in lines do
		table.insert(out, { at = 1 - i / (#lines + 1), line = line, base = base * i, power = power * i })
	end
	return out
end

return {
	trial_boss_1 = {
		name = "The Doorwarden", title = "Keeper of the First Sealed Gate", enemy = "gate_s", rank = 6,
		hp = 1500, coins = 4, base = 60, coinPower = 12, temper = "cunning",
		cause = "Stopped at the first sealed door",
		moves = {
			{ id = "rune_fist", name = "Rune Fist", text = "brings down a fist covered in turning runes", power = 48, weight = 10, heavy = true },
			{ id = "seal_ring", name = "Sealing Ring", text = "draws a ring of runes round the whole room", power = 28, weight = 6, target = "all", status = "tremor" },
		},
		phases = phases({ "The runes on its chest turn toward you.", "Every rune in the room lights at once." }, 6, 6),
		barks = { start = { "*stone grinds on stone*" }, hurt = { "*a rune cracks*" }, phase = { "*the runes turn*" } },
	},
	trial_boss_2 = {
		name = "The Mirror Judge", title = "Keeper of the Second Sealed Gate", enemy = "gate_s", rank = 6,
		hp = 2100, coins = 4, base = 66, coinPower = 13, temper = "cunning",
		cause = "Judged by the Mirror Judge",
		moves = {
			{ id = "verdict", name = "Verdict", text = "turns your own move back on you", power = 54, weight = 10, heavy = true },
			{ id = "shards", name = "Glass Storm", text = "fills the air with glass", power = 32, weight = 6, target = "all", status = "burn" },
		},
		phases = phases({ "Its face shows your face.", "It moves the way you move.", "It stops copying you." }, 7, 7),
		barks = { start = { "*a sound like a bell made of glass*" }, hurt = { "*a crack runs across its face*" }, phase = { "*it changes*" } },
	},
	trial_boss_3 = {
		name = "The Crownless One", title = "Keeper of the Last Sealed Gate", enemy = "gate_s", rank = 6,
		hp = 3000, coins = 5, base = 74, coinPower = 14, temper = "brute",
		cause = "Fell before the Crownless One",
		moves = {
			{ id = "throne_fall", name = "The Throne Falls", text = "brings the whole hall down on you", power = 60, weight = 10, heavy = true },
			{ id = "empty_court", name = "The Empty Court", text = "makes every empty throne in the hall stand and strike", power = 36, weight = 6, target = "all", status = "rupture" },
		},
		phases = phases({ "It stands.", "The hall stands with it.", "It reaches for a crown that isn't there." }, 8, 8),
		barks = { start = { "*the whole hall breathes in*" }, hurt = { "*a sound like a mountain cracking*" }, phase = { "*it rises*" } },
	},
}
