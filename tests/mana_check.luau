--!nocheck
--[[
	lune run tests/mana_check

	MP, and no Composure: this game has Health and Mana and nothing else to watch.
	  1. the stat that was Willpower is Mana (MP); nothing a player reads says Willpower,
	     Composure or Sanity
	  2. no perk gives Composure: what did gives max MP, or MP back faster
	  3. nothing moves a Sanity meter, and the life a player is shown has none; it has MP
	  4. the pool grows with rank, Intelligence and Mana, and with the perks that say so
	  5. a fight doesn't lean on a mind's state: hit chance is the same shaken or calm
]]
local process = require("@lune/process")
local Loader = require("./loader")
process.env.LIFESIM_GAME = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local pack = Loader.pack(root)
local Engine = Loader.require(root.Engine)
local sim = Engine.Sim.new(pack)
local HW = Engine.HunterWorld

local failed = 0
local function check(ok: boolean, what: string)
	if not ok then
		failed += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what)
end

-- 1.
local will = pack.stats[pack.stats.roles.will]
check(will and (will.name == "Mana" or will.name == "MP") and will.short == "MP", "the stat is written MP (" .. tostring(will and will.name) .. ", " .. tostring(will and will.short) .. ")")
check(pack.noSanity == true, "the game has no Sanity meter")
local BAD = { "Willpower", "willpower", "Composure", "composure", "Sanity", "sanity" }
local hits, sample = 0, {}
local function scan(where: string, text: any)
	if type(text) ~= "string" then
		return
	end
	for _, w in BAD do
		if string.find(text, w, 1, true) then
			hits += 1
			if #sample < 8 then
				table.insert(sample, where .. ": " .. string.sub(text, 1, 110))
			end
			return
		end
	end
end
local traitCount = 0
for _, id in pack.traits.order do
	local def = pack.traits[id]
	traitCount += 1
	scan("trait " .. id, def.name)
	scan("trait " .. id, def.desc)
end
for id, g in pack.gear or {} do
	if type(g) == "table" then
		scan("gear " .. tostring(id), g.desc)
		scan("gear " .. tostring(id), g.effect)
	end
end
local cards = 0
for id, ev in sim.eventsById do
	cards += 1
	scan("card " .. id, ev.title)
	scan("card " .. id, ev.text)
	for i, c in ev.choices or {} do
		if type(c) == "table" then
			scan("card " .. id .. " choice " .. i, c.text or c.label)
			scan("card " .. id .. " choice " .. i, c.hint)
			for _, key in { "result", "win", "lose", "fled" } do
				local r = c[key]
				if type(r) == "table" then
					scan("card " .. id .. " " .. key, r.log)
				end
			end
		end
	end
end
for _, a in pack.activities or {} do
	if type(a) == "table" then
		scan("activity " .. tostring(a.id), a.name)
		scan("activity " .. tostring(a.id), a.desc)
		if type(a.result) == "table" then
			scan("activity " .. tostring(a.id), a.result.log)
		end
	end
end
for _, c in (pack.codex and pack.codex.entries) or pack.codex or {} do
	if type(c) == "table" then
		scan("codex " .. tostring(c.id), c.text)
		scan("codex " .. tostring(c.id), c.title)
	end
end
for _, s in sample do
	print("        " .. s)
end
check(hits == 0, string.format("nothing a player reads says Willpower, Composure or Sanity (%d traits, %d cards read; %d hits)", traitCount, cards, hits))

-- 2.
local gives, manaPerks, regenPerks = 0, 0, 0
for _, id in pack.traits.order do
	local def = pack.traits[id]
	if def.sanity ~= nil or (type(def.yearly) == "table" and def.yearly.sanity ~= nil) then
		gives += 1
	end
	if type(def.mana) == "number" then
		manaPerks += 1
	end
	if type(def.manaRegen) == "number" then
		regenPerks += 1
	end
end
check(gives == 0, "no perk gives Composure (" .. gives .. ")")
check(manaPerks >= 40 and regenPerks >= 20, string.format("what did gives MP instead: %d perks of max MP, %d of MP back faster", manaPerks, regenPerks))
local said = 0
for _, id in pack.traits.order do
	local def = pack.traits[id]
	if type(def.mana) == "number" and def.mana ~= 0 and type(def.desc) == "string" and not string.find(def.desc, "max MP", 1, true) then
		said += 1
		if said <= 4 then
			print("        " .. id .. ": " .. def.desc)
		end
	end
	if type(def.manaRegen) == "number" and def.manaRegen ~= 0 and type(def.desc) == "string" and not string.find(def.desc, "MP comes back", 1, true) then
		said += 1
		if said <= 4 then
			print("        " .. id .. ": " .. def.desc)
		end
	end
end
check(said == 0, "and every one of them says so in its own words (" .. said .. " don't)")

-- 3.
local life = sim:newLife({ seed = 77, difficulty = "normal" })
local before = life.sanity
local report = sim.newReport()
Engine.Effects.apply(sim, life, { sanity = -30, log = "A bad night." }, report)
sim:changeSanity(life, 25, nil)
check(life.sanity == before, "nothing moves a Sanity meter")
local chips = Engine.Effects.preview(sim, life, { sanity = -9, money = 2 })
local promised = false
for _, c in (type(chips) == "table" and chips) or {} do
	if type(c) == "table" and (c.key == "sanity" or c.stat == "sanity") then
		promised = true
	end
end
check(not promised, "and no choice promises one")
local view = sim:view(life)
check(view.sanity == nil, "the life a player is shown has no Sanity")
check(type(view.mp) == "table" and view.mp.max >= 20 and view.mp.regen > 0, "it has MP (" .. tostring(view.mp and view.mp.max) .. ")")

-- 4.
local function hunter(form: string, int: number, mana: number): any
	local l = sim:newLife({ seed = 78, difficulty = "normal" })
	l.age, l.form = 24, form
	l.flags.awakened, l.flags.licensed = true, true
	l.stats.intelligence, l.stats.willpower = int, mana
	l.traits = {}
	l.gear = {}
	return l
end
local e = HW.mana(sim, hunter("hunter_e", 40, 40)).max
local s = HW.mana(sim, hunter("hunter_s", 40, 40)).max
check(s > e * 3, string.format("the pool grows with rank (E %d, S %d)", e, s))
local low = HW.mana(sim, hunter("hunter_c", 20, 20)).max
local high = HW.mana(sim, hunter("hunter_c", 20, 220)).max
check(high > low * 1.2, string.format("and with Mana (%d at 20, %d at 220)", low, high))
local perk = nil
for _, id in pack.traits.order do
	local def = pack.traits[id]
	if type(def.mana) == "number" and def.mana >= 20 then
		perk = id
		break
	end
end
local l = hunter("hunter_c", 20, 20)
table.insert(l.traits, perk)
local withPerk = HW.mana(sim, l).max
check(perk ~= nil and withPerk == low + pack.traits[perk].mana, string.format("a perk of max MP is exactly that much more (%s: %d -> %d)", tostring(perk), low, withPerk))
local regenPerk = nil
for _, id in pack.traits.order do
	local def = pack.traits[id]
	if type(def.manaRegen) == "number" and def.manaRegen > 0 and not def.mana then
		regenPerk = id
		break
	end
end
local l2 = hunter("hunter_c", 20, 20)
local plain = HW.mana(sim, l2).regen
table.insert(l2.traits, regenPerk)
local faster = HW.mana(sim, l2).regen
check(regenPerk ~= nil and math.abs(faster / plain - (1 + pack.traits[regenPerk].manaRegen)) < 0.001, string.format("a perk of MP back faster is exactly that much faster (%s: %.2f -> %.2f a second)", tostring(regenPerk), plain, faster))

-- 5.
local a = hunter("hunter_c", 60, 60)
local b = hunter("hunter_c", 60, 60)
a.sanity, b.sanity = -40, 40
local spec = { stat = "strength", foe = "A test", coins = 2, base = 6, power = 3 }
local pa = sim:clashPreview(a, spec, true)
local pb = sim:clashPreview(b, spec, true)
check(pa and pb and pa.odds == pb.odds, string.format("a fight doesn't lean on a mind's state (%.3f, %.3f)", pa and pa.odds or -1, pb and pb.odds or -1))

print(if failed == 0 then "\nMana holds: Health and MP, and nothing else to watch." else string.format("\nmana_check: %d failed", failed))
if failed > 0 then
	process.exit(1)
end
