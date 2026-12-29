--[[
	WHAT JEJU SHOWS OF ITS STORY (BitLeveling, client; client/SaltwindWorld is its sister, and client/SaltwindRide
	passes on to both what the server sends). The server says how things stand on the island's own model, so
	whoever comes late sees the same:

		Grey = true        the ash hangs over everything (server/HunterLive/IslandGrey): soft smoke drifts past your
		                   eye, flakes come down, and everybody who is out in it carries a little lamp
		"Pony"             a part of the island: where Cloud is. What he looks like is made here, and he walks
		Lost = true        on one of the people in Workspace.LiveNPCs: their lamp, that blinks
		"Sixth"            a part of the island: where the sixth grandfather stands, and State = "sleeps" | "wakes" | "walks"
		                   | "waits" | "holds" | "stands" | "grips" (server/HunterLive/IslandSixth). He is made here, and walks here
	and for the moment:
		JejuWorld.fx(d)    d.hand = { model, by }    somebody has taken their hand (by = nil: let go). Between the
		                   two hang small lights, gold, and red when they are about to lose you
		d.fire = { from, to, warn, speed, stops }    fire comes down the crater stair, told `warn` seconds before
		d.burnt = { x, z }                           it has thrown you aside
		d.help = { id, ... }                         somebody helps in the drake's fight (client/JejuHelps)
	It starts with the first message, costs nothing off the island, and stops when the island is gone.
	All of it is this client's own, and nothing of it can be touched.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local World = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local sin = math.sin
local GOLD, IRON, ASH, FEAR = rgb(255, 208, 126), rgb(58, 54, 60), rgb(150, 142, 140), rgb(255, 92, 70) -- art: a lamp, its iron, the ash, a lamp you are about to lose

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
local function island(): any
	for _, c in Workspace:GetChildren() do
		local r = c:FindFirstChild("Island_jeju")
		if r then
			return r
		end
	end
	return nil
end
local function rootOf(player: any): any
	local ch = player and player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

local g: any = nil
function World.running(): any -- (tests)
	return g
end
local function piece(size: Vector3, color: Color3, material: any?, clear: number?): BasePart
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, F(0, -900, 0), color, material or Enum.Material.SmoothPlastic, clear or 0
	p.Parent = g.folder
	return p
end
local function egg(size: Vector3, cf: CFrame, color: Color3, material: any?, clear: number?): BasePart
	local p = piece(size, color, material, clear)
	p.CFrame = cf
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

-- ── a lamp in somebody's hand ──
local function lantern(bright: boolean): any
	local L: any = { parts = {} }
	local function add(size: Vector3, off: CFrame, color: Color3, material: any?)
		table.insert(L.parts, { p = egg(size, F(0, -900, 0), color, material), off = off })
	end
	add(V(0.62, 0.82, 0.62), F(0, 0, 0), GOLD, Enum.Material.Neon)
	add(V(0.78, 0.22, 0.78), F(0, -0.45, 0), IRON, Enum.Material.Metal)
	add(V(0.7, 0.3, 0.7), F(0, 0.46, 0), IRON, Enum.Material.Metal)
	add(V(0.12, 0.5, 0.36), F(0, 0.78, 0), IRON, Enum.Material.Metal)
	L.parts[1].p.Name = "LampGlow"
	if bright then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = GOLD, 24, 1.4, false
		l.Parent = L.parts[1].p
		L.light = l
	end
	function L.put(cf: CFrame, k: number)
		for _, q in L.parts do
			q.p.CFrame = cf * q.off
		end
		L.parts[1].p.Transparency = 1 - k
		if L.light then
			L.light.Brightness = 1.4 * k
		end
	end
	function L.clear()
		for _, q in L.parts do
			q.p:Destroy()
		end
	end
	return L
end
local function stepLamps(t: number, grey: boolean)
	-- (who carries one now: everybody who is out in it, and who waits)
	local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position or g.origin
	if t - (g.lampsAt or -9) > 0.6 then
		g.lampsAt = t
		local want: { [any]: any } = {}
		local n = 0
		-- (and, in the drake's fight, whoever stands on the edge of the crater with theirs: IslandLast)
		local rim = g.root:GetAttribute("Rim") == true
		if grey then
			for _, p in Players:GetPlayers() do
				local r = rootOf(p)
				if r and (r.CFrame.Position - g.origin).Magnitude < 1700 then
					want[p] = { root = r, mine = true }
				end
			end
		end
		if grey or rim then
			local folk = Workspace:FindFirstChild("LiveNPCs")
			for _, m in if folk then folk:GetChildren() else {} do
				local r = m:GetAttribute("Lost") == true and m:FindFirstChild("HumanoidRootPart")
				if r then
					want[m] = { root = r }
				end
			end
		end
		for who, L in g.lamps do
			if not want[who] then
				L.clear()
				if L.halo then
					L.halo.host:Destroy()
				end
				g.lamps[who] = nil
			elseif L.light then
				n += 1
			end
		end
		for who, q in want do
			if g.lamps[who] then
				g.lamps[who].root = q.root
			elseif (q.root.CFrame.Position - eye).Magnitude < 500 then
				-- (six of them throw light, the others only glow)
				local L = lantern(n < (if low() then 2 else 6))
				n += if L.light then 1 else 0
				L.root, L.mine, L.seed = q.root, q.mine, (n * 1.7) % 6
				-- (from down in the crater you see a light up there before you see who holds it)
				local JF = rim and client("JejuFilm")
				if JF then
					local set, host = JF.puff(g.kit(), rgb(255, 198, 112), 9, "glow") -- art: lamplight, from far
					L.halo = { set = set, host = host }
				end
				g.lamps[who] = L
			end
		end
	end
	for _, L in g.lamps do
		local r = L.root
		if r and r.Parent then
			-- (in the left hand, swinging a little; who waits holds it up, and it blinks)
			local at = r.CFrame * (if L.mine then F(-1.75, -0.55, -0.75) else F(-0.9, 0.9, -1.25)) * A(0.12 * sin(t * 2.3 + L.seed), 0, 0.14 * sin(t * 1.9 + L.seed))
			local k = 0.94 + 0.06 * sin(t * 13 + L.seed)
			if not L.mine and (t * 0.9 + L.seed) % 2.4 < 0.32 then
				k = 0.15
			end
			L.put(at, k)
			if L.halo then
				L.halo.set(at.Position, 17, 0.5 + 0.45 * k, 0)
			end
		end
	end
end

-- ── the ash in the air ──
-- once the mountain is won: snow on everything that is high, and a little of it in the air (its film begins it)
local function setSnow(on: boolean)
	if on and not g.snow then
		local JF = client("JejuFilm")
		if not JF then
			return
		end
		JF.whiten(g.root)(1)
		local p = piece(V(110, 1, 110), ASH, nil, 1)
		p.Name = "Snowfall"
		local e = Instance.new("ParticleEmitter")
		e.Name, e.Texture = "Snow", "rbxasset://textures/particles/smoke_main.dds"
		e.Rate, e.Lifetime, e.Speed = if low() then 22 else 70, NumberRange.new(6, 9), NumberRange.new(2.5, 4.5)
		e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Bottom, Vector2.new(16, 16)
		e.Size, e.Rotation, e.RotSpeed = NumberSequence.new(0.34, 0.26), NumberRange.new(0, 360), NumberRange.new(-40, 40)
		e.Color, e.Transparency = ColorSequence.new(rgb(248, 250, 255)), NumberSequence.new(0.05) -- art: snow
		e.LightEmission, e.LightInfluence = 0.25, 1
		e.Parent = p
		g.snow = p
	end
	if g.snow then
		local cam = Workspace.CurrentCamera
		g.snow.CFrame = F((cam and cam.CFrame.Position or g.origin) + V(0, 24, 0))
	end
end
local function setGrey(on: boolean, t: number)
	if on and not g.murk then
		local few = low()
		g.murk = {}
		local Pieces, S = client("FxPieces"), client("WorldSfx")
		for i = 1, if few then 4 else 10 do
			local p = piece(V(18, 8, 18), ASH, nil, 1)
			p.Name = "Murk"
			pcall(function()
				Pieces.fog({ low = few }, p, ASH, 10, { thick = 0.5, rate = 8 })
			end)
			table.insert(g.murk, p)
		end
		local p = piece(V(90, 1, 90), ASH, nil, 1)
		p.Name = "Flakes"
		local e = Instance.new("ParticleEmitter")
		e.Name, e.Texture = "Ash", "rbxasset://textures/particles/smoke_main.dds"
		e.Rate, e.Lifetime, e.Speed = if few then 50 else 150, NumberRange.new(4, 6), NumberRange.new(4, 8)
		e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Bottom, Vector2.new(24, 24)
		e.Size, e.Rotation, e.RotSpeed = NumberSequence.new(0.26, 0.16), NumberRange.new(0, 360), NumberRange.new(-90, 90)
		e.Color, e.Transparency = ColorSequence.new(rgb(206, 200, 196)), NumberSequence.new(0.15) -- art: flakes of ash
		e.LightEmission, e.LightInfluence, e.Acceleration = 0, 1, V(2, 0, 1)
		e.Parent = p
		g.flakes = p
		pcall(function()
			g.wind = S.bed("amb.wind", { volume = 0.8 })
		end)
	elseif not on and g.murk then
		for _, p in g.murk do
			p:Destroy()
		end
		g.flakes:Destroy()
		g.murk, g.flakes = nil, nil
		pcall(function()
			g.wind:stop(3)
		end)
		g.wind = nil
	end
	if g.murk then
		-- (it drifts through the place you are in; what is behind you comes round again before you)
		local cam = Workspace.CurrentCamera
		local eye = cam and cam.CFrame.Position or g.origin
		for i, p in g.murk do
			local a = i * 2.399 + t * 0.06
			local r = 16 + 5 * (i % 6) + 3 * sin(t * 0.3 + i)
			p.CFrame = F(eye + V(math.cos(a) * r, -3 + 3 * (i % 4), math.sin(a) * r))
		end
		g.flakes.CFrame = F(eye + V(0, 22, 0))
	end
end

-- ── Cloud ──
local function stepPony(t: number, dt: number, grey: boolean)
	local spot = g.root:FindFirstChild("Pony")
	local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position
	if not spot or not eye or (spot.CFrame.Position - eye).Magnitude > 420 then
		if g.pony then
			for _, q in g.pony.parts do
				q.p:Destroy()
			end
			g.rope:Destroy()
			g.pony, g.rope = nil, nil
		end
		return
	end
	if not g.pony then
		local JF = client("JejuFilm")
		if not JF then
			return
		end
		g.pony = JF.pony({ egg = egg })
		g.rope = piece(V(0.1, 0.1, 1), rgb(232, 128, 52), Enum.Material.Fabric) -- art: his rope
		g.rope.Name = "Rope"
		g.ponyAt, g.ponyStep, g.ponyPace = spot.CFrame * F(0, -2, 0), 0, 0
	end
	-- (the server moves him four times a second: here he walks the way between, and looks where he goes)
	local to = spot.CFrame * F(0, -2, 0)
	local was = g.ponyAt
	local way = to.Position - was.Position
	if way.Magnitude > 40 then
		was, way = to, Vector3.zero
	end
	local k = 1 - math.exp(-dt * 5)
	local now = was.Position + way * k
	local flat = V(way.X, 0, way.Z)
	local speed = flat.Magnitude * k / math.max(dt, 0.001)
	local turn = if flat.Magnitude > 0.6 then CFrame.lookAt(Vector3.zero, flat.Unit) else to.Rotation
	g.ponyAt = F(now) * was.Rotation:Lerp(turn, 1 - math.exp(-dt * 4))
	g.ponyStep += speed * dt * 0.95
	g.ponyPace += (math.clamp(speed / 9, 0, 1) - g.ponyPace) * (1 - math.exp(-dt * 6))
	g.pony.place(g.ponyAt, g.ponyStep, g.ponyPace, t, if (g.ponyShake or 0) > os.clock() then 0.5 + 0.5 * sin(t * 26) elseif grey and g.ponyPace < 0.2 then 0.7 else 0.1)
	-- (his rope: in the hand of whoever stands by him)
	local folk = Workspace:FindFirstChild("LiveNPCs")
	local girl = folk and folk:FindFirstChild("Boram")
	local gr = girl and girl:FindFirstChild("HumanoidRootPart")
	local a = (g.pony.head * F(-0.35, -0.6, -1)).Position
	local b = gr and (gr.CFrame * F(0.8, -0.5, -0.8)).Position
	if b and (b - a).Magnitude < 9 then
		g.rope.Size = V(0.1, 0.1, (b - a).Magnitude)
		g.rope.CFrame = CFrame.lookAt((a + b) / 2, b)
	else
		g.rope.CFrame = F(0, -900, 0)
	end
	-- (you hear his hooves before you see him)
	local beat = math.floor(g.ponyStep / math.pi * 2)
	if beat ~= g.ponyBeat then
		g.ponyBeat = beat
		if g.ponyPace > 0.25 then
			local S = client("WorldSfx")
			pcall(function()
				S.play("step.hard", now, { volume = 1.4, pitch = 0.72 + 0.1 * (beat % 2) })
			end)
		end
	end
end

-- ── the sixth grandfather, and the fire on the stair ──
local function kit(): any
	return { egg = egg, low = low(), part = function(size: Vector3, cf: CFrame, color: Color3, material: any?, clear: number?): BasePart
		local p = piece(size, color, material, clear)
		p.CFrame = cf
		return p
	end }
end
local function shake(k: number, at: Vector3)
	local cam = Workspace.CurrentCamera
	local d = if cam then (cam.CFrame.Position - at).Magnitude else 999
	if d < 90 then
		pcall(function()
			client("CombatFx").shake(k * (1 - d / 90))
		end)
	end
end
local function sfx(name: string, at: Vector3, o: any)
	pcall(function()
		client("WorldSfx").play(name, at, o)
	end)
end
local function stepSixth(t: number, dt: number)
	local spot = g.root:FindFirstChild("Sixth")
	local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position
	if not spot or not eye or (spot.CFrame.Position - eye).Magnitude > 700 then
		if g.sixth then
			for _, q in g.sixth.me.parts do
				q.p:Destroy()
			end
			g.sixth = nil
		end
		return
	end
	local q = g.sixth
	-- (in the crater he stands up to his full height: server/HunterLive/IslandSixth)
	local tall = tonumber(spot:GetAttribute("Tall")) or 20
	if q and q.tall ~= tall then
		for _, one in q.me.parts do
			one.p:Destroy()
		end
		q, g.sixth = nil, nil
	end
	if not q then
		local JF = client("JejuFilm")
		if not JF then
			return
		end
		local state = spot:GetAttribute("State")
		q = { tall = tall, hug = 0, me = JF.sixth(kit(), tall), at = spot.CFrame * F(0, 0, 0), step = 0, pace = 0, hold = 0, awake = if state == "sleeps" then 0 else 1, wake = 1 }
		g.sixth = q
	end
	-- (a film has its own of him)
	local C = client("Cinematics")
	if C and C.showing and C.showing() then
		q.me.place(F(0, -900, 0), { t = t })
		return
	end
	local state = spot:GetAttribute("State")
	if state ~= q.state then
		if state == "wakes" and q.state then
			q.wokeAt = t
			sfx("earth.rumble", spot.CFrame.Position, { volume = 1, pitch = 0.9 })
			sfx("cine.gong", spot.CFrame.Position, { volume = 0.6, pitch = 0.6 })
			pcall(function()
				local Pieces = client("FxPieces")
				local at = spot.CFrame.Position
				local P = Pieces.look({ at = at, dir = V(0, 0, -1), hue = GOLD, tier = 4, floor = at.Y })
				Pieces.dust(P, at, 12, { n = 14 })
				Pieces.ring(P, at + V(0, 0.3, 0), 17)
			end)
		end
		q.state = state
	end
	local to = spot.CFrame
	local was = q.at
	local way = to.Position - was.Position
	if way.Magnitude > 60 then
		was, way = to, Vector3.zero
	end
	local now = was.Position + way * (1 - math.exp(-dt * 4))
	q.at = F(now) * was.Rotation:Lerp(to.Rotation, 1 - math.exp(-dt * 1.8))
	local walks = state == "walks" and way.Magnitude > 0.3
	q.pace += ((if walks then 1 else 0) - q.pace) * (1 - math.exp(-dt * 3))
	q.hold += ((if state == "holds" then 1 else 0) - q.hold) * (1 - math.exp(-dt * 7))
	q.hug += ((if state == "grips" then 1 else 0) - q.hug) * (1 - math.exp(-dt * 6))
	q.awake += ((if state == "sleeps" then 0 else 1) - q.awake) * (1 - math.exp(-dt * 1.6))
	q.step += dt * 3.3 * q.pace
	-- (each time he comes down on an edge of his foot, the stair feels it)
	local beat = math.floor(q.step / math.pi)
	if beat ~= q.beat then
		q.beat = beat
		if q.pace > 0.4 then
			sfx("giant.step", now, { volume = 0.8, pitch = 0.8 })
			shake(0.12, now)
			pcall(function()
				local Pieces = client("FxPieces")
				local P = Pieces.look({ at = now, dir = V(0, 0, -1), hue = ASH, tier = 2, floor = now.Y })
				Pieces.dust(P, now, 6, { n = 5 })
			end)
		end
	end
	q.me.place(q.at, { t = t, step = q.step, pace = q.pace, hold = q.hold, hug = q.hug, awake = q.awake, wake = if q.wokeAt then (t - q.wokeAt) / 2.6 else 1 })
	-- (how far he shelters: a ring of small lights on the steps)
	q.ring = q.ring or (function()
		local list = {}
		for i = 1, if low() then 10 else 18 do
			local p = egg(V(0.7, 0.18, 0.7), F(0, -900, 0), GOLD, Enum.Material.Neon)
			p.Name = "SixthRing"
			list[i] = p
			table.insert(q.me.parts, { p = p, group = "none" })
		end
		return list
	end)()
	for i, p in q.ring do
		local a = i / #q.ring * math.pi * 2 + t * 0.12
		p.CFrame = if q.awake > 0.5 then F(now + V(math.cos(a) * 17, 0.5, math.sin(a) * 17)) else F(0, -900, 0)
		p.Transparency = 0.25 + 0.35 * math.abs(sin(t * 1.4 + i))
	end
end
local function fire(d: any)
	local JF = client("JejuFilm")
	local ok, Story = pcall(function()
		return require(game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim").Games.BitLeveling.IslandStory) :: any
	end)
	if not (JF and ok) then
		return
	end
	local way = Story.ARC.jeju.sixth.way
	local function at(s: number): CFrame
		local _, p, dir = Story.along(way, s)
		local q = g.origin + p
		return CFrame.lookAt(q, q + dir)
	end
	local t = os.clock() - g.t0
	local before = #g.folder:GetChildren()
	local run = JF.river(kit(), at, { from = d.from, to = d.to, t0 = t + d.warn, warn = d.warn, speed = d.speed, stops = d.stops, wide = 13, gap = if low() then 12 else 7 })
	local parts = g.folder:GetChildren()
	local own = {}
	for i = before + 1, #parts do
		table.insert(own, parts[i])
	end
	if g.river then
		for _, p in g.river.own do
			p:Destroy()
		end
	end
	g.river = { run = run, own = own, at = at, d = d, t0 = t + d.warn, over = t + d.warn + (d.from - d.to) / d.speed }
	local cam = Workspace.CurrentCamera
	sfx("earth.rumble", (at((d.from + d.to) / 2)).Position, { volume = 1, range = 500, pitch = 1 })
	if cam then
		shake(0.25, cam.CFrame.Position)
	end
end
local function stepRiver(t: number)
	local q = g.river
	if not q then
		return
	end
	local alive = q.run(t)
	if not q.roar and t > q.t0 then
		q.roar = true
		sfx("fire.whoosh", q.at(math.max(q.d.to, q.d.from - 60)).Position, { volume = 1, range = 400, pitch = 0.6 })
	end
	if q.d.stops and not q.hit and t >= q.over then
		-- (it breaks on his hands)
		q.hit = true
		local at = if g.sixth and g.sixth.me.palms then g.sixth.me.palms else q.at(q.d.to).Position + V(0, 8, 0)
		sfx("fire.explode", at, { volume = 0.9, pitch = 0.8 })
		shake(0.5, at)
		pcall(function()
			local Pieces = client("FxPieces")
			local P = Pieces.look({ at = at, dir = V(0, 0, -1), hue = rgb(255, 150, 70), tier = 5, floor = at.Y - 10 }) -- art: fire
			Pieces.sparks(P, at, 9, { n = 34, spread = 95 })
			Pieces.ring(P, at, 12, { up = true })
			Pieces.dust(P, at - V(0, 9, 0), 10, { n = 10 })
		end)
	end
	if not alive then
		for _, p in q.own do
			p:Destroy()
		end
		g.river = nil
	end
end
local function burnt(d: any)
	local r = rootOf(Players.LocalPlayer)
	if not r then
		return
	end
	local side = V(tonumber(d.x) or 0, 0, tonumber(d.z) or 0)
	pcall(function()
		r.AssemblyLinearVelocity = side * 34 + V(0, 30, 0)
	end)
	sfx("fire.sizzle", r.CFrame.Position, { volume = 1 })
	pcall(function()
		client("CombatFx").shake(0.6)
	end)
	pcall(function()
		local Pieces = client("FxPieces")
		local at = r.CFrame.Position
		local P = Pieces.look({ at = at, dir = side, hue = rgb(255, 150, 70), tier = 3, floor = at.Y - 3 }) -- art: fire
		Pieces.sparks(P, at, 5, { n = 18, spread = 80 })
	end)
end

-- ── hand in hand ──
local function stepHands(t: number)
	for i = #g.hands, 1, -1 do
		local h = g.hands[i]
		local a = not h.over and rootOf(Players:GetPlayerByUserId(h.by))
		local b = h.model.Parent and h.model:FindFirstChild("HumanoidRootPart")
		if not a or not b then
			for _, p in h.dots do
				p:Destroy()
			end
			table.remove(g.hands, i)
			continue
		end
		local p, q = (a.CFrame * F(-1.4, -0.6, -0.4)).Position, (b.CFrame * F(0, 0.2, -0.8)).Position
		local d = (q - p).Magnitude
		local far = math.clamp((d - 20) / 20, 0, 1)
		for n, dot in h.dots do
			local u = (n - 0.5) / #h.dots
			local at = p:Lerp(q, u) - V(0, sin(u * math.pi) * 0.9, 0)
			dot.CFrame = F(at)
			dot.Color = GOLD:Lerp(FEAR, far)
			dot.Transparency = 0.15 + 0.5 * math.abs(sin(t * 3 - n * 0.7)) + (if d < 5 then 0.3 else 0)
		end
	end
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
	if was.wind then
		pcall(function()
			was.wind:stop(1.2)
		end)
	end
	pcall(function()
		client("Waterfalls").clear()
	end)
	pcall(function()
		was.folder:Destroy()
	end)
end
local function step(dt: number)
	local t = os.clock() - g.t0
	if t - (g.looked or -9) > 1 then
		g.looked = t
		g.root = island()
		if g.root then
			g.seen = t
		elseif t - g.seen > 8 then
			World.stop()
			return
		end
		local r = rootOf(Players.LocalPlayer)
		g.here = r ~= nil and (r.CFrame.Position - g.origin).Magnitude < 2200
	end
	if not g.root or not g.root.Parent then
		return
	end
	local grey = g.here and g.root:GetAttribute("Grey") == true
	-- (a film has its own: client/JejuFilm)
	local C = client("Cinematics")
	if grey and C and C.showing and C.showing() then
		grey = false
	end
	setGrey(grey, t)
	setSnow(g.root:GetAttribute("Snow") == true and not (C and C.showing and C.showing()))
	stepLamps(t, grey)
	stepHands(t)
	if g.here then
		stepPony(t, dt, grey)
		stepSixth(t, dt)
	end
	stepRiver(t)
	client("Waterfalls").step(g.root, g.folder, t, low())
	if g.helps then
		client("JejuHelps").step(g)
	end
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
	folder.Name = "JejuSky"
	folder:SetAttribute("ClientScene", true)
	folder.Parent = Workspace
	local o = root:GetAttribute("Origin")
	g = { t0 = os.clock(), root = root, folder = folder, origin = if typeof(o) == "Vector3" then o else V(-4300, 0, 4900), lamps = {}, hands = {}, seen = 0, kit = kit }
	g.conn = RunService.RenderStepped:Connect(function(dt: number?)
		local ok, why = pcall(step, dt or 1 / 60)
		if not ok then
			warn("[JejuWorld] " .. tostring(why))
			World.stop()
		end
	end)
end

function World.fx(d: any)
	World.start()
	if not g then
		return
	end
	if type(d.fire) == "table" then
		fire(d.fire)
	end
	if type(d.burnt) == "table" then
		burnt(d.burnt)
	end
	if type(d.help) == "table" then
		client("JejuHelps").show(g, d.help)
	end
	if d.hand and typeof(d.hand.model) == "Instance" then
		for _, h in g.hands do
			if h.model == d.hand.model then
				h.over = true
			end
		end
		if d.hand.by then
			local dots = {}
			for i = 1, if low() then 4 else 7 do
				local p = egg(V(0.24, 0.24, 0.24), F(0, -900, 0), GOLD, Enum.Material.Neon)
				p.Name = "HandLight"
				dots[i] = p
			end
			table.insert(g.hands, { model = d.hand.model, by = d.hand.by, dots = dots })
			local S = client("WorldSfx")
			local r = d.hand.model:FindFirstChild("HumanoidRootPart")
			pcall(function()
				S.play("cine.shimmer", r and r.CFrame.Position, { volume = 0.4, pitch = 1.5 })
			end)
		end
	end
end

return World
