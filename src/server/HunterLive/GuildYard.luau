--[[
	A GUILD'S PEOPLE AT THEIR OWN DOOR, AND THE ONES WHO COME UP TO YOU (BitLeveling, server).

	GuildStreet puts two or three of each guild near its hall's door while somebody is about, and they walk
	their streets. Here they live there: two of them spar and get their breath back, somebody stretches,
	keeps the door, eats on their feet, reads the reports, talks; and then a round of the streets again.

	THE ONES OF YOUR GUILD know you. The nearest looks up when you come, and nods, or bows to somebody who
	stands over them; they have a word for you now and then (never more than the street gives you: one line
	every 20 to 40 seconds, StreetLife's clock). When you come back from a Gate they cheer.

	SOMEBODY OF YOUR GUILD YOU ARE CLOSE TO (the bonds you have: life.relations with a guild) comes up to
	you in the street, once a year of the life each, with something that is really theirs: the cat behind
	the hall, a second torch, the drawing of what you met. server/HunterLive/LifePeople stands them up, as
	it does everybody of your life; NpcLines.mates has the words, by the one true thing the guild's page
	says of them (Games/BitLeveling/GuildPeople's `line`).

		GuildYard.new(L) -> yard         L = StreetLife's, and life = StreetLife's own table
		yard.step(now)                   once a second or so
		yard.count                       { spar, alone, met, cheers }: tests read it
]]
local RS = game:GetService("ReplicatedStorage")

local GuildYard = {}
GuildYard.FAR = 62 -- studs from the door: further, and they are on a round
GuildYard.NOTICE = 24 -- how near you come before the nearest of your guild looks up
GuildYard.CLOSE = 40 -- the bond somebody of your guild needs to come up to you
GuildYard.HELLO = "There you are."

local function flat(a: Vector3, b: Vector3): number
	local x, z = a.X - b.X, a.Z - b.Z
	return math.sqrt(x * x + z * z)
end
local function games(name: string): any
	local ok, m = pcall(function()
		return require((_G.LifeSimTree or RS:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild(name)) :: any
	end)
	return if ok then m else nil
end

function GuildYard.new(L: any): any
	local Npcs, Map, S, X = L.Npcs, L.Map, L.S, L.life
	local Lines = require(script.Parent:WaitForChild("NpcLines")) :: any
	local People = games("GuildPeople")
	local rng = Random.new()
	local yard: any = { count = { spar = 0, alone = 0, met = 0, cheers = 0 } }
	local function chance(p: number): boolean
		return rng:NextNumber() < p
	end

	-- open ground before a door: where two can face each other, and where one can stand
	local grounds: { [string]: any } = {}
	local function ground(id: string, at: Vector3): any
		local g = grounds[id]
		if g then
			return g
		end
		g = { two = {}, one = {} }
		for _, r in { 5.5, 8.5, 12 } do
			for k = 0, 11 do
				local a = k * math.pi / 6
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local p = at + out * r
				if Map.lineOpen(at, p, 1.2) then
					local side = Vector3.new(-out.Z, 0, out.X)
					table.insert(g.one, { at = p, face = out })
					if Map.lineOpen(p - side * 2.4, p + side * 2.4, 1.2) then
						table.insert(g.two, { at = p, side = side })
					end
				end
			end
		end
		grounds[id] = g
		return g
	end
	local function taken(list: { any }, p: Vector3, gap: number): boolean
		for _, c in list do
			local q = c.plan
			if q and flat(q.at, p) < gap then
				return true
			end
		end
		return false
	end
	-- the nearest open ground that nobody has
	local function pick(spots: { any }, list: { any }, gap: number): any
		local n = #spots
		if n == 0 then
			return nil
		end
		local s = rng:NextInteger(1, math.min(n, 10))
		for k = 0, math.min(n, 14) - 1 do
			local q = spots[(s + k - 1) % n + 1]
			if not taken(list, q.at, gap) and Npcs.spotClear(q.at, 12) then
				return q
			end
		end
		return nil
	end

	local ALONE = {
		{ "guard", 3, 30, 60 }, { "stretch", 3, 12, 22 }, { "eat", 2, 20, 35, "queue" }, { "read", 2, 25, 45, "queue" }, { "drink", 1.5, 10, 16 }, { "look", 1.5, 10, 18 }, { "warm", 1, 14, 26 },
	}
	local function free(c: any, now: number, at: Vector3): boolean
		local root = c.model.PrimaryPart
		return root ~= nil and c.state == "walk" and not c.plan and not c.aside and not c.called and (c.rest or 0) < now and flat(root.CFrame.Position, at) < GuildYard.FAR
	end
	local function busy(id: string, at: Vector3, list: { any }, now: number, hour: number)
		local can = {}
		for _, c in list do
			if free(c, now, at) then
				table.insert(can, c)
			end
		end
		if #can == 0 then
			return
		end
		local g = ground(id, at)
		local a, b = can[1], can[2]
		if not b then
			-- (alone: it goes up to the one who only keeps the door, or stands there with a cup)
			for _, c in list do
				local p, root = c.plan, c.model.PrimaryPart
				if c ~= a and p and p.kind == "yard" and p.phase == "do" and not c.called and root and now - (p.till - p.for_) > 6 and flat(root.CFrame.Position, at) < 40 then
					b = c
					break
				end
			end
		end
		if a and b and chance(0.62) then
			local q = pick(g.two, list, 6)
			if q then
				if b.plan then
					X.drop(b)
				end
				-- (by day they spar more than they talk)
				local spar = chance(if hour >= 6 and hour < 20 then 0.7 else 0.25)
				local secs = if spar then rng:NextNumber(24, 40) else rng:NextNumber(20, 40)
				local gap = if spar then 1.75 else 1.5
				local doing = if spar then "spar" else "talk"
				X.plan(a, { kind = doing, doing = doing, at = q.at + q.side * gap, face = -q.side, for_ = secs, k = 1, with = b, place = { used = {} }, after = spar and "puff" }, now)
				X.plan(b, { kind = doing, doing = doing, at = q.at - q.side * gap, face = q.side, for_ = secs, k = 2, with = a, place = { used = {} }, after = spar and "puff" }, now)
				yard.count.spar += if spar then 1 else 0
				return
			end
		end
		local q = pick(g.one, list, 3.4)
		if not q then
			a.rest = now + 10
			return
		end
		local sum = 0
		for _, w in ALONE do
			sum += w[2]
		end
		local r, w = rng:NextNumber() * sum, ALONE[1]
		for _, o in ALONE do
			r -= o[2]
			if r <= 0 then
				w = o
				break
			end
		end
		-- (what is held goes over a plain way of standing)
		X.plan(a, { kind = "yard", doing = w[5] or w[1], hands = if w[5] then w[1] else nil, at = q.at, face = q.face, for_ = rng:NextNumber(w[3], w[4]), k = 1, place = { used = {} } }, now)
		yard.count.alone += 1
	end

	-- ── you, at your own guild's door ──
	local function lifeOf(m: any): any
		local session = S.sessions[m.player]
		return session and L.lifeOf(session) or nil
	end
	local function over(life: any): boolean
		-- (an officer, or whoever runs it: they bow)
		local ok, place = pcall(function()
			return People.rankOf(life)
		end)
		return ok and (tonumber(place) or 1) >= 4
	end
	local function meet(m: any, list: { any }, now: number)
		if m.fights then
			return
		end
		local best, bd = nil, GuildYard.NOTICE
		for _, c in list do
			local root = c.model.PrimaryPart
			local d = root and c.state == "walk" and flat(root.CFrame.Position, m.at) or math.huge
			if d < bd and not (c.plan and c.plan.kind == "spar" and d > 12) then
				best, bd = c, d
			end
		end
		if not best then
			return
		end
		if now > (m.yardAt or 0) then
			m.yardAt = now + rng:NextNumber(26, 45)
			yard.count.met += 1
			X.lookAt(best, m.player.UserId, now + 4)
			local life = lifeOf(m)
			X.once(best, if life and over(life) and chance(0.6) then "bow" elseif chance(0.5) then "wave" else "nod")
			if now > m.line - 12 then
				local g = m.gate
				local words = if g and g.out and now - g.out < 200 then (if g.won then Lines.yard.won else Lines.yard.lost) else Lines.yard.mine
				X.say(m, best, words, "yard", now)
			end
		end
	end
	-- (you came back from a Gate, and they heard)
	local function cheer(m: any, list: { any }, now: number)
		local g = m.gate
		if not g or not g.won or not g.out or g.yard or now - g.out > 60 then
			return
		end
		local any = false
		for _, c in list do
			local root = c.model.PrimaryPart
			if root and c.state == "walk" and flat(root.CFrame.Position, m.at) < 60 then
				any = true
				yard.count.cheers += 1
				X.lookAt(c, m.player.UserId, now + 5)
				if c.plan and c.plan.phase == "do" and c.plan.kind ~= "gaze" then
					X.once(c, "wave")
				else
					X.gaze(c, m.at, rng:NextNumber(3, 5), if chance(0.6) then "cheer" else "clap", nil, rng:NextNumber(0, 0.8))
				end
			end
		end
		g.yard = any or nil
	end

	function yard.step(now: number)
		if now < (yard.nextT or 0) then
			return
		end
		yard.nextT = now + 0.9
		local street = L.gates and L.gates.street
		local spots = S.guildDoors and S.guildDoors.spots
		if not street or not spots then
			return
		end
		local City = require(script.Parent:WaitForChild("CityLife")) :: any
		local hour, rain = tonumber(City.clock) or 12, City.weather == "rain"
		for id, list in street.here do
			local at = spots[id]
			if at and #list > 0 then
				if not rain then
					busy(id, at, list, now, hour)
				end
				for _, m in X.here do
					local life = if flat(m.at, at) < 130 then lifeOf(m) else nil
					if life and life.gd and life.gd.guild == id then
						cheer(m, list, now)
						meet(m, list, now)
					end
				end
			end
		end
	end

	-- ══ THE ONE WHO COMES UP TO YOU ══ one more source for the life's street (Games/BitLeveling/LifeStreet)
	local street = L.sim and L.sim.pack and L.sim.pack.lifeStreet
	if street and street.sources and People then
		local function book(life: any): any
			life.street = if type(life.street) == "table" then life.street else { said = {} }
			life.street.said = life.street.said or {}
			life.street.mates = life.street.mates or {}
			return life.street
		end
		-- who of the guild's own people this is (a relation keeps the name they are known by)
		local function memberOf(rel: any): any
			local def = rel.guild and People.byId[rel.guild]
			local name = tostring(rel.first or "") .. (if rel.last and rel.last ~= "" then " " .. rel.last else "")
			for _, m in def and People.members(def) or {} do
				if m.name == name or m.name == rel.first or (rel.roster and m.roster == rel.roster) then
					return m
				end
			end
			return nil
		end
		local function words(life: any, rel: any, m: any): (string?, string?)
			local st = book(life)
			for _, q in { { "m:" .. m.line, Lines.mates[m.line] }, { "c:" .. tostring(m.class), Lines.mates[m.class] }, { "p:" .. tostring(m.part), Lines.mates[m.part] } } do
				local at = st.said[q[1]]
				if q[2] and (not at or life.age - at >= 12) then
					return q[1], (string.gsub(q[2], "{who}", tostring(rel.first)))
				end
			end
			return nil, nil
		end
		local function close(life: any): (any, any)
			local own = life.gd and life.gd.guild
			local best, bm, since = nil, nil, 0
			for _, rel in if own then life.relations or {} else {} do
				if rel.guild == own and rel.alive and rel.userId == nil and (rel.bond or 0) >= GuildYard.CLOSE then
					local was = book(life).mates[tostring(rel.id)]
					local n = if was then life.age - was else 99
					if n > since then
						local m = memberOf(rel)
						if m and words(life, rel, m) then
							best, bm, since = rel, m, n
						end
					end
				end
			end
			return best, bm
		end
		table.insert(street.sources, 1, function(_sim: any, life: any): any?
			if type(life.relations) ~= "table" or not life.gd or not life.gd.guild then
				return nil
			end
			local rel, m = close(life)
			return rel and { key = "mate:" .. tostring(rel.id), name = rel.first, kind = "hunter", seed = m.person, open = GuildYard.HELLO, a = "Talk", rel = rel.id, member = m.key }
		end)
		street.answers.mate = function(_sim: any, life: any, id: string): string?
			local st = book(life)
			if st.mates[id] == life.age then
				return nil
			end
			for _, rel in life.relations do
				if tostring(rel.id) == id and rel.alive then
					local m = memberOf(rel)
					local key, text = nil, nil
					if m then
						key, text = words(life, rel, m)
					end
					if not key then
						return nil
					end
					st.mates[id], st.said[key] = life.age, life.age
					rel.talked = rel.talked or {}
					rel.talked.street = life.age
					rel.bond = math.min(100, (rel.bond or 50) + 3)
					return text
				end
			end
			return nil
		end
	end
	return yard
end

return GuildYard
