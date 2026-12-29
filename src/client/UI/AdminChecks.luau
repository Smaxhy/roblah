--[[
	THE CHECKS PAGE, on the tester's own screen (the mod menu's Checks group). Only an admin's menu
	ever draws it; the server's half is server/AdminTools/Checks.

		numbers    how the game runs here: over the page, and in a corner while playing
		my moves   casts every move you have at a dummy, one after another, and says which drew nothing
		           (client/FxProbe)
		the walk   a small bar that takes you from one part of the game to the next: OK, Broken, a note
		report     marks, notes, this device and the last errors, as one text to copy

		Checks.attach(L)             gives UI/AdminLocal its rows' presses (L.run.graphics, ...)
		Checks.panel(parent, width, z) -> height      the live numbers, while `parent` lives
		Checks.read() -> { [id] = text }              one reading
		Checks.pack(marks) / Checks.unpack(text)      the marks as one saved line
		Checks.text(info) -> string                   the report
]]

local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)
local Format = require(script.Parent.Format)

local C, F = Theme.colors, Theme.fonts
local new = Kit.new

local Checks = {}

local function service(name: string): any
	local ok, s = pcall(function()
		return game:GetService(name :: any)
	end)
	return if ok then s else nil
end
local function client(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end
local function menu(): any
	return require(script.Parent:FindFirstChild("AdminMenu") :: any)
end
local function memory(): any
	return menu().mem
end

-- ── the numbers ──
Checks.SHOWN = {
	{ "fps", "FPS" }, { "frame", "Frame ms" }, { "ping", "Ping ms" }, { "parts", "Parts" }, { "tris", "Triangles" },
	{ "draws", "Draw calls" }, { "net_in", "In KB/s" }, { "net_out", "Out KB/s" }, { "memory", "Mem. MB" }, { "graphics", "Graphics" },
}
local meter = { n = 0, t = 0, fps = 0, worst = 0, ms = 0, big = 0 }
local measuring: RBXScriptConnection? = nil
local readers = 0
local function measure(on: boolean)
	readers += if on then 1 else -1
	if readers > 0 and not measuring then
		meter.n, meter.t, meter.big = 0, 0, 0
		measuring = (service("RunService") :: RunService).Heartbeat:Connect(function(dt)
			meter.n += 1
			meter.t += dt
			meter.big = math.max(meter.big, dt)
			if meter.t >= 1 then
				meter.fps, meter.ms, meter.worst = meter.n / meter.t, meter.t / meter.n * 1000, meter.big * 1000
				meter.n, meter.t, meter.big = 0, 0, 0
			end
		end)
	elseif readers <= 0 and measuring then
		measuring:Disconnect()
		measuring = nil
	end
end
-- (a number this version of Roblox doesn't give is a dash, never an error)
local function stat(fn: () -> any, form: string?): string
	local ok, v = pcall(fn)
	if not ok or type(v) ~= "number" or v ~= v then
		return "-"
	end
	return if form then string.format(form, v) else Format.number(math.floor(v + 0.5))
end
function Checks.read(): { [string]: string }
	local St = service("Stats") :: any
	local G = client("Graphics")
	return {
		fps = if meter.fps > 0 then string.format("%d", meter.fps + 0.5) else "...",
		frame = if meter.fps > 0 then string.format("%.1f", meter.ms) else "...",
		worst = if meter.fps > 0 then string.format("%.0f", meter.worst) else "...",
		ping = stat(function()
			return St.Network.ServerStatsItem["Data Ping"]:GetValue()
		end, "%.0f"),
		parts = stat(function()
			return St.PrimitivesCount
		end),
		tris = stat(function()
			return St.SceneTriangleCount
		end),
		draws = stat(function()
			return St.SceneDrawcallCount
		end),
		net_in = stat(function()
			return St.DataReceiveKbps
		end, "%.0f"),
		net_out = stat(function()
			return St.DataSendKbps
		end, "%.0f"),
		memory = stat(function()
			return St:GetTotalMemoryUsageMb()
		end),
		graphics = if G then (G.NAMES[G.applied] or tostring(G.applied)) else "-",
		auto = if G and G.level == "auto" then " (auto)" else "",
	}
end
-- keeps `draw` fed while `alive` stands
local function feed(alive: Instance, draw: ({ [string]: string }) -> ())
	measure(true)
	draw(Checks.read())
	task.spawn(function()
		while alive.Parent do
			task.wait(0.5)
			if alive.Parent then
				draw(Checks.read())
			end
		end
		measure(false)
	end)
end

function Checks.panel(parent: Instance, width: number, z: number): number
	local cols = if width >= 620 then 5 else 4
	local cw = math.floor((width - (cols - 1) * 6) / cols)
	local lines = math.ceil(#Checks.SHOWN / cols)
	local room = new("Frame", { Name = "LiveNumbers", BackgroundTransparency = 1, Size = UDim2.fromOffset(width, lines * 50 - 6), LayoutOrder = -1, ZIndex = z, Parent = parent })
	local cells = {}
	for i, k in Checks.SHOWN do
		local x, y = (i - 1) % cols, (i - 1) // cols
		local cell = new("Frame", { Name = "Num_" .. k[1], BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromOffset(x * (cw + 6), y * 50), Size = UDim2.fromOffset(cw, 44), ZIndex = z, Parent = room }, { Kit.corner(8), Kit.padding(5, 6, 4, 8) })
		new("TextLabel", { Name = "Label", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), Text = k[2], FontFace = F.ui, TextSize = 12, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = cell })
		cells[k[1]] = new("TextLabel", { Name = "Value", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 15), Size = UDim2.new(1, 0, 0, 18), Text = "", FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = cell })
	end
	feed(room, function(now)
		for id, label in cells do
			label.Text = now[id]
		end
		local fps = tonumber(now.fps)
		cells.fps.TextColor3 = if fps and fps < 30 then C.bad else C.text
	end)
	return lines * 50 + 4
end

-- ── the marks ── ({ [id] = { mark = "ok" | "broken" | nil, note = text } })
function Checks.pack(marks: { [string]: any }): string
	local out = {}
	for id, m in marks do
		local note = string.gsub(string.sub(m.note or "", 1, 160), "[\n\r|]", " ")
		table.insert(out, id .. "|" .. (m.mark or "") .. "|" .. note)
	end
	table.sort(out)
	return table.concat(out, "\n")
end
function Checks.unpack(text: any): { [string]: any }
	local out = {}
	for line in string.gmatch(if type(text) == "string" then text else "", "[^\n]+") do
		local id, mark, note = string.match(line, "^([%w_]+)|(%a*)|(.*)$")
		if id and (mark == "ok" or mark == "broken" or mark == "") then
			out[id] = { mark = if mark == "" then nil else mark, note = if note ~= "" then note else nil }
		end
	end
	return out
end
local saving = false
local function keep(ctx: any)
	if saving then
		return
	end
	saving = true
	task.delay(1.5, function()
		saving = false
		ctx.actions.adminCall({ op = "keep", marks = Checks.pack(memory().marks or {}) }, function() end)
	end)
end
local function walk(): { any }
	local mem = memory()
	return (mem.index and mem.index.cat.menu.walk) or {}
end
local function tally(): (number, number, number)
	local mem = memory()
	local ok, broken = 0, 0
	for _, x in walk() do
		local m = mem.marks[x.id]
		if m and m.mark == "ok" then
			ok += 1
		elseif m and m.mark == "broken" then
			broken += 1
		end
	end
	return ok, broken, #walk()
end
local function mark(ctx: any, id: string, to: string?, note: string?): string
	local mem = memory()
	local m = mem.marks[id] or {}
	mem.marks[id] = m
	if to then
		m.mark = to
	end
	if note and note ~= "" then
		m.note = note
	end
	keep(ctx)
	local ok, broken, all = tally()
	return (if to == "ok" then "Marked OK. " elseif to == "broken" then "Marked broken. " else "Note kept. ") .. (ok + broken) .. " of " .. all .. " done."
end

-- takes the tester to one stop of the walk
local function visit(ctx: any, x: any)
	task.defer(function()
		if x.run then
			menu().press(ctx, x.run)
		end
		local fn = x.open and ctx.actions[x.open]
		if fn then
			fn()
		end
	end)
end

-- ── the bar of the walk ──
local bar: any = nil
local function hideBar()
	if bar then
		bar:Destroy()
		bar = nil
	end
end
Checks.hideBar = hideBar
function Checks.guide(ctx: any, L: any, id: string?): boolean
	local mem = memory()
	local list = walk()
	local at = nil
	for i, x in list do
		if id == nil and not (mem.marks[x.id] and mem.marks[x.id].mark) or x.id == id then
			at = i
			break
		end
	end
	hideBar()
	if not at then
		return false
	end
	local x = list[at]
	local layer = L.layer()
	local wide = layer.AbsoluteSize.X >= 900
	local frame = new("Frame", { Name = "WalkBar", BackgroundColor3 = C.panel, BorderSizePixel = 0, Active = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52), Size = if wide then UDim2.fromOffset(880, 56) else UDim2.new(1, -16, 0, 102), Parent = layer }, { Kit.corner(10), Kit.stroke(C.strokeHi, 1, 0.7) })
	bar = frame
	new("TextLabel", { Name = "WalkName", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(if wide then 0.4 else 1, if wide then -12 else -60, 0, 20), Text = string.format("%d of %d  ·  %s", at, #list, x.n), FontFace = F.uiBold, TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = frame })
	new("TextLabel", { Name = "WalkHint", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 28), Size = UDim2.new(if wide then 0.4 else 1, if wide then -12 else -60, 0, 18), Text = x.s, FontFace = F.ui, TextSize = 13, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = frame })
	local note = new("TextBox", { Name = "WalkNote", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, ClearTextOnFocus = false, Text = (mem.marks[x.id] and mem.marks[x.id].note) or "", PlaceholderText = "A note", PlaceholderColor3 = C.faint, FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, Position = if wide then UDim2.new(0.4, 6, 0, 11) else UDim2.fromOffset(12, 56), Size = if wide then UDim2.new(0.6, -326, 0, 34) else UDim2.new(1, -258, 0, 36), Parent = frame }, { Kit.corner(8), Kit.padding(0, 8, 0, 8) })
	local tray = new("Frame", { Name = "WalkTray", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = if wide then UDim2.new(1, -46, 0, 10) else UDim2.new(1, -10, 0, 56), Size = UDim2.fromOffset(if wide then 268 else 232, 36), Parent = frame }, { Kit.list(6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center) })
	local function on(to: string?)
		if to or note.Text ~= "" then
			mark(ctx, x.id, to, note.Text)
		end
		local nextUp = list[at + 1]
		if nextUp then
			Checks.guide(ctx, L, nextUp.id)
			visit(ctx, nextUp)
		else
			hideBar()
			if ctx.toast then
				local ok, broken = tally()
				ctx.toast(string.format("That was all of it: %d OK, %d broken. Copy report has it.", ok, broken))
			end
		end
	end
	Kit.button({ name = "WalkOk", text = "OK", plain = true, style = "primary", size = UDim2.fromOffset(if wide then 72 else 60, 34), order = 1, textSize = 13, corner = 8, parent = tray, onClick = function()
		on("ok")
	end })
	Kit.button({ name = "WalkBroken", text = "Broken", plain = true, style = "danger", size = UDim2.fromOffset(if wide then 86 else 78, 34), order = 2, textSize = 13, corner = 8, parent = tray, onClick = function()
		on("broken")
	end })
	Kit.button({ name = "WalkNext", text = "Skip", plain = true, style = "secondary", size = UDim2.fromOffset(if wide then 72 else 60, 34), order = 3, textSize = 13, corner = 8, parent = tray, onClick = function()
		on(nil)
	end })
	local close = new("TextButton", { Name = "WalkClose", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, if wide then 6 else 0), Size = UDim2.fromOffset(44, 44), Text = "x", FontFace = F.uiBold, TextSize = 14, TextColor3 = C.sub, Parent = frame })
	close.Activated:Connect(hideBar)
	return true
end

-- ── the report ──
function Checks.errors(): { string }
	local out = {}
	pcall(function()
		local all = (service("LogService") :: any):GetLogHistory()
		local seen = {}
		for _, want in { Enum.MessageType.MessageError, Enum.MessageType.MessageWarning } do
			for i = #all, 1, -1 do
				local e = all[i]
				local line = string.sub(tostring(e.message), 1, 320)
				if #out < 12 and e.messageType == want and not seen[line] then
					seen[line] = true
					table.insert(out, (if want == Enum.MessageType.MessageWarning then "warning: " else "") .. line)
				end
			end
		end
	end)
	return out
end
function Checks.text(info: any): string
	local out = { "BITLEVELING TEST REPORT" }
	local function line(s: string)
		table.insert(out, s)
	end
	local n, d, srv = info.numbers or {}, info.device or {}, info.server or {}
	line(string.format("Device: %s, screen %s, graphics %s", if d.touch and not d.keyboard then "phone or tablet" elseif d.gamepad and not d.keyboard then "console" else "computer", d.screen or "?", (n.graphics or "?") .. (n.auto or "")))
	line(string.format("FPS %s (%s ms, worst %s ms), ping %s ms, memory %s MB", n.fps or "?", n.frame or "?", n.worst or "?", n.ping or "?", n.memory or "?"))
	line(string.format("Parts %s, triangles %s, draw calls %s, network in %s KB/s, out %s KB/s", n.parts or "?", n.tris or "?", n.draws or "?", n.net_in or "?", n.net_out or "?"))
	line(string.format("Server: %s players, %s MB, version %s%s", tostring(srv.players or "?"), tostring(srv.memory or "?"), tostring(srv.place or "?"), if srv.studio then ", Studio" else ""))
	local groups = { { "broken", "BROKEN" }, { "ok", "OK" }, { "", "NOT LOOKED AT YET" } }
	for _, g in groups do
		local rows = {}
		for _, x in info.walk or {} do
			local m = (info.marks or {})[x.id] or {}
			if (m.mark or "") == g[1] then
				table.insert(rows, x.n .. (if m.note then ": " .. m.note else ""))
			end
		end
		if #rows > 0 then
			line("")
			line(g[2] .. " (" .. #rows .. ")")
			line(if g[1] == "broken" then "- " .. table.concat(rows, "\n- ") else table.concat(rows, if g[1] == "ok" then "; " else ", "))
		end
	end
	if info.moves then
		line("")
		line("YOUR MOVES, CAST ONE BY ONE")
		line(info.moves)
	end
	if info.quick then
		line("")
		line("QUICK CHECKS")
		for _, r in info.quick do
			line((if r.wrong == 0 then "ok     " else "WRONG  ") .. r.name .. " (" .. r.n .. ")" .. (if r.wrong > 0 then ": " .. r.wrong else ""))
			for _, b in r.bad do
				line("       " .. b)
			end
		end
	end
	for _, side in { { "ERRORS ON THIS SCREEN", info.errors }, { "ERRORS ON THE SERVER", srv.errors } } do
		line("")
		line(side[1])
		if #(side[2] or {}) == 0 then
			line("none")
		else
			for _, e in side[2] do
				line("- " .. string.gsub(e, "%s*\n%s*", " / "))
			end
		end
	end
	return table.concat(out, "\n")
end

-- one text in a window, marked and ready to copy
function Checks.window(L: any, title: string, text: string)
	local layer = L.layer()
	local room = new("ScreenGui", { Name = "LifeSimModText", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 70, Parent = layer.Parent })
	local w: any
	w = Kit.window({ parent = room, name = "ModText", kind = "mod", title = title, sub = "Press Ctrl+C to copy it all.", size = Vector2.new(760, 620), zIndex = 5, onClose = function()
		task.delay(0.2, function()
			room:Destroy()
		end)
	end })
	local view = new("ScrollingFrame", { Name = "TextView", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, Position = UDim2.fromOffset(18, 72), Size = UDim2.new(1, -36, 1, -90), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.strokeHi, ZIndex = 5, Parent = w.frame }, { Kit.corner(8) })
	local box = new("TextBox", { Name = "ReportText", BackgroundTransparency = 1, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = text, TextEditable = false, MultiLine = true, ClearTextOnFocus = false, TextWrapped = true, FontFace = F.ui, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5, Parent = view }, { Kit.padding(12, 12, 12, 12) })
	task.defer(function()
		pcall(function()
			box:CaptureFocus()
			box.SelectionStart = 1
			box.CursorPosition = #text + 1
		end)
	end)
	return room
end

-- ── the client's own quick checks ──
-- (only ones that look and change nothing)
Checks.ASKS = { "jnOpen", "lgOpen", "talentState", "crewState", "partyList", "hwBoard", "gwState", "partyView", "gdView" }
function Checks.mine(): { any }
	local out = {}
	local asks = { name = "The server answers this screen", n = 0, wrong = 0, bad = {} }
	pcall(function()
		local remote = (service("ReplicatedStorage") :: any).LifeSim.Remotes.Request
		for _, id in Checks.ASKS do
			asks.n += 1
			local t = os.clock()
			local ok, res = pcall(function()
				return remote:InvokeServer(id, {})
			end)
			local ms = (os.clock() - t) * 1000
			if not ok or type(res) ~= "table" then
				table.insert(asks.bad, id .. " didn't answer: " .. string.sub(tostring(res), 1, 120))
			elseif ms > 1500 then
				table.insert(asks.bad, string.format("%s took %.0f ms", id, ms))
			end
		end
	end)
	asks.wrong = #asks.bad
	table.insert(out, asks)
	local started = { name = "What started on this screen", n = 0, wrong = 0, bad = {} }
	pcall(function()
		local H = require((service("ReplicatedStorage") :: any).LifeSim.Hunter:FindFirstChild("Health"))
		for _, e in H.entries() do
			started.n += 1
			if e.ok == false then
				table.insert(started.bad, tostring(e.name) .. ": " .. tostring(e.note))
			end
		end
	end)
	started.wrong = #started.bad
	table.insert(out, started)
	local moves = { name = "Every move has an effect", n = 0, wrong = 0, bad = {} }
	pcall(function()
		local A = require((service("ReplicatedStorage") :: any).LifeSim.Hunter:FindFirstChild("Abilities"))
		local Fx = client("SkillFx")
		for id, ab in A.byId do
			moves.n += 1
			if not Fx.has(id) then
				moves.wrong += 1
				if #moves.bad < 6 then
					table.insert(moves.bad, tostring(ab.name or id) .. " draws nothing")
				end
			end
		end
	end)
	table.insert(out, moves)
	-- (what failed while drawing since the game started, and how many pieces had no room)
	local drawn = { name = "Effects drawn", n = 0, wrong = 0, bad = {} }
	pcall(function()
		local r = client("FxWatch").report()
		drawn.n = client("FxShipped").drawn
		for name, e in r.failed do
			table.insert(drawn.bad, string.format("%s failed %d times: %s", name, e.n, string.sub(e.err, 1, 120)))
		end
		drawn.wrong = #drawn.bad
		local lost = (r.lost["an emitter"] or 0) + (r.lost["a beam"] or 0)
		drawn.name = string.format("Effects drawn with %s (%d pieces had no room)", if client("CombatFx").pictures() then "our pictures" else "Roblox's particles", lost)
	end)
	table.insert(out, drawn)
	return out
end

-- ── the rows' presses ──
function Checks.attach(L: any)
	function L.graphics(): string?
		local G = client("Graphics")
		return G and G.level
	end
	function L.run.graphics(ctx: any, job: any): any
		local G = client("Graphics")
		local to = job.payload and job.payload.graphics
		if not (G and G.PROFILE and (to == "auto" or G.PROFILE[to])) then
			return { ok = false, error = "Pick one." }
		end
		if ctx.actions.setSetting then
			ctx.actions.setSetting("graphics", to)
		else
			G.set(to)
		end
		return { ok = true, toast = "Graphics: " .. G.NAMES[to] .. "." }
	end
	local corner: any = nil
	function L.run.numbers(): any
		if corner then
			corner:Destroy()
			corner = nil
			return { ok = true, toast = "The numbers are gone from the screen." }
		end
		corner = new("TextLabel", { Name = "NumbersCorner", BackgroundColor3 = C.panel, BackgroundTransparency = 0.2, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), Text = "", FontFace = F.uiMedium, TextSize = 12, TextColor3 = C.text, Parent = L.layer() }, { Kit.corner(8), Kit.padding(0, 10, 0, 10) })
		local label = corner
		feed(label, function(now)
			label.Text = string.format("%s FPS   %s ms   ping %s   %s MB   %s triangles   %s", now.fps, now.frame, now.ping, now.memory, now.tris, now.graphics)
		end)
		return { ok = true, toast = "The numbers are in the corner now. Press again to hide them." }
	end
	-- every move you have, really cast at a dummy, and looked at (client/FxProbe)
	local stopTour: any = nil
	function L.run.myMoves(ctx: any): any
		if stopTour then
			stopTour()
			stopTour = nil
			return { ok = true, toast = "Stopped." }
		end
		local Probe = client("FxProbe")
		local list = {}
		local ok, why = pcall(function()
			local rs = service("ReplicatedStorage") :: any
			local A = require(rs.LifeSim.Hunter:FindFirstChild("Abilities"))
			local res = rs.LifeSim.Remotes.Request:InvokeServer("hwSkillBar", {})
			for _, id in res.bar.unlocked or {} do
				local ab = A.byId[id]
				if ab then
					table.insert(list, { id = id, name = ab.name, time = 0.8 + math.clamp(tonumber(ab.delay) or 0, 0, 2) + math.clamp(tonumber(ab.cast) or 0, 0, 1.5) })
				end
			end
		end)
		if not (Probe and ok) then
			return { ok = false, error = "Your moves couldn't be read: " .. string.sub(tostring(why), 1, 100) }
		elseif #list == 0 then
			return { ok = false, error = "You have no moves yet. Pick a class and a rank first (Build)." }
		end
		table.sort(list, function(a, b)
			return a.name < b.name
		end)
		local frame = new("Frame", { Name = "MovesTour", BackgroundColor3 = C.panel, BackgroundTransparency = 0.12, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Size = UDim2.fromOffset(300, 48), Parent = L.layer() }, { Kit.corner(10), Kit.stroke(C.strokeHi, 1, 0.7) })
		local words = new("TextLabel", { Name = "TourMove", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -92, 1, 0), Text = "", FontFace = F.uiMedium, TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = frame })
		local off = new("TextButton", { Name = "TourStop", BackgroundColor3 = C.panelLo, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(68, 36), Text = "Stop", FontFace = F.uiBold, TextSize = 13, TextColor3 = C.text, Parent = frame }, { Kit.corner(8) })
		stopTour = Probe.tour(list, function(id)
			local good, said = false, nil
			ctx.actions.adminCall({ op = "tryMove", id = id }, function(res)
				good, said = res.ok == true, res.error
			end)
			return good, said
		end, function(i, n, name)
			words.Text = i .. " of " .. n .. "   " .. name
		end, function(r)
			stopTour = nil
			frame:Destroy()
			local text = Probe.text(r)
			memory().moves = text
			Checks.window(L, "Your moves", text)
		end)
		off.Activated:Connect(function()
			if stopTour then
				stopTour()
			end
		end)
		return { ok = true, toast = #list .. " moves, one after another. Stand still and watch.", shut = true }
	end
	function L.run.guided(ctx: any): any
		if not Checks.guide(ctx, L, nil) then
			return { ok = false, error = "Every part is marked. Clear my marks starts it over." }
		end
		local mem = memory()
		for _, x in walk() do
			if not (mem.marks[x.id] and mem.marks[x.id].mark) then
				visit(ctx, x)
				break
			end
		end
		return { ok = true, toast = "Look, then press OK or Broken on the bar.", shut = true }
	end
	function L.run.walk(ctx: any, job: any): any
		local p = job.payload or {}
		local id = string.gsub(string.match(job.id, "^[^/]+") or "", "^walk_", "")
		if p.go then
			for _, x in walk() do
				if x.id == id then
					Checks.guide(ctx, L, id)
					visit(ctx, x)
					return { ok = true, toast = x.s, shut = true }
				end
			end
			return { ok = false, error = "That isn't here." }
		end
		return { ok = true, toast = mark(ctx, id, p.mark, p.note) }
	end
	-- what the server sent back for a press
	function L.got(ctx: any, data: any, _job: any)
		local mem = memory()
		if data.cleared then
			mem.marks = {}
			hideBar()
		elseif data.quick then
			local all = Checks.mine()
			for _, r in data.quick do
				table.insert(all, r)
			end
			mem.quick = all
			local out = {}
			table.sort(all, function(a, b)
				return a.wrong > b.wrong
			end)
			for _, r in all do
				table.insert(out, (if r.wrong == 0 then "OK      " else "WRONG   ") .. r.name .. "  (" .. r.n .. ")" .. (if r.wrong > 0 then "  " .. r.wrong .. " wrong" else ""))
				for _, b in r.bad do
					table.insert(out, "             " .. b)
				end
			end
			Checks.window(L, "Quick checks", table.concat(out, "\n"))
		elseif data.report then
			local d: any = { screen = "?" }
			pcall(function()
				local UIS = service("UserInputService")
				d.touch, d.keyboard, d.gamepad = UIS.TouchEnabled, UIS.KeyboardEnabled, UIS.GamepadEnabled
				local v = (workspace.CurrentCamera :: Camera).ViewportSize
				d.screen = string.format("%dx%d", v.X, v.Y)
			end)
			local text = Checks.text({ numbers = Checks.read(), device = d, server = data.report, walk = walk(), marks = mem.marks, quick = mem.quick, moves = mem.moves, errors = Checks.errors() })
			mem.report = text
			Checks.window(L, "Report", text)
		end
	end
end

return Checks
