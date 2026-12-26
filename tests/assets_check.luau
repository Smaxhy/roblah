--[[
	VERY EXPENSIVE, REALLY USEFUL THINGS (Games/BitLeveling/Assets, server/HunterEstate,
	server/HunterLive/Association), on the real server with the walked city up.
		lune run tests/assets_check
	  1. the catalog: buildings, businesses, transport, people and relics; tiers that cost more
	     and give more; prices from hundreds of millions to hundreds of billions of won, said
	     the one way the game says money
	  2. buying, upgrading and selling (in-game won only), with why not
	  3. every asset's effect is real: XP, training, forging, crafting slots, crystals a year,
	     heals and revive insurance, bag space, free travel, reputation, recipes, a Gate of your
	     own, bodyguards, a guild tower, business income, fewer bad years
	  4. the grand auction: one relic a year at its hammer price
	  5. years pass: income and upkeep on the life's log; an asset you can't pay for is shut
	  6. balance: billions take real play
	  7. the next life inherits buildings, businesses and relics (not the guards)
	  8. the ASSETS screen's view, the profile, and saving
]]
local serde = require("@lune/serde")
local fs = require("@lune/fs")
local Rig = require("./work_rig")

-- (read before the server starts: a file read yields, and the fake server's clock would run on)
local robux = false
for _, path in { "src/server/HunterEstate.luau", "src/server/HunterLive/Association.luau", "src/shared/Games/BitLeveling/Assets.luau", "src/shared/Games/BitLeveling/Crafting.luau", "src/shared/Games/BitLeveling/Association.luau", "src/client/UI/PlacesUI.luau", "src/shared/Games/BitLeveling/Property.luau" } do
	local src = fs.readFile(path)
	if string.find(src, "MarketplaceService", 1, true) or string.find(src, "PromptProductPurchase", 1, true) or string.find(src, "PromptGamePassPurchase", 1, true) then
		robux = true
	end
end

local finished = false
Rig.run("assets_check", { hunters = { { "Hana", 501, 4, "fighter" }, { "Jun", 502, 2, "mage" } } }, function(t)
	local check, S, sim, h = t.check, t.S, t.sim, t.h
	local hana, jun = t.who[1], t.who[2]
	for _, w in t.who do
		local raw = w.call
		w.call = function(...)
			t.wait(0.35)
			return raw(...)
		end
	end
	local Estate = sim.pack.estate
	check(Estate ~= nil, "the estate is installed")
	if not Estate then
		return
	end
	local A, C, Assoc = Estate.Assets, Estate.Crafting, Estate.Association
	local Forge = h.require(h.sharedRoot.Hunter.Forge)
	local Money = h.require(h.sharedRoot.Engine.Money)
	local Bag = h.require(h.sharedRoot.Engine.Bag)
	local function fresh(seed: number, age: number?): any
		local l = sim:newLife({ seed = seed, difficulty = "normal" })
		l.age, l.form = age or 30, "hunter_a"
		l.flags.awakened, l.flags.licensed, l.flags.class_fighter = true, true, true
		l.pending, l.queue, l.scheduled = nil, {}, {}
		l.money = 0
		Assoc.state(l).renewedAge = l.age
		return l
	end
	local function own(l: any, id: string, tier: number)
		A.state(l).owned[id] = { tier = tier }
		A.sync(l)
	end

	print("1. the catalog")
	do
		local groups, n, low, high = {}, 0, math.huge, 0
		local rising, useful, worded = true, true, true
		for _, a in A.LIST do
			groups[a.group] = (groups[a.group] or 0) + 1
			n += 1
			for i, tr in a.tiers do
				low, high = math.min(low, tr.price), math.max(high, tr.price)
				if i > 1 and not (tr.price > a.tiers[i - 1].price) then
					rising = false
				end
				if next(tr.fx) == nil and tr.income <= 0 then
					useful = false
				end
				if type(tr.gives) ~= "string" or #tr.gives < 8 then
					worded = false
				end
			end
		end
		check(n >= 16 and (groups.building or 0) >= 9 and (groups.business or 0) >= 5 and groups.transport and groups.people, string.format("%d assets: buildings, businesses, an aircraft, a bodyguard team", n))
		check(rising and useful and worded, "every tier costs more than the last, does something, and says what in plain words")
		check(low >= 10 and low < 1000 and high >= 100000, string.format("from %s to %s", Money.say(low), Money.say(high)))
		check(Money.say(400) == "400 million won" and Money.say(30000) == "30 billion won" and Money.say(2500) == "2.5 billion won" and Money.say(400000) == "400 billion won", "prices read as million and billion won")
		check(#A.RELICS == 8, "eight relics, sold only at the grand auction")
		local ids = {}
		for _, a in A.LIST do
			ids[a.id] = true
		end
		local want = { "training_hall", "workshop", "refinery", "guild_tower", "clinic", "warehouse", "aircraft", "studio", "lab", "private_gate", "island", "guards" }
		local missing = {}
		for _, id in want do
			if not ids[id] then
				table.insert(missing, id)
			end
		end
		check(#missing == 0, "the training hall, workshop, refinery, guild tower, clinic, warehouse, aircraft, studio, lab, private Gate, island and guards are all there", table.concat(missing, ", "))
	end

	print("2. buying, upgrading, selling")
	do
		local l = hana.life
		l.money = 300
		local r = hana.call("asBuy", { id = "training_hall" })
		check(r and r.ok == false and string.find(tostring(r.error), "400 million won", 1, true), "not enough money says the price, in words", r and r.error)
		l.money = 3000
		r = hana.call("asBuy", { id = "training_hall" })
		check(r and r.ok and l.money == 2600 and A.tierOf(l, "training_hall") == 1 and l.flags.owns_asset, "bought: the money is taken, the hall is yours", r and r.error)
		check(r.assets and r.assets.owned == 1 and string.find(tostring(r.toast), "XP", 1, true), "the answer says what it gives, and the screen is up to date")
		r = hana.call("asBuy", { id = "training_hall" })
		check(r and r.ok and l.money == 600 and A.tierOf(l, "training_hall") == 2, "upgraded to the next tier", r and r.error)
		r = hana.call("asSell", { id = "training_hall" })
		check(r and r.ok and l.money == 600 + 1200 and A.tierOf(l, "training_hall") == 0, "sold for half of what it cost", r and r.error)
		r = hana.call("asSell", { id = "training_hall" })
		check(r and r.ok == false, "you can't sell what you don't own")
		local kid = fresh(11, 15)
		kid.money = 99999
		local _, why = A.buy(kid, "cafe", sim)
		check(type(why) == "string" and string.find(why, "18", 1, true), "nobody under 18 signs for one")
		local solo = fresh(12)
		solo.money = 99999
		solo.gd = nil
		_, why = A.buy(solo, "guild_tower", sim)
		check(type(why) == "string" and string.find(why, "guild", 1, true), "a guild tower needs a guild", why)
		check(not robux, "in-game won only: nothing here touches the Robux store")
	end

	print("3. every effect is real")
	t.walk(hana)
	t.walk(jun)
	do
		local l = hana.life
		l.money = 0
		l.estate = nil
		-- XP (the walked city's long game)
		local P = S.HunterLive.progress
		local base = P.grant(hana.p, hana.session, 1000, "mission")
		own(l, "training_hall", 3)
		local more = P.grant(hana.p, hana.session, 1000, "mission")
		check(base > 0 and more > base, string.format("a training hall: more Hunter XP (%d against %d)", more, base))
		-- training
		local tl = fresh(21)
		own(tl, "training_hall", 1)
		tl.money = 100
		local sum0 = 0
		for _, k in { "strength", "agility", "intelligence", "willpower", "charisma" } do
			sum0 += tl.stats[k]
		end
		A.year(sim, tl, sim.newReport())
		local sum1 = 0
		for _, k in { "strength", "agility", "intelligence", "willpower", "charisma" } do
			sum1 += tl.stats[k]
		end
		check(sum1 == sum0 + 1, "and a stat point every year")
		l.estate = nil
		-- the workshop: cheaper forging
		local wl = fresh(22)
		wl.money = 100000
		local Weapons = h.require(h.sharedRoot.Hunter.Weapons)
		local base1 = nil
		for _, w in Weapons.list do
			if w.grade == 3 and not w.unique then
				base1 = w.id
				break
			end
		end
		local gear = Weapons.gearId(base1, 1, false)
		wl.gear = { weapon = gear }
		Forge.gain(wl, 500, 3, 9)
		local plain = Forge.weaponView(wl, gear, true).forge
		own(wl, "workshop", 2)
		local cheap = Forge.weaponView(wl, gear, true).forge
		check(plain and cheap and cheap.money == math.floor(plain.money * 0.8 + 0.5), string.format("a workshop of your own: forging costs 20%% less (%d against %d)", cheap and cheap.money or -1, plain and plain.money or -1))
		local m0 = wl.money
		check(Forge.upgrade(wl, gear) ~= nil and wl.money == m0 - cheap.money, "and that is what is really paid")
		check(C.craftCap(A.fx(wl)) == C.CRAFTS_PER_YEAR + 2 * C.SLOT_CRAFTS, "with more crafts a year")
		-- the refinery
		local rl = fresh(23)
		own(rl, "refinery", 2)
		rl.money = 1000
		A.year(sim, rl, sim.newReport())
		check(C.have(rl, "any", 2) == 16 and C.have(rl, "any", 3) == 6 and C.refineRatio(A.fx(rl)) == 3, "a refinery: mana crystals every year, and refining at 3 for 1")
		-- the clinic
		l.money = 1000
		l.stats[sim.vital] = 5
		local r = hana.call("asHeal", {})
		local paid = 1000 - l.money
		check(r and r.ok and paid > 0 and l.stats[sim.vital] == sim:maxHealthOf(l), "a heal costs money", r and r.error)
		own(l, "clinic", 1)
		l.stats[sim.vital] = 5
		l.money = 1000
		r = hana.call("asHeal", {})
		check(r and r.ok and 1000 - l.money == math.floor(paid / 2 + 0.5), "a clinic: half price", r and r.error)
		own(l, "clinic", 2)
		l.stats[sim.vital] = 5
		l.money = 1000
		r = hana.call("asHeal", {})
		check(r and r.ok and l.money == 1000, "a Hunter hospital: free")
		l.estate = nil
		local cl = fresh(24)
		own(cl, "clinic", 2)
		sim:applyResult(cl, { vitality = -99999, log = "The boss's blow lands." }, sim.newReport())
		check(cl.alive and cl.estate.revivedAge == cl.age and cl.stats[sim.vital] > 0, "revive insurance: a blow that would end the life doesn't")
		sim:applyResult(cl, { vitality = -99999, log = "Again." }, sim.newReport())
		check(not cl.alive, "only once every ten years")
		-- the warehouse
		local bl = fresh(25)
		local cap0 = Bag.cap(bl)
		own(bl, "warehouse", 2)
		check(Bag.cap(bl) == cap0 + 50, "a warehouse: +50 bag space")
		-- the aircraft
		local T = S.HunterLive.travel
		if T and T.fareFor then
			local home, abroad = nil, nil
			for _, c in T.cities do
				if not c.special and T.fareFor(hana.p, c) > 0 then
					local hereCountry = (T.byId[select(2, T.where(hana.p))] or {}).country or "korea"
					if c.country == hereCountry then
						home = home or c
					else
						abroad = abroad or c
					end
				end
			end
			check(home ~= nil and abroad ~= nil, "(travel has fares at home and abroad)")
			if home and abroad then
				own(l, "aircraft", 1)
				check(T.fareFor(hana.p, home) == 0 and T.fareFor(hana.p, abroad) > 0, "a helicopter: free travel in your country")
				own(l, "aircraft", 2)
				check(T.fareFor(hana.p, abroad) == 0, "a private jet: free travel everywhere")
				l.estate = nil
				check(T.fareFor(hana.p, home) > 0, "(and without one you pay)")
			end
		else
			check(false, "the travel desk is installed")
		end
		-- the studio
		local sl = fresh(26)
		own(sl, "studio", 1)
		sl.money = 100
		A.year(sim, sl, sim.newReport())
		check(sl.work.rep == 8 and sl.money == 100 - 25 + 60, "a studio: reputation and ad money every year")
		-- the lab
		local ll = fresh(27)
		local needsLab = string.find(table.concat(C.missing(sim, ll, C.RECIPE_BY_ID.w_a, { at = { forge = true }, fx = A.fx(ll) }), " "), "research lab", 1, true) ~= nil
		own(ll, "lab", 1)
		local stillLab = string.find(table.concat(C.missing(sim, ll, C.RECIPE_BY_ID.w_a, { at = { forge = true }, fx = A.fx(ll) }), " "), "research lab", 1, true) ~= nil
		check(needsLab and not stillLab, "a research lab opens the rare recipes")
		-- a Gate of your own
		l.estate = nil
		r = hana.call("asGate", {})
		check(r and r.ok == false and string.find(tostring(r.error), "licence", 1, true), "no private Gate without the licence", r and r.error)
		own(l, "private_gate", 1)
		local before = #S.HunterLive.incidents
		r = hana.call("asGate", {})
		local inc = S.HunterLive.incidents[#S.HunterLive.incidents]
		check(r and r.ok and #S.HunterLive.incidents == before + 1 and inc.rank <= 3, "a private Gate licence: your own Gate opens in the city", r and r.error)
		r = hana.call("asGate", {})
		check(r and r.ok == false and string.find(tostring(r.error), "seconds", 1, true), "it needs a few minutes between openings")
		local gl = fresh(28)
		own(gl, "private_gate", 2)
		gl.money = 1000
		A.year(sim, gl, sim.newReport())
		check(Forge.mats(gl).cores[5] == 1 and Forge.mats(gl).crystals == Forge.GAIN.clear[5] and C.have(gl, "any", 5) == 4, "and sends spoils home every year")
		own(l, "training_hall", 2)
		r = hana.call("asGate", { practice = true })
		check(r and r.ok and string.find(tostring(r.toast), "PRACTICE", 1, true), "a sparring complex: a practice Gate", r and r.error)
		-- bodyguards
		l.estate = nil
		r = hana.call("asGuards", {})
		check(r and r.ok == false, "no guards without a team")
		own(l, "guards", 2)
		r = hana.call("asGuards", {})
		local g = S.HunterLive.assoc.guards[hana.p]
		check(r and r.ok and g and #g.list == 2, "a bodyguard team: two Hunters come and fight beside you", r and r.error)
		l.estate = nil
		-- a guild tower
		local tw = fresh(29)
		own(tw, "guild_tower", 1)
		tw.money = 1000
		tw.gd = nil
		check(A.fx(tw).guildCap == 0, "a guild tower does nothing outside a guild")
		A.year(sim, tw, sim.newReport())
		local noGuild = tw.money
		tw.gd = { guild = "test" }
		tw.money = 1000
		check(A.fx(tw).guildCap == 10 and A.fx(tw).war > 0 and A.fx(tw).gateRights == 1, "in one: room for more members, a war bonus, Gate rights")
		A.year(sim, tw, sim.newReport())
		check(noGuild == 1000 - 120 and tw.money == 1000 - 120 + 300, "and the Gate rights pay every year")
		-- businesses
		local bz = fresh(30)
		own(bz, "cafe", 1)
		own(bz, "gear_shop", 1)
		A.year(sim, bz, sim.newReport())
		check(bz.money == 122, "businesses pay every year")
		own(bz, "holdings", 1)
		bz.money = 0
		A.year(sim, bz, sim.newReport())
		check(bz.money == math.floor((22 + 100 + 6500) * 1.15 + 0.5), "a holdings group makes every business earn more")
		-- fewer bad years; a lower levy; a better exchange
		local is = fresh(31)
		own(is, "island", 2)
		own(is, "crystal_firm", 1)
		check(Estate.safety(is) > 0 and A.fx(is).tax == 0.02 and A.fx(is).exchange == 0.05 and Assoc.taxRate(is, Assoc.BRANCHES.korea, A.fx(is)) < Assoc.taxRate(fresh(32), Assoc.BRANCHES.korea, nil), "an island base: fewer bad years and a lower levy; a trading firm: a better exchange price")
	end

	print("4. the grand auction")
	do
		local l = fresh(41)
		l.money = 1e6
		local lot = A.lotOf(l.year)
		local other = A.RELICS[(table.find(A.RELICS, lot) :: number) % #A.RELICS + 1]
		local _, why = A.buyRelic(l, other.id, l.year)
		check(type(why) == "string" and string.find(why, "one relic a year", 1, true), "only this year's lot is for sale", why)
		check(A.buyRelic(l, lot.id, l.year) ~= nil and l.money == 1e6 - lot.price and A.state(l).relics[lot.id], "the hammer price is paid and the relic is yours")
		check(A.buyRelic(l, lot.id, l.year) == nil, "once")
		local seen = {}
		for y = 0, 7 do
			seen[A.lotOf(y).id] = true
		end
		local n = 0
		for _ in seen do
			n += 1
		end
		check(n == 8, "a different relic every year")
		local rl = fresh(42)
		A.state(rl).relics.first_gate_crown = true
		A.state(rl).relics.deep_heart = true
		check(A.fx(rl).xp == 0.15 and A.fx(rl).pickup == 2, "relics work: more XP, more Forge crystals from every pickup")
		local shards = Forge.mats(rl).crystals
		for _, fn in S.HunterLive.pickHooks do
			fn(hana.p, rl, 2, 1)
		end
		check(Forge.mats(rl).crystals >= shards + 2, "(the pickup really gives them)")
	end

	print("5. years pass")
	do
		local l = fresh(51)
		l.money = 5000
		own(l, "cafe", 1)
		own(l, "warehouse", 1)
		own(l, "refinery", 1)
		local report = sim.newReport()
		local last = A.year(sim, l, report)
		check(last and last.income == 22 and last.upkeep == 20 and l.money == 5002, "one year: income in, upkeep out")
		local said = false
		for _, e in report.entries or {} do
			if type(e.text) == "string" and string.find(e.text, "Your assets", 1, true) then
				said = true
			end
		end
		check(said, "the life's log says it in one line")
		-- ten years through the engine
		local e10 = fresh(52, 30)
		e10.money = 100000
		own(e10, "gear_shop", 2)
		own(e10, "studio", 1)
		local total0 = C.total(e10)
		local years = 0
		for _ = 1, 600 do
			if years >= 10 or not e10.alive then
				break
			end
			e10.battle, e10.battleWith, e10.run, e10.duel = nil, nil, nil, nil
			if e10.pending then
				-- (the first answer this life can give: one can be out of its reach)
				local id = e10.pending
				for n = 1, 6 do
					if e10.pending ~= id then
						break
					end
					pcall(function()
						sim:choose(e10, n)
					end)
				end
				if e10.pending == id then
					print("   (nothing could be answered on " .. tostring(id) .. ")")
					e10.pending = nil
				end
			else
				local age = e10.age
				e10.stats[sim.vital] = sim:maxHealthOf(e10)
				sim:ageUp(e10)
				if e10.age > age then
					years += 1
				end
			end
		end
		if not e10.alive then
			print("   (the life ended at " .. tostring(e10.age) .. ": " .. tostring(e10.cause) .. ")")
		end
		-- (a place in trouble that year earns a quarter less: Property.TROUBLE_CUT)
		check(years == 10 and e10.estate.lastYear and (e10.estate.lastYear.income == 580 + 60 or e10.estate.lastYear.income == 580 + 45 or e10.estate.lastYear.income == 435 + 60 or e10.estate.lastYear.income == 435 + 45) and e10.estate.lastYear.upkeep == 25, "ten years through AGE UP: the businesses pay and the upkeep is taken every year", years)
		check(type(e10.work) == "table" and e10.work.rep >= 80 and C.total(e10) >= total0, "and the studio's reputation adds up")
		-- shut when the upkeep can't be paid
		local s = fresh(53)
		own(s, "warehouse", 3)
		s.money = 10
		local cap = Bag.cap(s)
		local rep2 = sim.newReport()
		A.year(sim, s, rep2)
		check(A.isShut(s, "warehouse") and Bag.cap(s) == cap - 120 and s.money == 10, "an asset whose upkeep can't be paid is shut: no effect, no charge")
		local shutSaid = false
		for _, e in rep2.entries or {} do
			if type(e.text) == "string" and string.find(e.text, "SHUT", 1, true) then
				shutSaid = true
			end
		end
		check(shutSaid, "and the log says so")
		s.money = 500
		A.year(sim, s, sim.newReport())
		check(not A.isShut(s, "warehouse") and Bag.cap(s) == cap, "it opens again the year the upkeep is paid")
		local none = fresh(54)
		local m = none.money
		check(A.year(sim, none, sim.newReport()) == nil and none.money == m and none.estate == nil, "a life that owns nothing is never touched")
	end

	print("6. balance")
	do
		local worst, name = math.huge, ""
		-- (the corner shop is the first thing a twelve-year-old can own: small money, back in six to eight years)
		for _, a in A.LIST do
			for _, tr in a.tiers do
				if a.id == "corner_shop" then
					check(tr.price / (tr.income - tr.upkeep) >= 6, tr.name .. ": the first shop is no money press either")
				elseif tr.income > 0 then
					local years = tr.price / (tr.income - tr.upkeep)
					if years < worst then
						worst, name = years, tr.name
					end
				end
			end
		end
		check(worst >= 8, string.format("no asset pays for itself in under 8 years (fastest: %s, %.1f years)", name, worst))
		local hourC, hourA, hourS = Forge.incomePerHour(3), Forge.incomePerHour(5), Forge.incomePerHour(6)
		local cheapest, dearest = math.huge, 0
		for _, a in A.LIST do
			if a.id ~= "corner_shop" then
				cheapest = math.min(cheapest, a.tiers[1].price)
			end
			dearest = math.max(dearest, a.tiers[#a.tiers].price)
		end
		check(cheapest / hourC >= 1, string.format("past the first shop, the cheapest asset is over an hour of C-rank play (%.1f h)", cheapest / hourC))
		check(dearest / hourS >= 20, string.format("the dearest is over twenty hours of S-rank play (%.0f h)", dearest / hourS))
		local billions = 0
		for _, a in A.LIST do
			for _, tr in a.tiers do
				if tr.price >= 1000 and tr.price / hourA >= 1 then
					billions += 1
				end
			end
		end
		check(billions >= 25, string.format("%d things cost a billion won or more, each over an hour of A-rank play", billions))
	end

	print("7. the next life")
	do
		local parent = fresh(71, 60)
		own(parent, "training_hall", 2)
		own(parent, "cafe", 2)
		own(parent, "guards", 1)
		A.state(parent).relics.deep_heart = true
		local heir = fresh(72, 20)
		heir.estate = nil
		Estate.inherit(sim, parent, heir)
		check(A.tierOf(heir, "training_hall") == 2 and A.tierOf(heir, "cafe") == 2 and A.state(heir).relics.deep_heart, "buildings, businesses and relics pass to the heir, at their tier")
		check(A.tierOf(heir, "guards") == 0, "the bodyguards don't")
		check(heir.flags.inherited_estate and heir.estateFrom and #heir.estateFrom.list == 3, "the heir is told what they were left (and a story card comes)")
		check(#A.legacyLines(parent) == 3 and sim.eventsById.es_inherited ~= nil, "the list is there for the death screen")
		-- through the engine, when the life has a child
		local p2 = fresh(73, 55)
		own(p2, "warehouse", 1)
		local okR = pcall(function()
			sim:addRelation(p2, { kind = "child", age = 20 })
		end)
		local rel = sim:heirs(p2)[1]
		if okR and rel then
			local child = sim:newLifeFromHeir(p2, rel.id, 7301)
			check(child ~= nil and A.tierOf(child, "warehouse") == 1 and Bag.cap(child) >= Bag.cap(fresh(74)) + 20, "Sim:newLifeFromHeir hands the estate on")
		else
			check(true, "(no child relation could be made here: Estate.inherit covered above)")
		end
	end

	print("8. the screen, the profile, saving")
	do
		local l = hana.life
		l.estate = nil
		l.money = 700
		own(l, "cafe", 1)
		local r = hana.call("asView", {})
		local v = r and r.assets
		check(v and #v.groups == 4 and v.owned == 1 and v.income == 22 and v.auction and v.auction.price > 0 and v.next ~= nil, "the ASSETS screen: what you own, what it gives, upkeep, the auction, and what to buy next")
		check(v and v.next.price <= 700 and v.next.ok, "WHAT TO BUY NEXT is the cheapest next step")
		local row = nil
		for _, grp in v.groups do
			for _, x in grp.rows do
				if x.id == "cafe" then
					row = x
				end
			end
		end
		check(row and row.now and row.now.gives ~= "" and row.next and row.next.price == 1100 and row.next.why ~= nil and row.sellFor == 100, "a row says what it gives now, the next tier, why you can't yet, and what it sells for")
		local lv = sim:view(l)
		check(lv.estate and lv.estate.assets and lv.estate.assets.n == 1, "the profile carries what you own (view.estate.assets)")
		A.state(l).relics.kingmaker_seal = true
		local ok, text = pcall(serde.encode, "json", { estate = l.estate })
		local back = ok and serde.decode("json", text)
		check(ok and back and back.estate.owned.cafe.tier == 1 and back.estate.relics.kingmaker_seal == true and A.fx({ estate = back.estate }).tax == 0.05, "what you own saves and loads as plain data, effects and all", text)
		local need = { "es_keys", "es_wonder", "es_hammer", "es_inherited", "es_second_morning" }
		local missing = {}
		for _, id in need do
			if not sim.eventsById[id] then
				table.insert(missing, id)
			end
		end
		check(#missing == 0, "the assets' story cards are in the game", table.concat(missing, ", "))
	end
	finished = true
end)
-- (a check that stopped half way must not read as a pass)
if not finished then
	print("assets_check: DID NOT FINISH")
	require("@lune/process").exit(1)
end
