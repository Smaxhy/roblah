--[[
	THE WAY OVER, AS YOU SEE IT FROM THE DECK (BitLeveling, client), to either island. The relief boat lies still on the server
	(server/HunterLive/IslandActs), so nobody slides on her; the sea is what moves, and only here:

		SaltwindRide.fx(d)     what the server says ({ fx = "isle", ... }):
			sea = true, boat = { x, y, z }     you are aboard: the water runs by, white at her bow; gulls;
			                                   the people in the water drift past without a step in it
			ring = { from, raft }              somebody threw a ring to them: it flies, and they are drawn in
			stone = { at, fly }, hiss = at     (Jeju) a glowing stone comes down on deck; a fire put out
			curtain = seconds, title, line     black for the step ashore, with where you are on it
	It all stops by itself when the boat has gone or you have. Less of it on Low.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Ride = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local M = Enum.Material

local function client(...: string): any
	local at: any = script.Parent
	for _, name in { ... } do
		at = at and at:FindFirstChild(name)
	end
	local ok, m = pcall(require, at)
	return if ok then m else nil
end
local function me(): BasePart?
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function low(): boolean
	local G = client("Graphics")
	return G ~= nil and G.applied == "low"
end

local going: any = nil -- the sea that runs now
function Ride.stop()
	local g = going
	going = nil
	if g then
		if g.conn then
			pcall(function()
				g.conn:Disconnect()
			end)
		end
		pcall(function()
			g.folder:Destroy()
		end)
	end
end
function Ride.running(): any -- (tests)
	return going
end

local function boatOf(at: Vector3): any
	for _, c in Workspace:GetChildren() do
		for _, id in { "saltwind", "jeju", "kettlehorn" } do
			local root = c:FindFirstChild("Island_" .. id)
			local b = root and root:FindFirstChild("RideBoat")
			if b then
				return b
			end
		end
	end
	return nil
end

local function entry(g: any, raft: any): any
	for _, e in g.rafts do
		if e.raft == raft then
			return e
		end
	end
	return nil
end

-- one frame: the water, and whoever is in it
function Ride.step(t: number)
	local g = going
	if not g then
		return
	end
	local root = me()
	if not g.boat or not g.boat.Parent then
		g.boat = boatOf(g.keel)
	end
	-- (she has gone, or never came to this client; or you are somewhere else)
	if (not g.boat and t > 6) or not root or (root.CFrame.Position - g.keel).Magnitude > 260 then
		Ride.stop()
		return
	end
	for _, f in g.ticks do
		f(t)
	end
	if not g.boat then
		return
	end
	local ok, now = pcall(Workspace.GetServerTimeNow, Workspace)
	for _, raft in g.boat:GetChildren() do
		local from = raft.Name == "Adrift" and raft:GetAttribute("DriftFrom")
		local base = from and (raft :: any).PrimaryPart
		if base and ok then
			-- (where the server's own sum has it, at this very moment; a ring round them brings them in)
			local e = entry(g, raft)
			if not e then
				e = { raft = raft, turn = base.CFrame.Rotation }
				table.insert(g.rafts, e)
				local who = raft:FindFirstChild("Rider")
				local body = who and (who :: ObjectValue).Value
				local broot = body and (body :: any).PrimaryPart
				if broot then
					e.body, e.off = broot, base.CFrame:ToObjectSpace(broot.CFrame)
				end
			end
			local at = from + raft:GetAttribute("DriftBy") * math.max(0, now - raft:GetAttribute("DriftAt"))
			if e.caught then
				local k = math.clamp((t - e.caught) / 0.95, 0, 1)
				at = e.held:Lerp(V(g.keel.X + (if e.held.X > g.keel.X then 11.5 else -11.5), e.held.Y, e.held.Z), k * k * (3 - 2 * k))
			end
			local cf = F(at + V(0, 0.22 * math.sin(t * 1.9 + at.X), 0)) * A(math.rad(2.5) * math.sin(t * 1.4), 0, math.rad(3.5) * math.sin(t * 1.7)) * e.turn
			raft:PivotTo(cf)
			if e.body and e.body.Parent then
				e.body.CFrame = cf * e.off
			end
			e.at = at
		end
	end
end

local function start(d: any)
	Ride.stop()
	local Film = client(({ jeju = "JejuFilm", kettlehorn = "KettlehornFilm" } :: any)[d.arc or ""] or "SaltwindFilm")
	local at = d.boat
	if not (Film and type(at) == "table") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "RideSea"
	folder:SetAttribute("ClientScene", true)
	folder.Parent = Workspace
	local g: any = { folder = folder, keel = V(at[1], at[2], at[3]), ticks = {}, rafts = {}, t0 = os.clock() }
	local K: any = { ticks = g.ticks, low = low() }
	K.part = function(size: Vector3, cf: CFrame, color: Color3, material: any, clear: number?, class: string?): BasePart
		local p = Instance.new(class or "Part") :: any
		p.Name, p.Anchored = "Sea", true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, cf, color, material, clear or 0
		p.Parent = folder
		return p
	end
	K.egg = function(size: Vector3, cf: CFrame, color: Color3, material: any?, clear: number?): BasePart
		local p = K.part(size, cf, color, material or M.SmoothPlastic, clear)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	K.many = function(n: number, few: number): number
		return if K.low then few else math.ceil(n * 0.65)
	end
	K.every = function(f)
		table.insert(g.ticks, f)
	end
	-- (from t0 to t1 on the ride's own clock, once: then it is off the list)
	K.over = function(t0: number, t1: number, f: (number) -> ())
		local function step(t: number)
			if t >= t0 then
				f(math.clamp((t - t0) / math.max(0.01, t1 - t0), 0, 1))
				if t >= t1 then
					local k = table.find(g.ticks, step)
					if k then
						g.ticks[k] = function() end
					end
				end
			end
		end
		table.insert(g.ticks, step)
	end
	g.K = K
	Film.around(K, g.keel)
	going = g
	g.conn = RunService.Heartbeat:Connect(function()
		if going == g then
			local fine = pcall(Ride.step, os.clock() - g.t0)
			if not fine then
				Ride.stop()
			end
		end
	end)
	local S = client("WorldSfx")
	pcall(function()
		S.play("aquatic.water", g.keel, { volume = 0.5 })
	end)
end

-- a life ring on its rope, from a hand to somebody in the water
local function ring(d: any)
	local g = going
	local raft = d.raft
	if not (g and typeof(raft) == "Instance" and raft.Parent) then
		return
	end
	local thrower = Players:GetPlayerByUserId(tonumber(d.from) or 0)
	local root = thrower and thrower.Character and thrower.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local base = (raft :: any).PrimaryPart
	if not (root and base) then
		return
	end
	local parts = {}
	for i = 1, 8 do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = "Ring", true, false, false, false, false
		p.Size, p.Material = V(0.95, 0.5, 0.5), M.SmoothPlastic
		p.Color = if i % 2 == 0 then rgb(246, 246, 240) else rgb(240, 112, 48) -- art: a life ring
		p.Shape = Enum.PartType.Cylinder
		p.Parent = g.folder
		parts[i] = p
	end
	local rope = Instance.new("Part")
	rope.Name, rope.Anchored, rope.CanCollide, rope.CanTouch, rope.CanQuery, rope.CastShadow = "Rope", true, false, false, false, false
	rope.Material, rope.Color, rope.Shape = M.Fabric, rgb(226, 210, 176), Enum.PartType.Cylinder -- art: rope
	rope.Parent = g.folder
	local t0 = os.clock()
	local hand = (root :: BasePart).CFrame.Position + V(0, 1.4, 0)
	local function step(): boolean
		local t = os.clock() - t0
		local to = base.Parent and base.CFrame.Position + V(0, 0.7, 0) or hand
		local k = math.clamp(t / 0.55, 0, 1)
		local at = hand:Lerp(to, k) + V(0, 5 * math.sin(k * math.pi), 0)
		local lean = CFrame.lookAt(at, at + (to - hand).Unit) * A(math.rad(70) * (1 - k), t * 7 * (1 - k), 0)
		for i, p in parts do
			local a = i / 8 * math.pi * 2
			p.CFrame = lean * A(0, a, 0) * F(0, 0, -1.05)
		end
		local mid = (hand + at) / 2 - V(0, 0.6 * (1 - k), 0)
		rope.Size = V(math.max(0.2, (at - hand).Magnitude), 0.12, 0.12)
		rope.CFrame = CFrame.lookAt(mid, at) * A(0, math.pi / 2, 0)
		local e = entry(g, raft)
		if k >= 1 and e and not e.caught then
			e.caught, e.held = os.clock() - g.t0, e.at or base.CFrame.Position
		end
		return t < 1.6 and base.Parent ~= nil and going == g
	end
	step()
	task.spawn(function()
		while true do
			task.wait()
			local ok, more = pcall(step)
			if not ok or not more then
				break
			end
		end
		for _, p in parts do
			p:Destroy()
		end
		rope:Destroy()
	end)
	local S = client("WorldSfx")
	pcall(function()
		S.play("move.whoosh", hand, { volume = 0.7 })
	end)
	task.delay(0.55, function()
		pcall(function()
			S.play("aquatic.water", base.CFrame.Position, { volume = 0.8 })
		end)
	end)
end

-- something the mountain threw: seen coming, down on deck with a thud. And a fire put out: steam, a hiss
local function stone(d: any)
	local g, Film = going, client("JejuFilm")
	local at = d.stone and V(d.stone.at[1], d.stone.at[2], d.stone.at[3])
	if not (g and g.K and at and Film) then
		return
	end
	local fly = math.clamp(tonumber(d.stone.fly) or 1, 0.4, 3)
	local t0 = os.clock() - g.t0
	Film.stone(g.K, at + V(-52, 170, -250), at + V(0, 0.6, 0), t0, fly, 1)
	local S, F2 = client("WorldSfx"), client("CombatFx")
	pcall(function()
		S.play("fire.whoosh", at + V(0, 20, -30), { volume = 0.7 })
	end)
	task.delay(fly, function()
		pcall(function()
			S.play("fire.explode", at, { volume = 0.7 })
			F2.shake(0.5)
		end)
	end)
end
local function hiss(at: Vector3)
	local g = going
	if not (g and g.K) then
		return
	end
	local t0 = os.clock() - g.t0
	for i = 1, g.K.many(9, 4) do
		local q = g.K.egg(V(1, 1, 1), F(at), rgb(224, 222, 220), M.SmoothPlastic, 1) -- art: steam
		local a = i * 2.4
		g.K.over(t0 + i * 0.03, t0 + 1.5 + i * 0.04, function(k: number)
			local s = 1.2 + 3.4 * k
			q.Size = V(s, s * 0.8, s)
			q.CFrame = F(at + V(math.cos(a) * 1.8 * k, 0.6 + 6 * k, math.sin(a) * 1.8 * k))
			q.Transparency = 0.35 + 0.65 * k
		end)
	end
	local S = client("WorldSfx")
	pcall(function()
		S.play("fire.sizzle", at, { volume = 0.8 })
	end)
end

-- black for the step ashore. It goes by itself, whatever happens to the rest
local function curtain(d: any)
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	local old = pg:FindFirstChild("IslandCurtain")
	if old then
		old:Destroy()
	end
	local Theme = client("UI", "Theme")
	local C, Fo = (Theme and Theme.colors) or {}, (Theme and Theme.fonts) or {}
	local long = math.clamp(tonumber(d.curtain) or 1.6, 0.6, 4)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "IslandCurtain", true, false, 58
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local black = Instance.new("Frame")
	black.Name, black.Size, black.BorderSizePixel, black.BackgroundTransparency = "Black", UDim2.fromScale(1, 1), 0, 1
	black.BackgroundColor3 = C.bottom or Color3.new(0, 0, 0)
	black.Parent = gui
	local words = {}
	for i, w in { { d.title, 34, Fo.display or Fo.displayMed, C.text }, { d.line, 18, Fo.uiMedium, C.sub } } do
		if type(w[1]) == "string" then
			local l = Instance.new("TextLabel")
			l.Name = if i == 1 then "Title" else "Line"
			l.AnchorPoint, l.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, if i == 1 then -18 else 20)
			l.Size, l.BackgroundTransparency, l.TextTransparency = UDim2.new(0.9, 0, 0, if i == 1 then 44 else 48), 1, 1
			l.Text, l.TextSize, l.TextWrapped = w[1], w[2], true
			l.TextColor3 = w[4] or Color3.new(1, 1, 1)
			if w[3] then
				l.FontFace = w[3]
			end
			l.Parent = black
			table.insert(words, l)
		end
	end
	gui.Parent = pg
	local TS = game:GetService("TweenService")
	local function to(o: any, s: number, props: any)
		pcall(function()
			TS:Create(o, TweenInfo.new(s, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
		end)
	end
	to(black, 0.35, { BackgroundTransparency = 0 })
	for _, l in words do
		to(l, 0.45, { TextTransparency = 0 })
	end
	task.delay(long, function()
		to(black, 0.6, { BackgroundTransparency = 1 })
		for _, l in words do
			to(l, 0.4, { TextTransparency = 1 })
		end
	end)
	task.delay(long + 0.65, function()
		gui:Destroy()
	end)
end

function Ride.fx(d: any)
	if d.sea then
		start(d)
	end
	if d.ring then
		ring(d.ring)
	end
	if d.stone then
		stone(d)
	end
	-- (a quiet day's race: rings, a clock)
	if type(d.day) == "table" then
		local W = client("IslandDayView")
		if W then
			W.fx(d.day)
		end
		return
	end
	if type(d.hiss) == "table" then
		hiss(V(d.hiss[1], d.hiss[2], d.hiss[3]))
	end
	if d.curtain then
		curtain(d)
	end
	-- (the storm, the cape light, somebody on somebody's back: client/SaltwindWorld. The ash, the lamps, the pony:
	-- client/JejuWorld. The lava: client/LavaWorld. Each starts only where its own island stands)
	for _, name in if d.sea then {} else { "SaltwindWorld", "JejuWorld", "LavaWorld" } do
		local W = client(name)
		if W then
			W.fx(d)
		end
	end
end

return Ride
