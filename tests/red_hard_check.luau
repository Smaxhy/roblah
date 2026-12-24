--[[
	HOW HARD THE RED GATE'S FOREST IS (Hunter/Scaling.RED_FOREST; server/HunterLive/RedForest).
		lune run tests/red_hard_check
	Hunters are dressed and measured on the live server (tests/scaling_rig), then whole nights in the
	forest are played out with fixed seeds, by the forest's own clock, hunts and numbers. The crew is
	what the Gate read as: a typical Hunter of that rank, and it is a rank worse inside. Two ways:
	  hold    stay alive by fires and the hill until the clock is out
	  both    go for the camp and the war-leader, then stand against the old bear
	Wanted: four who play well live through it more often than not, four who don't mostly don't; two
	are in trouble; alone it is a small chance; both bosses is much harder than holding out, and
	hardly anybody does it alone. What a hand does is a model: only real crews can show the rest.
]]
local Rig = require("./scaling_rig")
local rig = Rig.new()
local env = rig.env
local check = env.check
local L, shared = env.Loader, env.shared
local Scaling = L.require(shared.Hunter.Scaling)
local Monsters = L.require(shared.Hunter.Monsters)
local PW = env.S.HunterLive.power
local N = Scaling.RED_FOREST
local STEP = { 0.34, 0.38, 0.44, 0.78 }
local SHARE = { 1, 1.1, 1.3, 1.8 }
-- how well they play: the share of an enemy's blows that land, of marks stood in; how much of the time they hit something
local HANDS = {
	well = { swing = 0.68, move = 0.88, trash = 0.1, mark = 0.13, raise = 0.75, kite = 0.55 },
	middling = { swing = 0.56, move = 0.72, trash = 0.17, mark = 0.24, raise = 0.5, kite = 0.3 },
}
local SELF = { fighter = 1.05, mage = 1.1, assassin = 1.1, tanker = 1.5, ranger = 1.05, healer = 1.2 }
local NEAR = { fighter = 1, assassin = 1, tanker = 1, mage = 0.55, ranger = 0.45, healer = 0.6 }
local TEAM = { "fighter", "healer", "mage", "ranger", "tanker", "assassin" }
local LETTER = { "E", "D", "C", "B", "A", "S" }

-- what the elves and the bears are, over a plain fighter of their rank
local function role(kinds: { string }): any
	local hp, dmg, cd = 0, 0, 0
	for _, k in kinds do
		local d = Monsters.DEFS[k]
		hp += d.hp / Monsters.RANK_HP[d.rank] / #kinds
		dmg += d.dmg / Monsters.RANK_DMG[d.rank] / #kinds
		cd += d.cd / #kinds
	end
	return { hp = hp, dmg = dmg, cd = cd }
end
local ELF = role({ "ice_elf_scout", "ice_elf_hunter", "ice_elf_archer", "ice_elf_scout", "ice_elf_sentinel", "ice_elf_frostmage" })
local BEAR = role({ "ice_bear", "hoarfrost_bear", "ice_bear" })
print(string.format("        an elf is %.2f of a fighter's Health and %.2f of its blow, a bear %.2f and %.2f", ELF.hp, ELF.dmg, BEAR.hp, BEAR.dmg))

local kinds: any = {}
for rank = 1, 6 do
	kinds[rank] = {}
	for _, class in TEAM do
		rig.dress({ class = class, rank = rank, kind = "typical", up = 0 })
		local m = rig.measure()
		local cs = env.S.HunterLive.combatOf(rig.life)
		m.class = class
		m.taken = PW.taken(rig.life, { cs.tough, if env.S.HunterLive.progress then env.S.HunterLive.progress.taken(rig.player, rig.session) else 1 })
		m.haste, m.critChance, m.critMult = cs.haste, cs.crit, cs.critMult
		m.cd = {}
		m.leads = {}
		for r = rank, math.min(6, rank + 1) do
			m.leads[r] = PW.lead(rig.session, r)
		end
		for _, s in { "Q", "E", "R", "G" } do
			m.cd[s] = tonumber(rig.player.Character:GetAttribute("Cooldown" .. s)) or 20
		end
		kinds[rank][class] = m
	end
	local f = kinds[rank].fighter
	print(string.format("        a typical %s-rank fighter: blow %d, Health %d, taken %.2f", LETTER[rank], f.blow, f.health, f.taken))
end

local function night(read: number, count: number, skill: string, way: string, seed: number): (boolean, any)
	local s = seed * 7919 + 17
	local function R(): number
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
	local over = read >= 6
	local rank = math.min(6, read + 1)
	local form = 0.65 + 0.7 * R()
	local H = table.clone(HANDS[skill])
	for _, k in { "trash", "mark" } do
		H[k] *= form
	end
	local crew, leads = {}, {}
	for i = 1, count do
		local m = kinds[read][TEAM[(i - 1 + seed) % 6 + 1]]
		if count == 4 then
			m = kinds[read][({ "tanker", "healer", TEAM[({ 1, 3, 4, 6 })[seed % 4 + 1]], TEAM[({ 3, 4, 6, 1 })[seed % 4 + 1]] })[i]]
		end
		local time, sum = 0, 0
		for k = 1, 4 do
			time += STEP[k] * m.haste * m.tempo
			sum += SHARE[k]
		end
		local plain = m.blow / 1.3 * 1.1 * sum / time * H.swing * (1 + m.critChance * (m.critMult - 1))
		local moves = 0
		for _, k in { "Q", "E", "R", "G" } do
			moves += m[k] / (m.cd[k] + 1.5) * H.move
		end
		table.insert(crew, { m = m, class = m.class, full = m.health * SELF[m.class], hp = 1, plain = plain, moves = moves, potions = 2, sick = -9 })
		table.insert(leads, m.leads[rank])
	end
	table.sort(leads)
	local php, pdmg = Scaling.pressure(leads[math.ceil(#leads / 2)])
	local bhp, bdmg = Scaling.pressure(leads[math.ceil(#leads / 2)], "boss")
	local hpT = Monsters.RANK_HP[rank] * Scaling.RAID_HP[rank] * (if over then N.above.hp else 1) * (1 + N.crowd * (count - 1)) * N.hp[rank] * php
	local dmgT = Monsters.RANK_DMG[rank] * Scaling.RAID_DMG[rank] * (if over then N.above.dmg else 1) * N.dmg[rank] * pdmg
	local pool: any = {}
	local t, stop = 0, N.minutes[rank] * 60
	local log: any = { downs = 0, kills = 0, bosses = 0 }
	local function add(what: any, n: number, at: number?)
		for _ = 1, n do
			table.insert(pool, { hp = hpT * what.hp, dmg = dmgT * what.dmg, cd = what.cd, at = at or t })
		end
	end
	local function up(): any
		local out = {}
		for _, u in crew do
			if not u.out and not u.down then
				table.insert(out, u)
			end
		end
		return out
	end
	local function hurt(u: any, amount: number)
		u.hp -= math.min(amount, Scaling.oneBlow(rank) * u.full) / u.full
		if u.hp < 0.35 and u.hp > 0 and u.potions > 0 and t > u.sick then
			u.potions -= 1
			u.sick = t + 7
			u.hp = math.min(1, u.hp + 0.24)
		end
		if u.hp <= 0 then
			if u.potions > 0 and not u.saved then
				u.saved, u.hp = true, 0.18
				u.potions -= 1
			else
				u.down = t
				log.downs += 1
			end
		end
	end
	local wave, waveAt, meet = 0, 40, 30
	local bosses, boss = if way == "both" then { "elf", "bear" } else {}, nil
	local goAt = 150
	while t < stop do
		t += 0.5
		local here = up()
		if #here == 0 then
			log.t = t
			return false, log
		end
		-- the hunts, and who you walk into
		if t >= waveAt then
			wave += 1
			local last = stop - t <= 90
			local n = math.floor(3 + wave * 0.45 + 1.3 * (#here - 1) + (if last then 1 else 0))
			if wave % 4 == 3 then
				add(BEAR, math.max(1, math.floor(n / 2.4)))
			else
				add(ELF, n)
			end
			waveAt = t + (if last then 15 else math.max(44, 82 - wave * 3.4))
		end
		if t >= meet then
			-- (a round met: a careful crew sees some of them first and lets them pass)
			meet = t + 55 + 50 * R()
			if R() > (if skill == "well" then 0.45 else 0.25) then
				if R() < 0.3 then
					add(BEAR, 2)
				else
					add(ELF, 4)
				end
			end
		end
		if #bosses > 0 and not boss and t >= goAt and #pool <= 1 then
			local id = table.remove(bosses, 1)
			boss = { id = id, max = Monsters.RANK_HP[rank] * Scaling.BOSS.kind[2] * Scaling.RAID_HP[rank] * Scaling.BOSS.hp[rank] * Scaling.bossParty(count) * N.boss.hp * bhp * (if over then N.above.hp else 1), angry = log.bosses > 0 }
			boss.hp = boss.max
			boss.dmg = Monsters.RANK_DMG[rank] * 1.35 * Scaling.RAID_DMG[rank] * Scaling.BOSS.dmg[rank] * N.boss.dmg * bdmg * (if over then N.above.dmg else 1) * (if boss.angry then N.angry.dmg else 1)
			boss.next = t + 6
			boss.swing = t + 4
			add(if id == "elf" then ELF else BEAR, if boss.angry then 0 elseif id == "elf" then 8 else 3)
		end
		-- what the crew does
		local hit = 0
		for _, u in here do
			hit += (u.plain * 1.25 + u.moves * 2.1) * 0.5 * (if #here == 1 then 0.8 else 1)
		end
		if boss then
			local onBoss = 0
			for _, u in here do
				onBoss += (u.plain + u.moves) * 0.5
			end
			local share = if #pool > 0 then 0.35 else 1
			boss.hp -= onBoss * share * 0.85
			hit *= 1 - share
			if boss.hp <= 0 then
				log.bosses += 1
				goAt = t + 24
				boss = nil
				if log.bosses == 2 then
					log.t = t
					return true, log
				end
			else
				local two = boss.hp < boss.max * 0.5
				if t >= boss.next then
					boss.next = t + (if two then 4.4 else 5.8) * (if boss.angry then N.angry.pace else 1)
					for _, u in here do
						if R() < H.mark * 1.5 then
							hurt(u, boss.dmg * N.boss.mark * u.m.taken / SELF[u.class])
						end
					end
				end
				if t >= boss.swing then
					boss.swing = t + 1.6
					local u = here[1 + math.floor(R() * #here)]
					if R() < H.trash * 1.6 * NEAR[u.class] then
						hurt(u, boss.dmg * u.m.taken)
					end
				end
			end
		end
		while hit > 0 and #pool > 0 do
			local m = pool[1]
			local d = math.min(hit, m.hp)
			m.hp -= d
			hit -= d
			if m.hp <= 0 then
				table.remove(pool, 1)
				log.kills += 1
			end
		end
		-- and what the forest does: not more than four round one Hunter; who runs well meets fewer at once
		local able = math.min(#pool, math.ceil(4 * #here * (1 - H.kite * (if #here == 1 then 0.8 else 0.5))))
		for i = 1, able do
			local m = pool[i]
			if t - m.at > 3 and R() < 0.5 / m.cd then
				local u = here[1 + math.floor(R() * #here)]
				if not u.down and R() < H.trash * NEAR[u.class] * 1.6 then
					hurt(u, m.dmg * u.m.taken / SELF[u.class])
				end
			end
		end
		-- mending: a healer's, and what a body does out of a fight; and helping up
		for _, h in here do
			if h.class == "healer" and not h.down then
				local weak = nil
				for _, u in here do
					if not u.down and u.hp < 0.92 and (not weak or u.hp < weak.hp) then
						weak = u
					end
				end
				if weak then
					weak.hp = math.min(1, weak.hp + 0.011)
				end
			end
		end
		if #pool == 0 and not boss then
			for _, u in here do
				u.hp = math.min(1, u.hp + 0.002)
			end
		end
		for _, u in crew do
			if u.down and not u.out then
				if t - u.down > 40 then
					u.out = true
				elseif t - u.down > 4 and #here > 0 and R() < H.raise * 0.12 / (1 + #pool / (3 * #here)) then
					u.down, u.hp = nil, 0.35
				end
			end
		end
	end
	log.t = t
	return way ~= "both", log
end

local RUNS = 240
local function rate(read: number, count: number, skill: string, way: string): number
	local won, t, downs, kills = 0, 0, 0, 0
	for i = 1, RUNS do
		local ok, log = night(read, count, skill, way, i * 31 + count)
		won += if ok then 1 else 0
		t += log.t / RUNS
		downs += log.downs / RUNS
		kills += log.kills / RUNS
	end
	print(string.format("        reads %s  %d %-8s %-4s  %3.0f%%   (ends at %4.1f min, %4.1f downs, %3.0f killed)", LETTER[read], count, skill, way, won / RUNS * 100, t / 60, downs, kills))
	return won / RUNS
end
print("whole nights, " .. RUNS .. " each, fixed seeds")
local sum: any = {}
for _, read in { 1, 2, 3, 4, 5, 6 } do
	for _, way in { "hold", "both" } do
		for _, skill in { "well", "middling" } do
			for _, n in { 1, 2, 4 } do
				local key = way .. skill .. n
				local r = rate(read, n, skill, way)
				sum[key] = sum[key] or { least = 1, most = 0, all = 0 }
				local e = sum[key]
				e.least, e.most, e.all = math.min(e.least, r), math.max(e.most, r), e.all + r / 6
			end
		end
	end
end
local function between(key: string, a: number, b: number, words: string)
	local e = sum[key]
	check(e.least >= a and e.most <= b, string.format("%s: %.0f%% (%.0f to %.0f%% by rank)", words, e.all * 100, e.least * 100, e.most * 100))
end
between("holdwell4", 0.5, 0.88, "four who play well live through it more often than not")
between("holdmiddling4", 0.05, 0.42, "four who don't mostly don't")
between("holdwell2", 0.18, 0.7, "two who play well are in trouble")
between("holdwell1", 0.03, 0.3, "alone, playing well: a small chance")
between("holdmiddling1", 0, 0.08, "alone and not: hardly ever")
between("bothwell4", 0.12, 0.6, "both of them, four who play well")
between("bothwell1", 0, 0.12, "both of them alone: almost nobody")
check(sum.bothwell4.all < sum.holdwell4.all * 0.75, "killing both is much harder than holding out")
print(if env.failures() == 0 then "red_hard_check: PASS" else "red_hard_check: FAIL")
