--[[
	THE BUILT CITY, FOR TESTS AND PICTURES: what stands in the streets, with the places players own, as one of the looks
	a player can have:
		"mesh"    the world kit's meshes (only which ones: world_gaps_check reads their vertices)
		"solid"   Roblox's own shapes in their place (Hunter/SolidKit: where a place may not build meshes)
		"plain"   the parts alone (far off, or before the kit is there)

		local Scene = require("./city_scene")
		Scene.root, Scene.city, Scene.Map
		Scene.lots("full" | "lite" | "far", owned)      every lot's building; owned: somebody's, else for sale
		Scene.dress(within?, most?)                     Hunter/SolidKit's shapes on what `within(part)` says
]]
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local I = roblox.Instance
local Frames = require("./cframe")
local CF = roblox.CFrame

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
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = Frames, Color3 = roblox.Color3,
	Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange, workspace = workspace,
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	warn = function(...)
		print("  warn", ...)
	end,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Workspace" then
			return workspace
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Scene: any = { shared = shared, server = server, roblox = roblox, Frames = Frames, require = Loader.require }
Scene.WorldKit = Loader.require(shared.Hunter.WorldKit)
Scene.SolidKit = Loader.require(shared.Hunter.SolidKit)
Scene.PlaceLook = Loader.require(shared.Hunter.PlaceLook)
Scene.HomeLook = Loader.require(shared.Hunter.HomeLook)
Scene.Map = Loader.require(server.HunterLive.Map)
Scene.root = workspace
Scene.city = Scene.Map.build(workspace)
-- (setting Position moves the CFrame in the engine; here they are kept apart)
function Scene.settle(root: any)
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and p.CFrame.Position.Magnitude < 1e-6 and p.Position.Magnitude > 1e-6 then
			p.CFrame = CF.new(p.Position) * (p.CFrame - p.CFrame.Position)
		end
	end
end
Scene.settle(Scene.city)

local Assets = Loader.require(shared.Games.BitLeveling.Assets)
local Homes = Loader.require(shared.Games.BitLeveling.Homes)
function Scene.lots(detail: string, owned: boolean?, level: number?): { any }
	local out = {}
	for id, lot in Scene.Map.lots do
		local d = Assets.BY_ID[id]
		local name = if d then d.name elseif Homes[id] then Homes[id].name else id
		local m
		if string.sub(id, 1, 5) == "home_" then
			m = Scene.HomeLook.outside(workspace, lot.at, id, if owned then level or 4 else 1, { detail = detail, name = name, owner = if owned then "ROWAN" else nil, finish = if owned then 3 else 0, sale = if owned then nil else "FOR SALE\n180 million won" }).model
		elseif owned then
			m = Scene.PlaceLook.outside(workspace, lot.at, id, level or 9, { detail = detail, name = name, owner = "ROWAN" }).model
		else
			m = Scene.PlaceLook.fence(workspace, lot.at, { id = id, detail = detail, text = "FOR SALE\n" .. name .. "\n180 million won" })
		end
		Scene.settle(m)
		table.insert(out, m)
	end
	return out
end
function Scene.dress(within: ((any) -> boolean)?, most: number?): number
	Scene.SolidKit.start()
	Scene.SolidKit.most = most or Scene.SolidKit.PROP
	local n = 0
	for _, p in Scene.city:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("WorldRole") and (not within or within(p)) then
			n += Scene.WorldKit.dressOne(p)
		end
	end
	Scene.SolidKit.most = Scene.SolidKit.PROP
	return n
end
return Scene
