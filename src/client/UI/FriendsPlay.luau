--[[
	PLAY WITH FRIENDS (BitLeveling, client): one window, from the title menu and from the city's
	Friends pages. You press a friend, they say yes, and PLAY TOGETHER takes everyone to a server of
	your own (server/FriendServers says who is in it, and moves them).

		FriendsPlay.open(gui, call, { toast, name?, mode?, meet?, together? })
		    meet(uid, close): GO, to a friend on this very server; together: the lobby, new lives as one
		FriendsPlay.push(payload, call, toast)     friendAsk, friendServer, friendTrip (client/App)
		FriendsPlay.trip(on, text?)                the cover while you change servers

	A press on a row does the one thing written at its end: Ask, Join, Go. The cover never stays:
	the server takes it away when a move fails, and it lifts by itself after TRIP_MOST seconds.
]]

local Players = game:GetService("Players")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Notices = require(script.Parent.Parent:WaitForChild("Notices"))
local C = Theme.colors
local F = Theme.fonts

local FriendsPlay = {}
FriendsPlay.TRIP_MOST = 150
FriendsPlay.AGAIN = 12 -- seconds between two looks while the window is open

local open: any = nil -- the window that is up: { w, paint, state, call, toast }

-- the friends of mine who are in this game now: { [userId] = name }, and their ids
local function online(): ({ number }, { [number]: string })
	local ids, names = {}, {}
	pcall(function()
		local me: any = Players.LocalPlayer
		for _, f in me:GetFriendsOnlineAsync(50) do
			local id = tonumber(f.VisitorId)
			if id and (f.GameId == nil or f.GameId == game.GameId) and f.LastLocation ~= "Website" then
				table.insert(ids, id)
				names[id] = tostring(f.DisplayName or f.UserName or "A friend")
			end
		end
	end)
	return ids, names
end

function FriendsPlay.open(gui: Instance, call: any, opts: any): any
	opts = opts or {}
	if open and open.w and open.w.frame.Parent then
		open.w.close()
	end
	local w = Kit.window({ parent = gui, name = opts.name or "FriendsPlay", title = "Play with friends", sub = "You go to a server of your own", size = Vector2.new(480, 620), zIndex = opts.zIndex or 100 })
	local list = w.body
	if opts.mode then
		w.frame:SetAttribute("Mode", opts.mode)
	end
	local me = { w = w, state = nil :: any, names = {} :: any, ids = {} :: { number }, busy = false }
	open = me
	local toast = opts.toast or function() end

	local function alive(): boolean
		return open == me and w.frame.Parent ~= nil
	end
	local load: () -> ()
	-- one press at a time; the answer paints the window again
	local function act(action: string, payload: any?, after: ((any) -> ())?)
		if me.busy then
			return
		end
		me.busy = true
		local ok, res = pcall(call, action, payload)
		me.busy = false
		if ok and type(res) == "table" and res.ok then
			if res.toast then
				toast(res.toast)
			end
			if after then
				after(res)
			end
		end
		if alive() then
			load()
		end
	end

	local function paint()
		if not alive() then
			return
		end
		local s = me.state
		local scroll = if list:IsA("ScrollingFrame") then (list :: any).CanvasPosition else nil
		w.clear()
		local n = 0
		local function at(): number
			n += 1
			return n
		end
		local z = list.ZIndex + 1
		-- WHO YOU CAN BE WITH THIS MINUTE: a friend on this very server is one press away (server/WithFriends way)
		local close: { any } = {}
		if opts.meet then
			for _, set in { s.friends or {}, s.players or {} } do
				for _, f in set do
					if f.go then
						table.insert(close, f)
					end
				end
			end
		end
		w.sub.Text = if s.own then string.format("Your own server. %d %s here.", s.count or 1, if (s.count or 1) == 1 then "player" else "players")
			elseif #close == 1 then (close[1].name or me.names[close[1].userId] or "A friend") .. " is here. Press GO."
			elseif #close > 1 then #close .. " friends are here. Press GO."
			else "You go to a server of your own"
		if #close > 0 then
			Kit.section(list, "Here now", at())
			for _, f in close do
				local name = f.name or me.names[f.userId] or "A friend"
				local r = Kit.row({ parent = list, name = "Here_" .. f.userId, order = at(), height = 60, icon = Kit.who({ name = name, id = f.userId, size = 40, ring = Theme.tint.gold }), title = name, sub = f.note, value = " ", valueWidth = 88 })
				Kit.button({ name = "Go", text = "Go", style = "primary", size = UDim2.fromOffset(88, 44), position = UDim2.new(1, -10, 0.5, 0), anchor = Vector2.new(1, 0.5), zIndex = z + 2, parent = r, onClick = function()
					if me.busy then
						return
					end
					me.busy = true
					task.spawn(function()
						pcall(opts.meet, f.userId, w.close)
						me.busy = false
						if alive() then
							load() -- (they had gone: the list as it is now)
						end
					end)
				end })
			end
		end
		-- (Studio: nobody can be moved from here. One line says so, and nothing that could only say no)
		if s.cant then
			Kit.section(list, "A server of your own", at())
			Kit.note(list, s.cant, at())
		end
		-- somebody asks you: their face, what they want, yes and no
		for _, a in s.asks or {} do
			local function answer(yes: boolean): () -> ()
				return function()
					task.spawn(act, "fsAnswer", { group = a.group, yes = yes })
				end
			end
			Kit.question({ parent = list, name = "Ask_" .. a.group, order = at(), who = { id = a.userId, name = a.name }, title = a.name .. " wants to play with you", sub = if a.open then "They're in their own server" else "You go together when they press Play", yes = { if a.open then "Go there" else "Join", answer(true) }, no = { "Not now", answer(false) } })
		end
		-- your group: a seat each, faces and who is ready
		local g = s.group
		local members = if g and not g.away then g.members else { { userId = Players.LocalPlayer.UserId, name = "You", you = true, ready = true, alone = true } }
		if not s.cant then
			Kit.section(list, if s.own then "Who is here" elseif g then "Your group" else "A server of your own", at(), if g and not g.away and not s.own then string.format("%d ready", g.ready or 0) else nil)
		end
		local seats = Kit.new("Frame", { Name = "Seats", Visible = not s.cant, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = at(), ZIndex = z, Parent = list }, {
			Kit.new("UIGridLayout", { CellSize = UDim2.new(0.25, -6, 0, 104), CellPadding = UDim2.fromOffset(8, 8), HorizontalAlignment = Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local function seat(i: number, name: string, id: number?, words: string, tone: Color3, ring: Color3?, free: boolean?)
			local f = Kit.new("Frame", { Name = if free then "Free_" .. i else "Member_" .. tostring(id), BackgroundTransparency = 1, LayoutOrder = i, ZIndex = z, Parent = seats }, { Kit.list(3, nil, Enum.HorizontalAlignment.Center) })
			if free then
				local spot = Kit.new("Frame", { Name = "Spot", BackgroundColor3 = C.panelLo, BackgroundTransparency = 0.4, BorderSizePixel = 0, Size = UDim2.fromOffset(60, 60), LayoutOrder = 1, ZIndex = z, Parent = f }, { Kit.round(), Kit.stroke(C.strokeHi, 1, 0.8) })
				for _, d in { UDim2.fromOffset(16, 2), UDim2.fromOffset(2, 16) } do
					Kit.new("Frame", { Name = "Plus", BackgroundColor3 = C.faint, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = d, ZIndex = z + 1, Parent = spot })
				end
			else
				Kit.who({ parent = f, name = name, id = id, size = 60, order = 1, ring = ring, zIndex = z + 1, dim = ring == nil })
			end
			Kit.new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Text = name, FontFace = F.uiBold, TextSize = 13, TextColor3 = if free then C.faint else C.text, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 2, ZIndex = z, Parent = f })
			Kit.new("TextLabel", { Name = "State", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), Text = words, FontFace = F.uiMedium, TextSize = 12, TextColor3 = tone, LayoutOrder = 3, ZIndex = z, Parent = f })
		end
		for i, m in members do
			local ready = m.ready or s.own
			seat(i, if m.you then "You" else m.name, m.userId, if m.alone then "" elseif s.own then "Here" elseif ready then "Ready" else "Asked", if ready then C.good else C.sub, if ready and not m.alone then C.good else nil)
		end
		for i = #members + 1, if #members <= 4 then 4 else #members do
			seat(i, "Free", nil, "", C.faint, nil, true)
		end
		if g and g.away then
			Kit.note(list, "You're in. You go together when your friend presses Play.", at())
		elseif not g and not s.own and not s.cant then
			Kit.note(list, "Ask a friend below. Rankings, guilds and the auction stay everyone's.", at())
		end
		if g and g.leader and not s.own then
			local ready = (g.ready or 0) >= 2
			Kit.button({
				name = "PlayTogether", text = if ready then "Play together" else "Waiting for a yes", style = if ready then "primary" else "secondary",
				size = UDim2.new(1, 0, 0, 56), order = at(), zIndex = z, parent = list,
				onClick = function()
					task.spawn(act, "fsPlay")
				end,
			})
		end
		-- who you can ask
		local function row(f: any, key: string)
			local name = f.name or me.names[f.userId] or "A friend"
			local asked = f.state == "asked"
			local value, press = nil, nil
			if f.state == "in" then
				value = if s.own then nil else "Ready"
			elseif f.own and not s.own then
				value, press = "Join", function()
					task.spawn(act, "fsJoin", { userId = f.userId })
				end
			elseif not s.cant and not (s.own and f.here) and not (g and (g.away or not (g.leader or s.own))) then
				value, press = if asked then "Asked" else "Ask", function()
					task.spawn(act, "fsAsk", { userId = f.userId })
				end
			end
			Kit.row({ parent = list, name = key .. f.userId, order = at(), height = 60, icon = Kit.who({ name = name, id = f.userId, size = 40 }), title = name, sub = f.note, value = value, valueColor = if asked or f.state == "in" then C.sub else C.accentHi, onClick = press })
		end
		local none = #(s.friends or {}) == 0 and (s.own or #(s.players or {}) == 0)
		local function rows(title: string, all: any, key: string)
			local some = {}
			for _, f in all or {} do
				-- (nobody can be asked to a server of your own: whoever has a GO is there once)
				if not (s.cant and table.find(close, f)) then
					table.insert(some, f)
				end
			end
			if #some > 0 then
				Kit.section(list, title, at())
				for _, f in some do
					row(f, key)
				end
			end
		end
		rows("Friends in the game", s.friends, "Friend_")
		if not s.own then
			rows("Players here", s.players, "Player_")
		end
		local function invite()
			task.spawn(function()
				local ok, sent = pcall(function()
					local service: any = game:GetService("SocialService")
					if service:CanSendGameInviteAsync(Players.LocalPlayer) then
						service:PromptGameInvite(Players.LocalPlayer)
						return true
					end
					return false
				end)
				if not (ok and sent) then
					toast("Roblox can't send an invite right now. Friends can join you from your profile.")
				end
			end)
		end
		if none then
			Kit.section(list, "Friends in the game", at())
			Kit.empty(list, "Friends who are playing show here.", at(), { "Ask a Roblox friend", invite })
		end
		-- the rest, one line each
		-- (its heading comes with the first line: with nothing under it, it was a word on its own)
		local headed = false
		local function line(name: string, title: string, sub: string, fn: () -> ())
			if not headed then
				headed = true
				Kit.section(list, "More", at())
			end
			Kit.row({ parent = list, name = name, order = at(), title = title, sub = sub, open = true, onClick = fn })
		end
		if not none then
			line("AskRoblox", "Ask a Roblox friend", "Someone who isn't playing yet", invite)
		end
		-- (the lobby: everyone born in the same year. From the title menu)
		if opts.together and (s.own or #(s.players or {}) > 0) then
			line("NewLives", "Party lobby", "The host picks everything. All start together", function()
				w.close()
				opts.together()
			end)
		end
		if s.own or s.vip then
			line("ToPublic", "Back to a public server", "With whoever is playing", function()
				task.spawn(act, "fsPublic")
			end)
			if s.own and g and g.leader and (s.count or 1) > 1 then
				line("AllToPublic", "Take everyone to a public server", "Your group stays together", function()
					task.spawn(act, "fsPublic", { all = true })
				end)
			end
		end
		if g and not s.own then
			line("LeaveGroup", "Leave the group", "You can be asked again", function()
				task.spawn(act, "fsLeave")
			end)
		end
		-- (a look every few seconds: the list stays where you had scrolled it)
		if scroll then
			(list :: any).CanvasPosition = scroll
		end
	end
	me.paint = paint

	-- (soft shapes the first time; a look that brings nothing leaves the page as it was, with a line
	-- over it. It used to take the whole page away: UI/Kit.ask)
	local asking = Kit.ask({
		parent = list, order = 1, key = "friendsplay", shape = "rows", count = 6, go = false,
		ask = function()
			local res, why = Kit.good(call("fsState", { ids = me.ids }))
			return res, why
		end,
		show = function(data)
			me.state = data
			paint()
		end,
		closed = function()
			return not alive()
		end,
	})
	load = asking.go
	me.load = load
	asking.go()
	task.spawn(function()
		-- (who of your friends is playing takes Roblox a moment: asked again as soon as that's known)
		while alive() do
			local ids, names = online()
			local more = #ids > 0 and #me.ids == 0
			me.ids, me.names = ids, names
			if alive() and not me.busy and (more or asking.shown) then
				load()
			end
			task.wait(FriendsPlay.AGAIN)
		end
	end)
	return w
end

-- ── the cover, while you change servers ──
local cover: any = nil
function FriendsPlay.trip(on: boolean, text: string?)
	if cover then
		cover:Destroy()
		cover = nil
	end
	if not on then
		return
	end
	if open and open.w and open.w.frame.Parent then
		open.w.close()
	end
	local gui = Kit.new("ScreenGui", { Name = "FriendTrip", IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 140, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	local back = Kit.new("TextButton", { Name = "Cover", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.shade, BackgroundTransparency = 0.08, BorderSizePixel = 0, AutoButtonColor = false, Text = "", Modal = true, Parent = gui })
	local mid = Kit.new("Frame", { Name = "Middle", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -48, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 2, Parent = back }, { Kit.list(10, nil, Enum.HorizontalAlignment.Center) })
	Kit.new("TextLabel", { Name = "Words", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), Text = text or "Changing servers", FontFace = F.title, TextSize = 28, TextScaled = false, TextColor3 = C.text, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = 2, Parent = mid })
	Kit.new("TextLabel", { Name = "Safe", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), Text = "Your life is saved as you go.", FontFace = F.ui, TextSize = 14, TextColor3 = C.sub, LayoutOrder = 2, ZIndex = 2, Parent = mid })
	-- (a light that goes from side to side: it is working)
	local track = Kit.new("Frame", { Name = "Track", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, ClipsDescendants = true, Size = UDim2.fromOffset(220, 3), LayoutOrder = 3, ZIndex = 2, Parent = mid }, { Kit.round() })
	local run = Kit.new("Frame", { Name = "Run", BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.fromOffset(64, 3), ZIndex = 3, Parent = track }, { Kit.round() })
	Motion.loop(run, 1.1, { Position = UDim2.new(1, -64, 0, 0) })
	cover = gui
	task.delay(FriendsPlay.TRIP_MOST, function()
		if cover == gui then
			FriendsPlay.trip(false)
		end
	end)
end

function FriendsPlay.push(payload: any, call: any, toast: any)
	local t = payload.friendTrip
	if type(t) == "table" then
		FriendsPlay.trip(t.on == true, t.text)
		if t.on ~= true and t.text then
			Notices.send({ level = "important", key = "friendtrip", title = "STILL HERE", text = tostring(t.text), tone = "warning", icon = "tab.crew" })
		end
	end
	local a = payload.friendAsk
	if type(a) == "table" and type(a.group) == "string" then
		local key = "friends|" .. a.group
		local function answer(yes: boolean)
			Notices.finish(key)
			task.spawn(function()
				local ok, res = pcall(call, "fsAnswer", { group = a.group, yes = yes })
				if ok and type(res) == "table" and res.toast and toast then
					toast(res.toast)
				end
			end)
		end
		Notices.send({
			level = "important", key = key, title = "PLAY TOGETHER?", icon = "tab.crew", hold = 20, asks = true,
			text = tostring(a.name) .. (if a.open then " is in their own server. Go there?" else " wants to play with you, in your own server."),
			actions = {
				{ text = "Not now", onClick = function()
					answer(false)
				end },
				{ text = if a.open then "Go" else "Join", onClick = function()
					answer(true)
				end },
			},
		})
	end
	if payload.friendServer and open and open.w.frame.Parent and not open.busy then
		task.spawn(open.load)
	end
end

return FriendsPlay
