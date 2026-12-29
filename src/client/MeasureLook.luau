--!nocheck
--[[
	HOW THE MEASURE LOOKS (BitLeveling, client): thin white lines with a ruler's ticks, brass, and numbers that
	stand on things for a second. Everything here is a Beam, a word or a turned piece of brass (cylinders and
	balls): no picture of our own, no mesh, never a plain block, so it is the same where Roblox refuses those.

		MeasureLook.start()             once
		MeasureLook.step(dt)            every frame
		MeasureLook.mark(d)             one of its marks on the floor (the server's telegraph with own = "weigher")
		MeasureLook.number(at, text, o) a number standing somewhere: o { life, size, color, tick }
		MeasureLook.ruler(a, b, o)      a line with ticks: o { life, every, tall, color, draw, big, side }

	The Weigher (server/HunterLive/Measure/Weigher) says the rest on his own model, tagged "Weigher": the line's
	place (WeigherAt), how the beam hangs (Tilt), what he is doing (WeigherDoes, WeigherFor, WeigherN), who is in a
	pan (WeigherHolds, WeigherHand), the count (WeigherCount). The white line on the floor is gold while he hangs
	level: that is the moment to be greedy.
	The rank cards of the exam centre turn to face you (parts named RankCard, tagged).
]]
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local Tags = game:GetService("CollectionService")

local MeasureLook = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rgb = Color3.fromRGB
local clamp, floor, max, min, sin, cos, pi = math.clamp, math.floor, math.max, math.min, math.sin, math.cos, math.pi
local WHITE, CHALK, GOLD, BRASS, OLD, HOT = Color3.new(1, 1, 1), rgb(255, 250, 238), rgb(255, 206, 110), rgb(206, 160, 82), rgb(126, 92, 50), rgb(255, 150, 110)
MeasureLook.CAP = { lines = 150, words = 16 }

local home: Folder? = nil
local host: BasePart? = nil
local low = false
local live: { any } = {} -- { t, life, f(k, t), stop() }
local into = live -- (where new ones go: a scene has a list of its own)
local free = { line = {} :: { any }, word = {} :: { any } }
local out = { line = 0, word = 0 }
MeasureLook.out = out

local function place(): BasePart
	if not (host and host.Parent) then
		home = Instance.new("Folder")
		home.Name = "MeasureLook"
		home.Parent = Workspace
		host = Instance.new("Part")
		host.Name = "Lines"
		host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch = true, false, false, false
		host.Transparency, host.Size, host.CFrame = 1, V(1, 1, 1), F(0, 0, 0)
		host.Parent = home
		free.line, free.word = {}, {}
		out.line, out.word = 0, 0
	end
	return host :: BasePart
end

-- ── a line ──
local function take(): any?
	local h = place()
	local l = table.remove(free.line)
	if not l then
		if out.line >= (if low then MeasureLook.CAP.lines * 0.4 else MeasureLook.CAP.lines) then
			return nil
		end
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = h, h
		beam.Name = "Rule"
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera, beam.Segments = true, 1
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 0.6, 1.3
		beam.Parent = h
		l = { a = a, b = b, beam = beam }
	end
	out.line += 1
	l.beam.Enabled = true
	return l
end
local function give(l: any)
	if l and not l.home then
		l.beam.Enabled = false
		out.line -= 1
		if l.beam.Parent then
			table.insert(free.line, l)
		end
	end
end
local function lay(l: any, a: Vector3, b: Vector3, w: number, color: Color3, alpha: number)
	l.a.WorldPosition, l.b.WorldPosition = a, b
	l.beam.Width0, l.beam.Width1 = w, w
	l.beam.Color = ColorSequence.new(color)
	l.beam.Transparency = NumberSequence.new(clamp(1 - alpha, 0, 1))
end

local function run(life: number, f: (number, number) -> (), stop: (() -> ())?): any
	local it = { t = 0, life = life, f = f, stop = stop }
	table.insert(into, it)
	f(0, 0)
	return it
end
MeasureLook.run = run

-- a ruled line from a to b, drawn out over `draw` seconds, its ticks standing off it to `side`
function MeasureLook.ruler(a: Vector3, b: Vector3, o: any?): any
	o = o or {}
	local span = b - a
	local long = span.Magnitude
	if long < 0.2 then
		return nil
	end
	local d = span.Unit
	local side = o.side or d:Cross(UP)
	side = if side.Magnitude > 0.05 then side.Unit else V(1, 0, 0)
	local every = max(o.every or 4, long / (if low then 8 else 26))
	local n = floor(long / every)
	local color, tall, w = o.color or CHALK, o.tall or 1.6, o.w or 0.22
	local main = take()
	local ticks = {}
	for i = 0, n do
		local l = take()
		if not l then
			break
		end
		table.insert(ticks, { l = l, at = i * every, big = i % 5 == 0 })
	end
	local draw, life = o.draw or 0.25, o.life or 1
	local it: any
	it = run(life, function(_, t)
		local k = clamp(t / draw, 0, 1)
		k = 1 - (1 - k) ^ 3
		local gone = clamp((life - t) / (o.fade or 0.3), 0, 1)
		local alpha = (o.alpha or 0.9) * gone
		local c = it and it.color or color
		if main then
			lay(main, a, a + d * max(0.05, long * k), w, c, alpha)
		end
		for _, q in ticks do
			local on = clamp((k * long - q.at) / max(1, every), 0, 1)
			local p = a + d * q.at
			lay(q.l, p, p + side * (tall * (if q.big then 1.9 else 1) * on + 0.02), w * (if q.big then 1 else 0.7), c, alpha * on)
		end
	end, function()
		give(main)
		for _, q in ticks do
			give(q.l)
		end
	end)
	return it
end
-- a round of them: a circle with its ticks inward
function MeasureLook.round(at: Vector3, R: number, o: any?): any
	o = o or {}
	local n = if low then 14 else clamp(floor(R * 1.6), 18, 34)
	local list = {}
	for i = 1, n do
		local l = take()
		if not l then
			break
		end
		table.insert(list, { l = l, a0 = (i - 1) / n * 2 * pi, a1 = i / n * 2 * pi })
	end
	local tick = {}
	for i = 1, n, 2 do
		local l = take()
		if not l then
			break
		end
		table.insert(tick, { l = l, a = (i - 1) / n * 2 * pi, big = i % 5 == 1 })
	end
	local life, draw, color, tall = o.life or 1, o.draw or 0.3, o.color or CHALK, o.tall or min(2, R * 0.16)
	local it: any
	it = run(life, function(_, t)
		local k = clamp(t / draw, 0, 1)
		local alpha = (o.alpha or 0.85) * clamp((life - t) / (o.fade or 0.25), 0, 1)
		local c = it and it.color or color
		local r = if o.grow then R * (0.3 + 0.7 * clamp(t / life, 0, 1)) else R
		for i, q in list do
			local on = if (i - 1) / n <= k then 1 else 0
			lay(q.l, at + V(cos(q.a0), 0, sin(q.a0)) * r, at + V(cos(q.a1), 0, sin(q.a1)) * r, o.w or 0.2, c, alpha * on)
		end
		for _, q in tick do
			local on = if q.a / (2 * pi) <= k then 1 else 0
			local u = V(cos(q.a), 0, sin(q.a))
			lay(q.l, at + u * r, at + u * (r - tall * (if q.big then 1.8 else 1)), 0.16, c, alpha * on)
		end
	end, function()
		for _, q in list do
			give(q.l)
		end
		for _, q in tick do
			give(q.l)
		end
	end)
	return it
end

-- ── a number, standing ──
function MeasureLook.number(at: Vector3, text: string, o: any?): any
	o = o or {}
	place()
	local w = table.remove(free.word)
	if not w then
		if out.word >= MeasureLook.CAP.words then
			return nil
		end
		local anchor = Instance.new("Part")
		anchor.Name = "Number"
		anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
		anchor.Transparency, anchor.Size = 1, V(0.2, 0.2, 0.2)
		local gui = Instance.new("BillboardGui")
		gui.Name = "Stands"
		gui.LightInfluence, gui.MaxDistance = 0, 260
		gui.SizeOffset = Vector2.new(0, 0.5) -- (its foot is where it is put)
		gui.Adornee = anchor
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextStrokeColor3 = rgb(40, 34, 30)
		label.Parent = gui
		gui.Parent = anchor
		w = { anchor = anchor, gui = gui, label = label }
	end
	w.anchor.Parent = home
	out.word += 1
	w.anchor.CFrame = F(at)
	local s = o.size or 3
	w.gui.Size = UDim2.fromScale(s * max(1, #text * 0.62), s)
	w.gui.AlwaysOnTop = o.top == true
	w.gui.Enabled = true
	w.label.Text = text
	w.label.TextColor3 = o.color or CHALK
	local life = o.life or 1
	return run(life, function(_, t)
		local a = clamp(t / 0.08, 0, 1) * clamp((life - t) / 0.22, 0, 1)
		w.label.TextTransparency = 1 - a
		w.label.TextStrokeTransparency = 1 - a * 0.7
		if o.say then
			w.label.Text = o.say(t)
		end
		if o.of then
			local p = o.of(t)
			if p then
				w.anchor.CFrame = F(p)
			end
		end
	end, function()
		w.gui.Enabled = false
		out.word -= 1
		if w.anchor.Parent then
			table.insert(free.word, w)
		end
	end)
end

-- ── a brass weight: turned, with a neck and a knob ──
local function turned(parent: Instance, h: number, r: number, color: Color3, ball: boolean?): any
	local p = Instance.new("Part") :: any
	p.Name = "Turned"
	p.Shape = if ball then Enum.PartType.Ball else Enum.PartType.Cylinder
	p.Size = if ball then V(r * 2, r * 2, r * 2) else V(h, r * 2, r * 2)
	p.Color, p.Material = color, Enum.Material.Metal
	p.Reflectance = 0.06
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = true
	p.Parent = parent
	return p
end
local STAND = A(0, 0, pi / 2)
local WEIGHT = { { 0.12, 0.24, 1.0 }, { 0.62, 0.76, 0.9 }, { 1.12, 0.24, 0.97 }, { 1.34, 0.2, 0.5 }, { 1.52, 0.2, 0.26 } } -- (y, height, radius: of its own radius)
function MeasureLook.weight(R: number, parent: Instance?): any
	place()
	local home = parent or home
	local w: any = { parts = {} }
	for i, q in WEIGHT do
		table.insert(w.parts, { p = turned(home :: any, q[2] * R, q[3] * R, if i % 2 == 0 then BRASS else BRASS:Lerp(OLD, 0.45)), off = F(0, q[1] * R, 0) * STAND })
	end
	table.insert(w.parts, { p = turned(home :: any, 0, 0.3 * R, BRASS, true), off = F(0, 1.86 * R, 0) })
	function w.put(cf: CFrame, a: number?)
		for _, q in w.parts do
			q.p.CFrame = cf * q.off
			if a then
				q.p.Transparency = a
			end
		end
	end
	function w.gone()
		for _, q in w.parts do
			q.p:Destroy()
		end
		w.parts = {}
	end
	return w
end
-- a pan: a wide shallow dish on its lines, hung from a point
function MeasureLook.pan(R: number, parent: Instance?): any
	place()
	local home = parent or home
	local w: any = { parts = {}, lines = {} }
	for _, q in { { 0.0, 0.16, 0.5 }, { 0.14, 0.14, 0.8 }, { 0.27, 0.14, 1.0 } } do
		table.insert(w.parts, { p = turned(home :: any, q[2] * R, q[3] * R, if q[3] == 1 then BRASS else BRASS:Lerp(OLD, 0.4)), off = F(0, q[1] * R - 0.3 * R, 0) * STAND })
	end
	for _ = 1, 3 do
		table.insert(w.lines, take())
	end
	function w.put(at: Vector3, from: Vector3, a: number?)
		for _, q in w.parts do
			q.p.CFrame = F(at) * q.off
			q.p.Transparency = a or 0
		end
		for i, l in w.lines do
			local t = i / 3 * 2 * pi
			lay(l, at + V(cos(t), 0, sin(t)) * (R * 0.96), from, 0.22, GOLD:Lerp(OLD, 0.4), 1 - (a or 0))
		end
	end
	function w.gone()
		for _, q in w.parts do
			q.p:Destroy()
		end
		for _, l in w.lines do
			give(l)
		end
		w.parts, w.lines = {}, {}
	end
	return w
end

local function call(module: string, name: string, ...)
	local m = script.Parent:FindFirstChild(module)
	if m then
		local ok, api = pcall(require, m)
		if ok and type(api) == "table" and type(api[name]) == "function" then
			pcall(api[name], ...)
		end
	end
end
-- where it lands: chalk, not fire
local function land(at: Vector3, R: number, loud: number)
	MeasureLook.round(at + UP * 0.2, R, { life = 0.45, draw = 0.02, grow = true, w = 0.3, alpha = 0.9 })
	call("CombatFx", "emitAt", "dust", F(at + UP * 0.6), if low then 4 else 10, rgb(214, 206, 190), R * 0.25)
	call("CombatFx", "shake", clamp(loud, 0.1, 0.9))
end

-- ── the Weigher's marks ──
-- what each blow of his looks like, on the mark the server drew
local MARK: { [string]: (any, any) -> () } = {}
local sites: { [any]: any } = {}
MeasureLook.sites = sites
local function site(): any
	for _, s in sites do
		return s
	end
	return nil
end
function MARK.circle(d: any, at: Vector3)
	local s = site()
	local R, T = d.radius or 8, d.time or 1
	MeasureLook.round(at + UP * 0.3, R, { life = T + 0.05, draw = min(0.35, T * 0.4) })
	if s and s.does == "pan" then
		-- (the dish comes down on its own lines)
		local pan = MeasureLook.pan(R * 0.86)
		run(T + 0.35, function(_, t)
			local k = clamp(t / T, 0, 1)
			local up = 34 * (1 - k ^ 2.2)
			pan.put(at + UP * (up + 0.6), at + UP * (up + 26), clamp((t - T) / 0.3, 0, 1))
		end, pan.gone)
		return
	end
	if s and s.does == "tare" then
		MeasureLook.number(at + UP * 0.4 + (s.face or V(0, 0, 1)) * R, tostring(floor(R)), { life = T, size = 3 })
		return
	end
	-- a weight, out of the air, with its number on it
	MeasureLook.number(at + UP * 0.4, tostring(5 * floor(R * 2.4 + (d.id or 0) % 7)), { life = T, size = 2.6 })
	local r = R * 0.42
	local w = MeasureLook.weight(r)
	run(T + 0.5, function(_, t)
		local k = clamp((t - (T - 0.42)) / 0.42, 0, 1)
		w.put(F(at + UP * (52 * (1 - k * k))) * A(0, (d.id or 0) * 1.3, 0.1 * (1 - k)), if t < T - 0.42 then 1 else clamp((t - T - 0.2) / 0.3, 0, 1))
		if k >= 1 and not w.down then
			w.down = true
			land(at, R, 0.3)
		end
	end, w.gone)
end
function MARK.ring(d: any, at: Vector3)
	local T = d.time or 1
	MeasureLook.round(at + UP * 0.3, d.radius or 20, { life = T + 0.05, draw = min(0.4, T * 0.4) })
	local s = site()
	MeasureLook.number(at + UP * 0.4 + (s and s.face or V(0, 0, 1)) * (d.radius or 20) * 0.98, tostring(floor(d.radius or 20)), { life = T, size = 3.4 })
	task.delay(T, function()
		land(at, d.radius or 20, 0.4)
	end)
end
function MARK.line(d: any, at: Vector3)
	local T, W = d.time or 1, d.width or 10
	local dir = V(d.dir[1], 0, d.dir[3]).Unit
	local side = dir:Cross(UP)
	local L = d.length or 40
	local y = UP * 0.3
	local s = site()
	if W >= 30 then
		-- HALF THE FLOOR: the one weight that is as wide as the difference
		for k = -1, 1, 2 do
			MeasureLook.ruler(at + side * (k * W / 2) + y, at + side * (k * W / 2) + dir * L + y, { life = T + 0.1, draw = 0.3, side = side * -k, every = 5, tall = 3, w = 0.34 })
		end
		local off = s and s.model:GetAttribute("WeigherOff")
		local count = s and s.model:GetAttribute("PansOff") and s.model:GetAttribute("WeigherCount")
		local mid = at + dir * (if s then clamp((s.at - at):Dot(dir) + 24, 12, L - 12) else L / 2)
		MeasureLook.number(mid + UP * 1.5, if count then tostring(count) else "+" .. tostring(max(1, floor(off or 50))), { life = T, size = if count then 15 else 11, color = if count then WHITE else GOLD })
		local r = clamp(W * 0.36, 9, 22)
		local w = MeasureLook.weight(r)
		run(T + 0.6, function(_, t)
			-- (it hangs over that half first, small to look at, and then it comes)
			local k = clamp((t - (T - 0.3)) / 0.3, 0, 1)
			w.put(F(mid + UP * (58 - 6 * clamp(t / T, 0, 1) - 52 * k * k)) * A(0, 0.4, 0), if t < 0.1 then 1 - t * 10 else clamp((t - T - 0.25) / 0.35, 0, 1))
			if k >= 1 and not w.down then
				w.down = true
				land(mid, W * 0.6, 0.8)
				call("CombatFx", "impactFrame", "white")
			end
		end, w.gone)
		return
	end
	if s and s.does == "cast" then
		-- a pan, thrown out along its line
		MeasureLook.ruler(at + y, at + dir * L + y, { life = T + 0.1, draw = T * 0.6, side = side, every = 4, tall = W * 0.35 })
		local pan = MeasureLook.pan(W * 0.46)
		local from = at + UP * 14
		run(T + 0.4, function(_, t)
			local k = clamp((t - T * 0.62) / (T * 0.38), 0, 1)
			local p = from:Lerp(at + dir * (L - 6) + UP * 1.6, k * k)
			pan.put(p + UP * (sin(k * pi) * 5), from, if t < T * 0.62 then 1 else clamp((t - T) / 0.35, 0, 1))
		end, pan.gone)
		return
	end
	-- ruled: the line down the middle is drawn from him out, a number at each end
	MeasureLook.ruler(at + y, at + dir * L + y, { life = T + 0.05, draw = T * 0.55, side = side, every = 6, tall = W * 0.22 })
	task.delay(T, function()
		MeasureLook.ruler(at + UP * 1.2, at + dir * L + UP * 1.2, { life = 0.28, draw = 0.02, every = 30, w = 0.9, tall = 0.2, alpha = 0.8 })
	end)
end
function MARK.cone(d: any, at: Vector3)
	local T, R = d.time or 1, d.radius or 30
	local dir = V(d.dir[1], 0, d.dir[3]).Unit
	local half = math.rad((d.angle or 60) / 2)
	local y = UP * 0.35
	for k = -1, 1, 2 do
		local e = CFrame.fromAxisAngle(UP, half * k):VectorToWorldSpace(dir)
		MeasureLook.ruler(at + y + e * 3, at + y + e * R, { life = T + 0.05, draw = 0.3, every = 6, tall = 1.8, side = e:Cross(UP) * k })
	end
	MeasureLook.number(at + dir * min(R * 0.5, 30) + UP * 0.4, tostring(floor(d.angle or 60)) .. "°", { life = T, size = 3 })
	-- (the hand of the scale itself, coming round)
	task.delay(max(0, T - 0.16), function()
		local l = take()
		if l then
			run(0.3, function(_, t)
				local k = clamp(t / 0.2, 0, 1)
				local e = CFrame.fromAxisAngle(UP, half * (1 - 2 * k)):VectorToWorldSpace(dir)
				lay(l, at + UP * 3, at + e * R + UP * 1.2, 0.95, CHALK, clamp((0.3 - t) / 0.12, 0, 1))
			end, function()
				give(l)
			end)
		end
	end)
end
function MeasureLook.mark(d: any)
	if MeasureLook.kings and MeasureLook.kings.mine(d) then -- (act 3's: client/KingsLook)
		return MeasureLook.kings.mark(d)
	end
	if type(d) == "table" and d.own == "auditor" then
		if MeasureLook.ledger then
			MeasureLook.ledger.mark(d)
		end
		return
	end
	if type(d) ~= "table" or type(d.at) ~= "table" then
		return
	end
	local f = MARK[d.shape]
	local at = V(tonumber(d.at[1]) or 0, tonumber(d.at[2]) or 0, tonumber(d.at[3]) or 0)
	if f and (d.shape == "circle" or d.shape == "ring" or type(d.dir) == "table") then
		-- (what he is doing is said on his model, a moment before the mark or a moment after it)
		task.defer(function()
			local s = site()
			if s then
				s.does = s.model:GetAttribute("WeigherDoes")
			end
			local ok, why = pcall(f, d, at)
			if not ok then
				warn("[MeasureLook] " .. tostring(d.shape) .. ": " .. tostring(why))
			end
		end)
	end
end

-- ── the Weigher, while he stands ──
-- his pans, off him (the last tenth): what hangs on those two joints isn't drawn any more
function MeasureLook.bare(model: any, on: boolean)
	local hung: { [any]: boolean } = {}
	for _, j in model:GetDescendants() do
		if j:IsA("Motor6D") and (j.Name == "PanLJoint" or j.Name == "PanRJoint") and j.Part1 then
			hung[j.Part1] = true
		end
	end
	for _ = 1, 2 do
		for _, w in model:GetDescendants() do
			if (w:IsA("Weld") or w:IsA("WeldConstraint")) and w.Part0 and w.Part1 and (hung[w.Part0] or hung[w.Part1]) then
				hung[w.Part0], hung[w.Part1] = true, true
			end
		end
	end
	for p in hung do
		p.LocalTransparencyModifier = if on then 1 else 0
	end
end
local function openSite(model: any)
	if sites[model] or not model:IsA("Model") then
		return
	end
	local s: any = { model = model, lines = {}, tilt = 0 }
	sites[model] = s
end
local function closeSite(model: any)
	local s = sites[model]
	if not s then
		return
	end
	sites[model] = nil
	for _, l in s.lines do
		give(l.l)
	end
	if s.dish then
		s.dish.gone()
	end
	for _, p in s.fell or {} do
		p.gone()
	end
end
MeasureLook.open, MeasureLook.shut = openSite, closeSite
-- the white line down his room, its ticks, and how far the beam is off
local function stepSite(s: any, dt: number)
	local m = s.model
	if not m.Parent then
		closeSite(m)
		return
	end
	local at = m:GetAttribute("WeigherAt")
	if typeof(at) ~= "Vector3" then
		return
	end
	local root = m.PrimaryPart
	if not s.at then
		s.at = at
		s.face = m:GetAttribute("WeigherFace") or (if root then V(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit else V(0, 0, 1))
		s.right = V(-s.face.Z, 0, s.face.X)
		local reach = m:GetAttribute("WeigherReach") or 60
		s.reach = reach
		for i = 0, if low then 8 else 24 do
			local l = take()
			if l then
				table.insert(s.lines, { l = l, i = i })
			end
		end
		s.n = max(1, #s.lines - 1)
	end
	local want = m:GetAttribute("Tilt") or 0
	s.tilt += (want - s.tilt) * clamp(dt * 6, 0, 1)
	local level = math.abs(s.tilt) < 0.17
	s.gold = (s.gold or 0) + ((if level then 1 else 0) - (s.gold or 0)) * clamp(dt * 5, 0, 1)
	local color = CHALK:Lerp(GOLD, s.gold * 0.85)
	local dead = m:GetAttribute("Fallen") == true
	s.on = clamp((s.on or 0) + dt * (if dead then -2 else 1.5), 0, 1)
	local y = UP * 0.16
	local a, b = s.at + s.face * 7, s.at + s.face * s.reach
	for _, q in s.lines do
		if q.i == 0 then
			lay(q.l, a + y, a:Lerp(b, s.on) + y, 0.42 + 0.2 * s.gold, color, 0.85 * s.on)
		else
			-- (the ticks lean the way he leans: longer on the side that has more in it)
			local p = a:Lerp(b, q.i / s.n)
			local big = q.i % 5 == 0
			local base = if big then 3.4 else 1.7
			local L, R = base * clamp(1 - s.tilt * 0.9, 0.1, 2), base * clamp(1 + s.tilt * 0.9, 0.1, 2)
			lay(q.l, p - s.right * L + y, p + s.right * R + y, if big then 0.26 else 0.17, color, 0.7 * (if q.i / s.n <= s.on then 1 else 0))
		end
	end
	-- somebody in a pan: the dish under them, its lines up to the beam, and the seconds
	local id = m:GetAttribute("WeigherHolds")
	if id then
		local who = nil
		for _, p in Players:GetPlayers() do
			if p.UserId == id then
				who = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			end
		end
		if who then
			if not s.dish then
				s.dish = MeasureLook.pan(4.6)
				s.heldAt = 0
			end
			s.heldAt += dt
			local p = who.CFrame.Position
			s.dish.put(p - UP * 3.1, p + UP * 15)
			local n = floor(s.heldAt)
			if n ~= s.said then
				s.said = n
				MeasureLook.number(p + UP * 4.4, tostring(max(1, 4 - n)), { life = 0.95, size = 3.4, color = HOT, top = true })
			end
		end
	elseif s.dish then
		s.dish.gone()
		s.dish, s.said = nil, nil
	end
	-- his pans are off: they lie where they fell, and what he had them on hangs empty
	if m:GetAttribute("PansOff") and root then
		s.bareT = (s.bareT or 0) - dt
		if s.bareT <= 0 then
			s.bareT = 0.5 -- (its meshes may come in later: asked for again)
			pcall(MeasureLook.bare, m, true)
		end
		if not s.fell then
			s.fell = {}
			for k = -1, 1, 2 do
				local r = root.Size.Y * 0.16
				local p = MeasureLook.pan(r)
				p.put(s.at + s.right * (k * root.Size.Y * 0.62) + UP * (r * 0.42), s.at + s.right * (k * root.Size.Y * 0.62) + s.face * r + UP * 0.6)
				table.insert(s.fell, p)
			end
		end
	end
	-- the count, over his own head
	local n = m:GetAttribute("WeigherCount")
	if n ~= s.count then
		s.count = n
		if n and root then
			MeasureLook.number(root.CFrame.Position + UP * (root.Size.Y * 0.5 + 16), tostring(n), { life = 1.15, size = 12, color = WHITE })
		end
	end
	-- what he is doing has begun: how many, or how level
	local k = m:GetAttribute("WeigherN")
	if k ~= s.nth then
		s.nth = k
		local does = m:GetAttribute("WeigherDoes")
		s.does = does
		if does == "level" and root then
			MeasureLook.number(root.CFrame.Position + UP * (root.Size.Y * 0.5 + 12), "0", { life = 1.6, size = 10, color = GOLD })
			MeasureLook.ruler(a + UP * 0.4, b + UP * 0.4, { life = 0.7, draw = 0.3, w = 0.9, every = 10, tall = 6, color = GOLD })
		end
	end
end

-- ── the rank cards ──
local cards: { [any]: any } = {}
MeasureLook.cards = cards
local nth = 0
local function addCard(p: any)
	if cards[p] or not p:IsA("BasePart") then
		return
	end
	nth += 1
	local c = { cf = p.CFrame, yaw = 0, bits = {}, n = nth }
	for _, q in p:GetChildren() do
		if q:IsA("BasePart") then
			table.insert(c.bits, { q, p.CFrame:ToObjectSpace(q.CFrame) })
		end
	end
	cards[p] = c
end
MeasureLook.add = addCard
local cardT = 0
MeasureLook.TURN = { near = 58, most = 40, print = 60 } -- (studs; degrees; how many carry their letter at once)
local LETTER = { "E", "D", "C", "B", "A", "S" }
local printed = 0
-- the letter on a card: put on it the first time you come near
local function print_(p: any, c: any)
	if c.letter or low or printed >= MeasureLook.TURN.print then
		return
	end
	c.letter = true
	printed += 1
	pcall(function()
		local g = Instance.new("SurfaceGui")
		g.Name = "Rank"
		g.Face = Enum.NormalId.Front
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 24
		g.LightInfluence = 1
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = CHALK
		l.Text = LETTER[p:GetAttribute("Rank") or 1] or "E"
		l.Parent = g
		g.Adornee = (c.bits[1] and c.bits[1][1]) or p
		g.Parent = p
	end)
end
MeasureLook.printCard = print_
local function stepCards(dt: number)
	cardT += dt
	if cardT < (if low then 0.2 else 0.05) or next(cards) == nil then
		return
	end
	local step = cardT
	cardT = 0
	local me = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = me and me:FindFirstChild("HumanoidRootPart")
	local at = if root then root.CFrame.Position else nil
	for p, c in cards do
		if not p.Parent then
			cards[p] = nil
			continue
		end
		if c.film then
			continue -- (a scene has it)
		end
		local want = 0
		if at then
			local q = c.cf:PointToObjectSpace(at)
			if q.Magnitude < MeasureLook.TURN.near and q.Z < -1 then
				print_(p, c)
				want = clamp(math.atan2(-q.X, -q.Z), -math.rad(MeasureLook.TURN.most), math.rad(MeasureLook.TURN.most))
			end
		end
		if math.abs(want - c.yaw) > 0.01 then
			c.yaw += (want - c.yaw) * clamp(step * 3.2, 0, 1)
			MeasureLook.turnCard(p, c.cf * A(0, c.yaw, 0))
		end
	end
end
-- a card and what is printed on it, turned
function MeasureLook.turnCard(p: any, cf: CFrame)
	local c = cards[p]
	p.CFrame = cf
	for _, q in (c and c.bits) or {} do
		q[1].CFrame = cf * q[2]
	end
end

local function stepList(live: { any }, dt: number)
	for i = #live, 1, -1 do
		local it = live[i]
		it.t += dt
		local done = it.over or it.t >= it.life
		local ok, why = true, nil
		if not done then
			ok, why = pcall(it.f, clamp(it.t / it.life, 0, 1), it.t)
		end
		if done or not ok then
			if not ok then
				warn("[MeasureLook] " .. tostring(why))
			end
			live[i] = live[#live]
			live[#live] = nil
			if it.stop then
				pcall(it.stop)
			end
		end
	end
end
-- a scene's own: say(fn) draws into it, step(dt) on the scene's clock, over() and all of it is gone
function MeasureLook.scene(): any
	local list: { any } = {}
	local s: any = { list = list }
	function s.say(f: () -> ())
		local was = into
		into = list
		local ok, why = pcall(f)
		into = was
		if not ok then
			warn("[MeasureLook] a scene's: " .. tostring(why))
		end
	end
	function s.step(dt: number)
		stepList(list, dt)
	end
	function s.over()
		for _, it in list do
			if it.stop then
				pcall(it.stop)
			end
		end
		table.clear(list)
	end
	return s
end

function MeasureLook.step(dt: number)
	stepList(live, dt)
	for _, s in sites do
		stepSite(s, dt)
	end
	stepCards(dt)
	if MeasureLook.ledger then
		MeasureLook.ledger.step(dt)
	end
	if MeasureLook.kings then
		MeasureLook.kings.step(dt)
	end
end
-- (what client/LedgerLook, act 2's look, is made of)
MeasureLook.take, MeasureLook.give, MeasureLook.lay = take, give, lay
function MeasureLook.home(): any
	place()
	return home
end
function MeasureLook.low(): boolean
	return low
end
do
	local own = script.Parent:FindFirstChild("LedgerLook")
	if own then
		local ok, made = pcall(function()
			return (require(own :: any) :: any).install(MeasureLook)
		end)
		if ok then
			MeasureLook.ledger = made
		else
			warn("[MeasureLook] the ledger's look: " .. tostring(made))
		end
	end
end
do
	local own = script.Parent:FindFirstChild("KingsLook")
	if own then
		local ok, made = pcall(function()
			return (require(own :: any) :: any).install(MeasureLook)
		end)
		MeasureLook.kings = if ok then made else nil
		if not ok then
			warn("[MeasureLook] act 3's look: " .. tostring(made))
		end
	end
end
function MeasureLook.busy(): number
	return #live
end
function MeasureLook.tune(tier: string?)
	low = tier == "low"
end

local started = false
function MeasureLook.start()
	if started then
		return
	end
	started = true
	if MeasureLook.ledger then
		pcall(MeasureLook.ledger.start)
	end
	if MeasureLook.kings then
		pcall(MeasureLook.kings.start)
	end
	pcall(function()
		low = (require(script.Parent:WaitForChild("CombatFx")) :: any).quality().low == true
	end)
	for tag, pair in { Weigher = { openSite, closeSite }, RankCard = { addCard, function(p: any)
		if cards[p] and cards[p].letter then
			printed -= 1
		end
		cards[p] = nil
	end } } do
		Tags:GetInstanceAddedSignal(tag):Connect(function(x: any)
			if x:IsDescendantOf(Workspace) then
				pair[1](x)
			end
		end)
		Tags:GetInstanceRemovedSignal(tag):Connect(pair[2])
		for _, x in Tags:GetTagged(tag) do
			if x:IsDescendantOf(Workspace) then
				pair[1](x)
			end
		end
	end
end

return MeasureLook
