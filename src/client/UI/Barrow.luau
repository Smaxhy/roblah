--[[
	THE BARROW: the great ones a Gravecaller keeps, and who of them walks along (Hunter/Graves; the rules are
	the server's: HunterLive/Risen view and choose). Guardians and bosses you beat and raised stay here for
	good, each by its name.
		Barrow.open({ gui, call, toast })      Barrow.close()
	A card: it, as it stands beside you; its name, what it was, how many have fallen to it; one button to
	have it walk with you or rest, and LET GO, which asks once more. A place that is empty says how it fills,
	one that is still shut says when it opens. When every place is taken and a new one walks with you, a
	line on top says so, and each card has GIVE PLACE.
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
	local ok, res = pcall(st.o.call, "hwRisen", { op = op, id = id })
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
	local what = string.format("%s-rank %s", LETTER[r.rank or 1] or "E", if (r.great or 1) >= 2 then "boss" else "guardian")
	local n = r.kills or 0
	return what .. (if n > 0 then string.format(". %d %s fallen to it.", n, if n == 1 then "has" else "have") else ". It hasn't fought for you yet.")
end

local function card(parent: Instance, r: any, i: number, size: Vector2, z: number): any
	local h = touchH()
	local tall = size.Y - h - 12 - 66
	local f, pic, line = box(parent, "Raised_" .. tostring(r.id), i, size, z, tall)
	local vp = new("ViewportFrame", {
		Name = "View", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = pic,
		Ambient = Color3.fromRGB(150, 178, 178), LightColor = Color3.fromRGB(214, 255, 240), LightDirection = Vector3.new(0.4, -0.8, 1), -- art: lantern light on the model
	})
	local grade = Graves.GRADES[r.grade or 1] or ""
	local tag = if r.rests then "BACK IN " .. r.rests .. " S" elseif r.walks then "WALKS WITH YOU" elseif grade ~= "" then string.upper(grade) else ""
	if tag ~= "" then
		new("TextLabel", {
			Name = "Tag", BackgroundColor3 = C.shade, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X,
			Text = tag, TextColor3 = if r.rests then C.sub elseif r.walks then C.good else Theme.tint.gold, FontFace = F.title, TextSize = Theme.type.small, ZIndex = z + 3, Parent = pic,
		}, { Kit.corner(Theme.radius.tag), Kit.padding(0, 8, 0, 8) })
	end
	line.Color = if r.walks then C.accent else C.stroke
	words(f, tall, r.name, says(r), z)
	local row = new("Frame", { Name = "Act", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, h), ZIndex = z + 1, Parent = f })
	local fresh = st.view.fresh ~= nil
	local loadA: any, loadB: any
	local a: any
	a, _, loadA = Kit.button({ parent = row, size = UDim2.new(0.6, -4, 0, h), zIndex = z + 2, textSize = Theme.type.body, text = if fresh then "GIVE PLACE" elseif r.walks then "REST" else "WALK WITH ME", style = if r.walks and not fresh then "secondary" else "primary", onClick = function()
		act(if fresh then "swap" elseif r.walks then "rest" else "walk", r.id, loadA)
	end })
	a.Name = "Go"
	-- (gone for good: it asks once more, on the same button)
	local sure = 0
	local b: any
	local setB: any
	b, setB, loadB = Kit.button({ parent = row, size = UDim2.new(0.4, -4, 0, h), position = UDim2.new(0.6, 4, 0, 0), zIndex = z + 2, textSize = Theme.type.body, text = "LET GO", style = "secondary", onClick = function()
		if os.clock() - sure > 4 then
			sure = os.clock()
			b.Text = "SURE?"
			task.delay(4, function()
				if b.Parent and os.clock() - sure >= 3.9 then
					b.Text = "LET GO"
				end
			end)
			return
		end
		act("free", r.id, loadB)
	end })
	b.Name = "Free"
	local _ = setB
	return { frame = f, view = vp, pic = pic, r = r }
end

local function empty(parent: Instance, i: number, size: Vector2, z: number, title: string, sub: string)
	local tall = size.Y - 78
	local f, pic, line = box(parent, "Empty" .. i, i, size, z, tall)
	f.BackgroundTransparency = 0.45
	line.Transparency = 0.6
	local mark = (require(script.Parent:WaitForChild("Emblem") :: any) :: any).make("act.lantern", 46, C.faint or C.sub)
	mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	mark.Parent = pic
	Kit.raise(mark, z + 2)
	words(f, tall, title, sub, z)
end

function Barrow.paint()
	local w, view = st.w, st.view
	if not (w and view) then
		return
	end
	local list = view.list or {}
	if w.sub then
		w.sub.Visible = true
		w.sub.Text = string.format("%d of %d places taken. One great one walks with you.", #list, view.slots or 3)
	end
	w.clear()
	Barrow.pics = 0
	st.cards = {}
	local z = w.body.ZIndex + 1
	local gap = 10
	local top = 1
	if view.fresh then
		-- (a new one, and no room: what to do about it, once)
		local bar = new("Frame", { Name = "Fresh", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = top, ZIndex = z, Parent = w.body }, { Kit.corner(8), Kit.padding(10, 14, 10, 14), Kit.stroke(Theme.tint.gold, 1, 0.3) })
		new("TextLabel", {
			Name = "Words", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, FontFace = F.uiMedium, TextSize = Theme.type.body, TextColor3 = C.text, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format("%s walks with you, but every place is taken. Give it one of these, or it stays only until you leave.", tostring(view.fresh.name)), ZIndex = z + 1, Parent = bar,
		})
		top += 1
	end
	local most = view.most or 6
	local function cell(wide: number): (number, Vector2)
		local n = math.max(1, math.floor((wide + gap) / (226 + gap)))
		return n, Vector2.new(math.floor((wide - gap * (n - 1)) / n), if wide < 480 then 262 else 270)
	end
	local n, size = cell(math.max(240, Kit.sizeOf(w.body).X - 34))
	local grid = new("Frame", { Name = "Graves", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, math.ceil(most / n) * (size.Y + gap)), LayoutOrder = top, ZIndex = z, Parent = w.body }, {
		new("UIGridLayout", { CellSize = UDim2.fromOffset(size.X, size.Y), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	-- (the width it really gets: filled from edge to edge)
	local function fill()
		local wide = grid.AbsoluteSize.X
		if wide < 200 then
			return
		end
		local k, s = cell(wide)
		local lay = grid:FindFirstChildOfClass("UIGridLayout")
		local want = UDim2.fromOffset(s.X, s.Y)
		if lay and lay.CellSize ~= want then
			lay.CellSize = want
			grid.Size = UDim2.new(1, 0, 0, math.ceil(most / k) * (s.Y + gap))
		end
	end
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(fill)
	task.defer(fill)
	for i, r in list do
		st.cards[i] = card(grid, r, i, size, z)
	end
	for i = #list + 1, most do
		if i <= (view.slots or 3) then
			empty(grid, i, size, z, "Empty", "Beat a guardian or a boss, then raise it.")
		else
			empty(grid, i, size, z, "Shut", "Opens at " .. (OPENS[i - Graves.SLOTS[0]] or "SSS+") .. ".")
		end
	end
	-- (the models after the words: the window is up at once)
	local mine = st.cards
	task.spawn(function()
		for i, c in mine do
			if st.cards ~= mine or not c.frame.Parent then
				return
			end
			local ok, there = pcall(stand, c.view, c.r)
			if not (ok and there) then
				local mark = (require(script.Parent:WaitForChild("Emblem") :: any) :: any).make("act.lantern", 46, Theme.tint.green)
				mark.AnchorPoint, mark.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
				mark.Parent = c.pic
				Kit.raise(mark, c.view.ZIndex + 1)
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
	Kit.fetch({ parent = o.gui, name = "Barrow", title = "The Barrow", page = true, zIndex = 88 }, function(h: any)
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
		w = Kit.window({ parent = o.gui, name = "Barrow", title = "The Barrow", sub = "One great one walks with you.", page = true, zIndex = 88, onClose = function()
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
