--[[
	A SERVER OF YOUR OWN WITH YOUR FRIENDS (server/FriendServers, server/SaveMoves).
		lune run tests/friends_server_check

	Several servers on one virtual clock, each with its own copy of the game's real modules and of
	the real ProfileStore, share a fake cloud: DataStore (JSON, slow, can be down), MemoryStore,
	MessagingService (can be down) and a TeleportService that really moves a player: out of one
	server (PlayerRemoving) and, a second later, into another (PlayerAdded, the save opened there).

	  1  a group asks, says yes, and goes together to one server of their own; one crew at once
	  2  someone says no and stays; someone on another server says yes and arrives too
	  3  the save can't be written: nobody moves, nothing changes, told once
	  4  the teleport fails after the save was let go (the call; then at the last moment): the life
	     is opened again, as it was, and they stand where they stood
	  5  a player leaves in the middle of a move
	  6  a forged teleport payload and forged requests change nothing
	  7  the way back to a public server; a friend who comes later
	  8  no messages, then no MemoryStore either: a group in one server still goes
	  9  Studio: said plainly, nothing touched
	 10  never two servers with the same life, and nothing lost, over all of it and over 60 random
	     moves with failures
	 11  still everybody's world: a guild war, a best life, an island record and the news made in a
	     friends' server reach every other server, also when the stores were down as it happened; a
	     name Roblox's filter refuses and a logo nobody knows are not shown
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

local root = Loader.preload(Loader.node("src/server", "Server", nil))

-- ── the clock ──
local now, seq, queue = 0, 0, {}
local problems = {}
local function resume(co: thread, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(problems, tostring(err) .. "\n" .. debug.traceback(co))
	end
end
local function at(t: number, co: thread, ...)
	seq += 1
	table.insert(queue, { t = t, n = seq, co = co, args = table.pack(...) })
end
local function hop(t: number)
	at(now + t, coroutine.running())
	coroutine.yield()
end
local task_ = {}
function task_.spawn(fn: any, ...)
	local co = if type(fn) == "thread" then fn else coroutine.create(fn)
	resume(co, ...)
	return co
end
function task_.defer(fn: any, ...)
	local co = coroutine.create(fn)
	at(now, co, ...)
	return co
end
function task_.delay(t: number, fn: any, ...)
	local co = coroutine.create(fn)
	at(now + t, co, ...)
	return co
end
function task_.wait(t: number?)
	hop(math.max(0.03, t or 0.03))
	return t or 0.03
end
function task_.cancel() end
local function advance(seconds: number)
	local stop = now + seconds
	for _ = 1, 4e6 do
		local best = nil
		for i, e in queue do
			if e.t <= stop and (best == nil or e.t < queue[best].t or (e.t == queue[best].t and e.n < queue[best].n)) then
				best = i
			end
		end
		if not best then
			break
		end
		local e = queue[best]
		queue[best] = queue[#queue]
		queue[#queue] = nil
		now = math.max(now, e.t)
		resume(e.co, table.unpack(e.args, 1, e.args.n))
	end
	now = stop
end
local BASE = 1800000000
local os_ = setmetatable({ clock = function()
	return now
end, time = function()
	return BASE + math.floor(now)
end }, { __index = os })

local function signal()
	local s: any = { list = {} }
	function s:Connect(fn)
		local e = { fn = fn }
		table.insert(s.list, e)
		return { Disconnect = function()
			local i = table.find(s.list, e)
			if i then
				table.remove(s.list, i)
			end
		end }
	end
	function s:Fire(...)
		for _, e in table.clone(s.list) do
			task_.spawn(e.fn, ...)
		end
	end
	return s
end
local seed = 7
local function rnd(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end
local function copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	return serde.decode("json", serde.encode("json", v))
end

-- ── the cloud ──
local World = { ds = {}, version = {}, maps = {}, topics = {}, servers = {}, reserved = {}, players = {}, dsDown = false, memDown = false, msgDown = false }
World.tele = { refuse = 0, fail = 0, result = "Failure", calls = 0, delay = 1 }
World.friends = {}
local function friends(a: number, b: number, yes: boolean?): boolean
	local k = math.min(a, b) .. ":" .. math.max(a, b)
	if yes ~= nil then
		World.friends[k] = yes
	end
	return World.friends[k] == true
end

local function dataStore(name: string): any
	local ds = {}
	local info = { GetUserIds = function()
		return {}
	end, GetMetadata = function()
		return {}
	end }
	function ds:UpdateAsync(key, fn)
		hop(0.05 + rnd() * 0.2)
		if World.dsDown then
			error("502: DataStore down")
		end
		local k = name .. "/" .. key
		for _ = 1, 20 do
			local v = World.version[k] or 0
			local new = fn(copy(World.ds[k]), info)
			new = copy(new)
			hop(0.05 + rnd() * 0.2)
			if (World.version[k] or 0) == v then
				if new == nil then
					return nil
				end
				World.ds[k], World.version[k] = new, v + 1
				return copy(new), info
			end
		end
		error("too many conflicts")
	end
	function ds:GetAsync(key)
		hop(0.05 + rnd() * 0.1)
		if World.dsDown then
			error("502: DataStore down")
		end
		local v = World.ds[name .. "/" .. key]
		return copy(v), if v ~= nil then info else nil
	end
	function ds:SetAsync(key, v)
		return ds:UpdateAsync(key, function()
			return v
		end)
	end
	return ds
end
local function orderedStore(name: string): any
	local ds = dataStore(name)
	local base = ds.UpdateAsync
	function ds:UpdateAsync(key, fn)
		return base(ds, key, function(old)
			local v = fn(old)
			assert(v == nil or type(v) == "number" and v % 1 == 0, "an ordered store holds whole numbers")
			return v
		end)
	end
	function ds:GetSortedAsync(up, size)
		assert(size <= 100, "100 a page")
		hop(0.1)
		if World.dsDown then
			error("502: DataStore down")
		end
		local rows = {}
		for k, v in World.ds do
			if string.sub(k, 1, #name + 1) == name .. "/" then
				table.insert(rows, { key = string.sub(k, #name + 2), value = v })
			end
		end
		table.sort(rows, function(a, b)
			return if up then a.value < b.value else a.value > b.value
		end)
		return { GetCurrentPage = function()
			return table.move(rows, 1, math.min(size, #rows), 1, {})
		end }
	end
	return ds
end
local function hashMap(name: string): any
	World.maps[name] = World.maps[name] or {}
	local m = World.maps[name]
	local function trip()
		hop(0.03 + rnd() * 0.05)
		if World.memDown then
			error("MemoryStore down")
		end
	end
	local map = {}
	local function get(key)
		local e = m[key]
		return if e and e.till > now then e.v else nil
	end
	function map:GetAsync(key)
		assert(type(key) == "string" and #key <= 128, "a key")
		trip()
		return copy(get(key))
	end
	function map:SetAsync(key, v, ttl)
		assert(ttl and ttl > 0, "a time to live")
		trip()
		assert(#serde.encode("json", v) < 32768, "a value of at most 32 KB")
		m[key] = { v = copy(v), till = now + ttl }
	end
	function map:UpdateAsync(key, fn, ttl)
		trip()
		local v = fn(copy(get(key)))
		if v ~= nil then
			m[key] = { v = copy(v), till = now + ttl }
		end
		return copy(v)
	end
	function map:RemoveAsync(key)
		trip()
		m[key] = nil
	end
	return map
end

-- ── a server ──
local TEMPLATE = { life = nil, links = {}, flags = {} }
local serverN = 0
local function newServer(o: any?): any
	o = o or {}
	serverN += 1
	local srv: any = { jobId = "job-" .. serverN, own = o.own, list = {}, pushes = {}, kicks = {}, open = true, down = {} }
	local PlayersS: any = { PlayerAdded = signal(), PlayerRemoving = signal() }
	function PlayersS:GetPlayers()
		return table.clone(srv.list)
	end
	function PlayersS:GetPlayerByUserId(id)
		for _, p in srv.list do
			if p.UserId == id then
				return p
			end
		end
		return nil
	end
	srv.Players = PlayersS
	srv.beat = signal()
	srv.initFailed = signal()
	local TS: any = { TeleportInitFailed = srv.initFailed }
	function TS:TeleportAsync(place, list, opts)
		World.tele.calls += 1
		assert(place == 77, "this game's place")
		assert(#list >= 1 and #list <= 50, "1 to 50 players")
		local n = 0
		for _, k in { "ReservedServerId", "ServerInstanceId", "ForcePublicServer" } do
			n += if opts[k] then 1 else 0
		end
		assert(n <= 1, "one way to say where to")
		hop(0.2)
		if World.tele.refuse > 0 then
			World.tele.refuse -= 1
			error("HTTP 500 (Internal Server Error)")
		end
		for _, p in list do
			assert(p.Parent == PlayersS, "a player in this server")
			-- (the point of it all: the save is written and its lock open before anybody is sent)
			local rec = World.ds["Test/Player_" .. p.UserId]
			if not rec or rec.MetaData.ActiveSession ~= nil or srv.S.sessions[p] ~= nil then
				World.locked = (World.locked or 0) + 1
			end
			-- (what Roblox does next, for each of them, on its own)
			task_.spawn(function()
				hop(World.tele.delay + rnd())
				if p.Parent ~= PlayersS then
					return
				end
				if World.tele.fail > 0 then
					World.tele.fail -= 1
					srv.initFailed:Fire(p, { Name = World.tele.result }, "no", place, opts)
					return
				end
				if World.tele.silent then
					return
				end
				srv.leave(p)
				local to = nil
				if opts.ReservedServerId then
					to = World.reserved[opts.ReservedServerId] or newServer({ own = opts.ReservedServerId })
					World.reserved[opts.ReservedServerId] = to
				else
					for _, s in World.servers do
						if s.jobId == opts.ServerInstanceId or (not opts.ServerInstanceId and not s.own and s ~= srv) then
							to = s
						end
					end
					to = to or newServer()
				end
				hop(1 + rnd() * 2)
				to.join(p.Name, p.UserId, p.payload)
			end)
		end
	end
	local services: any = {
		Players = PlayersS,
		TeleportService = TS,
		RunService = { Heartbeat = srv.beat, IsStudio = function()
			return false -- (ProfileStore asks too: it saves for real here)
		end },
		HttpService = { GenerateGUID = function()
			seq += 1
			return string.format("GUID-%d-%d", serverN, seq)
		end },
		DataStoreService = { GetDataStore = function(_, name)
			return dataStore(name)
		end, GetOrderedDataStore = function(_, name)
			return orderedStore(name)
		end },
		TextService = { FilterStringAsync = function(_, text, uid)
			assert(PlayersS:GetPlayerByUserId(uid), "the filter wants a player who is here")
			hop(0.05)
			return { GetNonChatStringForBroadcastAsync = function()
				return (string.gsub(text, "Badword", "#######"))
			end }
		end },
		MemoryStoreService = { GetHashMap = function(_, name)
			return hashMap(name)
		end },
		MessagingService = {
			PublishAsync = function(_, topic, data)
				hop(0.05)
				if World.msgDown then
					error("MessagingService down")
				end
				assert(#serde.encode("json", data) < 1000, "a message of at most 1 kB")
				for _, sub in World.topics[topic] or {} do
					task_.delay(0.2 + rnd() * 0.3, function()
						if sub.srv.open then
							sub.fn({ Data = copy(data), Sent = BASE + now })
						end
					end)
				end
			end,
			SubscribeAsync = function(_, topic, fn)
				hop(0.05)
				World.topics[topic] = World.topics[topic] or {}
				local sub = { srv = srv, fn = fn }
				table.insert(World.topics[topic], sub)
				return { Disconnect = function()
					local i = table.find(World.topics[topic], sub)
					if i then
						table.remove(World.topics[topic], i)
					end
				end }
			end,
		},
	}
	Loader.clear()
	Loader.globals = {
		game = { GetService = function(_, name)
			return services[name] or error("no service " .. tostring(name))
		end, PlaceId = 77, JobId = srv.jobId, PrivateServerId = o.own or "", PrivateServerOwnerId = 0, BindToClose = function() end },
		task = task_, os = os_, warn = function(...)
			table.insert(srv.down, table.concat({ ... }, " "))
		end,
		print = function() end,
		typeof = typeof,
		Instance = { new = function(class)
			assert(class == "TeleportOptions" or class == "DataStoreOptions", class)
			return { SetExperimentalFeatures = function() end }
		end },
		Vector3 = { new = function(x, y, z)
			return setmetatable({ X = x, Y = y, Z = z }, { __add = function(a)
				return a
			end })
		end },
		CFrame = { lookAt = function(a)
			return a
		end },
		Enum = { TextFilterContext = { PublicChat = "PublicChat" } },
	}
	local ProfileStore = Loader.require(root.ProfileStore)
	local S: any = { handlers = {}, sessions = {}, moving = {}, HunterLive = {} }
	srv.S = S
	function S.pushTo(p, data)
		table.insert(srv.pushes, { p = p, uid = p.UserId, data = data })
	end
	S.crews = {}
	S.Crews = { gather = function(leader, ids)
		S.crews[leader] = table.clone(ids)
	end }
	local walking = {}
	srv.walking = walking
	S.HunterLive.travel = {
		home = "seoul", byId = { seoul = {} },
		outside = function(p)
			return walking[p] ~= nil
		end,
		busy = function(p)
			return if srv.fighting and srv.fighting[p.UserId] then "Not in a Gate. Clear it or walk out first." else nil
		end,
		where = function()
			return "Seoul"
		end,
		spotOf = function()
			return Loader.globals.Vector3.new(0, 4, 0)
		end,
		isFriend = function(p, uid)
			hop(0.05)
			return friends(p.UserId, uid)
		end,
	}
	function S.handlers.hwWalk(p, session, payload)
		if payload.on then
			walking[p] = { spot = session.citySpot and session.citySpot.life == session.profile.Data.life and session.citySpot.at or "home" }
		else
			session.citySpot = { life = session.profile.Data.life, at = "market" }
			walking[p] = nil
		end
		return { ok = true }
	end
	local open = Loader.require(root.SaveMoves).install(S, { store = ProfileStore.New("Test", TEMPLATE) })
	local F = Loader.require(root.FriendServers).install(S, { studio = o.studio or false })
	srv.F = F
	S.deeds = {}
	S.City = { fromAfar = function(d)
		table.insert(S.deeds, d)
	end }
	S.cityGuildName = function(g)
		return ({ "Jade", "Ember", "Dawn" })[g.id]
	end
	S.cityGuildMembers = function()
		return { 1, 2 }
	end
	S.guildLogoOk = function(logo)
		return logo.shape == "shield"
	end
	Loader.require(root.Worldwide).install(S, { GuildWars = { seasonOf = function()
		return { id = 5, name = "Season 5" }
	end } })
	srv.Leaderboards = Loader.require(root.Leaderboards)
	srv.Outbox = Loader.require(root.Outbox)
	srv.best = Loader.require(root.HunterLive.IslandBest).new({ "saltwind" })
	-- (like server/init: the save opened, then where they come from)
	function srv.join(name: string, uid: number, payload: any?): any
		local p: any = { Name = name, DisplayName = name, UserId = uid, Parent = PlayersS, payload = payload, attrs = {} }
		function p:Kick(why)
			if not p.Parent then
				return -- (gone already: nothing to throw out)
			end
			table.insert(srv.kicks, { uid = uid, why = why })
			srv.leave(p)
		end
		function p:GetJoinData()
			return { TeleportData = p.payload }
		end
		World.players[uid] = { p = p, srv = srv }
		table.insert(srv.list, p)
		PlayersS.PlayerAdded:Fire(p)
		task_.spawn(function()
			local profile = open(p)
			if not profile then
				return
			end
			if p.Parent ~= PlayersS then
				profile:EndSession()
				return
			end
			local session = { profile = profile, player = p, busy = false }
			S.sessions[p] = session
			local to = F.arrived(p, session)
			p.attrs.Arrived = to
			if to == "city" then
				S.handlers.hwWalk(p, session, { on = true })
			end
		end)
		return p
	end
	function srv.leave(p: any)
		local i = table.find(srv.list, p)
		if not i then
			return
		end
		table.remove(srv.list, i)
		p.Parent = nil
		walking[p] = nil
		if World.players[p.UserId] and World.players[p.UserId].p == p then
			World.players[p.UserId] = nil
		end
		PlayersS.PlayerRemoving:Fire(p)
		local s = S.sessions[p]
		if s then
			S.sessions[p] = nil
			s.profile:EndSession()
		end
		task_.delay(5, function()
			S.moving[p] = nil
		end)
	end
	-- (server/init's one-at-a-time, as far as it matters here)
	function srv.call(uid: number, action: string, payload: any?): any
		local p = PlayersS:GetPlayerByUserId(uid)
		local out = { done = false } :: any
		task_.spawn(function()
			if S.moving[p] then
				out.res, out.done = { ok = false, error = "Changing servers." }, true
				return
			end
			local s = S.sessions[p]
			s.busy = true
			out.res = S.handlers[action](p, s, payload)
			s.busy = false
			out.done = true
		end)
		return out
	end
	task_.spawn(function()
		while srv.open do
			srv.beat:Fire(0.25)
			task_.wait(0.25)
		end
	end)
	table.insert(World.servers, srv)
	return srv
end

-- (a server everybody left closes; the same reserved id then opens a new one, with a new JobId)
local function closeEmpty()
	for id, s in World.reserved do
		if #s.list == 0 then
			s.open = false
			World.reserved[id] = nil
			table.remove(World.servers, table.find(World.servers, s) :: number)
		end
	end
end

-- ── what the checks ask ──
local function whereIs(uid: number): any
	return World.players[uid]
end
local function record(uid: number): any
	return World.ds["Test/Player_" .. uid]
end
local function sessionOf(uid: number): any
	local w = whereIs(uid)
	return w and w.srv.S.sessions[w.p]
end
local function lifeOf(uid: number): any
	local s = sessionOf(uid)
	return s and s.profile.Data.life
end
local function newLife(uid: number, name: string)
	sessionOf(uid).profile.Data.life = { alive = true, first = name, money = 100 + uid, log = { "born" } }
end
-- how many servers hold this player's session as theirs
local function holders(uid: number): number
	local n = 0
	for _, s in World.servers do
		for p, session in s.S.sessions do
			if p.UserId == uid and session.profile:IsActive() then
				n += 1
			end
		end
	end
	return n
end
local worst = 0
local function watch()
	for uid in World.players do
		worst = math.max(worst, holders(uid))
	end
end
local function settle(seconds: number)
	for _ = 1, seconds * 2 do
		advance(0.5)
		watch()
	end
end
local function told(srv: any, uid: number, key: string, since: number): { any }
	local out = {}
	for i = since + 1, #srv.pushes do
		local e = srv.pushes[i]
		if e.uid == uid and e.data[key] ~= nil then
			table.insert(out, e.data[key])
		end
	end
	return out
end
local function coversLeft(srv: any, uid: number): boolean
	local on = false
	for _, e in srv.pushes do
		if e.uid == uid and e.data.friendTrip then
			on = e.data.friendTrip.on
		end
	end
	return on
end
local function groupId(srv: any): string?
	for id in srv.F.groups do
		return id
	end
	return nil
end

local A, B = newServer(), newServer()
local MINA, JUN, ARI, SOL, BO, KAI = 11, 12, 13, 14, 15, 16
for _, x in { { MINA, JUN }, { MINA, ARI }, { MINA, SOL }, { MINA, BO }, { SOL, KAI }, { JUN, BO } } do
	friends(x[1], x[2], true)
end
A.join("Mina", MINA)
A.join("Jun", JUN)
A.join("Ari", ARI)
B.join("Sol", SOL)
B.join("Kai", KAI)
settle(4)
for uid, name in { [MINA] = "Mina", [JUN] = "Jun", [ARI] = "Ari", [SOL] = "Sol", [KAI] = "Kai" } do
	newLife(uid, name)
end

print("1 and 2. ask, yes, no, and the way there")
local st = A.call(MINA, "fsState", { ids = { JUN, SOL, 999 } })
settle(2)
check(st.done and st.res.ok and #st.res.friends == 3 and st.res.friends[1].here and st.res.friends[2].name == "Sol" and st.res.friends[2].note == "Another server", "the window: friends here, and friends on another server")
local a1 = A.call(MINA, "fsAsk", { userId = JUN })
local a2 = A.call(MINA, "fsAsk", { userId = ARI })
settle(1)
local a3 = A.call(MINA, "fsAsk", { userId = SOL })
settle(2)
check(a1.res.ok and a2.res.ok and a3.res.ok, "Mina asks Jun and Ari here, and Sol on another server", a3.res.error)
check(#told(A, JUN, "friendAsk", 0) == 1 and #told(A, ARI, "friendAsk", 0) == 1 and #told(B, SOL, "friendAsk", 0) == 1, "each is asked once")
local spam = A.call(MINA, "fsAsk", { userId = JUN })
local stranger = A.call(MINA, "fsAsk", { userId = KAI })
settle(1)
check(not spam.res.ok and not stranger.res.ok, "no asking twice in a row, no asking strangers on other servers")
local early = A.call(MINA, "fsPlay")
settle(1)
check(not early.res.ok, "nobody has said yes: PLAY waits", early.res.error)
local gid = groupId(A)
local y1 = A.call(JUN, "fsAnswer", { group = gid, yes = true })
local y2 = A.call(ARI, "fsAnswer", { group = gid, yes = false })
local y3 = B.call(SOL, "fsAnswer", { group = gid, yes = true })
settle(3)
check(y1.res.ok and y2.res.ok and y3.res.ok, "Jun and Sol say yes, Ari says no", y3.res.error)
local g = A.F.groups[gid]
check(g.members[tostring(JUN)].s == "in" and g.members[tostring(SOL)].s == "in" and g.members[tostring(ARI)] == nil, "the group knows it")
local notHis = A.call(JUN, "fsPlay")
settle(1)
check(not notHis.res.ok, "only who asked starts it", notHis.res.error)
A.S.handlers.hwWalk(whereIs(MINA).p, sessionOf(MINA), { on = true })
sessionOf(JUN).profile.Data.life.money = 777
local play = A.call(MINA, "fsPlay")
settle(20)
local own = World.reserved[gid]
check(play.res.ok and own ~= nil, "PLAY: a server of their own", play.res.error)
check(whereIs(MINA).srv == own and whereIs(JUN).srv == own and whereIs(SOL).srv == own, "Mina, Jun and Sol are in it")
check(whereIs(ARI).srv == A and lifeOf(ARI).money == 113, "Ari stays, and nothing of his changed")
check(lifeOf(JUN).money == 777 and lifeOf(MINA).money == 111 and lifeOf(SOL).money == 114, "their lives came with them, as they were a second before")
check(whereIs(MINA).p.attrs.Arrived == "city" and whereIs(JUN).p.attrs.Arrived == "life", "each goes on where they were: the city, or their life")
local crew = own.S.crews[MINA]
check(crew ~= nil and #crew == 3, "one crew at once, Mina leads it", crew and #crew)
check(sessionOf(MINA).profile.Data.trip == nil, "the note about the way is used up")
check(own.F.groups[gid] and own.F.groups[gid].leader == MINA, "the group lives on in its own server")

do
	-- (the party: the real Crews.party is played in tests/party_lobby_check)
	local asked = {}
	own.S.Crews.party = function(leader, uid)
		table.insert(asked, { leader, uid })
		return true
	end
	local j = whereIs(JUN)
	local s = sessionOf(JUN)
	s.profile.Data.trip = { to = own.F.own, t = BASE + math.floor(now), leader = MINA, name = "Mina" }
	check(own.F.arrived(j.p, s) == "lobby" and #asked == 1 and asked[1][1] == MINA and asked[1][2] == JUN, "whoever arrives waits in the host's lobby, not in their life")
	own.S.Crews.party = nil
end

print("3. the save can't be written")
local C = newServer()
for uid, name in { [BO] = "Bo", [21] = "Rin" } do
	C.join(name, uid)
end
friends(BO, 21, true)
settle(3)
newLife(BO, "Bo")
newLife(21, "Rin")
C.call(BO, "fsAsk", { userId = 21 })
settle(1)
C.call(21, "fsAnswer", { group = groupId(C), yes = true })
settle(1)
C.S.handlers.hwWalk(whereIs(BO).p, sessionOf(BO), { on = true })
World.dsDown = true
local mark, calls = #C.pushes, World.tele.calls
local p3 = C.call(BO, "fsPlay")
settle(30)
check(p3.done and p3.res.ok and p3.res.stayed and whereIs(BO).srv == C and World.tele.calls == calls, "nobody was moved")
check(sessionOf(BO) ~= nil and lifeOf(BO).money == 115 and holders(BO) == 1, "Bo plays on with the same life")
check(C.walking[whereIs(BO).p] ~= nil and C.walking[whereIs(BO).p].spot == "market", "back in the city where he stood")
local said = 0
for _, t in told(C, BO, "friendTrip", mark) do
	said += if not t.on and t.text then 1 else 0
end
check(said == 1 and not coversLeft(C, BO), "told once, and the cover is gone", said)
World.dsDown = false
settle(40)

print("4. the teleport fails after the save was let go")
World.tele.refuse = 3
mark = #C.pushes
lifeOf(BO).money = 5000
local p4 = C.call(BO, "fsPlay")
settle(25)
check(p4.res.ok and p4.res.stayed and whereIs(BO).srv == C and whereIs(21).srv == C, "refused three times: both are still here")
check(lifeOf(BO).money == 5000 and lifeOf(21).money == 121 and holders(BO) == 1 and holders(21) == 1, "both lives are open again, as they were")
check(C.walking[whereIs(BO).p].spot == "market" and not coversLeft(C, BO) and not coversLeft(C, 21), "Bo stands where he stood, no cover left")
said = 0
for _, t in told(C, BO, "friendTrip", mark) do
	said += if not t.on and t.text then 1 else 0
end
check(said == 1, "told once", said)
lifeOf(BO).money += 1
settle(1)
World.tele.fail = 3 -- (TeleportInitFailed: Bo or Rin run out of tries)
local p4b = C.call(BO, "fsPlay")
settle(40)
check(p4b.res.ok and holders(BO) == 1 and holders(21) == 1 and lifeOf(BO).money == 5001 and lifeOf(21).money == 121, "a failure at the last moment: tried again, no life lost", tostring(whereIs(BO) and whereIs(BO).srv.jobId))
World.tele.fail = 0
-- whoever stayed goes after them
for _, uid in { BO, 21 } do
	if whereIs(uid).srv == C then
		local s4 = C.call(uid, "fsState", {})
		settle(1)
		if s4.res.asks[1] then
			C.call(uid, "fsAnswer", { group = s4.res.asks[1].group, yes = true })
		else
			C.call(uid, "fsPlay")
		end
		settle(15)
	end
end
check(whereIs(BO).srv == whereIs(21).srv and whereIs(BO).srv.own ~= nil, "and the next try takes them there")
World.tele.silent = true -- (Roblox says yes, and then nothing happens at all)
local pub = whereIs(BO).srv.call(BO, "fsPublic")
settle(60)
World.tele.silent = nil
check(pub.done and sessionOf(BO) and holders(BO) == 1 and lifeOf(BO).money == 5001 and not coversLeft(whereIs(BO).srv, BO), "a teleport that says nothing: given back after a while")

print("5. somebody leaves in the middle")
local D = newServer()
D.join("Yun", 31)
D.join("Dae", 32)
D.join("Gil", 33)
settle(3)
for uid, n in { [31] = "Yun", [32] = "Dae", [33] = "Gil" } do
	newLife(uid, n)
end
D.call(31, "fsAsk", { userId = 32 })
D.call(31, "fsAsk", { userId = 33 })
settle(1)
D.call(32, "fsAnswer", { group = groupId(D), yes = true })
D.call(33, "fsAnswer", { group = groupId(D), yes = true })
settle(1)
lifeOf(32).money = 3200
D.call(31, "fsPlay")
advance(0.3) -- (her save is on its way)
D.leave(whereIs(32).p)
settle(20)
check(whereIs(31).srv.own ~= nil and whereIs(33).srv == whereIs(31).srv, "the others arrive")
D.join("Dae", 32)
settle(10)
check(lifeOf(32) and lifeOf(32).money == 3200 and holders(32) == 1, "Dae comes back to the life she left", lifeOf(32) and lifeOf(32).money)

print("6. forged")
local own2 = whereIs(31).srv
local liar = A.join("Liar", 66, { from = "Seoul", group = own2.own, leader = 66, trip = { to = "", walk = true }, own = true })
settle(3)
newLife(66, "Liar")
check(liar.attrs.Arrived == nil and next(A.S.crews) == nil, "teleport data says a group and a place: nothing listens")
local f1 = A.call(66, "fsAnswer", { group = own2.own, yes = true })
settle(1)
local f2 = A.call(66, "fsJoin", { userId = 31 })
settle(1)
local f3 = A.call(66, "fsPlay", { group = own2.own })
settle(1)
local f4 = A.call(66, "fsPublic", { all = true })
settle(1)
check(not f1.res.ok and not f2.res.ok and not f3.res.ok and not f4.res.ok and whereIs(66).srv == A, "a group he wasn't asked into, a stranger's server, somebody else's PLAY: no")
sessionOf(66).profile.Data.trip = { to = own2.own, t = BASE + math.floor(now), walk = true, id = own2.own, leader = 31 }
A.leave(whereIs(66).p)
settle(3)
A.join("Liar", 66)
settle(3)
check(whereIs(66).p.attrs.Arrived == nil and sessionOf(66).profile.Data.trip == nil, "a note for another server is thrown away")

print("7. back to a public server, and a friend who comes later")
local inOwn = whereIs(MINA).srv
friends(KAI, MINA, true)
local seek = B.call(KAI, "fsState", { ids = { MINA } })
settle(2)
check(seek.res.friends[1].own == true, "Kai sees that Mina is in her own server", seek.res.friends[1].note)
local late = B.call(KAI, "fsJoin", { userId = MINA })
settle(12)
check(late.res.ok and whereIs(KAI).srv == inOwn and lifeOf(KAI).money == 116, "and joins her there", late.res.error)
check(#(inOwn.S.crews[MINA] or {}) == 4, "in the same crew", #(inOwn.S.crews[MINA] or {}))
inOwn.call(MINA, "fsAsk", { userId = ARI })
settle(14)
local askAri = told(A, ARI, "friendAsk", 0)
check(#askAri == 2 and askAri[2].open == true, "Mina asks Ari from in there")
A.call(ARI, "fsAnswer", { group = inOwn.own, yes = true })
settle(12)
check(whereIs(ARI).srv == inOwn, "one press and he's with them")
inOwn.fighting = { [JUN] = true }
inOwn.S.handlers.hwWalk(whereIs(JUN).p, sessionOf(JUN), { on = true })
local all = inOwn.call(MINA, "fsPublic", { all = true })
settle(15)
check(all.res.ok and whereIs(MINA).srv.own == nil and whereIs(SOL).srv == whereIs(MINA).srv, "Mina takes them all back to a public server")
check(whereIs(JUN).srv == inOwn and lifeOf(JUN).money == 777, "Jun is in a Gate: he isn't pulled out of it")
inOwn.fighting = nil
inOwn.call(JUN, "fsPublic")
settle(10)
check(whereIs(JUN).srv.own == nil, "and goes when he likes")

print("8. messages down, then MemoryStore too")
World.msgDown = true
local E, G = newServer(), newServer()
E.join("Han", 41)
G.join("Lee", 42)
friends(41, 42, true)
settle(4)
newLife(41, "Han")
newLife(42, "Lee")
E.call(41, "fsAsk", { userId = 42 })
settle(60)
check(#told(G, 42, "friendAsk", 0) == 1, "no messages: the ask is found in MemoryStore")
G.call(42, "fsAnswer", { group = groupId(E), yes = true })
settle(25)
E.call(41, "fsPlay")
settle(40)
check(whereIs(41).srv.own ~= nil and whereIs(42).srv == whereIs(41).srv, "and both still end up together")
World.memDown = true
E.join("Pia", 43)
E.join("Uma", 44)
settle(3)
newLife(43, "Pia")
newLife(44, "Uma")
E.call(43, "fsAsk", { userId = 44 })
settle(1)
local gE = nil
for id, x in E.F.groups do
	if x.leader == 43 then
		gE = id
	end
end
E.call(44, "fsAnswer", { group = gE, yes = true })
settle(1)
E.call(43, "fsPlay")
settle(20)
check(whereIs(43).srv.own ~= nil and whereIs(44).srv == whereIs(43).srv, "both down: two friends in one server still go")
World.msgDown, World.memDown = false, false

print("9. Studio")
local St = newServer({ studio = true })
St.join("Dev", 51)
St.join("Dev2", 52)
settle(3)
newLife(51, "Dev")
newLife(52, "Dev2")
local calls9 = World.tele.calls
local s9 = St.call(51, "fsState", { ids = {} })
local s9b = St.call(51, "fsAsk", { userId = 52 })
settle(1)
check(type(s9.res.cant) == "string" and not s9b.res.ok and s9b.res.error == s9.res.cant and World.tele.calls == calls9, "said plainly: " .. tostring(s9.res.cant))
check(lifeOf(51).money == 151, "and play goes on")

print("11. still everybody's world")
local far = whereIs(43).srv -- (Pia and Uma, on their own server)
check(far.own ~= nil, "(Pia and Uma are on a server of their own)")
far.best.load()
A.best.load()
local pia, ann = whereIs(43).p, A.join("Ann", 71)
settle(3)
newLife(71, "Ann")
local since = #A.pushes
World.dsDown = true
far.S.World.war({ id = 2, owner = pia, name = "Quiet Harbor", logo = { shape = "shield" } }, 180, "won", 1)
far.Leaderboards.submit("best", 43, 940, { name = "Pia", life = "Pia Han", age = 91 })
far.best.record("saltwind", { score = 60, words = "3 of 4 tasks held" }, 2)
settle(6)
check(far.Outbox.waiting() == 3 and far.S.World.board() ~= nil, "the stores are down: three results wait", far.Outbox.waiting())
World.dsDown = false
settle(20)
check(far.Outbox.waiting() == 0, "the stores are back: all three are sent", far.Outbox.waiting())
A.S.World.war({ id = 1, owner = ann }, 120, "lost", 1)
whereIs(44).srv.S.World.war({ id = 3, owner = whereIs(44).p, name = "Badword Boys", logo = { shape = "rude" } }, 90, "draw", 2)
settle(5)
far.S.World.war({ id = 2, owner = pia, name = "Quiet Harbor", logo = { shape = "shield" } }, 180, "won", 1)
far.S.World.war({ id = 2, owner = pia, name = "Quiet Harbor", logo = { shape = "shield" } }, 40, "lost", 3)
settle(5)
task_.spawn(A.S.World.readBoard)
settle(5)
local rows = A.S.World.board().rows
check(#rows == 3 and rows[1].name == "Quiet Harbor" and rows[1].points == 220 and rows[1].wins == 1 and rows[1].losses == 1, "a public server's board: Pia's guild first, each war counted once", rows[1] and (rows[1].name .. " " .. rows[1].points))
check(rows[1].logo ~= nil and rows[2].name == "Jade" and rows[2].points == 120, "its logo is one we know; a guild with no name of its own is its crest's")
check(rows[3].name == "Dawn" and rows[3].logo == nil, "a name the filter refuses and an unknown logo aren't shown", rows[3].name)
local lb = nil :: any
task_.spawn(function()
	lb = A.Leaderboards.view("best", 71)
end)
settle(5)
check(lb and lb.entries[1] and lb.entries[1].value == 940 and lb.entries[1].name == "Pia" and lb.entries[1].life == "Pia Han", "Pia's best life is on a public server's rankings", lb and #lb.entries)
A.best.of("saltwind")
now += 700 -- (ten minutes later)
A.best.of("saltwind")
settle(3)
check(A.best.of("saltwind") and A.best.of("saltwind").score == 60, "the island's record is known on the other server", A.best.words("saltwind"))
far.S.World.news("GUILD WAR OVER: Quiet Harbor beat Ember.", "news")
far.S.World.deed({ act = "saved", name = "Pia Han", at = BASE + math.floor(now) })
settle(60)
local heard = 0
for _, n in told(A, 71, "news", since) do
	heard += if n.text == "GUILD WAR OVER: Quiet Harbor beat Ember." then 1 else 0
end
check(heard == 1 and #A.S.deeds == 1 and A.S.deeds[1].name == "Pia Han", "the news and the deed reach a public server, once", heard .. ", " .. #A.S.deeds)
World.msgDown = true
far.S.World.news("Saltwind Isle is free. A crew of 2 held it.", "good")
settle(200)
heard = 0
for _, n in told(A, 71, "news", since) do
	heard += if string.find(n.text, "A crew of 2", 1, true) then 1 else 0
end
World.msgDown = false
check(heard == 1, "with messages down it comes a little later", heard)
local Z = newServer()
Z.join("Zoe", 72)
settle(8)
check(#Z.S.deeds >= 1 and #told(Z, 72, "news", 0) == 0, "a new server knows the deeds, and doesn't read out old news", #Z.S.deeds)

print("10. sixty random moves")
local crowd = {}
for i = 1, 6 do
	local uid = 100 + i
	A.join("P" .. i, uid)
	table.insert(crowd, uid)
end
for i = 1, 6 do
	for j = i + 1, 6 do
		friends(100 + i, 100 + j, true)
	end
end
settle(4)
local want = {}
for _, uid in crowd do
	newLife(uid, "P")
	want[uid] = lifeOf(uid).money
end
local moves, lost = 0, {}
for step = 1, 60 do
	World.tele.refuse = if rnd() < 0.2 then 1 + math.floor(rnd() * 3) else 0
	World.tele.fail = if rnd() < 0.2 then 1 + math.floor(rnd() * 4) else 0
	World.dsDown = rnd() < 0.08
	for _, uid in crowd do
		if lifeOf(uid) then
			lifeOf(uid).money += 1
			want[uid] += 1
		end
	end
	local uid = crowd[1 + math.floor(rnd() * #crowd)]
	local w = whereIs(uid)
	if w and sessionOf(uid) and not w.srv.S.moving[w.p] then
		local other = crowd[1 + math.floor(rnd() * #crowd)]
		if w.srv.own and rnd() < 0.5 then
			w.srv.call(uid, "fsPublic", { all = rnd() < 0.5 })
		elseif rnd() < 0.15 then
			w.srv.leave(w.p)
			settle(rnd() * 3)
			B.join("P", uid)
		elseif other ~= uid then
			local wo = whereIs(other)
			if wo and wo.srv == w.srv then
				w.srv.call(uid, "fsAsk", { userId = other })
				settle(1)
				local gr = w.srv.F.mine[uid]
				if gr and sessionOf(other) then
					w.srv.call(other, "fsAnswer", { group = gr, yes = true })
					settle(1)
					if sessionOf(uid) then
						w.srv.call(uid, "fsPlay")
					end
				end
			else
				w.srv.call(uid, "fsJoin", { userId = other })
			end
		end
		moves += 1
	end
	settle(rnd() * 20)
	World.dsDown = false
	settle(45)
	closeEmpty()
	for _, u in crowd do
		if not whereIs(u) then
			A.join("P", u) -- (sent out with "please rejoin": they do)
			settle(6)
		end
		local l = lifeOf(u)
		if not l or l.money ~= want[u] then
			table.insert(lost, string.format("step %d: %d has %s, should have %d", step, u, tostring(l and l.money), want[u]))
			want[u] = l and l.money or want[u]
		end
	end
end
check(moves > 40, moves .. " moves tried")
check(#lost == 0, "no life lost, none set back", lost[1])
check(worst == 1, "no life was ever open on two servers", worst)
for _, uid in { MINA, JUN, ARI, SOL, KAI, BO, 21, 31, 33, 41, 42, 43, 44 } do
	if not (whereIs(uid) and lifeOf(uid)) then
		check(false, uid .. " is somewhere, with a life")
	end
end
check(World.locked == nil, "every teleport was asked for with the save written and its lock open", World.locked)
local kicked = 0
for _, s in World.servers do
	for _, k in s.kicks do
		if string.find(k.why, "another server", 1, true) then
			kicked += 1
		end
	end
end
check(kicked == 0, "nobody was thrown out by their own move", kicked)
check(#problems == 0, "no script errors", problems[1])

print(if fails == 0 then "friends_server_check: all ok" else string.format("friends_server_check: %d FAILED", fails))
if fails > 0 then
	process.exit(1)
end
