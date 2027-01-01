--[[
	PAST RANK S (the mod menu, server): the class upgrades (S+, SS+, SSS+), the eighteen subclasses,
	the eighteen Monarchs, and how hard the world is.

		C = Climb.new(env, presets)    C.ops.<op>(who, payload) -> error?, words?    C.catalog(cat)
		Climb.sky(st, key, sub, P)     charts a subclass, then every star that can be, on a record
	The rules are Hunter/Ladder's and Hunter/Progression's own: a star only goes where a player could
	put it, and the upgrade itself is server/HunterLive/Upgrades' (its scene plays in the city).
]]

local Climb = {}

-- the way from the constellation's first star to a subclass's keystone, then the rest of the sky
function Climb.sky(st: any, key: string, sub: any, P: any)
	local node = sub and sub.node
	if node and P.nodes[node] and not P.has(st, node) then
		local from, line = { [node] = "" }, { node }
		local i, root = 1, nil
		while line[i] and not root do
			local id = line[i]
			i += 1
			if P.nodes[id].root or P.has(st, id) then
				root = id
				break
			end
			for _, other in P.nodes[id].links or {} do
				local n = P.nodes[other]
				if n and from[other] == nil and n.tree == key and not n.subclass and not n.sub and not n.upTier then
					from[other] = id
					table.insert(line, other)
				end
			end
		end
		local at = root
		while at and at ~= "" do
			if not P.has(st, at) then
				P.allocate(st, key, at)
			end
			at = from[at]
		end
	end
	-- (its own branch and the upgrade's stars first: they are what an upgrade is looked at for)
	local list = table.clone(P.trees[key].nodes)
	local function first(id: string): number
		local n = P.nodes[id]
		return if n.upTier then 0 elseif n.sub then 1 else 2
	end
	table.sort(list, function(a, b)
		local x, y = first(a), first(b)
		return if x ~= y then x < y else a < b
	end)
	local again = true
	while again do
		again = false
		for _, id in list do
			if not (P.nodes[id].subclass and node) and P.canAllocate(st, key, id) and P.allocate(st, key, id) then
				again = true
				break
			end
		end
	end
end

function Climb.new(env: any, presets: any): any
	local S, sim, Content, mod = env.S, env.sim, env.Content, env.mod
	local C: any = { ops = {} }
	local ops = C.ops

	local function subOf(id: any): any
		local Sub = mod("Subclasses")
		return if type(id) == "string" and Sub then Sub.byId[id] else nil
	end
	local function titleNow(st: any, class: string, tier: number): string
		local ok, words = pcall(function()
			local key = mod("Progression").classKey(class)
			return mod("Ladder").classTitle(mod("Subclasses"), class, mod("Ladder").subclassOf(st, key, mod("Progression"), mod("Subclasses")), tier)
		end)
		return if ok and type(words) == "string" and words ~= "" then words else class
	end
	-- the life can hold a tier: its class, its rank, its level
	local function ready(who: any, class: string, tier: number): any
		local P, Ladder = mod("Progression"), mod("Ladder")
		local life, data = who.data.life, who.data
		local ctx = { player = who.target, session = who.session, data = data }
		if env.classOf(life) ~= class then
			env.Admin.lifeOps.class(life, { id = class }, ctx)
		end
		local need = if tier > 0 then 3 + tier else 1
		if (env.rankOf(life) or 0) < need then
			env.Admin.lifeOps.rank(life, { rank = need }, ctx)
		end
		env.clearBusy(life)
		life.queue = {}
		local st = P.clean(data.hlProg)
		st.xp = math.max(st.xp or 0, P.totalFor(if tier > 0 then Ladder.LEVEL[tier] else 12))
		return st
	end
	local function flags(life: any, tier: number)
		for k = 1, 3 do
			life.flags["up_ready_" .. k] = nil
			life.flags["upgraded_" .. k] = if k <= tier then true else nil
		end
	end

	function ops.upgrade(who: any, a: any): (string?, string?)
		local P, Ladder, Sub = mod("Progression"), mod("Ladder"), mod("Subclasses")
		local tier = math.clamp(math.floor(tonumber(a.tier) or 0), 0, Ladder.MAX)
		local life, data = who.data.life, who.data
		local class = env.classOf(life)
		if not class then
			return "Give them a class first."
		end
		local key = P.classKey(class)
		local st = ready(who, class, tier)
		local had = Ladder.subclassOf(st, key, P, Sub)
		if had == nil and tier > 0 then
			st.alloc[key] = {}
			had = Sub.byClass[class][1].id
		end
		-- (going down: the stars only that upgrade opens go with it)
		if (st.up[key] or 0) > tier then
			local keep = {}
			for _, id in st.alloc[key] or {} do
				if not (P.nodes[id] and P.nodes[id].upTier and P.nodes[id].upTier > tier) then
					table.insert(keep, id)
				end
			end
			st.alloc[key] = keep
		end
		-- (one step up in the city is the game's own upgrade, with its scene)
		local up = S.HunterLive and S.HunterLive.admin and S.HunterLive.admin.up
		local before = if tier > 0 and up and up.upgrade then tier - 1 else tier
		st.up[key] = before
		data.hlProg = st
		if before < tier then
			pcall(up.upgrade, who.target, who.session, tier)
			data.hlProg.up[key] = tier
		end
		if tier > 0 then
			Climb.sky(data.hlProg, key, subOf(had), P)
		end
		flags(life, tier)
		return nil, if tier == 0 then "No class upgrade." else string.format("%s: %s.", Ladder.TIERS[tier].mark, titleNow(data.hlProg, class, tier))
	end

	-- THE ARCH MONARCH (Hunter/ArchMonarch): everything it asks for at once, and then its quest from the start, with
	-- five wings lit, or awake (film: the first press of Z plays the film, with nobody near)
	function ops.arch(who: any, a: any): (string?, string?)
		local P, Ladder, Arch = mod("Progression"), mod("Ladder"), mod("ArchMonarch")
		local life = who.data.life
		local class = env.classOf(life)
		if not class then
			return "Give them a class first."
		end
		local st = who.data.hlProg
		if not st or (st.up and st.up[P.classKey(class)] or 0) < Ladder.MAX then
			local err = ops.upgrade(who, { tier = Ladder.MAX })
			if err then
				return err
			end
			st = who.data.hlProg
		end
		life.flags.leveler = true
		st.xp = math.max(st.xp or 0, P.totalFor(Arch.NEED.level))
		if not (life.flags.te_break or life.flags.te_sit or life.flags.te_free) then
			life.flags.te_break = true -- (the Measure's last act, one of its three ends)
		end
		if a.to == "quest" or a.to == "five" then
			life.hlArch = { n = if a.to == "five" then Arch.NEED.wings - 1 else 0 }
		else
			life.hlArch = { open = true, seen = a.film ~= true or nil }
		end
		local F = S.HunterLive and S.HunterLive.power and S.HunterLive.power.reigns and S.HunterLive.power.reigns.forms
		if F then
			F.wake(who.session)
			F.gauge(who.session, 100)
		end
		if a.arm == true then
			-- (THE SYSTEM's weapon of their class: in the form the two are one, and it takes the color of what they cast)
			local err, said = env.tools.ops.beneath(who, { to = "arm" })
			if err then
				return err
			end
			return nil, "You are the Arch Monarch. " .. tostring(said) .. " Press Z."
		end
		return nil, if a.to == "quest" then "The Arch Monarch's quest: six bosses of A-rank or more in your form. Your form is full." elseif a.to == "five" then "Five wings are lit. One more boss in your form."
			elseif a.film then "You are the Arch Monarch. Press Z somewhere quiet: the film plays first." else "You are the Arch Monarch. Press Z."
	end

	function ops.subclass(who: any, a: any): (string?, string?)
		local sub = subOf(a.id)
		if not sub then
			return "No subclass like that."
		end
		local P = mod("Progression")
		local key = P.classKey(sub.class)
		local tier = math.clamp(tonumber(P.clean(who.data.hlProg).up[key]) or 0, 0, 3)
		local st = ready(who, sub.class, tier)
		st.alloc[key] = {}
		who.data.hlProg = st
		Climb.sky(st, key, sub, P)
		return nil, "Subclass: " .. sub.name .. (if tier > 0 then " (" .. titleNow(st, sub.class, tier) .. ")" else "") .. "."
	end

	-- a whole Monarch: rank S, every star, move, mastery and piece of gear that goes with it
	function ops.monarch(who: any, a: any): (string?, string?)
		local Sub = mod("Subclasses")
		local sub = Sub and type(a.id) == "string" and Sub.byMonarch[a.id]
		if not sub then
			return "No Monarch like that."
		end
		local up = math.clamp(math.floor(tonumber(a.tier) or 3), 1, 3)
		presets.build(who.data.life, who.data, { class = sub.class, rank = 6, kind = "best", up = up, sub = sub })
		flags(who.data.life, up)
		-- (and its form on Z is awake and full: until January 2027 a Monarch from here had that quest still before them)
		pcall(function()
			local F = S.HunterLive.power.reigns.forms
			F.wake(who.session)
			F.gauge(who.session, 100)
		end)
		return nil, sub.monarch.title .. ". It stays."
	end

	function ops.difficulty(who: any, a: any): (string?, string?)
		local D = Content.difficulties
		local def = D and type(a.id) == "string" and table.find(D.order, a.id) and D[a.id]
		if not def then
			return "No world like that."
		end
		who.data.life.difficulty = a.id
		return nil, "This life: " .. def.name .. ". The next Gate and the next fight are that hard."
	end

	function C.catalog(cat: any)
		local Sub = mod("Subclasses")
		cat.subclasses, cat.monarchs = {}, {}
		for _, s in (Sub and Sub.list) or {} do
			local class = Content.affinities and Content.affinities[s.class] and Content.affinities[s.class].name or s.class
			table.insert(cat.subclasses, { id = s.id, name = s.name, sub = class .. ". Then " .. s.t1 .. ", " .. s.t2 .. ", " .. s.monarch.short .. "." })
			table.insert(cat.monarchs, { id = s.monarch.id, name = s.monarch.title, sub = class .. ", " .. s.name })
		end
		cat.worlds = {}
		for _, id in (Content.difficulties and Content.difficulties.order) or {} do
			table.insert(cat.worlds, { id = id, name = Content.difficulties[id].name })
		end
	end
	return C
end

return Climb
