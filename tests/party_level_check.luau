--[[
	TOGETHER, ON THE HARDEST DIFFICULTY ANY OF THEM PLAYS (server/HunterLive/Dungeon's G.harden), on
	the real server with fake players.
		lune run tests/party_level_check
]]

local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Harness = require("./harness")

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end

local h = Harness.boot({ name = "pc", width = 1280, height = 720, inset = 36, touch = false, keyboard = true, mouse = true, gamepad = false }, { seed = 17, live = true })
local Carry = h.require(h.sharedRoot.Engine.Carry)
local Progression = h.require(h.sharedRoot.Hunter.Progression)
local XP = Progression.XP

-- ── 2. live ─────────────────────────────────────────────────────────────────────
-- (the city kept quiet: no crowds, cars, weather, events or opening; the Gate is what's tested)
local hl = h.Config.hunterLive
hl.civilians = 0
hl.traffic = false
hl.cityLife = false
hl.opening = false
hl.firstDelay = 1e9
hl.events = { enabled = false }
local Live = h.require(h.serverRoot.HunterLive)
local S: any = nil
do
	local install = Live.install
	Live.install = function(s, ...)
		S = s
		return install(s, ...)
	end
end
local DB = h.require(h.serverRoot.HunterLive.DungeonBuilder)
-- (the owner's game counts down on the way in and pauses before each room wakes; these checks
-- walk the rooms on a test clock, so the waits are taken out here, as in tests/walked_check)
do
	local Dungeon = h.require(h.serverRoot.HunterLive.Dungeon)
	Dungeon.TUNING.ENTRY_WAIT, Dungeon.TUNING.APPROACH_WAIT = 0, 0
end
local roblox = h.roblox
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local wait = Harness.task.wait

local function pushesTo(player: any, since: number?): { any }
	local out = {}
	for i = (since or 0) + 1, #h.pushes do
		local e = h.pushes[i]
		if e.player == player then
			table.insert(out, e.payload)
		end
	end
	return out
end
local function fxTo(player: any, kind: string, since: number?): { any }
	local out = {}
	for _, d in pushesTo(player, since) do
		if type(d) == "table" and d.fx == kind then
			table.insert(out, d)
		end
	end
	return out
end
local function lastView(player: any): any
	local list = pushesTo(player)
	for i = #list, 1, -1 do
		if type(list[i]) == "table" and type(list[i].dungeon) == "table" then
			return list[i].dungeon
		end
	end
	return nil
end
local function findText(t: any, needle: string, depth: number?): boolean
	if type(t) == "string" then
		return string.find(t, needle, 1, true) ~= nil
	end
	if type(t) ~= "table" or (depth or 0) > 8 then
		return false
	end
	for _, v in t do
		if findText(v, needle, (depth or 0) + 1) then
			return true
		end
	end
	return false
end

local function driver()
	h.require(h.serverRoot).start()
	check(S ~= nil and S.HunterLive ~= nil and S.HunterLive.dungeons ~= nil, "the live city stands up (opts.live), with its Gates")
	if not (S and S.HunterLive and S.HunterLive.dungeons) then
		return
	end
	local D = S.HunterLive.dungeons
	D.forceGoal = "clear" -- (this check is about the group; the goals: tests/gate_goals_check)
	local sim, HW = S.sim, S.Engine.HunterWorld
	local G = D.group

	-- four Hunters: two of the Gate's rank (B), a C-rank and an E-rank
	local RANKS = { "e", "d", "c", "b", "a", "s" }
	local who = {}
	for i, spec in { { "Hana", 501, 4, "fighter" }, { "Jun", 502, 4, "healer" }, { "Ari", 503, 1, "mage" }, { "Tae", 504, 3, "tanker" } } do
		local call, p = h.addPlayer(spec[1], spec[2])
		wait(0.2)
		-- (the client says hello once its opening is over or skipped: the server waits for it)
		call("hello", { openingFinished = true })
		local session = S.sessions[p]
		local life = sim:newLife({ seed = 4100 + i, difficulty = ({ "normal", "extreme", "easy", "crisis" })[i] })
		life.first = spec[1]
		life.age, life.year, life.form = 26, 8, "hunter_" .. RANKS[spec[3]]
		life.flags.awakened, life.flags.licensed = true, true
		life.flags["class_" .. spec[4]] = true
		life.pending, life.queue, life.scheduled = nil, {}, {}
		for _, key in { "strength", "agility", "intelligence", "willpower", "charisma" } do
			life.stats[key] = math.floor(sim:statCap(life, key) * 0.5)
		end
		life.stats.vitality = sim:maxHealthOf(life)
		HW.state(life).mode = "normal"
		session.profile.Data.life = life
		who[i] = { name = spec[1], call = call, p = p, session = session, life = life, rank = spec[3], class = spec[4] }
	end
	local hana, jun, ari, tae = who[1], who[2], who[3], who[4]
	check(HW.playerRank(sim, ari.life) == 1 and HW.playerRank(sim, hana.life) == 4, "the Hunters' ranks (B, B, E, C)")

	print("2. Medium goes in, Extreme and Easy follow")
	for k = 2, 4 do
		hana.call("crewInvite", { userId = who[k].p.UserId })
		who[k].call("crewRespond", { userId = hana.p.UserId, accept = true })
	end
	-- the raid: a B-rank Gate, laid out with a fork
	local layoutFor = DB.layoutFor
	DB.layoutFor = function()
		return "branch"
	end
	local life = hana.life
	local cfg = HW.config(S.Content)
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, minRank = 4 })
	inc.n = (HW.state(life).serial or 0) + 1
	inc.rank, inc.readRank = 4, 4
	HW.queueCard(sim, life, "hw_raid_B", inc, "raider")
	sim:advance(life, sim.newReport())
	local go = nil
	for i, c in sim.eventsById.hw_raid_B.choices do
		if c.go then
			go = i
		end
	end
	local n0 = #h.pushes
	local r0 = hana.call("choose", { index = go })
	DB.layoutFor = layoutFor
	check(r0 and r0.ok and r0.dungeon, "Hana takes the raid, and walks into its Gate", r0 and r0.error)
	wait(0.5)
	local inst = D.of(hana.p)
	check(inst ~= nil and inst.rank == 4 and inst.raid, "a B-rank raid, walked")
	if not inst then
		return
	end
	local defs = sim.pack.difficulties
	check(inst.level == defs.normal and inst.foe == defs.normal.foe, "alone, it is your own difficulty")
	local function sizes(): (number, number, number)
		local hp, dmg, n = 0, 0, 0
		for _, m in inst.rooms[inst.at].monsters or {} do
			if m.hum.Health > 0 then
				hp += m.hum.MaxHealth
				dmg += m.def.dmg
				n += 1
			end
		end
		return hp / math.max(1, n), dmg / math.max(1, n), n
	end
	for _ = 1, 40 do
		if select(3, sizes()) > 0 then
			break
		end
		wait(0.25)
	end
	local hp0, dmg0, n1 = sizes()
	check(n1 > 0, "monsters stand in the first hall", n1)
	check(sim:lootMult(jun.life) == 2 and sim:lootMult(ari.life) == 0.75, "outside, each finds loot at their own difficulty")
	local n2 = #h.pushes
	local re = ari.call("battleJoin", { host = hana.p.UserId, carried = true })
	check(re and re.ok and inst.level == defs.normal, "an Easy life comes in, and it stays on Medium", re and re.error)
	check(sim:lootMult(ari.life) == 1, "with Medium's loot")
	local hp1 = sizes()
	check(math.abs(hp1 - hp0) < 1e-3, "nothing standing changed")
	local rj = jun.call("battleJoin", { host = hana.p.UserId })
	wait(0.2)
	check(rj and rj.ok and inst.level == defs.extreme and inst.foe == defs.extreme.foe, "an Extreme life comes in: Extreme for all of them", rj and rj.error)
	local hp2, dmg2 = sizes()
	check(math.abs(hp2 / hp0 - defs.extreme.foe.hp) < 0.01 and math.abs(dmg2 / dmg0 - defs.extreme.foe.dmg) < 0.01, "and what was standing got up to it", string.format("%.2f %.2f", hp2 / hp0, dmg2 / dmg0))
	check(sim:lootMult(hana.life) == 2 and sim:lootMult(ari.life) == 2, "with 2x loot for all of them")
	local said = 0
	for k = 1, 3 do
		for _, d in fxTo(who[k].p, "story", n2) do
			if string.find(tostring(d.line), "Extreme, as ", 1, true) then
				said += 1
				break
			end
		end
	end
	check(said == 3, "and each of them is told", said)
	check(sim:livesOf(ari.life).total == 2 and sim:livesOf(hana.life).total == 1 and ari.life.difficulty == "easy", "each life keeps its own lives")
	D.leave(jun.p)
	wait(0.2)
	check(inst.level == defs.extreme, "it doesn't get easier when Extreme walks out")
	check(sim:lootMult(jun.life) == 2 and sim:lootMult(ari.life) == 2, "the loot stays the Gate's")
	-- the boss: Extreme's own Health on top
	local foe = defs.extreme.foe
	check(foe.hp * foe.bossHp > 1.3 and foe.pierce > 0.5, "Extreme's bosses have far more Health, and armour stops little of their blows")
	-- and a killing string (server/HunterLive/BossCunning), whole, on the live server
	do
		local m = nil
		for _, x in inst.rooms[inst.at].monsters do
			if D.hpOf(x) > 0 then
				m = x
			end
		end
		local hum = hana.p.Character:FindFirstChildOfClass("Humanoid")
		local boss = { m = m, phase = 2, phases = 3, name = "The Test", nextPattern = math.huge }
		local before = inst.boss
		inst.boss = boss
		wait(9) -- (nothing touches somebody who has only just come in)
		local n3 = #h.pushes
		D.killingString(inst, boss, hana.p, os.clock())
		local worst, last = 0, hum.Health / hum.MaxHealth
		for _ = 1, 65 do
			wait(0.1)
			local now = hum.Health / hum.MaxHealth
			worst = math.max(worst, last - now)
			hum.Health = hum.MaxHealth
			last = 1
		end
		local marks = 0
		for _, d in fxTo(hana.p, "telegraph", n3) do
			marks += if d.source == "boss" then 1 else 0
		end
		inst.boss = before
		check(D.cunningOf(inst) and marks == 6, "a boss on Extreme does its killing string: six marks", marks)
		check(worst > 0.3 and worst <= D.Cunning.KILL.cap + 0.02, string.format("standing still through it takes one big bite, no more (%.0f%% of her Health)", worst * 100))
	end
end

Harness.run(driver, h, nil, 3000)
for _, e in h.errors do
	print("  (harness) " .. tostring(e))
end
print(if failures == 0 then "party_level_check: all ok" else string.format("party_level_check: %d FAILED", failures))
if failures > 0 then
	process.exit(1)
end
