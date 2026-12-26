--[[
	THE FORGE WORKS FOR A NEW HUNTER (server/HunterForge, Hunter/Forge, Hunter/WeaponLevels), on the
	walked city's real server (tests/live_rig):
	  1. a fresh life is grown to its licence (E-rank) with the money it has, plus what half an
	     hour of crystal pickups in the city pays
	  2. away from a forge the screen says where to go, and every step is refused with that reason
	  3. at the Market Street forge: the BUY tab lists the shop's own weapons at the shop's own
	     prices; one is bought; its first star is forged with no monster cores at all; an enchant
	     goes on (level I and II need no cores either)
	  4. the Forge's supplies: crystals and a core bought, dear and capped a year (the cap says
	     AGE UP); the SELL tab sells a stash weapon for what the workshop pays, and won't sell the
	     one in hand
	  5. every step that can't be paid says what's missing and where to get it
	  6. the forge at home (a rented room with a workroom) works the same
	  7. weapon levels: blows and kills grow the weapon in hand, a level adds damage to its blows,
	     the level follows the weapon through the Forge, and the Gear page and the bag show it
		lune run tests/forge_check
]]
local process = require("@lune/process")
local LiveRig = require("./live_rig")

local env = LiveRig.boot({ players = 1 })
local check, roblox, Loader, S, sim = env.check, env.roblox, env.Loader, env.S, env.sim
local shared, server = env.shared, env.server
local Forge = Loader.require(shared.Hunter.Forge)
local Weapons = Loader.require(shared.Hunter.Weapons)
local WL = Loader.require(shared.Hunter.WeaponLevels)
local HW = env.Engine.HunterWorld

-- ── 1. a fresh life, grown to its licence ──
-- (the first seed whose life wakes at E-rank and isn't in debt by its licence)
local life = nil
for seed = 1, 80 do
	print(string.format("  (life %d, %.0f s of work so far)", seed, os.clock()))
	local l = env.newLife(seed)
	local n = 0
	while l.alive and not (l.flags.licensed or (l.flags.awakened and l.age >= 12)) and n < 400 do
		n += 1
		l.battle, l.battleWith, l.duel, l.run = nil, nil, nil, nil -- (a fight or a trip holds the year up; this isn't about those)
		if l.pending then
			local card = l.pending
			local ch = card.choices and card.choices[1]
			local ok = pcall(function()
				sim:choose(l, (ch and ch.id) or 1)
			end)
			-- (a first choice that is locked leaves the card where it was: 400 turns of nothing)
			if not ok or l.pending == card then
				l.pending = nil
			end
		else
			sim:ageUp(l)
		end
	end
	l.pending, l.battle, l.battleWith, l.run = nil, nil, nil, nil
	if l.flags.awakened then
		l.flags.licensed = true -- (GET MY LICENCE: a press, free from 12)
	end
	if l.alive and l.flags.licensed and HW.playerRank(sim, l) == 1 and (l.money or 0) >= 0 then
		life = l
		break
	end
end
if not life then
	check(false, "a fresh life wakes at E-rank")
	process.exit(1)
end
env.setLife(1, life)
local rank = HW.playerRank(sim, life)
check(life.alive and life.flags.licensed and rank == 1, string.format("a fresh life is licensed at E-rank (age %d, %s)", life.age or -1, Forge.cash(life.money or 0)))
-- (half an hour in the city: twenty crystals picked up, each paying an E-rank crystal's price and
-- leaving a shard for the Forge)
local startMoney = life.money
life.money += 20
Forge.gain(life, Forge.GAIN.pickup[1] * 20)
life.gear = life.gear or {}
life.gear.weapon = nil
life.stash = {}

local okLive, errLive = env.install()
check(okLive, "the live server installs", errLive)
if not okLive then
	process.exit(1)
end
local HunterForge = Loader.require(server.HunterForge)
local okF, errF = pcall(HunterForge.install, S)
check(okF and S.handlers.fgBuy and S.handlers.fgSell and S.handlers.fgSupply, "the Forge installs, with BUY, SELL and SUPPLY", errF)
env.flush()
local player, session = env.players[1], env.sessions[1]

-- walk into the city
local walked = S.handlers.hwWalk(player, session, { on = true })
local ch = player.Character
check(walked and walked.ok and ch ~= nil, "the licensed Hunter walks into the city", walked and walked.error)
if not ch then
	process.exit(1)
end
env.flush()

-- ── 2. away from a forge ──
local function spot(pos: Vector3)
	ch:PivotTo(roblox.CFrame.new(pos + roblox.Vector3.new(0, 3, 0)))
end
spot(roblox.Vector3.new(5000, 0, 5000))
local away = S.handlers.fgOpen(player, session)
check(away.ok and away.forge.away ~= nil and string.find(away.forge.away, "Market Street", 1, true) ~= nil and away.forge.at == nil, "away from a forge the screen opens and says where to go", away.forge.away)
local m0 = life.money
local refused = S.handlers.fgBuy(player, session, { id = "w_shortsword_1" })
check(refused.ok == false and refused.error == away.forge.away and life.money == m0 and refused.forge ~= nil, "a step away from a forge is refused with that reason, and nothing changes", refused.error)

-- ── 3. at the Market Street forge ──
local world = env.workspace:FindFirstChild("BitLevelingLive")
local stall = world and world:FindFirstChild("ForgeStall", true)
local counter = stall and stall:FindFirstChild("Counter")
check(counter ~= nil and stall:FindFirstChild("Anvil") ~= nil, "Market Street's forge stall has its anvil")
local branch = world and world:FindFirstChild("BranchForge", true)
check(branch == nil or branch:FindFirstChild("Anvil") ~= nil, "and a city's own forge stall too")
if counter then
	spot(counter.Position + roblox.Vector3.new(0, 0, 4))
end
local open = S.handlers.fgOpen(player, session)
local view = open.forge
check(view.at == "city" and view.away == nil, "standing at the counter: at the forge", view.away)
check(type(view.shop) == "table" and #view.shop > 0 and type(view.supply) == "table", string.format("the BUY tab lists %d weapons and the Forge's supplies", #(view.shop or {})))
-- the same stock and prices as the shop
local same, mismatch = true, nil
for _, row in view.shop do
	local shopRow = sim:shopRow(life, row.id)
	if not shopRow or shopRow.price ~= row.price then
		same, mismatch = false, row.id
		break
	end
end
local shopWeapons = 0
for _, id in env.pack.gear.order do
	local def = env.pack.gear[id]
	if def.slot == "weapon" and sim:shopRow(life, id) then
		shopWeapons += 1
	end
end
check(same and shopWeapons == #view.shop, string.format("the BUY tab is the shop's own weapons at the shop's own prices (%d of %d)", #view.shop, shopWeapons), mismatch)
-- the cheapest E-grade weapon it can buy
local pick = nil
for _, row in view.shop do
	if row.enabled and row.grade == "E" and (not pick or row.price < pick.price) then
		pick = row
	end
end
check(pick ~= nil, "an E-grade weapon is for sale and affordable to a new Hunter", pick and pick.id)
if not pick then
	process.exit(1)
end
local before = life.money
local starter = life.gear.weapon
check(type(starter) == "string", "the class kit put a starter weapon in hand on the first walk", starter)
local bought = S.handlers.fgBuy(player, session, { id = pick.id })
check(bought.ok and (life.gear.weapon == pick.id or table.find(life.stash, pick.id) ~= nil) and life.money == before - pick.price, string.format("BUY: %s for %s (into the stash: a weapon is already in hand)", pick.name, Forge.cash(pick.price)), bought.error)
-- (the bought one in hand, the way INVENTORY's EQUIP does it)
if life.gear.weapon ~= pick.id then
	sim:equipGear(life, pick.id)
end
local again = S.handlers.fgBuy(player, session, { id = pick.id })
check(again.ok == false and type(again.error) == "string", "buying one you already have is refused, and says so", again.error)
local againRow = nil
for _, row in again.forge.shop do
	if row.id == pick.id then
		againRow = row
	end
end
check(againRow and againRow.enabled == false and type(againRow.reason) == "string", "and its BUY row says why it waits", againRow and againRow.reason)

-- forge the first star: no cores
local wv = Forge.weaponView(life, life.gear.weapon, true)
check(wv.forge and wv.forge.cores == 0, "the first star needs no monster cores", wv.forge and Forge.costText(wv.forge))
local cores0 = table.clone(Forge.mats(life).cores)
local cost = wv.forge
local m1, c1 = life.money, Forge.mats(life).crystals
local forged = S.handlers.fgForge(player, session, { gear = life.gear.weapon })
local base = Weapons.split(pick.id)
check(forged.ok and life.gear.weapon == Weapons.gearId(Weapons.parse(pick.id), 2, false) and life.money == m1 - cost.money and Forge.mats(life).crystals == c1 - cost.crystals, "FORGE ★: ★ to ★★ for exactly its cost: " .. Forge.costText(cost), forged.error)
local _ = base
local coresSame = true
for r = 1, 6 do
	if Forge.mats(life).cores[r] ~= cores0[r] then
		coresSame = false
	end
end
check(coresSame, "and no cores were touched")
-- an enchant at level I, then II: no cores
local ec = Forge.enchantCost(Weapons.byId[Weapons.parse(life.gear.weapon)].grade, 1)
local m2 = life.money
local enchanted = S.handlers.fgEnchant(player, session, { gear = life.gear.weapon, key = "keen" })
check(enchanted.ok and string.find(life.gear.weapon, "+keen1", 1, true) ~= nil and life.money == m2 - ec.money and ec.cores == 0, "ENCHANT: Keen I goes on, for " .. Forge.costText(ec), enchanted.error)
check(Forge.enchantCost(1, 2).cores == 0 and Forge.enchantCost(1, 3).cores > 0, "enchant levels I and II take no cores; III and up do")
print(string.format("        a new Hunter: started with %s, half an hour in the city brought 20 more; after a weapon, a star and an enchant: %s and %d crystals", Forge.cash(startMoney), Forge.cash(life.money), Forge.mats(life).crystals))

-- ── 4. supplies, and the SELL tab ──
life.money += 500
local sup = Forge.supplyView(life)
local mc, cc = life.money, Forge.mats(life).crystals
local boughtC = S.handlers.fgSupply(player, session, { kind = "crystals", n = 5 })
check(boughtC.ok and Forge.mats(life).crystals == cc + 5 and life.money == mc - 5 * sup.crystal, string.format("SUPPLIES: 5 mana crystals for %s", Forge.cash(5 * sup.crystal)), boughtC.error)
local coreOk = 0
local lastErr = nil
for _ = 1, Forge.ECONOMY.supply.perYear.cores + 1 do
	local r = S.handlers.fgSupply(player, session, { kind = "core", grade = 1 })
	if r.ok then
		coreOk += 1
	else
		lastErr = r.error
	end
end
check(coreOk == Forge.ECONOMY.supply.perYear.cores and Forge.mats(life).cores[1] >= coreOk, string.format("a core is bought for %s, %d a year", Forge.cash(Forge.corePrice(1)), coreOk))
check(lastErr and string.find(lastErr, "AGE UP", 1, true) ~= nil, "and past the year's cap it says AGE UP for more", lastErr)
check(Forge.corePrice(6) > Forge.corePrice(1) * 50, string.format("cores are dear by grade (E %s, S %s)", Forge.cash(Forge.corePrice(1)), Forge.cash(Forge.corePrice(6))))
local ageWas = life.age
life.age += 1
check(Forge.supplyView(life).coresLeft == Forge.ECONOMY.supply.perYear.cores, "a new year, a fresh supply")
life.age = ageWas
-- sell: the one in hand can't be sold; a stash weapon can
local hand = life.gear.weapon
local noSell = S.handlers.fgSell(player, session, { id = hand })
check(noSell.ok == false and string.find(noSell.error or "", "Equip another", 1, true) ~= nil and life.gear.weapon == hand, "SELL won't sell the weapon in hand, and says what to do", noSell.error)
local spare = nil
for _, row in (noSell.forge and noSell.forge.shop) or {} do
	if row.enabled and row.id ~= pick.id then
		spare = row
		break
	end
end
if spare then
	S.handlers.fgBuy(player, session, { id = spare.id })
end
local inStash = spare and table.find(life.stash, spare.id)
check(inStash ~= nil, "a second weapon goes in the stash", spare and spare.id)
if inStash then
	local pay = sim:gearValue(spare.id)
	local m3 = life.money
	local sold = S.handlers.fgSell(player, session, { id = spare.id })
	check(sold.ok and life.money == m3 + pay and not table.find(life.stash, spare.id), "SELL: the stash weapon goes to the workshop for " .. Forge.cash(pay), sold.error)
	local sellRow = nil
	for _, row in (sold.forge and sold.forge.sell) or {} do
		if row.id == hand then
			sellRow = row
		end
	end
	check(sellRow and sellRow.enabled == false and type(sellRow.reason) == "string", "the SELL tab says why the one in hand waits", sellRow and sellRow.reason)
end

-- ── 5. a step that can't be paid says what's missing and where ──
do
	local poor = life.money
	life.money = 0
	local v = Forge.weaponView(life, life.gear.weapon, true)
	check(v.forgeOk == false and type(v.forgeWhy) == "string" and string.find(v.forgeWhy, "pay", 1, true) ~= nil, "FORGE ★ waiting on money says so, and where money comes from", v.forgeWhy)
	local why = Forge.supplyWhy(life, "crystals", 1)
	check(why ~= nil and string.find(why, "need", 1, true) ~= nil, "a supply that can't be paid says so", why)
	life.money = poor
	local m = Forge.mats(life)
	local keep = m.crystals
	m.crystals = 0
	local _, cw = Forge.afford(life, { money = 0, crystals = 5, cores = 0, coreGrade = 1 })
	check(cw and string.find(cw, "BUY tab", 1, true) ~= nil, "short of crystals: where to pick them up, or buy them", cw)
	local _, kw = Forge.afford(life, { money = 0, crystals = 0, cores = 9, coreGrade = 6 })
	check(kw and string.find(kw, "boss", 1, true) ~= nil and string.find(kw, "BUY tab", 1, true) ~= nil, "short of cores: a Gate's boss and chests, or the BUY tab", kw)
	m.crystals = keep
end

-- ── 6. the home forge ──
do
	life.flags.homeTier = 2 -- (a study and a workroom)
	life.money += 100
	env.advance(1)
	local homes = S.HunterLive.homes
	local ok, why = homes.enter(player)
	check(ok and homes.isHome(player), "the Hunter goes home (a rented room, with a workroom added)", why)
	local have = homes.inside[player]
	if have then
		spot(have.at + have.plan.bench + roblox.Vector3.new(4, 0, 0))
	end
	local hv = S.handlers.fgOpen(player, session)
	check(hv.forge.at == "home", "at the bench at home: at the forge", hv.forge.away)
	local id = life.gear.weapon
	life.mats.cores[1] += 5
	Forge.gain(life, 100)
	life.money += 200
	local before2 = life.money
	local up = S.handlers.fgForge(player, session, { gear = id })
	check(up.ok and string.find(life.gear.weapon, "_3", 1, true) ~= nil and life.money < before2, "FORGE ★ at home: ★★ to ★★★", up.error)
	S.handlers.hwGuildHome(player, session, { op = "return" })
end

-- ── 7. weapon levels ──
do
	local Npcs = Loader.require(server.HunterLive.Npcs)
	local id = life.gear.weapon
	life.weaponXp = nil
	check(WL.level(life, id) == 1, "a weapon starts at level 1")
	spot(roblox.Vector3.new(0, 0, 0))
	for _, m in table.clone(Npcs.monsters) do
		Npcs.removeMonster(m)
	end
	local function target(health: number?): any
		local m = Npcs.spawnMonster(1, roblox.Vector3.new(0, 0, -5), 1, nil, false)
		m.boss, m.elite, m.armor = nil, nil, nil
		m.hum.MaxHealth = health or 1e6
		m.hum.Health = health or 1e6
		m.model:PivotTo(roblox.CFrame.new(0, 4 * m.def.size + 1, -5))
		return m
	end
	local function blow(m: any): number
		ch:PivotTo(roblox.CFrame.new(0, 3, 0))
		local h0 = m.hum.Health
		env.advance(3)
		pcall(env.serverLog.onServer, player, "attack")
		env.flush()
		env.advance(1)
		return h0 - m.hum.Health
	end
	local m = target()
	local d1 = blow(m)
	local xp1 = WL.xp(life, id)
	check(d1 > 0 and xp1 >= WL.GAIN.hit, string.format("a blow that lands grows the weapon (%.0f damage, %d XP)", d1, xp1))
	Npcs.removeMonster(m)
	local weak = target(1)
	blow(weak)
	local xp2 = WL.xp(life, id)
	check(xp2 >= xp1 + WL.GAIN.kill, string.format("finishing a monster grows it more (%d XP)", xp2))
	Npcs.removeMonster(weak)
	-- a level adds power to its blows
	-- (a blow rolls crits and the like: each pair of blows, before and after the level, is struck
	-- on a fresh monster with the same seed, so the only change between them is the level; summed
	-- over a few seeds)
	local SEEDS = { 11, 23, 37, 41, 59, 61 }
	local function seededBlows(): number
		local sum = 0
		for _, seed in SEEDS do
			math.randomseed(seed)
			local fresh = target()
			ch:PivotTo(roblox.CFrame.new(0, 3, 0))
			local h0 = fresh.hum.Health
			local me = ch:FindFirstChildOfClass("Humanoid")
			me.Health = me.MaxHealth -- (they strike back)
			env.advance(3)
			math.randomseed(seed * 7 + 1)
			pcall(env.serverLog.onServer, player, "attack")
			env.flush()
			env.advance(1)
			sum += h0 - fresh.hum.Health
			Npcs.removeMonster(fresh)
		end
		return sum
	end
	life.weaponXp = life.weaponXp or {}
	life.weaponXp[id] = 0
	local plain = seededBlows()
	local up = WL.add(life, id, 20000)
	local lv = WL.level(life, id)
	local grown = seededBlows()
	math.randomseed(os.time())
	local want = WL.mult(life, id)
	check(up ~= nil and lv > 5 and plain > 0 and grown / math.max(1, plain) > 1.05 and grown / math.max(1, plain) < want + 0.03, string.format("level %d: %d blows %.1f -> %.1f (x%.3f, +%d%% weapon power)", lv, #SEEDS, plain, grown, grown / math.max(1, plain), math.floor((WL.mult(life, id) - 1) * 100 + 0.5)))
	-- a level-up says so
	life.weaponXp[id] = WL.need(1) - 1
	local toastAt = #env.pushed
	local lastHit = target()
	do
		local me = ch:FindFirstChildOfClass("Humanoid")
		me.Health = me.MaxHealth
	end
	blow(lastHit)
	local said = false
	for i = toastAt + 1, #env.pushed do
		local t = env.pushed[i].payload.toast
		if type(t) == "string" and string.find(t, "reached level", 1, true) then
			said = true
		end
	end
	check(said, "reaching a new level shows a toast")
	Npcs.removeMonster(lastHit)
	-- the level follows the weapon through the Forge
	local xpBefore = WL.xp(life, id)
	life.money += 1000
	local en = S.handlers.fgOpen(player, session)
	local _ = en
	if counter then
		spot(counter.Position + roblox.Vector3.new(0, 0, 4))
	end
	local raised = S.handlers.fgRaise(player, session, { gear = id, enchant = "keen" })
	check(raised.ok and WL.xp(life, life.gear.weapon) == xpBefore and WL.xp(life, id) == 0, "the level follows the weapon through the Forge (Keen I to II)", raised.error)
	local fv = Forge.weaponView(life, life.gear.weapon, true)
	check(fv.level and fv.level.level == WL.level(life, life.gear.weapon), "the Forge shows its level")
	-- the Gear page and the stash show it
	local v = sim:view(life)
	local gearRow = nil
	for _, g in v.gear or {} do
		if g.id == life.gear.weapon then
			gearRow = g
		end
	end
	check(gearRow and gearRow.level and gearRow.level.level == WL.level(life, life.gear.weapon), "the Gear page shows its level")
	local bag = S.handlers.hwBag(player, session)
	local bagRow = nil
	for _, r in (bag and bag.rows) or {} do
		if r.id == life.gear.weapon then
			bagRow = r
		end
	end
	check(bagRow and bagRow.level == WL.level(life, life.gear.weapon), "the INVENTORY bag shows its level")
	-- a raid in the life sim grows it too
	local xpR = WL.xp(life, life.gear.weapon)
	HW.loot(sim, life, { rank = 1, chance = 0 }, {})
	check(WL.xp(life, life.gear.weapon) == xpR + WL.GAIN.raid, "a raid's spoils grow the weapon in hand")
	-- and the life saved and loaded keeps it
	local serde = require("@lune/serde")
	local back = serde.decode("json", serde.encode("json", life))
	check(WL.level(back, back.gear.weapon) == WL.level(life, life.gear.weapon), "a saved life keeps its weapons' levels")
end

-- ── cores more often ──
do
	local fresh = env.newLife(5)
	fresh.age = 20
	local cores = 0
	for _ = 1, 4 do
		HW.loot(sim, fresh, { rank = 2, chance = 0 }, {})
	end
	cores = Forge.mats(fresh).cores[2]
	check(cores == 2, string.format("a Gate without a boss room leaves a core every other time (%d in 4)", cores))
end

local bad = {}
for _, w in env.warnings do
	if string.find(w, "Forge", 1, true) or string.find(w, "failed", 1, true) then
		table.insert(bad, w)
	end
end
check(#bad == 0, "nothing about the Forge warned or failed", bad[1])
if env.fails() > 0 then
	print(string.format("forge_check: %d FAILED", env.fails()))
	process.exit(1)
end
print("forge_check: all held")
