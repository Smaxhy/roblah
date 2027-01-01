--[[ client/Beneath/Anim without a game round it, for tests/system_poses and tests/system_bodies_check ]]
local roblox = require("@lune/roblox")
local Loader = require("./loader")
local CF, V3 = roblox.CFrame, roblox.Vector3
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
local World: any = { CF = CF, V3 = V3, clock = 0, roblox = roblox, Loader = Loader }
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
World.shared = shared
Loader.globals = {
	Instance = roblox.Instance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3,
	CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	warn = print,
	task = { spawn = function() end, delay = function() end, wait = function() return 0 end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function() end }
		elseif name == "Players" then
			return { GetPlayers = function()
				return {}
			end }
		elseif name == "RunService" then
			return { RenderStepped = { Connect = function() end } }
		elseif name == "Workspace" then
			return { GetServerTimeNow = function()
				return World.clock
			end, GetAttribute = function() end }
		end
		return {}
	end },
}
local client = Loader.preload(Loader.node("src/client", "Client", nil))
World.client = client
World.Anim = Loader.require(client.Beneath.Anim)
World.Kit = Loader.require(shared.Hunter.MonsterKit)
-- where each joint is once it is posed: { x, y, z, and the nine of its turn }, studs, the body's floor at 0
function World.frames(design: string, P: any): { [string]: any }
	local B = World.Anim.body(design)
	local W: { [string]: any } = {}
	for _, name in B.order do
		local up = B.up[name]
		W[name] = (if up then W[up] * CF.new(B.at[name] - B.at[up]) else CF.new(B.at[name])) * (P[name] or CF.new())
	end
	return W
end
function World.worlds(design: string, P: any): { [string]: { number } }
	local out = {}
	for name, w in World.frames(design, P) do
		out[name] = { w:GetComponents() }
	end
	return out
end
return World
