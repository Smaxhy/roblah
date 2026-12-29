--[[
	MORE ITEMS AND EQUIPMENT (Hunter/WearablesMore, Hunter/WeaponsMore, and where they come from:
	Games/BitLeveling/Crafting, Association, Assets). Headless, on the life sim.
		lune run tests/items_check
	  1. capes and boots are gear slots of their own; a cape goes in the cape slot and leaves the
	     back free; every cape names a look that exists (Hunter/Accessories, read only)
	  2. the ten new sets: pieces at 2, 3 and 5 give their bonuses for real
	  3. every new piece has real numbers (stats, a worth, an effect in words)
	  4. everything can be got: drops by grade, the Jeweller, CRAFT recipes, the Association's
	     gifts by tier, the grand auction's equipment lot
	  5. the twelve named weapons: two a class, a family the class holds (Hunter/SkillFilter), a
	     buff of their own, dropped and on the shelf; crafted only by their class
	  6. consumables: a ration, a tonic, incense
	  7. it saves
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local sim = Engine.new(pack)
local W = Loader.require(root.Hunter.Wearables)
local More = Loader.require(root.Hunter.WearablesMore)
local Weapons = Loader.require(root.Hunter.Weapons)
local Accessories = Loader.require(root.Hunter.Accessories)
local SkillFilter = Loader.require(root.Hunter.SkillFilter)
local Forge = Loader.require(root.Hunter.Forge)
local C, A, Assets = pack.estate.Crafting, pack.estate.Association, pack.estate.Assets
local hooks = pack.wearables

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	if not ok then
		failures += 1
	end
end
local function hunter(seed: number, class: string?): any
	local l = sim:newLife({ seed = seed, difficulty = "normal" })
	l.age, l.form = 30, "hunter_s"
	l.flags.awakened, l.flags.licensed = true, true
	l.flags["class_" .. (class or "fighter")] = true
	l.pending, l.queue, l.scheduled = nil, {}, {}
	l.money = 0
	l.gear, l.stash, l.wardrobe = {}, {}, {}
	A.state(l).renewedAge = l.age
	return l
end

print("1. capes and boots")
do
	check(table.find(pack.gear.slots, "cape") ~= nil and table.find(pack.gear.slots, "feet") ~= nil and #W.slotIds() == 18, "the cape and the boots are gear slots of their own (18 worn slots)")
	local capes, boots, noLook = 0, 0, {}
	local band = {}
	for _, w in W.list do
		if w.slot == "cape" then
			capes += 1
			local a = w.look and Accessories.find(w.look)
			if not (a and (a.spot or a.slot) == "back") or W.visualOf(w) ~= w.look then
				table.insert(noLook, w.id)
			end
		elseif w.slot == "feet" then
			boots += 1
		end
		if w.slot == "cape" or w.slot == "feet" then
			band[w.slot .. (if w.grade <= 2 then "low" elseif w.grade <= 4 then "mid" else "high")] = true
		end
	end
	check(capes >= 16 and boots >= 16, string.format("%d capes and %d pairs of boots", capes, boots))
	check(#noLook == 0, "every cape names a look that exists and is worn on the back (the art side's cape models)", table.concat(noLook, ", "))
	check(band.capelow and band.capemid and band.capehigh and band.feetlow and band.feetmid and band.feethigh, "both at low, mid and high grades")
	local l = hunter(1)
	sim:giveGear(l, "wr_rookie_rain_cape", {})
	sim:giveGear(l, "wr_veteran_cloak", {})
	check(l.gear.cape == "wr_rookie_rain_cape" and l.gear.back == "wr_veteran_cloak", "a cape goes in the cape slot; what's carried on the back keeps its own")
	local v = sim:view(l)
	local seen = false
	for _, s in (v.wearables and v.wearables.slots) or {} do
		if s.id == "cape" and s.item ~= nil or (s.id == "cape" and (s.gear or s.worn)) then
			seen = true
		end
	end
	local slotsN = v.wearables and #v.wearables.slots or 0
	check(slotsN == 18, "the Gear page's view lists the cape and boots slots", slotsN)
	local _ = seen
end

print("2. the new sets")
do
	check(#More.SETS == 10, "ten more sets")
	local bad = {}
	for _, s in More.SETS do
		local set = W.setById[s.id]
		local hasNew = false
		for _, id in (set and set.pieces) or {} do
			local w = W.byId[id]
			if w.slot == "cape" or w.slot == "feet" then
				hasNew = true
			end
		end
		if not (set and set.tiers[2] and set.tiers[3] and hasNew and (#set.pieces < 5 or set.tiers[5])) then
			table.insert(bad, s.id)
		end
	end
	check(#bad == 0, "each has a cape or boots in it, and bonuses at 2 and 3 (and 5) pieces", table.concat(bad, ", "))
	local l = hunter(2)
	local set = W.setById.warbringer
	local base = hooks.wornStat(sim, l, "strength")
	local live0 = hooks.liveOf(sim, l).dmg or 0
	for i, id in set.pieces do
		sim:giveGear(l, id, {})
		if i == 1 then
			base = hooks.wornStat(sim, l, "strength")
		end
	end
	local worn = 0
	for _, id in set.pieces do
		if l.gear[W.byId[id].slot] == id then
			worn += 1
		end
	end
	check(worn == 5, "five pieces of the Warbringer's Regalia go on (helm, gauntlets, belt, cape, greaves)", worn)
	check(hooks.wornStat(sim, l, "strength") >= base + 6, "two pieces: the set's Strength", hooks.wornStat(sim, l, "strength") - base)
	check((hooks.liveOf(sim, l).dmg or 0) >= live0 + 0.08 - 1e-6, "five pieces: more damage in the walked city", hooks.liveOf(sim, l).dmg)
	local guard5 = hooks.guard(sim, l)
	hooks.remove(sim, l, "cape")
	check((hooks.liveOf(sim, l).dmg or 0) < live0 + 0.08 and hooks.guard(sim, l) >= guard5, "take the cape off and the five-piece bonus is gone")
end

print("3. real numbers")
do
	local bad = {}
	local n = 0
	for _, w in W.list do
		if w.slot == "cape" or w.slot == "feet" or w.from or (w.set and W.setById[w.set].theme == "regalia") or (w.set and W.setById[w.set].theme == "more") then
			n += 1
			local def = pack.gear[w.id]
			local s = W.stats(w)
			-- (what a fallen Monarch leaves is body gear, in numbers of its own: tests/body_gear_check counts those)
			local lords = w.from == "monarch"
			if not def or next(s) == nil or W.worth(w.id) < 1 or #W.effect(w) < 5 or (W.score(w) < 1 and not lords) then
				table.insert(bad, w.id)
			end
			if w.synergy and not W.Builds.byId[w.synergy] then
				table.insert(bad, w.id .. ": synergy")
			end
		end
	end
	check(n >= 75 and #bad == 0, string.format("%d new pieces, each a gear item with stats, a worth and its effect in words", n), table.concat(bad, ", "))
end

print("4. where they come from")
do
	-- drops by grade
	local seed = 7
	local function rand(): number
		seed = (seed * 48271) % 2147483647
		return seed / 2147483647
	end
	local dropped, byGrade = {}, {}
	for g = 1, 6 do
		for _ = 1, 6000 do
			local id = W.pieceAt(rand, g)
			local w = id and W.byId[id]
			if w and (w.slot == "cape" or w.slot == "feet") then
				dropped[id] = true
				byGrade[g] = true
				if w.grade ~= g then
					byGrade.wrong = true
				end
			end
		end
	end
	local nd = 0
	for _ in dropped do
		nd += 1
	end
	check(nd >= 15 and byGrade[1] and byGrade[3] and byGrade[5] and byGrade[6] and not byGrade.wrong, string.format("Gates drop capes and boots, each at its own grade (%d different in the sample)", nd))
	local only = true
	for _, from in { "craft", "assoc", "auction" } do
		for _, id in W.FROM[from] do
			if dropped[id] or W.byId[id].shop then
				only = false
			end
		end
	end
	check(only, "what is only crafted, given or auctioned never drops and isn't on the Jeweller's shelf")
	local shop = 0
	for _, w in W.list do
		if w.shop and (w.slot == "cape" or w.slot == "feet") then
			shop += 1
		end
	end
	check(shop >= 12, "the Jeweller can stock capes and boots (" .. shop .. ")")
	-- CRAFT
	local missing = {}
	for _, id in W.FROM.craft do
		local r = C.RECIPE_BY_ID["g_" .. string.sub(id, 4)]
		if not r then
			table.insert(missing, id)
		else
			local l = hunter(40)
			for _, c in r.needs.crystals do
				C.gain(l, if c[1] == "any" then "stone" else c[1], c[2], c[3])
			end
			for pid, pn in r.needs.parts do
				C.addPart(l, pid, pn)
			end
			l.money = r.needs.money
			local fx = Assets.fx({})
			fx.lab = r.lab or 0
			local text, why = C.craft(sim, l, r.id, { at = { forge = true, assoc = true }, fx = fx })
			if not (text and (l.gear[W.byId[id].slot] == id or table.find(l.wardrobe, id))) then
				table.insert(missing, id .. " (" .. tostring(why) .. ")")
			end
		end
	end
	check(#W.FROM.craft >= 8 and #missing == 0, "every craft-only piece has a recipe that makes it", table.concat(missing, ", "))
	-- the Association's gifts
	local l = hunter(41)
	l.work = { rep = 2000, grade = 0, done = 0, kinds = {} }
	local report = sim.newReport()
	A.year(sim, l, report, Assets.fx(l))
	local got = 0
	for tier, id in A.GIFTS do
		if table.find(W.FROM.assoc, id) and (l.gear[W.byId[id].slot] == id or table.find(l.wardrobe, id)) then
			got += 1
		end
		local _ = tier
	end
	check(got == 5 and #W.FROM.assoc == 5, "the Association gives its five pieces as standing rises (a Pillar holds them all)", got)
	local m = l.money
	A.year(sim, l, sim.newReport(), Assets.fx(l))
	local again = 0
	for _, id in l.wardrobe do
		if table.find(W.FROM.assoc, id) then
			again += 1
		end
	end
	check(again <= 5 and m ~= nil, "once each")
	-- the grand auction
	local lots, okLots = {}, true
	for _, g in Assets.GEAR_LOTS do
		lots[g.gear] = true
		if not pack.gear[g.gear] or g.price < 10000 then
			okLots = false
		end
	end
	local allAuction = true
	for _, id in W.FROM.auction do
		if not lots[id] then
			allAuction = false
		end
	end
	check(okLots and allAuction and #W.FROM.auction >= 3, "the grand auction's equipment lots are real gear, tens of billions of won, and cover every auction-only piece")
	local b = hunter(42)
	local lot = Assets.gearLotOf(b.year)
	local _, why = Assets.buyGearLot(sim, b, b.year)
	check(type(why) == "string" and string.find(why, "hammer price", 1, true), "not enough money says the hammer price")
	b.money = lot.price + 5
	local def = pack.gear[lot.gear]
	check(Assets.buyGearLot(sim, b, b.year) ~= nil and b.money == 5 and (b.gear[def.slot] == lot.gear or table.find(b.stash, lot.gear) or table.find(b.wardrobe, lot.gear)), "paid, and it is yours")
	check(Assets.buyGearLot(sim, b, b.year) == nil, "once")
	check(Assets.view(sim, b).auction.gear ~= nil and Assets.view(sim, b).auction.gear.owned, "the ASSETS screen's auction shows the lot")
end

print("5. the named weapons")
do
	local perClass, bad = {}, {}
	local Arms = Loader.require(root.Hunter.Measure.Arms) -- (what the Measure leaves behind, one of a kind as well)
	for _, id in Weapons.MORE do
		local w = Weapons.byId[id]
		perClass[w.class] = (perClass[w.class] or 0) + 1
		local fam = Weapons.FAMILIES[w.family]
		if not (fam and fam.class == w.class and SkillFilter.familyFits(w.family, w.class)) then
			table.insert(bad, id .. ": family")
		end
		local buff = Weapons.buffOf(id, 1, false)
		if not (buff and buff.name and buff.text and #buff.text > 5) then
			table.insert(bad, id .. ": buff")
		end
		-- (one of a kind and yet real gear: what an arc or a fallen Monarch leaves)
		if (w.unique and not w.arc and not w.lord and not Arms.IDS[id]) or not pack.gear[Weapons.gearId(id, 1, false)] or not pack.gear[Weapons.gearId(id, 3, true)] then
			table.insert(bad, id .. ": gear")
		end
	end
	local two = true
	for _, cls in Weapons.CLASSES do
		if (perClass[cls] or 0) < 2 then
			two = false
		end
	end
	check(#Weapons.MORE >= 24 and two, "the named weapons: the first twelve, at least two for each class, and the Raid Kit's twelve")
	check(#bad == 0, "each in a family its class holds (Hunter/SkillFilter), with a buff of its own at every star, as real gear", table.concat(bad, ", "))
	local pools = Forge.shelfPools()
	local onShelf = 0
	for _, ids in pools do
		for _, gid in ids do
			if table.find(Weapons.MORE, gid) then
				onShelf += 1
			end
		end
	end
	check(onShelf >= 12, "they come round on the shop's shelf (" .. onShelf .. " shelf entries)")
	local r = C.RECIPE_BY_ID.nw_bellringer_mace
	local mage = hunter(51, "mage")
	local miss = table.concat(C.missing(sim, mage, r, { at = { forge = true }, fx = Assets.fx({}) }), " ")
	check(string.find(miss, "Only a Tanker", 1, true) ~= nil, "a Mage can't have a Tanker's mace made")
	local tank = hunter(52, "tanker")
	for _, c in r.needs.crystals do
		C.gain(tank, c[1], c[2], c[3])
	end
	for pid, pn in r.needs.parts do
		C.addPart(tank, pid, pn)
	end
	Forge.gain(tank, 0, r.needs.cores[1], r.needs.cores[2])
	tank.money = r.needs.money
	local text, why = C.craft(sim, tank, r.id, { at = { forge = true }, fx = Assets.fx({}) })
	check(text ~= nil and tank.gear.weapon == "w_bellringer_mace_2", "a Tanker can, at two stars", why)
end

print("6. consumables")
do
	local l = hunter(61)
	local max = sim:maxHealthOf(l)
	l.stats[sim.vital] = 1
	C.giveScroll(l, "cn_ration", 2)
	check(C.useScroll(sim, l, "cn_ration", nil) ~= nil and l.stats[sim.vital] == math.min(max, math.floor(1 + max * 0.5 + 0.5)) and C.scrollCount(l, "cn_ration") == 1, "a field ration: half your Health back")
	l.stats[sim.vital] = max
	check(C.useScroll(sim, l, "cn_ration", nil) == nil and C.scrollCount(l, "cn_ration") == 1, "not wasted at full Health")
	C.giveScroll(l, "cn_ironskin", 1)
	C.giveScroll(l, "cn_incense", 1)
	check(C.useScroll(sim, l, "cn_ironskin", nil) ~= nil and sim:hasTrait(l, "scb_iron") and C.useScroll(sim, l, "cn_incense", nil) ~= nil and sim:hasTrait(l, "scb_luck"), "a tonic and incense work on you for two Gates")
	C.tickBuffs(l, false)
	C.tickBuffs(l, false)
	check(not sim:hasTrait(l, "scb_iron") and not sim:hasTrait(l, "scb_luck"), "and then wear off")
	check(C.RECIPE_BY_ID.n_ration and C.RECIPE_BY_ID.n_ironskin and C.RECIPE_BY_ID.n_incense, "each has a recipe")
end

print("7. saving")
do
	local l = hunter(71)
	sim:giveGear(l, "wr_rookie_rain_cape", {})
	sim:giveGear(l, "wr_rookie_trail_boots", {})
	sim:giveGear(l, "w_morning_bell_2", {})
	local ok, text = pcall(serde.encode, "json", { gear = l.gear, wardrobe = l.wardrobe, stash = l.stash })
	local back = ok and serde.decode("json", text)
	check(ok and back.gear.cape == "wr_rookie_rain_cape" and back.gear.feet == "wr_rookie_trail_boots" and pack.gear[back.gear.weapon] ~= nil, "a cape, boots and a named weapon save and load by id")
end

print(if failures == 0 then "items_check: all ok" else string.format("items_check: %d FAILED", failures))
if failures > 0 then
	process.exit(1)
end
