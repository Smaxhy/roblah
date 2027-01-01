--[[
	THE AUCTION HOUSE (BitLeveling): weapons and materials, bought and sold between players on
	EVERY server. (Canon has an auction house where Hunters' loot is traded; this is the game's
	own.) It grew out of the per-server Hunters' Market and keeps its entry points: the MARKET
	button and menu, and the handlers mkOpen, mkSell, mkCancel, mkBuy (plus mkBid, mkSearch,
	mkClaim). server/HunterMarket installs it. A plain auction and buyout for the life's own money
	(million won): no chance in it anywhere, nothing for Robux.

	THE CITY SELLS AND BUYS HERE TOO, so the house is never empty: City.luau (their shelf, bids and
	offers), Buyers.luau (they buy from you), Tales.luau (the few who bring a story). All of that is
	kept in the player's own profile and never meets the ledger below. What follows is the
	players' own trade.

	SELLING   a weapon (any stars, shine, enchants: they ride in its gear id) or materials (mana
	          crystals; monster cores by grade). FIXED PRICE (buy it now), or an AUCTION: a
	          starting bid, an optional buyout, 12 / 24 / 48 hours. Listing takes the item out of
	          the life into escrow, and a DEPOSIT (1% of the item's worth a 12 hours: 1%, 2%, 4%),
	          given back when it sells. Cancel while nobody has bid (the deposit is kept).
	BIDDING   the next bid beats the high bid by 5% (at least 1). The bid's money is held; when
	          someone outbids you it comes straight back (to your life; to your market wallet if
	          that life is over). A bid in the last minute moves the end to a minute from then.
	ENDING    the high bidder gets the item; the seller gets the price less the house's 10% fee (a
	          money sink: Hunter/Forge ECONOMY.marketFee) and the deposit back. No bids: the item
	          goes back to the seller. Whoever is offline is settled when they next play.
	LIMITS    8 listings and 20 bids a player at once; prices 1..10,000,000 million won; 200 bids
	          a listing; a player writes at most every 2 seconds and 12 times a minute.

	──────────────────────────────── HOW IT STAYS CORRECT ────────────────────────────────
	THE TRUTH is the DataStore (Stores: "<name>", Config.auctionStoreName), keyed by id and only
	ever changed by UpdateAsync with one of Ledger's pure, idempotent transforms:
		"L_<listingId>"  the listing: its state, item, high bid, every bid op it has seen, and the
		                 DELIVERIES it owes (each with a fixed id, and which of them are made)
		"U_<userId>"     the player's INBOX: deliveries waiting for them, and the ids already
		                 taken out (so a delivery made twice is taken once)
	The player's own PROFILE (ProfileStore, session-locked to one server) holds what is theirs:
		data.auction.out[opId]  every escrow they have in the house: a listing (its item and
		                        deposit) or a bid (its money); st "pending" until the listing
		                        holds it, then "placed"
		data.auction.applied    the deliveries already taken in (deliveryId -> time)
		data.auction.locker     items that couldn't go into the life yet (no life, a full stash,
		                        or one of that exact weapon already in hand); they go in when
		                        they can
		data.auction.hist       what happened (the HISTORY tab)
	THE INDEX is a copy: a MemoryStore SortedMap (one short summary a listing, by end time) that
	browse and search read, kept in a cache on each server; an OrderedDataStore of end times is
	the durable schedule the sweepers read. Nothing trusts either one: every action reads and
	writes the listing itself. Lost or stale, they are put right by the next touch.

	THE STATE MACHINE of a listing
		listed ──bid──> listed (the beaten bid's money: a delivery "r:<bidOp>")
		listed ──buyout / the end with a high bid──> sold     (deliveries "i:<L>" item to the
		                                                       winner, "p:<L>" pay to the seller)
		listed ──the end with no bid──> expired               ("i:<L>" the item back to the seller)
		listed ──the seller cancels (no bids)──> cancelled    ("i:<L>" the item back)
		sold / expired / cancelled ──every delivery in its inbox──> settled
		(void: a tombstone where a listing was never made, so a late attempt can't make it)

	EACH STEP, MADE ATOMIC AND IDEMPOTENT. A step moves something between a profile and the
	DataStore, which no one call can change together, so every move is two-phase, and its
	first phase is a SAVE OF THE PROFILE (durable(): ProfileStore saves, and we wait until
	OnAfterSave shows the saved data holding the op's unique id):
		LIST  1 the item and deposit leave the life into out[id] (pending), 2 the profile is
		      saved, 3 UpdateAsync makes "L_<id>" only where nothing is. 4 out[id] is placed.
		BID   1 the money leaves the life into out[op] (pending), 2 the profile is saved, 3
		      UpdateAsync on the listing takes the bid (once: the listing keeps every op id it
		      has seen) or refuses it (nothing written: the money goes straight back).
		SETTLE whoever touches a listing writes its undelivered deliveries into the receivers'
		      inboxes (UpdateAsync; an id already there, or already taken out, is skipped), then
		      marks them made on the listing (UpdateAsync); the last one makes it settled.
		CLAIM the receiver's server reads their inbox, applies each delivery not in applied
		      (money to the life or the wallet; the item to the life or the locker; the op it
		      closes is closed), saves the profile, and only then takes them out of the inbox.
	A save that can't be confirmed undoes step 1 in memory and lists or bids nothing. An
	UpdateAsync that errors is tried again (safe: every transform is idempotent); one that
	never answers leaves the op pending for the reconcile.

	A SERVER THAT CRASHES MID-SALE is finished by whoever touches it next:
		- before its profile save: the save never happened, so the item or money never left
		- after the save, before the listing took it: the op is pending in the profile. When the
		  player next plays, RECONCILE asks the listing with UpdateAsync: "is this op in?" A
		  listing that holds it -> placed. One that doesn't is made to refuse it for good (a
		  tombstone, or the op marked void in the listing) -> the escrow comes back
		- after the listing took it, before the deliveries: the listing owes them, written in it;
		  the next touch delivers (the buyer's or seller's next visit, an expiry sweep, any
		  server's): the deliveries go in once, by their ids
		- after the inbox, before the profile saved the claim: the inbox still has it, the
		  profile doesn't -> applied on the next claim. After the save, before the inbox was
		  cleared: applied says so -> it's only cleared
	TWO SERVERS BUYING THE SAME LISTING: both buyers' money is out and saved; UpdateAsync runs the
	two bids one after the other: the first sells it, the second finds it sold and is refused
	(nothing written), so its money goes straight back. Exactly one wins.
	EXPIRY HAS NO OWNER: every server sweeps (every 30s or so) the listings whose end has passed,
	from the durable schedule (and the index), each under a short MemoryStore lease so they
	don't all do the same one, and each with the same UpdateAsync (an ended listing goes to
	sold or expired once, whoever is first; the rest see it done).
	OFFLINE PLAYERS: deliveries wait in their inbox (a DataStore key, not a server), and are
	claimed when they next join, on whatever server.

	THE OLD MARKET'S ESCROW (data.marketEscrow: weapons a per-server listing held, and gone with
	that server) goes into the player's locker the first time they join (one save, nothing
	leaves the profile) and from there into the life. data.marketWallet is still the wallet.

	WITHOUT THE STORES: in Studio without API access, the tests and the screen rig, the same
	DataStore and MemoryStore API is kept in this server's memory (Stores: "local"); the screen
	says THIS SERVER ONLY. A live server never does that (its profiles are real): there the house
	is CLOSED until the DataStore answers.

		local ah = AuctionHouse.new(S, { store = Stores.wrap(...), now = fn, newId = fn })
		ah.step()                 one round of the background work (the install runs it)
		ah.openFor(player)        the city's Auction House stand opens the screen
		AuctionHouse.install(S)   the real thing: handlers, stores, the stand, the loop
]]

local Ledger = require(script:WaitForChild("Ledger"))
local Items = require(script:WaitForChild("Items"))
local Stores = require(script:WaitForChild("Stores"))
local City = require(script:WaitForChild("City"))
local Buyers = require(script:WaitForChild("Buyers"))
local Tales = require(script:WaitForChild("Tales"))

local AuctionHouse = {}
AuctionHouse.Ledger = Ledger
AuctionHouse.Items = Items
AuctionHouse.Stores = Stores
AuctionHouse.City = City
AuctionHouse.Buyers = Buyers
AuctionHouse.Tales = Tales

AuctionHouse.CONFIG = {
	storeName = "BitLeveling_AuctionHouse_v1",
	maxListings = 8,
	maxBids = 20,
	maxPrice = 10000000,
	hours = { 12, 24, 48 },
	fixedHours = 48, -- a fixed-price listing (the old market's sell) stays up two days
	auctionHours = 24,
	actionGap = 2, -- seconds between a player's writes
	actionsPerMinute = 12, -- (each write is about five DataStore requests: a minute's budget is 60 + 10 a player)
	saveWait = 20, -- seconds to wait for a profile save
	pendingGrace = 5, -- a pending op this old (and not in flight) is reconciled
	pageSize = 20,
	-- the browse cache: read from the MemoryStore index only while someone on this server has
	-- the house open (a range read costs a request unit for every entry it returns, out of the
	-- experience's 1000 + 100 a player a minute), at most every browseFresh seconds (staleFresh
	-- after another server said the index changed), and at most maxScan entries (the ones
	-- ending soonest)
	maxScan = 500,
	browseFresh = 30,
	staleFresh = 15,
	sweepEvery = 30,
	sweepBatch = 20,
	sweepReserve = 30, -- UpdateAsync budget left for players before sweeping
	claimEvery = 120, -- an online player's inbox is looked at this often (MessagingService is a hint)
	salesEvery = 120,
	historyKeep = 40,
	appliedDays = 7,
}

local function int(n: any): number?
	n = tonumber(n)
	if not n or n ~= n or n == math.huge or n == -math.huge then
		return nil
	end
	return math.floor(n)
end

local function hashString(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 4294967296
	end
	return h
end

-- the stand-in's own API for what a profile save looks like (durable): a profile with
-- Save and OnAfterSave is ProfileStore's (or a test's fake of it)
local function hasRealSave(profile: any): boolean
	return type(profile) == "table" and type(profile.Save) == "function" and profile.OnAfterSave ~= nil
end

function AuctionHouse.new(S: any, opts: any?): any
	opts = opts or {}
	local CFG = AuctionHouse.CONFIG
	local Content = S.Content
	local sim = S.sim
	local HW = S.Engine.HunterWorld
	local Weapons = HW.weapons()
	local Forge = HW.forge and HW.forge()
	local items = Items.bind(Weapons, Forge, Content.gear, S.Engine and S.Engine.Bag)
	local Money = S.Engine.Money or { say = function(x: number): string
		return tostring(x) .. " million won"
	end }
	local now: () -> number = opts.now or os.time
	local clock: () -> number = opts.clock or os.clock
	local jobId = opts.jobId or (function()
		local ok, j = pcall(function()
			return game.JobId
		end)
		return if ok and type(j) == "string" and j ~= "" then j else "studio"
	end)()
	local store = opts.store
	local mode = if store then store.mode else "closed"

	local ah = { items = items, CONFIG = CFG }
	local FEE = if Forge then Forge.ECONOMY.marketFee else 0.1
	local function cut(price: number): (number, number)
		if Forge then
			return Forge.marketCut(price)
		end
		local fee = math.floor(price * FEE + 0.5)
		return fee, price - fee
	end

	-- ── ids ──
	local serial = 0
	local salt = hashString(jobId)
	local function newId(prefix: string): string
		if opts.newId then
			return opts.newId(prefix)
		end
		local ok, guid = pcall(function()
			return game:GetService("HttpService"):GenerateGUID(false)
		end)
		if ok and type(guid) == "string" and #guid >= 32 then
			return prefix .. (string.gsub(guid, "-", ""))
		end
		serial += 1
		return string.format("%s%08x%08x%04x%06x", prefix, now() % 4294967296, salt, serial % 65536, math.random(0, 16777215))
	end

	-- ── sessions and profiles ──
	local function sessionFor(uid: number): (any, any)
		for p, s in S.sessions do
			if p.UserId == uid then
				return s, p
			end
		end
		return nil, nil
	end
	local function lifeOf(data: any): any
		local life = data and data.life
		return if type(life) == "table" and life.alive then life else nil
	end
	local function book(data: any): any
		local a = data.auction
		if type(a) ~= "table" then
			a = {}
			data.auction = a
		end
		a.v = a.v or 1
		a.out = a.out or {}
		a.applied = a.applied or {}
		a.locker = a.locker or {}
		a.hist = a.hist or {}
		return a
	end

	-- one auction step at a time for a player (handlers, claims and the reconcile all change
	-- their profile across a yield)
	local locks: { [number]: boolean } = {}
	local function lock(uid: number, waitFor: boolean): boolean
		if not locks[uid] then
			locks[uid] = true
			return true
		end
		if not waitFor then
			return false
		end
		local t0 = clock()
		local n = 0
		while locks[uid] and clock() - t0 < 15 and n < 600 do
			n += 1
			task.wait(0.05)
		end
		if locks[uid] then
			return false
		end
		locks[uid] = true
		return true
	end
	local function unlock(uid: number)
		locks[uid] = nil
	end

	-- THE SAVE THAT MAKES A STEP REAL: ask ProfileStore to save, and wait until a save shows the
	-- profile holding what pred looks for (an op's unique id). false: not confirmed
	local function durable(session: any, pred: (any) -> boolean): boolean
		if opts.durable then
			return opts.durable(session, pred)
		end
		local profile = session.profile
		if not hasRealSave(profile) then
			-- (no real save to wait for: the screen rig or a test, and the per-server store)
			return mode == "local"
		end
		if profile.IsActive and not profile:IsActive() then
			return false
		end
		local done = false
		local conn = profile.OnAfterSave:Connect(function(saved: any)
			local ok, yes = pcall(pred, saved)
			if ok and yes then
				done = true
			end
		end)
		profile:Save()
		local t0 = clock()
		local n = 0
		while not done and clock() - t0 < CFG.saveWait and n < 2000 do
			n += 1
			task.wait(0.05)
		end
		pcall(function()
			conn:Disconnect()
		end)
		return done and (profile.IsActive == nil or profile:IsActive())
	end
	local function holdsOp(opId: string): (any) -> boolean
		return function(saved: any): boolean
			local a = type(saved) == "table" and saved.auction
			return type(a) == "table" and type(a.out) == "table" and a.out[opId] ~= nil
		end
	end
	local function holdsApplied(ids: { string }): (any) -> boolean
		return function(saved: any): boolean
			local a = type(saved) == "table" and saved.auction
			if type(a) ~= "table" or type(a.applied) ~= "table" then
				return false
			end
			for _, id in ids do
				if a.applied[id] == nil then
					return false
				end
			end
			return true
		end
	end

	-- ── money and items into a profile ──
	local function payTo(data: any, amount: number): string
		if amount <= 0 then
			return "none"
		end
		local life = lifeOf(data)
		if life then
			life.money = (life.money or 0) + amount
			return "life"
		end
		data.marketWallet = (data.marketWallet or 0) + amount
		return "wallet"
	end
	local function giveTo(data: any, a: any, item: any, id: string): string
		local life = lifeOf(data)
		if life and items.valid(item) and items.canGive(life, item) then
			items.give(life, item)
			return "life"
		end
		table.insert(a.locker, { id = id, item = item, t = now() })
		return "locker"
	end
	-- the locker and the wallet go into the life when they can
	local function drain(data: any, a: any): { string }
		local notes = {}
		local life = lifeOf(data)
		if not life then
			return notes
		end
		for i = #a.locker, 1, -1 do
			local e = a.locker[i]
			if type(e) ~= "table" or not items.valid(e.item) then
				continue
			end
			if items.canGive(life, e.item) and items.give(life, e.item) then
				table.remove(a.locker, i)
				table.insert(notes, items.name(e.item) .. " came out of your auction locker.")
			end
		end
		if (data.marketWallet or 0) > 0 then
			life.money = (life.money or 0) + data.marketWallet
			table.insert(notes, string.format("%s from the Auction House was paid into this life.", Money.say(data.marketWallet)))
			data.marketWallet = 0
		end
		return notes
	end
	local function remember(a: any, entry: any)
		entry.t = entry.t or now()
		table.insert(a.hist, entry)
		while #a.hist > CFG.historyKeep do
			table.remove(a.hist, 1)
		end
	end

	-- what a delivery or a returned escrow says, in words
	local function n(x: any): string
		local v = math.floor(tonumber(x) or 0)
		if Forge and Forge.num then
			return Forge.num(v)
		end
		return tostring(v)
	end
	local function noteFor(e: any): string
		local name = if e.item and items.valid(e.item) then items.name(e.item) else "your listing"
		if e.why == "won" then
			if e.who then
				return string.format("You won %s for %s. %s hands it over.", name, Money.say(e.price or 0), e.who)
			end
			return string.format("You won %s for %s.", name, Money.say(e.price or 0))
		elseif e.why == "bought" then
			return string.format("You bought %s from %s for %s.", name, e.who or "somebody in the city", Money.say(e.price or 0))
		elseif e.why == "sold" then
			return string.format("SOLD%s: %s for %s. The house kept %s as its fee; %s is yours%s.", if e.who then " to " .. e.who else "", name, Money.say(e.price or 0), Money.say(e.fee or 0), Money.say((e.money or 0) - (e.dep or 0)), if (e.dep or 0) > 0 then string.format(" (and your %s deposit back)", Money.say(e.dep)) else "")
		elseif e.why == "outbid" then
			if e.who then
				return string.format("%s bid %s on %s. Your %s came back.", e.who, Money.say(e.price or 0), name, Money.say(e.money or 0))
			end
			return string.format("Outbid on %s: your %s came back.", name, Money.say(e.money or 0))
		elseif e.why == "expired" then
			return string.format("%s didn't sell. It came back to you (the house kept the %s deposit).", name, Money.say(e.dep or 0))
		elseif e.why == "unsold" then
			return string.format("Nobody in the city wanted %s at %s. It came back to you.", name, Money.say(e.price or 0))
		elseif e.why == "cancelled" then
			if e.city then
				return string.format("You took %s back.", name)
			end
			return string.format("You took %s back (the house kept the %s deposit).", name, Money.say(e.dep or 0))
		elseif e.why == "returned" then
			return string.format("%s came back to you: that listing was never made.", name)
		elseif e.why == "refunded" then
			return string.format("Your %s came back: that bid never went in.", Money.say(e.money or 0))
		elseif e.why == "quick" then
			return string.format("You sold %s to the house for %s.", name, Money.say(e.price or 0))
		elseif e.why == "gift" then
			return string.format("You gave %s to %s, and took nothing home.", Money.say(e.price or 0), e.who or "somebody")
		elseif e.why == "migrated" then
			return string.format("%s came back from the old Hunters' Market.", name)
		end
		return name
	end

	local city: any = nil -- (the city's people: City.luau and Buyers.luau, bound below)
	-- a delivery taken into the profile (the caller saves, then acks the inbox)
	local function applyDelivery(data: any, a: any, d: any): string
		-- (your own listing came back, and somebody of the city stands there with the money you said yes
		-- to: it goes to them, in this same step)
		local deal = if city and d.give ~= nil and type(d.L) == "string" and type(d.to) == "number" then city.deal(data, a, d.to, d.L, d.give, d.why, now()) else nil
		if deal then
			local dep = if type(d.dep) == "number" then math.max(0, math.floor(d.dep)) else 0
			payTo(data, deal.money + dep)
			if type(d.closes) == "string" then
				a.out[d.closes] = nil
			end
			a.applied[d.id] = now()
			local entry = { why = "sold", L = d.L, item = d.item, price = deal.price, fee = deal.fee, dep = dep, money = deal.money + dep, who = deal.who, w = deal.w, say = deal.say }
			remember(a, entry)
			return noteFor(entry)
		end
		if type(d.money) == "number" and d.money > 0 then
			payTo(data, math.floor(d.money))
		end
		if d.give ~= nil then
			giveTo(data, a, d.give, d.id)
		end
		if type(d.closes) == "string" then
			a.out[d.closes] = nil
		end
		a.applied[d.id] = now()
		local entry = { why = d.why, L = d.L, item = d.item, price = d.price, fee = d.fee, dep = d.dep, money = d.money }
		remember(a, entry)
		return noteFor(entry)
	end

	-- ── THE CITY'S PEOPLE (City.luau): their shelf lives in the player's own profile, so it is there
	-- on an empty server, and when the players' ledger can't be reached ──
	if opts.city ~= false and Content.marketFolk then
		local wear = Content.wearables and Content.wearables.Wearables
		local ctx = {
			sim = sim, items = items, Weapons = Weapons, Forge = Forge, Wearables = wear, HW = HW, folk = Content.marketFolk,
			cut = cut, payTo = payTo, giveTo = giveTo, seed = opts.citySeed, tales = Content.marketFolk.TALES,
			lookOf = function(life: any, rel: any): any
				local P = S.Engine.Party
				if P and P.lookOf then
					return P.lookOf(sim, life, rel)
				end
				local v = sim.npcProfile and sim:npcProfile(life, rel.id)
				return v and v.look
			end,
		}
		city = City.bind(ctx)
		Buyers.bind(city, ctx)
		Tales.bind(city, ctx)
	end
	ah.city = city

	-- an op the listing never took: its escrow comes back
	local function returnEscrow(data: any, a: any, opId: string, op: any): string
		local entry
		if op.k == "list" then
			giveTo(data, a, op.item, "x:" .. opId)
			if (op.dep or 0) > 0 then
				payTo(data, op.dep)
			end
			entry = { why = "returned", L = op.L, item = op.item, dep = op.dep }
		else
			payTo(data, op.a or 0)
			entry = { why = "refunded", L = op.L, item = op.item, money = op.a }
		end
		a.out[opId] = nil
		remember(a, entry)
		return noteFor(entry)
	end

	-- ── the index and its cache ──
	local cache = { list = {}, byId = {}, at = -1e9, complete = true, stale = false }
	local function cacheOld(): boolean
		local age = clock() - cache.at
		return age > CFG.browseFresh or (cache.stale and age > CFG.staleFresh)
	end
	local salesCache: { [string]: { number } } = {}
	local salesAt = -1e9
	-- (indexed: the MemoryStore took it; a listing this server made whose index write failed is
	-- in the cache all the same, but its seller's next join writes it again)
	local function cacheSet(id: string, s: any, indexed: boolean)
		local e = cache.byId[id]
		if e then
			e.v = s
			e.indexed = indexed
		else
			e = { id = id, v = s, indexed = indexed }
			table.insert(cache.list, e)
			cache.byId[id] = e
		end
	end
	local function cacheDrop(id: string)
		if cache.byId[id] then
			cache.byId[id] = nil
			for i, e in cache.list do
				if e.id == id then
					table.remove(cache.list, i)
					break
				end
			end
		end
	end
	local function refreshCache()
		if not store then
			return
		end
		local list, complete = store:indexScan(CFG.maxScan)
		if #list == 0 and not complete then
			cache.at = clock() -- (the index didn't answer: keep what we had, try again later)
			return
		end
		local byId = {}
		local keep = {}
		for _, e in list do
			if type(e.id) == "string" and type(e.v) == "table" then
				e.indexed = true
				byId[e.id] = e
				table.insert(keep, e)
			end
		end
		cache = { list = keep, byId = byId, at = clock(), complete = complete, stale = false }
	end
	local lastPing = -1e9
	local function pingIndex()
		if clock() - lastPing > 5 then
			lastPing = clock()
			store:publish({ k = "i" })
		end
	end
	local function indexLive(L: any)
		local s = Ledger.summary(L, items.code(L.item))
		cacheSet(L.id, s, store:indexPut(L.id, s, L.ends))
	end
	local function recordSale(L: any)
		if not (L and L.item and L.price and items.valid(L.item)) then
			return
		end
		local key, n = items.saleKey(L.item, L.price)
		store:salesAdd(key, n)
		local list = salesCache[key] or {}
		table.insert(list, n)
		while #list > Stores.SALES_KEEP do
			table.remove(list, 1)
		end
		salesCache[key] = list
	end
	-- the index follows the listing: live ones are in it; a finished one leaves it (and the
	-- schedule, once it's settled)
	local function afterChange(L: any)
		if L.st == "listed" then
			indexLive(L)
		else
			store:indexRemove(L.id)
			cacheDrop(L.id)
			if L.st == "settled" or L.st == "void" then
				store:scheduleRemove(L.id)
			end
		end
		pingIndex()
	end

	-- ── deliveries ──
	local wantClaim: { [number]: boolean } = {}
	local function notifyUser(uid: number)
		if sessionFor(uid) then
			wantClaim[uid] = true
		else
			store:publish({ k = "d", u = uid })
		end
	end
	-- SETTLE: what the listing owes goes into the inboxes, then the listing says so
	local function settle(L: any): any
		local due = Ledger.pending(L)
		if #due > 0 then
			local byUser: { [number]: { any } } = {}
			for _, d in due do
				if type(d.to) == "number" then
					byUser[d.to] = byUser[d.to] or {}
					table.insert(byUser[d.to], d)
				end
			end
			local made = {}
			for uid, list in byUser do
				local ok = store:update("U_" .. uid, function(old: any)
					return Ledger.inboxAdd(old, list)
				end)
				if ok then
					for _, d in list do
						table.insert(made, d.id)
					end
					notifyUser(uid)
				end
			end
			if #made > 0 then
				local ok2, v2 = store:update("L_" .. L.id, function(old: any)
					return Ledger.markDone(old, made, now())
				end)
				if ok2 and v2 then
					L = v2
				end
			end
		elseif Ledger.TERMINAL[L.st] then
			-- (everything delivered, but not marked settled: a crash between)
			local ok2, v2 = store:update("L_" .. L.id, function(old: any)
				return Ledger.markDone(old, {}, now())
			end)
			if ok2 and v2 then
				L = v2
			end
		end
		afterChange(L)
		return L
	end
	-- TOUCH: an ended listing ends (sold or expired: whoever is first), and what it owes goes out
	local function touch(id: string): (boolean, any)
		local ok, L, outcome = store:update("L_" .. id, function(old: any)
			return Ledger.expire(old, now(), cut)
		end)
		if not ok then
			return false, nil
		end
		if L == nil then
			return true, nil
		end
		if outcome == "sold" then
			recordSale(L)
		end
		if L.st == "void" then
			return true, L
		end
		return true, settle(L)
	end

	-- tell a player what came in, and keep their life screen up to date
	local function tell(player: any, session: any, notes: { string })
		if #notes == 0 then
			return
		end
		local data = session.profile.Data
		local life = lifeOf(data)
		if life and sim and S.lifeResponse then
			local report = sim.newReport()
			for _, text in notes do
				pcall(function()
					sim:push(life, report, { kind = "system", tone = "good", text = text })
				end)
			end
			local res = S.lifeResponse(session, report)
			if type(res) == "table" then
				res.toast = table.concat(notes, " ")
				res.auction = { changed = true }
				S.pushTo(player, res)
				return
			end
		end
		S.pushTo(player, { toast = table.concat(notes, " "), auction = { changed = true } })
	end

	-- CLAIM: the inbox into the profile, saved, then out of the inbox (the caller holds the lock)
	local function claim(session: any, player: any): boolean
		local data = session.profile.Data
		local a = book(data)
		local uid = player.UserId
		local ok, box = store:fresh("U_" .. uid)
		if not ok then
			return false
		end
		local list = {}
		for _, d in (type(box) == "table" and type(box.items) == "table" and box.items) or {} do
			if type(d) == "table" and type(d.id) == "string" then
				table.insert(list, d)
			end
		end
		table.sort(list, function(x, y)
			if (x.t or 0) ~= (y.t or 0) then
				return (x.t or 0) < (y.t or 0)
			end
			return x.id < y.id
		end)
		local notes, ack = {}, {}
		for _, d in list do
			if not a.applied[d.id] then
				table.insert(notes, applyDelivery(data, a, d))
			end
			table.insert(ack, d.id)
		end
		if #ack > 0 and durable(session, holdsApplied(ack)) then
			store:update("U_" .. uid, function(old: any)
				return Ledger.inboxAck(old, ack, now())
			end)
		end
		-- (applied is remembered a week, and while the inbox still has it)
		local inBox = {}
		for _, d in list do
			inBox[d.id] = true
		end
		for id, t in a.applied do
			if not inBox[id] and (type(t) ~= "number" or now() - t > CFG.appliedDays * 86400) then
				a.applied[id] = nil
			end
		end
		for _, n in drain(data, a) do
			table.insert(notes, n)
		end
		tell(player, session, notes)
		return true
	end

	-- RECONCILE: every pending op asks its listing whether it went in (and makes sure it never
	-- will if it didn't); with deep, every placed one is looked at too (an ended listing is
	-- finished, a live one is put back in the index, one the per-server store lost gives back)
	local inflight: { [string]: boolean } = {}
	local function reconcile(session: any, player: any, deep: boolean)
		local data = session.profile.Data
		local a = book(data)
		local uid = player.UserId
		local notes = {}
		for opId, op in table.clone(a.out) do
			if inflight[opId] or type(op) ~= "table" or type(op.L) ~= "string" then
				continue
			end
			local isList = op.k == "list"
			local function voidIt(): (boolean, any, any)
				if isList then
					return store:update("L_" .. op.L, function(old: any)
						return Ledger.voidIfMissing(old, op.L, uid, now())
					end)
				end
				return store:update("L_" .. op.L, function(old: any)
					return Ledger.voidBid(old, opId, op.L, now())
				end)
			end
			if op.st == "pending" and now() - (op.t or 0) >= CFG.pendingGrace then
				local ok, L, outcome = voidIt()
				if ok then
					if outcome == "void" then
						table.insert(notes, returnEscrow(data, a, opId, op))
					else
						op.st = "placed"
						if L and L.st ~= "void" then
							if isList and L.st == "listed" then
								store:schedulePut(L.id, L.ends)
							end
							settle(L)
						end
					end
				end
			elseif op.st == "placed" and deep then
				local ok, L = store:get("L_" .. op.L)
				if ok then
					if L == nil or L.st == "void" then
						local ok2, _, outcome = voidIt()
						if ok2 and outcome == "void" then
							table.insert(notes, returnEscrow(data, a, opId, op))
						end
					elseif Ledger.TERMINAL[L.st] or (L.st == "listed" and now() >= L.ends) then
						touch(L.id)
					elseif L.st == "listed" and isList then
						-- (the index lost it, or never had it: put it back)
						local e = cache.byId[L.id]
						if not (e and e.indexed) then
							indexLive(L)
							store:schedulePut(L.id, L.ends)
							pingIndex()
						end
					end
				end
			end
		end
		tell(player, session, notes)
	end

	-- the old per-server market's escrow comes home (into the locker: one profile, one save)
	local function migrate(data: any, a: any)
		local old = data.marketEscrow
		if type(old) == "table" and #old > 0 then
			for i, gear in old do
				if type(gear) == "string" then
					local item = { k = "w", g = gear }
					table.insert(a.locker, { id = "m:" .. i .. ":" .. gear, item = item, t = now() })
					remember(a, { why = "migrated", item = item })
				end
			end
		end
		data.marketEscrow = nil
	end

	-- the first time a session is seen: the old escrow, the inbox, the pending ops, the wallet
	local joined = setmetatable({}, { __mode = "k" })
	local userState: { [number]: any } = {}
	local function stateOf(uid: number): any
		local st = userState[uid]
		if not st then
			st = { lastClaim = -1e9, lastAct = -1e9 }
			userState[uid] = st
		end
		return st
	end
	local function join(player: any, session: any)
		if joined[session] then
			return
		end
		joined[session] = true
		local uid = player.UserId
		if not lock(uid, true) then
			joined[session] = nil
			return
		end
		pcall(function()
			local data = session.profile.Data
			local a = book(data)
			migrate(data, a)
			if store then
				claim(session, player)
				stateOf(uid).lastClaim = clock()
				reconcile(session, player, true)
			end
			tell(player, session, drain(data, a))
		end)
		unlock(uid)
	end
	ah.join = join

	-- claims for the players on this server a step just paid (the acting player's own inline)
	local function deliverLocal(actor: any, actorSession: any)
		for uid in table.clone(wantClaim) do
			local s, p = sessionFor(uid)
			if not s then
				wantClaim[uid] = nil
			elseif uid == actor.UserId then
				wantClaim[uid] = nil
				claim(actorSession, actor)
				stateOf(uid).lastClaim = clock()
			elseif lock(uid, false) then
				wantClaim[uid] = nil
				pcall(claim, s, p)
				stateOf(uid).lastClaim = clock()
				unlock(uid)
			end
		end
	end

	-- ── the views ──
	local function rowOf(id: string, s: any, uid: number, extra: any?): any?
		local item = items.fromCode(s.g, s.q)
		if not item then
			return nil
		end
		local v = items.view(item)
		v.id = id
		v.mode = if s.m == "a" then "auction" else "fixed"
		v.price = s.p
		v.minBid = s.mb
		v.buyout = if type(s.b) == "number" and s.b > 0 then s.b else nil
		v.ends = s.e
		v.left = math.max(0, (s.e or 0) - now())
		v.made = s.c
		v.bids = s.k or 0
		v.seller = s.n
		v.sellerId = if type(s.s) == "number" and s.s > 0 then s.s else nil -- (their picture)
		v.mine = s.s == uid
		v.leading = s.h == uid and uid ~= 0
		-- (the detail view's chart: where it started, and the last bids)
		v.start = s.st
		v.history = if type(s.bh) == "table" then s.bh else nil
		-- (put up by somebody of the city: who, and why)
		if extra then
			v.city = true
			v.who = extra.who
			v.seller = extra.who and extra.who.name
			v.leading = extra.leading
			v.by = extra.by
			v.full = extra.full
			v.haggle = extra.haggle
			v.tale = extra.tale -- (it comes with a story, and a question)
			v.people = extra.people -- (who bids: their faces)
			if extra.sale then
				-- (yours: the city is bidding on it. gets: what is left for you after the fee)
				v.sale, v.gets, v.low, v.last = true, extra.gets, extra.low, extra.last
				v.canCancel = v.bids == 0
				v.status = "live"
			end
		end
		return v
	end

	local SORTS = { price = true, price_desc = true, ending = true, newest = true, you = true } -- (you: what helps you most, first)
	local FROM = { city = true, players = true }
	local KINDS = { weapon = true, crystals = true, cores = true, accessory = true } -- (builds) accessory: a wearable
	-- a search from a client, checked
	local function query(raw: any): any
		local q = { sort = "ending", page = 1 }
		if type(raw) ~= "table" then
			return q
		end
		-- (an action carries the search it was made from, so its answer shows the same page)
		if type(raw.query) == "table" then
			raw = raw.query
		end
		if KINDS[raw.kind] then
			q.kind = raw.kind
		end
		if type(raw.class) == "string" and Weapons.CLASS_NAMES[raw.class] then
			q.class = raw.class
		end
		if type(raw.family) == "string" and Weapons.FAMILIES[raw.family] then
			q.family = raw.family
		end
		local g = int(raw.grade)
		if g and g >= 1 and g <= 6 then
			q.grade = g
		end
		local st = int(raw.stars)
		if st and st >= 1 and st <= 3 then
			q.stars = st
		end
		if type(raw.shiny) == "boolean" then
			q.shiny = raw.shiny
		end
		if type(raw.enchant) == "string" and Weapons.Enchants.byId[raw.enchant] then
			q.enchant = raw.enchant
		end
		if type(raw.element) == "string" and Weapons.ELEMENTS[raw.element] then
			q.element = raw.element
		end
		local mn, mx = int(raw.min), int(raw.max)
		if mn and mn > 0 then
			q.min = mn
		end
		if mx and mx > 0 then
			q.max = mx
		end
		if SORTS[raw.sort] then
			q.sort = raw.sort
		end
		local pg = int(raw.page)
		if pg and pg >= 1 and pg <= 1000 then
			q.page = pg
		end
		q.mine = raw.mine == true
		if FROM[raw.from] then
			q.from = raw.from
		end
		return q
	end

	-- WHAT A THING DOES FOR YOU, against what you hold or wear: { up = +12 | -3 | 0, own = "none"
	-- (you have nothing on there) or "room" (for a second ring), no = "For a Mage" }. The cards say
	-- it, and the order "you" goes by it
	local function fitter(life: any?): (any) -> any
		if not life then
			return function()
				return {}
			end
		end
		local class: string? = nil
		for _, c in Weapons.CLASSES do
			if life.flags and life.flags["class_" .. c] then
				class = c
			end
		end
		local hold = life.gear and life.gear.weapon
		local mine = if type(hold) == "string" and Weapons.parse(hold) then items.facts({ k = "w", g = hold }).power else 0
		local wear = Content.wearables
		local scores: { [string]: number } = {}
		local function scoreOf(id: string): number
			if scores[id] == nil then
				local w = wear and wear.find and wear.find(id)
				local ok, n = pcall(function()
					return wear.score(life, w)
				end)
				scores[id] = if w and ok and type(n) == "number" then n else 0
			end
			return scores[id]
		end
		return function(item: any): any
			if item.k == "w" then
				local f = items.facts(item)
				if class and f.class ~= class then
					return { no = "For a " .. Weapons.CLASS_NAMES[f.class] }
				end
				return { up = math.floor(f.power - mine + 0.5), own = if mine == 0 then "none" else nil }
			elseif item.k == "a" and wear and wear.find then
				local w = wear.find(item.g)
				if not w then
					return {}
				end
				local okWear, why = wear.canWear(sim, life, w)
				if w.class and w.class ~= "any" and class and w.class ~= class then
					return { no = "For a " .. (Weapons.CLASS_NAMES[w.class] or w.class) }
				elseif not okWear then
					return { no = why or "Not yet" }
				end
				local slot, free = wear.slotFor(life, w)
				if free then
					-- (nothing on there at all, or room for a second ring)
					local one = false
					for s2, id in life.gear or {} do
						local on = s2 ~= "weapon" and type(id) == "string" and wear.find(id)
						one = one or (on ~= nil and on ~= false and on.slot == w.slot)
					end
					return { up = math.max(1, math.floor(scoreOf(item.g) + 0.5)), own = if one then "room" else "none" }
				end
				-- (of two rings, the one it would take the place of: the weaker)
				local worst = math.huge
				for s2, id in life.gear or {} do
					local on = type(id) == "string" and wear.find(id)
					if on and on.slot == w.slot then
						worst = math.min(worst, scoreOf(id))
					end
				end
				local _ = slot
				return { up = math.floor(scoreOf(item.g) - (if worst == math.huge then 0 else worst) + 0.5) }
			end
			return {}
		end
	end

	-- (theirs: the city's shelf, as the same kind of entries; life: whose eyes the order is for)
	local function browse(q: any, uid: number, theirs: { any }?, life: any?): any
		local t = now()
		local found = {}
		local fitOf = fitter(life)
		local counts = { all = 0, city = 0, players = 0 }
		local function look(e: any)
			local s = e.v
			if type(s) == "table" and type(s.e) == "number" and s.e > t and type(s.p) == "number" then
				local item = items.fromCode(s.g, s.q)
				if item and items.matches(items.facts(item), q) and (not q.min or s.p >= q.min) and (not q.max or s.p <= q.max) and (not q.mine or s.s == uid) then
					local from = if e.city then "city" else "players"
					counts.all += 1
					counts[from] += 1
					if not q.from or q.from == from then
						table.insert(found, e)
					end
				end
			end
		end
		for _, e in cache.list do
			look(e)
		end
		for _, e in theirs or {} do
			look(e)
		end
		local sort = q.sort
		local rank: { [any]: number } = {}
		if sort == "you" then
			local money = life and life.money or 0
			for _, e in found do
				local s = e.v
				local item = items.fromCode(s.g, s.q)
				local fit = fitOf(item)
				local n = 0
				if fit.no then
					n -= 60
				elseif fit.up and fit.up > 0 then
					n += 60 + math.min(40, fit.up)
				elseif fit.up then
					n += math.max(-20, fit.up / 2)
				else
					n += 25 -- (materials: always some use)
				end
				local cost = s.mb or s.p
				if cost <= money then
					n += 45
				elseif cost > money * 6 then
					n -= 15
				end
				if s.m ~= "a" then
					n += math.clamp((items.worth(item) / math.max(1, s.p) - 1) * 60, -15, 15)
				end
				if e.city and (e.city.sale or e.city.tale) then
					n += 200 -- (your own, with people bidding on it this minute; or they came to talk to you)
				elseif not e.city then
					n += 30 -- (another player's: they are rarer, and somebody is waiting for the money)
				elseif s.h == uid or (e.city and e.city.leading) then
					n += 40
				end
				rank[e] = n
			end
		end
		table.sort(found, function(x, y)
			local a, b = x.v, y.v
			if sort == "you" and rank[x] ~= rank[y] then
				return rank[x] > rank[y]
			elseif sort == "price" and a.p ~= b.p then
				return a.p < b.p
			elseif sort == "price_desc" and a.p ~= b.p then
				return a.p > b.p
			elseif sort == "newest" and a.c ~= b.c then
				return (a.c or 0) > (b.c or 0)
			elseif a.e ~= b.e then
				return a.e < b.e
			end
			return x.id < y.id
		end)
		local per = CFG.pageSize
		local pages = math.max(1, math.ceil(#found / per))
		local page = math.clamp(q.page or 1, 1, pages)
		local rows = {}
		for i = (page - 1) * per + 1, math.min(#found, page * per) do
			local e = found[i]
			local r = rowOf(e.id, e.v, uid, e.city)
			if r then
				r.fit = fitOf(items.fromCode(e.v.g, e.v.q))
				table.insert(rows, r)
			end
		end
		-- (the first look, nothing asked for: the one thing that would help you most, and the auctions
		-- that end first, of everything there is)
		local pick, ending = nil, nil
		local tale = nil -- (somebody with a story is here: they come first)
		if page == 1 and theirs and not (q.kind or q.class or q.family or q.grade or q.stars or q.enchant or q.element or q.min or q.max or q.from or q.mine) and q.shiny == nil then
			local money = life and life.money or 0
			local best, bestN = nil, 0
			local other = nil -- (nothing helps, or nothing can be paid: the first that isn't yours)
			local auctions = {}
			for _, e in found do
				local s = e.v
				local item = items.fromCode(s.g, s.q)
				local mine = s.s == uid and uid ~= 0 or s.h == uid and uid ~= 0 or (e.city and e.city.leading)
				local cost = s.mb or s.p
				if e.city and e.city.tale then
					tale = rowOf(e.id, s, uid, e.city)
					if tale then
						tale.fit = fitOf(item)
					end
					continue
				end
				if s.m == "a" and s.s ~= uid then
					table.insert(auctions, e)
				end
				if not mine and not other then
					other = e
				end
				if not mine and cost <= money and item.k ~= "c" and item.k ~= "o" then
					local up = fitOf(item).up
					local n = (if up and up > 0 then 100 + math.min(80, up) else 10) - cost / math.max(1, money) * 30 + (if s.m == "a" then 0 else 15)
					if n > bestN then
						best, bestN = e, n
					end
				end
			end
			pick = best or other
			table.sort(auctions, function(x, y)
				return x.v.e < y.v.e
			end)
			ending = {}
			for i = 1, math.min(6, #auctions) do
				local r = rowOf(auctions[i].id, auctions[i].v, uid, auctions[i].city)
				if r then
					r.fit = fitOf(items.fromCode(auctions[i].v.g, auctions[i].v.q))
					table.insert(ending, r)
				end
			end
			if pick then
				local e = pick
				pick = rowOf(e.id, e.v, uid, e.city)
				if pick then
					pick.fit = fitOf(items.fromCode(e.v.g, e.v.q))
				end
			end
		end
		return { rows = rows, page = page, pages = pages, total = #found, sort = sort, query = q, searchable = cache.complete, counts = counts, pick = pick, ending = ending, tale = tale }
	end

	-- what to put in the price box: its worth, or what it has sold for lately (once there are a
	-- few sales to go on: one odd sale doesn't move it)
	local function suggest(item: any): any
		local key = items.saleKey(item, 1)
		local sales = salesCache[key] or {}
		local recent = items.fromSales(item, sales)
		local worth = items.worth(item)
		return { worth = worth, recent = recent, sales = #sales, prefill = if recent and #sales >= 3 then recent else worth }
	end
	local function sellables(life: any?, uid: number, a: any): any
		-- (people: who might want each of them, { [key] = name, job, face })
		local out = { weapons = {}, accessories = {}, crystals = 0, cores = { 0, 0, 0, 0, 0, 0 }, crystalSuggest = nil, coreSuggest = {}, people = {} }
		if not life then
			return out
		end
		local fitOf = fitter(life)
		-- (the city's people: { from = the lowest price to put on it, most = the most anybody there pays,
		-- keep, top = the same after the fee, who = the key of somebody who wants it, say = why })
		local function town(item: any, quick: number): any
			local most = if city then city.ceil(item) else 0
			if most < 1 then
				return nil
			end
			local from = city.saleFrom(item, quick)
			local who, say = city.wantedBy(life, uid, item, now(), out.people)
			return { from = from, most = most, keep = select(2, cut(from)), top = select(2, cut(most)), who = who, say = say }
		end
		-- (what you'd never miss: not for your class, one too many, or weaker than what you have on)
		local copies: { [string]: number } = {}
		for _, id in (life.stash or {}) do
			copies[id] = (copies[id] or 0) + 1
		end
		for _, id in (if type(life.wardrobe) == "table" then life.wardrobe else {}) do
			copies[id] = (copies[id] or 0) + 1
		end
		for _, id in life.gear or {} do
			if type(id) == "string" then
				copies[id] = (copies[id] or 0) + 1
			end
		end
		local function spare(item: any, worn: boolean): string?
			if worn then
				return nil
			end
			local f = fitOf(item)
			if f.no and string.sub(f.no, 1, 6) == "For a " then
				return f.no
			elseif (copies[item.g] or 0) > 1 then
				return "You have two of it"
			elseif f.up and f.up <= 0 and not f.own then
				return if item.k == "w" then "You fight with a better one" else "You wear a better one"
			end
			return nil
		end
		-- (you said you'd never sell it: to whom. You're told before you do, not after)
		local function promised(item: any): string?
			return if city and city.promised then city.promised(a.city, life, item) else nil
		end
		local function add(gearId: any, equipped: boolean)
			if type(gearId) == "string" and Weapons.parse(gearId) and Content.gear[gearId] then
				local item = { k = "w", g = gearId }
				local v = items.view(item)
				v.equipped = equipped
				if Content.gear[gearId].keep then
					-- (nobody's to sell: it isn't in the list. In the hand it is still what the others are held against)
					out.held = if equipped then v else out.held
					return
				end
				v.suggest = suggest(item)
				v.value = v.suggest.prefill
				v.quick = ah.quickPrice(item) -- (SELL NOW: what the house pays on the spot)
				v.town = town(item, v.quick)
				v.spare = spare(item, equipped)
				v.promise = promised(item)
				v.fit = if equipped then nil else fitOf(item) -- (just bought: EQUIP asks for it, AuctionUI showBought)
				table.insert(out.weapons, v)
			end
		end
		add(life.gear and life.gear.weapon, true)
		for _, id in life.stash or {} do
			add(id, false)
		end
		-- (builds) wearables: the wardrobe's, then what's worn
		local function addWear(id: any, worn: boolean)
			local item = { k = "a", g = id }
			if items.valid(item) then
				local v = items.view(item)
				v.equipped = worn
				v.suggest = suggest(item)
				v.value = v.suggest.prefill
				v.quick = ah.quickPrice(item)
				v.town = town(item, v.quick)
				v.spare = spare(item, worn)
				v.promise = promised(item)
				v.fit = if worn then nil else fitOf(item)
				table.insert(out.accessories, v)
			end
		end
		for _, id in (if type(life.wardrobe) == "table" then life.wardrobe else {}) do
			addWear(id, false)
		end
		for slot, id in life.gear or {} do
			if slot ~= "weapon" and type(id) == "string" and (string.sub(id, 1, 3) == "wr_" or string.sub(id, 1, 3) == "jr_") then
				addWear(id, true)
			end
		end
		local m = (Forge and Forge.mats(life)) or life.mats or { crystals = 0, cores = {} }
		out.crystals = m.crystals or 0
		out.crystalSuggest = suggest({ k = "c", q = 1 })
		-- (SELL NOW for materials: all of them at once, up to what one sale takes)
		out.crystalsQuick = if out.crystals > 0 then ah.quickPrice({ k = "c", q = math.min(out.crystals, Items.MAX_CRYSTALS) }) else nil
		-- (for a hundred of them, and ten cores: the screen works out the rest; the server decides)
		out.crystalsTown = town({ k = "c", q = 100 }, ah.quickPrice({ k = "c", q = 100 }))
		out.coresTown = {}
		out.coresQuick = {}
		for r = 1, 6 do
			out.cores[r] = (m.cores and m.cores[r]) or 0
			out.coreSuggest[r] = suggest({ k = "o", r = r, q = 1 })
			out.coresTown[r] = town({ k = "o", r = r, q = 10 }, ah.quickPrice({ k = "o", r = r, q = 10 })) or false
			out.coresQuick[r] = if out.cores[r] > 0 then ah.quickPrice({ k = "o", r = r, q = math.min(out.cores[r], Items.MAX_CORES) }) else 0
		end
		return out
	end

	local function opRow(opId: string, op: any, uid: number, data: any?, a: any?): any
		local e = cache.byId[op.L]
		local row = e and type(e.v) == "table" and rowOf(op.L, e.v, uid)
		if not row then
			row = if items.valid(op.item) then items.view(op.item) else { kind = "weapon", name = "?", enchants = {} }
			row.id = op.L
			row.mode = op.mode
			row.price = if op.k == "bid" then op.a else op.start
			row.buyout = op.buyout
			row.bids = nil
			row.left = nil
		end
		row.op = opId
		row.status = if store == nil then "waiting" elseif op.st == "pending" then "pending" elseif e then "live" else "ending"
		if op.k == "bid" then
			row.myBid = op.a
		else
			row.deposit = op.dep
			row.canCancel = op.st == "placed" and (row.bids or 0) == 0 and row.status == "live"
			-- (somebody of the city wants it: who, what they pay, what is left for you)
			if city and data and a and row.canCancel and items.valid(op.item) then
				local ask = city.askOn(data, a, uid, op.L, now())
				if ask then
					ask.line = city.askLine(data, a, uid, op.L, op.item, now())
					ask.gets += op.dep or 0
					row.ask = ask
				end
			end
		end
		return row
	end
	-- your listings that somebody of the city could ask about
	local function upsOf(a: any): { any }
		local out = {}
		for _, op in a.out do
			if type(op) == "table" and op.k == "list" and op.st == "placed" and type(op.L) == "string" and items.valid(op.item) then
				local e = cache.byId[op.L]
				local v = e and e.v
				table.insert(out, { id = op.L, item = op.item, price = if op.mode == "auction" then nil else op.start, bids = if type(v) == "table" then v.k or 0 else 0, quick = ah.quickPrice(op.item) })
			end
		end
		return out
	end

	local function historyView(a: any, life: any): { any }
		local out = {}
		for i = #a.hist, 1, -1 do
			local h = a.hist[i]
			if type(h) == "table" then
				-- (sold to somebody of the city: their face and what they said, for the newest few)
				local by = nil
				if city and h.why == "sold" and type(h.w) == "string" and #a.hist - i < 6 then
					local p = city.person(life, h.w)
					by = { name = h.who, say = h.say, look = p and p.look, age = p and p.age, job = p and p.job }
				end
				table.insert(out, { by = by, why = h.why, t = h.t, ago = math.max(0, now() - (h.t or now())), text = noteFor(h), item = if h.item and items.valid(h.item) then items.view(h.item) else nil, price = h.price, fee = h.fee, money = h.money })
			end
		end
		return out
	end

	local catalogCache = nil
	local function catalog(): any
		if catalogCache then
			return catalogCache
		end
		local families = {}
		for _, cls in Weapons.CLASSES do
			families[cls] = {}
		end
		for _, id in Weapons.FAMILY_ORDER do
			local f = Weapons.FAMILIES[id]
			if f and families[f.class] then
				table.insert(families[f.class], { id = id, name = f.name })
			end
		end
		local enchants = {}
		for _, e in Weapons.Enchants.LIST do
			table.insert(enchants, { id = e.id, name = e.name, color = e.color })
		end
		local elements = {}
		for _, el in Weapons.ELEMENT_LIST do
			if el ~= "none" then
				local d = Weapons.ELEMENTS[el]
				table.insert(elements, { id = el, name = d.name, color = d.color })
			end
		end
		local classes = {}
		for _, cls in Weapons.CLASSES do
			table.insert(classes, { id = cls, name = Weapons.CLASS_NAMES[cls] })
		end
		catalogCache = { classes = classes, families = families, enchants = enchants, elements = elements, grades = Weapons.GRADES }
		return catalogCache
	end

	local function view(player: any, session: any, raw: any?): any
		local data = session.profile.Data
		local a = book(data)
		local life = lifeOf(data)
		local uid = player.UserId
		local q = query(raw)
		local listed, bidding, held = {}, {}, 0
		local nList, nBid = 0, 0
		for opId, op in a.out do
			if type(op) == "table" then
				if op.k == "list" then
					nList += 1
					held += op.dep or 0
					table.insert(listed, opRow(opId, op, uid, data, a))
				elseif op.k == "bid" then
					nBid += 1
					held += op.a or 0
					table.insert(bidding, opRow(opId, op, uid))
				end
			end
		end
		-- (a bid beaten while the auction runs on: its money is back, and it can be raised)
		local bidOn = {}
		for _, r in bidding do
			bidOn[r.id] = true
		end
		for i = #a.hist, math.max(1, #a.hist - 20), -1 do
			local h = a.hist[i]
			local e = type(h) == "table" and h.why == "outbid" and type(h.L) == "string" and not bidOn[h.L] and cache.byId[h.L]
			if e and type(e.v) == "table" and (e.v.e or 0) > now() then
				local r = rowOf(h.L, e.v, uid)
				if r then
					bidOn[h.L] = true
					r.status = "live"
					r.myBid = h.money
					r.outbid = true
					table.insert(bidding, r)
				end
			end
		end
		local function byLeft(x: any, y: any): boolean
			if (x.left or 1e12) ~= (y.left or 1e12) then
				return (x.left or 1e12) < (y.left or 1e12)
			end
			return tostring(x.id) < tostring(y.id)
		end
		-- (the city's own shelf: what's up there, and your bids on it; and what you have up with them)
		local theirs = nil
		local nCity, asks = 0, 0
		for _, r in listed do
			asks += if r.ask then 1 else 0
		end
		if city then
			theirs = city.entries(data, a, uid, now())
			local sales = city.saleEntries(data, a, uid, now())
			nCity = #sales
			for _, e in sales do
				table.insert(theirs, e)
				local r = rowOf(e.id, e.v, uid, e.city)
				if r then
					table.insert(listed, r)
				end
			end
			for _, e in theirs do
				if e.city.mine or e.city.was then
					local r = rowOf(e.id, e.v, uid, e.city)
					if r then
						r.status = "live"
						r.myBid = e.city.mine or e.city.was
						r.outbid = e.city.mine == nil or nil
						held += e.city.mine or 0
						if e.city.mine then
							nBid += 1
						end
						table.insert(bidding, r)
					end
				end
			end
		end
		table.sort(listed, byLeft)
		table.sort(bidding, byLeft)
		local found = browse(q, uid, theirs, life)
		local sell = sellables(life, uid, a)
		local locker = {}
		for _, e in a.locker do
			if type(e) == "table" and items.valid(e.item) then
				table.insert(locker, items.view(e.item))
			end
		end
		return {
			mode = mode,
			-- (the players' ledger can't be reached: the city's people still trade, and SELL NOW still pays)
			closed = store == nil or nil,
			city = city ~= nil or nil,
			worldwide = mode == "worldwide",
			alive = life ~= nil,
			money = if life then math.floor(life.money or 0) else 0,
			wallet = data.marketWallet or 0,
			held = held,
			fee = FEE,
			deposit = Items.DEPOSIT,
			increment = Ledger.INCREMENT,
			snipe = Ledger.SNIPE,
			hours = CFG.hours,
			maxPrice = CFG.maxPrice,
			limits = { listings = CFG.maxListings, bids = CFG.maxBids, listed = nList, bidding = nBid, city = if city then Buyers.CONFIG.sales else 0, selling = nCity },
			asks = asks,
			browse = found,
			listings = found.rows, -- (the old market's name for what's for sale)
			sellables = sell,
			mine = sell.weapons, -- (the old market's name for your weapons)
			myListings = listed,
			myBids = bidding,
			history = historyView(a, life),
			locker = locker,
			odds = Weapons.ODDS,
			catalog = if type(raw) == "table" and raw.catalog then catalog() else nil,
			searchable = store ~= nil and store.services and store.services.index ~= nil,
		}
	end
	ah.view = view

	local CLOSED = "The Auction House can't reach Roblox's stores right now. Nothing of yours is lost: try again in a minute."

	-- the write limits, per player
	-- a write every couple of seconds, a dozen a minute, a player (the DataStore's budget is the
	-- server's, shared with every save)
	local function tooSoon(uid: number): boolean
		local st = stateOf(uid)
		local t = clock()
		if t - st.lastAct < CFG.actionGap then
			return true
		end
		st.recent = st.recent or {}
		while #st.recent > 0 and t - st.recent[1] >= 60 do
			table.remove(st.recent, 1)
		end
		if #st.recent >= CFG.actionsPerMinute then
			return true
		end
		table.insert(st.recent, t)
		st.lastAct = t
		return false
	end

	local function reply(player: any, session: any, extra: any, payload: any?): any
		extra.market = view(player, session, payload)
		return extra
	end

	-- ── SELL ──
	function ah.sell(player: any, session: any, payload: any): any
		if not store then
			return { ok = false, error = CLOSED }
		end
		local data = session.profile.Data
		local life = lifeOf(data)
		if not life then
			return { ok = false, error = "You need a living life to sell from." }
		end
		if type(payload) ~= "table" then
			return { ok = false, error = "Pick something to sell." }
		end
		local item, why = items.fromRequest(payload.item or payload)
		if not item then
			return { ok = false, error = why }
		end
		local auction = payload.mode == "auction"
		local price = int(payload.price)
		if not price or price < 1 or price > CFG.maxPrice then
			return { ok = false, error = "Pick a price between 1 million and 10 trillion won." }
		end
		local buyout = nil
		if auction then
			local b = int(payload.buyout)
			if b and b > 0 then
				if b <= price or b > CFG.maxPrice then
					return { ok = false, error = "A buyout has to be more than the starting bid (and at most 10,000,000)." }
				end
				buyout = b
			end
		end
		local hours = int(payload.hours)
		if not hours or not table.find(CFG.hours, hours) then
			hours = if auction then CFG.auctionHours else CFG.fixedHours
		end
		local uid = player.UserId
		local a = book(data)
		local n = 0
		for _, op in a.out do
			if type(op) == "table" and op.k == "list" then
				n += 1
			end
		end
		if n >= CFG.maxListings then
			return { ok = false, error = string.format("You can have %d listings up at once.", CFG.maxListings) }
		end
		local has, whyNot = items.has(life, item)
		if not has then
			return { ok = false, error = whyNot }
		end
		local dep = items.deposit(item, hours)
		if (life.money or 0) < dep then
			return { ok = false, error = string.format("The listing deposit is %s (you get it back when it sells).", Money.say(dep)) }
		end
		if tooSoon(uid) then
			return { ok = false, error = "One moment..." }
		end
		if not lock(uid, true) then
			return { ok = false, error = "Still working on your last move." }
		end
		-- (the lock may have waited: look again, then take it)
		life = lifeOf(data)
		if not life or not items.has(life, item) or (life.money or 0) < dep or not items.take(life, item) then
			unlock(uid)
			return reply(player, session, { ok = false, error = "That changed while you waited. Look again." }, payload)
		end
		-- 1) out of the life, into escrow
		local id = newId("L")
		life.money -= dep
		local op = { k = "list", L = id, item = item, dep = dep, st = "pending", t = now(), mode = if auction then "auction" else "fixed", start = price, buyout = if auction then buyout else price, hours = hours }
		a.out[id] = op
		inflight[id] = true
		-- 2) the save that makes it real
		if not durable(session, holdsOp(id)) then
			a.out[id] = nil
			giveTo(data, a, item, "x:" .. id)
			payTo(data, dep)
			inflight[id] = nil
			unlock(uid)
			return reply(player, session, { ok = false, error = "Your save didn't answer, so nothing was listed. Try again in a moment." }, payload)
		end
		-- 3) the listing, made once
		local L = Ledger.newListing({ id = id, seller = uid, sname = player.DisplayName, item = item, mode = op.mode, start = price, buyout = buyout, dep = dep, now = now(), hours = hours })
		local ok, value, outcome = store:update("L_" .. id, function(old: any)
			return Ledger.create(old, L)
		end)
		inflight[id] = nil
		local res
		if ok and (outcome == "created" or outcome == "exists") then
			op.st = "placed"
			if city and city.gone then
				city.gone(data, a, uid, item, now())
			end
			store:schedulePut(id, (value or L).ends)
			indexLive(value or L)
			pingIndex()
			local name = items.name(item)
			res = { ok = true, listing = id, toast = string.format("Listed: %s. It's in the Auction House on every server%s.", name, if auction then string.format(" for %d hours", hours) else "") }
			for p in S.sessions do
				if p ~= player then
					S.pushTo(p, { toast = string.format("AUCTION HOUSE: %s listed %s.", player.DisplayName, name) })
				end
			end
			if life.alive and S.lifeResponse then
				S.pushTo(player, S.lifeResponse(session, sim.newReport()))
			end
		elseif ok then
			-- (a tombstone got there first: it was never listed)
			tell(player, session, { returnEscrow(data, a, id, op) })
			res = { ok = false, error = "That listing couldn't be made. Your item is back." }
		else
			res = { ok = false, error = "The Auction House is slow to answer. Your item is safe: it's listed, or it comes back to you shortly." }
		end
		unlock(uid)
		return reply(player, session, res, payload)
	end

	-- ── SELL NOW (the quick sale): the house buys it on the spot for QUICK_SHARE of its worth.
	-- No listing, no wait, no deposit, no other player: it leaves the life and the money comes
	-- in, in one step on this server's own profile (nothing to settle anywhere else).
	local QUICK_SHARE = 0.5
	ah.QUICK_SHARE = QUICK_SHARE
	function ah.quickPrice(item: any): number
		local n = math.floor(items.worth(item) * QUICK_SHARE)
		-- (a Shiny one forged up is worth far more than it takes to make: SELL NOW never pays over that,
		-- or a rich smith could buy, forge and sell all day. City.source)
		if city then
			n = math.min(n, city.source(item) - 1)
		end
		return math.max(1, n)
	end
	function ah.quickSell(player: any, session: any, payload: any): any
		local data = session.profile.Data
		local life = lifeOf(data)
		if not life or not life.alive then
			return { ok = false, error = "You need a living life to sell from." }
		end
		if type(payload) ~= "table" then
			return { ok = false, error = "Pick something to sell." }
		end
		local item, why = items.fromRequest(payload.item or payload)
		if not item then
			return { ok = false, error = why }
		end
		local has, whyNot = items.has(life, item)
		if not has then
			return { ok = false, error = whyNot }
		end
		local uid = player.UserId
		if tooSoon(uid) then
			return { ok = false, error = "One moment..." }
		end
		if not lock(uid, true) then
			return { ok = false, error = "Still working on your last move." }
		end
		life = lifeOf(data)
		local pay = ah.quickPrice(item)
		if not life or not items.has(life, item) or not items.take(life, item) then
			unlock(uid)
			return reply(player, session, { ok = false, error = "That changed while you waited. Look again." }, payload)
		end
		life.money = (life.money or 0) + pay
		remember(book(data), { why = "quick", item = item, price = pay, money = pay })
		if city and city.gone then
			city.gone(data, book(data), uid, item, now()) -- (had you promised to keep it?)
		end
		unlock(uid)
		if S.lifeResponse then
			S.pushTo(player, S.lifeResponse(session, sim.newReport()))
		end
		return reply(player, session, { ok = true, sold = pay, toast = string.format("Sold %s for %s.", items.name(item), Money.say(pay)) }, payload)
	end

	-- ── WITH THE CITY: its people bid on it, now (Buyers.luau; all of it in this profile: no store) ──
	local citySoon: (uid: number) -> boolean = nil :: any
	function ah.citySale(player: any, session: any, payload: any): any
		if not city then
			return { ok = false, error = CLOSED }
		end
		if type(payload) ~= "table" then
			return { ok = false, error = "Pick something to sell." }
		end
		local item, why = items.fromRequest(payload.item or payload)
		if not item then
			return { ok = false, error = why }
		end
		local uid = player.UserId
		if citySoon(uid) then
			return { ok = false, error = "One moment..." }
		end
		if not lock(uid, true) then
			return { ok = false, error = "Still working on your last move." }
		end
		local data = session.profile.Data
		local r = city.sellTo(data, book(data), uid, item, int(payload.low), ah.quickPrice(item), now())
		local res
		if r.ok then
			stateOf(uid).cityLook = clock()
			if city.gone then
				city.gone(data, book(data), uid, item, now())
			end
			res = { ok = true, sale = r.id }
			if S.lifeResponse then
				S.pushTo(player, S.lifeResponse(session, sim.newReport()))
			end
		else
			res = { ok = false, error = if r.most then string.format("The most anybody in the city pays for it is %s. Ask less, or sell it to players.", Money.say(r.most)) else r.error }
		end
		unlock(uid)
		return reply(player, session, res, payload)
	end

	-- ── BID and BUY ──
	local REFUSED = {
		missing = "That listing is gone.",
		void = "That bid can't go in.",
		closed = "Too late: that listing has ended.",
		own = "That's your own listing.",
		full = "That auction has all the bids it takes: buy it out, or wait for the end.",
		price = "That listing's price changed. Look again.",
		fixed = "That one is a fixed price: BUY it.",
		leading = "You're already the highest bidder.",
		over = "That's the buyout or more: BUY it out instead.",
	}
	-- the city's people: their things are in this profile, so a deal is one step on this server.
	-- (its own small limit: nothing here asks a DataStore for anything)
	citySoon = function(uid: number): boolean
		local st = stateOf(uid)
		local t = clock()
		if t - (st.cityAct or -1e9) < 0.35 then
			return true
		end
		st.cityAct = t
		return false
	end
	local function cityDeal(player: any, session: any, payload: any, what: string): any
		local data = session.profile.Data
		local a = book(data)
		local uid = player.UserId
		if citySoon(uid) then
			return { ok = false, error = "One moment..." }
		end
		if not lock(uid, true) then
			return { ok = false, error = "Still working on your last move." }
		end
		ah.keep(player, session, true)
		local t = now()
		local r
		if what == "buy" then
			r = city.buy(data, a, uid, payload.id, payload.price, t)
		elseif what == "bid" then
			r = city.bid(data, a, uid, payload.id, payload.amount, t)
		elseif what == "tell" then
			r = if city.tell then city.tell(data, a, uid, payload.id, payload.choice, t) else { ok = false, error = "They have gone home." }
		else
			r = city.haggle(data, a, uid, payload.id, payload.amount, t)
		end
		local res
		if r.ok then
			local name = if r.item then items.name(r.item) else ""
			if what == "buy" then
				remember(a, { why = "bought", item = r.item, price = r.price, who = r.who })
				res = { ok = true, toast = string.format("Bought: %s, for %s.%s", name, Money.say(r.price), if r.to == "locker" then " No room for it: it waits in your locker." else "") }
			elseif what == "bid" then
				res = { ok = true, toast = string.format("You're the highest bidder on %s at %s. If someone beats it, the money comes straight back.", name, Money.say(r.price)) }
			elseif what == "tell" then
				if r.gift then
					remember(a, { why = "gift", item = r.item, price = r.price, who = r.who })
				end
				res = { ok = true, tale = { say = r.say, who = r.who, price = r.price, gift = r.gift, wait = r.wait } }
			else
				res = { ok = true, haggle = { r = r.r, line = r.line, price = r.price, who = r.who } }
			end
			if what ~= "haggle" and S.lifeResponse then
				S.pushTo(player, S.lifeResponse(session, sim.newReport()))
			end
		else
			local life = lifeOf(data)
			res = { ok = false, error = if r.low then string.format("The least you can bid is %s.", Money.say(r.low)) elseif r.need then string.format("You need %s (you have %s).", Money.say(r.need), Money.say(math.floor(life and life.money or 0))) else r.error }
		end
		unlock(uid)
		return reply(player, session, res, payload)
	end
	local function isCity(payload: any): boolean
		return city ~= nil and type(payload) == "table" and type(payload.id) == "string" and #payload.id <= 24 and string.match(payload.id, "^N%d+$") ~= nil
	end
	function ah.haggle(player: any, session: any, payload: any): any
		if not isCity(payload) then
			return { ok = false, error = "You can only talk about the price with somebody from the city." }
		end
		return cityDeal(player, session, payload, "haggle")
	end
	-- somebody with a story asked you something: this is your answer (Tales.luau)
	function ah.tell(player: any, session: any, payload: any): any
		if not isCity(payload) then
			return { ok = false, error = "They have gone home." }
		end
		return cityDeal(player, session, payload, "tell")
	end

	local function placeBid(player: any, session: any, payload: any, buyout: boolean): any
		if isCity(payload) then
			return cityDeal(player, session, payload, if buyout then "buy" else "bid")
		end
		if not store then
			return { ok = false, error = CLOSED }
		end
		local data = session.profile.Data
		local life = lifeOf(data)
		if not life then
			return { ok = false, error = "You need a living life to buy with." }
		end
		local id = type(payload) == "table" and payload.id
		if type(id) ~= "string" or #id > 48 or not string.match(id, "^L%w+$") then
			return { ok = false, error = "That listing is gone." }
		end
		local uid = player.UserId
		local a = book(data)
		if tooSoon(uid) then
			return { ok = false, error = "One moment..." }
		end
		if not lock(uid, true) then
			return { ok = false, error = "Still working on your last move." }
		end
		local function done(res: any): any
			unlock(uid)
			return reply(player, session, res, payload)
		end
		local okGet, L = store:get("L_" .. id)
		if not okGet then
			return done({ ok = false, error = CLOSED })
		end
		if type(L) ~= "table" or L.st ~= "listed" or now() >= (L.ends or 0) then
			cacheDrop(id)
			return done({ ok = false, error = "Too late: that listing has ended." })
		end
		if L.seller == uid then
			return done({ ok = false, error = "That's your own listing." })
		end
		local amount
		if buyout then
			if not L.buyout then
				return done({ ok = false, error = "That one has no buyout: bid instead." })
			end
			amount = L.buyout
		else
			if L.mode ~= "auction" then
				return done({ ok = false, error = REFUSED.fixed })
			end
			amount = int(payload.amount)
			local least = Ledger.minBid(L)
			if not amount or amount < least then
				return done({ ok = false, error = string.format("The least you can bid is %s.", Money.say(least)) })
			end
			if amount > CFG.maxPrice then
				return done({ ok = false, error = "A bid is at most 10 trillion won." })
			end
			if L.buyout and amount >= L.buyout then
				return done({ ok = false, error = REFUSED.over })
			end
			if L.high and L.high.u == uid then
				return done({ ok = false, error = REFUSED.leading })
			end
		end
		local n = 0
		for _, op in a.out do
			if type(op) == "table" and op.k == "bid" then
				n += 1
			end
		end
		if n >= CFG.maxBids then
			return done({ ok = false, error = string.format("You can have %d bids out at once.", CFG.maxBids) })
		end
		life = lifeOf(data)
		if not life or (life.money or 0) < amount then
			return done({ ok = false, error = string.format("You need %s (you have %s).", Money.say(amount), Money.say(math.floor(life and life.money or 0))) })
		end
		-- 1) the money leaves the life, into escrow
		local opId = newId("B")
		life.money -= amount
		local op = { k = "bid", L = id, a = amount, st = "pending", t = now(), buyout = if buyout then true else nil, item = L.item, mode = L.mode }
		a.out[opId] = op
		inflight[opId] = true
		-- 2) the save that makes it real
		if not durable(session, holdsOp(opId)) then
			a.out[opId] = nil
			payTo(data, amount)
			inflight[opId] = nil
			return done({ ok = false, error = "Your save didn't answer, so no bid was made. Try again in a moment." })
		end
		-- 3) the listing takes it, once (or refuses it, writing nothing)
		local okU, L2, outcome = store:update("L_" .. id, function(old: any)
			return Ledger.bid(old, { id = opId, u = uid, n = player.DisplayName, a = amount, buyout = buyout }, now(), cut)
		end)
		inflight[opId] = nil
		local name = if items.valid(L.item) then items.name(L.item) else "it"
		if okU and (outcome == "bid" or outcome == "bought" or outcome == "accepted") then
			op.st = "placed"
			if outcome == "bought" then
				recordSale(L2)
			end
			if L2 and L2.st == "listed" and L2.ends ~= L.ends then
				store:schedulePut(id, L2.ends)
			end
			if L2 then
				settle(L2)
			end
			deliverLocal(player, session)
			if L2 and L2.st == "listed" and life.alive and S.lifeResponse then
				S.pushTo(player, S.lifeResponse(session, sim.newReport()))
			end
			if buyout then
				return done({ ok = true, toast = string.format("Bought: %s, for %s.", name, Money.say(amount)) })
			end
			return done({ ok = true, toast = string.format("You're the highest bidder on %s at %s. If someone beats it, the money comes straight back.", name, Money.say(amount)) })
		elseif okU then
			-- refused, and nothing was written: the money comes straight back
			a.out[opId] = nil
			payTo(data, amount)
			local why = REFUSED[outcome] or "That bid can't go in."
			if outcome == "low" and L2 and L2.high then
				why = string.format("Someone bid first: the least now is %s.", Money.say(Ledger.minBid(L2)))
			elseif outcome == "closed" or outcome == "missing" then
				cacheDrop(id)
			end
			return done({ ok = false, error = why })
		end
		return done({ ok = false, error = string.format("The Auction House is slow to answer. Your %s is held: it comes back by itself if the bid didn't go in.", Money.say(amount)) })
	end
	function ah.bid(player: any, session: any, payload: any): any
		return placeBid(player, session, payload, false)
	end
	function ah.buy(player: any, session: any, payload: any): any
		return placeBid(player, session, payload, true)
	end

	-- ── CANCEL ──
	-- the listing taken down, if nobody has bid on it (the caller holds the lock): did the ledger
	-- answer, and what it said
	local function takeDown(player: any, session: any, id: string): (boolean, string?)
		local uid = player.UserId
		local ok, L, outcome = store:update("L_" .. id, function(old: any)
			return Ledger.cancel(old, uid, now())
		end)
		if ok and outcome == "cancelled" then
			if L then
				settle(L)
			end
			deliverLocal(player, session)
		elseif ok and outcome == "ended" then
			touch(id)
			deliverLocal(player, session)
		end
		return ok, outcome
	end
	local STAYS = { bids = "Someone has bid on it: an auction with a bid runs to its end.", ended = "It has ended: it settles in a moment.", closed = "It has ended already.", missing = "That listing is gone.", notyours = "That listing isn't yours." }
	function ah.cancel(player: any, session: any, payload: any): any
		local data = session.profile.Data
		local a = book(data)
		local uid = player.UserId
		local id = type(payload) == "table" and payload.id
		-- (up with the city: it's in this profile, and comes back this moment)
		if city and type(id) == "string" and #id <= 24 and string.match(id, "^C%d+$") then
			if citySoon(uid) then
				return { ok = false, error = "One moment..." }
			end
			if not lock(uid, true) then
				return { ok = false, error = "Still working on your last move." }
			end
			local r = city.takeBack(data, a, uid, id, now())
			if r.ok then
				remember(a, { why = "cancelled", item = r.item, city = true })
				if S.lifeResponse then
					S.pushTo(player, S.lifeResponse(session, sim.newReport()))
				end
			end
			unlock(uid)
			return reply(player, session, if r.ok then { ok = true, toast = "It's back with you." .. (if r.to == "locker" then " No room for it: it waits in your locker." else "") } else r, payload)
		end
		if not store then
			return { ok = false, error = CLOSED }
		end
		local op = type(id) == "string" and a.out[id]
		if type(op) ~= "table" or op.k ~= "list" then
			return reply(player, session, { ok = false, error = "That listing isn't yours, or it has ended." }, payload)
		end
		if op.st ~= "placed" then
			return reply(player, session, { ok = false, error = "It's still being listed. Try again in a moment." }, payload)
		end
		if tooSoon(uid) then
			return { ok = false, error = "One moment..." }
		end
		if not lock(uid, true) then
			return { ok = false, error = "Still working on your last move." }
		end
		if city then
			city.forget(data, a, uid, id, now()) -- (taken back by hand: whoever asked about it goes home)
		end
		local ok, outcome = takeDown(player, session, id)
		local res
		if ok and outcome == "cancelled" then
			res = { ok = true, toast = "Taken off the Auction House. It's back with you (the deposit is kept)." }
		elseif ok then
			res = { ok = false, error = STAYS[outcome or ""] or "It can't be taken back now." }
		else
			res = { ok = false, error = CLOSED }
		end
		unlock(uid)
		return reply(player, session, res, payload)
	end

	-- SOMEBODY ASKED about a listing of yours: SELL (yes) or no thanks. SELL takes the listing down, as
	-- your own TAKE BACK does; when it comes back it goes to them in that step (applyDelivery)
	function ah.answer(player: any, session: any, payload: any): any
		local id = type(payload) == "table" and payload.id
		if not city or type(id) ~= "string" then
			return { ok = false, error = "They have gone." }
		end
		local data = session.profile.Data
		local a = book(data)
		local uid = player.UserId
		local yes = payload.yes == true
		local op = a.out[id]
		if type(op) ~= "table" or op.k ~= "list" or op.st ~= "placed" then
			return reply(player, session, { ok = false, error = "That listing isn't yours, or it has ended." }, payload)
		end
		if yes and not store then
			return { ok = false, error = CLOSED }
		end
		if (if yes then tooSoon(uid) else citySoon(uid)) then
			return { ok = false, error = "One moment..." }
		end
		if not lock(uid, true) then
			return { ok = false, error = "Still working on your last move." }
		end
		local r = city.answer(data, a, uid, id, yes, now())
		local res
		if not r.ok then
			res = { ok = false, error = r.error }
		elseif not yes then
			res = { ok = true, toast = string.format("%s: “%s”", r.who, r.line or "All right.") }
		else
			local ok, outcome = takeDown(player, session, id)
			if ok and outcome == "cancelled" then
				res = { ok = true, sold = id } -- (what was paid is in the history, and the player was told)
			elseif ok then
				city.forget(data, a, uid, id, now())
				res = { ok = false, error = if outcome == "bids" then "Somebody on another server bid on it just now. It stays up, and sells to the highest bid." else STAYS[outcome or ""] or "It can't be sold now." }
			else
				res = { ok = false, error = string.format("The Auction House is slow to answer. It goes to %s as soon as it comes down; if it doesn't, it stays up.", r.who) }
			end
		end
		unlock(uid)
		return reply(player, session, res, payload)
	end

	-- THE CITY'S SHELF, KEPT: what sold, what's new, who answered your bid. `looking`: this player has
	-- the house open now (their screen is told when something they can see moved)
	function ah.keep(player: any, session: any, looking: boolean?)
		if not city then
			return
		end
		local data = session.profile and session.profile.Data
		if type(data) ~= "table" then
			return
		end
		local uid = player.UserId
		local st = stateOf(uid)
		if looking then
			st.cityLook = clock()
		end
		local a = book(data)
		local before = city.stamp(data, a, uid, now())
		local open = clock() - (st.cityLook or -1e9) < 75
		-- (and when somebody with a story is due: they come whether you look or not)
		local due = city.talesDue ~= nil and city.talesDue(data, a, uid, now())
		local events = if open or due or city.held(data, a, uid, now()) > 0 then city.tend(data, a, uid, now()) else {}
		-- (what you have up with them; and, while the players' house answers, whether somebody asks
		-- about what you have up there)
		for _, e in city.tendSales(data, a, uid, now()) do
			table.insert(events, e)
		end
		if store then
			for _, e in city.wants(data, a, uid, upsOf(a), now()) do
				table.insert(events, e)
			end
		end
		local notes = {}
		for _, e in events do
			local entry
			if e.k == "won" then
				entry = { why = "won", item = e.item, price = e.price, who = e.who, L = e.L }
			elseif e.k == "outbid" then
				entry = { why = "outbid", item = e.item, money = e.back, price = e.a, who = e.by, L = e.L }
			elseif e.k == "sold" then
				entry = { why = "sold", item = e.item, price = e.price, fee = e.fee, money = e.money, who = e.who, w = e.w, say = e.say, L = e.L }
			elseif e.k == "unsold" then
				entry = { why = "unsold", item = e.item, price = e.price, L = e.L }
			end
			if entry then
				remember(a, entry)
				table.insert(notes, noteFor(entry))
			elseif e.k == "quit" and e.who and e.line and open then
				-- (the last one against you gives up: they say so, to somebody who is watching)
				S.pushTo(player, { toast = string.format("%s: “%s”", e.who, e.line) })
			elseif e.k == "ask" and clock() - (st.askTold or -1e9) > 480 then
				-- (one notice for it, and not one for every offer: the rest wait in MY LISTINGS)
				st.askTold = clock()
				S.pushTo(player, { toast = string.format("%s offers %s for your %s. See MY LISTINGS in the Auction House.", e.who, Money.say(e.a), items.name(e.item)), auction = { changed = true } })
			elseif e.k == "tale" and (e.own or e.back) and not open then
				-- (only for somebody out of your own life, or who came back because of what you said: a
				-- stranger just waits there)
				S.pushTo(player, { toast = if e.back then string.format("%s is at the Auction House again, and asked for you.", e.who) else string.format("%s is at the Auction House, and asked for you.", e.who) })
			elseif e.k == "broke" then
				table.insert(notes, e.text)
			end
		end
		tell(player, session, notes)
		-- (the house is open and something on the shelf moved: the page looks again, a few seconds
		-- apart at the most)
		if open and not looking and #notes == 0 and city.stamp(data, a, uid, now()) ~= before and clock() - (st.cityPush or -1e9) > 6 then
			st.cityPush = clock()
			S.pushTo(player, { auction = { changed = true } })
		end
	end

	-- ── OPEN / SEARCH / CLAIM ──
	local lastBrowse = -1e9
	function ah.open(player: any, session: any, payload: any): any
		ah.keep(player, session, true)
		if not store then
			return { ok = true, market = view(player, session, payload), toast = if city then nil else CLOSED }
		end
		local uid = player.UserId
		if not joined[session] then
			join(player, session)
		elseif clock() - stateOf(uid).lastClaim > CFG.browseFresh and lock(uid, false) then
			pcall(claim, session, player)
			pcall(reconcile, session, player, false)
			stateOf(uid).lastClaim = clock()
			unlock(uid)
		end
		lastBrowse = clock()
		if cacheOld() then
			refreshCache()
		end
		if clock() - salesAt > CFG.salesEvery then
			salesAt = clock()
			salesCache = store:salesScan()
		end
		return { ok = true, market = view(player, session, payload) }
	end
	function ah.search(player: any, session: any, payload: any): any
		ah.keep(player, session, true)
		if not store then
			return { ok = true, market = view(player, session, payload) }
		end
		lastBrowse = clock()
		if cacheOld() then
			refreshCache()
		end
		return { ok = true, market = view(player, session, payload) }
	end
	function ah.claimNow(player: any, session: any, payload: any): any
		if not store then
			return { ok = false, error = CLOSED }
		end
		local uid = player.UserId
		if not lock(uid, true) then
			return { ok = false, error = "Still working on your last move." }
		end
		pcall(claim, session, player)
		pcall(reconcile, session, player, true)
		stateOf(uid).lastClaim = clock()
		local data = session.profile.Data
		local a = book(data)
		local left = #a.locker
		unlock(uid)
		return { ok = true, market = view(player, session, payload), toast = if left > 0 then string.format("%d item%s still wait%s in your locker: make room in your stash (or start a life).", left, if left == 1 then "" else "s", if left == 1 then "s" else "") else "Everything that was waiting for you is yours." }
	end

	-- ── the background: sweeps, the cache, claims ──
	local lastSweep = -1e9
	local function sweep()
		if not store or store:budget() < CFG.sweepReserve then
			return
		end
		local t = now()
		local ids = store:scheduleDue(t, CFG.sweepBatch)
		local seen = {}
		for _, id in ids do
			seen[id] = true
		end
		-- (and what the index says has ended, in case the schedule missed one)
		for _, e in cache.list do
			if #ids >= CFG.sweepBatch * 2 then
				break
			end
			if type(e.v) == "table" and type(e.v.e) == "number" and e.v.e < t - 30 and not seen[e.id] then
				seen[e.id] = true
				table.insert(ids, e.id)
			end
		end
		for _, id in ids do
			if type(id) ~= "string" or store:budget() < CFG.sweepReserve then
				break
			end
			if store:lease("sw:" .. id, 30, jobId) then
				local ok, L = touch(id)
				if ok then
					if L == nil or L.st == "settled" or L.st == "void" then
						store:scheduleRemove(id)
						store:indexRemove(id)
						cacheDrop(id)
					elseif L.st == "listed" and L.ends > now() then
						store:schedulePut(id, L.ends)
					end
				end
			end
		end
	end
	ah.sweep = sweep
	ah.refreshCache = refreshCache
	ah.touch = touch
	ah.claim = claim
	ah.reconcile = reconcile

	function ah.step()
		-- (the city's people: a rival thinks for a few seconds, an auction ends. Only for somebody who
		-- has the house open or has money on a bid: for the rest it is all worked out when they look)
		if city then
			local t = clock()
			for p, s in S.sessions do
				local data = s.profile and s.profile.Data
				if type(data) == "table" and type(data.auction) == "table" then
					local a = book(data)
					local uid = p.UserId
					local open = t - (stateOf(uid).cityLook or -1e9) < 75
					local mine = false -- (something of theirs is up: with the city, or for players)
					for _, op in a.out do
						mine = mine or (store ~= nil and type(op) == "table" and op.k == "list")
					end
					if not (open or mine) and type(a.city) == "table" then
						mine = city.held(data, a, uid, now()) > 0 or city.selling(data, a, uid, now()) > 0 or (city.talesDue ~= nil and city.talesDue(data, a, uid, now()))
					end
					if (open or mine) and lock(uid, false) then
						local ok, err = pcall(ah.keep, p, s)
						unlock(p.UserId)
						if not ok then
							warn("[AuctionHouse] city: " .. tostring(err))
						end
					end
				end
			end
		end
		if not store then
			return
		end
		for p, s in S.sessions do
			if not joined[s] and s.profile and s.profile.Data then
				task.spawn(join, p, s)
			end
		end
		local t = clock()
		for uid in table.clone(wantClaim) do
			local s, p = sessionFor(uid)
			if not s then
				wantClaim[uid] = nil
			elseif joined[s] and lock(uid, false) then
				wantClaim[uid] = nil
				pcall(claim, s, p)
				stateOf(uid).lastClaim = clock()
				unlock(uid)
			end
		end
		for p, s in S.sessions do
			local uid = p.UserId
			local st = stateOf(uid)
			if joined[s] and t - st.lastClaim > CFG.claimEvery and lock(uid, false) then
				st.lastClaim = t
				pcall(claim, s, p)
				pcall(reconcile, s, p, false)
				unlock(uid)
			end
		end
		if t - lastSweep > CFG.sweepEvery then
			lastSweep = t
			sweep()
		end
		if t - lastBrowse < 60 and cacheOld() then
			refreshCache()
		end
		if t - salesAt > CFG.salesEvery then
			salesAt = t
			salesCache = store:salesScan()
		end
	end

	-- live hints from other servers (best effort: the polls above don't need them)
	function ah.onMessage(msg: any)
		if type(msg) ~= "table" then
			return
		end
		if msg.k == "d" and type(msg.u) == "number" and sessionFor(msg.u) then
			wantClaim[msg.u] = true
		elseif msg.k == "i" then
			-- (another server changed the index: the next look reads it again, soon)
			cache.stale = true
		end
	end
	if store then
		store:subscribe(ah.onMessage)
	end

	-- the Auction House stand in the city opens the screen
	function ah.openFor(player: any)
		local session = S.sessions[player]
		if session then
			S.pushTo(player, { openAuction = true })
		end
	end

	ah.mode = function()
		return mode
	end
	ah.now = now
	ah.store = store
	return ah
end

-- ── the real thing ──────────────────────────────────────────────────────────
function AuctionHouse.install(S: any): any?
	local Content = S.Content
	if not Content.hunterWorld then
		return nil
	end
	local HW = S.Engine.HunterWorld
	if not HW.weapons() then
		return nil
	end
	local name = (S.Config and S.Config.auctionStoreName) or AuctionHouse.CONFIG.storeName
	-- closed until the stores answer: probing them yields, and the server's start doesn't wait
	-- for it (a live server whose DataStore doesn't answer tries again every minute)
	local ah = AuctionHouse.new(S, { store = nil })
	S.AuctionHouse = ah
	task.spawn(function()
		for _ = 1, 60 do
			local store, mode = Stores.open(name)
			if store and mode ~= "closed" then
				S.AuctionHouse = AuctionHouse.new(S, { store = store })
				return
			end
			local t0 = os.clock()
			task.wait(60)
			if os.clock() - t0 < 1 then
				return
			end
		end
	end)
	local handlers = S.handlers
	function handlers.mkOpen(player, session, payload)
		return S.AuctionHouse.open(player, session, payload)
	end
	function handlers.mkSearch(player, session, payload)
		return S.AuctionHouse.search(player, session, payload)
	end
	function handlers.mkSell(player, session, payload)
		return S.AuctionHouse.sell(player, session, payload)
	end
	function handlers.mkQuick(player, session, payload)
		return S.AuctionHouse.quickSell(player, session, payload)
	end
	function handlers.mkCancel(player, session, payload)
		return S.AuctionHouse.cancel(player, session, payload)
	end
	function handlers.mkBuy(player, session, payload)
		return S.AuctionHouse.buy(player, session, payload)
	end
	function handlers.mkBid(player, session, payload)
		return S.AuctionHouse.bid(player, session, payload)
	end
	function handlers.mkHaggle(player, session, payload)
		return S.AuctionHouse.haggle(player, session, payload)
	end
	function handlers.mkTell(player, session, payload)
		return S.AuctionHouse.tell(player, session, payload)
	end
	function handlers.mkCity(player, session, payload)
		return S.AuctionHouse.citySale(player, session, payload)
	end
	function handlers.mkAnswer(player, session, payload)
		return S.AuctionHouse.answer(player, session, payload)
	end
	function handlers.mkClaim(player, session, payload)
		return S.AuctionHouse.claimNow(player, session, payload)
	end
	-- the background, every couple of seconds (joins, claims, sweeps, the cache). (A test's
	-- task.wait that doesn't wait would spin this forever: it stops if waiting takes no time)
	task.spawn(function()
		local idle = 0
		while idle < 3 do
			local t0 = os.clock()
			task.wait(2)
			if os.clock() - t0 < 0.5 then
				idle += 1
			else
				idle = 0
			end
			local ok, err = pcall(function()
				S.AuctionHouse.step()
			end)
			if not ok then
				warn("[AuctionHouse] step: " .. tostring(err))
			end
		end
	end)
	-- the stand on Market Street (server/AuctionHouse/Stand)
	task.defer(function()
		local okStand, Stand = pcall(function()
			return require(script:WaitForChild("Stand"))
		end)
		if okStand and Stand then
			pcall(Stand.build, function(player)
				S.AuctionHouse.openFor(player)
			end)
		end
	end)
	return S.AuctionHouse
end

return AuctionHouse
