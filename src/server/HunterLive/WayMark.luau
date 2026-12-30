--[[
	WHERE TO GO NOW, inside a Gate: one place for one Hunter, or nothing while there is something to fight. The client
	draws it (client/WayMark): a new player stood in an empty hall and didn't know that the next one was open, that
	the boss had left a chest, or what the pup wanted.

		WayMark.of(D, inst, player, room) -> { at = { x, y, z }, word }?       (Dungeon's view of the Gate: `go`)

	A fork or a group of doors is a choice: nothing points at one of them. The EXIT has a sign of its own: only the way
	there is shown. In a hall with a task of its own (server/HunterLive/DungeonGoals) it is the task's next thing: a
	second Gate's cages stood in an empty hall, and a new player waited for something to come.
]]
local WayMark = {}

local function put(p: Vector3, word: string?): any
	return { at = { math.floor(p.X * 10) / 10, math.floor(p.Y * 10) / 10, math.floor(p.Z * 10) / 10 }, word = word }
end

local function flat(a: any, b: any): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function mine(player: any): any
	local ok, root = pcall(function()
		return player.Character.HumanoidRootPart.Position
	end)
	return ok and root or nil
end
-- the nearest of them that is still to do
local function next_(list: any, key: string, me: any): any
	local best, far = nil, math.huge
	for _, x in list or {} do
		local d = if me then flat(me, x.at) else 0
		if not x[key] and d < far then
			best, far = x.at, d
		end
	end
	return best
end
-- each task's own next thing: a place, and what to do there (nothing where it is a choice)
WayMark.TASKS = {
	pup = function(t: any): (any, string?)
		return t.moundAt, "DIG HERE"
	end,
	seal = function(t: any): (any, string?)
		return t.at, nil
	end,
	source = function(t: any): (any, string?)
		return t.at, nil
	end,
	lamps = function(t: any, me: any): (any, string?)
		return next_(t.lamps, "lit", me), "LIGHT IT"
	end,
	captives = function(t: any, me: any): (any, string?)
		return next_(t.cages, "done", me), "FREE THEM"
	end,
	-- (with some of it taken: more, or the door? theirs to pick)
	hoard = function(t: any, me: any): (any, string?)
		if #(t.piles or {}) > 0 and t.taken >= #t.piles then
			return t.to, "GET OUT"
		end
		return if t.taken == 0 then next_(t.piles, "taken", me) else nil, "TREASURE"
	end,
	carry = function(t: any, _me: any, player: any): (any, string?)
		if t.by then
			return if t.by == player then t.to else nil, "PUT IT HERE"
		end
		return t.at, "PICK IT UP"
	end,
} :: any

WayMark.FIGHTS = { pup = true, seal = true, source = true } -- (there in a fight as well: the place itself matters then)
WayMark.BUSY = 26 -- (with a foe this near, the others wait)

local function busy(room: any, me: any): boolean
	for _, m in room.monsters or {} do
		local p = m.model and m.model.PrimaryPart
		if p and m.hum and m.hum.Health > 0 and flat(p.Position, me) < WayMark.BUSY then
			return true
		end
	end
	return false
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
		local of = WayMark.TASKS[task.id]
		if not of then
			return nil
		end
		local me = mine(player)
		if me and not WayMark.FIGHTS[task.id] and busy(room, me) then
			return nil
		end
		local at, word = of(task, me, player)
		return at and put(at, word) or nil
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
