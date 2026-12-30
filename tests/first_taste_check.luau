--[[
	THE FIRST GATE GIVES SOMETHING BIG, and a level means what it says (the real server, one Hunter of
	twelve with a licence and nothing else):
	  1. a slot a level opens, opens then and there; only what an earlier life left waits for years
	  2. the first Gate's boss at half: it stumbles, and the move they have just been given is a great blow on it
	     (server/HunterLive/DungeonLesson.STUMBLE). The Ultimate stays shut till its own Gate
		lune run tests/first_taste_check
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else "  <- " .. tostring(detail)))
	fails += if ok then 0 else 1
end
local rig = Rig.new()
local env = rig.env
local S, sim, HW, P = env.S, env.sim, env.Engine.HunterWorld, rig.P
local CF, Vector3 = env.roblox.CFrame, env.roblox.Vector3
local player, session = rig.player, rig.session
local D = S.HunterLive.dungeons
local First = env.Loader.require(env.server.HunterLive.DungeonFirst)
local Abilities = env.Loader.require(env.shared.Hunter.Abilities)
session.openingFinished = true
D.forceGoal, D.salt = nil, 11

local function twelve(class: string, came: number): any
	local life = rig.dress({ class = class, rank = 1, kind = "typical", level = 1, open = {} }) -- (a new Hunter: no Gate has opened a slot yet)
	life.age, life.traits = 12, {}
	HW.state(life).lv0, HW.state(life).op0 = came, nil -- (what this life was born with: server/HunterLive traitSet)
	return life
end
local function level(n: number)
	session.profile.Data.hlProg.xp = P.totalFor(n)
	env.tick(1.3)
	env.tick(1.3)
end
local function on(slot: string): string?
	return player.Character:GetAttribute("AbilityId" .. slot)
end

print("1. a level opens what it says")
do
	twelve("fighter", 1)
	level(1)
	check(on("Q") and not on("E") and not on("R"), "twelve, level 1: one move")
	-- (a Gate opens a slot now, tests/move_gates_check; these are for somebody who has the levels without the Gates)
	level(6)
	check(on("E") and not on("R"), "level 6 without a Gate: the Move slot, not the Power yet", on("R"))
	level(10)
	check(on("R"), "level 10: the Power slot, at twelve", on("R"))
	check(not on("G"), "and no Ultimate", on("G"))
	twelve("fighter", 40)
	level(40)
	check(not on("R") and not on("G"), "an earlier life's forty levels still wait for the years", on("R"))
	session.profile.Data.life.age = 14
	level(40)
	check(on("R") and not on("G"), "at fourteen the Power slot comes")
	session.profile.Data.life.age = 16
	level(40)
	check(on("G"), "and at sixteen everything")
end

print("2. the first boss stumbles")
local STUMBLE = env.Loader.require(env.server.HunterLive.DungeonLesson).STUMBLE
local function goIn(class: string): any
	local life = twelve(class, 1)
	level(4)
	life.year, life.flags.awakened = 8, true
	HW.state(life).mode = "normal"
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = HW.config(env.pack), mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = 1 })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank, inc.kind = 1, 1, "gate"
	life.pending, life.queue, life.scheduled = nil, {}, {}
	local id = if sim.eventsById.hw_raid_e then "hw_raid_e" else "hw_raid_E"
	HW.queueCard(sim, life, id, inc, "raider")
	sim:advance(life, sim.newReport(), true)
	local go = nil
	for i, c in sim.eventsById[id].choices do
		go = if c.go then i else go
	end
	sim:choose(life, go, nil)
	assert(life.battle and D.enter(player, session), "never got in")
	return D.of(player)
end
local function said(line: string): boolean
	for _, e in env.serverLog.one do
		if type(e.data) == "table" and e.data.fx == "story" and e.data.line == line then
			return true
		end
	end
	return false
end
-- (the client writes it under the boss's bar: client/HunterLive bossOpen)
local function opens(): boolean
	for _, e in env.serverLog.one do
		if type(e.data) == "table" and e.data.fx == "bossOpen" and e.data.press == STUMBLE.slot and not e.data.quiet then
			return true
		end
	end
	return false
end
local function calls(): boolean
	for _, e in env.serverLog.one do
		if type(e.data) == "table" and e.data.fx == "story" and string.find(tostring(e.data.line), "out of the walls", 1, true) then
			return true
		end
	end
	return false
end
-- (the two after it are planned: DungeonFirst.THEN)
do
	local function gate(ids: { string }): any
		local rooms, turns = {}, {}
		for _, id in ids do
			table.insert(rooms, { turn = { id = id } })
			table.insert(turns, id)
		end
		return { rank = 1, rooms = rooms, turns = turns }
	end
	local a, b, c = gate({ "kegs", "statues" }), gate({ "kegs", "gilded" }), gate({ "kegs" })
	local ma, mb, mc = First.after(a, { raids = 1 }), First.after(b, { raids = 2 }), First.after(c, { raids = 3 })
	check(a.rooms[1].turn.id == "runaways" and a.turns[1] == "runaways" and ma == "asleep", "the second Gate has lights to catch, and its boss asleep", ma)
	check(b.rooms[1].turn.id == "kegs" and mb == "hurt", "the third has a gilded one (never two), and its boss hurt", mb)
	check(c.rooms[1].turn.id == "kegs" and mc == nil, "from the fourth on they are dealt")
	local Turns = env.Loader.require(env.server.HunterLive.DungeonTurns)
	for _, plan in First.THEN do
		local mood = false
		for _, m in Turns.MOODS do
			mood = mood or m.id == plan.mood
		end
		check(Turns.DEFS[plan.turn] and Turns.DEFS[plan.turn].ranks[1] == 1 and mood, "and both are real: " .. plan.turn .. ", " .. plan.mood)
	end
end
-- (one new thing at a time: which Gate each idea is new in, DungeonFirst.FROM)
do
	local HW = { state = function(life: any): any
		return life
	end }
	local function gate(raids: number, rank: number?): any
		return { fresh = First.no(HW, { counts = { raids = raids } }, rank or 1) }
	end
	local new = {}
	for idea in First.FROM do
		for n = 0, 3 do
			if First.has(gate(n), idea) then
				new[n + 1] = (new[n + 1] or 0) + 1
			end
		end
	end
	check(new[1] == nil and First.has(gate(1), "powers") and not First.has(gate(1), "leader") and new[3] == new[4], "a first Gate has none of the later ideas, the second the powers, the third all of them", new[1])
	check(First.has(gate(0, 4), "moment") and First.has({}, "leader"), "a Hunter of a higher rank, and any other Gate, has them all")
	local function nth(raids: number): any
		return { nth = First.nth(HW, { counts = { raids = raids } }, 1) }
	end
	check(not First.has(nth(1), "friend") and not First.has(nth(2), "coins") and First.has(nth(3), "friend") and First.has(nth(40), "coins") and First.has({}, "coins"), "coins to find and somebody at rest: from the fourth Gate on")
end
for _, class in { "fighter", "healer" } do
	table.clear(env.serverLog.one)
	local inst = goIn(class)
	check(inst.maiden, class .. ": their first Gate")
	check(inst.fresh == 1 and not inst.powers and player.Character:GetAttribute("NewHunter") == 1, "nothing in it that is new in a later one, and their screen knows", player.Character:GetAttribute("NewHunter"))
	local root = player.Character:FindFirstChild("HumanoidRootPart")
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	local seen = false
	for _ = 1, 600 do
		hum.Health = hum.MaxHealth
		local room = inst.rooms[inst.at]
		if not seen and inst.at == 1 and room.state == "active" and #room.monsters > 0 then
			-- (the first blow of a life: they are seen at once and come at a run, not asleep at the far wall)
			seen = true
			local near, far, asleep = math.huge, 0, 0
			local from = inst.layout.entry.Position
			for _, m in room.monsters do
				local d = (Vector3.new(m.home.X, from.Y, m.home.Z) - from).Magnitude
				near, far = math.min(near, d), math.max(far, d)
				asleep += if m.unaware then 1 else 0
			end
			check(near >= 14 and near <= 50 and far <= 65 and asleep == 0, "the first ones stand near the way in, awake", string.format("%.0f to %.0f studs, %d asleep", near, far, asleep))
		end
		if room.kind == "boss" and inst.boss and room.state == "active" and not room.holdUntil then
			break
		end
		if room.state == "active" and room.kind ~= "boss" then
			for _, m in table.clone(room.monsters) do
				m.hum.Health = 0
			end
			-- (what the hall asks for is DungeonGoals' own check's: here it is taken as done)
			if room.task then
				room.task.over = true
			end
		end
		root.CFrame = if not seen then inst.layout.entry else CF.new(room.layout.center.X, (room.layout.floorY or root.CFrame.Position.Y - 3) + 3, room.layout.center.Z)
		env.tick(0.1)
	end
	local boss = inst.boss
	check(seen, "the first hall was seen")
	check(boss ~= nil, "the boss is up", inst.at)
	if not boss then
		D.leave(player)
		continue
	end
	check(not on("G"), "no Ultimate as it starts", on("G"))
	boss.m.hum.Health = boss.m.hum.MaxHealth * 0.29 -- (its second phase: the boss's own mark, 0.5 to 0.3)
	local t0 = env.now()
	while not opens() and env.now() - t0 < 15 do
		hum.Health = hum.MaxHealth
		env.tick(0.1)
	end
	check(opens() and (boss.m.exposedUntil or 0) - env.now() > STUMBLE.secs - 0.5, string.format("at half it stumbles, stands open and that is said (%.1f s)", env.now() - t0))
	check(not calls(), "and nothing else is said in that moment: which button it is came two seconds late")
	check(on("E") ~= nil and not on("G"), "with the move of this Gate in hand, and no Ultimate lent", on("G"))
	local moment, crown = inst.game ~= nil or inst.gameAt ~= nil, false
	for _, room in inst.rooms do
		crown = crown or room.formation ~= nil and (room.formation.crowned == true or not room.formation.simple)
	end
	check(not moment and not crown, "no circle of runes at half, no crown in any hall")
	local bp = boss.m.model.PrimaryPart.CFrame.Position
	root.CFrame = CF.new(bp.X, root.CFrame.Position.Y, bp.Z + 6)
	env.tick(0.1)
	local was = boss.m.hum.Health
	local function press(): number
		local had = boss.m.hum.Health
		env.serverLog.onServer(player, "skill", { slot = "E", aim = { bp.X, bp.Y, bp.Z } })
		for _ = 1, 12 do
			hum.Health = hum.MaxHealth
			env.tick(0.1)
		end
		return (had - math.max(0, boss.m.hum.Health)) / boss.m.hum.MaxHealth
	end
	local took = press()
	check(took >= 0.1 and took <= 0.3, string.format("E on it takes %d%% of the boss with it", took * 100), took)
	local again = press()
	check(again < took - 0.08, "once: the next is an E like any other", again)
	check(not boss.floorAwake and boss.m.hum.Health < was and not said("Your sixth Gate makes your Ultimate yours to keep."), "and nothing is given that is taken away again")
	-- (the boss, and whoever came in with it)
	for _ = 1, 100 do
		for _, m in table.clone(inst.rooms[inst.at].monsters) do
			if D.hpOf(m) > 0 then
				m.hum.Health = 0
			end
		end
		hum.Health = hum.MaxHealth
		env.tick(0.1)
		if inst.done then
			break
		end
	end
	check(inst.done, "the Gate ends as ever", inst.state .. " hall " .. inst.at .. " " .. tostring(inst.rooms[inst.at].state) .. " boss " .. D.hpOf(boss.m))
	D.leave(player)
	env.tick(1)
end
do
	local broke = 0
	for _, w in env.warnings do
		broke += if string.find(w, ":%d+: ") then 1 else 0
	end
	check(broke == 0, string.format("nothing broke in the server (%d)", broke), env.warnings[1])
end
print(if fails == 0 then "\nfirst_taste_check: all ok" else string.format("\nfirst_taste_check: %d FAILED", fails))
process.exit(if fails == 0 then 0 else 1)
