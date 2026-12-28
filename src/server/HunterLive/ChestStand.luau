--[[
	WHERE A CHEST STANDS AND HOW IT LOOKS (BitLeveling, server). HunterLive/Dungeon decides that there is one,
	who may open it and what is in it; this only puts it there: the right design for its kind and rank
	(Hunter/ChestLooks), its front to the way you come in, its metal a little in the place's own light.

		Stand.chest(inst, at, floorY, big, rare, parent) -> model, body     a Gate's (Dungeon's spawnChest)
		Stand.plain(rank, at, parent) -> model, body                        one by itself (the mod menu's)
		Stand.trap(inst, at, floorY) -> model       what breathes: the room chest of that rank to the last
		                                            nail, but its lid stirs (HunterLive/DungeonTurns)
		Stand.opened(model, player)                 the mark each player's own screen goes by (OpenedBy)
		Stand.id(model) -> number                   its ChestId: a chest's card carries it (server/Opened)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Looks = require((ReplicatedStorage :: any):WaitForChild("LifeSim").Hunter.ChestLooks) :: any

local Stand = {}
local count = 0

-- the way a chest at `at` looks: toward where its room is entered (+Z of the design is its front)
local function facing(inst: any, at: Vector3): CFrame
	local best, far = nil, math.huge
	for _, room in inst.rooms or {} do
		local l = room.layout
		if l and l.center and l.size then
			local dx, dz = math.abs(at.X - l.center.X) - l.size.X / 2, math.abs(at.Z - l.center.Z) - l.size.Y / 2
			local d = math.max(dx, dz)
			if d < far then
				best, far = l, d
			end
		end
	end
	local near = best and (best.near or best.center + Vector3.new(0, 0, best.size.Y / 2))
	local way = if near then Vector3.new(near.X - at.X, 0, near.Z - at.Z) else Vector3.new(0, 0, 1)
	if way.Magnitude < 2 then
		way = Vector3.new(0, 0, 1)
	end
	return CFrame.Angles(0, math.atan2(way.X, way.Z), 0)
end

local function lamp(body: BasePart, color: Color3, range: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = 1.1
	light.Shadows = false
	light.Parent = body
end
local LIGHT: { [string]: Color3 } = { boss = Color3.fromRGB(255, 206, 120), enchanted = Color3.fromRGB(214, 170, 255), hollow = Color3.fromRGB(120, 214, 255), red = Color3.fromRGB(255, 84, 84) }

function Stand.id(model: Instance): number
	return model:GetAttribute("ChestId") :: any
end

local function put(id: string, at: CFrame, o: any): (Model, BasePart)
	count += 1
	local model, body = Looks.stand(id, at, o)
	model:SetAttribute("ChestId", count)
	return model, body
end

function Stand.chest(inst: any, at: Vector3, floorY: number, big: boolean, rare: string?, parent: Instance): (Model, BasePart)
	local rank = math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)
	local id = Looks.kind(big, rare, rank)
	local room = not big and not rare
	local o: any = { name = if big then "BossChest" else "Chest", parent = nil }
	if not rare then
		o.gem = Looks.rankColor(rank)
	end
	if room and rank <= 4 then
		o.trim = Stand.trim(inst, id) -- (iron and steel take the place's light; gold stays gold)
	end
	local model, body = put(id, CFrame.new(at.X, floorY, at.Z) * facing(inst, at), o)
	if not room then
		lamp(body, LIGHT[id] or LIGHT.boss, if id == "boss" then 16 else 13)
	end
	model.Parent = parent
	return model, body
end
-- (a hint of the place: an ice hall's chest is a little colder, a forge's a little warmer)
function Stand.trim(inst: any, id: string): Color3?
	local place = inst.layout and inst.layout.model
	local tint = place and place:GetAttribute("RoomTint")
	if typeof(tint) ~= "Color3" then
		return nil
	end
	for _, ink in Looks.design(id).inks do
		if ink.slot == "trim" then
			return ink.colour:Lerp(tint, 0.16)
		end
	end
	return nil
end

function Stand.plain(rank: number, at: CFrame, parent: Instance): (Model, BasePart)
	return put(Looks.kind(false, nil, rank), at, { name = "TestChest", gem = Looks.rankColor(rank), parent = parent })
end

function Stand.trap(inst: any, at: Vector3, floorY: number): Model
	local rank = math.clamp(math.floor(tonumber(inst.rank) or 1), 1, 6)
	local id = Looks.kind(false, nil, rank)
	local model = put(id, CFrame.new(at.X, floorY, at.Z) * facing(inst, at), { name = "OddChest", gem = Looks.rankColor(rank), trim = if rank <= 4 then Stand.trim(inst, id) else nil })
	model:SetAttribute("Breathes", true)
	model.Parent = Workspace:FindFirstChild("Dungeons") or (inst.layout and inst.layout.model)
	return model
end

function Stand.opened(model: Instance, player: Player)
	pcall(function()
		model:SetAttribute("OpenedBy", (model:GetAttribute("OpenedBy") or ",") .. tostring(player.UserId) .. ",")
	end)
end

return Stand
