--[[
	THE AUCTION HOUSE'S LEDGER (server/AuctionHouse): the records the DataStore keeps, and the
	transforms that change them. Every function here is PURE (no yields, no clocks of its own, no
	globals): DataStore UpdateAsync calls it with the stored value, may call it again when another
	server wrote first, and writes what it returns (nil: write nothing). Each returns
	(newValue | nil, outcome), and each is IDEMPOTENT: run twice, the second run sees its own work
	and writes nothing, so a call that errored after it wrote can simply be made again.

	A LISTING  (key "L_<id>")
		{ v, id, st, seller, sname, item, mode ("fixed" | "auction"), start, buyout?, dep, hours,
		  made, ends, high? { u, n, a, op, t }, nb, bh? (the last bids' amounts, oldest first, at
		  most BID_HISTORY: the bid chart), ops { [bidOpId] = "ok" | "void" },
		  dl { delivery... }, done { [deliveryId] = true }, price?, fee?, winner?, wname?, ended?,
		  settled? }
		st: listed -> sold | expired | cancelled -> settled        (void: a tombstone, see below)
	A DELIVERY  what a listing owes someone; it goes into their inbox
		{ id, to, money?, give?, item, closes?, why, L, price?, fee?, dep?, t }
		give: the item handed over (only an "i:" delivery has one); item: the item it's about
		(for its line in the history: a seller's pay names what sold, and hands over money)
		id is fixed by what it is: "i:<L>" the item (to the winner, or back to the seller),
		"p:<L>" the seller's pay, "r:<bidOp>" an outbid bidder's money back. closes: the op in the
		receiver's profile it settles (a seller's op is the listing id; a bidder's is the bid op).
	AN INBOX  (key "U_<userId>")
		{ v, items { [deliveryId] = delivery }, done { [deliveryId] = time } }
		done remembers what was taken out (30 days, at most 600), so a delivery made twice is
		taken once.
]]

local Ledger = {}

Ledger.VERSION = 1
Ledger.SNIPE = 60 -- a bid in an auction's last minute moves its end to a minute from then
Ledger.MAX_BIDS = 200 -- bids one listing takes (then: buy it out, or wait for the end)
Ledger.BID_HISTORY = 8 -- the last bids' amounts a listing keeps (its chart on the detail view)
Ledger.INCREMENT = 0.05 -- the next bid beats the high bid by 5% (at least 1)
Ledger.DONE_DAYS = 30
Ledger.DONE_MAX = 600
Ledger.TERMINAL = { sold = true, expired = true, cancelled = true }

function Ledger.increment(amount: number): number
	return math.max(1, math.ceil(amount * Ledger.INCREMENT))
end
-- the least the next bid can be
function Ledger.minBid(L: any): number
	if L.high then
		return L.high.a + Ledger.increment(L.high.a)
	end
	return L.start
end
-- what it stands at now (a fixed price's price; an auction's high bid, or its start)
function Ledger.current(L: any): number
	if L.mode == "fixed" then
		return L.start
	end
	return if L.high then L.high.a else L.start
end

-- a new listing's record (p: id, seller, sname, item, mode, start, buyout?, dep, now, hours)
function Ledger.newListing(p: any): any
	return {
		v = Ledger.VERSION,
		id = p.id,
		st = "listed",
		seller = p.seller,
		sname = p.sname,
		item = p.item,
		mode = p.mode,
		start = p.start,
		buyout = if p.mode == "fixed" then p.start else p.buyout,
		dep = p.dep,
		hours = p.hours,
		made = p.now,
		ends = p.now + p.hours * 3600,
		nb = 0,
		ops = {},
		dl = {},
		done = {},
	}
end

-- ── the listing's transforms ────────────────────────────────────────────────
-- make it (only where nothing is: a tombstone left by a reconcile keeps it from ever appearing)
function Ledger.create(old: any, L: any): (any?, string)
	if old == nil then
		return L, "created"
	end
	if old.id == L.id and old.seller == L.seller and old.st ~= "void" then
		return nil, "exists"
	end
	return nil, "void"
end

-- (a seller's listing that may or may not have been made) make sure it never will be: a
-- tombstone where nothing is; "exists" when it was made
function Ledger.voidIfMissing(old: any, id: string, seller: number, now: number): (any?, string)
	if old == nil then
		return { v = Ledger.VERSION, id = id, st = "void", seller = seller, made = now, ops = {}, dl = {}, done = {} }, "void"
	end
	if old.st == "void" then
		return nil, "void"
	end
	return nil, "exists"
end

-- (a bid that may or may not have gone in) "ok" if it did; else make sure it never will
function Ledger.voidBid(old: any, opId: string, id: string, now: number): (any?, string)
	if old == nil then
		return { v = Ledger.VERSION, id = id, st = "void", made = now, ops = { [opId] = "void" }, dl = {}, done = {} }, "void"
	end
	old.ops = old.ops or {}
	local seen = old.ops[opId]
	if seen then
		return nil, seen
	end
	old.ops[opId] = "void"
	return old, "void"
end

-- a sale to the high bidder: the item to them, the price less the fee (and the deposit back)
-- to the seller
local function sell(L: any, now: number, cut: (number) -> (number, number))
	local h = L.high
	local fee, paid = cut(h.a)
	L.st = "sold"
	L.price = h.a
	L.fee = fee
	L.winner = h.u
	L.wname = h.n
	L.ended = now
	table.insert(L.dl, { id = "i:" .. L.id, to = h.u, give = L.item, item = L.item, closes = h.op, why = "won", L = L.id, price = h.a, t = now })
	table.insert(L.dl, { id = "p:" .. L.id, to = L.seller, money = paid + (L.dep or 0), closes = L.id, why = "sold", L = L.id, item = L.item, price = h.a, fee = fee, dep = L.dep, t = now })
end

-- a bid (op: { id, u, n, a, buyout }). Outcomes: "bid" | "bought" (written), "accepted" (it went
-- in before), or why not: "missing" "void" "closed" "own" "full" "price" "fixed" "leading" "low"
-- "over" (nothing written)
function Ledger.bid(old: any, op: any, now: number, cut: (number) -> (number, number)): (any?, string)
	if old == nil or old.st == "void" then
		return nil, "missing"
	end
	old.ops = old.ops or {}
	local seen = old.ops[op.id]
	if seen == "ok" then
		return nil, "accepted"
	elseif seen == "void" then
		return nil, "void"
	end
	if old.st ~= "listed" or now >= old.ends then
		return nil, "closed"
	end
	if op.u == old.seller then
		return nil, "own"
	end
	if (old.nb or 0) >= Ledger.MAX_BIDS then
		return nil, "full"
	end
	if op.buyout then
		if not old.buyout or op.a ~= old.buyout then
			return nil, "price"
		end
	else
		if old.mode ~= "auction" then
			return nil, "fixed"
		end
		if old.high and old.high.u == op.u then
			return nil, "leading"
		end
		if op.a < Ledger.minBid(old) then
			return nil, "low"
		end
		if old.buyout and op.a >= old.buyout then
			return nil, "over"
		end
	end
	old.ops[op.id] = "ok"
	old.nb = (old.nb or 0) + 1
	if old.high then
		-- the one it beat gets their money back at once
		table.insert(old.dl, { id = "r:" .. old.high.op, to = old.high.u, money = old.high.a, closes = old.high.op, why = "outbid", L = old.id, item = old.item, price = op.a, t = now })
	end
	old.high = { u = op.u, n = op.n, a = op.a, op = op.id, t = now }
	old.bh = old.bh or {}
	table.insert(old.bh, op.a)
	while #old.bh > Ledger.BID_HISTORY do
		table.remove(old.bh, 1)
	end
	if op.buyout then
		sell(old, now, cut)
		return old, "bought"
	end
	if old.ends - now < Ledger.SNIPE then
		old.ends = now + Ledger.SNIPE
	end
	return old, "bid"
end

-- the end: a high bid sells; no bid sends the item back (the deposit is kept: a sink).
-- Not ended yet (or already past it): nothing is written, and the outcome is its state.
function Ledger.expire(old: any, now: number, cut: (number) -> (number, number)): (any?, string)
	if old == nil then
		return nil, "missing"
	end
	if old.st ~= "listed" or now < old.ends then
		return nil, old.st
	end
	if old.high then
		sell(old, now, cut)
		return old, "sold"
	end
	old.st = "expired"
	old.ended = now
	table.insert(old.dl, { id = "i:" .. old.id, to = old.seller, give = old.item, item = old.item, closes = old.id, why = "expired", L = old.id, dep = old.dep, t = now })
	return old, "expired"
end

-- the seller takes it back (while nobody has bid; the deposit is kept)
function Ledger.cancel(old: any, uid: number, now: number): (any?, string)
	if old == nil or old.st == "void" then
		return nil, "missing"
	end
	if old.seller ~= uid then
		return nil, "notyours"
	end
	if old.st == "cancelled" or (old.st == "settled" and old.price == nil and old.why == "cancelled") then
		return nil, "cancelled"
	end
	if old.st ~= "listed" then
		return nil, "closed"
	end
	if old.high then
		return nil, "bids"
	end
	if now >= old.ends then
		return nil, "ended"
	end
	old.st = "cancelled"
	old.why = "cancelled"
	old.ended = now
	table.insert(old.dl, { id = "i:" .. old.id, to = old.seller, give = old.item, item = old.item, closes = old.id, why = "cancelled", L = old.id, dep = old.dep, t = now })
	return old, "cancelled"
end

-- the deliveries not yet in their inboxes
function Ledger.pending(L: any): { any }
	local out = {}
	for _, d in L.dl or {} do
		if not (L.done and L.done[d.id]) then
			table.insert(out, d)
		end
	end
	return out
end

-- these are in their inboxes now; a finished listing with nothing left to deliver is settled
function Ledger.markDone(old: any, ids: { string }, now: number): (any?, string)
	if old == nil then
		return nil, "missing"
	end
	old.done = old.done or {}
	local changed = false
	for _, id in ids do
		if not old.done[id] then
			old.done[id] = true
			changed = true
		end
	end
	if Ledger.TERMINAL[old.st] and #Ledger.pending(old) == 0 then
		old.st = "settled"
		old.settled = now
		changed = true
	end
	if not changed then
		return nil, old.st
	end
	return old, old.st
end

-- ── the inbox's transforms ──────────────────────────────────────────────────
function Ledger.inboxAdd(old: any, list: { any }): (any?, string)
	local box = old or { v = Ledger.VERSION, items = {}, done = {} }
	box.items = box.items or {}
	box.done = box.done or {}
	local changed = false
	for _, d in list do
		if box.items[d.id] == nil and box.done[d.id] == nil then
			box.items[d.id] = d
			changed = true
		end
	end
	if not changed then
		return nil, "same"
	end
	return box, "added"
end

function Ledger.inboxAck(old: any, ids: { string }, now: number): (any?, string)
	if old == nil then
		return nil, "empty"
	end
	old.items = old.items or {}
	old.done = old.done or {}
	local changed = false
	for _, id in ids do
		if old.items[id] ~= nil then
			old.items[id] = nil
			changed = true
		end
		if old.done[id] == nil then
			old.done[id] = now
			changed = true
		end
	end
	-- (what was taken out is remembered a month, and only the latest DONE_MAX)
	local keep = {}
	for id, t in old.done do
		if type(t) ~= "number" or now - t > Ledger.DONE_DAYS * 86400 then
			old.done[id] = nil
			changed = true
		else
			table.insert(keep, { id = id, t = t })
		end
	end
	if #keep > Ledger.DONE_MAX then
		table.sort(keep, function(a, b)
			return a.t > b.t
		end)
		for i = Ledger.DONE_MAX + 1, #keep do
			old.done[keep[i].id] = nil
		end
		changed = true
	end
	if not changed then
		return nil, "same"
	end
	return old, "acked"
end

-- ── the index's short form (MemoryStore) ────────────────────────────────────
-- code: the item's short form (Items.code)
function Ledger.summary(L: any, code: string): any
	return {
		g = code,
		q = L.item and L.item.q or nil,
		p = Ledger.current(L),
		mb = if L.mode == "auction" then Ledger.minBid(L) else L.start,
		b = L.buyout or 0,
		m = if L.mode == "auction" then "a" else "f",
		e = L.ends,
		c = L.made,
		k = L.nb or 0,
		s = L.seller,
		n = L.sname,
		h = if L.high then L.high.u else 0,
		st = L.start,
		bh = if type(L.bh) == "table" and #L.bh > 0 then table.clone(L.bh) else nil,
	}
end

return Ledger
