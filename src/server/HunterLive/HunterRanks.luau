--[[
	THE HUNTER RANKINGS in the live game (rules: Hunter/HunterRanks).

	Every country's strongest Hunters, and the world's: players across servers and the world's
	NPC Hunters, by power (level, rank, class upgrade, subclass).

	  - a player's power goes up to OrderedDataStores (BL_HunterRanks_world and
	    BL_HunterRanks_<country>, key = the UserId, value = the power of the life being lived)
	    with a card (BL_HunterRankCards: the names, country, level, rank, upgrade and class title).
	    Sent when it changes, at most every SEND_EVERY seconds per player. Without DataStores (an
	    unpublished place, Studio without API access, tests) this server's memory stands in.
	  - a board is read at most every CACHE seconds; players and NPC Hunters are merged
	    (HunterRanks.merge), best first, top 50
	  - the Association HQ in the city has a board: the world's top eight on its face, and a
	    prompt that opens the full rankings ({ hunterRanks = true } pushed to the app, which opens
	    UI/HunterBoard's RANKINGS tab)

	Handler hwRanks { country? ("world" or a country id) } -> { ok, ranks = { country, name,
	countries = { {id, name} }, entries = { place, name, hunter?, country, countryName, level,
	rank, letter, tier, mark?, title?, power, npc?, you? }, you? = your own entry and place } }
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Outbox = require(script.Parent.Parent.Outbox)

local HunterRanksServer = {}

HunterRanksServer.SEND_EVERY = 180
HunterRanksServer.CACHE = 120
HunterRanksServer.CARD_CACHE = 600

function HunterRanksServer.install(L: any): any
	local S, sim = L.S, L.sim
	local lifeOf, rankOf, classOf = L.lifeOf, L.rankOf, L.classOf
	local Up, Prog = L.Up, L.Prog
	local shared = ReplicatedStorage:WaitForChild("LifeSim")
	local hunter = shared:WaitForChild("Hunter")
	local Rules = require(hunter:WaitForChild("HunterRanks")) :: any
	local Ladder = require(hunter:WaitForChild("Ladder")) :: any
	local Sub = require(hunter:WaitForChild("Subclasses")) :: any
	local Progression = require(hunter:WaitForChild("Progression")) :: any
	local Countries: any = nil
	pcall(function()
		Countries = require(shared:WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Countries"))
	end)
	local R: any = {}

	local DataStoreService: any = nil
	pcall(function()
		DataStoreService = game:GetService("DataStoreService")
	end)
	local function ordered(board: string): any
		if not DataStoreService then
			return nil
		end
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore("BL_HunterRanks_" .. board)
		end)
		return if ok then store else nil
	end
	local function cardStore(): any
		if not DataStoreService then
			return nil
		end
		local ok, store = pcall(function()
			return DataStoreService:GetDataStore("BL_HunterRankCards")
		end)
		return if ok then store else nil
	end

	local memory: { [string]: { [string]: number } } = {} -- [board] = { [userId] = power }
	local cards: { [string]: any } = {} -- [userId] = { card, at }
	local cache: { [string]: any } = {} -- [board] = { at, players = { entry } }
	local sent: { [Player]: any } = {} -- [player] = { at, power, country }

	local function countryName(id: string?): string
		local c = Countries and Countries.byId and Countries.byId[id or ""]
		return if c then c.name else "the world"
	end
	local function countryOfLife(life: any): string
		local ok, d = pcall(function()
			return sim:districtDef(life)
		end)
		local id = ok and type(d) == "table" and d.country or nil
		if type(id) == "string" and Countries and Countries.byId[id] then
			return id
		end
		return "korea"
	end

	-- this player's own entry, as the boards would show it
	function R.entryOf(player: Player, session: any): any
		local life = lifeOf(session)
		if not life or (life.battle and life.battle.dream) then
			return nil -- (nobody, or a child dreaming of being somebody: BitLeveling/Dream)
		end
		local rank = rankOf(session)
		local st = Prog and Prog.stateOf and Prog.stateOf(session) or nil
		local level = if st then Progression.levelOf(st.xp or 0) else 1
		local tier = if Up then Up.tierOf(session) else 0
		local sub = if Up then Up.subOf(session) else nil
		local class = Progression.classKey(classOf(life))
		local e: any = {
			name = player.DisplayName,
			hunter = if type(life.first) == "string" then (life.first .. (if type(life.last) == "string" then " " .. life.last else "")) else nil,
			country = countryOfLife(life),
			level = level,
			rank = rank,
			tier = tier,
			sub = sub,
			class = if class ~= "none" then class else nil,
			reawakened = type(life.flags) == "table" and (life.flags.reawakened or life.flags.reawakened_public) and true or nil,
			userId = player.UserId,
			-- (the logo of their guild, presets only. Its name isn't kept here: other servers would
			-- show it without asking Roblox's filter again)
			logo = player:GetAttribute("GuildLogo"),
		}
		e.title = if rank > 0 then Ladder.classTitle(Sub, e.class, sub, tier) else nil
		e.power = Rules.power(e)
		return e
	end

	-- send a player's power (only when it changed; DataStores at most every SEND_EVERY seconds)
	function R.submit(player: Player, session: any, force: boolean?)
		local e = R.entryOf(player, session)
		if not e or (e.rank or 0) <= 0 then
			return
		end
		-- (a life the mod menu changed counts on no board)
		local life = lifeOf(session)
		if life and life.tested then
			return
		end
		local key = tostring(player.UserId)
		local last = sent[player]
		local now = os.clock()
		-- (this server's memory, always: the boards here see it at once)
		for _, board in { "world", e.country } do
			memory[board] = memory[board] or {}
			if memory[board][key] ~= e.power then
				memory[board][key] = e.power
				cache[board] = nil
			end
		end
		if last and last.country ~= e.country then
			if memory[last.country] then
				memory[last.country][key] = nil
				cache[last.country] = nil
			end
		end
		local card = { name = e.name, hunter = e.hunter, country = e.country, level = e.level, rank = e.rank, tier = e.tier, sub = e.sub, class = e.class, title = e.title, logo = e.logo }
		cards[key] = { card = card, at = now }
		if not force and last and (last.power == e.power and last.country == e.country or now - last.at < HunterRanksServer.SEND_EVERY) then
			return
		end
		local moved = last and last.country ~= e.country and last.country or nil
		sent[player] = { at = now, power = e.power, country = e.country }
		-- (one that fails waits and is sent again: server/Outbox)
		Outbox.send("rank_" .. key, function()
			for _, board in { "world", e.country } do
				local store = ordered(board)
				if store then
					store:SetAsync(key, e.power)
				end
			end
			local store = moved and ordered(moved)
			if store then
				store:RemoveAsync(key)
			end
			local cs = cardStore()
			if cs then
				cs:SetAsync(key, card)
			end
		end)
	end

	local function cardFor(key: string, fetch: boolean): any
		local c = cards[key]
		if c and os.clock() - c.at < HunterRanksServer.CARD_CACHE then
			return c.card
		end
		if fetch then
			local cs = cardStore()
			if cs then
				local ok, got = pcall(function()
					return cs:GetAsync(key)
				end)
				if ok and type(got) == "table" then
					cards[key] = { card = got, at = os.clock() }
					return got
				end
			end
		end
		return c and c.card or nil
	end

	-- the players on one board (world or a country): the store's top, or this server's memory
	local function playersOn(board: string): { any }
		local c = cache[board]
		if c and os.clock() - c.at < HunterRanksServer.CACHE then
			return c.players
		end
		local rows: { any }? = nil
		local store = ordered(board)
		if store then
			local ok, page = pcall(function()
				return store:GetSortedAsync(false, Rules.TOP):GetCurrentPage()
			end)
			if ok and type(page) == "table" then
				rows = {}
				for i, item in page do
					table.insert(rows :: any, { key = tostring(item.key), power = tonumber(item.value) or 0, fetch = i <= 30 })
				end
			end
		end
		-- (this server's own players count at once, whatever the store has caught up with)
		local seen = {}
		local list = {}
		for _, row in rows or {} do
			seen[row.key] = true
			table.insert(list, row)
		end
		for key, power in memory[board] or {} do
			if not seen[key] then
				table.insert(list, { key = key, power = power, fetch = false })
			else
				for _, row in list do
					if row.key == key then
						row.power = math.max(row.power, power)
					end
				end
			end
		end
		local out = {}
		for _, row in list do
			local card = cardFor(row.key, row.fetch)
			if card and (board == "world" or card.country == nil or card.country == board) then
				local e = table.clone(card)
				e.power = row.power
				e.userId = tonumber(row.key)
				table.insert(out, e)
			end
		end
		cache[board] = { at = os.clock(), players = out }
		return out
	end

	-- one board as the client shows it
	function R.view(board: string?, viewer: Player?, session: any?): any
		local b = if type(board) == "string" and (board == "world" or (Countries and Countries.byId[board])) then board else "world"
		local npcs = Rules.npcs(Countries)
		local players = playersOn(b)
		local list = Rules.merge(players, npcs, if b == "world" then nil else b, Rules.TOP)
		local mine = if viewer and session then R.entryOf(viewer, session) else nil
		local entries = {}
		local youAt = nil
		for _, e in list do
			local you = viewer ~= nil and e.userId == viewer.UserId
			if you then
				youAt = e.place
			end
			table.insert(entries, {
				place = e.place,
				name = e.name,
				hunter = e.hunter,
				country = e.country,
				countryName = countryName(e.country),
				level = e.level,
				rank = e.rank,
				letter = Rules.letter(e.rank),
				tier = e.tier or 0,
				mark = if (e.tier or 0) > 0 then Ladder.TIERS[e.tier].mark else nil,
				title = e.title,
				logo = if type(e.logo) == "string" then e.logo else nil,
				power = e.power,
				npc = e.npc or nil,
				you = you or nil,
			})
		end
		local countries = { { id = "world", name = "World" } }
		for _, id in (Countries and Countries.order) or {} do
			table.insert(countries, { id = id, name = Countries.byId[id].short or Countries.byId[id].name })
		end
		local you = nil
		if mine and (mine.rank or 0) > 0 then
			you = { power = mine.power, level = mine.level, letter = Rules.letter(mine.rank), mark = if (mine.tier or 0) > 0 then Ladder.TIERS[mine.tier].mark else nil, title = mine.title, place = youAt, country = mine.country }
		end
		return { country = b, name = if b == "world" then "World" else countryName(b), countries = countries, entries = entries, you = you, home = mine and mine.country or nil }
	end

	-- ── what the client asks ──
	function S.handlers.hwRanks(player, session, payload)
		pcall(R.submit, player, session)
		local board = type(payload) == "table" and payload.country or nil
		if board == nil then
			-- (first look: your own country's board)
			local mine = R.entryOf(player, session)
			board = mine and mine.country or "world"
		end
		return { ok = true, ranks = R.view(board, player, session) }
	end

	-- ── now and then: every player's power goes up; the HQ board is redrawn ──
	local boardText: TextLabel? = nil
	local function paintBoard()
		if not boardText then
			return
		end
		local v = R.view("world", nil, nil)
		local lines = { "WORLD'S STRONGEST HUNTERS" }
		for i = 1, math.min(8, #v.entries) do
			local e = v.entries[i]
			table.insert(lines, string.format("%d. %s  ·  %s  ·  %s%s", e.place, e.name, e.countryName, e.letter, if e.mark then " " .. e.mark else ""))
		end
		boardText.Text = table.concat(lines, "\n")
	end
	pcall(function()
		local acc, boardAcc = 0, 0
		game:GetService("RunService").Heartbeat:Connect(function(dt: number)
			acc += dt or 0
			boardAcc += dt or 0
			if acc >= 30 then
				acc = 0
				for player, session in S.sessions or {} do
					pcall(R.submit, player, session)
				end
			end
			if boardAcc >= HunterRanksServer.CACHE then
				boardAcc = 0
				pcall(paintBoard)
			end
		end)
	end)
	-- (moving to another server: sent before the save is let go, server/FriendServers)
	S.leaveHooks = S.leaveHooks or {}
	table.insert(S.leaveHooks, function(player: Player, session: any)
		R.submit(player, session, true)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		local session = S.sessions and S.sessions[player]
		if session then
			pcall(R.submit, player, session, true)
		end
		sent[player] = nil
	end)

	-- the board at the Association HQ (beside its door; the auction board stands on the other side)
	function R.placeBoard(at: Vector3?)
		if not at then
			return
		end
		local folder = Instance.new("Folder")
		folder.Name = "HunterRanksBoard"
		local post = Instance.new("Part")
		post.Name = "RankingsBoard"
		post.Anchored = true
		post.CanCollide = false
		post.Size = Vector3.new(7, 5.5, 0.5)
		post.Color = Color3.fromRGB(16, 20, 34)
		post.Material = Enum.Material.SmoothPlastic
		-- (stood clear of the other boards by the door: the Big Hunt board used to stand in this one)
		local spots = L.Map and L.Map.boardSpots
		local spot = spots and spots.ranks + Vector3.new(0, 0.6, 0) or at + Vector3.new(-10, 3.6, 0)
		pcall(function()
			local Kit = require(script.Parent:WaitForChild("WorkKit")) :: any
			spot = Kit.free(spot, post.Size.X)
			Kit.claim(spot, post.Size.X, post)
		end)
		post.CFrame = CFrame.new(spot)
		post.Parent = folder
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.CanvasSize = Vector2.new(420, 330)
		sg.LightInfluence = 0
		sg.Parent = post
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.GothamBold
		t.TextScaled = true
		t.TextWrapped = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextColor3 = Color3.fromRGB(236, 240, 250)
		t.Text = "WORLD'S STRONGEST HUNTERS"
		t.Parent = sg
		-- (readable from the street: a dark outline, and never smaller than a set size)
		local outline = Instance.new("UIStroke")
		outline.Color = Color3.fromRGB(0, 0, 0)
		outline.Thickness = 1.5
		outline.Parent = t
		local sizeRule = Instance.new("UITextSizeConstraint")
		sizeRule.MinTextSize = 16
		sizeRule.MaxTextSize = 34
		sizeRule.Parent = t
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 14)
		pad.PaddingRight = UDim.new(0, 14)
		pad.PaddingTop = UDim.new(0, 10)
		pad.PaddingBottom = UDim.new(0, 10)
		pad.Parent = t
		boardText = t
		local back = sg:Clone()
		back.Face = Enum.NormalId.Back
		back.Parent = post
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "RankingsPrompt"
		prompt.ActionText = "Hunter Rankings"
		prompt.ObjectText = "The Association"
		prompt.HoldDuration = 0.2
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = post
		pcall(function()
			prompt.Triggered:Connect(function(player)
				if S.pushTo then
					pcall(S.pushTo, player, { hunterRanks = true })
				end
			end)
		end)
		folder.Parent = workspace
		task.spawn(function()
			pcall(paintBoard)
			-- (the back face follows the front)
			pcall(function()
				local lbl = back:FindFirstChildOfClass("TextLabel")
				if lbl and lbl~=t then
                    local function sync()
                        if lbl.Text~=t.Text then lbl.Text=t.Text end
                    end
                    t:GetPropertyChangedSignal("Text"):Connect(sync)
                    sync()
                end
			end)
		end)
	end
	pcall(function()
		local Map = L.Map
		local at = Map and Map.marks and (Map.marks.hq_entrance or Map.marks.plaza)
		R.placeBoard(at)
	end)
	return R
end

return HunterRanksServer
