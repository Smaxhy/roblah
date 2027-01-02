--[[
	A QUIET DAY ON AN ISLAND (BitLeveling, server; beside IslandArcs). An arc comes once in many hours and takes
	S-ranks. In between, an island with an entry in Games/BitLeveling/IslandArcs.DAY is open to every Hunter: the
	day boat takes them from any travel desk, the taxi, a friend's JOIN or the ferry harbour, and out there is

	  the ring road race   once round the mountain on your mount (or on foot): rings across the road, a clock, a medal
	  the sky race         the same in the air, for those who fly (Mages)
	  the stamp book       the island's named places: go there, and it's yours. All of them: the book is full, once a life
	  the people           who live there, each with a word for you

	Nothing attacks anybody there, but for an island that says `wild` (Kettlehorn: IslandWild). The island goes up when the first Hunter asks for the boat (a few seconds), and is taken
	down when nobody has been there for a while, or when the next arc closes the sea (IslandArcs, phase "build").

		D = IslandDay.install(L, tools, R, help)      help: { raise, lower, place, safeFor, half }
			D.open(id) -> bool        do the day boats sail there now
			D.line(id, player?) -> string      what a list says of it (whoever has never been there: what waits for them)
			D.board(player, id) -> res        D.close(why)        D.step(t, at)        D.tick(now)  (races: every frame)
			D.view(player) -> card?   for the events' HUD (Events E.extra, client/LiveEvents)
			D.visits[id]              the islands as they stand now: { arc, built, root, entry, camp, places, ashore, ... }
			D.visit                   the one that went up last. D.of(player) -> the one they're on
			D.join(player, course) -> res     the race boards
	What a screen shows of a race (the rings, the clock's tenths, 3-2-1): client/IslandDayView, by { fx = "isle", day = ... }
]]
local Day = {}

local V = Vector3.new
local ORDER = { "gold", "silver", "bronze" }
Day.COUNT = 6 -- seconds from the first press to GO: who presses meanwhile starts too
Day.LOST = 75 -- seconds without a ring: the race is over
Day.FAR = 620 -- studs from the next ring: over too

-- the rings of a course, evenly along its line: { { at, dir, y? } }, and how long it is
-- floor(x, z) -> height of the ground there, from the island's middle
function Day.rings(course: any, floor: (number, number) -> number): ({ any }, number)
	local pts = {}
	for _, w in course.way do
		table.insert(pts, if #w == 3 then V(w[1], w[2], w[3]) else V(w[1], 0, w[2]))
	end
	local long = 0
	for n = 2, #pts do
		long += (pts[n] - pts[n - 1]).Magnitude
	end
	local n = math.max(3, math.floor(long / course.gap + 0.5))
	local step = long / n
	local rings, gone, next = {}, 0, step
	for k = 2, #pts do
		local a, b = pts[k - 1], pts[k]
		local d = (b - a).Magnitude
		while next <= gone + d + 1e-3 and #rings < n do
			local p = a:Lerp(b, (next - gone) / d)
			local dir = V(b.X - a.X, 0, b.Z - a.Z).Unit
			table.insert(rings, { at = if course.fly then p else V(p.X, floor(p.X, p.Z) + course.r * 0.62, p.Z), dir = dir })
			next += step
		end
		gone += d
	end
	-- (each faces the way between its neighbours, so a bend is taken in one line)
	for i, r in rings do
		local a = if i > 1 then rings[i - 1].at else r.at - r.dir
		local b = if rings[i + 1] then rings[i + 1].at else r.at + r.dir
		local d = V(b.X - a.X, if course.fly then b.Y - a.Y else 0, b.Z - a.Z)
		r.dir = if d.Magnitude > 1e-3 then d.Unit else r.dir
	end
	return rings, long
end
-- did somebody go through it between two looks (either way round: a ring is a ring)
function Day.through(ring: any, r: number, p0: Vector3, p1: Vector3): boolean
	local s0, s1 = (p0 - ring.at):Dot(ring.dir), (p1 - ring.at):Dot(ring.dir)
	if (p1 - ring.at).Magnitude < r * 0.7 then
		return true
	elseif s0 * s1 > 0 or s0 == s1 then
		return false
	end
	return (p0:Lerp(p1, s0 / (s0 - s1)) - ring.at).Magnitude <= r + 2.5
end
function Day.clock(t: number): string
	return string.format("%d:%04.1f", t // 60, math.floor(t % 60 * 10) / 10)
end

function Day.install(L: any, tools: any, R: any, help: any): any
	local Kit, E = tools.Kit, tools.E
	local S, Npcs = L.S, L.Npcs
	local Data = R.data
	local CFG = Data.DAY
	local Work = Kit.data()
	local D: any = { visit = nil, visits = {}, racers = {}, heats = {}, best = {}, cfg = CFG, left = math.huge }

	local function tell(p: any, d: any)
		d.fx = "isle"
		tools.tell(p, d)
	end
	local function toast(p: any, text: string)
		pcall(S.pushTo, p, { toast = text })
	end
	local function sessionOf(p: any): (any, any, any)
		local session = S.sessions[p]
		local life = session and L.lifeOf(session)
		local data = session and session.profile and session.profile.Data
		return session, life, data
	end
	local function rankOf(p: any): number
		return math.clamp(math.max(1, E.rankOfPlayer(p)), 1, 6)
	end

	-- ── the boats ──
	function D.open(id: any): boolean
		return type(CFG[id]) == "table" and CFG[id].races ~= nil and not R.run and D.left > CFG.least
	end
	function D.line(id: string, player: any?): string
		local first = CFG[id].first
		local _, life = sessionOf(player or false)
		local new = first ~= nil and life ~= nil and life.flags ~= nil and life.flags["first_" .. id] == nil
		return (if new then first.call else CFG[id].word) .. (if D.left < 7200 then " The sea closes in " .. Data.leftWords(D.left) .. "." else "")
	end
	local function ashore(v: any): { any }
		return R.players(v.arc)
	end
	function D.of(player: any, on: string?): any
		local root = on == nil and Kit.rootOf(player)
		local id = on or root and R.on(root.Position)
		if id then
			return D.visits[id]
		end
		for _, v in D.visits do
			if v.ashore[player] then
				return v
			end
		end
		return nil
	end
	-- THE FIRST TIME (an island with `film`): the great film, client/Films, and they stand on the rock it ends on
	function D.born(player: any, id: string): boolean
		local _, _, data = sessionOf(player)
		local b = data and data.islandDay
		return type(b) == "table" and b[id .. "_born"] ~= nil
	end
	function D.bear(player: any, id: string)
		local _, _, data = sessionOf(player)
		if data then
			data.islandDay = type(data.islandDay) == "table" and data.islandDay or {}
			data.islandDay[id .. "_born"] = 1
		end
	end
	-- (its screen is through with it: client/Cinematics)
	function D.seen(player: any, film: string): boolean
		for id, v in D.visits do
			local F = v.day and v.day.film
			local acts = v.ashore[player] and v.wild and v.wild.ops and v.wild.ops.acts
			if acts and string.sub(film, 1, 7) == "kettle:" then
				acts.seen(player, film)
				return true
			elseif F and F.id == film and v.ashore[player] then
				D.bear(player, id)
				local w = L.walking[player]
				if w then
					w.invulnUntil = os.clock() + 5
				end
				return true
			end
		end
		return false
	end
	function D.film(player: any, v: any): boolean
		local F = v.day.film
		local rock = help.rock(v.arc)
		if not F or not rock then
			return false
		end
		local at = v.origin + rock.Position
		if not help.place(player, at, at + rock.LookVector * 40) then
			return false
		end
		help.safeFor(player, 24)
		E.cine({ player }, {
			kind = "islandFilm", film = F.id, story = v.arc, island = v.def.route, long = true, great = true, alone = true, kicker = F.kicker, title = F.title, sub = F.sub, rank = 6, hold = 16,
			origin = { v.origin.X, v.origin.Y, v.origin.Z },
		})
		return true
	end
	local function go(player: any, v: any): boolean
		pcall(function()
			for _, m in v.always do
				m:AddPersistentPlayer(player)
			end
		end)
		if L.leaveHome then
			pcall(L.leaveHome, player)
		end
		if v.day.film and not D.born(player, v.arc) and D.film(player, v) then
			v.ashore[player] = true
			v.seen = R.now()
			return true
		end
		if not help.place(player, v.entry + V((player.UserId % 5 - 2) * 3, 0, (player.UserId % 3) * 3), v.camp) then
			return false
		end
		help.safeFor(player, 5)
		v.ashore[player] = true
		v.seen = R.now()
		return true
	end
	function D.board(player: any, id: string): any
		if not L.walking[player] then
			return { ok = false, error = "Walk out into the city first, then take the boat." }
		elseif not D.open(id) then
			return { ok = false, error = "The day boats aren't sailing. " .. R.whenLine(id), closed = true }
		end
		local root = Kit.rootOf(player)
		if root and R.on(root.Position) == id then
			return { ok = false, error = "You're already on " .. Data.ARC[id].name .. "." }
		end
		local busy = L.busy and L.busy(player)
		if busy then
			return { ok = false, error = busy }
		end
		local v = D.visits[id]
		if not v then
			v = {
				arc = id, def = Data.ARC[id], day = CFG[id], quiet = true, t0 = R.now(), origin = help.site[id], ashore = {}, asked = {}, always = {}, folk = {}, seen = R.now(),
			}
			D.visit, D.visits[id] = v, v
			help.raise(v)
		end
		if not v.dressed then
			v.asked[player] = os.clock()
			return { ok = true, wait = true, toast = "They're making the day boat ready. It takes you in a few seconds." }
		end
		if not go(player, v) then
			return { ok = false, error = "The boat couldn't take you. Try again." }
		end
		return { ok = true, moved = true, city = v.def.name, toast = D.hello(player, v) }
	end
	function D.hello(player: any, v: any): string?
		if v.first and not v.first.done(player) then
			return nil -- (somebody there speaks to them right away: IslandFirst)
		end
		if v.day.hello then
			return string.format(v.day.hello, D.stamps(player, v), v.of)
		end
		return string.format("%s, on a quiet day. Stamps: %d of %d. The race boards are up the lane.", v.def.name, D.stamps(player, v), v.of)
	end

	-- ── what stands there on a quiet day ──
	local function board(v: any, spot: any, name: string, text: string, verb: string, object: string, use: (any) -> ())
		local at = v.at(spot[1], spot[2], 0)
		local face = CFrame.lookAt(at, V(v.entry.X, at.Y, v.entry.Z))
		for s = -1, 1, 2 do
			local post = Instance.new("Part")
			post.Name, post.Anchored, post.CanCollide = "SignPost", true, true
			post.Size, post.Color, post.Material = V(0.6, 7.6, 0.6), Color3.fromRGB(104, 80, 58), Enum.Material.Wood
			post.CFrame = face * CFrame.new(s * 3.5, 3.2, 0.3)
			post.Parent = v.root
		end
		return Kit.board(v.root, {
			name = name, at = face * CFrame.new(0, 4.8, 0), size = V(7.4, 4.2, 0.4), fixed = true, text = text, color = Color3.fromRGB(150, 206, 255),
			action = verb, object = object, hold = 0.3, onUse = use,
		})
	end
	local function words(v: any, key: string): string
		local c = v.day.races[key]
		local list = D.best[key]
		return c.sign .. (if list and list[1] then string.format("\nToday's best: %s, %s", list[1].name, Day.clock(list[1].t)) else "\nNo time yet today")
	end
	local function dress(v: any)
		v.stampNames, v.of = {}, 0
		for name in v.places do
			if v.day.stamps[name] then
				table.insert(v.stampNames, name)
				v.of += 1
			end
		end
		table.sort(v.stampNames)
		v.course, v.boards = {}, {}
		for key, c in v.day.races do
			local rings, long = Day.rings(c, v.land.floor)
			local list = {}
			for _, r in rings do
				table.insert(list, { at = v.origin + r.at, dir = r.dir })
			end
			v.course[key] = { id = key, def = c, rings = list, long = long, par = { long / c.par[1], long / c.par[2], long / c.par[3] } }
			v.boards[key] = board(v, c.at, "RaceBoard_" .. key, words(v, key), c.verb, c.name, function(player)
				local res = D.join(player, key)
				if res.toast or res.error then
					toast(player, res.toast or res.error)
				end
			end)
		end
		-- the boat home
		local s = help.spots(v.arc).boat
		Kit.board(v.root, {
			name = "DayBoat", at = v.origin + V(s[1], 8.6, s[2]), size = V(5, 3, 0.4), fixed = true, legs = 6, text = "DAY BOAT\nback to the city", color = Color3.fromRGB(150, 206, 255),
			action = "Sail back", object = "Day boat", hold = 0.6,
			onUse = function(player)
				R.home(player, "The day boat brings you back to the city.")
			end,
		})
		if v.day.wild then
			local ok, w = pcall(function()
				return (require(script.Parent:WaitForChild("IslandWild")) :: any).new(L, tools, R, D, help, v)
			end)
			if ok then
				v.wild = w
			else
				warn("[IslandDay] what lives there: " .. tostring(w))
			end
		end
		if v.day.first then
			v.first = (require(script.Parent:WaitForChild("IslandFirst")) :: any).new(L, tools, R, D, help, v)
		end
		local Talk = require(script.Parent:WaitForChild("NpcTalk")) :: any
		-- (somebody of the island's own story, by their name there: as they look in it)
		local cast = {}
		pcall(function()
			local life = (_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"))
			cast = ((require(life:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("IslandStory")) :: any).ARC[v.arc] or {}).cast or {}
		end)
		for k, f in v.day.folk do
			local at = v.at(f[2][1], f[2][2], 3)
			local own = f[4] and cast[f[4]]
			local look = nil
			if own then
				pcall(function()
					look = (require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Looks")) :: any).forPerson("isle:" .. v.arc .. ":" .. f[4], own.look, { civilian = true, overrides = own.look })
				end)
			end
			local ok, r = pcall(Npcs.responder, "civilian", at, v.at(f[2][1], f[2][2] + (if k == 1 then 30 else 12), 3), look)
			if ok and r and own and own.small then
				pcall(function()
					r.model:ScaleTo(own.small)
				end)
			end
			if ok and r then
				table.insert(v.folk, r)
				pcall(function()
					r.model.Name, r.hum.DisplayName = f[1], f[1]
					local pp = Instance.new("ProximityPrompt")
					pp.Name, pp.ActionText, pp.ObjectText = "DayTalk", "Talk", f[1]
					pp.HoldDuration, pp.MaxActivationDistance, pp.RequiresLineOfSight = 0.15, 9, false
					pp.Parent = r.model.PrimaryPart
					pp.Triggered:Connect(function(player)
						Talk.bubble(r.model, D.talk(player, v, f), 5)
					end)
				end)
			end
		end
	end
	-- what one of them says to this Hunter (IslandFirst: an answer to what they were sent for)
	function D.talk(player: any, v: any, f: any): string
		return v.first and v.first.talk(player, f[1]) or f[3]
	end
	-- (id: that one; none: every one that is up)
	function D.close(why: string?, id: string?)
		if not id then
			for k in table.clone(D.visits) do
				D.close(why, k)
			end
			return
		end
		local v = D.visits[id]
		if not v then
			return
		end
		for p, q in table.clone(D.racers) do
			if q.v == v then
				D.out(p, nil)
			end
		end
		if next(D.racers) == nil then
			D.heats = {}
		end
		for _, p in ashore(v) do
			R.home(p, why or "The day boat brings you back to the city.")
		end
		D.visits[id] = nil
		if D.visit == v then
			local _, other = next(D.visits)
			D.visit = other
		end
		v.gone = true
		if v.wild then
			pcall(v.wild.close)
		end
		for _, r in v.folk do
			pcall(Npcs.removeResponder, r)
		end
		help.quiet(v.arc)
		if v.root and (v.built or v.failed) then
			help.lower(v.root)
		end
	end

	-- ── the stamp book ──
	local function flagOf(v: any, name: string): string
		return "stamp_" .. v.arc .. "_" .. string.lower((string.gsub(name, "%W", "")))
	end
	function D.stamps(player: any, at: any?): number
		local _, life = sessionOf(player)
		local v, n = at or D.of(player) or D.visit, 0
		for _, name in if v and life and life.flags then v.stampNames or {} else {} do
			n += if life.flags[flagOf(v, name)] then 1 else 0
		end
		return n
	end
	function D.stamp(player: any, name: string): boolean
		local v = D.of(player) or D.visit
		local session, life = sessionOf(player)
		if not life or not life.flags or life.flags[flagOf(v, name)] then
			return false
		end
		life.flags[flagOf(v, name)] = true
		local own, n = rankOf(player), D.stamps(player, v)
		local xp = Data.REWARD[v.arc].xp[own]
		E.give(player, session, {
			xp = math.floor(xp * v.day.stampXp + 0.5), money = 0, shards = 0, why = "event", stats = {},
			notice = { key = "isleday:stamp", level = "small", title = string.format("STAMP %d OF %d: %s", n, v.of, string.upper(name)), text = v.day.stamps[name], tone = "good" },
		})
		tell(player, { day = { stamp = n } })
		if v.first then
			v.first.did(player, "stamp", name)
		end
		if n >= v.of then
			local full = v.day.full
			local money = math.max(1, math.floor(Work.MISSION_PAY[own] * full.money + 0.5))
			E.give(player, session, { xp = math.floor(xp * full.xp + 0.5), money = 0, shards = 0, why = "event", stats = {} })
			Kit.grant(L, player, {
				money = money, loot = { rank = own, chance = 1, minStars = full.stars },
				log = string.format("You filled the stamp book of %s: all %d places. %s", v.def.name, v.of, v.day.kept or "The village kept a weapon for whoever would do that."),
			}, nil, nil, { title = "THE STAMP BOOK IS FULL", what = "hoard", rank = own })
		end
		return true
	end

	-- ── the races ──
	function D.join(player: any, key: string): any
		local v = D.of(player)
		local c = v and v.dressed and v.course[key]
		local root = Kit.rootOf(player)
		if not c or not root or R.on(root.Position) ~= v.arc then
			return { ok = false, error = "The race is closed." }
		end
		if c.def.fly and player.Character:GetAttribute("CanFly") ~= true then
			return { ok = false, error = "You'd need wings: only Mages fly. The ring road's board is across the lane." }
		end
		if D.racers[player] then
			D.out(player, nil)
		end
		local now = os.clock()
		local heat = D.heats[key]
		if not heat or heat.at <= now then
			heat = { at = now + Day.COUNT, n = 0, done = 0 }
			D.heats[key] = heat
		end
		heat.n += 1
		D.racers[player] = { v = v, key = key, c = c, heat = heat, k = 1, t = 0, last = root.Position, seen = heat.at }
		local flat = {}
		for _, r in c.rings do
			table.insert(flat, { r.at.X, r.at.Y, r.at.Z, r.dir.X, r.dir.Y, r.dir.Z })
		end
		tell(player, { day = { race = key, name = c.def.name, rings = flat, r = c.def.r, count = heat.at - now, par = c.par } })
		D.wake()
		local how = if key == "road" and not player.Character:GetAttribute("Mounted") then " Call your mount (V)." else ""
		return { ok = true, toast = c.def.name .. ": get ready." .. how }
	end
	-- out of the race: with a line, or quietly
	function D.out(player: any, line: string?)
		local q = D.racers[player]
		D.racers[player] = nil
		if q then
			tell(player, { day = { over = true } })
			if line then
				toast(player, line)
			end
		end
	end
	-- what a medal pays today that a lesser one hasn't already
	local function pay(player: any, q: any, medal: string): (number, number)
		local v = q.v
		local _, _, data = sessionOf(player)
		local own = rankOf(player)
		local worth, had = v.day.pay[medal], 0
		if data then
			data.islandDay = type(data.islandDay) == "table" and data.islandDay or {}
			local key, today = v.arc .. "_race_" .. q.key, math.floor(R.now() / 86400)
			local was = data.islandDay[key]
			had = if type(was) == "table" and was.day == today then tonumber(was.worth) or 0 else 0
			data.islandDay[key] = { day = today, worth = math.max(had, worth) }
		end
		local more = math.max(0, worth - had)
		return math.floor(Work.MISSION_PAY[own] * more + 0.5), math.floor(Data.REWARD[v.arc].xp[own] * v.day.xp * more / v.day.pay.gold + 0.5)
	end
	function D.finish(player: any, q: any, t: number)
		D.racers[player] = nil
		local medal = "done"
		for i, m in ORDER do
			if t <= q.c.par[i] then
				medal = m
				break
			end
		end
		q.heat.done += 1
		local place, of = q.heat.done, q.heat.n
		local session, life = sessionOf(player)
		-- (their own best, on this life)
		local flag = "race_" .. q.v.arc .. "_" .. q.key
		local mine = life and life.flags and tonumber(life.flags[flag])
		local better = mine == nil or t < mine
		if life and life.flags and better then
			life.flags[flag] = math.floor(t * 10) / 10
		end
		-- (the board: today's five best on this server, one line a Hunter)
		local list = D.best[q.key] or {}
		D.best[q.key] = list
		local was = nil
		for n, one in list do
			was = if one.id == player.UserId then n else was
		end
		if not was or t < list[was].t then
			if was then
				table.remove(list, was)
			end
			table.insert(list, { id = player.UserId, name = player.DisplayName or player.Name, t = t })
			table.sort(list, function(a, b)
				return a.t < b.t
			end)
			list[6] = nil
			Kit.boardText(q.v.boards[q.key], words(q.v, q.key))
		end
		local money, xp = pay(player, q, medal)
		local bits = { Day.clock(t) }
		if of > 1 then
			table.insert(bits, string.format("#%d of %d", place, of))
		end
		if better and mine then
			table.insert(bits, string.format("%.1f s faster than ever", mine - t))
		end
		if money > 0 then
			table.insert(bits, Kit.cash(S, money))
		end
		local title = string.upper(q.c.def.name) .. ": " .. (if medal == "done" then "FINISHED" else string.upper(medal))
		tell(player, { day = { done = t, medal = medal } })
		if session then
			E.give(player, session, {
				xp = xp, money = money, shards = 0, why = "event", stats = {},
				log = if money > 0 then string.format("%s on %s: %s in %s.", q.c.def.name, q.v.def.name, if medal == "done" then "finished" else medal, Day.clock(t)) else nil,
				notice = { key = "isleday:race", level = "important", title = title, text = table.concat(bits, "  ·  "), tone = "good" },
			})
		end
	end
	function D.tick(now: number)
		for player, q in table.clone(D.racers) do
			local root = player.Parent and Kit.rootOf(player)
			if not root or q.v.gone or R.on(root.Position) ~= q.v.arc then
				D.out(player, nil)
				continue
			end
			local p = root.Position
			if now >= q.heat.at then
				q.t = now - q.heat.at
				-- (more than one in a frame: two rings can lie close where the course bends)
				local ring = q.c.rings[q.k]
				if Day.through(ring, q.c.def.r, q.last, p) then
					q.k += 1
					q.seen = now
					if q.k > #q.c.rings then
						D.finish(player, q, q.t)
						continue
					end
					tell(player, { day = { ring = q.k, t = q.t } })
				elseif now - q.seen > Day.LOST or (p - ring.at).Magnitude > Day.FAR then
					D.out(player, "You left the course. The board starts you again whenever you like.")
					continue
				end
			end
			q.last = p
		end
	end
	-- (the rings are looked at every frame, and only while somebody races)
	function D.wake()
		if D.conn then
			return
		end
		pcall(function()
			D.conn = game:GetService("RunService").Heartbeat:Connect(function()
				if next(D.racers) == nil then
					D.conn:Disconnect()
					D.conn = nil
					return
				end
				D.tick(os.clock())
			end)
		end)
	end

	-- ── the clock (once a second, from IslandArcs) ──
	function D.step(t: number, at: any)
		D.left = if not R.auto then math.huge elseif at.phase == "quiet" then at.left else 0
		for _, v in table.clone(D.visits) do
			D.stepOne(v, t)
		end
	end
	function D.stepOne(v: any, t: number)
		if v.failed or R.run or D.left <= 0 then
			D.close(if v.failed then nil else "The coastguard has closed the sea. The day boat brings you back.", v.arc)
			return
		end
		if not v.built then
			return
		end
		if not v.dressed then
			v.dressed = true
			dress(v)
			v.seen = t
		end
		for player, since in v.asked do
			v.asked[player] = nil
			if os.clock() - since < 90 and player.Parent and L.walking[player] and not (L.busy and L.busy(player)) and go(player, v) then
				local hello = D.hello(player, v)
				if hello then
					toast(player, hello)
				end
			end
		end
		if D.left < 90 and not v.warned then
			v.warned = true
			for _, p in ashore(v) do
				toast(p, "The coastguard closes the sea in a minute. The day boat is leaving.")
			end
		end
		local here = ashore(v)
		if #here > 0 then
			v.seen = t
		elseif t - v.seen > CFG.alone then
			D.close(nil, v.arc)
			return
		end
		for _, p in here do
			local root = Kit.rootOf(p)
			local pos = root and root.Position
			-- (a screen that never said it was through with the film: it is over by now)
			if v.day.film and not D.born(p, v.arc) then
				v.film = v.film or {}
				v.film[p] = v.film[p] or t
				if t - v.film[p] > 45 then
					D.bear(p, v.arc)
				end
			end
			if pos and pos.Y < v.origin.Y - 40 then
				help.place(p, v.entry, v.camp)
				continue
			end
			if v.first and pos then
				v.first.step(p, t)
			end
			for _, name in if pos and not v.day.film or pos and D.born(p, v.arc) then v.stampNames else {} do
				local d = pos - v.places[name]
				if math.abs(d.X) < 46 and math.abs(d.Z) < 46 and math.abs(d.Y) < 40 then
					D.stamp(p, name)
				end
			end
		end
	end
	-- the card on the right of the screen
	function D.view(player: any): any?
		local v = next(D.visits) ~= nil and D.of(player) or nil
		local root = v and v.dressed and Kit.rootOf(player)
		if not root or R.on(root.Position) ~= v.arc then
			return nil
		end
		local q = D.racers[player]
		local out: any = { id = 99001, kind = "isleday", title = v.def.name, sub = "A quiet day", at = Kit.v3t(v.camp), mine = {} }
		if q then
			out.sub = q.c.def.name
			out.left = math.floor(q.t)
			local place = 1
			for _, o in D.racers do
				place += if o ~= q and o.heat == q.heat and o.k > q.k then 1 else 0
			end
			out.mine = { place = place + q.heat.done, of = q.heat.n }
			out.objective = if os.clock() < q.heat.at then "Get ready at the start." else string.format("Ring %d of %d. Gold: %s.", q.k, #q.c.rings, Day.clock(q.c.par[1]))
			local ring = q.c.rings[q.k]
			out.marks, out.markNames = { Kit.v3t(ring.at) }, { "RING " .. q.k }
			return out
		end
		local n = D.stamps(player, v)
		out.progress = { have = n, need = v.of, label = "Stamps" }
		local _, life = sessionOf(player)
		local best, far = nil, math.huge
		for _, name in if life and life.flags then v.stampNames else {} do
			local d = Kit.flat(root.Position, v.places[name])
			if not life.flags[flagOf(v, name)] and d < far then
				best, far = name, d
			end
		end
		if best then
			out.objective = "Nearest place for your stamp book: " .. best .. "."
			out.marks, out.markNames = { Kit.v3t(v.places[best]) }, { best }
		else
			out.objective = v.day.filled or "Your stamp book is full. The race boards are by the harbor."
			out.marks, out.markNames = { Kit.v3t(v.camp) }, { if v.day.wild then "The beach" else "Village" }
		end
		if v.wild then
			v.wild.view(player, out)
		end
		if v.first and not out.boss and not out.near then
			v.first.view(player, root.Position, out)
		end
		return out
	end
	function E.extra(player: any): any?
		return D.view(player)
	end
	pcall(function()
		game:GetService("Players").PlayerRemoving:Connect(function(p)
			D.racers[p] = nil
			for _, v in D.visits do
				if v.first then
					v.first.left(p)
				end
			end
		end)
	end)
	return D
end

return Day
