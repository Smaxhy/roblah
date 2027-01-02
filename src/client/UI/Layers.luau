--[[
	WHO HAS THE SCREEN (BitLeveling, client). One owner for every window, card, question and result,
	so two of them are never on the screen together. (docs/GUI.md, "The order of the screen")

	The fixed order, back to front:
		1 hud      bars, the one line, the corner, pills         (never registered: always at the back)
		2 menu     the ten entries, the fight's own menu
		2 panel    a window: map, bag, party, class, boards ...
		2 card     a decision in your life
		3 ask      a question over any of them (leave the Gate?)
		4 results  what a Gate gave
		5 scene    a cutscene, Rank Day, YOU FELL
	  mod        the mod menu, a tool: over everything, and nothing hides or closes it but itself. Only
	             the windows (panel, menu, ask) step aside for it; a card, results or a scene go on under it
	(An answer to a press, client/Notices, is one slim line beside the window: UI/Alerts.)

	Only ONE entry shows: the highest kind, and the newest of that kind. What it covers is hidden,
	not lost, and comes back when it goes. Kit.window, HunterUi.modal, NpcProfile's modal, Sheets,
	Prompt, EventCard and the rest register themselves; a window made by hand calls one of:

		Layers.open(frame, { kind?, close?, scrim?, bar? })   a frame that is destroyed when it closes
		                             (bar: a full page that leaves the top strip free, for the way home)
		Layers.toggle(frame, { kind?, close?, shade? })   a frame that is kept and shown or hidden

		Layers.top() -> entry?       Layers.up() -> boolean     is a window in the way of the city?
		Layers.press(fn)             a key, the corner or a menu row: what it opens takes the place of
		                             what was open, instead of lying over it
		Layers.back() -> boolean     Backspace or B: closes the one on top
		Layers.clear()               you're going somewhere else: every window goes
		Layers.onChange(fn)
]]

local Layers = {}
Layers.RANK = { menu = 1, panel = 1, full = 1, card = 1, ask = 2, results = 3, scene = 4, mod = 9 }

local entries: { any } = {}
local listeners: { () -> () } = {}
local seq = 0
local shownTop: any = nil
local placing = false

local function guiOf(inst: any): any
	local p = inst
	while p and not p:IsA("ScreenGui") do
		p = p.Parent
	end
	return p
end
local function alive(e: any): boolean
	if e.gone or not e.frame.Parent then
		return false
	end
	if (e.toggle and not e.on) or (e.kind == "scene" and not e.frame.Visible) then
		return false
	end
	local g = guiOf(e.frame)
	return g ~= nil and g.Enabled ~= false
end
function Layers.top(): any
	local best: any = nil
	for _, e in entries do
		if alive(e) and (not best or e.rank > best.rank or (e.rank == best.rank and e.seq > best.seq)) then
			best = e
		end
	end
	return best
end
function Layers.up(): boolean
	return Layers.top() ~= nil
end

local function show(e: any, on: boolean)
	if on == not e.hidden then
		return
	end
	e.hidden = not on
	pcall(function()
		e.frame.Visible = on
		if e.scrim then
			e.scrim.Visible = on
		end
	end)
end
-- does `top` hide `e`?
local function hides(top: any, e: any): boolean
	if e == top or e.kind == "scene" or e.kind == "mod" then
		return false
	end
	return top.kind ~= "mod" or (e.rank <= 2 and e.kind ~= "card")
end
local function place()
	if placing then
		return
	end
	placing = true
	local top = Layers.top()
	-- (under the mod menu the rest keep their own order)
	local under: any = nil
	if top and top.kind == "mod" then
		for _, e in entries do
			if e.kind ~= "mod" and alive(e) and (e.kind == "card" or e.rank > 2) and (not under or e.rank > under.rank or (e.rank == under.rank and e.seq > under.seq)) then
				under = e
			end
		end
	end
	for _, e in table.clone(entries) do
		if alive(e) and e ~= under and (hides(top, e) or (under ~= nil and hides(under, e))) then
			if e.toggle then
				-- (a kept frame's Visible is its own "open": it is closed, not hidden)
				if e.close then
					pcall(e.close)
				end
			else
				show(e, false)
			end
		end
	end
	if top then
		show(top, true)
	end
	if under then
		show(under, true)
	end
	placing = false
	if top ~= shownTop then
		shownTop = top
		for _, fn in table.clone(listeners) do
			task.spawn(pcall, fn)
		end
	end
end
Layers.refresh = place

local function drop(e: any)
	if e.gone then
		return
	end
	e.gone = true
	local i = table.find(entries, e)
	if i then
		table.remove(entries, i)
	end
	place()
end

function Layers.open(frame: any, o: any?): any
	local opts = o or {}
	seq += 1
	local kind = opts.kind or "panel"
	local e: any = { frame = frame, kind = kind, rank = Layers.RANK[kind] or 1, close = opts.close, scrim = opts.scrim, seq = seq, name = opts.name or frame.Name, bar = opts.bar }
	function e.drop()
		drop(e)
	end
	table.insert(entries, e)
	pcall(function()
		frame.Destroying:Connect(function()
			drop(e)
			-- (the dark behind it goes too, whoever took the window down: left alone it lay over the
			-- whole screen, and every press landed on it)
			local s = e.scrim
			if s then
				task.delay(0.5, function()
					for _, other in entries do
						if other.scrim == s and not other.gone then
							return
						end
					end
					pcall(s.Destroy, s)
				end)
			end
		end)
	end)
	if kind == "scene" then
		-- (a scene's layer may be kept and shown again)
		pcall(function()
			frame:GetPropertyChangedSignal("Visible"):Connect(place)
		end)
	end
	place()
	return e
end

-- A PRESS BESIDE A WINDOW CLOSES IT, but not in the window's first moment: the second press of a
-- quick double one landed there, and the window was gone before it was seen (a button "does nothing")
Layers.FRESH = 0.35
function Layers.tapOut(b: any, fn: () -> ())
	local born = os.clock()
	pcall(function()
		b:GetPropertyChangedSignal("Visible"):Connect(function()
			if b.Visible then
				born = os.clock()
			end
		end)
	end)
	b.Activated:Connect(function()
		if os.clock() - born > Layers.FRESH then
			fn()
		end
	end)
end

function Layers.toggle(frame: any, o: any?): any
	local opts = o or {}
	local kind = opts.kind or "panel"
	local e: any = { frame = frame, kind = kind, rank = Layers.RANK[kind] or 1, toggle = true, on = false, seq = 0, name = opts.name or frame.Name }
	e.close = opts.close or function()
		frame.Visible = false
	end
	local shade: any = nil
	local function paint()
		if opts.shade == nil then
			return
		end
		if e.on and not shade then
			shade = Instance.new("TextButton")
			shade.Name = frame.Name .. "Scrim"
			shade.Text = ""
			shade.AutoButtonColor = false
			shade.Active = true
			shade.BackgroundColor3 = opts.shade
			shade.BackgroundTransparency = opts.see or 0.45
			shade.BorderSizePixel = 0
			shade.Position = UDim2.fromOffset(0, -80)
			shade.Size = UDim2.new(1, 0, 1, 160)
			shade.ZIndex = frame.ZIndex - 1
			shade.Parent = frame.Parent
			Layers.tapOut(shade, function()
				e.close()
			end)
		elseif not e.on and shade then
			shade:Destroy()
			shade = nil
		end
	end
	local function look()
		local on = frame.Visible == true
		if on == e.on then
			return
		end
		e.on = on
		if on then
			seq += 1
			e.seq = seq
		end
		paint()
		place()
	end
	table.insert(entries, e)
	frame:GetPropertyChangedSignal("Visible"):Connect(look)
	pcall(function()
		frame.Destroying:Connect(function()
			e.on = false
			paint()
			drop(e)
		end)
	end)
	look()
	return e
end

local function shut(e: any)
	if e.close then
		pcall(e.close)
	end
	if not e.toggle and not e.gone then
		local f, s = e.frame, e.scrim
		drop(e)
		pcall(function()
			f:Destroy()
			if s then
				s:Destroy()
			end
		end)
	end
end

-- ASKED TO CLOSE, AND STILL THERE: the window this thing is in is taken down for it (Kit.closeButton, on a
-- second press that changed nothing) -> was there one
function Layers.force(inst: any): boolean
	for _, e in table.clone(entries) do
		if not e.gone and not e.toggle and e.kind ~= "card" and e.kind ~= "scene" and (e.frame == inst or inst:IsDescendantOf(e.frame)) then
			warn("[Layers] " .. tostring(e.name) .. " didn't close: taken down")
			shut(e)
			return true
		end
	end
	return false
end

-- the ones hidden behind the top window go for good
local function trim()
	local top = Layers.top()
	for _, e in table.clone(entries) do
		if e ~= top and e.hidden and not e.gone and (e.kind == "panel" or e.kind == "menu" or e.kind == "full") then
			shut(e)
		end
	end
end
function Layers.press(fn: () -> ())
	trim()
	fn()
	trim()
end

function Layers.back(): boolean
	local e = Layers.top()
	if not e or not e.close or e.kind == "card" or e.kind == "scene" then
		return false
	end
	local ok, err = pcall(e.close)
	if not ok then
		warn("[Layers] " .. tostring(e.name) .. ": " .. tostring(err))
		if not e.toggle then
			shut(e)
		else
			pcall(function()
				e.frame.Visible = false
			end)
		end
	end
	return true
end

-- every window goes; a life's decision, a Gate's results and a scene stay (they have their own end)
function Layers.clear()
	for _, e in table.clone(entries) do
		if not e.gone and (e.rank <= 2 and e.kind ~= "card") and (not e.toggle or e.on) then
			shut(e)
		end
	end
	place()
end

function Layers.onChange(fn: () -> ())
	table.insert(listeners, fn)
end

-- where an answer goes while a window is up: under it, or over it on a phone whose sheet stands on
-- the bottom edge; "head": a phone's page with no room beside it (the forge), its top line left of the X
function Layers.gap(): string?
	local e = Layers.top()
	if not e then
		return nil
	end
	local where = "bottom"
	pcall(function()
		local f = e.frame:FindFirstChild("Window") or e.frame
		local g = guiOf(e.frame)
		local below = g.AbsolutePosition.Y + g.AbsoluteSize.Y - f.AbsolutePosition.Y - f.AbsoluteSize.Y
		local above = f.AbsolutePosition.Y - g.AbsolutePosition.Y
		-- (the room over it is under Roblox's own bar: an answer can't stand there)
		local bar = if g.IgnoreGuiInset then game:GetService("GuiService"):GetGuiInset().Y else 0
		if below < 36 and above >= 36 then
			where = if g.AbsoluteSize.X < 700 and above - bar < 36 then "head" else "top"
		end
	end)
	return where
end

function Layers.list(): { any }
	return entries
end

return Layers
