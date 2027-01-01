--[[
	WHAT AN HEIR DOES, DRAWN (BitLeveling, ORIGINAL; server/HunterLive/AuthorityArts says when). Pale white and dark violet,
	thin lines and bows round whoever it is about: nothing solid, nothing bright and flat.

		HeirFx.read(foes, again)   only the heir's own: round each foe a bow on the floor at its weak side (it lights while you
		                           stand there), and over the first or the boss what comes next, how to answer, in how long
		HeirFx.fx(d)               everybody's: d.what = "read" | "lift" | "drop" | "throw" | "land" | "hush" | "back" | "order"
		                           | "fall" | "breath"
		HeirFx.marks               what stands now: { kind, model, till, ... } (the checks read it)
		HeirFx.clear()

	What stands on a foe goes with it and ends with it. Big blows are client/FxPieces', so the part budget is shared.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Hunter = (game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim"):WaitForChild("Hunter")
local Data = require(Hunter:WaitForChild("Authority")) :: any

local V, CF = Vector3.new, CFrame.new
local UP = V(0, 1, 0)
local pi, sin, cos, rad, max, min, clamp = math.pi, math.sin, math.cos, math.rad, math.max, math.min, math.clamp
local function rgb(t: any): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end
local PALE, DEEP, LINE = rgb(Data.PALE), rgb(Data.VIOLET), rgb(Data.HAND.line) -- art: an heir's own colors

local HeirFx: any = { marks = {} :: { any } }
local marks = HeirFx.marks
local mods: { [string]: any } = {}
local function mod(name: string): any
	local m = mods[name]
	if m == nil then
		local ok, got = pcall(function()
			local from: any = script.Parent
			for _, w in string.split(name, "/") do
				from = from:FindFirstChild(w)
			end
			return require(from) :: any
		end)
		m = if ok then got else false
		mods[name] = m
	end
	return m or nil
end
local function v3(t: any): Vector3
	return if typeof(t) == "Vector3" then t elseif type(t) == "table" then V(t[1] or 0, t[2] or 0, t[3] or 0) else Vector3.zero
end
local function rootOf(model: any): any
	local r = nil
	pcall(function()
		r = if model.Parent then model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") else nil
	end)
	return r
end
local function dead(model: any): boolean
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health <= 0
end
-- how wide and how high a foe is (a guess where a model won't say)
local function sizeOf(model: any): (number, number)
	local wide, high = 4, 5
	pcall(function()
		local s = model:GetExtentsSize()
		wide, high = clamp(max(s.X, s.Z), 2, 26), clamp(s.Y, 3, 34)
	end)
	return wide, high
end
local function floorUnder(at: Vector3): number
	local y = nil
	local Bl = mod("BlowFx")
	pcall(function()
		local _, _, h = Bl.surface(at)
		y = h
	end)
	return if type(y) == "number" and at.Y - y < 20 and at.Y >= y - 1 then y else at.Y - 3
end

-- ── what stands on somebody ── one unseen part each, with bows of light fixed to it
local folder: Instance? = nil
local conn: any = nil
local function holder(): Instance
	if not (folder and (folder :: any).Parent) then
		folder = Instance.new("Folder")
		;(folder :: any).Name = "HeirMarks"
		;(folder :: any).Parent = Workspace.CurrentCamera or Workspace
	end
	return folder :: Instance
end
local function point(): any
	local p = Instance.new("Part")
	p.Name = "HeirMark"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency, p.Size = true, false, false, false, 1, V(0.2, 0.2, 0.2)
	p.Parent = holder()
	return p
end
local function beam(p: any, c0: Color3, c1: Color3, w: number, bright: number): any
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = p, p
	local m = Instance.new("Beam")
	m.Attachment0, m.Attachment1 = a, b
	m.Width0, m.Width1 = w, w
	m.FaceCamera, m.Segments, m.LightEmission, m.LightInfluence, m.Brightness = true, 14, 0.7, 0, bright
	m.Color = ColorSequence.new(c0, c1)
	m.Parent = p
	return { a = a, b = b, m = m, w = w }
end
local function clear(l: any, tr: number, soft: boolean?)
	l.m.Transparency = if soft then NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, tr), NumberSequenceKeypoint.new(0.78, tr), NumberSequenceKeypoint.new(1, 1) }) else NumberSequence.new(tr)
end
-- a bow of a circle, in its part's own frame: angles from where that looks, to its right
local function bow(l: any, r: number, a0: number, a1: number, y: number)
	local function at(a: number): CFrame
		local p = V(sin(a) * r, y, -cos(a) * r)
		return CFrame.lookAt(p, p + V(cos(a), 0, sin(a))) * CFrame.Angles(0, pi / 2, 0)
	end
	l.a.CFrame, l.b.CFrame = at(a0), at(a1)
	local h = 4 / 3 * math.tan((a1 - a0) / 4) * r
	l.m.CurveSize0, l.m.CurveSize1 = h, h
end
local function straight(l: any, a: Vector3, b: Vector3)
	l.a.CFrame, l.b.CFrame = CF(a), CF(b)
	l.m.CurveSize0, l.m.CurveSize1 = 0, 0
end
local function drop(m: any)
	if m.part then
		m.part:Destroy()
		m.part = nil
	end
	if m.sign then
		m.sign:Destroy()
		m.sign = nil
	end
	m.gone = true
end
local function frame()
	local now = os.clock()
	for i = #marks, 1, -1 do
		local m = marks[i]
		local ok, go = pcall(function()
			if m.gone or now >= m.till or (m.model and (not rootOf(m.model) or dead(m.model))) then
				return false
			end
			return m.step(m, now) ~= false
		end)
		if not ok or not go then
			if not ok and not HeirFx.warned then
				HeirFx.warned = true
				warn("[HeirFx] " .. tostring(go))
			end
			drop(m)
			table.remove(marks, i)
		end
	end
	if #marks == 0 and conn then
		conn:Disconnect()
		conn = nil
	end
end
HeirFx.frame = frame
local function stand(m: any): any
	m.t0 = os.clock()
	m.part = m.part or point()
	table.insert(marks, m)
	if not conn then
		conn = RunService.RenderStepped:Connect(frame)
	end
	return m
end
local function endAll(kind: string, by: any?, model: any?)
	for _, m in marks do
		if m.kind == kind and (by == nil or m.by == by) and (model == nil or m.model == model) then
			m.till = min(m.till, os.clock() + 0.15)
		end
	end
end
function HeirFx.clear()
	for _, m in marks do
		drop(m)
	end
	table.clear(marks)
	if conn then
		conn:Disconnect()
		conn = nil
	end
end

-- ══ THE READING, for the heir alone ══
local SIDE = { right = { pi / 2, "its right side" }, left = { -pi / 2, "its left side" }, back = { pi, "its back" } }
local function standsIn(root: any, side: string): boolean
	local me = (Players :: any).LocalPlayer
	local mine = me and me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not mine then
		return false
	end
	-- (the same sum as the server's: AuthorityArts inside)
	local to = V(mine.Position.X - root.Position.X, 0, mine.Position.Z - root.Position.Z)
	local look = V(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if to.Magnitude < 0.05 or look.Magnitude < 0.05 then
		return false
	end
	to, look = to.Unit, look.Unit
	if side == "back" then
		return to:Dot(look) < -0.35
	end
	local across = to.X * -look.Z + to.Z * look.X
	return (if side == "right" then across else -across) > 0.5
end
local function signOn(m: any, high: number)
	local Theme, Kit = mod("UI/Theme"), mod("UI/Kit")
	if not (Theme and Kit) then
		return
	end
	local C, F = Theme.colors, Theme.fonts
	local g = Kit.new("BillboardGui", { Name = "HeirSign", AlwaysOnTop = true, LightInfluence = 0, ResetOnSpawn = false, Size = UDim2.fromOffset(230, 66), StudsOffsetWorldSpace = V(0, high * 0.5 + 2.6, 0), Adornee = rootOf(m.model), MaxDistance = 220, Parent = holder() }, { Kit.list(1, nil, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Bottom) })
	local function line(name: string, size: number, color: Color3, face: any, order: number): any
		return Kit.new("TextLabel", { Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 4), Text = "", TextSize = size, TextColor3 = color, FontFace = face, LayoutOrder = order, Parent = g }, { Kit.new("UIStroke", { Color = C.shade, Thickness = 1.6, Transparency = 0.2 }) })
	end
	m.sign = g
	m.words = { next = line("Next", 19, PALE, F.title, 1), hint = line("Hint", 14, C.text, F.uiBold, 2), weak = line("Weak", 14, rgb(Data.HAND.text), F.uiBold, 3) }
end
function HeirFx.read(foes: { any }, again: boolean?)
	local anyBoss = false
	for _, f in foes do
		anyBoss = anyBoss or f.boss == true
	end
	local first = true
	for _, f in foes do
		local root = f.model and rootOf(f.model)
		local side = SIDE[f.side or ""]
		if not root or not side then
			continue
		end
		local now = os.clock()
		local had = nil
		for _, m in marks do
			if m.kind == "read" and m.model == f.model and not m.gone then
				had = m
			end
		end
		local told = if f.next then { word = string.upper(f.next), hint = f.hint, at = now + (tonumber(f.at) or 0) } else nil
		if had and had.side == f.side then
			-- (the same side still: only what comes next is new)
			had.told, had.till = told, now + (tonumber(f.time) or 8)
			continue
		elseif had then
			had.till = 0
		end
		local wide, high = sizeOf(f.model)
		local m: any = { kind = "read", model = f.model, side = f.side, till = now + (tonumber(f.time) or 8), told = told, r = clamp(wide * 0.5 + 2.4, 3.4, 16), part = point(), floorAt = 0 }
		m.out = beam(m.part, PALE, PALE, 0.3, 2)
		m.inner = beam(m.part, LINE, LINE, 0.16, 2)
		m.t1, m.t2 = beam(m.part, PALE, LINE, 0.2, 2), beam(m.part, PALE, LINE, 0.2, 2)
		if f.boss or (first and not anyBoss) then
			signOn(m, high)
		end
		first = false
		m.step = function(self: any, t: number)
			local r0 = rootOf(self.model)
			local age, left = t - self.t0, self.till - t
			if t >= self.floorAt then
				self.floorAt = t + 0.4
				self.floor = floorUnder(r0.Position)
			end
			local look = V(r0.CFrame.LookVector.X, 0, r0.CFrame.LookVector.Z)
			local at = V(r0.Position.X, self.floor + 0.14, r0.Position.Z)
			self.part.CFrame = CFrame.lookAt(at, at + (if look.Magnitude > 0.05 then look else V(0, 0, -1)))
			-- (it closes in from further out, then it stands; it brightens while you are where it says)
			local come = 1 - (1 - clamp(age / 0.28, 0, 1)) ^ 3
			local R = self.r * (1.7 - 0.7 * come)
			local half = rad(if self.side == "back" then 62 else 54) * (0.35 + 0.65 * come)
			local mid = side[1]
			bow(self.out, R, mid - half, mid + half, 0)
			bow(self.inner, R - 0.55, mid - half * 0.86, mid + half * 0.86, 0)
			for k, l in { self.t1, self.t2 } do
				local a = mid + (if k == 1 then -half else half)
				local d = V(sin(a), 0, -cos(a))
				straight(l, d * (R - 0.2), d * (R + 1.5))
			end
			local inIt = standsIn(r0, self.side)
			if inIt ~= self.inIt then
				self.inIt = inIt
				self.out.m.Width0, self.out.m.Width1 = if inIt then 0.62 else 0.3, if inIt then 0.62 else 0.3
				self.out.m.Brightness = if inIt then 4 else 2
			end
			local tr = 1 - come * clamp(left / 0.4, 0, 1) * (if inIt then 1 else 0.72)
			clear(self.out, tr, true)
			clear(self.inner, 1 - (1 - tr) * 0.7, true)
			clear(self.t1, 1 - (1 - tr) * 0.8)
			clear(self.t2, 1 - (1 - tr) * 0.8)
			local w = self.words
			if w and t >= (self.say or 0) then
				self.say = t + 0.1
				local x = self.told
				local till = x and x.at - t or -1
				w.next.Visible = x ~= nil and till > -0.4
				w.hint.Visible = w.next.Visible and x.hint ~= nil
				if w.next.Visible then
					w.next.Text = if till > 0.15 then string.format("%s  %.1f", x.word, till) else x.word .. "  NOW"
					w.hint.Text = x.hint or ""
				end
				w.weak.Text = if inIt then "You are at its weak side" else "Weak: " .. side[2]
				w.weak.TextColor3 = if inIt then PALE else rgb(Data.HAND.text)
			end
			return true
		end
		stand(m)
	end
	local _ = again
end

-- ══ everybody's ══
-- a ring of two bows round somebody, closed tight while it lasts
local function hoop(model: any, secs: number, by: any, o: any): any
	local wide, high = sizeOf(model)
	local r = clamp(wide * 0.5 + (o.air or 0.5), 1.8, 15)
	local m: any = { kind = o.kind, model = model, by = by, till = os.clock() + secs, part = point() }
	local lines = { beam(m.part, PALE, LINE, o.w or 0.24, 2), beam(m.part, PALE, LINE, o.w or 0.24, 2) }
	m.step = function(self: any, t: number)
		local r0 = rootOf(self.model)
		local age, left = t - self.t0, self.till - t
		local come = 1 - (1 - clamp(age / 0.2, 0, 1)) ^ 3
		local goes = clamp(1 - left / 0.25, 0, 1)
		if o.floor and not self.ground then
			self.ground = floorUnder(r0.Position) + 0.15
		end
		self.part.CFrame = CF(if o.floor then V(r0.Position.X, self.ground, r0.Position.Z) else r0.Position + UP * high * (o.y or 0.18)) * CFrame.Angles(rad(o.tilt or 0), (o.spin or 0.9) * age, 0)
		for k, l in lines do
			local a = (k - 1) * pi
			bow(l, r * (1 + (1 - come) * 1.3 + goes * 0.8), a + 0.18, a + pi - 0.18, 0)
			clear(l, 1 - come * (1 - goes) * 0.9, true)
		end
		return true
	end
	return stand(m)
end
-- a thread between two places that move
local function thread(from: () -> Vector3?, to: () -> Vector3?, secs: number, o: any): any
	local m: any = { kind = o.kind, by = o.by, model = o.model, till = os.clock() + secs, part = point() }
	m.part.CFrame = CF(0, 0, 0)
	local l = beam(m.part, o.c0 or PALE, o.c1 or LINE, o.w or 0.14, 2)
	l.m.Width1 = o.w1 or o.w or 0.14
	m.step = function(self: any, t: number)
		local a, b = from(), to()
		if not a or not b then
			return false
		end
		local age, left = t - self.t0, self.till - t
		local far = (b - a).Magnitude
		local way = if far > 0.01 then (b - a) / far else UP
		local lift = if o.bend then o.bend * far else 0
		local p = a + (b - a) * clamp(age / 0.16, 0, 1)
		l.a.CFrame = CFrame.lookAt(a, a + way + UP * lift * 0.05 + V(0, 1e-3, 1e-3)) * CFrame.Angles(0, pi / 2, 0)
		l.b.CFrame = CFrame.lookAt(p, p + way - UP * lift * 0.05 + V(0, 1e-3, 1e-3)) * CFrame.Angles(0, pi / 2, 0)
		l.m.CurveSize0, l.m.CurveSize1 = far * 0.3, far * 0.3
		clear(l, 1 - clamp(left / 0.25, 0, 1) * (o.strong or 0.6))
		return true
	end
	return stand(m)
end

local function handOf(ch: any): Vector3?
	local arm = ch and (ch:FindFirstChild("Right Arm") or ch:FindFirstChild("HumanoidRootPart"))
	return if arm then arm.CFrame:PointToWorldSpace(if arm.Name == "Right Arm" then V(0, -1, 0) else V(0, 0.5, -1)) else nil
end
-- where a body was, t seconds into it (FxPieces.tail asks for now and for a moment ago)
local function trace(model: any): (number) -> Vector3
	local r = rootOf(model)
	local hist = { { 0, if r then r.Position else Vector3.zero } }
	return function(t: number): Vector3
		local last = hist[#hist]
		if t > last[1] then
			local now = rootOf(model)
			last = { t, if now then now.Position else last[2] }
			table.insert(hist, last)
			if #hist > 40 then
				table.remove(hist, 1)
			end
		end
		for i = #hist, 1, -1 do
			if hist[i][1] <= t then
				return hist[i][2]
			end
		end
		return hist[1][2]
	end
end
local LOOK: { [string]: (any, any, any, any) -> () } = {} -- (d, P, X, caster)
local landed = 0

function LOOK.read(d, P, X, ch)
	-- (a line from the eyes to whoever is read, once; the rest only the heir sees)
	local root = rootOf(d.model)
	local head = ch and ch:FindFirstChild("Head")
	if root and head then
		X.line(P, head.Position + head.CFrame.LookVector * 0.7, root.Position + UP, 0.05, 0.3, 0.4, { grow = true, fold = true, color = PALE, color1 = LINE, soft = true })
		X.ring(P, root.Position, 2.6, { inward = true, color = LINE })
	end
end
function LOOK.lift(d, P, X, ch)
	for i, model in d.models or {} do
		local root = rootOf(model)
		if not root then
			continue
		end
		local wide = sizeOf(model)
		local r = clamp(wide * 0.5 + 0.6, 1.6, 9)
		local at = root.Position
		X.ring(P, at, r * 1.3, { color = LINE })
		X.dust(P, V(at.X, floorUnder(at), at.Z), r * 1.4)
		-- (two threads of light turn round it, one each way, and one runs from the hand that holds it)
		for k = 0, 1 do
			local last = at
			X.tail(P, function(t: number): Vector3
				local now = rootOf(model)
				last = if now then now.Position else last
				local a = t * (if k == 0 then 4.2 else -3.4) + k * pi + i
				return last + V(cos(a) * r, sin(t * 2.1 + k * 2) * r * 0.5 - 0.4, sin(a) * r)
			end, (d.time or 2) + 0.1, { w = 0.26, lag = 0.3, color = PALE, color1 = LINE })
		end
		if i <= 5 then
			thread(function()
				return handOf(ch)
			end, function()
				local now = rootOf(model)
				return now and now.Position
			end, d.time or 2, { kind = "hold", by = d.by, model = model, w = 0.16, w1 = 0.3, bend = 1, strong = 0.75 })
		end
		-- (and a ring stays under it, where it would come down)
		hoop(model, d.time or 2, d.by, { kind = "hold", floor = true, air = 1, spin = 0.6, w = 0.2 })
	end
end
function LOOK.drop(d, P, X)
	endAll("hold", d.by)
	for i, at in d.spots or {} do
		X.blow(P, v3(at), if i <= 2 then 2 else 1, { dir = -UP })
		X.dust(P, v3(at), 3)
	end
end
function LOOK.throw(d, P, X, ch)
	endAll("hold", d.by)
	local hand = handOf(ch)
	if hand then
		X.line(P, hand, hand + (v3(d.to) - hand).Unit * 7, 0.1, 0.7, 0.28, { grow = true, fold = true, color = PALE, color1 = LINE })
	end
	for _, model in d.models or {} do
		local root = rootOf(model)
		if root then
			for k = 0, 1 do
				local f = trace(model)
				X.tail(P, function(t: number): Vector3
					return f(t) + UP * (0.8 - k * 1.7)
				end, 0.55, { w = if k == 0 then 1.1 else 0.5, lag = 0.2, color = PALE, color1 = LINE })
			end
		end
	end
end
function LOOK.land(d, P, X)
	local now = os.clock()
	local big = now - landed > 0.2
	landed = now
	X.blow(P, v3(d.at), if big then 4 else 2, { dir = if d.dir then v3(d.dir) else nil })
end
function LOOK.hush(d, P, X)
	for i, model in d.models or {} do
		local root = rootOf(model)
		if not root then
			continue
		end
		-- (what it was about to say runs back into it, and two bows shut round its neck)
		local till = tonumber(model:GetAttribute("Hushed"))
		local secs = if till then clamp(till - Workspace:GetServerTimeNow(), 0.5, 9) else d.time or 2.5
		hoop(model, secs, d.by, { kind = "hush", y = 0.24, tilt = 8, spin = 0.7, w = 0.3 })
		hoop(model, secs, d.by, { kind = "hush", y = 0.1, tilt = -7, spin = -0.5, air = 0.9, w = 0.16 })
		if i <= 4 then
			X.ring(P, root.Position, clamp(sizeOf(model) * 0.7, 2.4, 9), { inward = true, color = LINE })
		end
		if i == 1 and d.word then
			-- (in the middle of a word: it breaks)
			X.core(P, root.Position + UP * 1.5, 3.4, { rays = 0.7 })
			X.sparks(P, root.Position + UP * 1.5, 6, { n = 16 })
		end
	end
end
function LOOK.breath(d, P, X)
	local root = rootOf(d.model)
	if root then
		local wide, high = sizeOf(d.model)
		X.gather(P, function()
			local now = rootOf(d.model)
			return (if now then now.Position else root.Position) + UP * high * 0.3
		end, d.time or 3, { R = wide + 8, n = 26, big = 1.2 })
		for i = 0, 2 do
			X.ring(P, root.Position, wide + 5, { inward = true, color = LINE, t0 = i * 0.9, life = 0.9 })
		end
	end
end
-- somebody standing there, in seven strokes of light
local function shape(P: any, X: any, at: Vector3, across: Vector3, t0: number, life: number, c: Color3)
	local function s(x0: number, y0: number, x1: number, y1: number, w: number)
		X.line(P, at + across * x0 + UP * y0, at + across * x1 + UP * y1, w, w * 0.55, life, { t0 = t0, color = c, color1 = LINE, soft = true, still = true, tr = 0.12, bright = 2 })
	end
	s(0, 2.35, 0, 1.35, 0.85)
	s(0, 1.2, 0, -0.9, 0.95)
	s(-0.7, 0.95, 0.7, 0.95, 0.5)
	s(-1.35, 1, -1.5, -0.9, 0.5)
	s(1.35, 1, 1.5, -0.9, 0.5)
	s(-0.45, -0.8, -0.6, -2.9, 0.6)
	s(0.45, -0.8, 0.6, -2.9, 0.6)
end
function LOOK.back(d, P, X, ch)
	local from, at = v3(d.from), v3(d.at)
	local way = at - from
	-- (where you were a moment ago stays for a moment, and the way back is walked by your own shapes)
	local across = if Vector3.new(way.X, 0, way.Z).Magnitude > 0.5 then Vector3.new(-way.Z, 0, way.X).Unit else V(1, 0, 0)
	local few = if P.low then 1 else 3
	for i = 0, few do
		shape(P, X, from + way * (i / (few + 1)), across, i * 0.06, 0.75 - i * 0.1, if i == 0 then PALE else LINE:Lerp(PALE, 0.2 * i))
	end
	if way.Magnitude > 2 then
		X.line(P, from, at, 0.1, 0.6, 0.5, { grow = true, fold = true, color = LINE, color1 = PALE, soft = true })
	end
	-- (four short marks round you, as on a clock: they go out one after the other, backward)
	local g = V(at.X, floorUnder(at) + 0.15, at.Z)
	for i = 0, 3 do
		local a = -i * pi / 2
		local dir = V(sin(a), 0, -cos(a))
		X.line(P, g + dir * 2.4, g + dir * 4, 0.34, 0.1, 0.45 + 0.16 * i, { color = PALE, color1 = LINE, still = true, linger = true })
	end
	X.ring(P, at, 4.6, { inward = true, color = LINE })
	X.sparks(P, at, 4, { n = 8 })
	if ch and (d.safe or 0) > 0.2 then
		hoop(ch, d.safe + 0.15, d.by, { kind = "safe", y = 0, air = 0.9, spin = -5, w = 0.2 })
	end
end
function LOOK.order(d, P, X, ch)
	local at, secs = v3(d.at), d.time or 2
	X.dim(P, 0.35, secs + 0.2) -- (you have to see whom to strike)
	X.ring(P, at, min(34, (d.reach or 60) * 0.45), { color = LINE, life = 0.7 })
	X.ring(P, at, 9, { inward = true })
	if ch then
		local head = ch:FindFirstChild("Head")
		if head then
			X.line(P, head.Position + UP * 30, head.Position + UP * 1.2, 0.05, 0.5, 0.6, { grow = true, color = LINE, color1 = PALE, soft = true })
		end
	end
	-- (one line comes down on each of them, out of nowhere, and holds it where it is)
	for i, model in d.models or {} do
		local root = rootOf(model)
		if root then
			local _, high = sizeOf(model)
			thread(function()
				local now = rootOf(model)
				return now and now.Position + UP * (high * 0.5 + 24)
			end, function()
				local now = rootOf(model)
				return now and now.Position + UP * high * 0.35
			end, secs + 0.35, { kind = "order", by = d.by, model = model, w = 0.03, w1 = 0.34, strong = 0.9, c0 = LINE, c1 = PALE })
			if i <= 14 then
				hoop(model, secs + 0.1, d.by, { kind = "order", y = -0.42, air = 0.7, spin = 0.25, w = 0.2 })
			end
		end
	end
end
function LOOK.fall(d, P, X)
	endAll("order", d.by)
	for i, s in d.spots or {} do
		local at, t0 = v3(s), (i - 1) * 0.03
		X.line(P, at + UP * 40, at, 0.2, 1.9, 0.34, { t0 = t0, grow = true, color = LINE, color1 = PALE })
		X.blow(P, at, if i == 1 then 5 elseif i <= 7 then 3 else 2, { t0 = t0 + 0.05, dir = -UP, quiet = i > 1 })
	end
end

-- what it sounds like: { cue, volume, pitch, after }
HeirFx.SOUNDS = {
	read = { { "bell.chime", 0.4, 1.25 }, { "void.whisper", 0.4, 1.25, 0.05 } },
	lift = { { "void.suck", 0.6, 1.1 }, { "earth.crack", 0.35, 1.2, 0.05 } },
	drop = { { "earth.slam", 0.5, 1.1 } },
	throw = { { "ab.launch", 0.7, 0.9 }, { "ab.whoosh", 0.5, 0.9, 0.05 } },
	land = { { "ab.slam", 0.6, 0.95 }, { "ab.debris", 0.4 } },
	hush = { { "void.reverse", 0.7, 1.15 }, { "bell.hit", 0.35, 0.7, 0.16 } },
	breath = { { "wind.suck", 0.9, 0.7 } },
	back = { { "void.reverse", 0.7, 0.85 }, { "bell.ring", 0.35, 1.3, 0.1 } },
	order = { { "void.boom", 0.8, 0.8 }, { "bell.ring", 0.5, 0.55, 0.08 } },
	fall = { { "ab.nova", 0.7, 0.8 }, { "earth.quake", 0.7, 1, 0.05 } },
} :: { [string]: { any } }
local heard: { [string]: number } = {}

function HeirFx.fx(d: any)
	local f = type(d.what) == "string" and LOOK[d.what]
	local X, Watch = mod("FxPieces"), mod("FxWatch")
	if not f or not X then
		return
	end
	local me = (Players :: any).LocalPlayer
	local mine = me ~= nil and d.by == me.UserId
	local who = if mine then me elseif d.by then Players:GetPlayerByUserId(d.by) else nil
	local ch = who and who.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local at = if d.at then v3(d.at) elseif d.spots and d.spots[1] then v3(d.spots[1]) elseif root then root.Position elseif d.model and rootOf(d.model) then rootOf(d.model).Position else nil
	if not at then
		return
	end
	local function draw()
		local to = if d.to then v3(d.to) else nil
		local P = X.look({ at = at, dir = if to and (to - at).Magnitude > 0.1 then (to - at) elseif root then root.CFrame.LookVector else nil, hue = LINE:Lerp(DEEP, 0.35), hot = PALE, accent = LINE, deep = DEEP, me = mine, tier = if d.what == "fall" or d.what == "order" then 5 else 3, model = ch })
		f(d, P, X, ch)
	end
	if Watch then
		local ok, err = Watch.as(not mine, draw)
		if not ok then
			Watch.fail("heir " .. d.what, err)
		end
	else
		draw()
	end
	-- (somebody else's heir: the hand goes up on their own body too. Yours went with the key)
	if not mine and ch and (d.what == "read" or d.what == "lift" or d.what == "throw" or d.what == "hush" or d.what == "order") then
		local anim = mod("PlayerAnim")
		if anim then
			pcall(anim.cast, ch, if d.what == "order" then "R" else "Q")
		end
	end
	local Sfx, say = mod("WorldSfx"), HeirFx.SOUNDS[d.what]
	local now = os.clock()
	if Sfx and say and now - (heard[d.what] or -1) > 0.1 then
		heard[d.what] = now
		for _, l in say do
			task.delay(l[4] or 0, function()
				pcall(Sfx.play, l[1], at, { volume = l[2], pitch = l[3], cast = true })
			end)
		end
	end
end

return HeirFx
