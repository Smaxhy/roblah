--[[
	LIFE VARIETY: plays BitLeveling lives headlessly with the real engine and measures how alike
	they are. Shared by tools/life_variety.luau (the full measurement) and tests/variety_check
	(the fast guard).

	A "player" is a profile table, as the server keeps one (server/init.luau startLife): the
	list of what the last lives met (recentEvents), the Legacy (data.legacy, Legacy.luau), and,
	when the pack has one, the Variety profile (pack.variety: cross-life novelty, the world's
	twists, beginnings). V.startLife does what the server does before and after Sim:newLife,
	so the numbers are what a real player gets.

	A life record: { seed, cards = { { id, age, kind } }, choices = { label }, reveal = {...},
	met = { roster ids }, sagas, stories, chapters, headlines, fate, age }.
]]

local process = require("@lune/process")
local Loader = require("./loader")

local V = {}

-- ── boot ───────────────────────────────────────────────────────────────────
function V.boot(): any
	process.env.LIFESIM_PACK = "BitLeveling"
	local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	local Engine = Loader.require(root.Engine)
	local pack = Loader.pack(root)
	local sim = Engine.new(pack)
	local ctx: any = {
		root = root,
		Engine = Engine,
		pack = pack,
		sim = sim,
		Rng = Engine.Rng,
		HW = Engine.HunterWorld,
		Legacy = pack.legacy,
		recording = {},
	}
	-- what kind of card each event is
	local kind: { [string]: string } = {}
	for _, e in pack.events do
		local src = tostring(e.source or "")
		local k = "other"
		if string.sub(e.id, 1, 3) == "hw_" then
			k = "hw"
		elseif string.match(src, "^Chapter_") then
			k = "chapter"
		elseif src == "Canon" then
			k = "canon"
		elseif string.match(src, "^Saga_") then
			k = if (e.weight or 10) > 0 then "saga_open" else "saga"
		elseif string.match(src, "^Npc_Story") then
			k = if (e.weight or 10) > 0 then "story_open" else "story"
		elseif string.match(src, "^Npc_Meet") then
			k = "meet"
		elseif src == "Base" then
			k = "base"
		end
		if e.always and k == "other" then
			k = "always"
		end
		kind[e.id] = k
	end
	ctx.kind = kind
	-- every card a life is shown, in order (Sim:advance and Sim:forceEvent call setActor)
	local setActor = sim.setActor
	sim.setActor = function(self: any, life: any, event: any)
		local rec = ctx.recording[life]
		if rec then
			table.insert(rec.cards, { id = event.id, age = life.age, kind = kind[event.id] or "other" })
		end
		return setActor(self, life, event)
	end
	-- every headline a life's news gets (the news keeps only its last 48)
	local addNews = ctx.HW.addNews
	ctx.HW.addNews = function(life: any, tag: string, text: string, tone: string?, extra: any?)
		local rec = ctx.recording[life]
		if rec and type(text) == "string" then
			table.insert(rec.headlines, { tag = tag, text = text, age = life.age })
		end
		return addNews(life, tag, text, tone, extra)
	end
	return ctx
end

-- ── a player's profile ─────────────────────────────────────────────────────
function V.newProfile(surname: string?): any
	return {
		recentEvents = {},
		recentStories = {},
		unlocked = {},
		livesPlayed = 0,
		surname = if surname then { name = surname, tier = "common" } else nil,
		fates = {},
	}
end

-- what the server does before a new life (server/init.luau startLife), then the birth
function V.startLife(ctx: any, data: any, seed: number, opts: any?): (any, any)
	opts = opts or {}
	local sim, pack = ctx.sim, ctx.pack
	local current = data.life
	if current and current.alive then
		sim:kill(current, nil, "Walked away from this life")
		V.recordDeath(ctx, data, current)
	end
	-- what the last life met goes on the list the next lives see far less of
	if current and type(current.history) == "table" then
		data.recentEvents = data.recentEvents or {}
		local have = {}
		for _, id in data.recentEvents do
			have[id] = true
		end
		for id in current.history do
			if not have[id] then
				table.insert(data.recentEvents, id)
			end
		end
		while #data.recentEvents > 450 do
			table.remove(data.recentEvents, 1)
		end
	end
	local allowed = {}
	for _, o in pack.origins do
		if (o.glowCost or 0) <= 0 or data.unlocked[o.id] then
			table.insert(allowed, o.id)
		end
	end
	local district = nil
	if pack.legacy then
		district = pack.legacy.birthplace(data, district, pack.districts)
	end
	local surname = if type(data.surname) == "table" then data.surname.name else nil
	local newOpts: any = {
		seed = seed,
		rollOrigin = pack.creatorPicks == false,
		allowedOrigins = allowed,
		last = surname,
		district = district,
		birthEra = opts.era,
		avoidStories = data.recentStories,
		stale = data.recentEvents,
		difficulty = opts.difficulty or "normal",
	}
	-- (the Variety profile: cross-life novelty, beginnings, the world's twists)
	local variety = (pack :: any).variety
	if variety and variety.lifeOpts then
		variety.lifeOpts(data, newOpts)
	end
	local life, report = sim:newLife(newOpts)
	data.life = life
	if pack.legacy then
		pack.legacy.onLifeStart(sim, life, data, report)
	end
	if life.story then
		table.insert(data.recentStories, life.story)
		while #data.recentStories > 6 do
			table.remove(data.recentStories, 1)
		end
	end
	-- (they've lived before: server/init)
	if (pack :: any).childhood and data.livesPlayed > 0 then
		(pack :: any).childhood.again(life)
	end
	data.livesPlayed += 1
	return life, report
end

-- what the server does when a life ends (recordDeath's Legacy and Variety parts)
function V.recordDeath(ctx: any, data: any, life: any)
	if life.recorded then
		return
	end
	life.recorded = true
	local f = ctx.HW.fateOf(ctx.sim, life)
	if f then
		data.fates[f.id] = (data.fates[f.id] or 0) + 1
		-- (pack.story) the other endings the life had earned are found too, as on the server
		local story = (ctx.pack :: any).story
		if story and story.alsoEarned then
			for _, fid in story.alsoEarned(ctx.sim, life) do
				if fid ~= f.id then
					data.fates[fid] = (data.fates[fid] or 0) + 1
				end
			end
		end
	end
	if ctx.pack.legacy then
		pcall(ctx.pack.legacy.onLifeEnd, ctx.sim, life, data)
	end
	local variety = (ctx.pack :: any).variety
	if variety and variety.onLifeEnd then
		variety.onLifeEnd(ctx.sim, life, data)
	end
end

-- ── a player at the keys ───────────────────────────────────────────────────
-- answers a card: any open choice that isn't plainly fatal, long odds only now and then
local function answer(ctx: any, life: any, brain: any, rec: any)
	local sim, Rng = ctx.sim, ctx.Rng
	local guard = 0
	while life.alive and life.pending and guard < 30 do
		guard += 1
		local ev = sim.eventsById[life.pending]
		-- (the first look at the screen with a licence in hand opens the Hunter's file at the
		-- Association: everything else on it is only drawn)
		if life.flags.licensed and life.assoc == nil then
			sim:view(life)
		end
		local v = sim:cardView(life)
		local opts, all = {}, {}
		for _, c in (v.pending and v.pending.choices) or {} do
			if c.enabled then
				table.insert(all, c)
				local reckless = c.clash and (c.clash.bestOdds or c.clash.odds or 1) < 0.35
				local fatal = false
				for _, g in c.gains or {} do
					if g.key == "die" then
						fatal = true
					end
				end
				if not fatal and (not reckless or Rng.chance(brain, 0.12)) then
					table.insert(opts, c)
				end
			end
		end
		if #opts == 0 then
			opts = all
		end
		if #opts == 0 then
			life.pending = nil
			break
		end
		-- (ctx.pick: a player who always answers the same way: tests/life_choice_check)
		local pick = (ctx.pick and ctx.pick(life, ev, opts, brain)) or Rng.pick(brain, opts)
		if rec and #rec.choices < 12 and ev then
			table.insert(rec.choices, { id = ev.id, age = life.age, label = tostring(pick.label or pick.index) })
		end
		local approach = nil
		if pick.clash and pick.clash.approaches and #pick.clash.approaches > 0 then
			local best = pick.clash.approaches[1]
			for _, a in pick.clash.approaches do
				if a.odds > best.odds then
					best = a
				end
			end
			approach = best.id
		end
		local r = sim:choose(life, pick.index, approach)
		if not r then
			life.pending = nil
		end
		if life.battle then
			Loader.finishBattle(sim, life)
		end
		if life.run then
			Loader.finishRun(sim, life)
		end
		-- a sparring round in turns (the practice hall's instructor): fight it out, and yield if
		-- it drags; a life left mid-duel can't age, and would stand still for the rest of the test
		if life.duel and life.duel.npc then
			local rounds = 0
			while life.alive and life.duel and life.duel.npc and rounds < 40 do
				rounds += 1
				if not sim:sparAct(life, if rounds % 4 == 0 then "guard" else "attack", { timing = { hit = 0.7, guard = 0.7 } }) then
					break
				end
			end
			if life.duel and life.duel.npc and not sim:sparAct(life, "yield") then
				life.duel = nil
			end
		end
	end
end

-- spends the year's actions the way a casual player does: a few things off the DO tab
local function spend(ctx: any, life: any, brain: any)
	local sim, Rng, pack = ctx.sim, ctx.Rng, ctx.pack
	for _ = 1, 4 do
		if not life.alive or life.pending or (life.actionsLeft or 0) <= 0 then
			return
		end
		if Rng.chance(brain, 0.25) then
			return
		end
		local open = {}
		for _, a in pack.activities do
			-- (only what the DO tab lists: pack.doList's unlisted ones are never offered)
			local listed = not a.unlisted and not (a.listFrom and life.age < a.listFrom) and not (a.listTo and life.age > a.listTo)
			if listed and not a.shop and not a.market and a.move == nil then
				local _, enabled = sim:activityState(life, a)
				if enabled then
					table.insert(open, a.id)
				end
			end
		end
		if #open == 0 then
			return
		end
		local id = Rng.pick(brain, open)
		local ok = sim:doActivity(life, id, nil, nil)
		if not ok then
			return
		end
		answer(ctx, life, brain, nil)
	end
end

-- sees someone now and then (opts.people): whoever the goal on the screen names, or anyone
local function visit(ctx: any, life: any, brain: any)
	local sim, Rng = ctx.sim, ctx.Rng
	if not life.alive or life.pending or life.age < 5 or not Rng.chance(brain, 0.55) then
		return
	end
	local want = nil
	for _, s in (life.ls and life.ls.steps) or {} do
		if s.k == "talk" and not s.done then
			want = s.rel
		end
	end
	local list = {}
	for _, rel in life.relations do
		if rel.alive and rel.userId == nil and (want == nil or rel.id == want) then
			table.insert(list, rel)
		end
	end
	local rel = Rng.pick(brain, list)
	if not rel then
		return
	end
	for _, id in { "bl_kind_word", "bl_day_out", "bl_call", "bl_photo", "talk", "hang_out", "chat", "bl_neighbour_tea", "bl_rival_truce", "bl_challenge" } do
		local _, enabled = sim:interactionState(life, rel, id)
		if enabled then
			sim:interact(life, rel.id, id)
			answer(ctx, life, brain, nil)
			return
		end
	end
end

-- plays a life to `maxAge` (or its end); returns the record
function V.playLife(ctx: any, life: any, brainSeed: number, opts: any?): any
	opts = opts or {}
	local sim, Rng = ctx.sim, ctx.Rng
	local brain = { rng = Rng.seed(brainSeed) }
	local rec: any = { seed = brainSeed, cards = {}, headlines = {}, choices = {} }
	ctx.recording[life] = rec
	-- the birth's own cards came before the recording: none (a birth shows no card)
	local maxAge = opts.maxAge or 110
	local guard = 0
	while life.alive and life.age < maxAge and guard < 200 do
		guard += 1
		answer(ctx, life, brain, rec)
		if not life.alive then
			break
		end
		if opts.activities ~= false then
			spend(ctx, life, brain)
		end
		if opts.people then
			visit(ctx, life, brain)
		end
		if life.career == nil and life.age >= 15 and Rng.chance(brain, 0.35) then
			local open = {}
			for _, c in ctx.pack.careers.order do
				local ok = sim:careerState(life, c)
				if ok then
					table.insert(open, c)
				end
			end
			if #open > 0 then
				sim:joinCareer(life, Rng.pick(brain, open))
			end
		end
		answer(ctx, life, brain, rec)
		if not life.alive then
			break
		end
		-- a careful player patches up when hurt
		local vit = ctx.pack.stats.vital or "vitality"
		if (life.stats[vit] or 100) < 35 then
			life.stats[vit] = math.max(life.stats[vit], 45)
		end
		Loader.ageUp(sim, life)
	end
	answer(ctx, life, brain, rec)
	ctx.recording[life] = nil
	V.finish(ctx, life, rec)
	return rec
end

-- what a life met, read off it at the end
function V.finish(ctx: any, life: any, rec: any)
	rec.age = life.age
	rec.alive = life.alive
	rec.origin = life.origin
	rec.district = life.district
	rec.side = life.side
	rec.era = life.bornEra
	rec.year = life.bornYear
	rec.talent = life.talent
	rec.met = {}
	for _, rel in life.relations do
		if type(rel.roster) == "string" and string.sub(rel.roster, 1, 7) ~= "npc_sg_" then
			table.insert(rec.met, rel.roster)
		end
	end
	rec.made = 0
	for _, rel in life.relations do
		if rel.made then
			rec.made += 1
		end
	end
	rec.sagas, rec.stories, rec.chapters = {}, {}, {}
	for _, c in rec.cards do
		if c.kind == "saga_open" then
			table.insert(rec.sagas, c.id)
		elseif c.kind == "story_open" then
			table.insert(rec.stories, c.id)
		elseif c.kind == "chapter" then
			table.insert(rec.chapters, c.id)
		end
	end
	if not life.alive then
		local f = ctx.HW.fateOf(ctx.sim, life)
		rec.fate = f and f.id or "none"
	end
	local vary = life.vary
	rec.twists = {}
	rec.beginning = nil
	if type(vary) == "table" then
		for _, t in vary.twists or {} do
			table.insert(rec.twists, t.id)
		end
		rec.beginning = vary.beginning
	end
end

-- the birth reveal, as the client is sent it (Engine/View: life.reveal + the life's own fields)
function V.reveal(ctx: any, life: any): any
	local v = ctx.sim:view(life)
	local out: any = {
		era = life.bornEra,
		year = life.bornYear,
		origin = life.origin,
		district = life.district,
		side = life.side,
		talent = life.talent,
		name = life.first .. " " .. life.last,
	}
	if type(v.reveal) == "table" then
		out.twists = {}
		for _, t in v.reveal.twists or {} do
			table.insert(out.twists, t.text or t.name)
		end
		out.beginning = v.reveal.beginning and v.reveal.beginning.name
	end
	return out
end

-- ── measures ───────────────────────────────────────────────────────────────
-- a set of the card ids a record saw (before `age`), with a filter on their kind
function V.cardSet(rec: any, maxAge: number?, skip: { [string]: boolean }?): { [string]: boolean }
	local s = {}
	for _, c in rec.cards do
		if (maxAge == nil or c.age < maxAge) and not (skip and skip[c.kind]) then
			s[c.id] = true
		end
	end
	return s
end

function V.size(s: { [string]: any }): number
	local n = 0
	for _ in s do
		n += 1
	end
	return n
end

-- how much two sets share: Dice (2|A&B| / (|A|+|B|): "the share of the cards that are the
-- same") and Jaccard (|A&B| / |A|B|)
function V.overlap(a: { [string]: any }, b: { [string]: any }): (number, number)
	local na, nb, both = 0, 0, 0
	for k in a do
		na += 1
		if b[k] then
			both += 1
		end
	end
	for _ in b do
		nb += 1
	end
	if na + nb == 0 then
		return 0, 0
	end
	return 2 * both / (na + nb), both / (na + nb - both)
end

-- the mean overlap over every pair of a list of sets
function V.pairMean(sets: { any }): (number, number, number)
	local sd, sj, n, worst = 0, 0, 0, 0
	for i = 1, #sets do
		for j = i + 1, #sets do
			local d, jac = V.overlap(sets[i], sets[j])
			sd += d
			sj += jac
			n += 1
			worst = math.max(worst, d)
		end
	end
	if n == 0 then
		return 0, 0, 0
	end
	return sd / n, sj / n, worst
end

function V.listSet(list: { string }): { [string]: boolean }
	local s = {}
	for _, x in list do
		s[x] = true
	end
	return s
end

-- the first `n` card ids of a record, in order
function V.firstCards(rec: any, n: number, skip: { [string]: boolean }?): { string }
	local out = {}
	for _, c in rec.cards do
		if #out >= n then
			break
		end
		if not (skip and skip[c.kind]) then
			table.insert(out, c.id)
		end
	end
	return out
end

return V
