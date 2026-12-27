--[[
	WHAT IS NEW, ONE PRESS AWAY (the mod menu's page "New", server). Things that come by themselves
	only now and then in a life, brought about at once, so each of them can be looked at.

		L = Latest.new(env)      L.ops.<op>(who, payload) -> error?, words?      L.catalog(cat)

	street   somebody in the walked city has a story for you, a "!" over them   (HunterLive/LifePeople)
	power    you are asked which power to keep                                  (HunterLive/KeepPower)
	streets  how the part of the city you stand in is: chaos, uneasy, calm      (HunterLive/CityOrder, Fallout)
	leave    a Gate beside you that nobody goes to if you press LEAVE IT          (HunterLive/CityOrder)
	dailySeven   day seven of the daily reward, the next time they join         (server/init dailyCheck)
	The stories you play and the glowing cards are ordinary cards: `catalog` lists them, and the menu
	starts them with the op every card is started with (event).
]]

local Latest = {}

Latest.KIND = { story = "Story", turn = "Turning point", family = "Family", loss = "Loss", wonder = "Once in a life", crown = "The top" }
Latest.STREETS = { chaos = 100, uneasy = 45, calm = 0 }

function Latest.new(env: any): any
	local S, sim, Content = env.S, env.sim, env.Content
	local L: any = { ops = {}, tests = {} }
	local ops = L.ops

	local function live(who: any): (any, any)
		local HL = S.HunterLive
		local ch = who.target.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local out = HL and root and ch:GetAttribute("HunterLive") == true
		return if out then HL else nil, root
	end
	local OUT = "Walk the city first."

	L.tests.street = true
	function ops.street(who: any, a: any): (string?, string?)
		local HL = live(who)
		local people, pack, life = HL and HL.people, sim.pack, who.data.life
		if not people or not pack.streetTales or not pack.tales then
			return OUT
		end
		local D = HL.dungeons
		if D and D.of(who.target) then
			return "Not inside a Gate."
		end
		env.clearBusy(life)
		life.run, life.queue, life.playedAt = nil, {}, nil
		-- (each of them again, and the next one now)
		local st = pack.tales.state(life)
		st.street = st.street or {}
		st.street.at = nil
		local all, was = pack.streetTales.LIST, 0
		for i, row in all do
			life.history[row.first] = nil
			was = if row.id == L.last then i else was
		end
		local pick = all[was % #all + 1]
		for _, row in all do
			pick = if row.first == a.id then row else pick
		end
		st.street.next = pick.id
		people.drop(who.target)
		people.skip[who.target], people.nextFor[who.target] = nil, 0
		local ok, one = pcall(people.start, who.target)
		-- (somebody your own story sent comes before a stranger: for this once they wait)
		for _ = 1, 6 do
			if not ok or type(one) ~= "table" or one.want.card then
				break
			end
			people.skip[who.target].keys[one.want.key] = true
			people.drop(who.target)
			ok, one = pcall(people.start, who.target)
		end
		if not ok or type(one) ~= "table" or not one.want.card then
			people.drop(who.target)
			return "Nobody could stand near you here. Walk on a bit and press it again."
		end
		L.last = one.want.card -- (pressed again: the one after)
		return nil, one.want.name .. " has a story for you. Look for the blue \"!\"."
	end

	L.tests.power = true
	function ops.power(who: any): (string?, string?)
		local HL = live(who)
		local K = HL and HL.power and HL.power.keep
		local P = env.mod("Progression")
		local class = env.classOf(who.data.life)
		if not HL then
			return OUT
		elseif not K or not P or not class then
			return "Give them a class first."
		end
		local st = P.clean(who.data.hlProg)
		who.data.hlProg = st
		local key = P.classKey(class)
		local have = type(st.keep) == "table" and type(st.keep[key]) == "table" and #st.keep[key] or 0
		local need = K.P.KEEP_AT[have + 1]
		if not need then
			-- (all of them are picked: from the start again)
			st.keep[key], have, need = nil, 0, K.P.KEEP_AT[1]
		end
		if P.levelOf(tonumber(st.xp) or 0) < need then
			st.xp = P.totalFor(need)
		end
		K.hurry(who.target)
		env.tools.refresh(who.target, who.session, nil)
		return nil, "Pick a power you keep in every Gate. It comes up in a moment."
	end

	L.tests.streets = true
	function ops.streets(who: any, a: any): (string?, string?)
		local HL, root = live(who)
		local to = Latest.STREETS[a.how]
		if not HL or not HL.order then
			return OUT
		elseif not to then
			return "Chaos, uneasy or calm."
		end
		local _, Map = env.cityMods()
		local district = Map and Map.districtAt(root.Position)
		if not district then
			return "Not here: go into a part of the city."
		end
		HL.order.shake(district.id, -100)
		if to > 0 then
			HL.order.shake(district.id, to, "the Gate you let go", root.Position)
		end
		-- (and in the life: the News, CHOICES, what people say)
		local life, F = who.data.life, sim.pack.fallout
		if F then
			F.shake(sim, life, life.district, -100, nil, nil)
			if to > 0 then
				F.shake(sim, life, life.district, to, "this street", nil)
			end
			env.pushLife(who.target, who.session, nil, nil)
		end
		return nil, (district.name or "This part of the city") .. (if to == 0 then " is calm again." elseif to >= 90 then " is in chaos. Look around you." else " is uneasy.")
	end

	-- (its card's LEAVE IT: the city would roll whether somebody else goes, here nobody does)
	function ops.leave(who: any): (string?, string?)
		local HL, root = live(who)
		local D = HL and HL.dungeons
		if not HL or not HL.order then
			return OUT
		elseif D and D.of(who.target) then
			return "Not inside a Gate."
		end
		local site, best = nil, math.huge
		for _, sd in HL.sites or {} do
			local d, taken = (sd.pos - root.Position).Magnitude, false
			for _, other in HL.incidents or {} do
				taken = taken or other.site == sd
			end
			if not taken and d > 30 and d < best then
				site, best = sd, d
			end
		end
		local inc = site and HL.spawn({ site = site, kind = "gate", rank = math.clamp((env.rankOf(who.data.life) or 1) - 1, 1, 4) })
		if not inc then
			return "No free spot for a Gate here."
		end
		inc.nobody = true
		return nil, string.format("A Gate opens at %s. Walk up to it and press LEAVE IT: it breaks in about a minute.", tostring(inc.label))
	end

	function ops.dailySeven(who: any): (string?, string?)
		local d = who.data
		d.daily = { lastDay = math.floor(os.time() / 86400) - 1, streak = 6 }
		return nil, "Leave and come back: it's day seven of the daily reward."
	end

	-- (their names: the same as in the list of all cards, a word for what kind it is in front)
	function L.catalog(cat: any)
		local byId, title = {}, {}
		for _, e in Content.events or {} do
			byId[e.id] = e
		end
		for _, row in cat.events or {} do
			title[row.id] = row.name
		end
		local function list(rows: any, into: string)
			cat[into] = {}
			for _, row in rows or {} do
				if title[row.first] then
					table.insert(cat[into], { id = row.first, name = title[row.first], sub = row.who and row.who.name or nil })
				end
			end
		end
		local pack = sim.pack
		list(pack.tales and pack.tales.LIST, "tales")
		list(pack.streetTales and pack.streetTales.LIST, "streetTales")
		cat.glowing = {}
		for id, name in title do
			local kind = byId[id] and Latest.KIND[byId[id].special]
			if kind then
				table.insert(cat.glowing, { id = id, name = name, sub = kind })
			end
		end
		table.sort(cat.glowing, function(a, b)
			return if a.sub ~= b.sub then a.sub < b.sub elseif a.name ~= b.name then a.name < b.name else a.id < b.id
		end)
	end
	return L
end

return Latest
