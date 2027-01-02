--[[
	A LIFE'S STORY (BitLeveling, ORIGINAL GAME CONTENT): the spine and the acts. pack.story.

	THE SPINE. Every life is about one question (Events/Spine_*.luau, built by Events/Arc_Kit):
	dealt at birth, ASKED in childhood (8-11), TESTED at the awakening (a year after the licence)
	or at not awakening (17-20, when the needle doesn't move, or there is no needle), PRESSED in
	mid-career (29-38) and ANSWERED late (57-63). Each stage names what the life chose at the
	stages before ({spAsk}, {spTest}, {spPress}). Three stages answered the same way are a
	verdict (sp_verdict_a / sp_verdict_b), which a fate can wait on; anything else is "mixed".

	THE ACTS. childhood 0-12, the awakening years 13-21, the climb 22-35, the peak 36-55, the
	legacy 56 on. In each act this director deals the life ONE of the act's arcs (Events/Arc_*.luau)
	that fits who the life has become by then (a Hunter, someone who never awakened, a world
	with no Gates), leaning away from the arcs this player met in recent lives. At most two arcs
	run at once. An arc that ends leaves a line for the epilogue and, for its strong endings, a
	fate.

	THE EPILOGUE. When a life ends, the death record says what the life was about: the question
	and how it was answered at each stage, how its arcs ended, and who it changed (the roster
	people it grew close to, and the ones it lost). Engine/Report asks for it (pack.story.epilogue).

	HOOKS (small): Engine/Sim's year asks pack.story.year, and Sim:kill asks pack.story.atDeath
	(the verdict is settled before the fate is read); Engine/Report's death asks
	pack.story.epilogue; birth and tokens ride on pack.variety's own hooks (wrapped in install).
	Canon is untouched: nothing here changes a canon event, and every card that needs the Gates
	says (non-canon) after Gate Year 12, through {nc}.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local Conditions = require(Engine:WaitForChild("Conditions"))
local Arc = require(script.Parent:WaitForChild("Events"):WaitForChild("Arc_Kit"))

local Story = {}

-- the acts: the ages an act's arc can open in
Story.ACTS = {
	{ id = "childhood", name = "Childhood", lo = 0, hi = 12, open = { 6, 10 } },
	{ id = "awakening", name = "The Awakening Years", lo = 13, hi = 21, open = { 12, 21 } },
	{ id = "climb", name = "The Climb", lo = 22, hi = 35, open = { 22, 33 } },
	{ id = "peak", name = "The Peak", lo = 36, hi = 55, open = { 36, 50 } },
	{ id = "legacy", name = "The Legacy", lo = 56, hi = 200, open = { 56, 70 } },
}
Story.MAX_RUNNING = 2
Story.TOKENS = { nc = 1, spAsk = 1, spTest = 1, spPress = 1, spQuestion = 1 }
local STAGES = { "ask", "test", "press", "answer" }

local function djb(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 4294967296
	end
	return h
end
local function isHunter(life: any): boolean
	return string.sub(tostring(life.form), 1, 7) == "hunter_"
end

-- which choice a life took at a stage: { flag, as, lean } (or nil)
local function took(life: any, info: any, stage: string): any
	for _, sid in (if stage == "ask" or stage == "answer" then { stage } else { stage .. "_h", stage .. "_c" }) do
		for _, c in info.choices[sid] or {} do
			if life.flags[c.flag] then
				return c
			end
		end
	end
	return nil
end

-- the life's leans so far, and the verdict: "a", "b", "mixed" or nil (too early to say)
function Story.verdict(life: any): (string?, number, number)
	local a, b, done = 0, 0, 0
	for _, stage in STAGES do
		if life.flags["sp_" .. stage] then
			done += 1
			if life.flags["sp_" .. stage .. "_a"] then
				a += 1
			elseif life.flags["sp_" .. stage .. "_b"] then
				b += 1
			end
		end
	end
	if a >= 3 and b <= 1 then
		return "a", a, b
	elseif b >= 3 and a <= 1 then
		return "b", a, b
	elseif done >= 4 or (a >= 2 and b >= 2) then
		return "mixed", a, b
	end
	return nil, a, b
end

function Story.install(pack: any): any
	-- the shared Base cards most lives see, in this game's own words (Rewrites.luau)
	require(script.Parent:WaitForChild("Rewrites")).apply(pack)
	local api: any = { ACTS = Story.ACTS, arcs = Arc.arcs, arcOrder = Arc.order, spines = Arc.spines, spineOrder = Arc.spineOrder, tokens = Arc.tokens, verdict = Story.verdict }
	pack.story = api
	local byId: { [string]: any } = {}
	for _, e in pack.events or {} do
		byId[e.id] = e
	end

	local function spineOf(life: any): any
		local s = life.spine
		return type(s) == "table" and Arc.spines[s.q] or nil
	end

	-- ── tokens ──
	local variety = pack.variety
	local allTokens = table.clone(Story.TOKENS)
	for token in Arc.tokens do
		allTokens[token] = 1
	end
	api.TOKENS = allTokens
	function api.fillTokens(_sim: any, life: any, ctx: any)
		local flags = life.flags or {}
		ctx.nc = if flags.world_line_kept and (life.year or 0) > 12 then " (non-canon)" else ""
		local info = spineOf(life)
		ctx.spQuestion = if info then info.question else "what kind of person you would be"
		for _, pair in { { "spAsk", "ask", "did what children do" }, { "spTest", "test", "did what you could" }, { "spPress", "press", "kept going" } } do
			local c = info and took(life, info, pair[2])
			ctx[pair[1]] = if c and c.as then c.as else pair[3]
		end
		for token, t in Arc.tokens do
			local words = t.default
			for _, entry in t.list do
				if flags[entry[1]] then
					words = entry[2]
					break
				end
			end
			ctx[token] = words
		end
	end

	-- ── the deal at birth ──
	function api.atBirth(sim: any, life: any, opts: any, _report: any)
		if #Arc.spineOrder == 0 then
			return
		end
		local s: any = { v = 1, rng = Rng.seed(djb(tostring(life.id) .. ":story") + 31), acts = {} }
		life.spine = s
		-- (a question this player's last lives were asked isn't asked again while a fresh one is left)
		local stale = life.stale or {}
		local weights, fresh = {}, 0
		for _, q in Arc.spineOrder do
			local old = stale[Arc.spines[q].stages.ask] == true
			fresh += if old then 0 else 1
			table.insert(weights, if old then 0 else 1)
		end
		if fresh == 0 then
			for i in weights do
				weights[i] = 1
			end
		end
		local pickQ = opts and opts.spine
		if not (pickQ and Arc.spines[pickQ]) then
			pickQ = Arc.spineOrder[Rng.weighted(s, weights) or 1]
		end
		s.q = pickQ
		life.flags["sp_q_" .. s.q] = true
		s.askAge = Rng.int(s, 8, 11)
		s.testAge = Rng.int(s, 17, 20)
		s.pressAge = Rng.int(s, 29, 38)
		s.answerAge = Rng.int(s, 57, 63)
		table.insert(life.scheduled, { event = Arc.spines[s.q].stages.ask, age = s.askAge })
	end

	-- ── the director: once a year ──
	local function fits(life: any, id: string): boolean
		local e = byId[id]
		if not e or (life.history and life.history[id]) then
			return false
		end
		return e.when == nil or Conditions.check(e.when, life, pack, { noChance = true }) == true
	end
	local function queue(life: any, id: string)
		table.insert(life.scheduled, { event = id, age = life.age })
	end
	-- arcs in full swing: open, not ended, with a beat due within two years (an arc waiting out
	-- a long gap, like a childhood one that comes back at thirty, doesn't hold up the next act)
	local function running(life: any): number
		local soon = {}
		for _, s in life.scheduled or {} do
			if type(s.event) == "string" and string.sub(s.event, 1, 4) == "arc_" and (s.age or 0) <= life.age + 2 then
				soon[string.match(s.event, "^arc_([%w]+)_") or ""] = true
			end
		end
		local n = 0
		for _, id in Arc.order do
			if soon[id] and life.flags["arc_" .. id .. "_on"] and not life.flags["arc_" .. id .. "_done"] then
				n += 1
			end
		end
		return n
	end

	-- the verdict so far, as flags: sp_verdict_a / sp_verdict_b, and the answer's own fate
	-- (FatesStory.luau). Settled every year, and once more when the life ends (Sim:kill).
	function api.settle(life: any)
		local info = spineOf(life)
		if not info then
			return
		end
		local flags = life.flags
		local v = Story.verdict(life)
		flags.sp_verdict_a = if v == "a" then true else nil
		flags.sp_verdict_b = if v == "b" then true else nil
		for lean, fid in info.fate or {} do
			flags[fid] = if v == lean then true else nil
		end
	end
	function api.atDeath(_sim: any, life: any)
		api.settle(life)
	end

	function api.year(sim: any, life: any, _report: any)
		local s = life.spine
		if type(s) ~= "table" or not life.alive then
			return
		end
		local info = Arc.spines[s.q]
		local flags = life.flags
		local age = life.age
		-- the spine's next stage
		if info then
			local hunter = isHunter(life) and flags.licensed == true
			if hunter and not s.wokeAt then
				s.wokeAt = age
			end
			if flags.sp_ask and not flags.sp_test and not s.testQueued then
				local id = nil
				-- ("Long ago you ...", it says. So it's a few years since)
				local asked = tonumber(life.history and life.history[info.stages.ask]) or 0
				if age < asked + 4 then
					id = nil
				elseif hunter and age >= math.max(14, (s.wokeAt or age) + 1) then
					id = info.stages.test_h
				elseif not hunter and age >= s.testAge then
					id = info.stages.test_c
				end
				if id and fits(life, id) then
					queue(life, id)
					s.testQueued = age
				end
			elseif flags.sp_test and not flags.sp_press and not s.pressQueued and age >= s.pressAge and age >= (s.testQueued or 0) + 4 then
				local id = if hunter then info.stages.press_h else info.stages.press_c
				if not fits(life, id) then
					id = info.stages.press_c
				end
				if fits(life, id) then
					queue(life, id)
					s.pressQueued = age
				end
			elseif flags.sp_ask and not flags.sp_answer and not s.answerQueued and age >= s.answerAge then
				if fits(life, info.stages.answer) then
					queue(life, info.stages.answer)
					s.answerQueued = age
				end
			end
			-- the verdict so far (a fate can wait on it)
			api.settle(life)
		end
		-- an arc that ended since last year is one of the life's moments
		s.told = s.told or {}
		for _, id in Arc.order do
			if flags["arc_" .. id .. "_done"] and not s.told[id] then
				s.told[id] = true
				for _, e in Arc.arcs[id].endings do
					if flags[e.flag] and e.line and e.line ~= "" then
						sim:highlight(life, sim:render(life, e.line))
						break
					end
				end
			end
		end
		-- (an older save kept the acts by number: they move to the string keys, so the table is
		-- never part one and part the other)
		local numbered = {}
		for k in s.acts do
			if type(k) == "number" then
				table.insert(numbered, k)
			end
		end
		for _, k in numbered do
			s.acts["a" .. k] = s.acts["a" .. k] or s.acts[k]
			s.acts[k] = nil
		end
		-- this act's arc
		for n, act in Story.ACTS do
			if age >= act.open[1] and age <= act.open[2] and not (s.acts["a" .. n] or s.acts[n]) then
				if running(life) >= Story.MAX_RUNNING and n < 5 then
					break
				end
				local open, weights = {}, {}
				local lastChance = false
				for _, id in Arc.order do
					local arc = Arc.arcs[id]
					if arc.act == n and not flags["arc_" .. id .. "_on"] and fits(life, arc.opener) then
						table.insert(open, id)
						table.insert(weights, if life.stale and life.stale[arc.opener] then 0.15 else 1)
						if age >= math.min(arc.open[2], act.open[2]) then
							lastChance = true
						end
					end
				end
				if #open > 0 and (lastChance or Rng.chance(s, 0.4)) then
					-- (of those that fit, only what this player has gone longest without: Variety's long record)
					if pack.variety and pack.variety.least then
						local heads, of = {}, {}
						for _, id in open do
							table.insert(heads, Arc.arcs[id].opener)
							of[Arc.arcs[id].opener] = id
						end
						open, weights = {}, {}
						for _, head in pack.variety.least(life, heads) do
							table.insert(open, of[head])
							table.insert(weights, 1)
						end
					end
					-- (an arc this player's last lives were dealt waits while a fresh one fits)
					local fresh = 0
					for _, w in weights do
						fresh += if w >= 1 then 1 else 0
					end
					if fresh > 0 then
						for i, w in weights do
							weights[i] = if w >= 1 then 1 else 0
						end
					end
					local id = open[Rng.weighted(s, weights) or 1]
					-- (a string key: act 2 dealt before act 1 made a sparse array, which a save can't hold)
					s.acts["a" .. n] = id
					queue(life, Arc.arcs[id].opener)
				end
				break
			end
		end
		-- the rewrite cut a Gate arc short: what's left of it comes once, as a feeling
		if flags.world_rewritten and not s.echoed then
			for _, id in Arc.order do
				local arc = Arc.arcs[id]
				if arc.after and flags["arc_" .. id .. "_on"] and not flags["arc_" .. id .. "_done"] and fits(life, arc.after) then
					table.insert(life.scheduled, { event = arc.after, age = age + Rng.int(s, 1, 4) })
				end
			end
			s.echoed = true
		end
	end

	-- ── the epilogue ──
	-- lines for the death record: the question and its answer, how the arcs ended, who was changed
	function api.epilogue(sim: any, life: any): { string }
		local out = {}
		local flags = life.flags or {}
		local info = spineOf(life)
		if info and flags.sp_ask then
			local ctx: any = {}
			api.fillTokens(sim, life, ctx)
			local line = "Your life kept asking: " .. info.question .. " As a child you " .. ctx.spAsk
			if flags.sp_test then
				line ..= "; later you " .. ctx.spTest
			end
			if flags.sp_press then
				line ..= "; and when it cost the most, you " .. ctx.spPress
			end
			table.insert(out, line .. ".")
			local v = Story.verdict(life)
			local verdict = info.verdict and info.verdict[v or "mixed"]
			if verdict and (v or flags.sp_test) then
				table.insert(out, sim:render(life, verdict))
			end
		end
		local n = 0
		for _, id in Arc.order do
			if flags["arc_" .. id .. "_on"] and n < 3 then
				local arc = Arc.arcs[id]
				local said = false
				for _, e in arc.endings do
					if flags[e.flag] and e.line and e.line ~= "" then
						table.insert(out, sim:render(life, e.line))
						said = true
						n += 1
						break
					end
				end
				if not said and not flags["arc_" .. id .. "_done"] then
					table.insert(out, arc.name .. " was a story you were still in the middle of.")
					n += 1
				end
			end
		end
		-- who it changed: the named people it grew close to, and the ones it fell out with
		local close, cold = {}, {}
		for _, rel in life.relations or {} do
			if type(rel.roster) == "string" then
				local name = tostring(rel.first)
				if flags["close_" .. rel.roster] and #close < 4 then
					table.insert(close, name)
				elseif flags["cold_" .. rel.roster] and #cold < 2 then
					table.insert(cold, name)
				end
			end
		end
		local function names(list: { string }): string
			if #list == 1 then
				return list[1]
			end
			return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
		end
		if #close > 0 then
			table.insert(out, "Their lives were different because you were in them: " .. names(close) .. ".")
		end
		if #cold > 0 then
			table.insert(out, "You never did mend things with " .. names(cold) .. ".")
		end
		-- the other endings this life earned (only once it has ended)
		if life.alive == false and life.fate then
			local also = {}
			local byFate = {}
			for _, f in (pack.hunterWorld and pack.hunterWorld.fates) or {} do
				byFate[f.id] = f
			end
			for _, fid in api.alsoEarned(sim, life) do
				if #also < 4 then
					table.insert(also, byFate[fid].name)
				end
			end
			if #also > 0 then
				table.insert(out, "This life also earned: " .. names(also) .. ".")
			end
		end
		return out
	end

	-- ── the other endings a life earned ──
	-- A life is filed under one fate (the highest; HunterWorld.fateOf). Every other fate that fits
	-- it when it ends (another arc's strong ending, its question's answer, the sky it ended under)
	-- was earned as well: the record names them, and the player's collection counts them.
	function api.alsoEarned(sim: any, life: any): { string }
		local out = {}
		local cause = string.lower(tostring(life.cause or ""))
		for _, f in (pack.hunterWorld and pack.hunterWorld.fates) or {} do
			if f.id ~= life.fate and (f.priority or 0) > 0 then
				local fits = f.cause == nil or string.find(cause, string.lower(f.cause), 1, true) ~= nil
				if fits and f.when and next(f.when) ~= nil and not Conditions.check(f.when, life, pack, { noChance = true }) then
					fits = false
				end
				if fits then
					table.insert(out, f.id)
				end
			end
		end
		return out
	end

	-- ── ride on the variety hooks (no engine change for birth and tokens) ──
	if variety then
		local merged = table.clone(variety.TOKENS or {})
		for token in allTokens do
			merged[token] = 1
		end
		variety.TOKENS = merged
		local atBirth, tokens = variety.atBirth, variety.tokens
		variety.atBirth = function(sim: any, life: any, opts: any, report: any)
			atBirth(sim, life, opts, report)
			api.atBirth(sim, life, opts, report)
		end
		variety.tokens = function(sim: any, life: any, ctx: any)
			tokens(sim, life, ctx)
			api.fillTokens(sim, life, ctx)
		end
	end
	return api
end

return Story
