--[[
	WHAT WALKING THE CITY COSTS, STAGE BY STAGE (BitLeveling), on @lune/roblox instances:
	  1. the server's city (server/HunterLive/Map.build): its parts, its instances
	  2. what one client dresses with the world kit (client/KitDresser + Hunter/WorldKit): the
	     units it would dress, the MeshParts it lays, the biggest units; everything vs. what's in
	     reach of a camera (client/KitDresser.RADIUS) and the cap (KitDresser.CAP)
	  3. the menu's city behind the life screens (client/BackdropSkyline), PC and phone
	  4. the data kit (Hunter/KitPack): meshes, vertices, triangles by tier, identical meshes
		lune run tools/perf/city_budget
		lune run tools/perf/city_budget -- --units 20     (the 20 biggest dressing units)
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

local function arg(name: string, default: number): number
	for i, a in process.args do
		if a == name then
			return tonumber(process.args[i + 1]) or default
		end
	end
	return default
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
local WorldKit = Loader.require(shared.Hunter.WorldKit)
local Map = Loader.require(server.HunterLive.Map)
local KitCodec = Loader.require(shared.Hunter.KitCodec)

local function settle(root: Instance)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			local cf = d.CFrame
			local ok, pos = pcall(function()
				return d.Position
			end)
			if ok and pos.Magnitude > 1e-6 and cf.Position.Magnitude < 1e-6 then
				d.CFrame = CFrame.new(pos) * (cf - cf.Position)
			end
		end
	end
end

-- ── 1. the server's city ────────────────────────────────────────────────────
print("1. THE SERVER'S CITY (Map.build)")
local t0 = os.clock()
local city = Map.build(workspace)
settle(city)
local all = city:GetDescendants()
local parts, roled, lights, guis = 0, 0, 0, 0
for _, d in all do
	if d:IsA("BasePart") then
		parts += 1
		if d:GetAttribute("WorldRole") ~= nil then
			roled += 1
		end
	elseif d:IsA("Light") then
		lights += 1
	elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
		guis += 1
	end
end
print(string.format("   %d instances, %d parts (%d with a WorldRole), %d lights, %d surface/billboard guis  (built in %.1fs)", #all, parts, roled, lights, guis, os.clock() - t0))

-- ── 2. what a client dresses ────────────────────────────────────────────────
print("2. WHAT ONE CLIENT DRESSES (KitDresser + WorldKit, every world mesh there)")
-- (the units the old KitDresser made: a WorldRole part's parent, the whole city when its parent is the city)
local units: { [number]: { n: number, meshes: number, name: string, pos: Vector3? } } = {}
local nextUnit = 0
local unitList = {}
local meshesTotal = 0
local pieceCount: { [string]: number } = {}
for _, d in all do
	if d:IsA("BasePart") and d:GetAttribute("WorldRole") ~= nil then
		local pieces = WorldKit.pieces(d)
		local n = if pieces then #pieces else 0
		meshesTotal += n
		if pieces then
			for _, pc in pieces do
				pieceCount[pc.mesh] = (pieceCount[pc.mesh] or 0) + 1
			end
		end
		local parent = d.Parent :: Instance
		-- (@lune/roblox hands back a new reference each time: key a unit by an id on it)
		local key = parent:GetAttribute("_Unit")
		if key == nil then
			nextUnit += 1
			key = nextUnit
			parent:SetAttribute("_Unit", key)
		end
		local u = units[key]
		if not u then
			u = { n = 0, meshes = 0, name = parent and parent:GetFullName() or "?" }
			units[key] = u
			table.insert(unitList, u)
			local count = 0
			for _, x in parent:GetDescendants() do
				if x:IsA("BasePart") then
					count += 1
				end
			end
			u.n = count
		end
		u.meshes += n
	end
end
table.sort(unitList, function(a, b)
	return a.n > b.n
end)
local kinds = 0
for _ in pieceCount do
	kinds += 1
end
print(string.format("   %d dressing units, %d MeshParts laid in all (%d kinds of mesh)", #unitList, meshesTotal, kinds))
local show = arg("--units", 8)
for i = 1, math.min(show, #unitList) do
	local u = unitList[i]
	print(string.format("     %-48s %6d parts scanned, %5d meshes laid in one go", string.sub(u.name, 1, 48), u.n, u.meshes))
end

-- what's in reach of a camera at street level (each part's meshes within R of a spot)
local function reach(at: Vector3, r: number): (number, number)
	local p, m = 0, 0
	for _, d in all do
		if d:IsA("BasePart") and d:GetAttribute("WorldRole") ~= nil then
			if (d.CFrame.Position - at).Magnitude <= r then
				p += 1
				local pieces = WorldKit.pieces(d)
				m += if pieces then #pieces else 0
			end
		end
	end
	return p, m
end
local spawnAt = Map.spawns[1] or Vector3.new(0, 2, 0)
for _, r in { 160, 240, 360, 1024 } do
	local p, m = reach(spawnAt, r)
	print(string.format("   within %4d studs of the spawn: %5d roled parts, %5d meshes", r, p, m))
end

-- ── 3. the menu's backdrop ──────────────────────────────────────────────────
print("3. THE MENU'S CITY (client/BackdropSkyline)")
do
	local ok, err = pcall(function()
		local out = process.exec("lune", { "run", "tools/backdrop/scene", "--", "--takes", "title", "--device", "pc", "--stats", "--out", "/tmp/_cb_sky" })
		for line in string.gmatch(out.stdout, "[^\n]+") do
			if string.find(line, "parts") then
				print("   pc:    " .. line)
				break
			end
		end
		local out2 = process.exec("lune", { "run", "tools/backdrop/scene", "--", "--takes", "title", "--device", "phone", "--stats", "--out", "/tmp/_cb_sky" })
		for line in string.gmatch(out2.stdout, "[^\n]+") do
			if string.find(line, "parts") then
				print("   phone: " .. line)
				break
			end
		end
	end)
	if not ok then
		print("   (couldn't run tools/backdrop/scene: " .. tostring(err) .. ")")
	end
end

-- ── 4. the data kit ─────────────────────────────────────────────────────────
print("4. THE DATA KIT (Hunter/KitPack)")
for _, kitName in { "kit", "world" } do
	local entries = KitCodec.entries(kitName)
	local byTier: { [number]: { n: number, v: number, t: number } } = {}
	local v, t = 0, 0
	local sig: { [string]: number } = {}
	local dupes = 0
	for _, e in entries do
		local tier = e[7] or 0
		local row = byTier[tier] or { n = 0, v = 0, t = 0 }
		byTier[tier] = row
		local ok, mesh = pcall(KitCodec.load, e)
		if ok then
			row.n += 1
			row.v += mesh.nv
			row.t += mesh.nt
			v += mesh.nv
			t += mesh.nt
			local key = KitCodec.signature and KitCodec.signature(mesh) or nil
			if key then
				if sig[key] then
					dupes += 1
				end
				sig[key] = (sig[key] or 0) + 1
			end
		end
	end
	print(string.format("   %-5s %4d meshes, %7d vertices, %7d triangles%s", kitName, #entries, v, t, if KitCodec.signature then string.format(", %d identical to another", dupes) else ""))
	local tiers = {}
	for tier in byTier do
		table.insert(tiers, tier)
	end
	table.sort(tiers)
	for _, tier in tiers do
		local row = byTier[tier]
		print(string.format("         tier %d: %4d meshes, %7d vertices, %7d triangles", tier, row.n, row.v, row.t))
	end
	KitCodec.forget()
end
