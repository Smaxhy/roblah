--[[
	WHERE TO GO NOW, inside a Gate: one place for one Hunter, or nothing while there is something to fight. The client
	draws it (client/WayMark): a new player stood in an empty hall and didn't know that the next one was open, that
	the boss had left a chest, or what the pup wanted.

		WayMark.of(D, inst, player, room) -> { at = { x, y, z }, word }?       (Dungeon's view of the Gate: `go`)

	A fork or a group of doors is a choice: nothing points at one of them. The EXIT has a sign of its own: only the way
	there is shown.
]]
local WayMark = {}

local function put(p: Vector3, word: string?): any
	return { at = { math.floor(p.X * 10) / 10, math.floor(p.Y * 10) / 10, math.floor(p.Z * 10) / 10 }, word = word }
end

function WayMark.of(D: any, inst: any, player: any, room: any): any
	if inst.done then
		if inst.state ~= "won" then
			return nil
		end
		for _, chest in inst.chests or {} do
			if chest.big and player and not chest.opened[player] and chest.model.Parent and chest.body then
				return put(chest.body.Position, "CHEST")
			end
		end
		if inst.ways then
			return nil -- (EXIT and two ways on: a choice, each with a board of its own)
		end
		return inst.exitGate and put(inst.exitGate.Position) or nil
	end
	if not room or not room.layout then
		return nil
	end
	-- a hall's own task (server/HunterLive/DungeonGoals): the pup's mound, the ring to stand in
	local task = room.task
	if room.state == "active" and task and not task.over then
		local at = task.moundAt or ((task.id == "seal" or task.id == "source") and task.at) or nil
		return if at then put(at, if task.moundAt then "DIG HERE" else nil) else nil
	end
	-- (a new move, and a stone one to try it on, DungeonLesson: there first. It has its own words over it)
	local les = inst.lesson
	if les and les.stone and les.who and les.who[player] then
		return put(les.stone.at)
	end
	-- the way on: the next hall waits with its door open
	if inst.state == "cleared" and room.state == "wait" and inst.at > 1 then
		if D.groupLine(inst, room) or D.forkLine(room) then
			return nil
		end
		local L = room.layout
		local near = L.near or L.center
		return put(Vector3.new(near.X, (L.floorY or near.Y - 1) + 5, near.Z), if room.kind == "boss" then "THE BOSS" else "NEXT HALL")
	end
	return nil
end

return WayMark
