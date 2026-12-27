--[[
	SELLERS WITH A STORY (server/AuctionHouse, pure logic like City.luau, in the same book:
	data.auction.city.tales; no services, no yields, no DataStore). The words and who they are:
	Games/BitLeveling/MarketTales.

	Now and then one of the things on the city's shelf isn't only for sale. Whoever brings it tells
	you where it comes from and asks one question. What you say decides the price (never under what
	anybody in the city takes: city.floor), it's written in your story, and a year later they come
	again because of it. Somebody out of your own life comes before a stranger: the family of
	somebody you lost, somebody you got out of a Gate, somebody from a street you said no to, your
	mother or your father.

	A PROMISE. "I'll never sell it" is remembered (rec.keep). Sold all the same, and gone for good, it
	is found out: they say so, once, and hold it against you (pack.memory "grudge": a letter under
	your door one day, somebody on a cordon who looks away).

	One of them on the shelf at a time, an hour or two apart, each once a life (you never talked to
	them: once more, and nobody tells you a second time).

		city.tendTales(k, a, life, t, events)     from city.tend: who comes, who comes again
		    events { k = "tale", who, own, back } | { k = "broke", text }
		city.taleView(L)                          the words for the page: { title, text, ask, choices }
		                                          or, once you've answered, { said, c }
		city.taleHook(L)                          the line on their card
		city.tell(data, a, uid, id, choice, t)    your answer -> { ok, say, price, gift? }
		city.taleBought(k, life, L, t)            it's yours: the page in your story, the promise
		city.gone(data, a, uid, item, t)          something of yours was sold: was it promised?
		city.promised(k, life, item)              who you promised never to sell it to (the sell page)
		city.bringTale(data, a, uid, id, t)       this one, now (tests and screen states)
		city.talesDue(data, a, uid, t)            is it time to look for the next one?
		city.others(life, kind, rest, key)        the people only this file knows (for city.person)

	k.tales = { life, at = when the next may come, last = who came last, came = { [tale id] = how often },
	            done = { [tale id] = { c = your answer, t, y = your age then, b = bought, g = its code,
	                     keep, broke = when it was sold, told, back = when they come again | true,
	                     wait = ask again after, x = the names in it } } }
	A listing of theirs: L.tl = { id, x, c = your answer, back = true (they came again) }.
]]

local Tales = {}

Tales.CONFIG = {
	first = { 420, 1100 }, -- the first comes this long after the house first knows you (seconds)
	gap = { 3600, 6600 }, -- the next this long after
	stays = { 5400, 9000 },
	back = { 2400, 4800 }, -- they come again after this, and after a year of your life at least
	wait = { 2400, 4200 }, -- "not yet": they ask again after this
	broke = 600, -- a promise broken is found out after this
	visits = 2, -- (you never talked to them: they try this often)
	age = 16,
	own = 0.7, -- how often it's somebody out of your own life, when there is somebody
	ask = { 1.06, 1.15 }, -- what they ask, over what it's worth
	bond = 35, -- somebody of yours stood this near to you
}

local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end
local function fill(line: string?, x: any): string?
	return if line then (string.gsub(line, "{(%w+)}", function(key: string): string
		return if type(x) == "table" and type(x[key]) == "string" then x[key] else ""
	end)) else nil
end

-- (your memory calls them "an old man who went back for his radio"; they say "the old man who ...")
function Tales.asMe(what: string): string
	if string.sub(what, 1, 4) == "who " then
		return "the one " .. what
	end
	return (string.gsub(what, "^[Aa]n? ", "the "))
end

function Tales.bind(city: any, ctx: any)
	local CFG = Tales.CONFIG
	local K = city.core
	local tales = ctx.tales
	if not tales then
		return
	end
	local sim, items, folk = ctx.sim, ctx.items, ctx.folk
	local pack = sim and sim.pack or {}
	local roll, between, pick, num, lifeOf = K.roll, K.between, K.pick, K.num, K.lifeOf
	local floorOf = city.floor
	for _, p in tales.PEOPLE do
		folk.byId[p.id] = p
	end

	-- ── who only comes with a story ─────────────────────────────────────────
	local DRESS = {
		hair = { "k_messy", "k_side_swept", "k_bob", "k_lob", "k_curtain", "k_french_crop", "k_layered_bob", "k_ivy", "k_ponytail_low", "k_shoulder_layers" },
		his = { "k_messy", "k_side_swept", "k_curtain", "k_french_crop", "k_ivy", "k_crew" },
		hers = { "k_bob", "k_lob", "k_layered_bob", "k_ponytail_low", "k_shoulder_layers" },
		top = { "cardigan", "jacket", "turtleneck", "coat", "longsleeve", "windbreaker", "waistcoat", "puffer" },
		color = { "navy", "charcoal", "olive", "brown", "plum", "slate", "teal", "garnet" },
	}
	local CLOSE = { friend = true, mentor = true, rival = true, acquaintance = true }
	local function relById(life: any, id: any): any
		for _, r in (life and life.relations) or {} do
			if r.id == id then
				return r
			end
		end
		return nil
	end
	local function threadBy(life: any, n: any): any
		for _, th in (life and type(life.fo) == "table" and type(life.fo.list) == "table" and life.fo.list) or {} do
			if type(th) == "table" and th.n == n then
				return th
			end
		end
		return nil
	end
	local function memoryBy(life: any, n: any): any
		return if pack.memory and pack.memory.byN then pack.memory.byN(life, n) else nil
	end
	-- a first name nobody else in this life has: always the same one for the same person
	local function nameFor(life: any, key: string): string
		local names = nil
		if sim and sim.namesOf then
			local ok, got = pcall(function()
				return sim:namesOf(life.bornCountry)
			end)
			names = if ok and type(got) == "table" then got else nil
		end
		local list = (names and names.first) or (pack.names and pack.names.first) or { "Sam", "Kim", "Lee" }
		local taken: { [string]: boolean } = { [tostring(life.first)] = true }
		for _, r in life.relations or {} do
			taken[tostring(r.first)] = true
		end
		local h = hash(tostring(life.id) .. ":" .. key)
		for i = 0, 40 do
			local name = list[(h + i * 7) % #list + 1]
			if not taken[name] then
				return name
			end
		end
		return list[h % #list + 1]
	end
	function city.others(life: any, kind: string, rest: string, key: string): any
		if not life then
			return nil
		end
		local h = hash(key .. tostring(life.id))
		-- (everyday clothes and hair of their own, always the same for the same person)
		local function of(list: { string }, by: number): string
			return list[math.floor(h / by) % #list + 1]
		end
		local function made(first: string, last: string?, age: number, job: string, hair: { string }?): any
			return {
				key = key, first = first, name = first .. (if last and last ~= "" then " " .. last else ""), age = age, rank = 0, job = job, temper = "soft",
				look = { person = "market:" .. tostring(life.id) .. ":" .. key, rank = 0, civilian = true, mixed = true, overrides = {
					hair = of(hair or DRESS.hair, 1), hairDye = if age >= 58 then of({ "silver", "white", "smoke" }, 3) else of({ "jet", "dark_brown", "chestnut", "auburn" }, 3), top = of(DRESS.top, 7), topColor = of(DRESS.color, 13), trim = of({ "cream", "white", "sand", "navy" }, 5),
					bottom = of({ "jeans", "slacks" }, 11), bottomColor = of({ "denim", "charcoal", "slate", "brown" }, 17), shoes = of({ "sneakers", "loafers", "boots" }, 19), headwear = "none", extra = of({ "none", "none", "glasses", "scarf" }, 23), armor = "none", back = "none", gloves = "none",
				} },
				line = function(): string
					return ""
				end,
			}
		end
		if kind == "l" then
			local rel = relById(life, tonumber(rest))
			if not rel or rel.alive or type(rel.first) ~= "string" then
				return nil
			end
			return made(nameFor(life, key), rel.last, math.clamp((rel.age or 30) + h % 17 - 8, 18, 80), rel.first .. "'s family")
		elseif kind == "m" then
			local x = memoryBy(life, tonumber(rest))
			if not x or type(x.who) ~= "string" then
				return nil
			end
			local since = math.max(0, (life.age or 0) - (x.age or 0))
			-- (as old as you remember them, and the years since)
			local what = " " .. tostring(x.what) .. " "
			local age = if x.kid
				then math.max(16, since + 9)
				elseif string.find(what, " old ") then math.min(86, 66 + since)
				elseif string.find(what, "student") then 19 + since
				else math.clamp((life.age or 30) + h % 21 - 10, 18, 80)
			local hair = if string.find(what, " his ") or string.find(what, " man ") then DRESS.his elseif string.find(what, " her ") or string.find(what, " woman ") then DRESS.hers else nil
			return made(x.who, nil, age, "You got them out once", hair)
		elseif kind == "h" then
			local th = threadBy(life, tonumber(rest))
			if not th or type(th.who) ~= "table" or type(th.who.f) ~= "string" then
				return nil
			end
			return made(nameFor(life, key), th.who.l, 22 + h % 40, th.who.f .. "'s family")
		elseif kind == "k" then
			local rel = relById(life, tonumber(rest))
			if not rel or not rel.alive or (rel.kind ~= "mother" and rel.kind ~= "father") or type(rel.first) ~= "string" then
				return nil
			end
			local p = made(rel.first, rel.last, rel.age or 50, if rel.kind == "mother" then "Your mother" else "Your father")
			if ctx.lookOf then
				local ok, look = pcall(ctx.lookOf, life, rel)
				if ok and type(look) == "table" then
					p.look = look
				end
			end
			p.rank = rel.rank or 0
			return p
		end
		return nil
	end

	-- who of your own life could come now: the seller, and the names their words are filled with
	local OWN: { [string]: (life: any) -> (string?, any) } = {
		lost = function(life: any): (string?, any)
			local best = nil
			for _, r in life.relations or {} do
				if not r.alive and r.userId == nil and CLOSE[r.kind] and (r.bond or 0) >= CFG.bond and ((r.rank or 0) > 0 or r.class ~= nil) and type(r.first) == "string" then
					if best == nil or (r.bond or 0) > (best.bond or 0) then
						best = r
					end
				end
			end
			return best and "l:" .. tostring(best.id), best and { first = best.first, last = best.last }
		end,
		saved = function(life: any): (string?, any)
			if not (pack.memory and pack.memory.find) then
				return nil, nil
			end
			for _, x in pack.memory.find(life, { k = "saved", unused = true, minAgo = 1 }) do
				local since = life.age - x.age
				if x.rel == nil and type(x.who) == "string" and type(x.what) == "string" and type(x.where) == "string" and (not x.kid or since >= 8) then
					return "m:" .. tostring(x.n), { who = x.who, what = Tales.asMe(x.what), where = x.where, ago = pack.memory.ago(since) }
				end
			end
			return nil, nil
		end,
		left = function(life: any): (string?, any)
			local list = type(life.fo) == "table" and type(life.fo.list) == "table" and life.fo.list or {}
			for i = #list, 1, -1 do
				local th = list[i]
				local since = type(th) == "table" and type(th.age) == "number" and life.age - th.age or 0
				if since >= 1 and since <= 9 and (th.k == "let" or th.k == "left") and (th.dead or 0) >= 1 and type(th.who) == "table" and type(th.who.f) == "string" and not th.who.kid and not (type(th.near) == "table" and th.near.fate == "dead") then
					local gate = if pack.fallout and pack.fallout.gateName then pack.fallout.gateName(tostring(th.place)) else "the Gate"
					return "h:" .. tostring(th.n), { first = th.who.f, last = th.who.l, what = th.who.w, gate = gate }
				end
			end
			return nil, nil
		end,
		kin = function(life: any): (string?, any)
			if (life.age or 0) < 19 then
				return nil, nil
			end
			local could = {}
			for _, r in life.relations or {} do
				if r.alive and r.userId == nil and (r.kind == "mother" or r.kind == "father") and (r.bond or 0) >= CFG.bond then
					table.insert(could, r)
				end
			end
			local r = could[hash(tostring(life.id)) % math.max(1, #could) + 1]
			return r and "k:" .. tostring(r.id), r and { first = r.first }
		end,
	}

	-- ── what came with a save, made safe ────────────────────────────────────
	local function words(x: any): any
		local out = {}
		for _, key in { "first", "last", "who", "what", "where", "ago", "gate" } do
			local v = type(x) == "table" and x[key]
			if type(v) == "string" then
				out[key] = string.sub(v, 1, 120)
			end
		end
		return out
	end
	function city.cleanTales(k: any, t: number)
		local s = if type(k.tales) == "table" then k.tales else {}
		local done = {}
		for id, r in (if type(s.done) == "table" then s.done else {}) do
			if tales.byId[id] and type(r) == "table" then
				done[id] = {
					c = if type(r.c) == "string" then r.c else nil, t = num(r.t) or t, y = num(r.y) or 0, b = r.b == true or nil, g = if type(r.g) == "string" then r.g else nil, i = if r.i == "a" then "a" else "w",
					keep = r.keep == true or nil, broke = num(r.broke), told = r.told == true or nil, back = if r.back == true then true else num(r.back), wait = num(r.wait), w = if type(r.w) == "string" then r.w else nil, x = words(r.x),
				}
			end
		end
		local came = {}
		for id, n in (if type(s.came) == "table" then s.came else {}) do
			if tales.byId[id] and num(n) then
				came[id] = math.clamp(math.floor(n), 0, 9)
			end
		end
		k.tales = { life = if type(s.life) == "string" then s.life else nil, at = num(s.at), last = if type(s.last) == "string" then s.last else nil, done = done, came = came }
		for id, L in k.shelf do
			if L.tl ~= nil or L.q == "tale" then
				local tl = L.tl
				if type(tl) == "table" and tales.byId[tl.id] then
					L.tl = { id = tl.id, x = words(tl.x), c = if type(tl.c) == "string" then tl.c else nil, back = tl.back == true or nil }
				else
					k.shelf[id] = nil
				end
			end
		end
	end
	local function stateT(k: any, life: any, t: number): any
		local s = k.tales
		local id = tostring(life.id)
		if type(s) ~= "table" or s.life ~= id then
			s = { life = id, done = {}, came = {}, at = t + math.floor(between(k, CFG.first[1], CFG.first[2])) }
			k.tales = s
		end
		s.at = s.at or t
		s.came = s.came or {}
		return s
	end
	local function upNow(k: any, t: number): any
		for _, L in k.shelf do
			if L.tl and L.e > t then
				return L
			end
		end
		return nil
	end

	-- ── one of them comes ───────────────────────────────────────────────────
	local function itemFor(k: any, life: any, T: any, key: string, again: boolean): any
		local grade = math.clamp(math.max(1, k.rank or 1) + (if again then 0 else (T.up or 0)), 1, 6)
		local class = k.class
		local weapon = T.kind == "w" and not again and class ~= nil
		if T.from == "lost" then
			-- (what they fought with; no use to you if you fight another way: then something they wore)
			local rel = relById(life, tonumber(string.sub(key, 3)))
			weapon = weapon and rel ~= nil and rel.class == class
		end
		for _ = 1, 12 do
			local item = if weapon then K.weaponOf(k, class, grade, T.stars or 2) else K.wearOf(k, class, grade, if again then nil else T.kinds)
			if not item and not weapon and T.kinds then
				item = K.wearOf(k, class, grade, nil)
			end
			-- (something you haven't got)
			if item and items.valid(item) and not items.has(life, item) then
				return item
			end
			if roll(k) < 0.3 then
				grade = math.max(1, grade - 1)
			end
		end
		return nil
	end
	local function putUp(k: any, life: any, T: any, key: string, x: any, t: number, back: string?): any
		local who = city.person(life, key)
		local item = who and itemFor(k, life, T, key, back ~= nil)
		if not item then
			return nil
		end
		local least = floorOf(item)
		local ask = math.max(least + 1, math.floor(items.worth(item) * between(k, CFG.ask[1], CFG.ask[2]) + 0.5))
		if ask >= 200 then
			local to = if ask >= 20000 then 500 elseif ask >= 2000 then 50 elseif ask >= 600 then 10 else 5
			ask = math.max(least + 1, math.floor(ask / to + 0.5) * to)
		end
		k.n += 1
		-- (who comes again asks the least they'd ever take: it's for you)
		local L = {
			id = "N" .. k.n, w = key, ln = 1, i = item, c = t, e = t + math.floor(between(k, CFG.stays[1], CFG.stays[2])), k = 0, m = "f",
			p = if back then least else ask, st = ask, q = "tale", tl = { id = T.id, x = x, back = if back then true else nil, c = back },
		}
		k.shelf[L.id] = L
		return L, who
	end

	function city.tendTales(k: any, _a: any, life: any, t: number, events: { any })
		if not life or (life.age or 0) < CFG.age then
			return
		end
		local s = stateT(k, life, t)
		-- a promise that was broken is found out, once
		for id, r in s.done do
			if r.broke and not r.told then
				if r.g and items.has(life, { k = r.i or "w", g = r.g }) then
					r.broke = nil -- (it's back with you: nobody ever knew)
				elseif t - r.broke >= CFG.broke then
					r.told, r.back = true, nil
					local T = tales.byId[id]
					local line = T.back and fill(T.back.broke, r.x)
					if line then
						pcall(function()
							pack.lifeStory.page(sim, life, line)
						end)
						local who = r.w and city.person(life, r.w)
						if who and string.sub(r.w, 1, 2) ~= "k:" and pack.memory and pack.memory.add then
							pcall(pack.memory.add, sim, life, { k = "grudge", who = who.first, what = "a promise you didn't keep", where = "the Auction House", by = "market" })
						end
						table.insert(events, { k = "broke", text = line })
					end
				end
			end
		end
		if t < s.at or upNow(k, t) then
			return
		end
		s.at = t + math.floor(between(k, CFG.gap[1], CFG.gap[2]))
		-- somebody comes again: because of what you said
		local due = {}
		for id, r in s.done do
			if type(r.back) == "number" and t >= r.back and (life.age or 0) > (r.y or 0) and r.w and not r.broke then
				table.insert(due, { id = id, r = r })
			end
		end
		table.sort(due, function(p, q)
			return p.r.back < q.r.back or (p.r.back == q.r.back and p.id < q.id)
		end)
		for _, d in due do
			local T = tales.byId[d.id]
			d.r.back = true
			local _, who = putUp(k, life, T, d.r.w, d.r.x, t, d.r.c or "any")
			if who then
				s.last = d.id
				table.insert(events, { k = "tale", who = who.name, own = T.from ~= T.id, back = true })
				return
			end
		end
		-- somebody new: out of your own life first
		local own, others = {}, {}
		for _, T in tales.LIST do
			local r = s.done[T.id]
			if (if r then r.wait ~= nil and t >= r.wait else (s.came[T.id] or 0) < CFG.visits) and (T.kind ~= "w" or k.class ~= nil or T.from == "lost") then
				if OWN[T.from] then
					local key, x = OWN[T.from](life)
					if key then
						table.insert(own, { T = T, key = key, x = x })
					end
				elseif T.id ~= s.last then
					table.insert(others, { T = T, key = "f:" .. T.from, x = {} })
				end
			end
		end
		local list = if #own > 0 and (#others == 0 or roll(k) < CFG.own) then own else others
		local c = pick(k, list)
		if c then
			local L, who = putUp(k, life, c.T, c.key, words(c.x), t, nil)
			if L then
				s.last = c.T.id
				s.came[c.T.id] = (s.came[c.T.id] or 0) + 1
				table.insert(events, { k = "tale", who = who.name, own = OWN[c.T.from] ~= nil and s.came[c.T.id] == 1 })
			end
		end
	end
	function city.talesDue(data: any, a: any, uid: number, t: number): boolean
		local life = lifeOf(data)
		if not life or (life.age or 0) < CFG.age then
			return false
		end
		local k = city.book(data, a, uid, t)
		local s = stateT(k, life, t)
		for _, r in s.done do
			if r.broke and not r.told and t - r.broke >= CFG.broke then
				return true
			end
		end
		return t >= s.at and upNow(k, t) == nil
	end

	-- this one, now, whoever's turn it is (tests and the screens' states; false when nobody of your
	-- life fits it)
	function city.bringTale(data: any, a: any, uid: number, id: string, t: number, back: string?): any
		local life = lifeOf(data)
		local T = tales.byId[id]
		if not life or not T then
			return false
		end
		local k = city.book(data, a, uid, t)
		local s = stateT(k, life, t)
		local key, x = "f:" .. T.from, {}
		if OWN[T.from] then
			key, x = OWN[T.from](life)
			if not key then
				return false
			end
		end
		for lid, L in k.shelf do
			if L.tl then
				k.shelf[lid] = nil
			end
		end
		if not back then
			s.done[id] = nil
		end
		s.at = t + 3600
		return putUp(k, life, T, key, words(x), t, back) or false
	end

	-- ── the talk ────────────────────────────────────────────────────────────
	local function choiceOf(T: any, id: any): any
		for _, c in T.choices do
			if c.id == id then
				return c
			end
		end
		return nil
	end
	function city.taleHook(L: any): string?
		local T = L.tl and tales.byId[L.tl.id]
		return if not T then nil elseif L.tl.back then "It's me again. This one is for you." else fill(T.hook, L.tl.x)
	end
	function city.taleView(L: any): any
		local T = L.tl and tales.byId[L.tl.id]
		if not T then
			return nil
		end
		local x = L.tl.x or {}
		-- (word: a stranger's isn't your story, it's a story)
		local out: any = { id = T.id, special = T.special, word = if OWN[T.from] then nil else "A STORY", title = fill(T.title, x), back = L.tl.back }
		if L.tl.back then
			out.text = fill(T.back and (T.back[L.tl.c] or T.back.any), x)
			return out
		end
		out.text, out.ask = fill(T.text, x), fill(T.ask, x)
		local c = L.tl.c and choiceOf(T, L.tl.c)
		if c then
			out.c, out.mine, out.said = c.id, fill(c.text, x), fill(c.say, x)
		else
			out.choices = {}
			for _, o in T.choices do
				table.insert(out.choices, { id = o.id, text = fill(o.text, x), pay = if o.gift then L.p else nil })
			end
		end
		return out
	end
	local function page(life: any, line: string?)
		if line and line ~= "" and pack.lifeStory and pack.lifeStory.page and life.ls then
			pcall(pack.lifeStory.page, sim, life, line)
		end
	end
	local function closer(life: any, key: string, by: number?)
		local rel = by and (string.sub(key, 1, 2) == "k:") and relById(life, tonumber(string.sub(key, 3)))
		if rel then
			rel.bond = math.clamp((rel.bond or 50) + by :: number, 0, 100)
		end
	end
	-- (what they come back for: the ones who were left with something to say)
	local function comesBack(k: any, T: any, r: any, c: any, t: number)
		if T.back and (T.back[c.id] or T.back.any) then
			r.back = t + math.floor(between(k, CFG.back[1], CFG.back[2]))
		end
	end
	function city.tell(data: any, a: any, uid: number, id: any, choice: any, t: number): any
		local k = city.book(data, a, uid, t)
		local L = type(id) == "string" and k.shelf[id] or nil
		local life = lifeOf(data)
		if not life then
			return { ok = false, error = "You need a living life to talk to them." }
		end
		local T = L and L.e > t and L.tl and tales.byId[L.tl.id]
		if not T then
			return { ok = false, error = "They have gone home." }
		end
		if L.tl.c or L.tl.back then
			return { ok = false, error = "You've answered already." }
		end
		local c = type(choice) == "string" and choiceOf(T, choice)
		if not c then
			return { ok = false, error = "Pick one of the answers." }
		end
		local who = city.person(life, L.w)
		local x = L.tl.x or {}
		local s = stateT(k, life, t)
		local say = fill(c.say, x)
		if c.wait then
			-- (not today: it goes home with them, and they ask again)
			k.shelf[L.id] = nil
			s.done[T.id] = { t = t, y = life.age, i = "w", wait = t + math.floor(between(k, CFG.wait[1], CFG.wait[2])), x = x }
			return { ok = true, say = say, who = who and who.name, wait = true }
		end
		local r: any = { c = c.id, t = t, y = life.age, i = "w", w = L.w, x = x }
		if c.gift then
			-- (you pay, and take nothing home: said on the button, in won)
			if (life.money or 0) < L.p then
				return { ok = false, error = "Not enough money.", need = L.p }
			end
			life.money -= L.p
			k.shelf[L.id] = nil
			s.done[T.id] = r
			closer(life, L.w, c.bond)
			page(life, fill(c.page, x))
			return { ok = true, say = say, who = who and who.name, gift = true, price = L.p, item = L.i }
		end
		s.done[T.id] = r
		L.tl.c = c.id
		-- (between the least anybody here takes and what they asked: what you said decides where)
		local least = floorOf(L.i)
		L.p = math.clamp(math.floor(least + (L.st - least) * (c.at or 1) + 0.5), least, L.st)
		-- (they don't walk off while you think it over)
		L.e = math.max(L.e, t + 1800)
		if T.told then
			page(life, fill(T.told, x))
			comesBack(k, T, r, c, t)
		end
		if string.sub(L.w, 1, 2) == "m:" then
			-- (you've met now: nobody drops their onions over it later)
			local m = memoryBy(life, tonumber(string.sub(L.w, 3)))
			if m then
				m.used = life.age
			end
		end
		return { ok = true, say = say, who = who and who.name, price = L.p }
	end
	-- it can't be bought before you've answered
	function city.taleBlocks(L: any): string?
		local T = L.tl and tales.byId[L.tl.id]
		return if T and not L.tl.back and not L.tl.c then "Answer them first." else nil
	end
	function city.taleBought(k: any, life: any, L: any, t: number)
		local T = L.tl and tales.byId[L.tl.id]
		if not T or L.tl.back then
			return
		end
		local s = stateT(k, life, t)
		local c = choiceOf(T, L.tl.c)
		local r = s.done[T.id]
		if not (c and r) then
			return
		end
		r.b, r.g, r.i, r.t, r.y = true, L.i.g, if L.i.k == "a" then "a" else "w", t, life.age
		r.keep = c.keep
		closer(life, L.w, c.bond)
		page(life, fill(c.page, L.tl.x))
		comesBack(k, T, r, c, t)
	end
	function city.promised(k: any, life: any, item: any): string?
		if type(k) ~= "table" or type(k.tales) ~= "table" or not life or k.tales.life ~= tostring(life.id) then
			return nil
		end
		for _, r in k.tales.done do
			if r.keep and not r.broke and r.g == item.g then
				local who = r.w and city.person(life, r.w)
				return who and who.name or "them"
			end
		end
		return nil
	end
	-- something of yours was sold (to the house, to the city, to a player): if you had promised never
	-- to, somebody will hear of it
	function city.gone(data: any, a: any, uid: number, item: any, t: number)
		if type(item) ~= "table" or (item.k ~= "w" and item.k ~= "a") then
			return
		end
		local life = lifeOf(data)
		local k = city.book(data, a, uid, t)
		if not life or type(k.tales) ~= "table" or k.tales.life ~= tostring(life.id) then
			return
		end
		for _, r in k.tales.done do
			if r.keep and not r.broke and r.g == item.g and not items.has(life, { k = item.k, g = item.g }) then
				r.broke = t
			end
		end
	end
end

return Tales
