--[[
	ORDINARY PLAY, as scenes: what most players do most evenings, to be looked at (README.md).

		lune run tools/ingame/play first_gate OUTDIR       each has a small file of its own beside this one:
		                                                   return require("./ordinary").first_gate

	Each is a table of its own numbers over one hand's habits (`fight`): run up, a string, a heavy, the moves
	as they come, a dash out, and again.
]]
local O: any = {}

-- the hands of somebody who has played for a week: `to` what they go for, `len` seconds
local function fight(to: string, stop: number, len: number, moves: { string }): { any }
	local tl: { any } = { { t = -1.4, look = { at = if to == "boss" then "boss" else "foes", pitch = -11, pace = 3 } }, { t = 0, move = { to = to, stop = stop } } }
	local t, i = 1.1, 1
	if to == "boss" then
		table.insert(tl, { t = 0.3, lock = true })
	end
	while t < len - 0.5 do
		table.insert(tl, { t = t, blows = 3, every = 0.36 })
		table.insert(tl, { t = t + 1.15, blow = "heavy" })
		if moves[i] then
			table.insert(tl, { t = t + 2, cast = moves[i], tries = 6 })
			i += 1
		end
		if i % 2 == 0 then
			table.insert(tl, { t = t + 3.1, move = { side = if i % 4 == 0 then 1 else -1 }, long = 0.4 })
			table.insert(tl, { t = t + 3.15, press = "LeftShift" })
			table.insert(tl, { t = t + 3.6, move = { to = to, stop = stop } })
		end
		t += 3.9
	end
	return tl
end
O.fight = fight

local REACH = { fighter = 5, tanker = 5, assassin = 4.5, ranger = 24, mage = 24, healer = 20 }
O.REACH = REACH

-- an E-rank's first Gate, somebody young
O.first_gate = {
	seconds = 14, seed = 21,
	hunter = { first = "Remy", class = "fighter", preset = "start", age = 13 },
	place = { gate = { rank = 1 }, room = 2 },
	camera = { zoom = 14, pitch = -12 },
	timeline = fight("foe", 5, 14, { "Q", "Q", "Q" }),
}
-- a C-rank with a pack in a hall
O.pack_c = {
	seconds = 14, seed = 33,
	hunter = { first = "Isha", class = "assassin", preset = "typicalC", gender = "f", age = 21 },
	place = { gate = { rank = 3, dungeon = "crypt", layout = "linear" }, room = 2 },
	camera = { zoom = 14, pitch = -12 },
	timeline = fight("foe", REACH.assassin, 14, { "Q", "E", "R", "T" }),
}
-- a B-rank at the Gate's mid-boss
O.mid_b = {
	seconds = 15, seed = 5,
	hunter = { first = "Odell", class = "tanker", preset = "typicalB", age = 24 },
	place = { gate = { rank = 4, dungeon = "warcamp", layout = "linear" }, room = "mid" },
	camera = { zoom = 16, pitch = -11 }, warm = 4,
	timeline = fight("boss", REACH.tanker, 15, { "Q", "E", "R", "T" }),
}
-- an A-rank at the boss with four more, a scene for each class
local KIND = { fighter = "citadel", tanker = "forge", mage = "ice", assassin = "manor", ranger = "jungle", healer = "cathedral" }
local ALL = { "tanker", "healer", "mage", "ranger", "fighter", "assassin" }
for class, dungeon in KIND do
	local party = {}
	for _, c in ALL do
		if c ~= class and #party < 4 then
			table.insert(party, { class = c, rank = 5 })
		end
	end
	O["boss_" .. class] = {
		seconds = 16, seed = 40 + #class, warm = 3,
		hunter = { first = "Kit", class = class, preset = "typicalA", met = true, age = 28 },
		place = { gate = { rank = 5, dungeon = dungeon, boss = true }, party = party, powers = 3, ordinary = true, moments = false },
		camera = { zoom = 19, pitch = -10 },
		timeline = fight("boss", REACH[class] + 4, 16, { "Q", "E", "R", "T", "G" }),
	}
end
-- a Red Gate's forest
O.red_gate = {
	seconds = 14, seed = 9,
	hunter = { first = "Juno", class = "ranger", preset = "typicalB", gender = "f", age = 23 },
	place = { gate = { rank = 4, kind = "red" } },
	camera = { zoom = 16, pitch = -10 },
	timeline = fight("foe", REACH.ranger, 14, { "Q", "E", "R", "T" }),
}
-- the last blow at a boss, its chest and the plate at the end
O.the_end = {
	seconds = 24, seed = 11, warm = 2,
	hunter = { first = "Remy", class = "fighter", preset = "typicalC", met = true, age = 19 },
	place = { gate = { rank = 3, dungeon = "ruin", boss = true }, ordinary = true, powers = 2 },
	camera = { zoom = 17, pitch = -11 },
	timeline = {
		{ t = -1.4, look = { at = "boss", pitch = -11, pace = 3 } },
		{ t = 0, move = { to = "boss", stop = 6 } },
		{ t = 0.3, admin = { op = "bossPhase", last = true } },
		{ t = 1.2, blows = 5, every = 0.36 },
		{ t = 3.2, blows = 5, every = 0.36 },
	},
}
-- down, and helped up by the party
O.down = {
	seconds = 16, seed = 12, warm = 1.5,
	hunter = { first = "Remy", class = "mage", preset = "typicalC", gender = "f", age = 20 },
	place = { gate = { rank = 3, dungeon = "burrows" }, room = 2, party = { { class = "healer", rank = 3 }, { class = "tanker", rank = 3 } } },
	camera = { zoom = 15, pitch = -12 },
	timeline = {
		{ t = -1, look = { at = "foes", pitch = -12, pace = 3 } },
		{ t = 0, move = { to = "foe", stop = 20 } },
		{ t = 0.8, blows = 3, every = 0.4 },
		{ t = 2.2, admin = { op = "down" } },
		{ t = 9, move = { to = "foe", stop = 20 } },
		{ t = 10, cast = "Q" },
	},
}
return O
