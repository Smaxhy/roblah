--[[
	A SERVER OF YOUR OWN, WITH YOUR FRIENDS (BitLeveling, server). The owner: "if you play solo
	your with randoms, but if your with your friends yall get a server for yourself".

	ALONE   an ordinary public server with whoever is in it (16 at most).
	GROUP   you ask friends (Roblox friends who are in the game, on any server, and players here),
	        they say yes, PLAY moves everyone to a server of their own. A friend can come later:
	        whoever is in that server asks them, or they join a friend. Anyone can go back.

	WHO IS IN A GROUP is this module's word, never a client's and never teleport data's:
	  - the server the leader is on keeps the group (its HOME); a copy goes to MemoryStore
	    (BLGroups1), where a friend on another server writes a yes or a no
	  - messages (MessagingService, one topic) only make it quick; what they carry is also in
	    MemoryStore, looked at every POLL seconds. With both down, a group in one server still works
	  - the group's id is a GUID made here and is the reserved server's id too
	    (TeleportOptions.ReservedServerId: the same id always leads to the same server)
	  - who came with whom is written in each player's own save just before it is let go
	    (Data.trip), and read by the server they reach

	MOVING A PLAYER (F.send), so that a life is never lost or doubled:
	  1  they step out of the city; a fight, a Gate or a duel says no
	  2  S.letGo (server/init): a save is seen to land, then the session ends and the lock is seen
	     open. No save, no move: they play on with nothing changed
	  3  TeleportService:TeleportAsync, tried a few times
	  4  if it fails (the call, or TeleportInitFailed, or they are still here after GO_WAIT), the
	     same save is opened again (S.openSession), they stand where they stood, and are told once

		F.own                       this server's group id, or nil (a public server, a VIP server)
		F.send(players, dest, o) -> { [player] = why? }     dest = { own = id } | { public = true }
		                                                    | { place, job }
		F.arrived(player, session)  -> "city" | "life" | "back" | "menu" | nil    (server/init, at each join)
	Handlers: fsState { ids }, fsAsk { userId }, fsAnswer { group, yes }, fsPlay, fsJoin { userId },
	fsPublic { all }, fsLeave. Pushes: friendAsk, friendTrip, friendServer.
]]

local Players = game:GetService("Players")

local FriendServers = {}

FriendServers.TUNE = {
	most = 8, -- players in a group (a crew's most)
	askFor = 180, -- seconds an ask stays open
	askGap = 8, -- seconds between two asks of the same person by the same player
	groupTtl = 1800, -- a group's note in MemoryStore, written again while it lives
	poll = 10,
	tries = 3, -- TeleportAsync
	goWait = 40, -- still here this long after a teleport was taken: it failed
	flood = 15,
	openWait = 90,
	noteEvery = 45,
	noteTtl = 150,
}

local TOPIC = "BLFriends1"

function FriendServers.install(S: any, opts: any?): any
	opts = opts or {}
	local T = FriendServers.TUNE
	local handlers = S.handlers
	local F: any = { groups = {}, mine = {}, asks = {} }
	local groups: { [string]: any } = F.groups -- the groups whose home is this server
	local mine: { [number]: string } = F.mine -- [userId here] = the group they said yes to
	local asks: { [number]: { [string]: any } } = F.asks -- [userId here][group] = who asks
	local waiting: { [Player]: any } = {} -- on their way: { dest, at, tries, walk, onBack }
	local lastAsk: { [string]: number } = {}

	-- ── Roblox's services (a test passes its own) ──
	local function service(name: string): any
		if opts[name] then
			return opts[name]
		end
		local ok, s = pcall(function()
			return game:GetService(name)
		end)
		return if ok then s else nil
	end
	local function prop(name: string): any
		local ok, v = pcall(function()
			return (game :: any)[name]
		end)
		return if ok then v else nil
	end
	local placeId: number = opts.placeId or tonumber(prop("PlaceId")) or 0
	local jobId: string = opts.jobId or tostring(prop("JobId") or "")
	F.placeId, F.jobId = placeId, jobId
	do
		local id = opts.privateId or prop("PrivateServerId")
		local owner = opts.privateOwner or prop("PrivateServerOwnerId")
		if type(id) == "string" and id ~= "" then
			if (tonumber(owner) or 0) == 0 then
				F.own = id
			else
				F.vip = true
			end
		end
	end
	local studio = false
	pcall(function()
		studio = game:GetService("RunService"):IsStudio() == true
	end)
	if opts.studio ~= nil then
		studio = opts.studio
	end
	-- (why nobody can be moved from here, in plain words; nil: they can)
	function F.cant(dest: any?): string?
		if studio or placeId <= 0 then
			return if dest and dest.place then "That trip only works in the published game. You can keep playing here." else "Your own server only opens in the published game. You can keep playing here."
		end
		return nil
	end

	local function memory(name: string): any
		local ms = service("MemoryStoreService")
		local ok, map = pcall(function()
			return ms:GetHashMap(name)
		end)
		return if ok then map else nil
	end
	local function online(): boolean
		return F.cant() == nil
	end

	local function here(uid: number): Player?
		return Players:GetPlayerByUserId(uid)
	end
	local function nameOf(uid: number): string
		local p = here(uid)
		if p then
			return p.DisplayName
		end
		local v = F.lookup and F.lookup(uid)
		return if type(v) == "table" and type(v.name) == "string" then v.name else "A friend"
	end
	local function push(p: Player?, data: any)
		if p then
			pcall(S.pushTo, p, data)
		end
	end
	local function travel(): any
		return S.HunterLive and S.HunterLive.travel
	end
	local function lifeOf(session: any): any
		local life = session and session.profile and session.profile.Data.life
		return if life and life.alive then life else nil
	end

	-- ── where a player is, for friends on other servers (WorldTravel writes the same note while
	-- they walk the city: this one is for everyone, and says whose server it is) ──
	local seen: { [number]: any } = {}
	function F.note(player: Player)
		if not online() then
			return
		end
		local map = memory("BLWhere1")
		if not map then
			return
		end
		local city = nil
		pcall(function()
			local t = travel()
			city = if t and t.outside(player) then (t.where(player)) else nil
		end)
		-- (the Gate they are in, for a friend who lost the connection in it: HunterLive/GateSeats)
		local gate = nil
		pcall(function()
			local inst = S.HunterLive.dungeons.of(player)
			gate = if inst and not inst.done then inst.id else nil
		end)
		seen[player.UserId] = nil
		pcall(function()
			map:SetAsync(tostring(player.UserId), { job = jobId, place = placeId, own = F.own, vip = F.vip, city = city, gate = gate, name = player.DisplayName, t = os.time() }, T.noteTtl)
		end)
	end
	function F.lookup(uid: number): any
		local c = seen[uid]
		if c and os.clock() - c.at < 20 then
			return c.v
		end
		local v = nil
		local map = online() and memory("BLWhere1")
		if map then
			pcall(function()
				v = map:GetAsync(tostring(uid))
			end)
		end
		if type(v) ~= "table" or type(v.job) ~= "string" then
			v = nil
		end
		seen[uid] = { at = os.clock(), v = v }
		return v
	end
	local function isFriend(player: Player, uid: number): boolean
		local t = travel()
		if t and t.isFriend then
			return t.isFriend(player, uid)
		end
		local ok, yes = pcall(function()
			return (player :: any):IsFriendsWithAsync(uid)
		end)
		return ok and yes == true
	end

	-- ── groups ──
	local function countOf(g: any, state: string?): number
		local n = 0
		for _, m in g.members do
			if state == nil or m.s == state then
				n += 1
			end
		end
		return n
	end
	-- this server's word on a group, and a friend's yes or no from another server's
	local function sync(g: any)
		local map = online() and memory("BLGroups1")
		if not map or groups[g.id] ~= g then
			return
		end
		pcall(function()
			map:UpdateAsync(g.id, function(old: any)
				if type(old) == "table" and type(old.members) == "table" then
					for uid, m in old.members do
						local l = g.members[uid]
						if type(m) == "table" and l and l.s == "asked" and l.answer ~= m.at then
							if m.s == "in" then
								l.s = "in"
							elseif m.s == "no" then
								g.members[uid] = nil
							end
						end
					end
				end
				local out = {}
				for uid, m in g.members do
					out[uid] = { n = m.n, s = m.s, at = m.at }
				end
				return { leader = g.leader, name = g.name, open = g.open == true, members = out, t = os.time() }
			end, T.groupTtl)
		end)
	end
	local function message(data: any)
		if not online() then
			return
		end
		local ms = service("MessagingService")
		task.spawn(function()
			pcall(function()
				ms:PublishAsync(TOPIC, data)
			end)
		end)
	end

	-- what a player's window shows without asking again
	local function groupOf(uid: number): any
		if F.own then
			return groups[F.own]
		end
		return groups[mine[uid] or ""]
	end
	local function viewGroup(uid: number): any
		local g = groupOf(uid)
		if not g then
			return if mine[uid] then { away = true } else nil
		end
		local out = { leader = g.leader == uid, leaderName = g.name, members = {}, ready = 0, asked = 0 }
		for key, m in g.members do
			local id = tonumber(key) or 0
			if m.s == "in" then
				out.ready += 1
			else
				out.asked += 1
			end
			table.insert(out.members, { userId = id, name = m.n, ready = m.s == "in", here = here(id) ~= nil, you = id == uid or nil, leader = id == g.leader or nil })
		end
		table.sort(out.members, function(a, b)
			if a.ready ~= b.ready then
				return a.ready
			end
			return a.userId < b.userId
		end)
		return out
	end
	local function asksOf(uid: number): { any }
		local out = {}
		for id, a in asks[uid] or {} do
			if os.time() - a.at > T.askFor and not a.stays then
				asks[uid][id] = nil
			else
				table.insert(out, { group = id, name = a.name, userId = a.from, open = a.open == true })
			end
		end
		table.sort(out, function(a, b)
			return a.name < b.name
		end)
		return out
	end
	local function tellGroup(g: any)
		for key, m in g.members do
			local p = here(tonumber(key) or 0)
			if p and m.s == "in" then
				push(p, { friendServer = { group = viewGroup(p.UserId), asks = asksOf(p.UserId) } })
			end
		end
	end

	local function newGroup(leader: Player, id: string?): any
		local g = {
			id = id or service("HttpService"):GenerateGUID(false),
			leader = leader.UserId, name = leader.DisplayName, open = id ~= nil, members = {},
		}
		g.members[tostring(leader.UserId)] = { n = leader.DisplayName, s = "in", at = os.time() }
		groups[g.id] = g
		if not F.own then
			mine[leader.UserId] = g.id
		end
		return g
	end
	local function endGroup(g: any)
		if groups[g.id] ~= g then
			return
		end
		groups[g.id] = nil
		for uid, id in mine do
			if id == g.id then
				mine[uid] = nil
				push(here(uid), { friendServer = { group = false, asks = asksOf(uid) } })
			end
		end
		if not g.open then
			message({ k = "off", group = g.id })
			local map = online() and memory("BLGroups1")
			if map then
				task.spawn(function()
					pcall(function()
						map:RemoveAsync(g.id)
					end)
				end)
			end
		end
	end
	-- out of a group: the leader's place goes to somebody who is here and said yes
	local function outOf(uid: number, id: string)
		local g = groups[id]
		if mine[uid] == id then
			mine[uid] = nil
		end
		if not g then
			return
		end
		g.members[tostring(uid)] = nil
		if g.leader == uid then
			local nextOne = nil
			for key, m in g.members do
				local p = here(tonumber(key) or 0)
				if p and m.s == "in" and not S.moving[p] then
					nextOne = p
				end
			end
			if nextOne then
				g.leader, g.name = nextOne.UserId, nextOne.DisplayName
			elseif g.id ~= F.own then
				endGroup(g)
				return
			end
		end
		if countOf(g) <= 1 and g.id ~= F.own and not g.open then
			endGroup(g)
			return
		end
		tellGroup(g)
		task.spawn(sync, g)
	end

	-- somebody here is asked: a card (client/App), and a row in the window until it's answered
	local function addAsk(uid: number, a: any)
		local p = here(uid)
		if not p or a.group == F.own or mine[uid] == a.group then
			return
		end
		asks[uid] = asks[uid] or {}
		local had = asks[uid][a.group]
		asks[uid][a.group] = { from = a.from, name = tostring(a.name or "A friend"), open = a.open == true, at = a.at or os.time(), stays = a.stays }
		if not had and not a.quiet then
			push(p, { friendAsk = { group = a.group, name = tostring(a.name or "A friend"), open = a.open == true } })
		end
		push(p, { friendServer = { group = viewGroup(uid) or false, asks = asksOf(uid) } })
	end

	-- ── MOVING ──
	local OUT: any = {} -- (what each reason says)
	OUT.save = "Your save didn't answer, so you stayed here. Nothing is lost. Try again."
	OUT.lock = OUT.save
	OUT.teleport = "Couldn't get you there. You're still here and nothing is lost. Try again."
	OUT.full = "That server is full. You're still here."
	F.WHY = OUT
	-- (the reasons a player has been told already, with the cover taken away)
	local function told(why: string?): boolean
		return why == OUT.save or why == OUT.teleport or why == OUT.full
	end

	-- the same save opened again, and back where they stood
	local function back(p: Player, why: string)
		local w = waiting[p]
		if not w or w.coming then
			return
		end
		w.coming = true
		local quiet = w.quiet -- (whoever asked for the move says why it didn't happen)
		local m = S.moving[p]
		local by = os.clock() + T.openWait
		while p.Parent == Players and m and m.open ~= true and os.clock() < by do
			task.wait(0.1)
		end
		if p.Parent ~= Players then
			waiting[p] = nil
			return
		end
		if m and m.open ~= true then
			-- (the last save is still trying to land. It must land before anything opens the life
			-- again, so they come back in; this server goes on sending it)
			waiting[p] = nil
			p:Kick("Your save is taking a while. Your life is safe. Please rejoin.")
			return
		end
		local session = m and m.session
		local ok = S.openSession(p, session)
		S.moving[p] = nil
		waiting[p] = nil
		if not ok then
			return
		end
		local data = session.profile.Data
		data.trip = nil
		if w.onBack then
			pcall(w.onBack, p, session)
		end
		local life = lifeOf(session)
		push(p, { friendTrip = { on = false, text = if quiet then nil else OUT[why] or OUT.teleport }, life = if life and S.sim then S.sim:view(life) else nil })
		-- (their friends got there: the way after them stays open)
		if w.dest.own and w.group then
			addAsk(p.UserId, { group = w.dest.own, name = w.group.name, open = true, stays = true, quiet = true })
		end
		if w.walk and life then
			if w.spot then
				w.spot.life = life
				session.citySpot = w.spot
			end
			pcall(handlers.hwWalk, p, session, { on = true })
		end
	end
	F.back = back

	local function options(dest: any): any
		if opts.newOptions then
			return opts.newOptions(dest)
		end
		local o = Instance.new("TeleportOptions")
		if dest.own then
			o.ReservedServerId = dest.own
		elseif dest.job then
			o.ServerInstanceId = dest.job
		elseif dest.public then
			o.ForcePublicServer = true
		end
		return o
	end

	-- one of them made ready: out of the city, saved, let go. nil, or why not
	local function ready(p: Player, dest: any, o: any): string?
		local session = S.sessions[p]
		if not session or S.moving[p] then
			return "Still loading. Try again in a moment."
		end
		-- (a press of theirs still on its way is let finish)
		local by = os.clock() + 5
		while session.busy and p ~= o.caller and os.clock() < by do
			task.wait(0.05)
		end
		local life = lifeOf(session)
		if life and (life.battle or life.battleWith or life.duel or (life.run and life.run.crew)) then
			return "Finish your fight first."
		end
		local t = travel()
		local walk = t ~= nil and t.outside ~= nil and t.outside(p)
		if walk then
			local why = t.busy and t.busy(p)
			if why then
				return why
			end
			local ok, res = pcall(handlers.hwWalk, p, session, { on = false })
			if not ok or not (res and res.ok) then
				return (ok and res and res.error) or "Not right now."
			end
			task.wait() -- (what waited for them at home comes up before the save, not after it)
		end
		push(p, { friendTrip = { on = true, text = if dest.public then "Going to a public server" elseif dest.own then "Going to your own server" else "On your way" } })
		if S.adminLeft then
			pcall(S.adminLeft, p, session) -- (its fight switches end; what it gave travels with them)
		end
		for _, fn in S.leaveHooks or {} do
			pcall(fn, p, session)
		end
		local spot = session.citySpot
		waiting[p] = { dest = dest, at = math.huge, tries = 0, walk = walk, spot = spot, onBack = o.onBack, group = o.group, quiet = o.quiet }
		local ok, why = S.letGo(p, function(data: any)
			data.trip = {
				to = dest.own or "", id = o.trip, t = os.time(), walk = walk or nil,
				leader = o.group and o.group.leader or nil, name = o.group and o.group.name or nil,
				back = o.back or nil, -- (they pressed GO BACK TO: it is done for them on the other side)
			}
		end)
		if ok then
			return nil
		end
		if S.moving[p] then
			back(p, why or "lock") -- (let go, but the lock wasn't seen open in time)
			return OUT.lock
		end
		waiting[p] = nil
		if session.profile and session.profile.Data.trip then
			session.profile.Data.trip = nil
		end
		push(p, { friendTrip = { on = false, text = if o.quiet then nil else OUT[why or "save"] or OUT.save } })
		if walk and S.sessions[p] == session then
			pcall(handlers.hwWalk, p, session, { on = true })
		end
		return OUT[why or "save"] or OUT.save
	end

	local function go(list: { Player }, dest: any): boolean
		local ts = service("TeleportService")
		for try = 1, T.tries do
			local left = {}
			for _, p in list do
				if p.Parent == Players and S.moving[p] and waiting[p] and not waiting[p].coming then
					table.insert(left, p)
				end
			end
			if #left == 0 then
				return false
			end
			for _, p in left do
				waiting[p].at = os.clock()
				waiting[p].tries = 0
			end
			local ok, err = pcall(function()
				local o = options(dest)
				ts:TeleportAsync(dest.place or placeId, left, o)
			end)
			if ok then
				return true
			end
			warn("[FriendServers] the teleport was refused (" .. try .. "): " .. tostring(err))
			if try < T.tries then
				task.wait(try)
			end
		end
		for _, p in list do
			task.spawn(back, p, "teleport")
		end
		return false
	end

	-- everyone in `list` to `dest`; returns why each one who didn't go didn't
	function F.send(list: { Player }, dest: any, o: any?): { [Player]: string }
		o = o or {}
		o.trip = o.trip or service("HttpService"):GenerateGUID(false)
		local whys: { [Player]: string } = {}
		local cant = F.cant(dest)
		if cant then
			for _, p in list do
				whys[p] = cant
			end
			return whys
		end
		local left, set = #list, {}
		for _, p in list do
			task.spawn(function()
				local ok, why = pcall(ready, p, dest, o)
				if not ok then
					warn("[FriendServers] " .. tostring(why))
					why = OUT.teleport
					if waiting[p] and S.moving[p] then
						task.spawn(back, p, "teleport")
					else
						waiting[p] = nil
					end
				end
				if why then
					whys[p] = why
				else
					table.insert(set, p)
				end
				left -= 1
			end)
		end
		while left > 0 do
			task.wait()
		end
		if #set > 0 and not go(set, dest) then
			for _, p in set do
				if p.Parent == Players then
					whys[p] = OUT.teleport
				end
			end
		end
		for _, p in list do
			if waiting[p] then
				waiting[p].quiet = nil -- (the answer is given: what goes wrong from here, we say)
			end
		end
		return whys
	end

	-- the call went through and then it failed at the last moment: once more, then back
	local function failed(p: Player, result: any, _text: any, place: any, o: any)
		local w = waiting[p]
		if not w or w.coming or not S.moving[p] then
			return
		end
		local kind = tostring(if typeof(result) == "EnumItem" then result.Name else result)
		w.tries += 1
		local full = kind == "GameFull"
		if w.tries >= T.tries or full or kind == "Unauthorized" or kind == "GameNotFound" or kind == "GameEnded" then
			back(p, if full then "full" else "teleport")
			return
		end
		w.at = os.clock() + (if kind == "Flooded" then T.flood else 1)
		task.wait(if kind == "Flooded" then T.flood else 1)
		if waiting[p] ~= w or w.coming or p.Parent ~= Players then
			return
		end
		w.at = os.clock()
		local ok = pcall(function()
			service("TeleportService"):TeleportAsync(place or placeId, { p }, o or options(w.dest))
		end)
		if not ok then
			back(p, "teleport")
		end
	end
	F.failed = failed
	pcall(function()
		service("TeleportService").TeleportInitFailed:Connect(failed)
	end)

	-- ── ARRIVING (server/init, as the save opens) ──
	local came: { [string]: { number } } = {}
	function F.arrived(p: Player, session: any): string?
		local data = session.profile.Data
		local trip = data.trip
		data.trip = nil
		local uid = p.UserId
		local on = type(trip) == "table" and trip.to == (F.own or "") and os.time() - (tonumber(trip.t) or 0) < 900
		if F.own then
			local g = groups[F.own]
			if not g then
				g = newGroup(p, F.own)
				if on and tonumber(trip.leader) then
					g.leader, g.name = trip.leader, tostring(trip.name or p.DisplayName)
				end
				task.spawn(sync, g)
			end
			g.members[tostring(uid)] = { n = p.DisplayName, s = "in", at = os.time() }
			-- (the leader didn't make it: whoever is here leads)
			task.delay(60, function()
				if groups[F.own] == g and not here(g.leader) and here(uid) then
					g.leader, g.name = uid, p.DisplayName
					if S.Crews and S.Crews.partyLead then
						pcall(S.Crews.partyLead, uid)
					end
					tellGroup(g)
				end
			end)
			tellGroup(g)
		end
		-- (who came together is one crew at once: a Gate opens for all of them)
		local key = F.own or (on and trip.id) or nil
		if key then
			local list = came[key] or {}
			came[key] = list
			if not table.find(list, uid) then
				table.insert(list, uid)
			end
			task.defer(function()
				local with = {}
				for _, id in list do
					local q = here(id)
					if q and S.sessions[q] then
						table.insert(with, id)
					end
				end
				if #with > 1 and S.Crews and S.Crews.gather then
					local g = F.own and groups[F.own]
					pcall(S.Crews.gather, if g then g.leader else trip.leader, with, uid)
				end
			end)
		end
		if not on then
			return nil
		end
		-- (a party waits in its lobby: the host picks everything, and all of them begin at once)
		if F.own and not trip.back and S.Crews and S.Crews.party then
			local g = groups[F.own]
			local ok, lobby = pcall(S.Crews.party, g.leader, uid, g.name)
			if ok and lobby then
				return "lobby"
			elseif not ok then
				warn("[FriendServers] the party: " .. tostring(lobby))
			end
		end
		-- (their guild is in its owner's save, and opens as they walk in: HunterLive/Residences)
		local life = lifeOf(session)
		if not life then
			return "menu"
		end
		if trip.back then
			return "back"
		end
		if trip.walk then
			-- (all of them at the same spot, not each at their own home)
			pcall(function()
				local t = travel()
				local at = t.spotOf(t.byId[t.home])
				local a = (uid % 8) * math.pi / 4
				local spot = at + Vector3.new(math.cos(a) * 6, 3.2, math.sin(a) * 6)
				session.citySpot = { life = life, at = CFrame.lookAt(spot, Vector3.new(at.X, spot.Y, at.Z)) }
			end)
			return "city"
		end
		return "life"
	end

	-- ── what other servers say ──
	function F.onMessage(d: any)
		if type(d) ~= "table" or type(d.k) ~= "string" then
			return
		end
		if d.k == "ask" and tonumber(d.to) and type(d.group) == "string" then
			addAsk(d.to, d)
		elseif (d.k == "yes" or d.k == "no") and tonumber(d.uid) then
			local g = groups[d.group]
			local m = g and g.members[tostring(d.uid)]
			if m and m.s == "asked" then
				if d.k == "yes" then
					m.s = "in"
				else
					g.members[tostring(d.uid)] = nil
				end
				tellGroup(g)
				push(here(g.leader), { toast = m.n .. (if d.k == "yes" then " is in." else " can't right now.") })
			end
		elseif d.k == "go" and type(d.group) == "string" and not groups[d.group] then
			F.follow(d.group, d)
		elseif d.k == "off" and type(d.group) == "string" and not groups[d.group] then
			for uid, id in mine do
				if id == d.group then
					mine[uid] = nil
					push(here(uid), { friendServer = { group = false, asks = asksOf(uid) }, toast = "That group is over." })
				end
			end
			for _, list in asks do
				list[d.group] = nil
			end
		end
	end
	-- the group has a server now: everyone here who said yes goes after it
	function F.follow(id: string, d: any)
		local list = {}
		for uid, gid in mine do
			local p = gid == id and here(uid)
			if p then
				mine[uid] = nil
				table.insert(list, p)
			end
		end
		if #list > 0 then
			task.spawn(function()
				local g = { leader = tonumber(d.leader), name = tostring(d.name or "A friend") }
				for p, why in F.send(list, { own = id }, { group = g, trip = id }) do
					addAsk(p.UserId, { group = id, name = g.name, open = true, stays = true, quiet = true })
					if not told(why) then
						push(p, { toast = why })
					end
				end
			end)
		end
	end
	if online() then
		task.spawn(function()
			for try = 1, 5 do
				local ok = pcall(function()
					service("MessagingService"):SubscribeAsync(TOPIC, function(m: any)
						F.onMessage(m.Data)
					end)
				end)
				if ok then
					return
				end
				task.wait(4 * try)
			end
		end)
	end

	-- what waits for one player in MemoryStore (a message can be lost)
	local function readAsks(uid: number)
		local map = online() and memory("BLAsks1")
		if not map then
			return
		end
		local ok, list = pcall(function()
			return map:GetAsync(tostring(uid))
		end)
		if ok and type(list) == "table" then
			for _, a in list do
				if type(a) == "table" and type(a.group) == "string" and os.time() - (tonumber(a.at) or 0) < T.askFor and not (asks[uid] and asks[uid][a.group]) and not (F.said and F.said[uid .. a.group]) then
					addAsk(uid, a)
				end
			end
		end
	end
	F.said = {}

	-- ── the handlers ──
	-- (what a press gets back when nobody left. Told already: the window needs no second word)
	local function answer(why: string?): any
		if told(why) or why == nil then
			return { ok = true, stayed = true }
		end
		return { ok = false, error = why }
	end
	local function stateFor(p: Player, ids: any): any
		local uid = p.UserId
		local out: any = { ok = true, own = F.own ~= nil, vip = F.vip, cant = F.cant(), count = #Players:GetPlayers(), group = viewGroup(uid), asks = asksOf(uid), friends = {}, players = {} }
		local g = groupOf(uid)
		local function inGroup(id: number): string?
			local m = g and g.members[tostring(id)]
			return m and m.s or nil
		end
		local got = {}
		-- (a friend on this very server: where they are, and whether one press takes you there)
		local Mates = S.HunterLive and S.HunterLive.friends
		local function around(q: Player, e: any): any
			if Mates and Mates.way then
				local ok, words, go = pcall(function()
					if Mates.may(p, q) then
						return Mates.way(p, q)
					end
					return nil
				end)
				if ok and words then
					e.note, e.go = words, go or nil
				end
			end
			return e
		end
		if type(ids) == "table" then
			for _, id in ids do
				id = tonumber(id)
				if id and id ~= uid and not got[id] and #out.friends < 30 then
					got[id] = true
					local q = here(id)
					local v = if q then nil else F.lookup(id)
					local sameOwn = v ~= nil and v.own ~= nil
					local e = {
						userId = id, name = if q then q.DisplayName else v and v.name or nil, here = q ~= nil,
						own = sameOwn or nil, known = v ~= nil or q ~= nil,
						note = if q then "In this server" elseif sameOwn then "In their own server" elseif v and v.city then "In " .. tostring(v.city) .. ", another server" else "Another server",
						state = inGroup(id),
					}
					table.insert(out.friends, if q then around(q, e) else e)
				end
			end
		end
		for _, q in Players:GetPlayers() do
			if q ~= p and not got[q.UserId] and S.sessions[q] then
				table.insert(out.players, around(q, { userId = q.UserId, name = q.DisplayName, state = inGroup(q.UserId) }))
			end
		end
		return out
	end
	F.stateFor = stateFor

	function handlers.fsState(p, _session, payload)
		return stateFor(p, type(payload) == "table" and payload.ids or nil)
	end

	function handlers.fsAsk(p, _session, payload)
		local uid = type(payload) == "table" and tonumber(payload.userId) or nil
		if not uid or uid == p.UserId then
			return { ok = false, error = "Pick a friend." }
		end
		local cant = F.cant()
		if cant then
			return { ok = false, error = cant }
		end
		local q = here(uid)
		if not q and not isFriend(p, uid) then
			return { ok = false, error = "You can only ask friends and players here." }
		end
		if F.own and q then
			return { ok = false, error = "They're already here." }
		end
		local k = p.UserId .. ">" .. uid
		if os.clock() - (lastAsk[k] or -math.huge) < T.askGap then
			return { ok = false, error = "You just asked them." }
		end
		local g = groupOf(p.UserId)
		if not g and mine[p.UserId] then
			return { ok = false, error = "You're in a friend's group. They do the asking." }
		end
		g = g or newGroup(p, F.own)
		local m = g.members[tostring(uid)]
		if m and m.s == "in" then
			return { ok = false, error = "They're already with you." }
		end
		if not m and countOf(g) >= T.most then
			return { ok = false, error = "Your group is full." }
		end
		lastAsk[k] = os.clock()
		local name = nameOf(uid)
		g.members[tostring(uid)] = { n = name, s = "asked", at = os.time() }
		local ask = { k = "ask", to = uid, group = g.id, from = p.UserId, name = p.DisplayName, open = g.open == true, at = os.time() }
		if q then
			F.said[uid .. g.id] = nil
			if asks[uid] then
				asks[uid][g.id] = nil
			end
			addAsk(uid, ask)
			task.spawn(sync, g)
		else
			task.spawn(function()
				sync(g) -- (the group is there before the ask is)
				message(ask)
				local map = memory("BLAsks1")
				if map then
					pcall(function()
						map:UpdateAsync(tostring(uid), function(old: any)
							local list = {}
							for _, a in if type(old) == "table" then old else {} do
								if type(a) == "table" and a.group ~= g.id and os.time() - (tonumber(a.at) or 0) < T.askFor and #list < 5 then
									table.insert(list, a)
								end
							end
							table.insert(list, { group = g.id, from = ask.from, name = ask.name, open = ask.open, at = ask.at })
							return list
						end, T.askFor)
					end)
				end
			end)
		end
		tellGroup(g)
		return { ok = true, asked = true, group = viewGroup(p.UserId), toast = "Asked " .. name .. "." }
	end

	function handlers.fsAnswer(p, _session, payload)
		local id = type(payload) == "table" and payload.group or nil
		local uid = p.UserId
		local a = type(id) == "string" and asks[uid] and asks[uid][id] or nil
		if not a or (os.time() - a.at > T.askFor and not a.stays) then
			return { ok = false, error = "That ask is over." }
		end
		local yes = payload.yes == true
		local g = groups[id]
		if g and not g.members[tostring(uid)] and not g.open then
			asks[uid][id] = nil
			return { ok = false, error = "That ask is over." }
		end
		F.said[uid .. id] = true
		if not yes then
			asks[uid][id] = nil
		end
		-- (what the group's home and MemoryStore are told)
		local open, over = a.open, false
		if g then
			open = g.open
			local m = g.members[tostring(uid)]
			if yes then
				if m then
					m.s = "in"
				end
			else
				g.members[tostring(uid)] = nil
			end
			tellGroup(g)
			push(here(g.leader), { toast = p.DisplayName .. (if yes then " is in." else " can't right now.") })
			task.spawn(sync, g)
		else
			message({ k = if yes then "yes" else "no", group = id, uid = uid })
			local map = online() and memory("BLGroups1")
			if map then
				pcall(function()
					map:UpdateAsync(id, function(old: any)
						over = type(old) ~= "table" or type(old.members) ~= "table"
						if over then
							return nil
						end
						open = open or old.open == true
						old.members[tostring(uid)] = { n = p.DisplayName, s = if yes then "in" else "no", at = os.time() }
						return old
					end, T.groupTtl)
				end)
			end
		end
		if not yes then
			if g and countOf(g) <= 1 and not g.open and g.id ~= F.own then
				endGroup(g)
			end
			return { ok = true, state = stateFor(p, nil) }
		end
		if over and not open then
			asks[uid][id] = nil
			return { ok = false, error = "That group is over." }
		end
		if mine[uid] and mine[uid] ~= id then
			outOf(uid, mine[uid])
		end
		if open then
			-- (they have their server already: straight there)
			local whys = F.send({ p }, { own = id }, { caller = p, group = { leader = a.from, name = a.name }, trip = id })
			if whys[p] then
				a.stays = true
				return answer(whys[p])
			end
			return { ok = true, teleporting = true }
		end
		asks[uid][id] = nil
		mine[uid] = id
		if g then
			tellGroup(g)
		end
		return { ok = true, joined = true, toast = "You're with " .. a.name .. ". You'll go together.", group = viewGroup(uid) }
	end

	function handlers.fsPlay(p, _session)
		local cant = F.cant()
		if cant then
			return { ok = false, error = cant }
		end
		if F.own then
			return { ok = false, error = "You're already in your own server." }
		end
		local g = groupOf(p.UserId)
		if not g or g.leader ~= p.UserId then
			return { ok = false, error = if mine[p.UserId] then "Whoever asked you starts it." else "Ask a friend first." }
		end
		if countOf(g, "in") < 2 then
			return { ok = false, error = "Nobody has said yes yet." }
		end
		if g.going then
			return { ok = false, error = "You're already on your way." }
		end
		g.going = true
		local list = {}
		for key, m in g.members do
			local q = m.s == "in" and here(tonumber(key) or 0)
			if q and q ~= p then
				table.insert(list, q)
			end
		end
		-- the leader first: whoever starts it must be able to leave
		table.insert(list, 1, p)
		local wasOpen = g.open
		local whys = F.send(list, { own = g.id }, { caller = p, group = g, trip = g.id })
		g.going = false
		local gone = 0
		for _, q in list do
			if not whys[q] then
				gone += 1
			end
		end
		if gone == 0 then
			g.open = wasOpen
			tellGroup(g)
			return answer(whys[p] or OUT.teleport)
		end
		-- (the server is there: the others follow, now or when they're free)
		g.open = true
		sync(g)
		message({ k = "go", group = g.id, leader = g.leader, name = g.name })
		for q, why in whys do
			mine[q.UserId] = nil
			if q.Parent == Players then
				addAsk(q.UserId, { group = g.id, from = g.leader, name = g.name, open = true, stays = true, quiet = true })
				if q ~= p and not told(why) then
					push(q, { toast = why .. " Your friends went ahead: open Friends and press Go." })
				end
			end
		end
		if whys[p] then
			return answer(whys[p])
		end
		return { ok = true, teleporting = true }
	end

	function handlers.fsPublic(p, _session, payload)
		if not (F.own or F.vip) then
			return { ok = false, error = "You're in a public server." }
		end
		local list = { p }
		local g = F.own and groups[F.own]
		if g and g.leader == p.UserId and type(payload) == "table" and payload.all == true then
			for _, q in Players:GetPlayers() do
				if q ~= p and S.sessions[q] then
					table.insert(list, q)
				end
			end
		end
		local whys = F.send(list, { public = true }, { caller = p, group = if #list > 1 then g else nil })
		if whys[p] then
			return answer(whys[p])
		end
		return { ok = true, teleporting = true }
	end

	-- to a friend on another server: theirs, or the public one they're in
	function handlers.fsJoin(p, _session, payload)
		local uid = type(payload) == "table" and tonumber(payload.userId) or nil
		if not uid or uid == p.UserId then
			return { ok = false, error = "Pick a friend." }
		end
		if here(uid) then
			return { ok = false, error = "They're in this server." }
		end
		if not isFriend(p, uid) then
			return { ok = false, error = "You can only join friends." }
		end
		seen[uid] = nil
		local v = F.lookup(uid)
		if not v or v.place ~= placeId or v.vip then
			return { ok = false, error = "They can't be reached right now." }
		end
		local dest = if v.own then { own = v.own } else { job = v.job }
		local whys = F.send({ p }, dest, { caller = p, group = if v.own then { leader = uid, name = tostring(v.name) } else nil })
		if whys[p] then
			return answer(whys[p])
		end
		return { ok = true, teleporting = true }
	end

	function handlers.fsLeave(p, _session)
		local id = mine[p.UserId]
		if id then
			if not groups[id] then
				message({ k = "no", group = id, uid = p.UserId })
			end
			outOf(p.UserId, id)
		end
		return stateFor(p, nil)
	end

	-- ── coming and going ──
	Players.PlayerRemoving:Connect(function(p)
		local uid = p.UserId
		local m = S.moving[p]
		waiting[p] = nil
		asks[uid] = nil
		seen[uid] = nil
		if F.own then
			outOf(uid, F.own)
			if groups[F.own] then
				task.spawn(sync, groups[F.own])
			end
		elseif mine[uid] then
			local g = groups[mine[uid]]
			if m and g and g.open or m and g and g.going then
				mine[uid] = nil -- (gone to the group's server, not out of the group)
				local left = false
				for _, id in mine do
					left = left or id == g.id
				end
				if not left then
					task.delay(5, function()
						if groups[g.id] == g and g.open then
							groups[g.id] = nil
						end
					end)
				end
			else
				outOf(uid, mine[uid])
			end
		end
		-- (the note says where they were: gone, unless the server they reached wrote its own)
		if online() and not m then
			local map = memory("BLWhere1")
			if map then
				task.spawn(function()
					pcall(function()
						local v = map:GetAsync(tostring(uid))
						if type(v) == "table" and v.job == jobId then
							map:RemoveAsync(tostring(uid))
						end
					end)
				end)
			end
		end
	end)

	-- somebody who came to be with a friend (Roblox's Join, or a friend's invite) while that friend
	-- is in a server of their own, which Roblox can't put them in: offered at once
	function F.toFriend(p: Player)
		local ids = {}
		pcall(function()
			table.insert(ids, tonumber((p :: any).FollowUserId) or 0)
		end)
		pcall(function()
			local d = p:GetJoinData()
			table.insert(ids, tonumber(d and d.ReferredByPlayerId) or 0)
		end)
		for _, uid in ids do
			if uid > 0 and uid ~= p.UserId and not here(uid) then
				local v = F.lookup(uid)
				if v and v.own and v.own ~= F.own and v.place == placeId and isFriend(p, uid) then
					addAsk(p.UserId, { group = v.own, from = uid, name = v.name, open = true, stays = true })
					return
				end
			end
		end
	end

	local lastPoll, noted = os.clock(), {} :: { [Player]: number }
	local fresh: { [Player]: boolean } = {}
	function F.step(now: number)
		for p, w in waiting do
			if not w.coming and now - w.at > T.goWait then
				task.spawn(back, p, "teleport")
			end
		end
		if not online() then
			return
		end
		for p in S.sessions do
			if not fresh[p] then
				fresh[p] = true
				task.spawn(function()
					F.note(p)
					noted[p] = os.clock()
					readAsks(p.UserId)
					F.toFriend(p)
				end)
			elseif now - (noted[p] or now) >= T.noteEvery then
				noted[p] = now
				task.spawn(F.note, p)
				task.spawn(readAsks, p.UserId)
			end
		end
		for p in fresh do
			if p.Parent ~= Players then
				fresh[p], noted[p] = nil, nil
			end
		end
		if now - lastPoll < T.poll then
			return
		end
		lastPoll = now
		-- (a yes or a no written while a message was lost; a group that left without us)
		for _, g in groups do
			local out = false
			for key, m in g.members do
				out = out or (m.s == "asked" and here(tonumber(key) or 0) == nil)
			end
			if out or (g.id == F.own and now - (g.savedAt or 0) > 300) then
				g.savedAt = now
				task.spawn(function()
					local before = countOf(g, "in") * 100 + countOf(g)
					sync(g)
					if countOf(g, "in") * 100 + countOf(g) ~= before then
						tellGroup(g)
					end
				end)
			end
		end
		local looked = {}
		for uid, id in mine do
			if not groups[id] and not looked[id] then
				looked[id] = true
				task.spawn(function()
					local map = memory("BLGroups1")
					local ok, v = pcall(function()
						return (map :: any):GetAsync(id)
					end)
					if ok and type(v) == "table" and v.open == true then
						F.follow(id, v)
					elseif ok and v == nil then
						F.onMessage({ k = "off", group = id })
					end
				end)
			end
		end
	end
	if opts.noClock ~= true then
		local acc = 0
		game:GetService("RunService").Heartbeat:Connect(function(dt: number)
			acc += dt or 0
			if acc >= 1 then
				acc = 0
				local ok, err = pcall(F.step, os.clock())
				if not ok then
					warn("[FriendServers] " .. tostring(err))
				end
			end
		end)
	end
	F.waiting = waiting
	S.FriendServers = F
	return F
end

return FriendServers
