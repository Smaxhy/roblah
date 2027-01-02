--[[
	TRAVEL BETWEEN CITIES AND COUNTRIES, AND FINDING YOUR FRIENDS (BitLeveling, server).

	The taxi (Travel.luau) and the City Line's stops move you round what this server has built.
	This is the layer over them: one list of every city a life can go to (the pack's birth cities,
	by country, and whatever city areas the map has), how each is reached, and where your
	friends are.

	HOW A CITY IS REACHED (T.modeOf):
	  "here"    you're in it
	  "local"   this server has built it (Map.routes / Map.stops): you're moved to its station
	  "place"   it's its own Roblox place (Config.travel.places[cityId] = place id): you're
	            teleported there with TeleportService (pcall; refused teleports are told, and the
	            fare comes back)
	  "closed"  not built yet: listed, greyed, "not open yet"
	  special   the arc islands (Saltwind, Jeju): only by the relief boats, only while their arc takes
	            crews (server/HunterLive/IslandArcs); closed, the list says why and when next
	A fare is paid from the life's money (HunterWork.fare; a sponsor can waive it). Not in a
	Gate, a duel or a fight, and not again for a few seconds.

	FRIENDS (T.friends, T.join). The client sends the ids of its online friends; the crew is
	added. Each is looked up: in this server (which city area they're in, in a Gate or not), or
	on another server (a "where I am" note every server writes to MemoryStore for its players,
	pcall-wrapped: no MemoryStore, no notes, the list just says "another server"). JOIN moves
	you beside a friend in this server, or teleports you to their server
	(TeleportService:TeleportAsync with their server's id; GetPlayerPlaceInstanceAsync when
	there's no note). Only friends and crewmates can be joined.

	Travel desks stand at every City Line stop: the prompt opens the menu ({ worldTravel = view }).

		T.list(player) -> view      { where, cities = { { id, name, country, countryName, mode, fare, line } }, wait }
		T.go(player, id) -> res
		T.where(player) -> city name, area id
		T.friends(player, ids) -> { { userId, name, here, city, inGate, canJoin, note } }
		T.join(player, userId) -> res
	Handlers: hwWorldTravel { list = true } | { to = id }, hwFriends { ids }, hwJoinFriend { userId }.
]]

local Players = game:GetService("Players")

local WorldTravel = {}

function WorldTravel.install(L: any): any
	local Kit = require(script.Parent:WaitForChild("WorkKit"))
	local W = Kit.data()
	local S, sim, Map = L.S, L.sim, L.Map
	local cfgT = W.TRAVEL
	local liveCfg = (S.Config and S.Config.hunterLive) or {}
	local travelCfg = (S.Config and S.Config.travel) or {}
	local places: { [string]: number } = travelCfg.places or {}
	local homeCity = liveCfg.cityName or "Seoul"
	local homeCountry = liveCfg.country or "korea"
	local T: any = { cities = {}, byId = {}, sent = {}, presence = {} }

	local function slug(name: string): string
		return string.lower((string.gsub(name, "[^%w]", "")))
	end
	local function routeOf(name: string): any
		for _, c in Map.routes or {} do
			if c.name == name then
				return c
			end
		end
		return nil
	end

	-- ── the cities ──
	do
		local Countries = nil
		pcall(function()
			Countries = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Countries"))
		end)
		for _, c in W.cities(sim.pack.districts, Countries) do
			if not T.byId[c.id] then
				T.byId[c.id] = c
				table.insert(T.cities, c)
			end
		end
		-- (city areas the map has built that no birth city names: far places you can visit)
		for _, r in Map.routes or {} do
			if r.arc or cfgT.special[string.lower(r.id or "")] then
				continue -- (an arc island isn't somewhere you just go)
			end
			local id = slug(r.name)
			if not T.byId[id] then
				local c = { id = id, name = r.name, country = "abroad", countryName = "Abroad", line = r.tagline or "" }
				T.byId[id] = c
				table.insert(T.cities, c)
			end
		end
		if not T.byId[slug(homeCity)] then
			local c = { id = slug(homeCity), name = homeCity, country = homeCountry, countryName = homeCountry, line = "" }
			T.byId[c.id] = c
			table.insert(T.cities, 1, c)
		end
		for id, sp in cfgT.special do
			for i = #T.cities, 1, -1 do
				-- (Jeju is also a birth city: living there is one thing, crossing to it now another)
				if T.cities[i].id == id then
					table.remove(T.cities, i)
				end
			end
			local c = { id = id, name = sp.name, country = sp.country, countryName = "At sea", line = sp.line, special = true }
			T.byId[id] = c
			table.insert(T.cities, c)
		end
	end

	local function lifeOfPlayer(player: any): any
		local session = S.sessions[player]
		return session and L.lifeOf(session) or nil
	end

	-- the city area a position is in
	local function areaAt(pos: Vector3): (string, string)
		local isle = L.arcs and L.arcs.islandAt and L.arcs.islandAt(pos)
		if isle and cfgT.special[isle] then
			return cfgT.special[isle].name, isle
		end
		local r = Map.destination and Map.destination(pos)
		if r then
			return r.name, slug(r.name)
		end
		return homeCity, slug(homeCity)
	end
	function T.where(player: any): (string, string)
		local root = Kit.rootOf(player)
		if not root then
			return homeCity, slug(homeCity)
		end
		return areaAt(root.Position)
	end

	function T.modeOf(city: any, player: any?): string
		if city.special then
			if player then
				local _, here = T.where(player)
				if here == city.id then
					return "here"
				end
			end
			return if L.arcs and L.arcs.islandOpen and L.arcs.islandOpen(city.id) then "local" else "closed"
		end
		if player then
			local _, here = T.where(player)
			if here == city.id then
				return "here"
			end
		end
		if city.id == slug(homeCity) or routeOf(city.name) then
			return "local"
		end
		local pid = tonumber(places[city.id])
		if pid and pid > 0 then
			return "place"
		end
		return "closed"
	end

	function T.fareFor(player: any, city: any): number
		local life = lifeOfPlayer(player)
		local _, hereId = T.where(player)
		local from = (T.byId[hereId] and T.byId[hereId].country) or homeCountry
		local fare = W.fare(from, city.country)
		local work = life and type(life.work) == "table" and life.work
		local sp = work and work.sponsor and W.SPONSOR_BY_ID[work.sponsor]
		if sp and sp.perk == "fare" and city.country == from then
			fare = 0
		elseif sp and sp.perk == "abroad" and city.country ~= from then
			fare = math.floor(fare / 2)
		end
		return fare
	end

	local last: { [any]: number } = {}
	local function waitOf(player: any): number
		return math.max(0, math.ceil((last[player] or -math.huge) + cfgT.cooldown - os.clock()))
	end

	function T.list(player: any): any
		local whereName, whereId = T.where(player)
		local out = {}
		for _, c in T.cities do
			local mode = T.modeOf(c, player)
			do
				-- (an island outside its arc is on the list, closed, with the reason and the next crossing)
				local line = if c.special and mode == "closed" and L.arcs and L.arcs.islandWhy then L.arcs.islandWhy(c.id) elseif c.special and mode == "local" and L.arcs.islandLine then L.arcs.islandLine(c.id, player) else c.line
				table.insert(out, { id = c.id, name = c.name, country = c.country, countryName = c.countryName, line = line, mode = mode, fare = if mode == "here" then 0 else T.fareFor(player, c), special = c.special or nil })
			end
		end
		return { where = whereName, whereId = whereId, cities = out, wait = waitOf(player), home = homeCity }
	end

	-- where a city's area puts you on this server
	local function spotOf(city: any): Vector3?
		if city.special then
			return nil -- (only ever by the relief boats: T.go hands them over)
		end
		local stop = Map.stops and Map.stops[city.name]
		if stop and typeof(stop.pos) == "Vector3" then
			return stop.pos
		end
		if city.id == slug(homeCity) then
			local a = Map.stops and Map.stops.Association
			return (a and a.pos) or (Map.marks and Map.marks.plaza) or (Map.spawns and Map.spawns[1]) or nil
		end
		local r = routeOf(city.name)
		return r and r.places and r.places.Station or nil
	end
	T.spotOf = spotOf

	local function moveTo(player: any, at: Vector3)
		local ch = player.Character
		local root = Kit.rootOf(player)
		if not (ch and root) then
			return false
		end
		if L.leaveHome then
			pcall(L.leaveHome, player)
		end
		pcall(function()
			player:RequestStreamAroundAsync(at, 3)
		end)
		ch:PivotTo(CFrame.new(at + Vector3.new(0, 1.5, 0)))
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
		end)
		return true
	end

	local function canLeave(player: any): string?
		if not L.walking[player] then
			return "Walk the city first."
		end
		local why = L.busy and L.busy(player)
		if why then
			return why
		end
		local w = waitOf(player)
		if w > 0 then
			return string.format("The next departure is in %d seconds.", w)
		end
		return nil
	end

	T.home = slug(homeCity)
	-- (for server/FriendServers) are they out in the city, and may they leave it now?
	function T.outside(player: any): boolean
		return L.walking[player] ~= nil
	end
	function T.busy(player: any): string?
		return L.busy and L.busy(player)
	end

	-- a teleport to another place or server: (ok, why). The player's save is let go first and
	-- opened again if it fails (server/FriendServers); back(player, session) runs then
	local function teleport(player: any, placeId: number, jobId: string?, data: any, back: any): (boolean, string?)
		local Friends = S.FriendServers
		if Friends then
			local job = if jobId and jobId ~= "" then jobId else nil
			local own = type(data) == "table" and data.own or nil -- (a friend's own server)
			local dest = if own then { own = own } else { place = placeId, job = job }
			local why = Friends.send({ player }, dest, { caller = player, onBack = back, quiet = true })[player]
			return why == nil, why
		end
		local ok, err = pcall(function()
			local TS = game:GetService("TeleportService")
			local opts = Instance.new("TeleportOptions")
			if jobId and jobId ~= "" then
				opts.ServerInstanceId = jobId
			end
			opts:SetTeleportData(data)
			TS:TeleportAsync(placeId, { player }, opts)
		end)
		if not ok then
			return false, "The departure was called off. Try again in a moment."
		end
		local _ = err
		return true, nil
	end
	T.teleport = function(...)
		return teleport(...)
	end

	function T.go(player: any, id: any): any
		local city = T.byId[tostring(id)]
		if not city then
			return { ok = false, error = "No such destination." }
		end
		local why = canLeave(player)
		if why then
			return { ok = false, error = why }
		end
		local mode = T.modeOf(city, player)
		if mode == "here" then
			return { ok = false, error = "You're already in " .. city.name .. "." }
		elseif mode == "closed" then
			return { ok = false, error = if city.special then ((L.arcs and L.arcs.islandWhy and L.arcs.islandWhy(city.id)) or (city.name .. " can't be reached right now.")) else (city.name .. " isn't open yet. More cities are coming.") }
		end
		local life = lifeOfPlayer(player)
		if not life then
			return { ok = false, error = "Start a life first." }
		end
		if city.special then
			-- (the relief boats: free, and theirs to refuse)
			local res = L.arcs.board(player, city.id)
			if res.ok then
				last[player] = os.clock()
				res.travel = T.list(player)
			end
			return res
		end
		local fare = T.fareFor(player, city)
		if (life.money or 0) < fare then
			return { ok = false, error = string.format("The fare to %s is %s.", city.name, Kit.cash(S, fare)) }
		end
		if mode == "local" then
			local at = spotOf(city)
			if not at or not moveTo(player, at) then
				return { ok = false, error = "No way there right now." }
			end
			life.money -= fare
			last[player] = os.clock()
			-- (the life remembers going abroad: Events/Work_Cards)
			pcall(function()
				local d = sim:districtDef(life)
				if not city.special and city.country ~= ((d and d.country) or homeCountry) then
					life.flags.travel_abroad = true
				end
			end)
			local toast = string.format("Welcome to %s.%s", city.name, if fare > 0 then ("  Fare: " .. Kit.cash(S, fare) .. ".") else "")
			return { ok = true, moved = true, city = city.name, toast = toast, travel = T.list(player) }
		end
		-- its own place: the fare is taken, and comes back if the teleport is refused
		life.money -= fare
		last[player] = os.clock()
		local paid = true
		local function refund(_, session: any)
			local now = L.lifeOf(session)
			if paid and now then
				paid = false
				now.money += fare -- (the save was opened again: the life is a new table)
			end
		end
		local ok, err = T.teleport(player, tonumber(places[city.id]) or 0, nil, { city = city.id, from = homeCity }, refund)
		if not ok then
			if S.sessions[player] then
				refund(player, S.sessions[player])
			end
			last[player] = nil
			return { ok = false, error = err or "No way there right now." }
		end
		return { ok = true, teleporting = true, city = city.name, toast = "Departing for " .. city.name .. "..." }
	end

	-- ── where everyone is (for friends on other servers) ──
	local function store(): any
		local ok, map = pcall(function()
			return game:GetService("MemoryStoreService"):GetHashMap("BLWhere1")
		end)
		return if ok then map else nil
	end
	local function note(player: any)
		if S.FriendServers then
			S.FriendServers.note(player) -- (the same note, for everyone and not only who walks)
			return
		end
		local map = store()
		if not map then
			return
		end
		local city = T.where(player)
		task.spawn(function()
			pcall(function()
				map:SetAsync(tostring(player.UserId), { job = game.JobId, place = game.PlaceId, city = city, name = player.DisplayName or player.Name, t = os.time() }, cfgT.presenceTtl)
			end)
		end)
	end
	local function lookup(userId: number): any
		local c = T.presence[userId]
		if c and os.clock() - c.at < 30 then
			return c.v
		end
		local map = store()
		local v = nil
		if map then
			pcall(function()
				v = map:GetAsync(tostring(userId))
			end)
		end
		if type(v) ~= "table" or type(v.job) ~= "string" then
			v = nil
		end
		T.presence[userId] = { at = os.clock(), v = v }
		return v
	end
	T.lookup = lookup

	local function isFriend(player: any, userId: number): boolean
		local crew = S.Crews and S.Crews.crewOf and S.Crews.crewOf(player.UserId)
		if crew and crew.members and table.find(crew.members, userId) then
			return true
		end
		local ok, yes = pcall(function()
			return player:IsFriendsWithAsync(userId)
		end)
		if ok and yes then
			return true
		end
		local ok2, yes2 = pcall(function()
			return player:IsFriendsWith(userId)
		end)
		return ok2 and yes2 == true
	end
	T.isFriend = isFriend

	local function describe(other: any): any
		local city = T.where(other)
		local inGate = (L.dungeons and L.dungeons.of(other) ~= nil) or false
		local walking = L.walking[other] ~= nil
		return {
			userId = other.UserId, name = other.DisplayName or other.Name, here = true, city = city,
			inGate = inGate or nil, canJoin = walking, note = if inGate then "In a Gate" elseif walking then ("In " .. city) else "On their life screen",
		}
	end

	function T.friends(player: any, ids: any): { any }
		local want, seen = {}, {}
		local function add(id: any)
			id = tonumber(id)
			if id and id ~= player.UserId and not seen[id] and #want < cfgT.friendsMax then
				seen[id] = true
				table.insert(want, id)
			end
		end
		local crew = S.Crews and S.Crews.crewOf and S.Crews.crewOf(player.UserId)
		for _, id in (crew and crew.members) or {} do
			add(id)
		end
		for _, id in (type(ids) == "table" and ids) or {} do
			add(id)
		end
		local out = {}
		for _, id in want do
			local other = Players:GetPlayerByUserId(id)
			if other and S.sessions[other] then
				table.insert(out, describe(other))
			else
				local v = lookup(id)
				if v then
					local same = v.job == game.JobId
					if not same then
						table.insert(out, { userId = id, name = tostring(v.name or "A friend"), here = false, city = tostring(v.city or "another city"), canJoin = true, note = "In " .. tostring(v.city or "another city") .. " (another server)" })
					end
				else
					table.insert(out, { userId = id, here = false, canJoin = true, note = "On another server", unknown = true })
				end
			end
		end
		table.sort(out, function(a, b)
			if a.here ~= b.here then
				return a.here == true
			end
			return (a.name or "") < (b.name or "")
		end)
		return out
	end

	function T.join(player: any, userId: any): any
		userId = tonumber(userId)
		if not userId or userId == player.UserId then
			return { ok = false, error = "Pick a friend." }
		end
		local why = canLeave(player)
		if why then
			return { ok = false, error = why }
		end
		if not T.isFriend(player, userId) then
			return { ok = false, error = "You can only join friends and teammates." }
		end
		local other = Players:GetPlayerByUserId(userId)
		if other and S.sessions[other] then
			if not L.walking[other] then
				return { ok = false, error = (other.DisplayName or other.Name) .. " isn't in the city right now." }
			end
			local city, areaId = T.where(other)
			if cfgT.special[areaId] then
				-- (a friend on an island: the same boat as everyone, and only while boats sail)
				if select(2, T.where(player)) ~= areaId then
					local res = if L.arcs and L.arcs.board then L.arcs.board(player, areaId) else { ok = false, error = "No boats sail there." }
					if res.ok then
						last[player] = os.clock()
						pcall(S.pushTo, other, { toast = (player.DisplayName or player.Name) .. " came ashore to find you." })
					end
					return res
				end
			end
			local at = nil
			local root = Kit.rootOf(other)
			local inGate = L.dungeons and L.dungeons.of(other) ~= nil
			if root and not inGate and not (L.arena and L.arena.of(other)) and root.Position.Y > -200 then
				at = root.Position + Vector3.new(4, 0, 4)
			else
				local c = T.byId[areaId]
				at = c and spotOf(c)
			end
			if not at or not moveTo(player, at) then
				return { ok = false, error = "No way to them right now." }
			end
			last[player] = os.clock()
			pcall(S.pushTo, other, { toast = (player.DisplayName or player.Name) .. " came to find you." })
			return { ok = true, moved = true, city = city, toast = string.format("You're with %s in %s.%s", other.DisplayName or other.Name, city, if inGate then " They're in a Gate: wait for them, or find it." else "") }
		end
		-- another server: their note says where; without one, ask Roblox
		local v = lookup(userId)
		local placeId, jobId = v and tonumber(v.place) or nil, v and v.job or nil
		if not placeId then
			pcall(function()
				local TS = game:GetService("TeleportService")
				local _, _, pid, jid = TS:GetPlayerPlaceInstanceAsync(userId)
				placeId, jobId = pid, jid
			end)
		end
		-- (only into this game's own places)
		local ours = placeId == game.PlaceId
		for _, pid in places do
			if tonumber(pid) == placeId then
				ours = true
			end
		end
		if not placeId or not jobId or not ours then
			return { ok = false, error = "Your friend can't be reached right now. They may be offline or in another game." }
		end
		last[player] = os.clock()
		local ok, err = T.teleport(player, placeId, jobId, { joined = userId, from = homeCity, own = v and v.own or nil })
		if not ok then
			last[player] = nil
			return { ok = false, error = err }
		end
		return { ok = true, teleporting = true, toast = "Going to your friend's server..." }
	end

	-- ── arriving from another city's place ──
	local arriving: { [any]: string } = {}
	local function onJoin(player: any)
		pcall(function()
			local jd = player:GetJoinData()
			local data = jd and jd.TeleportData
			-- (teleport data comes from the player's own computer: only a city's name is taken from it)
			local from = type(data) == "table" and type(data.from) == "string" and T.byId[slug(string.sub(data.from, 1, 40))]
			if from then
				arriving[player] = from.name
			end
		end)
	end
	pcall(function()
		Players.PlayerAdded:Connect(onJoin)
	end)
	pcall(function()
		Players.PlayerRemoving:Connect(function(p)
			last[p], arriving[p], T.sent[p] = nil, nil, nil
			local map = not S.FriendServers and store()
			if map then
				task.spawn(function()
					pcall(function()
						map:RemoveAsync(tostring(p.UserId))
					end)
				end)
			end
		end)
	end)

	local lastNote = 0
	function T.step(now: number)
		if now - lastNote < 1 then
			return
		end
		lastNote = now
		for player in L.walking do
			if player.Parent then
				-- (someone who came from another city's place is told so, once)
				if arriving[player] then
					local from = arriving[player]
					arriving[player] = nil
					pcall(S.pushTo, player, { toast = string.format("You arrived from %s. Welcome to %s.", from, homeCity) })
				end
				if now - (T.sent[player] or -math.huge) >= cfgT.presenceEvery then
					T.sent[player] = now
					note(player)
				end
			end
		end
	end

	-- ── the travel desks, and the handlers ──
	task.spawn(function()
		if not L.world then
			return
		end
		local n = 0
		for name, stop in Map.stops or {} do
			if typeof(stop.pos) == "Vector3" and n < 24 then
				n += 1
				Kit.board(L.world, {
					name = "TravelDesk", at = stop.pos + Vector3.new(9, 1.2, 1.5), legs = 3.6, size = Vector3.new(4.6, 3, 0.4), -- (beside the shelter: its post stands at 5, its roof ends at 6)
					 text = "TRAVEL DESK\n" .. tostring(name), color = Color3.fromRGB(120, 210, 255),
					action = "Travel desk", object = "Cities · countries · friends", reach = 12,
					onUse = function(player: any)
						pcall(function()
							L.event:FireClient(player, { worldTravel = T.list(player), open = true })
						end)
					end,
				})
			end
		end
	end)
	local handlers = S.handlers
	if handlers then
		function handlers.hwWorldTravel(player: any, _session: any, payload: any)
			if type(payload) ~= "table" or payload.list or payload.to == nil then
				return { ok = true, travel = T.list(player) }
			end
			return T.go(player, payload.to)
		end
		function handlers.hwFriends(player: any, _session: any, payload: any)
			return { ok = true, friends = T.friends(player, type(payload) == "table" and payload.ids or nil), where = (T.where(player)) }
		end
		function handlers.hwJoinFriend(player: any, _session: any, payload: any)
			return T.join(player, type(payload) == "table" and payload.userId or nil)
		end
	end
	return T
end

return WorldTravel
