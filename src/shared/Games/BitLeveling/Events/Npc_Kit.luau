--[[
	THE NPC KIT (BitLeveling, ORIGINAL GAME CONTENT tooling). This module holds NO cards: it
	returns an empty list (Base.build adds nothing from it) with helpers on its metatable, which
	the other Npc_* and World_* files use to turn short specs into whole cards:

		Kit.meet(def)         a card that introduces one roster NPC (Roster.luau): its choice with
		                      `meets = true` adds them (addRelation with their roster id, name and an
		                      age from the Gate Year they were born in) and sets met_<npc id>; with
		                      `story = true` it also schedules the first beat of their story
		Kit.story(npc, beats, opts)
		                      a personal storyline: beats ns_<slug>_<key>, each once, each needing
		                      met_<npc id>, chained with `next = "<key>"` (or { "<key>", years })
		Kit.after(npc, def)   one card for the rewritten world (canon's ending: nobody remembers):
		                      a stranger who feels familiar, living a life without Gates
		Kit.world(def)        a world/life event, with an `era` saying which world it belongs to

	WORLD LINES. Canon ends at Gate Year 12 (world_rewritten: no Gates, nobody remembers). A life
	can stay on the Gates' world line instead (world_line_kept: NOT canon). So every story beat
	and every Gate-world card is built twice: the canon version (Gate Year 12 at the latest) and
	a twin, id "<id>_k", for the kept line (Gate Year 13 on, world_line_kept), whose words end
	"(non-canon)". A schedule names both; at most one of them can ever pass.

	CLOSENESS. The engine has no condition on one person's bond, so a story keeps its own:
	flags close_<npc id> (you're close), cold_<npc id> (it went cold) and gone_<npc id> (they
	died, or left your life for good). Beats branch on them. Three small engine hooks keep them
	honest once the integrator adds them (tests/lore_check.luau has each written out and installs
	them with --integrated): Party.onDeath sets gone_<id> when a roster NPC dies; Party.syncStory
	moves the real bond when a story sets close_/cold_, and the story's flags when the bond moves;
	HunterWorld.afterChoice sets hw_was_<kind> after an incident card, for the day-after meetings.

	OPENERS. Every story's beat 1 also exists as ns_<slug>_1r (and _1r_k): the same beat under
	its own id, weight Kit.OPEN_WEIGHT, so a story starts once you've met them whichever way you
	did. The two share the beat's done_ flag: only one is ever shown.

	TOKENS. In a story's words <N> is the NPC's first name and <F> their full name; <N:npc_x> and
	<F:npc_x> name another roster NPC. In flags, "@close", "@cold", "@gone" and "@met" are that
	NPC's own flags, and any other "@word" is the story's own (ns_<slug>_word).

	CODEX. LoreExtra.luau's entries (lx_*) join the codex when the integrator merges them into
	Spec's codex; until then a card's reference to one is left out (Kit.dropped lists them), so
	the pack validates either way and the references light up the moment the merge lands.
]]

local Roster = require(script.Parent.Parent:WaitForChild("Roster"))
local HW = require(script.Parent.Parent.Parent.Parent:WaitForChild("Engine"):WaitForChild("HunterWorld"))

local Kit = {}

-- ── clashes ───────────────────────────────────────────────────────────────
local RANK_LETTER = { "E", "D", "C", "B", "A", "S" }
-- what a fight at a Gate's rank costs when it's lost (Incidents.luau's scale)
local HURT = { { -14, -6 }, { -26, -11 }, { -44, -20 }, { -75, -34 }, { -130, -60 }, { -240, -110 } }
-- a monster of rank r (1 E .. 6 S): as hard as an incident card's, fixed (the rank decides)
function Kit.monster(r: number, f: number?, foe: string?, stat: string?): any
	local base = HW.foe(r)
	return {
		stat = stat or "strength", foe = foe or ("A " .. RANK_LETTER[r] .. "-rank monster"), enemy = "gate_" .. string.lower(RANK_LETTER[r]),
		coins = base.coins, base = math.max(1, math.floor(base.base * (f or 1) + 0.5)), coinPower = base.coinPower, fight = true, fixed = true,
	}
end
function Kit.hurt(r: number, f: number?): { number }
	local h = HURT[math.clamp(r, 1, 6)]
	return { math.floor(h[1] * (f or 1)), math.floor(h[2] * (f or 1)) }
end
-- a test of a stat against a person or a situation (fixed: you against yourself, not your age)
function Kit.check(stat: string, coins: number, base: number, power: number, foe: string): any
	return { stat = stat, coins = coins, base = base, coinPower = power, foe = foe, fixed = true }
end

local BY: { [string]: any } = {}
for _, d in Roster do
	if type(d) == "table" and type(d.id) == "string" then
		BY[d.id] = d
	end
end
Kit.byId = BY

Kit.HUNTERS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
Kit.LOW = { "hunter_e", "hunter_d" }
Kit.MID = { "hunter_c", "hunter_b" }
Kit.HIGH = { "hunter_b", "hunter_a", "hunter_s" }
Kit.CD_UP = { "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
Kit.D_UP = { "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
Kit.LAST_CANON_YEAR = 12
-- the weight of a story's OPENER (Kit.story): beat 1 under its own id, coming up by itself once
-- you've met them, however you met them. A meeting card schedules beat 1, but so many people
-- come into a life through Party.rosterMeet or a saga that a story waiting only on its own card
-- would mostly never start. The opener and the beat share the beat's done_ flag: one showing.
Kit.OPEN_WEIGHT = 3
Kit.NON_CANON = " (non-canon)"

-- every card the kit has made, by id (lore_check reads it; duplicate ids are an error)
Kit.made = {}
-- codex ids a card asked for that the codex doesn't have (yet)
Kit.dropped = {}
-- every story: { npc, slug, keys = { key = id }, first = id, edges = { key = { key } }, always = { key = true },
-- openers = { the ids of beat 1's own-id copies that come up by themselves } }
Kit.stories = {}
-- every meeting card: { id, npc }
Kit.meetings = {}

local function deepCopy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = deepCopy(v)
	end
	return out
end
Kit.copy = deepCopy

local function asList(v: any): { any }
	if v == nil then
		return {}
	elseif type(v) == "table" then
		return v
	end
	return { v }
end

local function slugOf(npc: string): string
	return (string.gsub(npc, "^npc_", ""))
end
Kit.slugOf = slugOf

local function def(npc: string): any
	local d = BY[npc]
	if not d then
		error("Npc_Kit: '" .. tostring(npc) .. "' isn't in Roster.luau", 3)
	end
	return d
end
Kit.def = def

function Kit.name(npc: string, full: boolean?): string
	local d = def(npc)
	if full and type(d.last) == "string" and d.last ~= "" then
		return d.first .. " " .. d.last
	end
	return d.first
end

-- <N> <F> <N:npc_x> <F:npc_x>
local function fill(text: any, npc: string?): any
	if type(text) == "table" then
		local out = {}
		for i, t in text do
			out[i] = fill(t, npc)
		end
		return out
	end
	if type(text) ~= "string" then
		return text
	end
	-- (two captures: the checker types gsub's callback with one, hence the cast)
	local s = (string.gsub(text, "<([NF]):(npc_[%w_]+)>", (function(k: string, id: string): string
		return Kit.name(id, k == "F")
	end) :: any))
	if npc then
		s = (string.gsub(s, "<([NF])>", function(k: string): string
			return Kit.name(npc, k == "F")
		end))
	end
	return s
end
Kit.fill = fill

local function tokenFlag(f: any, npc: string?, slug: string?): any
	if type(f) ~= "string" or string.sub(f, 1, 1) ~= "@" then
		return f
	end
	local k = string.sub(f, 2)
	if npc and (k == "close" or k == "cold" or k == "gone" or k == "met") then
		return k .. "_" .. npc
	end
	return "ns_" .. (slug or "x") .. "_" .. k
end
local function flagList(list: any, npc: string?, slug: string?): { string }?
	if list == nil then
		return nil
	end
	local out = {}
	for _, f in asList(list) do
		table.insert(out, tokenFlag(f, npc, slug))
	end
	return out
end
local function addFlag(list: { string }?, f: string): { string }
	local out = list or {}
	if not table.find(out, f) then
		table.insert(out, f)
	end
	return out
end

-- the codex the game has right now (Spec's entries: Lore, and LoreExtra once it's merged)
local codexIds: { [string]: boolean }? = nil
local function codexHas(id: string): boolean
	if codexIds == nil then
		local ids = {}
		local ok, spec = pcall(function()
			return require(script.Parent.Parent:WaitForChild("Spec") :: any)
		end)
		local entries = ok and type(spec) == "table" and spec.pack and spec.pack.codex and spec.pack.codex.entries
		for _, e in (if type(entries) == "table" then entries else {}) do
			if type(e) == "table" and type(e.id) == "string" then
				ids[e.id] = true
			end
		end
		codexIds = ids
	end
	return (codexIds :: any)[id] == true
end
Kit.codexHas = codexHas
local function codexList(v: any, where: string): any
	if v == nil then
		return nil
	end
	local out = {}
	for _, id in asList(v) do
		if codexHas(id) then
			table.insert(out, id)
		else
			table.insert(Kit.dropped, { id = id, where = where })
		end
	end
	return if #out > 0 then out else nil
end

-- the conditions of a when/requires table, with tokens resolved
local function fixWhen(w: any, npc: string?, slug: string?): any
	if w == nil then
		return nil
	end
	local out = deepCopy(w)
	out.flags = flagList(out.flags, npc, slug)
	out.notFlags = flagList(out.notFlags, npc, slug)
	return out
end

-- ── results ───────────────────────────────────────────────────────────────
-- ctx: { npc, slug, beatId (story key -> id), twinOf (key -> has twin), meet = spec, seen }
local function fixResult(r: any, ctx: any, where: string): any
	if type(r) ~= "table" then
		return r
	end
	local out = deepCopy(r)
	local npc, slug = ctx.npc, ctx.slug
	out.log = fill(out.log, npc)
	out.setFlags = flagList(out.setFlags, npc, slug)
	out.clearFlags = flagList(out.clearFlags, npc, slug)
	if out.close then
		out.setFlags = addFlag(out.setFlags, "close_" .. npc)
		out.clearFlags = addFlag(out.clearFlags, "cold_" .. npc)
	end
	if out.cold then
		out.setFlags = addFlag(out.setFlags, "cold_" .. npc)
		out.clearFlags = addFlag(out.clearFlags, "close_" .. npc)
	end
	if out.gone then
		out.setFlags = addFlag(out.setFlags, "gone_" .. npc)
	end
	out.close, out.cold, out.gone = nil, nil, nil
	-- a story's next beat: "<key>", { "<key>", years }, or a list of those
	if out["next"] ~= nil then
		local list = out["next"]
		if type(list) == "string" or (type(list) == "table" and type(list[1]) == "string" and type(list[2]) == "number") then
			list = { list }
		end
		local sched = asList(out.schedule)
		if out.schedule and out.schedule.event then
			sched = { out.schedule }
		end
		sched = table.clone(sched)
		for _, n in list do
			local key, years = n, 1
			if type(n) == "table" then
				key, years = n[1], n[2] or 1
			end
			local id = ctx.beatId and ctx.beatId[key]
			if not id then
				error("Npc_Kit: " .. where .. " goes on to beat '" .. tostring(key) .. "', which " .. tostring(slug) .. "'s story doesn't have", 0)
			end
			-- (the story's shape, for tests/lore_check: which beat leads to which)
			if ctx.edges and ctx.fromKey then
				local leadsTo = ctx.edges[ctx.fromKey]
				if not table.find(leadsTo, key) then
					table.insert(leadsTo, key)
				end
			end
			-- (a beat that comes by itself in its canon year is never scheduled)
			local selfTimed = ctx.isAlways and ctx.isAlways[key]
			if ctx.hasCanon and ctx.hasCanon[key] and not selfTimed then
				table.insert(sched, { event = id, inYears = years })
			end
			if ctx.hasTwin and ctx.hasTwin[key] and not selfTimed then
				table.insert(sched, { event = id .. "_k", inYears = years })
			end
		end
		out.schedule = if #sched > 0 then sched else nil
		out["next"] = nil
	end
	-- the meeting itself: they come into your life
	if out.meets then
		local m = ctx.meet
		local d = def(npc)
		local add: any = { kind = out.kind or m.kind or "acquaintance", name = Kit.name(npc, true), bond = out.bond or m.bond or 30, roster = npc }
		if type(d.born) == "number" and ctx.years then
			local lo = math.max(1, ctx.years[1] - d.born)
			local hi = math.max(lo, ctx.years[2] - d.born)
			add.age = if lo == hi then lo else { lo, hi }
		end
		out.addRelation = add
		out.setFlags = addFlag(out.setFlags, "met_" .. npc)
		if m.story then
			local first = "ns_" .. slug .. "_" .. (if type(m.story) == "string" then m.story else "1")
			local sched = if out.schedule and out.schedule.event then { out.schedule } else table.clone(asList(out.schedule))
			local years = if type(m.story) == "number" then m.story else (m.storyIn or 1)
			if ctx.twin then
				table.insert(sched, { event = first .. "_k", inYears = years })
			else
				table.insert(sched, { event = first, inYears = years })
				-- (a meeting just before the line splits can still lead into the kept twin, when
				-- the story's first beat has one: twinStory = false says it doesn't)
				if ctx.years and ctx.years[2] >= Kit.LAST_CANON_YEAR - 1 and m.twinStory ~= false then
					table.insert(sched, { event = first .. "_k", inYears = years })
				end
			end
			out.schedule = sched
		end
		out.kind, out.bond = nil, nil
	end
	out.meets = nil
	-- a beat marks itself done (both versions share the mark)
	if ctx.seen then
		out.setFlags = addFlag(out.setFlags, ctx.seen)
	end
	if out.codex ~= nil then
		out.codex = codexList(out.codex, where)
	end
	if type(out.dialogue) == "table" then
		for _, dl in out.dialogue do
			dl.who = fill(dl.who, npc)
			dl.line = fill(dl.line, npc)
		end
	end
	return out
end

local function fixChoices(choices: any, ctx: any, where: string): any
	if choices == nil then
		return nil
	end
	local out = {}
	for i, c in choices do
		local w = where .. "#" .. i
		local nc = deepCopy(c)
		nc.label = fill(nc.label, ctx.npc)
		nc.hint = fill(nc.hint, ctx.npc)
		nc.requires = fixWhen(nc.requires, ctx.npc, ctx.slug)
		if nc.meets then
			-- (a choice that meets them: its result, its win, or both if it's a clash)
			for _, r in { nc.result, nc.win, if nc.meetsOnLoss then nc.lose else nil } do
				if type(r) == "table" then
					r.meets = true
					r.kind = r.kind or nc.kind
					r.bond = r.bond or nc.bond
				end
			end
			nc.kind, nc.bond = nil, nil
		end
		nc.meets, nc.meetsOnLoss = nil, nil
		if nc.clash then
			nc.clash.foe = fill(nc.clash.foe, ctx.npc)
		end
		nc.result = fixResult(nc.result, ctx, w)
		nc.win = fixResult(nc.win, ctx, w .. " win")
		nc.lose = fixResult(nc.lose, ctx, w .. " lose")
		nc.fled = fixResult(nc.fled, ctx, w .. " fled")
		out[i] = nc
	end
	return out
end

local function appendText(text: any, tail: string): any
	if type(text) == "table" then
		local out = {}
		for i, t in text do
			out[i] = appendText(t, tail)
		end
		return out
	end
	if type(text) ~= "string" or string.find(string.lower(text), "non-canon", 1, true) then
		return text
	end
	return text .. tail
end
Kit.appendText = appendText

local function register(list: { any }, e: any)
	if Kit.made[e.id] then
		error("Npc_Kit: duplicate card id '" .. e.id .. "'", 0)
	end
	Kit.made[e.id] = e
	table.insert(list, e)
end

-- the kept-line twin of a card: Gate Year 13 on, on the world line the life kept
local function twinOf(e: any, minYear: number?): any
	local t = deepCopy(e)
	t.id = e.id .. "_k"
	t.text = appendText(t.text, Kit.NON_CANON)
	local w = t.when or {}
	w.minYear = math.max(Kit.LAST_CANON_YEAR + 1, minYear or w.minYear or 0)
	if w.maxYear and w.maxYear <= Kit.LAST_CANON_YEAR then
		w.maxYear = nil
	end
	w.flags = addFlag(w.flags, "world_line_kept")
	t.when = w
	return t
end

-- ── meetings ──────────────────────────────────────────────────────────────
--[[ def = {
	id = "nm_<slug>" (default), npc = "npc_x", kind = "friend", bond = 34, story = true | years | "<beat key>"
	(the beat it leads into; storyIn = years when story is a key),
	title, text, when, choices (one or more with meets = true), weight (5), cooldown,
	twin (default: true when the card can still come up in Gate Year 12),
	minNpcAge (16: they're at least this old when you meet), tags, dialogue, art } ]]
function Kit.meet(m: any): { any }
	local npc = m.npc
	local d = def(npc)
	local slug = slugOf(npc)
	local id = m.id or ("nm_" .. slug)
	local w = fixWhen(m.when, npc, slug) or {}
	w.notFlags = addFlag(w.notFlags, "met_" .. npc)
	w.notFlags = addFlag(w.notFlags, "gone_" .. npc)
	if not m.rewritten then
		w.notFlags = addFlag(w.notFlags, "world_rewritten")
	end
	local born = if type(d.born) == "number" then d.born else -20
	local minYear = math.max(w.minYear or (if d.rank then 1 else -30), born + (m.minNpcAge or 16))
	w.minYear = minYear
	local canonMax = math.min(w.maxYear or Kit.LAST_CANON_YEAR, Kit.LAST_CANON_YEAR)
	local npcOld = born + (m.maxNpcAge or 74)
	local out = {}
	local base: any = {
		id = id, title = fill(m.title, npc), text = fill(m.text, npc), weight = m.weight or 5, once = true,
		cooldown = m.cooldown, tags = m.tags or { "people" }, art = m.art, codex = codexList(m.codex, id),
		dialogue = deepCopy(m.dialogue), lucky = m.lucky,
	}
	if base.dialogue then
		for _, dl in base.dialogue do
			dl.who, dl.line = fill(dl.who, npc), fill(dl.line, npc)
		end
	end
	local canonOk = m.keptOnly ~= true and minYear <= canonMax
	if canonOk then
		local e = deepCopy(base)
		local cw = deepCopy(w)
		cw.maxYear = canonMax
		e.when = cw
		e.choices = fixChoices(m.choices, { npc = npc, slug = slug, meet = m, years = { minYear, canonMax }, twin = false }, id)
		e.result = fixResult(m.result, { npc = npc, slug = slug, meet = m, years = { minYear, canonMax }, twin = false }, id)
		register(out, e)
		table.insert(Kit.meetings, { id = e.id, npc = npc })
	end
	local wantTwin = m.twin
	if wantTwin == nil then
		wantTwin = (m.when == nil or m.when.maxYear == nil or m.when.maxYear >= Kit.LAST_CANON_YEAR) and npcOld > Kit.LAST_CANON_YEAR + 1
	end
	if wantTwin then
		local e = deepCopy(base)
		e.id = id .. "_k"
		e.text = appendText(e.text, Kit.NON_CANON)
		local tw = deepCopy(w)
		tw.minYear = math.max(Kit.LAST_CANON_YEAR + 1, minYear)
		tw.maxYear = math.min(npcOld, (m.when and m.when.maxYear and m.when.maxYear > Kit.LAST_CANON_YEAR and m.when.maxYear) or npcOld)
		tw.flags = addFlag(tw.flags, "world_line_kept")
		e.when = tw
		local yrs = { tw.minYear, math.min(tw.maxYear, tw.minYear + 25) }
		e.choices = fixChoices(m.choices, { npc = npc, slug = slug, meet = m, years = yrs, twin = true }, e.id)
		e.result = fixResult(m.result, { npc = npc, slug = slug, meet = m, years = yrs, twin = true }, e.id)
		register(out, e)
		table.insert(Kit.meetings, { id = e.id, npc = npc })
	end
	return out
end

--[[ the usual meeting in one line: a scene, one or more ways to meet them, and a way not to.
	d = { npc, kind, bond, when, title, text, story, weight, minNpcAge, maxNpcAge, twin, tags,
	      yes = { label, log, hint, requires, kind, bond, gains = { result keys }, clash, loseLog }
	            (or a list of them), no = { label, log } (optional) } ]]
function Kit.simple(d: any): { any }
	local choices = {}
	local yeses = if d.yes[1] then d.yes else { d.yes }
	for _, y in yeses do
		local r = deepCopy(y.gains or {})
		r.log = y.log
		local c: any = { label = y.label, hint = y.hint, requires = y.requires, meets = true, kind = y.kind, bond = y.bond }
		if y.clash then
			c.clash = y.clash
			c.win = r
			c.lose = { log = y.loseLog or "It didn't go the way you'd hoped. You didn't see them again." }
		else
			c.result = r
		end
		table.insert(choices, c)
	end
	if d.no then
		table.insert(choices, { label = d.no.label, result = { log = d.no.log } })
	end
	return Kit.meet({
		id = d.id, npc = d.npc, kind = d.kind, bond = d.bond, when = d.when, title = d.title, text = d.text, choices = choices,
		story = d.story, storyIn = d.storyIn, twinStory = d.twinStory, weight = d.weight, minNpcAge = d.minNpcAge, maxNpcAge = d.maxNpcAge, twin = d.twin,
		tags = d.tags, codex = d.codex, dialogue = d.dialogue, keptOnly = d.keptOnly,
	})
end

-- ── stories ───────────────────────────────────────────────────────────────
--[[ beats = { { key = "1", title, text, when, choices | result, twin = false (canon years
	only), keptOnly = true (the kept line only), dialogue, tags, cooldown }, ... }
	opts = { openWeight = Kit.OPEN_WEIGHT (the weight of the story's opener: beat 1 again under its
	own id, ns_<slug>_1r, that comes up by itself once you've met them; 0: no opener, the story
	starts only when something schedules beat 1), minAge, after }
	A beat with `always = true` comes by itself in the years its `when` allows (a canon year):
	nothing schedules it, and a `next` that names it only says what follows. ]]
function Kit.story(npc: string, beats: { any }, opts: any?): { any }
	opts = opts or {}
	local d = def(npc)
	local slug = slugOf(npc)
	local born = if type(d.born) == "number" then d.born else -20
	local beatId, hasTwin, hasCanon, isAlways = {}, {}, {}, {}
	for _, b in beats do
		isAlways[b.key] = b.always == true
		local id = "ns_" .. slug .. "_" .. b.key
		if beatId[b.key] then
			error("Npc_Kit: " .. slug .. " has two beats '" .. b.key .. "'", 0)
		end
		beatId[b.key] = id
		local maxY = b.when and b.when.maxYear
		local minY = b.when and b.when.minYear
		hasCanon[b.key] = b.keptOnly ~= true and (minY == nil or minY <= Kit.LAST_CANON_YEAR)
		hasTwin[b.key] = b.twin ~= false and (maxY == nil or maxY > Kit.LAST_CANON_YEAR)
	end
	-- (edges: key -> the keys it can lead to; always: keys that come by themselves in their year)
	local info = { npc = npc, slug = slug, keys = beatId, first = beatId["1"], edges = {}, always = isAlways, openers = {} }
	for _, b in beats do
		info.edges[b.key] = {}
	end
	table.insert(Kit.stories, info)
	local out = {}
	for _, b in beats do
		local id = beatId[b.key]
		local seen = "done_" .. id
		local w = fixWhen(b.when, npc, slug) or {}
		w.flags = addFlag(w.flags, "met_" .. npc)
		w.notFlags = addFlag(w.notFlags, "gone_" .. npc)
		w.notFlags = addFlag(w.notFlags, "world_rewritten")
		w.notFlags = addFlag(w.notFlags, seen)
		w.minAge = w.minAge or opts.minAge
		-- (they're alive and not ancient)
		w.maxYear = math.min(w.maxYear or (born + 82), born + 82)
		local ctx = { npc = npc, slug = slug, beatId = beatId, hasTwin = hasTwin, hasCanon = hasCanon, isAlways = isAlways, seen = seen, edges = info.edges, fromKey = b.key }
		local e: any = {
			id = id, title = fill(b.title, npc), text = fill(b.text, npc), once = true,
			-- (every beat waits to be scheduled: the first by the card that meets them)
			weight = 0,
			tags = b.tags or { "people", "story" }, art = b.art, rare = b.rare, theme = b.theme,
			codex = codexList(b.codex, id), dialogue = deepCopy(b.dialogue), focus = "npc_" .. slug,
		}
		-- (a beat tied to a canon year comes up that year by itself: a milestone, once)
		if b.always then
			e.always = true
			e.weight = math.max(e.weight, 1)
		end
		if e.dialogue then
			for _, dl in e.dialogue do
				dl.who, dl.line = fill(dl.who, npc), fill(dl.line, npc)
			end
		end
		e.choices = fixChoices(b.choices, ctx, id)
		e.result = fixResult(b.result, ctx, id)
		local made = {}
		if hasCanon[b.key] then
			local c = deepCopy(e)
			local cw = deepCopy(w)
			cw.maxYear = math.min(cw.maxYear, Kit.LAST_CANON_YEAR)
			c.when = cw
			if (cw.minYear or -999) <= cw.maxYear then
				register(out, c)
				table.insert(made, c)
			end
		end
		if hasTwin[b.key] then
			e.when = deepCopy(w)
			local t = twinOf(e, w.minYear)
			register(out, t)
			table.insert(made, t)
		end
		-- the OPENER: beat 1 again, under its own id (ns_<slug>_1r, and _1r_k on the kept
		-- line), that comes up by itself once you've met them. The beat itself waits to be
		-- scheduled (by their meeting card, or a saga's); the two share the beat's done_ flag, so
		-- only one of them is ever shown.
		local openW = opts.openWeight or Kit.OPEN_WEIGHT
		if b.key == "1" and openW > 0 and not b.always then
			for _, m in made do
				local o = deepCopy(m)
				o.id = (string.gsub(m.id, "_1(_?k?)$", "_1r%1"))
				o.weight = openW
				register(out, o)
				table.insert(info.openers, o.id)
			end
		end
	end
	if opts.after then
		for _, e in Kit.after(npc, opts.after) do
			table.insert(out, e)
		end
	end
	return out
end

-- ── the rewritten world: someone who feels familiar ──────────────────────────
function Kit.after(npc: string, a: any): { any }
	local slug = slugOf(npc)
	local id = "nr_" .. slug
	local e: any = {
		id = id, title = fill(a.title or "Someone Familiar", npc), text = fill(a.text, npc), weight = a.weight or 5, once = true,
		tags = { "people", "rewritten" },
		when = { minYear = Kit.LAST_CANON_YEAR + 1, minAge = a.minAge or 16, flags = { "world_rewritten", "met_" .. npc }, notFlags = { "gone_" .. npc } },
	}
	local ctx = { npc = npc, slug = slug }
	if a.choices then
		e.choices = fixChoices(a.choices, ctx, id)
	else
		e.choices = fixChoices({
			{ label = a.hello or "Say hello anyway", result = { sanity = 3, charisma = 1, log = a.helloLog or "You said hello. <N> smiled the polite smile people give strangers, and then, for a second, a real one." } },
			{ label = a.pass or "Let the moment pass", result = { sanity = 2, log = a.passLog or "You let <N> go by. The feeling stayed with you all afternoon, like a word on the tip of your tongue." } },
		}, ctx, id)
	end
	local out = {}
	register(out, e)
	return out
end

-- ── world and life events ──────────────────────────────────────────────────
--[[ def = an event, plus era:
	"gates"      the Gate world: Gate Year 1 on, never the rewritten world; a kept-line twin
	"canon"      the Gate world, canon years only (Gate Year 12 at the latest)
	"kept"       the kept world line only (Gate Year 13 on); says "(non-canon)"
	"rewritten"  the rewritten world only (canon's ending: a world that never had Gates)
	"before"     before the first Gates (Gate Year -1 at the latest)
	"any"        any world, any year: words with no Gates in them ]]
function Kit.world(e: any): { any }
	local era = e.era or "gates"
	local out = {}
	local base = deepCopy(e)
	base.era = nil
	base.twinMinYear = nil
	local w = base.when or {}
	if base.weight == nil then
		base.weight = 5
	end
	if base.once == nil and base.cooldown == nil then
		base.cooldown = 8
	end
	base.codex = codexList(base.codex, base.id)
	base.choices = fixChoices(base.choices, {}, base.id)
	base.result = fixResult(base.result, {}, base.id)
	if era == "gates" or era == "canon" then
		w.minYear = math.max(w.minYear or 1, 1)
		w.notFlags = addFlag(w.notFlags, "world_rewritten")
		local canonW = deepCopy(w)
		canonW.maxYear = math.min(w.maxYear or Kit.LAST_CANON_YEAR, Kit.LAST_CANON_YEAR)
		local c = deepCopy(base)
		c.when = canonW
		if canonW.minYear <= canonW.maxYear then
			register(out, c)
		end
		if era == "gates" and (w.maxYear == nil or w.maxYear > Kit.LAST_CANON_YEAR) then
			base.when = w
			register(out, twinOf(base, e.twinMinYear))
		end
	elseif era == "kept" then
		w.minYear = math.max(w.minYear or 0, Kit.LAST_CANON_YEAR + 1)
		w.flags = addFlag(w.flags, "world_line_kept")
		base.when = w
		base.text = appendText(base.text, Kit.NON_CANON)
		register(out, base)
	elseif era == "rewritten" then
		w.flags = addFlag(w.flags, "world_rewritten")
		base.when = w
		register(out, base)
	elseif era == "before" then
		w.maxYear = math.min(w.maxYear or -1, -1)
		base.when = w
		register(out, base)
	else
		base.when = if next(w) ~= nil then w else nil
		register(out, base)
	end
	return out
end

-- a list of world specs -> cards
function Kit.worlds(list: { any }): { any }
	local out = {}
	for _, e in list do
		for _, c in Kit.world(e) do
			table.insert(out, c)
		end
	end
	return out
end

-- several makers' output, one list
function Kit.join(...: any): { any }
	local out = {}
	for _, part in { ... } do
		for _, e in part do
			table.insert(out, e)
		end
	end
	return out
end

return setmetatable({}, { __index = Kit })
