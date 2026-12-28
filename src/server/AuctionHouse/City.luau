--[[
	THE CITY'S OWN SHELF AT THE AUCTION HOUSE (server/AuctionHouse, pure logic: no services, no yields).

	On a quiet server nobody has anything up, so the house was an empty page. Now the people of the
	city sell there too: a shelf of about two dozen things, made for THIS player (near their rank and
	class, a few dreams above it), put up by people with a name, a face and a reason
	(Games/BitLeveling/MarketFolk, the guilds' gear keepers, and people from the player's own life).
	It changes all day: things sell, new ones come, auctions run and end.

	WHERE IT LIVES. In the player's own profile (data.auction.city), next to the money and the bag it
	trades with. Every step here is one plain change of that one table: it can't half happen, nothing
	is written to a DataStore by it, and it goes on working when the players' ledger can't be reached.
	The players' listings (Ledger, Stores) are a different thing and never meet it: a city id starts
	with N, a player's with L.

	MONEY CAN'T BE MADE HERE. Two numbers hold it, and tests/city_market_check walks them over every
	weapon, wearable and material in the game:
		floor(item)   the least anybody in the city ever takes for it: over what any shop pays for one
		ceil(item)    the most anybody in the city ever pays for it: after the house's fee it is less
		              than the cheapest way to buy one (the city's floor, or a shop with every discount)
	Haggling, friends' prices and a won auction all stop at the floor.

		local city = City.bind({ sim, items, Weapons, Forge, now, cut, payTo, giveTo, folk, seed? })
		city.tend(data, a, uid, t)   -> events     the shelf kept: sold, new, bid on, ended
		city.entries(data, a, t)     -> { entry }  as the browse list wants them (rowExtra on each)
		city.buy / bid / haggle(data, a, uid, id, amount, t) -> result
		city.floor(item), city.ceil(item), city.source(item)
	They buy from the player too: Buyers.luau, in this same book. And now and then one of them brings a
	story with the thing: Tales.luau.

	data.auction.city = { v, life, rank, class, s (random), n (last id), at, shelf = { [id] = L },
	                      know = { [who] = { n = times you bought, m = mood } }, sales, asks (Buyers),
	                      tales (Tales) }
	L = { id, w = who, ln = which line, i = item, m = "f" | "a", p (price; an auction's high bid or
	      start), st, b?, c, e, k = bids, h = { n, a, me? }, bh = { last bids }, rv = { { w, l } },
	      nb = when somebody answers, mine = your held bid, hg = { r, a } (a haggle: one a listing),
	      kn = why it's cheaper for you, tl = the story that comes with it (Tales) }
]]

local City = {}

City.CONFIG = {
	-- how many of each are up: { weapons of your class, other classes', wearables, materials, dreams }
	shelf = { own = 7, other = 3, wear = 7, mats = 5, dream = 2 },
	auctions = 0.34, -- the share that is an auction
	fixedFor = { 1500, 16000 }, -- seconds a fixed price stays up
	auctionFor = { 420, 7200 },
	soon = 260, -- there is always an auction ending within this
	rival = { 0.94, 1.22 }, -- what the keenest rival at an auction would pay, over what it's worth
	start = { 0.38, 0.62 }, -- where an auction starts
	step = 0.05, -- a bid beats the last by this much (at least 1)
	snipe = 40, -- a bid this near the end moves the end this far off
	answer = { 6, 22 }, -- a rival thinks this long before beating you
	idle = { 45, 240 }, -- and this long when it's only them
	known = 3, -- at most this many of the sellers are people from your own life
	knownOff = { 0.05, 0.07, 0.09, 0.11 }, -- friend, close, trusted, bound
	keep = 8, -- bids an auction remembers
}

local LOW, HIGH = "f", "a"

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end
local function num(x: any): number?
	return if type(x) == "number" and x == x and x > -1e15 and x < 1e15 then x else nil
end

function City.bind(ctx: any): any
	local CFG = City.CONFIG
	local sim, items, Weapons, Forge = ctx.sim, ctx.items, ctx.Weapons, ctx.Forge
	local pack = sim and sim.pack or {}
	local folk = ctx.folk
	local gearDefs = ctx.gear or pack.gear or {}
	local cut, payTo, giveTo = ctx.cut, ctx.payTo, ctx.giveTo
	local city: any = {}

	-- ── the two prices that hold everything ─────────────────────────────────
	local LEAST = (Forge and Forge.ECONOMY.least) or { shop = 0.35, forge = 0.5, city = 0.86 }
	-- the least anybody in the city takes
	local function floorOf(item: any): number
		return math.max(1, math.ceil(items.worth(item) * LEAST.city - 1e-6))
	end
	-- the cheapest way anybody could come by one of these: the city's floor, a shop with every
	-- discount there is, or made up at the Forge (Forge.leastCost)
	local function source(item: any): number
		local n = floorOf(item)
		if item.k == "c" then
			n = math.min(n, if Forge then Forge.ECONOMY.supply.crystal * item.q else n)
		elseif item.k == "o" then
			n = math.min(n, if Forge then Forge.corePrice(item.r) * item.q else n)
		elseif item.k == "w" then
			local base, stars, shiny, list = Weapons.parse(item.g)
			if Forge and Forge.leastCost then
				local made = Forge.leastCost(base, stars, shiny == true)
				for _, e in list or {} do
					made += Forge.enchantSpent(Weapons.byId[base].grade, e.lv) * 0.6 * (1 - LEAST.forge)
				end
				n = math.min(n, made)
			end
		else
			local def = gearDefs[item.g]
			for _, price in { def and def.price or 0, def and def.shelfPrice or 0, items.worth(item) * 1.6 } do
				if price > 0 then
					n = math.min(n, price * (1 - LEAST.shop))
				end
			end
		end
		return math.max(1, math.floor(n + 1e-6))
	end
	-- the most anybody in the city pays: what the seller is left with is less than one costs
	local function ceilOf(item: any): number
		local least = source(item)
		local p = math.max(0, math.floor(least / 0.9) + 2)
		while p > 0 do
			local _, paid = cut(p)
			if paid < least then
				break
			end
			p -= 1
		end
		return p
	end
	city.source, city.floor, city.ceil = source, floorOf, ceilOf

	-- ── chance, from the book's own seed (the same book, the same shelf) ─────
	local function roll(k: any): number
		k.s = (k.s * 48271) % 2147483647
		return k.s / 2147483647
	end
	local function between(k: any, a: number, b: number): number
		return a + roll(k) * (b - a)
	end
	local function whole(k: any, a: number, b: number): number
		return a + math.floor(roll(k) * (b - a + 1) * 0.999999)
	end
	local function pick(k: any, list: { any }): any
		return if #list == 0 then nil else list[whole(k, 1, #list)]
	end

	-- ── the player's side ───────────────────────────────────────────────────
	local function lifeOf(data: any): any
		local life = data and data.life
		return if type(life) == "table" and life.alive then life else nil
	end
	local HW = ctx.HW
	local function rankOf(life: any): number
		local ok, r = pcall(function()
			return HW.playerRank(sim, life)
		end)
		return if ok and type(r) == "number" then math.clamp(math.floor(r), 0, 6) else 0
	end
	local function classOf(life: any): string?
		for _, c in Weapons.CLASSES do
			if life.flags and life.flags["class_" .. c] then
				return c
			end
		end
		return nil
	end

	-- ── who sells ───────────────────────────────────────────────────────────
	-- the people of your own life who could have something up: grown, alive, not another player's
	-- Hunter, and somebody you'd do business with
	local KNOWS = { friend = "friend", acquaintance = "acquaintance", sibling = "sibling", mentor = "mentor", rival = "cold" }
	local function stepOf(bond: number): number
		local B = pack.bonds
		if B and B.stepOf then
			return B.stepOf(bond)
		end
		return if bond >= 90 then 5 elseif bond >= 75 then 4 elseif bond >= 55 then 3 elseif bond >= 30 then 2 else 1
	end
	local function inParty(life: any, relId: any): boolean
		for _, m in (type(life.party) == "table" and life.party.members) or {} do
			if m.rel == relId then
				return true
			end
		end
		return false
	end
	-- how somebody you know feels about selling to you: what they say, and how much less
	local function standing(life: any, rel: any): (string, number)
		local step = stepOf(rel.bond or 0)
		local bond = rel.bond or 0
		if bond < 22 or (rel.kind == "rival" and step < 2) then
			return "cold", 0
		end
		local off = CFG.knownOff[math.clamp(step - 1, 1, 4)]
		if step < 2 then
			off = 0.03
		end
		if inParty(life, rel.id) then
			return "party", math.max(off, 0.06)
		end
		local g = life.gd and life.gd.guild
		if g and rel.guild == g then
			return "guild", math.max(off, 0.05)
		end
		local kind = KNOWS[rel.kind]
		return if kind == nil or kind == "cold" then "friend" else kind, off
	end
	local function relById(life: any, id: number): any
		for _, r in (life and life.relations) or {} do
			if r.id == id then
				return r
			end
		end
		return nil
	end
	local function canSell(rel: any): boolean
		return type(rel) == "table" and rel.alive == true and rel.userId == nil and (rel.age or 0) >= 18 and KNOWS[rel.kind] ~= nil and type(rel.first) == "string"
	end

	-- a guild's people, whoever is on the gear desk ("g:<guild>:<place>")
	local guilds = pack.hunterWorld and pack.hunterWorld.guilds
	local function guildSellers(life: any): { string }
		local out = {}
		if not guilds or not guilds.people or not guilds.byId then
			return out
		end
		local here = life and pack.districts and pack.districts[life.district or ""]
		local country = here and here.country
		local ids = {}
		for id, g in guilds.byId do
			if (country == nil or g.country == country) and (g.tier == "top" or g.tier == "major" or g.tier == "mid") then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		return ids
	end

	-- a seller from the key a listing keeps: { key, name, age, rank, class, job, temper, look, line(kind, n),
	-- known (what they say to you), off } or nil (they're gone)
	local function person(life: any, key: any): any
		if type(key) ~= "string" then
			return nil
		end
		local kind, rest = string.match(key, "^(%l):(.+)$")
		if kind == "f" then
			local p = folk and folk.byId[rest]
			if not p then
				return nil
			end
			return {
				key = key, name = p.first .. " " .. p.last, first = p.first, age = p.age, rank = p.rank or 0, class = p.class, job = p.job,
				temper = p.temper, def = p,
				look = { person = "market:" .. p.id, rank = p.rank or 0, class = p.class, civilian = (p.rank or 0) == 0, mixed = true, overrides = p.look },
				line = function(k: string, n: number): string
					return folk.line(p, k, n)
				end,
			}
		elseif kind == "g" then
			local gid, at = string.match(rest, "^(.+):(%d+)$")
			local g = guilds and guilds.byId and guilds.byId[gid or ""]
			local m = g and guilds.people and guilds.people.members(g)[tonumber(at) or 0]
			if not m then
				return nil
			end
			local ok, look = pcall(guilds.people.look, g, m)
			local G = folk and folk.GUILD
			return {
				key = key, name = m.name, first = string.match(m.name, "^%S+") or m.name, age = 30, rank = m.rank or 1, class = m.class,
				job = string.format(G and G.job or "%s", g.short or g.name), temper = G and G.temper or "fair", guild = gid,
				look = if ok and type(look) == "table" then look else { person = m.person, rank = m.rank, class = m.class },
				line = function(k: string, n: number): string
					return folk.line(G, k, n)
				end,
			}
		elseif kind == "r" then
			local rel = life and relById(life, tonumber(rest) or -1)
			if not canSell(rel) then
				return nil
			end
			local how, off = standing(life, rel)
			local look: any = { person = tostring(life.id) .. ":" .. tostring(rel.id), rank = rel.rank or 0, class = rel.class, civilian = (rel.rank or 0) == 0, mixed = true }
			if ctx.lookOf then
				local ok, l = pcall(ctx.lookOf, life, rel)
				if ok and type(l) == "table" then
					look = l
				end
			end
			local def = pack.relationKinds and pack.relationKinds[rel.kind]
			local job = if how == "party" then "In your party" elseif how == "guild" then "In your guild" elseif type(rel.role) == "string" and #rel.role <= 34 then (string.upper(string.sub(rel.role, 1, 1)) .. string.sub(rel.role, 2)) else ("Your " .. string.lower(def and def.name or rel.kind))
			local says = folk and folk.KNOWN[how] or { "It's yours if you want it." }
			return {
				key = key, name = rel.first .. (if type(rel.last) == "string" and rel.last ~= "" then " " .. rel.last else ""), first = rel.first, age = rel.age, rank = rel.rank or 0, class = rel.class,
				job = job, temper = if how == "cold" then "gruff" else "soft", known = how, off = off, rel = rel, look = look,
				line = function(_k: string, n: number): string
					return says[(math.max(1, n) - 1) % #says + 1]
				end,
			}
		elseif kind and rest and city.others then
			return city.others(life, kind, rest, key) -- (Tales: who only comes with a story)
		end
		return nil
	end
	city.person = person

	-- ── what goes on the shelf ──────────────────────────────────────────────
	-- the weapons and wearables a shelf may have, by class and grade (never a one-of-a-kind thing, nor a weapon
	-- only one kind of Gate has: that one you go and get)
	local pools: any = nil
	local function poolsOf(): any
		if pools then
			return pools
		end
		local w, a, fine = {}, {}, {}
		for _, d in Weapons.list do
			if Weapons.sold(d) then
				local key = d.class .. d.grade
				w[key] = w[key] or {}
				table.insert(w[key], d.id)
			end
		end
		local ids = {}
		for id, def in gearDefs do
			local wd = type(def) == "table" and def.wearable
			if type(wd) == "table" and type(id) == "string" and string.sub(id, 1, 3) == "wr_" then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		for _, id in ids do
			local def = gearDefs[id]
			local wd = def.wearable
			-- (only what Gates drop or a shop sells: a quest's piece is earned)
			local src = ctx.Wearables and ctx.Wearables.byId[id]
			if not src or (src.source ~= "quest" and not src.quest) then
				local g = wd.grade or 1
				local into = if def.rarity == "epic" or def.rarity == "legendary" then fine else a
				into[g] = into[g] or {}
				table.insert(into[g], { id = id, class = wd.class })
			end
		end
		pools = { w = w, a = a, fine = fine }
		return pools
	end

	local function gradeNear(k: any, rank: number): number
		local r = math.max(1, rank)
		local x = roll(k)
		local g = if x < 0.5 then r elseif x < 0.72 then r - 1 elseif x < 0.96 then r + 1 else r - 2
		return math.clamp(g, 1, 6)
	end
	-- a weapon of a class near a rank: stars by chance, now and then an enchant or a shine
	local function weaponItem(k: any, class: string, grade: number, dream: boolean): any
		local P = poolsOf()
		local list = P.w[class .. grade]
		if not list then
			return nil
		end
		local x = roll(k)
		local stars = if dream then (if x < 0.55 then 3 else 2) else (if x < 0.62 then 1 elseif x < 0.93 then 2 else 3)
		local shiny = roll(k) < (if dream then 0.3 else 0.02)
		local id = Weapons.gearId(pick(k, list), stars, shiny)
		local item = { k = "w", g = id }
		return if gearDefs[id] and items.valid(item) then item else nil
	end
	local function wearItem(k: any, class: string?, grade: number, dream: boolean): any
		local P = poolsOf()
		local list = {}
		for _, e in (if dream then P.fine else P.a)[grade] or {} do
			if e.class == nil or e.class == "any" or class == nil or e.class == class or roll(k) < 0.12 then
				table.insert(list, e.id)
			end
		end
		local id = pick(k, list)
		return if id then { k = "a", g = id } else nil
	end
	-- (for a seller with a story: this grade or the nearest under it; `kinds`: only these places)
	local function weaponOf(k: any, class: string, grade: number, stars: number): any
		local P = poolsOf()
		for g = grade, 1, -1 do
			local list = P.w[class .. g]
			if list and #list > 0 then
				local id = Weapons.gearId(pick(k, list), stars, false)
				return if gearDefs[id] then { k = "w", g = id } else nil
			end
		end
		return nil
	end
	local function wearOf(k: any, class: string?, grade: number, kinds: { string }?): any
		local P = poolsOf()
		for g = grade, 1, -1 do
			local list = {}
			for _, from in { P.fine, P.a } do
				for _, e in from[g] or {} do
					local w = gearDefs[e.id].wearable
					if (e.class == nil or e.class == "any" or class == nil or e.class == class) and (kinds == nil or table.find(kinds, w.kind) ~= nil) then
						table.insert(list, e.id)
					end
				end
			end
			if #list > 0 then
				return { k = "a", g = pick(k, list) }
			end
		end
		return nil
	end
	local function matItem(k: any, rank: number): any
		if roll(k) < 0.5 then
			local many = ({ 12, 18, 30, 60, 100, 180 })[math.clamp(rank, 1, 6)]
			return { k = "c", q = math.max(4, math.floor(many * between(k, 0.5, 1.8) / 2 + 0.5) * 2) }
		end
		local x = roll(k)
		local g = math.clamp((if x < 0.55 then rank elseif x < 0.8 then rank - 1 else rank + 1), 1, 6)
		return { k = "o", r = g, q = if g >= 5 then 1 else whole(k, 1, 3) }
	end

	-- who'd have such a thing: somebody of the city not already on the shelf, or a guild
	local KIND = { w = "w", a = "a", c = "m", o = "m" }
	local function sellerFor(k: any, life: any, item: any, busy: { [string]: boolean }, dream: boolean): string?
		local kind = KIND[item.k]
		local f = items.facts(item)
		local grade = math.max(1, f.grade or 1)
		local fits, any = {}, {}
		for _, p in (folk and folk.FOLK) or {} do
			local key = "f:" .. p.id
			if p.sells[kind] and not busy[key] then
				local ok = grade <= (p.max or 6) and (p.only == nil or kind ~= "w" or p.only == f.class)
				-- (somebody who found out they were a Mage sells anything but a Mage's weapon)
				if p.wrong and f.class == p.class then
					ok = false
				end
				if dream and not p.fine then
					ok = false
				end
				if ok then
					table.insert(fits, key)
					-- (a Hunter sells what a Hunter like them would have used)
					if kind == "w" and (p.rank or 0) > 0 and p.class == f.class then
						table.insert(fits, key)
						table.insert(fits, key)
					end
				elseif grade <= (p.max or 6) and not p.only and not p.wrong then
					table.insert(any, key)
				end
			end
		end
		if #fits == 0 or (kind ~= "a" and roll(k) < 0.16) then
			local gs = guildSellers(life)
			for _ = 1, 4 do
				local gid = pick(k, gs)
				if gid then
					local n = #guilds.people.members(guilds.byId[gid])
					local key = "g:" .. gid .. ":" .. whole(k, math.min(2, n), n)
					-- (and nobody with the name of somebody who's already here: you'd think they sold twice)
					local who = if busy["g:" .. gid] then nil else person(life, key)
					if who and not busy["n:" .. who.name] then
						return key
					end
				end
			end
		end
		return pick(k, if #fits > 0 then fits else any)
	end
	local function busyKey(key: string): string
		return if string.sub(key, 1, 2) == "g:" then (string.match(key, "^(g:.+):%d+$") or key) else key
	end

	-- the people who bid against you: Hunters of the city, each with what it's worth to them. The
	-- keenest one always goes past the floor, so nothing is ever won for less than the city takes
	local function rivalsFor(k: any, item: any, sellerKey: string): { any }
		local worth = items.worth(item)
		local floor = floorOf(item)
		local out, used = {}, { [sellerKey] = true }
		local many = whole(k, 2, 3)
		local list = {}
		for _, p in (folk and folk.FOLK) or {} do
			table.insert(list, "f:" .. p.id)
		end
		for i = 1, many do
			local key = nil
			for _ = 1, 8 do
				key = pick(k, list)
				if key and not used[key] then
					break
				end
			end
			if key and not used[key] then
				used[key] = true
				local limit = if i == 1 then worth * between(k, CFG.rival[1], CFG.rival[2]) else worth * between(k, 0.6, 1)
				limit = math.max(1, math.floor(limit))
				if i == 1 then
					limit = math.max(limit, math.ceil(floor * (1 + CFG.step) + 2))
				end
				table.insert(out, { w = key, l = limit })
			end
		end
		return out
	end

	local function least(L: any): number
		if L.h then
			return L.h.a + math.max(1, math.ceil(L.h.a * CFG.step))
		end
		return L.st
	end
	city.least = least
	local function putBid(L: any, name: string, amount: number, t: number, me: boolean?, key: string?, say: string?)
		L.h = { n = name, a = amount, me = me, w = key }
		L.p = amount
		L.k = (L.k or 0) + 1
		L.bh = L.bh or {}
		table.insert(L.bh, { n = name, a = amount, t = t, me = me, w = key, say = say })
		while #L.bh > CFG.keep do
			table.remove(L.bh, 1)
		end
	end

	-- the keenest rival still in, other than whoever leads: the one that answers next
	local function nextRival(k: any, life: any, L: any): any
		local need = least(L)
		local can = {}
		for _, r in L.rv or {} do
			if r.l >= need and not (L.h and L.h.w == r.w) and person(life, r.w) then
				table.insert(can, r)
			end
		end
		return if #can == 0 then nil else pick(k, can)
	end
	local function rivalBids(k: any, life: any, L: any, t: number): boolean
		local r = nextRival(k, life, L)
		if not r then
			return false
		end
		local need = least(L)
		-- (mostly the next step; somebody keen jumps a bit)
		local a = math.min(r.l, if roll(k) < 0.25 then math.ceil(need * between(k, 1.02, 1.1)) else need)
		local who = person(life, r.w)
		-- (beating you, they say something; among themselves, now and then. The first time they bid
		-- it's why they want it, after that it's how far they'd still go)
		local temper = folk.TEMPERS[who.temper] or folk.TEMPERS.fair
		local again = false
		for _, b in L.bh or {} do
			again = again or b.w == r.w
		end
		local why = folk.WANTS and folk.WANTS[KIND[L.i.k]]
		local say = if (L.h and L.h.me) or roll(k) < 0.3 then pick(k, if again or not why then temper.bid else why) else nil
		putBid(L, who.name, a, t, nil, r.w, say)
		return true
	end

	-- a listing of an item by somebody, priced
	local function list(k: any, life: any, item: any, key: string, t: number, opts: any): any
		local who = person(life, key)
		if not who then
			return nil
		end
		local worth = items.worth(item)
		local ask = (who.def and who.def.ask or 1.02) * between(k, 0.97, 1.09)
		local kn = nil
		local mood = k.know[key]
		if who.known then
			kn = who.known
			ask *= 1 - (who.off or 0)
		elseif mood and (mood.n or 0) >= 1 and (mood.m or 0) >= 0 then
			kn = "again"
			ask *= 0.96
		elseif mood and (mood.m or 0) < 0 then
			kn = "cold"
		end
		k.n += 1
		local L: any = { id = "N" .. k.n, w = key, ln = whole(k, 1, 6), i = item, c = t, k = 0, kn = kn }
		local price = math.max(floorOf(item), math.floor(worth * ask + 0.5))
		-- (a round number, the way people write a price)
		if price >= 200 then
			local to = if price >= 20000 then 500 elseif price >= 2000 then 50 elseif price >= 600 then 10 else 5
			price = math.max(floorOf(item), math.floor(price / to + 0.5) * to)
		end
		if opts.auction then
			L.m = HIGH
			L.st = math.max(1, math.floor(worth * between(k, CFG.start[1], CFG.start[2])))
			L.p = L.st
			L.rv = rivalsFor(k, item, key)
			L.e = t + math.floor(opts.len or between(k, CFG.auctionFor[1], CFG.auctionFor[2]))
			if worth >= 8 and roll(k) < 0.45 then
				L.b = math.max(price, math.ceil(worth * between(k, 1.12, 1.3)), floorOf(item) + 1)
			end
			-- (it has been up a while: a few have bid)
			for _ = 1, whole(k, 0, 4) do
				if L.p < worth * 0.72 then
					rivalBids(k, life, L, t - whole(k, 60, 1500))
				end
			end
			table.sort(L.bh or {}, function(x, y)
				return x.a < y.a
			end)
			L.nb = t + math.floor(between(k, CFG.idle[1], CFG.idle[2]))
		else
			L.m = LOW
			L.p, L.st = price, price
			L.e = t + math.floor(opts.len or between(k, CFG.fixedFor[1], CFG.fixedFor[2]))
		end
		return L
	end

	-- ── the book ────────────────────────────────────────────────────────────
	-- whatever was saved, made safe: known people, things that exist, sane numbers. What can't be
	-- read goes, and money held on it comes back
	local function clean(data: any, a: any, uid: number, t: number): any
		local k = a.city
		if type(k) ~= "table" then
			k = {}
			a.city = k
		end
		k.v = 1
		k.s = math.clamp(math.floor(num(k.s) or ((hash(tostring(uid) .. ":" .. tostring(ctx.seed or t)) % 2147483646) + 1)), 1, 2147483646)
		k.n = math.clamp(math.floor(num(k.n) or 0), 0, 1e9)
		k.at = num(k.at) or t
		local know = {}
		local n = 0
		for key, v in (if type(k.know) == "table" then k.know else {}) do
			if type(key) == "string" and #key <= 80 and type(v) == "table" and n < 80 then
				n += 1
				know[key] = { n = math.clamp(math.floor(num(v.n) or 0), 0, 999), m = math.clamp(math.floor(num(v.m) or 0), -3, 3) }
			end
		end
		k.know = know
		local shelf = {}
		for id, L in (if type(k.shelf) == "table" then k.shelf else {}) do
			local ok = type(id) == "string" and string.match(id, "^N%d+$") ~= nil and type(L) == "table" and items.valid(L.i) and type(L.w) == "string"
				and (L.m == LOW or L.m == HIGH) and num(L.p) ~= nil and L.p >= 1 and num(L.e) ~= nil and num(L.c) ~= nil and num(L.st) ~= nil
			if ok then
				L.id = id
				L.k = num(L.k) or 0
				L.ln = num(L.ln) or 1
				L.mine = num(L.mine)
				if L.m == HIGH then
					L.rv = if type(L.rv) == "table" then L.rv else {}
					L.nb = num(L.nb) or t
					if L.h ~= nil and (type(L.h) ~= "table" or num(L.h.a) == nil) then
						L.h = nil
					end
				end
				shelf[id] = L
			elseif type(L) == "table" and num(L.mine) and L.mine > 0 then
				payTo(data, math.floor(L.mine))
			end
		end
		k.shelf = shelf
		if city.cleanMine then
			city.cleanMine(k, data, a, t) -- (Buyers: what is up with the city, and who asked)
		end
		if city.cleanTales then
			city.cleanTales(k, t)
		else
			for id, L in shelf do
				if L.tl ~= nil or L.q == "tale" then
					shelf[id] = nil -- (a story this game doesn't have)
				end
			end
		end
		return k
	end
	-- (once a session's table: the check is for what a save brought, not for what this file wrote)
	local cleaned = setmetatable({}, { __mode = "k" })
	local function bookOf(data: any, a: any, uid: number, t: number): any
		local k = a.city
		if type(k) ~= "table" or not cleaned[k] then
			k = clean(data, a, uid, t)
			cleaned[k] = true
		end
		return k
	end
	city.book = bookOf

	local function sorted(shelf: any): { any }
		local out = {}
		for _, L in shelf do
			table.insert(out, L)
		end
		table.sort(out, function(x, y)
			if x.e ~= y.e then
				return x.e < y.e
			end
			return x.id < y.id
		end)
		return out
	end

	-- ── an auction runs: rivals answer, the end comes ───────────────────────
	local function runAuction(k: any, data: any, a: any, life: any, L: any, t: number, events: { any })
		local guard = 0
		while guard < 60 do
			guard += 1
			local at = math.min(L.nb or L.e, L.e)
			if at > t then
				return
			end
			if at >= L.e then
				-- (nobody walks off with a thing for less than the city takes: the keenest rival is
				-- there at the end. By the way rivals are made this never has to happen)
				if L.h and L.h.me and L.h.a < floorOf(L.i) and rivalBids(k, life, L, L.e) then
					L.e += CFG.snipe
				else
					break
				end
			else
				local lead = L.h and L.h.me
				local did = rivalBids(k, life, L, at)
				if did and L.e - at < CFG.snipe then
					L.e = at + CFG.snipe
				end
				L.nb = if did then at + math.floor(between(k, CFG.idle[1], CFG.idle[2])) else math.huge
				if not did then
					L.nb = L.e
					if lead and not L.quit then
						L.quit = true
						local r = L.rv and L.rv[1]
						local who = r and person(life, r.w)
						local temper = who and (folk.TEMPERS[who.temper] or folk.TEMPERS.fair)
						table.insert(events, { k = "quit", L = L.id, who = who and who.name, line = temper and pick(k, temper.out), item = L.i })
					end
					if L.nb <= at then
						break
					end
					-- (nobody left to answer: it runs to its end)
					if L.e > t then
						return
					end
				end
			end
			-- beaten: the money is back this moment
			if L.mine and not (L.h and L.h.me) then
				local back = L.mine
				L.mine = nil
				L.was = back
				payTo(data, back)
				table.insert(events, { k = "outbid", L = L.id, by = L.h and L.h.n, a = L.h and L.h.a, back = back, item = L.i })
			end
		end
		if t >= L.e then
			if L.h and L.h.me then
				local paid = L.mine or L.h.a
				L.mine = nil
				local to = giveTo(data, a, L.i, "n:" .. L.id .. ":" .. tostring(L.c))
				k.shelf[L.id] = nil
				local rec = k.know[L.w] or { n = 0, m = 0 }
				rec.n += 1
				k.know[L.w] = rec
				local who = person(life, L.w)
				table.insert(events, { k = "won", L = L.id, item = L.i, price = paid, who = who and who.name, to = to })
			else
				k.shelf[L.id] = nil
				table.insert(events, { k = "gone", L = L.id, item = L.i, price = L.h and L.h.a, by = L.h and L.h.n, mine = L.was })
			end
		end
	end

	-- ── the shelf is kept ───────────────────────────────────────────────────
	local function countKinds(k: any, life: any): (any, any, number)
		local have = { own = 0, other = 0, wear = 0, mats = 0, dream = 0 }
		local busy = {}
		local auctions = 0
		for _, L in k.shelf do
			busy[busyKey(L.w)] = true
			local who = person(life, L.w)
			if who then
				busy["n:" .. who.name] = true
			end
			have[L.q or "own"] = (have[L.q or "own"] or 0) + 1
			if L.m == HIGH then
				auctions += 1
			end
		end
		return have, busy, auctions
	end
	local QUOTA = { "own", "wear", "mats", "other", "dream" }
	local function newListing(k: any, life: any, what: string, busy: any, t: number, opts: any): any
		local rank = math.max(1, k.rank or 1)
		local class = k.class
		for _ = 1, 12 do
			local item
			if what == "own" then
				item = weaponItem(k, class or pick(k, Weapons.CLASSES), gradeNear(k, rank), false)
			elseif what == "other" then
				item = weaponItem(k, pick(k, Weapons.CLASSES), gradeNear(k, rank), false)
			elseif what == "wear" then
				item = wearItem(k, class, gradeNear(k, rank), false)
			elseif what == "mats" then
				item = matItem(k, rank)
			else
				local g = math.clamp(rank + whole(k, 1, 2), 2, 6)
				item = if roll(k) < 0.6 then weaponItem(k, class or pick(k, Weapons.CLASSES), g, true) else wearItem(k, class, g, true)
			end
			if item and items.valid(item) then
				-- (not two of one thing on the shelf at once)
				local code, twice = items.code(item), false
				for _, L in k.shelf do
					if L.i.k ~= "c" and L.i.k ~= "o" and items.code(L.i) == code then
						twice = true
					end
				end
				local key = if twice then nil else (opts.key or sellerFor(k, life, item, busy, what == "dream"))
				if key then
					local L = list(k, life, item, key, t, opts)
					if L then
						L.q = what
						k.shelf[L.id] = L
						busy[busyKey(key)] = true
						local who = person(life, key)
						if who then
							busy["n:" .. who.name] = true
						end
						return L
					end
				end
			end
		end
		return nil
	end

	function city.tend(data: any, a: any, uid: number, t: number): { any }
		local k = bookOf(data, a, uid, t)
		local life = lifeOf(data)
		local events: { any } = {}
		local rank = if life then rankOf(life) else (k.rank or 1)
		local class = if life then classOf(life) else k.class
		local lifeId = if life then tostring(life.id) else k.life
		-- (another life, another rank or class: the shelf is made for who you are now. What you have
		-- a bid on stays)
		local fresh = k.life == nil
		if k.life ~= lifeId or k.rank ~= rank or k.class ~= class then
			local big = k.life ~= lifeId
			for id, L in table.clone(k.shelf) do
				local g = items.facts(L.i).grade or 0
				local far = big or (L.i.k ~= "c" and math.abs(g - math.max(1, rank)) > (if L.q == "dream" then 2 else 1)) or (L.q == "own" and class ~= nil and k.class ~= class)
				-- (somebody with a story came for you, not for your rank)
				if far and not L.mine and (big or not L.tl) then
					k.shelf[id] = nil
				end
			end
			k.life, k.rank, k.class = lifeId, rank, class
			fresh = fresh or big
		end
		-- what ran out while nobody looked
		for _, L in sorted(k.shelf) do
			if L.m == HIGH then
				runAuction(k, data, a, life, L, t, events)
			elseif L.e <= t then
				k.shelf[L.id] = nil
			elseif (string.sub(L.w, 1, 2) == "r:" or L.tl) and not person(life, L.w) then
				k.shelf[L.id] = nil -- (they're gone, or somebody else's life)
			end
		end
		-- and what comes in its place
		local have, busy, auctions = countKinds(k, life)
		local total = 0
		for _, q in QUOTA do
			total += CFG.shelf[q]
		end
		local function lenFor(isAuction: boolean): number?
			-- (a shelf made this moment has been going all day: ends are spread, some very near)
			if not fresh then
				return nil
			end
			local r = if isAuction then CFG.auctionFor else CFG.fixedFor
			return math.floor(between(k, math.min(300, r[1]), r[2]))
		end
		-- (somebody you know first: at most a few)
		if life then
			local known = 0
			for _, L in k.shelf do
				if string.sub(L.w, 1, 2) == "r:" then
					known += 1
				end
			end
			local could = {}
			for _, rel in life.relations or {} do
				if canSell(rel) and not busy["r:" .. tostring(rel.id)] then
					table.insert(could, rel)
				end
			end
			while known < CFG.known and #could > 0 and (fresh or roll(k) < 0.05) do
				local at = whole(k, 1, #could)
				local rel = table.remove(could, at)
				local what = if (rel.rank or 0) > 0 and roll(k) < 0.6 then "own" elseif roll(k) < 0.6 then "wear" else "mats"
				if have[what] < CFG.shelf[what] and newListing(k, life, what, busy, t, { key = "r:" .. tostring(rel.id), len = lenFor(false) }) then
					have[what] += 1
				end
				known += 1
			end
		end
		for _, q in QUOTA do
			local tries = 0
			while have[q] < CFG.shelf[q] and tries < 24 do
				tries += 1
				local isAuction = q ~= "mats" and auctions < math.floor(total * CFG.auctions) and roll(k) < CFG.auctions * 1.3
				if newListing(k, life, q, busy, t, { auction = isAuction, len = lenFor(isAuction) }) then
					have[q] += 1
					if isAuction then
						auctions += 1
					end
				end
			end
		end
		-- (one auction is always about to end: something to see now, not in an hour)
		local soon = false
		for _, L in k.shelf do
			if L.m == HIGH and L.e - t <= CFG.soon then
				soon = true
			end
		end
		if not soon then
			-- (a try can come to nothing: everybody who'd have such a thing has something up already)
			for i = 1, 10 do
				if newListing(k, life, ({ "own", "wear", "own", "other", "wear" })[(i - 1) % 5 + 1], busy, t, { auction = true, len = between(k, 110, CFG.soon - 30) }) then
					break
				end
			end
		end
		if city.tendTales then
			city.tendTales(k, a, life, t, events)
		end
		k.at = t
		return events
	end

	-- ── what the screens are told ───────────────────────────────────────────
	-- the same shape the players' index keeps (init.luau rowOf reads it), and `row`: who sells it
	local function whoView(life: any, L: any): any
		local p = person(life, L.w)
		if not p then
			return nil
		end
		local kind = KIND[L.i.k]
		local line
		if L.tl and city.taleHook then
			line = city.taleHook(L)
		elseif L.kn and not p.known and folk and folk.KNOWN[L.kn] then
			local says = folk.KNOWN[L.kn]
			line = says[(math.max(1, L.ln) - 1) % #says + 1]
		else
			line = p.line(kind, L.ln)
		end
		return { name = p.name, first = p.first, age = p.age, rank = Weapons.GRADES[p.rank], class = p.class, job = p.job, line = line, look = p.look, known = if L.kn ~= nil and L.kn ~= "cold" then L.kn else nil, cold = L.kn == "cold" or nil }
	end
	function city.entry(life: any, L: any): any
		local bh = nil
		if L.bh then
			bh = {}
			for _, b in L.bh do
				table.insert(bh, { n = b.n, a = b.a, t = b.t, me = b.me, w = b.w, say = b.say })
			end
		end
		local hg = L.hg
		return {
			id = L.id,
			v = {
				g = items.code(L.i), q = L.i.q, m = L.m, p = if L.h then L.h.a else L.p, mb = if L.m == HIGH then least(L) else nil, b = if L.m == HIGH then L.b else L.p,
				e = L.e, c = L.c, k = L.k or 0, s = 0, st = L.st, bh = bh,
			},
			city = {
				who = whoView(life, L), people = if L.m == HIGH and city.faces then city.faces(life, L.bh) else nil, leading = L.h ~= nil and L.h.me == true, mine = L.mine, was = L.was, by = L.h and L.h.n,
				-- (what it cost before you haggled, or before you said what you'd do with it)
				full = if L.m == LOW and ((L.hg and L.hg.r ~= "no") or (L.tl and L.p < L.st)) then L.st else nil,
				tale = if L.tl and city.taleView then city.taleView(L) else nil,
				haggle = if L.m == LOW and not L.tl then (if hg then { r = hg.r, line = hg.line } else { can = L.kn ~= "cold" and L.p > floorOf(L.i) }) else nil,
			},
		}
	end
	function city.entries(data: any, a: any, uid: number, t: number): { any }
		local k = bookOf(data, a, uid, t)
		local life = lifeOf(data)
		local out = {}
		for _, L in sorted(k.shelf) do
			if L.e > t then
				local e = city.entry(life, L)
				if e.city.who then
					table.insert(out, e)
				end
			end
		end
		return out
	end
	-- a number that is another one once anything on the shelf moved (a bid, something new, something gone)
	function city.stamp(data: any, a: any, uid: number, t: number): number
		local k = bookOf(data, a, uid, t)
		local n = (k.n or 0) * 7919
		for _, L in k.shelf do
			n += 1 + (L.k or 0) * 31 + (if L.tl then (if L.tl.c then 211 else 107) else 0)
		end
		for _, S in k.sales or {} do
			n += 3 + #S.log * 53 + (if S.last then 17 else 0)
		end
		for _, r in k.asks or {} do
			n += if r.w then 101 else 0
		end
		return n
	end
	-- what your bids hold here
	function city.held(data: any, a: any, uid: number, t: number): number
		local k = bookOf(data, a, uid, t)
		local n = 0
		for _, L in k.shelf do
			n += L.mine or 0
		end
		return n
	end

	-- ── buy, bid, haggle ────────────────────────────────────────────────────
	local GONE = "Too late: somebody else took it."
	local function find(data: any, a: any, uid: number, id: any, t: number): (any, any)
		local k = bookOf(data, a, uid, t)
		local L = type(id) == "string" and k.shelf[id] or nil
		if not L or L.e <= t then
			return k, nil
		end
		return k, L
	end
	local function noted(k: any, key: string, bought: boolean)
		local rec = k.know[key] or { n = 0, m = 0 }
		if bought then
			rec.n += 1
			rec.m = math.min(3, rec.m + 1)
		end
		k.know[key] = rec
	end

	-- the price on it, paid: the money goes and the thing comes in the same step
	function city.buy(data: any, a: any, uid: number, id: any, price: any, t: number): any
		local k, L = find(data, a, uid, id, t)
		local life = lifeOf(data)
		if not life then
			return { ok = false, error = "You need a living life to buy with." }
		end
		if not L then
			return { ok = false, error = GONE }
		end
		local cost = if L.m == HIGH then L.b else L.p
		if not cost then
			return { ok = false, error = "That one is an auction: bid on it." }
		end
		local wait = L.tl and city.taleBlocks and city.taleBlocks(L)
		if wait then
			return { ok = false, error = wait }
		end
		-- (the price you were shown is the price you pay)
		if num(price) and price ~= cost then
			return { ok = false, error = "The price changed. Look again." }
		end
		local mine = L.mine or 0
		if (life.money or 0) + mine < cost then
			return { ok = false, error = "Not enough money.", need = cost }
		end
		if L.mine then
			L.mine = nil
			payTo(data, mine)
		end
		life.money -= cost
		k.shelf[L.id] = nil
		local to = giveTo(data, a, L.i, "n:" .. L.id .. ":" .. tostring(L.c))
		if L.tl then
			city.taleBought(k, life, L, t)
		else
			noted(k, L.w, true)
		end
		local who = person(life, L.w)
		return { ok = true, item = L.i, price = cost, who = who and who.name, to = to }
	end

	function city.bid(data: any, a: any, uid: number, id: any, amount: any, t: number): any
		local k, L = find(data, a, uid, id, t)
		local life = lifeOf(data)
		if not life then
			return { ok = false, error = "You need a living life to buy with." }
		end
		if not L then
			return { ok = false, error = GONE }
		end
		if L.m ~= HIGH then
			return { ok = false, error = "That one is a fixed price: BUY it." }
		end
		if L.h and L.h.me then
			return { ok = false, error = "You're already the highest bidder." }
		end
		local need = least(L)
		amount = num(amount) and math.floor(amount) or nil
		if not amount or amount < need then
			return { ok = false, low = need }
		end
		if L.b and amount >= L.b then
			return { ok = false, error = "That's the buyout or more: BUY it out instead." }
		end
		if amount > 10000000 then
			return { ok = false, error = "A bid is at most 10 trillion won." }
		end
		if (life.money or 0) < amount then
			return { ok = false, error = "Not enough money.", need = amount }
		end
		life.money -= amount
		L.mine = amount
		L.was = nil
		putBid(L, "You", amount, t, true)
		if L.e - t < CFG.snipe then
			L.e = t + CFG.snipe
		end
		-- (somebody thinks it over, and answers in time or not at all)
		L.nb = math.min(t + math.floor(between(k, CFG.answer[1], CFG.answer[2])), L.e - 4)
		return { ok = true, item = L.i, price = amount }
	end

	-- an offer under the asking price, once a listing
	function city.haggle(data: any, a: any, uid: number, id: any, amount: any, t: number): any
		local k, L = find(data, a, uid, id, t)
		local life = lifeOf(data)
		if not life then
			return { ok = false, error = "You need a living life to buy with." }
		end
		if not L then
			return { ok = false, error = GONE }
		end
		if L.m ~= LOW then
			return { ok = false, error = "That one is an auction: bid on it." }
		end
		if L.hg then
			return { ok = false, error = "You asked once already." }
		elseif L.tl then
			return { ok = false, error = "They told you the price." }
		end
		local who = person(life, L.w)
		if not who then
			return { ok = false, error = GONE }
		end
		amount = num(amount) and math.floor(amount) or nil
		if not amount or amount < 1 or amount >= L.p then
			return { ok = false, error = "Offer less than the price, or just buy it." }
		end
		local temper = folk.TEMPERS[who.temper] or folk.TEMPERS.fair
		local floor = floorOf(L.i)
		local give = temper.give + (if L.kn and L.kn ~= "cold" then 0.02 else 0)
		local low = math.max(floor, math.ceil(L.p * (1 - give)))
		local said, r
		if L.kn == "cold" then
			r, said = "no", pick(k, temper.no)
		elseif amount >= low then
			r, said = "yes", pick(k, temper.yes)
			L.p = amount
		elseif amount >= L.p * 0.6 and low < L.p then
			r, said = "meet", pick(k, temper.meet)
			L.p = math.max(low, math.ceil((L.p + amount) / 2))
		elseif amount >= L.p * 0.6 then
			r, said = "no", pick(k, temper.no)
		else
			r, said = "no", pick(k, temper.low)
			-- (somebody you try that on every time stops liking you)
			local rec = k.know[L.w] or { n = 0, m = 0 }
			rec.m = math.max(-3, rec.m - 1)
			k.know[L.w] = rec
		end
		L.hg = { r = r, a = amount, line = said }
		return { ok = true, r = r, line = said, price = L.p, who = who.name }
	end

	-- (for Buyers.luau and Tales.luau: the same dice, the same people, the same book)
	city.pools = poolsOf
	city.core = { roll = roll, between = between, whole = whole, pick = pick, num = num, lifeOf = lifeOf, canSell = canSell, standing = standing, weaponOf = weaponOf, wearOf = wearOf }
	return city
end

return City
