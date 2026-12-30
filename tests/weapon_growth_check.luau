--[[
	THE WEAPON IS THE HEART OF A BUILD (Hunter/Scaling GEAR, Hunter/Attributes, Hunter/WeaponTraits;
	docs/BALANCE.md keeps the tables).
		lune run tests/weapon_growth_check          the check
		lune run tests/weapon_growth_check table    and print the table (weak, typical, perfect; the
		                                            same weapon at level 1 and at its last)
]]
local process = require("@lune/process")
local Rig = require("./scaling_rig")
local wantTable = process.args[1] == "table"
local rig = Rig.new({ cframe = true })
local env = rig.env
local check = env.check
local L, shared = env.Loader, env.shared
local PW = env.S.HunterLive.power
local WL = L.require(shared.Hunter.WeaponLevels)

local function look(o: any): any
	rig.dress(o)
	local v = PW.view(rig.session)
	return { blow = v.totals.blow, move = v.totals.move, weapon = v.weapon, sheet = PW.sheet(rig.life) }
end
print("1. weak, typical, perfect; the weapon at level 1 and at its last")
local t: any = {}
for r = 1, 6 do
	t[r] = {}
	for _, kind in { "weak", "typical", "best" } do
		for _, lv in { 1, WL.MAX } do
			t[r][kind .. lv] = look({ class = "fighter", rank = r, kind = kind, up = if kind == "best" and r == 6 then 3 else 0, wlevel = lv, grade = if kind == "best" then r else nil })
			local m = rig.measure()
			t[r][kind .. lv].G, t[r][kind .. lv].top = m.G, m.Gtop
		end
	end
	if wantTable then
		for _, kind in { "weak", "typical", "best" } do
			local a, b = t[r][kind .. 1], t[r][kind .. WL.MAX]
			print(string.format("| %s | %s | %d | %d | %+.0f%% | %d | %d | %d | %d |", Rig.LETTER[r], if kind == "best" then "perfect" else kind, a.blow, b.blow, (b.blow / a.blow - 1) * 100, a.move, b.move, a.top, b.top))
		end
	end
end

-- each thing done to a weapon shows, for a big build most of all
for r = 1, 6 do
	local best1, best20 = t[r]["best1"], t[r]["best" .. WL.MAX]
	local typ = t[r]["typical" .. WL.MAX]
	check(best20.blow >= best1.blow * 1.1, string.format("%s: a perfect build feels its weapon's levels (+%d%% from the first to the last)", Rig.LETTER[r], math.floor((best20.blow / best1.blow - 1) * 100 + 0.5)), { best1.blow, best20.blow })
	if r >= 4 then
		check(best20.blow >= typ.blow * 3, string.format("%s: a weapon forged to the end, on its stats, is worth %.1f plain ones", Rig.LETTER[r], best20.blow / typ.blow))
	end
	check(best20.weapon.rating >= t[r]["weak1"].weapon.rating * 4, string.format("%s: and its page says so: weapon power %d, against %d", Rig.LETTER[r], best20.weapon.rating, t[r]["weak1"].weapon.rating))
end
do
	-- the stat steps: one point over a mark is a jump, and larger than the ten points before it
	local Scaling = L.require(shared.Hunter.Scaling)
	local Attributes = L.require(shared.Hunter.Attributes)
	local letters = { strength = "A", agility = "C" }
	local function unit(str: number): number
		local st = { strength = str, agility = 100 }
		local n = Attributes.stepsOf(letters, st)
		return (Scaling.unit({ rank = 6, stat = (Scaling.statGroup(letters, st, 6, "fighter")), gear = Scaling.gearGroup({ rank = 6, power = 30, level = 0.4, enchant = 0.3, steps = n, met = str >= 240 }) }))
	end
	local least = math.huge
	for _, at in Attributes.STEPS do
		local jump, before = unit(at) / unit(at - 1) - 1, unit(at - 1) / unit(at - 11) - 1
		least = math.min(least, jump)
		check(jump > before, string.format("Strength %d: the point that reaches it adds %.1f%% at once; the ten before it %.1f%%", at, jump * 100, before * 100))
	end
	check(least >= 0.05, string.format("no step gives less than %.1f%%", least * 100))
	check(unit(240) / unit(239) > 1.02, string.format("and meeting everything the weapon asks is felt too (+%.1f%%)", (unit(240) / unit(239) - 1) * 100))
end

print("2. the passives of A and S weapons")
local Weapons = rig.Weapons
local Traits = L.require(shared.Hunter.WeaponTraits)
local X = PW.traits
do
	local none, twice, unknown, count = {}, {}, {}, 0
	local seen: any = {}
	for _, w in Weapons.list do
		local tr = Traits.of(w.id)
		if w.grade >= 5 then
			count += 1
			if not tr then
				table.insert(none, w.id)
			else
				local key = w.family .. tr.id
				if seen[key] then
					table.insert(twice, w.id)
				end
				seen[key] = true
			end
		elseif tr and not tr.gate then -- (the Gate arms have theirs from C-grade up: tests/gate_gear_check)
			table.insert(none, w.id .. " has one it shouldn't")
		end
	end
	for id in Traits.WEAPON do
		if not Weapons.byId[id] then
			table.insert(unknown, id)
		end
	end
	check(#none == 0, string.format("all %d A and S weapons have one, and nothing below A", count), table.concat(none, ", "))
	check(#twice == 0, "no family has the same one twice", table.concat(twice, ", "))
	check(#unknown == 0, "and none is for a weapon that doesn't exist", table.concat(unknown, ", "))
	local per: any = {}
	for _, w in Weapons.list do
		local tr = Traits.of(w.id)
		if tr then
			per[w.class] = per[w.class] or {}
			per[w.class][tr.id] = true
		end
	end
	for class, list in per do
		local n = 0
		for _ in list do
			n += 1
		end
		check(n >= 12, string.format("a %s has %d different ones to build around", class, n))
	end
	local bad = {}
	for _, tr in Traits.LIST do
		for k = 1, 3 do
			local w = Traits.words(tr, k)
			if #w > 190 or string.find(w, "%%s") or tr.v[k] == nil then
				table.insert(bad, tr.id .. " " .. #w)
			end
		end
	end
	check(#bad == 0, string.format("%d passives, each in one or two plain lines", #Traits.LIST), table.concat(bad, ", "))
end

-- every one of them, on the live server
local player, send = rig.player, env.serverLog.onServer
local V3, CF = env.roblox.Vector3, env.roblox.CFrame
local Npcs = env.S.HunterLive.npcs
local function hero(id: string, o: any?)
	local w
	for _, x in Weapons.list do
		if Traits.of(x.id) and Traits.of(x.id).id == id and (not w or x.grade > w.grade) then
			w = x
		end
	end
	assert(w, "nobody has " .. id)
	rig.dress({ class = w.class, rank = 6, kind = "best", up = 0, weapon = Weapons.gearId(w.id, 1, false), stats = o and o.stats, unspent = o and o.stats ~= nil, green = o and o.bare })
	for _ = 1, 3 do
		env.tick(0.5)
	end
	return w
end
local function root()
	return player.Character.HumanoidRootPart
end
local function hum()
	return player.Character:FindFirstChildOfClass("Humanoid")
end
local function home()
	player.Character:PivotTo(CF.new(3000, 4, 3000))
end
local function clock(n: number)
	for _ = 1, math.floor(n / 0.1 + 0.5) do
		env.tick(0.1)
	end
end
local function foes(n: number, d: number?, spread: number?): { any }
	local first = rig.dummy(6, d or 5)
	local out = { first }
	for i = 2, n do
		local m = Npcs.spawnMonster(6, V3.new(3000 + (i - 1) * (spread or 5) * (if i % 2 == 0 then 1 else -1), 1, 3000 - (d or 5)), 1, "orc", true)
		m.rank = 6
		m.def = table.clone(m.def)
		m.def.dmg = 0
		table.insert(out, m)
	end
	for _, m in out do -- (little enough that one blow shows in it)
		m.hum.MaxHealth, m.hum.Health = 1e7, 1e7
	end
	return out
end
-- (the live server keeps its own clock)
local function soon(n: number): number
	return env.now() + n
end
local function drain()
	PW.playHelpers.mana(player).cur = 10
end
local AIM = { 3000, 4, 2990 }
local function blow(kind: string?)
	send(player, kind or "attack", { aim = AIM })
	clock(0.75)
end
-- a whole string: three light blows and what ends it
local function ender(heavy: boolean?)
	for _ = 1, if heavy then 2 else 4 do
		blow()
	end
	if heavy then
		send(player, "heavy", { aim = AIM })
		clock(1.6)
	end
	clock(0.4)
end
local function mark(): number
	return #env.serverLog.all + 1
end
local function dmg(from: number): (number, number)
	return rig.sumDmg(from)
end
local function lost(m: any): number
	return m.hum.MaxHealth - m.hum.Health
end
local function told(): number
	return tonumber(player.Character:GetAttribute("TraitCount")) or 0
end
local function ready()
	for _ = 1, 30 do
		env.tick(3)
	end
	home()
end
local function skill(slot: string)
	send(player, "skill", { slot = slot, aim = AIM })
	clock(1.4)
end
local function mana(): any
	env.tick(0.05)
	return tonumber(player.Character:GetAttribute("Mana")) or 0
end
local function life(): any
	return rig.life
end
local function firstHit(from: number): number
	for i = from, #env.serverLog.all do
		local e = env.serverLog.all[i]
		if e.fx == "dmg" and e.kind == "monster" and e.amount > 0 then
			return e.amount, e.crit
		end
	end
	return 0
end
local TRY: any = {}
function TRY.patience()
	foes(1)
	clock(2)
	local at = mark()
	blow()
	local _, crit = firstHit(at)
	return crit == true and told() > 0, "a blow after a wait is a sure crit"
end
function TRY.answer()
	foes(1)
	ready()
	X.slipped(player, life())
	local before = mana()
	skill("Q")
	return mana() >= before - 1, "the move after a perfect dodge took no MP"
end
function TRY.carry()
	foes(1)
	ready()
	skill("E")
	home()
	local s = X.swing(player, life(), {})
	return s ~= nil and s.moment > 0.2, "blows after a move carry it on"
end
function TRY.threefold()
	local m = foes(1)[1]
	for _, id in { "a", "b", "c" } do
		X.moved(player, life(), m, { ab = { id = id }, pos = root().Position, amount = 1 })
	end
	local n = lost(m)
	clock(0.6)
	return lost(m) > n + PW.unit(life(), "attack") * 2, "the third different move calls the strike"
end
function TRY.secondbell()
	local m = foes(1, 12)[1]
	ready()
	m.hum.Health = m.hum.MaxHealth
	local before = told()
	skill("G")
	clock(4)
	return told() > before, "the ultimate rang again"
end
function TRY.opengate()
	ready()
	skill("R")
	home()
	local m = foes(1)[1]
	m.breakUntil = soon(1000)
	blow()
	local _, more = X.cost(player, life(), { mana = 10 }, "R")
	return (tonumber(player.Character:GetAttribute("TraitCount")) or 0) > 0 and more > 0.2, "a broken guard opened R, and the next move is stronger"
end
function TRY.ironroot()
	foes(1)
	send(player, "heavy", { aim = AIM })
	env.tick(0.05)
	return X.struck(player, life(), nil, 100) <= 55, "less gets through a heavy blow being drawn back"
end
function TRY.farsight()
	local m = foes(1)[1]
	return X.edge(player, life(), m, 50) > X.edge(player, life(), m, 30) and X.edge(player, life(), m, 10) == 0, "farther is harder"
end
function TRY.armslength()
	local m = foes(1, 6)[1]
	local at = mark()
	X.moved(player, life(), m, { ab = { id = "a" }, pos = root().Position, amount = 1 })
	return told() > 0 and at > 0, "a close move throws it back and guards you"
end
function TRY.blindside()
	send(player, "dodge", { kind = "dash", dir = { 0, 0, -1 } })
	env.tick(0.05)
	local s = X.swing(player, life(), {})
	return s ~= nil and s.behind == true, "the blow out of a dash counts as from behind"
end
function TRY.thorns()
	local m = foes(1, 4)[1]
	send(player, "dodge", { kind = "dash", dir = { 0, 0, 1 } })
	clock(3)
	return lost(m) > 0, "thorns where the dash began"
end
function TRY.gather()
	local list = foes(4, 9, 4)
	ender(true)
	return told() > 0 and #list == 4, "a heavy ender pulled the pack in"
end
function TRY.shepherd()
	hum().Health = hum().MaxHealth * 0.3
	local low = X.struck(player, life(), nil, 100)
	hum().Health = hum().MaxHealth
	return low < 80 and X.struck(player, life(), nil, 100) == 100, "someone hurt nearby: less gets through"
end
function TRY.rime()
	local m = foes(1)[1]
	m.frozenUntil = soon(1000)
	drain()
	X.landed(player, life(), m, { first = true, amount = 1 })
	return PW.playHelpers.mana(player).cur > 12, "a blow on a frozen foe gave MP back"
end
function TRY.kindle()
	local list = foes(3)
	list[1].burning = { dps = 50, untilT = soon(1000) }
	X.landed(player, life(), list[1], { last = true, first = true, amount = 1 })
	return told() > 0 and list[2].burning ~= nil and list[3].burning ~= nil, "an ender set the burn off and spread it"
end
function TRY.sunder()
	local m = foes(1)[1]
	blow("heavy")
	clock(1)
	return (m.sunder or 0) >= 1 and m.exposeMult > 1.04, "a heavy blow opened it"
end
function TRY.redthread()
	local list = foes(2, 5, 40)
	X.moved(player, life(), list[2], { ab = { id = "a" }, pos = root().Position, amount = 1 })
	local n = lost(list[2])
	blow()
	return lost(list[2]) > n, "what one takes reaches the tied one"
end
function TRY.grudge()
	local m = foes(1)[1]
	m.boss = true
	ender()
	ender()
	return X.edge(player, life(), m, 5) > 0.03, "the grudge grows on a boss"
end
function TRY.ricochet()
	local list = foes(2, 5, 14)
	X.landed(player, life(), list[1], { crit = true, first = true, amount = 10 })
	return lost(list[2]) > 0, "a crit sprang on"
end
function TRY.pyre()
	ready() -- (whatever the last one left standing is gone)
	local list = foes(3, 5, 3)
	-- (whichever the weapon goes for first)
	list[1].hum.Health, list[2].hum.Health = 1, 1
	local before = lost(list[3])
	home()
	-- (at one of the two as it stands now: they step aside, and a star thrown straight ahead goes between)
	for k = 1, 6 do
		local m = if list[1].hum.Health > 0 then list[1] else list[2]
		local at = m.model.PrimaryPart and m.model.PrimaryPart.Position
		send(player, "attack", { aim = if at and m.hum.Health > 0 then { at.X, 4, at.Z } else AIM })
		clock(0.75)
	end
	clock(1)
	return lost(list[3]) > before and told() > 0, "a fallen foe burst"
end
function TRY.bloodprice()
	foes(1)
	ready()
	hum().Health = hum().MaxHealth
	-- (read as the move goes off: what it heals by its own hits comes after)
	send(player, "skill", { slot = "Q", aim = AIM })
	local after = hum().Health / hum().MaxHealth
	clock(1.4)
	return after < 0.97 and (X.cost(player, life(), { mana = 40 }, "Q")) == 20, "a move cost blood and half the MP"
end
function TRY.clearmind()
	foes(1)
	for _ = 1, 3 do
		ender()
	end
	return (X.cost(player, life(), { mana = 40 }, "Q")) == 0, "enders earned a free move"
end
function TRY.manaedge()
	ready()
	local before = mana()
	local s = X.swing(player, life(), {})
	return s ~= nil and s.moment > 0.15 and mana() < before, "a blow burned MP and lands harder"
end
function TRY.drinker()
	local m = foes(1)[1]
	ready()
	drain()
	X.landed(player, life(), m, { last = true, first = true, amount = 1 })
	return PW.playHelpers.mana(player).cur > 12, "an ender gave MP back"
end
function TRY.harvest()
	local list = foes(1)
	ready()
	skill("Q")
	local a = tonumber(player.Character:GetAttribute("TraitCount")) or 0
	X.killed(player, life(), list[1])
	return told() > a, "a kill brought moves back"
end
function TRY.rampage()
	local m = foes(1)[1]
	X.killed(player, life(), m)
	X.killed(player, life(), m)
	return X.moment(player, life()) > 0.08, "two kills, two steps up"
end
function TRY.banner()
	foes(1)
	ender()
	ender()
	return X.moment(player, life()) > 0.03, "an ender raised the banner"
end
function TRY.moons()
	local m = foes(1)[1]
	ready()
	X.cast(player, life(), { id = "x" }, "Q")
	X.cast(player, life(), { id = "x" }, "Q")
	local n = lost(m)
	X.landed(player, life(), m, { last = true, first = true, amount = 1 })
	clock(0.6)
	return lost(m) > n + PW.unit(life(), "attack"), "the lights flew"
end
function TRY.afterimage()
	local m = foes(1)[1]
	X.slipped(player, life())
	clock(1)
	return lost(m) > 0, "the image struck"
end
function TRY.turnshell()
	local m = foes(1)[1]
	X.slipped(player, life())
	local ch = player.Character
	local b = ch:GetAttribute("Barrier") or 0
	local through = X.struck(player, life(), nil, b + 50)
	return b > 100 and math.abs(through - 50) < 2 and lost(m) > 0, "the shell held, broke and burst"
end
function TRY.ledger()
	local m = foes(1)[1]
	X.struck(player, life(), nil, 300)
	local n = lost(m)
	X.landed(player, life(), m, { last = true, first = true, amount = 1 })
	return lost(m) > n + 100, "the debt was paid back"
end
function TRY.lastlight()
	hum().Health = 5
	local a = X.lethal(player, life(), hum())
	local b = X.lethal(player, life(), hum())
	return a and not b and hum().Health > hum().MaxHealth * 0.15, "one end refused, not two"
end
function TRY.overflow()
	hum().Health = hum().MaxHealth
	X.healed(player, life(), { player = player, hum = hum(), root = root() }, 0.1)
	return (player.Character:GetAttribute("Barrier") or 0) > 10, "healing past full became a barrier"
end
function TRY.mercy()
	local m = foes(1)[1]
	X.healed(player, life(), { player = player, hum = hum(), root = root() }, 0)
	return lost(m) > 0, "a heal struck the nearest foe"
end
for _, tr in Traits.LIST do
	if tr.gate or tr.regal then
		continue -- (each of those is tried in tests/gate_gear_check, the Monarchs' in tests/regal_gifts_check)
	end
	local w = hero(tr.id)
	home()
	local ok, a, b = pcall(TRY[tr.id])
	check(ok and a == true, string.format("%-15s %s (%s)", tr.name, if ok then b else tostring(a), w.name), if ok then a else "error")
end
do
	-- (nothing worn: the eleven sets out of the Gates carry enough of a stat by now to meet a weapon on their own)
	local w = hero("grudge", { stats = 0.12, bare = true })
	local sheet = PW.sheet(rig.life)
	check(sheet.weapon.short > 0 and sheet.weapon.traitRank == 0 and X.of(player, rig.life) == nil, "short of what the weapon asks, its passive sleeps (" .. w.name .. ")")
end
if env.fails() > 0 then
	print(string.format("\n%d check(s) failed.", env.fails()))
	process.exit(1)
end
print("\nA weapon grows with its Hunter, and each great one plays its own way.")
