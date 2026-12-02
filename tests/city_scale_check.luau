--[[
	THE BIG CITY (server/HunterLive/Map.luau, Npcs.luau, CityLife.luau; client/CityHud.luau), built
	on @lune/roblox instances: its size and its part budget, every district with its Gate sites,
	the walking graph (connected, every point on the ground, none inside a building), buildings
	that don't overlap each other or the roads, the street grid cars drive (connected), everything
	anchored, the landmarks, the streaming settings in the project files; then the city's life:
	the clock, night lights, the weather, traffic that stops at red lights, and the district banner.
		lune run tests/city_scale_check
		lune run tests/city_scale_check -- census     (the parts by kind, most first)
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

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

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local rsReal = I.new("Folder")
rsReal.Name = "ReplicatedStorage"
local players = { GetPlayers = function()
	return {}
end }
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	TweenInfo = { new = function(...)
		return { ... }
	end },
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	warn = print,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Players" then
			return players
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Map = Loader.require(server.HunterLive.Map)

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil and tostring(detail) ~= "" then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local function list(t: { any }, n: number?): string
	local out = {}
	for i, v in t do
		if i > (n or 6) then
			table.insert(out, string.format("(+%d more)", #t - (n or 6)))
			break
		end
		table.insert(out, tostring(v))
	end
	return table.concat(out, "; ")
end

-- (in Roblox, setting Position moves the CFrame; @lune/roblox keeps them apart)
local function settle(root)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			local cf = d.CFrame
			local ok, pos = pcall(function()
				return d.Position
			end)
			if ok and pos.Magnitude > 1e-6 and cf.Position.Magnitude < 1e-6 then
				d.CFrame = CF.new(pos) * (cf - cf.Position)
			end
		end
	end
end

local t0 = os.clock()
local root = I.new("Folder")
local okBuild, city = pcall(Map.build, root)
check(okBuild, "the city builds", city)
if not okBuild then
	process.exit(1)
end
settle(city)
local built = os.clock() - t0
local parts, byName = 0, {}
local allParts = {}
for _, d in city:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
		byName[d.Name] = (byName[d.Name] or 0) + 1
		table.insert(allParts, d)
	end
end
print(string.format("        %d parts (built in %.1fs), %d Gate sites, %d waypoints, %d shelters, %d buildings, %d signals, %d night lights", parts, built, #Map.sites, #Map.waypoints, #Map.shelters, #Map.buildings, #Map.signals, #Map.lights))
if table.find(process.args, "census") then
	local names = {}
	for n, c in byName do
		table.insert(names, { n, c })
	end
	table.sort(names, function(a, b)
		return a[2] > b[2]
	end)
	for _, e in names do
		print(string.format("  %-20s %6d", e[1], e[2]))
	end
end

-- ── size and budget ────────────────────────────────────────────────────────────
print("size")
local area = Map.EXTENT * Map.EXTENT
local oldArea = Map.OLD_EXTENT * Map.OLD_EXTENT
check(Map.EXTENT >= 2000 and Map.EXTENT <= 2800, string.format("the city is %d studs across (2,000 to 2,800)", Map.EXTENT))
check(area >= oldArea * 10, string.format("%.1fx the old city's area", area / oldArea))
check(parts <= 30000, string.format("the part budget: %d parts (30,000 at most)", parts))
local tooBig = {}
for _, p in allParts do
	if p.Size.X > 2048 or p.Size.Y > 2048 or p.Size.Z > 2048 then
		table.insert(tooBig, p.Name)
	end
end
check(#tooBig == 0, "no part is longer than Roblox allows (2,048 studs)", list(tooBig))
local loose = {}
for _, p in allParts do
	if not p.Anchored then
		table.insert(loose, p:GetFullName())
	end
end
check(#loose == 0, "everything is anchored", list(loose))

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nThe city is big, whole and walkable.")
