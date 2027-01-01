--[[
	A FIGHT TO LOOK AT: a pack in a big hall, a string to its end, and a dodge every way there is. Five seconds each:
		PART=string|left|right|back|through|skill CLASS=fighter|tanker|assassin|ranger|mage|healer RANK=4 \
			lune run tools/ingame/play combat_show OUT
]]
local process = require("@lune/process")
local env = process.env
local class = env.CLASS or "fighter"
local rank = tonumber(env.RANK or "4") :: number
local near = ({ fighter = 5, tanker = 5, assassin = 4.5, ranger = 20, mage = 20, healer = 16 })[class] or 5
local part = env.PART or "string"
local roll, dash = "C", "LeftShift"
local tl: { any } = {
	{ t = -1.6, look = { at = "foes", pitch = -10, pace = 3 } },
	{ t = -1.5, move = { to = "foe", stop = near } },
}
local function away(t: number, go: any, key: string)
	table.insert(tl, { t = t, move = go, long = 0.5 })
	table.insert(tl, { t = t + 0.05, press = key })
	table.insert(tl, { t = t + 0.75, move = { to = "foe", stop = near } })
end
local function blows(t: number, n: number, heavy: boolean?)
	table.insert(tl, { t = t, blows = n, every = 0.36 })
	if heavy then
		table.insert(tl, { t = t + n * 0.36 + 0.06, blow = "heavy" })
	end
end
if part == "string" then
	blows(0.1, 4)
	blows(2, 3, true)
elseif part == "skill" then
	table.insert(tl, { t = 0.2, cast = "Q", tries = 6 })
	table.insert(tl, { t = 2.2, cast = "R", tries = 6 })
else
	local go = ({ left = { side = -1 }, right = { side = 1 }, back = { ahead = -1 }, through = { ahead = 1 } })[part]
	blows(0.05, 2)
	away(1, go, roll)
	blows(2.1, 2)
	away(3.1, go, dash)
end
return {
	seconds = tonumber(env.SECS or "4.6"), seed = tonumber(env.SEED or "31"), warm = 2.4,
	hunter = { first = "Kit", class = class, preset = env.PRESET or "typicalB", monarch = env.MONARCH, tier = if env.MONARCH then 3 else nil, age = 24 },
	place = { gate = { rank = rank, dungeon = env.PLACE or "citadel", layout = "linear" }, room = 2 },
	monsters = { only = true, { id = env.FOE or "grave_knight", rank = rank, at = { { -4, 16 }, { 1, 17 }, { 6, 16 } }, tough = tonumber(env.TOUGH or "2"), hard = 0.5 } },
	camera = { zoom = tonumber(env.ZOOM or "13"), pitch = -11 },
	timeline = tl,
	music = false,
}
