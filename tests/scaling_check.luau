--[[
	THE DAMAGE MODEL, HELD TO ITS TARGETS (Hunter/Scaling, Hunter/Attributes, server/HunterLive/
	Power; docs/BALANCE.md has the tables and what they were before).
		lune run tests/scaling_check             the check
		lune run tests/scaling_check table       and print the whole table (for docs/BALANCE.md)
		lune run tests/scaling_check normal      stops after a normal player's bosses, every rank
		lune run tests/scaling_check early       those at E, D and C alone, and nothing before them
	It is long (every class is dressed and struck with at every rank). In parts, side by side:
		for k in 1 2 3; do lune run tests/scaling_check part=$k/3 save=DIR & done; wait
		lune run tests/scaling_check from=DIR        (the check itself, on what the parts measured)

	Every Hunter here is dressed on the live server (tests/scaling_rig) and every blow is read
	from the server's own messages; the fights are then played out with fixed seeds from those
	numbers and the Gate's own (Hunter/Monsters, Dungeon.TUNING).

	  1. the model's own sense; the soft caps bend and never fall back
	  2. what a typical and a best-in-slot Hunter do: a blow, a move, an ultimate, at every rank
	     and upgrade. A perfect A-rank stays far under 100,000 with everything stacked; S and each
	     upgrade are clearly over A
	  3. blows to kill at an even rank: trash 3 to 6 (a tenth less since Scaling.EDGE), an elite 12 to 20
	  4. a lone Hunter against a boss of their rank: 2.5 to 5 minutes, and usually won; one rank
	     over: a struggle; two over: usually lost
	  5. damage taken: no blow fells a prepared Hunter from full Health; higher Gates hurt more
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local wantTable = process.args[1] == "table"
local wantExtreme = process.args[1] == "extreme"
local EARLY = process.args[1] == "early" -- (a normal player at E, D and C only: for whoever changes what those pay or ask)
local LAST = if EARLY then 3 else 6
local fs, serde = require("@lune/fs"), require("@lune/serde")
local PART, PARTS, SAVE, FROM = nil, nil, nil, nil
for _, a in process.args do
	local k, n = string.match(a, "^part=(%d+)/(%d+)$")
	if k then
		PART, PARTS = tonumber(k), tonumber(n)
	end
	SAVE = string.match(a, "^save=(.+)$") or SAVE
	FROM = string.match(a, "^from=(.+)$") or FROM
end
-- (what has been measured, by name; a table's number keys are written "#1", as JSON has none)
local function packed(v: any): any
	if type(v) == "table" then
		local out = {}
		for k, x in v do
			out[if type(k) == "number" then "#" .. k else k] = packed(x)
		end
		return out
	elseif type(v) == "number" and (v ~= v or math.abs(v) == math.huge) then
		return "@" .. tostring(v)
	end
	return v
end
local function unpacked(v: any): any
	if type(v) == "table" then
		local out = {}
		for k, x in v do
			local n = string.match(tostring(k), "^#(%-?[%d%.]+)$")
			out[if n then tonumber(n) else k] = unpacked(x)
		end
		return out
	elseif v == "@inf" then
		return math.huge
	elseif v == "@-inf" then
		return -math.huge
	end
	return v
end
local known: { [string]: any } = {}
if FROM then
	for _, name in fs.readDir(FROM) do
		if string.find(name, "^part%d+%.json$") then
			for k, v in serde.decode("json", fs.readFile(FROM .. "/" .. name)) do
				known[k] = unpacked(v)
			end
		end
	end
end
local rig = Rig.new({ cframe = true })
local env = rig.env
local check = env.check
local L, shared = env.Loader, env.shared
local Scaling = L.require(shared.Hunter.Scaling)
local Attributes = L.require(shared.Hunter.Attributes)
local Monsters = L.require(shared.Hunter.Monsters)
local TUNE = L.require(env.server.HunterLive.Dungeon).TUNING
local DANGER = TUNE.DANGER -- (Hard and Extreme: the High-Danger world)
local DB = L.require(env.server.HunterLive.DungeonBuilder)
local PW = env.S.HunterLive.power

-- ── 1 ──
print("1. the model")
local bad = Scaling.problems()
check(#bad == 0, "Scaling is sound", table.concat(bad, "; "))
bad = Attributes.problems()
check(#bad == 0, "Attributes is sound: three builds a class", table.concat(bad, "; "))
do
	local ok = true
	local last, step = -1, math.huge
	for i = 0, 60 do
		local v = Scaling.soft(i / 10, 1, 1.3)
		if v <= last or (i > 11 and v - last > step + 1e-9) then
			ok = false
		end
		step = v - last
		last = v
	end
	check(ok and last < 2.3, "past a soft cap each point adds, and adds less")
	check(Scaling.through(Scaling.points(0.5)) > 0.55 and Scaling.through(Scaling.points(0.05)) >= Scaling.ARMOUR_FLOOR, "armor adds up as points and never lets nothing through")
end

-- (a move with a play tells the server what share of itself each hit is, and that alone is what its ceiling
-- goes by. A field with a play was once cut a second time, as if each hit were one tick of many: every
-- move, at every rank, by the sum. And the server weighs a move's hit nowhere else)
do
	local Abilities = L.require(shared.Hunter.Abilities)
	local fields, plays, off = 0, 0, {}
	for _, ab in Abilities.list do
		if ab.play then
			local field = ab.kind == "zone" or ab.kind == "construct"
			local n = if field then 25 else 10
			plays += 1
			fields += if field then 1 else 0
			for r = 1, 6 do
				local whole = Scaling.weightOf(ab.slot, r)
				local one, all = Scaling.hitWeight(ab, ab.slot, r, 1) / whole, Scaling.hitWeight(ab, ab.slot, r, 1 / n) * n / whole
				if math.abs(one - 1) > 1e-6 or math.abs(all - 1) > 1e-6 then
					table.insert(off, string.format("%s at rank %d: %.2f in one blow, %.2f in %d", ab.id, r, one, all, n))
				end
			end
		end
	end
	-- (and what a whole cast lands on one foe has a lid of its own, up to an A-rank who never rose)
	local sums = {}
	for r = 4, 6 do
		for _, up in { 0, 2 } do
			local had, sum, other = {}, 0, 0
			for _ = 1, 13 do -- (a move whose shares come to 1.3, every one of them as high as it can go)
				sum += Scaling.whole(had, "one", Scaling.landed(1e12, r, up, Scaling.weightOf("G", r) * 0.1), r, up)
			end
			other = Scaling.whole(had, "another", 5000, r, up)
			table.insert(sums, string.format("%d+%d %d", r, up, sum))
			local under = sum < 100000
			if other ~= 5000 or (r <= 5 and up == 0) ~= under and r > 4 then
				table.insert(sums, "wrong")
			end
		end
	end
	check(not table.find(sums, "wrong"), "a whole cast of an A-rank stays under 100,000 on one foe, however lucky; an upgrade and an S-rank go past it", table.concat(sums, ", "))
	check(fields > 200 and #off == 0, string.format("a move's hits together have one move's ceiling, in one blow or in many (%d with a play, %d of them fields)", plays, fields), off[1])
	local text = require("@lune/fs").readFile("src/server/HunterLive/init.luau")
	check(string.find(text, "Scaling.hitWeight(ab, slot, moveRank, share)", 1, true) and not string.find(text, "WEIGHT_TICK", 1, true) and not string.find(text, "Scaling.weightOf", 1, true), "and the server goes by that and nothing else")
end

-- ── the Gate's own numbers ──
local function packOf(rank: number): (number, number, number)
	local hp, dmg, cd, n = 0, 0, 0, 0
	for _, theme in DB.themes do
		for _, k in DB.monstersFor(theme, rank) do
			local d = Monsters.DEFS[k]
			if d.rank == rank and d.beh ~= "leader" and d.role ~= "elite" then
				hp += d.hp
				dmg += d.dmg
				cd += d.cd
				n += 1
			end
		end
	end
	return hp / n, dmg / n, cd / n
end
local BOSS_KIND = 1.6 -- (a boss counts as 1.5 to 1.7 of its Gate's own fighter: Scaling.BOSS.kind)
local gates = {}
for r = 1, 6 do
	local hp, dmg, cd = packOf(r)
	gates[r] = { hp = hp, dmg = dmg, cd = cd }
end
-- a Gate's numbers, the same for whoever walks in: trash, elite, boss (Health, blow)
local function gateFor(gate: number): any
	local g = gates[gate]
	local hp = g.hp * TUNE.CURVE_HP[gate]
	local dmg = g.dmg * TUNE.CURVE_DMG[gate]
	return {
		trash = hp, trashDmg = dmg, cd = g.cd * (if gate >= 4 then 1 - 0.05 * (gate - 2) else 1), elite = hp * Scaling.elite(gate),
		boss = hp * BOSS_KIND * Scaling.BOSS.hp[gate], bossDmg = dmg * 1.3 * Scaling.BOSS.dmg[gate],
	}
end

-- ── 2. measure ──
print("2. what they do")
local builds = {
	{ kind = "typical", up = 0 }, { kind = "best", up = 0 },
}
local measured: any = {}
local function measured_(class: string, rank: number, kind: string?, up: number?): any -- (whoever is dressed now)
	local m = rig.measure()
	local life = rig.life
	m.class, m.rank, m.kind, m.up = class, rank, kind, up
	m.taken = PW.taken(life, { 1 })
	local cs = env.S.HunterLive.combatOf(life)
	m.taken = PW.taken(life, { cs.tough, if env.S.HunterLive.progress then env.S.HunterLive.progress.taken(rig.player, rig.session) else 1 })
	m.haste, m.critChance, m.critMult = cs.haste, cs.crit, cs.critMult
	m.lead = {}
	for g = 1, 6 do
		m.lead[g] = PW.lead(rig.session, g)
	end
	m.cd = {}
	local ch = rig.player.Character
	for _, s in { "Q", "E", "R", "T", "G" } do
		m.cd[s] = tonumber(ch:GetAttribute("Cooldown" .. s)) or 20
	end
	table.insert(measured, m)
	return m
end
local function measure(class: string, rank: number, kind: string, up: number): any
	local name = table.concat({ class, rank, kind, up }, "/")
	if known[name] then
		local m = known[name]
		table.insert(measured, m)
		return m
	end
	rig.dress({ class = class, rank = rank, kind = kind, up = up })
	local m = measured_(class, rank, kind, up)
	known[name] = m
	return m
end
-- the hardest single hit an A-rank of this class can land, with everything on
local function hardest(class: string): any
	local name = "hardest/" .. class
	if not known[name] then
		local warned = #env.warnings
		rig.dress({ class = class, rank = 5, kind = "best", up = 3 })
		rig.life.flags.reawakened = true
		local top, what, tried, by = rig.hardest(3)
		local broke = {}
		for i = warned + 1, #env.warnings do
			if string.find(env.warnings[i], ":%d+: ") then
				table.insert(broke, env.warnings[i])
			end
		end
		known[name] = { top = top, what = what, tried = tried, by = by, broke = broke }
	end
	return known[name]
end
-- a Healer's whole casts with their lights: an A-rank who never rose with everything there is on the foe; one with
-- SS+, an S-rank with SS+ and a Monarch (SSS+) on the same dummy as everybody else's
local function overflow(): any
	local name = "overflow/healer"
	if not known[name] then
		rig.dress({ class = "healer", rank = 5, kind = "best", up = 0 })
		local top, what, threw, by = rig.overflow()
		local lights, at = 0, ""
		for id, x in by do
			if x[2] > lights then
				lights, at = x[2], id
			end
		end
		rig.dress({ class = "healer", rank = 5, kind = "best", up = 2 })
		local risen, which = rig.overflow(true)
		rig.dress({ class = "healer", rank = 6, kind = "best", up = 2 })
		local _, _, _, _, s = rig.overflow(true)
		rig.dress({ class = "healer", rank = 6, kind = "best", up = 3 })
		local _, _, _, _, crown = rig.overflow(true)
		known[name] = { top = top, what = what, threw = threw, lights = lights, at = at, risen = risen, which = which, s = s, crown = crown }
	end
	return known[name]
end
if PART then
	for i, class in Rig.CLASSES do
		if i % PARTS == PART % PARTS then
			for r = 1, 6 do
				measure(class, r, "typical", 0)
				measure(class, r, "best", 0)
				if r >= 4 then
					measure(class, r, "best", ({ [4] = 1, [5] = 2, [6] = 3 })[r])
				end
				if r > 1 then
					measure(class, r, "weak", 0)
				end
			end
			measure(class, 6, "best", 1)
			measure(class, 6, "best", 2)
			hardest(class)
			if class == "healer" then
				overflow()
			end
			print(string.format("  measured: %s (%.0f s)", class, os.clock()))
		end
	end
	local out = {}
	for k, v in known do
		out[k] = packed(v)
	end
	fs.writeFile(string.format("%s/part%d.json", SAVE or ".", PART), serde.encode("json", out))
	process.exit(0)
end
local rows: any = {}
for _, class in Rig.CLASSES do
	rows[class] = {}
	for r = 1, if EARLY then LAST + 1 else 6 do
		local e: any = { typical = measure(class, r, "typical", 0), best = if EARLY then nil else measure(class, r, "best", 0) }
		if r >= 4 and not EARLY then
			e.up = measure(class, r, "best", ({ [4] = 1, [5] = 2, [6] = 3 })[r])
		end
		rows[class][r] = e
	end
end
local topA, topS, topBlowA, castA, castRisen = 0, 0, 0, 0, 0
local levels = {}
if not EARLY then
for _, m in measured do
	if m.rank == 5 then
		topA = math.max(topA, m.Gtop, m.Rtop, m.Qtop, m.Etop)
		topBlowA = math.max(topBlowA, m.crit)
		if m.up == 0 then
			castA = math.max(castA, m.Q, m.R, m.G)
		else
			castRisen = math.max(castRisen, m.Q, m.R, m.G)
		end
	elseif m.rank == 6 then
		topS = math.max(topS, m.Gtop)
	end
end
check(topA < 100000, string.format("the biggest number any perfect A-rank build lands is %d: far under 100,000", topA), topA)
-- (the owner: "A ranks even with super strong gear can't deal 100K". Not worked out but struck, on the live
-- server: all they can wear, SSS+ (a re-awakened A-rank can hold it), a form on top, the strongest buff
-- there is, on a boss that is exposed, broken and nearly beaten; every move the class can use)
do
	local worst, line, broke = 0, {}, {}
	for _, class in Rig.CLASSES do
		local h = hardest(class)
		local top, what, tried, by = h.top, h.what, h.tried, h.by
		for _, w in h.broke do
			table.insert(broke, w)
		end
		local none = 0
		for _, n in by do
			none += if n <= 0 then 1 else 0
		end
		worst = math.max(worst, top)
		table.insert(line, string.format("%s %d with %s (%d moves struck)", class, top, what, tried - none))
		check(tried - none >= 8, string.format("%s: %d of %d moves landed on the dummy", class, tried - none, tried))
	end
	print("        " .. table.concat(line, "\n        "))
	check(#broke == 0, string.format("and every move works with a form on (%d broke)", #broke), broke[1])
	check(worst > 60000 and worst < 100000, string.format("no single hit of an A-rank passes 100,000, whatever is on them: the hardest is %d", worst), worst)
end
check(castA < 100000, string.format("even one whole cast of a storm or a host on one foe, every hit of it added, comes to %d", castA), castA)
do
	-- (a cast's lights were blows of nobody's: Pulse of Light came to 268,000 on one foe)
	local o = overflow()
	check(o.threw >= 3 and o.lights >= 12, string.format("a Healer at full Health throws light with their casts (%d moves do; %d lights with %s)", o.threw, o.lights, o.at))
	check(o.top > 60000 and o.top < 100000, string.format("and a whole cast of theirs on one foe, every light of it added, comes to %d (%s)", o.top, o.what), o.top)
	check(o.risen > o.top and o.risen < 330000, string.format("with SS+ it goes past that, to %d (%s)", o.risen, o.which), o.risen)
end
check(castRisen < 330000, string.format("with SS+ on top, a storm's many hits on one foe come to %d (none over %d)", castRisen, topA), castRisen)
check(topBlowA < 40000, string.format("and its biggest plain blow, a crit, is %d", topBlowA), topBlowA)
-- (Dec 26: the awakened forms were made stronger on purpose, SSS+ most of all; an A-rank stays under 100,000)
check(topS >= 250000 and topS < 520000, string.format("a perfect S-rank, risen all the way, lands %d", topS), topS)
check(topS > topA * 1.4, string.format("a perfect S-rank goes well past it (%d)", topS), topS)
do
	-- (the lights of an S-rank's cast have a lid; a Monarch's have none, and must not get one by the way)
	local o = overflow()
	check(o.s.top > o.risen and o.s.top < 520000, string.format("the most an S-rank Healer with SS+ lands with a cast and its lights is %d (%s)", o.s.top, o.s.what), o.s.top)
	check(o.crown.top > 520000, string.format("and a Monarch's lights have no lid: %d (%s)", o.crown.top, o.crown.what), o.crown.top)
end
do
	local order, gap = true, true
	local worst, spread, upLeast = 99, 0, 99
	for _, class in Rig.CLASSES do
		for r = 1, 6 do
			local e = rows[class][r]
			if r > 1 then
				local x = e.typical.blow / rows[class][r - 1].typical.blow
				worst = math.min(worst, x)
				if x < 1.6 then
					order = false
				end
			end
			spread = math.max(spread, e.best.blow / e.typical.blow)
			if e.best.blow < e.typical.blow * 1.4 then
				gap = false
			end
			if e.up then
				upLeast = math.min(upLeast, e.up.blow / e.best.blow)
			end
		end
	end
	check(order, string.format("every rank's blow is at least 1.6 times the one below's (least %.2f)", worst))
	check(gap, "best-in-slot gear and training are always felt: half again a typical blow, or more")
	check(upLeast >= 1.08, string.format("and a class upgrade on top of that is, too (a plain blow x%.2f at least, before its new moves)", upLeast))
	check(spread < 10.5, string.format("but no build is worth more than ten typical ones (most %.1f; it was 1,000)", spread), spread)
end

-- Hunter Level, 1 to 1,000, on the same Hunter in the same gear: always worth having, never a runaway
do
	local first, last, ok = nil, 0, true
	for _, lv in { 1, 50, 100, 200, 400, 700, 1000 } do
		rig.dress({ class = "fighter", rank = 6, kind = "typical", level = lv })
		local m = rig.measure()
		table.insert(levels, { level = lv, blow = m.blow, G = m.G, health = m.health })
		if m.blow < last * 0.99 then
			ok = false
		end
		first = first or m.blow
		last = m.blow
	end
	check(ok and last > first * 1.5 and last < first * 3.5, string.format("Hunter Level 1,000 makes an S-rank's blow %.1f times level 1's, rising all the way", last / first))
end

-- ── 3. blows to kill ──
print("3. blows to kill, at an even rank")
do
	local lo, hi, elo, ehi = 99, 0, 99, 0
	local blo, mend = 99, 0
	for _, class in Rig.CLASSES do
		for r = 1, 6 do
			local m = rows[class][r].typical
			local g = gateFor(r)
			local avg = m.blow * (1 + m.critChance * (m.critMult - 1))
			-- (a Mage opens with a spell)
			local first = if class == "mage" then m.Q / avg - 1 else 0
			local n, en = g.trash / avg, g.elite / avg
			if class == "healer" then
				mend = math.max(mend, n)
			else
				lo, hi, elo, ehi = math.min(lo, n), math.max(hi, n - first), math.min(elo, en), math.max(ehi, en - first)
			end
			local b = rows[class][r].up or rows[class][r].best
			local bg = gateFor(r)
			blo = math.min(blo, bg.trash / (b.blow * (1 + b.critChance * (b.critMult - 1))))
		end
	end
	-- (both a tenth under what they were: the owner wanted the Hunter a little stronger, Scaling.EDGE)
	check(lo >= 2.8 / Scaling.EDGE.blow and hi <= 6.4, string.format("trash: %.1f to %.1f blows (a Healer's lighter hand %.1f at most)", lo, hi, mend))
	check(mend <= 9, "and a Healer can still put things down alone")
	check(elo >= 9.95 / Scaling.EDGE.blow and ehi <= 21.5, -- (10.0 as it is printed: a new weapon in the lists moves it by a hundredth)
		 string.format("an elite: %.1f to %.1f blows (fewer with moves)", elo, ehi))
	check(blo <= lo / 3, string.format("and a perfect build feels it: %.1f blows, no monster made stronger for them", blo))
end

end -- (not EARLY)

-- a heavy blow, woven in at its best, against light ones alone: every family, no haste
do
	local Feel = env.Loader.require(env.shared.Hunter.WeaponFeel)
	local lo, hi, loId, hiId = 9, 0, "", ""
	for id in rig.Weapons.FAMILIES do
		local h = Feel.heavy(id, nil, 1)
		local tempo = Feel.of(id).tempo
		local best, plain = 0, 5.2 / 1.94
		for n = 0, 8 do
			local t, d = 0, 0
			for k = 1, n do
				local st = (k - 1) % 4 + 1
				t += Feel.STEP_WAIT[st] * tempo
				d += ({ 1, 1.1, 1.3, 1.8 })[st] * tempo
			end
			best = math.max(best, (d + Scaling.heavyBlow(h.recover)) / math.max(t + h.recover, h.wait))
		end
		local gain = best / plain
		if gain < lo then
			lo, loId = gain, id
		end
		if gain > hi then
			hi, hiId = gain, id
		end
	end
	check(lo >= 1.05 and hi <= 1.25, string.format("heavies woven in are worth it with every weapon and with none too much: +%.0f%% (%s) to +%.0f%% (%s)", (lo - 1) * 100, loId, (hi - 1) * 100, hiId))
end

-- ── 4. fights with fixed seeds ──
-- a Hunter who dodges most marks, swings when it's safe, and uses every move as it comes back
local NEAR: any = nil
local function rng(seed: number): () -> number
	local s = seed * 7919 % 2147483647 + 1
	return function(): number
		s = s * 48271 % 2147483647
		return s / 2147483647
	end
end
-- THE HANDS. Every basic blow is pressed through the game's own strings (Hunter/ComboStrings), so
-- what a string is worth, how long it takes and what Flow adds are the live numbers:
--   strings  what they press, one after another (L light, H heavy)
--   slip     how often a press misses its window and the string starts over
--   late     seconds after a blow lands before the next press
--   mash     eight clicks a second and nothing else
local Strings = L.require(shared.Hunter.ComboStrings)
local EXPERT = { strings = { "LLLH", "HH", "LLH", "LLLH", "LH" }, slip = 0.04, late = 0.04, swing = 0.72, mark = 0.09, melee = 0.02, trash = 0.06, move = 0.9 }
local SKILLED = { strings = { "LLLH", "LLLL", "LH", "LLLH", "LLLL", "HH" }, slip = 0.15, late = 0.1, swing = 0.62, mark = 0.2, melee = 0.05, trash = 0.13, move = 0.8 }
-- (someone who only clicks: never waits for a mark to pass, uses moves when they remember to)
local MASHER = { mash = true, slip = 0, late = 0, swing = 0.62, mark = 0.3, melee = 0.07, trash = 0.2, move = 0.6 }
-- A NORMAL PLAYER (the owner's yardstick for Easy, Medium and Hard): lands 60% of what they swing, is
-- caught by half of what is marked and by a quarter of what they stand next to
local NORMAL = { strings = { "LLLL", "LLLH", "LH" }, slip = 0.2, late = 0.15, swing = 0.7, lands = 0.6, mark = 0.5, melee = 0.25, trash = 0.25, move = 0.7 }
-- (what a boss's change of phase costs in time: its scene and the moment that follows; how often a normal
-- player wins that moment. Read off the live server: tests/play_pace_check boss)
local CHANGE = { scene = 2 + Scaling.PHASE.after, open = Scaling.PHASE.open, moment = 5, won = 0.6 }
local PLAIN = { "LLLL" }
local Cunning = L.require(env.server.HunterLive.BossCunning)
local WISE = { every = Cunning.KILL.every, share = Cunning.KILL.share, cap = Cunning.KILL.cap, hp = Cunning.HP, plain = Cunning.PLAIN }
local CAUGHT = require("./extreme_hands") -- (how often a mark of Extreme's boss lands on each of them)
EXPERT.caught, SKILLED.caught, MASHER.caught = CAUGHT.expert, CAUGHT.ordinary, CAUGHT.masher
local Cunning = L.require(env.server.HunterLive.BossCunning)
local WISE = { every = Cunning.KILL.every, share = Cunning.KILL.share, cap = Cunning.KILL.cap, hp = Cunning.HP, plain = Cunning.PLAIN }
-- how often a mark of Extreme's boss lands on each of them (tests/extreme_boss_check walks them through):
-- quick: one with less warning; shut: two at once; rolls, answer: how often they roll out, and the answer
-- to that roll lands; killing: one of the six marks of its killing string
EXPERT.caught = { quick = 0.11, shut = 0.15, rolls = 0.52, answer = 0.15, killing = 0.37 }
SKILLED.caught = { quick = 0.23, shut = 0.37, rolls = 0.62, answer = 0.24, killing = 0.55 }
MASHER.caught = { quick = 0.36, shut = 0.55, rolls = 0.3, answer = 0.6, killing = 0.9 }
-- WHAT A BOSS AT THE TOP HAS BESIDE THAT (server/HunterLive/BossRules; S-rank bosses, and A-ranks on Hard and
-- Extreme): in its second stage a guard that lets a third through until its own thing is done (finds: how
-- much of what they do there is done that way; half of the A-ranks have none), and a last tenth it can't be
-- hurried past, which bites whoever is caught in it. It learns, too: nobody here uses one move three times
-- running with no blow in between, so that costs them nothing
local TOP = L.require(env.server.HunterLive.BossRules).TUNE
local FALLS = { 3, 4.8, L.require(env.server.HunterLive.BossMoves).LAST_MOST } -- (its last attack: blows, seconds, the most one takes)
EXPERT.finds, SKILLED.finds, NORMAL.finds, MASHER.finds = 0.75, 0.6, 0.5, 0.3
local OPEN = 1.25 -- (a boss whose guard is broken: +0.25 in TARGET, server/HunterLive)
-- one Hunter's next blow, at `t`: what it does in shares of a medium blow, when the next may start.
-- s: their strings so far { st, i, k, seen, clicks }
local function blow(s: any, m: any, hands: any, t: number, R: () -> number): (number, number, any)
	local input, how = "L", {}
	if hands.mash then
		s.clicks += 1
		how.flail = s.clicks > 3
	else
		local list = hands.strings or PLAIN
		s.k += 1
		if s.k > #list[s.i] then
			s.i, s.k = s.i % #list + 1, 1
		end
		if s.k > 1 and R() < (hands.slip or 0.1) then
			Strings.reset(s.st)
			s.k = 1
		end
		input = string.sub(list[s.i], s.k, s.k)
	end
	local at = math.max(t, Strings.readyAt(s.st, m.family, input, m.haste, m.weapon, how))
	local flow = Strings.flow(s.st, at)
	local move = Strings.next(s.st, m.family, input, at, m.haste, m.weapon, how)
	local fresh = 1
	if move.fin then
		Strings.varied(s.st, move.path, at + move.last)
		if not move.light then
			fresh = Strings.stale(s.seen, move.path, at)
		end
	end
	-- (Flow is one more part of MOMENT, which already holds a little: three quarters of it shows)
	return move.mult / m.tempo * (1 + Strings.FLOW.each * flow * 0.75), math.max(at + move.wait, at + move.last + (hands.late or 0.1)), { guard = if move.fin then (move.guard or 1) * fresh else 0, flail = move.flail, heavy = not move.light }
end
local function newHands(): any
	return { st = Strings.new(), i = 1, k = 0, seen = {}, clicks = 0 }
end
-- what a class's own healing and guards are worth to it, as Health (its moves aren't played): a
-- Tanker's guards are up about a third of the time and turn half of it
local SELF = { fighter = 1.05, mage = 1.1, assassin = 1.1, tanker = 1.3, ranger = 1.05, healer = 1.1 }
-- MP AND THE CLASS WAYS (Hunter/ClassWays): the same numbers the server uses. BEHIND: how much of the
-- time an Assassin alone is at its back; FAR: a Ranger far enough off.
local Ways = L.require(shared.Hunter.ClassWays)
local MANA = rig.Abilities.MANA
local BEHIND, FAR = 0.45, 0.75
local BACK = rig.env.S.HunterLive.buffs.ROLE.backstab - 1
local TRY = { "G", "R", "E", "T", "Q" }
local Tally: any = nil -- (what a fight was made of, when somebody is counting)
-- one boss against one Hunter or several, with NPC allies or without: won, seconds
-- who: measured Hunters; o: { hands, allies = { rank... } (a healer first), start, ease }
local function fight(who: { any }, gate: number, seed: number, o: any): (boolean, number)
	local R = rng(seed)
	local hands = o.hands or SKILLED
	local g = gateFor(gate)
	local eh, ed = 1, 1 + Scaling.PARTY.peerDmg * (#who - 1)
	if o.cleared then
		eh, ed = Scaling.first(o.cleared, gate)
	end
	local hp = g.boss * Scaling.bossParty(#who) * eh * (o.soft or 1)
	local cun = o.cunning
	if cun then
		hp *= cun.hp
		ed *= cun.plain[gate]
	end
	local most, dmg = hp, g.bossDmg * Scaling.BOSS_BITE.any * ed * (o.bite or 1) * (if o.tilt then o.tilt[gate] else 1)
	if o.open then
		-- (one out in the world: its kind's own numbers times what its event asks, no Gate's curve)
		local soft = o.open.ease or 1
		hp = Scaling.openBoss(gate, o.open.n, o.open.part, o.open.floor) * soft
		most, dmg = hp, gates[gate].dmg * 1.3 * o.open.dmg * soft * Scaling.BOSS_BITE.any
	end
	local ease = o.ease
	if ease then -- (Easy, Medium and Hard: Scaling.EASE)
		hp *= ease.hp[gate]
		most, dmg = hp, dmg * ease.dmg[gate]
	end
	local phases = if ease then ease.phases[gate] else TUNE.BOSS_PHASES[gate]
	local phase, enraged = 1, false
	local cap = Scaling.oneBlow(gate, ease) * Scaling.BOSS_BITE.any
	local quiet = -1 -- (a scene: nobody does anything)
	local up: { any } = {}
	for _, m in who do
		table.insert(up, { m = m, full = m.health * SELF[m.class], hp = m.health * SELF[m.class] * (o.start or 0.9), s = newHands(), blowAt = 0, cd = { Q = 0, E = 1, R = 2, T = 5, G = 8 }, potions = 2, sick = 0, unit = m.blow / 1.3, mp = 1, castAt = -9, way = { n = 0 }, step = Ways.step(m.rank) })
	end
	local allies: { any } = {}
	for k, r in o.allies or {} do
		-- (server/HunterLive/Allies: a plain blow a second or so, a move every few; a healer's heals)
		table.insert(allies, { rank = r, healer = k == 1, hp = Scaling.RANK_HP[r], full = Scaling.RANK_HP[r], dps = Scaling.typicalUnit(r) * Scaling.ALLY * 1.4 * (if k == 1 then 0.8 else 2.4), healAt = 3 })
	end
	local t, nextMark, nextSwing = 0, 6, 2
	local answered, killAt = -99, math.huge
	local guard, openUntil, restUntil = 0, -1, -1
	local openFrom = math.huge
	local top = not o.open and (gate >= 6 or gate == 5 and (cun ~= nil or o.hard == true))
	local asks = top and (gate >= 6 or seed % 2 == 0)
	local endAt, ended = nil, false
	local together = if o.open then 1 else Scaling.together(#who - 1)
	local function deal(_u: any, n: number, what: string)
		n *= together
		n *= if t < openUntil then OPEN else 1
		n *= if o.open or o.noTire then 1 else Scaling.tired(if ease then ease.tire elseif cun then Scaling.TIRE.extreme else nil, t)
		if asks and phase == 2 and t >= openUntil and R() >= hands.finds then
			n *= TOP.OWN
		end
		if top and not ended then
			n = math.min(n, math.max(0, hp - most * (if endAt then TOP.HELD else TOP.LAST - 0.001)))
		end
		if ease and phase < phases then -- (no blow takes it past the next change)
			n = math.min(n, math.max(0, hp - most * (1 - phase / phases)) + 0.01)
		end
		hp -= n
		if Tally then
			Tally[what] = (Tally[what] or 0) + n
		end
	end
	-- (a Fighter's Fury: how much of it, and one more)
	local function fury(u: any): number
		return if u.m.class == "fighter" and (u.furyTo or 0) > t then u.fury or 0 else 0
	end
	local function rouse(u: any)
		if u.m.class == "fighter" then
			local V = Ways.of.fighter.v
			u.fury, u.furyTo = math.min(V.furyMost, fury(u) + 1), t + V.furyFor
		end
	end
	local function earn(u: any, share: number, string_: boolean?)
		local n = Ways.earned(share, u.m.faster or 0, string_ and u.mp < Ways.LOW)
		u.mp = math.min(1, u.mp + n)
		if Tally then
			Tally.earned += n
		end
	end
	local function letGo(u: any, V: any)
		local g = u.way.g or 0
		if g >= V.start then
			deal(u, u.unit * 1.3 * (if u.step >= 4 then V.big else V.most) * g, "way")
			u.way.g = 0
			if u.step >= 4 then
				u.hp = math.min(u.full, u.hp + u.full * V.mend * g)
			end
		end
	end
	while hp > 0 and #up > 0 and t < (if o.open then 780 else 900) do
		t += 0.1
		for _, u in up do
			local m = u.m
			if t >= u.blowAt then
				if R() < hands.swing then
					local w, V = u.way, Ways.of[m.class].v
					local rush = m.class == "assassin" and (w.rush or 0) > t
					local haste = m.haste
					if rush then
						m.haste = haste * (1 - V.haste)
					end
					local share, nextAt, did = blow(u.s, m, hands, math.max(u.blowAt, t - 0.1), R)
					m.haste = haste
					local ender = did.guard > 0 and not did.flail
					local edge, sure = 0, m.critChance
					if m.class == "assassin" and R() < BEHIND * (if hands.mash then 0.4 else 1) then
						edge += BACK
						sure += 0.1 + (if rush then V.crit else 0)
						earn(u, V.behindMp)
						u.hp = math.min(u.full, u.hp + u.full * V.keep)
						if rush and u.step >= 4 then
							w.n += 1
							if w.n % V.shadowEvery == 0 then
								deal(u, u.unit * 1.3 * V.shadow, "way")
							end
						end
					elseif m.class == "ranger" and R() < FAR then
						edge += 0.15
						w.n += 1
						if w.n % V.every == 0 then
							edge += V.edge
							earn(u, V.mp)
							u.hp = math.min(u.full, u.hp + u.full * V.keep)
							if u.step >= 3 then
								w.open = t + V.openFor
							end
						end
						if (w.open or 0) > t then
							edge += V.open
						end
					elseif m.class == "fighter" and ender then
						rouse(u)
						if u.step >= 2 and (w.ender or 0) > t then
							edge += V.ender
							w.ender = 0
						end
						w.follow = t + V.window
					elseif m.class == "mage" then
						earn(u, V.blowMp)
						u.hp = math.min(u.full, u.hp + u.full * V.drink)
					elseif m.class == "healer" and ender then
						w.n = math.min(if u.step >= 4 then V.marks4 else V.marks, w.n + (if did.heavy then 2 else 1))
					end
					if ender then
						earn(u, (if did.heavy then Ways.EARN.heavy else Ways.EARN.ender) * (if m.class == "fighter" then V.enderMp else 1), true)
						if m.class == "tanker" and did.heavy then
							letGo(u, V)
						end
					end
					if m.class == "fighter" then
						edge += fury(u) * V.fury
					end
					if R() < (hands.lands or 1) then
						deal(u, u.unit * share * (1 + Scaling.soft(edge, 0.5, 0.7)) * (if R() < sure then m.critMult else 1), "blow")
					end
					u.blowAt = nextAt
					-- (its guard: server/HunterLive/GuardBreak; being clicked at only hardens it)
					if t >= restUntil and did.guard > 0 then
						guard += did.guard
						if guard >= 8 + math.min(7, #who - 1) * 2 then
							guard, openUntil, restUntil = 0, t + 3.2, t + 7
							for _, x in up do
								earn(x, Ways.EARN.guard)
							end
							rouse(u)
							if m.class == "fighter" and u.step >= 3 then
								u.cd.R = math.max(t, u.cd.R - Ways.of.fighter.v.sooner)
								earn(u, Ways.of.fighter.v.mana)
							end
							nextMark, nextSwing = math.max(nextMark, t + 2), math.max(nextSwing, t + 1.35)
						end
					end
				else
					u.blowAt = t + 0.55 -- (stepping out of a mark)
					Strings.reset(u.s.st)
					u.s.k, u.s.clicks = 99, 0
				end
			end
			-- MP comes back slowly, slower while they cast
			u.mp = math.min(1, u.mp + 0.1 * MANA.regen * (1 + (m.faster or 0)) * (if t - u.castAt > Ways.CAST_CALM then 1 else Ways.CAST_REGEN))
			local waits, short = false, false
			for _, s in TRY do
				if t >= u.cd[s] and R() < 0.15 then
					local V, w = Ways.of[m.class].v, u.way
					local cost, more, hollow = m.cost[s] or 0.2, 0, 1
					-- (measured on someone at 2% Health, where a Healer's do half as much again)
					local heal = ((m.heals or {})[s] or 0) / (if m.class == "healer" and u.step >= 2 then 1 + V.more else 1)
					if m.class == "fighter" and (w.follow or 0) > t then
						cost *= 1 - V.cheaper
						more += V.moment
					elseif m.class == "mage" then
						more += w.n * V.each
						if w.n >= V.most and u.step >= 2 and (s == "R" or s == "G") then
							cost *= 1 - V.cheaper
						end
					end
					-- (someone who plays: keeps the bar for an ultimate that is nearly back, waits for a
					-- string's end to follow up, and heals when it is needed or when it will burst)
					local wise = not hands.mash
					local skip = wise and ((s ~= "G" and s ~= "Q" and u.cd.G - t < 6 and u.mp - cost < (m.cost.G or 0) * 0.8)
						or (m.class == "fighter" and (w.follow or 0) <= t and R() < 0.8)
						or (heal > 0.02 and (m[s] or 0) <= (m.dry[s] or 0) * 1.05 and u.hp > u.full * 0.7 and w.n < 3)
						or ((m[s] or 0) <= 0 and heal <= 0))
					if not skip and (u.mp < cost or (s == "Q" and Ways.hollow(u.mp, 1, cost))) then
						if s == "Q" then
							cost, hollow = 0, Ways.HOLLOW
						else
							short = true
							skip = true
						end
					end
					if not skip then
						u.cd[s] = t + m.cd[s]
						if R() < hands.move then
							u.mp -= cost
							u.castAt = t
							-- (a move that ends a string of blows: Hunter/ComboStrings.cast)
							u.s.st.struck = true
							local link = Strings.cast(u.s.st, "skill" .. s, { kind = if s == "E" then "dash" else "slash" }, t, { grace = Strings.GRACE })
							more += (link.edge or 0) * 0.75
							if link.how == "end" then
								u.s.k, u.s.clicks = 99, 0
							end
							if Tally then
								Tally.casts += 1
								Tally.hollow += if hollow < 1 then 1 else 0
								Tally[s] = (Tally[s] or 0) + 1
							end
							-- (a heal goes to whoever needs it most; what is over becomes light)
							local dmg = (m[s] or 0) * (if R() < (if hands.lands then (1 + hands.lands) / 2 else 1) then 1 else 0)
							if heal > 0.02 then
								local weak = u
								for _, x in up do
									if x.hp / x.full < weak.hp / weak.full then
										weak = x
									end
								end
								if (weak.wearyAt or 0) < t then
									weak.weary = 0
								end
								local got = heal * (1 - math.min(V.wearyMost, (weak.weary or 0) * V.weary)) * (if weak == u then V.own * (o.wounds or 1) else 1)
								weak.weary, weak.wearyAt = (weak.weary or 0) + 1, t + V.wearyFor
								local need = math.min(got, 1 - weak.hp / weak.full) / heal
								weak.hp = math.min(weak.full, weak.hp + weak.full * got * hollow * (if weak.hp < weak.full * V.low and u.step >= 2 then 1 + V.more else 1))
								dmg = (m.dry[s] or 0) + (dmg - (m.dry[s] or 0)) * (1 - need)
								if w.n > 0 then
									deal(u, u.unit * 1.3 * V.burst * w.n, "way")
									earn(u, V.burstMp * w.n)
									w.n = 0
								end
							end
							local edge = 0
							if m.class == "assassin" and R() < BEHIND then
								edge += BACK + (if u.step >= 3 and (w.rush or 0) > t then Ways.of.assassin.more.behindMove else 0)
							elseif m.class == "ranger" and R() < FAR then
								edge += 0.15 + (if R() < 1 / V.every then V.edge else 0)
							elseif m.class == "fighter" then
								edge += fury(u) * V.fury
							end
							deal(u, dmg * hollow * (1 + Scaling.soft(more, 0.4, 0.4)) * (1 + Scaling.soft(edge, 0.5, 0.7)), "move")
							if m.class == "fighter" then
								w.ender = t + V.enderFor
								if (w.follow or 0) > t then
									w.n += 1
									w.follow = 0
									u.hp = math.min(u.full, u.hp + u.full * V.keep)
									if u.step >= 4 and w.n % V.echoEvery == 0 then
										deal(u, dmg * hollow * V.echo, "way")
									end
								end
							elseif m.class == "assassin" and s == "E" then
								w.rush = t + V.last
							elseif m.class == "mage" then
								if w.n >= V.most and (s == "R" or s == "G") then
									u.ward, u.wardTo = u.full * V.keep, t + V.keepFor
									if u.step >= 4 then
										deal(u, dmg * V.echo, "way")
									end
									w.n = 1
								else
									w.n = if w.was == s then 1 else math.min(V.most, w.n + 1)
								end
								w.was = s
								if u.step >= 3 and R() < 0.6 then
									earn(u, cost * V.back)
								end
							elseif m.class == "tanker" and s == "R" then
								letGo(u, V)
							end
						end
					end
				elseif t >= u.cd[s] then
					waits = true
				end
			end
			if Tally then
				Tally.time += 0.1
				Tally.low += if u.mp < Ways.LOW then 0.1 else 0
				Tally.short += if short then 1 else 0
			end
			if u.hp < u.full * 0.35 and u.potions > 0 and t > u.sick then
				u.potions -= 1
				u.sick = t + 6
				u.hp = math.min(u.full, u.hp + u.full * 0.45)
				earn(u, Ways.EARN.potion)
			end
		end
		for _, a in allies do
			hp -= a.dps * 0.1
			if a.healer and t >= a.healAt then
				local weak = nil
				for _, u in up do
					if u.hp < u.full * 0.85 and (not weak or u.hp / u.full < weak.hp / weak.full) then
						weak = u
					end
				end
				if weak then
					a.healAt = t + 4
					weak.hp = math.min(weak.full, weak.hp + weak.full * ({ 0.06, 0.06, 0.065, 0.07, 0.075, 0.08 })[a.rank])
				end
			end
		end
		-- (a Tanker's raised guard takes a quarter off what hits the others, half the time, and fills;
		-- a Healer keeps one standing: server/HunterLive/Ways)
		local function reach(u: any, n: number): number
			for _, x in up do
				if x ~= u and x.m.class == "tanker" and x.step >= 2 and R() < (if hands.mash then 0.2 else 0.5) then
					x.way.g = math.min(1, (x.way.g or 0) + Ways.grudge(n * Ways.of.tanker.v.coverCut / x.full))
					return n * (1 - Ways.of.tanker.v.coverCut)
				end
			end
			return n
		end
		-- (Extreme: a boss's blows go through part of what armour stops)
		local function taken(u: any): number
			return u.m.taken + (1 - u.m.taken) * (o.pierce or 0)
		end
		-- (a Mage's ward stands before their Health)
		local function soak(u: any, n: number): number
			local w = if (u.wardTo or 0) > t then math.min(n, u.ward or 0) else 0
			u.ward = (u.ward or 0) - w
			n -= w
			-- (a Fighter's Fury takes its share last, as the server does it)
			n *= 1 - fury(u) * Ways.of.fighter.v.furyGuard
			if n > 0 then
				rouse(u)
			end
			return n
		end
		if top and not ended then
			hp = math.max(hp, most * TOP.HELD) -- (their allies can't hurry it either)
			if not endAt and hp <= most * TOP.LAST and quiet < t then
				endAt = t + TOP.GATHER + FALLS[2] * (if ease then ease.warn else 1)
				nextMark, nextSwing = endAt + TOP.PAUSE + 1, endAt + TOP.PAUSE
			elseif endAt and t >= endAt then
				ended = true
				openUntil = math.max(openUntil, t + TOP.PAUSE)
				for _, u in up do
					for _ = 1, FALLS[1] do
						-- (warned of for longer than any other mark of its)
						if R() < (if cun then hands.caught.quick else hands.mark * 0.7) then
							u.hp -= soak(u, reach(u, math.min(dmg * 1.4 * taken(u), u.full * FALLS[3])))
						end
					end
				end
			end
		end
		-- a mark is for one of them; whoever stands near it may be caught too
		if t >= nextMark then
			nextMark = t + (math.max(3.2, 7 - phase * 1.2) + R() * 1.5) * (if ease then ease.pace else 1)
			if ease then
				-- (its arm stays down while a mark falls; after a big one, two in five, it stands open)
				nextSwing = math.max(nextSwing, t + 1.3)
				if R() < 0.4 then
					openUntil = math.max(openUntil, t + 1.4 + ease.open)
					nextSwing, nextMark = math.max(nextSwing, t + 1.4 + ease.open), math.max(nextMark, t + 1.7 + ease.open)
				end
			end
			local at = 1 + math.floor(R() * (#up + #allies))
			-- (Extreme: from its second phase on a third of its marks come two at once; and its killing string,
			-- at each new phase and every so often, takes one big bite)
			local killing = cun and t >= killAt
			local chance = if killing then hands.caught.killing elseif not cun then hands.mark
				elseif phase >= 2 and R() < 0.35 then hands.caught.shut else hands.caught.quick
			if killing then
				-- (some six seconds of it, then it stands open: nothing else comes meanwhile)
				killAt = t + cun.every
				nextMark, nextSwing = t + 9.5, t + 9
				openUntil = math.max(openUntil, t + 3)
			end
			local most1 = if killing then cun.cap * Scaling.BOSS_BITE.any else cap
			-- (a Tanker meets it with their guard up, as often as anything else)
			local met = killing and not hands.mash and R() < 0.45
			local blow1 = dmg * 1.35 * (if killing then cun.share else 1)
			for k, u in up do
				if R() < chance * (if k == at or killing then 1 else 0.35) then
					u.hp -= soak(u, reach(u, math.min(blow1 * taken(u), u.full * most1 * (if met and u.m.class == "tanker" then 0.35 else 1))))
					if Tally then
						Tally[if killing then "killed" else "marked"] = (Tally[if killing then "killed" else "marked"] or 0) + math.min(blow1 * taken(u) / u.full, most1)
						Tally[if killing then "kills" else "marks"] = (Tally[if killing then "kills" else "marks"] or 0) + 1
					end
					if u.m.class == "tanker" then
						u.way.g = math.min(1, (u.way.g or 0) + Ways.grudge(math.min(dmg * 1.35 * taken(u) / u.full, cap)) * Ways.of.tanker.v.own)
					end
				elseif k == at and cun and not killing and t - answered > 4.5 and R() < 0.55 and R() < hands.caught.rolls and R() < hands.caught.answer then
					-- (it answered their roll)
					answered = t
					u.hp -= soak(u, reach(u, math.min(dmg * 1.1 * taken(u), u.full * cap)))
					if Tally then
						Tally.answers = (Tally.answers or 0) + 1
					end
				elseif k == at and not hands.mash then
					-- (slipped at the last moment, one time in three)
					if R() < 0.33 then
						earn(u, Ways.EARN.dodge)
						if u.m.class == "assassin" then
							u.way.rush = t + Ways.of.assassin.v.last
							u.hp = math.min(u.full, u.hp + u.full * Ways.of.assassin.v.slip)
						end
					end
				end
			end
			for k, a in allies do
				if R() < 0.3 * (if k + #up == at then 1 else 0.35) then
					a.hp -= dmg * 1.35 * 0.45
				end
			end
		end
		if t >= nextSwing then
			nextSwing = t + 1.3
			local at = 1 + math.floor(R() * (#up + #allies))
			local u = up[at]
			if u then
				if u.m.class == "tanker" and not hands.mash and R() < 0.45 then
					-- (a Tanker meets it with their guard, and turns some of it)
					local V = Ways.of.tanker.v
					local parry = R() < 0.25
					u.way.g = math.min(1, (u.way.g or 0) + (if parry then 0.34 else Ways.grudge(dmg * 0.78 * 0.6 / (u.m.health))))
					earn(u, if parry then Ways.EARN.parry + V.parryMp else V.blockMp)
				end
				if R() < hands.melee * NEAR[u.m.class] then
					u.hp -= soak(u, reach(u, math.min(dmg * taken(u), u.full * cap)))
				end
			elseif R() < 0.2 then
				allies[at - #up].hp -= dmg * 0.45
			end
		end
		for k = #up, 1, -1 do
			if ease then -- (nobody goes from full to nothing in four seconds: Scaling.FULL_FOR)
				local u = up[k]
				if u.hp >= u.full * 0.97 then
					u.fullAt = t
				elseif u.hp <= 0 and t - (u.fullAt or -99) < Scaling.FULL_FOR then
					u.hp = u.full * 0.02
				end
			end
			if up[k].hp <= 0 then
				for _, x in up do
					if x.m.class == "healer" and x.step >= 3 and (x.saveAt or 0) <= t and (x ~= up[k] or (x.ownAt or 0) <= t) then
						x.saveAt = t + Ways.of.healer.v.saveCd
						if x == up[k] then
							x.ownAt = t + Ways.of.healer.v.saveOwn
						end
						up[k].hp = up[k].full * Ways.of.healer.v.save
						break
					end
				end
			end
			if up[k].hp <= 0 then
				table.remove(up, k)
			end
		end
		for k = #allies, 1, -1 do
			if allies[k].hp <= 0 then
				table.remove(allies, k)
			end
		end
		if t >= openFrom then
			openUntil, openFrom = t + 6, math.huge
		end
		local want = math.min(phases, 1 + math.floor((1 - hp / most) * phases))
		if want > phase then
			dmg *= Scaling.BOSS.phases ^ ((want - phase) / (phases - 1))
			phase = want
			if ease then
				t += CHANGE.scene
				-- (it stands open first; then the moment, in which they go on hitting it)
				openUntil = t + CHANGE.open
				local over = openUntil + CHANGE.moment
				nextMark, nextSwing = over + 2, over + 1.5
				if R() < CHANGE.won then
					openFrom = over
				else
					for _, u in up do
						u.hp -= u.full * 0.12
					end
				end
				for _, u in up do
					u.fullAt = if u.hp > u.full * 0.97 then t else u.fullAt
				end
			end
			killAt = t
		end
		if not enraged and ((not o.open and t > Scaling.BOSS.enrage[gate]) or hp < most * TUNE.ENRAGE.at) then
			enraged = true
			dmg *= if ease then ease.rage else TUNE.ENRAGE.dmg
		end
	end
	return hp <= 0 and #up > 0, t
end
NEAR = { fighter = 1, assassin = 1, tanker = 1, mage = 0.5, ranger = 0.4, healer = 0.6 } -- (how much of the time a boss's own arm can reach them)
local N = 40
local function many(who: { any }, gate: number, o: any?): (number, number)
	local won, time = 0, 0
	for i = 1, N do
		local ok, t = fight(who, gate, i * 31 + gate, o or {})
		if ok then
			won += 1
			time += t
		end
	end
	return won / N, if won > 0 then time / won else 0
end
-- ON EASY, MEDIUM AND HARD (the owner, after playing: "the boss overall is very strong"): a normal
-- player, alone, in middling gear, against a boss of their own rank, and of the rank below. lune run
-- tests/scaling_check normal prints only this
local function onDifficulty(id: string, gate: number, o: any?): any
	local pack = Rig.pack or env.pack
	local d = pack.difficulties[id]
	local foe, danger = d.foe or {}, d.world == "crisis"
	local out = o or {}
	out.ease = Scaling.EASE[id]
	out.hard = id == "crisis"
	out.soft = (foe.hp or 1) * (foe.bossHp or 1) * (if danger then DANGER.hp[gate] else 1)
	out.bite = (foe.dmg or 1) * (foe.bossDmg or 1) * (if danger then DANGER.dmg[gate] else 1)
	return out
end
-- (what is not said to be anything else is on Hard)
local function fights(m: any, gate: number, hands: any?, id: string?): (number, number)
	return many({ m }, gate, onDifficulty(id or "crisis", gate, { hands = hands }))
end
do
	local WANT = { easy = { 30, 50, 0.95 }, normal = { 40, 70, 0.85 }, crisis = { 55, 90, 0.7 } } -- (the owner: "bosses take SUPER long". It was 45-75, 60-100, 80-130)
	print("A NORMAL PLAYER, alone, against a boss of their rank (seconds, won)")
	for _, id in { "easy", "normal", "crisis" } do
		local w = WANT[id]
		local fast, slow, least, most, bits, lead = 999, 0, 1, 0, {}, 1
		for r = 1, LAST do
			local cells, won, time = {}, 0, 0
			for _, class in Rig.CLASSES do
				local rate, secs = many({ rows[class][r].typical }, r, onDifficulty(id, r, { hands = NORMAL }))
				-- (an E-rank boss is the first one anybody meets: a little longer is meant)
				fast, slow = math.min(fast, secs), math.max(slow, if r == 1 then secs / 1.15 else secs)
				won += rate / 6
				time += secs / 6
				table.insert(cells, string.format("%s %.0f s %.0f%%", string.sub(class, 1, 4), secs, rate * 100))
				if r < 6 then
					lead = math.min(lead, (many({ rows[class][r + 1].typical }, r, onDifficulty(id, r, { hands = NORMAL }))))
				end
			end
			least, most = math.min(least, won), math.max(most, won)
			table.insert(bits, string.format("%s  %.0f s, %.0f%%   (%s)", Rig.LETTER[r], time, won * 100, table.concat(cells, ", ")))
		end
		local name = (Rig.pack or env.pack).difficulties[id].name
		print("        " .. name .. "\n        " .. table.concat(bits, "\n        "))
		check(fast >= w[1] * 0.85 and slow <= w[2] * 1.15, string.format("%s: %.0f to %.0f seconds, every class at every rank (%d to %d wanted)", name, fast, slow, w[1], w[2]))
		-- (this player never panics and never forgets a potion: on Easy and Medium the real one may do worse)
		-- (Hard had to be lost one time in seven. The owner, 2 January 2027: "the bosses are also a little too strong", and
		-- shorter, and the Hunter stronger: this player, who never panics, stands at the end of nearly all of them now)
		check(least >= w[3] - 0.06, string.format("still standing %.0f%% to %.0f%% of the time, by rank (%.0f%% wanted)", least * 100, most * 100, w[3] * 100))
		check(lead >= 0.97, string.format("and a rank over the Gate it is won every time (%.0f%% at the hardest)", lead * 100))
	end
	if process.args[1] == "normal" or EARLY then
		process.exit(if env.fails() > 0 then 1 else 0)
	end
end

-- HOW MANY MISTAKES (the owner: "the bosses are also a little too strong"): marked blows of a boss an ordinary Hunter
-- of its rank stands up after, from full Health and with no potion; in its first phase, and raging in its last. And
-- what one of them takes at the most. (before: what it was, with the blows as they were and no Scaling.EDGE)
do
	print("MISTAKES SURVIVED against a boss of their rank (first phase / raging), and the most one takes")
	local soft = Scaling.BOSS_BITE.any
	local function count(id: string, r: number, bite: number, edge: number, foeDmg: number?): (number, number, number)
		local o = onDifficulty(id, r)
		local foe = (Rig.pack or env.pack).difficulties[id].foe or {}
		local cun = id == "extreme" and foe.cunning
		local blow = gateFor(r).bossDmg * (foe.dmg or 1) * (foeDmg or foe.bossDmg or 1) * (if id == "crisis" then DANGER.dmg[r] else 1)
			* (if o.ease then o.ease.dmg[r] else 1) * (if cun then WISE.plain[r] * foe.bossTilt[r] else 1) * bite * 1.35
		local rage = Scaling.BOSS.phases * (if o.ease then o.ease.rage else TUNE.ENRAGE.dmg)
		local cap = Scaling.oneBlow(r, o.ease) * bite
		local first, last, most = 0, 0, if cun then WISE.cap * bite else 0
		for _, class in Rig.CLASSES do
			local m = rows[class][r].typical
			local through = m.taken + (1 - m.taken) * (foe.pierce or 0)
			local a1, a2 = math.min(cap, blow * through / (m.health / edge)), math.min(cap, blow * rage * through / (m.health / edge))
			first += (math.ceil(1 / a1 - 1e-6) - 1) / 6
			last += (math.ceil(1 / a2 - 1e-6) - 1) / 6
			most = math.max(most, a2)
		end
		return first, last, most
	end
	for _, id in { "easy", "normal", "crisis", "extreme" } do
		local bits, fewest, top = {}, 99, 0
		for r = 1, LAST do
			local a, b, c = count(id, r, soft, 1)
			local x, y, z = count(id, r, 1, Scaling.EDGE.health, if id == "extreme" then 1.08 else nil)
			fewest, top = math.min(fewest, b), math.max(top, c)
			table.insert(bits, string.format("%s %.1f/%.1f, %.0f%% (before %.1f/%.1f, %.0f%%)", Rig.LETTER[r], a, b, c * 100, x, y, z * 100))
		end
		print("        " .. id .. "\n          " .. table.concat(bits, "\n          "))
		check(top <= (if id == "extreme" then 0.6 else 0.52), string.format("%s: no one blow takes more than %.0f%% of a full bar", id, top * 100))
		check(fewest >= 1, string.format("and even at the end of it one mistake is never the last (%.1f)", fewest))
	end
end

-- ON EXTREME (the owner: "actually has to be pretty hard"): bosses with far more Health
-- that hit far harder. lune run tests/scaling_check extreme prints only this
do
	local d = (Rig.pack or env.pack).difficulties.extreme.foe
	local function ex(o: any?): any
		local out = o or {}
		out.soft, out.bite, out.pierce = d.hp * d.bossHp, d.dmg * d.bossDmg, d.pierce
		out.tilt, out.wounds, out.cunning = d.bossTilt, d.wounds, d.cunning and WISE
		return out
	end
	-- (three usual Hunters together, one of them a Healer: a real chance and no more)
	local crew = 0
	for r = 2, 5 do
		crew += many({ rows.fighter[r].typical, rows.ranger[r].typical, rows.healer[r].typical }, r, ex()) / 4
	end
	check(crew >= 0.3 and crew <= 0.75, string.format("Extreme: three usual Hunters, a Healer with them, win %.0f%%", crew * 100))
	local cells, by, sum = {}, {}, { typical = 0, expert = 0, best = 0, over = 0, two = 0 }
	for r = 1, 6 do
		local c = { typical = 0, expert = 0, best = 0, over = 0, two = 0 }
		local long = 0 -- (seconds of the fight, in good hands)
		for _, class in Rig.CLASSES do
			local m = rows[class][r].typical
			local k = 1 / #Rig.CLASSES
			local w = (many({ m }, r, ex()))
			by[class] = (by[class] or 0) + w / 6
			c.typical += w * k
			local w2, secs = many({ m }, r, ex({ hands = EXPERT }))
			c.expert += w2 * k
			long += secs * k
			c.best += many({ rows[class][r].up or rows[class][r].best }, r, ex({ hands = EXPERT })) * k
			c.over += (if r < 6 then many({ rows[class][r + 1].typical }, r, ex()) else 0) * k
			c.two += many({ m, rows.healer[r].typical }, r, ex()) * k
		end
		for key, v in c do
			sum[key] += v / (if key == "over" then 5 else 6)
		end
		table.insert(cells, string.format("%s typical %.0f%% expert %.0f%% best+expert %.0f%% two %.0f%% a rank over %.0f%%  (%.0f s)", Rig.LETTER[r], c.typical * 100, c.expert * 100, c.best * 100, c.two * 100, c.over * 100, long))
	end
	print("EXTREME, a boss at your own rank")
	for _, c in cells do
		print("        " .. c)
	end
	-- (15%, 20% by class, before the owner's "bosses take SUPER long" and "a little too strong")
	check(sum.typical <= 0.35, string.format("Extreme: an ordinary fight alone is usually lost (%.0f%% won)", sum.typical * 100))
	do
		local least, most, bits = 1, 0, {}
		for _, class in Rig.CLASSES do
			local w = by[class]
			least, most = math.min(least, w), math.max(most, w)
			table.insert(bits, string.format("%s %.0f%%", class, w * 100))
		end
		check(most <= 0.45, "and by every class alike: " .. table.concat(bits, ", "))
	end
	check(sum.expert >= 0.4 and sum.expert <= 0.7, string.format("reading the marks well is the way, and still no sure thing (%.0f%%)", sum.expert * 100))
	check(sum.best >= 0.85, string.format("and a great build in good hands can do it (%.0f%%)", sum.best * 100))
	check(sum.over >= 0.35, string.format("a rank over the Gate helps (%.0f%%)", sum.over * 100))
	check(sum.two >= sum.typical * 2, string.format("with a healer beside you it goes far better (%.0f%%)", sum.two * 100))
	if wantExtreme then
		process.exit(if env.fails() > 0 then 1 else 0)
	end
end
print("4. bosses on Hard, alone, " .. N .. " fights each with fixed seeds")
local even, over, over2, bover, expert, mash, mashOver = {}, {}, {}, {}, {}, {}, {}
for r = 1, 6 do
	local cells = {}
	for _, class in Rig.CLASSES do
		local m = rows[class][r].typical
		local rate, time = fights(m, r)
		local easier, sooner = fights(m, r, nil, "normal")
		local best = rows[class][r].up or rows[class][r].best
		local brate, btime = fights(best, r)
		local o1 = if r < 6 then (fights(m, r + 1)) else nil
		local b1 = if r < 6 then (fights(best, r + 1)) else nil
		if b1 then
			table.insert(bover, b1)
		end
		local o2 = if r < 5 then (fights(m, r + 2)) else nil
		local mrate, mtime = fights(m, r, MASHER)
		table.insert(mash, { rate = mrate, time = mtime, good = rate, goodTime = time })
		table.insert(even, { rate = easier, time = sooner, class = class, rank = r, best = brate, btime = btime })
		if o1 then
			table.insert(over, o1)
			table.insert(expert, (fights(m, r + 1, EXPERT)))
			table.insert(mashOver, (fights(m, r + 1, MASHER)))
		end
		if o2 then
			table.insert(over2, o2)
		end
		table.insert(cells, string.format("%s %3.0f%% %3.0fs (mashing %3.0f%% %3.0fs, best %3.0f%% %3.0fs, %s one over; +1 %s, +2 %s)", string.sub(class, 1, 4), rate * 100, time, mrate * 100, mtime, brate * 100, btime, if b1 then string.format("%.0f%%", b1 * 100) else "-", if o1 then string.format("%.0f%%", o1 * 100) else "-", if o2 then string.format("%.0f%%", o2 * 100) else "-"))
	end
	print("        " .. Rig.LETTER[r] .. "  " .. table.concat(cells, " | "))
end
do
	local slow, fast, low, bslow = 0, 999, 1, 999
	local sum = 0
	for _, e in even do
		if e.time > 0 then
			slow, fast = math.max(slow, e.time), math.min(fast, e.time)
		end
		low = math.min(low, e.rate)
		sum += e.rate
		bslow = math.min(bslow, e.btime)
	end
	-- (these hands hit with every blow they press; on the server itself a C boss took 154 to 274 seconds by class)
	check(fast >= 25 and slow <= 105, string.format("in good hands a boss of your rank takes %.0f to %.0f seconds on Medium", fast, slow))
	check(low >= 0.9, string.format("and is won (the hardest pairing %.0f%%)", low * 100))
	check(bslow <= fast / 2, string.format("a perfect build is felt: %.0f seconds at the quickest", bslow))
	local function avg(l: { number }): number
		local n = 0
		for _, v in l do
			n += v
		end
		return n / #l
	end
	local a1, a2 = avg(over), avg(over2)
	local ab = avg(bover)
	local ae = avg(expert)
	local mw, gw, longer, n = 0, 0, 0, 0
	for _, x in mash do
		mw += x.rate / #mash
		gw += x.good / #mash
		if x.rate > 0 and x.good > 0 then
			longer += x.time / x.goodTime
			n += 1
		end
	end
	longer /= math.max(1, n)
	check(mw <= gw and avg(mashOver) <= a1 / 2, string.format("someone who only mashes does clearly worse: a rank over them they win %.0f%%, not %.0f%%", avg(mashOver) * 100, a1 * 100))
	check(longer >= 1.25, string.format("and at their own rank takes %.0f%% longer when they do win", (longer - 1) * 100))
	check(ae >= 0.1, string.format("but not hopeless: someone who reads almost every mark wins it (%.0f%%)", ae * 100))
	check(a1 <= 0.55, string.format("one rank over, alone and only typical: a struggle (%.0f%% won)", a1 * 100))
	check(ab >= 0.5, string.format("one rank over with the best that can be had: it can be done (%.0f%% won)", ab * 100))
	-- (the owner's rule: an A-rank takes a B Gate alone. In last rank's plain weapon too, most times)
	do
		local bits, least, poor, longest = {}, 1, 1, 0
		for gate = 1, 5 do
			local good, bad = 0, 0
			for _, class in Rig.CLASSES do
				local rate, time = fights(rows[class][gate + 1].typical, gate)
				local weak = (fights(measure(class, gate + 1, "weak", 0), gate))
				least, poor, longest = math.min(least, rate), math.min(poor, weak), math.max(longest, time)
				good += rate / #Rig.CLASSES
				bad += weak / #Rig.CLASSES
			end
			table.insert(bits, string.format("%s in %s: %.0f%% (badly geared %.0f%%)", Rig.LETTER[gate + 1], Rig.LETTER[gate], good * 100, bad * 100))
		end
		print("        " .. table.concat(bits, "  "))
		-- (Hard: Dungeon's DANGER and the difficulty's own `foe`; Extreme has its own table above)
		local pack = Rig.pack or env.pack
		for _, id in { "crisis" } do
			local d, low, sum = pack.difficulties[id], 1, 0
			for _, class in Rig.CLASSES do
				local rate = many({ rows[class][5].typical }, 4, onDifficulty(id, 4))
				low = math.min(low, rate)
				sum += rate / #Rig.CLASSES
			end
			local need = if id == "crisis" then 0.9 else 0.4
			check(sum >= need, string.format("an A-rank in a B Gate on %s: %.0f%% (%.0f%% at the hardest)", d.name, sum * 100, low * 100))
		end
		check(least >= 0.95, string.format("a rank over the Gate, alone: won (%.0f%% at the hardest, %.0f seconds at the longest)", least * 100, longest))
		check(poor >= 0.7, string.format("and usually even badly geared (%.0f%% at the hardest)", poor * 100))
	end
	check(a2 <= 0.08, string.format("two over: usually lost (%.0f%% won)", a2 * 100))
end

-- MP AND WHAT EACH CLASS IS MADE OF, alone against a boss of their rank: moves in a full bar (one of
-- each key, till it's empty), moves cast in the fight and how many of them went off hollow, how much
-- of the time the bar is low, and what did the damage: blows, moves, the class's own way
do
	-- (what a full bar holds, and how it comes back: standing about, or clicking strings)
	print("5. MP")
	local comes = 0
	for _, class in Rig.CLASSES do
		local bits = {}
		for _, r in { 1, 4, 6 } do
			local m = rows[class][r].typical
			local V, mp, n, big = Ways.of[class].v, 1, 0, {}
			for k = 1, 60 do
				local s = ({ "Q", "E", "R", "Q", "T", "E", "Q", "R" })[(k - 1) % 8 + 1]
				local cost = m.cost[s] or 0
				if mp < cost then
					break
				end
				mp -= cost
				n += 1
				table.insert(big, s)
			end
			local still = 1 / (MANA.regen * (1 + (m.faster or 0)))
			-- (fighting on with strings, from empty: to the next R, and to half a bar)
			local R, u, bar, t, next, toR, half = rng(5), newHands(), 0, 0, 0, nil, nil
			while t < 90 and not half do
				t += 0.05
				bar += 0.05 / still
				if t >= next then
					local _, at, did = blow(u, m, SKILLED, t, R)
					next = at
					if did.guard > 0 then
						bar += Ways.earned((if did.heavy then Ways.EARN.heavy else Ways.EARN.ender) * (V.enderMp or 1), m.faster or 0, bar < Ways.LOW)
					end
					if class == "mage" then
						bar += Ways.earned(V.blowMp, m.faster or 0)
					elseif class == "assassin" then
						bar += Ways.earned(V.behindMp * BEHIND, m.faster or 0)
					end
				end
				toR = toR or (if bar >= (m.cost.R or 0) then t else nil)
				half = if bar >= 0.5 then t else nil
			end
			comes = math.max(comes, toR or 99)
			table.insert(bits, string.format("%s: %d moves (%s) or an ultimate at %.0f%%; empty, an R again after %.0f s of strings, half a bar after %.0f s (standing still %.0f s)", Rig.LETTER[r], n, table.concat(big, " "), (m.cost.G or 0) * 100, toR or 99, half or 99, still / 2))
		end
		print("        " .. class .. "  " .. table.concat(bits, "\n                  "))
	end
	check(comes <= 14, string.format("empty, nobody waits more than %.0f seconds of plain strings for their next R", comes))
	local least, most, spread, magey, lo4, hi4 = 9, 0, 0, 1, 1, 0
	local drys, times = {}, {}
	for r = 1, 6 do
		local cells, sum, slow, fast = {}, 0, 0, 999
		for _, class in Rig.CLASSES do
			local m = rows[class][r].typical
			local mp, n, c = 1, 0, m.cost
			for k = 1, 60 do
				local cost = c[({ "Q", "E", "R", "T", "Q", "E", "R", "G" })[(k - 1) % 8 + 1]] or 0
				if mp < cost then
					break
				end
				mp -= cost
				n += 1
			end
			Tally = { casts = 0, hollow = 0, time = 0, low = 0, short = 0, earned = 0 }
			local _, time = fights(m, r)
			local T = Tally
			Tally = nil
			local all = (T.blow or 0) + (T.move or 0) + (T.way or 0)
			local mv, wy = (T.move or 0) / all, (T.way or 0) / all
			local rounds = T.time / N
			least, most = math.min(least, n), math.max(most, n)
			if class == "mage" or class == "healer" then
				magey = math.min(magey, mv + wy)
			else
				lo4, hi4 = math.min(lo4, mv + wy), math.max(hi4, mv + wy)
			end
			table.insert(drys, T.low / T.time)
			sum += time / 6
			slow, fast = math.max(slow, time), math.min(fast, time)
			table.insert(cells, string.format("%s %d moves a bar, an ultimate %.0f%% of it; %.0f cast (%.0f hollow, %.1f ult), low %.0f%%; moves %.0f%%, way %.0f%%; %.0f s", string.sub(class, 1, 4), n, (c.G or 0) * 100, T.casts / N, T.hollow / N, (T.G or 0) / N, T.low / T.time * 100, mv * 100, wy * 100, time))
			table.insert(times, time)
			local _ = rounds
		end
		spread = math.max(spread, slow / fast)
		print("        " .. Rig.LETTER[r] .. "  " .. table.concat(cells, "\n           "))
	end
	table.sort(drys)
	check(least >= 3 and most <= 9, string.format("a full bar is %d to %d moves", least, most))
	check(drys[#drys // 2] >= 0.12 and drys[#drys] <= 0.75, string.format("the bar runs low %.0f%% of a boss fight (%.0f%% to %.0f%%)", drys[#drys // 2] * 100, drys[1] * 100, drys[#drys] * 100))
	check(magey >= 0.5, string.format("a Mage and a Healer do most of it with moves and their way (%.0f%% at least)", magey * 100))
	check(lo4 >= 0.3 and hi4 <= 0.7, string.format("the other four about half (%.0f%% at E rank to %.0f%%)", lo4 * 100, hi4 * 100))
	check(spread <= 1.6, string.format("no class is far behind the best alone (the slowest takes %.2f times the quickest at one rank)", spread))
end

-- a Gate one rank up, together: typical Hunters of different classes, twos and threes
do
	local two, three, evenTwo = {}, {}, {}
	local PAIRS = { { "fighter", "healer" }, { "mage", "tanker" }, { "assassin", "ranger" }, { "ranger", "healer" }, { "tanker", "assassin" }, { "fighter", "mage" } }
	local TRIOS = { { "fighter", "healer", "mage" }, { "tanker", "assassin", "ranger" }, { "fighter", "ranger", "assassin" }, { "tanker", "healer", "mage" } }
	local cells = {}
	for r = 1, 5 do
		local function ask(list: { any }, into: { number }, gate: number, o: any?): number
			local sum = 0
			for _, names in list do
				local who = {}
				for _, c in names do
					table.insert(who, rows[c][r].typical)
				end
				local w = (many(who, gate, onDifficulty("crisis", gate, o)))
				table.insert(into, w)
				sum += w
			end
			return sum / #list
		end
		local a, b = ask(PAIRS, two, r + 1), ask(TRIOS, three, r + 1)
		local e = ask(PAIRS, evenTwo, r)
		table.insert(cells, string.format("%s->%s two %.0f%%, three %.0f%% (two at even rank %.0f%%)", Rig.LETTER[r], Rig.LETTER[r + 1], a * 100, b * 100, e * 100))
	end
	for _, c in cells do
		print("        " .. c)
	end
	local function avg(l: { number }): number
		local n = 0
		for _, v in l do
			n += v
		end
		return n / #l
	end
	-- (worth bringing: what a third typical Hunter of each class adds to two who only hit. Asked on
	-- Extreme, at their own rank: on Hard two together already win nearly every time)
	do
		local worth, least, line = {}, 9, {}
		local few = N
		N = 400 -- (they are a point or two apart, and forty fights a rank are off by more than that)
		for _, class in Rig.CLASSES do
			local sum = 0
			for r = 2, 5 do
				sum += many({ rows.fighter[r].typical, rows.ranger[r].typical, rows[class][r].typical }, r, onDifficulty("extreme", r)) / 4
			end
			worth[class] = sum
			table.insert(line, string.format("%s %.1f%%", class, sum * 100))
		end
		N = few
		for _, class in { "fighter", "mage", "assassin", "ranger" } do
			least = math.min(least, worth.tanker - worth[class], worth.healer - worth[class])
		end
		print("        a Fighter, a Ranger and a third, on Extreme: " .. table.concat(line, ", "))
		check(least >= 0, string.format("a Tanker or a Healer is the third to bring (%.1f points better than any other at least)", least * 100))
		check(math.min(worth.tanker, worth.healer) >= 0.55 and math.abs(worth.tanker - worth.healer) <= 0.2, string.format("the one as much as the other (%.0f%% and %.0f%%)", worth.tanker * 100, worth.healer * 100))
	end
	check(avg(two) >= 0.5, string.format("two typical Hunters a rank under win more often than not (%.0f%%)", avg(two) * 100))
	check(avg(three) >= avg(two) - 0.01, string.format("three, a little more (%.0f%%)", avg(three) * 100))
	check(avg(evenTwo) >= 0.85, string.format("and two at their own rank nearly always (%.0f%%)", avg(evenTwo) * 100))
end

-- the class trials, by the Hunters who take them, and the bosses out in the world
do
	local Trials = env.Loader.require(env.shared.Games.BitLeveling.TrialGates)
	local by = {}
	for _, g in Trials do
		if type(g) == "table" and type(g.trial) == "table" then
			by[g.trial.tier] = g.trial
		end
	end
	local least, longest, out = 1, 0, {}
	for tier = 1, 3 do
		local sum, time = 0, 0
		for _, class in Rig.CLASSES do
			local m = measure(class, 6, "best", tier - 1)
			local w, t = many({ m }, 6, { soft = Scaling.BOSS.story * by[tier].hp * Scaling.setFor(Scaling.SET.trial[tier], "boss"), bite = by[tier].dmg * select(2, Scaling.setFor(Scaling.SET.trial[tier])) })
			sum += w / #Rig.CLASSES
			time = math.max(time, t)
		end
		least = math.min(least, sum)
		longest = math.max(longest, time)
		table.insert(out, string.format("trial %d won %.0f%%, up to %.0f seconds", tier, sum * 100, time))
	end
	print("        " .. table.concat(out, "; "))
	check(least >= 0.35 and longest <= 540, string.format("a class trial's keeper can be beaten by a build that earned the try (%.0f%% at the hardest)", least * 100))

	-- THE BOSSES OUT IN THE WORLD: a crowd's fight (Scaling.OPEN), against 1, 3, 5, 10 and 16 of the
	-- rank; each fight is a queen's, a lord's, a world boss's: its blows 1.5 times a leader's
	local TEAM = { "fighter", "healer", "mage", "ranger", "tanker", "assassin" }
	local cells, five, ten, fiveW, soloW, oneShot, softW, softT = {}, {}, {}, 1, 0, 0, 1, 0
	for rank = 2, 6 do
		local row = {}
		for _, n in { 1, 3, 5, 10, 16 } do
			local who = {}
			for i = 1, n do
				table.insert(who, rows[TEAM[(i - 1) % #TEAM + 1]][rank].typical)
			end
			local w, t = many(who, rank, { open = { n = n, dmg = 1.5 * Scaling.OPEN.dmg } })
			if n == 5 then -- (nobody there on Extreme: a quarter less of it)
				local w2, t2 = many(who, rank, { open = { n = n, dmg = 1.5 * Scaling.OPEN.dmg, ease = Scaling.EASE_CROWD } })
				softW, softT = math.min(softW, w2), math.max(softT, t2 / t)
			end
			table.insert(row, string.format("%d: %.0f%% in %.1f min", n, w * 100, t / 60))
			if n == 1 then
				soloW = math.max(soloW, w)
			elseif n == 5 then
				table.insert(five, t)
				fiveW = math.min(fiveW, w)
			elseif n >= 10 then
				table.insert(ten, t)
			end
		end
		table.insert(cells, Rig.LETTER[rank] .. "  " .. table.concat(row, "; "))
		for _, class in Rig.CLASSES do
			oneShot = math.max(oneShot, math.min(gates[rank].dmg * 1.3 * 1.5 * Scaling.OPEN.dmg * TUNE.ENRAGE.dmg * Scaling.BOSS.phases * 1.35 * rows[class][rank].typical.taken / rows[class][rank].typical.health, Scaling.oneBlow(rank)))
		end
	end
	for _, l in cells do
		print("        " .. l)
	end
	table.sort(five)
	table.sort(ten)
	-- (Dec 26: a few seconds sooner than before, with the bigger pools of MP the class upgrades give)
	check(five[1] >= 275 and five[#five] <= 490, string.format("a boss out in the world takes five Hunters of its rank %.1f to %.1f minutes", five[1] / 60, five[#five] / 60))
	check(ten[1] >= 155 and ten[#ten] <= 310, string.format("ten or more, %.1f to %.1f", ten[1] / 60, ten[#ten] / 60))
	check(fiveW >= 0.6, string.format("five usually win it (%.0f%% at the hardest)", fiveW * 100))
	check(softW >= 0.9 and softT <= 0.8, string.format("and with nobody there on Extreme, in %.0f%% of the time and nearly always (%.0f%%)", softT * 100, softW * 100))
	check(soloW <= 0.02, string.format("nobody typical does it alone (%.0f%%)", soloW * 100))
	check(oneShot < 0.6, string.format("and its worst blow never fells a prepared Hunter from full (%.0f%% of their Health)", oneShot * 100))
end

-- a new Hunter's first Gates: E-rank, level 1 to 6, the class kit's own weapon, a child's stats, no
-- points spent, hands that are still learning
do
	local NEWHANDS = { swing = 0.5, mark = 0.34, melee = 0.09, trash = 0.2, move = 0.6 }
	local KIT = { fighter = "jr_licence_blade", mage = "apprentice_wand", assassin = "alley_twins", ranger = "hunting_bow", tanker = "riot_shield", healer = "field_lantern" }
	local out, times, worst, drill = {}, {}, 1, 1
	local hall = 0
	for _, class in Rig.CLASSES do
		rig.dress({ class = class, rank = 1, kind = "typical", stats = 0.26, level = 2, unspent = true, green = true, weapon = rig.Weapons.gearId(KIT[class], 1, false) })
		local m = rig.measure()
		m.class, m.rank = class, 1
		local cs = env.S.HunterLive.combatOf(rig.life)
		m.taken = PW.taken(rig.life, { cs.tough })
		m.haste, m.critChance, m.critMult = cs.haste, cs.crit, cs.critMult
		m.lead = {}
		for g = 1, 2 do
			m.lead[g] = PW.lead(rig.session, g)
		end
		m.cd = { Q = 4, E = 99, R = 99, T = if class == "healer" then 20 else 99, G = 99 }
		m.E, m.R, m.G = 0, 0, 0
		local wins = {}
		for k = 0, 2 do
			local w, t = many({ m }, 1, onDifficulty("normal", 1, { hands = NEWHANDS, cleared = k }))
			wins[k + 1] = w
			worst = math.min(worst, w)
			table.insert(times, t)
		end
		local d = (many({ m }, 1, { hands = NEWHANDS, soft = Scaling.BOSS.practice, bite = Scaling.BOSS.practiceDmg }))
		drill = math.min(drill, d)
		-- (a hall: nine in two waves, three on you at a time, one down at a time)
		local g = gateFor(1)
		local fh, fd = Scaling.first(0, 1)
		local ttk = g.trash * fh / (m.blow / 1.3 * 2.68 * 0.5)
		hall = math.max(hall, 9 * ttk * 2.4 * g.trashDmg * fd * NEWHANDS.trash * m.taken / g.cd / m.health)
		table.insert(out, string.format("%s %.0f%% %.0f%% %.0f%% (a blow %d, Health %d)", class, wins[1] * 100, wins[2] * 100, wins[3] * 100, m.blow, m.health))
	end
	print("        a new Hunter's first three bosses: " .. table.concat(out, "; "))
	local slow = 0
	for _, t in times do
		slow = math.max(slow, t)
	end
	-- a Hunter new to D: some stats, a grade-2 weapon at its first star or two, nothing else
	local fresh, freshOut = 0, {}
	for _, class in Rig.CLASSES do
		rig.dress({ class = class, rank = 2, kind = "typical", stats = 0.4, level = 14, green = true })
		local m = measured_(class, 2)
		local w = (many({ m }, 2, onDifficulty("normal", 2, { hands = SKILLED, cleared = 4 })))
		fresh += w / #Rig.CLASSES
		table.insert(freshOut, string.format("%s %.0f%%", class, w * 100))
	end
	print("        a Hunter just made D, in their first D Gate: " .. table.concat(freshOut, ", "))
	check(fresh >= 0.6, string.format("and a Hunter just made D can take a D Gate (%.0f%%)", fresh * 100))
	check(worst >= 0.9, string.format("a new Hunter wins their first three Gates almost always (the worst class and Gate: %.0f%%)", worst * 100))
	check(hall <= 0.6, string.format("a hall on the way costs them %.0f%% of their Health at most, before the breath between rooms", hall * 100))
	check(slow <= 240, string.format("and no first boss takes over four minutes (%.0f seconds)", slow))
	check(drill >= 0.85, string.format("the practice Gate's construct is a fair drill (%.0f%%)", drill * 100))
end

-- ── 5. damage taken ──
print("5. damage taken")
do
	local ok, rising, last, first = true, true, 0, nil
	local bits = {}
	for r = 1, 6 do
		local share, big = 0, 0
		for _, class in Rig.CLASSES do
			local m = rows[class][r].typical
			local g = gateFor(r)
			share += g.trashDmg * m.taken / m.health / 6
			big = math.max(big, math.min(Scaling.oneBlow(r), g.bossDmg * Scaling.BOSS.phases * TUNE.ENRAGE.dmg * 1.4 * m.taken / m.health))
		end
		if big >= 0.75 then
			ok = false
		end
		if share < last * 0.8 then
			rising = false
		end
		last = share
		first = first or share
		table.insert(bits, string.format("%s %.0f%%/%.0f%%", Rig.LETTER[r], share * 100, big * 100))
	end
	check(ok, "no blow fells a prepared Hunter from full Health (a monster's blow / a raging boss's worst mark, of their Health: " .. table.concat(bits, ", ") .. ")")
	check(rising and last > first * 1.15, string.format("and an S-rank Gate's blows are a bigger share of you than an E-rank's (%.1f%% against %.1f%%), through better armor", last * 100, first * 100))
end

if wantTable then
	print("\nlevel | a blow | ultimate | Health   (a typical S-rank Fighter)")
	for _, r in levels do
		print(string.format("| %d | %d | %d | %d |", r.level, r.blow, r.G, r.health))
	end
	print("\nclass | rank | build | a blow | a crit | Q | R | ultimate | Health | gets through | trash: blows")
	for _, class in Rig.CLASSES do
		for r = 1, 6 do
			for _, k in { "typical", "best", "up" } do
				local m = rows[class][r][k]
				if m then
					local g = gateFor(r)
					print(string.format("| %s | %s | %s | %d | %d | %d | %d | %d | %d | %d%% | %.1f |", class, Rig.LETTER[r], if k == "up" then "best, " .. ({ "S+", "SS+", "SSS+" })[m.up] else k, m.blow, m.blow * m.critMult, m.Q, m.R, m.G, m.health, m.taken * 100, g.trash / m.blow))
				end
			end
		end
	end
end
if env.fails() > 0 then
	print(string.format("\n%d check(s) failed.", env.fails()))
	process.exit(1)
end
print("\nOne damage model: soft caps, fair fights, no build that ends them.")
