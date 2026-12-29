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
	  8. THEY BUY FROM YOU: a thing put up with the city is bid on by people with a face and a reason,
	     never under your lowest price nor over the most they pay, never less than SELL NOW at the price
	     the house suggests; nobody wants it: it's back; it is never in two places
	  9. THEY BRING A STORY (Tales, MarketTales): every one with every answer: it can't be bought before
	     you've answered, the price stays between the least anybody takes and what they asked, a promise
	     broken is found out once, they come again a year later, one at a time and each once a life
	 10. A FUZZ: hundreds of random days of buying, selling, bidding, haggling and answering: every won
	     and every item is accounted for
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
local WeaponsGate = Loader.require(shared.Hunter.WeaponsGate)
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
					if Weapons.byId[base].unique or Weapons.byId[base].place then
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
	check(quest == 0, "nothing that is only earned: no quest's piece, no one-of-a-kind, no weapon only one kind of Gate has", quest)
	do
		-- (the whole of what they may ever have, not only today's)
		local kept, new = {}, {}
		for _, ids in city.pools().w do
			for _, id in ids do
				if Weapons.keptBy(id) then
					table.insert(kept, id)
				end
				new[id] = true
			end
		end
		local missing = {}
		for _, w in WeaponsGate.LIST do
			if not w.place and not new[w.id] then
				table.insert(missing, w.id)
			end
		end
		check(#kept == 0, "no weapon that one kind of Gate keeps is ever sold", table.concat(kept, " "))
		check(#missing == 0, "every other Gate weapon turns up now and then", table.concat(missing, " "))
	end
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
	-- (somebody out of your own life with a story comes whether you look or not, and says so once: section 9
	-- counts those. Whether one comes in these ten minutes is the dice, and those move with every new thing to sell)
	local words = {}
	for _, p in w.pushes do
		if not (p.toast and string.find(p.toast, "asked for you", 1, true)) then
			table.insert(words, p)
		end
	end
	check(#words == 0 and #w.pushes - #words <= 1, "with the house shut, and no bid out: not a word", serde.encode("json", w.pushes))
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

-- ── 8. they buy from you ────────────────────────────────────────────────────
print("they buy from you")
do
	-- (a weapon that comes back goes into an empty hand first)
	local function has(who: any, gear: string): number
		local n = if who.life.gear.weapon == gear then 1 else 0
		for _, g in who.life.stash do
			n += if g == gear then 1 else 0
		end
		return n
	end
	local function hold(who: any, list: { string })
		who.life.gear.weapon, who.life.stash = nil, list
	end
	local function mineOf(m: any, id: string): any
		for _, r in m.myListings do
			if r.id == id then
				return r
			end
		end
		return nil
	end
	local w = world(3, "fighter", { money = 1000 })
	local blade = Weapons.gearId("frostbite_saber", 2, false)
	w.life.stash = { blade }
	local town = nil
	for _, v in w.open().sellables.weapons do
		town = v.town
	end
	local item = { k = "w", g = blade }
	check(town and town.from >= 1 and town.most == city.ceil(item) and town.keep >= w.ah.quickPrice(item) and town.top > town.keep, "the sell page knows what the city pays: at least SELL NOW, at most the most anybody pays", town and serde.encode("json", town))
	-- up it goes, and back again while nobody has spoken
	local res = w.call("citySale", { item = { kind = "weapon", gear = blade } })
	local row = res.ok and mineOf(res.market, res.sale)
	check(res.ok and #w.life.stash == 0 and row and row.sale and row.mine and row.canCancel and row.city, "it leaves the bag and stands in MY LISTINGS", res.error)
	check(res.market.limits.selling == 1, "and it's counted")
	local back = (w.ah :: any).cancel(w.player, w.session, { id = res.sale })
	check(back.ok or back.error == "One moment...", "(taken back)", back.error)
	if not back.ok then
		clockNow += 1
		back = (w.ah :: any).cancel(w.player, w.session, { id = res.sale })
	end
	check(back.ok and has(w, blade) == 1 and back.market.limits.selling == 0 and w.life.money == 1000, "nobody has bid yet: it comes back, and costs nothing", back.error)
	-- and now they bid
	local sale = w.call("citySale", { item = { kind = "weapon", gear = blade } })
	local first, last, faces, said, moved = nil, nil, 0, 0, 0
	table.clear(w.pushes)
	local t0 = NOW
	local seenRow = nil
	while NOW - t0 < 420 do
		w.pass(2)
		w.ah.step()
		local r = mineOf(w.ah.search(w.player, w.session, {}).market, sale.sale)
		if not r then
			break
		end
		seenRow = r
		if r.bids > 0 and not first then
			first = NOW - t0
		end
		if last and r.price > last then
			moved += 1
		end
		last = r.price
	end
	for _, e in seenRow.history do
		faces += if seenRow.people[e.w] and type(seenRow.people[e.w].look) == "table" then 1 else 0
		said += if type(e.say) == "string" and #e.say > 3 then 1 else 0
	end
	check(first ~= nil and first <= 16, "somebody speaks up within a quarter of a minute (" .. tostring(first) .. " s)")
	check(moved >= 2, "they bid against each other (" .. moved .. " raises, " .. (NOW - t0) .. " s in all)")
	check(faces == #seenRow.history and said >= 2, "each has a face, and says why", faces .. "/" .. #seenRow.history .. ", " .. said)
	local h = w.data.auction.hist[#w.data.auction.hist]
	local fee, paid = Forge.marketCut(h.price or 0)
	check(h.why == "sold" and h.who and h.say and h.price >= town.from and h.price <= town.most and h.fee == fee and w.life.money == 1000 + paid and #w.life.stash == 0, "the highest gets it: the price less the house's fee is yours, once", serde.encode("json", h))
	local toasts = 0
	for _, p2 in w.pushes do
		toasts += if p2.toast then 1 else 0
	end
	check(toasts == 1, "and you're told once", toasts)
	local shown = w.open().history[1]
	check(shown.by and shown.by.name == h.who and type(shown.by.look) == "table" and shown.by.say == h.say, "the history shows who has it now")

	-- what can't be done
	hold(w, { blade })
	local over = w.call("citySale", { item = { kind = "weapon", gear = blade }, low = town.most + 1 })
	check(not over.ok and string.find(over.error or "", "most anybody") ~= nil and #w.life.stash == 1, "a price nobody here pays: they say so before it leaves the bag", over.error)
	for _, bad in { 5, "x", {}, { item = 5 }, { item = { kind = "weapon", gear = "nonsense" } }, { item = { kind = "weapon", gear = Weapons.gearId("frostbite_saber", 3, false) } }, { item = { kind = "crystals", qty = 50 } } } :: { any } do
		local r = w.call("citySale", bad)
		if r.ok or #w.life.stash ~= 1 then
			check(false, "a bad request sells nothing", serde.encode("json", r))
		end
	end
	for _, bad in { 0, -5, 0 / 0, 1e300, "9", {} } :: { any } do
		hold(w, { blade })
		local r = w.call("citySale", { item = { kind = "weapon", gear = blade }, low = bad })
		local up = 0
		for _, S in w.data.auction.city.sales do
			up += 1
			if S.low < 1 or S.low > town.most or S.low ~= math.floor(S.low) then
				check(false, "a strange lowest price never gets in", tostring(S.low))
			end
		end
		if r.ok then
			w.pass(1)
			w.ah.cancel(w.player, w.session, { id = r.sale })
		end
		if has(w, blade) ~= 1 then
			check(false, "it's in one place", up)
		end
	end
	-- three at once
	hold(w, { blade, blade, blade, blade })
	local ups = 0
	for _ = 1, 4 do
		ups += if w.call("citySale", { item = { kind = "weapon", gear = blade } }).ok then 1 else 0
	end
	check(ups == 3 and #w.life.stash == 1, "three things at once, not more", ups)
	w.pass(1000)
	w.open()
	-- the price nobody pays: back it comes, soon
	local n0, tries, unsold, waited = 0, 0, 0, 0
	for i = 1, 12 do
		local w2 = world(1 + i % 6, "mage", { money = 0 })
		w2.life.stash = { blade }
		local r = w2.call("citySale", { item = { kind = "weapon", gear = blade }, low = town.most })
		tries += if r.ok then 1 else 0
		local t1 = NOW
		while next(w2.data.auction.city.sales) and NOW - t1 < 400 do
			w2.pass(2)
			w2.ah.step()
		end
		if has(w2, blade) == 1 then
			unsold += 1
			waited = math.max(waited, NOW - t1)
			n0 += w2.life.money
		end
	end
	check(tries == 12 and unsold >= 6 and waited <= 70 and n0 == 0, "asking the very most: mostly nobody wants it, and it's back within a minute", unsold .. " of " .. tries .. ", " .. waited .. " s")

	-- over a few hundred things of every kind: the price is always in its place
	local wrong, sold, ratio, least = nil, 0, 0, 1e9
	for i = 1, 260 do
		local r = 1 + i % 6
		local w2 = world(r, Weapons.CLASSES[1 + i % 6], { money = 0 })
		local it: any
		local ask: any
		if i % 4 == 0 then
			it = { k = "c", q = rint(10, 900) }
			w2.life.mats = { crystals = it.q, cores = { 0, 0, 0, 0, 0, 0 } }
			ask = { kind = "crystals", qty = it.q }
		elseif i % 4 == 1 then
			it = { k = "o", r = r, q = rint(1, 9) }
			w2.life.mats = { crystals = 0, cores = { 0, 0, 0, 0, 0, 0 } }
			w2.life.mats.cores[r] = it.q
			ask = { kind = "cores", grade = r, qty = it.q }
		else
			local d = Weapons.list[rint(1, #Weapons.list)]
			it = { k = "w", g = Weapons.gearId(d.id, rint(1, 3), rnd() < 0.3) }
			w2.life.stash = { it.g }
			ask = { kind = "weapon", gear = it.g }
		end
		local quick = w2.ah.quickPrice(it)
		local res2 = w2.call("citySale", { item = ask })
		if not res2.ok then
			-- (one or two mana crystals: nobody buys just that)
			if items.worth(it) > 4 then
				wrong = wrong or items.name(it) .. ": " .. tostring(res2.error)
			end
			continue
		end
		w2.pass(700)
		w2.ah.step()
		local e = w2.data.auction.hist[1]
		if not e or e.why ~= "sold" then
			wrong = wrong or items.name(it) .. " wasn't sold: " .. tostring(e and e.why)
		else
			sold += 1
			local _, got = Forge.marketCut(e.price)
			if e.price > city.ceil(it) or w2.life.money ~= got or got < quick then
				wrong = wrong or string.format("%s: %d, the most is %d, SELL NOW %d, got %d", items.name(it), e.price, city.ceil(it), quick, w2.life.money)
			end
			if items.worth(it) > 20 then
				ratio += got / math.max(1, quick)
				least = math.min(least, got / math.max(1, quick))
			else
				sold -= 1
			end
		end
	end
	check(wrong == nil, sold .. " things of every kind at the price the house suggests: every one sold, never over the most they pay, never for less than SELL NOW", wrong)
	check(ratio / math.max(1, sold) > 1.15, string.format("and it is worth the wait: %.2f times SELL NOW on average (least %.2f)", ratio / math.max(1, sold), least))

	-- a life that ends while it's up: the money waits for the next one
	local w3 = world(4, "tanker", { money = 0 })
	w3.life.stash = { blade }
	check(w3.call("citySale", { item = { kind = "weapon", gear = blade } }).ok, "(one more up)")
	w3.life.alive = false
	check(w3.call("citySale", { item = { kind = "weapon", gear = blade } }).ok == false, "a life that is over sells nothing more")
	w3.pass(700)
	w3.ah.step()
	check((w3.data.marketWallet or 0) > 0 and next(w3.data.auction.city.sales) == nil, "a life that ended meanwhile: the money waits for the next", w3.data.marketWallet)
	-- a save somebody broke never costs the thing
	local w4 = world(3, "fighter", { money = 0 })
	w4.open()
	w4.data.auction.city.sales = { C9 = { i = item, low = "x" }, C8 = { i = { k = "w", g = "nonsense" } }, C7 = 5, zz = { i = item, low = 5, e = NOW + 50, c = NOW, rv = {} } }
	w4.data.auction.city = table.clone(w4.data.auction.city)
	w4.open()
	local have = has(w4, blade)
	for _, e in w4.data.auction.locker do
		have += if e.item.g == blade then 1 else 0
	end
	check(have == 2 and next(w4.data.auction.city.sales) == nil, "a broken save gives the thing back", have)

	-- WHO MIGHT WANT IT: the person the sell page shows is a real one, stays the same for the hour, is
	-- the first to bid when it goes up, and says what the page said
	local same, first2, faces2, tried, lines = 0, 0, 0, 0, 0
	local who2: { [string]: boolean } = {}
	for i = 1, 24 do
		local w5 = world(1 + i % 6, Weapons.CLASSES[1 + i % 6], { money = 0 })
		local d = Weapons.list[rint(1, #Weapons.list)]
		local gear = Weapons.gearId(d.id, rint(1, 3), false)
		hold(w5, { gear })
		w5.life.gear.weapon = blade
		local function shows(): (any, any)
			local sell = w5.open().sellables
			for _, v in sell.weapons do
				if v.gear == gear and not v.equipped then
					return v, sell.people
				end
			end
			return nil, nil
		end
		local v, people = shows()
		if not (v and v.town and v.town.who) then
			continue
		end
		tried += 1
		who2[v.town.who] = true
		local p5 = people[v.town.who]
		faces2 += if p5 and type(p5.look) == "table" and type(p5.name) == "string" and type(p5.job) == "string" and p5.job ~= "" then 1 else 0
		w5.pass(3)
		local again = shows()
		same += if again.town.who == v.town.who and again.town.say == v.town.say then 1 else 0
		local up = w5.call("citySale", { item = { kind = "weapon", gear = gear } })
		w5.pass(20)
		w5.ah.step()
		local r = up.ok and mineOf(w5.ah.search(w5.player, w5.session, {}).market, up.sale)
		local e = r and r.history and r.history[1]
		first2 += if e and e.w == v.town.who then 1 else 0
		lines += if e and e.say == v.town.say then 1 else 0
	end
	local kinds = 0
	for _ in who2 do
		kinds += 1
	end
	check(tried >= 20 and faces2 == tried and same == tried, "who might want it: somebody with a face and a job, the same one when you look again", tried .. ", " .. faces2 .. ", " .. same)
	check(first2 == tried and lines == tried, "put it up, and they are the first to bid, for the reason they gave", first2 .. " and " .. lines .. " of " .. tried)
	check(kinds >= 8, "not always the same people", kinds)
	-- WHAT YOU'D NEVER MISS: another class's, one too many, weaker than what you have; never what's on you
	local w6 = world(4, "fighter", { money = 0 })
	local strong, weak, staff = nil, nil, nil
	for _, d in Weapons.list do
		local class = items.facts({ k = "w", g = Weapons.gearId(d.id, 1, false) }).class
		if class == "fighter" and (strong == nil or d.grade > strong.grade) then
			strong = d
		end
		if class == "fighter" and (weak == nil or d.grade < weak.grade) then
			weak = d
		end
		if class == "mage" and staff == nil then
			staff = d
		end
	end
	local top, low2, other = Weapons.gearId(strong.id, 2, false), Weapons.gearId(weak.id, 1, false), Weapons.gearId(staff.id, 2, false)
	w6.life.gear.weapon, w6.life.stash = top, { top, low2, other }
	local why: { [string]: string } = {}
	local onYou = nil
	for _, v in w6.open().sellables.weapons do
		if v.equipped then
			onYou = v.spare
		else
			why[v.gear] = tostring(v.spare)
		end
	end
	check(onYou == nil and why[top] == "You have two of it" and why[low2] == "You fight with a better one" and why[other] == "For a Mage", "what you'd never miss is named, and it's never what you have in your hand", serde.encode("json", { on = onYou or "nothing", why = why }))
	w6.life.gear.weapon, w6.life.stash = low2, { top }
	for _, v in w6.open().sellables.weapons do
		if v.gear == top then
			why[top] = tostring(v.spare)
		end
	end
	check(why[top] == "nil", "a better one than yours isn't something to sell", why[top])
end

-- ── 9. they bring a story ───────────────────────────────────────────────────
print("they bring a story")
do
	local TALES = Folk.TALES
	local Tales = AuctionHouse.Tales
	-- a life each of them can come to: somebody lost, somebody saved, a Gate they said no to, a parent
	local function lived(rank: number, class: string, opts: any?): any
		local w = world(rank, class, opts)
		local life = w.life
		life.ls = { ch = 1, pages = {} }
		life.stash = {}
		table.insert(life.relations, { id = 9001, first = "Mirae", last = "Song", kind = "friend", bond = 91, alive = false, age = 27, rank = 3, class = class, traits = {} })
		life.age -= 4
		pack.memory.add(sim, life, { k = "saved", who = "Junho", what = "a bus driver who wouldn't leave the bus", where = "the Mapo Gate" })
		life.age += 4
		life.fo = { n = 1, list = { { n = 1, k = "let", place = "Mapo", age = life.age - 2, dead = 1, hurt = 2, who = { f = "Dongsu", l = "Baek", w = "sold umbrellas by the station" } } } }
		for _, r in life.relations do
			if r.kind == "mother" or r.kind == "father" then
				r.alive, r.bond = true, 60
			end
		end
		return w
	end
	local function has(w: any, item: any): number
		local n = 0
		for _, g in w.life.stash do
			n += if g == item.g then 1 else 0
		end
		for _, g in w.life.wardrobe do
			n += if g == item.g then 1 else 0
		end
		for _, g in w.life.gear do
			n += if g == item.g then 1 else 0
		end
		return n
	end
	local function bring(w: any, id: string, back: string?): any
		return city.bringTale(w.data, w.data.auction, w.player.UserId, id, NOW, back)
	end
	local function clean(text: any): boolean
		return type(text) == "string" and #text >= 3 and not string.find(text, "[{}]") and not string.find(text, "  ")
	end
	local function shelfOf(w: any): any
		return w.data.auction.city.shelf
	end

	-- the words: short, whole, and the special kinds the glowing cards know
	local kindsOk, longest, words = true, "", 0
	for _, T in TALES.LIST do
		kindsOk = kindsOk and table.find({ "story", "turn", "family", "loss", "wonder" }, T.special) ~= nil and #T.choices == 3
		local n = select(2, string.gsub(T.text, "%S+", ""))
		if n > words then
			words, longest = n, T.id
		end
	end
	check(kindsOk and words <= 48, "nine stories, three answers each, none longer than a few breaths", longest .. ": " .. words .. " words")

	-- what they wear exists: nobody stands there bald, or in a helmet they were never given
	local Looks = Loader.require(shared.Hunter.Looks)
	local odd = nil
	local function dressed(who: any)
		local over = who and who.look and who.look.overrides
		if type(over) ~= "table" or over.headwear ~= "none" or over.hair == nil or over.top == nil then
			odd = odd or tostring(who and who.name) .. " isn't dressed"
			return
		end
		for field, id in over do
			local list = Looks.listOf(field)
			if field ~= "accessories" and (not list or not Looks.find(list, id)) then
				odd = odd or who.name .. ": " .. field .. " = " .. tostring(id)
			end
		end
		-- (and it's what is drawn: UI/RigView asks for them just so)
		local drawn = Looks.forPerson(who.look.person, nil, who.look)
		for _, field in { "hair", "hairDye", "face", "figure", "beard", "headwear", "extra", "top", "weapon" } do
			if over[field] ~= nil and tostring(drawn[field]) ~= tostring(over[field]) then
				odd = odd or string.format("%s is drawn with %s %s, not %s", who.name, field, tostring(drawn[field]), tostring(over[field]))
			end
		end
		if drawn.figure == "feminine" and drawn.beard ~= "none" then
			odd = odd or who.name .. " is drawn with somebody else's beard"
		end
	end
	for _, p2 in TALES.PEOPLE do
		dressed(city.person(nil, "f:" .. p2.id))
	end
	for _, p2 in pack.marketFolk.FOLK do
		-- (whoever is always there: their face by hand, their clothes as they come)
		local who = city.person(nil, "f:" .. p2.id)
		who.look.overrides = table.clone(who.look.overrides)
		who.look.overrides.top = who.look.overrides.top or Looks.forPerson(who.look.person, nil, who.look).top
		dressed(who)
	end
	for i = 1, 60 do
		local w = lived(1 + i % 6, "fighter")
		dressed(city.person(w.life, "l:9001"))
		dressed(city.person(w.life, "m:1"))
		dressed(city.person(w.life, "h:1"))
	end
	check(odd == nil, "each of them has a face and clothes that exist", odd)
	-- somebody you got out says who they were the way a person says it
	local asMe = Loader.require(server.AuctionHouse.Tales).asMe
	check(asMe("an old man who went back for his radio") == "the old man who went back for his radio" and asMe("a nurse on her day off") == "the nurse on her day off"
		and asMe("who was under the last wall") == "the one who was under the last wall" and asMe("one of forty") == "one of forty" and asMe("the ninth one out") == "the ninth one out",
		"\"I was the old man who went back for his radio\", never \"I was who was\"")

	-- every one of them, with every answer, at every rank
	local wrong, done, given, waits, cheaper = nil, 0, 0, 0, 0
	local function bad(text: string)
		wrong = wrong or text
	end
	for rank = 1, 6 do
		for ti, T in TALES.LIST do
			for ci, c in T.choices do
				local at = T.id .. "/" .. c.id .. " at rank " .. rank
				local w = lived(rank, Weapons.CLASSES[1 + (rank + ti + ci) % 6], { money = 5e6 })
				w.open()
				local L = bring(w, T.id)
				if not L then
					bad(at .. ": nobody came")
					continue
				end
				local m = w.open()
				local r = m.browse.tale
				if not r or r.id ~= L.id or not r.who or type(r.who.look) ~= "table" or not clean(r.who.name) or not clean(r.who.job) or not clean(r.who.line) then
					bad(at .. ": the page hasn't got them: " .. serde.encode("json", r and r.who or {}))
					continue
				end
				if m.browse.pick and m.browse.pick.id == L.id then
					bad(at .. ": a story is offered as the best buy of the day")
				end
				local V = r.tale
				if not (clean(V.title) and clean(V.text) and clean(V.ask) and V.choices and #V.choices == 3 and clean(V.choices[ci].text)) then
					bad(at .. ": words are missing: " .. serde.encode("json", V))
				end
				local least, money, price0 = city.floor(L.i), w.life.money, r.price
				if price0 < least or r.haggle ~= nil then
					bad(at .. ": asks under the least, or can be haggled with")
				end
				-- not before the answer; no strange answers
				if w.call("buy", { id = L.id, price = price0 }).ok or w.call("haggle", { id = L.id, amount = price0 - 1 }).ok then
					bad(at .. ": bought before the answer")
				end
				for _, odd in { 5, "nothing", {} } :: { any } do
					if w.call("tell", { id = L.id, choice = odd }).ok or w.call("tell", { id = odd, choice = c.id }).ok then
						bad(at .. ": a strange answer went in")
					end
				end
				if w.life.money ~= money or #w.life.ls.pages > 0 then
					bad(at .. ": something happened before the answer")
				end
				local res = w.call("tell", { id = L.id, choice = c.id })
				local t = res.tale
				if not (res.ok and t and clean(t.say)) then
					bad(at .. ": no answer: " .. tostring(res.error))
					continue
				end
				if w.call("tell", { id = L.id, choice = T.choices[1 + ci % 3].id }).ok then
					bad(at .. ": answered twice")
				end
				done += 1
				if c.wait then
					waits += 1
					local d = w.data.auction.city.tales.done[T.id]
					if shelfOf(w)[L.id] or not d.wait or d.wait - NOW > Tales.CONFIG.wait[2] or w.life.money ~= money then
						bad(at .. ": not today, but it's still there")
					end
				elseif c.gift then
					given += 1
					local h = w.data.auction.hist[#w.data.auction.hist]
					if w.life.money ~= money - price0 or shelfOf(w)[L.id] or has(w, L.i) ~= 0 or #w.life.ls.pages ~= 1 or h.why ~= "gift" or h.price ~= price0 then
						bad(at .. ": the gift went wrong")
					end
				else
					local now = shelfOf(w)[L.id].p
					if now < least or now > price0 or t.price ~= now or (c.at == 0 and now ~= least) or (c.at == 1 and now ~= price0) then
						bad(string.format("%s: the price: %d (least %d, asked %d)", at, now, least, price0))
					end
					cheaper += if now < price0 then 1 else 0
					local r2 = w.open().browse.tale
					if not (r2 and r2.tale.said == t.say and r2.tale.mine and not r2.tale.choices and r2.price == now) then
						bad(at .. ": the page doesn't show the answer")
					end
					local b = w.call("buy", { id = L.id, price = now })
					if not b.ok or w.life.money ~= money - now or has(w, L.i) ~= 1 or shelfOf(w)[L.id] then
						bad(at .. ": bought wrong: " .. tostring(b.error))
					end
					if #w.life.ls.pages ~= 1 then
						bad(at .. ": " .. #w.life.ls.pages .. " lines in the story of this life")
					end
				end
				for _, pg in w.life.ls.pages do
					if not clean(pg.text) then
						bad(at .. ": a line in the life's story: " .. tostring(pg.text))
					end
				end
				-- plain data: it goes through a save
				local ok = pcall(function()
					w.data.auction = serde.decode("json", serde.encode("json", w.data.auction))
				end)
				if not ok or not w.open().browse then
					bad(at .. ": it can't be saved")
				end
			end
		end
	end
	check(wrong == nil, string.format("%d talks, every story with every answer at every rank: not bought before it, a fair price after it, one line in your life's story", done), wrong)
	check(given == 6 and waits == 6 and cheaper >= 100, "one answer gives and takes nothing home, one waits, most make it cheaper", given .. ", " .. waits .. ", " .. cheaper)

	-- A PROMISE. Sold all the same: the sell page says it before, they find out once, and hold it
	-- against you; kept: they come again
	local function promiseMade(id: string): (any, any)
		local w = lived(4, "fighter", { money = 1e6 })
		w.life.gear.weapon = Weapons.gearId("frostbite_saber", 1, false)
		w.open()
		local L = bring(w, id)
		w.call("tell", { id = L.id, choice = "keep" })
		assert(w.call("buy", { id = L.id, price = shelfOf(w)[L.id].p }).ok, "it can't be bought")
		return w, L.i
	end
	for _, id in { "okja", "lost" } do
		local w, item = promiseMade(id)
		local kind = if item.k == "a" then "accessory" else "weapon"
		local said = nil
		local sell = w.open().sellables
		for _, v in if item.k == "a" then sell.accessories else sell.weapons do
			if v.gear == item.g then
				said = v.promise
			end
		end
		check(type(said) == "string" and #said > 1, "(" .. id .. ") the sell page says whom you promised", said)
		-- sold, and got back before anybody knew: nothing happened
		assert(w.call("quickSell", { item = { kind = kind, gear = item.g } }).ok, "it can't be sold")
		local rec = w.data.auction.city.tales.done[id]
		check(rec.broke ~= nil, "(" .. id .. ") sold: the promise is broken")
		if item.k == "a" then
			table.insert(w.life.wardrobe, item.g)
		else
			table.insert(w.life.stash, item.g)
		end
		w.pass(Tales.CONFIG.broke + 5)
		table.clear(w.pushes)
		w.ah.step()
		check(rec.broke == nil and not rec.told, "(" .. id .. ") back with you before anybody knew: nothing is said")
		-- sold for good
		w.call("quickSell", { item = { kind = kind, gear = item.g } })
		local pages, grudges = #w.life.ls.pages, #pack.memory.find(w.life, { k = "grudge" })
		w.pass(Tales.CONFIG.broke - 60)
		w.ah.step()
		local early = #w.life.ls.pages
		w.pass(120)
		w.ah.step()
		w.pass(4000)
		w.ah.step()
		w.open()
		local toasts = 0
		for _, p2 in w.pushes do
			if p2.toast and string.find(p2.toast, "had promised", 1, true) then
				toasts += 1
			end
		end
		check(early == pages and #w.life.ls.pages == pages + 1 and #pack.memory.find(w.life, { k = "grudge" }) == grudges + 1 and toasts == 1, "(" .. id .. ") sold for good: found out after a while, said once, held against you", string.format("%d, %d pages, %d notices", early - pages, #w.life.ls.pages - pages, toasts))
		w.life.age += 3
		w.data.auction.city.tales.at = NOW
		for _ = 1, 40 do
			w.pass(1000)
			w.ah.step()
			for _, L in shelfOf(w) do
				if L.tl and L.tl.id == id then
					check(false, "(" .. id .. ") somebody you broke your word to comes again")
				end
			end
		end
	end

	-- THEY COME AGAIN: a year later, with something at the least they'd take; no question this time
	local again, wrongBack = 0, nil
	for _, T in TALES.LIST do
		for _, c in T.choices do
			local comes = T.back and (T.back[c.id] or T.back.any) and not c.wait and not c.gift
			local w = lived(3, "fighter", { money = 1e6 })
			w.open()
			local L = bring(w, T.id)
			if not L then
				continue
			end
			local res = w.call("tell", { id = L.id, choice = c.id })
			if res.ok and not c.wait and not c.gift then
				w.call("buy", { id = L.id, price = shelfOf(w)[L.id].p })
			end
			-- (every other story of this life is over: only they can come)
			local k = w.data.auction.city
			for _, T2 in TALES.LIST do
				k.tales.done[T2.id] = k.tales.done[T2.id] or { t = NOW, y = w.life.age, i = "w", x = {} }
			end
			k.tales.at = NOW
			w.pass(Tales.CONFIG.back[2] + 60)
			w.ah.step()
			local tooSoon = false
			for _, X in shelfOf(w) do
				tooSoon = tooSoon or (X.tl ~= nil and X.tl.id == T.id and X.tl.back == true)
			end
			w.life.age += 1
			k.tales.at = NOW
			table.clear(w.pushes)
			w.pass(200) -- (the house isn't open: you're told)
			w.ah.step()
			local B = nil
			for _, X in shelfOf(w) do
				if X.tl and X.tl.id == T.id and X.tl.back then
					B = X
				end
			end
			if tooSoon then
				wrongBack = wrongBack or T.id .. "/" .. c.id .. ": the same year"
			end
			if (B ~= nil) ~= (comes ~= nil and comes ~= false) and not c.wait then
				wrongBack = wrongBack or T.id .. "/" .. c.id .. ": " .. (if B then "came, and had nothing to say" else "never came")
			end
			if B and not c.wait then
				again += 1
				local told = 0
				for _, p2 in w.pushes do
					told += if p2.toast then 1 else 0
				end
				local r = w.open().browse.tale
				if B.p ~= city.floor(B.i) or not r or not clean(r.tale.text) or r.tale.choices or r.tale.ask or told ~= 1 then
					wrongBack = wrongBack or string.format("%s/%s: the visit is wrong (%d notices): %s", T.id, c.id, told, serde.encode("json", r and r.tale or {}))
				end
				if not w.call("buy", { id = B.id, price = B.p }).ok then
					wrongBack = wrongBack or T.id .. "/" .. c.id .. ": it can't be bought"
				end
				-- and that was that
				w.life.age += 2
				k.tales.at = NOW
				w.pass(9000)
				w.ah.step()
				for _, X in shelfOf(w) do
					if X.tl and X.tl.id == T.id then
						wrongBack = wrongBack or T.id .. "/" .. c.id .. ": a third time"
					end
				end
			end
		end
	end
	check(wrongBack == nil and again >= 20, again .. " of them came again a year later, once, because of what you said", wrongBack)

	-- A DAY WITH THE HOUSE: one at a time, an hour or so apart, each once; a stranger just waits there,
	-- somebody out of your own life asks for you
	local most, came, notices, twice, ownFirst = 0, 0, 0, nil, 0
	for run = 1, 12 do
		local w = lived(1 + run % 6, Weapons.CLASSES[1 + run % 6], { money = 5e5 })
		local toldOf: { [string]: boolean } = {}
		local seen: { [string]: { string } } = {}
		w.open()
		local first = nil
		for _ = 1, 8 * 60 do
			w.pass(60)
			w.ah.step()
			local up = 0
			for id, L in shelfOf(w) do
				if L.tl then
					up += 1
					if not first then
						first = L.tl.id
					end
					-- (never talked to: they try once more, and that's all)
					local list = seen[L.tl.id] or {}
					seen[L.tl.id] = list
					if not table.find(list, id) then
						table.insert(list, id)
						came += 1
						if #list > 2 then
							twice = twice or L.tl.id
						end
					end
				end
			end
			most = math.max(most, up)
		end
		ownFirst += if first and table.find({ "lost", "saved", "left", "kin" }, first) then 1 else 0
		for _, p2 in w.pushes do
			if p2.toast and string.find(p2.toast, "asked for you", 1, true) then
				notices += 1
				check(not toldOf[p2.toast], "the same notice twice", p2.toast)
				toldOf[p2.toast] = true
			elseif p2.toast and string.find(p2.toast, "at the Auction House", 1, true) then
				check(false, "a notice for a stranger", p2.toast)
			end
		end
	end
	check(most == 1 and came >= 12 * 2 and came <= 12 * 8 and twice == nil, string.format("eight hours: %.1f stories a player, never two at once, nobody more than twice", came / 12), twice or most .. ", " .. came)
	check(ownFirst >= 6 and notices <= 12 * 4, "somebody out of your own life comes first, mostly, and is the only one you get a notice for", ownFirst .. " of 12, " .. notices .. " notices")

	-- nobody comes to a child, nor with a story to a life that has none of it
	local kid = world(0, nil, { money = 100 })
	kid.life.age = 12
	kid.open()
	for _ = 1, 200 do
		kid.pass(120)
		kid.ah.step()
	end
	local any = false
	for _, L in shelfOf(kid) do
		any = any or L.tl ~= nil
	end
	check(not any, "nobody tells it to a child")
	local plain = world(3, "mage", { money = 1000 })
	plain.life.relations = {}
	plain.open()
	check(not bring(plain, "lost") and not bring(plain, "saved") and not bring(plain, "left") and not bring(plain, "kin") and bring(plain, "okja") ~= false, "nobody lost, nobody saved: only the strangers come")
	-- a rank up or another class while they're here: they came for you, and stay
	local L0 = bring(plain, "okja")
	plain.open()
	plain.life.form = "hunter_b"
	plain.life.flags.class_mage, plain.life.flags.class_tanker = nil, true
	plain.open()
	check(shelfOf(plain)[L0.id] ~= nil, "a rank or a class later, they still wait for you")
	-- another life: their own stories, from the start
	local data = plain.data
	local nextLife = sim:newLife({ seed = 4242, difficulty = "normal" })
	nextLife.age, nextLife.form, nextLife.pending, nextLife.queue = 30, "hunter_c", nil, {}
	nextLife.flags.class_mage = true
	data.auction.city.tales.done.okja = { c = "keep", t = NOW, y = 24, i = "w", keep = true, g = "x", x = {} }
	data.life = nextLife
	plain.life = nextLife
	plain.open()
	check(next(data.auction.city.tales.done) == nil and shelfOf(plain)[L0.id] == nil, "another life hears them from the start")
	-- a save somebody broke
	for i, odd in { "x", { done = 5 }, { done = { okja = 5, nobody = {}, dalho = { c = 7, back = "soon", x = 9, keep = 4 } }, at = "now", life = 5 }, { life = tostring(nextLife.id), at = 0 / 0, done = { okja = { broke = "x", back = {} } } } } :: { any } do
		data.auction.city.tales = odd
		data.auction.city.shelf["N" .. (90000 + i)] = { i = { k = "c", q = 5 }, w = "f:okja", ln = 1, m = "f", p = 5, st = 5, e = NOW + 5000, c = NOW, k = 0, q = "tale", tl = ({ "x", { id = "nobody" }, {}, 5 })[i] }
		data.auction.city = table.clone(data.auction.city)
		local ok, err = pcall(function()
			plain.open()
			plain.pass(30000)
			plain.ah.step()
			plain.open()
		end)
		if not ok or shelfOf(plain)["N" .. (90000 + i)] then
			check(false, "a broken save (" .. i .. ")", err)
		end
	end
	check(true, "a broken save: the story is dropped, and the shelf lives")
end

-- ── 10. a fuzz ───────────────────────────────────────────────────────────────
print("hundreds of random days")
do
	local broken = nil
	local deals, sales, tells = 0, 0, 0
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
		local function up(): number
			local n = 0
			for _, S in w.data.auction and w.data.auction.city and w.data.auction.city.sales or {} do
				n += if S.i.k == "w" or S.i.k == "a" then 1 else 0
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
			if r and r.tale and r.tale.choices and rnd() < 0.7 then
				w.call("tell", { id = r.id, choice = r.tale.choices[rint(1, 3)].id })
				tells += 1
			elseif r and x < 0.35 and r.mode == "fixed" then
				local res = w.call("buy", { id = r.id, price = r.price })
				deals += if res.ok then 1 else 0
			elseif r and x < 0.7 and r.mode == "auction" and not r.mine then
				local res = w.call("bid", { id = r.id, amount = r.minBid + rint(0, 3) })
				deals += if res.ok then 1 else 0
			elseif x < 0.76 and #w.life.stash + #w.life.wardrobe > 0 then
				-- (put up with the city, and sometimes taken back)
				local wear = #w.life.stash == 0
				local gear = if wear then w.life.wardrobe[1] else w.life.stash[rint(1, #w.life.stash)]
				local res = w.call("citySale", { item = { kind = if wear then "accessory" else "weapon", gear = gear }, low = if rnd() < 0.3 then rint(1, 5000) else nil })
				sales += if res.ok then 1 else 0
				if res.ok and rnd() < 0.3 then
					w.pass(1)
					w.ah.cancel(w.player, w.session, { id = res.sale })
				end
			elseif r and x < 0.84 then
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
		if up() ~= 0 then
			broken = broken or "still up with the city after two days: " .. up()
		end
		-- the history says what came in and what it cost; money and things must be exactly that
		local paid, came = 0, 0
		for _, h in w.data.auction.hist do
			if h.why == "bought" or h.why == "won" then
				paid += h.price
				if h.item.k == "w" or h.item.k == "a" then came += 1 end
			elseif h.why == "sold" then
				paid -= h.money
				came -= 1
			elseif h.why == "gift" then
				paid += h.price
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
	check(broken == nil, deals .. " deals, " .. sales .. " sales and " .. tells .. " talks over 24 players: every won and every thing is accounted for", broken)
	-- a life that ends in the middle of it: what it had on bids and what was up with the city goes on,
	-- and comes to the next life
	local lost, onBids, upThen, wonThen, soldThen = nil, 0, 0, 0, 0
	for run = 1, 24 do
		local w = world(2 + run % 5, Weapons.CLASSES[1 + run % 6], { money = rint(6000, 60000) })
		for _, r in w.all() do
			if r.mode == "auction" and not r.mine and rnd() < 0.6 then
				-- (some just the least, some more than anybody else would give)
				w.call("bid", { id = r.id, amount = if rnd() < 0.5 then math.max(r.minBid, math.floor(math.min(w.life.money / 3, r.minBid * 4))) else r.minBid })
			elseif r.mode == "fixed" and r.kind == "weapon" and r.price < w.life.money / 4 and rnd() < 0.5 then
				w.call("buy", { id = r.id, price = r.price })
			end
		end
		for _ = 1, 2 do
			if #w.life.stash > 0 then
				w.call("citySale", { item = { kind = "weapon", gear = w.life.stash[1] } })
			end
		end
		local function have(): (number, number)
			local life = w.data.life
			local m, n = w.data.marketWallet or 0, 0
			if life.alive then
				m += life.money
				n += #life.stash + #(life.wardrobe or {}) + (if life.gear and life.gear.weapon then 1 else 0)
			end
			for _, e in w.data.auction.locker do
				n += if e.item.k == "w" or e.item.k == "a" then 1 else 0
			end
			for _, L in w.data.auction.city.shelf do
				m += L.mine or 0
			end
			for _ in w.data.auction.city.sales do
				n += 1
			end
			return m, n
		end
		w.data.life.alive = false -- (what was in its pocket and its bag goes with it, as everywhere)
		local m0, n0 = have()
		onBids += if m0 > 0 then 1 else 0
		upThen += if n0 > 0 then 1 else 0
		local before = #w.data.auction.hist
		w.pass(rint(20, 5000))
		w.ah.step()
		w.open()
		if run % 2 == 0 then
			w.data.auction = serde.decode("json", serde.encode("json", w.data.auction))
		end
		local nextLife = sim:newLife({ seed = 5000 + run, difficulty = "normal" })
		nextLife.pending, nextLife.queue = nil, {}
		nextLife.money, nextLife.stash, nextLife.gear, nextLife.wardrobe = 250, {}, {}, {}
		w.data.life = nextLife
		w.ah.step()
		w.open()
		w.pass(86400 * 2)
		w.ah.step()
		w.open()
		local want, things = m0 + 250, n0
		for i, h in w.data.auction.hist do
			if i > before then
				if h.why == "won" or h.why == "bought" then
					want -= h.price
					things += if h.item.k == "w" or h.item.k == "a" then 1 else 0
					wonThen += 1
				elseif h.why == "sold" then
					want += h.money
					things -= 1
					soldThen += 1
				end
			end
		end
		local m1, n1 = have()
		if m1 ~= want or n1 ~= things or next(w.data.auction.city.sales) ~= nil then
			lost = lost or string.format("run %d: %d million won and %d things, it should be %d and %d", run, m1, n1, want, things)
		end
	end
	check(lost == nil and onBids >= 12 and upThen >= 8 and wonThen >= 3 and soldThen >= 3, string.format("a life ends with money on bids (%d times) and things up (%d): %d won and %d sold after it, and all of it comes to the next life", onBids, upThen, wonThen, soldThen), lost)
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
