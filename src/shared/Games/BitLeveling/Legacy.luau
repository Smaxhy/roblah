--[[
	THE LEGACY (BitLeveling, ORIGINAL GAME CONTENT): what carries over from one life to the
	next, kept in the player's profile as data.legacy. The server calls three things
	(server/init.luau, one line each; server/HunterJourney.luau for the menus):

		Legacy.birthplace(data, district)        before a life is born: the chosen birthplace,
		                                         if the house's renown allows it
		Legacy.onLifeStart(sim, life, data, report)
		                                         at birth: the chosen perks, the heirloom (it
		                                         waits for the licence), the house banner
		Legacy.onLifeEnd(sim, life, data)        at death: the Journal's ready quests claimed,
		                                         the house's renown, heirlooms into its vault,
		                                         perks unlocked, the collection book, the
		                                         Hunter Records; returns lines for the death screen

	HOUSES. Renown is kept per house (the life's surname: Houses.luau). A life earns its house
	renown from its Journal (quests with houseRep), from how far it got (its rank, its quests,
	its years) and from the Hunter Records and the collection book. The house's TIER opens the
	next life's starting options (TIERS): a perk slot, a birthplace, an heirloom from the vault,
	more perk slots, the banner. Keeping one surname builds one house; rolling another starts a
	new line (and a different route: every house's perk and stories are its own).

	HEIRLOOMS. Every legendary arm a life holds when it ends goes into its house's vault (the
	best rarity of each). A Renowned house's next life can take one: it arrives on licence day.

	PERKS. Quests, records and the collection unlock starting perks (JourneyQuests.PERKS) for
	every later life; a player chooses which to take (as many as the house's tier allows).

	HUNTER RECORDS (RECORDS): achievements across all lives, each paying renown and sometimes
	a perk.

	data.legacy = { v, lives, quests, houses = { [surname] = { renown, lives, best, vault } },
		perks = { [id] = true }, pick = { perks, heirloom, birthplace }, book (Collection.luau),
		claimed, records = { [id] = lifeNumber }, wardrobe = { [wearable id] = true }, titles }
]]

local D = require(script.Parent:WaitForChild("JourneyQuests"))
local Journey = require(script.Parent:WaitForChild("Journey"))
local Collection = require(script.Parent:WaitForChild("Collection"))
local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Effects = require(Engine:WaitForChild("Effects"))
local HW = require(Engine:WaitForChild("HunterWorld"))
local hunterFolder = Root:FindFirstChild("Hunter")
local Weapons = if hunterFolder and hunterFolder:FindFirstChild("Weapons") then require(hunterFolder:FindFirstChild("Weapons") :: any) else nil
local Forge = if hunterFolder and hunterFolder:FindFirstChild("Forge") then require(hunterFolder:FindFirstChild("Forge") :: any) else nil

local Legacy = {}
Legacy.Collection = Collection
Legacy.VAULT_MAX = 20

-- ── house renown tiers, and what each opens for the next life ───────────────────────────
Legacy.TIERS = {
	{ id = "unknown", name = "Unknown", at = 0, perks = 0, unlock = "Nothing yet. Live, and the house will be remembered." },
	{ id = "noted", name = "Noted", at = 30, perks = 1, unlock = "Each new life of the house takes one starting perk." },
	{ id = "respected", name = "Respected", at = 90, perks = 1, birthplace = true, unlock = "Choose where the house's next life is born." },
	{ id = "renowned", name = "Renowned", at = 200, perks = 1, birthplace = true, heirloom = true, unlock = "An heirloom from the house's vault, handed down on licence day." },
	{ id = "storied", name = "Storied", at = 400, perks = 2, birthplace = true, heirloom = true, unlock = "A second starting perk." },
	{ id = "legendary", name = "Legendary", at = 800, perks = 3, birthplace = true, heirloom = true, banner = true, unlock = "A third starting perk, and the house banner from birth." },
}

-- ── Hunter Records: achievements across lives ───────────────────────────────────────────
-- test(lg, life, ctx) at a life's end; ctx is Journey.measure of the life as it ended
Legacy.RECORDS = {
	{ id = "first_life", name = "The First Page", desc = "Finish a life.", renown = 5, test = function(lg)
		return lg.lives >= 1
	end },
	{ id = "lives_5", name = "Five Lives", desc = "Finish five lives.", renown = 15, perk = "perk_lucky_star", test = function(lg)
		return lg.lives >= 5
	end },
	{ id = "lives_15", name = "Fifteen Lives", desc = "Finish fifteen lives.", renown = 40, test = function(lg)
		return lg.lives >= 15
	end },
	{ id = "lives_40", name = "Forty Lives", desc = "Finish forty lives.", renown = 80, test = function(lg)
		return lg.lives >= 40
	end },
	{ id = "licensed", name = "Licensed", desc = "A life held a Hunter's licence.", renown = 5, test = function(_, _, c)
		return c.licensed > 0
	end },
	{ id = "rank_c", name = "C-Rank", desc = "A life was measured C-rank or above.", renown = 10, test = function(_, _, c)
		return c.peakRank >= 3
	end },
	{ id = "rank_b", name = "B-Rank", desc = "A life was measured B-rank or above.", renown = 15, perk = "perk_hunter_blood", test = function(_, _, c)
		return c.peakRank >= 4
	end },
	{ id = "rank_a", name = "A-Rank", desc = "A life was measured A-rank or above.", renown = 25, test = function(_, _, c)
		return c.peakRank >= 5
	end },
	{ id = "rank_s", name = "S-Rank", desc = "A life was measured S-rank. Korea has very few.", renown = 50, test = function(_, _, c)
		return c.peakRank >= 6
	end },
	{ id = "twice", name = "Measured Twice", desc = "A life was re-measured: the rarest thing in the Hunter world.", renown = 40, test = function(_, _, c)
		return c.reawakened > 0
	end },
	{ id = "quiet_life", name = "A Quiet Life", desc = "A life that never took a Hunter's licence, lived to 70.", renown = 15, perk = "perk_quiet_mind", test = function(_, life, c)
		-- (since Rank Day everyone has a rank: a quiet life is one that never hunted)
		return (c.awakened == 0 or not (life.flags and life.flags.licensed)) and (life.age or 0) >= 70
	end },
	{ id = "leveler", name = "The Leveler", desc = "A life the orb couldn't read: about one in 250.", renown = 100, test = function(_, life)
		return life.flags ~= nil and life.flags.leveler == true
	end },
	{ id = "rank_day_s", name = "The Whole Country Watched", desc = "A life measured S-rank on Rank Day, at twelve.", renown = 60, test = function(_, life)
		local gw = life.gw
		return gw ~= nil and gw.rankDay ~= nil and gw.rankDay.rank == 6
	end },
	{ id = "limit_broken", name = "Past the Limit", desc = "An S-rank life with a stat past the normal cap.", renown = 30, test = function(_, life)
		return life.flags ~= nil and life.flags.limit_broken == true
	end },
	{ id = "ninety", name = "Ninety Winters", desc = "A life reached ninety.", renown = 20, test = function(_, life)
		return (life.age or 0) >= 90
	end },
	{ id = "quests_50", name = "Fifty Quests", desc = "Complete fifty Journal quests, across all lives.", renown = 10, test = function(lg)
		return lg.quests >= 50
	end },
	{ id = "quests_200", name = "Two Hundred Quests", desc = "Complete two hundred Journal quests, across all lives.", renown = 30, perk = "perk_book_learning", test = function(lg)
		return lg.quests >= 200
	end },
	{ id = "quests_600", name = "Six Hundred Quests", desc = "Complete six hundred Journal quests, across all lives.", renown = 80, test = function(lg)
		return lg.quests >= 600
	end },
	{ id = "full_journal", name = "A Full Journal", desc = "Complete sixty quests in one life.", renown = 30, test = function(_, _, c)
		return c.quests >= 60
	end },
	{ id = "crisis", name = "Answered the Call", desc = "A life answered a national crisis.", renown = 20, test = function(_, life)
		for _, cr in D.CRISES do
			if life.flags["jra_" .. cr.id] then
				return true
			end
		end
		return false
	end },
	{ id = "crisis_all", name = "Every Call", desc = "Answer all six national crises, across lives.", renown = 80, test = function(lg)
		local n = 0
		for _ in (lg.book and lg.book.crises) or {} do
			n += 1
		end
		return n >= #D.CRISES
	end },
	{ id = "vice", name = "Second Chair", desc = "A life became a guild's vice master.", renown = 25, test = function(_, _, c)
		return c.grank >= 5
	end },
	{ id = "arms_5", name = "Five Legends", desc = "Hold five different legendary arms, across lives.", renown = 25, test = function(lg)
		local n = 0
		for _ in (lg.book and lg.book.arms) or {} do
			n += 1
		end
		return n >= 5
	end },
	{ id = "relics_10", name = "Relic Keeper", desc = "Hold ten different relics, across lives.", renown = 25, test = function(lg)
		local n = 0
		for _ in (lg.book and lg.book.relics) or {} do
			n += 1
		end
		return n >= 10
	end },
	{ id = "bosses_100", name = "The Hundredth Door", desc = "Beat a hundred bosses in one life.", renown = 30, test = function(_, _, c)
		return c.bosses >= 100
	end },
	{ id = "billion", name = "A Billion Won", desc = "Hold a billion won at once.", renown = 15, perk = "perk_family_savings", test = function(_, _, c)
		return c.peak >= 1000
	end },
	{ id = "houses_3", name = "Three Houses", desc = "Live under three different family names.", renown = 10, test = function(lg)
		local n = 0
		for _ in lg.houses do
			n += 1
		end
		return n >= 3
	end },
	{ id = "storied_house", name = "A Storied House", desc = "Raise one house to Storied.", renown = 0, perk = "perk_house_stories", test = function(lg)
		for _, h in lg.houses do
			if h.renown >= Legacy.TIERS[5].at then
				return true
			end
		end
		return false
	end },
	{ id = "cartographer", name = "Gate Cartographer", desc = "Clear a Gate of all thirteen kinds in one life.", renown = 25, test = function(_, _, c)
		return c.themes >= 13
	end },
	{ id = "half_book", name = "Half the Book", desc = "Fill half the collection book.", renown = 50, test = function(lg, _, _, pack)
		return Collection.view(pack, lg).pct >= 50
	end },
	{ id = "heirloom", name = "Handed Down", desc = "Start a life with an heirloom from your house's vault.", renown = 10, test = function(_, life)
		return life.flags.lg_heirloom == true
	end },
	{ id = "civilian_hero", name = "No Licence Needed", desc = "A life that never took a Hunter's licence saved people at five incidents.", renown = 20, test = function(_, life, c)
		return (c.awakened == 0 or not (life.flags and life.flags.licensed)) and c.saved >= 5
	end },
	{ id = "clean_s", name = "Not a Drop", desc = "Clear an S-rank Gate without a potion.", renown = 40, test = function(_, life)
		return life.jr ~= nil and (life.jr.c.cl[6] or 0) > 0
	end },
}

-- ── the profile's record ────────────────────────────────────────────────────────────────
function Legacy.state(data: any): any
	local lg = data.legacy
	if type(lg) ~= "table" then
		lg = {}
		data.legacy = lg
	end
	lg.v = 1
	lg.lives = tonumber(lg.lives) or 0
	lg.quests = tonumber(lg.quests) or 0
	lg.houses = if type(lg.houses) == "table" then lg.houses else {}
	lg.perks = if type(lg.perks) == "table" then lg.perks else {}
	lg.pick = if type(lg.pick) == "table" then lg.pick else {}
	lg.records = if type(lg.records) == "table" then lg.records else {}
	lg.wardrobe = if type(lg.wardrobe) == "table" then lg.wardrobe else {}
	lg.titles = if type(lg.titles) == "table" then lg.titles else {}
	lg.claimed = if type(lg.claimed) == "table" then lg.claimed else {}
	Collection.book(lg)
	return lg
end

function Legacy.house(lg: any, name: string?): any
	local key = if type(name) == "string" and name ~= "" then name else "?"
	local h = lg.houses[key]
	if type(h) ~= "table" then
		h = { renown = 0, lives = 0, best = 0, vault = {} }
		lg.houses[key] = h
	end
	h.renown = tonumber(h.renown) or 0
	h.vault = if type(h.vault) == "table" then h.vault else {}
	return h
end

function Legacy.tierOf(renown: number): (any, number)
	local pick, at = Legacy.TIERS[1], 1
	for i, t in Legacy.TIERS do
		if renown >= t.at then
			pick, at = t, i
		end
	end
	return pick, at
end

local function surnameOf(data: any): string?
	local s = data.surname
	return if type(s) == "table" and type(s.name) == "string" then s.name else nil
end

-- ── the next life's start ───────────────────────────────────────────────────────────────
-- the birthplace, if this house may choose one and one is chosen
function Legacy.birthplace(data: any, district: string?, districts: any?): string?
	local lg = Legacy.state(data)
	local name = surnameOf(data)
	if not name or type(lg.pick.birthplace) ~= "string" then
		return district
	end
	local tier = Legacy.tierOf(Legacy.house(lg, name).renown)
	if not tier.birthplace then
		return district
	end
	if districts and districts[lg.pick.birthplace] == nil then
		return district
	end
	return lg.pick.birthplace
end

-- the perks the next life may take (the chosen ones, as many as the tier allows, unlocked only)
function Legacy.chosenPerks(lg: any, renown: number): { string }
	local tier = Legacy.tierOf(renown)
	local out = {}
	for _, id in (type(lg.pick.perks) == "table" and lg.pick.perks) or {} do
		if #out >= tier.perks then
			break
		end
		if type(id) == "string" and lg.perks[id] and D.PERKS[id] and not table.find(out, id) then
			table.insert(out, id)
		end
	end
	return out
end

function Legacy.onLifeStart(sim: any, life: any, data: any, report: any): { string }
	local lg = Legacy.state(data)
	local h = Legacy.house(lg, life.last)
	local tier = Legacy.tierOf(h.renown)
	local jr = Journey.state(life)
	local lines = {}
	jr.house = { name = life.last, renown = h.renown, tier = tier.name }
	-- the live city's records as this life begins (the Journal counts what they grow by)
	local prog = data.hlProg
	if type(prog) == "table" and type(prog.stats) == "table" then
		jr.liveBase = table.clone(prog.stats)
	end
	for _, id in Legacy.chosenPerks(lg, h.renown) do
		local p = D.PERKS[id]
		local s = p.start or {}
		local result: any = {}
		for k, n in s.stats or {} do
			result[k] = n
		end
		if s.money then
			result.money = s.money
		end
		if s.codex then
			result.codex = s.codex
		end
		if next(result) ~= nil then
			Effects.apply(sim, life, result, report)
		end
		if s.crystals and Forge then
			Forge.gain(life, s.crystals, nil, nil)
		end
		for _, f in s.flags or {} do
			life.flags[f] = true
		end
		if s.relic then
			Journey.give(sim, life, { relic = s.relic }, report, nil, nil)
		end
		table.insert(lines, p.name)
	end
	-- an heirloom from the vault: it waits for the licence
	if tier.heirloom then
		local i = tonumber(lg.pick.heirloom)
		local item = i and h.vault[math.floor(i)]
		if type(item) == "table" and Weapons and Weapons.byId[item.base] then
			jr.heir = { base = item.base, stars = item.stars or 1 }
			life.flags.lg_heirloom = true
			table.insert(lines, "an heirloom: the " .. Weapons.byId[item.base].name)
		end
	end
	if tier.banner then
		jr.wearables.jr_house_banner = 0
	end
	if #lines > 0 and report then
		sim:push(life, report, { kind = "system", tone = "good", text = string.format("The %s house (%s) gives its newest member: %s.", life.last or "family", tier.name, table.concat(lines, ", ")) })
	end
	return lines
end

-- ── a life's end ────────────────────────────────────────────────────────────────────────
-- the renown a life earns its house (besides its Journal's houseRep)
function Legacy.lifeRenown(ctx: any, life: any): number
	local n = 2
	n += ({ 0, 3, 6, 10, 16, 25, 40 })[math.clamp(ctx.peakRank, 0, 6) + 1]
	n += math.floor(ctx.quests / 3)
	n += math.floor(math.min(life.age or 0, 100) / 15)
	return n
end

function Legacy.onLifeEnd(sim: any, life: any, data: any): { string }
	local lg = Legacy.state(data)
	if life.jr and life.jr.legacyDone then
		return {}
	end
	Journey.finish(sim, life)
	local jr = Journey.state(life)
	jr.legacyDone = true
	local ctx = Journey.measure(sim, life, jr)
	local h = Legacy.house(lg, life.last)
	local lines = {}
	lg.lives += 1
	lg.quests += ctx.quests
	h.lives = (h.lives or 0) + 1
	h.best = math.max(h.best or 0, ctx.peakRank)
	local before = h.renown
	local earned = (jr.c.rep or 0) + Legacy.lifeRenown(ctx, life)
	h.renown += earned
	table.insert(lines, string.format("+%d renown for the %s house", earned, life.last or "family"))
	-- heirlooms: every legendary arm held goes to the vault (the best rarity of each)
	if Weapons then
		local held = {}
		local function look(id: any)
			local base, st = Weapons.parse(id)
			local w = base and Weapons.byId[base]
			if w and w.unique then
				held[base] = math.max(held[base] or 0, st or 1)
			end
		end
		look(life.gear and life.gear.weapon)
		for _, id in life.stash or {} do
			look(id)
		end
		for base, st in held do
			local found = false
			for _, item in h.vault do
				if item.base == base then
					item.stars = math.max(item.stars or 1, st)
					found = true
				end
			end
			if not found and #h.vault < Legacy.VAULT_MAX then
				table.insert(h.vault, { base = base, stars = st, from = life.first })
				table.insert(lines, "into the vault: " .. Weapons.byId[base].name)
			end
		end
	end
	-- perks, wearables, titles: kept for every later life
	for id in jr.perks do
		if not lg.perks[id] then
			lg.perks[id] = true
			table.insert(lines, "perk unlocked: " .. D.PERKS[id].name)
		end
	end
	for id in jr.wearables do
		lg.wardrobe[id] = true
	end
	for name in jr.titles do
		lg.titles[name] = true
	end
	-- the collection book, and what it pays
	Collection.fold(sim.pack, lg, life, data.fates)
	local function payRenown(n: number)
		h.renown += n
	end
	local function unlock(id: string)
		lg.perks[id] = true
	end
	local function wear(id: string)
		lg.wardrobe[id] = true
		lg.book.wearables[id] = true
	end
	local function title(name: string)
		lg.titles[name] = true
	end
	for _, l in Collection.payMilestones(sim.pack, lg, payRenown, unlock, wear, title) do
		table.insert(lines, l)
	end
	-- the Hunter Records
	for _, r in Legacy.RECORDS do
		if not lg.records[r.id] then
			local ok, met = pcall(r.test, lg, life, ctx, sim.pack)
			if ok and met then
				lg.records[r.id] = lg.lives
				h.renown += r.renown or 0
				if r.perk then
					lg.perks[r.perk] = true
				end
				table.insert(lines, "Hunter Record: " .. r.name)
			end
		end
	end
	local t0 = Legacy.tierOf(before)
	local t1 = Legacy.tierOf(h.renown)
	if t1.at > t0.at then
		table.insert(lines, string.format("The %s house is now %s: %s", life.last or "family", t1.name, t1.unlock))
	end
	return lines
end

-- ── what the client shows: the Legacy book ──────────────────────────────────────────────
function Legacy.view(sim: any, data: any, life: any?): any
	local lg = Legacy.state(data)
	-- what the life being played has found so far shows in the book too (sets: no harm)
	if life and life.jr then
		Collection.fold(sim.pack, lg, life, data.fates)
	end
	local name = (life and life.last) or surnameOf(data)
	local h = Legacy.house(lg, name)
	local tier, ti = Legacy.tierOf(h.renown)
	local nextTier = Legacy.TIERS[ti + 1]
	local houses = {}
	for hn, hh in lg.houses do
		local t = Legacy.tierOf(hh.renown)
		table.insert(houses, { name = hn, renown = hh.renown, tier = t.name, lives = hh.lives or 0, best = if (hh.best or 0) > 0 then D.LETTER[hh.best] else nil, vault = #hh.vault })
	end
	table.sort(houses, function(a, b)
		return a.renown > b.renown
	end)
	local perks = {}
	local chosen = Legacy.chosenPerks(lg, h.renown)
	for _, id in D.PERK_ORDER do
		local p = D.PERKS[id]
		table.insert(perks, { id = id, name = p.name, desc = p.desc, unlocked = lg.perks[id] == true, chosen = table.find(chosen, id) ~= nil })
	end
	local vault = {}
	for i, item in h.vault do
		local w = Weapons and Weapons.byId[item.base]
		table.insert(vault, { index = i, base = item.base, stars = item.stars, name = if w then w.name else item.base, from = item.from, chosen = tonumber(lg.pick.heirloom) == i })
	end
	local records = {}
	for _, r in Legacy.RECORDS do
		table.insert(records, { id = r.id, name = r.name, desc = r.desc, have = lg.records[r.id] ~= nil, renown = r.renown, perk = r.perk and D.PERKS[r.perk] and D.PERKS[r.perk].name })
	end
	local tiers = {}
	for _, t in Legacy.TIERS do
		table.insert(tiers, { name = t.name, at = t.at, unlock = t.unlock, reached = h.renown >= t.at })
	end
	-- where a house of standing may choose to be born (the cities of the world)
	local districts = {}
	local dd = sim.pack.districts
	for _, id in (dd and dd.order) or {} do
		local d = dd[id]
		table.insert(districts, { id = id, name = (d and d.name) or id, chosen = lg.pick.birthplace == id })
	end
	return {
		house = { name = name, renown = h.renown, tier = tier.name, next = nextTier and nextTier.name, nextAt = nextTier and nextTier.at, lives = h.lives or 0, perkSlots = tier.perks, birthplace = tier.birthplace == true, heirloom = tier.heirloom == true },
		tiers = tiers,
		houses = houses,
		perks = perks,
		vault = vault,
		birthplace = lg.pick.birthplace,
		districts = districts,
		records = records,
		book = Collection.view(sim.pack, lg),
		lives = lg.lives,
		quests = lg.quests,
	}
end

-- the player's picks for the next life (checked: unlocked perks, a vault index, a district)
function Legacy.choose(sim: any, data: any, payload: any): (boolean, string?)
	local lg = Legacy.state(data)
	if type(payload) ~= "table" then
		return false, "Nothing to choose."
	end
	if payload.perks ~= nil then
		local list = {}
		if type(payload.perks) == "table" then
			for i, id in payload.perks do
				if i <= 3 and type(id) == "string" and lg.perks[id] and not table.find(list, id) then
					table.insert(list, id)
				end
			end
		end
		lg.pick.perks = list
	end
	if payload.heirloom ~= nil then
		local i = tonumber(payload.heirloom)
		lg.pick.heirloom = if i and i >= 1 and i <= Legacy.VAULT_MAX then math.floor(i) else nil
	end
	if payload.birthplace ~= nil then
		local d = payload.birthplace
		lg.pick.birthplace = if type(d) == "string" and sim.pack.districts[d] then d else nil
	end
	return true, nil
end

local _ = HW
return Legacy
