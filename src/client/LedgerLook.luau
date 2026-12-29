--!nocheck
--[[
	HOW THE LEDGER LOOKS (BitLeveling, client; act 2 of the Measure, on client/MeasureLook's lines and words):

		LedgerLook.mark(d)     the Auditor's marks (the server's telegraph with own = "auditor"): lines are WRITTEN,
		                       a stroke at a time from one end to the other, and struck through in red when they
		                       land; circles are blots; a ring is a stamp's edge; a wedge is a page turning
		LedgerLook.page(d)     your page: the moves it has of yours, over its open book, drying line by line
		LedgerLook.step(dt)    every frame (MeasureLook.step calls it)

	What the Auditor does is on its model, tagged "Auditor": AuditorDoes, AuditorN, AuditorReads (what it reads you
	back in the last tenth) and AuditorLine. Beams, words and turned pieces only: nothing to load, never a block.
]]
local Tags = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local LedgerLook = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rgb = Color3.fromRGB
local clamp, floor, max, min, sin, cos, pi = math.clamp, math.floor, math.max, math.min, math.sin, math.cos, math.pi
local CHALK, GOLD, RED, INK, WASH = rgb(255, 250, 238), rgb(255, 206, 110), rgb(232, 92, 84), rgb(34, 32, 48), rgb(168, 184, 226)
local STAND = A(0, 0, pi / 2)

function LedgerLook.install(Look: any): any
	local L: any = LedgerLook
	local bosses: { [any]: any } = {}
	L.bosses = bosses
	local function call(module: string, name: string, ...)
		local m = script.Parent:FindFirstChild(module)
		if m then
			local ok, api = pcall(require, m)
			if ok and type(api) == "table" and type(api[name]) == "function" then
				pcall(api[name], ...)
			end
		end
	end
	local function boss(): any
		for m, s in bosses do
			if m.Parent then
				return s
			end
		end
		return nil
	end
	-- a drop of ink, and what it leaves: round, wet, never quite the same
	local function drop(r: number): any
		local w: any = { parts = {} }
		local home = Look.home()
		local function bit(size: Vector3, shape: any, color: Color3): any
			local p = Instance.new("Part") :: any
			p.Name, p.Shape, p.Size, p.Color = "Ink", shape, size, color
			p.Material, p.Reflectance = Enum.Material.SmoothPlastic, 0.18
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Parent = home
			table.insert(w.parts, p)
			return p
		end
		w.ball = bit(V(r * 0.7, r * 0.7, r * 0.7), Enum.PartType.Ball, INK)
		w.tail = bit(V(r * 0.34, r * 0.34, r * 0.34), Enum.PartType.Ball, INK)
		function w.fall(at: Vector3, up: number)
			w.ball.CFrame = F(at + UP * up)
			w.tail.CFrame = F(at + UP * (up + r * 0.62))
		end
		function w.land(at: Vector3, seed: number)
			w.ball.Transparency, w.tail.Transparency = 1, 1
			local big = bit(V(0.16, r * 1.5, r * 1.5), Enum.PartType.Cylinder, INK)
			big.CFrame = F(at + UP * 0.14) * STAND
			for k = 1, 5 do
				local a = seed + k * 1.31
				local s = r * (0.3 + 0.12 * (k % 3))
				local p = bit(V(0.15, s, s), Enum.PartType.Cylinder, INK)
				p.CFrame = F(at + UP * (0.13 + k * 0.004) + V(cos(a), 0, sin(a)) * r * (0.72 + 0.1 * (k % 2))) * STAND
			end
		end
		function w.fade(a: number)
			for _, p in w.parts do
				if p ~= w.ball and p ~= w.tail then
					p.Transparency = a
				end
			end
		end
		function w.gone()
			for _, p in w.parts do
				p:Destroy()
			end
			w.parts = {}
		end
		return w
	end
	L.drop = drop
	-- handwriting: a row of strokes along a line, laid down one after another (`k`: how much of it is there)
	local function script_(a: Vector3, b: Vector3, o: any)
		local long = (b - a).Magnitude
		local d = (b - a).Unit
		local side = d:Cross(UP).Unit
		local n = clamp(floor(long / (o.every or 5)), 4, if Look.low() then 8 else 20)
		local strokes = {}
		for i = 0, n - 1 do
			-- (never two letters alike; and a gap between the words)
			if (i * 7 + floor(long)) % 6 ~= 0 then
				local l = Look.take()
				if not l then
					break
				end
				local tall = (o.tall or 2) * (0.5 + 0.5 * ((i * 5 + floor(long)) % 4) / 3)
				local x0, x1 = (i + 0.12) / n * long, (i + 0.86) / n * long
				table.insert(strokes, { l = l, k = i / n, p = a + d * x0 - side * tall * (if i % 2 == 0 then 0.5 else -0.5), q = a + d * x1 + side * tall * (if i % 2 == 0 then 0.5 else -0.5) })
			end
		end
		return strokes
	end

	local MARK: any = {}
	function MARK.line(d: any, at: Vector3)
		local T, W, long = d.time or 1, d.width or 9, d.length or 40
		local dir = V(d.dir[1], 0, d.dir[3]).Unit
		local y = UP * 0.34
		local a, b = at + y, at + dir * long + y
		local s = boss()
		local red = s and (s.does == "cross" or s.does == "jab" or s.does == "answer")
		if red then
			-- STRUCK OUT: one straight stroke, and no more to it
			Look.ruler(a, b, { life = T + 0.05, draw = T * 0.7, every = 9, tall = W * 0.3, color = RED, w = 0.3, alpha = 0.85 })
			task.delay(T, function()
				Look.ruler(a + UP * 0.8, b + UP * 0.8, { life = 0.3, draw = 0.03, every = 40, w = 1.1, tall = 0.1, color = RED, alpha = 0.9 })
				call("CombatFx", "shake", 0.18)
			end)
			return
		end
		local strokes = script_(a, b, { every = 8, tall = W * 0.42 })
		Look.run(T + 0.28, function(_, t)
			local k = clamp(t / (T * 0.8), 0, 1)
			local hot = clamp((t - T) / 0.06, 0, 1)
			for _, q in strokes do
				local on = clamp((k - q.k) * 9, 0, 1)
				Look.lay(q.l, q.p, q.p:Lerp(q.q, max(0.03, on)), 0.24 + 0.5 * hot, CHALK:Lerp(RED, hot), (if on > 0 then 0.8 else 0) * (1 - clamp((t - T - 0.1) / 0.18, 0, 1)))
			end
		end, function()
			for _, q in strokes do
				Look.give(q.l)
			end
		end)
		task.delay(T, function()
			Look.ruler(a, b, { life = 0.26, draw = 0.02, every = 60, w = 0.6, tall = 0.1, color = RED, alpha = 0.7 })
		end)
	end
	function MARK.circle(d: any, at: Vector3)
		local T, R = d.time or 1, d.radius or 10
		local s = boss()
		local does = s and s.does
		if does == "stamp" then
			Look.round(at + UP * 0.3, R, { life = T + 0.05, draw = 0.3, color = RED, w = 0.34 })
			Look.number(at + UP * 0.4, "PAID", { life = T + 0.4, size = R * 0.34, color = RED })
			task.delay(T, function()
				call("CombatFx", "shake", 0.5)
				call("CombatFx", "impactFrame", "white")
			end)
			return
		end
		Look.round(at + UP * 0.3, R, { life = T + 0.05, draw = min(0.35, T * 0.4), color = if does == "answer" or does == "read" then RED else WASH })
		-- a drop of ink out of the dark, and then it lies there a moment
		local w = drop(R)
		local seed = (d.id or 0) * 1.7
		Look.run(T + 1.1, function(_, t)
			if t < T then
				local k = clamp((t - (T - 0.45)) / 0.45, 0, 1)
				w.ball.Transparency = if k > 0 then 0 else 1
				w.tail.Transparency = w.ball.Transparency
				w.fall(at, 50 * (1 - k * k) + R * 0.3)
			else
				if not w.down then
					w.down = true
					w.land(at, seed)
					call("CombatFx", "emitAt", "dust", F(at + UP * 0.6), 4, rgb(70, 68, 96), R * 0.2)
				end
				w.fade(clamp((t - T - 0.5) / 0.6, 0, 1))
			end
		end, w.gone)
	end
	function MARK.ring(d: any, at: Vector3)
		local T, R = d.time or 1, d.radius or 20
		Look.round(at + UP * 0.3, R, { life = T + 0.05, draw = min(0.4, T * 0.4), color = RED, w = 0.3 })
		Look.round(at + UP * 0.3, d.inner or R * 0.5, { life = T + 0.05, draw = min(0.4, T * 0.4), color = RED, w = 0.2 })
		task.delay(T, function()
			Look.round(at + UP * 0.6, R, { life = 0.4, draw = 0.02, grow = true, w = 0.5, color = CHALK })
			call("CombatFx", "shake", 0.3)
		end)
	end
	function MARK.cone(d: any, at: Vector3)
		-- (a page: its edge, its ruled lines, and it comes over)
		local T, R = d.time or 1, d.radius or 30
		local dir = V(d.dir[1], 0, d.dir[3]).Unit
		local half = math.rad((d.angle or 60) / 2)
		local y = UP * 0.35
		local function way(a: number): Vector3
			return CFrame.fromAxisAngle(UP, a):VectorToWorldSpace(dir)
		end
		for k = -1, 1, 2 do
			Look.ruler(at + y + way(half * k) * 3, at + y + way(half * k) * R, { life = T + 0.05, draw = 0.3, every = 8, tall = 1.4, side = way(half * k):Cross(UP) * k, color = WASH })
		end
		local lines = {}
		for i = 1, if Look.low() then 2 else 5 do
			local l = Look.take()
			if l then
				table.insert(lines, { l = l, r = R * (0.2 + 0.15 * i) })
			end
		end
		local edge = Look.take()
		Look.run(T + 0.32, function(_, t)
			for _, q in lines do
				local k = clamp(t / (T * 0.7), 0, 1)
				Look.lay(q.l, at + y + way(-half) * q.r, at + y + way(-half + 2 * half * k) * q.r, 0.2, CHALK, 0.55 * clamp((T + 0.1 - t) / 0.1, 0, 1))
			end
			if edge then
				-- (the page itself, standing up and falling over the wedge)
				local k = clamp((t - (T - 0.3)) / 0.3, 0, 1)
				local e = way(-half + 2 * half * k)
				local lift = sin(k * pi) * 14 + 0.6
				Look.lay(edge, at + UP * 3, at + e * R + UP * lift, 1.4, CHALK, if k <= 0 then 0 else 0.9 * clamp((T + 0.3 - t) / 0.2, 0, 1))
			end
		end, function()
			for _, q in lines do
				Look.give(q.l)
			end
			if edge then
				Look.give(edge)
			end
		end)
	end
	function L.mark(d: any)
		if type(d) ~= "table" or type(d.at) ~= "table" then
			return
		end
		local f = MARK[d.shape]
		if not f or ((d.shape == "line" or d.shape == "cone") and type(d.dir) ~= "table") then
			return
		end
		local at = V(tonumber(d.at[1]) or 0, tonumber(d.at[2]) or 0, tonumber(d.at[3]) or 0)
		task.defer(function()
			local s = boss()
			if s then
				s.does = s.model:GetAttribute("AuditorDoes")
			end
			local ok, why = pcall(f, d, at)
			if not ok then
				warn("[LedgerLook] " .. tostring(d.shape) .. ": " .. tostring(why))
			end
		end)
	end

	-- ── your page: over its book, only on your own screen ──
	local function sheet(s: any): any
		if s.sheet and s.sheet.gui.Parent then
			return s.sheet
		end
		local root = s.model.PrimaryPart
		if not root then
			return nil
		end
		local g = Instance.new("BillboardGui")
		g.Name = "AuditorPage"
		g.Adornee = root
		g.LightInfluence, g.MaxDistance = 0, 300
		g.Size = UDim2.fromOffset(250, 128)
		g.StudsOffsetWorldSpace = V(0, root.Size.Y * 0.5 + 21, 0)
		g.AlwaysOnTop = true
		local lines = {}
		for i = 0, 4 do
			local t = Instance.new("TextLabel")
			t.Name = if i == 0 then "Head" else "Line" .. i
			t.BackgroundTransparency = 1
			t.Font = if i == 0 then Enum.Font.GothamBlack else Enum.Font.GothamBold
			t.TextSize = if i == 0 then 15 else 18 -- art: written in the air over its page
			t.TextColor3 = if i == 0 then GOLD else CHALK
			t.TextStrokeTransparency, t.TextStrokeColor3 = 0.35, INK
			t.Size, t.Position = UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, i * 24)
			t.Text = ""
			t.Parent = g
			lines[i] = t
		end
		g.Parent = root
		s.sheet = { gui = g, lines = lines, list = {} }
		return s.sheet
	end
	function L.page(d: any)
		local s = boss()
		local p = s and sheet(s)
		if not p or type(d) ~= "table" then
			return
		end
		p.list = {}
		for i, l in type(d.lines) == "table" and d.lines or {} do
			if type(l) == "table" and i <= 4 then
				p.list[i] = { name = tostring(l[1]), left = tonumber(l[2]) or 0, of = max(1, tonumber(l[2]) or 1) }
			end
		end
		p.fresh, p.of, p.what = tonumber(d.fresh) or 0, tonumber(d.of) or 0, d.what
		p.at = 0
		if d.what == "again" then
			call("UiSounds", "play", "denied")
		elseif d.what == "full" then
			call("UiSounds", "play", "unlock")
		end
	end
	local function stepBoss(s: any, dt: number)
		local m = s.model
		local root = m.PrimaryPart
		if not root then
			return
		end
		local p = s.sheet
		local reads = m:GetAttribute("AuditorReads")
		if reads ~= s.reads or m:GetAttribute("AuditorLine") ~= s.line then
			s.reads, s.line = reads, m:GetAttribute("AuditorLine")
			s.readT = 0
			if reads then
				p = sheet(s)
				call("UiSounds", "play", "tick")
			end
		end
		if not p then
			return
		end
		if reads then
			-- (what it reads, and what that asks of you, in words anybody can follow in a second)
			s.readT += dt
			local wait_ = reads == "YOU STRUCK"
			p.lines[0].Text = string.format("LINE %d OF 5", tonumber(s.line) or 1)
			p.lines[1].Text = "It reads: " .. reads
			p.lines[2].Text = if wait_ then "SO WAIT" else "SO STRIKE!"
			p.lines[1].TextTransparency, p.lines[2].TextTransparency = 0, 0
			p.lines[2].TextSize = 30 + 6 * clamp(1 - s.readT * 4, 0, 1) -- art: the word it calls, landing
			p.lines[2].TextColor3 = if wait_ then WASH else GOLD
			p.lines[1].TextColor3 = CHALK
			p.lines[3].Text, p.lines[4].Text = "", ""
			return
		end
		p.at = (p.at or 0) + dt
		local n = 0
		for i = 1, 4 do
			local q, t = p.list[i], p.lines[i]
			t.TextSize = 18 -- art: written in the air over its page
			if q then
				q.left -= dt
				if q.left > 0 then
					n += 1
					t.Text = q.name
					-- (it dries: the fainter, the safer)
					t.TextTransparency = clamp(0.65 - q.left / q.of * 0.65, 0, 0.65)
					t.TextColor3 = if p.what == "again" and i == #p.list and p.at < 0.8 then RED else CHALK
				else
					t.Text = ""
				end
			else
				t.Text = ""
			end
		end
		if p.what == "full" and p.at < 2.6 then
			p.lines[0].Text = "PAGE FULL. HIT IT!"
		elseif n > 0 then
			p.lines[0].Text = if p.of > 0 then string.format("WRITTEN DOWN   %d OF %d NEW", min(p.fresh, p.of), p.of) else "WRITTEN DOWN"
		else
			p.lines[0].Text = ""
		end
	end
	function L.step(dt: number)
		for m, s in bosses do
			if not m.Parent then
				bosses[m] = nil
			else
				stepBoss(s, dt)
			end
		end
	end
	function L.open(m: any)
		if not bosses[m] and m:IsA("Model") then
			bosses[m] = { model = m }
		end
	end
	function L.shut(m: any)
		local s = bosses[m]
		bosses[m] = nil
		if s and s.sheet then
			s.sheet.gui:Destroy()
		end
	end
	function L.start()
		Tags:GetInstanceAddedSignal("Auditor"):Connect(function(x: any)
			if x:IsDescendantOf(Workspace) then
				L.open(x)
			end
		end)
		Tags:GetInstanceRemovedSignal("Auditor"):Connect(L.shut)
		for _, x in Tags:GetTagged("Auditor") do
			if x:IsDescendantOf(Workspace) then
				L.open(x)
			end
		end
	end
	return L
end

return LedgerLook
