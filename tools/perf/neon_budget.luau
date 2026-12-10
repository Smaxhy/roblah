--[[
	HOW MUCH NEON THE PLACES SHOW (BitLeveling), on @lune/roblox instances: the server's city
	(server/HunterLive/Map) and a dungeon of every theme (server/HunterLive/DungeonBuilder, rank 3,
	halls and a boss room). For each: the Neon parts, their glowing area (square studs, by
	Hunter/NeonRule.area: face x opacity x brightness), how many are big surfaces by the rule
	(NeonRule.big; signs and skies are allowed), and the biggest kinds by glow.
		lune run tools/perf/neon_budget
		lune run tools/perf/neon_budget -- --top 12
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("../../tests/loader")
local I = roblox.Instance
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end

local TOP = 8
for i, a in process.args do
	if a == "--top" then
		TOP = tonumber(process.args[i + 1]) or TOP
	end
end

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local workspace = I.new("Folder")
workspace.Name = "Workspace"
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		elseif name == "Workspace" then
			return workspace
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local NeonRule = Loader.require(shared.Hunter.NeonRule)
local Map = Loader.require(server.HunterLive.Map)
local DB = Loader.require(server.HunterLive.DungeonBuilder)

local function shapeOf(p)
	local ok, s = pcall(function()
		return p.Shape
	end)
	return if ok then s else nil
end

local totals = { parts = 0, neon = 0, area = 0, big = 0, sky = 0 }
local function measure(label: string, root: Instance)
	local parts, neon, area, big = 0, 0, 0, 0
	local byName = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
			if d.Material == roblox.Enum.Material.Neon then
				neon += 1
				local a = NeonRule.area(d)
				area += a
				if NeonRule.BACKDROP and NeonRule.BACKDROP[d.Name] then
					totals.sky += a
				end
				local isBig = NeonRule.big(d.Size, d.Color, d.Transparency, shapeOf(d)) and not d:GetAttribute("NeonOK") and not (NeonRule.ACCENT and NeonRule.ACCENT[d.Name])
				if isBig then
					big += 1
				end
				local e = byName[d.Name] or { n = 0, area = 0, big = 0 }
				e.n += 1
				e.area += a
				e.big += if isBig then 1 else 0
				byName[d.Name] = e
			end
		end
	end
	totals.parts += parts
	totals.neon += neon
	totals.area += area
	totals.big += big
	print(string.format("   %-14s %6d parts, %5d Neon, %8.0f glow (sq studs at full), %4d big Neon surfaces", label, parts, neon, area, big))
	return byName
end

local function top(byName)
	local list = {}
	for name, e in byName do
		table.insert(list, { name = name, n = e.n, area = e.area, big = e.big })
	end
	table.sort(list, function(a, b)
		return a.area > b.area
	end)
	for i = 1, math.min(TOP, #list) do
		local e = list[i]
		print(string.format("        %-18s %5d parts %8.0f sq studs  %4d big", e.name, e.n, e.area, e.big))
	end
end

print("THE SERVER'S CITY")
local city = Map.build(workspace)
top(measure("city", city))

print("THE DUNGEONS (every theme, rank 3: halls and a boss room)")
local all = {}
for _, theme in DB.themes do
	local parent = I.new("Folder")
	local ok, err = pcall(function()
		DB.build({ theme = theme, rank = 3, seed = 7, origin = Vector3.new(0, -900, 0), parent = parent, stages = { { kind = "halls" }, { kind = "boss", boss = "orc_warlord" } } })
	end)
	if not ok then
		print("   " .. theme .. ": " .. tostring(err))
		continue
	end
	local byName = measure(theme, parent)
	for name, e in byName do
		local t = all[name] or { n = 0, area = 0, big = 0 }
		t.n += e.n
		t.area += e.area
		t.big += e.big
		all[name] = t
	end
	parent:Destroy()
end
print("   the dungeons' biggest Neon kinds:")
top(all)
print(string.format("ALL: %d parts, %d Neon, %.0f glow (sq studs at full), %d big Neon surfaces", totals.parts, totals.neon, totals.area, totals.big))
print(string.format("     of the glow, %.0f is the dungeons' skies and backdrops; everything else %.0f", totals.sky, totals.area - totals.sky))
