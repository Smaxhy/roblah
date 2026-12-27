--[[
	WHO COMES TO HELP IN THE QUEEN'S FIGHT, AS YOU SEE IT (BitLeveling, client; the server decides what it does:
	server/HunterLive/IslandLast, and says when; client/SaltwindWorld passes it on and steps this).

		Helps.show(g, d)     d.id = "charges" { from, at = { points }, fly }     a tin with a fuse for each of her guard
		                     "light"  { model, seconds }                        the cape light, down the crater, into her eyes
		                     "bell"   { who = { models } }                      the school's bell; some of her drones go to it
		                     "crack"  { model, seconds, from }                  Miss Maud's hand bell; her glass is cracked
		Helps.step(g, t)     every frame, while the island is there: the lamps on their strings (the island's own
		                     attribute Lanterns), and whatever of the above still runs
		Helps.clear(g)
	g is SaltwindWorld's: { root, folder, origin }. All of it is this client's own, nothing of it can be touched.
]]
local Workspace = game:GetService("Workspace")

local Helps = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local UP = V(0, 1, 0)
local VENT = V(170, 0, -562) -- (the crater's mouth, over the hall: server/HunterLive/SaltwindIsland, vent)
local ROOF, FLOOR = 116, 10
local WARM = rgb(255, 220, 150) -- art: the lamp in the lighthouse
local PAPER = rgb(255, 188, 106) -- art: a paper lamp with a candle in it
local GLASS = rgb(129, 233, 225) -- art: her glass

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
local function shake(k: number)
	local Fx = client("CombatFx")
	pcall(function()
		Fx.shake(k)
	end)
end
local function point(q: any): Vector3?
	return if type(q) == "table" and tonumber(q[1]) and tonumber(q[2]) and tonumber(q[3]) then V(q[1], q[2], q[3]) else nil
end
local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, clear: number?, shape: Enum.PartType?): any
	local p = Instance.new("Part")
	p.Name, p.Anchored = name, true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, cf, color, mat, clear or 0
	p.Parent = parent
	return p
end
local function middle(m: any): Vector3?
	local root = typeof(m) == "Instance" and m.Parent and m.PrimaryPart
	return root and root.CFrame.Position or nil
end
local function run(g: any, seconds: number, f: (number, number) -> (), done: (() -> ())?)
	g.helps = g.helps or {}
	table.insert(g.helps, { t0 = os.clock(), long = seconds, f = f, done = done })
end

local SHOW: { [string]: (any, any) -> () } = {}

-- a tin on an arc, its fuse spitting; where it lands it goes off in salt and broken glass
function SHOW.charges(g: any, d: any)
	local Pieces = client("FxPieces")
	local from = point(d.from) or (g.origin + V(99, 17, -619))
	local fly = math.clamp(tonumber(d.fly) or 1.1, 0.4, 3)
	local ats = {}
	for _, q in type(d.at) == "table" and d.at or {} do
		local at = point(q)
		if at and #ats < 8 then
			table.insert(ats, at)
		end
	end
	sound("cine.zoom", from, { volume = 0.5, pitch = 1.3 })
	for i, at in ats do
		local late = (i - 1) * 0.07
		local tin = part(g.folder, "Charge", V(1.5, 1.1, 1.1), F(from), rgb(176, 66, 48), Enum.Material.Metal, 0, Enum.PartType.Cylinder) -- art: a red tin
		local band = part(g.folder, "ChargeBand", V(0.4, 1.2, 1.2), F(from), rgb(236, 222, 190), Enum.Material.SmoothPlastic, 0, Enum.PartType.Cylinder) -- art: its paper band
		local to = V(at.X, g.origin.Y + FLOOR + 1, at.Z)
		local P = nil
		pcall(function()
			P = Pieces.look({ at = to, dir = UP, hue = rgb(255, 170, 84), tier = 4, floor = g.origin.Y + FLOOR }) -- art: fire in salt
			Pieces.tail(P, function(t: number)
				local k = math.clamp(t / fly, 0, 1)
				return from:Lerp(to, k) + UP * (26 * math.sin(k * math.pi) + 0.9)
			end, fly, { w = 0.5, lag = 0.12, t0 = late, color = rgb(255, 214, 140) }) -- art: the fuse
		end)
		run(g, fly + late, function(t: number)
			local k = math.clamp((t - late) / fly, 0, 1)
			local p = from:Lerp(to, k) + UP * 26 * math.sin(k * math.pi)
			local cf = F(p) * A(k * 9 + i, k * 5, k * 13)
			tin.CFrame, band.CFrame = cf, cf
		end, function()
			tin:Destroy()
			band:Destroy()
			pcall(function()
				Pieces.blow(P, to, 4, {})
				Pieces.litter(P, to, 8, {})
			end)
			sound("cine.boom", to, { volume = 0.8, pitch = 1 + i * 0.05, range = 400 })
			shake(0.3)
		end)
	end
end

-- the great light of the cape falls through the crater onto her, and stays on her as long as it can
function SHOW.light(g: any, d: any)
	local seconds = math.clamp(tonumber(d.seconds) or 3, 0.5, 8)
	local top = g.origin + V(VENT.X, ROOF + 10, VENT.Z)
	local host = part(g.folder, "FallingLight", V(0.4, 0.4, 0.4), F(top), WARM, Enum.Material.SmoothPlastic, 1)
	local foot = part(g.folder, "FallingFoot", V(0.4, 0.4, 0.4), F(top - UP * 90), WARM, Enum.Material.SmoothPlastic, 1)
	local beams = {}
	for i = 1, if low() then 1 else 3 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = host, foot
		local b = Instance.new("Beam")
		b.Name = "LightShaft"
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, 1
		b.Width0, b.Width1 = 9 - 2 * i, 52 - 13 * i
		b.Color = ColorSequence.new(WARM:Lerp(rgb(255, 255, 255), 0.2 * i)) -- art: the light itself
		b.LightEmission, b.LightInfluence = 0.9, 0
		b.Parent = host
		beams[i] = b
	end
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = WARM, 58, 0
	glow.Parent = foot
	local Pieces = client("FxPieces")
	sound("cine.shimmer", top - UP * 60, { volume = 1, pitch = 0.8, range = 500 })
	sound("cine.gong", top - UP * 60, { volume = 0.6, pitch = 1.3, range = 500 })
	local last = -1
	run(g, seconds + 0.6, function(t: number)
		local at = middle(d.model) or (g.origin + V(220, FLOOR + 14, -602))
		foot.CFrame = F(V(at.X, g.origin.Y + FLOOR + 0.6, at.Z))
		local k = math.clamp(t / 0.18, 0, 1) * math.clamp((seconds + 0.6 - t) / 0.6, 0, 1)
		local flick = 0.94 + 0.06 * math.sin(t * 31)
		for i, b in beams do
			local clear = 1 - (0.2 + 0.16 * i) * k * flick
			b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(0.8, math.min(1, clear + 0.12)), NumberSequenceKeypoint.new(1, 1) })
		end
		glow.Brightness = 5 * k * flick
		-- (dust goes up in it, and light runs out from under her)
		if t - last > 0.55 and t < seconds then
			last = t
			pcall(function()
				local P = Pieces.look({ at = foot.CFrame.Position, dir = UP, hue = WARM, tier = 4, floor = g.origin.Y + FLOOR })
				Pieces.ring(P, foot.CFrame.Position, 13)
				Pieces.sparks(P, foot.CFrame.Position + UP * 2, 12, { n = if P.low then 6 else 16, spread = 70 })
			end)
		end
	end, function()
		host:Destroy()
		foot:Destroy()
	end)
end

-- it is a long way off, and it comes down through the crater all the same. Some of the drones lift their heads
function SHOW.bell(g: any, d: any)
	local vent = g.origin + V(VENT.X, ROOF, VENT.Z)
	for k = 0, 3 do
		task.delay(k * 1.15, function()
			if g.folder.Parent then
				sound("bell.ring", vent - UP * 40, { volume = 1 - 0.15 * k, range = 600 })
			end
		end)
	end
	local flock = {}
	for i, m in type(d.who) == "table" and d.who or {} do
		if typeof(m) == "Instance" and i <= 10 then
			local ok, from = pcall(function()
				return m:GetPivot()
			end)
			if ok then
				table.insert(flock, { m = m, from = from, a = i * 2.4, late = 0.35 + i * 0.12 })
			end
		end
	end
	run(g, 2.7, function(t: number)
		for _, q in flock do
			local k = math.clamp((t - q.late) / 2.1, 0, 1)
			if q.m.Parent and k > 0 then
				-- (up off the ground, a turn round the shaft of daylight, and out)
				local e = k * k * (3 - 2 * k)
				local p0 = q.from.Position
				local r = V(p0.X - vent.X, 0, p0.Z - vent.Z).Magnitude
				local a = math.atan2(p0.Z - vent.Z, p0.X - vent.X) + e * 3.4
				local rr = r * (1 - e) + 12 * e
				local p = V(vent.X + math.cos(a) * rr, p0.Y + (vent.Y + 40 - p0.Y) * k * k, vent.Z + math.sin(a) * rr)
				local ahead = V(-math.sin(a), 0.7 * k, math.cos(a))
				pcall(function()
					q.m:PivotTo(CFrame.lookAt(p, p + ahead) * A(0.2, 0, -0.5 * e))
				end)
			end
		end
	end)
end

-- a hand bell, rung once. It goes through the hall, and through her
function SHOW.crack(g: any, d: any)
	local Pieces = client("FxPieces")
	local seconds = math.clamp(tonumber(d.seconds) or 6, 1, 12)
	local from = point(d.from)
	local hit = 0.4
	if from then
		sound("bell.chime", from, { volume = 1, range = 500 })
		pcall(function()
			local P = Pieces.look({ at = from, dir = UP, hue = GLASS, tier = 3, floor = g.origin.Y + FLOOR })
			for i = 0, 3 do
				Pieces.ring(P, from, 5 + i * 4, { up = true, t0 = i * 0.09 })
			end
			local at = middle(d.model)
			if at then
				Pieces.wave(P, from - UP * 3, V(at.X - from.X, 0, at.Z - from.Z).Unit, (at - from).Magnitude, 9, {})
			end
		end)
	end
	local lines, next_ = 0, hit
	run(g, seconds, function(t: number)
		if t < next_ then
			return
		end
		local at = middle(d.model)
		if not at then
			return
		end
		local first = lines == 0
		lines += 1
		next_ = t + (if first then 0.5 else 0.75)
		pcall(function()
			local P = Pieces.look({ at = at, dir = UP, hue = GLASS, tier = 5, floor = g.origin.Y + FLOOR })
			local body = d.model.PrimaryPart
			-- (her middle is a box as long as she is; head, wings and legs stand out of it)
			local half = V(math.max(3, body.Size.X / 2), math.max(3, body.Size.Y / 2), math.max(3, body.Size.Z / 2))
			local r = half.Z
			-- (light through the breaks, on the side of her that you see: down from her crown, over the front of her)
			local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position or at + V(0, 0, 40)
			local to = eye - at
			to = if to.Magnitude > 1 then to.Unit else V(0, 0, 1)
			local flat = V(-to.Z, 0, to.X)
			local side = if flat.Magnitude > 0.1 then flat.Unit else V(1, 0, 0)
			local function reach(way: Vector3): number
				local l = body.CFrame:VectorToObjectSpace(way)
				return math.sqrt((l.X * half.X) ^ 2 + (l.Y * half.Y) ^ 2 + (l.Z * half.Z) ^ 2)
			end
			local face, wide, tall = at + to * (reach(to) * 1.35 + 4), math.max(5, reach(side) * 1.05), half.Y
			local light = GLASS:Lerp(rgb(255, 255, 255), 0.35)
			local n = if P.low then 3 elseif first then 6 else 3
			for i = 1, n do
				local u = ((i - 0.5) / n * 2 - 1) * 0.85 + 0.15 * math.sin(lines * 2.1 + i * 1.7)
				local top = face + side * (u * wide * 0.35) + UP * tall * (1.15 - 0.5 * math.abs(u) - 0.3 * ((i * 0.61) % 1))
				local bottom = face + side * (wide * (u + 0.35 * math.sin(i * 2.4 + lines))) - UP * tall * (0.7 * ((i * 0.37 + lines * 0.21) % 1) - 0.1)
				Pieces.bolt(P, top, bottom, { w = if first then 0.3 else 0.22, life = if first then 0.75 else 0.5, color = light, bright = 5, t0 = i * 0.02 })
			end
			if first then
				Pieces.sparks(P, at, r * 1.6, { n = if P.low then 14 else 44, spread = 90 })
				Pieces.litter(P, at, r * 1.4, {})
				Pieces.ring(P, V(at.X, g.origin.Y + FLOOR, at.Z), r * 1.8)
			end
		end)
		if first then
			sound("frost.shatter", at, { volume = 1, range = 500 })
			sound("frost.cracks", at, { volume = 1, range = 500, pitch = 0.8 })
			shake(0.45)
			local Post = client("PostFx")
			pcall(function()
				Post.kick("hit", GLASS)
			end)
		else
			sound("frost.cracks", at, { volume = 0.45, pitch = 1.1 })
		end
	end)
end

function Helps.show(g: any, d: any)
	local f = type(d) == "table" and SHOW[d.id]
	if f then
		pcall(f, g, d)
	end
end

-- ── the lamps ──
local function lamps(g: any): any
	local L = { t0 = os.clock(), list = {} }
	for i = 1, if low() then 5 else 11 do
		local a = i * 2.4
		local r = 7 + 27 * ((i * 0.618) % 1)
		local top = g.origin + V(VENT.X + math.cos(a) * r * 0.7, ROOF, VENT.Z + math.sin(a) * r * 0.7)
		local hang = FLOOR + 24 + 19 * ((i * 0.382) % 1)
		local q: any = { at = V(top.X + math.cos(a) * r * 0.3, 0, top.Z + math.sin(a) * r * 0.3), top = top, y = g.origin.Y + hang, late = i * 0.28, a = a }
		q.string = part(g.folder, "LampString", V(0.12, 4, 0.12), F(top), rgb(96, 80, 64), Enum.Material.Fabric) -- art: string
		q.paper = part(g.folder, "PaperLamp", V(2.5, 3.1, 2.5), F(top), PAPER, Enum.Material.Neon, 0.12, Enum.PartType.Ball)
		q.cap = part(g.folder, "LampCap", V(0.3, 1.3, 1.3), F(top), rgb(74, 52, 40), Enum.Material.Wood, 0, Enum.PartType.Cylinder) -- art: its lid
		q.foot = part(g.folder, "LampCap", V(0.3, 1.1, 1.1), F(top), rgb(74, 52, 40), Enum.Material.Wood, 0, Enum.PartType.Cylinder) -- art: and its foot
		if i % 3 == 1 then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = PAPER, 40, 1.5, false
			l.Parent = q.paper
		end
		L.list[i] = q
	end
	sound("bell.chime", g.origin + V(VENT.X, 70, VENT.Z), { volume = 0.5, pitch = 1.4, range = 400 })
	return L
end
local function stepLamps(g: any)
	local L = g.lamps
	local t = os.clock() - L.t0
	for _, q in L.list do
		local k = math.clamp((t - q.late) / 4.5, 0, 1)
		local e = 1 - (1 - k) ^ 3
		local y = q.top.Y + (q.y - q.top.Y) * e
		local s = (1 - 0.75 * e) * 0.12 + 0.025
		local p = V(q.top.X + (q.at.X - q.top.X) * e + math.sin(t * 0.9 + q.a) * (q.top.Y - y) * s, y, q.top.Z + (q.at.Z - q.top.Z) * e + math.cos(t * 0.7 + q.a * 2) * (q.top.Y - y) * s)
		local d = q.top - p
		if d.Magnitude > 0.5 then
			local way = CFrame.lookAt(p, q.top, V(1, 0, 0))
			q.string.Size = V(0.12, 0.12, d.Magnitude - 1.5)
			q.string.CFrame = way * F(0, 0, -(d.Magnitude + 1.5) / 2)
			local up = way * A(-math.pi / 2, 0, 0)
			q.paper.CFrame = up
			q.cap.CFrame = up * F(0, 1.5, 0) * A(0, 0, math.pi / 2)
			q.foot.CFrame = up * F(0, -1.5, 0) * A(0, 0, math.pi / 2)
		end
	end
end

function Helps.step(g: any, _t: number)
	for i = #(g.helps or {}), 1, -1 do
		local h = g.helps[i]
		local t = os.clock() - h.t0
		local ok = pcall(h.f, math.min(t, h.long), t / h.long)
		if t >= h.long or not ok then
			table.remove(g.helps, i)
			if h.done then
				pcall(h.done)
			end
		end
	end
	local want = g.root:GetAttribute("Lanterns") == true
	local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position
	local here = eye ~= nil and (eye - (g.origin + V(188, 20, -570))).Magnitude < 420
	if want and here then
		g.lamps = g.lamps or lamps(g)
		stepLamps(g)
	elseif g.lamps then
		for _, q in g.lamps.list do
			q.string:Destroy()
			q.paper:Destroy()
			q.cap:Destroy()
			q.foot:Destroy()
		end
		g.lamps = nil
	end
end

function Helps.clear(g: any)
	for _, h in g.helps or {} do
		if h.done then
			pcall(h.done)
		end
	end
	g.helps, g.lamps = nil, nil -- (their parts lie in g.folder: SaltwindWorld takes it down)
end

return Helps
