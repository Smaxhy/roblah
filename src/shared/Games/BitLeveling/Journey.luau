--[[
	THE HUNTER'S JOURNEY (BitLeveling, ORIGINAL GAME CONTENT): the Journal. A quest log of main
	and side quests (JourneyQuests.luau) that runs alongside a whole life, from the first page
	at four to the last at ninety, and always has a next goal.

	HOW IT RUNS. The engine calls Journey.check after every card, activity and year (from
	Sim:checkAmbitions; pack.journey is this module). A quest is LOCKED until its `open` holds,
	then ACTIVE (it shows in the Journal, with its goals' progress), then READY when every goal
	holds (a line in the feed, and the Journal's CLAIM button lights up), then CLAIMED. A ready
	quest nobody claims is claimed for you two years later (its first choice), and at death.
	A quest with `open.maxAge` that is still active past that age LAPSES (the measuring-room
	quest of a life that never awakens).

	WHAT IT READS (Journey.measure): the life (age, rank, stats, money, relations, codex, gear,
	stash, Forge materials, flags), the Gates it lived through (life.gw, Engine/HunterWorld: every
	history entry has a serial `hn`, so the Journal's counters keep counting past the history's
	cap), its guild (life.gd, Guilds.luau), and the live city's records (life.jr.live: what the
	server's records grew by since this life began, server/HunterJourney.luau).

	A boss fight's end (Engine/Battle.finish) tells Journey.afterBattle which boss it was and how
	many potions the Hunter drank: a "clean" clear is a Gate won with none.

	THE STATE (life.jr): st[questId] = "a" | "r" | "c" | "x" (active, ready, claimed, lapsed),
	at[questId] = the age it got there, c = the counters, hn = the last history serial counted,
	relics, titles (and title, the one worn), wearables, perks (unlocked for the next lives),
	heir (an heirloom waiting for the licence: Legacy.luau), live / liveBase.
]]

local D = require(script.Parent:WaitForChild("JourneyQuests"))
local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local HW = require(Engine:WaitForChild("HunterWorld"))
local Effects = require(Engine:WaitForChild("Effects"))
local Bag = require(Engine:WaitForChild("Bag"))
local Guilds = require(script.Parent:WaitForChild("Guilds"))
local hunterFolder = Root:FindFirstChild("Hunter")
local Weapons = if hunterFolder and hunterFolder:FindFirstChild("Weapons") then require(hunterFolder:FindFirstChild("Weapons") :: any) else nil
local Forge = if hunterFolder and hunterFolder:FindFirstChild("Forge") then require(hunterFolder:FindFirstChild("Forge") :: any) else nil

local Journey = {}

-- a kind of dungeon the Deep Atlas and the book count (Games/BitLeveling/DungeonTypes), not a
-- plain look a Gate was dressed in
local typesMod = script.Parent:FindFirstChild("DungeonTypes")
local DT: any = nil
if typesMod then
	local ok, mod = pcall(require, typesMod :: any)
	DT = if ok then mod else nil
end
function Journey.isDungeonKind(id: any): boolean
	if type(id) ~= "string" then
		return false
	end
	return DT == nil or type(DT.byId) ~= "table" or DT.byId[id] ~= nil
end
Journey.D = D
Journey.AUTO_CLAIM_YEARS = 2
Journey.WIN_ROLES = { raided = true, fought = true, held = true, helped = true, entered = true }
-- (the server sets this: the live city's records for a life, data.hlProg.stats)
Journey.liveStats = nil :: ((any) -> any)?
Journey.CLEAR_KINDS = { raid = true, red = true, double = true, ["break"] = true, city = true, incident = true }

-- ── the wearables catalog (another helper's): a reward id it doesn't hold yet is PENDING ──
local wearCatalog: any = false
local function catalog(): any
	if wearCatalog == false then
		wearCatalog = nil
		for _, where in { hunterFolder, script.Parent } do
			local m = where and where:FindFirstChild("Wearables")
			if m then
				local ok, mod = pcall(require, m :: any)
				if ok and type(mod) == "table" then
					wearCatalog = mod
					break
				end
			end
		end
	end
	return wearCatalog
end
-- what a wearable id is: its def from the catalog (pending = false), or the Journal's own
-- description of it (pending = true), or nil for an id nobody knows
function Journey.wearable(id: string): (any, boolean)
	local cat = catalog()
	if cat then
		local def = (type(cat.byId) == "table" and cat.byId[id]) or (type(cat.find) == "function" and cat.find(id)) or (type(cat.get) == "function" and cat.get(id)) or nil
		if def == nil and type(cat.list) == "table" then
			for _, w in cat.list do
				if type(w) == "table" and w.id == id then
					def = w
					break
				end
			end
		end
		if def == nil and type(cat[id]) == "table" then
			def = cat[id]
		end
		if def then
			return def, false
		end
	end
	local own = D.WEARABLES[id]
	if own then
		return own, true
	end
	return nil, true
end
-- for tests: point the lookup at a catalog (or nil to look again)
function Journey.setCatalog(mod: any)
	wearCatalog = if mod == nil then false else mod
end

-- ── the state ───────────────────────────────────────────────────────────────────────────
function Journey.state(life: any): any
	local jr = life.jr
	if jr == nil then
		jr = {
			v = 1,
			st = {},
			at = {},
			c = { w = { 0, 0, 0, 0, 0, 0 }, cl = { 0, 0, 0, 0, 0, 0 }, th = {}, bs = {}, brk = 0, dist = {}, ctry = {}, uniq = {}, rep = 0, stars = 0, ench = 0, lv = 0 },
			hn = 0,
			relics = {},
			titles = {},
			wearables = {},
			perks = {},
			n = 0,
			new = {},
		}
		life.jr = jr
	end
	return jr
end

local function rankOfEntry(h: any): number
	return math.clamp(math.floor(tonumber(h.trueRank or h.rank) or 1), 1, 6)
end

-- the Gates this life lived through since the last look, into the counters
local function fold(life: any, jr: any)
	local gw = life.gw
	if not gw or not gw.history then
		return
	end
	local c = jr.c
	local top = jr.hn
	for _, h in gw.history do
		local n = h.hn
		if type(n) == "number" and n > jr.hn then
			top = math.max(top, n)
			if Journey.CLEAR_KINDS[h.kind] and h.won and Journey.WIN_ROLES[h.role or ""] then
				local r = rankOfEntry(h)
				c.w[r] += 1
				if type(h.theme) == "string" then
					c.th[h.theme] = (c.th[h.theme] or 0) + 1
				end
				if h.kind == "break" then
					c.brk += 1
				end
				-- the kind of dungeon behind it (DungeonTypes), for the Deep Atlas and the book
				if type(h.dungeon) == "string" then
					c.dt = c.dt or {}
					c.dt[h.dungeon] = true
				end
			end
		end
	end
	jr.hn = top
end

-- the weapons this life holds (worn and stashed): best stars, most enchants, best level, uniques
local function scanArms(life: any, jr: any)
	if not Weapons then
		return 0, 0
	end
	local c = jr.c
	local uniques = 0
	local seen = {}
	local function look(id: any)
		local base, stars, _, ench = Weapons.parse(id)
		if not base then
			return
		end
		c.stars = math.max(c.stars, stars or 0)
		c.ench = math.max(c.ench, if ench then #ench else 0)
		for _, e in ench or {} do
			c.lv = math.max(c.lv, e.lv or 0)
		end
		local w = Weapons.byId[base]
		if w and w.unique and not seen[base] then
			seen[base] = true
			uniques += 1
			c.uniq[base] = true
		elseif w and w.place then
			c.uniq[base] = true -- (what one kind of place keeps: the book's page, not one of the legendary arms)
		end
	end
	look(life.gear and life.gear.weapon)
	for _, id in life.stash or {} do
		look(id)
	end
	local power = 0
	local b, s, sh = Weapons.parse(life.gear and life.gear.weapon)
	if b then
		power = Weapons.shown(b, s, sh)
	end
	return uniques, power
end

-- ── what a life has done, as numbers the goals read ─────────────────────────────────────
function Journey.measure(sim: any, life: any, jr: any): any
	jr = jr or Journey.state(life)
	fold(life, jr)
	local cfg = sim.pack.hunterWorld
	local gw = life.gw
	local counts = (gw and gw.counts) or {}
	local ctx: any = {}
	ctx.age = life.age or 0
	ctx.gateYear = (life.year or 0) - ((cfg and cfg.firstYear) or 0)
	ctx.rank = HW.playerRank(sim, life)
	jr.c.peakRank = math.max(jr.c.peakRank or 0, ctx.rank)
	ctx.peakRank = jr.c.peakRank
	ctx.licensed = if life.flags.licensed then 1 else 0
	ctx.awakened = if life.flags.aw_done or life.flags.licensed or ctx.rank > 0 then 1 else 0
	-- (read a second time: not the ordinary rank-up, Hunter/Ladder.reawakened)
	ctx.reawakened = if life.flags.reawakened_public or (life.flags.reawakened and not life.flags.reassessed) then 1 else 0
	ctx.class = (gw and gw.class) or nil
	if not ctx.class then
		for _, id in { "fighter", "mage", "assassin", "tanker", "ranger", "healer" } do
			if life.flags["class_" .. id] then
				ctx.class = id
			end
		end
	end
	ctx.stats = life.stats
	local sum, low = 0, math.huge
	for _, k in { "strength", "agility", "intelligence", "willpower", "charisma", "luck" } do
		local v = life.stats[k] or 0
		sum += v
		low = math.min(low, v)
	end
	ctx.statsum = sum + math.floor((life.stats.vitality or 0) / 4)
	ctx.minStat = if low == math.huge then 0 else low
	ctx.money = life.money or 0
	ctx.peak = math.max(life.peakMoney or 0, life.money or 0)
	ctx.witnessed = counts.witnessed or 0
	ctx.raids = counts.raids or 0
	ctx.red = counts.red or 0
	ctx.double = counts.double or 0
	ctx.city = counts.cityGates or 0
	ctx.saved = counts.saved or 0
	ctx.loot = counts.loot or 0
	ctx.shiny = counts.shiny or 0
	ctx.breaks = jr.c.brk
	ctx.bosses = (life.tally and life.tally.bossesBeaten) or 0
	local kinds = 0
	for _ in jr.c.bs do
		kinds += 1
	end
	ctx.bossKinds = kinds
	local themes = 0
	for _, n in jr.c.th do
		if n > 0 then
			themes += 1
		end
	end
	ctx.themes = themes
	local dkinds = 0
	for id in jr.c.dt or {} do
		if Journey.isDungeonKind(id) then
			dkinds += 1
		end
	end
	ctx.dungeonKinds = dkinds
	-- people
	local friends, best, people = 0, 0, 0
	for _, rel in life.relations or {} do
		if rel.alive ~= false then
			people += 1
			local b = rel.bond or 0
			best = math.max(best, b)
			if b >= 60 and rel.kind ~= "rival" and rel.kind ~= "enemy" then
				friends += 1
			end
		end
	end
	ctx.friends, ctx.bestBond, ctx.people = friends, best, people
	ctx.party = if life.party and life.party.members then #life.party.members else 0
	local codex = 0
	for _ in life.codex or {} do
		codex += 1
	end
	ctx.codex = codex
	-- places (counted as the life goes)
	if life.district then
		jr.c.dist[life.district] = true
		local d = sim.pack.districts and sim.pack.districts[life.district]
		if d and d.country then
			jr.c.ctry[d.country] = true
		end
	end
	local nd, nc = 0, 0
	for _ in jr.c.dist do
		nd += 1
	end
	for _ in jr.c.ctry do
		nc += 1
	end
	ctx.districts, ctx.countries = nd, nc
	-- guild
	local gd = life.gd
	ctx.guild = if gd and gd.guild then 1 else 0
	ctx.grank = Guilds.rankOf(life)
	ctx.favour = if gd and gd.guild then gd.favour or 0 else 0
	local gs = (gd and gd.stats) or {}
	ctx.gbids = gs.bids or 0
	ctx.gwon = gs.won or 0
	ctx.goutbid = gs.outbid or 0
	-- arms and the Forge
	local uniques, power = scanArms(life, jr)
	ctx.uniques = uniques
	ctx.wpower = power
	ctx.stars = jr.c.stars
	ctx.enchants = jr.c.ench
	ctx.enchLv = jr.c.lv
	local mats = life.mats
	ctx.crystals = (mats and mats.crystals) or 0
	local cores = 0
	for _, n in (mats and mats.cores) or {} do
		cores += n
	end
	ctx.cores = cores
	-- the Journal itself
	local done = 0
	for _, s in jr.st do
		if s == "r" or s == "c" then
			done += 1
		end
	end
	ctx.quests = done
	ctx.houseRep = jr.c.rep or 0
	ctx.rewritten = life.flags.world_rewritten == true
	-- the live city's records (the server's Journey.liveStats): what they grew by in this life
	local st = Journey.liveStats and Journey.liveStats(life)
	if type(st) == "table" then
		jr.liveBase = jr.liveBase or table.clone(st)
		local live = {}
		for k, v in st do
			if type(v) == "number" then
				live[k] = math.max(0, v - (tonumber(jr.liveBase[k]) or 0))
			end
		end
		jr.live = live
	end
	ctx.jr = jr
	ctx.life = life
	return ctx
end

-- one goal's value: { key, arg, n, label }
function Journey.value(ctx: any, g: any): number
	local key, arg = g[1], g[2]
	local jr = ctx.jr
	if key == "stat" then
		return ctx.stats[arg] or 0
	elseif key == "clears" then
		if arg == nil or arg == 0 then
			local n = 0
			for r = 1, 6 do
				n += jr.c.w[r]
			end
			return n
		end
		return jr.c.w[arg] or 0
	elseif key == "clearsUp" then
		local n = 0
		for r = arg, 6 do
			n += jr.c.w[r]
		end
		return n
	elseif key == "clean" then
		return jr.c.cl[arg] or 0
	elseif key == "cleanUp" then
		local n = 0
		for r = arg, 6 do
			n += jr.c.cl[r]
		end
		return n
	elseif key == "clearsMine" then
		return if ctx.rank > 0 then jr.c.w[ctx.rank] else 0
	elseif key == "cleanMine" then
		return if ctx.rank > 0 then jr.c.cl[ctx.rank] else 0
	elseif key == "theme" then
		return jr.c.th[arg] or 0
	elseif key == "flag" then
		return if ctx.life.flags[arg] then 1 else 0
	elseif key == "live" then
		return (jr.live and jr.live[arg]) or 0
	end
	local v = ctx[key]
	return if type(v) == "number" then v else 0
end

-- the goals a quest has met, and all of them?
local function goalsMet(q: any, ctx: any): boolean
	for _, g in q.goals do
		if Journey.value(ctx, g) < g[3] then
			return false
		end
	end
	return true
end

local function isDone(jr: any, id: string): boolean
	local s = jr.st[id]
	return s == "r" or s == "c"
end

-- is a locked quest open now? (and, if not, why: a short line for the Journal's teaser)
function Journey.opens(q: any, ctx: any): (boolean, string?)
	local o = q.open or {}
	local jr = ctx.jr
	for _, id in o.after or {} do
		if not isDone(jr, id) then
			local prev = D.byId[id]
			return false, "After \"" .. (if prev then prev.title else id) .. "\""
		end
	end
	if o.civilian and ctx.awakened > 0 then
		return false, "Only for a life that never awakens"
	end
	if o.awakened and ctx.awakened == 0 then
		return false, "Once you awaken"
	end
	if o.licensed and ctx.licensed == 0 then
		return false, "Once you hold a licence"
	end
	if o.reawakened and ctx.reawakened == 0 then
		return false, "Only for the very few measured twice"
	end
	if o.class and ctx.class ~= o.class then
		return false, "For " .. o.class .. "s"
	end
	if o.guild and ctx.guild == 0 then
		return false, "Once you join a guild"
	end
	if o.age and ctx.age < o.age then
		return false, "At " .. o.age
	end
	if o.rank and ctx.rank < o.rank then
		return false, "At " .. D.LETTER[math.clamp(o.rank, 1, 6)] .. "-rank"
	end
	if o.gateYear and ctx.gateYear < o.gateYear then
		return false, "In Gate Year " .. o.gateYear
	end
	if o.notRewritten and ctx.rewritten then
		return false, "Not in a world without Gates"
	end
	for _, f in o.flags or {} do
		if not ctx.life.flags[f] then
			return false, "Not yet"
		end
	end
	if o.civilian and ctx.age < (o.age or 0) then
		return false, "Later"
	end
	return true, nil
end

-- ── rewards ─────────────────────────────────────────────────────────────────────────────
local function stars(n: number): string
	return string.rep("★", math.clamp(n, 1, 3))
end
local function weaponOf(life: any, w: any): (string?, number)
	if w == "@class" then
		local cls = (life.gw and life.gw.class) or "fighter"
		return D.CLASS_ARMS[cls] or D.CLASS_ARMS.fighter, 2
	end
	if type(w) == "table" then
		return w[1], w[2] or 1
	end
	return nil, 1
end

-- what a reward is, as lines the Journal shows (and the 3D preview's item, for a weapon)
function Journey.rewardLines(sim: any, life: any, r: any): { any }
	local out = {}
	if type(r) ~= "table" then
		return out
	end
	if r.weapon then
		local base, st = weaponOf(life, r.weapon)
		local w = base and Weapons and Weapons.byId[base]
		if r.weapon == "@class" and not (life and life.gw and life.gw.class) then
			table.insert(out, { kind = "weapon", text = stars(2) .. " your class's legendary arm", base = base, stars = st })
		else
			table.insert(out, { kind = "weapon", text = stars(st) .. " " .. (if w then w.name else tostring(base)), base = base, stars = st, gear = if w then Weapons.gearId(base, st, false) else nil, grade = w and Weapons.GRADES[w.grade], element = w and w.element, missing = w == nil })
		end
	end
	if r.relic then
		local def = D.RELICS[r.relic]
		table.insert(out, { kind = "relic", id = r.relic, text = "Relic: " .. (if def then def.name else r.relic), desc = def and def.desc, color = def and def.color, missing = def == nil })
	end
	if r.wearable then
		local def, pending = Journey.wearable(r.wearable)
		table.insert(out, { kind = "wearable", id = r.wearable, text = (if def then (def.name or r.wearable) else r.wearable) .. (if pending then " (arrives soon)" else ""), pending = pending, missing = def == nil })
	end
	if r.title then
		table.insert(out, { kind = "title", text = "Title: " .. r.title })
	end
	if r.perk then
		local p = D.PERKS[r.perk]
		table.insert(out, { kind = "perk", id = r.perk, text = "Next-life perk: " .. (if p then p.name else r.perk), missing = p == nil })
	end
	if r.money then
		table.insert(out, { kind = "money", text = (require(Engine:WaitForChild("Money")) :: any).say(r.money) })
	end
	if r.stats then
		local bits = {}
		local keys = {}
		for k in r.stats do
			table.insert(keys, k)
		end
		table.sort(keys)
		for _, k in keys do
			local def = sim and sim.pack.stats and sim.pack.stats[k]
			table.insert(bits, string.format("+%d %s", r.stats[k], (def and def.name) or k))
		end
		table.insert(out, { kind = "stats", text = table.concat(bits, ", ") })
	end
	if r.houseRep then
		table.insert(out, { kind = "renown", text = string.format("+%d house renown", r.houseRep) })
	end
	if r.favour then
		table.insert(out, { kind = "favour", text = string.format("+%d guild favour", r.favour) })
	end
	if r.favourTheme then
		table.insert(out, { kind = "favour", text = "Guild favour (more if it's your guild's specialty)" })
	end
	if r.mats then
		local t = {}
		if r.mats.crystals then
			table.insert(t, r.mats.crystals .. " mana crystals")
		end
		if r.mats.cores and r.mats.core then
			table.insert(t, string.format("%d %s-rank core", r.mats.cores, D.LETTER[r.mats.core]))
		end
		table.insert(out, { kind = "mats", text = table.concat(t, " and ") })
	end
	if r.codex then
		table.insert(out, { kind = "codex", text = "Archive page" .. (if #r.codex > 1 then "s" else "") })
	end
	return out
end

-- a unique weapon into the life: worn if it's stronger, else stashed (a full stash: worn)
local function giveWeapon(sim: any, life: any, base: string, st: number, extra: { any })
	if not Weapons then
		return false
	end
	local id = Weapons.gearId(base, st, false)
	if not (sim.pack.gear and sim.pack.gear[id]) then
		return false
	end
	local jr = Journey.state(life)
	jr.c.uniq[base] = true
	local power = Weapons.power(base, st, false)
	local cb, cs, csh = Weapons.parse(life.gear and life.gear.weapon)
	local held = if cb then Weapons.power(cb, cs, csh) else 0
	life.stash = life.stash or {}
	if power > held or #life.stash >= Bag.cap(life) then
		sim:giveGear(life, id, extra)
	elseif not table.find(life.stash, id) then
		table.insert(life.stash, id)
		table.insert(extra, { kind = "system", tone = "good", text = "It goes in your stash, beside the rest." })
	end
	return true
end
Journey.giveWeapon = giveWeapon

-- give a reward (a choice's pick, or the first). `lines` collects what was given.
function Journey.give(sim: any, life: any, r: any, report: any, pick: number?, lines: { string }?)
	if type(r) ~= "table" then
		return
	end
	local jr = Journey.state(life)
	lines = lines or {}
	local extra = {}
	if r.choice then
		local i = math.clamp(math.floor(tonumber(pick) or 1), 1, #r.choice)
		local c = r.choice[i]
		table.insert(lines, "You chose: " .. c.label .. ".")
		Journey.give(sim, life, c.reward, report, nil, lines)
	end
	local result: any = {}
	if r.money then
		result.money = r.money
	end
	for k, n in r.stats or {} do
		result[k] = n
	end
	if r.codex then
		result.codex = r.codex
	end
	if next(result) ~= nil then
		Effects.apply(sim, life, result, report)
	end
	-- (the feed's line says what came, the small things too)
	if r.money or r.stats then
		for _, l in Journey.rewardLines(sim, life, { money = r.money, stats = r.stats }) do
			table.insert(lines, l.text .. ".")
		end
	end
	if r.title then
		jr.titles[r.title] = life.age
		jr.title = r.title
		table.insert(lines, "New title: " .. r.title .. ".")
	end
	if r.relic and D.RELICS[r.relic] then
		jr.relics[r.relic] = jr.relics[r.relic] or life.age
		sim:addTrait(life, "relic_" .. r.relic, nil)
		table.insert(lines, "Relic: " .. D.RELICS[r.relic].name .. ".")
	end
	if r.weapon then
		local base, st = weaponOf(life, r.weapon)
		if base and giveWeapon(sim, life, base, st, extra) then
			local w = Weapons and Weapons.byId[base]
			table.insert(lines, "Legendary arm: " .. stars(st) .. " " .. (if w then w.name else base) .. ".")
		end
	end
	if r.wearable then
		jr.wearables[r.wearable] = jr.wearables[r.wearable] or life.age
		local def, pending = Journey.wearable(r.wearable)
		table.insert(lines, "Wearable: " .. ((def and def.name) or r.wearable) .. (if pending then " (it arrives in your wardrobe soon)" else "") .. ".")
		-- a wearable the catalog holds is real gear: into the wardrobe (the catalog's own hook),
		-- else worn like any gear. A pending one waits in the Journal and the collection book.
		if not pending and sim.pack.gear and sim.pack.gear[r.wearable] then
			local hooks = sim.pack.wearables
			if type(hooks) == "table" and type(hooks.give) == "function" then
				pcall(hooks.give, sim, life, r.wearable, extra)
			else
				sim:giveGear(life, r.wearable, extra)
			end
		end
	end
	if r.houseRep then
		jr.c.rep = (jr.c.rep or 0) + r.houseRep
		table.insert(lines, string.format("+%d renown for the %s house.", r.houseRep, life.last or "family"))
	end
	local gd = life.gd
	if (r.favour or r.favourTheme) and gd and gd.guild then
		local n = r.favour or 0
		if r.favourTheme then
			local g = Guilds.byId and Guilds.byId[gd.guild]
			n += if g and g.specialty and table.find(g.specialty, r.favourTheme) then 6 else 2
		end
		gd.favour = math.clamp((gd.favour or 0) + n, 0, 100)
		table.insert(lines, string.format("+%d favour with your guild.", n))
	end
	if r.perk and D.PERKS[r.perk] then
		jr.perks[r.perk] = true
		table.insert(lines, "Unlocked for your next lives: " .. D.PERKS[r.perk].name .. ".")
	end
	if r.mats then
		if Forge then
			Forge.gain(life, r.mats.crystals or 0, r.mats.core, r.mats.cores)
			for _, l in Journey.rewardLines(sim, life, { mats = r.mats }) do
				table.insert(lines, l.text .. " for the Forge.")
			end
		end
	end
	for _, e in extra do
		sim:push(life, report, e)
	end
end

-- claim a ready quest (pick: which choice). Returns ok, lines.
function Journey.claim(sim: any, life: any, id: string, pick: number?, report: any): (boolean, any)
	local jr = Journey.state(life)
	local q = D.byId[id]
	if not q or jr.st[id] ~= "r" then
		return false, "That quest isn't ready to claim."
	end
	jr.st[id] = "c"
	jr.at[id] = life.age
	jr.n = (jr.n or 0) + 1
	jr.new[id] = nil
	local lines = {}
	Journey.give(sim, life, q.reward, report, pick, lines)
	if q.bonus and life.flags[q.bonus.flag] then
		table.insert(lines, q.bonus.label .. ": a bonus.")
		Journey.give(sim, life, q.bonus.reward, report, nil, lines)
	end
	if report then
		sim:push(life, report, { kind = "system", tone = "good", text = "Journal: " .. q.title .. " claimed. " .. table.concat(lines, " ") })
	end
	return true, lines
end

-- ── the check (Sim:checkAmbitions) ──────────────────────────────────────────────────────
function Journey.check(sim: any, life: any, report: any)
	if not life or not life.alive or not life.flags then
		return
	end
	local jr = Journey.state(life)
	local ctx = Journey.measure(sim, life, jr)
	-- a letter of introduction (a perk from an earlier life): favour when you first join
	if life.flags.lg_guild_letter and life.gd and life.gd.guild and not jr.c.letter then
		jr.c.letter = true
		life.gd.favour = math.clamp((life.gd.favour or 0) + 15, 0, 100)
		sim:push(life, report, { kind = "system", tone = "good", text = "The letter your family wrote for you reaches the guild master's desk. (+15 favour)" })
	end
	-- an heirloom waits for the licence (Legacy.luau puts it here at birth)
	if jr.heir and life.flags.licensed then
		local base, st = jr.heir.base, jr.heir.stars or 1
		local extra = {}
		if giveWeapon(sim, life, base, st, extra) then
			local w = Weapons and Weapons.byId[base]
			sim:push(life, report, { kind = "event", title = "An Heirloom", text = string.format("The day your licence arrives, so does a long box from the family. Inside: the %s, wrapped in your house's colours.", if w then w.name else base) })
			for _, e in extra do
				sim:push(life, report, e)
			end
		end
		jr.heir = nil
	end
	for _, q in D.list do
		local id = q.id
		local s = jr.st[id]
		if s == "c" or s == "x" then
			continue
		end
		if s == nil then
			local ok = Journey.opens(q, ctx)
			if ok then
				jr.st[id] = "a"
				jr.at[id] = life.age
				jr.new[id] = true
				s = "a"
				if q.card then
					life.flags["jr_on_" .. id] = true
				end
			elseif q.open and q.open.maxAge and ctx.age > q.open.maxAge then
				jr.st[id] = "x"
				continue
			else
				continue
			end
		end
		if s == "a" then
			if goalsMet(q, ctx) then
				jr.st[id] = "r"
				jr.at[id] = life.age
				ctx.quests += 1
				life.flags["jr_on_" .. id] = nil
				if report then
					sim:push(life, report, { kind = "system", tone = "good", text = "Journal: " .. q.title .. " complete. Claim it in your Journal.", celebrate = if q.kind == "main" then "quest" else nil })
				end
			elseif (q.open and q.open.maxAge and ctx.age > q.open.maxAge) or (q.lapse and life.flags[q.lapse]) then
				jr.st[id] = "x"
				jr.at[id] = life.age
				life.flags["jr_on_" .. id] = nil
			end
		elseif s == "r" and life.age - (jr.at[id] or life.age) >= Journey.AUTO_CLAIM_YEARS then
			Journey.claim(sim, life, id, 1, report)
		end
	end
end

-- at the end of a life: what's ready is claimed (its first choice)
function Journey.finish(sim: any, life: any)
	local jr = life.jr
	if not jr then
		return
	end
	for _, q in D.list do
		if jr.st[q.id] == "r" then
			Journey.claim(sim, life, q.id, 1, nil)
		end
	end
end

-- a boss fight ended (Engine/Battle.finish): which boss, and the potions it cost
function Journey.afterBattle(sim: any, life: any, done: any, event: any)
	if not life or not done then
		return
	end
	local jr = Journey.state(life)
	local won = done.outcome == "won"
	if won and type(done.id) == "string" then
		jr.c.bs[done.id] = (jr.c.bs[done.id] or 0) + 1
	end
	local gw = life.gw
	local last = gw and gw.history and gw.history[#gw.history]
	if last and event and last.ev == event.id and last.potions == nil then
		last.potions = done.potions or 0
		last.boss = done.id
		if last.won and won and (done.potions or 0) == 0 and Journey.CLEAR_KINDS[last.kind] and Journey.WIN_ROLES[last.role or ""] then
			local r = rankOfEntry(last)
			jr.c.cl[r] += 1
		end
	end
	local _ = sim
end

-- ── what the client shows ───────────────────────────────────────────────────────────────
local STATE_WORD = { a = "active", r = "ready", c = "done", x = "lapsed" }

local function row(sim: any, life: any, q: any, ctx: any, state: string, why: string?): any
	local goals = {}
	for _, g in q.goals do
		local have = Journey.value(ctx, g)
		table.insert(goals, { label = g[4], have = math.min(have, g[3]), need = g[3], met = have >= g[3] })
	end
	local choice = nil
	if q.reward.choice then
		choice = {}
		for i, c in q.reward.choice do
			table.insert(choice, { index = i, label = c.label, reward = Journey.rewardLines(sim, life, c.reward) })
		end
	end
	return {
		id = q.id,
		kind = q.kind,
		arc = q.arc,
		arcName = (D.ARCS[q.arc] and D.ARCS[q.arc].name) or q.arc,
		band = q.band,
		bandName = D.BANDS[q.band] or "",
		title = q.title,
		text = q.text,
		state = state,
		why = why,
		goals = goals,
		reward = Journey.rewardLines(sim, life, q.reward),
		choice = choice,
		bonus = if q.bonus then { label = q.bonus.label, met = life.flags[q.bonus.flag] == true, reward = Journey.rewardLines(sim, life, q.bonus.reward) } else nil,
		live = q.live == true,
		new = ctx.jr.new[q.id] == true,
		at = ctx.jr.at[q.id],
	}
end

-- the whole Journal: { main = rows, side = rows, counts, title, titles, relics, wearables }
-- rows: ready first, then active, then the next locked one of each arc (a teaser), then done
function Journey.view(sim: any, life: any): any
	local jr = Journey.state(life)
	local ctx = Journey.measure(sim, life, jr)
	local out = { main = {}, side = {}, counts = { ready = 0, active = 0, done = 0, total = #D.list, lapsed = 0 } }
	local teased = {}
	local order = { ready = 1, active = 2, locked = 3, done = 4, lapsed = 5 }
	for _, q in D.list do
		local s = jr.st[q.id]
		local state, why = nil, nil
		if s then
			state = STATE_WORD[s]
		else
			local after = q.open and q.open.after
			local chainOk = true
			for _, id in after or {} do
				if not isDone(jr, id) then
					chainOk = false
				end
			end
			local key = q.arc .. ":" .. (if q.arc == "class" or q.arc == "themes" then q.id else "")
			if chainOk and not teased[key] then
				local ok, reason = Journey.opens(q, ctx)
				if not ok and not (q.open.civilian and ctx.awakened > 0) and not (q.open.class and ctx.class ~= q.open.class) and not (q.open.reawakened and ctx.reawakened == 0) then
					state, why = "locked", reason
					teased[key] = true
				end
			end
		end
		if state then
			if state == "ready" then
				out.counts.ready += 1
			elseif state == "active" then
				out.counts.active += 1
			elseif state == "done" then
				out.counts.done += 1
			elseif state == "lapsed" then
				out.counts.lapsed += 1
			end
			local r = row(sim, life, q, ctx, state, why)
			r.sort = order[state] * 1000 + q.band * 10
			table.insert(if q.kind == "main" then out.main else out.side, r)
		end
	end
	for _, list in { out.main, out.side } do
		table.sort(list, function(a, b)
			if a.sort ~= b.sort then
				return a.sort < b.sort
			end
			return a.id < b.id
		end)
	end
	out.title = jr.title
	out.titles = {}
	for name, age in jr.titles do
		table.insert(out.titles, { name = name, age = age })
	end
	table.sort(out.titles, function(a, b)
		return a.age < b.age
	end)
	out.relics = {}
	for _, id in D.RELIC_ORDER do
		if jr.relics[id] then
			local def = D.RELICS[id]
			table.insert(out.relics, { id = id, name = def.name, desc = def.desc, color = def.color, age = jr.relics[id] })
		end
	end
	out.wearables = {}
	for id, age in jr.wearables do
		local def, pending = Journey.wearable(id)
		table.insert(out.wearables, { id = id, name = (def and def.name) or id, pending = pending, age = age })
	end
	out.renown = jr.c.rep or 0
	return out
end

-- the little that rides along with every view of a life (the HUD's Journal button)
-- a quest whose reward is a legendary weapon, or lets you choose one
function Journey.givesArm(q: any): boolean
	local r = q.reward
	if type(r) ~= "table" then
		return false
	end
	if r.weapon then
		return true
	end
	for _, c in r.choice or {} do
		if type(c.reward) == "table" and c.reward.weapon then
			return true
		end
	end
	return false
end

function Journey.summary(sim: any, life: any): any
	local jr = life.jr
	if not jr then
		return nil
	end
	local ready, active = 0, 0
	local next = nil
	local arm = nil -- (the open quest that ends in a legendary weapon: the soonest one)
	for _, q in D.list do
		local s = jr.st[q.id]
		if s == "a" and (arm == nil or q.band < arm.band) and Journey.givesArm(q) then
			arm = q
		end
		if s == "r" then
			ready += 1
		elseif s == "a" then
			active += 1
			if q.kind == "main" and (next == nil or q.band < next.band) then
				next = q
			end
		end
	end
	local _ = sim
	return { ready = ready, active = active, done = jr.n or 0, total = #D.list, title = jr.title, next = next and next.title,
		arm = arm and { title = arm.title, text = (arm.goals and arm.goals[1] and arm.goals[1][4]) or arm.title } or nil }
end

-- mark the Journal's new rows as seen (the client opened it)
function Journey.seen(life: any)
	if life.jr then
		life.jr.new = {}
	end
end

return Journey
