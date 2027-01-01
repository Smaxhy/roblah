--[[
	THE MOD MENU (admins only; the server checks every action: server/Admin.luau).

		AdminMenu.open(ctx) -> { close, isClosed }      AdminMenu.again(ctx)     the last thing, once more
		AdminMenu.hook(ctx, toggle)                     the keys: MOD (Backquote, or F2) and "again" (=)

	Nothing in here knows an action by name. The server sends the menu as data, to an admin only
	(server/AdminTools/Actions), UI/AdminIndex finds things in it, and this draws it:

		the search      has the keyboard as it opens: type a few letters, Enter runs the top one.
		                "money 5000" and "level 300" take their number from the search too
		the groups      Start (pinned, last used), Me, Build, Fight, Gates, City, Life, Items,
		                World, Players, Checks
		the settings    a small strip over a group that uses them: rank, stars, class, place...
		the list        a dozen rows whatever its length: the rows are used again as it scrolls
		the foot        what the last press did, "Do it again", "Put my life back", "Stay open"

	What was pinned, used last, and set stays for the session. A row that shows something in the
	world closes the menu so it can be seen (unless Stay open is on).
]]

local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Sheets = require(script.Parent.Sheets)
local Layout = require(script.Parent.Layout)
local Index = require(script.Parent.AdminIndex)
local SaveNotice = require(script.Parent.SaveNotice)

local C = Theme.colors
local F = Theme.fonts
local new = Kit.new

local AdminMenu = {}

-- the session's memory
local mem = {
	index = nil :: any, state = nil :: any, knobs = {} :: { [string]: any },
	pins = {} :: { string }, last = {} :: { any }, group = "start", stay = false, target = nil :: number?, marks = nil :: any, scroll = {} :: { [string]: number },
}
AdminMenu.mem = mem

local ROW, HEAD, GAP = 48, 30, 4
local GOOD_START = { "heal", "monarch", "difficulty", "tryMove", "bossFight", "weapon", "event" }
-- (pinned for somebody who never pinned anything; theirs to take off)
local FIRST_PINS = { "presets:end", "gateOpen", "switches:never", "go", "guided" }

local function binds(): any
	local ok, B = pcall(function()
		return require(script.Parent.Parent:FindFirstChild("Binds") :: any)
	end)
	return if ok then B else nil
end
local function keyLabel(id: string): string
	local B = binds()
	local ok, text = pcall(function()
		return B.label(id)
	end)
	return if ok and type(text) == "string" then text else ""
end
AdminMenu.keyLabel = keyLabel

-- (what the screen does by itself: UI/AdminLocal, when a row says c = "...")
local function localTools(): any
	local m = script.Parent:FindFirstChild("AdminLocal")
	if not m then
		return nil
	end
	local ok, mod = pcall(require, m :: any)
	if not ok then
		warn("[mod menu] " .. tostring(mod))
		return nil
	end
	return mod
end

local current: any = nil

local function takeState(res: any)
	if type(res) == "table" and type(res.admin) == "table" then
		local st = res.admin
		if st.catalog and st.catalog.menu then
			local tools = localTools()
			if tools and tools.names then
				pcall(tools.names, st.catalog) -- (what only this screen knows: its cutscenes)
			end
			mem.index = Index.build(st.catalog)
			for id, k in st.catalog.menu.knobs do
				if mem.knobs[id] == nil then
					mem.knobs[id] = if k.at ~= nil then k.at elseif k.items then k.items[1][1] else nil
				end
			end
			st.catalog = nil
		end
		if mem.index then
			mem.index.cat.codes = st.codes
			mem.index.cat.players = st.players
			mem.index.cat.mine = (st.tools and st.tools.mine) or {}
		end
		mem.state = st
		-- (what they pinned and marked before, from their own save: once)
		if mem.marks == nil then
			local L = localTools()
			mem.marks = if L and L.checks then L.checks.unpack(st.tools and st.tools.marks) else {}
			for id in string.gmatch((st.tools and st.tools.favs) or table.concat(FIRST_PINS, "\n"), "[^\n]+") do
				if not table.find(mem.pins, id) then
					table.insert(mem.pins, id)
				end
			end
		end
	end
end

local function playerOf(id: number?): any
	for _, p in (mem.state and mem.state.players) or {} do
		if p.userId == id then
			return p
		end
	end
	return nil
end

-- is this one theirs now, or on now?
local function isNow(e: any): string?
	local a = e.a
	if a.c == "walk" then
		local m = mem.marks and mem.marks[string.sub(a.id, 6)]
		return if m and m.mark and e.patch and e.patch.mark == m.mark then "NOW" else nil
	end
	local who = playerOf(mem.target)
	local life = who and who.life
	-- ("@on": a switch of the tester's own, not something their life has)
	local list = if a.toggle == "@on" then mem.state and mem.state.tools and mem.state.tools.on elseif a.toggle and life then life[a.toggle] else nil
	if list and e.item and table.find(list, e.item.id) then
		return "HAS"
	end
	if not a.now then
		return nil
	end
	local at = nil
	if a.now == "world" then
		at = mem.state and mem.state.worldActive
	elseif a.now == "graphics" then
		local L = localTools()
		at = L and L.graphics and L.graphics()
	elseif a.now == "daily" then
		at = mem.state and mem.state.daily
	elseif life then
		at = life[a.now]
	end
	local v = if e.item then e.item.id elseif e.patch then (if e.patch.id ~= nil then e.patch.id else e.patch[a.now]) else nil
	return if at ~= nil and v == at then "NOW" else nil
end

-- why it can't run here (nil: it can)
local function blocked(a: any): string?
	if a.studio and not (mem.state and mem.state.studio) then
		return "Only in Studio."
	end
	if a.city and not (mem.state and mem.state.liveCity) then
		return "The city isn't running."
	end
	return nil
end

-- one press, wherever it came from: { label, payload, c, shut, value }
local function send(ctx: any, job: any, done: (any) -> ())
	if job.c then
		local L = localTools()
		local fn = L and L.run and L.run[job.c]
		local ok, res = pcall(function()
			return fn(ctx, job, mem)
		end)
		done(if ok and type(res) == "table" then res else { ok = false, error = "That isn't here." })
		return
	end
	if job.payload.op == "bossFight" or job.payload.op == "bossAgain" then
		local L = localTools()
		if L and L.unseen then
			pcall(L.unseen) -- (its entrance plays whole, though they have met)
		end
	end
	ctx.actions.adminCall(job.payload, function(res)
		takeState(res)
		local L = localTools()
		if res.ok and res.data and L and L.got then
			pcall(L.got, ctx, res.data, job)
		end
		done(res)
	end)
end

local function remember(job: any)
	for i, j in mem.last do
		if j.id == job.id then
			table.remove(mem.last, i)
			break
		end
	end
	table.insert(mem.last, 1, job)
	while #mem.last > 6 do
		table.remove(mem.last)
	end
end

-- what a press is answered with. A card it put into your own life can't be seen from the city or a
-- Gate (res.card, server/Admin): the answer says where it is
local function wordsOf(ctx: any, res: any): string
	if not res.ok then
		return res.error or "That didn't work."
	end
	local words = res.toast or "Done."
	if res.card and ctx.inCity and ctx.inCity() then
		words ..= " The card waits in your life: press MY LIFE."
	end
	if mem.state and mem.state.notSaved then
		words ..= " " .. SaveNotice.SHORT
	end
	return words
end

local working = false
function AdminMenu.again(ctx: any)
	local job = mem.last[1]
	if not job then
		if ctx.toast then
			ctx.toast("Nothing to do again yet.")
		end
		return
	end
	if working then
		return
	end
	working = true
	send(ctx, job, function(res)
		working = false
		local words = wordsOf(ctx, res)
		if current and not current.isClosed() then
			current.said(words, res.ok)
		elseif ctx.toast then
			ctx.toast(words)
		end
	end)
end

-- one thing from the menu's list with the menu closed (the walk's bar), on yourself
function AdminMenu.press(ctx: any, id: string)
	local e = mem.index and mem.index.byId[id]
	if not e then
		if ctx.toast then
			ctx.toast("That isn't here any more.")
		end
		return
	end
	local why = blocked(e.a)
	if why then
		if ctx.toast then
			ctx.toast(why)
		end
		return
	end
	send(ctx, { id = e.id, name = e.n, payload = Index.payload(e, mem.knobs), c = e.a.c }, function(res)
		if ctx.toast then
			ctx.toast(wordsOf(ctx, res))
		end
	end)
end

-- one of the open menu's things, by its id (what a press on its row does)
function AdminMenu.run(id: string, value: any?)
	local e = mem.index and mem.index.byId[id]
	if current and e then
		current.run(e, value)
	end
end

function AdminMenu.hook(ctx: any, toggle: () -> ())
	UserInputService.InputBegan:Connect(function(input, processed)
		local B = binds()
		if B and B.capturing then
			return
		end
		local f2 = input.KeyCode == Enum.KeyCode.F2
		local isMod = f2 or (B ~= nil and B.isKey("mod", input))
		-- (the search has the keyboard while it is open: a key that types nothing still closes it;
		-- the Backquote it would type closes it from the box, below)
		local typing = false
		pcall(function()
			typing = UserInputService:GetFocusedTextBox() ~= nil
		end)
		if isMod and (f2 or (not processed and not typing)) then
			toggle()
		elseif not processed and not typing and B ~= nil and B.isKey("modAgain", input) then
			AdminMenu.again(ctx)
		end
	end)
end

function AdminMenu.open(ctx: any, layer: Instance?)
	-- (over Rank Day, YOU FELL and the curtain, under the loading screen: UI/Layers "mod")
	local gui = new("ScreenGui", { Name = "LifeSimModMenu", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 160, Parent = if layer then layer:FindFirstAncestorOfClass("PlayerGui") or layer.Parent.Parent else game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") })
	local room = new("Frame", { Name = "Room", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = gui })
	local scale = new("UIScale", { Parent = room })
	local abs = gui.AbsoluteSize
	local s = if abs.X > 0 then Layout.scaleFor(abs) else 1
	scale.Scale = s
	room.Size = UDim2.fromOffset(math.max(320, abs.X / s), math.max(320, abs.Y / s))
	local wide = abs.X / s >= 760
	local touch = false
	pcall(function()
		touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end)

	local closed = false
	local conns: { any } = {}
	local handle: any = {}
	local w: any
	local function finish()
		if closed then
			return
		end
		closed = true
		local at = table.find(Sheets.stack, handle.close)
		if at then
			table.remove(Sheets.stack, at)
		end
		for _, c in conns do
			pcall(function()
				c:Disconnect()
			end)
		end
		if current == handle then
			current = nil
		end
		task.delay(0.16, function()
			gui:Destroy()
		end)
	end
	w = Kit.window({ parent = room, name = "ModMenu", title = "Mod menu", sub = "Loading...", page = true, kind = "mod", size = Vector2.new(980, 720), zIndex = 5, onClose = finish })
	function handle.close()
		w.close()
		finish()
	end
	function handle.isClosed(): boolean
		return closed
	end
	table.insert(Sheets.stack, handle.close)
	current = handle

	-- ── the page: search, groups, settings, list, foot ──
	local frame = w.frame
	w.body.Visible = false
	local Z = 7
	local navW = if wide then 148 else 0
	local pad = if wide then 16 else 10
	local top = 78
	local search = new("TextBox", {
		Name = "Search", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromOffset(pad, top), Size = UDim2.new(1, -pad * 2 - (if wide then 200 else 0), 0, 44),
		Text = "", PlaceholderText = if wide then "Find anything: a weapon, a card, a place, \"money 5000\"" else "Find anything", PlaceholderColor3 = C.faint, ClearTextOnFocus = false,
		FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z, Parent = frame,
	}, { Kit.corner(8), Kit.stroke(C.strokeHi, 1, 0.7), Kit.padding(0, 14, 0, 14) }) :: any
	local who = Kit.button({ name = "ModWho", text = "Me", plain = true, style = "secondary", size = if wide then UDim2.fromOffset(188, 44) else UDim2.new(1, -198, 0, 32), position = if wide then UDim2.new(1, -pad, 0, top) else UDim2.fromOffset(142, 13), anchor = if wide then Vector2.new(1, 0) else nil, textSize = 13, corner = 8, zIndex = Z, parent = frame, onClick = function()
		handle.go("players")
	end })
	who.TextWrapped = false
	who.TextTruncate = Enum.TextTruncate.AtEnd
	local bodyTop = top + 44 + 10
	local navSet: ((string) -> ())? = nil
	local navButtons: { [string]: TextButton } = {}
	local nav: any = nil
	if wide then
		nav = new("Frame", { Name = "Groups", BackgroundTransparency = 1, Position = UDim2.fromOffset(pad, bodyTop), Size = UDim2.new(0, navW, 1, -bodyTop - 60), ZIndex = Z, Parent = frame }, { Kit.list(3) })
	else
		bodyTop += 46
	end
	local side = if wide then pad + navW + 14 else pad
	-- the crumb of an opened list: Back, its name, how many
	local crumb = new("Frame", { Name = "Crumb", BackgroundTransparency = 1, Position = UDim2.fromOffset(side, bodyTop), Size = UDim2.new(1, -side - pad, 0, 36), Visible = false, ZIndex = Z, Parent = frame })
	Kit.button({ name = "ModBack", text = "Back", plain = true, style = "ghost", size = UDim2.fromOffset(72, 32), textSize = 13, corner = 8, zIndex = Z, parent = crumb, onClick = function()
		handle.back()
	end })
	local crumbText = new("TextLabel", { Name = "CrumbText", BackgroundTransparency = 1, Position = UDim2.fromOffset(84, 0), Size = UDim2.new(1, -84, 0, 32), Text = "", RichText = true, FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z, Parent = crumb })
	local strip = new("Frame", { Name = "Settings", BackgroundTransparency = 1, Position = UDim2.fromOffset(side, bodyTop), Size = UDim2.new(1, -side - pad, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = Z, Parent = frame }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local footH = if wide then 60 else 88 -- (a phone: what was said has its own line over the buttons)
	local view = new("ScrollingFrame", {
		Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(side, bodyTop), Size = UDim2.new(1, -side - pad, 1, -bodyTop - footH), CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.strokeHi, ZIndex = Z, Parent = frame,
	}) :: any
	local empty = new("TextLabel", { Name = "Empty", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), Text = "", FontFace = F.ui, TextSize = 14, TextColor3 = C.faint, TextWrapped = true, Visible = false, ZIndex = Z, Parent = view })
	local foot = new("Frame", { Name = "Foot", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, footH), ZIndex = Z, Parent = frame }, { Kit.padding(0, pad, 0, pad) })
	new("Frame", { Name = "Rule", BackgroundColor3 = C.strokeHi, BackgroundTransparency = 0.86, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), ZIndex = Z, Parent = foot })
	local said = new("TextLabel", { Name = "ModSaid", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, if wide then 6 else 4), Size = if wide then UDim2.new(1, -430, 1, -12) else UDim2.new(1, 0, 0, 34), Text = "", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.sub, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z, Parent = foot })
	local tray = new("Frame", { Name = "Tray", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = if wide then UDim2.new(0, 420, 1, 0) else UDim2.new(1, 0, 0, 48), ZIndex = Z, Parent = foot }, { Kit.list(6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center) })
	local function small(name: string, text: string, order: number, width: number, fn: () -> ()): TextButton
		return Kit.button({ name = name, text = text, plain = true, style = "secondary", size = UDim2.fromOffset(width, 36), order = order, textSize = 12, corner = 8, zIndex = Z, parent = tray, onClick = fn })
	end

	local page: any = { group = mem.group } -- { group, drill = action | nil, knob = id | nil, form = action | nil, query }
	local armed: any = nil -- { key, at }: a press that has to be made twice
	local values: { [string]: string } = {} -- what was typed in the rows' boxes
	local paint: () -> ()
	local refill: () -> ()

	function handle.said(words: string, ok: boolean?)
		said.Text = words
		said.TextColor3 = if ok == false then C.bad else C.good
		paint()
	end

	local again = small("ModAgain", "Again", 1, 92, function()
		AdminMenu.again(ctx)
	end)
	local backBtn = small("ModRestore", "Put my life back", 2, 134, function()
		handle.run(mem.index and mem.index.byId.restore)
	end)
	local stay = small("ModStay", "", 3, 112, function()
		mem.stay = not mem.stay
		handle.foot()
	end)
	backBtn.Visible = false
	stay.Visible = wide
	function handle.foot()
		local k = keyLabel("modAgain")
		again.Text = if not touch and k ~= "" then "Again  [" .. k .. "]" else "Again"
		again.Visible = #mem.last > 0
		stay.Text = if mem.stay then "Stay open: on" else "Stay open: off"
		local me = playerOf(mem.target)
		backBtn.Visible = me ~= nil and me.saved == true
	end

	-- ── one press ──
	local running = false
	function handle.run(e: any, value: any?)
		if not e or running or closed then
			return
		end
		local a = e.a
		local why = blocked(a)
		if why then
			handle.said(why, false)
			return
		end
		if a.list and not e.item and not e.patch then
			page = { group = page.group, drill = a, from = page }
			search.Text = ""
			refill()
			return
		end
		if a.form then
			page = { group = page.group, form = a, from = page }
			refill()
			return
		end
		if a.c == "pick" then
			mem.target = e.item.id
			handle.said("Now acting on " .. e.item.name .. ".", true)
			refill()
			return
		end
		if a.inp and not e.patch and value == nil and e.value == nil then
			local typed = values[a.id]
			value = if a.inp[3] then typed else tonumber(typed)
			if value == nil or value == "" then
				handle.said(if a.inp[3] then "Type it in the box first." else "Type a number in the box first.", false)
				return
			end
		elseif a.inp and a.inp[3] and e.patch then
			value = values[a.id]
		end
		local payload = Index.payload(e, mem.knobs, value)
		if a.me then
			payload.target = mem.target
		end
		if a.toggle and e.item and isNow(e) == "HAS" then
			payload.on = false
		end
		local key = e.id .. "|" .. tostring(payload.target)
		if armed and armed.key == key and os.clock() - armed.at < 5 then
			payload.sure = true
			armed = nil
		elseif a.ask then
			armed = { key = key, at = os.clock() }
			handle.said(a.ask .. " Press again to do it.", false)
			return
		end
		running = true
		said.Text = "..."
		said.TextColor3 = C.sub
		local job = { id = e.id, name = e.n, payload = payload, c = a.c, arg = a.arg }
		send(ctx, job, function(res)
			running = false
			if res.ask then
				armed = { key = key, at = os.clock() }
			elseif res.ok and not payload.sure then
				remember(job)
			end
			local words = wordsOf(ctx, res)
			if closed then
				if ctx.toast then
					ctx.toast(words)
				end
				return
			end
			if res.ok and (a.shut or res.shut) and not mem.stay then
				handle.close()
				if ctx.toast then
					ctx.toast(words)
				end
				return
			end
			handle.head()
			handle.foot()
			handle.said(words, res.ok == true)
			if page.group == "start" or (page.drill and page.drill.fresh) then
				refill()
			end
		end)
	end

	-- ── the list ──
	local items: { any } = {}
	local tops: { number } = {}
	local rows: { any } = {}
	local boxOf: any = nil
	local filling = false
	-- (a phone's buttons under their row: a second line of them when they don't fit in one)
	local function linesOf(a: any): number
		local width = 0
		for _, c in a.chips do
			width += #tostring(c[1]) * 7.2 + 24
		end
		return if width > 325 then 2 else 1
	end
	local function heightOf(it: any): number
		if it.head then
			return HEAD
		end
		local a = it.e.a
		return if not wide and not it.flat and a.chips and not it.e.patch then ROW + 8 + 36 * linesOf(a) else ROW
	end

	local function chipsOf(row: any, it: any)
		local a = it.e.a
		local want = if it.flat or it.e.patch or it.e.item then {} else a.chips or {}
		if #want > 0 and not row.tray then
			row.tray = new("Frame", { Name = "Chips", BackgroundTransparency = 1, ZIndex = Z + 1, Parent = row.b }, { Kit.list(4, Enum.FillDirection.Horizontal, if wide then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center) })
			row.tray:FindFirstChildOfClass("UIListLayout").Wraps = not wide
		end
		if row.tray then
			row.tray.Visible = #want > 0
		end
		for i = 1, math.max(#want, #row.chips) do
			local b = row.chips[i]
			local c = want[i]
			if c and not b then
				local n = i
				b = new("TextButton", { AutoButtonColor = false, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 32), FontFace = F.uiBold, TextSize = 12, LayoutOrder = n, ZIndex = Z + 2, Parent = row.tray }, { Kit.corner(8), Kit.padding(0, 10, 0, 10) })
				b.Activated:Connect(function()
					local cur = row.it
					handle.run(mem.index.byId[cur.e.a.id .. "/" .. n])
				end)
				row.chips[i] = b
			end
			if b then
				b.Visible = c ~= nil
				if c then
					b.Name = "Chip_" .. a.id .. "_" .. i
					b.Text = c[1]
					local on = isNow(mem.index.byId[a.id .. "/" .. i])
					b.BackgroundColor3 = if on then C.accent else C.panel
					b.TextColor3 = if on then C.onAccent else C.text
				end
			end
		end
		return #want > 0
	end

	-- (pins are kept in the tester's own save, once the pressing stops)
	local keeping = 0
	local function keepPins()
		keeping += 1
		local mine = keeping
		task.delay(1.5, function()
			if mine == keeping then
				ctx.actions.adminCall({ op = "keep", favs = if #mem.pins == 0 then "none" else string.sub(table.concat(mem.pins, "\n"), 1, 3900) }, function() end)
			end
		end)
	end

	local function makeRow(): any
		local row: any = { chips = {} }
		local b = new("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = C.panelHi, BorderSizePixel = 0, ZIndex = Z, Parent = view }, { Kit.corner(8) })
		row.b = b
		row.title = new("TextLabel", { Name = "Title", BackgroundTransparency = 1, FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 1, Parent = b })
		row.sub = new("TextLabel", { Name = "Sub", BackgroundTransparency = 1, FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Z + 1, Parent = b })
		row.tag = new("TextLabel", { Name = "Tag", BackgroundTransparency = 1, FontFace = F.uiBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = Z + 1, Parent = b })
		row.pin = new("TextButton", { Name = "Pin", AutoButtonColor = false, BackgroundTransparency = 1, Text = "Pin", FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.faint, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 0), Size = UDim2.fromOffset(54, ROW), ZIndex = Z + 2, Parent = b })
		b.MouseEnter:Connect(function()
			if row.it and not row.it.head then
				b.BackgroundColor3 = C.panelHi:Lerp(C.strokeHi, 0.12)
			end
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundColor3 = C.panelHi
		end)
		b.Activated:Connect(function()
			local it = row.it
			if not it or it.head then
				return
			end
			if it.job then
				-- (a press from before, as it was)
				remember(it.job)
				AdminMenu.again(ctx)
				return
			end
			local e = it.e
			if e.alone == false and not e.item then
				return -- (its buttons are what is pressed)
			end
			handle.run(e.of or e, e.value)
		end)
		row.pin.Activated:Connect(function()
			local it = row.it
			local id = it and it.e and (it.e.of or it.e).id
			if not id then
				return
			end
			local at = table.find(mem.pins, id)
			if at then
				table.remove(mem.pins, at)
			else
				table.insert(mem.pins, id)
			end
			keepPins()
			if page.group == "start" and not page.drill and search.Text == "" then
				refill()
			else
				paint()
			end
		end)
		return row
	end

	local function box(row: any, it: any): boolean
		local a = it.e.a
		local on = a.inp ~= nil and not it.flat and not it.e.patch and not it.e.item and it.e.value == nil
		if on and not row.box then
			row.box = new("TextBox", { BackgroundColor3 = C.panelLo, BorderSizePixel = 0, ClearTextOnFocus = false, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, PlaceholderColor3 = C.faint, ZIndex = Z + 2, Parent = row.b }, { Kit.corner(8), Kit.padding(0, 8, 0, 8) })
			row.box:GetPropertyChangedSignal("Text"):Connect(function()
				if row.it and row.it.e and not row.binding then
					values[row.it.e.a.id] = row.box.Text
				end
			end)
			row.box.FocusLost:Connect(function(enter)
				if enter and row.it and row.it.e then
					values[row.it.e.a.id] = row.box.Text
					handle.run(row.it.e)
				end
			end)
		end
		if row.box then
			row.box.Visible = on
			if on then
				row.binding = true
				row.box.Name = "Box_" .. a.id
				row.box.PlaceholderText = a.inp[2]
				row.box.Text = values[a.id] or ""
				row.binding = false
			end
		end
		return on
	end

	local function bind(row: any, i: number)
		local it = items[i]
		local b = row.b
		row.it = it
		if not it then
			b.Visible = false
			return
		end
		b.Visible = true
		b.Position = UDim2.fromOffset(0, tops[i])
		b.Size = UDim2.new(1, -8, 0, heightOf(it) - GAP)
		row.pin.Visible = it.head == nil
		if it.head then
			b.Name = "Head"
			b.BackgroundTransparency = 1
			b.Selectable = false
			row.title.Text = it.head
			row.title.TextColor3 = C.sub
			row.title.TextSize = 12
			row.title.Position = UDim2.fromOffset(2, 6)
			row.title.Size = UDim2.new(1, 0, 1, -6)
			row.sub.Visible, row.tag.Visible = false, false
			if row.tray then
				row.tray.Visible = false
			end
			if row.box then
				row.box.Visible = false
			end
			return
		end
		local e = it.e
		local a = e.a
		b.Name = "ModAct_" .. e.id
		b.BackgroundTransparency = 0
		b.Selectable = true
		b.BackgroundColor3 = C.panelHi
		local why = blocked(a)
		local hasChips = chipsOf(row, it)
		local hasBox = box(row, it)
		local pinned = table.find(mem.pins, (e.of or e).id) ~= nil
		row.pin.Name = "Pin_" .. e.id
		row.pin.Text = if pinned then "Pinned" else "Pin"
		row.pin.TextColor3 = if pinned then C.accentHi else C.faint
		row.pin.Visible = it.job == nil and not (a.c == "pick")
		-- the words at the left, what it says about itself (or its buttons) at the right
		local tag, tone = nil, C.sub
		if armed and armed.key == e.id .. "|" .. tostring(if a.me then mem.target else nil) then
			tag, tone = "Press again", C.bad
		elseif it.tag then
			tag = it.tag
		elseif isNow(e) then
			tag, tone = isNow(e), C.accentHi
		elseif a.list and not e.item and not e.patch then
			tag = Format.number(#Index.children(mem.index, a)) .. "  >"
		elseif a.form then
			tag = ">"
		elseif a.stat then
			local p = playerOf(mem.target)
			local L = p and p.life
			local at = L and (if a.stat == "money" then L.money elseif a.stat == "age" then L.age elseif a.stat == "sanity" then L.sanity elseif a.stat == "renown" then L.renown else L.stats[a.stat])
			tag = if at ~= nil then "now " .. Format.number(at) else nil
		elseif a.now == "level" and not e.patch then
			local p = playerOf(mem.target)
			tag = nil
			it.sub = p and p.life and p.life.level and "Now " .. p.life.level .. "." or nil
		elseif a.now == "points" and not e.patch then
			local p = playerOf(mem.target)
			tag = nil
			it.sub = p and p.life and p.life.points and string.format("%s to spend in the skill tree.", Format.number(p.life.points)) or nil
		end
		local text = if it.flat or not e.short then e.n else (if page.drill then e.short else e.n)
		row.title.Text = text
		row.title.TextSize = 14
		row.title.TextColor3 = if why then C.faint elseif a.danger then C.bad else C.text
		if a.c == "walk" and not e.patch then
			local m = mem.marks and mem.marks[string.sub(a.id, 6)]
			it.sub = m and m.note or nil
		end
		local line = why or it.sub or (if it.flat or e.item or not e.patch then e.s else nil)
		row.sub.Text = line or ""
		row.sub.Visible = line ~= nil and line ~= ""
		local right = 58
		if hasBox then
			local bw = if a.inp[3] then (if wide then 260 else 150) else 92
			row.box.Size = UDim2.fromOffset(bw, 32)
			row.box.AnchorPoint = Vector2.new(1, 0)
			row.box.Position = UDim2.new(1, -right, 0, 6)
			right += bw + 6
		end
		local left = 12
		local used = right
		if hasChips then
			if wide then
				row.tray.AnchorPoint = Vector2.new(1, 0)
				row.tray.Position = UDim2.new(1, -right, 0, 0)
				row.tray.Size = UDim2.new(0.64, -right + 40, 0, ROW - GAP)
				used = nil :: any
			else
				row.tray.AnchorPoint = Vector2.new(0, 0)
				row.tray.Position = UDim2.fromOffset(10, ROW - 6)
				row.tray.Size = UDim2.new(1, -14, 0, 4 + 36 * linesOf(row.it.e.a))
			end
		end
		row.tag.Visible = tag ~= nil
		if tag then
			row.tag.Text = tag
			row.tag.TextColor3 = tone
			row.tag.AnchorPoint = Vector2.new(1, 0)
			row.tag.Position = UDim2.new(1, -right, 0, 0)
			row.tag.Size = UDim2.fromOffset(100, ROW - GAP)
			if used then
				used += 104
			end
		end
		local width = if used then UDim2.new(1, -left - used, 0, 0) else UDim2.new(0.36, -left - 34, 0, 0)
		local two = row.sub.Visible
		row.title.Position = UDim2.fromOffset(left, if two then 5 else 0)
		row.title.Size = width + UDim2.fromOffset(0, if two then 19 else ROW - GAP)
		row.sub.Position = UDim2.fromOffset(left, 23)
		row.sub.Size = width + UDim2.fromOffset(0, 16)
	end

	-- (only the rows in sight exist: a list of six thousand is a dozen buttons)
	function paint()
		if closed then
			return
		end
		local h = view:GetAttribute("H") or 400
		local y = view.CanvasPosition.Y / s
		-- the first row in sight
		local lo, hi = 1, #items
		while lo < hi do
			local mid = (lo + hi) // 2
			if tops[mid] + heightOf(items[mid]) <= y then
				lo = mid + 1
			else
				hi = mid
			end
		end
		local n = 0
		local i = lo
		while i <= #items and tops[i] < y + h do
			n += 1
			if not rows[n] then
				rows[n] = makeRow()
			end
			bind(rows[n], i)
			i += 1
		end
		for k = n + 1, #rows do
			rows[k].b.Visible = false
			rows[k].it = nil
		end
	end
	table.insert(conns, view:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if not filling and search.Text == "" and not (page.drill or page.form or page.knob) then
			mem.scroll[page.group] = view.CanvasPosition.Y / s
		end
		paint()
	end))
	table.insert(conns, view:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		paint()
	end))

	-- ── the settings over a group ──
	local function settings(actions: { any }): number
		for _, c in strip:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local seen, n, lines, x = {}, 0, 1, 0
		local most = if wide then 980 - side - pad else abs.X / s * 0.94 - pad * 2
		for _, a in actions do
			for _, id in a.k or {} do
				if not seen[id] and not blocked(a) then
					seen[id] = true
					n += 1
					local k = mem.index.cat.menu.knobs[id]
					local width
					local cell = new("Frame", { Name = "Knob_" .. id, BackgroundTransparency = 1, LayoutOrder = n, ZIndex = Z, Parent = strip })
					if k.items then
						local each = 34
						for _, it in k.items do
							each = math.max(each, #it[2] * 8 + 14)
						end
						width = math.min(each * #k.items, most)
						local segs = {}
						local at = 1
						for i, it in k.items do
							table.insert(segs, { tostring(i), it[2] })
							if it[1] == mem.knobs[id] then
								at = i
							end
						end
						Kit.segments({ parent = cell, name = "Parts", items = segs, at = tostring(at), size = UDim2.new(1, 0, 0, 34), zIndex = Z, onPick = function(pick)
							mem.knobs[id] = k.items[tonumber(pick) :: number][1]
							refill()
						end }).Position = UDim2.fromOffset(0, 18)
					else
						width = 150
						local name = k.none
						for _, it in mem.index.cat[k.list] or {} do
							if it.id == mem.knobs[id] then
								name = it.name
							end
						end
						local b = Kit.button({ name = "Set_" .. id, text = name .. "  >", plain = true, style = "secondary", size = UDim2.new(1, 0, 0, 34), position = UDim2.fromOffset(0, 18), textSize = 13, corner = 8, zIndex = Z, parent = cell, onClick = function()
							page = { group = page.group, knob = id, from = page }
							search.Text = ""
							refill()
						end })
						b.TextWrapped = false
						b.TextTruncate = Enum.TextTruncate.AtEnd
					end
					new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), Text = k.name, FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z, Parent = cell })
					cell.Size = UDim2.fromOffset(width, 54)
					if x > 0 and x + width > most then
						lines += 1
						x = 0
					end
					x += width + 10
				end
			end
		end
		local h = if n > 0 then lines * 54 + (lines - 1) * 10 + 10 else 0
		-- (the Checks page opens with how the game runs here)
		if page.group == "checks" and not page.drill then
			local L = localTools()
			if L and L.checks then
				h += L.checks.panel(strip, math.floor(most), Z)
			end
		end
		return h
	end

	-- the boxes of a small page (making a code)
	local form = new("Frame", { Name = "Form", BackgroundTransparency = 1, Visible = false, ZIndex = Z, Parent = frame }, { Kit.list(8) })
	local function drawForm(a: any)
		for _, c in form:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local boxes = {}
		for i, f in a.form do
			boxes[i] = new("TextBox", { Name = "Form_" .. f[1], BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 40), Text = "", PlaceholderText = f[2], PlaceholderColor3 = C.faint, ClearTextOnFocus = false, FontFace = F.uiMedium, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i, ZIndex = Z, Parent = form }, { Kit.corner(8), Kit.padding(0, 12, 0, 12) })
		end
		Kit.button({ name = "FormGo", text = a.n, style = "primary", size = UDim2.new(1, 0, 0, 44), order = 99, textSize = 14, zIndex = Z, parent = form, onClick = function()
			local payload = table.clone(a.p)
			for i, f in a.form do
				local v = boxes[i].Text
				if v ~= "" then
					payload[f[1]] = if f[3] then tonumber(v) else v
				end
			end
			if a.me then
				payload.target = mem.target
			end
			send(ctx, { id = a.id, name = a.n, payload = payload }, function(res)
				if not closed then
					handle.said(if res.ok then (res.toast or "Done.") else (res.error or "That didn't work."), res.ok == true)
				end
			end)
		end })
	end

	-- ── what the list holds ──
	function refill()
		if closed then
			return
		end
		handle.head()
		handle.foot()
		items = {}
		local index = mem.index
		local q = search.Text
		local knobH, crumbH = 0, 0
		empty.Visible = false
		form.Visible = false
		strip.Visible = false
		crumb.Visible = false
		if index then
			local function line(e: any, more: any?)
				local it = more or {}
				it.e = e
				table.insert(items, it)
			end
			local inside = page.drill or page.form or page.knob
			if inside then
				crumb.Visible = true
				crumbH = 42
			end
			if page.form then
				crumbText.Text = Format.escape(page.form.n)
				form.Visible = true
				drawForm(page.form)
			elseif page.knob then
				local k = index.cat.menu.knobs[page.knob]
				local id = page.knob
				crumbText.Text = Format.escape(k.name)
				local function choice(v: any, name: string, sub: string?)
					if q == "" or string.find(string.lower(name), string.lower(q), 1, true) then
						line({ id = "knob_" .. tostring(v), n = name, s = sub, a = { id = "knob", c = "knob" } }, { tag = if mem.knobs[id] == v then "NOW" else "", set = { id, v } })
					end
				end
				choice(nil, k.none)
				for _, it in index.cat[k.list] or {} do
					choice(it.id, it.name, it.sub)
				end
			elseif page.drill then
				local a = page.drill
				local all = Index.children(index, a)
				crumbText.Text = string.format("%s  <font color=\"#%s\">%s</font>", Format.escape(a.n), C.faint:ToHex(), Format.number(#all))
				local want = string.lower(q)
				for _, e in all do
					if want == "" or string.find(e.low, want, 1, true) or string.find(e.more, want, 1, true) then
						line(e)
					end
				end
				knobH = settings({ a })
			elseif q ~= "" then
				for _, e in Index.find(index, q) do
					line(e, { flat = true, sub = e.s })
				end
			elseif page.group == "start" then
				if #mem.pins > 0 then
					table.insert(items, { head = "Pinned" })
					for _, id in mem.pins do
						if index.byId[id] then
							line(index.byId[id], { flat = index.byId[id].alone ~= false and index.byId[id].a.inp == nil })
						end
					end
				end
				if #mem.last > 0 then
					table.insert(items, { head = "Last used" })
					for _, job in mem.last do
						local e = index.byId[job.id]
						if e then
							line(e, { flat = true, job = job, tag = "Again", sub = "" })
						end
					end
				end
				table.insert(items, { head = "Good to start with" })
				for _, id in GOOD_START do
					if index.byId[id] and not table.find(mem.pins, id) then
						line(index.byId[id])
					end
				end
			else
				local sec = nil
				local used = {}
				for _, e in index.group[page.group] or {} do
					if e.a.sec ~= sec then
						sec = e.a.sec
						table.insert(items, { head = sec or "" })
					end
					line(e)
					table.insert(used, e.a)
				end
				if page.group == "players" then
					table.insert(items, 1, { head = "Who the menu acts on" })
					for i, p in (mem.state and mem.state.players) or {} do
						local L = p.life
						local t = if not L then "No life yet" else handle.lifeLine(p)
						table.insert(items, i + 1, { e = { id = "player_" .. p.userId, n = p.name, s = t, item = { id = p.userId, name = p.name }, a = { id = "player", c = "pick" } }, sub = t, tag = if p.userId == mem.target then "NOW" else "" })
					end
				end
				knobH = settings(used)
			end
			if #items == 0 and not page.form then
				empty.Visible = true
				empty.Text = if q ~= "" then "Nothing is called that." else "Nothing here yet."
			end
		else
			empty.Visible = true
			empty.Text = handle.problem or "Loading..."
		end
		strip.Visible = knobH > 0
		crumb.Position = UDim2.fromOffset(side, bodyTop)
		strip.Position = UDim2.fromOffset(side, bodyTop + crumbH)
		form.Position = UDim2.fromOffset(side, bodyTop + crumbH)
		form.Size = UDim2.new(1, -side - pad, 0, 300)
		view.Position = UDim2.fromOffset(side, bodyTop + crumbH + knobH)
		view.Size = UDim2.new(1, -side - pad, 1, -bodyTop - crumbH - knobH - footH)
		view.Visible = not form.Visible
		-- (how much of it is in sight: the window is at most 720 tall, Kit.FRAME)
		view:SetAttribute("H", math.min(abs.Y / s * 0.9, 740) - bodyTop - crumbH - knobH - footH)
		filling = true
		tops = {}
		local y = 0
		for i, it in items do
			tops[i] = y
			y += heightOf(it)
		end
		view.CanvasSize = UDim2.fromOffset(0, y)
		-- (a page opens where it was left, so a long list isn't searched for its place again)
		local kept = if q == "" and not (page.drill or page.form or page.knob) then mem.scroll[page.group] or 0 else 0
		view.CanvasPosition = Vector2.new(0, math.clamp(kept, 0, math.max(0, y - (view:GetAttribute("H") or 0))) * s)
		filling = false
		for id, b in navButtons do
			local on = id == page.group and q == ""
			b.BackgroundTransparency = if on then 0 else 1
			b.TextColor3 = if on then C.text else C.sub
		end
		if navSet then
			navSet(page.group)
		end
		paint()
	end

	-- who they are, in one line
	function handle.lifeLine(p: any): string
		local L = p.life
		if not L then
			return "No life yet"
		end
		local bits = { string.format("%s %s, %d", tostring(L.first), tostring(L.last), L.age or 0) }
		local cls = nil
		for _, c in (mem.index and mem.index.cat.classes) or {} do
			if c.id == L.class then
				cls = c.name
			end
		end
		table.insert(bits, tostring(L.formName or "") .. (if cls then ", " .. cls else ""))
		if L.level then
			table.insert(bits, "level " .. L.level)
		end
		if L.walking then
			table.insert(bits, "in the city")
		end
		if not L.alive then
			table.insert(bits, "dead")
		end
		return table.concat(bits, "  ·  ")
	end
	function handle.head()
		local p = playerOf(mem.target)
		if not p then
			return
		end
		w.sub.Text = Format.escape(handle.lifeLine(p)) .. (if p.life and p.life.tested then "  ·  <b>test life</b>" else "")
		w.sub.Visible = wide
		who.Text = "Acting on: " .. Format.escape(p.name)
	end
	function handle.go(id: string)
		page = { group = id }
		mem.group = id
		if search.Text ~= "" then
			search.Text = "" -- (fills by itself)
		else
			refill()
		end
	end
	function handle.back()
		page = page.from or { group = page.group }
		if search.Text ~= "" then
			search.Text = ""
		else
			refill()
		end
	end
	-- (a setting's list: one press picks it and goes back)
	local run0 = handle.run
	function handle.run(e: any, value: any?)
		if e and e.a.c == "knob" then
			for _, it in items do
				if it.e == e and it.set then
					mem.knobs[it.set[1]] = it.set[2]
				end
			end
			handle.back()
			return
		end
		run0(e, value)
	end
	function handle.type(text: string)
		search.Text = text
	end
	-- the top one of what was found
	function handle.enter()
		for _, it in items do
			if it.e then
				if it.job then
					remember(it.job)
					AdminMenu.again(ctx)
				elseif it.e.alone ~= false or it.e.item then
					handle.run(it.e.of or it.e, it.e.value)
				end
				return
			end
		end
	end

	local opened = os.clock()
	table.insert(conns, search:GetPropertyChangedSignal("Text"):Connect(function()
		local t = search.Text
		if string.find(t, "`", 1, true) then
			-- (the key that opened it can land in the box; pressed later it closes the menu)
			if os.clock() - opened > 0.3 and keyLabel("mod") == "`" then
				handle.close()
				return
			end
			search.Text = string.gsub(t, "`", "")
			return
		end
		refill()
	end))
	table.insert(conns, search.FocusLost:Connect(function(enter)
		if enter and not closed then
			handle.enter()
			if not closed and not touch then
				task.defer(function()
					pcall(function()
						search:CaptureFocus()
					end)
				end)
			end
		end
	end))

	local function groups()
		if wide then
			for i, g in mem.index.cat.menu.groups do
				if #(mem.index.group[g.id] or {}) > 0 or g.id == "start" or g.id == "players" then
					local b = new("TextButton", { Name = "AdminTab_" .. g.id, AutoButtonColor = false, BackgroundColor3 = C.panelHi, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 36), Text = g.name, FontFace = F.display, TextSize = 14, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i, ZIndex = Z, Parent = nav }, { Kit.corner(8), Kit.padding(0, 0, 0, 12) })
					b.Activated:Connect(function()
						handle.go(g.id)
					end)
					navButtons[g.id] = b
				end
			end
		else
			local tabs = {}
			for _, g in mem.index.cat.menu.groups do
				if #(mem.index.group[g.id] or {}) > 0 or g.id == "start" or g.id == "players" then
					table.insert(tabs, { g.id, g.name })
				end
			end
			navSet = Kit.tabs({ parent = frame, position = UDim2.fromOffset(4, bodyTop - 48), size = UDim2.new(1, -8, 0, 44), items = tabs, at = page.group, zIndex = Z, onPick = function(id)
				if id ~= page.group or page.drill or page.form or page.knob then
					handle.go(id)
				end
			end }).set
		end
	end

	local function ready()
		local tools = localTools()
		if tools and tools.start then
			tools.start(ctx)
		end
		if mem.target == nil or not playerOf(mem.target) then
			local me = nil
			pcall(function()
				me = game:GetService("Players").LocalPlayer.UserId
			end)
			mem.target = if playerOf(me) then me elseif mem.state.players[1] then mem.state.players[1].userId else nil
		end
		groups()
		refill()
	end
	if mem.index and mem.state then
		ready() -- (the names are here already: it is drawn at once, and brought up to date behind)
	else
		refill()
	end
	if not touch then
		task.defer(function()
			pcall(function()
				if not closed then
					search:CaptureFocus()
				end
			end)
		end)
	end
	if Sheets.focus then
		task.delay(0.35, function()
			if not closed then
				Sheets.focus(frame)
			end
		end)
	end
	ctx.actions.adminCall({ op = "__state", known = mem.index ~= nil }, function(res)
		local first = mem.index == nil
		takeState(res)
		if closed then
			return
		end
		if not mem.index then
			handle.problem = (res and res.error) or "The server didn't answer. Close this and open it again."
			refill()
		elseif first then
			ready()
		else
			handle.head()
			handle.foot()
			paint()
		end
	end)
	return handle
end

return AdminMenu
