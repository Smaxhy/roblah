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
-- a C-rank healer and a C-rank tanker in an ordinary hall, alone
O.hall_healer = {
	seconds = 15, seed = 12,
	hunter = { first = "Juno", class = "healer", preset = "typicalC", gender = "f", age = 20 },
	place = { gate = { rank = 3, dungeon = "jungle", layout = "linear" }, room = 2 },
	camera = { zoom = 15, pitch = -12 },
	timeline = fight("foe", REACH.healer, 15, { "Q", "E", "R", "T" }),
}
O.hall_tanker = {
	seconds = 15, seed = 8,
	hunter = { first = "Odell", class = "tanker", preset = "typicalC", age = 22 },
	place = { gate = { rank = 3, dungeon = "warcamp", layout = "linear" }, room = 2 },
	camera = { zoom = 15, pitch = -12 },
	timeline = fight("foe", REACH.tanker, 15, { "Q", "E", "R", "T" }),
}
-- three of them in a hall: which one is you, and whose number is that
O.party_three = {
	seconds = 15, seed = 14,
	hunter = { first = "Isha", class = "fighter", preset = "typicalC", gender = "f", age = 21 },
	place = { gate = { rank = 3, dungeon = "crypt", layout = "linear" }, room = 3, party = { { class = "tanker", rank = 3 }, { class = "mage", rank = 3 } } },
	camera = { zoom = 16, pitch = -13 },
	timeline = fight("foe", REACH.fighter, 15, { "Q", "E", "R", "T" }),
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
-- beside the nearest of them: the menu starts what goes on, this walks the Hunter there at once
local function goNear(K: any, far: number, boss: boolean?)
	local V3 = K.h.roblox.Vector3
	local best, bd = nil, math.huge
	local r = K.body()
	for _, m in K.HL.npcs.monsters do
		pcall(function()
			local p = m.model.PrimaryPart.CFrame.Position
			local d = (p - r.CFrame.Position).Magnitude - (if m.boss or m.worldBoss or m.raidBoss then 1e6 else 0)
			if m.hum.Health > 0 and d < bd and (not boss or m.boss or m.worldBoss or m.raidBoss) then
				best, bd = p, d
			end
		end)
	end
	if not best then
		print("  nobody to go to")
		return
	end
	local from = best - V3.new(0, 0, -far)
	local hit = K.h.Loader.globals.TestRaycast(from + V3.new(0, 40, 0), V3.new(0, -90, 0), nil)
	local at = if hit then hit.Position + V3.new(0, 3, 0) else from
	local CF = K.h.roblox.CFrame
	K.me.Character:PivotTo(CF.new(at) * CF.Angles(0, math.atan2(at.X - best.X, at.Z - best.Z), 0)) -- (facing it)
	K.h.wait(0.6)
end
-- a Red Gate's forest
O.red_gate = {
	seconds = 14, seed = 9,
	hunter = { first = "Juno", class = "ranger", preset = "typicalB", gender = "f", age = 23 },
	place = { gate = { rank = 4, kind = "red" }, setup = function(K: any)
		goNear(K, 30)
	end },
	camera = { zoom = 16, pitch = -10 },
	timeline = fight("foe", REACH.ranger, 14, { "Q", "E", "R", "T" }),
}
local function bossChest(K: any): any
	local inst = K.HL.dungeons.of(K.me)
	for _, c in inst and inst.chests or {} do
		if c.big then
			return c
		end
	end
	return { body = K.body() }
end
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
		-- (its pack fights on; then they are down too, and the boss's chest is yours)
		{ t = 8, move = { to = "foe", stop = 5 } },
		{ t = 9.5, call = function(K)
			for _, f in K.foes() do
				f.m.hum.Health = 0
			end
		end },
		{ t = 13, move = { to = function(K)
			return bossChest(K).body.CFrame.Position
		end, stop = 7 } },
		{ t = 13, look = { at = function(K)
			return bossChest(K).body.CFrame.Position
		end, pitch = -12, pace = 3 } },
		{ t = 16, call = function(K)
			K.HL.dungeons.openChest(bossChest(K), K.me)
		end },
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
-- a Gate breaks in the street, by day
O.street = {
	seconds = 14, seed = 17, warm = 2,
	hunter = { first = "Isha", class = "fighter", preset = "typicalC", gender = "f", age = 17 },
	place = { setup = function(K: any)
		K.h.admin({ op = "liveEvent", kind = "break", rank = 2 })
		K.h.wait(6)
		goNear(K, 26)
	end },
	camera = { zoom = 15, pitch = -12 },
	timeline = fight("foe", 5, 14, { "Q", "E", "R" }),
}
-- the last fight on an island
O.isle_boss = {
	seconds = 14, seed = 19, warm = 2,
	hunter = { first = "Odell", class = "fighter", preset = "typicalA", met = true, age = 27 },
	place = { setup = function(K: any)
		K.h.admin({ op = "isle", arc = "saltwind", act = 4 })
		for _ = 1, 120 do
			K.h.wait(1)
			local R = K.HL.arcs.islands
			local up = false
			pcall(function()
				up = R.run.ops.bossUp() and not R.run.ops.acts.filming()
			end)
			if up then
				break
			end
		end
		K.h.wait(2)
		goNear(K, 34, true)
		-- (she is a crew's fight: this one stands for eight, so that they last as long as the film)
		local hum = K.me.Character:FindFirstChildOfClass("Humanoid")
		hum.MaxHealth *= 5
		hum.Health = hum.MaxHealth
	end },
	camera = { zoom = 20, pitch = -9 },
	timeline = fight("boss", 9, 14, { "Q", "E", "R", "T", "G" }),
}
return O
