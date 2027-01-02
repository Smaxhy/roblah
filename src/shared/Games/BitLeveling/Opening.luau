--[[
	THE OPENING, THE THREAD AND THE NEXT GOAL (BitLeveling, ORIGINAL GAME CONTENT): pack.opening.

	WHY. The owner: "make sure the intro of the game has more meaning and keeps people playing",
	"the beginning was messy and confusing", "leveling was confusing". The intro cutscene and the
	loading screen stay exactly as they are; this adds meaning around them.

	1. THE OPENING CARD. Right after the birth, one card (Events/Opening_Threads.luau, the words in
	   OpeningData.luau) says where this life stands in the world's story ({opDay}: how long before
	   or after the first Gate it was born), how its family is tied to that day ({opTie}, dealt from
	   the birth year and the family), and hands it a small mystery: the THREAD.
	2. THE THREAD comes back at Rank Day (12, or the year the Association opens for an older life),
	   at sixteen, in the twenties, and pays off in the thirties with a real choice. Each
	   ending gives a reward and leaves a KEEPSAKE for the next life. A thread still open at death
	   is handed on: the next life finds the same thing (and an heir carries it on).
	3. THE NEXT GOAL (Opening.nextGoal): one clear thing to do now, and why, always with words:
	   read the first card, age up, try DO, grow to Rank Day (the licence comes with it), the first Gate, the
	   skill tree and the class UPGRADE, a guild, then the mystery and the Journal. The first steps
	   pay a small reward the moment they're done (Opening.check, from Sim:checkAmbitions), so the
	   first minutes always give something.

	HOOKS. Birth and tokens ride on pack.variety (wrapped here, like Story.luau); the yearly beat
	rides on pack.story.year; the legacy on pack.legacy (onLifeStart / onLifeEnd, wrapped in a
	table of its own so the Legacy module itself is untouched). The engine asks pack.opening in two
	places: Sim:checkAmbitions (check) and Engine/View (view, nextGoal); and the skip to the exam
	at 12 (Sim:ageUp examOnly) asks for the year's beat, so Rank Day's beat isn't a year late.

	STATE (life.op): thread, tie, kin, lost (the words), b3 / b4 (the ages the last two beats wait
	for), at (beat ages an heir inherits), goals (starter goals paid, by age), from (what the last
	life handed down), keep (the keepsake this life earned), none (a late start with no thread).
	Flags: ot_t_<thread>, ot_tie_<tie>, ot_open, ot_b1, ot_b2, ot_b3, ot_done,
	ot_end_<thread>_<ending>.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local Effects = require(Engine:WaitForChild("Effects"))
local D = require(script.Parent:WaitForChild("OpeningData"))
local Forms = require(script.Parent.Parent.Parent:WaitForChild("Hunter"):WaitForChild("Forms")) :: any

local Opening = {}
Opening.D = D
Opening.TOKENS = { opDay = 1, opTie = 1, opTease = 1, opKin = 1, opKinC = 1, opLost = 1, opLostC = 1, opFrom = 1 }
-- (the licence comes with Rank Day, at 12; the mystery's second part comes at 16)
Opening.LICENCE_AGE = 12
Opening.SECOND_AGE = 16
-- a thread left open is handed on to the next life, but not more than twice in a row
Opening.MAX_HANDED = 2

local function djb(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 4294967296
	end
	return h
end
local function cap(s: string): string
	return (string.gsub(s, "^%l", string.upper))
end
local function plural(n: number, one: string, many: string): string
	return string.format("%d %s", n, if n == 1 then one else many)
end

-- the bucket of the world's story a life is born into
function Opening.eraOf(life: any): string
	local born = life.bornYear or life.year or 0
	return if born <= -1 then "before" elseif born <= 1 then "gate" else "after"
end
-- the age the orb reads this life: 12, or older for a life already past 12 when the Association
-- opens in Gate Year 1 (pack.hunterWorld.awakening.rankDay: age 12, fromYear 1)
function Opening.rankDayAge(life: any): number
	return math.max(12, 1 - (life.bornYear or 0))
end
function Opening.cardId(thread: string, n: number): string
	return "ot_" .. thread .. "_" .. n
end

-- the next rank, when it's sure to come once it's earned (D, C and B): { rank, text, why, progress,
-- reward }; the server says the same after a Gate (HunterLive/NextGate)
local LETTERS = { "E", "D", "C", "B", "A", "S" }
function Opening.rankUp(sim: any, life: any): any
	local HW = require(Engine:WaitForChild("HunterWorld")) :: any
	local need = HW.reassessNeed(sim, life)
	if not need or not need.sure then
		return nil
	end
	local L = LETTERS[need.rank]
	local left = math.max(0, need.of - need.raids)
	local short = math.max(0, need.statOf - need.stat)
	-- (what you did once, and the people who measure you: Ways' "exam" door)
	local d = need.door
	local known = if d and type(d.why) == "string" then string.format(" They ask you for %s: %s.", if d.open then "less" else "more", d.why) else ""
	-- THE DOUBLE RANK-UP (Engine/HunterWorld.leapNeed): how, before they have a single star; in front of the ordinary
	-- letter while it can still come first; and alone once only the stat is missing
	local leap = if HW.leapNeed then HW.leapNeed(sim, life) else nil
	local how = nil
	if leap then
		local to, over = LETTERS[leap.rank], LETTERS[leap.rank - 1]
		how = string.format("Win a %s-rank Gate: %d stars. A clear of grade A or S with no fall: %d. A dare won: %d.", over, leap.above, leap.clean, leap.dare)
		if leap.stars >= leap.of and leap.stat < leap.statOf then
			return {
				rank = need.rank, left = 0, short = leap.statOf - leap.stat, leap = leap,
				text = string.format("DOUBLE RANK-UP: train your best stat to %d", leap.statOf),
				why = string.format("You have all %d stars. It's %d now. Then you go straight to %s-rank.", leap.of, leap.stat, to),
				progress = math.clamp(0.8 + 0.2 * leap.stat / leap.statOf, 0, 1), reward = to .. "-rank",
			}
		elseif leap.stars > 0 and math.ceil((leap.of - leap.stars) / (leap.above + leap.clean + leap.dare)) <= math.max(1, left) then
			return {
				rank = need.rank, left = math.max(1, left), short = short, leap = leap,
				text = string.format("DOUBLE RANK-UP: %d of %d stars", leap.stars, leap.of),
				why = how .. string.format(" All %d: straight to %s-rank.", leap.of, to),
				progress = math.clamp(leap.stars / leap.of, 0, 1), reward = to .. "-rank",
			}
		end
		known ..= string.format(" Skip a rank with %d stars: %s", leap.of, how)
	end
	return {
		rank = need.rank, left = left, short = short, leap = leap,
		text = if left > 0 then string.format("Become %s-rank: clear %s", L, plural(left, "more Gate", "more Gates")) else string.format("Become %s-rank: train your best stat to %d", L, need.statOf),
		why = (if left > 0 and short > 0 then string.format("%d of %d Gates won. Train your best stat to %d too: it's %d now.", need.raids, need.of, need.statOf, need.stat)
			elseif left > 0 then string.format("%d of %d Gates won. Then the Association measures you again.", need.raids, need.of)
			else string.format("It's %d now. Train in DO, or keep clearing Gates.", need.stat)) .. known,
		progress = math.clamp(math.min(need.raids / need.of, 1) * 0.8 + math.min(need.stat / need.statOf, 1) * 0.2, 0, 1),
		reward = L .. "-rank",
	}
end

-- WHAT THE MIDDLE OF THE ROAD HAS that nobody is told about otherwise: the Association's jobs, the
-- better licences, a sponsor, a reward lying in the Journal, a legendary weapon at the end of a quest
-- (HunterWork, server/HunterLive/Missions, Journey). One at a time, each only once it's within reach.
function Opening.midGoal(life: any, cleared: number, sim: any): any
	if cleared < 4 then
		return nil
	end
	local W = require(script.Parent:WaitForChild("HunterWork")) :: any
	local work = if type(life.work) == "table" then life.work else {}
	local rep, grade, done = tonumber(work.rep) or 0, tonumber(work.grade) or 0, tonumber(work.done) or 0
	local journey = sim.pack.journey
	local ok, s = false, nil :: any
	if journey and journey.summary then
		ok, s = pcall(journey.summary, sim, life)
	end
	if ok and type(s) == "table" and s.ready > 0 then
		return { id = "claim", text = "Collect your Journal reward", why = string.format("%s done and waiting. Tap here for the Journal.", plural(s.ready, "quest", "quests")), action = "openJournal" }
	end
	local e = W.EXAMS[grade + 1]
	if e and grade < 2 and done > 0 and rep >= e.rep then
		return { id = "licence" .. (grade + 1), text = "Take the " .. e.name .. " exam", why = e.line .. " Tap here: Jobs, then Licenses.", reward = e.name, action = "openJobs" }
	end
	if not work.sponsor and (W.repTier(rep)) >= 2 then
		return { id = "sponsor", text = "Choose a sponsor", why = "People know your name. A sponsor pays on every job, and has a perk. Tap here: Jobs, then Sponsors.", action = "openJobs" }
	end
	-- (every other Gate, so it takes turns with the rest)
	if cleared % 2 == 0 and ok and type(s) == "table" and s.arm then
		return { id = "arm", text = "Earn a legendary weapon", why = s.arm.title .. ": " .. s.arm.text .. ". Tap here for your Journal.", reward = "Legendary", action = "openJournal" }
	end
	if done == 0 then
		return { id = "job", text = "Do a job for the Association", why = "Bounties, escorts, crystal runs. Good pay, and your name gets known. Tap here for the board.", action = "openJobs" }
	end
	if e and grade < 2 then
		return { id = "rep", text = "Do more Association jobs", why = string.format("%d of %d reputation for the %s. %s", rep, e.rep, e.name, e.line), progress = rep / e.rep, reward = e.name, action = "openJobs" }
	end
	return nil
end

-- the Gates this life has cleared (the Journal's own counters, or its Gate record)
function Opening.gatesCleared(life: any): number
	local n = 0
	local jr = life.jr
	if jr and jr.c and type(jr.c.w) == "table" then
		for _, x in jr.c.w do
			n += x
		end
	end
	-- Back-to-back raids can finish before the next Journal update. Include
	-- only entries after its watermark. An old life without a Journal still
	-- uses the history alone. Reading the goal must never change either.
	local gw = life.gw
	local folded = jr and jr.hn
	if gw and gw.history and (n == 0 or (folded and (gw.hn or 0) > folded)) then
		local legacy = n == 0
		for _, h in gw.history do
			if not legacy and (not h.hn or h.hn <= folded) then
				continue
			end
			local went = h.role == nil or h.role == "raided" or h.role == "fought" or h.role == "held" or h.role == "entered" or (h.role == "helped" and h.kind == "raid")
			if h.won and went and (h.kind == "raid" or h.kind == "red" or h.kind == "double" or h.kind == "break" or h.kind == "city" or h.kind == "incident") then
				n += 1
			end
		end
	end
	return n
end

-- how far a thread has come: 0 (not opened) .. 4 (the payoff is next), 5 done
function Opening.stage(life: any): number
	local f = life.flags or {}
	if f.ot_done then
		return 5
	elseif f.ot_b3 then
		return 4
	elseif f.ot_b2 then
		return 3
	elseif f.ot_b1 then
		return 2
	elseif f.ot_open then
		return 1
	end
	return 0
end

function Opening.install(pack: any): any
	local api: any = { D = D, eraOf = Opening.eraOf, rankDayAge = Opening.rankDayAge, stage = Opening.stage, gatesCleared = Opening.gatesCleared, cardId = Opening.cardId, rankUp = Opening.rankUp }
	pack.opening = api
	-- (three small goals a day, a reason to come back: server/Opening counts and pays them)
	pack.dailyGoals = require(script.Parent:WaitForChild("DailyGoals"))

	-- ── the words ──
	local function words(life: any): { [string]: string }
		local op = life.op or {}
		local kin = op.kin or "your family"
		local lost = op.lost or "your aunt"
		local w: { [string]: string } = { opKin = kin, opKinC = cap(kin), opLost = lost, opLostC = cap(lost), kin = kin, kinC = cap(kin), lost = lost, lostC = cap(lost) }
		-- the day the Gates opened, from this life's side of it
		local born = life.bornYear or 0
		if born <= -2 then
			w.opDay = string.format("The first Gate opens in %d years.", -born)
		elseif born == -1 then
			w.opDay = "The first Gate opens next year."
		elseif born == 0 then
			w.opDay = "You're born the year the first Gate opened."
		elseif born == 1 then
			w.opDay = "The first Gate opened the year before you were born."
		else
			w.opDay = string.format("The first Gate opened %d years ago.", born)
		end
		local tie = nil
		for _, t in D.TIES do
			if t.id == op.tie then
				tie = t
			end
		end
		w.opTie = if tie then (string.gsub(tie.text, "{(%a+)}", function(k: string)
			return w[k] or ("{" .. k .. "}")
		end)) else ""
		local R = Opening.rankDayAge(life)
		local left = R - (life.age or 0)
		w.opTease = if left <= 0 then "The orb has read you." elseif born <= -2 then string.format("In %s, a glass orb will read you and give you a rank.", plural(left, "year", "years")) else string.format("In %s, the orb will read you on Rank Day.", plural(left, "year", "years"))
		w.opFrom = if op.from and op.from.kind == "handed" and op.from.who then string.format(" It once belonged to someone called %s.", op.from.who) else ""
		return w
	end
	api.words = words
	local function fill(life: any, text: string, extra: any?): string
		local w = words(life)
		return (string.gsub(text, "{(%a+)}", function(k: string)
			return (extra and extra[k]) or w[k] or ""
		end))
	end
	api.fill = fill

	-- ── the deal ──
	local function kinOf(life: any, st: any): string
		if life.flags.origin_gran then
			return "your grandmother"
		end
		local have = {}
		for _, r in life.relations or {} do
			if r.alive and (r.kind == "mother" or r.kind == "father") then
				table.insert(have, "your " .. r.kind)
			end
		end
		table.sort(have)
		return Rng.pick(st, have) or "your family"
	end
	local function threadFits(life: any, id: string): boolean
		local t = D.THREADS[id]
		return t ~= nil and t.eras[Opening.eraOf(life)] == true and (life.bornYear or 0) >= (t.minBorn or -math.huge)
	end
	api.threadFits = threadFits
	local function setThread(life: any, id: string)
		local op = life.op
		if op.thread then
			life.flags["ot_t_" .. op.thread] = nil
		end
		op.thread = id
		life.flags["ot_t_" .. id] = true
	end

	-- deal(sim, life, opts): the tie and the thread of a newborn life. `opts.thread` asks for one.
	function api.deal(_sim: any, life: any, opts: any?)
		local st = { rng = Rng.seed(djb(tostring(life.id) .. ":opening") + 7) }
		local op: any = { v = 1, goals = {}, at = {} }
		life.op = op
		op.kin = kinOf(life, st)
		op.lost = if Rng.chance(st, 0.5) then "your aunt" else "your uncle"
		-- the tie: what fits the era (and a person to be about), the family's own work four times
		-- as likely
		local era = Opening.eraOf(life)
		local ties, weights = {}, {}
		for _, t in D.TIES do
			local needsPerson = string.find(t.text, "{kin", 1, true) ~= nil
			if t.eras[era] and not (needsPerson and op.kin == "your family") then
				local w = 1
				if t.origin and table.find(t.origin, life.origin) then
					w = 4
				end
				table.insert(ties, t)
				table.insert(weights, w)
			end
		end
		local ti = Rng.weighted(st, weights)
		op.tie = if ti then ties[ti].id else nil
		if op.tie then
			life.flags["ot_tie_" .. op.tie] = true
		end
		-- the thread: one that fits, leaning away from the ones this player met in recent lives
		local want = opts and opts.thread
		if not (type(want) == "string" and threadFits(life, want)) then
			local list, ws = {}, {}
			local stale = life.stale or {}
			for _, id in D.THREAD_ORDER do
				if threadFits(life, id) then
					table.insert(list, id)
					-- (one you've had comes back when you've had them all)
					table.insert(ws, if stale[Opening.cardId(id, 0)] then 0.02 else 1)
				end
			end
			-- (a missing Hunter's licence suits a family that lost someone to a Gate)
			if op.tie == "lost_break" then
				for i, id in list do
					if id == "licence" then
						ws[i] *= 3
					end
				end
			end
			want = list[Rng.weighted(st, ws) or 1]
		end
		setThread(life, want)
		op.b3 = Rng.int(st, 21, 25)
		op.b4 = Rng.int(st, 30, 38)
		op.rng = st.rng
		return op
	end

	-- a life that starts grown (an heir, a mode that starts later) gets no thread of its own; it
	-- may carry on one handed down (onLifeStart)
	local function ensure(life: any): any
		if life.op == nil then
			life.op = { v = 1, none = true, goals = {}, at = {} }
		end
		return life.op
	end
	api.ensure = ensure

	-- ── the starter goals: met, and paid once ──
	local function met(life: any, id: string): boolean
		local f = life.flags
		if id == "open" then
			return f.ot_open == true or (life.op and life.op.none == true and life.age > 0)
		elseif id == "year" then
			return (life.age or 0) >= 1
		elseif id == "do" then
			return life.actUsed ~= nil and next(life.actUsed) ~= nil
		elseif id == "rank" then
			return f.rank_day == true or f.aw_done == true
		elseif id == "licence" then
			return f.licensed == true
		elseif id == "gate" then
			return Opening.gatesCleared(life) >= 1 or ((life.tally and life.tally.bossesBeaten) or 0) >= 1
		end
		return false
	end
	api.met = met
	-- what's met already counts without a reward (a life that starts grown, an old save)
	function api.prefill(life: any)
		local op = ensure(life)
		op.goals = op.goals or {}
		for _, g in D.STARTER do
			if op.goals[g.id] == nil and met(life, g.id) then
				op.goals[g.id] = life.age
			end
		end
	end
	function api.check(sim: any, life: any, report: any)
		if not life.alive or report == nil then
			return
		end
		local op = life.op
		if op == nil then
			-- (a life from before the opening existed: what it has done counts, unpaid)
			ensure(life)
			api.prefill(life)
			return
		end
		op.goals = op.goals or {}
		for _, g in D.STARTER do
			if op.goals[g.id] == nil and met(life, g.id) then
				op.goals[g.id] = life.age
				local text = string.format("Goal done: %s. %s.", g.text, g.rewardWord)
				local result = table.clone(g.reward)
				result.log = text
				local before = #report.entries
				Effects.apply(sim, life, result, report)
				for i = #report.entries, before + 1, -1 do
					local e = report.entries[i]
					if e.text == text then
						e.celebrate = "goal"
						e.banner = string.format("%s. %s.", g.text, g.rewardWord)
						break
					end
				end
			end
		end
	end

	-- ── the thread's beats, once a year (and at the exam the skip goes straight to) ──
	local function seenAt(life: any, n: number): number?
		local op = life.op
		local id = Opening.cardId(op.thread, n)
		return (life.history and life.history[id]) or (op.at and op.at[n]) or nil
	end
	local function waiting(life: any, id: string): boolean
		return life.pending == id or table.find(life.queue, id) ~= nil or (life.history and life.history[id] ~= nil)
	end
	-- the age the next beat is due at (nil: no thread, or it's done)
	function api.nextAge(life: any): number?
		local op = life.op
		if not op or not op.thread then
			return nil
		end
		local s = Opening.stage(life)
		if s == 0 then
			return life.age
		elseif s == 1 then
			return Opening.rankDayAge(life)
		elseif s == 2 then
			return math.max(Opening.SECOND_AGE, (seenAt(life, 1) or 0) + 2)
		elseif s == 3 then
			return math.max(op.b3 or 22, (seenAt(life, 2) or 0) + 3)
		elseif s == 4 then
			return math.max(op.b4 or 32, (seenAt(life, 3) or 0) + 4)
		end
		return nil
	end
	function api.year(sim: any, life: any, _report: any)
		local op = life.op
		if not op or not op.thread or not life.alive then
			return
		end
		local f = life.flags
		local age = life.age
		-- (stage s: the next beat is beat s)
		local s = Opening.stage(life)
		local due = false
		if s == 0 then
			-- (the opening card, for a life begun without one at birth: the headless lives)
			due = age <= 3
		elseif s == 1 then
			-- (Rank Day, or two years past it in a world where it never came)
			due = age >= 12 and (f.rank_day or f.aw_done or age >= Opening.rankDayAge(life) + 2)
		elseif s == 2 then
			due = age >= (api.nextAge(life) or 99)
		elseif s <= 4 then
			due = age >= (api.nextAge(life) or 999)
		end
		if not due then
			return
		end
		local id = Opening.cardId(op.thread, s)
		if sim.eventsById[id] and not waiting(life, id) then
			table.insert(life.queue, id)
		end
	end
	-- (the skip to the exam: the Rank Day beat comes with the rank card, not a year later)
	api.rankDay = api.year

	-- ── what the life screen shows ──
	local function threadView(life: any): any
		local op = life.op
		if not op or not op.thread then
			return nil
		end
		local t = D.THREADS[op.thread]
		local s = Opening.stage(life)
		local v: any = {
			thread = op.thread,
			name = t.name,
			item = t.item,
			step = math.min(s, 5),
			steps = 5,
			done = s >= 5,
			nextAge = api.nextAge(life),
			tie = if op.tie then words(life).opTie else nil,
		}
		if op.keep and D.KEEPSAKES[op.keep] then
			local k = D.KEEPSAKES[op.keep]
			v.keep = { name = k.name, desc = k.desc }
		end
		if op.from then
			v.from = { kind = op.from.kind, who = op.from.who, name = op.from.name, desc = op.from.desc }
		end
		return v
	end

	-- whether an open thread goes on to the next life (not more than MAX_HANDED lives in a row)
	function api.handsOn(life: any): boolean
		local op = life.op
		if not op or not op.thread or life.flags.ot_done then
			return false
		end
		local n = if op.from and op.from.kind == "handed" then (op.from.count or 1) else 0
		return n < Opening.MAX_HANDED
	end

	-- the end of a life: what it left open, and what the next life gets
	function api.endLines(sim: any, life: any): any
		local op = life.op
		local out = { open = {}, next = {} }
		if op and op.thread then
			local t = D.THREADS[op.thread]
			if life.flags.ot_done then
				local k = op.keep and D.KEEPSAKES[op.keep]
				if k then
					table.insert(out.next, string.format("%s: %s at birth.", k.name, k.desc))
				end
			else
				local heir = nil
				for _, rel in (if sim.heirs then sim:heirs(life) else {}) do
					heir = rel
					break
				end
				local line = if heir then fill(life, t.heir, { heir = heir.first }) else fill(life, t.open)
				table.insert(out.open, string.format("%s: %s", t.name, line))
				if api.handsOn(life) then
					table.insert(out.next, string.format("%s, and its mystery (%s).", cap(t.item), D.HANDED_ON.desc))
				else
					table.insert(out.next, string.format("A new mystery: %s has been handed on enough.", t.item))
				end
			end
		end
		-- the life's own story: the arcs it never saw the end of (Story.luau)
		local story = pack.story
		if story and story.arcs then
			for _, id in story.arcOrder or {} do
				local arc = story.arcs[id]
				if arc and life.flags["arc_" .. id .. "_on"] and not life.flags["arc_" .. id .. "_done"] and #out.open < 3 then
					table.insert(out.open, string.format("%s: never finished.", arc.name or id))
				end
			end
		end
		return out
	end

	function api.view(sim: any, life: any): any
		local v = threadView(life)
		if not life.alive then
			v = v or {}
			v.ending = api.endLines(sim, life)
		end
		return v
	end

	-- The life screen and the doors after a win use the same count. Let the
	-- chapter take over if a player ages on without hunting for several years.
	function api.guideStep(life: any, cleared: number?): number?
		if not life.ls or (life.kid and life.kid.again) or not life.flags.licensed then
			return nil
		end
		local history = life.gw and life.gw.history
		local last = history and history[#history]
		if life.ls.lic and life.age > life.ls.lic + 2 and not (last and last.year == life.year and last.won) then
			return nil
		end
		local done = cleared or Opening.gatesCleared(life)
		return if done < 5 then done + 1 else nil
	end

	-- ── THE NEXT GOAL: one clear thing, and why ──
	-- extra (the server's, from the account's Hunter record): { level, free, missing, total, why }
	function api.nextGoal(sim: any, life: any, extra: any?): any
		if not life.alive then
			return { id = "over", text = "This life is over", why = "Begin a new life. What this one left behind goes with you." }
		end
		local f = life.flags
		local op = life.op or {}
		local goals = op.goals or {}
		local age = life.age or 0
		local function reward(id: string): string?
			for _, g in D.STARTER do
				if g.id == id and goals[id] == nil then
					return g.rewardWord
				end
			end
			return nil
		end
		local function goal(id: string, text: string, why: string, progress: number?, action: string?): any
			return { id = id, text = text, why = why, action = action, progress = if progress then math.clamp(progress, 0, 1) else nil, reward = reward(id) }
		end
		local function rankup(up: any): any
			return {
				id = "rankup", text = up.text, progress = up.progress, reward = up.reward,
				why = up.why .. (if up.left > 0 then " Tap here to go to one." else ""), action = if up.left > 0 then "nextGate" else nil,
			}
		end
		local R = Opening.rankDayAge(life)
		local opening = op.thread and Opening.cardId(op.thread, 0)
		if opening and not f.ot_open and (life.pending == opening or table.find(life.queue, opening)) then
			return goal("open", "Read your family's story", "Choose an answer for your first reward.", nil, if life.pending then "ageUp" else nil)
		end
		if age == 0 then
			return goal("year", "Tap +1 YEAR to grow up", string.format("Choose your story. The orb reads you at %d.", R), nil, "ageUp")
		end
		-- An optional activity shouldn't hide the next walk for the rest of childhood.
		if age == 6 and goals["do"] == nil and not met(life, "do") then
			return goal("do", "Try one thing in DO", "Tap here to pick an activity, or press +1 YEAR.", nil, "openActivities")
		end
		local gates = not f.world_rewritten
		if gates and not (f.rank_day or f.aw_done or f.licensed) then
			local why = string.format("At %d, the orb gives you a rank.", R)
			local kid = pack.childhood
			if kid and not (life.kid and life.kid.again) then
				local ages = kid.AGES
				if age < ages.street then
					why = string.format("At %d, play outside with a new friend.", ages.street)
				elseif age < ages.siren and (life.year or 0) + ages.siren - age >= 0 then
					why = string.format("At %d, find shelter when the siren sounds.", ages.siren)
				elseif age < ages.race then
					why = string.format("At %d, race your rival.", ages.race)
				end
			end
			return goal("rank", string.format("Tap +1 YEAR to turn %d", age + 1), why, age / R, "ageUp")
		end
		if gates and not f.licensed and not (f.rd_licence_offered and age >= 20) then
			local form = sim.pack.forms and sim.pack.forms[life.form or ""]
			if ((form and form.hunterRank) or 0) < 1 then
				return goal("licence", "Answer your Rank Day card", "Read your rank and choose whether to get a license.", nil, if life.pending then "ageUp" else nil)
			end
			local g = goal("licence", "Get my Hunter license", "Tap here for a free license to enter Gates.")
			g.action = "getLicence" -- (client/UI/NextGoal: the strip itself is the button)
			return g
		end
		if gates and f.licensed then
			-- (the Association's letter first: a new rank is waiting on the table)
			if f.hw_reassess_waiting then
				return goal("letter", "Read your rank letter", "Answer the card to try for a higher rank.", nil, if life.pending then "ageUp" else nil)
			end
			local cleared = Opening.gatesCleared(life)
			-- The first life has a short route. Count wins, never attempts or the
			-- account's levels. Slot names come from the server, including late unlocks.
			local guided = api.guideStep(life, cleared)
			local function gateGoal(id: string, title: string, hint: string): any
				local why = if guided then string.format("%d of 5 Gates cleared. %s", cleared, hint) else hint
				local g = goal(id, title, why, if guided then cleared / 5 else nil, "nextGate")
				g.guideStep = guided
				return g
			end
			if cleared == 0 then
				return gateGoal("gate", "Clear your first Gate", "Tap here, then walk up to the Gate.")
			end
			if type(extra) == "table" and type(extra.slot) == "string" then
				local g = gateGoal("slot", "Unlock " .. extra.slot, "Tap to go. Try it on the stone foe.")
				g.reward = extra.slot
				return g
			end
			local want = sim.pack.afterSchool and sim.pack.afterSchool.goal(life)
			if want then
				return gateGoal("school", want.text, if guided then "Tap to start your school task." else want.why)
			end
			-- Keep explicit invitations, trials and the Leveler's wall. Free skill
			-- points and routine jobs can wait until the player knows the route.
			local road = pack.roads and pack.roads.goal(sim, life)
			if guided and not road and not (extra and extra.lev and extra.lev.wall)
				and not (f.up_ready_1 or f.up_ready_2 or f.up_ready_3) then
				local hint = if cleared == 2 then "Tap to go. Use your class skills."
					elseif cleared == 4 then "Tap to go. Beat the boss."
					else "Tap to go. Step out of red marks."
				return gateGoal("firstFive", string.format("Clear Gate %d", guided), hint)
			end
			for tier = 3, 1, -1 do
				if f["up_ready_" .. tier] then
					return goal("upgrade", "Take your class UPGRADE trial", "Your constellation is full. Enter City and open Class.")
				end
			end
			-- (S-rank: the small quest that wakes their form, Hunter/Forms.QUEST)
			local own = sim.pack.forms and sim.pack.forms[life.form or ""]
			local sleeps = if ((own and own.hunterRank) or 0) >= 6 then Forms.quest(life) else nil
			if sleeps then
				local g = goal("form", "Wake your form", string.format("Step %d of %d, in any fight: %s%s. Tap here to go to a Gate.", sleeps.at, sleeps.of, string.lower(string.sub(sleeps.say, 1, 1)) .. string.sub(sleeps.say, 2), if sleeps.n > 1 then string.format(", %d of %d", sleeps.k, sleeps.n) else ""), sleeps.share)
				g.action = "nextGate"
				return g
			end
			-- (the Leveler's own: a wall first, and every other Gate the task of today that is furthest along)
			local lev = type(extra) == "table" and extra.lev or nil
			if type(lev) == "table" and (lev.wall or cleared % 2 == 0) then
				local g = goal("leveler", lev.text, lev.why, lev.progress)
				g.action = "openLeveler" -- (client/UI/NextGoal: their own window)
				return g
			end
			if type(extra) == "table" then
				-- (a point or two can wait: every level brings one, and the way to the next rank would never be said)
				if (extra.free or 0) >= 4 then
					return goal("points", string.format("Spend %s", plural(extra.free, "skill point", "skill points")), "Enter City → Skill Tree. Each star makes you stronger.")
				end
			end
			-- (a land somebody told them about: first in line right after, then every other Gate: RoadOut)
			if road and (cleared - ((life.rd and tonumber(life.rd.at)) or 0) <= 1 or cleared % 2 == 0) then
				local g = goal(road.id, road.text, road.why)
				g.action, g.reward = road.action, road.reward
				return g
			end
			-- the next rank, and what it still asks (Engine/HunterWorld.reassessNeed): while it's near
			local up = Opening.rankUp(sim, life)
			if up and up.rank <= 3 then
				return rankup(up)
			end
			if cleared < 3 then
				local g = goal("gates3", "Clear 3 Gates", string.format("%d of 3 done. Tap here to go to the next one. Gates give XP, and XP grows your skill tree.", cleared), cleared / 3)
				g.action = "nextGate"
				return g
			end
			-- (near: three Gates away or less, and one time in three before that. The count runs from their first Gate, so
			-- a new C-rank was "half way" to B from the first day, and never heard of anything else for thirteen Gates)
			local near = up and up.progress >= 0.5 and (up.left <= 3 or cleared % 3 == 0)
			local inGuild = (life.gd and life.gd.guild ~= nil) or life.career == "guild_hunter" or life.career == "elite_guild"
			-- (guilds sign at 17: Guilds.luau. Before that it would be a goal nobody can reach)
			if not inGuild and age >= 17 and age < 50 and not near then
				return goal("guild", "Join a guild", "Guild Hunters get better Gates and steady pay. Apply in DO, or wait for an invite in ALERTS.")
			end
			-- the middle of the road (C and up, or D between two letters): what there is besides the next rank
			local more = Opening.midGoal(life, cleared, sim)
			if more and not near then
				local g = goal(more.id, more.text, more.why, more.progress)
				g.reward, g.action = more.reward, more.action
				return g
			end
			-- (the next class UPGRADE: once its trial isn't a hundred levels away)
			if type(extra) == "table" and (extra.missing or 0) > 0 and (extra.total or 0) > 0 and (extra.level or 0) >= 60 then
				return goal("tree", "Fill your skill tree to unlock an UPGRADE", string.format("%s left on your constellation. Level up in Gates to earn points.", plural(extra.missing, "star", "stars")), 1 - extra.missing / extra.total)
			end
		end
		local up = if gates and f.licensed then Opening.rankUp(sim, life) else nil
		if up and up.progress >= 0.5 then
			return rankup(up)
		end
		-- the mystery
		if op.thread and not f.ot_done then
			local t = D.THREADS[op.thread]
			local at = api.nextAge(life)
			local when = if at and at > age then string.format("The next part comes around age %d.", at) else "The next part is close."
			return goal("mystery", "Your mystery: " .. t.name, when .. " Keep aging up.", Opening.stage(life) / 5)
		end
		-- the Journal's next main quest
		if pack.journey and pack.journey.summary then
			local ok, s = pcall(pack.journey.summary, sim, life)
			if ok and type(s) == "table" and s.next then
				return goal("journal", "Journal: " .. s.next, "Open the Journal for the steps and the reward.")
			end
		end
		return goal("live", "Live your best life", "Train, raid, make friends. Every year brings something new.")
	end

	-- ── birth and tokens: ride on pack.variety (as Story.luau does) ──
	local variety = pack.variety
	if variety then
		local merged = table.clone(variety.TOKENS or {})
		for token in Opening.TOKENS do
			merged[token] = 1
		end
		variety.TOKENS = merged
		local atBirth, tokens = variety.atBirth, variety.tokens
		variety.atBirth = function(sim: any, life: any, opts: any, report: any)
			atBirth(sim, life, opts, report)
			api.deal(sim, life, opts and { thread = opts.thread } or nil)
			-- the opening card waits at the front of the queue (onLifeStart brings it up at once)
			table.insert(life.queue, 1, Opening.cardId(life.op.thread, 0))
		end
		variety.tokens = function(sim: any, life: any, ctx: any)
			tokens(sim, life, ctx)
			for k, v in words(life) do
				if Opening.TOKENS[k] then
					ctx[k] = v
				end
			end
		end
	end

	-- ── the yearly beat: rides on pack.story.year ──
	local story = pack.story
	if story and story.year then
		local year = story.year
		story.year = function(sim: any, life: any, report: any)
			year(sim, life, report)
			api.year(sim, life, report)
		end
	end

	-- ── the legacy: what one life hands the next (a table of its own over Legacy.luau) ──
	local legacy = pack.legacy
	if legacy then
		local onStart, onEnd = legacy.onLifeStart, legacy.onLifeEnd
		local wrapped = setmetatable({}, { __index = legacy })
		function wrapped.onLifeStart(sim: any, life: any, data: any, report: any): { string }
			local lines = onStart(sim, life, data, report)
			local ok, err = pcall(api.onLifeStart, sim, life, data, report)
			if not ok then
				warn("[Opening] onLifeStart: " .. tostring(err))
			end
			return lines
		end
		function wrapped.onLifeEnd(sim: any, life: any, data: any): { string }
			local lines = onEnd(sim, life, data)
			local ok, more = pcall(api.onLifeEnd, sim, life, data)
			if ok and type(more) == "table" and type(lines) == "table" then
				for _, l in more do
					table.insert(lines, l)
				end
			elseif not ok then
				warn("[Opening] onLifeEnd: " .. tostring(more))
			end
			return lines
		end
		pack.legacy = wrapped
	end

	-- the start of a life: what the last one handed down, and the opening card brought up
	function api.onLifeStart(sim: any, life: any, data: any, report: any)
		ensure(life)
		local op = life.op
		local box = type(data) == "table" and data.opening or nil
		local last = type(box) == "table" and box.last or nil
		local push = function(text: string)
			if report then
				sim:push(life, report, { kind = "system", tone = "good", text = text })
			end
		end
		if type(last) == "table" and not last.used then
			last.used = true
			local k = last.keep and D.KEEPSAKES[last.keep]
			if last.done and k then
				-- a finished thread's keepsake
				op.from = { kind = "keep", id = last.keep, who = last.who, name = k.name, desc = k.desc }
				local result = table.clone(k.result)
				result.log = string.format("From your last life (%s): %s. %s.", last.who or "before", k.name, k.desc)
				Effects.apply(sim, life, result, report)
			elseif not last.done and type(last.thread) == "string" and D.THREADS[last.thread] and (tonumber(last.handed) or 0) < Opening.MAX_HANDED then
				local t = D.THREADS[last.thread]
				local count = (tonumber(last.handed) or 0) + 1
				if life.age == 0 and op.thread and threadFits(life, last.thread) then
					-- a newborn finds the same thing: the opening card names who had it before
					local old = Opening.cardId(op.thread, 0)
					local i = table.find(life.queue, old)
					setThread(life, last.thread)
					if i then
						life.queue[i] = Opening.cardId(last.thread, 0)
					end
					-- (it goes on from where the last life left it: the beats it saw aren't
					-- told again, so the next one is new)
					local stage = math.clamp(tonumber(last.stage) or 1, 1, 4)
					for s = 2, stage do
						life.flags[({ "ot_b1", "ot_b2", "ot_b3" })[s - 1]] = true
					end
					op.from = { kind = "handed", thread = last.thread, who = last.who, name = cap(t.item), desc = D.HANDED_ON.desc, count = count }
					Effects.apply(sim, life, D.HANDED_ON.result, report)
					push(string.format("Handed down from your last life: %s. The mystery goes on.", t.item))
				elseif life.age > 0 and life.flags.heir then
					-- an heir carries it on from where the parent left it
					local stage = math.clamp(tonumber(last.stage) or 1, 1, 4)
					op.none = nil
					op.thread = nil
					setThread(life, last.thread)
					op.kin = last.kin or "your family"
					op.lost = last.lost or "your aunt"
					local st = { rng = Rng.seed(djb(tostring(life.id) .. ":opening") + 7) }
					op.b3 = math.max(Rng.int(st, 21, 25), life.age + 1)
					op.b4 = math.max(Rng.int(st, 30, 38), op.b3 + 4)
					-- (beats whose ages have passed are skipped: no Rank Day card at forty)
					if life.age >= 14 then
						stage = math.max(stage, 2)
					end
					if life.age >= 18 then
						stage = math.max(stage, 3)
					end
					local flagsFor = { "ot_open", "ot_b1", "ot_b2", "ot_b3" }
					for i = 1, stage do
						life.flags[flagsFor[i]] = true
						op.at[i - 1] = life.age - 4
					end
					op.from = { kind = "handed", thread = last.thread, who = last.who, name = cap(t.item), desc = D.HANDED_ON.desc, count = count }
					Effects.apply(sim, life, D.HANDED_ON.result, report)
					push(string.format("You carry on %s's mystery: %s. The next part comes soon.", last.who or "your parent", t.name))
				end
			end
		end
		-- a grown start: what it has done already counts, without a reward
		if life.age > 0 then
			api.prefill(life)
		end
		-- the opening card, up at once (it waits at the front of the queue from the birth)
		if life.age == 0 and op.thread and not life.pending and table.find(life.queue, Opening.cardId(op.thread, 0)) then
			sim:advance(life, report)
		end
	end

	-- the end of a life: what goes on to the next (data.opening.last), and the lines for the record
	function api.onLifeEnd(_sim: any, life: any, data: any): { string }
		local op = life.op
		if type(data) ~= "table" or not op or not op.thread then
			return {}
		end
		data.opening = if type(data.opening) == "table" then data.opening else {}
		local box = data.opening
		local done = life.flags.ot_done == true
		box.last = {
			who = string.format("%s %s", life.first or "", life.last or ""),
			thread = op.thread,
			stage = Opening.stage(life),
			done = done,
			keep = if done then op.keep else nil,
			handed = if op.from and op.from.kind == "handed" then (op.from.count or 1) else 0,
			kin = op.kin,
			lost = op.lost,
			used = false,
		}
		box.recent = if type(box.recent) == "table" then box.recent else {}
		table.insert(box.recent, op.thread)
		while #box.recent > 4 do
			table.remove(box.recent, 1)
		end
		box.lives = (tonumber(box.lives) or 0) + 1
		box.finished = (tonumber(box.finished) or 0) + (if done then 1 else 0)
		local t = D.THREADS[op.thread]
		local k = done and op.keep and D.KEEPSAKES[op.keep]
		if k then
			return { string.format("a keepsake for the next life: %s (%s)", k.name, k.desc) }
		end
		return { string.format("%s, still open, handed on to the next life", t.name) }
	end

	-- the keepsake a payoff leaves: read from the ending's flag after every card (check, below)
	local endings: { [string]: string } = {}
	for tid, t in D.THREADS do
		for _, c in t.beats[4].choices do
			endings["ot_end_" .. tid .. "_" .. c.ending] = c.keep
		end
	end
	local check = api.check
	api.check = function(sim: any, life: any, report: any)
		local op = life.op
		if op and op.thread and life.flags.ot_done and not op.keep then
			for flag, keep in endings do
				if life.flags[flag] then
					op.keep = keep
				end
			end
		end
		check(sim, life, report)
	end

	return api
end

return Opening
