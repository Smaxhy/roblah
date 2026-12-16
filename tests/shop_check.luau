--[[
	SHOP, BAG AND MONEY CHECK (BitLeveling): the things a player buys and keeps.

	  - the bag: the stash holds 40 to start, a bigger bag holds more (and costs money), what
	    you replace still goes in the stash past the old 30, and the Auction House's own room
	    check agrees
	  - a card waiting in the life doesn't close the shop or stop a purchase (the walked city
	    keeps one waiting most of the time)
	  - weapons for every class at every grade and rarity: the workshop's own (E..C, ★ and ★★)
	    always, the rest on a shelf a year at a time; a shelf weapon can be bought, one not on
	    the shelf can't, and next year's shelf is another
	  - the expensive end: armour, charms and rides at every rank, homes in billions
	  - homes: bought from the shop, the old one sold for half, their storage in the bag

	Run: lune run tests/shop_check
]]

local process = require("@lune/process")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local Bag = Loader.require(root.Engine.Bag)
local Money = Loader.require(root.Engine.Money)
local Weapons = Loader.require(root.Hunter.Weapons)
local sim = Engine.new(pack)

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil then "  (" .. tostring(detail) .. ")" else ""))
	if not ok then
		failures += 1
	end
end

-- a licensed Hunter with money and nothing waiting
local function hunter(seed: number): any
	local life = sim:newLife({ seed = seed, difficulty = "normal" })
	life.age = 24
	life.form = "hunter_c"
	life.flags.awakened = true
	life.flags.licensed = true
	life.pending = nil
	life.queue = {}
	life.money = 100
	return life
end

-- ── the bag ──
print("THE BAG")
do
	local life = hunter(11)
	check(Bag.cap(life) == 40 and Bag.wearCap(life) == 60, "a new life's stash holds 40 and its wardrobe 60", Bag.cap(life))
	local view = sim:view(life)
	check(view.bag and view.bag.cap == 40 and view.bag.nextCost == Bag.COST[1], "the life's view carries the bag: its room and the next one's price")
	life.money = 0
	local none, why = sim:upgradeBag(life)
	check(none == nil and type(why) == "string" and string.find(why, "Needs", 1, true) ~= nil, "no money, no bigger bag", why)
	life.money = 100
	local rep = sim:upgradeBag(life)
	check(rep ~= nil and Bag.cap(life) == 50 and life.money == 100 - Bag.COST[1] and Bag.wearCap(life) == 70, "a bigger bag: 10 more room for its price", Bag.cap(life))
	life.money = 1e9
	for _ = 1, 10 do
		sim:upgradeBag(life)
	end
	check(Bag.level(life) == #Bag.COST and Bag.cap(life) == Bag.BASE + Bag.STEP * #Bag.COST and Bag.nextCost(life) == nil, "the bag stops growing at the top", Bag.cap(life))
	local top, whyTop = sim:upgradeBag(life)
	check(top == nil and type(whyTop) == "string", "and says so")
	-- what you replace still goes in the stash past the old 30
	life.bagLv = 0
	life.stash = {}
	local plain = {}
	for _, id in pack.gear.order do
		local g = pack.gear[id]
		if g.slot == "weapon" and not string.find(id, "+", 1, true) then
			table.insert(plain, id)
		end
		if #plain >= 42 then
			break
		end
	end
	for i = 1, 35 do
		table.insert(life.stash, plain[i])
	end
	life.gear = { weapon = plain[36] }
	local extra = {}
	sim:giveGear(life, plain[37], extra)
	-- (the owner's Studio rule: a new weapon is STORED, and the one in hand stays until you pick
	-- Equip in the Inventory; chosen there, it swaps and the old one goes to the stash)
	check(#life.stash == 36 and table.find(life.stash, plain[37]) ~= nil and life.gear.weapon == plain[36], "a stash of 35 still takes a new weapon, and the one in hand stays (the old cap was 30)", #life.stash)
	sim:giveGear(life, plain[38], extra, true)
	check(life.gear.weapon == plain[38] and #life.stash == 37 and table.find(life.stash, plain[36]) ~= nil, "a weapon chosen to be equipped swaps in, and what it replaces goes in the stash", #life.stash)
	table.remove(life.stash, table.find(life.stash, plain[36]) or #life.stash)
	life.gear.weapon = plain[36]
	-- the Auction House's own room check agrees (server/AuctionHouse/Items)
	local serverRoot = Loader.preload(Loader.node("src/server", "Server", nil))
	local Items = Loader.require(serverRoot.AuctionHouse.Items)
	local Forge = Loader.require(root.Hunter.Forge)
	local items = Items.bind(Weapons, Forge, pack.gear, Bag)
	while #life.stash < 40 do
		table.insert(life.stash, plain[#life.stash + 1] or plain[1])
	end
	local okFull = items.canGive(life, { k = "w", g = plain[42] })
	life.bagLv = 1
	local okRoom = items.canGive(life, { k = "w", g = plain[42] })
	check(okFull == false and okRoom == true, "the Auction House sees a full stash at 40, and room again with a bigger bag")
	life.bagLv = 0
	-- a home's storage adds room
	life.home = { id = "x", since = 20, room = 20 }
	check(Bag.cap(life) == 60 and Bag.view(life).home == 20, "a home's storage adds to the stash's room")
	life.home = nil
end

-- ── a card waiting doesn't close the shop ──
print("THE SHOP WITH A CARD WAITING")
do
	local life = hunter(12)
	life.money = 1000
	-- (a real card, one this life can answer: Sim:view lets an unanswerable one pass)
	local waiting = nil
	for id, ev in sim.eventsById do
		if ev.choices and #ev.choices > 0 and sim:hasOpenChoice(life, ev) then
			waiting = id
			break
		end
	end
	life.pending = waiting
	local view = sim:view(life)
	local open, firstOpen = 0, nil
	for _, it in view.shop or {} do
		if it.enabled then
			open += 1
			firstOpen = firstOpen or it
		end
	end
	check(open > 0, "with a card waiting, the shop still sells", open)
	if firstOpen then
		local rep, why = sim:buyGear(life, firstOpen.id)
		check(rep ~= nil and waiting ~= nil and life.pending == waiting, "a purchase goes through, and the card still waits", tostring(why) .. " " .. firstOpen.id)
	end
	life.run = { kind = "test" }
	local rep2 = sim:buyGear(life, "gw_jacket")
	check(rep2 == nil, "in a run's minigame the shop waits")
	life.run = nil
end

-- ── weapons for every class, grade and rarity ──
print("WEAPONS FOR EVERY CLASS AND RARITY")
do
	local Forge = Loader.require(root.Hunter.Forge)
	local life = hunter(13)
	life.money = 1e9
	local view = sim:view(life)
	local seen, rarities, shelfOne, offShelf = {}, {}, nil, nil
	for _, it in view.shop or {} do
		if it.slot == "weapon" then
			seen[tostring(it.class) .. ":" .. tostring(it.rank)] = true
			rarities[it.rarity] = true
			if it.shelf and not shelfOne and it.rank and it.rank >= 4 then
				shelfOne = it
			end
		end
	end
	local missing = {}
	for _, c in { "fighter", "assassin", "ranger", "mage", "tanker", "healer" } do
		for g = 1, 6 do
			if not seen[c .. ":" .. g] then
				table.insert(missing, c .. " " .. g)
			end
		end
	end
	check(#missing == 0, "the shop has a weapon for every class at every grade, E to S", table.concat(missing, ", "))
	local rmiss = {}
	for _, r in { "common", "rare", "epic", "legendary", "unreal" } do
		if not rarities[r] then
			table.insert(rmiss, r)
		end
	end
	check(#rmiss == 0, "and at every rarity: ★, ★★, ★★★, Shiny and Shiny ★★★", table.concat(rmiss, ", "))
	-- a shelf weapon can be bought; one of the same kind not on the shelf can't
	if shelfOne then
		local def = pack.gear[shelfOne.id]
		check(shelfOne.price == sim:priceFor(life, def.shelfPrice) and def.shelfPrice > Forge.plainWorth(def.weapon.base, def.weapon.stars, def.weapon.shiny), "a shelf weapon costs its worth and a markup", shelfOne.price)
		local m0 = life.money
		local rep, why = sim:buyGear(life, shelfOne.id)
		check(rep ~= nil and (life.gear.weapon == shelfOne.id or table.find(life.stash or {}, shelfOne.id) ~= nil) and life.money == m0 - shelfOne.price, "buying a B-grade-or-better shelf weapon works", why)
		for _, id in pack.gear.order do
			local d = pack.gear[id]
			if d.shelf == def.shelf and d.weapon.base ~= def.weapon.base then
				offShelf = id
				break
			end
		end
	end
	if offShelf then
		local rep2 = sim:buyGear(life, offShelf)
		check(rep2 == nil, "one of the same class, grade and tier that isn't on the shelf this year can't be bought")
	end
	-- next year: another shelf
	local before = Forge.shelfFor(life)
	local copy = {}
	for k, v in before do
		copy[k] = v
	end
	life.age += 1
	local after = Forge.shelfFor(life)
	local changed = 0
	for k, v in after do
		if copy[k] ~= v then
			changed += 1
		end
	end
	check(changed > 0, "next year the shelf has other weapons", changed)
	-- named weapons and the Journal's uniques never come round
	local leak = nil
	for _, id in pack.gear.order do
		local d = pack.gear[id]
		local w = d.weapon and Weapons.byId[d.weapon.base]
		if d.shelf and w and w.unique then
			leak = id
		end
	end
	check(leak == nil, "the Journal's uniques are never on the shelf", leak)
	-- an enchanted weapon is never on it either
	local ench = pack.gear["w_frostbite_saber_2+ruin1"]
	check(ench ~= nil and ench.shelf == nil and ench.unique == true, "an enchanted weapon is never on the shelf")
end

-- ── the expensive end ──
print("THE EXPENSIVE END")
do
	local function slotRange(slot: string): (number, number, number)
		local lo, hi, n = math.huge, 0, 0
		for _, id in pack.gear.order do
			local d = pack.gear[id]
			if d.slot == slot and not d.unique then
				n += 1
				lo = math.min(lo, d.price or 0)
				hi = math.max(hi, d.price or 0)
			end
		end
		return n, lo, hi
	end
	local na, _, ha = slotRange("armor")
	check(na >= 10 and ha >= 5000, "armour for every rank, up to billions", string.format("%d pieces, top %d", na, ha))
	local nc, _, hc = slotRange("charm")
	check(nc >= 100 and hc >= 5000, "charms up to billions", hc)
	local nr, lr, hr = slotRange("ride")
	check(nr >= 6 and lr <= 5 and hr >= 10000 and table.find(pack.gear.slots, "ride") ~= nil, "rides from a bicycle to a helicopter, a gear slot of their own", string.format("%d rides %d..%d", nr, lr, hr))
	local fastest = 0
	for _, id in pack.gear.order do
		local d = pack.gear[id]
		if d.slot == "ride" then
			check(type(d.citySpeed) == "number" and d.citySpeed > 1 and d.citySpeed < 2, d.name .. " is faster round the city", d.citySpeed)
			fastest = math.max(fastest, d.citySpeed or 0)
		end
	end
	local life = hunter(14)
	life.money = 50
	check(sim:buyGear(life, "gw_ride_scooter") ~= nil and life.gear.ride == "gw_ride_scooter", "a scooter, bought, is the ride you have")
end

-- ── homes ──
print("HOMES")
do
	local Market = Loader.require(root.Engine.Market)
	local life = hunter(15)
	life.money = 100
	local view = sim:view(life)
	check(type(view.homes) == "table" and #view.homes == 6 and view.homes[1].enabled and not view.homes[6].enabled, "the shop sells six homes; the first is in reach, the last isn't", view.homes and #view.homes)
	local top = pack.homes[pack.homes.order[#pack.homes.order]]
	check(top.price >= 10000 and Money.say(top.price) == "50 billion won", "the top home costs billions, and says so", Money.say(top.price))
	-- (prices are the life's own: Sim:priceFor, a career or a district can take some off)
	local p1, p2 = sim:priceFor(life, 40), sim:priceFor(life, 180)
	local rep, why = sim:buyHome(life, "home_rooftop")
	check(rep ~= nil and life.home and life.home.id == "home_rooftop" and life.money == 100 - p1 and Bag.cap(life) == 50, "a rooftop room: paid for, moved in, and 10 more room in the stash", why)
	life.money = 200
	local rep2, why2 = sim:buyHome(life, "home_officetel")
	check(rep2 ~= nil and life.home.id == "home_officetel" and life.money == 200 + 20 - p2 and Bag.cap(life) == 60, "moving up: the old place sold for half toward the new one", why2)
	local again = sim:buyHome(life, "home_officetel")
	check(again == nil, "you can't buy the home you live in")
	local m1 = life.money
	local sold = sim:sellHome(life)
	check(sold ~= nil and life.home == nil and life.money == m1 + 90 and Bag.cap(life) == 40, "selling it back: half its price, and the room goes with it")
	check(Market.homesView(sim, life)[1].owned == false, "the shop shows nothing owned after selling")
	-- a home's upkeep is paid a year
	sim:buyHome(life, "home_rooftop")
	local m0 = life.money
	Market.homeYear(sim, life, sim.newReport())
	check(life.money == m0 - pack.homes.home_rooftop.upkeep, "a home costs its upkeep a year")
end

-- ── money in words ──
print("MONEY IN WORDS")
do
	check(Money.say(12) == "12 million won" and Money.say(999) == "999 million won" and Money.say(1000) == "1 billion won" and Money.say(1250) == "1.25 billion won", "past a thousand million it's billions", Money.say(1250))
	local life = hunter(16)
	life.money = 1
	local _, why = sim:buyGear(life, "gw_captain_harness")
	check(type(why) == "string", "a refusal says why", why)
	life.form = "hunter_s"
	local _, why2 = sim:buyGear(life, "gw_captain_harness")
	check(why2 == "Needs " .. Money.say(sim:priceFor(life, 9000)) and string.find(why2, "billion won", 1, true) ~= nil, "an expensive refusal says billions", why2)
end

-- no amount is put in words by hand any more: every "%d million won" goes through Engine/Money
do
	local fs = require("@lune/fs")
	local bad = {}
	local function scan(dir: string)
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				scan(path)
			elseif string.sub(name, -5) == ".luau" then
				local n = 0
				for line in string.gmatch(fs.readFile(path), "[^\n]+") do
					n += 1
					local code = string.match(line, "^(.-)%-%-") or line
					if string.find(code, "%%d million won", 1, false) or string.find(code, "%%d %%s\", [^,]+, [%w%.]*meta%.currency") then
						table.insert(bad, path .. ":" .. n)
					end
				end
			end
		end
	end
	scan("src")
	check(#bad == 0, "no money is said by hand (\"%d million won\"): Engine/Money says it everywhere", table.concat(bad, ", "))
end

print(if failures == 0 then "\nshop_check: all held" else string.format("\nshop_check: %d FAILED", failures))
if failures > 0 then
	process.exit(1)
end
