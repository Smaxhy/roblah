--[[
	THE LEVELER'S OWN PAGE (docs/LEVELER.md; the rules are the server's: HunterLive/Leveler view).
		LevelerPanel.open(gui, { call, toast, onClose?, view?, tab? })   LevelerPanel.close()   LevelerPanel.isOpen()
	TODAY   their level and the walls it met, the wall ahead and its two ways through, today's three (one chosen
	        pays half again as much), the week's, the standing ones, and how XP works for them
	STATS   every stat and where it came from, what they overcame, what brought the most
	THE AUTHORITY (only who was chosen: client/UI/AuthorityPage)
	Blue, as everything is, and one pale line of their own: the walls on it, broken ones filled.
]]
local Theme = require(script.Parent:WaitForChild("Theme")) :: any
local Kit = require(script.Parent:WaitForChild("Kit")) :: any
local Hunter = (game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim"):WaitForChild("Hunter")
local Lev = require(Hunter:WaitForChild("Leveler")) :: any

local C, F = Theme.colors, Theme.fonts
local new = Kit.new
local PALE = Color3.fromRGB(Lev.PALE[1], Lev.PALE[2], Lev.PALE[3]) -- art: the Leveler's own line

local Panel = {}
Panel.PALE = PALE
local st: any = {}

function Panel.isOpen(): boolean
	return st.w ~= nil and st.w.frame.Parent ~= nil
end
function Panel.close()
	local w = st.w
	st.w = nil
	if w then
		w.close()
	end
end

local function comma(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local left = string.len(s) % 3
	local out = string.gsub(string.sub(s, left + 1), "(%d%d%d)", ",%1")
	return if left == 0 then string.sub(out, 2) else string.sub(s, 1, left) .. out
end
Panel.comma = comma

-- a line of words that takes the height it needs
local function text(parent: Instance, name: string, say: string, size: number, color: Color3, order: number, face: any?): TextLabel
	return new("TextLabel", {
		Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = say, TextWrapped = true, RichText = true,
		TextSize = size, TextColor3 = color, FontFace = face or F.uiMedium, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order,
		ZIndex = (parent :: any).ZIndex + 1, Parent = parent,
	})
end
Panel.text = text
-- a surface on the page, as tall as what is in it; pale: it is the Leveler's own (a fine line on its left)
local function card(parent: Instance, name: string, order: number, size: UDim2?, pale: boolean?): Frame
	local f = new("Frame", { Name = name, BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = size or UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = (parent :: any).ZIndex + 1, Parent = parent }, {
		Kit.corner(8), Kit.stroke(if pale then PALE else C.strokeHi, 1, if pale then 0.5 else 0.86),
	})
	local inside = new("Frame", { Name = "In", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = f.ZIndex + 1, Parent = f }, { Kit.list(6), Kit.padding(12, 14, 12, 14) })
	return inside
end
Panel.card = card
-- words on the left, a number on the right, a bar under both
local function count(parent: Instance, order: number, say: string, have: number, need: number, color: Color3): Frame
	local f = new("Frame", { Name = "Count", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = (parent :: any).ZIndex + 1, Parent = parent }, { Kit.list(4) })
	local line = new("Frame", { Name = "Line", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, ZIndex = f.ZIndex, Parent = f })
	new("TextLabel", { Name = "Say", BackgroundTransparency = 1, Size = UDim2.new(1, -74, 0, 18), AutomaticSize = Enum.AutomaticSize.Y, Text = say, TextWrapped = true, TextSize = 14, FontFace = F.uiMedium, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = f.ZIndex + 1, Parent = line })
	new("TextLabel", { Name = "Have", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(70, 18), Text = if have >= need then "Done" else comma(have) .. " / " .. comma(need), TextSize = 14, FontFace = F.uiBold, TextColor3 = if have >= need then C.good else C.text, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = f.ZIndex + 1, Parent = line })
	Kit.bar({ parent = f, order = 2, height = 5, value = math.clamp(have / math.max(1, need), 0, 1), color = if have >= need then C.good else color, zIndex = f.ZIndex + 1 })
	return f
end
Panel.count = count

local function ask(b: any, action: string, payload: any?, after: (any) -> ())
	if st.busy then
		return
	end
	st.busy = true
	local ok, res = pcall(st.o.call, action, payload)
	st.busy = false
	res = if ok and type(res) == "table" then res else { ok = false, error = "No answer. Try again." }
	if not res.ok then
		st.o.toast(res.error or "Try again.", C.bad)
		return
	end
	if res.toast then
		st.o.toast(res.toast, PALE)
	end
	after(res)
end
Panel.ask = ask

-- ── the head: the level, and the line of walls ──
local function head(body: Instance, v: any)
	local inside = card(body, "Level", 1, nil, true)
	local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 1, ZIndex = inside.ZIndex, Parent = inside })
	new("TextLabel", { Name = "Number", BackgroundTransparency = 1, Size = UDim2.new(0.55, 0, 1, 0), Text = "LEVEL " .. comma(v.level), TextSize = 34, FontFace = F.title, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = inside.ZIndex + 1, Parent = top })
	new("TextLabel", { Name = "Walls", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.45, 0, 1, 0), Text = string.format("%d of %d walls down", v.walls, v.of), TextWrapped = true, TextSize = 14, FontFace = F.uiBold, TextColor3 = PALE, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = inside.ZIndex + 1, Parent = top })
	local stands = v.wall and v.wall.here and v.level == v.wall.at and v.need > 0 and v.into >= v.need - 1
	Kit.bar({ parent = inside, order = 2, height = 8, value = if v.need > 0 then math.clamp(v.into / v.need, 0, 1) else 1, color = if stands then PALE else C.accent, zIndex = inside.ZIndex + 1 })
	text(inside, "Xp", if stands then (if v.held > 0 then string.format("You stand at the wall. %s XP waits behind it.", comma(v.held)) else "You stand at the wall.")
		elseif v.need > 0 then string.format("%s / %s XP to level %s", comma(v.into), comma(v.need), comma(v.level + 1)) else "The highest level there is.", 13, C.sub, 3)
	-- (the pale line: a mark for every wall, filled once it is down)
	local line = new("Frame", { Name = "Line", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 4, ZIndex = inside.ZIndex, Parent = inside })
	new("Frame", { Name = "Thread", BackgroundColor3 = PALE, BackgroundTransparency = 0.72, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 1), ZIndex = inside.ZIndex + 1, Parent = line })
	local all = {}
	for _, w in Lev.WALLS do
		if not w.heir or v.heir then
			table.insert(all, w)
		end
	end
	local at = 0
	for i, w in all do
		local x = (i - 0.5) / #all
		local down, next_ = i <= v.walls, i == v.walls + 1
		if down then
			at = x
		elseif next_ then
			local from = if i > 1 then all[i - 1].at else 0
			at += (x - at) * math.clamp((v.level - from) / (w.at - from), 0, 1)
		end
		local mark = new("Frame", { Name = "Wall" .. w.at, BackgroundColor3 = if down then PALE else C.panelLo, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, 0, 10), Size = UDim2.fromOffset(11, 11), Rotation = 45, ZIndex = inside.ZIndex + 3, Parent = line })
		Kit.stroke(PALE, 1, if down then 0.1 elseif next_ then 0.15 else 0.6).Parent = mark
		new("TextLabel", { Name = "At", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, 20), Size = UDim2.new(1 / #all, 0, 0, 16), Text = tostring(w.at), TextSize = 12, FontFace = F.uiBold, TextColor3 = if down then PALE elseif next_ then C.text else C.sub, ZIndex = inside.ZIndex + 2, Parent = line })
	end
	new("Frame", { Name = "Come", BackgroundColor3 = PALE, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 9), Size = UDim2.new(if v.walls >= #all then 1 else at, 0, 0, 3), ZIndex = inside.ZIndex + 2, Parent = line }, { Kit.corner(3) })
end

local function wall(body: Instance, v: any)
	local w = v.wall
	if not w then
		Kit.section(body, "Walls", 10)
		text(card(body, "NoWall", 11), "Say", "Every wall is down. Nothing stands between you and the last level.", 14, C.text, 1)
		return
	end
	Kit.section(body, if w.here then "You stand at a wall" else "The next wall", 10, if w.here then nil else "at level " .. w.at)
	local inside = card(body, "Wall", 11, nil, w.here)
	text(inside, "Name", w.name, 20, if w.here then PALE else C.text, 1, F.title)
	text(inside, "Say", w.line .. " " .. (if w.here then "Your level stands still until you do one of these." elseif w.near then "What you do from now on counts for it." else string.format("What you do counts for it from level %d on.", w.at - Lev.before(w.at))), 14, C.sub, 2)
	for i, d in w.deeds do
		count(inside, 2 + i, d.say, math.min(d.have, d.need), d.need, PALE)
	end
	local more = if w.n < Lev.FREE_AT then string.format(", and every stat can take %d more.", Lev.WALL_ROOM) elseif w.n == Lev.FREE_AT then ", and no stat has a limit any more." else ", and the way on."
	text(inside, "Gives", string.format("Breaking it: %d points%s", Lev.WALL_POINTS, more), 13, C.sub, 9)
end

local function tasks(body: Instance, v: any, narrow: boolean)
	local left = math.max(0, (v.tomorrow or 0) - os.time())
	Kit.section(body, "Today's three", 20, if left > 3600 then string.format("new ones in %d hours", math.ceil(left / 3600)) elseif left > 0 then string.format("new ones in %d minutes", math.ceil(left / 60)) else nil)
	local picked, over = nil, false
	for _, t in v.tasks do
		if t.picked then
			picked, over = t.id, t.done == true
		end
	end
	if not picked then
		text(body, "PickOne", "All three count. The one you choose pays half again as much.", 13, C.sub, 20)
	end
	for i, t in v.tasks do
		local inside = card(body, "Task_" .. t.id, 20 + i, nil, t.picked)
		local top = new("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 1, ZIndex = inside.ZIndex, Parent = inside })
		new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Size = UDim2.new(1, -96, 1, 0), Text = t.name, TextSize = 17, FontFace = F.uiBold, TextColor3 = if t.done then C.sub else C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = inside.ZIndex + 1, Parent = top })
		new("TextLabel", { Name = "Xp", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 92, 1, 0), Text = comma(t.xp) .. " XP", TextSize = 14, FontFace = F.uiBold, TextColor3 = if t.picked then PALE else C.accentHi, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = inside.ZIndex + 1, Parent = top })
		count(inside, 2, t.say, if t.done then t.need else math.min(t.have, t.need), t.need, C.accent)
		if t.picked and not t.done then
			text(inside, "Chosen", "Chosen: it pays half again as much.", 13, PALE, 3)
		elseif not t.done and not over then
			Kit.button({ text = "Choose this one", name = "Pick", style = "secondary", order = 3, size = UDim2.new(1, 0, 0, 44), zIndex = inside.ZIndex + 1, onClick = function()
				ask(nil, "hwLevelerPick", { id = t.id }, function(res)
					Panel.paint(res.lev)
				end)
			end }).Parent = inside
		end
	end
	local _ = narrow
	if v.week then
		Kit.section(body, "This week's", 30, comma(v.week.xp) .. " XP")
		local inside = card(body, "Week", 31)
		text(inside, "Name", v.week.name, 17, if v.week.done then C.sub else C.text, 1, F.uiBold)
		count(inside, 2, v.week.say, if v.week.done then v.week.need else math.min(v.week.have, v.week.need), v.week.need, C.accent)
	end
	Kit.section(body, "Always there", 40, "three steps each")
	local inside = card(body, "Standing", 41)
	for i, t in v.stand do
		count(inside, i, t.name .. (if t.done then "" else string.format(", step %d", t.step + 1)) .. ": " .. t.say, if t.done then t.need else math.min(t.have, t.need), t.need, C.accent)
	end
end

local function how(body: Instance, v: any)
	Kit.section(body, "How you gain XP", 50)
	local inside = card(body, "How", 51)
	for i, say in v.how do
		text(inside, "How" .. i, say, 14, C.text, i)
	end
end

-- ── the stats ──
local function stats(body: Instance, v: any, narrow: boolean)
	Kit.section(body, "What you overcame", 1, comma(v.over))
	local own = card(body, "Overcame", 2, nil, true)
	text(own, "Gives", string.format("+%.1f%% to every blow, +%.1f%% Health", v.own * 100, v.health * 100), 20, PALE, 1, F.title)
	text(own, "Say", "Only the Leveler has this line. What is stronger than you, and what nobody else would try, makes it longer.", 14, C.sub, 2)
	if #v.won == 0 then
		text(own, "None", "Nothing yet. A Gate above your rank is the quickest way.", 14, C.text, 3)
	end
	for i, w in v.won do
		if i <= 6 then
			local row = new("Frame", { Name = "Won_" .. w.id, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 3 + i, ZIndex = own.ZIndex, Parent = own })
			new("TextLabel", { Name = "Say", BackgroundTransparency = 1, Size = UDim2.new(1, -70, 1, 0), Text = w.name, TextSize = 14, FontFace = F.uiMedium, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = own.ZIndex + 1, Parent = row })
			new("TextLabel", { Name = "N", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 66, 1, 0), Text = comma(w.n), TextSize = 14, FontFace = F.uiBold, TextColor3 = PALE, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = own.ZIndex + 1, Parent = row })
		end
	end
	Kit.section(body, "Your stats", 20, if v.left > 0 then comma(v.left) .. " points to spend" else nil)
	local inside = card(body, "Stats", 21)
	local most = 1
	for _, s in v.stats do
		most = math.max(most, s.value)
	end
	-- (each stat: one bar in three parts, as they came)
	local PARTS = { { "life", C.accent, "your life" }, { "worn", C.accentHi, "gear" }, { "felt", PALE, "points" } }
	for i, s in v.stats do
		local row = new("Frame", { Name = "Stat_" .. s.id, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = i, ZIndex = inside.ZIndex, Parent = inside })
		new("TextLabel", { Name = "Name", BackgroundTransparency = 1, Size = UDim2.new(0.6, 0, 0, 20), Text = s.name, TextSize = 14, FontFace = F.uiBold, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = inside.ZIndex + 1, Parent = row })
		new("TextLabel", { Name = "Value", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.4, 0, 0, 20), Text = comma(s.value), TextSize = 17, FontFace = F.uiBold, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = inside.ZIndex + 1, Parent = row })
		local track = new("Frame", { Name = "Track", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 23), Size = UDim2.new(1, 0, 0, 5), ClipsDescendants = true, ZIndex = inside.ZIndex + 1, Parent = row }, { Kit.corner(3) })
		local x = 0
		local words = {}
		for _, p in PARTS do
			local n = math.max(0, s[p[1]])
			if n > 0 then
				new("Frame", { Name = p[1], BackgroundColor3 = p[2], BorderSizePixel = 0, Position = UDim2.fromScale(x / most, 0), Size = UDim2.fromScale(n / most, 1), ZIndex = inside.ZIndex + 2, Parent = track })
				x += n
				table.insert(words, string.format("%s %s", comma(n), p[3]))
			end
		end
		new("TextLabel", { Name = "From", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 29), Size = UDim2.new(1, 0, 0, 16), Text = if #words > 0 then table.concat(words, ", ") .. (if s.put > s.felt then string.format(" (%d put in)", s.put) else "") else "nothing yet", TextSize = 12, FontFace = F.uiMedium, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = inside.ZIndex + 1, Parent = row })
	end
	text(body, "Limit", if v.cap then string.format("You get a point with every level. Each stat takes up to %d now, and %s.", v.cap, if v.walls + 1 < Lev.FREE_AT then string.format("%d more with the next wall", Lev.WALL_ROOM) else "as much as you like after the next wall") else "You get a point with every level, and there is no limit to what a stat can take. The first ones count most.", 13, C.sub, 30)
	if st.o.onSpend then
		Kit.button({ text = if v.left > 0 then "Spend your points" else "To your build", name = "Spend", style = if v.left > 0 then "primary" else "secondary", order = 31, size = UDim2.new(1, 0, 0, 46), zIndex = (body :: any).ZIndex + 1, onClick = function()
			Panel.close()
			st.o.onSpend()
		end }).Parent = body
	end
	local _ = narrow
end

function Panel.paint(v: any?)
	local w = st.w
	if not w or not w.frame.Parent then
		return
	end
	if type(v) == "table" then
		st.view = v
	end
	v = st.view
	local same = st.painted == st.tab
	local at = if same then w.body.CanvasPosition else Vector2.zero
	w.clear()
	st.painted = st.tab
	local narrow = Kit.sizeOf(st.gui).X < 700
	if st.tab == "stats" then
		stats(w.body, v, narrow)
	elseif st.tab == "authority" then
		(require(script.Parent:WaitForChild("AuthorityPage") :: any) :: any).paint(w.body, v, Panel, st)
	else
		head(w.body, v)
		wall(w.body, v)
		tasks(w.body, v, narrow)
		how(w.body, v)
	end
	if same then
		w.body.CanvasPosition = at
	end
end

-- (this life has just become the Leveler's: the whole window)
function Panel.again(tab: string)
	local o = st and st.o
	if o then
		o.tab, o.view = tab, nil
		Panel.open(st.gui, o)
	end
end
function Panel.open(gui: Instance, o: any)
	Panel.close()
	st = { o = o, gui = gui, tab = o.tab or "today" }
	o.toast = o.toast or function() end
	local function show(view: any)
		st.view = view
		local w = Kit.window({ parent = gui, name = "LevelerPanel", title = "The Leveler", page = true, max = Vector2.new(640, 720), sheet = true, zIndex = 60, onClose = function()
			st.w = nil
			if o.onClose then
				o.onClose()
			end
		end })
		st.w = w
		local items = { { id = "today", text = "Today" }, { id = "stats", text = "Stats" } }
		if view.only then -- (not the Leveler in this life, and THE SYSTEM's heir all the same)
			items, st.tab = { { id = "authority", text = "The Authority" } }, "authority"
		elseif view.heir then
			table.insert(items, { id = "authority", text = "The Authority" })
		elseif st.tab == "authority" then
			st.tab = "today"
		end
		w.tabs(items, function(id)
			st.tab = id
			Panel.paint()
		end, st.tab)
		Panel.paint()
	end
	if type(o.view) == "table" then
		show(o.view)
		return
	end
	local h
	h = Kit.fetch({ parent = gui, name = "LevelerPanel", title = "The Leveler", page = true, max = Vector2.new(640, 720), sheet = true, zIndex = 60, onClose = o.onClose }, function()
		local res, why = Kit.good(o.call("hwLeveler"))
		return res and res.lev, why
	end, show)
	if not h.closed then
		st.w = { frame = h.frame, close = h.close }
	end
end

return Panel
