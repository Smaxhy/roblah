--[[
	THE HUNTER'S CHAPTERS: THE KIT (BitLeveling, ORIGINAL GAME CONTENT tooling). This module holds
	NO cards: it returns an empty list (Base.build adds nothing from it) with helpers on its
	metatable, which the Chapter_*.luau files use to turn a chapter's spec into whole cards.

	THE CAMPAIGN. Twelve chapters of a Hunter's own life, two to a Gate rank, E to S. Chapter n
	is of tier ceil(n / 2) (1 E .. 6 S), and a Hunter plays the chapters of every tier up to one
	above their own rank (the Association never sends anyone more than one rank above their
	licence): an E-rank's campaign is four chapters long, a D-rank's six, a C's eight, a B's ten,
	an A's and an S's all twelve. Rank is fixed at awakening (canon), so where a Hunter's rank
	stops, the campaign closes with a coda (Chapter_Coda.luau): how the rest of it came out, told
	by the people who went on.

	A CHAPTER is a handful of cards, each `once`, keyed "open", "raid", "won", ... :
		open    comes by itself (always, with a chance a year) once the chapter before it is done,
		        the Hunter is old enough and of a rank that may play its tier: who asks, why this
		        Gate matters, and a choice of how to go about it (flags later chapters read)
		raid    the Gate: a GO IN choice (`go`, the Gate's halls, the boss, and `story`: the walked
		        dungeon is StoryDungeons[<chapter id>]) with real won / lost / pulled-out results,
		        and the other ways to be there (the collection team, holding the entrance)
		...     what came of it, by how it went and what was chosen before; one of them is `done`
	A result's `next = "<key>"` moves the chapter on: it sets hc_at_<n>_<key> and triggers that
	card at once (weight 0: a follow-up is never drawn by itself, and waits on its hc_at_ flag).
	`done = true` closes the chapter (hc_done_<n>), and the next chapter's opener waits on it.
	SIDE cards (C.side) are a chapter's echoes: a year or so after it, while the next one hasn't
	begun, if the life has the people they're about (a mother, a father, the partner alive).

	WORLD LINES. Canon's story ends at Gate Year 12 (the war, then the rewritten world). A
	chapter can come in Gate Years 3 to 11 on the canon line (the first is "years after" the
	Wren Team was lost, in Gate Year 2; the war year has none), and from Gate Year 13 on the kept
	world line (world_line_kept: NOT canon), where every card is a twin, id "<id>_k", whose text
	ends "(non-canon)". The two share one seen-flag (hc_seen_<n>_<key>): only one is ever shown.
	Nothing comes in the rewritten world but its own coda card.

	THE PEOPLE (all ORIGINAL; their profiles are in Interactions.luau's cast, ids npc_sg_hc_*):
		Doyeon Maeng      the Association's probation instructor, a Ranger who stopped: the Wren
		                  Team's eighth member, who didn't go in that day          (mentor)
		Ujin Seong        a rookie Tanker on the same probation raid as you         (your party)
		Taeri Dokgo       the spear prodigy the big guilds fought over              (rival)
		Areum Seonu       vice-master of the Kestrel Guild, the guild that wants you
		Hyeongjun Seonu   the Kestrel Guild's master, the Wren leader's brother
		Jiwon Seonu       the Wren Team's leader
	Your own family is the life's own: a side card asks for a living mother or father.

	VOCABULARY. Health and MP; no coins, heads or clashes in anything a player reads; no named
	ways of fighting; nobody is hurt on the page in any detail. tests/chapters_check.luau holds
	all of it, and walks lives through the chapters in order.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))

local C = {}

C.LAST_CANON_YEAR = 11 -- (Gate Year 12 is the war: no chapter starts in it)
C.FIRST_KEPT_YEAR = 13
C.FIRST_YEAR = 3 -- (the Wren Team was lost in Gate Year 2: the first chapter is years after)
C.NON_CANON = " (non-canon)"
C.CHAPTERS = 12
-- the chapters are the story of a Korean city's Hunters (the Kestrel Guild is a Korean guild):
-- a life elsewhere meets them if it comes home
C.KOREA = { "seoul_gangnam", "seoul_mapo", "seoul_guro", "incheon", "busan", "gwangju", "daegu", "jeju" }
C.FORMS = { "hunter_e", "hunter_d", "hunter_c", "hunter_b", "hunter_a", "hunter_s" }
C.LETTER = { "e", "d", "c", "b", "a", "s" }
C.RANK = { "E", "D", "C", "B", "A", "S" }
-- what a Gate of each rank pays (million won), as Incidents.luau's raids do
C.PAY = { { 1, 3 }, { 3, 9 }, { 10, 30 }, { 40, 120 }, { 200, 600 }, { 2000, 8000 } }
C.HURT = K.hurt

-- the people (Interactions.luau's cast)
C.CAST = {
	doyeon = { id = "npc_sg_hc_doyeon_maeng", name = "Doyeon Maeng", first = "Doyeon" },
	ujin = { id = "npc_sg_hc_ujin_seong", name = "Ujin Seong", first = "Ujin" },
	taeri = { id = "npc_sg_hc_taeri_dokgo", name = "Taeri Dokgo", first = "Taeri" },
	areum = { id = "npc_sg_hc_areum_seonu", name = "Areum Seonu", first = "Areum" },
	hyeongjun = { id = "npc_sg_hc_hyeongjun_seonu", name = "Hyeongjun Seonu", first = "Hyeongjun" },
	jiwon = { id = "npc_sg_hc_jiwon_seonu", name = "Jiwon Seonu", first = "Jiwon" },
}

-- every card made, by id; every chapter, by number; the side cards; the codas
C.made = {}
C.chapters = {}
C.sides = {}

local deepCopy = K.copy

local function addFlag(list: { string }?, f: string): { string }
	local out = list or {}
	if not table.find(out, f) then
		table.insert(out, f)
	end
	return out
end
C.addFlag = addFlag

function C.id(n: number, key: string): string
	return string.format("hc_%02d_%s", n, key)
end
function C.storyId(n: number): string
	return string.format("hc_%02d", n)
end
function C.tierOf(n: number): number
	return math.clamp(math.ceil(n / 2), 1, 6)
end
-- the ranks that may play a tier: its own rank and above, and one rank under it
function C.formsFor(tier: number): { string }
	local out = {}
	for r = math.max(1, tier - 1), 6 do
		table.insert(out, C.FORMS[r])
	end
	return out
end
-- the last chapter a Hunter of rank r (1..6) can play
function C.lastFor(r: number): number
	return 2 * math.min(r + 1, 6)
end

-- ── what a fight on a chapter card is ────────────────────────────────────────
-- the Gate's own monsters at the chapter's rank (the GO IN choice's fallback, and the party's)
function C.monster(r: number, f: number?, foe: string?): any
	local m = K.monster(r, f, foe)
	m.boss = true
	m.party = { rank = r, kind = "raid" }
	return m
end
-- a test of a stat against the situation, with the party there (Incidents.luau's scale)
function C.check(stat: string, r: number, base: number, foe: string, kind: string?): any
	return { stat = stat, foe = foe, coins = 1 + math.floor(r / 3), base = base, coinPower = 2 + math.floor(r / 2), fixed = true, party = { rank = r, kind = kind or "raid" } }
end
-- a test of a stat against a person (no party)
function C.talk(stat: string, base: number, foe: string): any
	return { stat = stat, foe = foe, coins = 2, base = base, coinPower = 3, fixed = true }
end
function C.share(r: number, f: number): { number }
	local p = C.PAY[r]
	return { math.max(1, math.floor(p[1] * f)), math.max(1, math.floor(p[2] * f)) }
end

--[[ the way into the chapter's Gate:
	g = { n, label, hint, halls (how many rooms of halls before the boss, default 2), boss (a
	      Bosses.luau id), stageName (what the halls' monsters are called in the fallback), f (how
	      hard, against the rank's ordinary monsters: default 0.95), foe, win, lose, fled }
	win/lose/fled are results (next = "<key>" moves the chapter on). ]]
function C.goIn(g: any): any
	local n = g.n
	local r = C.tierOf(n)
	local halls = {}
	for _ = 1, (g.halls or 2) do
		table.insert(halls, "halls_" .. C.LETTER[r])
	end
	return {
		label = g.label or "Go in",
		hint = g.hint,
		requires = g.requires,
		go = true,
		halls = halls,
		battle = g.boss,
		stageName = g.stageName,
		story = C.storyId(n),
		clash = C.monster(r, g.f or 0.95, g.foe),
		win = g.win,
		lose = g.lose,
		fled = g.fled,
	}
end

-- ── results ────────────────────────────────────────────────────────────────
-- r.next = "<key>"   the chapter's next card (hc_at_ flag + trigger)
-- r.done = true      the chapter is over (hc_done_<n>)
-- r.meet = { who = "doyeon", kind, bond, age }: they come into your life (met_<id>)
local function fixResult(r: any, n: number, seen: string, twin: boolean, where: string): any
	if type(r) ~= "table" then
		return r
	end
	local out = deepCopy(r)
	out.setFlags = addFlag(out.setFlags, seen)
	if out["next"] ~= nil then
		local key = out["next"]
		out.setFlags = addFlag(out.setFlags, "hc_at_" .. n .. "_" .. key)
		out.trigger = C.id(n, key) .. (if twin then "_k" else "")
		out["next"] = nil
	end
	if out.done then
		out.setFlags = addFlag(out.setFlags, "hc_done_" .. n)
		out.clearFlags = addFlag(out.clearFlags, "hc_on_" .. n)
		out.done = nil
	end
	if out.meet then
		local m = out.meet
		local who = C.CAST[m.who]
		if not who then
			error("Chapter_Kit: " .. where .. " meets '" .. tostring(m.who) .. "', who isn't in the cast", 0)
		end
		out.addRelation = { kind = m.kind or "friend", name = who.name, bond = m.bond or 36, age = m.age, roster = who.id }
		out.setFlags = addFlag(out.setFlags, "met_" .. who.id)
		out.meet = nil
	end
	return out
end

local function fixChoices(choices: any, n: number, seen: string, twin: boolean, where: string): any
	if choices == nil then
		return nil
	end
	local out = {}
	for i, c in choices do
		local nc = deepCopy(c)
		for _, k in { "result", "win", "lose", "fled" } do
			nc[k] = fixResult(nc[k], n, seen, twin, where .. "#" .. i .. " " .. k)
		end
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
	return text .. tail
end

-- one card, made twice: the canon years (3..11) and the kept world line (13 on)
local function twins(base: any, n: number, key: string): { any }
	local out = {}
	local seen = "hc_seen_" .. n .. "_" .. key
	for _, twin in { false, true } do
		local e = deepCopy(base)
		local w = e.when or {}
		w.notFlags = addFlag(w.notFlags, "world_rewritten")
		w.notFlags = addFlag(w.notFlags, seen)
		if twin then
			e.id = base.id .. "_k"
			e.text = appendText(e.text, C.NON_CANON)
			w.minYear = math.max(C.FIRST_KEPT_YEAR, w.minYear or 0)
			if w.maxYear and w.maxYear <= C.LAST_CANON_YEAR + 1 then
				w.maxYear = nil
			end
			w.flags = addFlag(w.flags, "world_line_kept")
		else
			w.minYear = math.max(C.FIRST_YEAR, w.minYear or 0)
			w.maxYear = math.min(w.maxYear or C.LAST_CANON_YEAR, C.LAST_CANON_YEAR)
		end
		e.when = w
		e.choices = fixChoices(base.choices, n, seen, twin, e.id)
		e.result = fixResult(base.result, n, seen, twin, e.id)
		if C.made[e.id] then
			error("Chapter_Kit: duplicate card id '" .. e.id .. "'", 0)
		end
		if (w.minYear or 0) <= (w.maxYear or math.huge) then
			C.made[e.id] = e
			table.insert(out, e)
		end
	end
	return out
end

local function card(n: number, spec: any, when: any): any
	return {
		id = C.id(n, spec.key),
		title = spec.title,
		text = spec.text,
		dialogue = deepCopy(spec.dialogue),
		art = spec.art,
		tags = spec.tags or { "story" },
		codex = spec.codex,
		once = true,
		always = true,
		weight = 1,
		when = when,
		choices = spec.choices,
		result = spec.result,
	}
end

--[[ a chapter: spec = {
	n, title (the chapter's name, for the docs and the tests), minAge,
	after = the flag its opener waits on (default hc_done_<n-1>; chapter 1: "licensed"),
	when = more of the opener's conditions, chance (the opener's chance a year, default 0.6),
	cards = { { key = "open", ... }, { key = "raid", ... }, ... } } ]]
function C.chapter(spec: any): { any }
	local n = spec.n
	local tier = C.tierOf(n)
	local info = { n = n, tier = tier, title = spec.title, story = C.storyId(n), keys = {}, opener = C.id(n, "open") }
	C.chapters[n] = info
	local out = {}
	for _, cs in spec.cards do
		table.insert(info.keys, cs.key)
		local w
		if cs.key == "open" then
			w = deepCopy(spec.when or {})
			w.flags = addFlag(w.flags, spec.after or (if n == 1 then "licensed" else "hc_done_" .. (n - 1)))
			w.form = C.formsFor(tier)
			w.district = w.district or C.KOREA
			w.minAge = spec.minAge or 17
			w.chance = spec.chance or 0.6
			w.notFlags = addFlag(w.notFlags, "hc_told")
			w.notFlags = addFlag(w.notFlags, "hc_on_" .. n)
		else
			w = { flags = { "hc_at_" .. n .. "_" .. cs.key } }
		end
		local e = card(n, cs, w)
		if n == 1 and cs.key == "open" then
			e.rests = 1 -- (the Kestrel Guild's story isn't the next life's too: that one is told something else)
		end
		if cs.key ~= "open" then
			-- (a follow-up: only ever triggered by the card before it, never drawn)
			e.always = nil
			e.weight = 0
		end
		if cs.key == "open" then
			-- (the opener starts the chapter)
			e.choices = deepCopy(e.choices)
			for _, c in e.choices or {} do
				for _, k in { "result", "win", "lose" } do
					if c[k] then
						c[k].setFlags = addFlag(c[k].setFlags, "hc_on_" .. n)
					end
				end
			end
			if e.result then
				e.result = deepCopy(e.result)
				e.result.setFlags = addFlag(e.result.setFlags, "hc_on_" .. n)
			end
		end
		for _, t in twins(e, n, cs.key) do
			table.insert(out, t)
		end
	end
	return out
end

--[[ a chapter's side card: an echo of it, a year or so later, before the next one begins.
	s = { n (the chapter it follows), key, title, text, when (more conditions: hasRelation...),
	      chance (default 0.6), choices | result, dialogue } ]]
function C.side(s: any): { any }
	local n = s.n
	local w = deepCopy(s.when or {})
	w.flags = addFlag(w.flags, "hc_done_" .. n)
	if n < C.CHAPTERS then
		w.notFlags = addFlag(w.notFlags, "hc_on_" .. (n + 1))
		w.notFlags = addFlag(w.notFlags, "hc_done_" .. (n + 1))
	end
	w.notFlags = addFlag(w.notFlags, "hc_told") -- (the Wren Team is home: nobody's waiting for them any more)
	w.chance = s.chance or 0.6
	w.district = w.district or C.KOREA
	local e = card(n, s, w)
	table.insert(C.sides, { n = n, id = e.id })
	return twins(e, n, s.key)
end

--[[ a coda: a card that closes the campaign (Chapter_Coda.luau). Keyed hc_coda_<key>; `era`
	"gates" (both world lines, twinned) or "rewritten" (the rewritten world only, no twin). ]]
C.codas = {}
function C.coda(s: any): { any }
	local id = "hc_coda_" .. s.key
	local seen = "hc_seen_0_coda_" .. s.key -- (the same flag twins() gives a coda)
	local w = deepCopy(s.when or {})
	w.chance = s.chance or 0.5
	local e = {
		id = id, title = s.title, text = s.text, dialogue = deepCopy(s.dialogue), tags = s.tags or { "story" },
		codex = s.codex, once = true, always = true, weight = 1, when = w, choices = s.choices, result = s.result,
	}
	table.insert(C.codas, id)
	if s.era == "rewritten" then
		w.flags = addFlag(w.flags, "world_rewritten")
		w.notFlags = addFlag(w.notFlags, seen)
		e.choices = fixChoices(s.choices, 0, seen, false, id)
		e.result = fixResult(s.result, 0, seen, false, id)
		C.made[id] = e
		return { e }
	end
	local out = {}
	for _, t in twins(e, 0, "coda_" .. s.key) do
		table.insert(out, t)
	end
	return out
end

-- several makers' output, one list
function C.join(...: any): { any }
	local out = {}
	for _, part in { ... } do
		for _, e in part do
			table.insert(out, e)
		end
	end
	return out
end

return setmetatable({}, { __index = C })
