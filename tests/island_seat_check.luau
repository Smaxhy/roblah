--[[
	NOTHING ON THE ARC ISLANDS FLOATS: every piece's real corners against the ground under them
	(tests/seat.luau). No houses in the air, no gap under a wall, no foot over a ledge.
		lune run tests/island_seat_check [all]     (all: list every one)
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local Seat = require("./seat")
local I, V3 = roblox.Instance, roblox.Vector3
Loader.globals = {
	Instance = I, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, UDim = roblox.UDim, UDim2 = roblox.UDim2,
	Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = require("./cframe"), Color3 = roblox.Color3, Enum = roblox.Enum,
	warn = print, game = { GetService = function() return {} end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Land = Loader.require(server.HunterLive.IslandLand)
local GROUND = { Rock = true, Ground = true, CaveFloor = true, SeaBed = true, Water = true } -- (boats and buoys float: the water holds them)
local LOOSE = { Surf = true, FarRock = true, Vent = true, CaveRoof = true } -- (a cave's roof is a skin on the rock over it)
local failures = 0
for _, spec in { { "saltwind", "SaltwindIsland" }, { "jeju", "Jeju" } } do
	local M = Loader.require(server.HunterLive[spec[2]])
	M.east = 1500
	local root = I.new("Model")
	local B = Land.builder(root, V3.new(0, 0, 0))
	M.build(B)
	local r = Seat.read(root, function(p)
		return GROUND[p.Name] == true
	end, function(p)
		return LOOSE[p.Name] == true
	end)
	for k = #r.hanging, 1, -1 do
		local e = r.hanging[k]
		if e.name == "AmberLamp" or e.name == "Path" and e.gap < 2 then -- (hung from the roof by its cord; the end of a slope, inside its pad)
			table.remove(r.hanging, k)
		end
	end
	print(string.upper(spec[1]) .. ": " .. r.count .. " pieces")
	for _, what in { "floating", "hanging" } do
		local list = r[what]
		local by = {}
		for _, e in list do
			local k = e.part.Parent.Name .. "/" .. e.name
			by[k] = by[k] or { n = 0, worst = 0, at = nil }
			by[k].n += 1
			if e.gap >= by[k].worst then
				by[k].worst, by[k].at = e.gap, e.at
			end
		end
		print((if #list == 0 then "  ok    " else "  FAIL  ") .. what .. ": " .. #list)
		failures += #list
		local rows = {}
		for k, b in by do
			table.insert(rows, string.format("          %-28s %4d  worst gap %.1f at (%.0f, %.0f, %.0f)", k, b.n, b.worst, b.at.X, b.at.Y, b.at.Z))
		end
		table.sort(rows)
		print(table.concat(rows, "\n"))
	end
	root:Destroy()
end
print(if failures == 0 then "island_seat_check: all ok" else "island_seat_check: " .. failures .. " FAILED")
if failures > 0 then
	process.exit(1)
end
