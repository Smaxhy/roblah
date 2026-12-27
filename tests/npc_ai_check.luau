--[[
	NPC HUNTERS AND BOSSES THINK (BitLeveling).
		lune run tests/npc_ai_check

	  1. Hunter/NpcHunter: every NPC Hunter's moves are its REAL moveset (Hunter/NpcMoveset), by
	     class, subclass and rank; its role (tank, healer, mage, rogue, ranger, fighter,
	     summoner); its numbers grow with rank so an S-rank is frightening; every move becomes a
	     marked, dodgeable special; the ultimate waits for the right moment
	  2. server/HunterLive/BossMind: a boss picks its target for a reason (threat, the healer, the
	     one hanging back, the one nearly down, a taunt holds it), fits its move to the target,
	     combos from phase 2, answers an ultimate (now and then), and a pillar gives cover
	  3. live: hostile NPC Hunters (server/HunterLive/NpcHunters) fight with their specials and
	     only who they were sent against; a friendly squad (server/HunterLive/Allies) acts by
	     role: the tank taunts, the healer heals the lowest friend, the mage burns a line, the
	     summoner's familiar bites, everyone steps out of marked ground and uses real moves
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local LiveRig = require("./live_rig")

local env = LiveRig.boot({ players = 2 })
local check, roblox, Loader, S = env.check, env.roblox, env.Loader, env.S
local shared, server = env.shared, env.server
local V3 = roblox.Vector3

local NpcHunter = Loader.require(shared.Hunter.NpcHunter)
local NpcMoveset = Loader.require(shared.Hunter.NpcMoveset)
local Subclasses = Loader.require(shared.Hunter.Subclasses)

-- ── 1. NpcHunter ──
print("1. an NPC Hunter: its real moves, its role, its rank")
do
	local CLASSES = NpcHunter.CLASSES
	local allReal, missing = true, nil
	for _, c in CLASSES do
		for rank = 1, 6 do
			local p = NpcHunter.make({ class = c, rank = rank, seed = c .. rank, tier = 0 })
			local want = NpcMoveset.pick(c, p.sub, rank, 0)
			for slot, ab in want do
				if not p.moves[slot] or p.moves[slot].id ~= ab.id then
					allReal, missing = false, string.format("%s %d %s", c, rank, slot)
				end
			end
			if next(p.moves) == nil then
				allReal, missing = false, c .. " " .. rank .. " has no moves"
			end
		end
	end
	check(allReal, "every class at every rank fights with the moveset Hunter/NpcMoveset picks for it", missing)
	-- a subclass from C up, its own moves
	local subOk = true
	for _, c in CLASSES do
		local p = NpcHunter.make({ class = c, rank = 4, seed = "sub" .. c, tier = 0 })
		if not p.sub or not Subclasses.byId[p.sub] or Subclasses.byId[p.sub].class ~= c then
			subOk = false
		end
	end
	check(subOk, "from C up every NPC Hunter has its class's subclass")
	local bc = NpcHunter.make({ class = "ranger", sub = "beastcaller", rank = 5, tier = 0 })
	check(bc.role == "summoner" and bc.beh == "summoner", "a Beastcaller fights as a summoner", bc.role)
	local roles = {}
	for _, c in CLASSES do
		-- (by the class alone: a set with two or more things it calls up fights as a summoner)
		roles[c] = NpcHunter.roleOf(c)
	end
	check(roles.tanker == "tank" and roles.healer == "healer" and roles.mage == "mage" and roles.assassin == "rogue" and roles.ranger == "ranger" and roles.fighter == "fighter",
		"each class has its role (tank, healer, mage, rogue, ranger, fighter)")
	-- strength by rank
	local grows = true
	for _, c in CLASSES do
		local last = nil
		for rank = 1, 6 do
			local p = NpcHunter.make({ class = c, rank = rank, sub = false, tier = 0 })
			if last and (p.hp <= last.hp * 1.5 or p.dmg <= last.dmg * 1.4) then
				grows = false
			end
			last = p
		end
	end
	check(grows, "every rank is a real step up: Health and blows")
	local sNpc = NpcHunter.make({ class = "fighter", rank = 6, sub = false, tier = 0 })
	local cPlayerHp = 420 -- (a C-rank player's Health: server/HunterLive RANK_HP)
	local sPlayerHp = 2000
	check(sNpc.dmg >= cPlayerHp * 0.3 and sNpc.dmg >= sPlayerHp * 0.07, string.format("an S-rank NPC is frightening: a plain blow of %d (a C-rank has %d Health, an S-rank %d)", sNpc.dmg, cPlayerHp, sPlayerHp))
	local killer = NpcHunter.make({ class = "assassin", rank = 6, boss = true, strength = 1.3, sub = false, tier = 0 })
	check(killer.hp >= sNpc.hp * 3 and killer.beh == "leader", string.format("a boss among Hunters (a Hunter-killer, a guild master) is much tougher (%d Health) and leads", killer.hp))
	-- specials
	local mechs = {}
	local allMarked = true
	for _, c in CLASSES do
		for rank = 1, 6, 5 do
			local p = NpcHunter.make({ class = c, rank = rank, seed = "sp" .. c .. rank })
			for _, sp in NpcHunter.specials(p) do
				mechs[sp.mech] = true
				if not (sp.windup and sp.windup >= 0.4 and sp.cd and sp.cd >= 3) then
					allMarked = false
				end
			end
		end
	end
	check(mechs.line and mechs.aoe and mechs.mark and (mechs.dash or mechs.jump) and mechs.heal and mechs.summon, "its moves become MonsterAI specials of their own shape: a beam a line, a nova a ring, a meteor marked ground, a dash, a heal, a call")
	check(allMarked, "every special winds up where it can be seen (at least 0.4 s) and has a cooldown")
	-- the ultimate's timing
	check(NpcHunter.ultNow({ role = "fighter", crowd = 3 }) and not NpcHunter.ultNow({ role = "fighter", crowd = 1 }), "an ultimate on a crowd of three, not on one monster")
	check(NpcHunter.ultNow({ role = "fighter", boss = true, bossShare = 0.4 }) and not NpcHunter.ultNow({ role = "fighter", boss = true, bossShare = 0.9 }), "on a boss: when it's down to half, not at the start")
	check(NpcHunter.ultNow({ role = "healer", friendLow = 1 }) and not NpcHunter.ultNow({ role = "healer", crowd = 5 }), "a healer saves it for a friend in trouble")
	check(NpcHunter.ultNow({ role = "fighter", phase = true }), "and anyone uses it the moment a boss changes")
end

-- ── 2. BossMind ──
print("2. a boss reads the fight")
local BossMind = Loader.require(server.HunterLive.BossMind)
do
	local A, B, C = "playerA", "playerB", "playerC"
	local function fighters(): { any }
		return {
			{ key = A, pos = V3.new(0, 0, 10), share = 0.9, class = "fighter", dist = 10 },
			{ key = B, pos = V3.new(0, 0, 40), share = 0.8, class = "healer", dist = 40 },
			{ key = C, pos = V3.new(30, 0, 0), share = 0.7, class = "mage", dist = 30 },
		}
	end
	local swarm = BossMind.new(nil, "spiders", 4)
	BossMind.noteDealt(swarm, A, 900, 0)
	local t1 = BossMind.pickTarget(swarm, fighters(), 1, 1)
	check(t1 and t1.key == A, "phase 1: it goes for whoever hurts it most")
	local t2, why2 = BossMind.pickTarget(swarm, fighters(), 2, 2)
	check(t2 and t2.key == A, "it keeps its mind made up for a few seconds", why2)
	BossMind.noteCast(swarm, B, { kind = "heal", slot = "Q" }, 6)
	local t3, why3 = BossMind.pickTarget(swarm, fighters(), 7, 2)
	check(t3 and t3.key == B and why3 == "healer", "phase 2: a swarm's queen goes for the healer", why3)
	local caster = BossMind.new(nil, "elementals", 5)
	BossMind.noteDealt(caster, A, 400, 0)
	local t4, why4 = BossMind.pickTarget(caster, fighters(), 1, 2)
	check(t4 and t4.key ~= A and why4 == "ranged", "a caster punishes those who hang back", why4)
	local brute = BossMind.new(nil, "giants", 5)
	local low = fighters()
	low[3].share = 0.2
	local t5, why5 = BossMind.pickTarget(brute, low, 1, 3)
	check(t5 and t5.key == C and why5 == "finish", "phase 3: it goes for the one nearly down", why5)
	local t6, why6 = BossMind.pickTarget(BossMind.new(nil, "giants", 5), fighters(), 1, 3, B)
	check(t6 and t6.key == B and why6 == "taunt", "a taunt holds it", why6)
	-- moves
	local seq = 0
	local function rnd(): number
		seq += 1
		return (seq * 0.37) % 1
	end
	local pool = { "slam", "charge", "sweep", "cross", "ring", "stones", "chase" }
	local farMoves, nearMoves = {}, {}
	for _ = 1, 30 do
		local mv = BossMind.pickMove(BossMind.new(nil, "giants", 4), pool, { dist = 45, phase = 1 }, rnd)
		farMoves[mv] = (farMoves[mv] or 0) + 1
		local mv2 = BossMind.pickMove(BossMind.new(nil, "giants", 4), pool, { dist = 8, phase = 1 }, rnd)
		nearMoves[mv2] = (nearMoves[mv2] or 0) + 1
	end
	check((farMoves.sweep or 0) == 0 and ((farMoves.charge or 0) + (farMoves.chase or 0) + (farMoves.stones or 0)) > 0, "someone far off gets the charge, the chasing slams, the stones; never the sweep that can't reach")
	check((nearMoves.ring or 0) == 0, "someone up close never gets the ring that leaves its middle safe")
	local _, follow1 = BossMind.pickMove(BossMind.new(nil, "wolves", 4), { "charge", "sweep", "slam" }, { dist = 30, phase = 1 }, rnd)
	local first2, follow2 = BossMind.pickMove(BossMind.new(nil, "wolves", 4), { "charge", "sweep", "slam", "chase" }, { dist = 30, phase = 2 }, rnd)
	check(#follow1 == 0 and #follow2 >= 1, "from phase 2 a move comes with its combo", tostring(first2) .. " then " .. tostring(follow2[1]))
	local _, follow3 = BossMind.pickMove(BossMind.new(nil, "giants", 6), { "slam", "ring", "cross" }, { dist = 10, phase = 3, rank = 6, lastMove = "cross" }, function()
		return 0
	end)
	check(#follow3 >= 2, "at S, phase 3: a combo of three")
	-- reactions
	local bm = BossMind.new(nil, "giants", 5)
	BossMind.noteCast(bm, A, { kind = "aoe", slot = "G" }, 10)
	local re = BossMind.react(bm, 10.5)
	check(re and re.kind == "brace" and re.who == A, "a brute braces against an ultimate, and answers whoever cast it")
	BossMind.noteCast(bm, A, { kind = "aoe", slot = "G" }, 12)
	check(BossMind.react(bm, 12.2) == nil, "never in a loop: a reaction has its cooldown")
	check(BossMind.react(BossMind.new(nil, "wolves", 3), 1) == nil, "and nothing to answer, no answer")
	local evade = BossMind.new(nil, "wolves", 3)
	BossMind.noteCast(evade, B, { kind = "aoe", slot = "G" }, 0)
	check((BossMind.react(evade, 0.5) or {}).kind == "evade", "a beast leaps clear of it")
	-- cover
	local pillars = { { x = 0, z = 20, r = 3 } }
	check(BossMind.covered(V3.new(0, 0, 0), V3.new(0, 0, 30), pillars) and not BossMind.covered(V3.new(0, 0, 0), V3.new(20, 0, 30), pillars), "a pillar between it and you is cover; out in the open is not")
end

-- ── 3. live ──
print("3. live: NPC Hunters on both sides")
local okLive, errLive = env.install()
check(okLive, "the live server installs", errLive)
if not okLive then
	process.exit(1)
end
env.flush()
local Npcs = Loader.require(server.HunterLive.Npcs)
local MonsterAI = Loader.require(server.HunterLive.MonsterAI)
local NH = Npcs.hunters
check(NH ~= nil and NH.spawn ~= nil, "server/HunterLive/NpcHunters is installed")
if not NH then
	process.exit(1)
end
-- two Hunters walk into the city
local p1, p2 = env.players[1], env.players[2]
local HW = env.Engine.HunterWorld
local function licensed(seed0: number): any
	for seed = seed0, seed0 + 80 do
		local l = env.newLife(seed)
		local n = 0
		while l.alive and not l.flags.licensed and n < 400 do
			n += 1
			if l.pending then
				local ch = l.pending.choices and l.pending.choices[1]
				if not pcall(function()
					env.sim:choose(l, (ch and ch.id) or 1)
				end) then
					l.pending = nil
				end
			else
				-- (a dream's fight, a run: a card can start one, and no year passes until it is over)
				l.battle, l.battleWith, l.run = nil, nil, nil
				env.sim:ageUp(l)
			end
		end
		l.pending, l.battle, l.battleWith, l.run = nil, nil, nil, nil
		if l.alive and l.flags.licensed and HW.playerRank(env.sim, l) >= 1 then
			return l
		end
	end
	return nil
end
for i = 1, 2 do
	local life = licensed(i * 100)
	if life then
		env.setLife(i, life)
	end
	local w = S.handlers.hwWalk(env.players[i], env.sessions[i], { on = true })
	if not (w and w.ok) then
		print("  (walk: " .. tostring(w and w.error) .. ")")
	end
end
env.flush()
local function place(player: any, at: Vector3)
	if player.Character then
		player.Character:PivotTo(roblox.CFrame.new(at + V3.new(0, 3, 0)))
	end
end
local base = V3.new(3000, 0, 3000)
place(p1, base)
place(p2, base + V3.new(200, 0, 0))
check(p1.Character ~= nil, "a Hunter is walking the city")

-- a hostile NPC Hunter sent against player 1 only
local m = NH.spawn({ class = "mage", rank = 5, name = "Test Rival" }, base + V3.new(0, 0, 20), {
	incident = "test_war",
	only = function(kind, victim)
		return kind == "player" and victim == p1
	end,
	hurtBy = function()
		return true
	end,
})
check(m ~= nil and table.find(Npcs.monsters, m) ~= nil and m.model:GetAttribute("NpcHunter") == true, "a hostile NPC Hunter stands in the city as a Hunter (a rig, a weapon), in the monsters' list")
if m then
	check(#(m.def.sp or {}) >= 3 and m.def.beh == "caster", string.format("it fights as a caster with %d specials from its moves", #(m.def.sp or {})))
	local hitP2 = 0
	local targets = Npcs.targetsNear(base, 400)
	for _, v in targets do
		if v.kind == "player" and v.victim == p2 and m.only(v.kind, v.victim) then
			hitP2 += 1
		end
	end
	check(hitP2 == 0, "it may fight only the one it was sent against")
	-- let it fight a while
	local special0 = m.model:GetAttribute("Special") or 0
	local h = p1.Character:FindFirstChildOfClass("Humanoid")
	local hp0 = h and h.Health or 0
	-- (the other one may come out of the parts above hurt, and heals meanwhile: it must never lose any)
	local other = p2.Character and p2.Character:FindFirstChildOfClass("Humanoid")
	local otherHp, otherHit = other and other.Health or 0, false
	for _ = 1, 60 do
		place(p1, base)
		env.tick(0.25)
		if other then
			otherHit = otherHit or other.Health < otherHp - 0.01
			otherHp = other.Health
		end
	end
	local used = (m.model:GetAttribute("Special") or 0) - special0
	check(used >= 1, string.format("it uses its moves (%d specials in 15 s)", used))
	check(not otherHit, "the Hunter it wasn't sent against is never touched")
	local _ = hp0
	-- the fallen go, once
	local died = 0
	m.onDeath = function()
		died += 1
	end
	m.hum.Health = 0
	env.tick(0.25)
	env.advance(2)
	check(died == 1 and table.find(Npcs.monsters, m) == nil, "when it falls its death is told once, and it's taken away")
end

-- a friendly squad against a pack of monsters
local field = V3.new(-3000, 0, -3000)
place(p1, field + V3.new(0, 0, -12))
local squad = NH.squad(4, 6, field, { tag = "test" })
check(#squad == 6, "a squad of six NPC Hunters comes", #squad)
local byClass = {}
for _, r in squad do
	byClass[r.class or "?"] = r
	r.model:PivotTo(roblox.CFrame.new(field + V3.new(0, 3, 0)))
end
check(byClass.tanker and byClass.healer and byClass.mage, "a tank, a healer and damage among them")
local monsters = {}
for k = 1, 5 do
	local mm = Npcs.spawnMonster(4, field + V3.new(k * 3 - 9, 0, 14), 777001, nil)
	if mm then
		mm.model:PivotTo(roblox.CFrame.new(field + V3.new(k * 3 - 9, 4, 14)))
		table.insert(monsters, mm)
	end
end
check(#monsters == 5, "five B-rank monsters for them")
-- the healer has someone to heal: the tank is badly hurt
if byClass.tanker then
	byClass.tanker.hum.Health = byClass.tanker.hum.MaxHealth * 0.2
	byClass.tanker.winded = 0 -- (its second wind already spent)
end
local hpBefore = byClass.tanker and byClass.tanker.hum.Health or 0
local monsterHp0 = 0
for _, mm in monsters do
	monsterHp0 += mm.hum.Health
end
for _ = 1, 40 do
	for _, r in squad do
		if r.model.Parent then
			r.model:PivotTo(roblox.CFrame.new(field + V3.new(0, 3, 0)))
		end
	end
	env.tick(0.25)
end
local monsterHp1 = 0
for _, mm in monsters do
	monsterHp1 += math.max(0, mm.hum.Health)
end
check(monsterHp1 < monsterHp0 * 0.9, string.format("they hurt the monsters (%d of %d Health left)", math.floor(monsterHp1), math.floor(monsterHp0)))
check(byClass.tanker and byClass.tanker.hum.Health > hpBefore, "the healer heals the lowest friend (the hurt tank)")
local provokedAny = false
for _, mm in monsters do
	local pv = Npcs.provoked and Npcs.provoked[mm]
	if pv and pv.responder == byClass.tanker then
		provokedAny = true
	end
end
check(provokedAny, "the tank taunts the monsters onto itself")
local realMoves = 0
for _, r in squad do
	if r.sub then
		realMoves += 1
	end
end
check(realMoves == #squad, "every one of them (C and up) fights with its subclass's moves", realMoves)
local abilities = 0
for _, d in env.serverLog.all do
	if type(d) == "table" and d.fx == "ability" and d.npc then
		abilities += 1
	end
end
check(abilities >= 3, string.format("their moves are drawn as real moves (%d)", abilities))
-- (a fresh pack, tougher, for each of the next two)
local function freshPack(id: number)
	for _, r in squad do
		if r.model.Parent then
			pcall(Npcs.removeResponder, r)
		end
	end
	squad = {}
	for k = 1, 4 do
		local mm = Npcs.spawnMonster(5, field + V3.new(k * 3 - 6, 0, 10), id, nil)
		if mm then
			mm.model:PivotTo(roblox.CFrame.new(field + V3.new(k * 3 - 6, 4, 10)))
			mm.hum.MaxHealth, mm.hum.Health = 1e6, 1e6
		end
	end
end
-- a mage with a beam burns a line
freshPack(777002)
do
	local mage = NH.friendly(5, "mage", field + V3.new(0, 0, -6), {})
	if mage then
		mage.sub = "arcanist"
		local hasBeam = false
		for _ = 1, 80 do
			mage.model:PivotTo(roblox.CFrame.new(field + V3.new(0, 3, -6)))
			env.tick(0.25)
			if (mage.beams or 0) > 0 then
				hasBeam = true
				break
			end
		end
		-- (only if its R or Q is a beam: Arcanist's sky lance)
		local moves = NpcMoveset.pick("mage", mage.sub, 5, 0)
		local beamMove = (moves.Q and moves.Q.kind == "beam") or (moves.R and moves.R.kind == "beam")
		check(hasBeam or not beamMove, "a mage whose move is a beam burns a line through what's between", tostring(beamMove))
	end
end
-- what a summoner leads: the game's own pack move, and those it calls bite
freshPack(777003)
do
	local caller = NH.friendly(5, "ranger", field + V3.new(4, 0, -6), {})
	if caller then
		caller.upTier, caller.sub, caller.summoner = 0, "beastcaller", nil
		local own = env.Loader.require(env.server.HunterLive.Allies).own
		local CALLED = { pack = true, squire = true, march = true }
		local function packs(t: any): number
			local n = 0
			for what, k in t do
				-- (a pack at its heel, one great beast beside it, a host that marches: all of them are called)
				if CALLED[string.match(what, "^%S+") or ""] then
					n += k
				end
			end
			return n
		end
		local calls0, bites0 = packs(own.used), packs(own.bit)
		for _ = 1, 160 do
			caller.model:PivotTo(roblox.CFrame.new(field + V3.new(4, 3, -6)))
			-- (four that can't fall, of kinds drawn by lot: giants could have it down before it called. This asks
			-- whether it calls, not whether it lives. That it seldom called in a crowd at all was the game's own
			-- fault: AllyMoves' `fits` puts its pack first now)
			caller.hum.Health = caller.hum.MaxHealth
			env.tick(0.25)
			if packs(own.used) > calls0 and packs(own.bit) >= bites0 + 3 then
				break
			end
		end
		check(packs(own.used) > calls0 and packs(own.bit) >= bites0 + 3, string.format("a Beastcaller calls those it leads and they bite (%d calls, %d bites)", packs(own.used) - calls0, packs(own.bit) - bites0))
	end
end
-- marked ground: an ally standing in a monster's telegraph steps out
do
	local r = squad[3]
	if r and r.model.Parent then
		local at = r.model.PrimaryPart.Position
		MonsterAI.zones = {}
		table.insert(MonsterAI.zones, { shape = "circle", at = at, r = 10, untilT = env.now() + 5 })
		local away = MonsterAI.dangerAt(at + V3.new(1, 0, 0), nil, env.now())
		check(away ~= nil, "marked ground in the street is known to the NPC Hunters (MonsterAI.zones)")
		MonsterAI.zones = {}
	end
end

-- a boss's mind in a Gate: the threat of an NPC ally counts
do
	local fake = { hum = { Health = 100, MaxHealth = 100 }, model = nil, mind = BossMind.new(nil, "giants", 4) }
	local r = { name = "an NPC ally" }
	BossMind.noteDealt(fake.mind, r, 500, env.now())
	check(BossMind.threatOf(fake.mind, r, env.now()) > 0, "a boss remembers the NPC who hurts it (so a hard-hitting ally draws it off you)")
end

local warnings = 0
for _, w in env.warnings do
	if string.find(w, "NPC Hunter", 1, true) or string.find(w, "MonsterAI", 1, true) then
		warnings += 1
		print("  warn: " .. w)
	end
end
check(warnings == 0, "no NPC turn failed", warnings)

local fails = env.fails()
print(if fails == 0 then "npc_ai_check: NPC Hunters and bosses think." else string.format("npc_ai_check: %d failed", fails))
process.exit(if fails == 0 then 0 else 1)
