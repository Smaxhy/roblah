--[[
	SOMEBODY TELLS YOU ABOUT A PLACE (BitLeveling, ORIGINAL GAME CONTENT): pack.roads. The middle of the road, D-rank
	to B-rank, is Gates; and round the city lie whole lands that nobody ever told a new Hunter about. Now somebody out
	of their own life does, one land at a time: they walk up to you in the street, say what is there in three lines,
	and one press takes you.

		roads.want(sim, life, skip?)  -> the next one, as LifeStreet wants it (server/HunterLive/LifePeople stands them up)
		roads.goal(sim, life)         -> { id, text, why, action, reward } for NEXT GOAL, once somebody has told you
		roads.now(life)               -> the land you were told about and haven't been to, or nil
		roads.done(sim, life)         -> what is new since the last look: { { road, who, counts } }   (server/HunterLive/RoadOut)

	EACH LAND ONCE A LIFE. "Been there" is the first job of that land done, by the land's own flag, however you got there.
	THE FIRST JOB COUNTS AS A GATE for your next rank: a day out never keeps anybody from B-rank.
	Kept: life.rd = { at = Gates won when somebody last told you, told = { [id] = times }, who = { [id] = a relation's id },
	paid = { [id] = true }, ask = an id the mod menu wants told now }.
]]
local R = {}

-- rank: from this one on. to: its name at the travel desk (HunterWork.TRAVEL). been(flags): its first job is done.
-- who: which of your people tells you, the first there is. {who} is their name
R.LIST = {
	{
		id = "sky", to = "shattered", rank = 2, name = "The Shattered Sky", who = { "pal", "rival", "kin", "mentor" },
		been = function(f: any): boolean
			return (tonumber(f.sky_quest) or 0) >= 1
		end,
		open = "Look up! No, higher!",
		title = "Islands in the air",
		text = "'There's land up there,' says {who}. 'Sixty islands, over the clouds. You leap from stone to stone, on a beast. They lend you one! Ask for Kessa. She pays with a blade.'",
		go = { "Go up there now", "You're on the quay in a moment. The first job is short." },
		no = "'Fine. But go before it's full of tourists,' says {who}.",
		goal = "Visit the Shattered Sky", why = "Islands in the air, and a beast to leap on. Do Kessa's first job. Tap here to go.", reward = "A blade",
		back = "'You went! Did you fall off? Everybody falls off.'",
	},
	{
		id = "jeju", to = "jeju", rank = 2, name = "Jeju", who = { "kin", "mentor", "pal" },
		been = function(f: any): boolean
			return f.first_jeju ~= nil
		end,
		open = "You smell of Gate.",
		title = "A day by the sea",
		text = "'When did you last see the sun?' says {who}. 'Go to Jeju for a day. Harbormaster Ko needs a basket fetched, and he has a locker full of weapons. Three minutes' work.'",
		go = { "Take the boat now", "A green island, one errand, and a weapon to take home." },
		no = "'The sea can wait. It's good at that,' says {who}.",
		goal = "Spend a day on Jeju", why = "Fetch Ko's basket, and he opens his weapon locker for you. Tap here to go.", reward = "A weapon",
		back = "'There. You've got some color back.'",
	},
	{
		id = "steppe", to = "steppe", rank = 3, name = "The Hollow Steppe", who = { "mentor", "kin", "pal" },
		been = function(f: any): boolean
			return f.steppe_job ~= nil
		end,
		open = "You're good in a room.",
		title = "No walls out there",
		text = "'In a Gate there's always a wall behind you,' says {who}. 'Go where there isn't one. Grass to the end of the world, and things that hunt in it. The camp lends you a beast. Do one job for them.'",
		go = { "Ride out there now", "You start at the Gate Camp. The board has the jobs." },
		no = "'Walls it is, then,' says {who}.",
		goal = "Ride out on the Hollow Steppe", why = "Do one job from the camp's board, on a beast they lend you. Tap here to go.", reward = "Good pay",
		back = "'You keep looking behind you. Good. That's what it's for.'",
	},
	{
		id = "kettle", to = "kettlehorn", rank = 3, name = "Kettlehorn", who = { "rival", "pal", "mentor" },
		been = function(f: any): boolean
			return f.first_kettlehorn ~= nil
		end,
		open = "You haven't been, have you?",
		title = "The wave that never fell",
		text = "'There's an island with a volcano on it,' says {who}. 'And a wave as high as a house that froze as it fell. I walked under it. Twice! Doctor Crewe gives you a weapon if you bring her black glass.'",
		go = { "Go and see it now", "Under the wave, one fight, black glass, and a weapon." },
		no = "'I knew it,' says {who}.",
		goal = "Walk under the wave on Kettlehorn", why = "Bring Doctor Crewe black glass, and she gives you a weapon. Tap here to go.", reward = "A weapon",
		back = "'All right. You've been. I was faster.'",
	},
} :: { any }
R.byId = {} :: { [string]: any }
for _, d in R.LIST do
	R.byId[d.id] = d
end
R.FIRST = 4 -- (so many Gates won before the first of them: the first ones open your moves)
R.APART = 5 -- (Gates from one to the next: every other time they come home for a year, and the others have the rest)
R.BY = 6 -- (and at so many the first of them waits for nobody: not even for a main story's people: street.first)
R.TELLS = 2 -- (times somebody comes about the same land)
R.TOP = 5 -- (from this rank on nobody has to be told: they have the travel desk)

function R.install(pack: any): any
	local api: any = { LIST = R.LIST, byId = R.byId, R = R }
	pack.roads = api

	local function gates(life: any): number
		local op = pack.opening
		local ok, n = pcall(op and op.gatesCleared or function()
			return 0
		end, life)
		return if ok and type(n) == "number" then n else 0
	end
	local function state(life: any): any
		if type(life.rd) ~= "table" then
			life.rd = { at = 0, told = {}, who = {}, paid = {} }
			-- (a life from before this: what it did out there long ago isn't news today)
			for _, road in R.LIST do
				life.rd.paid[road.id] = if road.been(life.flags or {}) then true else nil
			end
		end
		local st = life.rd
		for _, k in { "told", "who", "paid" } do
			st[k] = if type(st[k]) == "table" then st[k] else {}
		end
		return st
	end
	local function rankOf(life: any): number
		local form = pack.forms and pack.forms[life.form or ""]
		return (form and form.hunterRank) or 0
	end
	-- who of theirs would tell them this: a living one, old enough to have been there
	local function person(sim: any, life: any, road: any): any?
		if not pack.lifeStory then
			return nil
		end
		for _, role in road.who do
			local rel = pack.lifeStory.cast(sim, life, role)
			if rel and rel.alive and rel.userId == nil and (rel.age or 0) >= 12 then
				return rel, role
			end
		end
		return nil
	end
	local function fill(text: string, rel: any): string
		return (string.gsub(text, "{who}", rel and tostring(rel.first) or "They"))
	end

	-- the land they were told about last and haven't done the first job of
	function api.now(life: any): any?
		local st = type(life.rd) == "table" and life.rd or nil
		local road = st and R.byId[st.now or ""]
		return if road and not road.been(life.flags or {}) then road else nil
	end
	function api.want(sim: any, life: any, skip: any?): any?
		local f = life.flags or {}
		local rank = rankOf(life)
		local asked = type(life.rd) == "table" and life.rd.ask ~= nil
		if not f.licensed or f.world_rewritten or (not asked and (rank < 2 or rank >= R.TOP)) then
			return nil
		end
		local st, won = state(life), gates(life)
		if not st.ask and (won < R.FIRST or (st.at > 0 and won - st.at < R.APART)) then
			return nil
		end
		for _, road in R.LIST do
			local key = "road:" .. road.id
			local free = rank >= road.rank and not road.been(f) and (tonumber(st.told[road.id]) or 0) < R.TELLS
			if (if st.ask then st.ask == road.id else free) and not (skip and skip[key]) then
				local rel, role = person(sim, life, road)
				if rel then
					return {
						key = key, name = rel.first, kind = if (rel.rank or 0) > 0 then "hunter" else "civilian", seed = "rel" .. tostring(rel.id), rel = rel.id, age = rel.age, role = role,
						open = road.open, a = "Talk", travel = road.to, title = road.title, text = fill(road.text, rel),
						choices = { { i = 1, label = road.go[1], hint = road.go[2], go = true }, { i = 2, label = "Not today" } },
					}
				end
			end
		end
		return nil
	end
	-- their answer. 1: go there now (LifePeople takes them); 2: not today, and NEXT GOAL keeps it
	function api.answer(sim: any, life: any, id: string, n: number): (string?, any?)
		local road = R.byId[id]
		local st = state(life)
		if not road or (road.been(life.flags or {}) and st.ask ~= id) then
			return nil
		end
		st.ask = nil
		local rel = person(sim, life, road)
		st.at, st.now, st.age = math.max(1, gates(life)), id, life.age
		st.told[id] = (tonumber(st.told[id]) or 0) + 1
		st.who[id] = rel and rel.id or nil
		if rel then
			rel.talked = rel.talked or {}
			rel.talked.street = life.age
			rel.bond = math.min(100, (rel.bond or 50) + 2)
		end
		if n == 1 then
			return nil, { travel = road.to }
		end
		return fill(road.no, rel)
	end
	function api.goal(_sim: any, life: any): any?
		local road = api.now(life)
		return road and { id = "road_" .. road.id, text = road.goal, why = road.why, action = "roadOut", reward = road.reward } or nil
	end
	-- the first jobs that were done since the last look. It counts as a Gate won for the next rank, once each
	function api.done(sim: any, life: any): { any }
		local out = {}
		local f = life.flags
		if type(f) ~= "table" or not life.alive or rankOf(life) < 1 then
			return out
		end
		for _, road in R.LIST do
			local st = state(life)
			if road.been(f) and not st.paid[road.id] then
				st.paid[road.id] = true
				local rel = st.who[road.id] and sim:relationById(life, st.who[road.id])
				rel = if rel and rel.alive then rel else nil
				if rel then
					rel.bond = math.min(100, (rel.bond or 50) + 4)
				end
				table.insert(out, { road = road, who = rel and rel.first, line = rel and road.back })
			end
		end
		return out
	end

	-- (right after a main story's people. It used to stand behind whoever is alive because of you, who come once in
	-- every year of the life: played from D-rank to B-rank in years of three Gates, nobody ever told them)
	local street = pack.lifeStreet
	if street and street.sources then
		table.insert(street.sources, math.min(2, #street.sources + 1), api.want)
		street.first = function(sim: any, life: any, skip: any?): any?
			local st = type(life.rd) == "table" and life.rd or nil
			return if (st == nil or (tonumber(st.at) or 0) == 0) and gates(life) >= R.BY then api.want(sim, life, skip) else nil
		end
		street.answers.road = function(sim: any, life: any, id: string, n: number)
			return api.answer(sim, life, id, n)
		end
	end
	return api
end

return R
