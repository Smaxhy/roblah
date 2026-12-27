--[[
	WHAT THE SERVER BUILDS THAT IS FIRE, WATER OR LIGHT IS NEVER A LIT BOX (client/WorldGlow).
		lune run tests/world_glow_check [table]
	On @lune/roblox instances: a dungeon of every theme (server/HunterLive/DungeonBuilder: halls and a
	boss room) and the red forest (RedForestLand), each part shown to WorldGlow as a client would see it.
	  1. every flame, fall and door of light found is dressed, its box hidden, and a door with no mark is left
	  2. what the server does to a part later (fades it, colours it) goes on working: the part is still there
	  3. what is still a lit upright box afterwards, by name (table: all of them): lamps, signs, windows
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local TABLE = table.find(process.args, "table") ~= nil

local fails, n = 0, 0
local function check(ok: any, what: string)
	n += 1
	if not ok then
		fails += 1
		print("FAILED: " .. what)
	end
end

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local workspace = I.new("Folder")
workspace.Name = "Workspace"
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	workspace = workspace,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return shared
			end }
		elseif name == "Workspace" then
			return workspace
		end
		return setmetatable({}, { __index = function()
			return function() end
		end })
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local DB = Loader.require(server.HunterLive.DungeonBuilder)
local okShipped, errShipped = pcall(Loader.require, client.FxShipped)
check(okShipped, "client/FxShipped loads here (" .. tostring(errShipped) .. ")")
local Glow = Loader.require(client.WorldGlow)

local function ghosted(p: any): boolean
	local m = p:FindFirstChild("Ghost")
	return m ~= nil and m.Scale.Magnitude < 0.01
end
local kinds: { [string]: number } = {}
local left: { [string]: any } = {}
local function look(root: any, where: string)
	for _, p in root:GetDescendants() do
		if p.ClassName ~= "Part" then
			continue
		end
		local k = Glow.kindOf(p)
		local was = p.Transparency
		local got = Glow.dress(p)
		if got then
			kinds[got] = (kinds[got] or 0) + 1
			if got == "cut" then
				check(p.Shape ~= roblox.Enum.PartType.Block and p.Transparency == was, where .. ": " .. p.Name .. " is a " .. got .. " and no box")
				continue
			end
			local rim = p:GetAttribute("Worn") == "rim"
			check(rim or ghosted(p), where .. ": " .. p.Name .. " is dressed and its box is gone")
			check(got == "bulb" or p.Material ~= roblox.Enum.Material.Neon, where .. ": " .. p.Name .. " is no longer Neon under its light")
			check(p.Transparency == was, where .. ": " .. p.Name .. "'s own fade is left to the server")
			local drawn = false
			for _, d in p:GetDescendants() do
				drawn = drawn or d.ClassName == "Beam" or d.ClassName == "ParticleEmitter"
			end
			check(drawn, where .. ": " .. p.Name .. " has something drawn in its place")
			check(Glow.dress(p) == nil, where .. ": " .. p.Name .. " is dressed once")
		elseif (p.Material == roblox.Enum.Material.Neon or p:GetAttribute("WasNeon")) and p.Transparency < 0.9 and p.Shape == roblox.Enum.PartType.Block and p.Size.Magnitude > 1 then
			local s = p.Size
			local L, low = math.max(s.X, s.Y, s.Z), math.min(s.X, s.Y, s.Z)
			local r = left[p.Name] or { n = 0, big = 0, size = "", at = where, known = k ~= nil }
			r.n += 1
			local mid = s.X + s.Y + s.Z - L - low
			if L * mid > r.big then
				r.big, r.size, r.at = L * mid, string.format("%.1fx%.1fx%.1f", L, mid, low), where
			end
			left[p.Name] = r
		end
	end
end

local built = 0
for _, theme in DB.themes do
	local parent = I.new("Folder")
	parent.Parent = workspace
	local ok, err = pcall(function()
		DB.build({ theme = theme, rank = 3, seed = 7, origin = Vector3.new(0, -900, 0), parent = parent, stages = { { kind = "halls" }, { kind = "boss", boss = "orc_warlord" } } })
	end)
	if ok then
		built += 1
		look(parent, theme)
	else
		print("   " .. theme .. ": " .. tostring(err))
	end
	parent:Destroy()
end
check(built >= 30, "the dungeons are built (" .. built .. ")")
do
	local parent = I.new("Folder")
	parent.Parent = workspace
	local ok, err = pcall(function()
		local Ground = Loader.require(server.HunterLive.RedForestLand)
		local B = Loader.require(server.HunterLive.IslandLand).builder(parent, Vector3.new(0, 0, 0))
		Ground.build(B)
		Ground.hall(B)
	end)
	if not ok then
		print("   (the forest's own builder wants more than this rig has: " .. string.sub(tostring(err), 1, 160) .. ")")
	end
	look(parent, "forest")
	parent:Destroy()
end
-- a guild's hall and its lodge: the fire bowls, the hearth, the candles
do
	local parent = I.new("Folder")
	parent.Parent = workspace
	local Place = Loader.require(shared.Hunter.GuildPlace)
	local had = table.clone(kinds)
	for _, kind in { "hall", "lodge" } do
		local plan = Place.build(nil, Vector3.new(0, 0, 0), kind, 3, { crest = roblox.Color3.fromRGB(204, 52, 64), hunts = { "beasts", "fire" } })
		plan.model.Parent = parent
		look(parent, "guild " .. kind)
		plan.model:Destroy()
	end
	check((kinds.fire or 0) - (had.fire or 0) >= 4 and (kinds.bulb or 0) - (had.bulb or 0) >= 9, "a guild's fires burn and its candles glow")
	parent:Destroy()
end
-- every lit part a piece of play makes by name is one of those WorldGlow knows (the city's own signs, strips and
-- windows, and a flag's trim, are lit panes and stay so)
do
	local fs = require("@lune/fs")
	-- (SplitSite: a force field, on the same line as its lit core)
	local PANES = { Trim = true, Bulb = true, ReliefBoat = true, ["Paper lantern"] = true, SplitSite = true }
	local unknown = {}
	local function known(name: string): boolean
		return Glow.KIND[name] ~= nil or Glow.KIND[(string.gsub(name, "%d+$", ""))] ~= nil or PANES[name] == true
	end
	local function read(file: string)
		local src = fs.readFile("src/server/HunterLive/" .. file .. ".luau")
		for line in string.gmatch(src, "[^\n]+") do
			-- (an island's things are lit when they say nothing else)
			local lit = string.find(line, "Material.Neon", 1, true) or (file == "IslandOps" and string.match(line, "^%s*name = ") and not string.find(line, "mat = ", 1, true) and not string.find(line, "clear = 1", 1, true))
			local name = lit and (string.match(line, "name = \"([%w ]+)\"") or string.match(line, "Name ?= ?\"([%w ]+)\"") or string.match(line, "part%([%w%.]*,? ?\"([%w ]+)\"") or string.match(line, "piece%(\"([%w ]+)\""))
			if name and not known(name) then
				table.insert(unknown, file .. ": " .. name)
			end
		end
	end
	for _, file in { "Arena", "BossGames", "Dungeon", "DungeonShift", "GateAccess", "GuildWars", "IslandDuty", "IslandHard", "IslandOps", "NightCrossing", "OffDuty", "RogueHunt", "TrialHalls" } do
		read(file)
	end
	check(#unknown == 0, "a lit part nobody draws as light: " .. table.concat(unknown, ", "))
end
-- the pieces that only come up in play, as the server makes them
local function piece(name: string, size: any, mat: string, clear: number, shape: string?, cf: any?): any
	local p = I.new("Part")
	p.Name, p.Size, p.Material, p.Transparency, p.Anchored = name, size, roblox.Enum.Material[if mat == "WasNeon" then "SmoothPlastic" else mat], clear, true
	if mat == "WasNeon" then
		p:SetAttribute("WasNeon", true) -- (a big one, as Hunter/NeonRule leaves it)
	end
	p.Shape = roblox.Enum.PartType[shape or "Block"]
	p.CFrame = cf or CFrame.new(0, 5, 0)
	p.Parent = workspace
	return p
end
for _, row in {
	{ "ArcSwitch", Vector3.new(3.4, 4, 3.4), "Neon", 0.15, "gem" }, { "Heartstone", Vector3.new(4.4, 4.4, 4.4), "Neon", 0, "gem" }, { "FrontRunner", Vector3.new(4, 5, 4), "Neon", 0, "bulb" }, { "HouseFire", Vector3.new(5, 4, 5), "Neon", 0.2, "fire" },
	{ "TrialSweep", Vector3.new(0.16, 13, 13), "Neon", 0.45, "worn", "Cylinder" }, { "WarPoint3", Vector3.new(0.4, 22, 22), "Neon", 0.55, "worn", "Cylinder" }, { "TrialRing", Vector3.new(0.4, 0.14, 1.9), "Neon", 0, "worn" }, { "TrialLamp", Vector3.new(1.4, 1.6, 1.4), "Neon", 0, "bulb" },
	{ "SignalBell", Vector3.new(3.2, 3, 3.2), "Neon", 0, "bulb", "Ball" }, { "Aurora", Vector3.new(17, 14, 0.32), "WasNeon", 0.68, "curtain" }, { "NestHeart", Vector3.new(8, 11, 8), "Glass", 0.1, "gem", "Ball" },
	{ "Flame", Vector3.new(2.8, 4.6, 2.8), "Neon", 1, "fire" }, { "ColdFlame", Vector3.new(5, 9, 5), "Glass", 0.15, "fire" }, { "TorchFlame", Vector3.new(1.3, 2.2, 1.3), "Neon", 0, "fire" },
	{ "Seal", Vector3.new(22, 17, 1.6), "Glass", 0.35, "curtain" }, { "Bond", Vector3.new(0.5, 0.5, 14), "Neon", 0.3, "worn" }, { "HelpUp", Vector3.new(5, 0.3, 5), "Glass", 0.45, "worn" },
	{ "GoalPit", Vector3.new(60, 0.7, 1.6), "Glass", 0.25, "worn" }, { "PowerCrystal3", Vector3.new(2.6, 6, 2.6), "Neon", 0.1, "gem" }, { "DenCrystal", Vector3.new(3.4, 12, 3.4), "Glass", 0.1, "gem" },
	{ "SplitCore", Vector3.new(9, 4.8, 4.8), "Glass", 0.1, "worn", "Cylinder" }, { "WayOut", Vector3.new(1, 13, 13), "Glass", 0.35, "worn", "Cylinder" }, { "Duty_Crate", Vector3.new(3, 0.3, 3), "Neon", 0.35, "worn" },
	{ "PaperLantern", Vector3.new(4.6, 5.6, 4.6), "WasNeon", 0, "bulb" }, { "Crystal", Vector3.new(4, 11, 4), "WasNeon", 0, "cut" },
	{ "Glow", Vector3.new(3.6, 0.2, 2.2), "Neon", 0.35, "worn" }, { "Lantern", Vector3.new(2.6, 3.6, 2.6), "Neon", 0, "bulb" }, { "Crystal", Vector3.new(2, 7, 2), "Neon", 0, "cut" }, { "WeakPoint2", Vector3.new(3, 3, 3), "Neon", 0.45, "worn", "Ball" },
} do
	local p = piece(row[1], row[2], row[3], row[4], row[6])
	check(Glow.dress(p) == row[5], row[1] .. " in play is drawn as " .. row[5])
	p:Destroy()
end
for _, row in { { "Door", "Neon", 0.4 }, { "Seal", "Slate", 0 }, { "Glow", "SmoothPlastic", 0 }, { "Wall", "Neon", 0 } } do
	local p = piece(row[1], Vector3.new(4, 6, 1), row[2], row[3])
	check(Glow.dress(p) == nil and not p:FindFirstChild("Ghost"), "a " .. row[2] .. " " .. row[1] .. " that isn't one of these is left as it is")
	p:Destroy()
end
do
	local p = piece("Flame", Vector3.new(0.4, 0.8, 0.4), "Neon", 0)
	p.Anchored = false
	check(Glow.dress(p) == nil, "a flame welded to a weapon or a monster is left to it")
	p:Destroy()
end
for _, k in { "fire", "curtain", "worn" } do
	check((kinds[k] or 0) > 0, "the dungeons have some " .. k)
end
local rows = {}
for name, r in left do
	table.insert(rows, { name = name, n = r.n, big = r.big, size = r.size, at = r.at, known = r.known })
	check(not r.known or r.big < 14, name .. " is one of WorldGlow's and was still a lit box (" .. r.size .. ", " .. r.at .. ")")
end
table.sort(rows, function(a, b)
	return a.big * a.n > b.big * b.n
end)
print(string.format("   dressed: %d fire, %d curtains, %d worn, %d gems. Still lit boxes: %d names", kinds.fire or 0, kinds.curtain or 0, kinds.worn or 0, kinds.gem or 0, #rows))
for i = 1, if TABLE then #rows else math.min(10, #rows) do
	local r = rows[i]
	print(string.format("      %-18s %4d  biggest %-16s %s", r.name, r.n, r.size, r.at))
end
print(if fails == 0 then "world_glow_check: all " .. n .. " passed" else "world_glow_check: " .. fails .. " of " .. n .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
