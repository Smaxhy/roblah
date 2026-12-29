--[[
	WHAT DOES A LIFE READ LIKE? Plays BitLeveling lives headlessly (tests/variety_lib.luau: the
	real engine, a casual player at the keys) and writes each one out as a story: every card in
	order with its words, the choice taken and what the log said, then the fate. On top of that
	it counts what a story needs:

	  cards        how many a life is shown, by act (childhood, awakening years, the climb, the
	               peak, the legacy) and by kind
	  spine        the life's question (Spine.luau), where it was asked, tested, pressed and
	               answered; which arcs each act dealt and how far each got
	  callbacks    cards that name an earlier choice (a card whose `when` needs a flag an
	               earlier choice of this life set)
	  fates        how the lives ended, and how many were foreshadowed
	  top cards    the cards most lives see (the main path), with their words and lengths

		lune run tools/story_audit -- --lives 30 --out DIR [--seed 9100] [--dump 12] [--top 150]

	Writes life_<n>.txt (the first --dump lives), summary.txt, top_cards.txt and numbers.json.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local V = require("../tests/variety_lib")

local args: any = {}
do
	local i = 1
	while i <= #process.args do
		local a = process.args[i]
		if string.sub(a, 1, 2) == "--" then
			local v = process.args[i + 1]
			if v == nil or string.sub(v, 1, 2) == "--" then
				args[string.sub(a, 3)] = true
			else
				args[string.sub(a, 3)] = v
				i += 1
			end
		end
		i += 1
	end
end
local LIVES = tonumber(args.lives) or 30
local DUMP = tonumber(args.dump) or 12
local TOP = tonumber(args.top) or 150
local SEED = tonumber(args.seed) or 9100
local OUT = if type(args.out) == "string" then args.out else "tools/story_out"
fs.writeDir(OUT)

local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack

-- every flag a card's choices can set, so a later card's `when.flags` can be traced back
local setsFlag: { [string]: { [string]: boolean } } = {}
local function noteFlags(evId: string, r: any)
	if type(r) ~= "table" then
		return
	end
	for _, f in r.setFlags or {} do
		setsFlag[f] = setsFlag[f] or {}
		setsFlag[f][evId] = true
	end
end
for _, e in pack.events do
	noteFlags(e.id, e.result)
	for _, c in e.choices or {} do
		noteFlags(e.id, c.result)
		noteFlags(e.id, c.win)
		noteFlags(e.id, c.lose)
		noteFlags(e.id, c.fled)
	end
end

local ACTS = { { "childhood", 0, 12 }, { "awakening", 13, 21 }, { "climb", 22, 35 }, { "peak", 36, 55 }, { "legacy", 56, 200 } }
local function actOf(age: number): string
	for _, a in ACTS do
		if age >= a[2] and age <= a[3] then
			return a[1]
		end
	end
	return "legacy"
end

-- a recorder richer than variety_lib's: the words as shown, the choice, the log
local stories: { [any]: any } = {}
do
	local setActor = sim.setActor
	sim.setActor = function(self: any, life: any, event: any)
		local st = stories[life]
		if st then
			table.insert(st.cards, { id = event.id, age = life.age, source = event.source, logAt = #life.log })
		end
		return setActor(self, life, event)
	end
	local choose = sim.choose
	sim.choose = function(self: any, life: any, index: number, approach: any)
		local st = stories[life]
		local card = st and st.cards[#st.cards]
		if st and card and life.pending == card.id and card.title == nil then
			local v = self:view(life)
			local p = v.pending
			if p then
				card.title, card.text = p.title, p.text
				card.nChoices = #(p.choices or {})
				for _, c in p.choices or {} do
					if c.index == index then
						card.choice = c.label
					end
				end
			end
		end
		return choose(self, life, index, approach)
	end
end

local function logText(entry: any): string
	if type(entry) == "string" then
		return entry
	elseif type(entry) == "table" then
		return tostring(entry.text or entry.log or entry[1] or "")
	end
	return ""
end

local lives = {}
local topCount: { [string]: number } = {}
local fateCount: { [string]: number } = {}
local t0 = os.clock()
for n = 1, LIVES do
	local data = V.newProfile(nil)
	local life = V.startLife(ctx, data, SEED + n * 17, nil)
	local st = { cards = {} }
	stories[life] = st
	local rec = V.playLife(ctx, life, SEED * 3 + n, nil)
	stories[life] = nil
	V.recordDeath(ctx, data, life)
	-- what each card logged: the log lines between it and the next card
	for i, c in st.cards do
		local nextAt = if st.cards[i + 1] then st.cards[i + 1].logAt else #life.log
		local said = {}
		for k = c.logAt + 1, math.min(nextAt, c.logAt + 3) do
			local s = logText(life.log[k])
			if s ~= "" then
				table.insert(said, s)
			end
		end
		c.said = said
		local ev = sim.eventsById[c.id]
		if c.title == nil and ev then
			c.title = if type(ev.title) == "string" then ev.title else nil
			c.text = if type(ev.text) == "string" then ev.text else (type(ev.text) == "table" and ev.text[1] or nil)
		end
	end
	-- callbacks: a card whose `when` needs a flag that an EARLIER card of this life could set
	local seenIds: { [string]: number } = {}
	local callbacks = 0
	local byAct: { [string]: number } = {}
	for i, c in st.cards do
		local ev = sim.eventsById[c.id]
		local w = ev and ev.when
		if w and type(w.flags) == "table" then
			for _, f in w.flags do
				local from = if f == "world_line_kept" or f == "world_rewritten" then nil else setsFlag[f]
				if from then
					for id in from do
						if seenIds[id] and seenIds[id] < i and id ~= c.id then
							c.callback = id
						end
					end
				end
			end
		end
		if c.callback then
			callbacks += 1
		end
		seenIds[c.id] = seenIds[c.id] or i
		byAct[actOf(c.age)] = (byAct[actOf(c.age)] or 0) + 1
	end
	local seenOnce = {}
	for _, c in st.cards do
		if not seenOnce[c.id] then
			seenOnce[c.id] = true
			local base = string.gsub(c.id, "_k$", "")
			topCount[base] = (topCount[base] or 0) + 1
		end
	end
	local fate = rec.fate or "alive"
	fateCount[fate] = (fateCount[fate] or 0) + 1
	local flags = life.flags or {}
	local info = {
		n = n, name = life.first .. " " .. life.last, age = life.age, cause = life.cause, fate = fate,
		born = life.bornYear, city = life.district, origin = life.origin, cards = #st.cards, callbacks = callbacks, byAct = byAct,
		awakened = flags.awakened == true or flags.hunter == true or (life.career ~= nil and string.sub(tostring(life.career), 1, 7) == "hunter_"),
		career = life.career, beginning = rec.beginning, sagas = rec.sagas, storiesOpened = #rec.stories, chapters = #rec.chapters, met = #rec.met,
	}
	-- the spine and the arcs, when the pack has them (Story.luau writes life.spine)
	local story = (pack :: any).story
	if type(life.spine) == "table" then
		info.spine = life.spine.q
		info.acts = {}
		for n = 1, 5 do
			info.acts[n] = life.spine.acts[n] or "-"
		end
		info.verdict = story and story.verdict(life) or nil
		info.epilogue = story and story.epilogue(sim, life) or nil
	end
	local arcFlags = {}
	for f in flags do
		if string.sub(f, 1, 4) == "arc_" or string.match(f, "^sp_%a+$") or string.match(f, "^sp_%a+_[ab]$") or string.sub(f, 1, 5) == "sp_q_" then
			table.insert(arcFlags, f)
		end
	end
	table.sort(arcFlags)
	info.arcFlags = arcFlags
	table.insert(lives, info)
	if n <= DUMP then
		local out = {}
		table.insert(out, string.format("LIFE %d: %s, born Gate Year %s in %s (%s family). Beginning: %s", n, info.name, tostring(info.born), tostring(info.city), tostring(info.origin), tostring(info.beginning)))
		local lastAct = ""
		for _, c in st.cards do
			local act = actOf(c.age)
			if act ~= lastAct then
				table.insert(out, "")
				table.insert(out, "== " .. string.upper(act) .. " ==")
				lastAct = act
			end
			local text = tostring(c.text or "")
			if #text > 330 then
				text = string.sub(text, 1, 330) .. "..."
			end
			table.insert(out, string.format("[%d] %s (%s)%s", c.age, tostring(c.title or "?"), c.id, if c.callback then "  <- " .. c.callback else ""))
			table.insert(out, "    " .. text)
			if c.choice then
				table.insert(out, "    > " .. tostring(c.choice))
			end
			for _, s in c.said do
				table.insert(out, "    = " .. s)
			end
		end
		table.insert(out, "")
		table.insert(out, string.format("ENDING at %d: %s. FATE: %s", life.age, tostring(life.cause), fate))
		for _, line in info.epilogue or {} do
			table.insert(out, "EPILOGUE: " .. line)
		end
		table.insert(out, "flags: " .. table.concat(arcFlags, " "))
		fs.writeFile(OUT .. "/life_" .. n .. ".txt", table.concat(out, "\n"))
	end
end

-- ── the summary ────────────────────────────────────────────────────────────
local S: { string } = {}
local function say(s: string)
	table.insert(S, s)
end
local function mean(key: string): number
	local t = 0
	for _, l in lives do
		t += (l :: any)[key] or 0
	end
	return t / math.max(1, #lives)
end
say(string.format("%d lives in %.0fs", #lives, os.clock() - t0))
say(string.format("cards a life: %.1f   callbacks a life: %.1f   roster people met: %.1f   stories opened: %.1f   chapters cards: %.1f", mean("cards"), mean("callbacks"), mean("met"), mean("storiesOpened"), mean("chapters")))
local awakened, ages = 0, 0
for _, l in lives do
	if l.awakened then
		awakened += 1
	end
	ages += l.age
end
say(string.format("awakened: %d of %d   mean age at the end: %.1f", awakened, #lives, ages / #lives))
for _, a in ACTS do
	local t, reach = 0, 0
	for _, l in lives do
		t += l.byAct[a[1]] or 0
		if l.age >= a[2] then
			reach += 1
		end
	end
	say(string.format("  act %-10s ages %3d-%-3d  lives reaching it: %2d   cards a life (of those): %.1f", a[1], a[2], a[3], reach, t / math.max(1, reach)))
end
say("")
say("FATES")
local fl = {}
for f, n in fateCount do
	table.insert(fl, { f, n })
end
table.sort(fl, function(a, b)
	return a[2] > b[2]
end)
for _, f in fl do
	say(string.format("  %-28s %d", f[1], f[2]))
end
say("")
say("ARC AND SPINE FLAGS (lives with each)")
local af: { [string]: number } = {}
for _, l in lives do
	for _, f in l.arcFlags do
		af[f] = (af[f] or 0) + 1
	end
end
local afl = {}
for f, n in af do
	table.insert(afl, { f, n })
end
table.sort(afl, function(a, b)
	return a[1] < b[1]
end)
for _, f in afl do
	say(string.format("  %-44s %d", f[1], f[2]))
end
say("")
say("LIVES")
for _, l in lives do
	say(string.format("  %2d %-20s age %3d  %-7s cards %3d  cb %2d  fate %-22s spine %-8s %-5s arcs %s", l.n, l.name, l.age, if l.awakened then "hunter" else "no rank", l.cards, l.callbacks, l.fate, tostring(l.spine or "-"), tostring(l.verdict or "-"), table.concat(l.acts or {}, ",")))
end
fs.writeFile(OUT .. "/summary.txt", table.concat(S, "\n"))

-- the main path: the cards most lives see
local tl = {}
for id, n in topCount do
	table.insert(tl, { id, n })
end
table.sort(tl, function(a, b)
	if a[2] ~= b[2] then
		return a[2] > b[2]
	end
	return a[1] < b[1]
end)
local T: { string } = {}
for i = 1, math.min(TOP, #tl) do
	local id, n = tl[i][1], tl[i][2]
	local ev = sim.eventsById[id] or sim.eventsById[id .. "_k"]
	local text = ev and (if type(ev.text) == "string" then ev.text else (type(ev.text) == "table" and tostring(ev.text[1]) or "")) or ""
	local nc = ev and ev.choices and #ev.choices or 0
	table.insert(T, string.format("%3d. %2d/%d  %-34s [%s] %d choices, %d chars\n       %s: %s", i, n, #lives, id, tostring(ev and ev.source), nc, #text, tostring(ev and ev.title), text))
end
fs.writeFile(OUT .. "/top_cards.txt", table.concat(T, "\n"))
fs.writeFile(OUT .. "/numbers.json", serde.encode("json", { lives = lives, fates = fateCount, flags = af }, true))
print(table.concat(S, "\n"))
