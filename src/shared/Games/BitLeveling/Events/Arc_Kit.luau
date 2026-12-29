--[[
	THE ARC KIT (BitLeveling, ORIGINAL GAME CONTENT tooling). Holds NO cards: it returns an empty
	list (Base.build adds nothing from it) with helpers on its metatable. Events/Arc_*.luau and
	Events/Spine_*.luau use it to turn short specs into whole cards, and Story.luau (pack.story)
	reads what it registered to deal a life its story:

		Kit.arc(def)     one of the big arcs: 6 to 12 cards over years, with branches and several
		                 endings. Beats are chained with `next = "<key>"` (or { "<key>", years }, or a
		                 list of those: every one is scheduled, and each beat's own `when` decides
		                 which comes). A result's `ending = "<name>"` closes the arc.
		Kit.spine(def)   one of the questions a life can be about: asked in childhood, tested at the
		                 awakening (or at not awakening), pressed in mid-career, answered late.

	ERAS. era = "any": words with no Gates in them, good in every world (before the Gates, under
	them, and in canon's rewritten world). era = "gates": the Gate world only (Gate Year 1 on, never
	the rewritten world); the kit ends the text with {nc}, which Story.luau fills with
	" (non-canon)" on the world line that kept its Gates (Gate Year 13 on) and with nothing in
	canon's years. A beat can say its own era.

	WHO. who = "hunter" (a licensed Hunter), "civ" (never awakened) or "any": the arc's opener
	only comes to that kind of life. Later beats take whoever the life has become, unless a beat
	says `who` itself.

	FLAGS. "@word" in setFlags, clearFlags, flags and notFlags is the arc's own flag
	(arc_<id>_word). The kit sets arc_<id>_on when the arc opens, arc_<id>_done and
	arc_<id>_end_<name> when it ends, and the ending's fate flag when it has one.

	CALLBACKS. An arc's `tokens` name what the life did earlier: token = { { "@flag", "words" },
	..., "words when none is set" }. A later card writes {token} and reads the first whose flag
	is set. Every token is checked: its flags must be set by a beat of the same arc
	(tests/arcs_check.luau), so a callback always names a real earlier choice.

	CHOICES are written short: { "Label", { result } }, or { "Label", clash = ..., win = { },
	lose = { } }; `req` is the choice's requires, `hint` its hint.
]]

local K = require(script.Parent:WaitForChild("Npc_Kit"))

local Kit = {}

Kit.HUNTERS = K.HUNTERS
Kit.check = K.check
Kit.monster = K.monster
Kit.hurt = K.hurt
-- every arc: id -> { id, name, act, era, who, open = { lo, hi }, opener = id, keys = { key = id },
-- edges = { key = { key } }, endings = { name = { line, fate, flag } }, after = id? }
Kit.arcs = {}
Kit.order = {}
-- every question: id -> { id, name, question, stages = { ask = id, test_h = id, ... },
-- choices = { stage = { { flag, as, lean } } }, verdict = { a, b, mixed }, fate = { a = id, b = id } }
Kit.spines = {}
Kit.spineOrder = {}
-- callbacks: token -> { arc = id, list = { { flag, words } }, default = words }
Kit.tokens = {}
-- every card the kit made, by id
Kit.made = {}

local function copy(t: any): any
	return K.copy(t)
end
-- short names for the game's own places (Places.luau) and the stock scenes
local ART = {
	apartment = "home", gate = "hunter_site", gate_site = "hunter_site", guild_office = "hunter_office", assoc_plaza = "hunter_plaza",
	subway = "hunter_subway", training_hall = "hunter_training", rooftop = "hunter_rooftop", river = "hunter_riverside",
	market = "hunter_market", alley = "hunter_alley", city = "hunter_street",
}
local function artOf(a: any): any
	return if type(a) == "string" then (ART[a] or a) else a
end
Kit.art = artOf
local function asList(v: any): { any }
	if v == nil then
		return {}
	elseif type(v) == "table" then
		return v
	end
	return { v }
end
local function flagOf(prefix: string, f: any): any
	if type(f) == "string" and string.sub(f, 1, 1) == "@" then
		return prefix .. string.sub(f, 2)
	end
	return f
end
local function flagList(prefix: string, list: any): { string }?
	if list == nil then
		return nil
	end
	local out = {}
	for _, f in asList(list) do
		table.insert(out, flagOf(prefix, f))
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
local function fixWhen(prefix: string, w: any): any
	if w == nil then
		return {}
	end
	local out = copy(w)
	out.flags = flagList(prefix, out.flags)
	out.notFlags = flagList(prefix, out.notFlags)
	return out
end
-- the Gate world only: from the first Gates on, and never the world canon rewrote
local function gatesOnly(w: any)
	w.minYear = math.max(w.minYear or 1, 1)
	w.notFlags = addFlag(w.notFlags, "world_rewritten")
end
local function whoWhen(w: any, who: string?)
	if who == "hunter" then
		w.form = w.form or Kit.HUNTERS
		w.flags = addFlag(w.flags, "licensed")
	elseif who == "civ" then
		w.form = w.form or "human"
	end
end
local function register(out: { any }, e: any)
	if Kit.made[e.id] then
		error("Arc_Kit: duplicate card id '" .. e.id .. "'", 0)
	end
	Kit.made[e.id] = e
	table.insert(out, e)
end

-- { "Label", { result } } and { "Label", clash =, win =, lose = } -> the engine's choice
local function choiceOf(c: any): any
	local out: any = { label = c.label or c[1], hint = c.hint, requires = c.requires or c.req, clash = copy(c.clash) }
	out.result = copy(c.result or c[2])
	out.win, out.lose = copy(c.win), copy(c.lose)
	return out
end

-- ── arcs ──────────────────────────────────────────────────────────────────
--[[ def = { id, name, act (1..5), era ("any" | "gates"), who ("any" | "hunter" | "civ"),
	open = { minAge, maxAge, when = { more conditions on the opener } },
	tokens = { token = { { "@flag", "words" }, ..., "default words" } },
	endings = { name = { "the epilogue's line", fate = "fate_x" (optional) } },
	beats = { { key, title, text, choices | result, when, era, who, art, dialogue }, ... } (the
	first is the opener), after = { title, text, hello, helloLog, pass, passLog } (a gates arc's
	card for the rewritten world: something that feels familiar) } ]]
function Kit.arc(def: any): { any }
	local id = def.id
	local prefix = "arc_" .. id .. "_"
	if Kit.arcs[id] then
		error("Arc_Kit: two arcs '" .. id .. "'", 0)
	end
	local info: any = {
		id = id, name = def.name, act = def.act, era = def.era or "any", who = def.who or "any",
		open = { def.open[1], def.open[2] }, keys = {}, edges = {}, endings = {}, beatOrder = {}, tokens = {},
	}
	Kit.arcs[id] = info
	table.insert(Kit.order, id)
	for name, e in def.endings or {} do
		info.endings[name] = { line = e[1] or e.line, fate = e.fate, flag = prefix .. "end_" .. name }
	end
	for _, b in def.beats do
		if info.keys[b.key] then
			error("Arc_Kit: " .. id .. " has two beats '" .. b.key .. "'", 0)
		end
		info.keys[b.key] = "arc_" .. id .. "_" .. b.key
		info.edges[b.key] = {}
		table.insert(info.beatOrder, b.key)
	end
	info.opener = info.keys[def.beats[1].key]
	for token, list in def.tokens or {} do
		if Kit.tokens[token] then
			error("Arc_Kit: two tokens {" .. token .. "}", 0)
		end
		local t: any = { arc = id, list = {}, default = "" }
		for _, entry in list do
			if type(entry) == "string" then
				t.default = entry
			else
				table.insert(t.list, { flagOf(prefix, entry[1]), entry[2] })
			end
		end
		Kit.tokens[token] = t
		table.insert(info.tokens, token)
	end

	local function fixResult(r: any, fromKey: string, first: boolean, where: string): any
		if type(r) ~= "table" then
			return r
		end
		local out = copy(r)
		out.setFlags = flagList(prefix, out.setFlags)
		out.clearFlags = flagList(prefix, out.clearFlags)
		if first then
			out.setFlags = addFlag(out.setFlags, prefix .. "on")
		end
		if out["next"] ~= nil then
			local list = out["next"]
			if type(list) == "string" or (type(list) == "table" and type(list[1]) == "string" and type(list[2]) == "number") then
				list = { list }
			end
			local sched = if out.schedule and out.schedule.event then { out.schedule } else table.clone(asList(out.schedule))
			for _, n in list do
				local key, years = n, 1
				if type(n) == "table" then
					key, years = n[1], n[2] or 1
				end
				local to = info.keys[key]
				if not to then
					error("Arc_Kit: " .. where .. " goes on to beat '" .. tostring(key) .. "', which arc " .. id .. " doesn't have", 0)
				end
				if not table.find(info.edges[fromKey], key) then
					table.insert(info.edges[fromKey], key)
				end
				table.insert(sched, { event = to, inYears = math.max(1, years) })
			end
			out.schedule = sched
			out["next"] = nil
		end
		if out.ending ~= nil then
			local e = info.endings[out.ending]
			if not e then
				error("Arc_Kit: " .. where .. " ends in '" .. tostring(out.ending) .. "', which arc " .. id .. " doesn't list", 0)
			end
			out.setFlags = addFlag(out.setFlags, e.flag)
			out.setFlags = addFlag(out.setFlags, prefix .. "done")
			if e.fate then
				out.setFlags = addFlag(out.setFlags, e.fate)
			end
			e.from = e.from or {}
			table.insert(e.from, where)
			out.ending = nil
		end
		return out
	end

	local out = {}
	for i, b in def.beats do
		local cid = info.keys[b.key]
		local era = b.era or info.era
		local w = fixWhen(prefix, b.when)
		if i == 1 then
			for k, v in fixWhen(prefix, def.open.when) do
				if k == "flags" or k == "notFlags" then
					for _, f in v do
						w[k] = addFlag(w[k], f)
					end
				else
					w[k] = v
				end
			end
			w.minAge = w.minAge or def.open[1]
			w.maxAge = w.maxAge or def.open[2]
			w.notFlags = addFlag(w.notFlags, prefix .. "on")
			whoWhen(w, info.who)
		end
		if b.who then
			whoWhen(w, b.who)
		end
		local text = b.text
		if era == "gates" then
			gatesOnly(w)
			text = text .. "{nc}"
		end
		local e: any = {
			id = cid, title = b.title, text = text, weight = 0, once = true, takesSlot = true,
			tags = { "arc", "arc_" .. id }, when = w, art = artOf(b.art), dialogue = copy(b.dialogue), codex = b.codex,
		}
		if b.choices then
			e.choices = {}
			for n, c in b.choices do
				local nc = choiceOf(c)
				local where = cid .. "#" .. n
				nc.requires = if nc.requires then fixWhen(prefix, nc.requires) else nil
				nc.result = fixResult(nc.result, b.key, i == 1, where)
				nc.win = fixResult(nc.win, b.key, i == 1, where)
				nc.lose = fixResult(nc.lose, b.key, i == 1, where)
				table.insert(e.choices, nc)
			end
		else
			e.result = fixResult(b.result or {}, b.key, i == 1, cid)
		end
		register(out, e)
	end
	-- a gates arc that the rewrite cut short: something that feels familiar, in a world without Gates
	if def.after then
		local a = def.after
		local rid = "arc_" .. id .. "_rw"
		info.after = rid
		info.endings.echo = info.endings.echo or { line = a.line or "", flag = prefix .. "end_echo" }
		local function res(log: string, sanity: number): any
			return { sanity = sanity, log = log, setFlags = { prefix .. "end_echo", prefix .. "done" } }
		end
		register(out, {
			id = rid, title = a.title or "Something Familiar", text = a.text, weight = 0, once = true, takesSlot = true,
			tags = { "arc", "arc_" .. id, "rewritten" },
			when = { minYear = K.LAST_CANON_YEAR + 1, flags = { "world_rewritten", prefix .. "on" }, notFlags = { prefix .. "done" } },
			choices = {
				{ label = a.hello or "Stay a moment", result = res(a.helloLog or "You stayed. You couldn't have said why it mattered.", 3) },
				{ label = a.pass or "Walk on", result = res(a.passLog or "You walked on. The feeling walked with you a while.", 1) },
			},
		})
	end
	return out
end

-- ── the spine ─────────────────────────────────────────────────────────────
--[[ def = { id, name, question, ask = stage, test = { hunter = stage, civ = stage },
	press = { hunter = stage, civ = stage }, answer = stage,
	verdict = { a = line, b = line, mixed = line }, fate = { a = "fate_x", b = "fate_y" } }
	stage = { title, text, era, choices = { { "Label", { result }, as = "words", lean = "a" | "b" } } }
	`as` finishes "you ..." ("hid under the stairs"): later cards write {spAsk}, {spTest}, {spPress}. ]]
local STAGE_IDS = { "ask", "test_h", "test_c", "press_h", "press_c", "answer" }
Kit.STAGE_IDS = STAGE_IDS
function Kit.spine(def: any): { any }
	local q = def.id
	local prefix = "sp_" .. q .. "_"
	if Kit.spines[q] then
		error("Arc_Kit: two questions '" .. q .. "'", 0)
	end
	local info: any = { id = q, name = def.name, question = def.question, stages = {}, choices = {}, verdict = def.verdict, fate = def.fate or {} }
	Kit.spines[q] = info
	table.insert(Kit.spineOrder, q)
	local stages = {
		ask = def.ask, test_h = def.test.hunter, test_c = def.test.civ, press_h = def.press.hunter, press_c = def.press.civ, answer = def.answer,
	}
	local out = {}
	for _, sid in STAGE_IDS do
		local s = stages[sid]
		local cid = prefix .. sid
		local stage = (string.gsub(sid, "_[hc]$", ""))
		local w: any = { flags = { "sp_q_" .. q }, notFlags = { "sp_" .. stage } }
		local text = s.text
		if s.era == "gates" or sid == "test_h" or sid == "press_h" then
			gatesOnly(w)
			text = text .. "{nc}"
		end
		local e: any = { id = cid, title = s.title, text = text, weight = 0, once = true, takesSlot = true, tags = { "spine", "sp_" .. q }, when = w, art = artOf(s.art), choices = {} }
		info.stages[sid] = cid
		info.choices[sid] = {}
		for n, c in s.choices do
			local nc = choiceOf(c)
			local flag = prefix .. sid .. "_" .. n
			local function mark(r: any): any
				if type(r) ~= "table" then
					return r
				end
				r.setFlags = addFlag(r.setFlags, flag)
				r.setFlags = addFlag(r.setFlags, "sp_" .. stage)
				if c.lean then
					r.setFlags = addFlag(r.setFlags, "sp_" .. stage .. "_" .. c.lean)
				end
				return r
			end
			nc.result, nc.win, nc.lose = mark(nc.result), mark(nc.win), mark(nc.lose)
			table.insert(e.choices, nc)
			table.insert(info.choices[sid], { flag = flag, as = c.as, lean = c.lean, label = nc.label })
		end
		register(out, e)
	end
	return out
end

return setmetatable({}, { __index = Kit })
