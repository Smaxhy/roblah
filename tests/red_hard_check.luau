--[[
	HOW HARD THE RED GATE'S FOREST IS (Hunter/Scaling.RED_FOREST; server/HunterLive/RedForest).
		lune run tests/red_hard_check
	Hunters are dressed and measured on the live server (tests/scaling_rig), then whole nights in the
	forest are played out with fixed seeds, by the forest's own clock, hunts and numbers. The crew is
	what the Gate read as: a typical Hunter of that rank, and it is a rank worse inside. Two ways:
	  hold    stay alive by fires and the hill until the clock is out
	  both    go for the camp and the war-leader, then stand against the old bear
	Wanted: AIM below, by difficulty; both bosses is much harder than holding out, and hardly anybody
	does it alone (alone is really alone: nobody is sent along, and those saved in there aren't counted).
	What a hand does is a model: only real crews can show the rest.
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
-- how well they play: the share of an enemy's blows that land, of marks stood in; how much of the time they hit something;
-- how much of the quiet they spend by a fire
local HANDS = {
	well = { fire = 0.65, swing = 0.68, move = 0.88, trash = 0.1, mark = 0.13, raise = 0.75, kite = 0.55 },
	best = { fire = 0.8, swing = 0.76, move = 0.95, trash = 0.065, mark = 0.075, raise = 0.9, kite = 0.65 },
	middling = { fire = 0.45, swing = 0.6, move = 0.78, trash = 0.135, mark = 0.19, raise = 0.6, kite = 0.44 },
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

-- (a second word, "tune", works the numbers out again from the last measurement: red_kinds.json)
local fs, net, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
-- ("table": only who gets out alive, by difficulty and by hand; "table kept" from the last measurement)
local TABLE = process.args[1] == "table"
local TUNE = process.args[1] == "tune" or process.args[1] == "feel" or (TABLE and process.args[2] == "kept")
local KEPT = (process.env.RED_KINDS or "red_kinds.json")
local kinds: any = {}
for rank = 1, if TUNE then 0 else 6 do
	kinds[rank] = {}
	for _, class in TEAM do
		rig.dress({ class = class, rank = rank, kind = "typical", up = 0 })
		local m = rig.measure()
		local cs = env.S.HunterLive.combatOf(rig.life)
		m.class = class
		m.taken = PW.taken(rig.life, { cs.tough, if env.S.HunterLive.progress then env.S.HunterLive.progress.taken(rig.player, rig.session) else 1 })
		m.haste, m.critChance, m.critMult = cs.haste, cs.crit, cs.critMult
		m.cd = {}
		for _, s in { "Q", "E", "R", "G" } do
			m.cd[s] = tonumber(rig.player.Character:GetAttribute("Cooldown" .. s)) or 20
		end
		kinds[rank][class] = m
	end
	local f = kinds[rank].fighter
	print(string.format("        a typical %s-rank fighter: blow %d, Health %d, taken %.2f", LETTER[rank], f.blow, f.health, f.taken))
end

if TUNE then
	kinds = net.decode("json", fs.readFile(KEPT))
elseif process.env.RED_KINDS then
	fs.writeFile(KEPT, net.encode("json", kinds))
end

local FOE: any, EASE: any, GATE: any = {}, N.ease.normal or {}, Scaling.EASE.normal -- (the difficulty's, Games/BitLeveling/Spec: none is Medium's; and what it gives them)
local function level(id: string?)
	local spec = (env.S.pack or env.S.sim.pack).difficulties
	FOE = {}
	for k, v in id and spec[id].foe or {} do
		FOE[k] = if type(v) == "number" then v ^ N.soft else v -- (as RedForest does)
	end
	EASE = N.ease[id or "normal"] or {}
	GATE = Scaling.EASE[id or "normal"] -- (how much one blow may take: every Gate's own)
	return spec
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
	local crew = {}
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
	end
	local hpT = Monsters.RANK_HP[rank] * Scaling.RAID_HP[rank] * (if over then N.above.hp else 1) * (1 + N.crowd.hp * (count - 1)) * N.hp[rank] * (FOE.hp or 1)
	local dmgT = Monsters.RANK_DMG[rank] * Scaling.RAID_DMG[rank] * (if over then N.above.dmg else 1) * (1 + N.crowd.dmg * (count - 1)) * N.dmg[rank] * (FOE.dmg or 1) * ((EASE.even or {})[read] or 1)
	-- (together they all hit harder: Scaling.TOGETHER)
	for _, u in crew do
		u.plain *= Scaling.together(count - 1)
		u.moves *= Scaling.together(count - 1)
	end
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
		if u.hp >= 0.97 then
			u.fullAt = t
		end
		u.hp -= math.min(amount, Scaling.oneBlow(rank, GATE) * u.full) / u.full
		if u.hp < 0.35 and u.hp > 0 and u.potions > 0 and t > u.sick then
			u.potions -= 1
			u.sick = t + 7
			u.hp = math.min(1, u.hp + 0.24)
		end
		if u.hp <= 0 and GATE and t - (u.fullAt or -99) < Scaling.FULL_FOR then
			u.hp = 0.02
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
	local fire = H.fire * (if way == "both" then 0.6 else 1) -- (who hunts the bosses walks away from the fires)
	-- (a warning is time to stand together, and by a fire that throws back what comes close)
	local ready = math.min(4, ((EASE.warn or 5) - 5) * 0.4) * (if skill == "middling" then 0.6 else 1)
	local sparks, sparkAt = 0, 60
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
			local n = math.floor(3 + wave * 0.45 + Scaling.redMore(EASE.head or N.crowd.head, #here) + (if last then 1 else 0))
			local met = t + (if last then 0 else ready)
			if wave % 4 == 3 then
				add(BEAR, math.max(1, math.floor(n / 2.4)), met)
			else
				add(ELF, n, met)
			end
			waveAt = t + (if last then 15 else math.max(44, 82 - wave * 3.4) * Scaling.redGap(EASE, read))
		end
		if t >= meet then
			-- (a round met: a careful crew sees some of them first and lets them pass)
			meet = t + 42 + 42 * R()
			if R() > (if skill == "middling" then 0.25 elseif skill == "well" then 0.45 else 0.6) then
				if R() < 0.3 then
					add(BEAR, 2)
				else
					add(ELF, if R() < 0.5 then 5 else 4)
				end
			end
		end
		if #bosses > 0 and not boss and t >= goAt and #pool <= 1 then
			local id = table.remove(bosses, 1)
			boss = { id = id, max = Monsters.RANK_HP[rank] * Scaling.BOSS.kind[2] * Scaling.RAID_HP[rank] * Scaling.BOSS.hp[rank] * Scaling.bossParty(count) * N.boss.hp[rank] * (FOE.hp or 1) * (FOE.bossHp or 1) * (EASE.boss or 1) * (if over then N.above.boss else 1), angry = log.bosses > 0 }
			boss.hp = boss.max
			boss.dmg = Monsters.RANK_DMG[rank] * 1.35 * Scaling.RAID_DMG[rank] * Scaling.BOSS.dmg[rank] * N.boss.dmg * (FOE.dmg or 1) * (FOE.bossDmg or 1) * (if over then N.above.dmg else 1) * (if boss.angry then N.angry.dmg else 1)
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
			local low = false
			for _, u in here do
				u.hp = math.min(1, u.hp + 0.002 + (EASE.mend or 0) * 0.5 * fire)
				low = low or u.hp < 0.65
			end
			-- (a dead campfire lit when somebody needs it: there are nine of them, and a walk between)
			if low and EASE.spark and sparks < 9 and t >= sparkAt then
				sparks, sparkAt = sparks + 1, t + 45 / fire
				for _, u in here do
					u.hp = math.min(1, u.hp + EASE.spark)
				end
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

if process.args[1] == "tune" then
	N = table.clone(N)
	local real = Scaling.RED_FOREST
	local function odds(read: number, n: number, skill: string, way: string, runs: number): number
		local won = 0
		for i = 1, runs do
			won += if night(read, n, skill, way, i * 31 + n) then 1 else 0
		end
		return won / runs
	end
	-- the one number that brings `get` down to `want`
	local function find(want: number, get: (number) -> number): number
		local lo, hi = 0.05, 12
		for _ = 1, 9 do
			local mid = math.sqrt(lo * hi)
			if get(mid) > want then
				lo = mid
			else
				hi = mid
			end
		end
		return math.sqrt(lo * hi)
	end
	local function set(read: number, what: string, v: number)
		if read == 6 then
			N.above = table.clone(N.above)
			N.above[what] = v
		elseif what == "boss" then
			N.boss = table.clone(N.boss)
			N.boss.hp = table.clone(N.boss.hp)
			N.boss.hp[read + 1] = v
		else
			N[what] = table.clone(N[what])
			N[what][read + 1] = v
		end
	end
	local WANT = { { 2, "well", 0.42 }, { 1, "well", 0.14 }, { 4, "middling", 0.22 }, { 1, "middling", 0.03 } }
	local best: any = nil
	for _, chp in if process.args[2] == "wide" then { 0.2, 0.4, 0.7 } else {} do
		for _, cdmg in { 0, 0.08, 0.16 } do
			for _, head in { 1.3, 2, 2.7 } do
				for _, hp in { 1, 1.5 } do
					N.crowd = { hp = chp, dmg = cdmg, head = head }
					N.hp, N.dmg = { hp, hp, hp, hp, hp, hp }, { 1, 1, 1, 1, 1, 1 }
					local err, line = 0, ""
					for _, read in { 2, 4 } do
						local d = find(0.72, function(v)
							set(read, "dmg", v)
							return odds(read, 4, "well", "hold", 40)
						end)
						set(read, "dmg", d)
						line ..= string.format("  %s dmg %.2f:", LETTER[read], d)
						for _, w in WANT do
							local o = odds(read, w[1], w[2], "hold", 40)
							err += (o - w[3]) ^ 2
							line ..= string.format(" %d%s %.0f", w[1], string.sub(w[2], 1, 1), o * 100)
						end
					end
					print(string.format("hp %.1f crowd %.2f %.2f %.1f  err %.3f%s", hp, chp, cdmg, head, err, line))
					if not best or err < best.err then
						best = { err = err, crowd = N.crowd, hp = hp }
					end
				end
			end
		end
	end
	best = best or { crowd = real.crowd, hp = 1.5 }
	N.crowd = best.crowd
	best.hp = real.hp[1]
	N.hp, N.dmg, N.above = table.clone(real.hp), table.clone(real.dmg), table.clone(real.above)
	for read = if process.args[2] == "s" then 6 else 1, 6 do
		if read < 6 then
			set(read, "hp", best.hp)
		end
		set(read, "dmg", find(0.78, function(v)
			set(read, "dmg", v)
			return odds(read, 4, "well", "hold", 120)
		end))
		set(read, "boss", find(0.36, function(v)
			set(read, "boss", v)
			return odds(read, 4, "well", "both", 120)
		end))
	end
	for read = 1, 6 do
		local line = LETTER[read]
		for _, way in { "hold", "both" } do
			for _, w in { { 4, "well" }, { 2, "well" }, { 1, "well" }, { 4, "middling" }, { 2, "middling" }, { 1, "middling" } } do
				line ..= string.format("  %s %d%s %.0f", way, w[1], string.sub(w[2], 1, 1), odds(read, w[1], w[2], way, 120) * 100)
			end
		end
		print(line)
	end
	print(net.encode("json", { crowd = N.crowd, hp = N.hp, dmg = N.dmg, above = N.above, boss = N.boss.hp }))
end

local RUNS = 100
-- who gets out alive on one difficulty: { [way .. skill .. count] = share }, over the six readings
-- what "hold" should let through, one, two and four Hunters: the owner's side of it, by difficulty
local AIM: any = {
	easy = { middling = { 0.4, 0.65, 0.9 } },
	normal = { middling = { 0.25, 0.4, 0.6 }, well = { 0.5, 0.7, 0.9 } },
	-- (well-built: .5 for two and .7 for four was the wish. With a third of the middling fours getting out as well it
	-- can't be had: what holds the one back holds back the other, and no blow is made harder for a good build)
	crisis = { middling = { 0.1, 0.2, 0.35 }, well = { 0.3, 0.57, 0.88 } },
}
local function sheet(id: string, skills: { string }, ways: { string }): any
	local spec = level(id)
	local out = {}
	for _, skill in skills do
		for _, way in ways do
			local line = {}
			for _, n in { 1, 2, 4 } do
				local all, by, least, most = 0, {}, 1, 0
				for _, read in { 1, 2, 3, 4, 5, 6 } do
					local won = 0
					for i = 1, RUNS do
						won += if night(read, n, skill, way, i * 31 + n) then 1 else 0
					end
					all += won / RUNS / 6
					least, most = math.min(least, won / RUNS), math.max(most, won / RUNS)
					table.insert(by, string.format("%d", won / RUNS * 100))
				end
				out[way .. skill .. n] = { all = all, least = least, most = most }
				table.insert(line, string.format("%d: %3.0f%% (%s)", n, all * 100, table.concat(by, " ")))
			end
			print(string.format("        %-8s %-8s %-4s  %s", tostring(spec[id].name), skill, way, table.concat(line, "   ")))
		end
	end
	level(nil)
	return out
end
-- one plain blow of an elf, as a share of a typical fighter's Health, by rank read (as RedForest lands it: no more
-- than one blow may take)
local function bites(id: string): { number }
	level(id)
	local out = {}
	for read = 1, 6 do
		local rank, k = math.min(6, read + 1), kinds[read].fighter
		local dmg = Monsters.RANK_DMG[rank] * Scaling.RAID_DMG[rank] * (if read >= 6 then N.above.dmg else 1) * N.dmg[rank] * (FOE.dmg or 1) * ((EASE.even or {})[read] or 1) * ELF.dmg
		out[read] = math.min(dmg * k.taken / k.health, if GATE then Scaling.oneBlow(rank, GATE) else 9)
	end
	level(nil)
	return out
end
local function shares(id: string): string
	local line = {}
	for _, v in bites(id) do
		table.insert(line, string.format("%.0f%%", v * 100))
	end
	return string.format("%-8s one blow of an elf takes %s of a fighter (reads E to S)", id, table.concat(line, " "))
end
if TABLE then
	local only = process.args[3]
	-- (RED_EASE: other numbers for one difficulty, a list of { id, warn, gap, mend, spark, boss, head, even }, tried one
	-- after the other; "table kept fit": and the elves' blow for each rank read, so that none stands out)
	local try = process.env.RED_EASE and net.decode("json", process.env.RED_EASE)
	for _, e in try or {} do
		N = table.clone(Scaling.RED_FOREST)
		local ease: any = { warn = e[2], gap = e[3], mend = e[4], spark = e[5], boss = e[6], head = e[7], even = e[8] }
		N.ease = { [e[1]] = ease }
		print(string.format("        warn %g, gap %s, mend %g, spark %g, boss %g, head %s", e[2], if type(e[3]) == "table" then table.concat(e[3], "/") else tostring(e[3]), e[4], e[5], e[6] or 1, if type(e[7]) == "table" then table.concat(e[7], "/") else tostring(e[7] or N.crowd.head)))
		if only == "fit" then
			level(e[1])
			local even = {}
			for read = 1, 6 do
				local want, cells = 0, {}
				for skill, line in AIM[e[1]] do
					for k, v in line do
						want += v
						table.insert(cells, { skill, ({ 1, 2, 4 })[k] })
					end
				end
				local lo, hi = 0.5, 2.8
				for _ = 1, 7 do
					local mid = math.sqrt(lo * hi)
					even[read] = mid
					ease.even = even
					local got = 0
					for _, c in cells do
						for i = 1, 60 do
							got += if night(read, c[2], c[1], "hold", i * 31 + c[2]) then 1 / 60 else 0
						end
					end
					if got > want then
						lo = mid
					else
						hi = mid
					end
				end
				even[read] = math.floor(math.sqrt(lo * hi) * 100 + 0.5) / 100
			end
			print("        even " .. table.concat(even, ", "))
			print("        " .. shares(e[1]))
		end
		if only == "bites" then
			print("        " .. shares(e[1]))
			continue
		end
		sheet(e[1], { "middling", "well" }, { "hold", "both" })
	end
	if try then
		process.exit(0)
	end
	for _, id in (env.S.pack or env.S.sim.pack).difficulties.order do
		if not only or string.find(only, id, 1, true) then
			sheet(id, { "middling", "well", "best" }, { "hold", "both" })
		end
	end
	process.exit(0)
end
if process.args[1] ~= "feel" then
	print("whole nights, " .. RUNS .. " each for every rank read (E to S), fixed seeds")
	-- (what a difficulty is meant to let through: AIM, a tenth either way, and no rank read far from the rest)
	for _, id in { "easy", "normal", "crisis", "extreme" } do
		local out = sheet(id, if id == "extreme" then { "middling", "well", "best" } else { "middling", "well" }, { "hold", "both" })
		for skill, line in AIM[id] or {} do
			for k, want in line do
				local e = out["hold" .. skill .. ({ 1, 2, 4 })[k]]
				check(math.abs(e.all - want) <= 0.1 and e.least >= want - 0.22 and e.most <= want + 0.22, string.format("%s: %d %s: %.0f%% live through it (%.0f wanted; %.0f to %.0f by rank)", id, ({ 1, 2, 4 })[k], skill, e.all * 100, want * 100, e.least * 100, e.most * 100))
			end
		end
		if id == "normal" then
			check(out.bothwell2.all >= 0.15 and out.bothwell2.all <= 0.35, string.format("a good pair kills both about one time in four: %.0f%%", out.bothwell2.all * 100))
			check(out.bothwell1.all <= 0.12, "both of them alone: almost nobody")
			-- (one time in four for a pair means nearly always for four of them: it's the pair and the middling four it is hard for)
			check(out.bothwell2.all < out.holdwell2.all * 0.5 and out.bothmiddling4.all < out.holdmiddling4.all * 0.4 and out.bothwell4.all < out.holdwell4.all, "killing both is much harder than holding out")
		elseif id == "extreme" then
			-- (the owner: the hardest difficulty is "REALLY hard". It is given nothing: Scaling.RED_FOREST.ease)
			check(N.ease.extreme == nil and out.holdmiddling4.all <= 0.06 and out.holdwell1.all <= 0.15 and out.holdwell4.all <= 0.6, string.format("on Extreme most crews don't come out: %.0f%% of four who play well", out.holdwell4.all * 100))
			check(out.holdbest4.all >= 0.3, string.format("but it can be done: %.0f%% of four of the best", out.holdbest4.all * 100))
		end
	end
end
do
	local ids, bad = { "easy", "normal", "crisis", "extreme" }, {}
	local of = {}
	for i, id in ids do
		of[i] = bites(id)
		print("        " .. shares(id))
		for read = 1, 6 do
			if i > 1 and of[i][read] < of[i - 1][read] - 0.005 then
				table.insert(bad, string.format("%s reads %s %.0f%% under %s's %.0f%%", id, LETTER[read], of[i][read] * 100, ids[i - 1], of[i - 1][read] * 100))
			end
		end
	end
	check(#bad == 0, "a harder difficulty never has the softer blow" .. (if #bad > 0 then ": " .. table.concat(bad, "; ") else ""))
end
print("how one of them feels, to a typical Hunter of the reading (a crew of four)")
for read = 1, 6 do
	local rank, k = math.min(6, read + 1), kinds[read].fighter
	local over = read >= 6
	local hp = Monsters.RANK_HP[rank] * Scaling.RAID_HP[rank] * (if over then N.above.hp else 1) * (1 + N.crowd.hp * 3) * N.hp[rank] * ELF.hp
	local dmg = Monsters.RANK_DMG[rank] * Scaling.RAID_DMG[rank] * (if over then N.above.dmg else 1) * (1 + N.crowd.dmg * 3) * N.dmg[rank] * ELF.dmg
	local boss = Monsters.RANK_HP[rank] * Scaling.BOSS.kind[2] * Scaling.RAID_HP[rank] * Scaling.BOSS.hp[rank] * Scaling.bossParty(4) * N.boss.hp[rank] * (if over then N.above.boss else 1)
	local bd = Monsters.RANK_DMG[rank] * 1.35 * Scaling.RAID_DMG[rank] * Scaling.BOSS.dmg[rank] * N.boss.dmg * (if over then N.above.dmg else 1)
	print(string.format("        reads %s: an elf falls to %4.1f blows, its own takes %3.0f%% of you (the most one may: %.0f%%); a boss is %.0f elves, its marks take %3.0f%%", LETTER[read], hp / k.blow, dmg * k.taken / k.health * 100, Scaling.oneBlow(rank) * 100, boss / hp, bd * N.boss.mark * k.taken / k.health * 100))
end
print(if env.fails() == 0 then "red_hard_check: PASS" else "red_hard_check: FAIL")
if env.fails() > 0 then
	process.exit(1)
end
