--[[
	HOW HARD AN ISLAND IS (Hunter/Scaling.ISLAND; server/HunterLive/IslandOps, IslandHard).
		lune run tests/island_hard_check
	The Hunters are dressed and measured on the live server (tests/scaling_rig); then whole
	operations are played out with fixed seeds, by the arc's own rules and numbers: the landing, two
	teams on the tasks with two calls at once, no rest but in the camp, wardens, the nest, the lord
	with her dances, marks, splits and call for help, and a fall a Hunter comes back from.
	  a full crew of typical S-ranks    wins 10 to 20%
	  a full crew of prepared S-ranks   about 40%
	  fewer than eight                  it is set for as many as there are (Scaling.islandCrew): an SSS+ takes it alone,
	                                    a good S-rank needs somebody with them
	What a hand does (dodges, holds a hive) is a model, like tests/scaling_check's; how a real crew
	plays, only a real crew can show.
]]
local Rig = require("./scaling_rig")
local rig = Rig.new()
local env = rig.env
local check = env.check
local L, shared = env.Loader, env.shared
local Scaling = L.require(shared.Hunter.Scaling)
local Data = L.require(shared.Games.BitLeveling.IslandArcs)
local Monsters = L.require(shared.Hunter.Monsters)
local PW = env.S.HunterLive.power
local N = Scaling.ISLAND
local C: any = N -- (the same for as many as there are: Scaling.islandCrew)
local LORD = Data.ARC

-- an ordinary S-rank monster out in the open
local mob = { hp = 0, dmg = 0, cd = 0 }
do
	local n = 0
	for _, d in Monsters.DEFS do
		if d.rank == 6 and d.beh ~= "leader" and d.role ~= "elite" then
			mob.hp += d.hp
			mob.dmg += d.dmg
			mob.cd += d.cd
			n += 1
		end
	end
	mob.hp, mob.dmg, mob.cd = mob.hp / n, mob.dmg / n, mob.cd / n
end

print(string.format("        an ordinary S-rank monster: %d Health, %d a blow, every %.1f s; Gate curve %.2f / %.2f", mob.hp, mob.dmg, mob.cd, L.require(env.server.HunterLive.Dungeon).TUNING.CURVE_HP[6], L.require(env.server.HunterLive.Dungeon).TUNING.CURVE_DMG[6]))
local STEP = { 0.34, 0.38, 0.44, 0.78 }
local SHARE = { 1, 1.1, 1.3, 1.8 }
local HANDS = {
	typical = { weave = 1.1, swing = 0.62, mark = 0.2, melee = 0.05, trash = 0.13, move = 0.8, hold = 0.45, gather = 0.7 },
	prepared = { weave = 1.12, swing = 0.66, mark = 0.16, melee = 0.04, trash = 0.1, move = 0.85, hold = 0.65, gather = 0.8 },
}
HANDS.monarch = HANDS.prepared
local SELF = { fighter = 1.05, mage = 1.1, assassin = 1.1, tanker = 1.5, ranger = 1.05, healer = 1.2 }
local NEAR = { fighter = 1, assassin = 1, tanker = 1, mage = 0.5, ranger = 0.4, healer = 0.6 }
local TEAM = { "fighter", "healer", "mage", "ranger", "tanker", "assassin" }

local function measure(class: string, kind: string): any
	if kind == "prepared" then
		-- (a forged S weapon, a class upgrade, most points spent, half again a typical level)
		rig.dress({ class = class, rank = 6, kind = "typical", up = 1, level = 600, stats = 0.6, weapon = rig.Weapons.gearId(rig.weapon(Rig.FAMILY[class], 6), 4, false, { { id = "keen", lv = 3 }, { id = "infuse", param = "fire", lv = 3 }, { id = "precision", lv = 2 } }) })
	elseif kind == "monarch" then
		rig.dress({ class = class, rank = 6, kind = "best", up = 3 }) -- (an SSS+)
	else
		rig.dress({ class = class, rank = 6, kind = "typical", up = 0 })
	end
	local m = rig.measure()
	local cs = env.S.HunterLive.combatOf(rig.life)
	m.class = class
	m.taken = PW.taken(rig.life, { cs.tough, if env.S.HunterLive.progress then env.S.HunterLive.progress.taken(rig.player, rig.session) else 1 })
	m.haste, m.critChance, m.critMult = cs.haste, cs.crit, cs.critMult
	m.lead = PW.lead(rig.session, 6)
	m.cd = {}
	for _, s in { "Q", "E", "R", "G" } do
		m.cd[s] = tonumber(rig.player.Character:GetAttribute("Cooldown" .. s)) or 20
	end
	return m
end
local SHOW = function(k: string, m: any) print(string.format("        %s %s: blow %d, Health %d, taken %.2f, lead %.2f, chance %.2f x%.1f, moves %d %d %d %d", k, m.class, m.blow, m.health, m.taken, m.lead, m.critChance, m.critMult, m.Q, m.E, m.R, m.G)) end
local kinds: any = { typical = {}, prepared = {}, monarch = {} }
local ASK = require("@lune/process").args
local most = 0 -- (`crew`: only who is asked for is dressed and measured)
for i = 3, if ASK[1] == "crew" then #ASK else 0 do
	most = math.max(most, tonumber(ASK[i]) or 0)
end
for kind, list in kinds do
	for i, class in TEAM do
		if if most > 0 then kind ~= ASK[2] or i > most else kind == "monarch" then
			continue
		end
		list[class] = measure(class, kind)
		SHOW(kind, list[class])
	end
end
if most == 0 then
	local a, b, h = 0, 0, 0
	for _, class in TEAM do
		a += kinds.prepared[class].blow / kinds.typical[class].blow / 6
		h += kinds.prepared[class].health / kinds.typical[class].health / 6
		b += kinds.prepared[class].lead / 6
	end
	print(string.format("        a prepared S-rank's blow is %.2f times a typical one's, its Health %.2f; its lead %.2f", a, h, b))
end

-- plain damage a second, and what the moves add
local function dps(m: any, hands: any): (number, number)
	local time, sum = 0, 0
	for k = 1, 4 do
		time += STEP[k] * m.haste * m.tempo
		sum += SHARE[k]
	end
	local plain = m.blow / 1.3 * hands.weave * sum / time * hands.swing * (1 + m.critChance * (m.critMult - 1))
	local moves = 0
	for _, s in { "Q", "E", "R", "G" } do
		moves += m[s] / (m.cd[s] + 1.5) * hands.move
	end
	return plain, moves
end

-- (the lord: a quarter less of it unless somebody who plays on Extreme started the fight: Scaling.EASE_CROWD)
local SOFT = Scaling.EASE_CROWD
-- acts: with the island's story in it (Games/BitLeveling/IslandStory): the wind on the stair, what waking or
-- sparing Miss Maud costs, and who comes to help in the lord's fight, by the tasks that were done
local STORY = L.require(shared.Games.BitLeveling.IslandStory).ARC
local function operation(kind: string, count: number, arc: string, seed: number, acts: boolean?): (boolean, any)
	local tale = acts and STORY[arc]
	local s = seed * 7919 + 17
	-- (the story's own chances: the rest of the operation rolls exactly as it does without it)
	local s2 = seed * 104729 + 71
	local function R2(): number
		s2 = (s2 * 16807) % 2147483647
		return s2 / 2147483647
	end
	local function R(): number
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
	local def = LORD[arc]
	C = Scaling.islandCrew(count)
	-- (crews differ: how well this one plays together tonight)
	local form = 0.45 + 1.1 * R()
	local hands = table.clone(HANDS[kind])
	for _, k in { "mark", "melee", "trash" } do
		hands[k] *= form
	end
	hands.hold = math.clamp(hands.hold * (1.6 - 0.6 * form), 0, 0.95)
	hands.gather = math.clamp(hands.gather * (1.2 - 0.2 * form), 0, 0.98)
	local crew: any = {}
	for i = 1, count do
		local m = kinds[kind][TEAM[(i - 1) % 6 + 1]]
		local plain, moves = dps(m, hands)
		table.insert(crew, { m = m, hp = 1, full = m.health * SELF[m.class], plain = plain, moves = moves, falls = 0, potions = 0, sick = -9, backAt = 0, class = m.class })
	end
	local log: any = { falls = 0, lost = 0, done = 0, stage = "landing" }
	local doctor, supplied = 0, if count >= 8 then 1 else 0
	local t = 0
	local function fell(u: any)
		u.falls += 1
		log.falls += 1
		if u.falls <= N.returns + doctor then
			u.hp, u.backAt = 0.35, t + 40
		elseif supplied > 0 then
			supplied -= 1
			u.hp, u.backAt = 0.35, t + 40
		else
			u.out = true
		end
	end
	-- (no potions: they are for Gates)
	local function hurt(u: any, amount: number)
		u.hp -= math.min(amount, Scaling.oneBlow(6) * u.full) / u.full
		if u.hp < 0.35 and u.hp > 0 and u.potions > 0 and t > u.sick then
			u.potions -= 1
			u.sick = t + 6
			u.hp = math.min(1, u.hp + 0.45)
		end
		if u.hp <= 0 then
			fell(u)
		end
	end
	local function mend(team: any, dt: number)
		for _, h in team do
			if h.class == "healer" and not h.out and t >= h.backAt then
				local weak = nil
				for _, u in team do
					if not u.out and t >= u.backAt and u.hp < 0.9 and (not weak or u.hp < weak.hp) then
						weak = u
					end
				end
				if weak then
					weak.hp = math.min(1, weak.hp + 0.02 * dt)
				end
			end
		end
	end
	local function up(team: any): any
		local out = {}
		for _, u in team do
			if not u.out and t >= u.backAt then
				table.insert(out, u)
			end
		end
		return out
	end
	local function left(team: any): number
		local n = 0
		for _, u in team do
			n += if u.out then 0 else 1
		end
		return n
	end
	-- n monsters (and an elite) against a team; true if it's cleared
	local gust = nil -- (the wind out of the mountain: nobody hits in it; whoever held on to the wall opens up after it)
	local function pack(team: any, n: number, elite: boolean): boolean
		local each = mob.hp * C.pack
		local warden = if n >= 5 then each * 1.6 else 0
		local pool = each * n
		local big = if elite then each * N.elite * (3.4 + 0.8 * (#up(team) - 1)) else 0
		local start = t
		while warden + pool + big > 0 do
			t += 0.5
			local here = up(team)
			if left(team) == 0 or t - start > 420 then
				return false
			end
			local hit = 0
			for _, u in here do
				hit += (u.plain * 1.4 + u.moves * 2.6) * 0.5 * 0.75 -- (walking from one to the next)
			end
			if gust then
				hit *= 1 + (gust.cling * (gust.open - 1) - gust.blow * 0.5) / gust.every
			end
			if warden > 0 then
				local w = math.min(warden, hit * 0.7)
				warden -= w
				pool -= (hit - w) * C.warden
			elseif pool > 0 then
				pool -= hit
			else
				big -= hit * 0.7
			end
			-- (Jeju's stair: the fire comes down its middle; whoever isn't at the edge by then is burnt)
			if gust and gust.burn and t >= gust.next then
				gust.next = t + gust.every
				for _, u in here do
					if R2() < hands.mark * gust.careless then
						hurt(u, u.full * gust.burn)
					end
				end
			end
			local alive = math.max(0, math.ceil(pool / each)) + (if big > 0 then 2 else 0) + (if warden > 0 then 1 else 0)
			if #here > 0 then
				for _ = 1, alive do
					if R() < 0.5 / mob.cd * (if gust then 1 - gust.cling / gust.every else 1) then
						local u = here[1 + math.floor(R() * #here)]
						if u and not u.out and R() < hands.trash * NEAR[u.class] * 1.6 then
							hurt(u, mob.dmg * C.bite * u.m.taken)
						end
					end
				end
			end
			mend(team, 0.5)
		end
		return true
	end
	local function rest(team: any)
		local low = 0
		for _, u in team do
			low += if not u.out and u.hp < 0.6 then 1 else 0
		end
		if low >= math.max(1, left(team) / 3) then
			t += 70
			for _, u in team do
				u.hp = if u.out then u.hp else math.min(1, u.hp + 0.03 * 28)
			end
		end
	end
	-- THE LANDING
	for w = 1, 4 do
		if not pack(crew, 11 + 2 * (count - 1) + w, false) then
			log.t = t
			return false, log
		end
	end
	-- THE TASKS: two teams (one, if there are too few), each on its own clock
	log.stage = "tasks"
	local teams = if count >= 8 then { {}, {} } else { {} }
	for i, u in crew do
		table.insert(teams[(math.floor((i - 1) / (if #teams == 2 then 1 else 1)) % #teams) + 1], u)
	end
	local clocks = {}
	for i in teams do
		clocks[i] = t + 20
	end
	local tasks, base = #def.goals, t
	local callAt = base + def.calls.first
	while log.done < def.need and log.done + tasks >= def.need do
		local i = if #clocks == 2 and clocks[2] < clocks[1] then 2 else 1
		t = clocks[i]
		if t > def.finaleBy then
			break
		end
		if left(teams[i]) == 0 then
			if #teams == 1 or left(teams[3 - i]) == 0 then
				log.t = t
				return false, log
			end
			clocks[i] = math.huge
			continue
		end
		rest(teams[i])
		t += 60 -- (the way there)
		local mine = teams[i]
		local n = 8 + math.min(9, log.done // 2 + #mine - 1)
		local ok = pack(mine, n, true)
		if ok and R() < 0.6 then
			ok = pack(mine, 7 + #mine // 2, false)
		end
		t += 75 -- (what the task itself asks: a hill to hold, six clusters, people to send down)
		tasks -= 1
		if ok then
			log.done += 1
			if doctor == 0 and log.done == 3 then
				doctor = 1
			end
		else
			log.lost += 1
		end
		if t >= callAt + def.calls.left then
			-- (two called: each team answers one; one team, one of them)
			callAt += def.calls.every
			if #teams == 1 or left(teams[1]) == 0 or left(teams[2]) == 0 or R() > (if kind == "prepared" then 0.7 else 0.45) then
				log.lost += 1
				tasks -= 1
			end
		end
		clocks[i] = t
	end
	t = 0
	for _, x in clocks do
		t = math.max(t, if x == math.huge then 0 else x)
	end
	-- (Kettlehorn: the sea draws back, and the last drummer is a fight for everybody, in the middle of it all)
	if tale and tale.drum and not pack(crew, 5 + count // 2, true) then
		log.stage, log.t = "drum", t
		return false, log
	end
	-- THE NEST
	log.stage = "nest"
	rest(crew)
	t += 60
	gust = tale and tale.wings
	-- (Kettlehorn: rocks come down the new way up, and two old ones hold it: each like an elite with more to it)
	local blow = tale and tale.blow
	if blow then
		gust = { every = blow.every, cling = 0, open = 1, blow = 1.2, burn = blow.crush, careless = 1.2, next = t + blow.first }
		for _ = 1, #blow.keepers do
			if not pack(crew, 2 + count // 4, true) then
				log.t = t
				return false, log
			end
		end
	end
	-- (Jeju: the vote at the foot of the stair. Awake he walks before them and holds the fire, and one of the
	-- others gives his heart for it; asleep, everybody keeps to the edge)
	local sixth = tale and tale.sixth
	local walks = sixth and R2() < 0.5
	if sixth then
		local half = sixth.half * 2 / sixth.wide -- (as many of them stand in its way)
		gust = { every = sixth.every, cling = sixth.bathe * half, open = sixth.open, blow = if walks then 0.6 else 2.2, burn = if walks then nil else sixth.hurt, careless = 1.3, next = t + sixth.first }
	end
	for _ = 1, 3 do
		if not pack(crew, 14 + count, false) then
			log.t = t
			return false, log
		end
	end
	local saved: { [string]: boolean } = {}
	local asleep = 0
	if tale and tale.last then
		-- (which of the tasks were the ones that keep somebody: any)
		for _, k in tale.keep do
			if k.goal then
				saved[k.id] = R2() < log.done / #def.goals
			end
		end
		local W = tale.wings
		if sixth then
			-- (acts one and two: her boxes, whoever they led out of the ash, the girl, and her pony if they dared)
			saved.medicine, saved.grey, saved.boram = R2() < 0.6, R2() < 0.8, R2() < 0.75
			saved.cloud, saved.sixth = saved.boram and R2() < 0.5, walks
			if walks then
				asleep = -sixth.back -- (what a heart given away does for the drake)
			end
			if saved.cloud and not pack(crew, tale.grey.pony.pack + math.floor(tale.grey.pony.per * count + 0.5), false) then
				log.t = t
				return false, log
			end
		elseif blow then
			-- (acts one and two: who they fished out, the captain's ice, and whether the last drummer got his song right)
			saved.water, saved.ice, saved.drum = R2() < 0.75, R2() < 0.7, R2() < 0.6
		elseif R2() < 0.5 then
			saved.maud = true
			if not pack(crew, W.pack + math.floor(W.per * count + 0.5), false) then
				log.t = t
				return false, log
			end
		else
			asleep = W.quiet
		end
	end
	gust = nil
	local helps = {}
	for _, h in tale and tale.last and tale.last.helps or {} do
		if saved[h.id] then
			table.insert(helps, h)
		end
	end
	-- THE LORD
	log.stage = "lord"
	log.lordAt = t
	log.up = left(crew)
	rest(crew)
	local eff = math.min(0.2, 0.04 * log.done) + asleep
	local toll = log.lost
	local dmgUp = 1 + N.toll[2] * toll
	local f, phase, fight = 1, 1, t
	local swing = mob.dmg * 1.3 * def.boss.dmg * Scaling.OPEN.dmg * C.dmg * SOFT * dmgUp
	local nextDance, nextMark, nextSwing, marks = t + 9, t + 16, t + 3, 0
	local adds, addHp = 0, mob.hp * C.pack
	local split, exposed, frenzy = nil, 0, 0
	local openBy = 1.35
	local blind, times = 0, { t }
	local stop = math.min(56 * 60, t + 16 * 60)
	while f > 0 do
		t += 0.1
		local here = up(crew)
		if left(crew) == 0 or t > stop then
			log.t, log.f, log.fight = t, f, t - fight
			return false, log
		end
		local n = #here
		local most = Scaling.openBoss(6, n, nil, math.clamp(#crew, 1, N.floor)) * C.hp * (def.boss.times or 1) * SOFT * (1 + N.toll[1] * toll) * (1 - eff)
		local take = Scaling.islandTake(n, #crew)
		local hit = 0
		for _, u in here do
			hit += (u.plain + u.moves) * 0.1
		end
		if adds > 0 then
			adds -= hit * 0.45 * 1.8 / addHp
			hit *= 0.6
			if R() < 0.1 * math.ceil(adds) / mob.cd and n > 0 then
				local u = here[1 + math.floor(R() * n)]
				if R() < hands.trash * NEAR[u.class] * 1.6 then
					hurt(u, mob.dmg * C.bite * u.m.taken)
				end
			end
		end
		if split then
			hit *= C.split * math.max(0.25, 1 - 3 * math.max(1, n // 6) / math.max(1, n))
			if t >= split then
				split = nil
				if R() < hands.hold * math.min(1, n / math.min(7, #crew)) then
					exposed, openBy = t + 6, 1.35
				else
					frenzy = t + N.frenzy.time -- (wild: its blows, its marks and how soon the next comes)
					nextDance = math.min(nextDance, t + 3)
				end
			end
		end
		for i = #helps, 1, -1 do
			local h = helps[i]
			if times[h.part] and t >= times[h.part] + (if h.part == 1 then 7 else 0) + h.after + (h.walk or 0) and not (split and (h.kind == "light" or h.kind == "crack" or h.kind == "hold" or h.kind == "beat")) then
				table.remove(helps, i)
				log.helped = (log.helped or 0) + 1
				if h.kind == "light" or h.kind == "casks" then
					blind = t + (if h.kind == "casks" then h.seconds / 3 else h.seconds)
				elseif h.kind == "heal" then
					for _, u in here do
						u.hp = math.min(1, u.hp + h.share)
					end
				elseif h.kind == "crack" or h.kind == "hold" or h.kind == "beat" then
					blind = t + h.seconds
					exposed = math.max(exposed, t + h.seconds)
					openBy = h.open or 1.35 -- (how open: the data's to say, IslandLast gives it to exposeMult)
				elseif h.kind == "bell" then
					adds = math.max(0, adds - math.min(h.most, adds * h.share))
				end
				-- (casks: the lava is rock for a while; his fists aren't)
				-- (charges and buckets are for a guard of their own, and the lamps are for room to stand: IslandLast)
			end
		end
		if t < blind then
			nextDance, nextSwing = math.max(nextDance, blind + 0.6), math.max(nextSwing, blind + 0.4)
			nextMark = math.max(nextMark, blind + 0.6)
		end
		f -= hit * take * (if t < exposed then openBy else 1) / most
		local wild = f < 0.45
		local furious = t < frenzy
		local share = C.mark * N.dance[if wild then 2 else 1] * dmgUp * (if furious then N.frenzy.dmg else 1)
		if t >= nextDance then
			nextDance = t + (if wild then 5.5 else 7.5) * (if furious then N.frenzy.pace else 1)
			for _, u in here do
				if R() < hands.mark * 1.15 then
					hurt(u, u.full * share * math.min(1, u.m.taken * 1.6) / SELF[u.class])
				end
			end
		end
		if t >= nextMark and not split then
			nextMark = t + (if phase >= 3 then 19 else 26)
			marks += 1
			if marks % 2 == 1 then
				local inIt = {}
				for _, u in here do
					if R() < hands.gather then
						table.insert(inIt, u)
					end
				end
				for _, u in if #inIt == 0 then here else inIt do
					hurt(u, u.full * share * (if #inIt == 0 then 1 else C.gather / #inIt) * math.min(1, u.m.taken * 1.6) / SELF[u.class])
				end
			elseif n > 0 then
				local who = 1 + math.floor(R() * n)
				for k, u in here do
					if k == who or R() < hands.mark * 0.7 then
						hurt(u, u.full * share * (if k == who then 0.5 else 1) * math.min(1, u.m.taken * 1.6) / SELF[u.class])
					end
				end
			end
		end
		if t >= nextSwing and n > 0 then
			nextSwing = t + 1.3
			local u = here[1 + math.floor(R() * n)]
			if R() < hands.melee * NEAR[u.class] then
				hurt(u, swing * (if furious then 1.3 else 1) * u.m.taken)
			end
		end
		mend(crew, 0.1)
		local want = math.clamp(1 + math.floor((1 - f) * def.boss.phases), 1, def.boss.phases)
		if want > phase then
			for p = phase + 1, want do
				times[p] = t
			end
			phase = want
			adds += (def.boss.adds + math.min(8, n - 1)) * 0.75
			if phase == 2 or phase == 4 then
				split = t + 32
			end
		end
	end
	log.t, log.f, log.fight = t, 0, t - fight
	return true, log
end

-- (a crew of twelve is what the numbers are set by: enough operations that chance moves the answer by
-- two in a hundred, not ten; the others only need a rough one)
local RUNS, RUNS12 = 60, 300
local function rate(kind: string, count: number, only: string?, acts: boolean?): (number, string)
	local won, falls, lost, mins, stages, share, lordAt = 0, 0, 0, 0, {}, 0, 0
	local runs = if count == 12 then RUNS12 else RUNS
	for _, arc in if only then { only } else Data.ORDER do
		for i = 1, runs do
			local ok, log = operation(kind, count, arc, i * 31 + count, acts)
			won += if ok then 1 else 0
			falls += log.falls
			lordAt += (log.lordAt or 0) / 60
			lost += log.lost
			if ok then
				mins += log.fight
			else
				stages[log.stage] = (stages[log.stage] or 0) + 1
				share += log.f or 1
			end
		end
	end
	local all = runs * (if only then 1 else #Data.ORDER)
	local where = {}
	for k, n in stages do
		table.insert(where, string.format("%s %.0f%%", k, n / all * 100))
	end
	return won / all, string.format("%2d %s: won %3.0f%% (the lord met at %.0f min, down in %.1f), %.1f falls, %.1f tasks lost; ended at: %s; the lord had %.0f%% left", count, kind, won / all * 100, lordAt / all, if won > 0 then mins / won / 60 else 0, falls / all, lost / all, table.concat(where, ", "), share / math.max(1, all - won) * 100)
end
-- (to try numbers: lune run tests/island_hard_check hp=1.1,bite=3 hp=1.2,bite=3)
-- (only the story's part: lune run tests/island_hard_check story [saltwind | jeju])
local tries = require("@lune/process").args
local ONLY = tries[1] == "story"
-- (one crew alone, so that several can run side by side: lune run tests/island_hard_check crew monarch 1 2 4)
if tries[1] == "crew" then
	RUNS, RUNS12 = 20, 40 -- (a rough answer, soon)
	for i = 3, #tries do
		print("        " .. select(2, rate(tries[2], tonumber(tries[i]) :: number)))
	end
	return
end
if #tries > 0 and not ONLY then
	for _, set in tries do
		for k, v in string.gmatch(set, "([%w_]+)=([%d%.]+)") do
			if k == "dance1" or k == "dance2" then
				N.dance[if k == "dance1" then 1 else 2] = tonumber(v)
			else
				N[k] = tonumber(v)
			end
		end
		print(set)
		for _, w in { { "typical", 7 }, { "typical", 12 }, { "typical", 16 }, { "prepared", 7 }, { "prepared", 12 } } do
			print("        " .. select(2, rate(w[1], w[2])))
		end
	end
	return
end
print("whole operations, " .. RUNS * #Data.ORDER .. " each (" .. RUNS12 * #Data.ORDER .. " for twelve), fixed seeds")
local out: any = { typical = {}, prepared = {} }
if not ONLY then
for _, kind in { "typical", "prepared" } do
	for _, n in { 1, 2, 4, 6, 7, 8, 10, 12, 16 } do
		local w, line = rate(kind, n)
		out[kind][n] = w
		print("        " .. line)
	end
end
check(out.typical[12] <= 0.08, string.format("a full crew of typical S-ranks almost never takes an island (%.0f%% won)", out.typical[12] * 100))
check(out.prepared[12] >= 0.32 and out.prepared[12] <= 0.6, string.format("a prepared one about every second time (%.0f%%)", out.prepared[12] * 100))
check(out.prepared[1] <= 0.35 and out.typical[1] <= 0.02, string.format("one S-rank alone seldom (%.0f%%, prepared %.0f%%)", out.typical[1] * 100, out.prepared[1] * 100))
check(out.prepared[4] >= 0.3 and out.prepared[7] >= 0.3, string.format("but four or seven good ones have a real chance (%.0f%%, %.0f%%)", out.prepared[4] * 100, out.prepared[7] * 100))
do
	SOFT = 1
	local w, line = rate("prepared", 12)
	SOFT = Scaling.EASE_CROWD
	print("        with somebody on Extreme: " .. line)
	check(w >= 0.18 and w <= 0.45, string.format("and with somebody on Extreme there, clearly fewer (bosses were made softer on January 2: up to 45 in a hundred) (%.0f%%)", w * 100))
end
check(out.typical[16] <= 0.35, string.format("and a crowd doesn't walk over it (sixteen: %.0f%%)", out.typical[16] * 100))
end
-- THE STORY LEAVES IT AS HARD AS IT WAS: who comes to help is worth what the crew's choices cost it
RUNS12 = 600
for _, arc in Data.ORDER do
	if STORY[arc] and (not ONLY or tries[2] == nil or tries[2] == arc) then
		local w0, a = rate("prepared", 12, arc)
		local w1, b = rate("prepared", 12, arc, true)
		local v0 = rate("typical", 12, arc)
		local v1 = rate("typical", 12, arc, true)
		print("        " .. arc .. " without its story: " .. a)
		print("        " .. arc .. " with its story:    " .. b)
		check(math.abs(w1 - w0) <= 0.05, string.format("%s: the story neither gives the win away nor takes it (prepared %.0f%% without, %.0f%% with)", arc, w0 * 100, w1 * 100))
		check(v1 - v0 <= 0.03, string.format("%s: nor does it carry a typical crew (%.0f%% without, %.0f%% with)", arc, v0 * 100, v1 * 100))
	end
end
if env.fails() > 0 then
	print("island_hard_check: " .. env.fails() .. " FAILED")
	require("@lune/process").exit(1)
end
print("island_hard_check: PASS")
