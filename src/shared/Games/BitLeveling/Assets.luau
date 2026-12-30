--[[
	ASSETS (BitLeveling, ORIGINAL GAME CONTENT): very expensive things a Hunter can own that DO
	something. Buildings, businesses, aircraft, a bodyguard team, a Gate of your own, and relics
	sold only at the Association's grand auction. Pure data and pure functions (no Instances).

	Money is in million won, like everything else: 400 is "400 million won", 30000 is
	"30 billion won". In-game won only. Nothing here is ever sold for Robux.

	Each asset has TIERS (buy tier 1, then upgrade). A tier has a price, a yearly upkeep, maybe a
	yearly income, and effects (fx). Effects add up over everything a life owns (A.fx):
		xp           more Hunter XP in the walked city                train   stat points a year
		forge        cheaper forging and crafting (a share)           forgeAnywhere, craftSlots
		crystals     { { grade, n } } mana crystals a year            refineRatio (3 for 1)
		heal         cheaper heals (a share)                          revive  years between saves
		bag          more room in the bag                             lab     research lab tier
		fareHome / fareAll   free travel (country / everywhere)      fame    reputation a year
		gate         your own Gate, up to this rank                   practice a practice Gate
		guards       { n, rank } Hunters who answer your call         safety  fewer bad years
		guildCap, war, gateRights   your guild's tower                tax     less Association levy
		business     more income from every business (a share)        pickup  more Forge crystals
	An asset whose upkeep can't be paid is SHUT for the year: no effects, no income. It opens
	again the year the upkeep is paid.

	State on the life (saved with it): life.estate = { owned = { [id] = { tier, shut? } },
	relics = { [id] = true }, ... }.

		A.fx(life)                      the effects of everything owned and open
		A.buy(life, id) / A.upgrade(life, id) / A.sell(life, id)   -> text | nil, why
		A.buyRelic(life, id, year)      the grand auction's lot of the year
		A.year(sim, life, report)       income, upkeep, crystals, training (once a year)
		A.inherit(parent, heir)         what the next life gets
		A.view(sim, life)               the ASSETS screen
]]

local hunter = script.Parent.Parent.Parent:WaitForChild("Hunter")
local Forge = require(hunter:WaitForChild("Forge"))
local Crafting = require(script.Parent:WaitForChild("Crafting"))
local HomeDefs = require(script.Parent:WaitForChild("Homes"))

local A = {}
local cash = Forge.cash
A.cash = cash
A.SELL_BACK = 0.5
A.INHERIT_SHARE = 1 -- (an heir keeps the buildings as they are; relics too)

local function T(name: string, price: number, upkeep: number, income: number, fx: any, gives: string): any
	return { name = name, price = price, upkeep = upkeep, income = income, fx = fx, gives = gives }
end
local function asset(id: string, group: string, name: string, line: string, tiers: { any }, extra: any?): any
	local a = { id = id, group = group, name = name, line = line, tiers = tiers, inherit = true }
	for k, v in extra or {} do
		a[k] = v
	end
	return a
end

-- every step of it, for its page: name, price, what it gives
local function stepsOf(a: any): { any }
	local out = {}
	for i, t in a.tiers do
		out[i] = { name = t.name, price = t.price, gives = t.gives }
	end
	return out
end

A.GROUPS = { "building", "business", "transport", "people" }
A.GROUP_NAMES = { building = "BUILDINGS", business = "BUSINESSES", transport = "TRANSPORT", people = "PEOPLE", relic = "GRAND AUCTION" }
A.LIST = {
	asset("training_hall", "building", "Private Training Hall", "A hall of your own to train in, with proctors on the payroll.", {
		T("Training Hall", 400, 8, 0, { xp = 0.10, train = 1 }, "+10% Hunter XP. +1 to your best stat every year."),
		T("Sparring Complex", 2000, 30, 0, { xp = 0.20, train = 2, practice = 1 }, "+20% Hunter XP. +2 stat points a year. A practice Gate of your own in the city."),
		T("Grand Dojo", 9000, 110, 0, { xp = 0.35, train = 3, practice = 1 }, "+35% Hunter XP. +3 stat points a year. A practice Gate of your own in the city."),
	}),
	asset("workshop", "building", "Smithy & Forge", "Your own forge and benches. Smiths who only work for you.", {
		T("Smithy", 600, 12, 0, { forge = 0.10, forgeAnywhere = 1, craftSlots = 1 }, "Forging and crafting cost 10% less. Use the Forge from anywhere. +4 crafts a year."),
		T("Master Forge", 3000, 45, 0, { forge = 0.20, forgeAnywhere = 1, craftSlots = 2 }, "20% less. Use the Forge from anywhere. +8 crafts a year."),
		T("Grand Foundry", 15000, 180, 0, { forge = 0.30, forgeAnywhere = 1, craftSlots = 4 }, "30% less. Use the Forge from anywhere. +16 crafts a year."),
	}),
	asset("refinery", "building", "Crystal Refinery", "It buys raw ore from the mining teams and gives you finished crystals.", {
		T("Small Refinery", 800, 15, 0, { crystals = { { 1, 8 }, { 2, 4 } }, refineRatio = 1 }, "8 E and 4 D mana crystals a year. Refining takes 3 crystals, not 4."),
		T("Refinery", 4000, 60, 0, { crystals = { { 2, 10 }, { 3, 6 } }, refineRatio = 1 }, "10 D and 6 C mana crystals a year. Refining takes 3, not 4."),
		T("Great Refinery", 20000, 250, 0, { crystals = { { 3, 10 }, { 4, 6 }, { 5, 2 } }, refineRatio = 1 }, "10 C, 6 B and 2 A mana crystals a year. Refining takes 3, not 4."),
		T("Royal Refinery", 80000, 900, 0, { crystals = { { 4, 12 }, { 5, 6 }, { 6, 2 } }, refineRatio = 1 }, "12 B, 6 A and 2 S mana crystals a year. Refining takes 3, not 4."),
	}),
	asset("guild_tower", "building", "Guild Tower", "Your guild's own house, with its crest on it. It only works while you are in a guild.", {
		T("Guild Hall", 5000, 120, 300, { guildCap = 10, war = 0.05, gateRights = 1 }, "Room for 10 more members. +5% in guild wars. Gate rights: about 300 million won a year."),
		T("Guild Tower", 25000, 500, 1600, { guildCap = 25, war = 0.10, gateRights = 2 }, "Room for 25 more. +10% in guild wars. Gate rights: about 1.6 billion won a year."),
		T("Guild Spire", 120000, 2000, 8500, { guildCap = 60, war = 0.20, gateRights = 3 }, "Room for 60 more. +20% in guild wars. Gate rights: about 8.5 billion won a year."),
	}, { needsGuild = true }),
	asset("clinic", "building", "Private Clinic", "Healers on call, day and night.", {
		T("Clinic", 500, 10, 0, { heal = 0.5 }, "Heals cost half. Health is topped up every year."),
		T("Hunter Hospital", 3000, 50, 0, { heal = 1, revive = 10 }, "Heals are free. Revive insurance: once every 10 years, a blow that would finish you doesn't."),
		T("Life-Ward Hospital", 12000, 160, 0, { heal = 1, revive = 5, safety = 0.1 }, "Heals are free. Revive insurance once every 5 years. Fewer bad years."),
	}),
	asset("warehouse", "building", "Warehouse", "A locked hall for everything that doesn't fit in a bag.", {
		T("Storage Unit", 300, 5, 0, { bag = 20 }, "+20 bag space."),
		T("Warehouse", 1500, 20, 0, { bag = 50 }, "+50 bag space."),
		T("Vault Complex", 8000, 80, 0, { bag = 120 }, "+120 bag space."),
	}),
	asset("studio", "building", "Broadcast Studio", "Your own channel: raids, interviews, and your face on every screen.", {
		T("Stream Room", 1200, 25, 60, { fame = 8 }, "+8 Association reputation a year. Ads pay about 60 million won a year."),
		T("Broadcast Studio", 6000, 100, 420, { fame = 20 }, "+20 reputation a year. Ads pay about 420 million won a year."),
		T("Media Tower", 30000, 450, 2400, { fame = 45, tax = 0.01 }, "+45 reputation a year. About 2.4 billion won a year. The Association's levy is 1% lower."),
	}),
	asset("lab", "building", "Research Lab", "Scholars who take Gate things apart to see how they work.", {
		T("Research Lab", 2000, 40, 0, { lab = 1 }, "Opens rare recipes: A-grade weapons, wards, keen edges, core pendants. Scrolls can be crafted anywhere."),
		T("Rune Institute", 10000, 160, 0, { lab = 2, craftSlots = 1 }, "Opens the top recipes: S-grade weapons and Wyrmbone Plate. +4 crafts a year."),
		T("Gate Academy", 50000, 600, 0, { lab = 3, craftSlots = 2, xp = 0.05 }, "Every recipe. +8 crafts a year. +5% Hunter XP."),
	}),
	asset("private_gate", "building", "Private Gate License", "The Association signs one stable Gate over to you. It opens again every time you clear it.", {
		T("C-rank Gate License", 8000, 150, 0, { gate = 3 }, "A Gate of your own, up to C-rank: farm it in the city, and it sends spoils home every year."),
		T("A-rank Gate License", 40000, 600, 0, { gate = 5 }, "A Gate of your own, up to A-rank."),
		T("S-rank Gate License", 200000, 2500, 0, { gate = 6 }, "A Gate of your own, up to S-rank."),
	}, { needsLicence = true }),
	asset("island", "building", "Island Base", "An island with a harbor, a hall and a wall. Yours.", {
		T("Island Base", 150000, 1500, 0, { bag = 60, xp = 0.10, safety = 0.2, train = 1 }, "+60 bag space, +10% Hunter XP, far fewer bad years, +1 stat point a year."),
		T("Island Fortress", 400000, 4000, 0, { bag = 150, xp = 0.20, safety = 0.3, train = 2, tax = 0.02 }, "+150 bag space, +20% XP, fewer bad years still, +2 a year, and 2% off the Association's levy."),
	}),

	-- (the first thing a young Hunter can own: the shop on the street they start in. No age of 18 for it)
	asset("corner_shop", "business", "Corner Shop", "Noodles, batteries and a light on all night, in the street where you started.", {
		T("Corner Shop", 15, 0, 2, {}, "About 2 million won a year."),
		T("24-Hour Store", 60, 0, 9, {}, "About 9 million won a year. Hot food, and a place to eat it."),
		T("Night Market", 160, 0, 25, {}, "About 25 million won a year. A whole market under one roof."),
	}, { age = 12 }),
	asset("cafe", "business", "Hunter Café", "Coffee by the Association's gate. Always a queue.", {
		T("Hunter Café", 200, 0, 22, {}, "About 22 million won a year."),
		T("Café Chain", 1100, 0, 130, {}, "About 130 million won a year."),
	}),
	asset("gear_shop", "business", "Gear Shop", "Potions, straps, whetstones. Every Hunter needs them.", {
		T("Gear Shop", 1000, 0, 100, { forge = 0.02 }, "About 100 million won a year. Forging costs 2% less."),
		T("Gear Outlet Chain", 5500, 0, 580, { forge = 0.04 }, "About 580 million won a year. Forging costs 4% less."),
	}),
	asset("crystal_firm", "business", "Crystal Trading Firm", "Buys crystals from collection teams and sells them on.", {
		T("Crystal Trading Firm", 6000, 0, 560, { exchange = 0.05 }, "About 560 million won a year. The crystal exchange pays you 5% more."),
		T("Crystal Exchange House", 32000, 0, 3100, { exchange = 0.10 }, "About 3.1 billion won a year. The exchange pays you 10% more."),
	}),
	asset("academy", "business", "Hunter Academy", "A school for the newly awakened, with your name over the door.", {
		T("Hunter Academy", 25000, 0, 2200, { fame = 6 }, "About 2.2 billion won a year. +6 reputation a year."),
		T("Academy Network", 110000, 0, 10000, { fame = 15 }, "About 10 billion won a year. +15 reputation a year."),
	}),
	asset("holdings", "business", "Holdings Group", "It owns a piece of everything. Every business you have earns more.", {
		T("Holdings Group", 90000, 0, 6500, { business = 0.15 }, "About 6.5 billion won a year. Every business earns 15% more."),
		T("Conglomerate", 350000, 0, 27000, { business = 0.30 }, "About 27 billion won a year. Every business earns 30% more."),
	}),

	asset("aircraft", "transport", "Aircraft", "Skip the queues at every travel desk.", {
		T("Helicopter", 2500, 60, 0, { fareHome = 1 }, "Free travel to any city in your country."),
		T("Private Jet", 30000, 400, 0, { fareHome = 1, fareAll = 1 }, "Free travel to any city in the world."),
	}),

	asset("guards", "people", "Bodyguard Team", "Licensed Hunters on your payroll. They come when you call.", {
		T("Bodyguard", 1500, 150, 0, { guards = { 1, 3 }, safety = 0.1 }, "One C-rank Hunter answers your call in the city. Fewer bad years."),
		T("Bodyguard Team", 8000, 700, 0, { guards = { 2, 5 }, safety = 0.2 }, "Two A-rank Hunters answer your call. Fewer bad years."),
		T("Elite Guard", 40000, 3000, 0, { guards = { 3, 6 }, safety = 0.3 }, "Three S-rank Hunters answer your call. Far fewer bad years."),
	}, { inherit = false }),
}
A.BY_ID = {}
for i, a in A.LIST do
	a.order = i
	A.BY_ID[a.id] = a
end

-- THE GRAND AUCTION: relics sold nowhere else. One lot a year (the same lot for everyone that
-- year), at its hammer price. No bidding against the house, no chance: pay it and it's yours.
A.RELICS = {
	{ id = "first_gate_crown", name = "Crown of the First Gate", price = 60000, fx = { xp = 0.15 }, gives = "+15% Hunter XP, always." },
	{ id = "kingmaker_seal", name = "The Kingmaker's Seal", price = 45000, fx = { tax = 0.05 }, gives = "The Association's levy is 5% lower." },
	{ id = "deep_heart", name = "Heart of the Deep", price = 30000, fx = { pickup = 2 }, gives = "+2 Forge crystals from every mana crystal you pick up." },
	{ id = "last_lantern", name = "The Last Lantern", price = 120000, fx = { revive = 8 }, gives = "Once every 8 years, a blow that would finish you doesn't." },
	{ id = "skyglass_compass", name = "Skyglass Compass", price = 80000, fx = { gateBoost = 1, crystals = { { 5, 3 } } }, gives = "Your private Gate reads one rank higher. 3 A-grade mana crystals a year." },
	{ id = "founders_ledger", name = "The Founders' Ledger", price = 200000, fx = { business = 0.25 }, gives = "Every business earns 25% more." },
	{ id = "smith_king_hammer", name = "Hammer of the Smith-King", price = 150000, fx = { forge = 0.15, craftSlots = 2 }, gives = "Forging and crafting cost 15% less. +8 crafts a year." },
	{ id = "sovereign_banner", name = "The Sovereign Banner", price = 500000, fx = { xp = 0.25, safety = 0.2, fame = 30 }, gives = "+25% Hunter XP, fewer bad years, +30 reputation a year." },
}
A.RELIC_BY_ID = {}
for _, r in A.RELICS do
	A.RELIC_BY_ID[r.id] = r
end
function A.lotOf(year: number?): any
	return A.RELICS[(math.floor(year or 0) % #A.RELICS) + 1]
end

-- THE GRAND AUCTION'S EQUIPMENT LOT: one piece of equipment a year beside the relic, sold nowhere
-- else (Hunter/WearablesMore from = "auction"), and the two best named weapons at three stars.
A.GEAR_LOTS = {
	{ gear = "wr_warlord_crimson_cape", price = 30000 },
	{ gear = "w_ashen_oath_katana_3", price = 90000 },
	{ gear = "wr_skybridge_boots", price = 30000 },
	{ gear = "wr_sovereign_seal_ring", price = 40000 },
	{ gear = "w_hollow_star_orb_3", price = 90000 },
	{ gear = "w_long_horizon_bow_3", price = 90000 },
	-- (the RaidKit arms: Gates drop them, the auction brings one a year at three stars)
	{ gear = "w_kiln_3", price = 90000 },
	{ gear = "w_orbit_staff_3", price = 90000 },
	{ gear = "w_iron_vow_3", price = 90000 },
	{ gear = "w_dawnbloom_3", price = 90000 },
	{ gear = "w_rift_fangs_3", price = 90000 },
	{ gear = "w_redline_bow_3", price = 90000 },
	-- (and what the Gates' own clothes send to the great sale: Hunter/WearablesGate from = "auction")
	{ gear = "wr_small_sky_belt", price = 60000 },
}
function A.gearLotOf(year: number?): any
	return A.GEAR_LOTS[(math.floor(year or 0) % #A.GEAR_LOTS) + 1]
end
function A.buyGearLot(sim: any, life: any, year: number?): (string?, string?)
	local lot = A.gearLotOf(year or life.year)
	local def = sim.pack.gear and sim.pack.gear[lot.gear]
	if not def or not life.alive then
		return nil, "That one isn't for sale this year."
	end
	if (life.age or 0) < 18 then
		return nil, "You have to be 18 to buy here."
	end
	if (life.gear and life.gear[def.slot] == lot.gear) or table.find(life.stash or {}, lot.gear) or table.find(life.wardrobe or {}, lot.gear) then
		return nil, "You already own it."
	end
	if (life.money or 0) < lot.price then
		return nil, string.format("The hammer price is %s (you have %s).", cash(lot.price), cash(math.floor(life.money or 0)))
	end
	if not sim:giveGear(life, lot.gear, {}) then
		return nil, "No room for it. Make space in your bag first."
	end
	life.money -= lot.price
	return string.format("SOLD. The %s is yours for %s.", def.name, cash(lot.price)), nil
end

-- ── what a life owns ────────────────────────────────────────────────────────
-- the corner shop was a flag that paid 2 million a year. It is a place like any other now: whoever had
-- it has it still, at its first tier, paid the same. Done the first time the save is read, once
function A.adopt(life: any)
	local f = type(life) == "table" and life.flags
	if type(f) ~= "table" or not f.ownsCornerShop then
		return
	end
	f.ownsCornerShop = nil
	f.corner_shop_came = true -- (said once: Property.migrate)
	local owned = A.state(life).owned
	if type(owned.corner_shop) ~= "table" then
		owned.corner_shop = { tier = 1 }
	end
end
function A.state(life: any): any
	if life.flags and life.flags.ownsCornerShop then
		A.adopt(life)
	end
	local e = life.estate
	if type(e) ~= "table" then
		e = {}
		life.estate = e
	end
	if type(e.owned) ~= "table" then
		e.owned = {}
	end
	if type(e.relics) ~= "table" then
		e.relics = {}
	end
	return e
end
function A.tierOf(life: any, id: string): number
	A.adopt(life)
	local o = type(life.estate) == "table" and type(life.estate.owned) == "table" and life.estate.owned[id]
	return (type(o) == "table" and math.floor(tonumber(o.tier) or 0)) or 0
end
function A.isShut(life: any, id: string): boolean
	local o = type(life.estate) == "table" and type(life.estate.owned) == "table" and life.estate.owned[id]
	return type(o) == "table" and o.shut == true
end

local ADD = { "xp", "train", "forge", "craftSlots", "heal", "bag", "fame", "safety", "guildCap", "war", "tax", "business", "pickup", "exchange", "gateBoost" }
local MAX = { "forgeAnywhere", "refineRatio", "lab", "fareHome", "fareAll", "gate", "practice", "gateRights" }
-- the effects of everything this life owns that is open
function A.fx(life: any): any
	local out: any = { crystals = {} }
	for _, k in ADD do
		out[k] = 0
	end
	for _, k in MAX do
		out[k] = 0
	end
	if type(life) ~= "table" then
		return out
	end
	-- (the gym, the yard or the hall of the home you live in)
	local home = type(life.home) == "table" and (HomeDefs :: any)[life.home.id]
	if type(home) == "table" then
		out.train += home.train or 0
	end
	if type(life.estate) ~= "table" then
		return out
	end
	local function add(fx: any)
		for _, k in ADD do
			out[k] += fx[k] or 0
		end
		for _, k in MAX do
			out[k] = math.max(out[k], fx[k] or 0)
		end
		for _, c in fx.crystals or {} do
			table.insert(out.crystals, c)
		end
		if fx.revive then
			out.revive = math.min(out.revive or math.huge, fx.revive)
		end
		if fx.guards and (not out.guards or fx.guards[2] > out.guards[2]) then
			out.guards = fx.guards
		end
	end
	local guild = life.gd and life.gd.guild
	for id, o in life.estate.owned or {} do
		local a = A.BY_ID[id]
		local t = a and type(o) == "table" and a.tiers[math.floor(tonumber(o.tier) or 0)]
		if t and not o.shut and not (a.needsGuild and not guild) then
			add(t.fx)
		end
	end
	for id in life.estate.relics or {} do
		local r = A.RELIC_BY_ID[id]
		if r then
			add(r.fx)
		end
	end
	out.forge = math.min(0.5, out.forge)
	out.heal = math.min(1, out.heal)
	out.safety = math.min(0.5, out.safety)
	if out.gate > 0 then
		out.gate = math.min(6, out.gate + out.gateBoost)
	end
	return out
end
-- (what other modules read without asking for the whole table: the bag's room)
function A.sync(life: any)
	local e = A.state(life)
	e.bag = A.fx(life).bag
end

local function reqWhy(sim: any?, life: any, a: any): string?
	if a.needsGuild and not (life.gd and life.gd.guild) then
		return "Join or found a guild first."
	end
	if a.needsLicence and not (life.flags and life.flags.licensed) then
		return "Needs a Hunter license."
	end
	return nil
end

function A.buy(life: any, id: any, sim: any?): (string?, string?)
	local a = A.BY_ID[tostring(id)]
	if not a or type(life) ~= "table" or not life.alive then
		return nil, "That isn't for sale."
	end
	local e = A.state(life)
	local now = A.tierOf(life, a.id)
	local t = a.tiers[now + 1]
	if not t then
		return nil, "That is as good as it gets."
	end
	local why = reqWhy(sim, life, a)
	if why then
		return nil, why
	end
	if (life.age or 0) < (a.age or 18) then
		return nil, string.format("You have to be %d to sign for it.", a.age or 18)
	end
	if (life.money or 0) < t.price then
		return nil, string.format("It costs %s (you have %s).", cash(t.price), cash(math.floor(life.money or 0)))
	end
	life.money -= t.price
	local rec = e.owned[a.id]
	rec = if type(rec) == "table" then rec else {}
	rec.tier = now + 1
	rec.shut = nil
	rec.works = os.time() + (if A.places then A.places.WORKS_SECONDS else 0)
	e.owned[a.id] = rec
	e.spent = (tonumber(e.spent) or 0) + t.price
	life.flags.owns_asset = true
	if t.price >= 100000 then
		life.flags.owns_wonder = true
	end
	A.sync(life)
	-- (an upgrade keeps the place's people, plan and good name; the scaffolding stands a while)
	return string.format("%s %s for %s. %s", if now == 0 then "You bought the" else "Upgraded to the", t.name, cash(t.price), t.gives), nil
end
A.upgrade = A.buy

-- what was paid for an asset up to its tier
function A.paid(a: any, tier: number): number
	local n = 0
	for i = 1, tier do
		n += a.tiers[i].price
	end
	return n
end
function A.sell(life: any, id: any): (string?, string?)
	local a = A.BY_ID[tostring(id)]
	local tier = a and A.tierOf(life, a.id) or 0
	if not a or tier <= 0 then
		return nil, "You don't own that."
	end
	local back = math.floor(A.paid(a, tier) * A.SELL_BACK)
	A.state(life).owned[a.id] = nil
	life.money = (life.money or 0) + back
	A.sync(life)
	return string.format("You sold the %s for %s (half of what it cost).", a.tiers[tier].name, cash(back)), nil
end
function A.buyRelic(life: any, id: any, year: number?): (string?, string?)
	local r = A.RELIC_BY_ID[tostring(id)]
	if not r or type(life) ~= "table" or not life.alive then
		return nil, "That isn't in the auction."
	end
	local e = A.state(life)
	if e.relics[r.id] then
		return nil, "You already own it."
	end
	if A.lotOf(year or life.year).id ~= r.id then
		return nil, "That one isn't for sale this year. The grand auction sells one relic a year."
	end
	if (life.age or 0) < 18 then
		return nil, "You have to be 18 to buy here."
	end
	if (life.money or 0) < r.price then
		return nil, string.format("The hammer price is %s (you have %s).", cash(r.price), cash(math.floor(life.money or 0)))
	end
	life.money -= r.price
	e.relics[r.id] = true
	e.spent = (tonumber(e.spent) or 0) + r.price
	life.flags.owns_relic = true
	A.sync(life)
	return string.format("SOLD. %s is yours for %s. %s", r.name, cash(r.price), r.gives), nil
end

-- ── a year passes ───────────────────────────────────────────────────────────
-- upkeep first (an asset that can't be paid for is shut this year), then income, crystals,
-- training. One line in the life's log says the lot.
function A.year(sim: any, life: any, report: any): any?
	A.adopt(life)
	local e = type(life.estate) == "table" and life.estate
	-- (a rented room counts too, once you do it up or decide something for it)
	local lived = life.home or (e and ((tonumber(e.finish) or 0) > 0 or (type(e.home) == "table" and e.home.plan)))
	if not lived and (not e or (next(e.owned or {}) == nil and next(e.relics or {}) == nil)) then
		return nil
	end
	local Places = A.places -- (Property.luau: the year's plan, callers, a good name, trouble)
	e = A.state(life)
	local ids = {}
	for id in e.owned do
		table.insert(ids, id)
	end
	table.sort(ids, function(x, y)
		return ((A.BY_ID[x] and A.BY_ID[x].order) or 99) < ((A.BY_ID[y] and A.BY_ID[y].order) or 99)
	end)
	local upkeep, shut = 0, {}
	for _, id in ids do
		local a, o = A.BY_ID[id], e.owned[id]
		local t = a and a.tiers[o.tier]
		if t then
			if (life.money or 0) >= t.upkeep then
				life.money -= t.upkeep
				upkeep += t.upkeep
				o.shut = nil
			else
				o.shut = true
				table.insert(shut, t.name)
			end
		else
			e.owned[id] = nil
		end
	end
	local fx = A.fx(life)
	local income = 0
	local guild = life.gd and life.gd.guild
	for _, id in ids do
		local a, o = A.BY_ID[id], e.owned[id]
		local t = a and o and a.tiers[o.tier]
		if t and not o.shut and t.income > 0 and not (a.needsGuild and not guild) then
			income += t.income * (if a.group == "business" then 1 + fx.business else 1) * (if Places and Places.PLACES[id] then Places.incomeShare(life, id, o) else 1)
		end
		if t and Places and Places.PLACES[id] and not o.shut then
			local extra = Places.planPay(life, id, o)
			if extra >= 0 then
				income += extra
			else
				local paid = math.min(-extra, math.max(0, life.money or 0))
				life.money -= paid
				upkeep += paid
			end
		end
	end
	income = math.floor(income + 0.5)
	life.money = (life.money or 0) + income
	local got = {}
	for _, c in fx.crystals do
		Crafting.gain(life, nil, c[1], c[2])
		table.insert(got, string.format("%d %s", c[2], Crafting.LETTERS[c[1]]))
	end
	-- (a private Gate sends its spoils home: Forge crystals and a core of its rank)
	if fx.gate > 0 then
		Forge.gain(life, Forge.GAIN.clear[fx.gate], fx.gate, 1)
		Crafting.gain(life, nil, fx.gate, 4)
		table.insert(got, string.format("your Gate's spoils (%d Forge crystals, a %s-rank core, 4 %s crystals)", Forge.GAIN.clear[fx.gate], Crafting.LETTERS[fx.gate], Crafting.LETTERS[fx.gate]))
	end
	local trained = 0
	if fx.train > 0 and sim and (life.age or 0) >= 12 then
		local best, bestV = nil, -1
		-- (the hall drills what you told it to, while there is room to grow)
		local want = Places and Places.drill(life)
		if want and life.stats[want] and life.stats[want] < sim:statCap(life, want) then
			best = want
		end
		for _, key in if best then {} else { "strength", "agility", "intelligence", "willpower", "charisma" } do
			local v = life.stats[key]
			if v and v > bestV and v < sim:statCap(life, key) then
				best, bestV = key, v
			end
		end
		if best then
			local cap = sim:statCap(life, best)
			trained = math.min(fx.train, cap - life.stats[best])
			life.stats[best] += trained
		end
	end
	if fx.heal > 0 and sim then
		life.stats[sim.vital] = math.max(life.stats[sim.vital], math.floor(sim:maxHealthOf(life) * (0.5 + fx.heal * 0.5)))
	end
	if fx.fame > 0 and life.flags.licensed then
		local w = life.work
		if type(w) == "table" then
			w.rep = (tonumber(w.rep) or 0) + fx.fame
		else
			life.work = { rep = fx.fame, grade = 0, done = 0, kinds = {} }
		end
	end
	A.sync(life)
	local placed = Places and Places.year(sim, life, report)
	e.lastYear = { age = life.age, income = income, upkeep = upkeep, net = income - upkeep }
	local bits = {}
	if income > 0 then
		table.insert(bits, "earned " .. cash(income))
	end
	if upkeep > 0 then
		table.insert(bits, "cost " .. cash(upkeep) .. " to run")
	end
	if #got > 0 then
		table.insert(bits, "sent you " .. table.concat(got, ", ") .. " mana crystals")
	end
	if trained > 0 then
		table.insert(bits, "and a year of training at your own place paid off (+" .. trained .. ")")
	end
	local text = if #bits > 0 then "Your assets " .. table.concat(bits, ", ") .. "." else nil
	if #shut > 0 then
		text = (text and (text .. " ") or "") .. "SHUT this year (upkeep not paid): " .. table.concat(shut, ", ") .. "."
	end
	-- (a trouble is said in the year's one line; it waits in MY PLACES, never as a card)
	if placed and #placed.notes > 0 then
		text = (text and (text .. " ") or "") .. "At your places: " .. table.concat(placed.notes, "; ") .. "."
	end
	if text and sim and report then
		sim:push(life, report, { kind = "log", text = text, deltas = if income - upkeep ~= 0 then { money = income - upkeep } else nil, tone = if #shut > 0 then "bad" else nil })
	end
	return e.lastYear
end

-- ── the next life ───────────────────────────────────────────────────────────
function A.inherit(parent: any, heir: any): { string }
	A.adopt(parent)
	local got = {}
	local pe = type(parent.estate) == "table" and parent.estate
	if not pe then
		return got
	end
	local he = A.state(heir)
	for id, o in pe.owned or {} do
		local a = A.BY_ID[id]
		if a and a.inherit and type(o) == "table" and a.tiers[o.tier] then
			he.owned[id] = { tier = o.tier, good = o.good }
			table.insert(got, a.tiers[o.tier].name)
		end
	end
	-- (what hangs on the walls stays there: trophies, furniture)
	he.trophies, he.bought, he.decor = pe.trophies, pe.bought, pe.decor
	for id in pe.relics or {} do
		if A.RELIC_BY_ID[id] then
			he.relics[id] = true
			table.insert(got, A.RELIC_BY_ID[id].name)
		end
	end
	table.sort(got)
	if #got > 0 then
		heir.flags.owns_asset = true
		heir.flags.inherited_estate = true
	end
	A.sync(heir)
	return got
end
-- what the death screen can say is handed on
function A.legacyLines(life: any): { string }
	local out = {}
	local e = type(life.estate) == "table" and life.estate
	for id, o in (e and e.owned) or {} do
		local a = A.BY_ID[id]
		if a and a.inherit and type(o) == "table" and a.tiers[o.tier] then
			table.insert(out, a.tiers[o.tier].name)
		end
	end
	for id in (e and e.relics) or {} do
		if A.RELIC_BY_ID[id] then
			table.insert(out, A.RELIC_BY_ID[id].name)
		end
	end
	table.sort(out)
	return out
end

-- revive insurance / a ward / an unread escape scroll: a blow that would end the life doesn't.
-- Returns what saved it, or nil. (The engine calls this where a wound would kill: Effects.)
function A.revive(life: any): string?
	local e = type(life.estate) == "table" and life.estate
	if e and (tonumber(e.wards) or 0) >= 1 then
		e.wards = nil
		return "The ward on you broke instead of you. You woke up outside, alive."
	end
	local scrolls = life.scrolls
	if type(scrolls) == "table" and (tonumber(scrolls.sc_escape) or 0) >= 1 then
		scrolls.sc_escape = if scrolls.sc_escape > 1 then scrolls.sc_escape - 1 else nil
		return "Your Escape Scroll tore itself open and pulled you out. That one is used up."
	end
	if not e then
		return nil
	end
	local fx = A.fx(life)
	if fx.revive and (life.age or 0) - (tonumber(e.revivedAge) or -100) >= fx.revive then
		e.revivedAge = life.age
		return string.format("Your revive insurance paid out: the healers reached you in time. It covers you again in %d years.", fx.revive)
	end
	return nil
end

-- ── the ASSETS screen ───────────────────────────────────────────────────────
function A.view(sim: any, life: any): any
	local e = A.state(life)
	local fx = A.fx(life)
	local v: any = { money = math.floor(life.money or 0), groups = {}, owned = 0, upkeep = 0, income = 0, last = e.lastYear, effects = {}, age = life.age }
	local best: any = nil
	for _, g in A.GROUPS do
		local rows = {}
		for _, a in A.LIST do
			if a.group == g then
				local tier = A.tierOf(life, a.id)
				local cur, nxt = a.tiers[tier], a.tiers[tier + 1]
				local why = reqWhy(sim, life, a)
				if not why and (life.age or 0) < (a.age or 18) then
					why = string.format("You have to be %d to sign for it.", a.age or 18)
				end
				if not why and nxt and (life.money or 0) < nxt.price then
					why = string.format("Needs %s more.", cash(nxt.price - math.floor(life.money or 0)))
				end
				local row = {
					id = a.id, name = a.name, line = a.line, tier = tier, tiers = #a.tiers, shut = A.isShut(life, a.id) or nil,
					now = cur and { name = cur.name, gives = cur.gives, upkeep = cur.upkeep, income = cur.income } or nil,
					next = nxt and { name = nxt.name, gives = nxt.gives, price = nxt.price, upkeep = nxt.upkeep, income = nxt.income, ok = why == nil or nil, why = why } or nil,
					steps = stepsOf(a),
					sellFor = if tier > 0 then math.floor(A.paid(a, tier) * A.SELL_BACK) else nil,
					inherit = a.inherit or nil, idle = (tier > 0 and a.needsGuild and not (life.gd and life.gd.guild)) and "Works only while you are in a guild." or nil,
				}
				if cur then
					v.owned += 1
					v.upkeep += cur.upkeep
					v.income += math.floor(cur.income * (if a.group == "business" then 1 + fx.business else 1) + 0.5)
				end
				-- (what to buy next: the cheapest next step you can't yet afford, or can)
				if nxt and not reqWhy(sim, life, a) and (not best or nxt.price < best.price) then
					best = { id = a.id, name = nxt.name, price = nxt.price, gives = nxt.gives, ok = (life.money or 0) >= nxt.price or nil }
				end
				table.insert(rows, row)
			end
		end
		table.insert(v.groups, { id = g, name = A.GROUP_NAMES[g], rows = rows })
	end
	v.next = best
	local lot = A.lotOf(life.year)
	v.auction = { id = lot.id, name = lot.name, price = lot.price, gives = lot.gives, owned = e.relics[lot.id] or nil, ok = (not e.relics[lot.id] and (life.money or 0) >= lot.price and (life.age or 0) >= 18) or nil }
	do
		local g = A.gearLotOf(life.year)
		local def = sim and sim.pack.gear and sim.pack.gear[g.gear]
		if def then
			local has = (life.gear and life.gear[def.slot] == g.gear) or table.find(life.stash or {}, g.gear) ~= nil or table.find(life.wardrobe or {}, g.gear) ~= nil
			v.auction.gear = { id = g.gear, name = def.name, price = g.price, gives = def.effect or def.desc or "", owned = has or nil, ok = (not has and (life.money or 0) >= g.price and (life.age or 0) >= 18) or nil }
		end
	end
	v.relics = {}
	for _, r in A.RELICS do
		if e.relics[r.id] then
			table.insert(v.relics, { id = r.id, name = r.name, gives = r.gives })
			v.owned += 1
		end
	end
	-- the effects, in words
	local function pct(x: number): string
		return tostring(math.floor(x * 100 + 0.5)) .. "%"
	end
	local E = v.effects
	if fx.xp > 0 then table.insert(E, "+" .. pct(fx.xp) .. " Hunter XP") end
	if fx.train > 0 then table.insert(E, "+" .. fx.train .. " stat points a year") end
	if fx.forge > 0 then table.insert(E, pct(fx.forge) .. " off forging and crafting") end
	if fx.forgeAnywhere > 0 then table.insert(E, "the Forge from anywhere") end
	if fx.craftSlots > 0 then table.insert(E, "+" .. fx.craftSlots * Crafting.SLOT_CRAFTS .. " crafts a year") end
	if #fx.crystals > 0 then table.insert(E, "mana crystals every year") end
	if fx.heal > 0 then table.insert(E, if fx.heal >= 1 then "free heals" else "half-price heals") end
	if fx.revive then table.insert(E, "revive insurance (every " .. fx.revive .. " years)") end
	if fx.bag > 0 then table.insert(E, "+" .. fx.bag .. " bag space") end
	if fx.fareAll > 0 then table.insert(E, "free travel everywhere") elseif fx.fareHome > 0 then table.insert(E, "free travel in your country") end
	if fx.lab > 0 then table.insert(E, "research lab tier " .. fx.lab) end
	if fx.gate > 0 then table.insert(E, "a private Gate (up to " .. Crafting.LETTERS[fx.gate] .. "-rank)") end
	if fx.guards then table.insert(E, fx.guards[1] .. " bodyguard" .. (if fx.guards[1] > 1 then "s" else "") .. " (" .. Crafting.LETTERS[fx.guards[2]] .. "-rank)") end
	if fx.fame > 0 then table.insert(E, "+" .. fx.fame .. " reputation a year") end
	if fx.tax > 0 then table.insert(E, pct(fx.tax) .. " off the Association's levy") end
	if fx.business > 0 then table.insert(E, "+" .. pct(fx.business) .. " business income") end
	if fx.safety > 0 then table.insert(E, "fewer bad years") end
	return v
end

return A
