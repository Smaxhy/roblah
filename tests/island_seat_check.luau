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
	warn = print,
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
-- (the World kit is there, as in the game: what wears a mesh is held by it)
Loader.globals.game = { GetService = function(_, name)
	return if name == "ReplicatedStorage" then { WaitForChild = function()
		return shared
	end } else {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Land = Loader.require(server.HunterLive.IslandLand)
local GROUND = { Rock = true, Ground = true, CaveFloor = true, SeaBed = true, Water = true, LavaSheet = true } -- (boats and buoys float: the water holds them; crust on lava)
local LOOSE = { Surf = true, FarRock = true, FarHill = true, Daylight = true, Vent = true, CaveRoof = true } -- (a cave's roof is a skin on the rock over it)
local WALL = { HoneyRun = true, Vine = true, WellCell = true, WellMouth = true, GlassFang = true, FangLight = true, CrownGlass = true }
local failures = 0
for _, spec in { { "saltwind", "SaltwindIsland" }, { "jeju", "Jeju" }, { "kettlehorn", "Kettlehorn" } } do
	local M = Loader.require(server.HunterLive[spec[2]])
	M.east = 1500
	local root = I.new("Model")
	local B = Land.builder(root, V3.new(0, 0, 0))
	M.build(B)
	local r = Seat.read(root, function(p)
		return GROUND[p.Name] == true
	end, function(p)
		return LOOSE[p.Name] == true
	end, nil, {
		slab = function(p)
			return p.Name == "Ground"
		end,
		hollow = function(x, z)
			return B.land.roofed(x, z)
		end,
	})
	for k = #r.hanging, 1, -1 do
		local e = r.hanging[k]
		-- (hung from the roof by its cord; a leaf, held at one end; the end of a slope, inside its pad;
		-- what sits on a rock's face: a run of honey, a vine, a cell of the Well, a fang in the roof, and the light at its tip)
		if e.name == "AmberLamp" or e.name == "Fern" or e.name == "Path" and e.gap < 2 or WALL[e.name] then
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
-- the harbour's own pieces, on its deck, over the river
do
	local world = I.new("Folder")
	local deck = nil
	local Harbor = Loader.require(server.HunterLive.IslandHarbor)
	local H = Harbor.install({ S = {}, world = world, Map = { RIVER = { z0 = 0, wall0 = 6, waterY = -6 }, blockCenter = function()
		return V3.new(0, 0, 0)
	end }, Npcs = {} }, { Kit = { board = function() end } }, { data = Loader.require(shared.Games.BitLeveling.IslandArcs) })
	H.fill("saltwind")
	local w = I.new("Part")
	w.Name, w.Size, w.CFrame, w.Parent = "Water", V3.new(400, 1, 400), roblox.CFrame.new(0, -6.5, 200), world
	local r = Seat.read(world, function(p)
		return p.Name == "Water" or p.Name == "DeckPile"
	end, function(p)
		return p.Name == "BoardingPoint"
	end)
	print("THE FERRY HARBOR: " .. r.count .. " pieces")
	for _, e in r.floating do
		print(string.format("  FAIL  floats: %s %.1f at (%.0f, %.1f, %.0f)", e.name, e.gap, e.at.X, e.at.Y, e.at.Z))
	end
	failures += #r.floating
	print((if #r.floating == 0 then "  ok    " else "  FAIL  ") .. "floating: " .. #r.floating)
end
print(if failures == 0 then "island_seat_check: all ok" else "island_seat_check: " .. failures .. " FAILED")
if failures > 0 then
	process.exit(1)
end
