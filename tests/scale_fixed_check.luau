--[[
	A GATE IS AS STRONG AS IT IS, WHOEVER WALKS IN (the owner: "dungeon bosses scale very weird alongside
	the player"). On the live server, in one and the same Gate: a badly geared Hunter with low stats, then
	a perfect build of the same rank and one a rank over it, meet the same monster, elite, mid-boss and
	boss, with the same Health and the same blows, on every difficulty. Then a boss that is up: somebody
	comes in, falls, leaves, comes in on Extreme, and nothing about it moves. And what a real second player
	does add is what the Gate card says.
	Run: lune run tests/scale_fixed_check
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
-- everything it can put in front of you, as it stands: Health and blow of each
local function everything(inst: any): { [string]: { number } }
	gone(inst)
	local out = {}
	local boss = roomOf(inst, "boss")
	local at = boss.layout.center
	local kind = Dungeon.TUNING and L.require(env.server.HunterLive.DungeonBuilder).monstersFor(inst.theme, inst.rank)[1]
	local m = D.spawnInto(inst, boss, at, kind)
	out.monster = { m.hum.MaxHealth, m.def.dmg, m.def.cd }
	gone(inst)
	D.spawnMid(inst, boss)
	m = inst.boss.m
	out["mid-boss"] = { m.hum.MaxHealth, m.def.dmg, m.def.cd }
	gone(inst)
	inst.forceEnchanted, inst.forceRaidBoss = false, false
	D.spawnBoss(inst, boss)
	m = inst.boss.m
	out.boss = { m.hum.MaxHealth, m.def.dmg, m.def.cd, inst.boss.phases }
	return out
end
local function same(a: any, b: any): (boolean, string)
	local bits, ok = {}, true
	for what, x in a do
		for i, n in x do
			if math.abs(n - (b[what][i] or 0)) > 1e-6 * math.max(1, n) then
				ok = false
				table.insert(bits, string.format("%s %.1f against %.1f", what, n, b[what][i] or 0))
			end
		end
	end
	return ok, table.concat(bits, ", ")
end

print("1. the same Gate, a weak Hunter and a strong one")
local only = tonumber(process.args[1] or "")
local list = {}
for _, id in { "easy", "normal", "crisis", "extreme" } do
	for _, rank in if only then { only } else { 2, 5 } do
		local inst = goIn(rank, id)
		check(inst ~= nil, string.format("a %s Gate on %s", LETTER[rank], id))
		local life = inst.hostLife
		local PW = S.HunterLive.power
		local weak, was = everything(inst), PW.lead(session, rank)
		list[id .. rank] = weak
		local bits = {}
		local ok, why = true, ""
		for _, o in { { class = "mage", rank = rank, kind = "best", up = if rank >= 4 then 2 else 0 }, { class = "fighter", rank = math.min(6, rank + 1), kind = "best" } } do
			o.inside = true
			rig.dress(o) -- (the Gate is still the same one: only who stands in it changes)
			inst.hostLife = rig.life
			local strong = PW.lead(session, rank)
			table.insert(bits, string.format("%.0f times as strong", strong / was))
			local fine, how = same(weak, everything(inst))
			if not fine then
				ok, why = false, how
			end
			ok = ok and strong > was * 4
		end
		check(ok, string.format("boss Health %d, a blow %d, for all of them (%s)", weak.boss[1], weak.boss[2], table.concat(bits, ", ")), why)
		inst.hostLife = life

		if id == "normal" then
			print("2. a boss that is up")
			local boss = inst.boss
			local hum, m = boss.m.hum, boss.m
			hum.Health = hum.MaxHealth * 0.6
			local h0, l0, d0 = hum.MaxHealth, hum.Health, m.def.dmg
			local function still(what: string)
				check(hum.MaxHealth == h0 and hum.Health == l0 and m.def.dmg == d0, what .. ": the boss is as it was", string.format("%.0f/%.0f, %.1f", hum.Health, hum.MaxHealth, m.def.dmg))
			end
			inst.players[other] = "in"
			D.group.onEnter(inst, other)
			still("somebody comes in")
			local his = env.sessions[2].profile.Data.life
			his.difficulty = "extreme"
			local level = inst.level
			D.group.harden(inst, other, env.sessions[2])
			still("somebody who plays on Extreme comes in")
			check(inst.level == level, "and the Gate stays on its own difficulty, with its own loot")
			inst.players[other] = "fled"
			still("somebody leaves")
			-- what they do add: opened by two
			local one = weak
			inst.players[other] = "in"
			inst.hostLife = life
			local two = everything(inst)
			check(math.abs(two.boss[1] / one.boss[1] - (1 + Scaling.BOSS.party)) < 0.01 and math.abs(two.monster[1] / one.monster[1] - (1 + Scaling.PARTY.peer)) < 0.01, string.format("a room opened by two: its boss has %.0f%% more Health, the rest %.0f%%, as the Gate card says", (two.boss[1] / one.boss[1] - 1) * 100, (two.monster[1] / one.monster[1] - 1) * 100))
			inst.players[other] = nil
		end
		gone(inst)
		env.setLife(1, life)
		D.abandon(inst)
		life.battle = nil
		env.flush()
	end
end
for _, rank in if only then { only } else { 2, 5 } do
	local e, n, c, x = list["easy" .. rank], list["normal" .. rank], list["crisis" .. rank], list["extreme" .. rank]
	print(string.format("        %s boss: Easy %d, Medium %d, Hard %d, Extreme %d Health", LETTER[rank], e.boss[1], n.boss[1], c.boss[1], x.boss[1]))
end

print("3. nothing in the server asks how strong you are to make a monster")
do
	local fs = require("@lune/fs")
	local bad = {}
	for _, f in fs.readDir("src/server/HunterLive") do
		if string.find(f, "%.luau$") then
			local s = fs.readFile("src/server/HunterLive/" .. f)
			if string.find(s, "PW.lead(", 1, true) and f ~= "Power.luau" then
				table.insert(bad, f)
			end
		end
	end
	check(#bad == 0, "nobody reads a Hunter's strength over their rank", table.concat(bad, ", "))
end
if env.fails() > 0 then
	print(string.format("\n%d check(s) failed.", env.fails()))
	process.exit(1)
end
print("\nA Gate is as strong as it is.")
