--[[
	WHAT THE AUCTION HOUSE TRADES (server/AuctionHouse): weapons, wearables and materials, as the
	ledger keeps them, and everything the house needs to know about one.

	An item is a small plain table (it is written to the DataStore and the MemoryStore as JSON):
		{ k = "w", g = gearId }          a weapon: its stars, its shine and its enchants are all in
		                                 its gear id ("w_frostbite_saber_2+keen3"), so they go
		                                 wherever it goes
		{ k = "c", q = n }               n mana crystals
		{ k = "o", r = grade, q = n }    n monster cores of a grade (1 E .. 6 S)
		{ k = "a", g = wearableId }      (builds) a wearable (Hunter/Wearables: "wr_frostbound_mantle");
		                                 it comes out of the wardrobe or off the body and goes into
		                                 the buyer's wardrobe. Its def in the pack's gear carries
		                                 `wearable` (grade, kind, class, worth), so this module
		                                 needs nothing else

	local items = Items.bind(Weapons, Forge, gearDefs, Bag?)   (gearDefs: the pack's gear, for
	                                names; Bag: Engine/Bag, the stash's and wardrobe's room)
		items.fromRequest(raw)          -> item | nil, why   (what a client asked to sell)
		items.valid(item)               a well-formed item (read back from a store)
		items.code(item), items.fromCode(code, qty)          the short form the index keeps
		items.facts(item)               what a search filters on (kind, class, family, grade,
		                                stars, shiny, enchants, element, power)
		items.view(item)                what a card shows
		items.name(item)                in words ("★★ Frostbite Saber (Keen III)", "40 mana crystals")
		items.worth(item)               about what it's worth (Hunter/Forge: worth, enchants and
		                                all; materials at an hour's income for what an hour brings)
		items.deposit(item, hours)      the listing deposit (refunded when it sells)
		items.saleKey(item)             the key recent sales are kept under, and the number kept
		                                (a weapon's price over its worth; a material's unit price)
		items.has / take / canGive / give (life, item)        the life's side of it
		items.matches(facts, filters)   a search
]]

local Items = {}

-- what a material is worth a unit, in the economy's proportions (Hunter/Forge): a crystal at what
-- an hour of C-rank play pays over the crystals that hour brings; a core of a grade at an hour of
-- that rank's play over the cores it brings
local function materialWorth(Forge: any): (number, { number })
	local crystal, cores = 2, { 10, 21, 48, 123, 383, 3018 }
	if Forge and Forge.incomePerHour and Forge.matsPerHour then
		local okC, c = pcall(function()
			local income = Forge.incomePerHour(3)
			local crys = Forge.matsPerHour(3)
			return math.max(1, math.floor(income / math.max(1, crys) + 0.5))
		end)
		if okC then
			crystal = c
		end
		for g = 1, 6 do
			pcall(function()
				local income = Forge.incomePerHour(g)
				local _, coresH = Forge.matsPerHour(g)
				cores[g] = math.max(1, math.floor(income / math.max(1, coresH) + 0.5))
			end)
		end
	end
	return crystal, cores
end

Items.MAX_CRYSTALS = 9999
Items.MAX_CORES = 99
Items.DEPOSIT = 0.01 -- of the item's worth, a 12 hours listed (1% for 12h, 2% for 24h, 4% for 48h)

function Items.bind(Weapons: any, Forge: any, gearDefs: any, Bag: any?)
	local lib = {}
	local GRADES = Weapons.GRADES
	local CRYSTAL, CORE = materialWorth(Forge)
	lib.CRYSTAL_WORTH = CRYSTAL
	lib.CORE_WORTH = CORE

	-- (builds) a wearable's def in the pack's gear (Hunter/Wearables.gearList), or nil
	local function wearDef(id: any): any?
		-- ("jr_": the Journal's own pieces, Hunter/Wearables.JOURNAL)
		if type(id) ~= "string" or #id > 80 or (string.sub(id, 1, 3) ~= "wr_" and string.sub(id, 1, 3) ~= "jr_") then
			return nil
		end
		local def = rawget(gearDefs, id) or gearDefs[id]
		return if type(def) == "table" and type(def.wearable) == "table" then def else nil
	end
	-- the room in the stash and the wardrobe (Engine/Bag: a bigger bag and a home add to it)
	local function stashCap(life: any): number
		return if Bag and Bag.cap then Bag.cap(life) else 40
	end
	local function wardrobeCap(life: any): number
		return if Bag and Bag.wearCap then Bag.wearCap(life) else 60
	end

	local function int(n: any): number?
		n = tonumber(n)
		if not n or n ~= n or n == math.huge or n == -math.huge then
			return nil
		end
		return math.floor(n)
	end

	function lib.valid(item: any): boolean
		if type(item) ~= "table" then
			return false
		end
		if item.k == "w" then
			return type(item.g) == "string" and Weapons.parse(item.g) ~= nil
		elseif item.k == "c" then
			return type(item.q) == "number" and item.q >= 1 and item.q == math.floor(item.q)
		elseif item.k == "o" then
			return type(item.r) == "number" and item.r >= 1 and item.r <= 6 and item.r == math.floor(item.r) and type(item.q) == "number" and item.q >= 1 and item.q == math.floor(item.q)
		elseif item.k == "a" then
			return wearDef(item.g) ~= nil
		end
		return false
	end

	-- what a client asked to sell: { kind = "weapon", gear } | { kind = "crystals", qty } |
	-- { kind = "cores", grade, qty } | { kind = "accessory", gear } (the old market's { gear }
	-- still works)
	function lib.fromRequest(raw: any): (any?, string?)
		if type(raw) ~= "table" then
			return nil, "Pick something to sell."
		end
		local kind = raw.kind or (if raw.gear then "weapon" else nil)
		if kind == "weapon" then
			if type(raw.gear) ~= "string" or #raw.gear > 120 or not Weapons.parse(raw.gear) or not gearDefs[raw.gear] then
				return nil, "That isn't a weapon."
			end
			if gearDefs[raw.gear].keep then
				return nil, "Nobody would buy that. You wouldn't sell it." -- (and it is nobody's to give away: a trade asks here too)
			end
			return { k = "w", g = raw.gear }, nil
		elseif kind == "crystals" then
			local q = int(raw.qty)
			if not q or q < 1 or q > Items.MAX_CRYSTALS then
				return nil, string.format("Sell 1 to %d mana crystals at a time.", Items.MAX_CRYSTALS)
			end
			return { k = "c", q = q }, nil
		elseif kind == "cores" then
			local r, q = int(raw.grade), int(raw.qty)
			if not r or r < 1 or r > 6 then
				return nil, "Pick a grade of core, E to S."
			end
			if not q or q < 1 or q > Items.MAX_CORES then
				return nil, string.format("Sell 1 to %d cores at a time.", Items.MAX_CORES)
			end
			return { k = "o", r = r, q = q }, nil
		elseif kind == "accessory" then
			if not wearDef(raw.gear) then
				return nil, "That isn't a wearable."
			end
			return { k = "a", g = raw.gear }, nil
		end
		return nil, "Pick something to sell."
	end

	-- the short form the MemoryStore index keeps: a weapon's gear id, "c", "o<grade>" or
	-- "a:<wearable id>"
	function lib.code(item: any): string
		if item.k == "w" then
			return item.g
		elseif item.k == "a" then
			return "a:" .. item.g
		elseif item.k == "c" then
			return "c"
		end
		return "o" .. tostring(item.r)
	end
	function lib.fromCode(code: any, qty: any): any?
		if type(code) ~= "string" then
			return nil
		end
		local item
		if code == "c" then
			item = { k = "c", q = tonumber(qty) or 1 }
		elseif string.match(code, "^o%d$") then
			item = { k = "o", r = tonumber(string.sub(code, 2)), q = tonumber(qty) or 1 }
		elseif string.sub(code, 1, 2) == "a:" then
			item = { k = "a", g = string.sub(code, 3) }
		else
			item = { k = "w", g = code }
		end
		return if lib.valid(item) then item else nil
	end

	local factCache: { [string]: any } = {}
	local factCount = 0
	function lib.facts(item: any): any
		local code = lib.code(item)
		local f = factCache[code]
		if f then
			return f
		end
		if item.k == "w" then
			local base, stars, shiny, list = Weapons.parse(item.g)
			local w = base and Weapons.byId[base]
			local ench = {}
			for _, e in list or {} do
				ench[e.id] = e.lv
			end
			f = {
				kind = "weapon",
				base = base,
				stars = stars,
				shiny = shiny == true,
				grade = w and w.grade or 1,
				class = w and w.class,
				family = w and w.family,
				element = if base then Weapons.elementFor(base, list) else "none",
				enchants = ench,
				power = if base then Weapons.shown(base, stars, shiny, list) else 0,
			}
		elseif item.k == "a" then
			local def = wearDef(item.g)
			local wd = def and def.wearable or {}
			f = {
				kind = "accessory",
				grade = wd.grade or 1,
				-- (a piece for any class has none: a class's search shows it too)
				class = if wd.class and wd.class ~= "any" then wd.class else nil,
				slot = wd.kind,
				set = def and def.set,
				rarity = def and def.rarity,
				stars = 0,
				shiny = false,
				enchants = {},
				element = "none",
				power = 0,
			}
		elseif item.k == "c" then
			f = { kind = "crystals", grade = 0, stars = 0, shiny = false, enchants = {}, element = "none", power = 0 }
		else
			f = { kind = "cores", grade = item.r, stars = 0, shiny = false, enchants = {}, element = "none", power = 0 }
		end
		if factCount > 4000 then
			factCache, factCount = {}, 0
		end
		factCache[code] = f
		factCount += 1
		return f
	end

	function lib.name(item: any): string
		if item.k == "w" then
			local def = gearDefs[item.g]
			if def and def.name then
				return def.name
			end
			local base, stars, shiny, list = Weapons.parse(item.g)
			return if base then Weapons.label(base, stars, shiny, list) else item.g
		elseif item.k == "a" then
			local def = wearDef(item.g)
			return def and def.name or item.g
		elseif item.k == "c" then
			return string.format("%d mana crystal%s", item.q, if item.q == 1 then "" else "s")
		end
		return string.format("%d %s-rank monster core%s", item.q, GRADES[item.r] or "?", if item.q == 1 then "" else "s")
	end

	function lib.worth(item: any): number
		if item.k == "w" then
			if Forge then
				return Forge.worth(item.g)
			end
			local base, stars, shiny = Weapons.parse(item.g)
			return if base then math.max(1, math.floor(Weapons.power(base, stars, shiny) ^ 1.7 * 3 + 0.5)) else 1
		elseif item.k == "a" then
			local def = wearDef(item.g)
			return math.max(1, def and def.wearable.worth or 1)
		elseif item.k == "c" then
			return item.q * CRYSTAL
		end
		return item.q * (CORE[item.r] or 1)
	end
	-- a material's worth for one (a weapon's or a wearable's is its whole worth)
	function lib.unitWorth(item: any): number
		if item.k == "c" then
			return CRYSTAL
		elseif item.k == "o" then
			return CORE[item.r] or 1
		end
		return lib.worth(item)
	end

	function lib.deposit(item: any, hours: number): number
		return math.max(1, math.floor(lib.worth(item) * Items.DEPOSIT * (hours / 12) + 0.5))
	end

	-- recent sales are kept under the plain weapon (its base, stars and shine; enchants differ
	-- too much to share a price, so a weapon's sale is kept as its price over its worth, enchants
	-- and all), or the material
	function lib.saleKey(item: any, price: number): (string, number)
		if item.k == "w" then
			local plain = Weapons.split(item.g)
			return "w:" .. plain, math.floor(price / math.max(1, lib.worth(item)) * 1000 + 0.5) / 1000
		elseif item.k == "a" then
			return "a:" .. item.g, math.floor(price / math.max(1, lib.worth(item)) * 1000 + 0.5) / 1000
		elseif item.k == "c" then
			return "c", math.floor(price / math.max(1, item.q) * 100 + 0.5) / 100
		end
		return "o" .. item.r, math.floor(price / math.max(1, item.q) * 100 + 0.5) / 100
	end
	-- the suggested price from recent sales (a list of the numbers saleKey keeps), or nil
	function lib.fromSales(item: any, recent: { number }?): number?
		if type(recent) ~= "table" or #recent == 0 then
			return nil
		end
		local sorted = table.clone(recent)
		table.sort(sorted)
		local mid = sorted[math.floor((#sorted + 1) / 2)]
		if item.k == "w" or item.k == "a" then
			return math.max(1, math.floor(mid * lib.worth(item) + 0.5))
		end
		return math.max(1, math.floor(mid * item.q + 0.5))
	end

	local viewCache: { [string]: any } = {}
	local viewCount = 0
	function lib.view(item: any): any
		if item.k == "w" then
			local v = viewCache[item.g]
			if not v then
				local base, stars, shiny, list = Weapons.parse(item.g)
				local def = gearDefs[item.g]
				local w = base and Weapons.byId[base]
				if not base or not w then
					return { kind = "weapon", name = item.g, label = item.g, grade = "E", stars = 1, enchants = {}, value = 1 }
				end
				local E = Weapons.Enchants
				local enchants = {}
				for _, e in E.sorted(list) do
					table.insert(enchants, { key = E.key(e), id = e.id, lv = e.lv, name = E.name(e), desc = E.describe(e), color = E.color(e) })
				end
				local fam = Weapons.FAMILIES[w.family]
				v = {
					kind = "weapon",
					gear = item.g,
					base = base,
					name = (def and def.name) or Weapons.label(base, stars, shiny, list),
					label = Weapons.label(base, stars, shiny),
					stars = stars,
					shiny = shiny,
					grade = Weapons.gradeWord(w),
					family = fam and fam.name or w.family,
					class = w.class,
					element = Weapons.elementFor(base, list),
					enchants = enchants,
					power = Weapons.shown(base, stars, shiny, list),
					effect = def and def.effect,
					rarity = def and def.rarity,
					desc = w.desc,
					value = lib.worth(item),
				}
				if viewCount > 3000 then
					viewCache, viewCount = {}, 0
				end
				viewCache[item.g] = v
				viewCount += 1
			end
			return table.clone(v)
		elseif item.k == "a" then
			local def = wearDef(item.g)
			local wd = def and def.wearable or {}
			return {
				kind = "accessory",
				gear = item.g,
				name = lib.name(item),
				label = lib.name(item),
				grade = GRADES[wd.grade or 1] or "E",
				stars = 0,
				enchants = {},
				slot = wd.kind,
				class = if wd.class and wd.class ~= "any" then wd.class else nil,
				setName = wd.setName,
				visual = wd.visual,
				rarity = def and def.rarity,
				effect = def and def.effect,
				desc = def and def.desc,
				value = lib.worth(item),
			}
		elseif item.k == "c" then
			return { kind = "crystals", name = lib.name(item), label = "Mana Crystals", qty = item.q, grade = "E", stars = 0, enchants = {}, unit = CRYSTAL, value = lib.worth(item), rarity = "rare", effect = "Shards of the crystals monsters carry. The Forge takes them." }
		end
		return { kind = "cores", name = lib.name(item), label = GRADES[item.r] .. "-rank Monster Cores", qty = item.q, coreGrade = item.r, grade = GRADES[item.r], stars = 0, enchants = {}, unit = CORE[item.r], value = lib.worth(item), rarity = "epic", effect = "A Gate boss's core. A step on a weapon of this grade or lower takes them." }
	end

	-- ── the life's side ─────────────────────────────────────────────────────
	local function weaponAt(life: any, gearId: string): (string?, number?)
		if life.gear and life.gear.weapon == gearId then
			return "hand", nil
		end
		local at = life.stash and table.find(life.stash, gearId)
		if at then
			return "stash", at
		end
		return nil, nil
	end
	local function mats(life: any): any
		if Forge and Forge.mats then
			return Forge.mats(life)
		end
		life.mats = life.mats or { crystals = 0, cores = { 0, 0, 0, 0, 0, 0 } }
		return life.mats
	end

	-- (builds) where a wearable is: worn (its slot) or in the wardrobe (its place)
	local function wearAt(life: any, id: string): (string?, any)
		if type(life.gear) == "table" then
			for slot, v in life.gear do
				if v == id and slot ~= "weapon" then
					return "worn", slot
				end
			end
		end
		local at = type(life.wardrobe) == "table" and table.find(life.wardrobe, id)
		if at then
			return "wardrobe", at
		end
		return nil, nil
	end

	function lib.has(life: any, item: any): (boolean, string?)
		if item.k == "a" then
			if wearAt(life, item.g) then
				return true, nil
			end
			return false, "You don't have that piece."
		end
		if item.k == "w" then
			if weaponAt(life, item.g) then
				return true, nil
			end
			return false, "You don't have that weapon."
		end
		local m = mats(life)
		if item.k == "c" then
			if m.crystals >= item.q then
				return true, nil
			end
			return false, string.format("You have %d mana crystals.", m.crystals)
		end
		if (m.cores[item.r] or 0) >= item.q then
			return true, nil
		end
		return false, string.format("You have %d %s-rank cores.", m.cores[item.r] or 0, GRADES[item.r])
	end
	-- out of the life (the caller checked has)
	function lib.take(life: any, item: any): boolean
		if item.k == "a" then
			-- (the wardrobe's copy first: a worn one comes off only when there's no other)
			local at = type(life.wardrobe) == "table" and table.find(life.wardrobe, item.g)
			if at then
				table.remove(life.wardrobe, at)
				return true
			end
			local where, slot = wearAt(life, item.g)
			if where == "worn" then
				life.gear[slot] = nil
				return true
			end
			return false
		end
		if item.k == "w" then
			local where, at = weaponAt(life, item.g)
			if where == "hand" then
				life.gear.weapon = nil
				return true
			elseif where == "stash" then
				table.remove(life.stash, at :: number)
				return true
			end
			return false
		end
		local m = mats(life)
		if item.k == "c" then
			if m.crystals < item.q then
				return false
			end
			m.crystals -= item.q
			return true
		end
		if (m.cores[item.r] or 0) < item.q then
			return false
		end
		m.cores[item.r] -= item.q
		return true
	end
	-- can the life take it? (a weapon needs room in the stash, and the life can't already hold
	-- one of that exact id: a life keeps one of each)
	function lib.canGive(life: any, item: any): (boolean, string?)
		if type(life) ~= "table" or not life.alive then
			return false, "no life"
		end
		if item.k == "w" then
			if weaponAt(life, item.g) then
				return false, "you already carry one"
			end
			if (life.gear == nil or life.gear.weapon == nil) and gearDefs[item.g] then
				return true, nil
			end
			if #(life.stash or {}) >= stashCap(life) then
				return false, "your stash is full"
			end
		elseif item.k == "a" then
			if type(life.wardrobe) == "table" and #life.wardrobe >= wardrobeCap(life) then
				return false, "your wardrobe is full"
			end
		end
		return true, nil
	end
	-- into the life (the caller checked canGive): an empty hand takes a weapon, else the stash;
	-- a wearable goes in the wardrobe (the gear page puts it on)
	function lib.give(life: any, item: any): boolean
		if item.k == "a" then
			if type(life.wardrobe) ~= "table" then
				life.wardrobe = {}
			end
			if #life.wardrobe >= wardrobeCap(life) then
				return false
			end
			table.insert(life.wardrobe, item.g)
			return true
		end
		if item.k == "w" then
			if weaponAt(life, item.g) then
				return false
			end
			if life.gear == nil or life.gear.weapon == nil then
				life.gear = life.gear or {}
				life.gear.weapon = item.g
				return true
			end
			life.stash = life.stash or {}
			if #life.stash >= stashCap(life) then
				return false
			end
			table.insert(life.stash, item.g)
			return true
		end
		local m = mats(life)
		if item.k == "c" then
			m.crystals += item.q
		else
			m.cores[item.r] = (m.cores[item.r] or 0) + item.q
		end
		return true
	end

	-- ── a search ────────────────────────────────────────────────────────────
	-- filters (all optional, checked by the caller): kind ("weapon" | "crystals" | "cores" |
	-- "accessory"), class, family, grade (1-6), stars (1-3), shiny (true/false), enchant (an
	-- enchant id), element; the price range is the caller's (it's the listing's, not the item's)
	function lib.matches(f: any, q: any): boolean
		if q.kind and q.kind ~= f.kind then
			return false
		end
		if q.grade and f.grade ~= q.grade then
			return false
		end
		if f.kind == "accessory" then
			-- (a wearable answers a class (its own, or any class's piece); a weapon's other
			-- filters leave it out)
			if q.class and f.class ~= nil and f.class ~= q.class then
				return false
			end
			return not (q.family or q.stars or q.shiny ~= nil or q.enchant or q.element)
		end
		if f.kind ~= "weapon" then
			-- (a weapon's own filters leave materials out)
			return not (q.class or q.family or q.stars or q.shiny ~= nil or q.enchant or q.element)
		end
		if q.class and f.class ~= q.class then
			return false
		end
		if q.family and f.family ~= q.family then
			return false
		end
		if q.stars and f.stars ~= q.stars then
			return false
		end
		if q.shiny ~= nil and f.shiny ~= q.shiny then
			return false
		end
		if q.enchant and not f.enchants[q.enchant] then
			return false
		end
		if q.element and f.element ~= q.element then
			return false
		end
		return true
	end

	return lib
end

return Items
