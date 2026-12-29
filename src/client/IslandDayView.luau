--[[
	A RACE ON A QUIET ISLAND, AS THE RACER SEES IT (BitLeveling, client; server/HunterLive/IslandDay keeps the clock
	and decides what counts). The next three rings stand in the world, the nearest lit; "3, 2, 1, GO" in the
	middle of the screen, and at each ring the time so far, and how far ahead of gold that is, for a moment.

		View.fx(d)     { race, name, rings = { { x, y, z, dx, dy, dz } }, r, count, par = { gold, silver, bronze } }   it begins
		               { ring, t }      the server saw you through the one before: this one is next
		               { done, medal }  { over }  { stamp }
		View.step(dt)  every frame while it runs (start does this; checks call it)
		View.state()   { at, of, rings } or nil
	A ring rings at once when you pass it here; the server's word puts it right if it saw something else.
]]
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = script.Parent:WaitForChild("UI")
local Theme = require(UI:WaitForChild("Theme")) :: any
local T = Theme.tint

local View = {}
local V, F = Vector3.new, CFrame.new
local PARTS = 26 -- of one ring
local SHOWN = 3
local GOLD, BLUE = Color3.fromRGB(255, 206, 104), Color3.fromRGB(112, 176, 255) -- art: the ring to take now, and those after it
local g: any = nil

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function sound(name: string, at: any, o: any?)
	pcall(function()
		client("WorldSfx").play(name, at, o or {})
	end)
end
local function rootOf(): any
	local p = Players.LocalPlayer
	local ch = p and p.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

-- ── words in the middle, for a moment ──
local function words(): any
	if g.words then
		return g.words
	end
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "IslandRace", false, true, 30
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local function line(name: string, y: number, h: number, size: number, font: any): TextLabel
		local l = Instance.new("TextLabel")
		l.Name, l.BackgroundTransparency, l.AnchorPoint = name, 1, Vector2.new(0.5, 0.5)
		l.Position, l.Size = UDim2.new(0.5, 0, 0.27, y), UDim2.new(0.6, 0, 0, h)
		l.FontFace, l.TextSize, l.Text = font, size, ""
		l.TextColor3 = Theme.colors.text
		l.Parent = gui
		local s = Instance.new("UIStroke")
		s.Color, s.Thickness, s.Transparency = Theme.colors.panelLo, 2, 0.35
		s.Parent = l
		return l
	end
	g.words = { gui = gui, big = line("Big", 0, 60, Theme.type.stage, Theme.fonts.mono), small = line("Small", 38, 24, Theme.type.head, Theme.fonts.uiBold), till = 0 }
	local pg = Players.LocalPlayer and Players.LocalPlayer:WaitForChild("PlayerGui")
	gui.Parent = pg
	return g.words
end
local function say(big: string, small: string, color: Color3?, seconds: number)
	local w = words()
	w.big.Text, w.small.Text = big, small
	w.big.TextColor3 = color or Theme.colors.text
	w.till, w.long = g.t + seconds, seconds
end
local function clock(t: number): string
	return string.format("%d:%04.1f", t // 60, math.floor(t % 60 * 10) / 10)
end

-- ── a ring: short rods end to end, and a thin one inside ──
local function make(r: number): any
	local m = { parts = {}, model = Instance.new("Model") }
	m.model.Name = "RaceRing"
	local long = 2 * r * math.tan(math.pi / PARTS) + 0.5
	for n = 1, PARTS do
		local a = n / PARTS * math.pi * 2
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Material = "RingRod", Enum.PartType.Cylinder, Enum.Material.Neon
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Size = V(long, 0.9, 0.9)
		m.parts[n] = { p = p, off = CFrame.Angles(0, 0, a) * F(0, r, 0) }
		p.Parent = m.model
	end
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Shadows = 30, 0, false
	l.Parent = m.parts[1].p
	m.light = l
	m.model.Parent = g.folder
	-- (light, not bare neon rods: client/FxShipped's soft beams, which take on the color and fade of the rod)
	pcall(function()
		local Shipped = require(script.Parent:WaitForChild("FxShipped")) :: any
		for _, q in m.parts do
			Shipped.wear(q.p, false, "rod", true)
		end
	end)
	return m
end
local function lay(m: any, ring: any)
	local cf = CFrame.lookAt(ring.at, ring.at + ring.dir)
	m.ring = ring
	for _, q in m.parts do
		q.p.CFrame = cf * q.off
	end
end
-- rank 1: the next one, 2 and 3: after it
local function paint(m: any, rank: number, beat: number)
	local color = if rank == 1 then GOLD else BLUE
	local clear = if rank == 1 then 0.05 + 0.2 * beat elseif rank == 2 then 0.45 else 0.7
	for _, q in m.parts do
		q.p.Color, q.p.Transparency = color, clear
	end
	m.light.Color, m.light.Brightness = color, if rank == 1 then 1.2 else 0
end
local function show()
	for n = 1, SHOWN do
		local ring = g.rings[g.k + n - 1]
		local m = g.made[n]
		if ring and not m then
			m = make(g.r)
			g.made[n] = m
		end
		if m then
			m.model.Parent = if ring then g.folder else nil
			if ring then
				lay(m, ring)
				paint(m, n, 0)
			end
		end
	end
end
-- through one: it rings (higher the further you are), sparks, the time
local function passed(t: number)
	local ring = g.rings[g.k]
	local far = g.k / #g.rings
	sound("holy.ding", nil, { volume = 0.5, pitch = 0.9 + 0.5 * far })
	pcall(function()
		local Pieces = client("FxPieces")
		local P = Pieces.look({ at = ring.at, dir = ring.dir, hue = GOLD, tier = 2, floor = ring.at.Y - 20 })
		Pieces.sparks(P, ring.at, g.r * 0.5, { n = 14, spread = 70 })
	end)
	-- (how far ahead of gold: gold runs evenly along the course)
	local ahead = g.par[1] * far - t
	local words_ = if math.abs(ahead) < 0.05 then "level with gold" elseif ahead > 0 then string.format("%.1f s ahead of gold", ahead) else string.format("%.1f s behind gold", -ahead)
	say(clock(t), words_, if ahead >= 0 then T.gold else nil, 1.5)
	g.k += 1
	if g.k <= #g.rings then
		show()
	end
end

function View.stop()
	local was = g
	g = nil
	if was then
		pcall(function()
			was.conn:Disconnect()
		end)
		was.folder:Destroy()
		if was.words then
			was.words.gui:Destroy()
		end
	end
end
function View.step(dt: number)
	if not g then
		return
	end
	g.t += dt
	local w = g.words
	if w then
		local left = w.till - g.t
		local clear = if left <= 0 then 1 else 1 - math.clamp(left / 0.35, 0, 1)
		w.big.TextTransparency, w.small.TextTransparency = clear, clear
		for _, l in { w.big, w.small } do
			local s = l:FindFirstChildOfClass("UIStroke")
			if s then
				s.Transparency = 0.35 + 0.65 * clear
			end
		end
	end
	if g.ended then
		if g.t > g.ended then
			View.stop()
		end
		return
	end
	local run = g.t - g.count
	if run < 0 then
		local n = math.ceil(-run)
		if n ~= g.said and n <= 3 then
			g.said = n
			say(tostring(n), g.name, nil, 0.95)
			sound("holy.ding", nil, { volume = 0.35, pitch = 0.7 })
		end
	elseif g.said ~= 0 then
		g.said = 0
		say("GO", "", T.green, 0.9)
		sound("cine.shimmer", nil, { volume = 0.5, pitch = 1.3 })
	end
	if g.made[1] then
		paint(g.made[1], 1, 0.5 + 0.5 * math.sin(g.t * 6))
	end
	local r = rootOf()
	if r then
		local p = r.CFrame.Position
		if run >= 0 and g.last and g.k <= #g.rings then
			if g.through(g.rings[g.k], g.r, g.last, p) then
				passed(run)
			end
		end
		g.last = p
	end
end
function View.state(): any
	return if g then { at = g.k, of = #g.rings, rings = #g.made, run = g.t - g.count } else nil
end

-- (the same test as the server's: did somebody go through it between two looks)
local function through(ring: any, r: number, p0: Vector3, p1: Vector3): boolean
	local s0, s1 = (p0 - ring.at):Dot(ring.dir), (p1 - ring.at):Dot(ring.dir)
	if (p1 - ring.at).Magnitude < r * 0.7 then
		return true
	elseif s0 * s1 > 0 or s0 == s1 then
		return false
	end
	return (p0:Lerp(p1, s0 / (s0 - s1)) - ring.at).Magnitude <= r + 2.5
end

function View.fx(d: any)
	if type(d.rings) == "table" and #d.rings > 0 then
		View.stop()
		local folder = Instance.new("Folder")
		folder.Name = "IslandRace"
		folder:SetAttribute("ClientScene", true)
		folder.Parent = Workspace
		g = { t = 0, folder = folder, made = {}, rings = {}, k = 1, r = tonumber(d.r) or 14, name = tostring(d.name or "Race"), count = tonumber(d.count) or 0, par = d.par or { 60, 90, 120 }, through = through }
		for _, q in d.rings do
			table.insert(g.rings, { at = V(q[1], q[2], q[3]), dir = V(q[4], q[5], q[6]) })
		end
		show()
		pcall(function()
			g.conn = RunService.RenderStepped:Connect(function(dt: number)
				local ok, why = pcall(View.step, dt)
				if not ok then
					warn("[IslandDayView] " .. tostring(why))
					View.stop()
				end
			end)
		end)
		return
	end
	if d.stamp then
		sound("holy.chime", nil, { volume = 0.5 })
	end
	if not g then
		return
	end
	if tonumber(d.ring) and d.ring ~= g.k and g.rings[d.ring] then
		-- (this screen was a moment ahead: that is no news)
		if d.ring < g.k and g.k - d.ring <= 1 and (g.waits or 0) < 3 then
			g.waits = (g.waits or 0) + 1
			return
		end
		g.k, g.waits = d.ring, 0
		show()
	elseif d.ring then
		g.waits = 0
	end
	if tonumber(d.done) then
		local tone = if d.medal == "gold" then T.gold elseif d.medal == "done" then nil else Theme.colors.accentHi
		say(clock(d.done), if d.medal == "done" then "Finished" else string.upper(string.sub(d.medal, 1, 1)) .. string.sub(d.medal, 2) .. " medal", tone, 3.2)
		sound(if d.medal == "done" then "holy.chime" else "holy.swell", nil, { volume = 0.6 })
		for _, m in g.made do
			m.model.Parent = nil
		end
		g.ended = g.t + 3.6
	elseif d.over then
		View.stop()
	end
end

return View
