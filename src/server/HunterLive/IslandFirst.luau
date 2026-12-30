--[[
	THE FIRST QUIET VISIT (BitLeveling, server; beside IslandDay). Whoever comes to an island for the first time in a life
	is told what they are here for by somebody who lives there, has one small thing to do at once, and goes home with
	something in their hands: a weapon of their own rank. Three minutes, for every rank; after it the island is as open
	as before. What there is to do is Games/BitLeveling/IslandArcs.DAY.<id>.first:

		first = {
			call             what the boat lists say of the island to whoever has never been there
			from, hello      who says it, and what (once, when they stand on the island)
			steps            { name, say, line, <what>, talk? }: the card shows the first one that is still open; what somebody
			                 has done ahead of it counts (only who is talked to comes after all that stand before them)
			                   at = { x, z }, r?      go there                 stamp = "Dawn Crown"   that named place
			                   pack = true            put out one pack         vein = true            break black glass
			                   folk = "Doctor Crewe"  talk to them (talk: what they say to that)
			                   within = 75            seconds: in time, the reward has `stars`, else one less
			pay              { money, xp, stars }     missions of their own rank, of the island's own xp, the weapon's stars
			why              what all of it is for, on the card
			title, log       over what they get, and the line in their life
		}

		F = First.new(L, tools, R, D, help, v)     v: the visit
			F.step(player, now)            once a second for whoever is ashore
			F.did(player, what, which?)    "stamp" | "pack" | "vein"
			F.talk(player, name) -> string?     what they say to this Hunter now (nil: their usual word)
			F.view(player, at, out)        what is next on the events' card; true while the visit's first errand runs
			F.got[player]                  { [step] = true } (none: all done, or not begun)
]]
local First = {}
local V = Vector3.new

function First.new(L: any, tools: any, R: any, D: any, help: any, v: any): any
	local Kit, E = tools.Kit, tools.E
	local S = L.S
	local def = v.day.first
	local F: any = { got = {}, since = {}, late = {} }
	local flag = "first_" .. v.arc

	local function lifeOf(p: any): (any, any)
		local session = S.sessions[p]
		return session, session and L.lifeOf(session)
	end
	local function done(p: any): boolean
		local _, life = lifeOf(p)
		return life == nil or life.flags == nil or life.flags[flag] ~= nil
	end
	F.done = done
	local function folkAt(name: string): Vector3?
		for _, f in v.day.folk do
			if f[1] == name then
				return v.at(f[2][1], f[2][2], 3)
			end
		end
		return nil
	end
	-- where a step is for this Hunter just now
	local function where(p: any, s: any, from: Vector3): Vector3?
		if s.at then
			return v.at(s.at[1], s.at[2], 3)
		elseif s.stamp then
			return v.places[s.stamp]
		elseif s.folk then
			return folkAt(s.folk)
		elseif v.wild and s.pack then
			return v.wild.packAt(p, from)
		elseif v.wild and s.vein then
			return v.wild.veinAt(p, from)
		end
		return nil
	end
	local function reward(p: any)
		local session, life = lifeOf(p)
		if not life then
			return
		end
		life.flags[flag] = true
		local own = math.clamp(math.max(1, E.rankOfPlayer(p)), 1, 6)
		local P = def.pay
		local money = math.max(1, math.floor(Kit.data().MISSION_PAY[own] * P.money + 0.5))
		E.give(p, session, { xp = math.floor(R.data.REWARD[v.arc].xp[own] * P.xp + 0.5), money = 0, shards = 0, why = "event", stats = {} })
		Kit.grant(L, p, {
			money = money, loot = { rank = own, chance = 1, minStars = math.max(1, P.stars - (if F.late[p] then 1 else 0)) },
			log = def.log,
		}, nil, nil, { title = def.title, what = "hoard", rank = own })
	end
	-- the first step that is still open, and its number
	local function now(p: any): (any, number)
		local got = F.got[p]
		for k, s in if got then def.steps else {} do
			if not got[k] then
				return s, k
			end
		end
		return nil, 0
	end
	F.now = now
	local function on(p: any, k: number)
		local _, was = now(p)
		F.got[p][k] = true
		local s, n = now(p)
		if n ~= was then
			F.since[p] = os.clock()
		end
		if not s then
			F.got[p] = nil
			reward(p)
			F.late[p] = nil
		end
	end

	function F.did(p: any, what: string, which: string?)
		for k, s in def.steps do
			if F.got[p] and not F.got[p][k] and s[what] and (s[what] == true or s[what] == which) then
				on(p, k)
				return
			end
		end
	end
	function F.talk(p: any, name: string): string?
		local s, k = now(p)
		if s and s.folk == name then
			if s.within and os.clock() - (F.since[p] or 0) > s.within then
				F.late[p] = true
			end
			local late = F.late[p]
			on(p, k)
			return if late and s.lateTalk then s.lateTalk else s.talk
		end
		return nil
	end
	function F.step(p: any, _t: number)
		local root = Kit.rootOf(p)
		if not root or done(p) or (v.day.film and not D.born(p, v.arc)) then
			return
		end
		if not F.got[p] then
			F.got[p], F.since[p] = {}, os.clock()
			Kit.notice(L, { p }, { key = "isleday:first", level = "important", title = string.upper(def.from), text = def.hello, tone = "info" })
			return
		end
		for k, s in def.steps do
			local at = F.got[p] and not F.got[p][k] and (s.at or s.stamp) and where(p, s, root.Position)
			if at and Kit.flat(root.Position, at) < (s.r or 40) and math.abs(root.Position.Y - at.Y) < 40 then
				on(p, k)
			end
		end
	end
	function F.view(p: any, from: Vector3, out: any): boolean
		local s, n = now(p)
		if not s then
			return false
		end
		local at = where(p, s, from)
		local got, count = F.got[p], 0
		local goals = {}
		for k, q in def.steps do
			count += if got[k] then 1 else 0
			table.insert(goals, {
				name = q.name, have = 0, need = 1, done = got[k] == true,
				far = if k == n and at then math.floor(Kit.flat(from, at) + 0.5) else nil,
			})
		end
		out.goals = goals
		if not out.warn then
			-- (what is too strong for them comes first)
			out.objective, out.how = def.why, s.say
			out.line, out.lineAt = s.line or s.name, at and Kit.v3t(at)
		end
		if s.within and not F.late[p] then
			local left = math.floor(s.within - (os.clock() - (F.since[p] or 0)))
			if left > 0 then
				out.left = left
			end
		end
		out.progress = { have = count, need = #def.steps, label = "First visit" }
		out.marks, out.markNames = if at then { Kit.v3t(at + V(0, 3, 0)) } else nil, if at then { s.name } else nil
		return true
	end
	function F.left(p: any)
		F.got[p], F.since[p], F.late[p] = nil, nil, nil
	end
	return F
end

return First
