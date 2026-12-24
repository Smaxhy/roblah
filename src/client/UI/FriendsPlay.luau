--[[
	PLAY WITH FRIENDS (BitLeveling, client): one window, from the title menu and from the city's
	Friends pages. You press a friend, they say yes, and PLAY TOGETHER takes everyone to a server of
	your own (server/FriendServers says who is in it, and moves them).

		FriendsPlay.open(gui, call, { toast, name?, mode?, meet?, together? })
		    meet: beside a friend walking here; together: the lobby, new lives started as one
		FriendsPlay.push(payload, call, toast)     friendAsk, friendServer, friendTrip (client/App)
		FriendsPlay.trip(on, text?)                the cover while you change servers

	A press on a row does the one thing written at its end: Ask, Join, Go. The cover never stays:
	the server takes it away when a move fails, and it lifts by itself after TRIP_MOST seconds.
]]

local Players = game:GetService("Players")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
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
	local w = Kit.window({ parent = gui, name = opts.name or "FriendsPlay", title = "Play with friends", size = Vector2.new(460, 560), zIndex = opts.zIndex or 100 })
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
		w.clear()
		local n = 0
		local function at(): number
			n += 1
			return n
		end
		if not s then
			Kit.again(list, "No answer from the server.", at(), function()
				task.spawn(load)
			end)
			return
		end
		if s.cant then
			Kit.note(list, s.cant, at())
		end
		-- somebody asks you
		for _, a in s.asks or {} do
			Kit.row({
				parent = list, name = "Ask_" .. a.group, order = at(), title = a.name .. " wants to play with you",
				sub = if a.open then "They're in their own server" else "You go together when they press Play", value = if a.open then "Go" else "Join",
				onClick = function()
					task.spawn(act, "fsAnswer", { group = a.group, yes = true })
				end,
			})
			Kit.button({ name = "No_" .. a.group, text = "Not now", plain = true, style = "ghost", size = UDim2.new(1, 0, 0, 44), order = at(), zIndex = list.ZIndex + 1, parent = list, onClick = function()
				task.spawn(act, "fsAnswer", { group = a.group, yes = false })
			end })
		end
		-- your group
		local g = s.group
		if s.own then
			Kit.section(list, "Your own server", at(), string.format("%d here", s.count or 1))
			Kit.note(list, "Only your friends come in here. Rankings, guilds and the auction are still everyone's.", at())
		elseif g and not g.away then
			Kit.section(list, "Your group", at(), string.format("%d ready", g.ready or 0))
		elseif g then
			Kit.section(list, "Your group", at())
			Kit.note(list, "You're in. You'll go together when your friend presses Play.", at())
		end
		if g and not g.away then
			for _, m in g.members do
				if not (s.own and m.you) then
					local row = Kit.row({ parent = list, name = "Member_" .. m.userId, order = at(), title = m.name .. (if m.you then " (you)" else "") })
					Kit.status(row, if m.ready then "Ready" else "Asked", if m.ready then "good" else "sub")
				end
			end
		end
		if g and not s.own then
			if g.leader then
				local ready = (g.ready or 0) >= 2
				Kit.button({
					name = "PlayTogether", text = if ready then "Play together" else "Waiting for a yes", style = if ready then "primary" else "secondary",
					size = UDim2.new(1, 0, 0, 56), order = at(), zIndex = list.ZIndex + 1, parent = list,
					onClick = function()
						task.spawn(act, "fsPlay")
					end,
				})
			end
			Kit.button({ name = "LeaveGroup", text = "Leave the group", plain = true, style = "ghost", size = UDim2.new(1, 0, 0, 44), order = at(), zIndex = list.ZIndex + 1, parent = list, onClick = function()
				task.spawn(act, "fsLeave")
			end })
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
			elseif not (s.own and f.here) and not (g and (g.away or not (g.leader or s.own))) then
				value, press = if asked then "Asked" else "Ask", function()
					task.spawn(act, "fsAsk", { userId = f.userId })
				end
			end
			if f.here and opts.meet then
				value, press = "Meet", function()
					opts.meet(f.userId, w.close)
				end
			end
			Kit.row({ parent = list, name = key .. f.userId, order = at(), title = name, sub = f.note, value = value, valueColor = if asked then C.sub else C.accentHi, onClick = press })
		end
		if #(s.friends or {}) > 0 then
			Kit.section(list, "Friends in the game", at())
			for _, f in s.friends do
				row(f, "Friend_")
			end
		end
		if not s.own and #(s.players or {}) > 0 then
			Kit.section(list, "Players here", at())
			for _, f in s.players do
				row(f, "Player_")
			end
		end
		if #(s.friends or {}) == 0 and (s.own or #(s.players or {}) == 0) then
			Kit.empty(list, "Friends who are playing show here.", at(), { see = "AskRoblox" })
		end
		Kit.button({ name = "AskRoblox", text = "Ask a Roblox friend", plain = true, style = "secondary", size = UDim2.new(1, 0, 0, 44), order = at(), zIndex = list.ZIndex + 1, parent = list, onClick = function()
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
		end })
		-- (the lobby: everyone born in the same year. From the title menu)
		if opts.together and (s.own or #(s.players or {}) > 0) then
			Kit.button({ name = "NewLives", text = "Start new lives together", plain = true, style = "secondary", size = UDim2.new(1, 0, 0, 44), order = at(), zIndex = list.ZIndex + 1, parent = list, onClick = function()
				w.close()
				opts.together()
			end })
		end
		if s.own or s.vip then
			local others = s.own and g and g.leader and (s.count or 1) > 1
			Kit.button({ name = "ToPublic", text = "Back to a public server", plain = true, style = "secondary", size = UDim2.new(1, 0, 0, 44), order = at(), zIndex = list.ZIndex + 1, parent = list, onClick = function()
				task.spawn(act, "fsPublic")
			end })
			if others then
				Kit.button({ name = "AllToPublic", text = "Take everyone to a public server", plain = true, style = "ghost", size = UDim2.new(1, 0, 0, 44), order = at(), zIndex = list.ZIndex + 1, parent = list, onClick = function()
					task.spawn(act, "fsPublic", { all = true })
				end })
			end
		end
	end
	me.paint = paint

	load = function()
		local ok, res = pcall(call, "fsState", { ids = me.ids })
		if not alive() then
			return
		end
		me.state = if ok and type(res) == "table" and res.ok then res else nil
		paint()
	end
	me.load = load
	Kit.note(list, "One moment.", 1)
	task.spawn(function()
		while alive() do
			me.ids, me.names = online()
			if alive() and not me.busy then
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
	local gui = Kit.new("ScreenGui", { Name = "FriendTrip", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 140, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	local back = Kit.new("TextButton", { Name = "Cover", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.shade, BackgroundTransparency = 0.08, BorderSizePixel = 0, AutoButtonColor = false, Text = "", Modal = true, Parent = gui })
	Kit.new("TextLabel", { Name = "Words", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.new(1, -32, 0, 34), Text = text or "Changing servers", FontFace = F.title, TextSize = 22, TextColor3 = C.text, TextWrapped = true, ZIndex = 2, Parent = back })
	Kit.new("TextLabel", { Name = "Safe", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.48, 24), Size = UDim2.new(1, -32, 0, 22), Text = "Your life is saved as you go.", FontFace = F.ui, TextSize = 14, TextColor3 = C.sub, ZIndex = 2, Parent = back })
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
			level = "important", key = key, title = "PLAY TOGETHER?", icon = "tab.crew", hold = 20,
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
