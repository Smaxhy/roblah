--[[
	WHAT SALTWIND SHOWS OF ITS STORY (BitLeveling, client; server/HunterLive/IslandActs says it, once, on the
	island's own model, so whoever comes late sees the same):

		Storm = true               rain round your eye, and lightning that finds the glass on the mountain
		Lamp = nil                 the cape light: three flashes, then nothing, over and over
		Lamp = "lit" | "dark"      its two beams go round the island | it is out
		Bell = "rings" | "fallen"  the school's bell swings and rings | it lies in the grass (the server puts it there)
	and what the server sends for the moment:
		SaltwindWorld.fx(d)        d.carry = { model, by }   somebody is on somebody's back (by = nil: set down)
		                           d.crack = { x, y, z }     glass gives way
		                           d.gate = { x, y, z }      the sea gate runs down its chain
		                           d.surge = { left, rise }  the sea is coming back: you hear it first
		                           d.wings = { warn, at }    she is about to beat her wings: the shelters light up
		                           d.gust = { x, z, safe }   the wind is here: (x, z) is the way it goes
		                           d.help = { id, ... }      somebody helps in the queen's fight (client/SaltwindHelps)
	It starts with the first of these, costs nothing off the island, and stops when the island is gone.
	Rain and light are this client's own; no part of it lies in anybody's way.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local World = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LAMP = V(1190, 139.5, 744) -- (the lighthouse on the cape, from the island's middle: server/HunterLive/SaltwindRegions)
local PEAK = V(160, 352, -560)
local WARM = rgb(255, 226, 158) -- art: the lamp in the lighthouse

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function low(): boolean
	local G = client("Graphics")
	return G ~= nil and G.applied == "low"
end
local function sound(name: string, at: any, o: any?)
	local S = client("WorldSfx")
	pcall(function()
		S.play(name, at, o or {})
	end)
end
local function me(): BasePart?
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function island(): any
	for _, c in Workspace:GetChildren() do
		local r = c:FindFirstChild("Island_saltwind")
		if r then
			return r
		end
	end
	return nil
end
local function piece(parent: Instance, name: string, size: Vector3, cf: CFrame): any
	local p = Instance.new("Part")
	p.Name, p.Anchored = name, true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Size, p.CFrame, p.Transparency = size, cf, 1
	p.Parent = parent
	return p
end

local g: any = nil -- what runs now
function World.running(): any -- (tests)
	return g
end
function World.stop()
	local was = g
	g = nil
	if not was then
		return
	end
	pcall(function()
		was.conn:Disconnect()
	end)
	if was.rainBed then
		pcall(function()
			was.rainBed:stop(1.2)
		end)
	end
	for _, c in was.carried do
		c.over = true
	end
	if was.push then
		pcall(function()
			was.push.lv:Destroy()
		end)
	end
	pcall(function()
		client("SaltwindHelps").clear(was)
	end)
	pcall(function()
		was.folder:Destroy()
	end)
end

-- ── the storm ──
local function setRain(on: boolean)
	if on and not g.rain then
		local p = piece(g.folder, "IsleRain", V(150, 1, 150), F(0, 0, 0))
		local e = Instance.new("ParticleEmitter")
		e.Name, e.Texture = "Rain", "rbxasset://textures/particles/sparkles_main.dds"
		e.Rate, e.Lifetime, e.Speed = if low() then 260 else 720, NumberRange.new(0.6, 0.85), NumberRange.new(118, 140)
		e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Bottom, Vector2.new(4, 4)
		e.Size, e.Squash, e.Orientation = NumberSequence.new(0.2), NumberSequence.new(-3), Enum.ParticleOrientation.VelocityParallel
		e.Color, e.Transparency = ColorSequence.new(rgb(198, 212, 226)), NumberSequence.new(0.38) -- art: silver rain
		e.LightEmission, e.LightInfluence = 0, 1
		e.Parent = p
		g.rain = p
		local S = client("WorldSfx")
		pcall(function()
			g.rainBed = S.bed("amb.rain", { volume = 0.8 })
		end)
		g.boltAt = 2.5
	elseif not on and g.rain then
		g.rain:Destroy()
		g.rain = nil
		if g.rainBed then
			pcall(function()
				g.rainBed:stop(2.5)
			end)
			g.rainBed = nil
		end
	end
end
-- lightning: out of the cloud into one of the glass spires round the crater; the thunder after it, as far off as it is
local function bolt(t: number, eye: Vector3)
	local Pieces = client("FxPieces")
	local n = math.floor(t * 7.3)
	local a = n * 2.399
	local to = g.origin + PEAK + V(math.cos(a) * 104, -34 + (n % 3) * 16, math.sin(a) * 104)
	local from = to + V(math.sin(a * 3) * 150, 330, math.cos(a * 2) * 150)
	pcall(function()
		local P = Pieces.look({ at = to, dir = V(0, -1, 0), hue = rgb(176, 232, 226), tier = 6, floor = to.Y - 40 }) -- art: storm light through glass
		local last = from
		local steps = if P.low then 5 else 9
		for i = 1, steps do
			local k = i / steps
			local s = math.sin(i * 12.9 + n * 78.2) * 34 * (1 - k)
			local q = from:Lerp(to, k) + V(s, 0, math.cos(i * 7.1 + n) * 30 * (1 - k))
			Pieces.line(P, last, q, 3.6 - 2 * k, 3.4 - 2 * k, 0.42, { t0 = i * 0.012, color = P.hot, bright = 7 })
			if i % 3 == 0 and not P.low then
				Pieces.line(P, q, q + V(s * 1.6 + 26, -46, 30 * math.cos(n + i)), 1.4, 0.1, 0.3, { t0 = i * 0.012, color = P.hue, bright = 5 })
			end
			last = q
		end
	end)
	local far = (to - eye).Magnitude
	local P2 = client("PostFx")
	if far < 1500 and P2 then
		pcall(P2.kick, "hit", rgb(210, 240, 240)) -- art: the flash of it
	end
	task.delay(math.clamp(far / 900, 0.15, 2.2), function()
		if g then
			sound("amb.thunder", nil, { volume = math.clamp(1.15 - far / 1900, 0.25, 1) })
		end
	end)
end

-- ── the cape light ──
local function lamp(): any
	if g.lamp then
		return g.lamp
	end
	local at = F(g.origin + LAMP)
	local host = piece(g.folder, "CapeLight", V(0.4, 0.4, 0.4), at)
	local L: any = { host = host, at = at, beams = {} }
	for s = -1, 1, 2 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.CFrame, a1.CFrame = F(0, 0, -5 * s), F(0, -26, -620 * s)
		a0.Parent, a1.Parent = host, host
		local b = Instance.new("Beam")
		b.Name = "LampBeam"
		b.Attachment0, b.Attachment1, b.FaceCamera = a0, a1, true
		b.Width0, b.Width1, b.Segments = 5, 74, 1
		b.Color = ColorSequence.new(WARM)
		b.LightEmission, b.LightInfluence = 0.85, 0
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.25, 0.68), NumberSequenceKeypoint.new(1, 1) })
		b.Enabled = false
		b.Parent = host
		table.insert(L.beams, b)
	end
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Enabled = WARM, 60, 3, false
	glow.Parent = host
	L.glow = glow
	-- (what is seen of it from the other side of the island: a star of light, never a ball)
	local bb = Instance.new("BillboardGui")
	bb.Name, bb.Size, bb.AlwaysOnTop, bb.LightInfluence, bb.MaxDistance, bb.Enabled = "LampStar", UDim2.fromScale(46, 46), false, 0, 4000, false
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency, img.Size = 1, UDim2.fromScale(1, 1)
	img.Image, img.ImageColor3 = "rbxasset://textures/particles/sparkles_main.dds", WARM
	img.Parent = bb
	bb.Parent = host
	L.star = bb
	g.lamp = L
	return L
end
local function stepLamp(t: number)
	local state = g.root:GetAttribute("Lamp")
	local L = lamp()
	local on = state == "lit"
	if state == nil then
		-- (Tilda's grandpa, by hand: three flashes, then nothing)
		local k = t % 15
		on = k < 3 and k % 1 < 0.42
	end
	-- (also when it is lit for good in the middle of one of his flashes)
	if on ~= L.on or state ~= L.seen then
		L.on, L.seen = on, state
		for _, b in L.beams do
			b.Enabled = on and state == "lit"
		end
		L.glow.Enabled = on
		L.star.Enabled = on
	end
	if state == "lit" then
		L.host.CFrame = L.at * A(0, t * 0.42, 0)
	end
	-- (the lamp itself, where the island's own is loaded)
	if state ~= L.state or (t - (L.look or -9)) > 3 then
		L.look, L.state = t, state
		local cape = g.root:FindFirstChild("Cape")
		local room = cape and cape:FindFirstChild("LampRoom", true)
		if room and state then
			pcall(function()
				room.Material = if state == "lit" then Enum.Material.Neon else Enum.Material.Glass
				room.Color = if state == "lit" then WARM else rgb(52, 58, 66) -- art: a lamp that is out
			end)
		end
	end
end

-- ── the school's bell ──
local function ring()
	local town = g.root:FindFirstChild("Town")
	local bell = town and town:FindFirstChild("Bell", true)
	local at = g.origin + V(-124, 76, 368)
	for k = 0, 2 do
		task.delay(k * 1.5, function()
			if g then
				sound("bell.ring", at, { volume = 1 })
			end
		end)
	end
	if bell and not g.swing then
		g.swing = { bell = bell, rest = bell.CFrame, t0 = os.clock() }
	end
end
local function stepBell(t: number)
	local state = g.root:GetAttribute("Bell")
	if state ~= g.bell then
		local first = g.bell == nil
		g.bell = state
		if state == "rings" then
			ring()
			g.bellNext = t + 150
		elseif state == "fallen" and not first then
			sound("cine.gong", g.origin + V(-113, 26, 374), { volume = 0.8, pitch = 0.6 })
		end
	elseif state == "rings" and t > (g.bellNext or math.huge) then
		g.bellNext = t + 150
		ring()
	end
	local s = g.swing
	if s then
		local k = (os.clock() - s.t0) / 6
		if k >= 1 or not s.bell.Parent or g.root:GetAttribute("Bell") ~= "rings" then
			g.swing = nil
			if s.bell.Parent and g.root:GetAttribute("Bell") == "rings" then
				s.bell.CFrame = s.rest
			end
		else
			local up = s.rest.Position + V(0, 3.4, 0)
			s.bell.CFrame = F(up) * A(0.62 * math.sin(k * math.pi * 8) * (1 - k), 0, 0) * F(-up) * s.rest
		end
	end
end

-- ── the wind out of the mountain ──
-- she is about to beat her wings: a hum that climbs. Behind each wax wall near you light runs together on the
-- ground, a lamp wakes there, and a word hangs over it
local HIDE = rgb(129, 233, 225) -- art: where the wind can't reach you
local function shelters(d: any)
	local root = me()
	local warn = math.clamp(tonumber(d.warn) or 2.6, 0.5, 6)
	g.lee = { t0 = os.clock(), warn = warn, lamps = {}, signs = {} }
	local Theme = nil
	pcall(function()
		Theme = require((script.Parent :: any).UI.Theme)
	end)
	local Pieces = client("FxPieces")
	local near = {}
	for _, q in if root and type(d.at) == "table" then d.at else {} do
		if type(q) == "table" and tonumber(q[1]) and tonumber(q[2]) and tonumber(q[3]) then
			local at = V(q[1], q[2], q[3])
			local far = (at - root.CFrame.Position).Magnitude
			if far < 130 and #near < 12 then
				table.insert(near, { at = at, d = far })
			end
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	for i, q in near do
		local at = q.at
		pcall(function()
			local P = Pieces.look({ at = at, dir = V(0, 0, 1), hue = HIDE, tier = 2, floor = at.Y })
			-- (the two nearest twice as thick: that is where you go)
			for j = 0, math.ceil(warn / (if i <= 2 then 0.36 else 0.72)) - 1 do
				Pieces.ring(P, at, 4.2, { inward = true, t0 = j * (if i <= 2 then 0.36 else 0.72), life = 0.62 })
			end
		end)
		local lamp = Instance.new("PointLight")
		lamp.Name, lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows = "LeeLamp", HIDE, 15, 0, false
		local spot = piece(g.folder, "LeeSpot", V(0.2, 0.2, 0.2), F(at + V(0, 3, 0)))
		lamp.Parent = spot
		table.insert(g.lee.lamps, lamp)
		local bb = Instance.new("BillboardGui")
		bb.Name, bb.Size, bb.AlwaysOnTop, bb.LightInfluence, bb.MaxDistance = "LeeSign", UDim2.fromOffset(140, 40), true, 0, 140
		bb.StudsOffsetWorldSpace = V(0, 4, 0)
		bb.Adornee = spot
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.Size, l.Text = 1, UDim2.fromScale(1, 1), "HIDE HERE"
		if Theme then
			l.TextColor3, l.FontFace, l.TextSize = Theme.colors.text, Theme.fonts.display or Theme.fonts.uiMedium, if i <= 2 then Theme.type.title else Theme.type.body
		end
		l.TextStrokeTransparency = 0.35
		l.Parent = bb
		bb.Parent = g.folder
		table.insert(g.lee.signs, bb)
	end
	for k = 0, 3 do
		task.delay(k * warn / 4, function()
			sound("insect.buzz", nil, { volume = 0.5 + 0.25 * k, pitch = 0.42 + 0.14 * k })
		end)
	end
	sound("earth.rumble", nil, { volume = 0.5, pitch = 0.7 })
end
local function endLee()
	local L = g and g.lee
	if not L then
		return
	end
	g.lee = nil
	for _, l in L.lamps do
		if l.Parent then
			l.Parent:Destroy()
		end
	end
	for _, s in L.signs do
		s:Destroy()
	end
end
local function stepLee()
	local L = g.lee
	if not L then
		return
	end
	local k = (os.clock() - L.t0) / L.warn
	if k > 1.6 then
		endLee()
		return
	end
	-- (faster and faster until it comes)
	local beat = 0.5 + 0.5 * math.sin(k * k * 26)
	for _, l in L.lamps do
		l.Brightness = (1.2 + 2.4 * beat) * math.min(1, k * 3)
	end
	for _, s in L.signs do
		s.StudsOffsetWorldSpace = V(0, 4 + 0.6 * math.sin(k * 14), 0)
	end
end
-- it comes: streaks of it past your eye, grit and splinters of glass in it; whoever stands in the open goes with it
local function gust(d: any)
	local dir = V(tonumber(d.x) or 0, 0, tonumber(d.z) or 1)
	dir = if dir.Magnitude > 0.05 then dir.Unit else V(0, 0, 1)
	local root = me()
	local cam = Workspace.CurrentCamera
	local eye = if root then root.CFrame.Position else (cam and cam.CFrame.Position or V(0, 0, 0))
	local side = V(-dir.Z, 0, dir.X)
	local Pieces = client("FxPieces")
	pcall(function()
		local P = Pieces.look({ at = eye, dir = dir, hue = rgb(150, 226, 220), tier = 3, floor = eye.Y - 3, me = true }) -- art: wind that carries glass
		for i = 1, if P.low then 16 else 44 do
			local a, b, c = (i * 0.618) % 1, (i * 0.414) % 1, (i * 0.732) % 1
			local from = eye + side * (a - 0.5) * 40 + V(0, b * 15 - 3, 0) - dir * (18 + 14 * c)
			local to = from + dir * (24 + 22 * a) + V(0, 1.4 * math.sin(i), 0)
			Pieces.line(P, from, to, 0.06, 0.16 + 0.12 * b, 0.26, { t0 = i / 44 * 1.1, color = if i % 6 == 0 then rgb(255, 206, 130) else P.hot, bright = 2.4, fold = true, soft = true }) -- art: grit that catches the lamps
		end
		Pieces.dust(P, eye - V(0, 2.6, 0) - dir * 8, 9, { n = if P.low then 4 else 10 })
	end)
	sound("amb.wind", nil, { volume = if d.safe then 0.7 else 1.1, pitch = 1.25 })
	sound("cine.whomp", nil, { volume = if d.safe then 0.4 else 0.8, pitch = 0.75 })
	local Fx = client("CombatFx")
	if Fx and Fx.shake then
		pcall(Fx.shake, if d.safe then 0.16 else 0.42)
	end
	if d.safe or not root then
		return
	end
	-- (up the stair with you: a shove, a hop, a stumble. The steering stays yours)
	local ch = root.Parent
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or root.Anchored then
		return
	end
	pcall(function()
		local old = root:FindFirstChild("Gust")
		if old then
			old:Destroy()
		end
		local at = root:FindFirstChild("GustAttachment")
		if not at then
			at = Instance.new("Attachment")
			at.Name, at.Parent = "GustAttachment", root
		end
		pcall(function()
			at.Position = require(game:GetService("ReplicatedStorage").LifeSim.Hunter.Steady).push(root)
		end)
		local lv = Instance.new("LinearVelocity")
		lv.Name, lv.Attachment0, lv.RelativeTo = "Gust", at, Enum.ActuatorRelativeTo.World
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		lv.PrimaryTangentAxis, lv.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
		lv.PlaneVelocity = Vector2.new(dir.X, dir.Z) * 62
		lv.MaxForce = 1e6
		lv.Parent = root
		game:GetService("Debris"):AddItem(lv, 0.55)
		g.push = { lv = lv, dir = dir, untilT = os.clock() + 0.55 }
	end)
	pcall(function()
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = V(v.X, 26, v.Z)
	end)
	local Anim = client("PlayerAnim")
	if Anim and Anim.knockback then
		pcall(Anim.knockback, ch, 1.3)
	end
end
local function stepPush()
	local p = g.push
	if not p then
		return
	end
	local k = (p.untilT - os.clock()) / 0.55
	if k <= 0 or not p.lv.Parent then
		g.push = nil
		pcall(function()
			p.lv:Destroy()
		end)
		return
	end
	pcall(function()
		p.lv.PlaneVelocity = Vector2.new(p.dir.X, p.dir.Z) * (18 + 44 * k)
	end)
end

-- ── somebody on somebody's back ──
local function stepCarried()
	for i = #g.carried, 1, -1 do
		local c = g.carried[i]
		local who = not c.over and Players:GetPlayerByUserId(c.by)
		local root = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		local body = c.model.Parent and c.model.PrimaryPart
		if not root or not body then
			table.remove(g.carried, i)
		else
			body.CFrame = root.CFrame * F(0, 1.05, 1.3)
		end
	end
end

local function step()
	local t = os.clock() - g.t0
	local root = me()
	if t - (g.looked or -9) > 1 then
		g.looked = t
		g.root = island()
		if g.root then
			g.seen = t
		elseif t - (g.seen or 0) > 8 then
			World.stop()
			return
		end
		g.here = root ~= nil and (root.CFrame.Position - g.origin).Magnitude < 2200
	end
	if not g.root or not g.root.Parent then
		return
	end
	stepCarried()
	stepLee()
	stepPush()
	if not g.here then
		setRain(false)
		return
	end
	-- (under a roof, down in the mountain, there is no rain)
	local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position or (root :: BasePart).CFrame.Position
	local storm = g.root:GetAttribute("Storm") == true
	setRain(storm and not World.under(eye))
	if g.rain then
		g.rain.CFrame = F(eye + V(0, 58, 0))
	end
	if storm and t > (g.boltAt or 0) then
		g.boltAt = t + 8 + (math.floor(t) * 7 % 9)
		bolt(t, eye)
	end
	stepLamp(t)
	stepBell(t)
	local Helps = client("SaltwindHelps")
	if Helps then
		Helps.step(g, t)
	end
end
-- (the nest and its hall lie under the mountain's shell)
function World.under(eye: Vector3): boolean
	local p = eye - g.origin
	return p.Z < -236 and p.Z > -900 and p.X > -190 and p.X < 420 and p.Y < 190
end

function World.start()
	if g then
		return
	end
	local root = island()
	if not root then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "SaltwindSky"
	folder:SetAttribute("ClientScene", true)
	folder.Parent = Workspace
	local o = root:GetAttribute("Origin")
	g = { t0 = os.clock(), root = root, folder = folder, origin = if typeof(o) == "Vector3" then o else V(-4800, 0, 2560), carried = {}, seen = 0 }
	g.conn = RunService.RenderStepped:Connect(function()
		local ok, why = pcall(step)
		if not ok then
			warn("[SaltwindWorld] " .. tostring(why))
			World.stop()
		end
	end)
end

function World.fx(d: any)
	World.start()
	if not g then
		return
	end
	if d.carry and typeof(d.carry.model) == "Instance" then
		for _, c in g.carried do
			if c.model == d.carry.model then
				c.over = true
			end
		end
		if d.carry.by then
			table.insert(g.carried, { model = d.carry.model, by = d.carry.by })
		end
	end
	if type(d.crack) == "table" then
		local at = V(d.crack[1], d.crack[2], d.crack[3])
		local Pieces = client("FxPieces")
		pcall(function()
			local P = Pieces.look({ at = at, dir = V(0, 0, -1), hue = rgb(255, 188, 92), tier = 3, floor = at.Y }) -- art: amber glass
			Pieces.sparks(P, at + V(0, 5, 0), 8, { n = 26, spread = 80 })
			Pieces.litter(P, at, 6, {})
			Pieces.dust(P, at, 6, { n = 8 })
			Pieces.ring(P, at + V(0, 0.2, 0), 8)
		end)
		sound("frost.cracks", at + V(0, 4, 0), { volume = 1, pitch = 1.1 })
		sound("cine.shimmer", at + V(0, 4, 0), { volume = 0.35, pitch = 1.3 })
	end
	if type(d.gate) == "table" then
		local at = V(d.gate.x, d.gate.y, d.gate.z)
		for k = 0, 3 do
			task.delay(k * 0.42, function()
				sound("chain.rattle", at, { volume = 1, pitch = 0.7 })
			end)
		end
		task.delay(1.7, function()
			sound("cine.whomp", at, { volume = 0.8, pitch = 0.7 })
		end)
	end
	if type(d.wings) == "table" then
		endLee()
		shelters(d.wings)
	end
	if type(d.gust) == "table" then
		gust(d.gust)
	end
	if type(d.help) == "table" then
		local Helps = client("SaltwindHelps")
		if Helps then
			Helps.show(g, d.help)
		end
	end
	if type(d.surge) == "table" then
		local bay = g.origin + V(-470, -8, 700)
		sound("earth.rumble", bay, { volume = 1, range = 700, pitch = 0.8 })
		task.delay(math.max(0, tonumber(d.surge.left) or 0), function()
			for k = 0, 3 do
				task.delay(k * 2.4, function()
					sound("aquatic.water", bay + V(110 * k - 120, 6, -60), { volume = 1, range = 600, pitch = 0.75 })
				end)
			end
		end)
	end
end

return World
