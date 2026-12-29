--[[
	YOUR FRIENDS, WHEREVER THEY ARE ON THIS SERVER (BitLeveling, client). server/HunterLive/WithFriends
	says who and where, once a second.

	  the mark     a gold name over a friend, through walls, with how far off they are; close by only the
	               name. It takes the place of the name Roblox writes (and has their Health while hurt)
	  down         in a Gate their mark is red where they fell, with the seconds left to help them up. That one
	               is for everybody who is in there with you, friend or not (downs)
	  the map      a gold dot for each, and a row: GO THERE, CALL HERE, or JOIN while they are in a Gate
	               whose boss's door is still shut (client/HunterLive's map; UI/Together's "Players here")
	  the lines    you have just come to a friend in the street: a Gate together, by taxi? A friend calls
	               you over; a friend stands at a Gate, or has gone in. One small card
	               each through client/Notices, with its answer on it; never the same one twice

		FriendMarks.start({ event, call, toast, walking = () -> boolean, busy = (() -> boolean)? })
		FriendMarks.list() -> { { id, name, at?, far?, words?, join? } }    the nearest first
		FriendMarks.at(id) -> Vector3?                                      where one is now
		FriendMarks.row(list, order, f, done?)                              their row, with its buttons
		FriendMarks.follow(id) -> name, FriendMarks.track(name, places)     the map's arrow, to one of them
		FriendMarks.downs(team)                                             the Gate's list of who is in it
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UI = script.Parent:WaitForChild("UI")
local Theme = require(UI:WaitForChild("Theme")) :: any
local Notices = require(script.Parent:WaitForChild("Notices")) :: any

local FriendMarks = {}
FriendMarks.CLOSE = 16 -- studs: nearer than this, how far they are isn't said
FriendMarks.DIAMOND = 60 -- further than this a small gold diamond stands under the name
FriendMarks.HURT = 0.35 -- with less of their Health than this the bar under the name is red
FriendMarks.HELP = 40 -- (seconds to help somebody up: server/HunterLive/Dungeon BLEED_OUT)

local told: { [number]: any } = {} -- [user id] = { name, at?, words?, join? }
local downs: { [number]: any } = {} -- [user id] = { name, at, untilT }: down in the Gate you're in
local marks: { [number]: any } = {}
local ctx: any = {}

local function characterOf(id: number): Model?
	local p = Players:GetPlayerByUserId(id)
	local ch = p and p.Character
	return if ch and ch:IsDescendantOf(Workspace) then ch else nil
end
local function headOf(id: number): BasePart?
	local ch = characterOf(id)
	return ch and ch:FindFirstChild("Head") :: BasePart?
end
local function mine(): BasePart?
	local me = Players.LocalPlayer
	local ch = me and me.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
-- (theirs on this screen when it's near enough to be here; else what the server last said)
local function placeOf(id: number, e: any): Vector3?
	if not e.at then
		return nil
	end
	local head = headOf(id)
	return if head then head.CFrame.Position else e.at
end
function FriendMarks.at(id: number): Vector3?
	local e = told[id]
	return e and placeOf(id, e)
end

-- ── the mark ──
local function label(parent: Instance, name: string, order: number, face: any, size: number, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromOffset(0, 18)
	t.LayoutOrder = order
	t.FontFace = face
	t.TextSize = size
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.35
	t.Text = ""
	t.Parent = parent
	return t
end
-- (something for the mark of a friend too far off to be on this screen to hang on)
local function anchor(): any
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local a = Instance.new("Attachment")
		a.Name = "FriendMarkAt"
		a.Parent = terrain
		return a
	end
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = "FriendMarkAt", Vector3.new(0.05, 0.05, 0.05), 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Parent = Workspace
	return p
end
local function move(a: any, at: Vector3)
	if a:IsA("Attachment") then
		a.WorldPosition = at
	else
		a.CFrame = CFrame.new(at)
	end
end
local function build(name: string): any
	local gold = Theme.tint.gold
	local gui = Instance.new("BillboardGui")
	gui.Name = "FriendMark"
	gui.Size = UDim2.fromOffset(220, 30)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.StudsOffset = Vector3.new(0, 1.5, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 18)
	row.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 6)
	list.Parent = row
	local who = label(row, "Who", 1, Theme.fonts.uiBold, 14, gold)
	who.Text = name
	local far = label(row, "Far", 2, Theme.fonts.uiMedium, 13, Theme.colors.text)
	-- (their Health, while they are hurt)
	local back = Instance.new("Frame")
	back.Name = "Health"
	back.AnchorPoint = Vector2.new(0.5, 0)
	back.Position = UDim2.new(0.5, 0, 0, 20)
	back.Size = UDim2.fromOffset(64, 4)
	back.BackgroundColor3 = Theme.colors.shade
	back.BackgroundTransparency = 0.35
	back.BorderSizePixel = 0
	back.Visible = false
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = gold
	fill.BorderSizePixel = 0
	fill.Parent = back
	for _, f in { back, fill } do
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
	end
	-- (the place itself, when they are far off)
	local diamond = Instance.new("Frame")
	diamond.Name = "Diamond"
	diamond.AnchorPoint = Vector2.new(0.5, 0.5)
	diamond.Position = UDim2.new(0.5, 0, 0, 25)
	diamond.Size = UDim2.fromOffset(7, 7)
	diamond.Rotation = 45
	diamond.BackgroundColor3 = gold
	diamond.BorderSizePixel = 0
	diamond.Visible = false
	diamond.Parent = gui
	local me = Players.LocalPlayer
	gui.Parent = me and me:FindFirstChildOfClass("PlayerGui") or nil
	return { gui = gui, who = who, far = far, back = back, fill = fill, diamond = diamond }
end
-- (one name over a head, not two: Roblox's own is put away while ours is up)
local function ownName(m: any, hum: Humanoid?, off: boolean)
	if m.hum and (m.hum ~= hum or not off) then
		local was = m.hum
		m.hum = nil
		pcall(function()
			was.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		end)
	end
	if hum and off and m.hum ~= hum then
		m.hum = hum
		pcall(function()
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end)
	end
end
local function drop(id: number)
	local m = marks[id]
	if m then
		marks[id] = nil
		ownName(m, nil, false)
		m.gui:Destroy()
		if m.anchor then
			m.anchor:Destroy()
		end
	end
end

local function paint()
	local root = mine()
	local out = ctx.walking == nil or ctx.walking() == true
	local hidden = not out or not root or (ctx.busy ~= nil and ctx.busy() == true)
	local all: { [number]: any } = {}
	for id, e in told do
		all[id] = if e.at then e else nil
	end
	for id, d in downs do
		all[id] = all[id] or d
	end
	for id in marks do
		if not all[id] then
			drop(id)
		end
	end
	for id, e in all do
		local down = downs[id]
		local m = marks[id]
		if not m or not m.gui.Parent then
			drop(id)
			m = build(e.name)
			marks[id] = m
		end
		-- (down: the mark stays over the place where they lie)
		local head = if down then nil else headOf(id)
		local ch = characterOf(id)
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if head then
			m.gui.Adornee = head
			m.at = head.CFrame.Position
		else
			m.anchor = m.anchor or anchor()
			m.at = if down then down.at else m.at or e.at
			move(m.anchor, m.at + Vector3.new(0, 2, 0))
			m.gui.Adornee = m.anchor
		end
		m.head = head
		ownName(m, hum, head ~= nil and not hidden)
		-- (near enough for the ring over them: that says it, client/DownRings)
		if down and require(script.Parent:WaitForChild("DownRings")).shows(id) then
			m.gui.Enabled = false
			continue
		end
		m.gui.Enabled = not hidden
		if not hidden and root then
			local d = (m.at - root.CFrame.Position).Magnitude
			local gold, red = Theme.tint.gold, Theme.tint.red
			local tone = if down then red else gold
			m.who.TextColor3, m.diamond.BackgroundColor3 = tone, tone
			m.back.Size = UDim2.fromOffset(if down then 104 else 64, if down then 5 else 4)
			local far = string.format("%d m", math.floor(d + 0.5))
			if down then
				local left = math.max(0, down.untilT - os.clock())
				m.who.Text = "HELP " .. string.upper(e.name)
				m.far.Visible = true
				m.far.Text = string.format("%d s", math.ceil(left)) .. (if d >= FriendMarks.CLOSE then "  ·  " .. far else "")
				m.diamond.Visible, m.back.Visible = false, true
				m.fill.Size = UDim2.fromScale(math.clamp(left / FriendMarks.HELP, 0, 1), 1)
				m.fill.BackgroundColor3 = red
				continue
			end
			m.who.Text = e.name
			m.far.Visible = d >= FriendMarks.CLOSE
			m.far.Text = far
			m.diamond.Visible = d >= FriendMarks.DIAMOND
			local hp = if hum and hum.MaxHealth > 0 then hum.Health / hum.MaxHealth else 1
			-- (hurt badly: the bar is there from across the hall too)
			m.back.Visible = hp < 0.99 and (not m.diamond.Visible or hp < FriendMarks.HURT)
			m.diamond.Visible = m.diamond.Visible and not m.back.Visible
			m.fill.Size = UDim2.fromScale(math.clamp(hp, 0, 1), 1)
			m.fill.BackgroundColor3 = if FriendMarks.gray then Theme.colors.faint elseif hp < FriendMarks.HURT then red else gold -- (gray: client/EndLook)
		end
	end
end
-- (where the server says they are is said once a second: on the way there in between)
local function glide(dt: number)
	for id, m in marks do
		local e = told[id]
		if m.anchor and not m.head and e and e.at and not downs[id] then
			m.at = if (e.at - m.at).Magnitude > 120 then e.at else m.at:Lerp(e.at, 1 - math.exp(-dt * 3))
			move(m.anchor, m.at + Vector3.new(0, 2, 0))
		end
	end
end

-- WHO IS DOWN in the Gate you are in, as the Gate's own list has it (server/HunterLive/Dungeon view: team)
function FriendMarks.downs(team: any)
	local still = {}
	for _, t in (type(team) == "table" and team) or {} do
		local id = type(t) == "table" and tonumber(t.userId) or nil
		if id and t.state == "down" and not t.me and type(t.at) == "table" then
			still[id] = true
			downs[id] = { name = tostring(t.name or "A Hunter"), at = Vector3.new(tonumber(t.at[1]) or 0, tonumber(t.at[2]) or 0, tonumber(t.at[3]) or 0), untilT = os.clock() + (tonumber(t.left) or FriendMarks.HELP) }
		end
	end
	for id in downs do
		if not still[id] then
			downs[id] = nil
		end
	end
	paint()
end

-- ── what the map and the lists show ──
function FriendMarks.list(): { any }
	local root = mine()
	local out = {}
	for id, e in told do
		local at = placeOf(id, e)
		table.insert(out, { id = id, name = e.name, at = at, far = if at and root then (at - root.CFrame.Position).Magnitude else nil, words = e.words, join = e.join })
	end
	table.sort(out, function(a, b)
		if (a.far ~= nil) ~= (b.far ~= nil) then
			return a.far ~= nil
		end
		return if a.far and b.far then a.far < b.far else a.name < b.name
	end)
	return out
end
local function ask(what: string, id: number, more: any?): any
	local p: any = more or {}
	p.uid = id
	local r = ctx.call and ctx.call(what, p)
	local say = ctx.toast or function() end
	if not r then
		say("That didn't go through. Try again.")
	elseif r.ok == false then
		say(r.error or "That didn't work. Try again.")
	elseif r.toast then
		say(r.toast)
	end
	return r
end
FriendMarks.ask = ask
-- THE WAY TO ONE, pressed on the map (client/HunterLive's arrow): it goes where they go, and it is
-- over once you're with them, or once they've left
local followed: any = nil -- { id, name }
function FriendMarks.follow(id: number): string
	local e = told[id]
	followed = { id = id, name = e and e.name or "Friend" }
	return followed.name
end
-- -> is it still wanted; did it move
function FriendMarks.track(target: string, places: { [string]: Vector3 }): (boolean, boolean?)
	if not followed or followed.name ~= target then
		return true
	end
	local at = FriendMarks.at(followed.id)
	local root = mine()
	if not at or (root and (at - root.CFrame.Position).Magnitude < FriendMarks.CLOSE) then
		followed = nil
		places[target] = nil :: any
		return false
	end
	if not places[target] or (places[target] - at).Magnitude > 24 then
		places[target] = at
		return true, true
	end
	return true
end
-- their row: a face, their name, how far or where; and what you can do about it
function FriendMarks.row(list: Instance, order: number, f: any, done: (() -> ())?): any
	local Kit = require(UI:WaitForChild("Kit")) :: any
	local near = f.far ~= nil and f.far < 34
	local row = Kit.row({
		parent = list, order = order, name = "Friend_" .. f.id, height = 60, title = f.name,
		icon = Kit.who({ id = f.id, name = f.name, size = 36, ring = Theme.tint.gold }),
		sub = f.words or (if near then "Right by you" elseif f.far then string.format("%d m away", math.floor(f.far + 0.5)) else "Here on this server"),
	})
	local buttons: { { any } } = {}
	if f.join then
		table.insert(buttons, { "JOIN", "frGo", "primary" })
	elseif not near then
		table.insert(buttons, { "Call here", "frCall", "secondary" })
		if f.at or f.here then
			table.insert(buttons, 1, { "Go there", "frGo", "secondary" })
		end
	end
	for i, b in buttons do
		local k = #buttons - i
		Kit.button({ name = b[2], text = b[1], plain = true, textSize = 13, style = b[3], zIndex = row.ZIndex + 2, parent = row,
			size = UDim2.fromOffset(84, 38), position = UDim2.new(1, -96 - k * 90, 0.5, -19), onClick = function()
				local r = ask(b[2], f.id)
				if r and r.ok and done then
					done()
				end
			end })
	end
	-- (the words make room for the buttons)
	for _, d in row:GetDescendants() do
		if d:IsA("TextLabel") and (d.Name == "Title" or d.Name == "Sub") then
			d.Size = UDim2.new(d.Size.X.Scale, d.Size.X.Offset - #buttons * 90, d.Size.Y.Scale, d.Size.Y.Offset)
			d.TextTruncate = Enum.TextTruncate.AtEnd
		end
	end
	return row
end

-- ── what a friend sends ──
local function card(key: string, title: string, text: string, yes: string, onYes: () -> (), onNo: (() -> ())?)
	Notices.send({
		level = "important", key = key, title = string.upper(title), text = text, icon = "tab.crew", hold = 20, asks = true,
		actions = { { text = yes, onClick = onYes }, { text = "Not now", onClick = onNo } },
	})
end
local offering: string? = nil -- the key of "a Gate together?", while it may be up
function FriendMarks.told(d: any)
	if type(d) ~= "table" then
		return
	end
	if type(d.mates) == "table" then
		local still = {}
		for _, m in d.mates do
			local id = tonumber(m.u)
			if id then
				still[id] = true
				told[id] = {
					name = tostring(m.n or "Friend"),
					at = if tonumber(m.x) and tonumber(m.y) and tonumber(m.z) then Vector3.new(m.x, m.y, m.z) else nil,
					words = m.w, join = m.j == true or nil,
				}
			end
		end
		for id in told do
			if not still[id] then
				told[id] = nil
			end
		end
		paint()
	elseif type(d.friendCall) == "table" then
		local c = d.friendCall
		card("friendcall|" .. tostring(c.u), tostring(c.n) .. " calls you", "Go to them now?", "GO", function()
			ask("frAnswer", c.u, { yes = true })
		end, function()
			ask("frAnswer", c.u, { yes = false })
		end)
	elseif type(d.gateOffer) == "table" then
		-- (beside a friend, and nothing to do yet: one card instead of "You're with Kai.")
		local o = d.gateOffer
		offering = "friendoffer|" .. tostring(o.u)
		card(offering, "You're with " .. tostring(o.n), if o.goal then string.format("A Gate together? Win %d tonight for extra crystals.", tonumber(o.goal) or 3) else "A Gate together? The taxi takes you there.", "TO A GATE", function()
			ask("frGate", o.u)
		end)
	elseif type(d.gateMate) == "table" then
		local g = d.gateMate
		if offering then
			Notices.finish(offering) -- (they have found one: that is the question now)
			offering = nil
		end
		if g.inside and ctx.plate and ctx.plate() then
			return
		end
		local text = tostring(g.r) .. "-rank. Go in together?"
		if g.over then
			text = tostring(g.r) .. "-rank, over yours: they carry you, for less pay."
		elseif g.level then
			text = string.format("%s-rank, on %s for all of you. Go in together?", tostring(g.r), tostring(g.level))
		end
		card("friendgate|" .. tostring(g.u), tostring(g.n) .. (if g.inside then " is in a Gate" else " is at a Gate"), text, "JOIN", function()
			ask("frJoin", g.u)
		end)
	elseif type(d.gateWith) == "table" then
		pcall(function()
			(require(UI:WaitForChild("EnterGate")) :: any).with(d.gateWith)
		end)
	end
end

local started = false
function FriendMarks.start(o: any)
	ctx = o
	if started then
		return
	end
	started = true
	o.event.OnClientEvent:Connect(function(d)
		local ok, err = pcall(FriendMarks.told, d)
		if not ok then
			warn("[FriendMarks] " .. tostring(err))
		end
	end)
	local since = 0
	RunService.Heartbeat:Connect(function(dt: number)
		since += dt
		if since >= 0.1 then
			since = 0
			paint()
		end
		glide(dt)
	end)
end
-- (tests)
FriendMarks.paint, FriendMarks.glide, FriendMarks.marks = paint, glide, marks

return FriendMarks
