--[[
	THE COLLECTION BOOK (BitLeveling, ORIGINAL GAME CONTENT): what a player has found across ALL
	their lives, kept in the profile (data.legacy.book, Legacy.luau). A full book takes many
	lives: no single life can hold every legendary arm, relic, Gate kind, boss and fate.

	SECTIONS (Collection.sections):
		arms       the legendary arms (Hunter/Weapons: every one-of-a-kind weapon)
		keeps      the weapons one kind of place keeps to itself (Hunter/WeaponsGate `place`)
		families   weapon families held (Hunter/Weapons.FAMILIES: ninety)
		regalia    the sets the four Monarchs of the hourly invasion leave behind (Hunter/Invasion/
		           Regalia): found with its first piece, and it says how many of the five there are.
		           (Their weapons are one of a kind: they stand with the legendary arms)
		wearables  the Journal's wearables (JourneyQuests.WEARABLES; a pending one counts, and
		           says it's pending until the wearables catalog has it)
		relics     the relics (JourneyQuests.RELICS)
		gates      the thirteen kinds of Gate (Guilds.THEMES), and Red, Double, Break and City
		dungeons   the live city's dungeon types, when a catalog of them exists
		           (Hunter/DungeonTypes or Games/BitLeveling/DungeonTypes: a list of { id, name })
		bosses     every boss fought in turns (the pack's bosses)
		fates      how a life ended (the pack's fates; data.fates)
		titles     the Journal's titles
		crises     the six national crises answered
	Each section pays out as it fills, at 25, 50, 75 and 100 percent (MILESTONES): house renown,
	perks for the next life, wearables, and at 100 percent the section's own title.
]]

local D = require(script.Parent:WaitForChild("JourneyQuests"))
local Journey = require(script.Parent:WaitForChild("Journey"))
local Root = script.Parent.Parent.Parent
local hunterFolder = Root:FindFirstChild("Hunter")
local Weapons = if hunterFolder and hunterFolder:FindFirstChild("Weapons") then require(hunterFolder:FindFirstChild("Weapons") :: any) else nil

local invasion = hunterFolder and hunterFolder:FindFirstChild("Invasion")
local Regalia = if invasion and invasion:FindFirstChild("Regalia") then require(invasion:FindFirstChild("Regalia") :: any) else nil
-- piece -> { the set it is of, which of its five (as a bit) }
local PIECE: { [string]: { any } } = {}
for lord, classes in (Regalia and Regalia.PIECES or {}) :: any do
	for class, ids in classes do
		for i, id in ids do
			PIECE[id] = { Regalia.setId(lord, class), 2 ^ (i - 1) }
		end
	end
end

local Collection = {}

local function dungeonTypes(): { any }?
	for _, where in { hunterFolder, script.Parent } do
		local m = where and where:FindFirstChild("DungeonTypes")
		if m then
			local ok, mod = pcall(require, m :: any)
			if ok and type(mod) == "table" then
				local list = if type(mod.list) == "table" then mod.list else mod
				local out = {}
				for _, t in list do
					if type(t) == "table" and type(t.id) == "string" then
						table.insert(out, { id = t.id, name = t.name or t.id })
					end
				end
				if #out > 0 then
					return out
				end
			end
		end
	end
	return nil
end

local GATE_EXTRA = {
	{ id = "red", name = "A Red Gate" },
	{ id = "double", name = "A Gate inside a Gate" },
	{ id = "break", name = "A Dungeon Break held" },
	{ id = "city", name = "A Gate in your own streets" },
}

-- every section's entries: { id, name, sub? }
function Collection.sections(pack: any): { any }
	local out = {}
	local arms = {}
	if Weapons and Weapons.UNIQUES then
		-- (the Journal's, then the six the islands keep: Hunter/WeaponsMore)
		for _, w in Weapons.list do
			if not w.unique then
				continue
			end
			table.insert(arms, { id = w.id, name = w.name, sub = Weapons.GRADES[w.grade] .. " " .. ((Weapons.FAMILIES[w.family] and Weapons.FAMILIES[w.family].name) or w.family) })
		end
	end
	table.insert(out, { id = "arms", name = "Legendary Arms", entries = arms })
	-- what one kind of place keeps: where to look is no secret, what it is comes with the first one found
	local keeps = {}
	for _, w in (if Weapons then Weapons.list else {}) do
		if w.place then
			local fam = Weapons.FAMILIES[w.family]
			table.insert(keeps, { id = w.id, name = w.name, grade = w.grade, sub = string.format("%s · %s", Weapons.GRADES[w.grade], w.where) })
		end
	end
	table.sort(keeps, function(a, b)
		return if a.grade ~= b.grade then a.grade < b.grade else a.name < b.name
	end)
	if #keeps > 0 then
		table.insert(out, { id = "keeps", name = "What Places Keep", entries = keeps })
	end
	local fams = {}
	if Weapons then
		for _, f in Weapons.FAMILY_ORDER or {} do
			local def = Weapons.FAMILIES[f]
			table.insert(fams, { id = f, name = (def and def.name) or f, sub = def and def.class })
		end
	end
	table.insert(out, { id = "families", name = "Weapon Families", entries = fams })
	if Regalia then
		local sets = {}
		for _, f in Regalia.FROM do
			for _, class in Regalia.CLASSES do
				table.insert(sets, {
					id = Regalia.setId(f.id, class), name = Regalia.WEAR[class][1] .. " of " .. f.of, sub = string.format("%s leaves it, for a %s", f.name, class),
					pic = Regalia.PIECES[f.id][class][1], of = 5,
				})
			end
		end
		table.insert(out, { id = "regalia", name = "What the Monarchs Left", entries = sets })
	end
	local wear = {}
	local wids = {}
	for id in D.WEARABLES do
		table.insert(wids, id)
	end
	table.sort(wids)
	for _, id in wids do
		table.insert(wear, { id = id, name = D.WEARABLES[id].name })
	end
	table.insert(out, { id = "wearables", name = "Wearables", entries = wear })
	local relics = {}
	for _, id in D.RELIC_ORDER do
		table.insert(relics, { id = id, name = D.RELICS[id].name })
	end
	table.insert(out, { id = "relics", name = "Relics", entries = relics })
	local gates = {}
	for _, t in D.THEMES do
		table.insert(gates, { id = t[1], name = t[2] })
	end
	for _, g in GATE_EXTRA do
		table.insert(gates, g)
	end
	table.insert(out, { id = "gates", name = "Kinds of Gate", entries = gates })
	local dt = dungeonTypes()
	if dt then
		table.insert(out, { id = "dungeons", name = "Dungeon Types", entries = dt })
	end
	local bosses = {}
	local ids = {}
	for id, b in (pack and pack.bosses) or {} do
		if type(b) == "table" and type(b.name) == "string" then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	for _, id in ids do
		table.insert(bosses, { id = id, name = pack.bosses[id].name, sub = pack.bosses[id].title })
	end
	table.insert(out, { id = "bosses", name = "Bosses", entries = bosses })
	local fates = {}
	local cfg = pack and pack.hunterWorld
	for _, f in (cfg and cfg.fates) or {} do
		if type(f) == "table" and f.id then
			table.insert(fates, { id = f.id, name = f.title or f.name or f.id })
		end
	end
	table.insert(out, { id = "fates", name = "Fates", entries = fates })
	local titles = {}
	for _, name in D.TITLE_ORDER do
		table.insert(titles, { id = name, name = name })
	end
	table.insert(out, { id = "titles", name = "Titles", entries = titles })
	local crises = {}
	for _, c in D.CRISES do
		table.insert(crises, { id = c.id, name = c.name })
	end
	table.insert(out, { id = "crises", name = "National Crises", entries = crises })
	-- the rare lives: what Rank Day and the years after can make of one
	table.insert(out, { id = "lives", name = "Rare Lives", entries = Collection.RARE_LIVES })
	return out
end
-- (a life is folded into these by its flags: Collection.fold)
Collection.RARE_LIVES = {
	{ id = "leveler", name = "The Leveler", sub = "The orb couldn't read you (about 1 life in 250)" },
	{ id = "s_rank_day", name = "S-Rank on Rank Day", sub = "Measured S at twelve (0.5%)" },
	{ id = "a_rank_day", name = "A-Rank on Rank Day", sub = "Measured A at twelve (3%)" },
	{ id = "reassessed", name = "Re-assessed", sub = "Earned a higher rank" },
	{ id = "limit_broken", name = "Limit Broken", sub = "An S-rank past the normal cap" },
	{ id = "recognised", name = "On the Wall", sub = "An S-rank's name on the Association's wall" },
}

-- what each section pays as it fills
Collection.MILESTONES = { 25, 50, 75, 100 }
Collection.REWARDS = {
	arms = { { renown = 10 }, { renown = 25, perk = "perk_hunter_blood" }, { renown = 40, wearable = "jr_house_banner" }, { renown = 80, title = "Keeper of Legends" } },
	keeps = { { renown = 10 }, { renown = 20 }, { renown = 35 }, { renown = 70, title = "Knows Where to Look" } },
	families = { { renown = 5 }, { renown = 10, perk = "perk_early_drills" }, { renown = 20 }, { renown = 40, title = "Master of Arms" } },
	regalia = { { renown = 15 }, { renown = 30 }, { renown = 50 }, { renown = 100, title = "Heir to Four Crowns" } },
	wearables = { { renown = 5 }, { renown = 10 }, { renown = 15, perk = "perk_known_name" }, { renown = 30, title = "Best Dressed in the Guild Quarter" } },
	relics = { { renown = 10 }, { renown = 20, perk = "perk_steady_hands" }, { renown = 30 }, { renown = 60, title = "Relic Keeper" } },
	gates = { { renown = 5 }, { renown = 10, perk = "perk_lucky_star" }, { renown = 20 }, { renown = 40, title = "Gate Cartographer" } },
	dungeons = { { renown = 5 }, { renown = 10 }, { renown = 20 }, { renown = 40, title = "Delver of Every Door" } },
	bosses = { { renown = 10 }, { renown = 20, perk = "perk_crystal_trust" }, { renown = 30 }, { renown = 60, title = "Bestiary Complete" } },
	fates = { { renown = 10 }, { renown = 20, perk = "perk_archive_key" }, { renown = 30 }, { renown = 60, title = "Teller of Every Ending" } },
	titles = { { renown = 5 }, { renown = 15 }, { renown = 25, perk = "perk_house_stories" }, { renown = 50, title = "Many-Named" } },
	crises = { { renown = 15 }, { renown = 25 }, { renown = 35, wearable = "jr_crisis_medal" }, { renown = 80, title = "Answered Every Call" } },
	lives = { { renown = 10 }, { renown = 25 }, { renown = 50 }, { renown = 100, title = "One in a Million" } },
}

-- the book, in the profile
function Collection.book(lg: any): any
	lg.book = lg.book or {}
	local b = lg.book
	for _, k in { "arms", "keeps", "families", "regalia", "wearables", "relics", "gates", "dungeons", "bosses", "fates", "titles", "crises", "lives" } do
		b[k] = b[k] or {}
	end
	return b
end

-- a life's finds into the book (idempotent: the book holds sets). fates: the profile's
-- data.fates (every ending this player has seen).
function Collection.fold(pack: any, lg: any, life: any, fates: any?)
	local b = Collection.book(lg)
	local jr = life and life.jr
	if jr then
		for base in jr.c.uniq or {} do
			local w = Weapons and Weapons.byId[base]
			b[if w and w.place then "keeps" else "arms"][base] = true
		end
		for id in jr.relics or {} do
			b.relics[id] = true
		end
		for id in jr.wearables or {} do
			b.wearables[id] = true
		end
		for name in jr.titles or {} do
			b.titles[name] = true
		end
		for id, n in jr.c.th or {} do
			if n > 0 then
				b.gates[id] = true
			end
		end
		for id in jr.c.bs or {} do
			b.bosses[id] = true
		end
		for id in jr.c.dt or {} do
			b.dungeons[id] = true
		end
		if (jr.c.brk or 0) > 0 then
			b.gates["break"] = true
		end
	end
	if life then
		local gw = life.gw
		local counts = gw and gw.counts
		if counts then
			if (counts.red or 0) > 0 then
				b.gates.red = true
			end
			if (counts.double or 0) > 0 then
				b.gates.double = true
			end
			if (counts.cityGates or 0) > 0 then
				b.gates.city = true
			end
		end
		for _, c in D.CRISES do
			if life.flags and life.flags["jra_" .. c.id] then
				b.crises[c.id] = true
			end
		end
		-- the rare lives (Events/RankDay)
		local fl = life.flags or {}
		local rd = gw and gw.rankDay
		if fl.leveler then
			b.lives.leveler = true
		end
		if rd and rd.rank == 6 then
			b.lives.s_rank_day = true
		elseif rd and rd.rank == 5 then
			b.lives.a_rank_day = true
		end
		if fl.reassessed then
			b.lives.reassessed = true
		end
		if fl.limit_broken then
			b.lives.limit_broken = true
		end
		if fl.s_recognised then
			b.lives.recognised = true
		end
		-- every weapon family held, worn or stashed
		if Weapons then
			local function look(id: any)
				local base = Weapons.parse(id)
				local w = base and Weapons.byId[base]
				if w then
					b.families[w.family] = true
					if w.place then
						b.keeps[base] = true
					end
				end
			end
			look(life.gear and life.gear.weapon)
			for _, id in life.stash or {} do
				look(id)
			end
		end
	end
	-- every piece a Monarch left them, worn, put away or in the bag (a set's five as one small number)
	for _, bag in { life and life.gear or {}, life and life.stash or {}, life and life.wardrobe or {} } do
		for _, id in bag do
			local p = PIECE[id]
			if p then
				b.regalia[p[1]] = bit32.bor(tonumber(b.regalia[p[1]]) or 0, p[2])
			end
		end
	end
	for id in fates or {} do
		b.fates[id] = true
	end
	local _ = pack
end

-- every section: have / total / percent, its entries with `have`, and its milestones
function Collection.view(pack: any, lg: any): any
	local b = Collection.book(lg)
	local claimed = lg.claimed or {}
	local out = { sections = {}, have = 0, total = 0 }
	for _, s in Collection.sections(pack) do
		local have = 0
		local entries = {}
		for _, e in s.entries do
			local mark = b[s.id] and b[s.id][e.id]
			local got = mark == true or (e.of ~= nil and (tonumber(mark) or 0) > 0)
			if got then
				have += 1
			end
			local row = { id = e.id, name = e.name, sub = e.sub, have = got, pic = e.pic }
			if got and e.of then
				local n = 0
				for i = 0, e.of - 1 do
					n += if mark == true then 1 else bit32.extract(tonumber(mark) or 0, i)
				end
				row.sub = if n >= e.of then "All five pieces" else string.format("%d of %d pieces", n, e.of)
			end
			if s.id == "wearables" and got then
				local _, pending = Journey.wearable(e.id)
				row.pending = pending
			end
			table.insert(entries, row)
		end
		local total = #s.entries
		local pct = if total > 0 then math.floor(have * 100 / total) else 0
		local marks = {}
		for i, m in Collection.MILESTONES do
			local r = (Collection.REWARDS[s.id] or {})[i] or {}
			-- (what it pays, in words, for the book's screen)
			local bits = {}
			if r.renown then
				table.insert(bits, string.format("+%d renown", r.renown))
			end
			if r.perk then
				table.insert(bits, "perk: " .. ((D.PERKS[r.perk] and D.PERKS[r.perk].name) or r.perk))
			end
			if r.wearable then
				local def = Journey.wearable(r.wearable)
				table.insert(bits, "wearable: " .. ((def and def.name) or r.wearable))
			end
			if r.title then
				table.insert(bits, "title: " .. r.title)
			end
			table.insert(marks, { at = m, reached = pct >= m, claimed = claimed[s.id .. "_" .. m] == true, reward = r, text = table.concat(bits, ", ") })
		end
		table.insert(out.sections, { id = s.id, name = s.name, have = have, total = total, pct = pct, entries = entries, marks = marks })
		out.have += have
		out.total += total
	end
	out.pct = if out.total > 0 then math.floor(out.have * 100 / out.total) else 0
	return out
end

-- the milestones newly reached: pays them into the legacy (renown to `house`), returns lines
function Collection.payMilestones(pack: any, lg: any, payRenown: (number) -> (), unlockPerk: (string) -> (), wear: (string) -> (), title: (string) -> ()): { string }
	lg.claimed = lg.claimed or {}
	local lines = {}
	local v = Collection.view(pack, lg)
	for _, s in v.sections do
		for i, m in s.marks do
			if m.reached and not lg.claimed[s.id .. "_" .. m.at] then
				lg.claimed[s.id .. "_" .. m.at] = true
				local r = m.reward
				if r.renown then
					payRenown(r.renown)
				end
				if r.perk then
					unlockPerk(r.perk)
				end
				if r.wearable then
					wear(r.wearable)
				end
				if r.title then
					title(r.title)
				end
				table.insert(lines, string.format("Collection: %s %d%%", s.name, m.at))
				local _ = i
			end
		end
	end
	return lines
end

return Collection
