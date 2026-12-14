--[[
	SHOP, BAG AND MONEY CHECK (BitLeveling): the things a player buys and keeps.

	  - the bag: the stash holds 40 to start, a bigger bag holds more (and costs money), what
	    you replace still goes in the stash past the old 30, and the Auction House's own room
	    check agrees
	  - a card waiting in the life doesn't close the shop or stop a purchase (the walked city
	    keeps one waiting most of the time)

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
	check(#life.stash == 36 and table.find(life.stash, plain[36]) ~= nil, "a stash of 35 still takes what you replace (the old cap was 30)", #life.stash)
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

print(if failures == 0 then "\nshop_check: all held" else string.format("\nshop_check: %d FAILED", failures))
if failures > 0 then
	process.exit(1)
end
