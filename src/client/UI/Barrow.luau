--[[
	THE BARROW: the monsters a Gravecaller keeps for good, and the lineup that comes when they call
	(Hunter/Graves; the rules are the server's: HunterLive/Risen view and choose).
		Barrow.open({ gui, call, toast, key? })      Barrow.close()      key("call" | "raise") -> "1"?
	From the top: THE LINEUP (its places; a button that calls them or sends them back, one that FILLs the free
	places with the strongest, the MP they ask); WITH YOU NOW, those raised just now, each with KEEP; YOUR
	MONSTERS, each with its picture, its rank, what it asks, and ADD or TAKE OUT and LET GO (which asks once
	more). Lineup full: pick who makes way. Nobody kept yet: how it is done, in three steps.

	EVERY PRESS COUNTS (the owner: "it doesnt let me add muliple"). The page used to wait for each answer and was
	then built anew under your finger: a press meanwhile was lost. Now a press shows at once, goes into a line
	(st.queue) that is sent one by one, and the page changes in place; it is built anew only when somebody comes or goes.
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

-- a picture's model, out of the way of the words
local function pose(pic: any, r: any, z: number)
	local mine = st
	table.insert(st.poses, function()
		if mine ~= st or not pic.Parent or pic:FindFirstChild("View") or (pic:GetAttribute("Who") ~= r.id and not r.raised) then
			return
		end
		local vp = new("ViewportFrame", {
			Name = "View", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = pic,
			Ambient = Color3.fromRGB(150, 178, 178), LightColor = Color3.fromRGB(214, 255, 240), LightDirection = Vector3.new(0.4, -0.8, 1), -- art: lantern light on the model
		})
		local ok, there = pcall(stand, vp, r)
		if not (ok and there) then
			vp:Destroy()
			local m = (require(script.Parent:WaitForChild("Emblem") :: any) :: any).make("act.lantern", 46, Theme.tint.green)
			m.Name, m.AnchorPoint, m.Position = "View", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			m.Parent = pic
			Kit.raise(m, z + 3)
		end
	end)
	if st.posing then
		return
	end
	st.posing = true
	task.spawn(function()
		local n = 0
		while mine.poses[1] do
			pcall(table.remove(mine.poses, 1) :: any)
			n += 1
			if n % 2 == 0 then
				task.wait()
			end
		end
		mine.posing = false
	end)
end

-- the lineup's rules are the server's own (Hunter/Graves), on what it said last
local function rules(view: any): any
	local k = { list = {}, line = table.clone(view.line) }
	for _, r in view.list do
		table.insert(k.list, { id = r.id, r = r.rank, g = r.great, e = r.elite, kills = r.kills })
	end
	return k
end
-- what the page shows: what the server said last, and on it the presses it hasn't answered yet
local function project()
	local v = table.clone(st.base)
	local k = rules(v)
	for _, q in st.queue do
		if q.op == "in" then
			Graves.put(k, q.id, v.places, q.out)
		elseif q.op == "out" then
			Graves.take(k, q.id, v.places)
		elseif q.op == "fill" then
			Graves.fill(k, v.places, v.rank or 6)
		end
	end
	v.line = k.line
	st.view = v
end
local function open_(mine: any): boolean
	return st == mine and mine.w ~= nil and mine.w.frame.Parent ~= nil
end
local function look(mine: any)
	local turn = mine.turn
	local ok, res = pcall(mine.o.call, "hwRisen", {})
	if ok and type(res) == "table" and res.graves and turn == mine.turn and open_(mine) then
		mine.base = res.graves
		project()
		Barrow.refresh()
	end
end
-- one press: shown at once, sent in its turn (also when the page is shut before its turn comes)
local function act(op: string, id: any, loading: any, out: any)
	local mine = st
	mine.turn += 1
	table.insert(mine.queue, { op = op, id = id, out = out, loading = loading })
	if loading then
		loading(true)
	end
	project()
	Barrow.refresh()
	if mine.sending then
		return
	end
	mine.sending = true
	task.spawn(function()
		local lost = false
		while mine.queue[1] do
			local q = mine.queue[1]
			local ok, res = pcall(mine.o.call, "hwRisen", { op = q.op, id = q.id, out = q.out })
			table.remove(mine.queue, 1)
			if q.loading then
				pcall(q.loading, false)
			end
			res = if ok and type(res) == "table" then res else { ok = false, error = "No answer. Try again." }
			if res.error and mine.o.toast then
				mine.o.toast(res.error, if res.ok then nil else C.bad)
			end
			if res.graves then
				mine.base = res.graves
			else
				lost = true
			end
			if open_(mine) then
				project()
				Barrow.refresh()
			end
		end
		mine.sending = false
		-- (they get up a moment after they are chosen: one more look, so that the page says who stands)
		local turn = mine.turn
		task.delay(if lost then 0.3 else 1.2, function()
			if turn == mine.turn and open_(mine) then
				look(mine)
			end
		end)
	end)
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
	if r.waits then
		return "RESTS FOR NOW", C.sub
	elseif r.rests then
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
	local t = pic:FindFirstChild("Tag") or new("TextLabel", {
		Name = "Tag", BackgroundColor3 = C.shade, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X,
		FontFace = F.title, TextSize = Theme.type.small, ZIndex = z + 3, Parent = pic,
	}, { Kit.corner(Theme.radius.tag), Kit.padding(0, 8, 0, 8) })
	t.Visible, t.Text, t.TextColor3 = text ~= "", text, color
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
-- could it go in (in the place of `out`)? -> ok, why not
local function fits(id: any, out: any): (boolean, string?)
	return Graves.put(rules(st.view), id, st.view.places, out)
end
local function add(id: any)
	local ok, why = fits(id)
	if ok then
		act("in", id)
		return
	end
	-- (no place for it: why, and who makes way?)
	st.adding, st.why = id, why
	Barrow.refresh()
	if st.w.body:IsA("ScrollingFrame") then
		st.w.body.CanvasPosition = Vector2.zero
	end
end

-- one of the kept ones, or one that walks with you for now
local function card(parent: Instance, r: any, i: number, size: Vector2, z: number)
	local h = touchH()
	local tall = size.Y - h - 12 - 66
	local fresh = r.raised ~= nil
	local f, pic, line = box(parent, (if fresh then "Now_" .. r.raised else "Raised_" .. tostring(r.id)), i, size, z, tall)
	words(f, tall, r.name, says(r), z)
	local row = new("Frame", { Name = "Act", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, h), ZIndex = z + 1, Parent = f })
	pic:SetAttribute("Who", r.id)
	pose(pic, r, z)
	if fresh then
		local full = #st.view.list >= st.view.slots
		local loadK: any
		local k: any
		k, _, loadK = Kit.button({ parent = row, size = UDim2.new(1, 0, 0, h), zIndex = z + 2, textSize = Theme.type.body, text = if full then (if size.X < 190 then "FULL" else "NO PLACE LEFT") else (if size.X < 190 then "KEEP" else "KEEP FOR GOOD"), style = if full then "secondary" else "primary", onClick = function()
			act("keep", r.raised, loadK)
		end })
		k.Name = "Keep"
		local text, color = tagOf(r, false)
		tag(pic, text, color, z)
		return
	end
	-- (two buttons in one place: which of them is there follows the lineup. A second press right after the first
	-- one, meant for nobody, doesn't take them out again)
	local turned = 0
	local function go(name: string, text: string, style: string, fn: () -> ()): any
		local b = Kit.button({ parent = row, size = UDim2.new(0.58, -4, 0, h), zIndex = z + 2, textSize = Theme.type.body, text = text, style = style, onClick = function()
			if os.clock() - turned >= 0.35 then
				turned = os.clock()
				fn()
			end
		end })
		b.Name = name
		return b
	end
	local in_ = go("Go", "ADD", "primary", function()
		add(r.id)
	end)
	local out_ = go("Out", "TAKE OUT", "secondary", function()
		act("out", r.id)
	end)
	-- (gone for good: it asks once more, on the same button)
	local sure = 0
	local b: any, loadB: any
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
	local id = r.id
	local function update()
		local now = find(id)
		if not now then
			return
		end
		local inLine = table.find(st.view.line, id) ~= nil
		in_.Visible, out_.Visible = not inLine, inLine
		line.Color = if inLine then C.accent else C.stroke
		local t = f:FindFirstChild("Says")
		if t then
			t.Text = says(now)
		end
		local text, color = tagOf(now, inLine)
		tag(pic, text, color, z)
	end
	update()
	table.insert(st.parts, update)
end

-- one place of the lineup
local function place(parent: Instance, i: number, size: Vector2, z: number)
	local tall = size.Y - 48
	local f, pic, line = box(parent, "Place" .. i, i, size, z, tall)
	local title = new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, tall + 4), Size = UDim2.new(1, -16, 0, 20), FontFace = F.title, TextSize = Theme.type.body, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = f })
	local sub = new("TextLabel", { Name = "Says", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, tall + 23), Size = UDim2.new(1, -16, 0, 18), TextSize = Theme.type.small, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 1, Parent = f })
	local hit = new("TextButton", { Name = "Hit", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = z + 5, Parent = f })
	hit.Activated:Connect(function()
		local id = st.view.line[i]
		if not id then
			return
		end
		if not st.adding then
			-- (the next one moves up under the finger: a double tap takes out one)
			if os.clock() - (st.tookAt or 0) >= 0.35 then
				st.tookAt = os.clock()
				act("out", id)
			end
			return
		end
		local ok, why = fits(st.adding, id)
		if not ok then
			if st.o.toast then
				st.o.toast(why, C.bad)
			end
			return
		end
		local new_ = st.adding
		st.adding = nil
		act("in", new_, nil, id)
	end)
	local was: any = false
	local function update()
		local view = st.view
		local id = view.line[i]
		local r = id and find(id)
		local open = i <= view.places
		local swap = st.adding ~= nil and r ~= nil and (fits(st.adding, id))
		if was ~= (r and r.id) then
			was = r and r.id
			for _, c in pic:GetChildren() do
				if c:IsA("GuiObject") then
					c:Destroy()
				end
			end
			pic:SetAttribute("Who", was)
			if r then
				pose(pic, r, z)
			else
				mark(pic, 30, C.faint or C.sub, z)
			end
		end
		hit.Visible = r ~= nil
		f.BackgroundTransparency = if r then 0 else 0.45
		line.Transparency = if r then 0.2 else 0.6
		line.Color = if not r then C.stroke elseif swap then Theme.tint.gold else C.accent
		title.Text = if r then r.name elseif open then "Free" else "Shut"
		title.TextColor3 = if r then C.text else C.sub
		-- (shut: the rank it opens at, Graves.LINE)
		local text = if swap then "SWAP" elseif r then (if r.up or r.rests or r.tired or r.waits then (tagOf(r, false)) else "Ready") elseif open then "ADD one below" else (if size.X < 120 then "At " else "Opens at ") .. LETTER[Graves.opens(i)] .. "-rank"
		sub.Text = text
		sub.FontFace = if swap then F.title else F.uiMedium
		sub.TextColor3 = if swap then Theme.tint.gold elseif r and r.up then C.good else C.sub
	end
	update()
	table.insert(st.parts, update)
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

-- who is on the page: while that stays, it changes in place
local function shape(view: any): string
	local out = { tostring(view.slots), tostring(view.places) }
	for _, r in view.list do
		table.insert(out, tostring(r.id))
	end
	for _, r in view.now or {} do
		table.insert(out, "now" .. tostring(r.raised))
	end
	return table.concat(out, ",")
end
function Barrow.refresh()
	if not (st.w and st.view and st.w.frame.Parent) then
		return
	end
	if st.adding and (not find(st.adding) or table.find(st.view.line, st.adding)) then
		st.adding = nil
	end
	if st.shape ~= shape(st.view) then
		local b = st.w.body
		local at = if b:IsA("ScrollingFrame") then b.CanvasPosition else nil
		Barrow.paint()
		if at then
			b.CanvasPosition = at
		end
		return
	end
	for _, f in st.parts do
		f()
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
	st.parts, st.poses, st.shape = {}, {}, shape(view)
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
	local function count(): string
		local v = st.view
		local great = 0
		for _, id in v.line do
			local r = find(id)
			great += if r and r.great then 1 else 0
		end
		local most = v.greats or Graves.greats(v.places)
		return string.format(if narrow then "%d of %d. Bosses: %d of %d" else "%d of %d. Guardians and bosses: %d of %d", #v.line, v.places, great, most)
	end
	local head = Kit.section(w.body, "YOUR LINEUP", next_(), count())
	local bar = new("Frame", { Name = "Swap", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 64), LayoutOrder = next_(), ZIndex = z, Parent = w.body }, { Kit.corner(8), Kit.stroke(Theme.tint.gold, 1, 0.3) })
	local who = new("TextLabel", { Name = "Words", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -124, 1, 0), FontFace = F.uiMedium, TextSize = if narrow then Theme.type.small else Theme.type.body, TextColor3 = C.text, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 1, Parent = bar })
	local c = Kit.button({ parent = bar, size = UDim2.fromOffset(96, 40), position = UDim2.new(1, -106, 0, 12), zIndex = z + 2, textSize = Theme.type.body, text = "CANCEL", style = "secondary", onClick = function()
		st.adding = nil
		Barrow.refresh()
	end })
	c.Name = "Cancel"
	grid("Lineup", view.mostPlaces or Graves.MOST, if narrow then 100 else 134, if narrow then 128 else 150, function(g, i, size)
		place(g, i, size, z)
	end)
	local h = touchH()
	local foot = new("Frame", { Name = "Call", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if narrow then h + 38 else h), LayoutOrder = next_(), ZIndex = z, Parent = w.body })
	local key = st.o.key and st.o.key("call")
	local wide = if narrow then 170 else 190
	local function caller(name: string, text: string, style: string, op: string): any
		local load: any
		local b: any
		b, _, load = Kit.button({ parent = foot, size = UDim2.fromOffset(wide, h), zIndex = z + 2, textSize = Theme.type.body, text = text .. (if key then "   " .. key else ""), style = style, onClick = function()
			act(op, nil, load)
		end })
		b.Name = name
		return b
	end
	local call, back = caller("CallThem", "CALL THEM", "primary", "call"), caller("SendBack", "SEND BACK", "secondary", "away")
	-- (the strongest that fit into the free places, all at once)
	local full = Kit.button({ parent = foot, size = UDim2.fromOffset(if narrow then 90 else 110, h), position = UDim2.fromOffset(wide + 10, 0), zIndex = z + 2, textSize = Theme.type.body, text = "FILL", style = "secondary", onClick = function()
		local ok, why = Graves.fill(rules(st.view), st.view.places, st.view.rank or 6)
		if ok == 0 then
			if st.o.toast then
				st.o.toast(why)
			end
			return
		end
		act("fill")
	end })
	full.Name = "Fill"
	local left = wide + 110 + 24
	local asks = new("TextLabel", {
		Name = "Asks", BackgroundTransparency = 1, Position = if narrow then UDim2.fromOffset(2, h + 4) else UDim2.fromOffset(left, 0), Size = if narrow then UDim2.new(1, -4, 0, 34) else UDim2.new(1, -left, 1, 0), FontFace = F.uiMedium, TextSize = if narrow then Theme.type.small else Theme.type.body, TextColor3 = C.sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = z + 1, Parent = foot,
	})
	local function update()
		local v = st.view
		local note = head:FindFirstChild("Note")
		if note then
			note.Text = count()
		end
		bar.Visible = st.adding ~= nil
		if st.adding then
			local r = find(st.adding)
			who.Text = string.format("%s Who makes way for %s?", tostring(st.why or "Your lineup is full."), tostring(r and r.name or "it"))
		end
		call.Visible, back.Visible = not v.out, v.out == true
		asks.Text = if v.out then string.format("They take %s MP a second now. Out of a fight it is half.", tostring(v.mp)) else "FILL puts your strongest in. Nobody out: no MP."
	end
	update()
	table.insert(st.parts, update)

	if #now > 0 then
		Kit.section(w.body, "WITH YOU NOW", next_(), "Keep them, or they go when you leave")
		grid("Now", #now, if narrow then 148 else 226, if narrow then 236 else 262, function(g, i, size)
			card(g, now[i], i, size, z)
		end)
	end
	Kit.section(w.body, "YOUR MONSTERS", next_(), string.format("%d of %d", #list, view.slots))
	if #list == 0 then
		Kit.note(w.body, "Keep one of those above, and it is yours for good.", next_())
	else
		grid("Graves", #list, if narrow then 148 else 226, if narrow then 236 else 262, function(g, i, size)
			card(g, list[i], i, size, z)
		end)
	end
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
	st = { o = o, queue = {}, parts = {}, poses = {}, turn = 0 }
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
		st.w, st.base = w, view
		project()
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
