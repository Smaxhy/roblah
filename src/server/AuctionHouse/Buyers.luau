--[[
	THE CITY'S PEOPLE BUY FROM YOU (server/AuctionHouse, pure logic like City.luau, in the same book:
	data.auction.city; no services, no yields, no DataStore).

	A CITY SALE. You put a thing up with the people of the city and they bid on it, one against the
	other, while you watch: a few minutes. It never goes under the lowest price you name; if nobody
	wants it at that, it comes straight back. From the moment it leaves your bag it sits in your own
	profile (k.sales), and it leaves there in one step: the money, or the thing itself.

	SOMEBODY ASKS. What you have up for players can take two days to sell. Now and then somebody of
	the city sees it and asks (k.asks): they name a price, you say SELL or no thanks. Saying SELL takes
	your listing down first (your own TAKE BACK, init.luau); when it comes back to you it goes to them,
	in that same step.

	Nobody here pays more than city.ceil(item): after the house's fee that is less than the cheapest
	way to come by one, so buying to sell on always loses (tests/city_market_check walks it).

		city.saleFrom(item, quick)                    the lowest price to suggest: never less than SELL NOW
		city.wanter(life, uid, item, t)               who'd like to have it most right now (the sell
		                                              page shows them): put it up, and they do bid
		city.sellTo(data, a, uid, item, low, quick, t)   it goes up -> { ok, id } | { ok = false, error }
		city.takeBack(data, a, uid, id, t)            while nobody has bid
		city.tendSales(data, a, uid, t)               -> events { k = "sold" | "unsold" }
		city.saleEntries(data, a, uid, t)             for the browse list and MY LISTINGS
		city.selling(data, a, uid, t)                 how many are up
		city.wants(data, a, uid, ups, t)              -> events { k = "ask" }   (ups: your listings)
		city.askOn(data, a, uid, id, t)               the offer that stands on one of them
		city.answer(data, a, uid, id, yes, t)         SELL or no thanks
		city.deal(data, a, uid, id, item, why, t)     the listing came back: is it sold to somebody?
		city.forget(data, a, uid, id)

	k.sales = { [id "C.."] = { id, i = item, low, k = bids, h = { n, a, w }, c, e, nb = next bid,
	            rv = { { w, l = the most they pay, s = their line, b = has bid, o = gave up } },
	            log = { { n, w, a?, t, say?, out? } } } }
	k.asks  = { [listing id] = { n = asked so far, nx = when somebody next asks, w, a, ask, s, e, yes } }
]]

local Buyers = {}

Buyers.CONFIG = {
	sales = 3, -- things up with the city at once
	saleFor = 300, -- seconds, at the most
	first = { 5, 13 }, -- somebody speaks up after this
	next = { 7, 30 }, -- and the next after this
	going = 25, -- nobody goes higher: it is sold this much later
	nobody = 45, -- nobody wants it at your price: it's back after this
	snipe = 15,
	many = { 3, 5 },
	limit = { 0.68, 1 }, -- what each of them would pay, over the most anybody here pays
	step = 0.05,
	keep = 8,
	known = 0.4, -- how often one of the bidders is somebody from your own life
	wants = 5400, -- who wants a thing most changes this often (seconds)
	keen = 0.86, -- and that one pays at least this much of the most anybody pays
	-- somebody asks about what you have up for players
	askFirst = { 150, 700 },
	askAgain = { 900, 2700 },
	askStays = { 900, 1800 },
	asks = 3, -- on one listing
	askShare = { 0.76, 1 },
	askGap = 240, -- never two of them close together
	sure = 600, -- a SELL that got no answer counts this long
}

local KIND = { w = "w", a = "a", c = "m", o = "m" }

function Buyers.bind(city: any, ctx: any)
	local CFG = Buyers.CONFIG
	local K = city.core
	local items, cut, payTo, giveTo, folk = ctx.items, ctx.cut, ctx.payTo, ctx.giveTo, ctx.folk
	local roll, between, whole, pick, num = K.roll, K.between, K.whole, K.pick, K.num
	local person, lifeOf, bookOf = city.person, K.lifeOf, city.book

	local function temperOf(who: any): any
		return folk.TEMPERS[who.temper] or folk.TEMPERS.fair
	end
	local function after(amount: number): number
		local _, paid = cut(amount)
		return paid
	end

	-- ── what came with a save, made safe: a thing that is held here is never lost ──
	function city.cleanMine(k: any, data: any, a: any, t: number)
		local sales = {}
		for id, S in (if type(k.sales) == "table" then k.sales else {}) do
			if type(S) == "table" and items.valid(S.i) then
				local ok = type(id) == "string" and string.match(id, "^C%d+$") ~= nil and num(S.low) ~= nil and S.low >= 1 and num(S.e) ~= nil and num(S.c) ~= nil and type(S.rv) == "table"
				if ok then
					S.id = id
					S.k = num(S.k) or 0
					S.nb = num(S.nb) or t
					S.log = if type(S.log) == "table" then S.log else {}
					if type(S.h) ~= "table" or num(S.h.a) == nil or type(S.h.w) ~= "string" then
						S.h = nil
					else
						-- (never more than anybody here pays, whatever the save says)
						S.h.a = math.clamp(math.floor(S.h.a), 1, math.max(1, city.ceil(S.i)))
					end
					sales[id] = S
				else
					giveTo(data, a, S.i, "c:" .. tostring(id))
				end
			end
		end
		k.sales = sales
		local asks = {}
		for id, r in (if type(k.asks) == "table" then k.asks else {}) do
			if type(id) == "string" and type(r) == "table" then
				local q: any = { n = math.clamp(math.floor(num(r.n) or 0), 0, 99), nx = num(r.nx) or t }
				if type(r.w) == "string" and num(r.a) and num(r.e) then
					q.w, q.a, q.e, q.s, q.ask, q.yes = r.w, math.max(1, math.floor(r.a)), r.e, num(r.s) or 1, num(r.ask), num(r.yes)
				end
				asks[id] = q
			end
		end
		k.asks = asks
		k.askAt = num(k.askAt)
	end

	-- ── who wants it ────────────────────────────────────────────────────────
	-- a Hunter wants what a Hunter like them uses; the stalls, the smith's girl and the collector take
	-- anything
	local function crowd(item: any): { string }
		local f = items.facts(item)
		local kind = KIND[item.k]
		local out = {}
		for _, p in folk.FOLK do
			local hunter = (p.rank or 0) > 0
			local n = 1
			if kind == "w" then
				n = if hunter and p.class == f.class and not p.wrong then 5 elseif hunter then 0 else 2
			elseif kind == "m" then
				n = if p.sells.m then 3 else 1
			end
			for _ = 1, n do
				table.insert(out, "f:" .. p.id)
			end
		end
		return out
	end
	-- the people from your own life who could use it (and get on with you)
	local function friendsFor(life: any, item: any): { string }
		local f = items.facts(item)
		local could = {}
		for _, rel in (life and life.relations) or {} do
			if K.canSell(rel) and (rel.rank or 0) > 0 and (item.k ~= "w" or rel.class == f.class) and K.standing(life, rel) ~= "cold" then
				table.insert(could, "r:" .. tostring(rel.id))
			end
		end
		return could
	end
	local function wantLine(who: any, item: any, n: number): string
		local list = if who.known then folk.WANTS.known else folk.WANTS[KIND[item.k]]
		return list[(math.max(1, n) - 1) % #list + 1]
	end
	-- who would like to have it most, and which reason they give: the same one for a good hour, however
	-- often you look (no dice: the thing, the player and the hour)
	function city.wanter(life: any, uid: number, item: any, t: number): (string?, number)
		local h = 5381
		for _, b in { string.byte(tostring(items.code(item)) .. ":" .. tostring(uid) .. ":" .. tostring(math.floor(t / CFG.wants)), 1, -1) } do
			h = (h * 33 + b) % 2147483647
		end
		local close = friendsFor(life, item)
		if #close > 0 and h % 5 < 2 then
			return close[math.floor(h / 5) % #close + 1], math.floor(h / 97) % 40 + 1
		end
		local pool = crowd(item)
		return pool[math.floor(h / 5) % math.max(1, #pool) + 1], math.floor(h / 97) % 40 + 1
	end
	-- the same, as a screen shows them: their key, the face and the job (once each, however many things
	-- they'd like), and what they say
	function city.wantedBy(life: any, uid: number, item: any, t: number, people: { [string]: any }): (string?, string?)
		local key, n = city.wanter(life, uid, item, t)
		local who = key and person(life, key)
		if not who then
			return nil, nil
		end
		if not people[key :: string] then
			people[key :: string] = { name = who.name, first = who.first, job = who.job, look = who.look, age = who.age, rank = who.rank, known = who.known }
		end
		return key, wantLine(who, item, n)
	end

	-- ── A CITY SALE ─────────────────────────────────────────────────────────
	-- the lowest price to put on it: what SELL NOW pays is still yours after the fee
	function city.saleFrom(item: any, quick: number): number
		local most = city.ceil(item)
		if most < 1 then
			return 0
		end
		local n = math.max(1, math.floor(quick / 0.9))
		for _ = 1, 40 do
			if n >= most or after(n) >= quick then
				break
			end
			n += 1
		end
		return math.clamp(n, 1, most)
	end
	local function count(k: any): number
		local n = 0
		for _ in k.sales or {} do
			n += 1
		end
		return n
	end
	function city.selling(data: any, a: any, uid: number, t: number): number
		return count(bookOf(data, a, uid, t))
	end

	function city.sellTo(data: any, a: any, uid: number, item: any, low: any, quick: number, t: number): any
		local k = bookOf(data, a, uid, t)
		local life = lifeOf(data)
		if not life then
			return { ok = false, error = "You need a living life to sell from." }
		end
		if count(k) >= CFG.sales then
			return { ok = false, error = "The city is bidding on three things of yours already. Wait for one to sell." }
		end
		local has, why = items.has(life, item)
		if not has then
			return { ok = false, error = why }
		end
		local most = city.ceil(item)
		if most < 1 then
			return { ok = false, error = "Nobody in the city buys just that. Put up more of it." }
		end
		local from = city.saleFrom(item, quick)
		low = num(low) and math.floor(low) or from
		if low < 1 then
			return { ok = false, error = "Pick a lowest price of at least 1 million won." }
		elseif low > most then
			return { ok = false, most = most }
		end
		-- (everything about it is worked out before it leaves the bag, so nothing can stop half way)
		local rv, used = {}, {}
		local pool = crowd(item)
		local many = whole(k, CFG.many[1], CFG.many[2])
		-- (the one the sell page showed is there, with the reason they gave)
		local keen, reason = city.wanter(life, uid, item, t)
		if keen and person(life, keen) then
			used[keen] = true
			table.insert(rv, { w = keen, s = reason })
		end
		if roll(k) < CFG.known then
			local key = pick(k, friendsFor(life, item))
			if key and not used[key] then
				used[key] = true
				table.insert(rv, { w = key })
			end
		end
		for _ = 1, 40 do
			if #rv >= many then
				break
			end
			local key = pick(k, pool)
			if key and not used[key] then
				used[key] = true
				table.insert(rv, { w = key })
			end
		end
		for i, r in rv do
			r.l = math.clamp(math.floor(most * between(k, if r.w == keen then CFG.keen else CFG.limit[1], CFG.limit[2])), 1, most)
			-- (each their own reason: no two say the same)
			r.s = r.s or (reason + i - 1)
		end
		-- (at the price the house suggests somebody always wants it)
		rv[1].l = math.max(rv[1].l, math.min(most, from))
		k.n += 1
		local S: any = { id = "C" .. k.n, i = item, low = low, k = 0, c = t, e = t + CFG.saleFor, nb = t + whole(k, CFG.first[1], CFG.first[2]), rv = rv, log = {} }
		if not items.take(life, item) then
			return { ok = false, error = "That changed while you waited. Look again." }
		end
		k.sales[S.id] = S
		return { ok = true, id = S.id, item = item }
	end

	function city.takeBack(data: any, a: any, uid: number, id: any, t: number): any
		local k = bookOf(data, a, uid, t)
		local S = type(id) == "string" and k.sales[id] or nil
		if not S then
			return { ok = false, error = "That sale is over." }
		end
		if S.h then
			return { ok = false, error = "Somebody has bid on it: it sells when the time is up." }
		end
		k.sales[id] = nil
		local to = giveTo(data, a, S.i, "c:" .. id .. ":" .. tostring(S.c))
		return { ok = true, item = S.i, to = to }
	end

	local function needed(S: any): number
		return if S.h then S.h.a + math.max(1, math.ceil(S.h.a * CFG.step)) else S.low
	end
	local function note(S: any, e: any)
		table.insert(S.log, e)
		while #S.log > CFG.keep do
			table.remove(S.log, 1)
		end
	end
	-- one of them bids (false: nobody goes higher)
	local function speak(k: any, life: any, S: any, at: number): boolean
		local need = needed(S)
		local can = {}
		for _, r in S.rv do
			if (r.l or 0) >= need and not (S.h and S.h.w == r.w) and person(life, r.w) then
				table.insert(can, r)
			end
		end
		-- (whoever wants it most speaks first)
		local r = if S.k == 0 and can[1] == S.rv[1] then can[1] else pick(k, can)
		if not r then
			return false
		end
		local who = person(life, r.w)
		local amount = math.min(r.l, if S.h and roll(k) < 0.3 then math.ceil(need * between(k, 1.03, 1.12)) else need)
		local say = nil
		if not r.b then
			r.b = true
			say = wantLine(who, S.i, r.s or 1)
		elseif roll(k) < 0.5 then
			say = pick(k, temperOf(who).bid)
		end
		S.h = { n = who.name, a = amount, w = r.w }
		S.k += 1
		note(S, { n = who.name, w = r.w, a = amount, t = at, say = say })
		-- (and whoever that was too much for says so, once)
		local over = needed(S)
		for _, o in S.rv do
			if o.b and not o.o and o ~= r and (o.l or 0) < over then
				local them = person(life, o.w)
				if them then
					o.o = true
					note(S, { n = them.name, w = o.w, t = at, say = pick(k, temperOf(them).out), out = true })
					break
				end
			end
		end
		return true
	end
	local function run(k: any, life: any, S: any, t: number)
		for _ = 1, 80 do
			local at = math.min(S.nb, S.e)
			if at > t or at >= S.e then
				return
			end
			if speak(k, life, S, at) then
				S.e = math.max(S.e, at + CFG.snipe)
				S.nb = at + whole(k, CFG.next[1], CFG.next[2])
			else
				-- (nobody goes higher: it's sold in a moment, or back in a moment; no waiting for nothing)
				S.e = math.min(S.e, at + (if S.h then CFG.going else CFG.nobody))
				S.last = true
				S.nb = S.e
			end
		end
	end
	function city.tendSales(data: any, a: any, uid: number, t: number): { any }
		local k = bookOf(data, a, uid, t)
		local events: { any } = {}
		if next(k.sales) == nil then
			return events
		end
		local life = lifeOf(data)
		local list = {}
		for _, S in k.sales do
			table.insert(list, S)
		end
		table.sort(list, function(x, y)
			return x.c < y.c or (x.c == y.c and x.id < y.id)
		end)
		for _, S in list do
			run(k, life, S, t)
			if t >= S.e then
				k.sales[S.id] = nil
				if S.h then
					local fee, paid = cut(S.h.a)
					payTo(data, paid)
					table.insert(events, { k = "sold", L = S.id, item = S.i, price = S.h.a, fee = fee, money = paid, who = S.h.n, w = S.h.w, say = pick(k, folk.THANKS) })
				else
					local to = giveTo(data, a, S.i, "c:" .. S.id .. ":" .. tostring(S.c))
					table.insert(events, { k = "unsold", L = S.id, item = S.i, price = S.low, to = to })
				end
			end
		end
		return events
	end

	-- the face, the name and the job of somebody who bids (for the list under the price)
	function city.faces(life: any, log: { any }?): { [string]: any }
		local out = {}
		for _, e in log or {} do
			if type(e.w) == "string" and out[e.w] == nil then
				local p = person(life, e.w)
				if p then
					out[e.w] = { name = p.name, job = p.job, look = p.look, age = p.age, known = p.known }
				end
			end
		end
		return out
	end
	function city.saleEntry(life: any, S: any, uid: number): any
		local now = if S.h then S.h.a else S.low
		return {
			id = S.id,
			v = { g = items.code(S.i), q = S.i.q, m = "a", p = now, e = S.e, c = S.c, k = S.k, s = uid, st = S.low, bh = table.clone(S.log) },
			city = { sale = true, by = S.h and S.h.n, low = S.low, gets = after(now), last = S.last == true or nil, people = city.faces(life, S.log) },
		}
	end
	function city.saleEntries(data: any, a: any, uid: number, t: number): { any }
		local k = bookOf(data, a, uid, t)
		local life = lifeOf(data)
		local out = {}
		for _, S in k.sales do
			table.insert(out, city.saleEntry(life, S, uid))
		end
		table.sort(out, function(x, y)
			return x.v.e < y.v.e or (x.v.e == y.v.e and x.id < y.id)
		end)
		return out
	end

	-- ── SOMEBODY ASKS about what you have up for players ────────────────────
	local function clear(k: any, r: any, t: number)
		r.w, r.a, r.e, r.s, r.ask, r.yes = nil, nil, nil, nil, nil, nil
		r.nx = t + whole(k, CFG.askAgain[1], CFG.askAgain[2])
	end
	-- (the way people say a number)
	local function round(n: number): number
		local to = if n >= 20000 then 500 elseif n >= 2000 then 50 elseif n >= 200 then 5 else 1
		return math.max(1, math.floor(n / to) * to)
	end
	-- ups: { { id, item, price (a fixed one's), bids, quick } }
	function city.wants(data: any, a: any, uid: number, ups: { any }, t: number): { any }
		local k = bookOf(data, a, uid, t)
		local events: { any } = {}
		local live = {}
		for _, u in ups do
			live[u.id] = true
		end
		for id, r in table.clone(k.asks) do
			-- (yours to answer while it's up; a SELL waits a little for the listing to come back)
			if not live[id] and not (r.yes and t - r.yes < CFG.sure) then
				k.asks[id] = nil
			end
		end
		local life = lifeOf(data)
		if not life then
			return events
		end
		for _, u in ups do
			local r = k.asks[u.id]
			if not r then
				r = { n = 0, nx = t + whole(k, CFG.askFirst[1], CFG.askFirst[2]) }
				k.asks[u.id] = r
			end
			if r.yes and t - r.yes >= CFG.sure then
				r.yes = nil -- (the listing never came down: it's still up, and so is their offer)
			end
			if r.w and not r.yes and (t >= r.e or (u.bids or 0) > 0 or not person(life, r.w)) then
				clear(k, r, t)
			end
			if not r.w and r.n < CFG.asks and (u.bids or 0) == 0 and t >= r.nx and t - (k.askAt or -1e12) >= CFG.askGap then
				local most = city.ceil(u.item)
				-- (never less than SELL NOW leaves you, never over the most anybody here pays)
				local amount = math.clamp(round(math.floor(most * between(k, CFG.askShare[1], CFG.askShare[2]) + 0.5)), math.min(most, city.saleFrom(u.item, u.quick or 0)), most)
				local full = u.price ~= nil and amount >= u.price
				amount = if full then u.price else amount
				local key = if roll(k) < CFG.known then pick(k, friendsFor(life, u.item)) else nil
				key = key or pick(k, crowd(u.item))
				local who = key and person(life, key)
				if who and amount >= 1 and after(amount) >= (u.quick or 0) then
					r.w, r.a, r.ask, r.s, r.e = key, amount, u.price, whole(k, 1, 40), t + whole(k, CFG.askStays[1], CFG.askStays[2])
					r.n += 1
					k.askAt = t
					table.insert(events, { k = "ask", L = u.id, item = u.item, who = who.name, a = amount, full = full })
				else
					r.nx = t + whole(k, CFG.askAgain[1], CFG.askAgain[2])
				end
			end
		end
		return events
	end
	-- the offer that stands on a listing, as a screen shows it
	function city.askOn(data: any, a: any, uid: number, id: string, t: number): any
		local k = bookOf(data, a, uid, t)
		local r = k.asks[id]
		if not (r and r.w and (r.yes or t < r.e)) then
			return nil
		end
		local who = person(lifeOf(data), r.w)
		if not who then
			return nil
		end
		return {
			name = who.name, first = who.first, job = who.job, look = who.look, age = who.age, rank = who.rank,
			a = r.a, gets = after(r.a), full = r.ask ~= nil and r.a >= r.ask, left = math.max(0, r.e - t), yes = r.yes ~= nil or nil,
		}
	end
	function city.askLine(data: any, a: any, uid: number, id: string, item: any, t: number): string?
		local r = bookOf(data, a, uid, t).asks[id]
		local who = r and r.w and person(lifeOf(data), r.w)
		return if who then wantLine(who, item, r.s or 1) else nil
	end
	function city.answer(data: any, a: any, uid: number, id: any, yes: boolean, t: number): any
		local k = bookOf(data, a, uid, t)
		local r = type(id) == "string" and k.asks[id] or nil
		local who = r and r.w and person(lifeOf(data), r.w)
		if not (r and who and t < r.e) then
			return { ok = false, error = "They have gone. Somebody else will ask." }
		end
		if not yes then
			local line = pick(k, temperOf(who).out)
			clear(k, r, t)
			return { ok = true, who = who.name, line = line }
		end
		r.yes = t
		return { ok = true, who = who.name, a = r.a }
	end
	function city.forget(data: any, a: any, uid: number, id: any, t: number)
		local k = bookOf(data, a, uid, t)
		local r = type(id) == "string" and k.asks[id] or nil
		if r and r.w then
			clear(k, r, t)
		end
	end
	-- your listing came back to you (why: "cancelled" | "expired"): it goes to whoever you said yes to,
	-- or, when its time ran out unsold, to whoever stands there with the price you asked
	function city.deal(data: any, a: any, uid: number, id: any, item: any, why: any, t: number): any
		local k = bookOf(data, a, uid, t)
		local r = type(id) == "string" and k.asks[id] or nil
		if not (r and r.w) or not items.valid(item) then
			return nil
		end
		local sure = r.yes ~= nil and t - r.yes < CFG.sure
		local asked = why == "expired" and r.ask ~= nil and r.a >= r.ask and t < r.e
		local who = person(lifeOf(data), r.w)
		if not who or not ((why == "cancelled" and sure) or (why == "expired" and (sure or asked))) then
			return nil
		end
		k.asks[id] = nil
		local price = math.min(r.a, math.max(1, city.ceil(item))) -- (never more than anybody here pays)
		local fee, paid = cut(price)
		return { price = price, fee = fee, money = paid, who = who.name, w = r.w, say = pick(k, folk.THANKS) }
	end
end

return Buyers
