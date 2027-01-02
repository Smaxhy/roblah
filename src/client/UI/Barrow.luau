--[[
	THE BARROW: the monsters a Gravecaller keeps for good, and the lineup that comes when they call
	(Hunter/Graves; the rules are the server's: HunterLive/Risen view and choose).
		Barrow.open({ gui, call, toast, key? })      Barrow.close()      key("call" | "raise") -> "1"?
	From the top: THE LINEUP (its places, a button that calls them or sends them back, the MP they ask);
	WITH YOU NOW, those raised just now, each with KEEP; YOUR MONSTERS, each with its picture, its rank, what
	it asks, and ADD or TAKE OUT and LET GO (which asks once more). Lineup full: pick who makes way.
	Nobody kept yet: how it is done, in three steps.
]]
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Hunter = (game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim"):WaitForChild("Hunter")
local Graves = require(Hunter:WaitForChild("Graves")) :: any

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local Barrow = {}
Barrow.pics = 0 -- (how many models stand in it: the checks)
local LETTER = { "E", "D", "C", "B", "A", "S" }
local OPENS = { "S+", "SS+", "SSS+" }
local st: any = {}

local function stand(vp: ViewportFrame, r: any): boolean
	local Look = require((script.Parent.Parent :: any):WaitForChild("RaisedLook")) :: any
	local model = Look.still(r.kind, r.look, { tall = 10, way = "weak" })
	if not model then
		return false
	end
	local world = Instance.new("WorldModel")
	model.Parent = world
	world.Parent = vp
	Look.frame(model, vp)
	Barrow.pics += 1
	return true
end

local function act(op: string, id: any, loading: any)
	if st.busy then
		return
	end
	st.busy = true
	if loading then
		loading(true)
	end
	local ok, res = pcall(st.o.call, "hwRisen", { op = op, id = id, out = st.out })
	st.out = nil
	st.busy = false
	if loading then
		pcall(loading, false)
	end
	res = if ok and type(res) == "table" then res else { ok = false, error = "No answer. Try again." }
	if res.error and st.o.toast then
		st.o.toast(res.error, C.bad)
	end
	if res.graves and st.w and st.w.frame.Parent then
		st.view = res.graves
		Barrow.paint()
	end
end

local function touchH(): number
	return if (require(script.Parent:WaitForChild("Motion") :: any) :: any).touchOnly() then 44 else 34
end

-- a card's picture place, and whatever it shows
local function box(parent: Instance, name: string, i: number, size: Vector2, z: number, tall: number): (any, any, any)
	local f = new("Frame", { Name = name, BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.fromOffset(size.X, size.Y), LayoutOrder = i, ZIndex = z, Parent = parent }, { Kit.corner(8) })
	local line = Kit.stroke(C.stroke, 1, 0.2)
	line.Parent = f
	local pic = new("Frame", { Name = "Picture", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, tall), ClipsDescendants = true, ZIndex = z, Parent = f }, { -- art: white under the gradient
		Kit.corner(8), new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.panelLo, C.panel) }),
	})
	return f, pic, line
end
local function words(f: Instance, tall: number, title: string, sub: string, z: number)
	new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, tall + 6), Size = UDim2.new(1, -24, 0, 22), Text = title, FontFace = F.title, TextSize = Theme.type.head, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = f })
	new("TextLabel", { Name = "Says", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, tall + 28), Size = UDim2.new(1, -24, 0, 32), Text = sub, FontFace = F.uiMedium, TextSize = Theme.type.small, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = z + 1, Parent = f })
end

local function says(r: any): string
	local what = string.format("%s-rank %s. %s MP a second.", LETTER[r.rank or 1] or "E", if r.great then (if r.great >= 2 then "boss" else "guardian") elseif r.elite then "elite" elseif r.was and r.was ~= "" and r.was ~= r.name then r.was else "monster", tostring(r.mp or 0))
	local n = r.kills or 0
	return if n > 0 then string.format("%s Beat %d.", what, n) else what
end
local function tagOf(r: any, inLine: boolean): (string, any)
	if r.rests then
		return "BACK IN " .. r.rests .. " S", C.sub
	elseif r.tired then
		return "NO MP", Theme.tint.gold
	elseif r.up then
		return "WITH YOU", C.good
	elseif inLine then
		return "IN THE LINEUP", C.good
	end
	local grade = Graves.GRADES[(r.grade or 0) + 1] or ""
	return string.upper(grade), Theme.tint.gold
end
local function tag(pic: any, text: string, color: any, z: number)
	if text ~= "" then
		new("TextLabel", {
			Name = "Tag", BackgroundColor3 = C.shade, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X,
			Text = text, TextColor3 = color, FontFace = F.title, TextSize = Theme.type.small, ZIndex = z + 3, Parent = pic,
		}, { Kit.corner(Theme.radius.tag), Kit.padding(0, 8, 0, 8) })
	end
end
local function view3d(pic: any, z: number): any
	return new("ViewportFrame", {
		Name = "View", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = pic,
		Ambient = Color3.fromRGB(150, 178, 178), LightColor = Color3.fromRGB(214, 255, 240), LightDirection = Vector3.new(0.4, -0.8, 1), -- art: lantern light on the model
	})
end
local function mark(parent: any, size: number, color: any, z: number)
	local m = (require(script.Parent:WaitForChild("Emblem") :: any) :: any).make("act.lantern", size, color)
	m.AnchorPoint, m.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	m.Parent = parent
	Kit.raise(m, z + 2)
end
local function find(id: any): any
	for _, r in st.view.list do
		if r.id == id then
			return r
		end
	end
	return nil
end
local function add(id: any)
	local view = st.view
	local r = find(id)
	local great = false
	for _, x in view.line do
		local o = find(x)
		great = great or (o ~= nil and o.great ~= nil)
	end
	-- (full: who makes way? A great one takes the other great one's place by itself)
	if #view.line >= view.places and not (r and r.great and great) then
		st.adding = id
		Barrow.paint()
		if st.w.toTop then
			st.w.toTop()
		end
		return
	end
	act("in", id)
end

-- one of the kept ones, or one that walks with you for now
local function card(parent: Instance, r: any, i: number, size: Vector2, z: number): any
	local h = touchH()
	local tall = size.Y - h - 12 - 66
	local fresh = r.raised ~= nil
	local inLine = not fresh and table.find(st.view.line, r.id) ~= nil
	local f, pic, line = box(parent, (if fresh then "Now_" .. r.raised else "Raised_" .. tostring(r.id)), i, size, z, tall)
	local vp = view3d(pic, z)
	local text, color = tagOf(r, inLine)
	tag(pic, text, color, z)
	line.Color = if inLine then C.accent else C.stroke
	words(f, tall, r.name, says(r), z)
	local row = new("Frame", { Name = "Act", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, h), ZIndex = z + 1, Parent = f })
	if fresh then
		local full = #st.view.list >= st.view.slots
		local loadK: any
		local k: any
		k, _, loadK = Kit.button({ parent = row, size = UDim2.new(1, 0, 0, h), zIndex = z + 2, textSize = Theme.type.body, text = if full then (if size.X < 190 then "FULL" else "NO PLACE LEFT") else (if size.X < 190 then "KEEP" else "KEEP FOR GOOD"), style = if full then "secondary" else "primary", onClick = function()
			act("keep", r.raised, loadK)
		end })
		k.Name = "Keep"
		return { frame = f, view = vp, pic = pic, r = r }
	end
	local loadA: any, loadB: any
	local a: any
	a, _, loadA = Kit.button({ parent = row, size = UDim2.new(0.58, -4, 0, h), zIndex = z + 2, textSize = Theme.type.body, text = if inLine then "TAKE OUT" else "ADD", style = if inLine then "secondary" else "primary", onClick = function()
		if inLine then
			act("out", r.id, loadA)
		else
			add(r.id)
		end
	end })
	a.Name = "Go"
	-- (gone for good: it asks once more, on the same button)
	local sure = 0
	local b: any
	b, _, loadB = Kit.button({ parent = row, size = UDim2.new(0.42, -4, 0, h), position = UDim2.new(0.58, 4, 0, 0), zIndex = z + 2, textSize = Theme.type.body, text = "LET GO", style = "secondary", onClick = function()
		if os.clock() - sure > 4 then
			sure = os.clock()
			b.Text = "SURE?"
			b.TextColor3 = C.bad
			task.delay(4, function()
				if b.Parent and os.clock() - sure >= 3.9 then
					b.Text = "LET GO"
					b.TextColor3 = C.text
				end
			end)
			return
		end
		act("free", r.id, loadB)
	end })
	b.Name = "Free"
	return { frame = f, view = vp, pic = pic, r = r }
end

-- one place of the lineup
local function place(parent: Instance, i: number, size: Vector2, z: number): any
	local view = st.view
	local r = view.line[i] and find(view.line[i])
	local open = i <= view.places
	local tall = size.Y - 48
	local f, pic, line = box(parent, "Place" .. i, i, size, z, tall)
	local swap = st.adding ~= nil and r ~= nil
	if not r then
		f.BackgroundTransparency = 0.45
		line.Transparency = 0.6
		mark(pic, 30, C.faint or C.sub, z)
	else
		line.Color = if swap then Theme.tint.gold else C.accent
	end
	new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, tall + 4), Size = UDim2.new(1, -16, 0, 20), Text = if r then r.name elseif open then "Free" else "Shut", FontFace = F.title, TextSize = Theme.type.body, TextColor3 = if r then C.text else C.sub, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = f })
	local text = if swap then "SWAP" elseif r then (tagOf(r, false)) elseif open then "ADD one below" else (if size.X < 120 then "At " else "Opens at ") .. (OPENS[i - Graves.LINE[0]] or "SSS+")
	new("TextLabel", { Name = "Says", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, tall + 23), Size = UDim2.new(1, -16, 0, 18), Text = if text == "" or (r and not swap and not (r.up or r.rests or r.tired)) then "Ready" else text, FontFace = if swap then F.title else F.uiMedium, TextSize = Theme.type.small, TextColor3 = if swap then Theme.tint.gold elseif r and r.up then C.good else C.sub, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = f })
	if not r then
		return nil
	end
	local vp = view3d(pic, z)
	local hit = new("TextButton", { Name = "Hit", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = z + 5, Parent = f })
	hit.Activated:Connect(function()
		if st.adding then
			local id = st.adding
			st.adding = nil
			st.out = r.id
			act("in", id)
		else
			act("out", r.id)
		end
	end)
	return { frame = f, view = vp, pic = pic, r = r }
end

local function steps(parent: any, order: number, z: number)
	local f = new("Frame", { Name = "How", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, ZIndex = z, Parent = parent }, { Kit.corner(8), Kit.padding(18, 18, 18, 18), Kit.list(10) })
	local top = new("Frame", { Name = "Mark", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = 1, ZIndex = z, Parent = f })
	mark(top, 52, Theme.tint.green, z)
	new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 2, Text = "Nobody here yet", FontFace = F.title, TextSize = Theme.type.head, TextColor3 = C.text, ZIndex = z + 1, Parent = f })
	local key = st.o.key and st.o.key("raise")
	for i, t in {
		"Beat a monster. It leaves a green light where it fell.",
		if key then "Go to the light and press " .. key .. ". The stronger it is, the more often it fails." else "Go to the light and press RAISE. The stronger it is, the more often it fails.",
		"Open this page while it walks with you, and press KEEP.",
	} do
		new("TextLabel", { Name = "Step" .. i, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 + i, Text = i .. ".  " .. t, FontFace = F.uiMedium, TextSize = Theme.type.body, TextColor3 = C.sub, TextWrapped = true, ZIndex = z + 1, Parent = f })
	end
end

function Barrow.paint()
	local w, view = st.w, st.view
	if not (w and view) then
		return
	end
	local list, now = view.list or {}, view.now or {}
	if w.sub then
		w.sub.Visible = true
		w.sub.Text = string.format(if Kit.sizeOf(w.body).X < 560 then "%d of %d kept. They live on your MP." else "%d of %d kept. They fight for you, and live on your MP.", #list, view.slots)
	end
	w.clear()
	Barrow.pics = 0
	local cards = {}
	st.cards = cards
	local z = w.body.ZIndex + 1
	local gap = 10
	local order = 0
	local function next_(): number
		order += 1
		return order
	end
	-- (cells as wide as there is room for, edge to edge; the width it really gets comes a moment later)
	local function grid(name: string, n: number, least: number, high: number, make: (any, number, Vector2) -> ())
		local function cell(wide: number): (number, Vector2)
			local k = math.max(1, math.floor((wide + gap) / (least + gap)))
			return k, Vector2.new(math.floor((wide - gap * (k - 1)) / k), high)
		end
		local k, size = cell(math.max(240, Kit.sizeOf(w.body).X - 34))
		local g = new("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, math.ceil(n / k) * (size.Y + gap) - gap), LayoutOrder = next_(), ZIndex = z, Parent = w.body }, {
			new("UIGridLayout", { CellSize = UDim2.fromOffset(size.X, size.Y), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		local function fill()
			local wide = g.AbsoluteSize.X
			if wide < 200 then
				return
			end
			local m, s = cell(wide)
			local lay = g:FindFirstChildOfClass("UIGridLayout")
			local want = UDim2.fromOffset(s.X, s.Y)
			if lay and lay.CellSize ~= want then
				lay.CellSize = want
				g.Size = UDim2.new(1, 0, 0, math.ceil(n / m) * (s.Y + gap) - gap)
			end
		end
		g:GetPropertyChangedSignal("AbsoluteSize"):Connect(fill)
		task.defer(fill)
		for i = 1, n do
			make(g, i, size)
		end
	end
	local narrow = Kit.sizeOf(w.body).X < 560
	if #list == 0 and #now == 0 then
		steps(w.body, next_(), z)
		return
	end

	-- the lineup, and the button that calls it
	Kit.section(w.body, "YOUR LINEUP", next_(), string.format("%d of %d", #view.line, view.places))
	if st.adding then
		local r = find(st.adding)
		local bar = new("Frame", { Name = "Swap", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 52), LayoutOrder = next_(), ZIndex = z, Parent = w.body }, { Kit.corner(8), Kit.stroke(Theme.tint.gold, 1, 0.3) })
		new("TextLabel", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -124, 1, 0), FontFace = F.uiMedium, TextSize = Theme.type.body, TextColor3 = C.text, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = string.format("Your lineup is full. Who makes way for %s?", tostring(r and r.name or "it")), ZIndex = z + 1, Parent = bar })
		local c = Kit.button({ parent = bar, size = UDim2.fromOffset(96, 36), position = UDim2.new(1, -106, 0, 8), zIndex = z + 2, textSize = Theme.type.body, text = "CANCEL", style = "secondary", onClick = function()
			st.adding = nil
			Barrow.paint()
		end })
		c.Name = "Cancel"
	end
	grid("Lineup", view.mostPlaces or 6, if narrow then 100 else 134, if narrow then 128 else 150, function(g, i, size)
		local c = place(g, i, size, z)
		if c then
			table.insert(cards, c)
		end
	end)
	local h = touchH()
	local bar = new("Frame", { Name = "Call", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h), LayoutOrder = next_(), ZIndex = z, Parent = w.body })
	local key = st.o.key and st.o.key("call")
	local loadC: any
	local call: any
	call, _, loadC = Kit.button({ parent = bar, size = UDim2.fromOffset(if narrow then 148 else 190, h), zIndex = z + 2, textSize = Theme.type.body, text = (if view.out then "SEND BACK" else "CALL THEM") .. (if key then "   " .. key else ""), style = if view.out then "secondary" else "primary", onClick = function()
		act(if st.view.out then "away" else "call", nil, loadC)
	end })
	call.Name = "CallThem"
	new("TextLabel", {
		Name = "Asks", BackgroundTransparency = 1, Position = UDim2.fromOffset(if narrow then 160 else 204, 0), Size = UDim2.new(1, -(if narrow then 160 else 204), 1, 0), FontFace = F.uiMedium, TextSize = if narrow then Theme.type.small else Theme.type.body, TextColor3 = C.sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		Text = if view.out then string.format("They take %s MP a second now. Out of a fight it is half.", tostring(view.mp)) else "They come in Gates and in the city. Nobody out: no MP.", ZIndex = z + 1, Parent = bar,
	})

	if #now > 0 then
		Kit.section(w.body, "WITH YOU NOW", next_(), "Keep them, or they go when you leave")
		grid("Now", #now, if narrow then 148 else 226, if narrow then 236 else 262, function(g, i, size)
			table.insert(cards, card(g, now[i], i, size, z))
		end)
	end
	Kit.section(w.body, "YOUR MONSTERS", next_(), string.format("%d of %d", #list, view.slots))
	if #list == 0 then
		Kit.note(w.body, "Keep one of those above, and it is yours for good.", next_())
	else
		grid("Graves", #list, if narrow then 148 else 226, if narrow then 236 else 262, function(g, i, size)
			table.insert(cards, card(g, list[i], i, size, z))
		end)
	end
	-- (the models after the words: the window is up at once)
	task.spawn(function()
		for i, c in cards do
			if st.cards ~= cards or not c.frame.Parent then
				return
			end
			local ok, there = pcall(stand, c.view, c.r)
			if not (ok and there) then
				mark(c.pic, 46, Theme.tint.green, c.view.ZIndex)
			end
			if i % 2 == 0 then
				task.wait()
			end
		end
	end)
end

function Barrow.close()
	if st.w then
		st.w.close()
	end
end

function Barrow.open(o: any)
	if st.w and st.w.frame.Parent then
		return
	end
	st = { o = o }
	local mine = st
	Kit.fetch({ parent = o.gui, name = "Barrow", title = "Your monsters", page = true, zIndex = 88 }, function(h: any)
		local ok, res = pcall(o.call, "hwRisen", {})
		if ok and type(res) == "table" and res.ok and res.graves then
			return res.graves
		end
		h.words = if ok and type(res) == "table" then res.error else nil
		return nil
	end, function(view: any)
		if st ~= mine then
			return
		end
		local w: any
		w = Kit.window({ parent = o.gui, name = "Barrow", title = "Your monsters", sub = "They fight for you, and live on your MP.", page = true, zIndex = 88, onClose = function()
			if st == mine then
				st = {}
			end
		end })
		st.w, st.view = w, view
		Barrow.paint()
		local was = Kit.sizeOf(w.body).X
		Kit.resized(o.gui, function()
			if st == mine and w.frame.Parent and math.abs(Kit.sizeOf(w.body).X - was) > 20 then
				was = Kit.sizeOf(w.body).X
				Barrow.paint()
			end
		end)
	end)
end
return Barrow
