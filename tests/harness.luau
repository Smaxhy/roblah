--[[
	Harness for tests/gui_snapshot: runs the real client UI (src/client) against the real
	server (src/server) inside Lune, on @lune/roblox instances (real property names and value
	types), at a chosen screen size, on a virtual clock.

	It is ui_smoke's harness (tests/ui_smoke.luau, which is not touched) with the changes that
	matter for taking pictures:
	  - Time is virtual. task.wait / task.delay / os.clock follow a 60 fps clock that only
	    moves while the driver waits (Harness.run), so a cinematic can be stopped at exactly
	    5.3 seconds and two runs give the same pictures.
	  - Tweens really animate on that clock (ui_smoke applies their end values at once), with
	    Roblox's easing styles.
	  - Absolute* properties are worked out from the Size/Position chain and the screen size
	    (ui_smoke answers 420x760 for everything). Layouts and AutomaticSize are not run here;
	    the renderer does those. AbsoluteCanvasSize is huge, so "scroll to the end" lands at
	    the end once the renderer clamps it.
	  - Signal:Wait() yields until the signal fires (the fight screen waits for Continue).
	  - GetPropertyChangedSignal / Changed fire when a property is set (typing in a TextBox).
	  - UserInputService, the camera's ViewportSize and the topbar inset say PC or phone, so
	    UI/Layout.luau picks the device the way it does in game.
	  - The 3D backdrop modules are stubbed (the City behind the UI isn't GUI).
	  - Each ViewportFrame made by UI/AvatarView remembers its appearance (the look table)
	    in Harness.avatarOf, for the dump.

	Harness.boot(device) -> h (see the h.* functions at the bottom). Run from the repo root.
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")

local luneTypeof = typeof

local Harness = {}
-- { delay = seconds, none = true }: a slow line, a dead one (tests/press_check). real (the
-- environment's RIG_REAL=1): signals are deferred, and a new GuiObject has no AbsoluteSize until the
-- next frame, as on a real client. frame, work: A SLOW COMPUTER. A frame lasts `frame` seconds at least,
-- and every look at the clock costs `work` seconds of it: whoever builds "for a few milliseconds a
-- frame" gets a few things done and not, as in a world where work takes no time, everything at once
Harness.net = { real = process.env.RIG_REAL == "1", frame = 0, work = 0 } :: any

-- ── signals ─────────────────────────────────────────────────────────────────
local Signal = {}
Signal.__index = Signal
function Signal.new()
	return setmetatable({ conns = {}, waiting = {} }, Signal)
end
function Signal:Connect(fn)
	local conn
	conn = {
		Connected = true,
		Disconnect = function()
			conn.Connected = false
			local at = table.find(self.conns, conn)
			if at then
				table.remove(self.conns, at)
			end
		end,
		fn = fn,
	}
	table.insert(self.conns, conn)
	return conn
end
function Signal:Once(fn)
	local conn
	conn = self:Connect(function(...)
		conn.Disconnect()
		fn(...)
	end)
	return conn
end
Harness.Signal = Signal

-- ── the clock and the task scheduler ────────────────────────────────────────
local FRAME = 1 / 60
local spent = 0 -- (Harness.net.work: how much of this frame has gone)
local now = 0 -- virtual seconds since boot
local frameNo = 0
local seq = 0
local sleepers = {}
local deferredQ = {}
local errors = {}
local cancelled = setmetatable({}, { __mode = "k" })

local function resume(co, ...)
	if cancelled[co] or coroutine.status(co) ~= "suspended" then
		return
	end
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(errors, debug.traceback(co, tostring(err)))
	end
end

-- (Harness.asRoblox(true): events are deferred, as a new place has them: a handler runs once the code
-- that set it off has yielded or ended, and not at all if it was disconnected by then)
local deferredSignals = false
function Signal:Fire(...)
	-- (RIG_REAL asks for the same)
	if (deferredSignals or Harness.net.real) and not self.now then
		for _, conn in table.clone(self.conns) do
			local args = table.pack(...)
			table.insert(deferredQ, { co = coroutine.create(function()
				if conn.Connected then
					conn.fn(table.unpack(args, 1, args.n))
				end
			end), args = table.pack() })
		end
		local waiting = self.waiting
		self.waiting = {}
		for _, co in waiting do
			table.insert(deferredQ, { co = co, args = table.pack(...) })
		end
		return
	end
	for _, conn in table.clone(self.conns) do
		if conn.Connected then
			local co = coroutine.create(conn.fn)
			resume(co, ...)
		end
	end
	local waiting = self.waiting
	self.waiting = {}
	for _, co in waiting do
		resume(co, ...)
	end
end
-- (one event for each of a list, as a model put in the world says DescendantAdded for all of its parts)
function Signal:Each(list, wrapped)
	if #self.conns == 0 then
		return
	end
	local conns = table.clone(self.conns)
	table.insert(deferredQ, { co = coroutine.create(function()
		for _, d in list do
			local there, p = pcall(wrapped, d) -- (gone again before its turn came: nobody hears of it)
			for _, conn in if there then conns else {} do
				if conn.Connected then
					resume(coroutine.create(conn.fn), p)
				end
			end
		end
	end), args = table.pack() })
end
function Signal:Wait()
	if not coroutine.isyieldable() then
		return nil
	end
	table.insert(self.waiting, coroutine.running())
	return coroutine.yield()
end

local task = {}
local function threadOf(fn)
	return if type(fn) == "thread" then fn else coroutine.create(fn)
end
function task.spawn(fn, ...)
	local co = threadOf(fn)
	resume(co, ...)
	return co
end
function task.defer(fn, ...)
	local co = threadOf(fn)
	table.insert(deferredQ, { co = co, args = table.pack(...) })
	return co
end
function task.delay(t, fn, ...)
	local co = threadOf(fn)
	seq += 1
	table.insert(sleepers, { co = co, wake = now + math.max(0, tonumber(t) or 0), minFrame = frameNo + 1, seq = seq, args = table.pack(...) })
	return co
end
function task.wait(t)
	if not coroutine.isyieldable() then
		return 0
	end
	seq += 1
	table.insert(sleepers, { co = coroutine.running(), wake = now + math.max(0, tonumber(t) or 0), minFrame = frameNo + 1, seq = seq, start = now, isWait = true })
	return coroutine.yield()
end
function task.cancel(co)
	cancelled[co] = true
end
function task.synchronize() end
function task.desynchronize() end

local function flushDeferred()
	for _ = 1, 200 do
		if #deferredQ == 0 then
			return
		end
		local q = deferredQ
		deferredQ = {}
		for _, item in q do
			resume(item.co, table.unpack(item.args, 1, item.args.n))
		end
	end
	deferredQ = {} -- a defer chain that never ends
end

-- ── tweens on the virtual clock ─────────────────────────────────────────────
local tweens = {}

local function easeIn(style: string, t: number): number
	if style == "Linear" then
		return t
	elseif style == "Sine" then
		return 1 - math.cos(t * math.pi / 2)
	elseif style == "Quad" then
		return t ^ 2
	elseif style == "Cubic" then
		return t ^ 3
	elseif style == "Quart" then
		return t ^ 4
	elseif style == "Quint" then
		return t ^ 5
	elseif style == "Exponential" then
		return if t <= 0 then 0 else 2 ^ (10 * t - 10)
	elseif style == "Circular" then
		return 1 - math.sqrt(math.max(0, 1 - t * t))
	elseif style == "Back" then
		local s = 1.70158
		return t * t * ((s + 1) * t - s)
	elseif style == "Elastic" then
		if t <= 0 or t >= 1 then
			return t
		end
		return -(2 ^ (10 * t - 10)) * math.sin((t * 10 - 10.75) * (2 * math.pi) / 3)
	elseif style == "Bounce" then
		local u = 1 - t
		local v
		if u < 1 / 2.75 then
			v = 7.5625 * u * u
		elseif u < 2 / 2.75 then
			u -= 1.5 / 2.75
			v = 7.5625 * u * u + 0.75
		elseif u < 2.5 / 2.75 then
			u -= 2.25 / 2.75
			v = 7.5625 * u * u + 0.9375
		else
			u -= 2.625 / 2.75
			v = 7.5625 * u * u + 0.984375
		end
		return 1 - v
	end
	return t
end

local function ease(style: string, direction: string, t: number): number
	t = math.clamp(t, 0, 1)
	if direction == "In" then
		return easeIn(style, t)
	elseif direction == "InOut" then
		return if t < 0.5 then easeIn(style, t * 2) / 2 else 1 - easeIn(style, (1 - t) * 2) / 2
	end
	return 1 - easeIn(style, 1 - t)
end

local function lerp(a, b, k: number)
	local ta = luneTypeof(a)
	if ta ~= luneTypeof(b) then
		return if k >= 1 then b else a
	end
	if ta == "number" then
		return a + (b - a) * k
	elseif ta == "UDim2" then
		return roblox.UDim2.new(a.X.Scale + (b.X.Scale - a.X.Scale) * k, a.X.Offset + (b.X.Offset - a.X.Offset) * k, a.Y.Scale + (b.Y.Scale - a.Y.Scale) * k, a.Y.Offset + (b.Y.Offset - a.Y.Offset) * k)
	elseif ta == "UDim" then
		return roblox.UDim.new(a.Scale + (b.Scale - a.Scale) * k, a.Offset + (b.Offset - a.Offset) * k)
	elseif ta == "Color3" then
		return roblox.Color3.new(a.R + (b.R - a.R) * k, a.G + (b.G - a.G) * k, a.B + (b.B - a.B) * k)
	elseif ta == "Vector2" then
		return roblox.Vector2.new(a.X + (b.X - a.X) * k, a.Y + (b.Y - a.Y) * k)
	elseif ta == "Vector3" then
		return roblox.Vector3.new(a.X + (b.X - a.X) * k, a.Y + (b.Y - a.Y) * k, a.Z + (b.Z - a.Z) * k)
	elseif ta == "CFrame" then
		local ok, v = pcall(function()
			return a:Lerp(b, k)
		end)
		return if ok then v elseif k >= 1 then b else a
	end
	return if k >= 1 then b else a
end

-- ── instance proxies ────────────────────────────────────────────────────────
-- (proxyOf holds every living one: a proxy that got collected would lose the signals connected to it. A
-- destroyed one is let go there, `bury`, and these two forget it once no script holds it any more)
local realOf = setmetatable({}, { __mode = "k" })
-- Lune (0.10) hands out a new userdata each time an instance is reached (a FindFirstChild, a
-- property), so a table keyed by the userdata never finds it again. Tables keyed by an instance
-- go through its own stable id instead: a hidden attribute set the first time it's seen.
local nextKey = 0
local function keyOf(real: any): any
	if luneTypeof(real) ~= "Instance" then
		return real
	end
	local k = real:GetAttribute("__harnessKey")
	if k == nil then
		nextKey += 1
		k = nextKey
		real:SetAttribute("__harnessKey", k)
	end
	return k
end
local function byInstance(): any
	local store = {}
	return setmetatable({}, {
		__index = function(_, real)
			return store[keyOf(real)]
		end,
		__newindex = function(_, real, v)
			store[keyOf(real)] = v
		end,
	})
end
local proxyOf = byInstance()
local signalsOf = setmetatable({}, { __mode = "k" })
local propSignals = setmetatable({}, { __mode = "k" })
local attrSignals = setmetatable({}, { __mode = "k" })
local vpCamera = byInstance() -- ViewportFrame (real) -> Camera (real)
local avatarOf = byInstance() -- ViewportFrame (real) -> { framing, appearance, ... }
local cleared = byInstance() -- instance (real) -> { [property] = true }: a reference set to nothing
local clearedN = 0

local EVENTS = {
	Players = { "PlayerAdded", "PlayerRemoving" },
	GuiButton = { "Activated", "MouseButton1Down", "MouseButton1Up", "MouseButton1Click", "MouseButton2Click", "MouseEnter", "MouseLeave", "InputBegan", "InputEnded", "InputChanged", "SelectionGained", "SelectionLost" },
	TextBox = { "FocusLost", "Focused", "ReturnPressedFromOnScreenKeyboard" },
	GuiObject = { "MouseEnter", "MouseLeave", "MouseMoved", "InputBegan", "InputEnded", "InputChanged", "SelectionGained", "SelectionLost" },
	BindableEvent = { "Event" },
	RemoteEvent = { "OnClientEvent", "OnServerEvent" },
	Sound = { "Ended", "Loaded", "Played", "Stopped" },
	Player = { "CharacterAdded", "CharacterRemoving", "Chatted" },
	-- (the live city, opts.live: a prompt held, a body that falls; tests fire them by hand)
	ProximityPrompt = { "Triggered", "TriggerEnded", "PromptShown", "PromptHidden", "PromptButtonHoldBegan", "PromptButtonHoldEnded" },
	Humanoid = { "Died", "HealthChanged", "Running", "StateChanged" },
	BasePart = { "Touched", "TouchEnded" },
	Instance = { "Changed", "ChildAdded", "ChildRemoved", "AncestryChanged", "DescendantAdded", "DescendantRemoving", "Destroying", "AttributeChanged" },
}
local EVENT_NAMES = {}
for _, list in EVENTS do
	for _, n in list do
		EVENT_NAMES[n] = true
	end
end
local function eventAllowed(real, name)
	for base, list in EVENTS do
		if real:IsA(base) and table.find(list, name) then
			return true
		end
	end
	return false
end

local wrap
local function unwrap(v)
	if type(v) == "table" and realOf[v] then
		return realOf[v]
	end
	return v
end

local device = nil -- set by Harness.boot
local localPlayer, realPlayers -- assigned in boot
local userIds = byInstance()
local callbacks = {}
local pushes = {}
local kicked = {}
local remoteCalls = 0
local workspaceCamera = nil

-- remote calls are deep-copied like Roblox does, and must be remote-safe
local function isArray(t)
	local n = 0
	for _ in t do
		n += 1
	end
	for i = 1, n do
		if t[i] == nil then
			return false
		end
	end
	return true
end
local function marshal(v, path)
	local tv = type(v)
	if tv == "function" or tv == "thread" then
		error("can't send a " .. tv .. " over a remote (at " .. path .. ")")
	end
	if tv ~= "table" then
		return v
	end
	if realOf[v] then
		return v
	end
	local hasString, hasNumber = false, false
	for k in v do
		if type(k) == "string" then
			hasString = true
		elseif type(k) == "number" then
			hasNumber = true
		else
			error("bad key type over remote at " .. path)
		end
	end
	if hasString and hasNumber then
		error("mixed table would lose data over a remote (at " .. path .. ")")
	end
	if hasNumber and not isArray(v) then
		error("sparse array would lose data over a remote (at " .. path .. ")")
	end
	local out = {}
	for k, child in v do
		out[k] = marshal(child, path .. "." .. tostring(k))
	end
	return out
end
Harness.marshal = marshal

-- ── Absolute* without a layout engine: the Size/Position/UIPadding/UIScale chain ──
local function readOr(real, key, default)
	local ok, v = pcall(function()
		return real[key]
	end)
	if ok and v ~= nil then
		return v
	end
	return default
end

-- a property as a tween reads it: a part's Position is its CFrame's, as the proxy reads it (lune keeps
-- the two apart, and a part moved by its CFrame has no Position of its own)
local function tweenRead(real, key)
	if key == "Position" and real:IsA("BasePart") then
		return real.CFrame.Position
	end
	return real[key]
end

local function guiParentOf(real)
	local p = real.Parent
	while p and not (p:IsA("GuiObject") or p:IsA("LayerCollector")) do
		if p:IsA("Folder") then
			p = p.Parent
		else
			return nil
		end
	end
	return p
end

local function screenRect(gui)
	local ignore = readOr(gui, "IgnoreGuiInset", false)
	-- (as in Roblox: a place on the screen is counted from under Roblox's own top bar, so a layer that covers the bar
	-- starts ABOVE nought. Pixels from the very top are Harness.pixels)
	if ignore then
		return 0, -device.inset, device.width, device.height
	end
	return 0, 0, device.width, device.height - device.inset
end

local function uiScaleOf(real): number
	local s = real:FindFirstChildOfClass("UIScale")
	return if s then readOr(s, "Scale", 1) else 1
end

-- x, y, w, h (absolute pixels) and the scale everything inside is drawn at
-- (a tile in a UIGridLayout with no size of its own: the grid's cell, and its place in the grid,
-- counted once a frame for each grid)
local gridPlaces = { frame = -1, of = {} :: { [any]: any } }
local function gridCell(real, parent, pw: number, ph: number, ps: number): (number?, number?, number?, number?)
	local grid = parent:FindFirstChildOfClass("UIGridLayout")
	if not grid then
		return nil
	end
	if gridPlaces.frame ~= frameNo then
		gridPlaces.frame, gridPlaces.of = frameNo, {}
	end
	local k = keyOf(parent)
	local places = gridPlaces.of[k]
	if not places then
		places = {}
		local kids = {}
		for i, c in parent:GetChildren() do
			if c:IsA("GuiObject") and c.Visible then
				table.insert(kids, { key = keyOf(c), order = c.LayoutOrder, i = i })
			end
		end
		table.sort(kids, function(a, b)
			return if a.order ~= b.order then a.order < b.order else a.i < b.i
		end)
		for i, c in kids do
			places[c.key] = i - 1
		end
		gridPlaces.of[k] = places
	end
	local at = places[keyOf(real)]
	if not at then
		return nil
	end
	local cell, gap = grid.CellSize, grid.CellPadding
	local w, h = cell.X.Scale * pw + cell.X.Offset * ps, cell.Y.Scale * ph + cell.Y.Offset * ps
	local gx, gy = gap.X.Scale * pw + gap.X.Offset * ps, gap.Y.Scale * ph + gap.Y.Offset * ps
	local across = math.max(1, math.floor((pw + gx + 0.01) / math.max(1, w + gx)))
	if grid.FillDirectionMaxCells > 0 then
		across = math.min(across, grid.FillDirectionMaxCells)
	end
	return (at % across) * (w + gx), math.floor(at / across) * (h + gy), w, h
end
-- (RIG_REAL: what grows with its content is as tall as that, `needs` below; it was as tall as its Size says,
-- so a window made to fit had no height at all here)
local grown: any = nil
-- (and what stands in a list stands where the list puts it, `lined` below: every child of a row was at the
-- row's own corner, so a sign that points at one key pointed at the bottom left of the screen)
local lined: any = nil
local function absRect(real, depth: number?)
	depth = (depth or 0) + 1
	if depth > 64 then
		return 0, 0, 0, 0, 1
	end
	if real:IsA("LayerCollector") then
		local x, y, w, h = screenRect(real)
		return x, y, w, h, 1
	end
	if not real:IsA("GuiObject") then
		return 0, 0, 0, 0, 1
	end
	local parent = guiParentOf(real)
	local size = real.Size
	if not parent then
		return 0, 0, size.X.Offset, size.Y.Offset, 1
	end
	local px, py, pw, ph, ps = absRect(parent, depth)
	if parent:IsA("GuiObject") then
		local pad = parent:FindFirstChildOfClass("UIPadding")
		if pad then
			local l = pad.PaddingLeft.Scale * pw + pad.PaddingLeft.Offset * ps
			local r = pad.PaddingRight.Scale * pw + pad.PaddingRight.Offset * ps
			local t = pad.PaddingTop.Scale * ph + pad.PaddingTop.Offset * ps
			local b = pad.PaddingBottom.Scale * ph + pad.PaddingBottom.Offset * ps
			px, py, pw, ph = px + l, py + t, pw - l - r, ph - t - b
		end
	end
	if size.X.Scale == 0 and size.X.Offset == 0 and size.Y.Scale == 0 and size.Y.Offset == 0 then
		local gx, gy, gw, gh = gridCell(real, parent, pw, ph, ps)
		if gx then
			return px + gx, py + gy :: number, gw :: number, gh :: number, ps
		end
	end
	local own = uiScaleOf(real)
	local bw = size.X.Scale * pw + size.X.Offset * ps
	local bh = size.Y.Scale * ph + size.Y.Offset * ps
	if Harness.net.real and grown then
		bw, bh = grown(real, bw, bh, pw, ph, ps)
	end
	-- (a window never grows past its own limit)
	local limit = (size.X.Scale ~= 0 or size.Y.Scale ~= 0) and real:FindFirstChildOfClass("UISizeConstraint")
	if limit then
		local low, high = limit.MinSize, limit.MaxSize
		bw = math.clamp(bw, low.X * ps, math.max(low.X, high.X) * ps)
		bh = math.clamp(bh, low.Y * ps, math.max(low.Y, high.Y) * ps)
	end
	local pos, anchor = real.Position, real.AnchorPoint
	local ax = px + pos.X.Scale * pw + pos.X.Offset * ps
	local ay = py + pos.Y.Scale * ph + pos.Y.Offset * ps
	local w, h = bw * own, bh * own
	if Harness.net.real and lined then
		local lx, ly = lined(real, parent, pw, ph, ps)
		if lx then
			return px + lx, py + ly :: number, w, h, ps * own
		end
	end
	return ax - anchor.X * w, ay - anchor.Y * h, w, h, ps * own
end

-- (Harness.asRoblox(true): what's new has no size until the next frame is laid out, and its size is
-- told to whoever listens, as in Roblox. Only what somebody asked about is kept: `laid`)
local lateLayout = false
local laid: { [any]: { number } } = {}
local laidReal: { [any]: any } = {}
local function rectOf(real): (number, number, number, number)
	if not lateLayout then
		return absRect(real)
	end
	local k = keyOf(real)
	local r = laid[k]
	if not r then
		r = { 0, 0, 0, 0 }
		laid[k], laidReal[k] = r, real
	end
	return r[1], r[2], r[3], r[4]
end
local function layoutPass()
	for k, r in laid do
		local real = laidReal[k]
		local ok, x, y, w, h = pcall(absRect, real)
		local here = pcall(keyOf, real) and real.Parent ~= nil -- (gone: nobody asks again)
		if not ok or not here then
			laid[k], laidReal[k] = nil, nil
			continue
		end
		local moved, sized = x ~= r[1] or y ~= r[2], w ~= r[3] or h ~= r[4]
		if moved or sized then
			r[1], r[2], r[3], r[4] = x, y, w, h
			local p = proxyOf[real]
			for _, key in { sized and "AbsoluteSize", sized and "AbsoluteWindowSize", moved and "AbsolutePosition" } do
				if key then
					if propSignals[p] and propSignals[p][key] then
						propSignals[p][key]:Fire()
					end
					local changed = signalsOf[p] and signalsOf[p].Changed
					if changed then
						changed:Fire(key)
					end
				end
			end
		end
	end
end

-- WHAT A LAYOUT HOLDS (RIG_REAL): how wide and how tall, about as Roblox works it out: a list's
-- children with the gaps between them, a grid's cells, words that wrap (half their size a letter), and
-- things that grow with what is in them. Without it AbsoluteContentSize was always 0, and a page that
-- fits itself to what it holds never did so here
local contentOf: (any, number, number, number) -> (number, number)
local function plainText(real): string
	local t = tostring(readOr(real, "Text", ""))
	return if readOr(real, "RichText", false) then (string.gsub(t, "<[^>]+>", "")) else t
end
-- (how much of its room a thing takes, in its parent's own pixels)
local function needs(real, roomW: number, roomH: number, depth: number): (number, number)
	local size = real.Size
	local auto = tostring(readOr(real, "AutomaticSize", "None")):gsub("^.*%.", "")
	local w, h = size.X.Scale * roomW + size.X.Offset, size.Y.Scale * roomH + size.Y.Offset
	if auto ~= "None" and depth < 24 then
		local pad = real:FindFirstChildOfClass("UIPadding")
		local px = if pad then pad.PaddingLeft.Offset + pad.PaddingRight.Offset else 0
		local py = if pad then pad.PaddingTop.Offset + pad.PaddingBottom.Offset else 0
		local growX, growY = string.find(auto, "X") ~= nil, string.find(auto, "Y") ~= nil
		local cw, ch = 0, 0
		if real:IsA("TextLabel") or real:IsA("TextButton") or real:IsA("TextBox") then
			local tall, wraps, n = readOr(real, "TextSize", 14), readOr(real, "TextWrapped", false), 0
			for line in string.gmatch(plainText(real) .. "\n", "(.-)\n") do
				local long = #line * tall * 0.5
				n += if wraps and not growX and w - px > 1 then math.max(1, math.ceil(long / (w - px))) else 1
				cw = math.max(cw, long)
			end
			ch = if plainText(real) == "" then 0 else n * tall * 1.2
		end
		local iw, ih = contentOf(real, (if growX then math.max(w, roomW) else w) - px, h - py, depth + 1)
		cw, ch = math.max(cw, iw), math.max(ch, ih)
		w = if growX then math.max(w, cw + px) else w
		h = if growY then math.max(h, ch + py) else h
	end
	local limit = real:FindFirstChildOfClass("UISizeConstraint")
	if limit then
		w = math.clamp(w, limit.MinSize.X, math.max(limit.MinSize.X, limit.MaxSize.X))
		h = math.clamp(h, limit.MinSize.Y, math.max(limit.MinSize.Y, limit.MaxSize.Y))
	end
	local own = uiScaleOf(real)
	return w * own, h * own
end
contentOf = function(holder, w: number, h: number, depth: number): (number, number)
	local list, grid = holder:FindFirstChildOfClass("UIListLayout"), holder:FindFirstChildOfClass("UIGridLayout")
	local along = list ~= nil and string.find(tostring(list.FillDirection), "Horizontal") ~= nil
	local wraps = along and readOr(list, "Wraps", false)
	local sum, most, n, wide, rows, line = 0, 0, 0, 0, 0, 0
	for _, c in holder:GetChildren() do
		if c:IsA("GuiObject") and c.Visible then
			n += 1
			if not grid then
				local cw, ch = needs(c, w, h, depth)
				if list then
					local gap = list.Padding.Offset
					if wraps and line > 0 and line + gap + cw > w then
						rows, wide, line, most = rows + most + gap, math.max(wide, line), 0, 0
					end
					line += (if line > 0 then gap else 0) + cw
					sum += (if n > 1 then gap else 0) + ch
					most = math.max(most, ch)
					wide = math.max(wide, cw)
				else
					local pos = c.Position
					wide = math.max(wide, (if pos.X.Scale == 0 then pos.X.Offset else 0) + (if c.Size.X.Scale == 0 then cw else 0))
					most = math.max(most, (if pos.Y.Scale == 0 then pos.Y.Offset else 0) + (if c.Size.Y.Scale == 0 then ch else 0))
				end
			end
		end
	end
	if grid and n > 0 then
		local cell, gap = grid.CellSize, grid.CellPadding
		local cw, ch = cell.X.Scale * w + cell.X.Offset, cell.Y.Scale * h + cell.Y.Offset
		local gx, gy = gap.X.Scale * w + gap.X.Offset, gap.Y.Scale * h + gap.Y.Offset
		local across = math.max(1, math.floor((w + gx + 0.01) / math.max(1, cw + gx)))
		if grid.FillDirectionMaxCells > 0 then
			across = math.min(across, grid.FillDirectionMaxCells)
		end
		local down = math.ceil(n / across)
		across = math.min(across, n)
		return across * cw + (across - 1) * gx, down * ch + (down - 1) * gy
	elseif along then
		return math.max(wide, line), rows + most
	elseif list then
		return wide, sum
	end
	return wide, most
end
local grew, grewAt = {} :: { [any]: { number } }, -1
grown = function(real, w: number, h: number, pw: number, ph: number, ps: number): (number, number)
	local auto = tostring(readOr(real, "AutomaticSize", "None"))
	if string.find(auto, "None") or ps <= 0 then
		return w, h
	end
	if grewAt ~= frameNo then
		grew, grewAt = {}, frameNo
	end
	local k = keyOf(real)
	local r = grew[k]
	if not r then
		r = { 0, 0 }
		grew[k] = r
		local own = math.max(0.001, uiScaleOf(real))
		local ok, nw, nh = pcall(needs, real, pw / ps, ph / ps, 1)
		if ok then
			r[1], r[2] = nw / own, nh / own
		end
	end
	return math.max(w, r[1] * ps), math.max(h, r[2] * ps)
end
-- (where a list puts each of what it holds: in order, with its gaps, from the side it is lined up to. One that
-- wraps, or that scrolls, is left as it was)
local lines: { [any]: any }, linesAt = {}, -1
lined = function(real, parent, pw: number, ph: number, ps: number): (number?, number?)
	if ps <= 0 or not real.Visible or parent:IsA("ScrollingFrame") then
		return nil, nil
	end
	local list = parent:FindFirstChildOfClass("UIListLayout")
	if not list then
		return nil, nil
	end
	if linesAt ~= frameNo then
		lines, linesAt = {}, frameNo
	end
	local k = keyOf(parent)
	local line = lines[k]
	if line == nil then
		local along = string.find(tostring(list.FillDirection), "Horizontal") ~= nil
		if along and readOr(list, "Wraps", false) then
			lines[k] = false
			return nil, nil
		end
		line = {}
		lines[k] = line
		local kids = {}
		for i, c in parent:GetChildren() do
			if c:IsA("GuiObject") and c.Visible then
				local ok, cw, ch = pcall(needs, c, pw / ps, ph / ps, 1)
				table.insert(kids, { key = keyOf(c), name = c.Name, order = c.LayoutOrder, i = i, w = if ok then cw else 0, h = if ok then ch else 0 })
			end
		end
		local byName = string.find(tostring(list.SortOrder), "Name") ~= nil
		table.sort(kids, function(a, b)
			if byName and a.name ~= b.name then
				return a.name < b.name
			elseif not byName and a.order ~= b.order then
				return a.order < b.order
			end
			return a.i < b.i
		end)
		local gap = list.Padding.Offset + list.Padding.Scale * (if along then pw else ph) / ps
		local sum = math.max(0, #kids - 1) * gap
		for _, c in kids do
			sum += if along then c.w else c.h
		end
		local function share(alignment: string, room: number, own: number): number
			return if string.find(alignment, "Center") then (room - own) / 2 elseif string.find(alignment, "Right") or string.find(alignment, "Bottom") then room - own else 0
		end
		local across, down = tostring(list.HorizontalAlignment), tostring(list.VerticalAlignment)
		local at = if along then share(across, pw / ps, sum) else share(down, ph / ps, sum)
		for _, c in kids do
			line[c.key] = if along then { at, share(down, ph / ps, c.h) } else { share(across, pw / ps, c.w), at }
			at += gap + (if along then c.w else c.h)
		end
	end
	local own = line and line[keyOf(real)]
	if not own then
		return nil, nil
	end
	return own[1] * ps, own[2] * ps
end
-- (a layout's content, or a scrolling page's canvas, in real pixels)
local function contentSize(real, canvas: boolean?): (number, number)
	local holder = if canvas then real else real.Parent
	if not holder or not holder:IsA("GuiObject") then
		return 0, 0
	end
	local _, _, w, h, k = absRect(holder)
	local pad = holder:FindFirstChildOfClass("UIPadding")
	local px = if pad then pad.PaddingLeft.Offset + pad.PaddingRight.Offset else 0
	local py = if pad then pad.PaddingTop.Offset + pad.PaddingBottom.Offset else 0
	k = math.max(0.001, k)
	local cw, ch = contentOf(holder, w / k - px, h / k - py, 1)
	return cw * k, ch * k
end
local watched: { [any]: { number } } = {} -- the layouts somebody listens to -> what they were last told
local function contentPass()
	for p, last in watched do
		local real = realOf[p]
		local ok, w, h = pcall(contentSize, real)
		if not ok then
			watched[p] = nil
		elseif math.abs(w - last[1]) > 0.5 or math.abs(h - last[2]) > 0.5 then
			last[1], last[2] = w, h
			if propSignals[p] and propSignals[p].AbsoluteContentSize then
				propSignals[p].AbsoluteContentSize:Fire()
			end
		end
	end
end

local born = byInstance() -- instance (real) -> the frame it was made in (RIG_REAL)
local newborn = {} -- (the proxies of this frame)
local function absolute(real, key: string)
	if Harness.net.real and born[real] == frameNo then
		return roblox.Vector2.new(0, 0)
	end
	local x, y, w, h = rectOf(real)
	if key == "AbsoluteSize" or key == "AbsoluteWindowSize" then
		return roblox.Vector2.new(w, h)
	elseif key == "AbsolutePosition" then
		return roblox.Vector2.new(x, y)
	elseif key == "AbsoluteCanvasSize" and Harness.net.real then
		local ok, cw, ch = pcall(contentSize, real, true)
		local pad = real:FindFirstChildOfClass("UIPadding")
		return roblox.Vector2.new(math.max(w, if ok then cw else 0), math.max(h, (if ok then ch else 0) + (if pad then pad.PaddingTop.Offset + pad.PaddingBottom.Offset else 0)))
	elseif key == "AbsoluteCanvasSize" then
		-- big on purpose: code that scrolls to the end sets CanvasPosition past the end, and
		-- the renderer clamps it to the real end once it knows how tall the content is
		return roblox.Vector2.new(math.max(w, 100000), 100000)
	elseif key == "AbsoluteRotation" then
		local r = 0
		local p = real
		while p and p:IsA("GuiObject") do
			r += p.Rotation
			p = guiParentOf(p)
		end
		return r
	elseif key == "AbsoluteContentSize" then
		local last = Harness.net.real and watched[proxyOf[real]]
		if last then
			return roblox.Vector2.new(last[1], last[2])
		elseif Harness.net.real then
			local ok, cw, ch = pcall(contentSize, real)
			return roblox.Vector2.new(if ok then cw else 0, if ok then ch else 0)
		end
		return roblox.Vector2.new(0, 0)
	end
	return roblox.Vector2.new(w, h)
end

-- (RIG_REAL: DescendantAdded and DescendantRemoving, of whoever listens above the place)
local treeWatched = false
local function tellTree(real, from, name)
	local list = nil
	local a = from
	while a do
		local ap = proxyOf[a]
		local sig = ap and signalsOf[ap] and signalsOf[ap][name]
		if sig and #sig.conns > 0 then
			if not list then
				list = real:GetDescendants()
				table.insert(list, 1, real)
			end
			sig:Each(list, wrap)
		end
		a = a.Parent
	end
end

-- ── tags ────────────────────────────────────────────────────────────────────
-- (RIG_REAL: CollectionService, as in Roblox: whoever asks hears of everything with their tag that comes
-- into the game or leaves it. Lune has none, so whatever finds its parts by a tag broke at its start
-- here: no clothes were ever laid, no cloth swung, and no test knew)
local tagAdded, tagGone, tagsOn = {}, {}, false
local function inGame(real): boolean
	local ok, there = pcall(function()
		local a = real
		while a.Parent do
			a = a.Parent
		end
		return a.ClassName == "DataModel"
	end)
	return ok and there
end
local function tell(real, signals)
	local function one(d)
		for _, tag in d:GetTags() do
			if signals[tag] then
				signals[tag]:Fire(wrap(d))
			end
		end
	end
	one(real)
	for _, d in real:GetDescendants() do
		one(d)
	end
end
local function tagService(dm)
	tagsOn = true
	local function signal(all)
		return function(_, tag)
			all[tag] = all[tag] or Signal.new()
			return all[tag]
		end
	end
	return {
		GetTagged = function(_, tag)
			local out = {}
			for _, d in dm:GetDescendants() do
				if d:HasTag(tag) then
					table.insert(out, wrap(d))
				end
			end
			return out
		end,
		GetInstanceAddedSignal = signal(tagAdded),
		GetInstanceRemovedSignal = signal(tagGone),
		HasTag = function(_, p, tag)
			return unwrap(p):HasTag(tag)
		end,
		GetTags = function(_, p)
			return unwrap(p):GetTags()
		end,
		AddTag = function(_, p, tag)
			p:AddTag(tag)
		end,
		RemoveTag = function(_, p, tag)
			unwrap(p):RemoveTag(tag)
			if tagGone[tag] and inGame(unwrap(p)) then
				tagGone[tag]:Fire(p)
			end
		end,
	}
end

-- ── methods on proxies ──────────────────────────────────────────────────────
local Methods = {}
function Methods.AddTag(p, tag)
	local real = realOf[p]
	local had = real:HasTag(tag)
	real:AddTag(tag)
	if tagAdded[tag] and not had and inGame(real) then
		tagAdded[tag]:Fire(p)
	end
end
local locked = setmetatable({}, { __mode = "k" }) -- (RIG_REAL: what was destroyed)
local gone = setmetatable({}, { __mode = "k" }) -- (destroyed already: once more does nothing, as in Roblox)
-- WHAT IS DESTROYED IS LET GO. The rig kept every thing it ever made, with its signals and all they
-- hold: a test that opens a hundred windows grew to four gigabytes, and the machine stopped it.
-- (RIG_REAL: a script may still read a thing it destroyed, so the thing itself goes when nobody holds it)
local graves, graveOf, graveN, graveDue = setmetatable({}, { __mode = "v" }), {}, 0, 4000
local function bury(list)
	for _, item in list do
		local real = realOf[item]
		signalsOf[item], propSignals[item], attrSignals[item], watched[item] = nil, nil, nil, nil
		-- (one of them may have been destroyed on the way, by who heard that it goes: Lune can't be asked
		-- for its name any more then, and there is nothing left to let go of)
		if real and pcall(keyOf, real) then
			proxyOf[real], vpCamera[real], avatarOf[real], born[real] = nil, nil, nil, nil
			if Harness.net.real then
				graveN += 1
				graves[graveN], graveOf[graveN] = item, real
			end
		end
	end
end
local function sweepGraves()
	if graveN < graveDue then
		return
	end
	local n = 0
	for id, real in graveOf do
		if graves[id] == nil then
			graveOf[id] = nil
			pcall(real.Destroy, real)
		else
			n += 1
		end
	end
	graveDue = graveN + math.max(2000, n // 2)
end
function Methods.Destroy(p)
	local real = realOf[p]
	-- (or gone with whatever it stood in: Lune raises for anything asked of it then)
	if gone[p] or not pcall(function()
		return real.Name
	end) then
		return
	end
	local list = { p }
	for _, d in real:GetDescendants() do
		local dp = proxyOf[d]
		if dp then
			table.insert(list, dp)
		end
	end
	for _, item in list do
		gone[item] = true
		local sig = signalsOf[item] and signalsOf[item].Destroying
		if sig then
			sig.now = true -- (Lune can't read a thing once it is gone; Roblox can)
			sig:Fire()
		end
	end
	-- (as Roblox does: the parent hears of it once it is gone)
	local parent = nil
	pcall(function()
		parent = real.Parent
	end)
	local pp = parent and proxyOf[parent]
	local left = pp and signalsOf[pp] and signalsOf[pp].ChildRemoved
	if left then
		real.Parent = nil -- (it can still be read then; Lune's can't be once it is destroyed)
		left.now = true
		left:Fire(p)
	end
	-- (RIG_REAL: a thing that is gone can still be read and written in Roblox, it only has no parent,
	-- can't be given one, and nothing of it is listened to any more. Lune raises for all of it, so
	-- there it is taken apart by hand)
	if Harness.net.real then
		for _, item in list do
			for _, sig in signalsOf[item] or {} do
				for _, conn in sig.conns or {} do
					conn.Connected = false
				end
				sig.conns = {}
			end
			locked[item] = true
		end
		if next(tagGone) and inGame(real) then
			tell(real, tagGone)
		end
		if treeWatched then
			tellTree(real, real.Parent, "DescendantRemoving")
		end
		for _, d in real:GetDescendants() do
			d.Parent = nil
		end
		real.Parent = nil
		bury(list)
		return
	end
	bury(list)
	real:Destroy()
end
function Methods.GetChildren(p)
	local out = {}
	for _, c in realOf[p]:GetChildren() do
		table.insert(out, wrap(c))
	end
	return out
end
function Methods.GetDescendants(p)
	local out = {}
	for _, c in realOf[p]:GetDescendants() do
		table.insert(out, wrap(c))
	end
	return out
end
function Methods.FindFirstChild(p, name, recursive)
	return wrap(realOf[p]:FindFirstChild(name, recursive == true))
end
function Methods.FindFirstChildOfClass(p, cls)
	return wrap(realOf[p]:FindFirstChildOfClass(cls))
end
function Methods.FindFirstChildWhichIsA(p, cls, recursive)
	return wrap(realOf[p]:FindFirstChildWhichIsA(cls, recursive == true))
end
function Methods.FindFirstAncestor(p, name)
	local a = realOf[p].Parent
	while a and a.Name ~= name do
		a = a.Parent
	end
	return wrap(a)
end
function Methods.FindFirstAncestorOfClass(p, cls)
	local a = realOf[p].Parent
	while a and a.ClassName ~= cls do
		a = a.Parent
	end
	return wrap(a)
end
function Methods.FindFirstAncestorWhichIsA(p, cls)
	local a = realOf[p].Parent
	while a and not a:IsA(cls) do
		a = a.Parent
	end
	return wrap(a)
end
function Methods.IsDescendantOf(p, other)
	local target = unwrap(other)
	local a = realOf[p].Parent
	while a do
		if a == target then
			return true
		end
		a = a.Parent
	end
	return false
end
function Methods.WaitForChild(p, name, limit)
	local c = realOf[p]:FindFirstChild(name)
	if not c and limit == nil then
		-- (said out loud as well: a pcall round it catches the error here, but not the wait in Roblox)
		table.insert(errors, "WaitForChild would hang forever: " .. tostring(name) .. " in " .. realOf[p]:GetFullName() .. "\n" .. debug.traceback())
	end
	assert(c or limit, "WaitForChild would hang forever: " .. tostring(name))
	-- (RIG_REAL: as in Roblox it waits for what comes later, and only then gives up. At once was kind:
	-- nobody saw what a screen does in those seconds)
	if not c and Harness.net.real and limit > 0 and coroutine.isyieldable() then
		local by = now + limit
		repeat
			task.wait()
			pcall(function()
				c = realOf[p]:FindFirstChild(name)
			end)
		until c or now >= by
	end
	return c and wrap(c) or nil
end
function Methods.IsA(p, cls)
	return realOf[p]:IsA(cls)
end
function Methods.Clone(p)
	-- (a copy is its own thing: it must not carry the first one's key, or both answer to one proxy
	-- and renaming the copy renames the first)
	local copy = realOf[p]:Clone()
	if copy then
		copy:SetAttribute("__harnessKey", nil)
		for _, d in copy:GetDescendants() do
			if d:GetAttribute("__harnessKey") ~= nil then
				d:SetAttribute("__harnessKey", nil)
			end
		end
	end
	return wrap(copy)
end
function Methods.SetAttribute(p, k, v)
	realOf[p]:SetAttribute(k, v)
	local sig = signalsOf[p] and signalsOf[p].AttributeChanged
	if sig then
		sig:Fire(k)
	end
	local one = attrSignals[p] and attrSignals[p][k]
	if one then
		one:Fire()
	end
end
-- (one attribute's signal: the live city's server watches a body's HunterLevel)
function Methods.GetAttributeChangedSignal(p, k)
	attrSignals[p] = attrSignals[p] or {}
	attrSignals[p][k] = attrSignals[p][k] or Signal.new()
	return attrSignals[p][k]
end
function Methods.GetAttribute(p, k)
	return realOf[p]:GetAttribute(k)
end
function Methods.GetAttributes(p)
	return realOf[p]:GetAttributes()
end
function Methods.GetFullName(p)
	return realOf[p]:GetFullName()
end
function Methods.GetPropertyChangedSignal(p, prop)
	local real = realOf[p]
	if string.sub(prop, 1, 8) ~= "Absolute" then
		local _ = readOr(real, prop, nil) -- (a typo in the name would fail here in ui_smoke)
	elseif lateLayout and real:IsA("GuiBase2d") then
		rectOf(real) -- (watched: its size is told once it's laid out)
	elseif Harness.net.real and prop == "AbsoluteContentSize" then
		watched[p] = watched[p] or { 0, 0 }
	end
	propSignals[p] = propSignals[p] or {}
	propSignals[p][prop] = propSignals[p][prop] or Signal.new()
	return propSignals[p][prop]
end
function Methods.ClearAllChildren(p)
	realOf[p]:ClearAllChildren()
end
-- (a model's box, on the world's axes: enough for staging and effects)
function Methods.GetBoundingBox(p)
	local lo, hi = nil, nil
	local real = unwrap(p)
	for _, d in real:GetDescendants() do
		if d:IsA("BasePart") then
			local a = d.CFrame.Position - d.Size / 2
			local b = d.CFrame.Position + d.Size / 2
			lo = if lo then roblox.Vector3.new(math.min(lo.X, a.X), math.min(lo.Y, a.Y), math.min(lo.Z, a.Z)) else a
			hi = if hi then roblox.Vector3.new(math.max(hi.X, b.X), math.max(hi.Y, b.Y), math.max(hi.Z, b.Z)) else b
		end
	end
	lo, hi = lo or roblox.Vector3.new(0, 0, 0), hi or roblox.Vector3.new(0, 0, 0)
	return roblox.CFrame.new((lo + hi) / 2), hi - lo
end
function Methods.FillBlock(_, cf, size, material)
	assert(luneTypeof(cf) == "CFrame" and luneTypeof(size) == "Vector3" and luneTypeof(material) == "EnumItem", "bad FillBlock args")
end
function Methods.InvokeServer(p, ...)
	local cb = callbacks[p]
	assert(cb, "InvokeServer with no OnServerInvoke set")
	remoteCalls += 1
	-- (tests/press_check: a slow line, or one that never brings an answer)
	local net = Harness.net
	if net.delay and coroutine.isyieldable() then
		task.wait(net.delay)
	end
	if net.none then
		return nil
	end
	-- a round trip takes a moment, and the server's rate limit counts on os.clock
	now += 0.13
	local args = marshal({ ... }, "args")
	return marshal(cb(localPlayer, table.unpack(args)), "response")
end
function Methods.GetPlayers(_)
	local list = {}
	for _, child in realPlayers:GetChildren() do
		if child:IsA("Player") then
			table.insert(list, wrap(child))
		end
	end
	return list
end
function Methods.GetPlayerByUserId(_, id)
	for _, child in realPlayers:GetChildren() do
		if child:IsA("Player") and (userIds[child] or 4242) == id then
			return wrap(child)
		end
	end
	return nil
end
-- server -> client pushes: delivered to the app for the local player, recorded for others
function Methods.FireClient(p, player, payload)
	assert(realOf[p]:IsA("RemoteEvent"), "FireClient on a non-RemoteEvent")
	local data = marshal(payload, "push")
	if player == localPlayer then
		local sig = signalsOf[p] and signalsOf[p].OnClientEvent
		if sig then
			sig:Fire(data)
		end
	else
		table.insert(pushes, { player = player, payload = data })
	end
end
function Methods.FireAllClients(p, payload)
	for _, child in realPlayers:GetChildren() do
		if child:IsA("Player") then
			Methods.FireClient(p, wrap(child), payload)
		end
	end
end
function Methods.Kick(_, msg)
	table.insert(kicked, msg)
end
-- (who is whose friend on Roblox: a test says so, h.befriend(one, other))
local befriended: { [string]: boolean } = {}
local function two(a: number, b: number): string
	return math.min(a, b) .. "/" .. math.max(a, b)
end
function Methods.IsFriendsWithAsync(p, userId)
	return befriended[two(p.UserId, userId)] == true
end
-- BindableEvent:Fire() fires its .Event signal (Layout uses one to say the size changed)
function Methods.Fire(p, ...)
	assert(realOf[p]:IsA("BindableEvent"), "Fire on a non-BindableEvent")
	local sig = signalsOf[p] and signalsOf[p].Event
	if sig then
		sig:Fire(...)
	end
end
function Methods.Play(p)
	local _ = realOf[p]
end
-- (the live city, opts.live: a Humanoid with no engine under it. A blow takes Health; walking
-- and its states go nowhere, a test puts bodies where it wants them)
function Methods.TakeDamage(p, amount)
	local real = realOf[p]
	assert(real:IsA("Humanoid"), "TakeDamage on a non-Humanoid")
	real.Health = math.max(0, real.Health - (tonumber(amount) or 0))
end
-- (where each was last told to walk to: a test that wants a body to walk moves it there itself)
Harness.sentTo = setmetatable({}, { __mode = "k" })
function Methods.MoveTo(p, to, ...)
	Harness.sentTo[p] = to
end
function Methods.Move(p, ...)
	local _ = realOf[p]
end
function Methods.ChangeState(p, ...)
	local _ = realOf[p]
end
function Methods.SetStateEnabled(p, ...)
	local _ = realOf[p]
end
-- (particles thrown by hand: nobody draws them here)
function Methods.Emit(_p) end
function Methods.Stop(p)
	local _ = realOf[p]
end
function Methods.Pause(p)
	local _ = realOf[p]
end
function Methods.Resume(p)
	local _ = realOf[p]
end
function Methods.CaptureFocus() end
function Methods.ReleaseFocus() end
function Methods.IsFocused()
	return false
end

local function fireChanged(p, key)
	local ps = propSignals[p]
	if ps and ps[key] then
		ps[key]:Fire()
	end
	local changed = signalsOf[p] and signalsOf[p].Changed
	if changed then
		changed:Fire(key)
	end
end

local meta = {}
meta.__index = function(p, key)
	local real = realOf[p]
	if EVENT_NAMES[key] then
		if not eventAllowed(real, key) then
			error(key .. " is not a valid member of " .. real.ClassName, 2)
		end
		signalsOf[p] = signalsOf[p] or {}
		signalsOf[p][key] = signalsOf[p][key] or Signal.new()
		if Harness.net.real and (key == "DescendantAdded" or key == "DescendantRemoving") then
			treeWatched = true
		end
		return signalsOf[p][key]
	end
	local m = Methods[key]
	if m then
		return m
	end
	if type(key) == "string" and string.sub(key, 1, 8) == "Absolute" then
		return absolute(real, key)
	end
	local cls = real.ClassName
	if key == "LocalPlayer" and cls == "Players" then
		return localPlayer
	end
	if cls == "Player" then
		if key == "UserId" then
			return userIds[real] or 4242
		elseif key == "DisplayName" then
			return real.Name
		end
	end
	-- The open-floor mock has no obstruction geometry. Pursuit tests supply blocked rays.
	-- (Loader.globals.TestRaycast: a test's own ground)
	if key == "Raycast" and cls == "Workspace" then return function(_,...)local f=Loader.globals.TestRaycast return if f then f(...) else nil end end
	if key == "GetServerTimeNow" and cls == "Workspace" then return function()return now end end
	if key == "CurrentCamera" then
		if cls == "Workspace" then
			return wrap(workspaceCamera)
		elseif real:IsA("ViewportFrame") then
			return wrap(vpCamera[real])
		end
	end
	if key == "ViewportSize" and real == workspaceCamera then
		return roblox.Vector2.new(device.width, device.height)
	end
	if key == "TextBounds" and real:IsA("GuiObject") then
		local text = tostring(readOr(real, "Text", ""))
		local size = readOr(real, "TextSize", 14)
		local lines = select(2, string.gsub(text, "\n", "\n")) + 1
		return roblox.Vector2.new(math.min(#text, 400) * size * 0.5, size * lines)
	end
	if key == "TextFits" then
		return true
	end
	-- (a Sound offline: loaded at once, a few seconds long; the engine works these out itself)
	if cls == "Sound" then
		if key == "IsLoaded" then
			return true
		elseif key == "TimeLength" then
			return 3
		elseif key == "Loaded" then
			signalsOf[p] = signalsOf[p] or {}
			signalsOf[p][key] = signalsOf[p][key] or Signal.new()
			return signalsOf[p][key]
		end
	end
	-- (@lune/roblox keeps a part's Position apart from its CFrame; the engine works one out of the
	-- other: here a part's Position is always its CFrame's)
	if key == "Position" and real:IsA("BasePart") then
		return real.CFrame.Position
	end
	-- (lune has no PivotTo / GetPivot: a model is moved by its root, and every part with it)
	if key == "PivotTo" or key == "GetPivot" then
		local function rootOf(): any
			local ok, primary = pcall(function()
				return real.PrimaryPart
			end)
			if ok and primary then
				return primary
			end
			if real:IsA("BasePart") then
				return real
			end
			return real:FindFirstChildWhichIsA("BasePart", true)
		end
		if key == "GetPivot" then
			return function()
				local root = rootOf()
				return if root then root.CFrame else roblox.CFrame.new()
			end
		end
		return function(_self, cf)
			local root = rootOf()
			local from = if root then root.CFrame else nil
			local parts = real:GetDescendants()
			if real:IsA("BasePart") then
				table.insert(parts, real)
			end
			for _, d in parts do
				if d:IsA("BasePart") then
					d.CFrame = if from then cf * from:ToObjectSpace(d.CFrame) else cf
				end
			end
		end
	end
	if clearedN > 0 then
		local ok, c = pcall(function()
			return cleared[real]
		end)
		if ok and c and c[key] then
			return nil
		end
	end
	if key == "Health" or key == "MaxHealth" then
		-- (Lune knows no default for them: a new Humanoid has 100 of both)
		local okH, n = pcall(function()
			return real[key]
		end)
		return if okH and n ~= nil then n else 100
	end
	if key == "AssemblyLinearVelocity" or key == "AssemblyAngularVelocity" then
		-- (nothing moves by itself here: standing still unless something set it)
		local okV, vel = pcall(function()
			return real[key]
		end)
		return if okV and vel ~= nil then vel else roblox.Vector3.zero
	end
	if key == "Name" or key == "Parent" then
		-- (a thing that is gone still has its name in Roblox, and no parent; Lune raises)
		local okN, n = pcall(function()
			return real[key]
		end)
		if not okN then
			return if key == "Name" then "" else nil
		end
	end
	if key == "Position" or key == "CFrame" or key == "PrimaryPart" then
		-- (and a part that is gone still says where it was, a model that it has none; Lune raises)
		local okP, at = pcall(function()
			return real[key]
		end)
		if not okP and string.find(tostring(at), "destroyed", 1, true) then
			return if key == "Position" then roblox.Vector3.zero elseif key == "CFrame" then roblox.CFrame.new() else nil
		end
	end
	local v = real[key]
	if type(v) == "function" then
		-- a method this harness doesn't special-case: call it on the real instance
		return function(_self, ...)
			local args = table.pack(...)
			for i = 1, args.n do
				args[i] = unwrap(args[i])
			end
			local out = table.pack(v(real, table.unpack(args, 1, args.n)))
			for i = 1, out.n do
				if luneTypeof(out[i]) == "Instance" then
					out[i] = wrap(out[i])
				end
			end
			return table.unpack(out, 1, out.n)
		end
	end
	if luneTypeof(v) == "Instance" then
		return wrap(v)
	end
	return v
end
meta.__newindex = function(p, key, value)
	local real = realOf[p]
	if key == "OnServerInvoke" then
		assert(real:IsA("RemoteFunction"), "OnServerInvoke on a non-RemoteFunction")
		callbacks[p] = value
		return
	end
	if key == "OnInvoke" then
		-- (a BindableFunction's callback: kept here, offline has no engine to call it)
		assert(real:IsA("BindableFunction"), "OnInvoke on a non-BindableFunction")
		callbacks[p] = value
		return
	end
	if key == "Parent" and Loader.isNode(value) then
		Loader.attach(value, real.Name, p)
		return
	end
	value = unwrap(value)
	if key == "Position" and real:IsA("BasePart") and luneTypeof(value) == "Vector3" then
		real.CFrame = real.CFrame.Rotation + value
		fireChanged(p, key)
		return
	end
	if key == "CurrentCamera" then
		if real.ClassName == "Workspace" then
			workspaceCamera = value
			return
		elseif real:IsA("ViewportFrame") then
			vpCamera[real] = value
			pcall(function()
				real.CurrentCamera = value
			end)
			return
		end
	end
	-- (@lune/roblox can't set a reference, like a Player's Character, to nothing: it reads as
	-- nothing here till it's set again)
	if value == nil then
		local ok = pcall(function()
			real[key] = nil
		end)
		if not ok then
			cleared[real] = cleared[real] or {}
			cleared[real][key] = true
			clearedN += 1
		end
		fireChanged(p, key)
		return
	end
	if clearedN > 0 then
		local ok, c = pcall(function()
			return cleared[real]
		end)
		if ok and c then
			c[key] = nil
		end
	end
	if key == "Parent" and locked[p] then
		error("The Parent property of " .. real.Name .. " is locked, it was destroyed", 2)
	end
	local was = tagsOn and key == "Parent" and inGame(real)
	if treeWatched and key == "Parent" and real.Parent then
		tellTree(real, real.Parent, "DescendantRemoving")
	end
	real[key] = value
	fireChanged(p, key)
	if treeWatched and key == "Parent" then
		tellTree(real, value, "DescendantAdded")
	end
	if tagsOn and key == "Parent" and was ~= inGame(real) then
		tell(real, if was then tagGone else tagAdded)
	end
	if key == "Parent" then
		-- (as Roblox does: whoever watches the new parent hears of it)
		local pp = proxyOf[value]
		local came = pp and signalsOf[pp] and signalsOf[pp].ChildAdded
		if came then
			came:Fire(p)
		end
	end
end
meta.__tostring = function(p)
	return "Proxy<" .. realOf[p].ClassName .. ">"
end

function wrap(real)
	if real == nil then
		return nil
	end
	local p = proxyOf[real]
	if p then
		return p
	end
	p = setmetatable({}, meta)
	realOf[p] = real
	proxyOf[real] = p
	return p
end

-- TweenService on the virtual clock
local function startTween(tw)
	local real = realOf[tw.inst]
	if not real then
		return
	end
	-- a newer tween on the same property takes it over
	for _, other in tweens do
		if other ~= tw and other.inst == tw.inst then
			for k in tw.props do
				other.props[k] = nil
			end
		end
	end
	tw.from = {}
	for k in tw.props do
		tw.from[k] = if k == "Position" and real:IsA("BasePart") then real.CFrame.Position else readOr(real, k, nil)
	end
	tw.start = now + tw.delay
	tw.state = "Playing"
	if not table.find(tweens, tw) then
		table.insert(tweens, tw)
	end
end

local function updateTweens()
	local live = {}
	for _, tw in tweens do
		if tw.state ~= "Playing" then
			continue
		end
		if now < tw.start then
			table.insert(live, tw)
			continue
		end
		local t = if tw.time <= 0 then 1 else (now - tw.start) / tw.time
		local done = t >= 1
		local k = if tw.reversing then 1 - ease(tw.style, tw.direction, t) else ease(tw.style, tw.direction, t)
		local ok = pcall(function()
			for key, target in tw.props do
				local from = tw.from[key]
				if from ~= nil then
					tw.inst[key] = lerp(from, target, k)
				else
					tw.inst[key] = target
				end
			end
		end)
		if not ok then
			tw.state = "Cancelled"
			continue
		end
		if done then
			if tw.reverses and not tw.reversing then
				tw.reversing = true
				tw.start = now
				table.insert(live, tw)
			elseif tw.repeats ~= 0 then
				tw.repeats -= 1
				tw.reversing = false
				tw.start = now
				table.insert(live, tw)
			else
				tw.state = "Completed"
				tw.Completed:Fire(roblox.Enum.PlaybackState.Completed)
			end
		else
			table.insert(live, tw)
		end
	end
	tweens = live
end

local function tweenService()
	return {
		Create = function(_, inst, info, props)
			assert(type(info) == "table" and info.__tweenInfo, "TweenService:Create needs a TweenInfo")
			assert(type(inst) == "table" and realOf[inst], "TweenService:Create needs an Instance")
			local real = realOf[inst]
			for k, v in props do
				-- validates tweened property names and types, like Roblox does on Create
				local current = tweenRead(real, k)
				assert(luneTypeof(current) == luneTypeof(v) or current == nil, "can't tween " .. tostring(k) .. " from " .. luneTypeof(current) .. " to " .. luneTypeof(v))
			end
			local a = info.args
			local tw = {
				inst = inst,
				props = table.clone(props),
				time = tonumber(a[1]) or 1,
				style = if a[2] then a[2].Name else "Quad",
				direction = if a[3] then a[3].Name else "Out",
				repeats = tonumber(a[4]) or 0,
				reverses = a[5] == true,
				delay = tonumber(a[6]) or 0,
				state = "Begin",
				Completed = Signal.new(),
			}
			function tw.Play()
				startTween(tw)
			end
			function tw.Cancel()
				tw.state = "Cancelled"
			end
			function tw.Pause()
				tw.state = "Paused"
			end
			function tw.Destroy()
				tw.state = "Cancelled"
			end
			return setmetatable(tw, {
				__index = function(_, k)
					if k == "PlaybackState" then
						return roblox.Enum.PlaybackState[tw.state]
					end
					return nil
				end,
			})
		end,
		GetValue = function(_, alpha, style, direction)
			return ease(style.Name, direction.Name, alpha)
		end,
	}
end

-- ── one frame of the world ──────────────────────────────────────────────────
local runService = nil
local function frameSignal()
	local s = Signal.new()
	s.now = true -- (the frame itself: never deferred)
	return s
end
local function step()
	frameNo += 1
	if frameNo % 60 == 0 then
		sweepGraves()
	end
	if #newborn > 0 then
		local list = newborn
		newborn = {}
		for _, p in list do
			local ps = propSignals[p]
			for _, key in { "AbsoluteSize", "AbsolutePosition", "AbsoluteWindowSize" } do
				if ps and ps[key] then
					ps[key]:Fire()
				end
			end
		end
	end
	-- (a frame is as long as the work that was done in it)
	local FRAME = math.max(FRAME, spent, Harness.net.frame or 0)
	spent = 0
	now += FRAME
	updateTweens()
	if Harness.net.real and frameNo % 2 == 0 then
		contentPass()
	end
	if lateLayout then
		layoutPass()
		flushDeferred()
	end
	if runService then
		for _, fn in runService.bound do
			local ok, err = pcall(fn, FRAME)
			if not ok then
				table.insert(errors, "RenderStep: " .. tostring(err))
			end
		end
		-- (every step of a frame, in Roblox's order. The three round the physics once never ran here, and
		-- the monsters' animation, which lives in PreSimulation, was broken for a day without a test red)
		runService.PreRender:Fire(FRAME)
		runService.RenderStepped:Fire(FRAME)
		runService.PreAnimation:Fire(FRAME)
		runService.Stepped:Fire(now, FRAME)
		runService.PreSimulation:Fire(FRAME)
		runService.PostSimulation:Fire(FRAME)
		runService.Heartbeat:Fire(FRAME)
	end
	local due, keep = {}, {}
	for _, s in sleepers do
		if s.minFrame <= frameNo and s.wake <= now + 1e-9 then
			table.insert(due, s)
		else
			table.insert(keep, s)
		end
	end
	sleepers = keep
	table.sort(due, function(a, b)
		if a.wake ~= b.wake then
			return a.wake < b.wake
		end
		return a.seq < b.seq
	end)
	for _, s in due do
		if s.isWait then
			resume(s.co, now - s.start)
		else
			resume(s.co, table.unpack(s.args, 1, s.args.n))
		end
		flushDeferred()
	end
	flushDeferred()
end

-- as a real place does it: events deferred, sizes known a frame late (tests/as_roblox_check)
-- where a thing is in pixels from the screen's very top left: what a picture shows, and what a finger touches
function Harness.pixels(gui: any): (number, number, number, number)
	local p, s = gui.AbsolutePosition, gui.AbsoluteSize
	return p.X, p.Y + device.inset, s.X, s.Y
end

function Harness.asRoblox(on: boolean)
	deferredSignals, lateLayout = on, on
end

-- ── boot ────────────────────────────────────────────────────────────────────
--[[
	device = { name, width, height, inset (topbar, px), touch, keyboard, mouse, gamepad }
	Returns h, the handle the driver uses (h.* below).
]]
function Harness.boot(dev, opts)
	opts = opts or {}
	device = dev
	math.randomseed(opts.seed or 1)
	local fs = require("@lune/fs")
	assert(fs.isDir("src/client") and fs.isDir("src/server") and fs.isDir("src/shared"), "run this from the repo root (src/client, src/server and src/shared must be here)")

	local dm = roblox.Instance.new("DataModel")
	local realLocal = roblox.Instance.new("Player")
	realLocal.Name = "Tester"
	realLocal.Parent = dm:GetService("Players")
	local playerGui = roblox.Instance.new("PlayerGui")
	playerGui.Parent = realLocal
	realPlayers = dm:GetService("Players")
	localPlayer = wrap(realLocal)
	userIds[realLocal] = 4242
	local realWorkspace = dm:GetService("Workspace")
	workspaceCamera = roblox.Instance.new("Camera")
	workspaceCamera.Name = "Camera"
	workspaceCamera.Parent = realWorkspace

	local sharedRoot -- assigned below; the ReplicatedStorage stub hands it out
	local services = {}
	local function service(name: string)
		if services[name] then
			return services[name]
		end
		local s
		if name == "ReplicatedStorage" then
			-- LifeSim is the game's shared code (loader nodes); anything else the game puts in
			-- ReplicatedStorage (a hair cache, a mesh kit) lives in a real one
			local realRS = dm:GetService("ReplicatedStorage")
			local rsProxy = wrap(realRS)
			s = setmetatable({
				WaitForChild = function(_, child)
					if child == "LifeSim" then
						return sharedRoot
					end
					local found = rsProxy:FindFirstChild(child)
					assert(found, "unexpected ReplicatedStorage child " .. tostring(child))
					return found
				end,
				FindFirstChild = function(_, child)
					if child == "LifeSim" then
						return sharedRoot
					end
					return rsProxy:FindFirstChild(child)
				end,
			}, { __index = function(_, k)
				local v = rsProxy[k]
				if type(v) == "function" then
					return function(_self, ...)
						return v(rsProxy, ...)
					end
				end
				return v
			end })
			realOf[s] = realRS
		elseif name == "TextService" then
			s = {
				FilterStringAsync = function(_, text, userId, context)
					assert(type(text) == "string" and type(userId) == "number" and luneTypeof(context) == "EnumItem", "bad FilterStringAsync args")
					return {
						GetNonChatStringForBroadcastAsync = function()
							return text
						end,
					}
				end,
				GetTextSize = function(_, text, size)
					return roblox.Vector2.new(#tostring(text) * size * 0.5, size)
				end,
			}
		elseif name == "TweenService" then
			s = tweenService()
		elseif name == "RunService" then
			s = {
				Heartbeat = frameSignal(),
				RenderStepped = frameSignal(),
				Stepped = frameSignal(),
				PreRender = frameSignal(),
				PreAnimation = frameSignal(),
				PreSimulation = frameSignal(),
				PostSimulation = frameSignal(),
				bound = {},
				IsStudio = function()
					return true
				end,
				IsClient = function()
					return true
				end,
				IsServer = function()
					return true
				end,
			}
			-- the camera loops of the (stubbed) 3D backdrop would run here every frame
			s.BindToRenderStep = function(_, bindName, _prio, fn)
				s.bound[bindName] = fn
			end
			s.UnbindFromRenderStep = function(_, bindName)
				s.bound[bindName] = nil
			end
			runService = s
		elseif name == "Players" then
			s = wrap(realPlayers)
		elseif name == "StarterGui" then
			s = { SetCoreGuiEnabled = function() end, SetCore = function() end, GetCoreGuiEnabled = function()
				return true
			end }
		elseif name == "UserInputService" then
			s = {
				TouchEnabled = dev.touch == true,
				KeyboardEnabled = dev.keyboard == true,
				MouseEnabled = dev.mouse == true,
				GamepadEnabled = dev.gamepad == true,
				VREnabled = false,
				InputBegan = Signal.new(),
				JumpRequest = Signal.new(),
				InputChanged = Signal.new(),
				InputEnded = Signal.new(),
				WindowFocusReleased = Signal.new(),
				WindowFocused = Signal.new(),
				LastInputTypeChanged = Signal.new(),
				TextBoxFocused = Signal.new(),
				TextBoxFocusReleased = Signal.new(),
				GetLastInputType = function()
					return if dev.touch then roblox.Enum.UserInputType.Touch else roblox.Enum.UserInputType.MouseButton1
				end,
				GetMouseLocation = function()
					return roblox.Vector2.new(-1000, -1000)
				end,
			}
		elseif name == "GuiService" then
			s = {
				IsTenFootInterface = function()
					return dev.console == true
				end,
				GetGuiInset = function()
					return roblox.Vector2.new(0, dev.inset), roblox.Vector2.new(0, 0)
				end,
				SelectedObject = nil,
				AutoSelectGuiEnabled = true,
				TopbarInset = { Height = dev.inset, Width = dev.width, Min = roblox.Vector2.new(0, 0), Max = roblox.Vector2.new(dev.width, dev.inset) },
			}
		elseif name == "TextChatService" then
			-- no chat channel here: city news falls back to StarterGui:SetCore
			s = { FindFirstChild = function()
				return nil
			end }
		elseif name == "ProximityPromptService" then
			-- (the walked city's client watches the prompts shown to it: a duel's own prompt is hidden)
			s = { Enabled = true, PromptShown = Signal.new(), PromptHidden = Signal.new(), PromptTriggered = Signal.new(), PromptButtonHoldBegan = Signal.new(), PromptButtonHoldEnded = Signal.new() }
		elseif name == "Debris" then
			s = { AddItem = function() end }
		elseif name == "ContextActionService" then
			s = { BindAction = function() end, UnbindAction = function() end, BindActionAtPriority = function() end }
		elseif name == "SoundService" then
			s = wrap(dm:GetService("SoundService"))
			Methods.PlayLocalSound = function() end
		elseif name == "MarketplaceService" then
			s = {
				PromptGamePassPurchase = function() end,
				PromptProductPurchase = function() end,
				UserOwnsGamePassAsync = function()
					return false
				end,
				GetProductInfo = function()
					return {}
				end,
				PromptGamePassPurchaseFinished = Signal.new(),
				PromptProductPurchaseFinished = Signal.new(),
			}
			local real = dm:GetService("MarketplaceService")
			setmetatable(s, { __index = function(_, k)
				return wrap(real)[k]
			end, __newindex = function(_, k, v)
				if k == "ProcessReceipt" then
					return
				end
				wrap(real)[k] = v
			end })
		elseif name == "SocialService" then
			s = {
				CanSendGameInviteAsync = function()
					return false
				end,
				PromptGameInvite = function() end,
			}
		elseif name == "HttpService" then
			-- (the owner's guilds name themselves with a GUID; lune's HttpService has no GenerateGUID)
			local real = wrap(dm:GetService("HttpService"))
			local guids = 0
			s = setmetatable({
				GenerateGUID = function(_, braces)
					guids += 1
					local g = string.format("%08x-0000-4000-8000-%012x", guids, guids * 7919)
					return if braces == false then g else "{" .. g .. "}"
				end,
			}, { __index = function(_, k)
				local v = real[k]
				if type(v) == "function" then
					return function(_self, ...)
						return v(real, ...)
					end
				end
				return v
			end })
		elseif name == "CollectionService" and Harness.net.real then
			s = tagService(dm)
		else
			s = wrap(dm:GetService(name))
		end
		services[name] = s
		return s
	end

	local RandomStub = {}
	RandomStub.__index = RandomStub
	function RandomStub.new(seed)
		return setmetatable({ seed = seed }, RandomStub)
	end
	function RandomStub:NextNumber(a, b)
		a = a or 0
		b = b or 1
		return a + math.random() * (b - a)
	end
	function RandomStub:NextInteger(a, b)
		return math.random(a, b)
	end

	-- a fixed date, so today's City event and the daily streak are the same every run
	local BASE_TIME = opts.baseTime or 1795000000
	local fakeOs = setmetatable({
		clock = function()
			spent += Harness.net.work or 0
			return now + spent
		end,
		time = function(t)
			if t ~= nil then
				return os.time(t)
			end
			return BASE_TIME + math.floor(now)
		end,
	}, { __index = os })

	Loader.globals = {
		-- (game.Players and friends, as the owner's code reaches them, are the same services)
		game = setmetatable({ GetService = function(_, name)
			return service(name)
		end, CreatorType = roblox.Enum.CreatorType.User, CreatorId = 0, PlaceId = 0, JobId = "gui-snapshot" }, { __index = function(_, k)
			if k == "Players" or k == "Workspace" or k == "Lighting" or k == "ReplicatedStorage" or k == "SoundService" then
				return service(k)
			end
			return nil
		end }),
		workspace = nil,
		Instance = {
			new = function(className, parent)
				local p = wrap(roblox.Instance.new(className))
				if Harness.net.real and realOf[p]:IsA("GuiBase2d") then
					born[realOf[p]] = frameNo
					table.insert(newborn, p)
				end
				if parent then
					p.Parent = parent
				end
				return p
			end,
		},
		UDim = roblox.UDim,
		UDim2 = roblox.UDim2,
		Vector2 = roblox.Vector2,
		Vector3 = roblox.Vector3,
		-- (Lune's CFrame.lookAt can face the wrong way: this one is Roblox's, built from its axes)
		CFrame = setmetatable({
			lookAt = function(at, target, up)
				up = up or roblox.Vector3.new(0, 1, 0)
				local d = target - at
				if d.Magnitude < 1e-6 then
					return roblox.CFrame.new(at)
				end
				local look = d.Unit
				local right = look:Cross(up)
				if right.Magnitude < 1e-6 then
					right = look:Cross(roblox.Vector3.new(0, 0, 1))
				end
				right = right.Unit
				return roblox.CFrame.fromMatrix(at, right, right:Cross(look), -look)
			end,
		}, { __index = roblox.CFrame }),
		Color3 = roblox.Color3,
		-- (this Lune gives ColorSequence.new(a, b) the first colour at both ends: a picture of a
		-- gradient came out flat, so the two ends are spelled out)
		ColorSequence = setmetatable({
			new = function(a, b)
				if b == nil then
					return roblox.ColorSequence.new(a)
				end
				return roblox.ColorSequence.new({ roblox.ColorSequenceKeypoint.new(0, a), roblox.ColorSequenceKeypoint.new(1, b) })
			end,
		}, { __index = roblox.ColorSequence }),
		ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		NumberSequence = setmetatable({
			new = function(a, b)
				if b == nil or type(a) ~= "number" then
					return roblox.NumberSequence.new(a)
				end
				return roblox.NumberSequence.new({ roblox.NumberSequenceKeypoint.new(0, a), roblox.NumberSequenceKeypoint.new(1, b) })
			end,
		}, { __index = roblox.NumberSequence }),
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, PhysicalProperties = roblox.PhysicalProperties,
		NumberRange = roblox.NumberRange,
		Rect = roblox.Rect,
		-- (physics queries: the city's server code builds these; nothing here is solid)
		RaycastParams = { new = function()
			return {}
		end },
		OverlapParams = { new = function()
			return {}
		end },
		Enum = roblox.Enum,
		Font = roblox.Font,
		Random = RandomStub,
		TweenInfo = {
			new = function(...)
				return { __tweenInfo = true, args = { ... } }
			end,
		},
		task = task,
		wait = task.wait,
		delay = task.delay,
		spawn = task.defer,
		tick = function()
			return BASE_TIME + now
		end,
		time = function()
			return now
		end,
		os = fakeOs,
		-- the game's own warnings (a screen that failed to build says so here) go into errors;
		-- its prints are kept quiet unless opts.verbose
		warn = function(...)
			local parts = {}
			for i = 1, select("#", ...) do
				table.insert(parts, tostring((select(i, ...))))
			end
			table.insert(errors, "warning: " .. table.concat(parts, " "))
		end,
		print = if opts.verbose then print else function() end,
		typeof = function(v)
			if type(v) == "table" and realOf[v] then
				return "Instance"
			end
			return luneTypeof(v)
		end,
	}
	-- Roblox's profiler marks (the vendored CameraShaker calls them every frame) do nothing here
	Loader.globals.debug = setmetatable({ profilebegin = function() end, profileend = function() end }, { __index = debug })
	Loader.globals.workspace = service("Workspace")

	-- ProfileStore stand-in: an in-memory profile per key
	local savedProfiles = {}
	Loader.overrides["src/server/ProfileStore.luau"] = {
		New = function(storeName, template)
			assert(type(storeName) == "string", "store name")
			return {
				StartSessionAsync = function(_, key, params)
					local function copy(t)
						if type(t) ~= "table" then
							return t
						end
						local o = {}
						for k, v in t do
							o[k] = copy(v)
						end
						return o
					end
					local profile = {
						Data = savedProfiles[key] or copy(template),
						OnSessionEnd = Signal.new(),
					}
					savedProfiles[key] = profile.Data
					function profile:AddUserId() end
					function profile:Reconcile()
						for k, v in template do
							if self.Data[k] == nil then
								self.Data[k] = copy(v)
							end
						end
					end
					function profile:EndSession() end
					function profile:Save() end
					function profile:IsActive()
						return true
					end
					return profile
				end,
			}
		end,
	}
	-- the 3D backdrop isn't GUI: any call into it does nothing
	local noop = setmetatable({}, { __index = function()
		return function() end
	end })
	Loader.overrides["src/client/Backdrop.luau"] = noop
	Loader.overrides["src/client/BackdropCity.luau"] = noop
	-- (BitLeveling's skyline) its calls are written down instead, so a picture can show the real
	-- 3D skyline behind the GUI: tools/ui/rig puts them in each dump (backdropCalls) and
	-- tools/backdrop/scene --calls replays them
	local backdropCalls = {}
	local function plainCopy(v: any, depth: number): any
		if type(v) ~= "table" or depth > 6 then
			return if type(v) == "function" or type(v) == "userdata" then nil else v
		end
		local out = {}
		for k, x in v do
			if type(k) == "string" or type(k) == "number" then
				out[k] = plainCopy(x, depth + 1)
			end
		end
		return out
	end
	Loader.overrides["src/client/BackdropSkyline/init.luau"] = setmetatable({}, { __index = function(_, method)
		return function(...)
			local call = { method }
			for i = 1, select("#", ...) do
				call[i + 1] = plainCopy((select(i, ...)), 0)
			end
			table.insert(backdropCalls, call)
		end
	end })

	-- every source is read up front (Lune's fs calls can't run inside the scheduler's coroutines)
	sharedRoot = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
	local clientRoot = Loader.preload(Loader.node("src/client", "Client", nil))
	local serverRoot = Loader.preload(Loader.node("src/server", "Server", nil))

	local Config = Loader.require(sharedRoot.Config)
	-- no random world events: the same pictures every run
	-- (v0.18) the screenshots still make their grown-up lives on Fixer's Road (hidden from players)
	Config.devModes = true
	if type(Config.worldEvents) == "table" then
		Config.worldEvents.enabled = false
	end
	-- the walkable 3D city (server/HunterLive) needs physics this harness doesn't have; its own
	-- checks (tests/abilities_check, live_build_check, city_check) stand it up with stubs instead
	if type(Config.hunterLive) == "table" and not opts.live then
		Config.hunterLive.enabled = false
	end
	for k, v in opts.config or {} do
		Config[k] = v
	end
	local pack = Loader.pack(sharedRoot)

	-- ViewportFrames from AvatarView remember the look they show
	local okAv, AvatarView = pcall(Loader.require, clientRoot.UI.AvatarView)
	if okAv and type(AvatarView) == "table" and AvatarView.new and AvatarView.set then
		local origNew, origSet = AvatarView.new, AvatarView.set
		AvatarView.new = function(ctx, o)
			local view = origNew(ctx, o)
			local vp = view and view.viewport and realOf[view.viewport]
			if vp then
				avatarOf[vp] = { framing = view.framing, spin = (o and o.spin) == true, chart = (o and o.chart) == true }
			end
			return view
		end
		AvatarView.set = function(self, appearance)
			origSet(self, appearance)
			local vp = self.viewport and realOf[self.viewport]
			local rec = vp and avatarOf[vp]
			if rec and appearance then
				local ok, copy = pcall(marshal, appearance, "appearance")
				rec.appearance = if ok then copy else nil
				rec.framing = self.framing
			end
		end
	end

	local h = {
		device = dev,
		Loader = Loader,
		backdropCalls = backdropCalls,
		roblox = roblox,
		pack = pack,
		Config = Config,
		sharedRoot = sharedRoot,
		clientRoot = clientRoot,
		serverRoot = serverRoot,
		realPlayerGui = playerGui,
		gui = wrap(playerGui),
		wrap = wrap,
		realOf = realOf,
		signalsOf = signalsOf,
		avatarOf = avatarOf,
		vpCamera = vpCamera,
		errors = errors,
		pushes = pushes,
		kicked = kicked,
		saved = savedProfiles, -- (every save by its key, as the store holds it)
		callbacks = callbacks,
		service = service,
		userIds = userIds,
		dm = dm,
	}
	function h.now()
		return now
	end
	function h.remoteCalls()
		return remoteCalls
	end
	function h.require(node)
		return Loader.require(node)
	end
	-- a second player on the server (crews, links, duels)
	function h.befriend(one: number, other: number, yes: boolean?)
		befriended[two(one, other)] = yes ~= false
	end
	function h.addPlayer(name: string, userId: number)
		local real = roblox.Instance.new("Player")
		real.Name = name
		userIds[real] = userId
		real.Parent = realPlayers
		local p = wrap(real)
		local players = service("Players")
		local sig = signalsOf[players] and signalsOf[players].PlayerAdded
		if sig then
			sig:Fire(p)
		end
		local remotes = sharedRoot:FindFirstChild("Remotes")
		local requestFn = remotes and remotes:FindFirstChild("Request")
		return function(action: string, payload: any?)
			assert(requestFn and callbacks[requestFn], "the server isn't listening yet")
			return marshal(callbacks[requestFn](p, action, marshal(payload, "player args")), "player response")
		end, p
	end
	-- SOMEBODY LEAVES THE GAME, or their connection does: everybody who listens hears it while they are still
	-- there, and then they aren't. What the store holds is a copy, so whoever comes back (addPlayer with the
	-- same id) gets new tables, as from the real one. turned: the listeners hear it the other way round
	-- (Roblox promises no order)
	function h.removePlayer(p: any, turned: boolean?)
		local players = service("Players")
		local sig = signalsOf[players] and signalsOf[players].PlayerRemoving
		if sig then
			local order = sig.conns
			if turned then
				local back = {}
				for i = #order, 1, -1 do
					table.insert(back, order[i])
				end
				sig.conns = back
			end
			sig:Fire(p)
			if turned then
				for i = #order, 1, -1 do
					if not order[i].Connected then
						table.remove(order, i)
					end
				end
				sig.conns = order
			end
		end
		local function copy(v: any): any
			if type(v) ~= "table" then
				return v
			end
			local out = {}
			for k, x in v do
				out[k] = copy(x)
			end
			return out
		end
		local key = "Player_" .. tostring(p.UserId)
		savedProfiles[key] = copy(savedProfiles[key])
		if p.Character then
			pcall(Methods.Destroy, p.Character)
			p.Character = nil
		end
		realOf[p].Parent = nil
	end
	h.net = Harness.net
	-- THE WINDOW CHANGES ITS SIZE: a phone is turned, a laptop's window is dragged. The camera says so
	-- and everything on the screen that is listened to has another size
	function h.resize(width: number, height: number)
		device.width, device.height = width, height
		fireChanged(wrap(workspaceCamera), "ViewportSize")
		if not lateLayout then
			local list = {}
			for p in propSignals do
				table.insert(list, p)
			end
			for _, p in list do
				local real = realOf[p]
				local ok, is = pcall(function()
					return real:IsA("GuiBase2d") and real.Parent ~= nil
				end)
				if ok and is then
					for _, key in { "AbsoluteSize", "AbsolutePosition", "AbsoluteWindowSize" } do
						if propSignals[p] and propSignals[p][key] then
							propSignals[p][key]:Fire()
						end
					end
				end
			end
		end
	end
	-- YOU FALL AND COME BACK: the old body goes, every ScreenGui that says so goes with it, and another
	-- body stands there, one limb at a time (`apart` seconds between them)
	function h.respawn(apart: number?)
		local p = localPlayer
		local old = p.Character
		-- (the server makes every body the same way and writes on it what it knows of you: without that the city's
		-- windows were told "Enter the city first." for good)
		local known = {}
		if old then
			pcall(function()
				known = old:GetAttributes()
			end)
			known.__harnessKey = nil -- (the rig's own mark: two things with one mark are one thing to it)
			local leaving = signalsOf[p] and signalsOf[p].CharacterRemoving
			if leaving then
				leaving:Fire(old)
			end
			pcall(Methods.Destroy, old)
		end
		for _, g in playerGui:GetChildren() do
			if g:IsA("ScreenGui") and g.ResetOnSpawn then
				pcall(Methods.Destroy, wrap(g))
			end
		end
		task.wait(0.1)
		local new = Loader.globals.Instance.new
		local ch = new("Model")
		ch.Name = p.Name
		local hum = new("Humanoid")
		hum.Parent = ch
		local function part(name: string)
			local b = new("Part")
			b.Name = name
			b.Parent = ch
			return b
		end
		ch.PrimaryPart = part("HumanoidRootPart")
		for k, v in known do
			ch:SetAttribute(k, v)
		end
		ch.Parent = wrap(realWorkspace)
		p.Character = ch
		local came = signalsOf[p] and signalsOf[p].CharacterAdded
		if came then
			came:Fire(ch)
		end
		for _, name in { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
			if apart and apart > 0 then
				task.wait(apart)
			end
			part(name)
		end
		return ch
	end
	return h
end

--[[
	Runs `driver(h)` as the main coroutine and turns the clock until it finishes. The driver
	lets time pass with task.wait (h.wait in gui_snapshot). `onFrame()` runs on the main
	thread after every frame (file writes go there: Lune's fs can't run in these coroutines).
	maxSeconds stops a driver that never ends.
]]
function Harness.run(driver, h, onFrame, maxSeconds: number?)
	local co = coroutine.create(driver)
	resume(co, h)
	local limit = now + (maxSeconds or 1800)
	while coroutine.status(co) ~= "dead" do
		if now > limit then
			table.insert(errors, "the driver ran past " .. tostring(maxSeconds or 1800) .. " virtual seconds; stopped")
			break
		end
		step()
		if onFrame then
			onFrame()
		end
	end
	if onFrame then
		onFrame()
	end
end

Harness.step = step
Harness.task = task
Harness.FRAME = FRAME
Harness.process = process

return Harness
