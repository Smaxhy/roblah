--[[
	WHO STANDS IN A GATE LOOKS AT YOU AS YOU COME IN (server/HunterLive/Npcs, face). Everything is made
	looking down -Z and a Gate is walked down -Z, so every pack, guardian and boss had its back to the
	door, and a boss's whole arrival was filmed from behind it. On the live server: a monster, a guardian
	and a boss, met from the door and from the side, and a boss of the city's events.
	Run: lune run tests/boss_faces_check
]]
local Rig = require("./scaling_rig")
local process = require("@lune/process")
local rig = Rig.new({ cframe = true, players = 2 })
local env = rig.env
local check, L, S, sim = env.check, env.Loader, env.S, env.sim
local Scaling = L.require(env.shared.Hunter.Scaling)
local Dungeon = L.require(env.server.HunterLive.Dungeon)
local HW = L.require(env.shared.Engine.HunterWorld)
local D = S.HunterLive.dungeons or S.HunterLive.dungeon
local player, session = env.players[1], env.sessions[1]
local other = env.players[2]
local LETTER = Rig.LETTER
local V3 = env.roblox.Vector3
assert(D and D.spawnBoss, "the Gates, live")

local function goIn(rank: number, difficulty: string): any
	local life = rig.dress({ class = "fighter", rank = rank, kind = "weak", sx = 0.5, level = 1 })
	life.year, life.flags.awakened, life.difficulty = 8, true, difficulty
	HW.state(life).mode = if env.pack.difficulties[difficulty].world == "crisis" then "crisis" else "normal"
	local counts = HW.state(life).counts or {}
	HW.state(life).counts = counts
	counts.raids = 5
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = HW.config(env.pack), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = rank })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank, inc.kind = rank, rank, "gate"
	life.pending, life.queue, life.scheduled = nil, {}, {}
	local id = "hw_raid_" .. (if sim.eventsById["hw_raid_" .. string.lower(LETTER[rank])] then string.lower(LETTER[rank]) else LETTER[rank])
	HW.queueCard(sim, life, id, inc, "raider")
	sim:advance(life, sim.newReport(), true)
	local go = nil
	for i, c in sim.eventsById[id].choices do
		go = if c.go then i else go
	end
	sim:choose(life, go, nil)
	assert(life.battle and D.enter(player, session), "in through the Gate")
	return D.of(player)
end
local function roomOf(inst: any, kind: string): any
	for _, r in inst.rooms do
		if r.kind == kind then
			return r
		end
	end
	return inst.rooms[#inst.rooms]
end
local function gone(inst: any)
	for _, r in inst.rooms do
		for _, m in r.monsters or {} do
			pcall(function()
				m.hum.Health = 0
				m.model:Destroy()
			end)
		end
		r.monsters, r.crew = {}, nil
	end
	inst.boss, inst.firstHands = nil, nil
end

local function rootAt(at: any)
	local r = player.Character.HumanoidRootPart
	r.CFrame = env.roblox.CFrame.new(at)
end
local function looks(m: any, to: any): number
	local root = m.model.PrimaryPart
	local way = V3.new(to.X - root.Position.X, 0, to.Z - root.Position.Z)
	local look = root.CFrame.LookVector
	return V3.new(look.X, 0, look.Z).Unit:Dot(way.Unit)
end
local DB = L.require(env.server.HunterLive.DungeonBuilder)
for _, rank in { 3, 5, 6 } do
	local inst = goIn(rank, "normal")
	local hall = roomOf(inst, "boss")
	local c, half = hall.layout.center, hall.layout.size
	local door = hall.layout.near or (c + V3.new(0, 0, half.Y / 2))
	local spots = { ["the door"] = V3.new(door.X, c.Y + 4, door.Z), ["the side"] = V3.new(c.X + half.X * 0.42, c.Y + 4, c.Z + 3) }
	for where, at in spots do
		rootAt(at)
		gone(inst)
		local m = D.spawnInto(inst, hall, hall.layout.bossSpot or c, DB.monstersFor(inst.theme, inst.rank)[1])
		check(looks(m, at) > 0.97, string.format("%s: a monster looks at whoever comes from %s (%.2f)", LETTER[rank], where, looks(m, at)))
		gone(inst)
		D.spawnMid(inst, hall)
		check(looks(inst.boss.m, at) > 0.97, string.format("%s: so does a guardian (%.2f)", LETTER[rank], looks(inst.boss.m, at)))
		gone(inst)
		D.spawnBoss(inst, hall)
		check(looks(inst.boss.m, at) > 0.97, string.format("%s: and the boss, before its scene (%.2f)", LETTER[rank], looks(inst.boss.m, at)))
	end
	-- (nobody near enough to look at: the door)
	rootAt(c + V3.new(0, 4, 2000))
	gone(inst)
	D.spawnBoss(inst, hall)
	check(looks(inst.boss.m, door) > 0.97, string.format("%s: with nobody in the hall it watches the door", LETTER[rank]))
	gone(inst)
	D.leave(player)
end
-- a scene of the city's: the boss turns to those it is shown to
do
	local Npcs = S.HunterLive.npcs
	local at = player.Character.HumanoidRootPart.Position + V3.new(30, 0, -40)
	local m = Npcs.spawnMonster(5, at, nil, "dragonkin", true)
	local E = S.HunterLive.city and S.HunterLive.city.events or (L.HunterLive or {}).events
	if E and E.cine then
		E.cine({ player }, { kind = "worldBoss", body = m.model, at = { at.X, at.Y, at.Z } })
	else
		Npcs.face(m.model, player.Character.HumanoidRootPart.Position)
	end
	check(looks(m, player.Character.HumanoidRootPart.Position) > 0.97, "a boss in the city turns to the people it is shown to" .. (if E and E.cine then "" else " (by hand)"))
end
if env.fails() > 0 then
	print(string.format("\n%d check(s) failed.", env.fails()))
	process.exit(1)
end
print("\nboss_faces_check: all ok")
