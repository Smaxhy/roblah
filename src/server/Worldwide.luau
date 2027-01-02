--[[
	THE SAME WORLD ON EVERY SERVER (BitLeveling, server). Playing with your friends on a server of
	your own (server/FriendServers) you are still in everybody's world:

	NEWS    the big things (a new Monarch, a rare end, a guild war decided, an island freed) reach
	        every server's news page. Quick by message (MessagingService, one topic), and kept in
	        one MemoryStore list of the last KEEP, looked at every POLL seconds, so a lost message or
	        a new server misses nothing. Never a card on the screen: client/Notices, level "news".
	DEEDS   a chronicle deed that is announced goes into every server's chronicle, so lives cross
	        between servers as they do within one.
	GUILDS  the season's board: every guild war's points, by guild (its owner's id), best first.
	        One record a guild (BL_GuildSeasons: points, wins, the last wars' ids, so a write that ran
	        twice counts once) and an OrderedDataStore a season (BL_GuildSeason_<id>).
	        A name written by a player is filtered again here before anybody reads it; a crest is
	        drawn only if it is one of this server's own designs.

		World.news(text, tone?)         to the other servers (this one has said it already: City.news)
		World.deed(entry)               a chronicle entry, to the other servers
		World.war(guild, points, how, id)   "won" | "lost" | "draw"
		World.board() -> { rows, at }   the season's guilds, from what this server last read
	Writes that fail wait in server/Outbox. With no stores at all (Studio) the board is this
	server's own, and says so.
]]

local Players = game:GetService("Players")
local Outbox = require(script.Parent.Outbox)

local Worldwide = {}
Worldwide.KEEP = 25
Worldwide.POLL = 120
Worldwide.TTL = 86400
Worldwide.GAP = 20 -- seconds between two items this server sends
Worldwide.LINE_GAP = 25 -- seconds between two lines it passes on to its players
Worldwide.QUEUE = 6
Worldwide.TOP = 10
Worldwide.BOARD_FOR = 150

function Worldwide.install(S: any, opts: any?): any
	opts = opts or {}
	local W: any = {}
	local jobId = opts.jobId or tostring(game.JobId or "")
	local placeId = opts.placeId or tonumber(game.PlaceId) or 0
	local seen: { [string]: number } = {}
	local outgoing: { any }, incoming: { any } = {}, {}
	local lastSent, lastLine, serial = -math.huge, -math.huge, 0

	local function service(name: string): any
		if opts[name] then
			return opts[name]
		end
		local ok, s = pcall(function()
			return game:GetService(name)
		end)
		return if ok then s else nil
	end
	local function feed(): any
		local ok, m = pcall(function()
			return service("MemoryStoreService"):GetHashMap("BLWorld1")
		end)
		return if ok then m else nil
	end

	-- ── news and deeds ──
	local function sound(d: any): boolean
		return type(d) == "table" and type(d.id) == "string" and type(d.t) == "number" and (type(d.text) == "string" and #d.text <= 240 or type(d.deed) == "table" and type(d.deed.act) == "string" and type(d.deed.name) == "string")
	end
	local clean: (string, boolean?) -> string?
	local function receive(d: any, quiet: boolean?)
		if not sound(d) or seen[d.id] or d.by == jobId and jobId ~= "" then
			return
		end
		seen[d.id] = os.time()
		if d.deed and S.City and S.City.fromAfar then
			task.spawn(function()
				local name = clean(d.deed.name, true)
				if name then
					d.deed.name = name
					pcall(S.City.fromAfar, d.deed)
				end
			end)
		end
		if d.text and not quiet and os.time() - d.t < 600 then
			table.insert(incoming, d)
			while #incoming > Worldwide.QUEUE do
				table.remove(incoming, 1)
			end
		end
	end
	local function send(item: any)
		if placeId <= 0 then
			return
		end
		serial += 1
		item.id = string.sub(jobId, 1, 12) .. ":" .. os.time() .. ":" .. serial
		item.t, item.by = os.time(), jobId
		seen[item.id] = os.time()
		table.insert(outgoing, item)
		while #outgoing > Worldwide.QUEUE do
			table.remove(outgoing, 1)
		end
	end
	function W.news(text: string, tone: string?)
		if type(text) == "string" and text ~= "" then
			send({ text = string.sub(text, 1, 240), tone = tone })
		end
	end
	function W.deed(entry: any, text: string?, tone: string?)
		send({ text = text and string.sub(text, 1, 240) or nil, tone = tone, deed = { act = entry.act, name = entry.name, district = entry.district, lifeId = entry.lifeId, userId = entry.userId, at = entry.at } })
	end
	-- (every KEEP-th newest item stays; one write for all that wait)
	local function flush()
		if #outgoing == 0 or os.clock() - lastSent < Worldwide.GAP then
			return
		end
		lastSent = os.clock()
		local items = outgoing
		outgoing = {}
		for _, item in items do
			task.spawn(function()
				pcall(function()
					service("MessagingService"):PublishAsync("BLWorld1", item)
				end)
			end)
		end
		-- (the list is best effort: tried again a few times, then the message was all of it)
		task.spawn(function()
			for try = 1, 4 do
				local map = feed()
				local ok = map ~= nil and pcall(function()
					map:UpdateAsync("news", function(old: any)
						local list = if type(old) == "table" then old else {}
						local have = {}
						for _, d in list do
							have[d.id or 0] = true
						end
						for _, d in items do
							if not have[d.id] then
								table.insert(list, d)
							end
						end
						while #list > Worldwide.KEEP do
							table.remove(list, 1)
						end
						return list
					end, Worldwide.TTL)
				end)
				if ok then
					return
				end
				task.wait(5 * 2 ^ try)
			end
		end)
	end
	local function read(quiet: boolean?)
		local map = feed()
		local ok, list = pcall(function()
			return map:GetAsync("news")
		end)
		for _, d in if ok and type(list) == "table" then list else {} do
			receive(d, quiet)
		end
	end
	local function line()
		if #incoming == 0 or os.clock() - lastLine < Worldwide.LINE_GAP then
			return
		end
		lastLine = os.clock()
		local d = table.remove(incoming, 1)
		local text = clean(d.text, true) -- (it may hold a name a player wrote)
		if not text then
			return
		end
		for _, p in Players:GetPlayers() do
			pcall(S.pushTo, p, { news = { text = text, tone = d.tone or "news" } })
		end
	end

	-- ── the guilds' season ──
	local GW: any = opts.GuildWars
	pcall(function()
		GW = GW or require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("GuildWars"))
	end)
	local own: { [string]: any } = {} -- [owner id] = this server's word on a guild, newest
	local board: any = { rows = {}, at = -math.huge, season = 0 }
	local cards: { [string]: any } = {}
	local names: { [string]: string } = {} -- [raw] = what Roblox's filter makes of it ("" = not shown)
	local function store(name: string, ordered: boolean?): any
		if placeId <= 0 then
			return nil
		end
		local ok, s = pcall(function()
			local ds = service("DataStoreService")
			return if ordered then ds:GetOrderedDataStore(name) else ds:GetDataStore(name)
		end)
		return if ok then s else nil
	end
	local function season(): any
		return GW.seasonOf(os.time())
	end
	-- (the filter wants somebody who is on this server: whoever is here to read it)
	clean = function(raw: string, once: boolean?): string?
		if names[raw] == nil then
			local reader = Players:GetPlayers()[1]
			if not reader then
				return nil
			end
			local ok, text = pcall(function()
				return service("TextService"):FilterStringAsync(raw, reader.UserId, Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()
			end)
			if not ok then
				return nil
			end
			text = if type(text) == "string" and not string.find(text, "#", 1, true) then text else ""
			if once then
				return if text ~= "" then text else nil
			end
			names[raw] = text
		end
		return if names[raw] ~= "" then names[raw] else nil
	end

	function W.war(guild: any, points: number, how: string, warId: any)
		local owner = guild and guild.owner
		if not owner or not GW then
			return
		end
		local key = tostring(owner.UserId)
		local s = season()
		local id = jobId .. ":" .. tostring(warId)
		points = math.max(0, math.floor(points))
		local named = type(guild.name) == "string" and guild.name or nil
		local size = 0
		pcall(function()
			size = #S.cityGuildMembers(guild)
		end)
		local function add(old: any): any
			local r = if type(old) == "table" and old.season == s.id then old else { season = s.id, points = 0, wins = 0, losses = 0, last = {} }
			r.last = type(r.last) == "table" and r.last or {}
			if table.find(r.last, id) then
				return r
			end
			r.points = (tonumber(r.points) or 0) + points
			r.wins = (tonumber(r.wins) or 0) + (if how == "won" then 1 else 0)
			r.losses = (tonumber(r.losses) or 0) + (if how == "lost" then 1 else 0)
			table.insert(r.last, id)
			while #r.last > 12 do
				table.remove(r.last, 1)
			end
			r.name, r.crest, r.logo, r.size, r.by = named, guild.id, guild.logo, size, owner.DisplayName
			return r
		end
		own[key] = add(own[key])
		-- (one key a war: two wars waiting are two writes)
		Outbox.send("guild_" .. key .. "_" .. id, function()
			local ds = store("BL_GuildSeasons")
			if not ds then
				return
			end
			local r = ds:UpdateAsync(key, add)
			if type(r) == "table" then
				own[key], cards[key] = r, { at = os.clock(), v = r }
				store("BL_GuildSeason_" .. s.id, true):SetAsync(key, r.points)
			end
		end)
		board.at = math.min(board.at, os.clock() - Worldwide.BOARD_FOR + 20)
	end

	local reading = false
	local function readBoard()
		if reading or not GW then
			return
		end
		reading = true
		local s = season()
		local rows, got = {}, false
		local ods = store("BL_GuildSeason_" .. s.id, true)
		if ods then
			local ok, page = pcall(function()
				return ods:GetSortedAsync(false, Worldwide.TOP):GetCurrentPage()
			end)
			if ok and type(page) == "table" then
				got = true
				for _, item in page do
					local key = tostring(item.key)
					local c = cards[key]
					if not c or os.clock() - c.at > 600 then
						local okC, v = pcall(function()
							return store("BL_GuildSeasons"):GetAsync(key)
						end)
						if okC and type(v) == "table" then
							c = { at = os.clock(), v = v }
							cards[key] = c
						end
					end
					table.insert(rows, { key = key, points = tonumber(item.value) or 0, card = c and c.v or {} })
				end
			end
		end
		if got or not ods then
			-- (this server's own wars count at once, whatever the store has caught up with)
			for key, r in own do
				if r.season == s.id then
					local found = nil
					for _, row in rows do
						if row.key == key then
							found = row
						end
					end
					if found then
						if r.points > found.points then
							found.points, found.card = r.points, r
						end
					else
						table.insert(rows, { key = key, points = r.points, card = r })
					end
				end
			end
			table.sort(rows, function(a, b)
				if a.points ~= b.points then
					return a.points > b.points
				end
				return a.key < b.key
			end)
			local out = {}
			for i, row in rows do
				if i > Worldwide.TOP then
					break
				end
				local c = row.card
				local crest = S.cityGuildName and S.cityGuildName({ id = c.crest }) or nil
				local name = (type(c.name) == "string" and clean(c.name)) or crest or "A guild"
				-- (a logo another server wrote: only what this server knows how to draw)
				local logo = nil
				if S.guildLogoOk and type(c.logo) == "table" then
					local okL, fine = pcall(S.guildLogoOk, c.logo)
					logo = if okL and fine then c.logo else nil
				end
				table.insert(out, { place = i, owner = tonumber(row.key), by = type(c.by) == "string" and c.by or nil, name = name, crest = c.crest, logo = logo, points = row.points, wins = tonumber(c.wins) or 0, losses = tonumber(c.losses) or 0 })
			end
			board.rows, board.season = out, s.id
			board.here = ods == nil or nil
		end
		board.at = os.clock()
		reading = false
	end
	function W.board(): any
		if os.clock() - board.at > Worldwide.BOARD_FOR or GW and board.season ~= season().id then
			task.spawn(readBoard)
		end
		return board
	end
	W.readBoard = readBoard
	W.read = read
	W.receive = receive

	-- ── the clock ──
	if placeId > 0 then
		task.spawn(function()
			for try = 1, 5 do
				local ok = pcall(function()
					service("MessagingService"):SubscribeAsync("BLWorld1", function(m: any)
						receive(m.Data)
					end)
				end)
				if ok then
					return
				end
				task.wait(4 * try)
			end
		end)
	end
	local lastRead = -math.huge
	function W.step(now: number)
		flush()
		task.spawn(line)
		if now - lastRead >= Worldwide.POLL and #Players:GetPlayers() > 0 then
			-- (the first look fills the chronicle, without reading old news aloud)
			local first = lastRead == -math.huge
			lastRead = now
			if placeId > 0 then
				task.spawn(read, first)
			end
			for id, t in seen do
				if os.time() - t > Worldwide.TTL then
					seen[id] = nil
				end
			end
		end
	end
	if opts.noClock ~= true then
		local acc = 0
		game:GetService("RunService").Heartbeat:Connect(function(dt: number)
			acc += dt or 0
			if acc >= 2 then
				acc = 0
				pcall(W.step, os.clock())
			end
		end)
	end
	S.World = W
	return W
end

return Worldwide
