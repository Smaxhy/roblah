--[[
	THE CITY'S PEOPLE AT THE AUCTION HOUSE (server/AuctionHouse/City, Games/BitLeveling/MarketFolk):
		lune run tests/city_market_check
	On a quiet server the house was an empty page. Now the people of the city sell there: this is
	their half, with the real pack, real lives and the real house (its stores shut, or a spy).
	  1. THE SHELF: for every rank and class it is full of all three kinds of thing, near what they can
	     use, fixed prices and auctions; every seller has a name, a face, a job and one short reason
	  2. A DAY: it is never empty, and it changes
	  3. BUYING: the money goes and the thing comes in one step, once; no room means the locker
	  4. THE LEDGER IS LEFT ALONE: it all works with the stores shut, and asks them for nothing when open
	  5. NO MONEY MACHINE: over every weapon (stars, shine), wearable and material in the game, nobody
	     in the city takes less than any shop pays, nor pays more than one costs; forging what you bought
	     and selling it back loses too
	  6. BIDDING: a rival answers, the money is back at once, they give up, you win; never under the
	     least the city takes; an unlucky save can't hurt it
	  7. HAGGLING: once a listing; yes, the middle, or no, in their own words; friends sell cheaper
	  8. A FUZZ: hundreds of random days of buying, bidding and haggling: every won and every item is
	     accounted for
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

local NOW = 1800000000
local seed = 77
local function rnd(): number
	seed = (seed * 48271) % 2147483647
	return seed / 2147483647
end
local function rint(a: number, b: number): number
	return a + math.floor(rnd() * (b - a + 1) * 0.999999)
end

Loader.globals = {
	Instance = roblox.Instance, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame,
	Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	NumberRange = roblox.NumberRange, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(...)
		return { ... }
	end },
	task = { spawn = function(f, ...)
		f(...)
	end, wait = function()
		return 0
	end, defer = function() end, delay = function() end },
	warn = function(...)
		print("  warn", ...)
	end,
	game = { GetService = function()
		return {}
	end, JobId = "test" },
	Random = { new = function()
		return { NextNumber = function()
			return rnd()
		end, NextInteger = function(_, a, b)
			return rint(a, b)
		end }
	end },
}
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
process.env.LIFESIM_PACK = "BitLeveling"
local Config = Loader.require(shared.Config)
Config.pack = "BitLeveling"
local Engine = Loader.require(shared.Engine)
local pack = Loader.pack(shared)
local sim = Engine.Sim.new(pack)
local Weapons = Loader.require(shared.Hunter.Weapons)
local Forge = Loader.require(shared.Hunter.Forge)
local Wearables = Loader.require(shared.Hunter.Wearables)
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local AuctionHouse = Loader.require(server.AuctionHouse)
local City = AuctionHouse.City
local Folk = pack.marketFolk

-- ── a house, a player, a life ───────────────────────────────────────────────
local clockNow = 0
local asked = {} -- (what a store was asked for)
local function spyStore(): any
	local st = { mode = "worldwide", services = { index = true } }
	return setmetatable(st, { __index = function(_, name)
		return function()
			table.insert(asked, name)
			if name == "budget" then
				return 100
			elseif name == "indexScan" then
				return {}, true
			elseif name == "salesScan" or name == "scheduleDue" then
				return {}
			end
			return true, nil
		end
	end })
end
local uids = 100
local function world(rank: number, class: string?, opts: any?): any
	opts = opts or {}
	uids += 1
	local life = sim:newLife({ seed = opts.seed or (900 + uids), difficulty = "normal" })
	life.age = 24
	life.form = if rank > 0 then ({ "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" })[rank] else "human"
	if class then
		life.flags["class_" .. class] = true
	end
	life.pending, life.queue = nil, {}
	life.money = opts.money or 100000
	life.stash, life.gear, life.wardrobe = {}, {}, {}
	local player = { UserId = uids, Name = "p" .. uids, DisplayName = "P" .. uids }
	local session = { profile = { Data = { life = life } }, player = player }
	local pushes = {}
	local S = {
		Content = pack, sim = sim, Engine = Engine, Config = Config, handlers = {}, sessions = { [player] = session },
		pushTo = function(_p, payload)
			table.insert(pushes, payload)
		end,
		lifeResponse = function()
			return {}
		end,
	}
	local ah = AuctionHouse.new(S, { store = opts.store, now = function()
		return NOW
	end, clock = function()
		return clockNow
	end, citySeed = opts.citySeed or uids })
	local w = { life = life, player = player, session = session, data = session.profile.Data, ah = ah, pushes = pushes, S = S }
	function w.pass(sec: number)
		NOW += sec
		clockNow += sec
	end
	function w.open(q: any?): any
		w.pass(1)
		return ah.open(player, session, q or {}).market
	end
	function w.all(q: any?): { any }
		local out, seen = {}, {}
		local page = 1
		while true do
			local ask = table.clone(q or {})
			ask.page = page
			-- (one look: every page at the same moment)
			local m = if page == 1 then w.open(ask) else ah.search(player, session, ask).market
			for _, r in m.browse.rows do
				if not seen[r.id] then
					seen[r.id] = true
					table.insert(out, r)
				end
			end
			if page >= m.browse.pages then
				break
			end
			page += 1
		end
		return out
	end
	function w.call(what: string, payload: any): any
		w.pass(3)
		return (ah :: any)[what](player, session, payload)
	end
	return w
end
local items = world(1, "fighter").ah.items
local city = world(1, "fighter").ah.city

-- ── 1. the shelf ────────────────────────────────────────────────────────────
print("the shelf, for every rank and class")
do
	local fewest, worst = math.huge, ""
	local bad = {}
	local near, geared, dreams, auctions, fixed, sellers = 0, 0, 0, 0, 0, {}
	local quest = 0
	for rank = 0, 6 do
		for _, class in Weapons.CLASSES do
			if rank == 0 and class ~= "fighter" then
				continue
			end
			local w = world(rank, if rank > 0 then class else nil)
			local rows = w.all()
			if #rows < fewest then
				fewest, worst = #rows, rank .. class
			end
			local kinds = { weapon = 0, accessory = 0, mats = 0 }
			local who = {}
			local mine = 0
			for _, r in rows do
				kinds[if r.kind == "weapon" or r.kind == "accessory" then r.kind else "mats"] += 1
				if r.mode == "auction" then auctions += 1 else fixed += 1 end
				local p = r.who
				if not r.city or type(p) ~= "table" or type(p.name) ~= "string" or #p.name < 3 or type(p.job) ~= "string" or #p.job > 44 or type(p.line) ~= "string" or #p.line < 6 or #p.line > 92 or type(p.look) ~= "table" or type(p.look.person) ~= "string" then
					table.insert(bad, rank .. class .. " " .. r.name .. ": " .. serde.encode("json", p or {}))
				else
					sellers[p.name] = true
					if who[p.name] then
						table.insert(bad, string.format("%d %s: %s (%s) sells %s and %s", rank, class, p.name, p.job, who[p.name], r.name))
					end
					who[p.name] = r.name
				end
				if r.kind ~= "crystals" then
					geared += 1
					local g = table.find(Weapons.GRADES, r.grade) or 1
					if math.abs(g - math.max(1, rank)) <= 1 then
						near += 1
					end
					if g > math.max(1, rank) + 1 then
						dreams += 1
					end
				end
				if r.kind == "weapon" then
					local base = Weapons.parse(r.gear)
					if Weapons.byId[base].unique then
						quest += 1
					end
					if r.class == class then
						mine += 1
					end
				elseif r.kind == "accessory" and Wearables.byId[r.gear].source == "quest" then
					quest += 1
				end
			end
			if kinds.weapon < 6 or kinds.accessory < 4 or kinds.mats < 3 or (rank > 0 and mine < 5) then
				table.insert(bad, string.format("%d %s: %d weapons (%d for them), %d wearables, %d materials", rank, class, kinds.weapon, mine, kinds.accessory, kinds.mats))
			end
		end
	end
	check(fewest >= 20, "every shelf has at least 20 things on it (fewest " .. fewest .. ")", worst)
	do
		-- the first look puts one thing first: something they can pay for that's better than what they have
		local good, soon = 0, 0
		for rank = 1, 6 do
			local w = world(rank, "ranger", { money = 1e7 })
			local m = w.open()
			local p = m.browse.pick
			good += if p and p.who and p.fit and (p.fit.up or 0) > 0 and not p.fit.no then 1 else 0
			soon += if m.browse.ending and m.browse.ending[1] and m.browse.ending[1].left <= City.CONFIG.soon + 5 then 1 else 0
			local f = w.open({ kind = "weapon" })
			good += if f.browse.pick == nil then 0 else -9
		end
		check(good == 6, "the first look puts one thing first that is better than what they have, and they can pay for", good)
		check(soon == 6, "and names the auctions that end first", soon)
	end
	check(#bad == 0, "each has a mix of all three kinds, and every seller a name, a face, a job and one short reason", bad[1])
	check(near / geared > 0.75, string.format("three in four are near what they can use (%.0f%%)", near / geared * 100))
	check(dreams > 20, "and a few dreams above it", dreams)
	check(auctions > fixed * 0.2 and fixed > auctions, string.format("some auctions, more fixed prices (%d, %d)", auctions, fixed))
	check(quest == 0, "nothing that is only earned: no quest's piece, no one-of-a-kind", quest)
	local n = 0
	for _ in sellers do
		n += 1
	end
	check(n >= 30, "many different people (" .. n .. ")")
end
do
	-- the people: no two share a name, nobody shares one with the pack's own people
	local seen, twice = {}, nil
	for _, p in pack.roster do
		seen[p.first .. " " .. p.last] = true
	end
	for _, g in pack.hunterWorld.guilds.byId do
		for _, m in pack.hunterWorld.guilds.people.members(g) do
			seen[m.name] = true
		end
	end
	for _, p in Folk.FOLK do
		local name = p.first .. " " .. p.last
		if seen[name] then
			twice = name
		end
		seen[name] = true
		if not Folk.TEMPERS[p.temper] then
			twice = p.id .. " has no temper"
		end
	end
	check(twice == nil, #Folk.FOLK .. " people of the city, none of them somebody else", twice)
end

-- ── 2. a day ────────────────────────────────────────────────────────────────
print("a day at the house")
do
	local w = world(3, "mage")
	local first = {}
	for _, r in w.all() do
		first[r.id] = true
	end
	local fewest, soonest = math.huge, 0
	for step = 1, 200 do
		w.pass(rint(60, 900))
		local rows = w.all()
		fewest = math.min(fewest, #rows)
		local soon = math.huge
		for _, r in rows do
			if r.mode == "auction" then
				soon = math.min(soon, r.left)
			end
		end
		soonest = math.max(soonest, soon)
		if step == 14 then
			local still = 0
			for _, r in rows do
				still += if first[r.id] then 1 else 0
			end
			check(still < #rows * 0.8, "two hours on, much of it is new", still .. " of " .. #rows .. " are the same")
		end
	end
	check(fewest >= 20, "over 200 visits it is never under 20 (" .. fewest .. ")")
	check(soonest <= City.CONFIG.soon + 5, string.format("an auction is always about to end (%d s at most)", soonest))
	w.pass(86400 * 30)
	check(#w.all() >= 20, "a month away: full again")
	-- a new rank, a new shelf
	w.life.form = "hunter_a"
	local top = 0
	for _, r in w.all() do
		if r.grade == "A" or r.grade == "S" or r.grade == "B" then
			top += 1
		end
	end
	check(top >= 12, "ranked up: it follows (" .. top .. " of B to S)")
end

-- ── 3. buying ───────────────────────────────────────────────────────────────
print("buying from them")
do
	local w = world(2, "fighter", { money = 100000 })
	local row = nil
	for _, r in w.all() do
		if r.mode == "fixed" and r.kind == "weapon" then
			row = r
			break
		end
	end
	local before = w.life.money
	local wrong = w.call("buy", { id = row.id, price = row.price - 1 })
	check(not wrong.ok and w.life.money == before, "a price that isn't the one on it: refused", wrong.error)
	local res = w.call("buy", { id = row.id, price = row.price })
	check(res.ok and w.life.money == before - row.price, "you pay what it says", res.error)
	check(w.life.gear.weapon == row.gear, "and it's in your hand")
	local again = w.call("buy", { id = row.id, price = row.price })
	check(not again.ok and w.life.money == before - row.price, "only once", again.error)
	local found = false
	for _, r in w.all() do
		found = found or r.id == row.id
	end
	check(not found, "it's off the shelf")
	check(string.find(res.market.history[1].text, "You bought", 1, true) ~= nil, "it's in your history: " .. res.market.history[1].text)
	-- no room
	for i = 1, 400 do
		table.insert(w.life.stash, "w_shortsword_1")
	end
	local r2 = nil
	for _, r in w.all() do
		if r.mode == "fixed" and r.kind == "weapon" then
			r2 = r
		end
	end
	local res2 = w.call("buy", { id = r2.id, price = r2.price })
	check(res2.ok and #w.data.auction.locker == 1 and w.data.auction.locker[1].item.g == r2.gear, "no room: it waits in the locker, nothing is lost", res2.error)
	-- poor
	w.life.money = 0
	local poor = w.call("buy", { id = w.all()[1].id })
	check(not poor.ok, "no money: refused", poor.error)
	w.life.alive = false
	local rows = w.all()
	local dead = w.call("buy", { id = rows[1].id })
	check(not dead.ok and #rows >= 20, "a life that's over can look, not buy", dead.error)
	local junk = w.call("buy", { id = "N999999" })
	check(not junk.ok, "a listing that isn't there: refused", junk.error)
end

-- ── 4. the players' ledger is left alone ────────────────────────────────────
print("the players' ledger is left alone")
do
	local w = world(3, "ranger", { store = spyStore() })
	w.data.auction = nil
	w.open()
	for _ = 1, 6 do
		w.ah.step()
		w.pass(200)
	end
	asked = {}
	-- (inside the browse cache's half minute, so only what a deal itself asks shows)
	local m = w.ah.search(w.player, w.session, {}).market
	asked = {}
	local bought, bidOn, talked = 0, 0, 0
	for _, r in m.browse.rows do
		clockNow += 0.5
		if r.mode == "fixed" and talked == 0 then
			talked += if w.ah.haggle(w.player, w.session, { id = r.id, amount = math.max(1, r.price - 1) }).ok then 1 else 0
		elseif r.mode == "fixed" then
			bought += if w.ah.buy(w.player, w.session, { id = r.id, price = r.price }).ok then 1 else 0
		else
			bidOn += if w.ah.bid(w.player, w.session, { id = r.id, amount = r.minBid }).ok then 1 else 0
		end
	end
	check(bought >= 5 and bidOn >= 1 and talked == 1, string.format("bought %d, bid on %d, haggled once", bought, bidOn), bought .. " " .. bidOn .. " " .. talked)
	check(#asked == 0, "and the stores were asked for nothing", table.concat(asked, " "))
	local shut = world(3, "ranger")
	local res = shut.open()
	check(res.closed == true and #res.browse.rows >= 20, "with the stores shut the city's people are still there")
	local filt = shut.open({ from = "players" })
	check(#filt.browse.rows == 0 and filt.browse.counts.city >= 20, "the filter PLAYERS shows none of them")
	check(#shut.open({ from = "city", kind = "accessory" }).browse.rows >= 4, "and CITY with a kind works like any filter")
	local kept = {}
	for _, r in shut.all({ kind = "weapon", grade = 3 }) do
		table.insert(kept, r.grade)
	end
	check(#kept > 0 and table.concat(kept, "") == string.rep("C", #kept), "grade filters are the same ones")
end

-- ── 5. no money machine ─────────────────────────────────────────────────────
print("no money machine, over the whole price table")
do
	local n, worst, worstName = 0, math.huge, ""
	local bad = {}
	local quick = world(1, "fighter").ah.quickPrice
	local function one(item: any)
		n += 1
		local floor, ceil, shop, worth = city.floor(item), city.ceil(item), city.source(item), items.worth(item)
		local _, paid = Forge.marketCut(ceil)
		-- what every outlet in the game gives for one
		local outlets = { { "SELL NOW", quick(item) }, { "the city's buyers", if ceil > 0 then paid else 0 } }
		if item.k == "w" then
			table.insert(outlets, { "the workshop", Forge.sellValue(item.g) })
		elseif item.k == "a" then
			table.insert(outlets, { "the Jeweller", Wearables.sellValue(item.g) })
		end
		for _, o in outlets do
			local cheapest = math.min(floor, shop or math.huge)
			if o[2] > floor or (worth > 1 and o[2] >= floor) then
				table.insert(bad, string.format("%s: bought in the city for %d, %s gives %d", items.name(item), floor, o[1], o[2]))
			end
			if o[1] == "the city's buyers" and o[2] >= cheapest and ceil > 0 then
				table.insert(bad, string.format("%s: costs %d somewhere, the city's buyers leave you %d", items.name(item), cheapest, o[2]))
			end
			if worth >= 20 and floor - o[2] < worst then
				worst, worstName = floor - o[2], items.name(item) .. " / " .. o[1]
			end
		end
	end
	for i, d in Weapons.list do
		for stars = 1, 5 do
			one({ k = "w", g = Weapons.gearId(d.id, stars, false) })
			one({ k = "w", g = Weapons.gearId(d.id, stars, true) })
			-- (and with an enchant or two on it)
			local e1 = Weapons.Enchants.LIST[1 + (i + stars) % #Weapons.Enchants.LIST]
			local id = Weapons.gearId(d.id, stars, i % 2 == 0, { { id = e1.id, lv = 1 + (i + stars) % 5 } })
			if items.valid({ k = "w", g = id }) and Weapons.parse(id) then
				one({ k = "w", g = id })
			end
		end
	end
	for id in Wearables.byId do
		one({ k = "a", g = id })
	end
	for q = 1, 400 do
		one({ k = "c", q = q })
	end
	one({ k = "c", q = 9999 })
	for r = 1, 6 do
		for q = 1, 99 do
			one({ k = "o", r = r, q = q })
		end
	end
	check(#bad == 0, n .. " things: buying one from somebody in the city and selling it anywhere always loses", bad[1])
	print(string.format("        the closest over 20 million: %s, %d lost", worstName, worst))

	-- a workshop's price with every discount there is: what the source above is built on
	local rich = world(6, "fighter").life
	rich.stats = rich.stats or {}
	local least = 1
	for _, charm in { 0, 60, 200, 1000, 100000 } do
		rich.stats.charisma = charm
		least = math.min(least, sim:priceFor(rich, 1000) / 1000)
	end
	local off = Forge.ECONOMY.least
	check(least >= 1 - off.shop - 1e-9, string.format("no shop gives more than %d%% off", off.shop * 100), least)
	Forge.discountOf = function()
		return 9
	end
	local half = Forge.discounted(rich, { money = 1000 }).money
	Forge.discountOf = nil
	check(half >= 1000 * (1 - off.forge), string.format("no forge gives more than %d%% off", off.forge * 100), half)

	-- forging it up: buy the plain one and the materials at the least anybody takes, forge, sell
	local chain, tried = {}, 0
	for _, d in Weapons.list do
		for _, shiny in { false, true } do
			for stars = 1, 4 do
				local id = Weapons.gearId(d.id, stars, shiny)
				local up = Weapons.gearId(d.id, stars + 1, shiny)
				local cost = Forge.forgeCost(d.id, stars, shiny)
				if cost then
					tried += 1
					local from = { k = "w", g = id }
					local spent = math.min(city.floor(from), city.source(from) or math.huge) + (cost.money or 0)
					if (cost.crystals or 0) > 0 then
						spent += math.min(city.floor({ k = "c", q = cost.crystals }), city.source({ k = "c", q = cost.crystals }))
					end
					if (cost.cores or 0) > 0 then
						spent += city.floor({ k = "o", r = cost.coreGrade or d.grade, q = cost.cores })
					end
					local _, got = Forge.marketCut(city.ceil({ k = "w", g = up }))
					got = math.max(got, quick({ k = "w", g = up }), Forge.sellValue(up))
					-- (owning half the smithies in town takes half its money off: Forge.discounted)
					local cheap = spent - (cost.money or 0) * 0.5
					if got >= cheap then
						table.insert(chain, string.format("%s to %s: %d in, %d out", id, up, cheap, got))
					end
				end
			end
		end
	end
	check(#chain == 0, tried .. " steps of the Forge: buying, forging and selling back always loses", chain[1])
end

-- ── 6. bidding ──────────────────────────────────────────────────────────────
print("bidding against them")
local function auctionRow(w: any, want: ((any) -> boolean)?): any
	for _, r in w.all() do
		if r.mode == "auction" and not r.leading and r.left > 60 and (not want or want(r)) then
			return r
		end
	end
	return nil
end
do
	local won, lost, beaten, under, moneyOk = 0, 0, 0, nil, true
	for round = 1, 60 do
		local w = world(1 + round % 6, Weapons.CLASSES[1 + round % 6], { money = 1e7 })
		local r = auctionRow(w)
		if r then
			local limit = if round % 3 == 0 then r.value * 0.8 else r.value * 2
			local start = w.life.money
			local L = w.data.auction.city.shelf[r.id]
			local held = 0
			for _ = 1, 400 do
				local now = w.data.auction.city.shelf[r.id]
				if not now then
					break
				end
				if not (now.h and now.h.me) and city.least(now) <= limit then
					local before = w.life.money
					local res = w.call("bid", { id = r.id, amount = city.least(now) })
					if res.ok then
						moneyOk = moneyOk and w.life.money == before - w.data.auction.city.shelf[r.id].mine
					end
				end
				local before = w.life.money
				local had = w.data.auction.city.shelf[r.id] and w.data.auction.city.shelf[r.id].mine
				w.pass(rint(2, 30))
				w.ah.step()
				local after = w.data.auction.city.shelf[r.id]
				if had and after and not after.mine then
					beaten += 1
					moneyOk = moneyOk and w.life.money == before + had
				end
			end
			local spent = start - w.life.money
			local owned = (w.life.gear.weapon == r.gear or table.find(w.life.wardrobe, r.gear) ~= nil) and r.gear ~= nil
			if owned then
				won += 1
				local item = L.i
				if spent < city.floor(item) then
					under = string.format("%s for %d, the city takes %d", r.name, spent, city.floor(item))
				end
			else
				lost += 1
				moneyOk = moneyOk and spent == 0
			end
		end
	end
	check(won >= 20 and lost >= 5 and beaten >= 40, string.format("60 auctions: %d won, %d let go, beaten %d times on the way", won, lost, beaten))
	check(moneyOk, "a bid holds its money, and being beaten brings back every won of it")
	check(under == nil, "nothing is ever won for less than the city takes", under)
	-- a bid at the last second is still answered
	local w = world(3, "fighter", { money = 1e6 })
	local late, answered = 0, 0
	for _ = 1, 30 do
		for id, L in w.data.auction and w.data.auction.city.shelf or {} do
			if L.m == "a" and L.e - NOW > 5 and not L.mine then
				w.pass(math.max(0, L.e - NOW - 3))
				local e = L.e
				local res = w.ah.bid(w.player, w.session, { id = id, amount = city.least(L) })
				if res.ok then
					late += 1
					answered += if L.e >= e + 30 then 1 else 0
				end
				break
			end
		end
		w.pass(5)
		w.open()
	end
	check(late >= 3 and answered == late, "a bid in the last seconds moves the end on, so it can be answered (" .. late .. ")", answered)
	local two = auctionRow(w)
	if two then
		local a = w.call("bid", { id = two.id, amount = two.minBid - 1 })
		check(not a.ok and string.find(a.error, "least", 1, true) ~= nil, "too low: it says the least", a.error)
		local b = w.call("bid", { id = two.id, amount = two.minBid })
		local c = w.call("bid", { id = two.id, amount = two.minBid * 3 })
		check(b.ok and not c.ok, "no bidding against yourself", c.error)
		local m = w.open()
		check(#m.myBids >= 1 and m.held >= two.minBid, "it's in MY BIDS, and its money shows as held", #m.myBids)
		-- the life ends with the bid out: the money isn't lost
		w.life.alive = false
		local held = w.data.auction.city.shelf[two.id] and w.data.auction.city.shelf[two.id].mine
		w.pass(86400)
		w.open()
		check(held ~= nil and ((w.data.marketWallet or 0) >= held or #w.data.auction.locker > 0), "a life that ends with a bid out: the money, or the thing, waits for the next", w.data.marketWallet)
	end
end

do
	-- the page of somebody who is watching moves by itself; nobody else hears a thing
	local w = world(3, "tanker", { money = 1e6 })
	w.open()
	local moved = 0
	for _ = 1, 300 do
		w.pass(2)
		if clockNow % 30 < 2 then
			w.ah.search(w.player, w.session, {}) -- (the open screen looks again every half minute)
		end
		w.ah.step()
	end
	for _, p in w.pushes do
		moved += if p.auction and p.auction.changed then 1 else 0
	end
	check(moved >= 3 and moved <= 100, "ten minutes with the house open: it is told when a rival bids or something new is up (" .. moved .. " times)", moved)
	table.clear(w.pushes)
	w.pass(120)
	for _ = 1, 300 do
		w.pass(2)
		w.ah.step()
	end
	check(#w.pushes == 0, "with the house shut, and no bid out: not a word", #w.pushes)
end

-- ── 7. haggling ─────────────────────────────────────────────────────────────
print("talking about the price")
do
	local said = { yes = 0, meet = 0, no = 0 }
	local bad = nil
	for round = 1, 40 do
		local w = world(1 + round % 6, Weapons.CLASSES[1 + round % 6], { money = 1e7 })
		for _, r in w.all() do
			if r.mode == "fixed" and r.haggle and r.haggle.can then
				local item = w.data.auction.city.shelf[r.id].i
				local offer = math.max(1, math.floor(r.price * ({ 0.96, 0.82, 0.7, 0.3 })[rint(1, 4)]))
				local res = w.call("haggle", { id = r.id, amount = offer })
				if not res.ok then
					bad = bad or (r.name .. ": " .. tostring(res.error))
				else
					local h = res.haggle
					said[h.r] += 1
					local after = w.data.auction.city.shelf[r.id].p
					if h.price ~= after or after < city.floor(item) or after > r.price or after < offer and h.r == "yes" then
						bad = bad or string.format("%s: asked %d, offered %d, %s, now %d (floor %d)", r.name, r.price, offer, h.r, after, city.floor(item))
					end
					if h.r == "no" and after ~= r.price then
						bad = bad or "a no changed the price"
					end
					if type(h.line) ~= "string" or #h.line < 2 or #h.line > 80 then
						bad = bad or "no words: " .. tostring(h.line)
					end
					local twice = w.call("haggle", { id = r.id, amount = offer })
					if twice.ok then
						bad = bad or "a second haggle went in"
					end
					local before = w.life.money
					local buy = w.call("buy", { id = r.id, price = after })
					if not buy.ok or w.life.money ~= before - after then
						bad = bad or "the agreed price wasn't the price: " .. tostring(buy.error)
					end
				end
				if round % 4 ~= 0 then
					break
				end
			end
		end
	end
	check(bad == nil, "once a listing, never under the least they take, and the price agreed is the price paid", bad)
	check(said.yes >= 5 and said.meet >= 5 and said.no >= 5, string.format("yes %d, the middle %d, no %d", said.yes, said.meet, said.no))
	local w = world(2, "tanker")
	local a = auctionRow(w)
	local res = w.call("haggle", { id = a.id, amount = 1 })
	check(not res.ok, "no haggling at an auction", res.error)
end
do
	-- somebody you know, and somebody who can't stand you
	local cheaper, spoke, cold, coldCheap = 0, 0, 0, 0
	for i = 1, 30 do
		local w = world(3, "healer", { seed = 4000 + i })
		w.life.relations = {}
		for k = 1, 3 do
			table.insert(w.life.relations, { id = 50 + k, kind = if k == 3 then "rival" else "friend", first = "Seri" .. k, last = "Known", age = 25, alive = true, bond = if k == 3 then 5 else 80, rank = 3, class = "healer", traits = {}, look = {} })
		end
		for _, r in w.all() do
			if r.who and string.find(r.who.name, "Known", 1, true) then
				if r.who.known then
					spoke += 1
					cheaper += if r.price <= r.value * 1.03 then 1 else 0
				elseif r.who.cold then
					cold += 1
					coldCheap += if r.haggle and r.haggle.can then 1 else 0
				end
			end
		end
	end
	check(spoke >= 20 and cheaper == spoke, string.format("people you know sell too, a little cheaper, and say so (%d of %d)", cheaper, spoke))
	check(cold >= 5 and coldCheap == 0, "a rival who can't stand you sells at the price, and won't talk about it (" .. cold .. ")", coldCheap)
end

-- ── 8. a fuzz ───────────────────────────────────────────────────────────────
print("hundreds of random days")
do
	local broken = nil
	local deals = 0
	for run = 1, 24 do
		local w = world(1 + run % 6, Weapons.CLASSES[1 + run % 6], { money = rint(50, 40000) })
		local gained = {} -- (what must be owned: codes)
		local start = w.life.money
		local spent = 0
		local function owned(): number
			local n = 0
			if w.life.gear.weapon then n += 1 end
			n += #w.life.stash + #w.life.wardrobe
			for _, e in w.data.auction and w.data.auction.locker or {} do
				if e.item.k == "w" or e.item.k == "a" then n += 1 end
			end
			return n
		end
		local function held(): number
			local n = 0
			for _, L in w.data.auction and w.data.auction.city and w.data.auction.city.shelf or {} do
				n += L.mine or 0
			end
			return n
		end
		w.open()
		local seen = 0
		for _ = 1, 90 do
			-- (the shelf's things change hands only through these)
			local before, heldBefore, ownedBefore = w.life.money, held(), owned()
			local rows = w.open({ page = rint(1, 2) }).browse.rows
			local r = rows[rint(1, math.max(1, #rows))]
			local x = rnd()
			if r and x < 0.35 and r.mode == "fixed" then
				local res = w.call("buy", { id = r.id, price = r.price })
				deals += if res.ok then 1 else 0
			elseif r and x < 0.7 and r.mode == "auction" then
				local res = w.call("bid", { id = r.id, amount = r.minBid + rint(0, 3) })
				deals += if res.ok then 1 else 0
			elseif r and x < 0.8 then
				w.call("haggle", { id = r.id, amount = math.max(1, math.floor((r.price or 1) * rnd())) })
			else
				w.pass(rint(1, 1200))
				w.ah.step()
			end
			-- (saved and loaded, now and then: plain data all the way)
			if rnd() < 0.2 then
				local json = serde.encode("json", w.data.auction)
				w.data.auction = serde.decode("json", json)
			end
			if w.life.money < 0 then
				broken = broken or "money under nothing"
			end
		end
		-- settle: every auction ends
		w.pass(86400 * 2)
		w.open()
		if held() ~= 0 then
			broken = broken or "money still held after every auction ended: " .. held()
		end
		-- the history says what came in and what it cost; money and things must be exactly that
		local paid, came = 0, 0
		for _, h in w.data.auction.hist do
			if h.why == "bought" or h.why == "won" then
				paid += h.price
				if h.item.k == "w" or h.item.k == "a" then came += 1 end
			end
		end
		if #w.data.auction.hist < AuctionHouse.CONFIG.historyKeep then
			if start - w.life.money ~= paid then
				broken = broken or string.format("run %d: %d left the life, the history says %d", run, start - w.life.money, paid)
			end
			if owned() ~= came then
				broken = broken or string.format("run %d: %d things owned, the history says %d", run, owned(), came)
			end
		end
		local _ = gained
	end
	check(broken == nil, deals .. " deals over 24 players: every won and every thing is accounted for", broken)
	-- a save somebody broke
	local w = world(2, "mage")
	w.open()
	w.data.auction.city.shelf.N5 = { i = { k = "w", g = "nonsense" }, mine = 50 }
	w.data.auction.city.shelf.bad = 7
	w.data.auction.city.s = 0 / 0
	w.data.auction = { city = w.data.auction.city, out = {}, applied = {}, locker = {}, hist = {} }
	w.data.auction.city = table.clone(w.data.auction.city)
	local money = w.life.money
	local rows = w.all()
	check(#rows >= 20 and w.life.money == money + 50, "a broken save: the shelf is made again, and the money on it comes back", #rows)
end

print(if fails == 0 then "\ncity_market_check: all held" else "\ncity_market_check: " .. fails .. " FAILED")
if fails > 0 then
	process.exit(1)
end
