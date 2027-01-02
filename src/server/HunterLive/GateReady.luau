--[[
	A GATE'S FIGHT WAITS FOR ITS MONSTERS' MODELS (the server's side; BitLeveling).
	Each player's device makes the models of who waits in a Gate (Hunter/MonsterKit): asked for while they
	walk to it and on the way in (the player's GateKinds attribute). As they are made the client says which
	are there (client/KitDresser: "modelsReady"). A hall's fight starts once everyone in it can see all of
	that hall in full, and never later than HOLD seconds: a slow phone keeps nobody waiting, and what isn't
	there by then stands in its own shapes (never a box, never nothing).

		GateReady.waiting(inst, room, now) -> boolean    asked each step before a hall wakes (server/HunterLive/Dungeon)
		GateReady.kindsOf(inst, room) -> { string }      who waits in that hall, its boss and who the boss brings
		GateReady.told(player, list)                     what their client says it has
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GateReady = {}
GateReady.HOLD = 6 -- seconds a hall waits at most: the first one from when its fight would have started
GateReady.BOSS = 5 -- the same for a boss's hall, from when somebody stands in its door

local has: { [Player]: { [string]: boolean } } = {}

function GateReady.told(player: Player, list: any)
	if type(list) ~= "table" or #list > 120 then
		return
	end
	local set: { [string]: boolean } = {}
	for _, id in list do
		if type(id) == "string" and #id < 60 then
			set[id] = true
		end
	end
	has[player] = set
end

local started = false
local function start()
	if started then
		return
	end
	started = true
	local remotes = (ReplicatedStorage:WaitForChild("LifeSim") :: any):FindFirstChild("Remotes")
	local event = remotes and remotes:FindFirstChild("HunterLive")
	if event then
		event.OnServerEvent:Connect(function(player: Player, action: any, list: any)
			if action == "modelsReady" then
				GateReady.told(player, list)
			end
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		has[player] = nil
	end)
end
task.defer(function()
	pcall(start)
end)

local scenes: any = nil
function GateReady.kindsOf(inst: any, room: any): { string }
	local out: { string } = {}
	local function add(kind: any)
		if type(kind) == "string" and not table.find(out, kind) then
			table.insert(out, kind)
		end
	end
	for _, k in (room and room.kinds) or inst.kinds or {} do
		add(k)
	end
	if room and room.bossId then
		add(room.bossId)
		if scenes == nil then
			local ok, S = pcall(function()
				return require(((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")) :: any).Games.BitLeveling.BossScenes)
			end)
			scenes = if ok then S else false
		end
		local scene = scenes and scenes[room.bossId]
		if type(scene) == "table" then
			add(scene.minion)
			add(scene.kind)
		end
	end
	return out
end

function GateReady.waiting(inst: any, room: any, now: number): boolean
	if not room or room.modelsUp then
		return false
	end
	room.modelsFrom = room.modelsFrom or now
	local most = if room.kind == "boss" then GateReady.BOSS else GateReady.HOLD
	local missing = false
	if now - room.modelsFrom < most then
		room.modelsNeed = room.modelsNeed or GateReady.kindsOf(inst, room)
		for player, st in inst.players do
			-- (only for a device that says what it has, and only for what it was told to make: who it
			-- never heard of, it can't answer for)
			local mine = has[player]
			local asked = if st == "in" and mine then player:GetAttribute("GateKinds") else nil
			if mine and type(asked) == "string" then
				for _, id in room.modelsNeed do
					if not mine[id] and string.find("," .. asked .. ",", "," .. id .. ",", 1, true) then
						missing = true
						break
					end
				end
			end
		end
	end
	if not missing then
		room.modelsUp = true
	end
	return missing
end

return GateReady
