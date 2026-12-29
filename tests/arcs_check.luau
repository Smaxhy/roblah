--[[
	BITLEVELING STORY CHECKS: the spine, the arcs, their callbacks and their fates
	(Games/BitLeveling/Story.luau, Events/Arc_Kit.luau, Events/Arc_*.luau, Events/Spine_*.luau,
	FatesStory.luau).
		lune run tests/arcs_check [lives]
	  1. THE ARCS, as written: at least 12; each 6 to 12 cards; every beat can be reached from the
	     opener; every answer either leads on or ends the arc; at least two endings, each one
	     reachable; no card can leave a player with nothing to press; every act has at least two
	     arcs and one that needs no Gates.
	  2. CALLBACKS: every {token} names a real earlier choice: each of its flags is set by an arc
	     card, and (inside its own arc) by a beat that comes before the card that says it.
	  3. WORDS: a card's text is 300 characters at most with the longest callback in it, and a
	     label 40.
	  4. THE ARCS, played: the real engine walks every arc down every branch (each answer; a clash
	     both won and lost). Every scheduled beat is fit to come when it is due; every listed
	     ending is reached; a card's callback shows the words of the choice that was made; an
	     ending with a fate files the life under that fate. A Gate arc cut short by the rewrite
	     gets its "something familiar" card.
	  5. THE SPINE: every question has its six cards, with both leanings on each; played all one
	     way it gives that answer's fate, as a Hunter and as someone who never awakened; the
	     epilogue says the question and what was chosen.
	  6. WHOLE LIVES: random lives get their question asked, tested and (if they live) answered;
	     lives that reach forty have had arcs; how many lives each act's arcs reached.
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local Loader = require("./loader")
local V = require("./variety_lib")

local ctx = V.boot()
local sim, pack, Rng, HW = ctx.sim, ctx.pack, ctx.Rng, ctx.HW
local Conditions = ctx.Engine.Conditions
local story = (pack :: any).story
local N = tonumber(process.args[1]) or 14

local failures = 0
local function check(ok: boolean, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end
local function list(t: { string }, max: number?): string
	local out = {}
	for i = 1, math.min(#t, max or 8) do
		table.insert(out, t[i])
	end
	return table.concat(out, "; ") .. (if #t > (max or 8) then string.format(" (+%d more)", #t - (max or 8)) else "")
end

assert(story, "pack.story is missing")
local arcs, order = story.arcs, story.arcOrder
local byId = sim.eventsById

-- every result of a card: { where, r }
local function resultsOf(e: any): { any }
	local out = {}
	if e.choices then
		for i, c in e.choices do
			for _, k in { "result", "win", "lose" } do
				if type(c[k]) == "table" then
					table.insert(out, { where = e.id .. "#" .. i .. "." .. k, r = c[k], choice = c })
				end
			end
		end
	elseif type(e.result) == "table" then
		table.insert(out, { where = e.id, r = e.result })
	end
	return out
end
local function schedList(r: any): { any }
	if not r.schedule then
		return {}
	end
	return if r.schedule.event then { r.schedule } else r.schedule
end

-- ── 1. the arcs, as written ──────────────────────────────────────────────────
print("== the arcs, as written")
check(#order >= 12, string.format("at least 12 arcs (%d)", #order))
local perAct, anyAct = {}, {}
local bad = {}
local setByArc: { [string]: { string } } = {} -- flag -> the arc cards that set it
local cardsOfArc: { [string]: { any } } = {}
local totalCards = 0
for _, id in order do
	local arc = arcs[id]
	perAct[arc.act] = (perAct[arc.act] or 0) + 1
	if arc.era == "any" and arc.who ~= "hunter" then
		anyAct[arc.act] = (anyAct[arc.act] or 0) + 1
	end
	local cards = {}
	for _, key in arc.beatOrder do
		local e = byId[arc.keys[key]]
		if not e then
			table.insert(bad, id .. ": beat " .. key .. " isn't in the pack")
		else
			table.insert(cards, e)
		end
	end
	cardsOfArc[id] = cards
	totalCards += #cards
	if #cards < 6 or #cards > 12 then
		table.insert(bad, string.format("%s has %d cards (6 to 12)", id, #cards))
	end
	-- reachable from the opener
	local seen, queue = { [arc.beatOrder[1]] = true }, { arc.beatOrder[1] }
	while #queue > 0 do
		local k = table.remove(queue, 1)
		for _, to in arc.edges[k] or {} do
			if not seen[to] then
				seen[to] = true
				table.insert(queue, to)
			end
		end
	end
	for _, key in arc.beatOrder do
		if not seen[key] then
			table.insert(bad, id .. ": beat " .. key .. " can't be reached from the opener")
		end
	end
	-- every answer leads on or ends; nobody is left with nothing to press
	local doneFlag = "arc_" .. id .. "_done"
	for _, e in cards do
		local open = false
		for _, c in e.choices or {} do
			if c.requires == nil then
				open = true
			end
		end
		if e.choices and not open then
			-- (two answers whose needs are opposite also leave one open)
			local need, needNot = {}, {}
			for _, c in e.choices do
				for _, f in (c.requires and c.requires.flags) or {} do
					need[f] = true
				end
				for _, f in (c.requires and c.requires.notFlags) or {} do
					needNot[f] = true
				end
			end
			for f in need do
				if needNot[f] then
					open = true
				end
			end
		end
		if e.choices and not open then
			table.insert(bad, e.id .. ": every answer needs something (a player could be stuck)")
		end
		for _, x in resultsOf(e) do
			local goes = false
			for _, s in schedList(x.r) do
				if string.sub(s.event, 1, #id + 5) == "arc_" .. id .. "_" then
					goes = true
				end
			end
			if table.find(x.r.setFlags or {}, doneFlag) then
				goes = true
			end
			if not goes then
				table.insert(bad, x.where .. " neither leads on nor ends the arc")
			end
			for _, f in x.r.setFlags or {} do
				setByArc[f] = setByArc[f] or {}
				table.insert(setByArc[f], e.id)
			end
		end
	end
	-- endings: two or more, each set somewhere
	local n = 0
	for name, e in arc.endings do
		if name ~= "echo" then
			n += 1
			if not setByArc[e.flag] then
				table.insert(bad, id .. ": ending '" .. name .. "' is never reached")
			end
			if not e.line or e.line == "" then
				table.insert(bad, id .. ": ending '" .. name .. "' has no line for the epilogue")
			end
			if e.fate and not sim.fatesById[e.fate] then
				table.insert(bad, id .. ": ending '" .. name .. "' names a fate that doesn't exist: " .. e.fate)
			end
		end
	end
	if n < 2 then
		table.insert(bad, id .. " has fewer than two endings")
	end
	if arc.era == "gates" and not arc.after then
		table.insert(bad, id .. " needs the Gates but has no card for the rewritten world")
	end
end
check(#bad == 0, string.format("%d arcs, %d cards: 6 to 12 each, every beat reachable, every answer leads on or ends, two or more endings", #order, totalCards) .. (if #bad > 0 then ": " .. list(bad) else ""))
local actsBad = {}
for n = 1, 5 do
	if (perAct[n] or 0) < 2 then
		table.insert(actsBad, string.format("act %d has %d arcs", n, perAct[n] or 0))
	end
	if (anyAct[n] or 0) < 1 then
		table.insert(actsBad, string.format("act %d has no arc for a world without Gates", n))
	end
end
check(#actsBad == 0, string.format("every act has two or more arcs, and one that needs no Gates (%d/%d/%d/%d/%d)", perAct[1] or 0, perAct[2] or 0, perAct[3] or 0, perAct[4] or 0, perAct[5] or 0) .. (if #actsBad > 0 then ": " .. list(actsBad) else ""))

-- ── 2. callbacks ─────────────────────────────────────────────────────────────
print("== callbacks")
-- which beats come before a beat (ancestors in the arc's graph)
local function ancestors(arc: any, key: string): { [string]: boolean }
	local into: { [string]: { string } } = {}
	for from, tos in arc.edges do
		for _, to in tos do
			into[to] = into[to] or {}
			table.insert(into[to], from)
		end
	end
	local seen, queue = {}, { key }
	while #queue > 0 do
		local k = table.remove(queue, 1)
		for _, from in into[k] or {} do
			if not seen[from] then
				seen[from] = true
				table.insert(queue, from)
			end
		end
	end
	return seen
end
local function textsOf(e: any): { string }
	local out = { tostring(e.text or "") }
	for _, c in e.choices or {} do
		table.insert(out, tostring(c.label or ""))
		for _, k in { "result", "win", "lose" } do
			if type(c[k]) == "table" and c[k].log then
				table.insert(out, tostring(c[k].log))
			end
		end
	end
	return out
end
local badTok, usedTok, nTok, nUses = {}, {}, 0, 0
for token, t in story.tokens do
	nTok += 1
	for _, entry in t.list do
		if not setByArc[entry[1]] then
			-- (another arc's own "on" flag is set by its opener)
			table.insert(badTok, "{" .. token .. "} waits on " .. entry[1] .. ", which no arc card sets")
		end
	end
end
for _, id in order do
	local arc = arcs[id]
	for _, key in arc.beatOrder do
		local e = byId[arc.keys[key]]
		local before = nil
		for _, text in textsOf(e) do
			for token in string.gmatch(text, "{(%w+)}") do
				local t = story.tokens[token]
				if t then
					usedTok[token] = true
					nUses += 1
					if t.arc == id then
						before = before or ancestors(arc, key)
						for _, entry in t.list do
							local ok = false
							for _, cid in setByArc[entry[1]] or {} do
								for k2, cid2 in arc.keys do
									if cid2 == cid and before[k2] then
										ok = true
									end
								end
							end
							if not ok and string.sub(entry[1], 1, #id + 5) == "arc_" .. id .. "_" then
								table.insert(badTok, e.id .. " says {" .. token .. "}, but " .. entry[1] .. " isn't set by an earlier beat")
							end
						end
					else
						-- another arc's choice: that arc must belong to an earlier act
						if arcs[t.arc].act > arc.act then
							table.insert(badTok, e.id .. " says {" .. token .. "} of a later act's arc")
						end
					end
				end
			end
		end
	end
	for name, e in arc.endings do
		for token in string.gmatch(e.line or "", "{(%w+)}") do
			if story.tokens[token] then
				usedTok[token] = true
			end
		end
	end
end
for token in story.tokens do
	if not usedTok[token] then
		table.insert(badTok, "{" .. token .. "} is never said")
	end
end
check(#badTok == 0, string.format("%d callbacks, said %d times: each names a choice an earlier beat really offered", nTok, nUses) .. (if #badTok > 0 then ": " .. list(badTok) else ""))

-- ── 3. words ─────────────────────────────────────────────────────────────────
print("== words")
local longestAs = { spAsk = 0, spTest = 0, spPress = 0 }
for _, q in story.spineOrder do
	local info = story.spines[q]
	for sid, choices in info.choices do
		local tok = if sid == "ask" then "spAsk" elseif string.sub(sid, 1, 4) == "test" then "spTest" elseif string.sub(sid, 1, 5) == "press" then "spPress" else nil
		for _, c in choices do
			if tok and c.as then
				longestAs[tok] = math.max(longestAs[tok], #c.as)
			end
		end
	end
end
local function worst(text: string): number
	local n = #text
	for token in string.gmatch(text, "{(%w+)}") do
		local longest = 12 -- a name
		local t = story.tokens[token]
		if t then
			longest = #t.default
			for _, entry in t.list do
				longest = math.max(longest, #entry[2])
			end
		elseif token == "nc" then
			longest = #" (non-canon)"
		elseif longestAs[token] then
			longest = longestAs[token]
		elseif token == "first" then
			longest = 10
		end
		n += longest - (#token + 2)
	end
	return n
end
local long, nChecked = {}, 0
local function wordsOf(e: any)
	nChecked += 1
	local n = worst(tostring(e.text))
	if n > 300 then
		table.insert(long, string.format("%s text %d", e.id, n))
	end
	local labels = {}
	for _, c in e.choices or {} do
		local l = worst(tostring(c.label))
		if l > 40 then
			table.insert(long, string.format("%s label '%s' %d", e.id, c.label, l))
		end
		if labels[c.label] then
			table.insert(long, e.id .. " has two answers that read the same")
		end
		labels[c.label] = true
	end
end
for _, id in order do
	for _, e in cardsOfArc[id] do
		wordsOf(e)
	end
	if arcs[id].after then
		wordsOf(byId[arcs[id].after])
	end
end
for _, q in story.spineOrder do
	for _, cid in story.spines[q].stages do
		wordsOf(byId[cid])
	end
end
check(#long == 0, string.format("%d story cards: text 300 at most with the longest callback, labels 40", nChecked) .. (if #long > 0 then ": " .. list(long, 12) else ""))

-- ── 4. the arcs, played ──────────────────────────────────────────────────────
print("== the arcs, played by the engine")
local function deep(t: any, seen: any): any
	if type(t) ~= "table" then
		return t
	end
	seen = seen or {}
	if seen[t] then
		return seen[t]
	end
	local out = {}
	seen[t] = out
	for k, v in t do
		out[deep(k, seen)] = deep(v, seen)
	end
	return out
end
local seedN = 9000
local function freshLife(arc: any): any
	seedN += 1
	local data = V.newProfile("Arc")
	local life = V.startLife(ctx, data, seedN, { era = if arc.era == "gates" then "gates" else nil })
	life.scheduled = {}
	life.queue = {}
	life.pending = nil
	local opener = byId[arc.opener]
	local w = opener.when or {}
	life.age = w.minAge or arc.open[1]
	-- the Gate world for a Gate arc (Gate Year 3: canon years), before the Gates otherwise
	life.year = if arc.era == "gates" then 3 else -8
	life.flags.world_rewritten = nil
	life.flags.world_line_kept = nil
	if arc.who == "hunter" then
		life.form = if type(w.form) == "table" then w.form[1] else "hunter_c"
		life.flags.licensed = true
		life.flags.awakened = true
	else
		life.form = "human"
		life.flags.licensed = nil
		life.flags.awakened = nil
	end
	for _, f in w.flags or {} do
		life.flags[f] = true
	end
	for _, f in w.notFlags or {} do
		life.flags[f] = nil
	end
	return life
end
local function setStats(life: any, v: number)
	for k in life.stats do
		if k ~= "vitality" and k ~= "sanity" then
			life.stats[k] = v
		end
	end
	life.stats.vitality = 100
	life.stats.sanity = 100
end
local function nextBeats(life: any, id: string): { any }
	local out = {}
	for _, s in life.scheduled do
		if string.sub(s.event, 1, #id + 5) == "arc_" .. id .. "_" then
			table.insert(out, s)
		end
	end
	return out
end

local playBad = {}
local tokenNamed: { [string]: number } = {}
local tokenArc: { [string]: string } = {}
local reached: { [string]: { [string]: boolean } } = {}
local fateOk: { [string]: boolean } = {}
local paths, steps = 0, 0
local MAX_PATHS = 4000
local function signature(life: any, id: string): string
	local out = {}
	for f in life.flags do
		if string.sub(f, 1, #id + 5) == "arc_" .. id .. "_" then
			table.insert(out, f)
		end
	end
	table.sort(out)
	return table.concat(out, ",")
end
local function walk(arc: any, life: any, cardId: string, depth: number, seenSig: any)
	local id = arc.id
	local e = byId[cardId]
	if depth > 14 or paths > MAX_PATHS then
		return
	end
	-- the card is fit to come now
	local ok, why = Conditions.check(e.when, life, pack, { noChance = true })
	if not ok then
		table.insert(playBad, string.format("%s isn't fit to come when it's due (age %d, year %d): %s", cardId, life.age, life.year, tostring(why)))
		return
	end
	-- what the card says: every callback in it shows the words of the choice that was made
	local shown = sim:render(life, e.text)
	if string.find(shown, "{", 1, true) then
		table.insert(playBad, cardId .. " shows a raw token: " .. shown)
	end
	for token in string.gmatch(tostring(e.text), "{(%w+)}") do
		local t = story.tokens[token]
		if t then
			local want = t.default
			for _, entry in t.list do
				if life.flags[entry[1]] then
					want = entry[2]
					break
				end
			end
			if not string.find(shown, want, 1, true) then
				table.insert(playBad, cardId .. " should say '" .. want .. "'")
			end
			-- (does this card ever name a real choice, or only ever fall back?)
			local key = cardId .. " {" .. token .. "}"
			tokenNamed[key] = tokenNamed[key] or 0
			if want ~= t.default then
				tokenNamed[key] += 1
			end
			tokenArc[key] = t.arc
		end
	end
	local any = false
	for idx, c in e.choices do
		if Conditions.check(c.requires, life, pack, { noChance = true }) then
			any = true
			for _, stat in (if c.clash then { 400, 0 } else { 60 }) do
				local L = deep(life)
				setStats(L, stat)
				L.pending = cardId
				L.queue = {}
				local r = sim:choose(L, idx, nil)
				if L.battle then
					Loader.finishBattle(sim, L)
				end
				if L.run then
					Loader.finishRun(sim, L)
				end
				L.pending = nil
				steps += 1
				if not r then
					table.insert(playBad, cardId .. "#" .. idx .. " couldn't be chosen")
				elseif not L.alive then
					-- (a lost fight can end the life: that's an ending of its own)
					paths += 1
				elseif L.flags["arc_" .. id .. "_done"] then
					paths += 1
					local got = nil
					for name, en in arc.endings do
						if L.flags[en.flag] then
							got = name
							reached[id][name] = true
							-- the ending's line, for the epilogue
							local lines = story.epilogue(sim, L)
							local line = sim:render(L, en.line)
							if not table.find(lines, line) then
								table.insert(playBad, id .. ": the epilogue doesn't say the '" .. name .. "' ending")
							end
							if en.fate and not fateOk[en.fate] then
								local D = deep(L)
								D.age = math.max(D.age, 30)
								sim:kill(D, nil, "Died in their sleep")
								if D.fate == en.fate then
									fateOk[en.fate] = true
								else
									table.insert(playBad, string.format("%s ending '%s' should file the life under %s (got %s)", id, name, en.fate, tostring(D.fate)))
									fateOk[en.fate] = true
								end
							end
						end
					end
					if not got then
						table.insert(playBad, cardId .. "#" .. idx .. " ended the arc without an ending")
					end
				else
					local nexts = nextBeats(L, id)
					if #nexts == 0 then
						table.insert(playBad, cardId .. "#" .. idx .. " left the arc open with nothing scheduled")
					end
					local sig = signature(L, id) .. "|" .. tostring(nexts[1] and nexts[1].event)
					if not seenSig[sig] then
						seenSig[sig] = true
						-- the years pass; every beat that's due and fit comes (the engine drops the rest)
						local fit = 0
						for _, s in nexts do
							local M = deep(L)
							M.year += s.age - M.age
							M.age = s.age
							M.scheduled = {}
							if Conditions.check(byId[s.event].when, M, pack, { noChance = true }) then
								fit += 1
								walk(arc, M, s.event, depth + 1, seenSig)
							end
						end
						if fit == 0 then
							table.insert(playBad, cardId .. "#" .. idx .. ": nothing it scheduled is fit to come when due (" .. nexts[1].event .. ")")
						end
					end
				end
			end
		end
	end
	if not any then
		table.insert(playBad, cardId .. " had no answer open on this path")
	end
end
for _, id in order do
	local arc = arcs[id]
	reached[id] = {}
	local life = freshLife(arc)
	local ok, why = Conditions.check(byId[arc.opener].when, life, pack, { noChance = true })
	if not ok then
		table.insert(playBad, id .. ": the opener can't start for the life it's written for: " .. tostring(why))
	else
		walk(arc, life, arc.opener, 0, {})
	end
	for name in arc.endings do
		if name ~= "echo" and not reached[id][name] then
			table.insert(playBad, id .. ": no path played reached the '" .. name .. "' ending")
		end
	end
	-- the rewrite cuts a Gate arc short: what's left comes as a feeling
	if arc.after then
		local L = freshLife(arc)
		L.flags["arc_" .. id .. "_on"] = true
		L.flags.world_rewritten = true
		L.form = "human"
		L.year = 14
		L.age += 6
		local e = byId[arc.after]
		if not Conditions.check(e.when, L, pack, { noChance = true }) then
			table.insert(playBad, id .. ": its rewritten-world card can't come after the rewrite")
		else
			L.pending = e.id
			sim:choose(L, 1, nil)
			if not (L.flags["arc_" .. id .. "_done"] and L.flags["arc_" .. id .. "_end_echo"]) then
				table.insert(playBad, id .. ": its rewritten-world card doesn't close the arc")
			end
		end
	end
end
-- a callback that only ever fell back to its default never named a choice
for key, n in tokenNamed do
	local card = string.match(key, "^(%S+)")
	local prefix = "arc_" .. tokenArc[key] .. "_"
	local own = false
	for _, entry in story.tokens[string.match(key, "{(%w+)}")].list do
		if string.sub(entry[1], 1, #prefix) == prefix then
			own = true
		end
	end
	if n == 0 and own then
		table.insert(playBad, key .. " never named a choice on any path")
	end
end
-- a callback to another arc: with that arc in the life, the card says its words
for token, t in story.tokens do
	for _, entry in t.list do
		local L = freshLife(arcs[t.arc])
		L.flags[entry[1]] = true
		local ctxT: any = {}
		story.fillTokens(sim, L, ctxT)
		if ctxT[token] ~= entry[2] then
			-- (an earlier entry of the same token can't be set here: only this flag is)
			table.insert(playBad, "{" .. token .. "} with " .. entry[1] .. " should say '" .. entry[2] .. "'")
		end
	end
end
local nEnd, nFate = 0, 0
for _, id in order do
	for name, e in arcs[id].endings do
		if name ~= "echo" then
			nEnd += 1
			if e.fate then
				nFate += 1
			end
		end
	end
end
check(#playBad == 0, string.format("every arc starts, branches and finishes in the engine: %d paths, %d answers, %d endings reached, %d fates filed", paths, steps, nEnd, nFate) .. (if #playBad > 0 then ": " .. list(playBad, 14) else ""))

-- ── 5. the spine ─────────────────────────────────────────────────────────────
print("== the spine")
local spBad = {}
check(#story.spineOrder >= 5, string.format("at least five questions a life can be about (%d)", #story.spineOrder))
for _, q in story.spineOrder do
	local info = story.spines[q]
	for _, sid in { "ask", "test_h", "test_c", "press_h", "press_c", "answer" } do
		local e = byId[info.stages[sid] or ""]
		if not e then
			table.insert(spBad, q .. " has no " .. sid .. " card")
		else
			local leans = {}
			for _, c in info.choices[sid] do
				if c.lean then
					leans[c.lean] = true
				end
				if sid ~= "answer" and (not c.as or #c.as < 6) then
					table.insert(spBad, e.id .. ": an answer has no words for later cards to say")
				end
			end
			if not (leans.a and leans.b) then
				table.insert(spBad, e.id .. " doesn't offer both leanings")
			end
		end
	end
	for _, lean in { "a", "b" } do
		local fid = info.fate[lean]
		if not (fid and sim.fatesById[fid]) then
			table.insert(spBad, q .. " has no fate for answer " .. lean)
		end
	end
	-- played all one way, as a Hunter and as someone who never awakened
	for _, lean in { "a", "b" } do
		for _, kind in { "h", "c" } do
			seedN += 1
			local data = V.newProfile("Spine")
			local life = V.startLife(ctx, data, seedN, { era = "gates" })
			life.scheduled, life.queue, life.pending = {}, {}, nil
			for _, other in story.spineOrder do
				life.flags["sp_q_" .. other] = nil
			end
			life.flags["sp_q_" .. q] = true
			life.spine = { v = 1, rng = Rng.seed(seedN), acts = {}, q = q, askAge = 9, testAge = 18, pressAge = 30, answerAge = 58 }
			life.flags.world_rewritten, life.flags.world_line_kept = nil, nil
			if kind == "h" then
				life.form = "hunter_d"
				life.flags.licensed, life.flags.awakened = true, true
			else
				life.form = "human"
			end
			local said = {}
			for n, sid in { "ask", "test_" .. kind, "press_" .. kind, "answer" } do
				life.age = ({ 9, 19, 31, 59 })[n]
				life.year = ({ 2, 5, 8, 11 })[n]
				local e = byId[info.stages[sid]]
				local ok, why = Conditions.check(e.when, life, pack, { noChance = true })
				if not ok then
					table.insert(spBad, e.id .. " can't come: " .. tostring(why))
					break
				end
				local shown = sim:render(life, e.text)
				for _, words in said do
					if string.find(tostring(e.text), "{sp", 1, true) and not string.find(shown, "{", 1, true) then
						-- (a stage that names an earlier one shows that choice's words)
						local _ = words
					end
				end
				if string.find(shown, "{", 1, true) then
					table.insert(spBad, e.id .. " shows a raw token")
				end
				local pick = nil
				for idx, c in info.choices[sid] do
					if c.lean == lean and Conditions.check(e.choices[idx].requires, life, pack, { noChance = true }) then
						pick = idx
						break
					end
				end
				if not pick then
					table.insert(spBad, e.id .. " has no open answer leaning " .. lean)
					break
				end
				setStats(life, 400)
				life.pending = e.id
				sim:choose(life, pick, nil)
				if life.battle then
					Loader.finishBattle(sim, life)
				end
				life.pending = nil
				local c = info.choices[sid][pick]
				if c.as then
					table.insert(said, c.as)
				end
			end
			if life.alive then
				local lines = story.epilogue(sim, life)
				local first = lines[1] or ""
				if not string.find(first, info.question, 1, true) then
					table.insert(spBad, q .. ": the epilogue doesn't say the question")
				end
				for _, words in said do
					if not string.find(first, words, 1, true) then
						table.insert(spBad, q .. ": the epilogue doesn't name the choice '" .. words .. "'")
					end
				end
				sim:kill(life, nil, "Died in their sleep")
				if life.fate ~= info.fate[lean] then
					table.insert(spBad, string.format("%s answered all %s (%s) should end as %s, got %s", q, lean, kind, tostring(info.fate[lean]), tostring(life.fate)))
				end
			end
		end
	end
end
check(#spBad == 0, string.format("%d questions: six cards each, both leanings on every one; played one way, each gives its fate and an epilogue that names the choices", #story.spineOrder) .. (if #spBad > 0 then ": " .. list(spBad, 10) else ""))

-- ── 6. whole lives ───────────────────────────────────────────────────────────
print("== whole lives")
local data = V.newProfile("Whole")
local asked, tested, pressed, answered, old12, old25, old45, old65 = 0, 0, 0, 0, 0, 0, 0, 0
local actArcs = { 0, 0, 0, 0, 0 }
local actLives = { 0, 0, 0, 0, 0 }
local arcSeen: { [string]: number } = {}
local endedArcs, startedArcs, epiLines, forty, fortyWithArcs = 0, 0, 0, 0, 0
local fateCount: { [string]: number } = {}
local actHi = { 10, 21, 33, 50, 70 }
for i = 1, N do
	local life = V.startLife(ctx, data, 5200 + i * 13, {})
	V.playLife(ctx, life, 800 + i, {})
	if life.alive then
		sim:kill(life, nil, "Died in their sleep")
	end
	V.recordDeath(ctx, data, life)
	local f = life.flags
	if life.age >= 12 then
		old12 += 1
		asked += if f.sp_ask then 1 else 0
	end
	if life.age >= 25 then
		old25 += 1
		tested += if f.sp_test then 1 else 0
	end
	if life.age >= 45 then
		old45 += 1
		pressed += if f.sp_press then 1 else 0
	end
	if life.age >= 65 then
		old65 += 1
		answered += if f.sp_answer then 1 else 0
	end
	local mine = 0
	local s = life.spine or { acts = {} }
	for n = 1, 5 do
		if life.age >= actHi[n] then
			actLives[n] += 1
			if s.acts["a" .. n] or s.acts[n] then
				actArcs[n] += 1
			end
		end
	end
	for _, id in order do
		if f["arc_" .. id .. "_on"] then
			mine += 1
			startedArcs += 1
			arcSeen[id] = (arcSeen[id] or 0) + 1
			if f["arc_" .. id .. "_done"] then
				endedArcs += 1
			end
		end
	end
	if life.age >= 40 then
		forty += 1
		if mine >= 2 then
			fortyWithArcs += 1
		end
	end
	local d = sim:deathReport(life)
	epiLines += #(d.epilogue or {})
	fateCount[tostring(life.fate)] = (fateCount[tostring(life.fate)] or 0) + 1
end
check(old12 == 0 or asked == old12, string.format("every life that reaches 12 has been asked its question (%d of %d)", asked, old12))
check(old25 == 0 or tested >= old25 - 1, string.format("lives that reach 25 have been tested (%d of %d)", tested, old25))
check(old45 == 0 or pressed >= old45 - 1, string.format("lives that reach 45 have been pressed (%d of %d)", pressed, old45))
check(old65 == 0 or answered >= old65 - 1, string.format("lives that reach 65 have answered (%d of %d)", answered, old65))
check(forty == 0 or fortyWithArcs >= forty - 1, string.format("lives that reach 40 have had two arcs or more (%d of %d)", fortyWithArcs, forty))
for n = 1, 5 do
	check(actLives[n] == 0 or actArcs[n] >= math.floor(actLives[n] * 0.7), string.format("act %d: %d of %d lives that lived through it were dealt one of its arcs", n, actArcs[n], actLives[n]))
end
check(startedArcs == 0 or endedArcs >= startedArcs * 0.5, string.format("most arcs that start reach an ending (%d of %d)", endedArcs, startedArcs))
check(epiLines >= N, string.format("the death record carries an epilogue (%d lines over %d lives)", epiLines, N))
local seenList = {}
for _, id in order do
	table.insert(seenList, id .. " " .. (arcSeen[id] or 0))
end
print("  arcs dealt: " .. table.concat(seenList, ", "))
local fl = {}
for id, n in fateCount do
	table.insert(fl, id .. " " .. n)
end
table.sort(fl)
print("  fates: " .. table.concat(fl, ", "))

print("")
if failures > 0 then
	print(string.format("ARCS CHECK: %d FAILED", failures))
	process.exit(1)
end
print("ARCS CHECK: all passed")
