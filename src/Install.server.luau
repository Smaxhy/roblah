--[[
	LifeSim Kit installer.

	Put the whole LifeSimKit folder inside ServerScriptService and press Play.
	On start this script:
	  1. puts what players need of Shared into ReplicatedStorage.LifeSim (Server/ServerKeep)
	  2. gives every player a copy of the Client script (UI)
	  3. starts the Server module (saves + game logic)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local kit = script.Parent

-- Only one copy may run. A second copy (for example, the kit imported into
-- Undermere.rbxlx, which already has it) would otherwise tear down the first.
if ReplicatedStorage:GetAttribute("LifeSimKitRunning") then
	warn(
		"[LifeSim] There are two copies of LifeSimKit. Delete the extra one at "
			.. kit:GetFullName()
			.. ". This copy will not run."
	)
	return
end
ReplicatedStorage:SetAttribute("LifeSimKitRunning", kit:GetFullName())

if not kit:IsDescendantOf(game:GetService("ServerScriptService")) then
	warn(
		"[LifeSim] LifeSimKit should be inside ServerScriptService, but it's in "
			.. (if kit.Parent then kit.Parent:GetFullName() else "nothing")
			.. ". It still runs, but drag it into ServerScriptService so players can't see the server code."
	)
end

local shared = kit:FindFirstChild("Shared")
if shared then
	local existing = ReplicatedStorage:FindFirstChild("LifeSim")
	if existing then
		existing:Destroy()
	end
	shared.Name = "LifeSim"
	-- (the models' data stays with the server, 17 MB that nobody has to wait for: each player is sent
	-- what they meet, when they meet it. If it can't be put away, it goes with the rest, as before)
	local okParts, whyParts = pcall(function()
		(require(kit:WaitForChild("Server"):WaitForChild("ModelParts")) :: any).start(shared)
	end)
	if not okParts then
		warn("[LifeSim] the models' data goes to everybody at once: " .. tostring(whyParts))
	end
	-- (and what only the server reads: the cards, the rules of a life. The server keeps the whole tree
	-- in ServerStorage and reads that one; players get the rest. If that fails, all of it is sent)
	local public = shared
	local okKeep, whyKeep = pcall(function()
		public = (require(kit:WaitForChild("Server"):WaitForChild("ServerKeep")) :: any).split(shared)
	end)
	if not okKeep then
		warn("[LifeSim] the server's own modules go to everybody too: " .. tostring(whyKeep))
	end
	-- (how many pieces there are to wait for: a player's game starts once they're all there)
	public:SetAttribute("Pieces", #public:GetDescendants())
	public.Parent = ReplicatedStorage
end

local Config = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Config"))

if Config.disableCharacters then
	Players.CharacterAutoLoads = false
	for _, player in Players:GetPlayers() do
		if player.Character then
			player.Character:Destroy()
		end
	end
end

local clientTemplate = kit:WaitForChild("Client")
clientTemplate:SetAttribute("Pieces", #clientTemplate:GetDescendants())

local function giveClient(player: Player)
	local playerGui = player:WaitForChild("PlayerGui")
	if playerGui:FindFirstChild("LifeSimRuntime") or playerGui:FindFirstChild("LifeSimClient") then
		return
	end
	local client = clientTemplate:Clone()
	client.Name = "LifeSimClient"
	-- Roblox clears loose PlayerGui scripts on character spawn. Keep a single client
	-- alive for the lifetime of the connection, including repeated city visits.
	local runtime = Instance.new("ScreenGui")
	runtime.Name = "LifeSimRuntime"
	runtime.ResetOnSpawn = false
	client.Parent = runtime
	runtime.Parent = playerGui
end

Players.PlayerAdded:Connect(giveClient)
for _, player in Players:GetPlayers() do
	task.spawn(giveClient, player)
end

require(kit:WaitForChild("Server")).start()
