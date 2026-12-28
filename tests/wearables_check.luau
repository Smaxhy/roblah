--!nocheck
--[[
	WEARABLES (Hunter/Wearables; docs/BITLEVELING.md "Builds and wearables"):
		lune run tests/wearables_check
	  1. the catalog: 150+ pieces, ids and names unique, every slot kind at every grade band,
	     12 to 30 sets of 3 to 5 pieces with bonuses at 2, 3 (and 5) pieces; a piece's stats fit
	     its budget; its visual (when it has one) is a real accessory; nothing canon, nothing
	     that isn't Roblox-safe; the Hunter's Journey's jr_* wearables are all pieces here (its
	     ids, names, slots), none pending, never in a drop pool, a roll or the Jeweller's stock,
	     and a claimed one reaches the life and trades on the Auction House
	  2. the drop odds: what the gear page says is what the dice do (a Gate, a boss room, a
	     chest, the rarities, one grade lower), and nothing is sold for Robux
	  3. the economy: worth by grade and rarity against an hour's income and a weapon's worth
	     (Hunter/Forge), printed; the Jeweller's markup and buy-back
	  4. a life: a drop goes on (or into the wardrobe); equip, take off, buy, sell (the server's
	     buttons, Wearables.hooks.act); a set's tiers come on at 2 and 3 pieces; an archetype's
	     synergy; what's worn counts in a clash, in toughness, max Vitality and MP, and is capped
	  5. saves: a life from before wearables (no wardrobe, no build) loads, views and ages; a
	     life with a wardrobe survives JSON; a wearable passes as an heirloom like gear
	  6. the Auction House: the "accessory" kind round-trips (request, code, facts, worth, the
	     life's side, a search)
	  7. the walked city: what it reads (liveOf) is capped; the rig's visuals and the attribute
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")
process.env.LIFESIM_GAME = "BitLeveling"
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local pack = Loader.pack(shared)
local Engine = Loader.require(shared.Engine)
local sim = Engine.Sim.new(pack)
local HW = Engine.HunterWorld
local Accessories = Loader.require(shared.Hunter.Accessories)
local Weapons = Loader.require(shared.Hunter.Weapons)
local Forge = Loader.require(shared.Hunter.Forge)
local serverRoot = Loader.preload(Loader.node("src/server", "Server", nil))
local Items = Loader.require(serverRoot.AuctionHouse.Items)

local fails = 0
local function check(ok: boolean, what: string, detail: any?)
	if not ok then
		fails += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. what .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
end

local hooks = pack.wearables
check(hooks ~= nil, "the pack has wearables (pack.wearables)")
local W = hooks.Wearables
local B = hooks.Builds

-- ── 1. the catalog ────────────────────────────────────────────────────────
print("\n1. the catalog")
check(#W.list >= 150, "150+ wearables (" .. #W.list .. ")")
local ids, names, dup = {}, {}, {}
for _, w in W.list do
	if ids[w.id] or names[w.name] then
		table.insert(dup, w.id)
	end
	ids[w.id], names[w.name] = true, true
	if string.sub(w.id, 1, 3) ~= "wr_" and not (w.journal and string.sub(w.id, 1, 3) == "jr_") then
		table.insert(dup, w.id .. " (not wr_)")
	end
end
check(#dup == 0, "ids and names are unique, every id starts wr_ (the Journal's own jr_)", table.concat(dup, ", "))
-- every kind, at low, mid and high grades
local band = {}
for _, w in W.list do
	local b = if w.grade <= 2 then "low" elseif w.grade <= 4 then "mid" else "high"
	band[w.slot .. ":" .. b] = (band[w.slot .. ":" .. b] or 0) + 1
end
local holes = {}
for _, k in W.KINDS do
	for _, b in { "low", "mid", "high" } do
		if not band[k .. ":" .. b] and not (k == "aura" and b ~= "high") then -- (auras are for A and S)
			table.insert(holes, k .. " " .. b)
		end
	end
end
check(#holes == 0, "every slot kind has pieces at low (E-D), mid (C-B) and high (A-S) grades", table.concat(holes, ", "))
local bySlot, byGrade, byRarity = {}, {}, {}
for _, w in W.list do
	bySlot[w.slot] = (bySlot[w.slot] or 0) + 1
	byGrade[w.gradeLetter] = (byGrade[w.gradeLetter] or 0) + 1
	byRarity[w.rarity] = (byRarity[w.rarity] or 0) + 1
end
local function line(t, order)
	local out = {}
	for _, k in order do
		table.insert(out, k .. " " .. (t[k] or 0))
	end
	return table.concat(out, ", ")
end
print("        by slot:   " .. line(bySlot, W.KINDS))
print("        by grade:  " .. line(byGrade, W.GRADES))
print("        by rarity: " .. line(byRarity, W.RARITIES))
-- sets
do
	-- (two sets once shared an id: wearing one gave the other's bonus)
	local seen, twice = {}, {}
	for _, s in W.sets do
		if seen[s.id] then
			table.insert(twice, s.id)
		end
		seen[s.id] = true
	end
	check(#twice == 0, "every set has an id of its own", table.concat(twice, ", "))
end
-- (what the four Monarchs leave behind is counted apart: one for each class, in no chest and no shop. Hunter/Invasion/Regalia)
local ofLords = #Loader.require(shared.Hunter.Invasion.Regalia).sets(Loader.require(shared.Hunter.BodyGear).SETS)
check(#W.sets - ofLords >= 12 and #W.sets - ofLords <= 72 and ofLords == 24, "12 to 72 sets (ten more came with capes and boots, twenty with body gear, twenty out of their own kinds of Gate) (" .. #W.sets - ofLords .. "), and " .. ofLords .. " of fallen Monarchs")
-- (why that many are no trouble, the reason it went from 50 to 72: the Gear page lists only the sets a player has a
-- piece of, and a set doesn't get harder to finish by there being more of them, as long as it has a kind of Gate to
-- itself, or nearly. Half of the body gear found in a Gate comes from that Gate's own sets of the rank)
do
	local share: { [string]: number } = {}
	local at = function(s: any, t: string): string
		return s.grade .. t
	end
	for _, s in W.sets do
		if s.theme == "body" then
			for _, t in s.themes or {} do
				share[at(s, t)] = (share[at(s, t)] or 0) + 1
			end
		end
	end
	local lost, homes = {}, 0
	for _, s in W.sets do
		if s.theme == "body" and #(s.themes or {}) > 0 then
			homes += 1
			local least = math.huge
			for _, t in s.themes do
				least = math.min(least, share[at(s, t)])
			end
			if least > 2 then
				table.insert(lost, s.name .. " shares every place with " .. least - 1)
			end
		end
	end
	check(homes >= 20 and #lost == 0, homes .. " sets of body gear each have a kind of Gate where one in four finds of it or more is theirs", table.concat(lost, "; "))
	local new = pack.wearables.view(sim, sim:newLife({ seed = 7300, difficulty = "normal" }))
	check(#new.sets == 0, "and the Gear page lists only the sets a player has begun", #new.sets)
end
local badSets = {}
local setPieces = 0
for _, s in W.sets do
	setPieces += #s.pieces
	if #s.pieces < 3 or #s.pieces > 5 then
		table.insert(badSets, s.id .. " has " .. #s.pieces)
	end
	local at = {}
	for n in s.tiers or {} do
		at[n] = true
	end
	if s.theme == "body" then
		if not at[2] or not at[4] then -- (body gear: a little at 2, the rest at 4)
			table.insert(badSets, s.id .. " tiers")
		end
	elseif not at[2] or not at[3] or (#s.pieces == 5 and not at[5]) then
		table.insert(badSets, s.id .. " tiers")
	end
	local kinds = {}
	for _, id in s.pieces do
		local w = W.find(id)
		if not w or w.set ~= s.id then
			table.insert(badSets, s.id .. ": " .. id)
		elseif kinds[w.slot] and w.slot ~= "ear" and w.slot ~= "ring" then
			table.insert(badSets, s.id .. " has two " .. w.slot)
		end
		if w then
			kinds[w.slot] = true
		end
	end
end
check(#badSets == 0, "every set has 3 to 5 pieces (each a different slot), with bonuses at 2, 3 and (five pieces) 5", table.concat(badSets, "; "))
local gearSets = pack.gear.sets
local inEngine = 0
for _, s in W.sets do
	if gearSets and gearSets[s.id] then
		inEngine += 1
	end
end
check(inEngine == #W.sets, "every set is in the engine (pack.gear.sets)", inEngine)
print(string.format("        %d sets, %d set pieces, %d others (%d quest pieces: %s; %d the Journal's)", #W.sets, setPieces, #W.list - setPieces, #W.QUEST, table.concat(W.QUEST, ", "), #W.JOURNAL))
-- the Hunter's Journey gives wearables by its own ids: every one is a real piece here, under
-- the same name and slot, and the Journal no longer calls it pending
local journal = pack.journey
if journal and journal.D and journal.D.WEARABLES then
	local off, pendingN, n = {}, 0, 0
	for id, jw in journal.D.WEARABLES do
		n += 1
		local w = W.byId[id]
		if not w then
			table.insert(off, id .. " (missing)")
		elseif w.name ~= jw.name or w.slot ~= (if jw.slot == "ears" then "ear" elseif jw.slot == "rings" then "ring" else jw.slot) or not w.journal or w.source ~= "quest" or w.shop then
			table.insert(off, id .. " (" .. w.name .. ", " .. w.slot .. ")")
		end
		local _, pending = journal.wearable(id)
		if pending then
			pendingN += 1
		end
	end
	check(#off == 0 and n == #W.JOURNAL, string.format("the Journal's %d wearables are pieces here, by its ids, names and slots, never dropped or sold", n), table.concat(off, ", "))
	check(pendingN == 0, "and the Journal holds none of them pending", pendingN)
	-- never in a drop: not a Gate's or a boss's pool, not a set, not a roll, not the Jeweller's
	local leaks = {}
	local function leak(id: any, where: string)
		local w = type(id) == "string" and W.byId[id]
		if w and w.journal then
			leaks[id .. " (" .. where .. ")"] = true
		end
	end
	for g = 1, 6 do
		for r, ids in W.dropPool[g] do
			for _, id in ids do
				leak(id, "drop pool " .. g .. " " .. r)
			end
		end
		for _, id in W.bossPool[g] do
			leak(id, "boss pool " .. g)
		end
	end
	for _, st in W.sets do
		for _, id in st.pieces do
			leak(id, "set " .. st.id)
		end
	end
	local seq = 0
	local function rnd(): number
		seq += 1
		return (seq * 0.6180339887) % 1
	end
	local themes = { "ice", "lavatube", "bog", "stormpeak", "graveyard" }
	for i = 1, 6000 do
		local kind = ({ "gate", "boss", "chest" })[i % 3 + 1]
		leak(W.rollDrop(math.random, (i % 6) + 1, kind, themes[i % #themes + 1]), "a roll")
		leak(W.pieceAt(rnd, (i % 6) + 1), "pieceAt")
	end
	local stockN = 0
	for _, form in { "civilian", "hunter_e", "hunter_c", "hunter_a", "hunter_s" } do
		for y = 0, 24 do
			local l = sim:newLife({ seed = 7400 + y, difficulty = "normal" })
			l.form = form
			l.year = (l.year or 0) + y
			for _, id in hooks.stock(sim, l) do
				stockN += 1
				leak(id, "the Jeweller's stock")
			end
		end
	end
	local leakList = {}
	for k in leaks do
		table.insert(leakList, k)
	end
	check(#leakList == 0, string.format("none of them drops or is stocked (every pool, every set, 6000 rolls, %d pieces of the Jeweller's stock)", stockN), table.concat(leakList, ", "))
	-- claimed, it's a piece the life has (worn when its slot is free, else the wardrobe)
	local life = sim:newLife({ seed = 7301, difficulty = "normal" })
	journal.give(sim, life, { wearable = "jr_guild_pin" }, nil, nil, nil)
	local worn = life.gear and life.gear.neck == "jr_guild_pin"
	local kept = table.find(life.wardrobe or {}, "jr_guild_pin") ~= nil
	check(worn or kept, "a Journal reward reaches the life as a real piece (" .. (if worn then "worn" elseif kept then "in the wardrobe" else "nowhere") .. ")")
	-- and trades on the Auction House like any piece
	local items = Items.bind(Weapons, Forge, pack.gear)
	local item = items.fromRequest({ kind = "accessory", gear = "jr_guild_pin" })
	check(item ~= nil and items.valid(item) and items.worth(item) == W.worth("jr_guild_pin") and items.code(item) == "a:jr_guild_pin", "and trades on the Auction House like any piece", item and items.code(item))
else
	check(false, "the pack has the Hunter's Journey (pack.journey.D.WEARABLES)")
end
-- budgets and caps
local over = {}
for _, w in W.list do
	local spent = 0
	for k, n in W.points(w) do
		spent += n * (W.COST[k] or 1)
	end
	if spent > W.budget(w) + 0.001 then
		table.insert(over, string.format("%s %.1f/%.1f", w.id, spent, W.budget(w)))
	end
end
check(#over == 0, "every piece's stats fit its budget (grade x rarity)", table.concat(over, ", "))
-- the engine's gear defs
local defsOk, defBad = 0, {}
for _, w in W.list do
	local def = rawget(pack.gear, w.id)
	if def and def.unique and def.price == 0 and def.wearable and def.wearable.worth == W.worth(w.id) and def.effect and def.effect ~= "" and table.find(pack.gear.slots, def.slot) ~= nil then
		defsOk += 1
	else
		table.insert(defBad, w.id)
	end
end
check(defsOk == #W.list, "every wearable is gear (unique, never at a Workshop, a slot of its own)", table.concat(defBad, ", "))
local slotIds = W.slotIds()
local gslots = 0
for _, s in slotIds do
	if table.find(pack.gear.slots, s) then
		gslots += 1
	end
end
check(#slotIds == 18 and gslots == 18, "eighteen slots (capes, boots and the five of body gear have their own): " .. table.concat(slotIds, ", "))
-- visuals
local vis, novis, badVis = 0, {}, {}
for _, w in W.list do
	local v = W.visualOf(w)
	if v then
		vis += 1
		local a = Accessories.find(v)
		if not a or not table.find(W.VISUAL_SLOTS[w.slot], a.spot or a.slot) then
			table.insert(badVis, w.id .. " -> " .. v)
		end
	elseif w.slot == "feet" and Loader.require(shared.Hunter.GarbSets).WORN_BOOTS[w.id] then
		vis += 1 -- (boots go on in the place of the look's own shoes)
	else
		novis[w.slot] = (novis[w.slot] or 0) + 1
	end
end
check(vis == #W.list, "every piece shows on the body")
check(#badVis == 0, "every visual is a real accessory of a slot that fits", table.concat(badVis, ", "))
local nv = {}
for k, n in novis do
	table.insert(nv, k .. " " .. n)
end
table.sort(nv)
print(string.format("        %d of %d show on the body%s", vis, #W.list, if #nv > 0 then "; not: " .. table.concat(nv, ", ") else ""))
-- canon and safety words (tests/safety_scan.py covers the whole game; this is the catalog)
local BANNED = {
	"jinwoo", "jin-woo", "shadow monarch", "the system", "monarch", "igris", "beru", "tusk", "bellion", "kamish", "baran", "kandiaru",
	"ashborn", "antares", "cha hae", "hae-in", "go gun", "thomas andre", "goto", "liu zhigang", "christopher reed", "yoo jin", "baek yoon",
	"choi jong", "hwang dongsoo", "demon castle", "cartenon", "orb of avarice", "knight killer", "kasaka", "barca", "vulcan",
	"blood", "gore", "kill", "wine", "beer", "liquor", "drunk", "casino", "gamble", "gambling", "gambler", "bet", "betting", "wager", "lottery", "kiss", "romance", "drug", "suicide",
}
local hitWords = {}
local function scan(where, text)
	if type(text) ~= "string" then
		return
	end
	local low = " " .. string.lower(text) .. " "
	for _, word in BANNED do
		-- (whole words: "skill" isn't "kill")
		if string.find(low, "%f[%w]" .. string.gsub(word, "%p", "%%%0") .. "%f[%W]") then
			table.insert(hitWords, where .. " (" .. word .. ")")
		end
	end
end
for _, w in W.list do
	scan(w.id, w.name)
	scan(w.id, w.desc)
	scan(w.id, W.effect(w))
end
for _, s in W.sets do
	scan(s.id, s.name)
	scan(s.id, s.desc)
	for _, t in s.tiers or {} do
		scan(s.id, W.bonusText(W.norm(t)))
	end
end
for _, l in W.oddsLines() do
	scan("odds", l)
end
check(#hitWords == 0, "no canon names and nothing that isn't Roblox-safe in the catalog", table.concat(hitWords, ", "))
-- examples
print("        examples:")
for _, id in { "wr_recruit_s_wristband", "wr_redfang_choker", "wr_frostbound_mantle", "wr_lich_s_hollow_crown", "wr_colossus_ring" } do
	local w = W.find(id)
	if w then
		print(string.format("          %-26s %s-grade %-9s %-6s worth %-6d %s", w.name, w.gradeLetter, w.rarity, w.slot, W.worth(id), W.effect(w)))
	else
		check(false, "example " .. id .. " exists")
	end
end

-- ── 2. the drop odds ──────────────────────────────────────────────────────
print("\n2. drop odds")
local lines = W.oddsLines()
local said = table.concat(lines, " ")
check(#lines >= 9 and string.find(said, "10%", 1, true) ~= nil and string.find(said, "25%", 1, true) ~= nil and string.find(said, "8%", 1, true) ~= nil, "the gear page says the odds: " .. lines[1])
check(string.find(said, "Robux", 1, true) ~= nil, "and that nothing is sold for Robux")
local total = 0
for _, x in W.ODDS.rarity do
	total += x
end
check(math.abs(total - 100) < 1e-6, "the rarity weights add to 100", total)
local oddsSum = true
for g = 1, 6 do
	local t = 0
	for _, row in W.rarityOdds(g) do
		t += row.p
	end
	if math.abs(t - 1) > 1e-6 then
		oddsSum = false
	end
end
check(oddsSum, "each grade's rarity odds add to 100%")
local seed = 12345
local function rand()
	seed = (seed * 48271) % 2147483647
	return (seed - 1) / 2147483646
end
local function rate(kind, rank, n)
	local got, lower, rar, bossSet = 0, 0, {}, 0
	for _ = 1, n do
		local id = W.rollDrop(rand, rank, kind, nil)
		if id then
			got += 1
			local w = W.find(id)
			if w.grade == rank - 1 then
				lower += 1
			end
			rar[w.rarity] = (rar[w.rarity] or 0) + 1
			if w.set and W.setById[w.set].boss then
				bossSet += 1
			end
		end
	end
	return got / n, lower / math.max(1, got), rar, bossSet / math.max(1, got)
end
local gRate, gLower, gRar = rate("gate", 3, 40000)
check(math.abs(gRate - W.ODDS.gate) < 0.01, string.format("a Gate's spoils: %.1f%% (says %d%%)", gRate * 100, W.ODDS.gate * 100))
check(math.abs(gLower - W.ODDS.lower) < 0.03, string.format("one grade lower: %.1f%% (says %d%%)", gLower * 100, W.ODDS.lower * 100))
local bRate, _, _, bSet = rate("boss", 5, 20000)
check(math.abs(bRate - W.ODDS.boss) < 0.015, string.format("a boss room: %.1f%% (says %d%%)", bRate * 100, W.ODDS.boss * 100))
check(bSet > 0.25, string.format("a boss room's piece is often its boss set (%.0f%%)", bSet * 100))
local cRate = rate("chest", 2, 40000)
check(math.abs(cRate - W.ODDS.chest) < 0.01, string.format("a chest: %.1f%% (says %d%%)", cRate * 100, W.ODDS.chest * 100))
-- the rarity mix at every grade: what the page says is what the dice do
local worst, worstAt = 0, ""
for g = 1, 6 do
	local got, n = {}, 0
	for _ = 1, 60000 do
		local id = W.pieceAt(rand, g)
		local w = W.find(id)
		got[w.rarity] = (got[w.rarity] or 0) + 1
		n += 1
	end
	for _, row in W.rarityOdds(g) do
		local d = math.abs((got[row.rarity] or 0) / n - row.p)
		if d > worst then
			worst, worstAt = d, W.GRADES[g] .. " " .. row.rarity
		end
	end
end
check(worst < 0.01, string.format("every grade's rarities roll as the page says (worst off by %.2f%%, %s)", worst * 100, worstAt))
for i = 4, #lines - 1 do
	print("        " .. lines[i])
end
local legend = 0
for g = 5, 6 do
	for _, row in W.rarityOdds(g) do
		if row.rarity == "legendary" and row.p > 0 and row.p <= W.ODDS.legends + 1e-6 and W.ODDS.legends <= 0.1 then
			legend += 1
		end
	end
end
check(legend == 2, "A and S drop Legendaries, rarely: one find in ten at most, however many there are")

-- ── 3. the economy ────────────────────────────────────────────────────────
print("\n3. economy (million won)")
local econ = W.economyTable()
print("        grade  income/h  ★weapon   common  uncommon     rare      epic  legendary   Jeweller")
local econOk = true
for i, row in econ do
	print(string.format("        %-5s %9d %8d %8d %9d %8d %9d %10d   %d-%d", row.grade, row.income, row.weapon, row.common, row.uncommon, row.rare, row.epic, row.legendary, row.shopLow, row.shopTop))
	if i > 1 and (row.common <= econ[i - 1].common or row.legendary <= econ[i - 1].legendary) then
		econOk = false
	end
	-- a Common of a grade is under a ★ weapon of it; a Legendary is a few hours of that rank's play
	if row.common > row.weapon or row.legendary > row.income * 4 or row.legendary < row.weapon then
		econOk = false
	end
end
check(econOk, "worth climbs with grade; a Common is under a ★ weapon of its grade, a Legendary over it and under four hours of that rank's income")
check(W.SHOP_MARKUP > 1 and W.SELL_BACK < 1 / W.SHOP_MARKUP, string.format("the Jeweller sells at x%.1f and buys at %d%%: nothing to gain by buying and selling", W.SHOP_MARKUP, W.SELL_BACK * 100))
local mfee = Forge.ECONOMY.marketFee or 0.1
print(string.format("        Auction House fee %d%%; a sold piece pays worth x(1 - fee); the Jeweller buys at %d%% of worth", mfee * 100, W.SELL_BACK * 100))

-- ── 4. a life ─────────────────────────────────────────────────────────────
print("\n4. a life")
local life = sim:newLife({ seed = 501, difficulty = "normal" })
life.age = 25
life.form = "hunter_c"
life.money = 100000
life.flags.class_fighter = true
life.build = { v = 1, p = "strength", s = "vitality", w = "luck", arch = "berserker", aw = true }
sim:addTrait(life, B.traitId("berserker"))
-- a drop goes on
local extra = {}
local gave = sim:giveGear(life, "wr_recruit_s_wristband", extra)
check(gave ~= false and life.gear.wrists == "wr_recruit_s_wristband", "a piece given goes on when its slot is free (" .. tostring(extra[1] and extra[1].text) .. ")")
extra = {}
sim:giveGear(life, "wr_copper_wrists", extra)
check(life.gear.wrists == "wr_recruit_s_wristband" and table.find(life.wardrobe, "wr_copper_wrists") ~= nil, "a second for the same slot goes in the wardrobe")
-- equip / remove / sell through the buttons
local rep, err = hooks.act(sim, life, "equip", { id = "wr_copper_wrists" })
check(rep ~= nil and life.gear.wrists == "wr_copper_wrists" and table.find(life.wardrobe, "wr_recruit_s_wristband") ~= nil, "Wear swaps it in, and what was there goes to the wardrobe", err)
rep, err = hooks.act(sim, life, "remove", { slot = "wrists" })
check(rep ~= nil and life.gear.wrists == nil and table.find(life.wardrobe, "wr_copper_wrists") ~= nil, "Take off puts it in the wardrobe", err)
local before = life.money
rep, err = hooks.act(sim, life, "sell", { id = "wr_copper_wrists" })
check(rep ~= nil and life.money == before + W.sellValue("wr_copper_wrists") and table.find(life.wardrobe, "wr_copper_wrists") == nil, "Sell pays its buy-back (" .. W.sellValue("wr_copper_wrists") .. ")", err)
rep, err = hooks.act(sim, life, "sell", { id = "wr_copper_wrists" })
check(rep == nil and err ~= nil, "selling what you don't have says why: " .. tostring(err))
-- two ears, two rings
sim:giveGear(life, "wr_copper_ring", {})
sim:giveGear(life, "wr_copper_ring", {})
check(life.gear.ring == "wr_copper_ring" and life.gear.ring2 == "wr_copper_ring", "a pair of slots: two rings go on")
-- the Jeweller
local stock = hooks.stock(sim, life)
local stockBad = {}
for _, id in stock do
	local w = W.find(id)
	if not w or w.rarity == "legendary" or (w.set and W.setById[w.set].boss) or w.grade > 4 or w.quest then
		table.insert(stockBad, id)
	end
end
check(#stock == W.SHOP_SIZE and #stockBad == 0, "the Jeweller has " .. #stock .. " pieces, none Legendary, a boss's or a quest's, none above a grade over yours", table.concat(stockBad, ", "))
check(table.concat(stock, ",") == table.concat(hooks.stock(sim, life), ","), "the stock is the same all year")
before = life.money
local price = sim:priceFor(life, W.price(stock[1]))
rep, err = hooks.act(sim, life, "buy", { id = stock[1] })
check(rep ~= nil and life.money == before - price, "Buy takes the price (" .. price .. ")", err)
-- the stock is for this life
do
	local bad, seen = {}, 0
	for _, form in { "hunter_e", "hunter_c", "hunter_a", "hunter_s" } do
		for y = 0, 11 do
			local l = sim:newLife({ seed = 8800 + y, difficulty = "normal" })
			l.form, l.age = form, 24
			l.build = { p = "strength", arch = "berserker" }
			local fits, kinds = 0, {}
			for _, id in hooks.stock(sim, l) do
				local w = W.find(id)
				if (w.class == "any" or w.class == "fighter") and hooks.canWear(sim, l, w) then
					fits += 1
					kinds[w.slot] = true
				end
			end
			local n = 0
			for _ in kinds do n += 1 end
			seen += 1
			if fits < 7 or n < 7 then table.insert(bad, form .. " " .. y .. ": " .. fits .. " fit, " .. n .. " places") end
		end
	end
	check(#bad == 0, "at least seven of its ten can be worn today, by this class, in seven places (" .. seen .. " years)", table.concat(bad, "; "))
end
-- Put on your best
do
	local bad, moved = {}, 0
	local function sum(l)
		local n = 0
		for _, s in W.SLOTS do
			local w = W.find(l.gear and l.gear[s.id])
			if w then n += hooks.score(l, w) end
		end
		return n
	end
	local function count(l)
		local n = {}
		for _, s in W.SLOTS do local id = l.gear[s.id]; if W.find(id) then n[id] = (n[id] or 0) + 1 end end
		for _, id in l.wardrobe do n[id] = (n[id] or 0) + 1 end
		local t = {}
		for id, k in n do table.insert(t, id .. k) end
		table.sort(t)
		return table.concat(t, ",")
	end
	for i = 1, 40 do
		local l = sim:newLife({ seed = 8900 + i, difficulty = "normal" })
		l.form, l.age, l.pending = "hunter_b", 24, nil
		l.build = { p = "strength", s = "vitality", w = "intelligence", arch = "berserker" }
		l.gear, l.wardrobe = l.gear or {}, {}
		for k = 1, 30 do
			local w = W.list[(i * 37 + k * 53) % #W.list + 1]
			if k % 3 == 0 then hooks.give(sim, l, w.id) else table.insert(l.wardrobe, w.id) end
		end
		local had, was = count(l), sum(l)
		local said = hooks.view(sim, l).best
		local rep = hooks.act(sim, l, "best", { id = "all" })
		if said > 0 then moved += said end
		if (said > 0) ~= (rep ~= nil) then table.insert(bad, i .. " said " .. said) end
		if count(l) ~= had then table.insert(bad, i .. " lost or doubled a piece") end
		if sum(l) < was * 0.97 then table.insert(bad, string.format("%d worse: %.1f from %.1f", i, sum(l), was)) end
		for _, s in W.SLOTS do
			local w = W.find(l.gear[s.id])
			if w and (w.slot ~= s.kind or not hooks.canWear(sim, l, w)) then table.insert(bad, i .. " wears " .. w.id .. " in " .. s.id) end
		end
		if hooks.view(sim, l).best ~= 0 then table.insert(bad, i .. " still has better") end
	end
	check(#bad == 0, "Put on your best: 40 lives, " .. moved .. " pieces put on, none lost, none worse, none you can't wear", table.concat(bad, "; "))
end
local poor = sim:newLife({ seed = 502, difficulty = "normal" })
poor.age, poor.money = 20, 0
local pstock = hooks.stock(sim, poor)
rep, err = hooks.act(sim, poor, "buy", { id = pstock[1] })
check(rep == nil and poor.money == 0, "no money, no sale: " .. tostring(err))
rep, err = hooks.act(sim, life, "buy", { id = "wr_hollow_lich_crown_nope" })
check(rep == nil, "an unknown piece is refused: " .. tostring(err))
-- a set's tiers
for slot in life.gear do
	if slot ~= "weapon" and W.SLOT_KIND[slot] then
		life.gear[slot] = nil
	end
end
life.wardrobe = {}
local ironbound = W.setById.ironbound
-- the highest tier of a set that's on (activeSets has a row for each)
local function setRow(id)
	local best = nil
	for _, st in sim:activeSets(life) do
		if st.id == id and (best == nil or (st.pieces or 0) > (best.pieces or 0)) then
			best = st
		end
	end
	return best
end
local function wear(id)
	local w = W.find(id)
	local slot = W.KIND_SLOTS[w.slot][1]
	if life.gear[slot] then
		slot = W.KIND_SLOTS[w.slot][2] or slot
	end
	life.gear[slot] = id
end
local str0 = hooks.clash(sim, life, "strength", true).stat
wear(ironbound.pieces[1])
check(setRow("ironbound") == nil, "one piece of a set: no bonus yet")
wear(ironbound.pieces[2])
local two = setRow("ironbound")
check(two ~= nil and two.bonus ~= nil, "two pieces: the first bonus is on (" .. tostring(two and two.bonus and two.bonus.desc) .. ")")
wear(ironbound.pieces[3])
local three = setRow("ironbound")
check(three ~= nil and (three.pieces or 0) >= 3, "three pieces: the next is on (" .. tostring(three and three.bonus and three.bonus.desc) .. ")")
local str3 = hooks.clash(sim, life, "strength", true).stat
check(str3 > str0, string.format("what's worn counts in a Strength check (+%d)", str3 - str0))
-- the archetype's synergy
local synPiece
for _, w in W.list do
	if w.synergy == "berserker" then
		synPiece = w
		break
	end
end
check(synPiece ~= nil, "a piece is cut for the Berserker")
if synPiece then
	for slot in life.gear do
		if slot ~= "weapon" and W.SLOT_KIND[slot] then
			life.gear[slot] = nil
		end
	end
	wear(synPiece.id)
	local syn = hooks.synergies(sim, life)
	check(#syn == 1 and syn[1].synergy, "worn by a Berserker its synergy is on: " .. tostring(syn[1] and syn[1].name))
	local active = false
	for _, st in sim:activeSets(life) do
		if st.synergy then
			active = true
		end
	end
	check(active, "and the engine counts it (activeSets)")
	life.build.arch = "duelist"
	check(#hooks.synergies(sim, life) == 0, "worn by a Duelist it isn't")
	life.build.arch = "berserker"
end
-- caps: the best of everything at once
for slot in life.gear do
	if slot ~= "weapon" and W.SLOT_KIND[slot] then
		life.gear[slot] = nil
	end
end
local bestHeads, bestGuard = {}, {}
for _, w in W.list do
	local def = pack.gear[w.id]
	local k = w.slot
	if (def.wearHeads or 0) > (bestHeads[k] and (pack.gear[bestHeads[k]].wearHeads or 0) or 0) then
		bestHeads[k] = w.id
	end
	if (def.wearGuard or 1) < (bestGuard[k] and (pack.gear[bestGuard[k]].wearGuard or 1) or 1) then
		bestGuard[k] = w.id
	end
end
for _, s in W.SLOTS do
	life.gear[s.id] = bestHeads[s.kind]
end
local heads = hooks.clash(sim, life, "strength", true).heads
check(heads <= W.CAPS.heads, string.format("hit chance from what's worn is capped (%d, cap %d)", heads, W.CAPS.heads))
for _, s in W.SLOTS do
	life.gear[s.id] = bestGuard[s.kind]
end
local guard = hooks.guard(sim, life)
check(guard >= W.CAPS.guard - 1e-9, string.format("less damage taken is capped (x%.2f, floor x%.2f)", guard, W.CAPS.guard))
local tough = sim:toughnessOf(life)
check(tough < 1, string.format("toughness reads it (x%.2f)", tough))
-- max Vitality and MP
for slot in life.gear do
	if slot ~= "weapon" and W.SLOT_KIND[slot] then
		life.gear[slot] = nil
	end
end
local hp0 = sim:maxHealthOf(life)
local mp0 = HW.mana(sim, life).max
local vitPiece, manaPiece
for _, w in W.list do
	local def = pack.gear[w.id]
	if not vitPiece and (def.maxHealth or 0) >= 10 and not W.requires(w) then
		vitPiece = w.id
	end
	if not manaPiece and (def.mana or 0) >= 10 and w.grade <= 3 then
		manaPiece = w.id
	end
end
if vitPiece then
	wear(vitPiece)
	check(sim:maxHealthOf(life) > hp0, string.format("a Vitality piece raises max Vitality (%d -> %d)", hp0, sim:maxHealthOf(life)))
end
if manaPiece then
	wear(manaPiece)
	check(HW.mana(sim, life).max > mp0, string.format("an MP piece raises max MP (%d -> %d)", mp0, HW.mana(sim, life).max))
end
-- a Gate's spoils in the life sim
do
	local l = sim:newLife({ seed = 503, difficulty = "normal" })
	l.age = 22
	local got, boss = 0, 0
	for _ = 1, 400 do
		if hooks.drop(sim, l, { rank = 3, chance = 0.4 }, 3, {}) then
			got += 1
		end
		if hooks.drop(sim, l, { rank = 3 }, 3, {}) then
			boss += 1
		end
	end
	check(got > 15 and got < 75, string.format("a Gate's spoils in the life sim drop a wearable about %d%% of the time (%d of 400)", W.ODDS.gate * 100, got))
	check(boss > 70 and boss < 130, string.format("a boss room's about %d%% (%d of 400)", W.ODDS.boss * 100, boss))
	check(#l.wardrobe <= W.WARDROBE_MAX, "the wardrobe holds no more than " .. W.WARDROBE_MAX .. " (a full one sells to a broker)")
end
-- the view
local v = sim:view(life)
check(v.wearables ~= nil and #v.wearables.slots == 18 and v.wearables.odds ~= nil and #v.wearables.shop > 0, "the gear page's view: 18 slots, the odds, the Jeweller")
local leaked = 0
for _, g in v.gear or {} do
	if type(g) == "table" and W.isWearable(g.id) then
		leaked += 1
	end
end
check(leaked == 0, "the HUD's gear list leaves wearables out (they have their own page)")

-- ── 5. saves ──────────────────────────────────────────────────────────────
print("\n5. saves")
do
	local old = sim:newLife({ seed = 601, difficulty = "normal" })
	old.wardrobe, old.build = nil, nil
	local ok, e = pcall(function()
		sim:view(old)
		sim:ageUp(old)
		hooks.view(sim, old)
		hooks.liveOf(sim, old)
	end)
	check(ok, "a life from before wearables loads, views and ages up", e)
	life.wardrobe = { "wr_copper_head", "wr_recruit_s_wristband" }
	local json = serde.encode("json", life)
	local back = serde.decode("json", json)
	check(back.wardrobe[2] == "wr_recruit_s_wristband" and back.build.arch == "berserker" and back.gear.waist == life.gear.waist, "a life with a wardrobe and a build survives JSON")
	local okV = pcall(function()
		sim:view(back)
	end)
	check(okV, "and views after loading")
end

-- ── 6. the Auction House ──────────────────────────────────────────────────
print("\n6. Auction House")
do
	local items = Items.bind(Weapons, Forge, pack.gear)
	local id = "wr_frostbound_mantle"
	local item, why = items.fromRequest({ kind = "accessory", gear = id })
	check(item ~= nil and item.k == "a" and item.g == id, "a request to sell a wearable is an accessory item", why)
	local nope = items.fromRequest({ kind = "accessory", gear = "w_nothing_1" })
	check(nope == nil, "a weapon id isn't a wearable")
	check(items.valid(item) and not items.valid({ k = "a", g = "wr_made_up" }), "valid: a real wearable, not a made-up one")
	local code = items.code(item)
	local back = items.fromCode(code, 1)
	check(code == "a:" .. id and back and back.k == "a" and back.g == id, "its code round-trips: " .. code)
	local f = items.facts(item)
	check(f.kind == "accessory" and f.grade == W.find(id).grade, "its facts: kind accessory, grade " .. tostring(f.grade))
	check(items.worth(item) == W.worth(id) and items.unitWorth(item) == W.worth(id), "its worth is the wearable's (" .. items.worth(item) .. ")")
	check(items.name(item) == W.find(id).name, "its name: " .. items.name(item))
	local key = items.saleKey(item, 100)
	check(key == "a:" .. id, "recent sales are kept under it")
	local view = items.view(item)
	check(view.kind == "accessory" and view.name and view.effect and view.grade, "a card shows it: " .. tostring(view.effect))
	check(items.matches(f, { kind = "accessory" }) and not items.matches(f, { kind = "weapon" }) and not items.matches(f, { stars = 2 }), "a search finds it by kind, and a weapon's filters leave it out")
	local cut = items.facts({ k = "a", g = "wr_redfang_choker" })
	check(cut.class == W.find("wr_redfang_choker").class and items.matches(cut, { class = cut.class }) and not items.matches(cut, { class = if cut.class == "mage" then "healer" else "mage" }), "a class's search finds pieces cut for it")
	-- the life's side
	local seller = sim:newLife({ seed = 701, difficulty = "normal" })
	seller.age = 30
	seller.wardrobe = { id }
	check(items.has(seller, item), "the seller has it (the wardrobe)")
	check(items.take(seller, item) and #seller.wardrobe == 0, "listing takes it out")
	local buyer = sim:newLife({ seed = 702, difficulty = "normal" })
	buyer.age = 30
	check(items.canGive(buyer, item) and items.give(buyer, item) and buyer.wardrobe[1] == id, "the buyer gets it in the wardrobe")
	buyer.gear = buyer.gear or {}
	buyer.wardrobe = {}
	buyer.gear.back = id
	check(items.has(buyer, item) and items.take(buyer, item) and buyer.gear.back == nil, "a worn piece can be listed too (it comes off)")
	buyer.wardrobe = table.create(W.WARDROBE_MAX, "wr_copper_head")
	check(not items.canGive(buyer, item), "a full wardrobe can't take one (it waits in the locker)")
end

-- ── 7. the walked city ────────────────────────────────────────────────────
print("\n7. the walked city")
do
	for slot in life.gear do
		if slot ~= "weapon" and W.SLOT_KIND[slot] then
			life.gear[slot] = nil
		end
	end
	for _, s in W.SLOTS do
		life.gear[s.id] = bestHeads[s.kind] or bestGuard[s.kind]
	end
	local L = hooks.liveOf(sim, life)
	local overCap = {}
	for k, cap in W.LIVE_CAP do
		if (L[k] or 0) > cap + 1e-9 then
			table.insert(overCap, k)
		end
	end
	for el, x in L.resist do
		if x > W.CAPS.resist + 1e-9 then
			table.insert(overCap, "resist " .. el)
		end
	end
	check(#overCap == 0 and L.archetype == "berserker", "what the city reads is capped, and carries the archetype", table.concat(overCap, ", "))
	local vids, attr = hooks.visuals(sim, life)
	local okIds = true
	for _, aid in vids do
		if not Accessories.find(aid) then
			okIds = false
		end
	end
	check(okIds and #vids > 0 and string.find(attr, "=wr_", 1, true) ~= nil, string.format("the rig draws %d accessories for it; the attribute reads %s...", #vids, string.sub(attr, 1, 48)))
	local frost = W.elementOfMonster({ id = "ice_bear", family = "beast" })
	local none = W.elementOfMonster({ id = "goblin", family = "goblin" })
	check(frost == "frost" and none == nil, "a monster's element for a worn resist (ice bear: frost; goblin: none)")
end

print(if fails == 0 then "\nwearables_check: all held" else string.format("\nwearables_check: %d FAILED", fails))
if fails > 0 then
	process.exit(1)
end
