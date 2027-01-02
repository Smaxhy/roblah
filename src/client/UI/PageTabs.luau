--[[
	PAGES THAT BELONG TOGETHER, UNDER ONE ROW OF TABS (BitLeveling, client).

	Class, Skill tree and Moves were three rows of the menu and three windows; so were Party, the
	players here, and friends. Each keeps its own window and its own key. While one of them is open,
	a row of tabs sits above it, and a press on another tab puts this one away and opens that one.

		local set = PageTabs.new(gui, {
			name = "ClassPages",
			tabs = { { id, title, name = "LadderPanel", open = fn, close = fn }, ... },
			    name: the window's name in `gui` (a modal, a Kit.window or a frame that hides)
			    match?: (Instance) -> boolean     only this one of that name
			    key?: the action whose key opens it: shown after its name, "MOVES  K"
			    when?: () -> boolean              it has a tab only while this is true
		})
		set.open(id?)     that page, or the one that was open last
		set.at() -> id?   which one is open
		set.closed()      puts away whichever is open

	A tall window is moved down only as far as the row needs; a short one hangs right under the row
	(the row itself never moves: it is under the mouse that just pressed it).
]]

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local C = Theme.colors
local new = Kit.new

local PageTabs = {}
PageTabs.H = if Kit.thumb() >= 44 then 50 else 40 -- (a thumb needs 44 of it)
PageTabs.Z = 125

-- (its own key, beside its name: that is how K and J are learned. None on a touch screen, and none where it is tight)
local function hint(tab: any): string
	if not tab.key then
		return ""
	end
	local ok, k = pcall(function()
		return (require(script.Parent:WaitForChild("AllKeys")) :: any).label(tab.key)
	end)
	return if ok and k and #k <= 3 then "  [" .. k .. "]" else ""
end

function PageTabs.new(gui: Instance, o: any): any
	local set: any = { last = o.tabs[1].id }
	local strip: any = nil
	local shownAt: string? = nil
	local fitted: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local tries: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
	local rest: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- (where each stood before it was moved)

	local function width(): number
		local w = 1280
		pcall(function()
			local a = (gui :: any).AbsoluteSize.X
			if a > 1 then
				w = a
			end
		end)
		return w
	end
	local function find(tab: any): any
		local f: any = gui:FindFirstChild(tab.name)
		if f and f:IsA("GuiObject") and f.Visible and (not tab.match or tab.match(f)) then
			return f
		end
		return nil
	end
	-- the window itself, moved clear of the row
	local fit: (any, number) -> ()
	function fit(f: any, top: number)
		local w = f:FindFirstChild("Window") or f
		if fitted[w] then
			return
		end
		local pos, size, anchor = w.AbsolutePosition, w.AbsoluteSize, w.AnchorPoint
		local parent = w.Parent
		local base = if parent and parent:IsA("GuiObject") then parent.AbsolutePosition elseif (gui :: any).AbsolutePosition then (gui :: any).AbsolutePosition else Vector2.zero
		local y, h = pos.Y - base.Y, size.Y
		if w:GetAttribute("Hug") and parent and parent:IsA("GuiObject") and parent.AbsoluteSize.Y > 40 then
			-- (Kit.hug: it is as tall as what has come in so far. Judged at its tallest, or the row
			-- lies over its title and its X as soon as its list is there)
			local ph = parent.AbsoluteSize.Y
			h = math.min(ph * w.Size.Y.Scale + w.Size.Y.Offset, w:GetAttribute("HugMost") or math.huge)
			y = ph * w.Position.Y.Scale + w.Position.Y.Offset - h * anchor.Y
		end
		if size.Y < 40 then
			-- (just made, not laid out yet: its row lay over its title and its X. Asked again in a moment)
			tries[w] = (tries[w] or 0) + 1
			if tries[w] < 20 then
				task.delay(0.03, function()
					if w.Parent and strip then
						fit(f, top)
					end
				end)
			end
			return
		end
		fitted[w] = true
		rest[w] = rest[w] or { w.Size, w.Position, w.AutomaticSize, w.AnchorPoint }
		if y >= top then
			-- (a short one stood in the middle of the screen, far under its own tabs: it hangs from them.
			-- By its top edge, so it stays there while its list comes in)
			if anchor.Y == 0.5 then
				w.AnchorPoint = Vector2.new(anchor.X, 0)
				w.Position = UDim2.new(w.Position.X.Scale, w.Position.X.Offset, 0, top)
			end
			return
		end
		local bottom = math.max(y + h, top + 200)
		w.AutomaticSize = Enum.AutomaticSize.None
		w.Size = UDim2.new(w.Size.X.Scale, w.Size.X.Offset, 0, bottom - top)
		w.Position = UDim2.new(w.Position.X.Scale, w.Position.X.Offset, 0, top + (bottom - top) * anchor.Y)
	end

	function set.at(): string?
		for _, tab in o.tabs do
			if find(tab) then
				return tab.id
			end
		end
		return nil
	end
	local function refresh()
		local at, f = nil, nil
		for _, tab in o.tabs do
			f = find(tab)
			if f then
				at = tab.id
				break
			end
		end
		if not at then
			if strip and not set.moving then
				strip:Destroy()
				strip, shownAt = nil, nil
			end
			return
		end
		set.last = at
		local narrow = width() < 700
		local y = if narrow then 58 else 9
		if shownAt ~= at or not strip or not strip.Parent then
			if strip then
				strip:Destroy()
			end
			shownAt = at
			strip = new("Frame", { Name = o.name or "PageTabs", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = if narrow then UDim2.new(1, -12, 0, PageTabs.H) else UDim2.fromOffset(math.min(420, 140 * #o.tabs), PageTabs.H), BackgroundColor3 = C.panel, BorderSizePixel = 0, ZIndex = PageTabs.Z, Parent = gui }, { Kit.corner(10), Kit.stroke(C.strokeHi, 1, Kit.KEYLINE) })
			local items = {}
			for _, tab in o.tabs do
				if not tab.when or tab.when() then
					table.insert(items, { tab.id, tab.title .. hint(tab) })
				end
			end
			Kit.segments({ parent = strip, items = items, at = at, zIndex = PageTabs.Z + 1, size = UDim2.fromScale(1, 1), onPick = function(id: string)
				set.open(id)
			end })
		end
		fit(f, y + PageTabs.H + (if narrow then 6 else 8))
	end

	function set.closed()
		for _, tab in o.tabs do
			if find(tab) then
				pcall(tab.close)
			end
		end
	end
	function set.open(id: string?)
		local want = nil
		for _, tab in o.tabs do
			if tab.id == (id or set.last) and (not tab.when or tab.when()) then
				want = tab
			end
		end
		want = want or o.tabs[1]
		if find(want) then
			return
		end
		set.moving = true
		set.closed()
		local ok, err = pcall(want.open)
		set.moving = false
		if not ok then
			warn("[PageTabs] " .. want.title .. ": " .. tostring(err))
		end
		refresh()
	end

	-- (a phone is turned with one of them open: it goes back to its own place and is moved clear of the
	-- row again. It kept the height of the screen before, and hung out of this one)
	Kit.resized(gui, function()
		for w, r in rest do
			if Kit.alive(w) then
				w.Size, w.Position, w.AutomaticSize, w.AnchorPoint = r[1], r[2], r[3], r[4]
			end
		end
		table.clear(rest)
		table.clear(fitted)
		table.clear(tries)
		task.wait()
		task.wait() -- (laid out again)
		if Kit.alive(gui) then
			shownAt = nil
			refresh()
		end
	end)

	-- (whichever key or button opened or closed one of them)
	local gone = false
	gui.Destroying:Connect(function()
		gone = true
	end)
	local function soon()
		task.defer(function()
			-- (the whole screen may be put away between the two)
			local here = not gone and pcall(function()
				return gui:FindFirstChild(o.tabs[1].name)
			end)
			if here then
				refresh()
			end
		end)
	end
	local names: { [string]: boolean } = {}
	for _, tab in o.tabs do
		names[tab.name] = true
	end
	local function watch(c: Instance)
		if names[c.Name] then
			if c:IsA("GuiObject") then
				c:GetPropertyChangedSignal("Visible"):Connect(soon)
			end
			soon()
		end
	end
	gui.ChildAdded:Connect(watch)
	gui.ChildRemoved:Connect(function(c)
		if names[c.Name] then
			soon()
		end
	end)
	for _, c in gui:GetChildren() do
		watch(c)
	end
	set.refresh = refresh
	return set
end

return PageTabs
