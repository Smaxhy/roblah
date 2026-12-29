--[[
	Surname rolls: spin for a family name. Higher tiers are rarer and carry a small trait.
	Rolls are earned by playing (new players get some, one a day for logging in, one per
	finished life, and big moments in a life). They are never sold.
	The odds are shown to the player, and a pity counter guarantees a Rare or better every
	`pityAt` rolls.

	pack.surnames = {
		tiers = { { id, name, weight, color = {r,g,b}, trait = "id"?, desc = "..."? }, ... }  -- common first
		names = { [tierId] = { "Name", ... } },
		pityAt = 10, pityTier = "rare",
		-- optional:
		nameWeights = { [name] = weight },          -- how often a name comes up inside its tier (default 1)
		flavor = { [name] = "a line about it" },
		houses = { [name] = { tier, trait, kindLine, seat, motto, lore, elder, keepsake, perk, perkText, crest } },
		album = true,                               -- the sheet shows every name there is, and which you've rolled
		byCountry = { [country] = { [tierId] = { "Name", ... } } },   -- each birth country's own names
		countryOf = { [name] = country }, homeCountry = "korea",
	}
	A name with a house gives a new life the house's own trait instead of its tier's.

	COUNTRIES (a pack with byCountry: BitLeveling's Countries.luau). A family keeps one name in
	each country it has been born in (familyBy). The life creator's FAMILY step spins for the
	country picked in its WHERE step, from that country's names, with the same tiers, odds and
	pity, and every new life must spin once:
		familySpin { country }   costs a roll; with no rolls left, the first spin for a country
		                         in this birth is free (a new life is never blocked). A free
		                         spin moves no pity count.
		familyPick { country, pick = "new" | "old" }   with a name already in that country,
		                         which one this life carries (the rarer one by default)
	startLife calls forBirth(data, country): the life carries the picked name (a birth with no
	spin, from an old client or a crew start, carries the family's name there, or a free one).

	Saved per player: surname = { name, tier, country } (the last life's), familyBy,
	birthSpin = { spins = { [country] = { rolled, pick } }, free = { [country] = true } },
	pendingSurname, rolls, pity, namesSeen.
]]

local Surnames = {}

function Surnames.install(S)
	local Content = S.Content
	local handlers = S.handlers
	local def = Content.surnames
	local rng = Random.new()

	local function tierIndex(id: string?): number
		for i, t in (def and def.tiers) or {} do
			if t.id == id then
				return i
			end
		end
		return 0
	end

	local function tierOf(id: string?)
		local i = tierIndex(id)
		return if i > 0 then def.tiers[i] else nil
	end
	Surnames.tierOf = tierOf

	-- ── countries ──
	local HOME = (def and def.homeCountry) or "korea"
	local function hasCountries(): boolean
		return def ~= nil and type(def.byCountry) == "table"
	end
	local function validCountry(c: any): string?
		if hasCountries() and type(c) == "string" and def.byCountry[c] ~= nil then
			return c
		end
		return nil
	end
	-- the names a country's spin draws from, tier by tier (all of them, for a pack without countries)
	local function namesIn(country: string?): { [string]: { string } }
		local own = country and hasCountries() and def.byCountry[country]
		return own or def.names
	end
	-- the country a saved name belongs to
	local function countryOfName(name: string?): string
		return (name and def and def.countryOf and def.countryOf[name]) or HOME
	end
	-- the country of the family's current name (the last life's)
	local function homeOf(data): string
		local s = data.surname
		if type(s) == "table" then
			return validCountry(s.country) or countryOfName(s.name)
		end
		return HOME
	end
	-- (an old save: the one name it had becomes the family's name in that name's country)
	local function migrate(data)
		if not hasCountries() or type(data.familyBy) == "table" then
			return
		end
		data.familyBy = {}
		if type(data.surname) == "table" and type(data.surname.name) == "string" then
			local c = homeOf(data)
			data.surname.country = c
			data.familyBy[c] = { name = data.surname.name, tier = data.surname.tier, flavor = data.surname.flavor }
		end
	end
	Surnames.migrate = migrate

	-- what a name is, for the sheet: its house (when it has one) or its line
	local function houseOf(name: string?)
		local h = name and def and def.houses and def.houses[name]
		if not h then
			return nil
		end
		return { kind = h.kindLine, seat = h.seat, motto = h.motto, lore = h.lore, elder = h.elder, keepsake = h.keepsake, perk = h.perk, perkText = h.perkText, crest = h.crest }
	end
	local function shown(s)
		if type(s) ~= "table" or type(s.name) ~= "string" then
			return nil
		end
		local h = def and def.houses and def.houses[s.name]
		local tier = if h then h.tier else s.tier
		local t = tierOf(tier)
		return {
			name = s.name,
			tier = tier,
			tierName = t and t.name,
			color = t and t.color,
			flavor = (def and def.flavor and def.flavor[s.name]) or s.flavor,
			house = houseOf(s.name),
		}
	end
	local function see(data, name: string?)
		if name then
			data.namesSeen = data.namesSeen or {}
			data.namesSeen[name] = true
		end
	end

	-- the creator's FAMILY step: what this birth has spun so far, and the family's names
	local function birthView(data)
		if not hasCountries() then
			return nil
		end
		local bs = type(data.birthSpin) == "table" and data.birthSpin or {}
		local spins = {}
		for c, sp in (type(bs.spins) == "table" and bs.spins) or {} do
			if type(sp) == "table" and sp.rolled then
				spins[c] = { rolled = shown(sp.rolled), pick = sp.pick or "new", kept = sp.kept == true }
			end
		end
		local family = {}
		for c, s in (type(data.familyBy) == "table" and data.familyBy) or {} do
			family[c] = shown(s)
		end
		local free = {}
		for c, used in (type(bs.free) == "table" and bs.free) or {} do
			free[c] = used == true
		end
		return { spins = spins, family = family, freeUsed = free }
	end

	local function stateOf(data)
		if not def then
			return nil
		end
		migrate(data)
		-- (a name saved before its house moved tier follows the house)
		if data.surname then
			local h = def.houses and def.houses[data.surname.name]
			if h and data.surname.tier ~= h.tier then
				data.surname.tier = h.tier
			end
			see(data, data.surname.name)
		end
		local total = 0
		for _, t in def.tiers do
			total += t.weight
		end
		local tiers = {}
		for _, t in def.tiers do
			local trait = t.trait and Content.traits and Content.traits[t.trait]
			table.insert(tiers, {
				id = t.id,
				name = t.name,
				color = t.color,
				odds = math.floor(t.weight / total * 1000 + 0.5) / 10,
				perk = if trait then trait.name .. ": " .. trait.desc else t.desc,
				examples = { table.unpack(def.names[t.id] or {}, 1, 3) },
				count = #(def.names[t.id] or {}),
			})
		end
		-- a premium roll can only land the pity tier or better: its odds, for the player to see
		local pityIdx = tierIndex(def.pityTier or "rare")
		local premiumTotal = 0
		for i, t in def.tiers do
			if i >= pityIdx then
				premiumTotal += t.weight
			end
		end
		local premiumOdds = {}
		for i, t in def.tiers do
			if i >= pityIdx and premiumTotal > 0 then
				table.insert(premiumOdds, { id = t.id, name = t.name, odds = math.floor(t.weight / premiumTotal * 1000 + 0.5) / 10 })
			end
		end
		-- does this game's store offer rolls at all? (a pack whose store doesn't never shows the
		-- "more rolls in the Store" button or the odds of a roll it can't hand out)
		local sold, premiumSold = false, false
		for _, item in (Content.store and Content.store.items) or {} do
			for _, g in item.grants or {} do
				if type(g) == "string" then
					if string.sub(g, 1, 6) == "rolls:" then
						sold = true
					elseif string.sub(g, 1, 13) == "premiumRolls:" then
						sold, premiumSold = true, true
					end
				end
			end
		end
		local allNames, seenNames = 0, 0
		for _, t in def.tiers do
			for _, n in def.names[t.id] or {} do
				allNames += 1
				if data.namesSeen and data.namesSeen[n] then
					seenNames += 1
				end
			end
		end
		return {
			album = if def.album then { seen = seenNames, total = allNames } else nil,
			current = shown(data.surname),
			pending = shown(data.pendingSurname),
			rolls = data.rolls or 0,
			premiumRolls = data.premiumRolls or 0,
			rollsSold = sold,
			premiumOdds = if premiumSold or (data.premiumRolls or 0) > 0 then premiumOdds else nil,
			pity = data.pity or 0,
			pityAt = def.pityAt or 10,
			pityTier = (tierOf(def.pityTier or "rare") or {}).name,
			tiers = tiers,
			country = if hasCountries() then homeOf(data) else nil,
			birth = birthView(data),
		}
	end
	Surnames.state = stateOf

	-- what a new life gets from the family name
	local function traitsOf(s): { string }?
		local house = def.houses and def.houses[s.name]
		if house and house.trait then
			return { house.trait }
		end
		local tier = tierOf(s.tier)
		return if tier and tier.trait then { tier.trait } else nil
	end
	function Surnames.forLife(data)
		local s = data.surname
		if not def or not s then
			return nil, nil
		end
		return s.name, traitsOf(s)
	end

	-- a spin. `country` draws from that country's names; `free` (a creator spin with no rolls in
	-- hand) leaves the pity count alone and is never forced by it
	local function roll(data, premium: boolean?, country: string?, free: boolean?)
		local lists = namesIn(country)
		local pityAt = def.pityAt or 10
		local pityIdx = tierIndex(def.pityTier or "rare")
		local forced = pityIdx > 0 and not free and (premium or (data.pity or 0) + 1 >= pityAt)
		local pool, total = {}, 0
		for i, t in def.tiers do
			if (not forced or i >= pityIdx) and #(lists[t.id] or {}) > 0 then
				table.insert(pool, t)
				total += t.weight
			end
		end
		local r = rng:NextNumber() * total
		local tier = pool[#pool]
		for _, t in pool do
			r -= t.weight
			if r <= 0 then
				tier = t
				break
			end
		end
		local names = lists[tier.id]
		local name = names[rng:NextInteger(1, #names)]
		-- (some names come up more often than others inside a tier)
		if def.nameWeights then
			local sum = 0
			for _, n in names do
				sum += def.nameWeights[n] or 1
			end
			local pick = rng:NextNumber() * sum
			for _, n in names do
				pick -= def.nameWeights[n] or 1
				if pick <= 0 then
					name = n
					break
				end
			end
		end
		see(data, name)
		if not free then
			if tierIndex(tier.id) >= pityIdx and pityIdx > 0 then
				data.pity = 0
			else
				data.pity = (data.pity or 0) + 1
			end
		end
		return { name = name, tier = tier.id, tierName = tier.name, color = tier.color, flavor = def.flavor and def.flavor[name], house = houseOf(name), country = country }
	end

	-- the names a spin's reel flashes past before it lands (a few of every tier the country has)
	local function reelFor(country: string?, landed: string): { any }
		local lists = namesIn(country)
		local out = {}
		for i = 1, 18 do
			-- mostly common, now and then a rarer one, so the reel teases
			local tier = def.tiers[1]
			local r = rng:NextNumber()
			if r > 0.62 then
				tier = def.tiers[math.min(#def.tiers, 1 + rng:NextInteger(1, #def.tiers - 1))]
			end
			local names = lists[tier.id]
			if not names or #names == 0 then
				tier = def.tiers[1]
				names = lists[tier.id] or {}
			end
			if #names > 0 then
				local n = names[rng:NextInteger(1, #names)]
				if n ~= landed or i == 1 then
					table.insert(out, { name = n, tier = tier.id, color = tier.color })
				end
			end
		end
		return out
	end

	-- the spin a birth needs: which country's, and how this one is paid for
	local function birthSpinOf(data)
		if type(data.birthSpin) ~= "table" then
			data.birthSpin = { spins = {}, free = {} }
		end
		local bs = data.birthSpin
		bs.spins = if type(bs.spins) == "table" then bs.spins else {}
		bs.free = if type(bs.free) == "table" then bs.free else {}
		return bs
	end

	-- which name a new life born in `country` carries, and its trait (startLife, after the
	-- birthplace is known). Settles the creator's spin and starts the next birth afresh.
	function Surnames.forBirth(data, country: string?)
		if not def then
			return nil, nil
		end
		if not hasCountries() then
			return Surnames.forLife(data)
		end
		migrate(data)
		local c = validCountry(country) or homeOf(data)
		local bs = birthSpinOf(data)
		local sp = bs.spins[c]
		if type(sp) == "table" and type(sp.rolled) == "table" and (sp.pick ~= "old" or data.familyBy[c] == nil) then
			data.familyBy[c] = { name = sp.rolled.name, tier = sp.rolled.tier, flavor = sp.rolled.flavor }
		end
		if data.familyBy[c] == nil then
			-- (no spin for this country: a crew start, an old client) a free one
			local r = roll(data, false, c, true)
			data.familyBy[c] = { name = r.name, tier = r.tier, flavor = r.flavor }
		end
		data.birthSpin = nil
		local s = data.familyBy[c]
		data.surname = { name = s.name, tier = s.tier, flavor = s.flavor, country = c }
		data.pendingSurname = nil
		see(data, s.name)
		return s.name, traitsOf(s)
	end

	-- has this birth spun for that country? (startLife asks, when the creator says it must)
	function Surnames.spunFor(data, country: string?): boolean
		if not hasCountries() then
			return true
		end
		local bs = type(data.birthSpin) == "table" and data.birthSpin or nil
		local sp = bs and type(bs.spins) == "table" and bs.spins[country or ""]
		return type(sp) == "table" and sp.rolled ~= nil
	end

	function handlers.surnames(_player, session)
		return { ok = true, surnames = stateOf(session.profile.Data) }
	end

	-- every name there is, tier by tier, and which of them this player has rolled. A name's
	-- line or its house's page is only sent once it has been rolled.
	function handlers.surnameAlbum(_player, session)
		local data = session.profile.Data
		if not def then
			return { ok = false, error = "No surnames in this game." }
		end
		local tiers = {}
		for _, t in def.tiers do
			local list = {}
			local seen = 0
			for _, n in def.names[t.id] or {} do
				local has = data.namesSeen ~= nil and data.namesSeen[n] == true
				if has then
					seen += 1
				end
				table.insert(list, { name = n, seen = has, flavor = if has then def.flavor and def.flavor[n] else nil, house = if has then houseOf(n) else nil })
			end
			table.sort(list, function(a, b)
				return a.name < b.name
			end)
			table.insert(tiers, { id = t.id, name = t.name, color = t.color, seen = seen, total = #list, names = list })
		end
		return { ok = true, album = { tiers = tiers } }
	end

	-- the Family Name sheet's roll (between lives): for the country of the family's current name
	function handlers.surnameRoll(_player, session, payload)
		local data = session.profile.Data
		if not def then
			return { ok = false, error = "No surnames in this game." }
		end
		migrate(data)
		if data.pendingSurname then
			return { ok = false, error = "Keep or pass on the last roll first." }
		end
		local premium = type(payload) == "table" and payload.premium == true
		if premium then
			if (data.premiumRolls or 0) <= 0 then
				return { ok = false, error = "No Rare-or-better rolls left." }
			end
			data.premiumRolls -= 1
		else
			if (data.rolls or 0) <= 0 then
				return { ok = false, error = "No rolls left. You earn them by playing, or get more in the Store." }
			end
			data.rolls -= 1
		end
		local country = if hasCountries() then homeOf(data) else nil
		local rolled = roll(data, premium, country)
		-- the first surname is kept automatically
		if not data.surname then
			data.surname = { name = rolled.name, tier = rolled.tier, flavor = rolled.flavor, country = country }
			if country then
				data.familyBy[country] = { name = rolled.name, tier = rolled.tier, flavor = rolled.flavor }
			end
			return { ok = true, rolled = rolled, kept = true, surnames = stateOf(data) }
		end
		data.pendingSurname = rolled
		return { ok = true, rolled = rolled, surnames = stateOf(data) }
	end

	function handlers.surnameKeep(_player, session, payload)
		local data = session.profile.Data
		local pending = data.pendingSurname
		if not pending then
			return { ok = false, error = "Nothing to keep." }
		end
		data.pendingSurname = nil
		if type(payload) == "table" and payload.keep == true then
			local country = validCountry(pending.country) or (if hasCountries() then homeOf(data) else nil)
			data.surname = { name = pending.name, tier = pending.tier, flavor = pending.flavor, country = country }
			if country then
				migrate(data)
				data.familyBy[country] = { name = pending.name, tier = pending.tier, flavor = pending.flavor }
			end
		end
		return { ok = true, surnames = stateOf(data), toast = if data.surname and data.surname.name == pending.name then "You are a " .. pending.name .. " now. New lives carry the name." else nil }
	end

	-- ── the life creator's FAMILY step ──
	-- one spin for the family name of a life about to be born in `country`
	function handlers.familySpin(_player, session, payload)
		local data = session.profile.Data
		if not hasCountries() then
			return { ok = false, error = "No family names by country in this game." }
		end
		payload = if type(payload) == "table" then payload else {}
		local country = validCountry(payload.country)
		if not country then
			return { ok = false, error = "Pick where you're born first." }
		end
		migrate(data)
		local bs = birthSpinOf(data)
		local free = false
		if (data.rolls or 0) > 0 then
			data.rolls -= 1
		elseif not bs.free[country] then
			-- no rolls left: this birth's first spin for this country is on the house
			bs.free[country] = true
			free = true
		else
			return { ok = false, error = "No spins left. You get more by playing. Keep the name you have." }
		end
		local rolled = roll(data, false, country, free)
		local old = data.familyBy[country]
		local pick = "new"
		if old then
			-- the rarer name by default; on a tie, the name the family already has
			pick = if tierIndex(rolled.tier) > tierIndex(old.tier) then "new" else "old"
			if old.name == rolled.name then
				pick = "old"
			end
		end
		bs.spins[country] = { rolled = { name = rolled.name, tier = rolled.tier, flavor = rolled.flavor }, pick = pick, kept = old == nil }
		return {
			ok = true,
			rolled = shown({ name = rolled.name, tier = rolled.tier, flavor = rolled.flavor }),
			old = shown(old),
			pick = pick,
			free = free,
			reel = reelFor(country, rolled.name),
			surnames = stateOf(data),
		}
	end

	-- with a name already in that country: carry the new one or the old one
	function handlers.familyPick(_player, session, payload)
		local data = session.profile.Data
		payload = if type(payload) == "table" then payload else {}
		local country = validCountry(payload.country)
		local bs = type(data.birthSpin) == "table" and data.birthSpin or nil
		local sp = country and bs and type(bs.spins) == "table" and bs.spins[country]
		if type(sp) ~= "table" then
			return { ok = false, error = "Spin your family name first." }
		end
		if payload.pick ~= "new" and payload.pick ~= "old" then
			return { ok = false, error = "Pick the new name or the old one." }
		end
		sp.pick = payload.pick
		return { ok = true, pick = sp.pick, surnames = stateOf(data) }
	end
end

return Surnames
