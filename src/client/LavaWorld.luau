--[[
	THE LAVA, AS IT MOVES (BitLeveling, client): everything on Kettlehorn that glows, breathes, flies or freezes.
	The server lays level sheets and says how things stand (server/HunterLive/IslandLava); the shapes are
	Hunter/LavaSkin's, their places Hunter/LavaLay's, every height Games/BitLeveling/LavaRules'. Here they are
	built once and moved by the same clock the server burns by.

		on the island's model   LavaT0, Erupted, Drained, Asleep, Moved_kettle, Cloud<k>
		on a CrustPlate         State = "cracks" | "gone" | "frozen" | nil
		a part FrozenLava       Until: cold lies there so long
		LavaWorld.fx(d)         d.burn = { up }, d.thrown = { x, y, z }, d.jet = { to }   to you
		                        d.bomb = { at, time, r, n }, d.cask = { from, to }        for everybody to see
		                        d.drum, d.roll, d.crack, d.help                           client/LavaMoments
	It starts by itself when an island with lava stands, and leaves nothing when it is gone. Less of it on Low.
	Where meshes can't be made the server's own sheets are seen, and still move.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local World = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local M = Enum.Material
local sin, cos = math.sin, math.cos
local HOT, WARM, CRUST = rgb(255, 196, 96), rgb(255, 112, 40), rgb(52, 46, 52) -- art: fresh lava, lava, its crust
local FROST, STEAM, ASH = rgb(176, 208, 224), rgb(226, 222, 220), rgb(86, 78, 84) -- art: frost on rock, steam, ash
World.NEAR = 640 -- studs within which the lava moves
World.SMOKE = "rbxasset://textures/particles/smoke_main.dds"
World.SPARK = "rbxasset://textures/particles/sparkles_main.dds"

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
local function lib(...: string): any
	local at: any = ReplicatedStorage:FindFirstChild("LifeSim")
	for _, n in { ... } do
		at = at and at:FindFirstChild(n)
	end
	local ok, m = pcall(require, at)
	return if ok then m else nil
end
local function sound(id: string, at: Vector3, volume: number?, speed: number?)
	pcall(function()
		client("WorldSfx").play(id, at, { volume = volume or 0.8, speed = speed })
	end)
end
local function shake(at: Vector3, k: number, r: number)
	pcall(function()
		client("CombatFx").shakeAt(at, k, r)
	end)
end
local function island(): any
	for _, c in Workspace:GetChildren() do
		local r = c:FindFirstChild("Island_kettlehorn")
		if r then
			return r
		end
	end
	return nil
end
local function me(): any
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end
local function clock(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok then t else os.clock()
end

local g: any = nil
function World.running(): any -- (tests)
	return g
end

-- ── small pieces ──
local function piece(name: string, size: Vector3, cf: CFrame, color: Color3, mat: any, clear: number?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, cf, color, mat, clear or 0
	p.Parent = g.folder
	return p
end
local function egg(name: string, size: Vector3, cf: CFrame, color: Color3, mat: any, clear: number?): BasePart
	local p = piece(name, size, cf, color, mat, clear)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end
-- smoke, steam or sparks out of a part that is itself not seen
local function emitter(at: BasePart, o: any): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = o.name or "Smoke"
	e.Texture = o.texture or World.SMOKE
	e.Color = ColorSequence.new(o.color, o.to or o.color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.size[1]), NumberSequenceKeypoint.new(1, o.size[2]) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, o.clear or 0.4), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(o.life[1], o.life[2])
	e.Speed = NumberRange.new(o.speed[1], o.speed[2])
	e.SpreadAngle = Vector2.new(o.spread or 10, o.spread or 10)
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-24, 24)
	e.Acceleration = o.pull or V(0, 0, 0)
	e.LightEmission, e.LightInfluence = o.light or 0, if o.light then 0 else 0.6
	e.Drag = o.drag or 0
	e.Rate = (o.rate or 0) * (if g.low then 0.4 else 1)
	e.Enabled = o.on == true
	e.Parent = at
	return e
end
local function nozzle(at: Vector3, size: Vector3?): BasePart
	return piece("Nozzle", size or V(1, 1, 1), F(at), CRUST, M.SmoothPlastic, 1)
end
-- (for so long, once a frame: f(share, seconds since the last))
local function over(seconds: number, f: (number) -> (), done: (() -> ())?)
	table.insert(g.runs, { t0 = os.clock(), long = seconds, f = f, done = done })
end

-- ── the shapes ──
-- one mesh for each kind of shape, copied for each place it stands at. `typical`: how big it is about to be, so
-- that its material repeats as the ground's does
local function shape(key: string, b: any, typical: number?): (any, Vector3?)
	local c = g.shapes[key]
	if c == nil then
		local Skin = client("IslandSkin")
		local big = b
		if typical and typical ~= 1 then
			big = { pos = table.create(#b.pos), col = b.col, tri = b.tri }
			for i, p in b.pos do
				big.pos[i] = p * typical
			end
		end
		local part, mid = nil, nil
		if Skin and Skin.mesh and #b.tri > 0 then
			part, mid = Skin.mesh(big)
		end
		if part then
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
			c = { part = part, mid = (mid or V(0, 0, 0)) / (typical or 1), size = part.Size / (typical or 1) }
		else
			c = false
		end
		g.shapes[key] = c
		if g.slow then
			task.wait()
		end
	end
	if not c then
		return nil, nil
	end
	return c.part:Clone(), c.mid
end
-- one shape of the list Hunter/LavaLay makes, in the world -> what moves it: put(cf, scale)
local function place(name: string, key: string, m: any, typical: number?): any
	local part, mid = shape(key, m.b, typical)
	if not part or not g then
		return nil
	end
	local base = g.shapes[key].size
	part.Name = name
	part.Material = M[m.mat] or M.SmoothPlastic
	if m.color then
		part.Color = m.color
	end
	part.Parent = g.folder
	local o: any = { part = part, m = m }
	local last: Vector3? = nil
	function o.put(cf: CFrame, scale: Vector3)
		if scale ~= last then
			last = scale
			part.Size = base * scale
		end
		part.CFrame = cf * F(mid * scale)
	end
	o.put(F(g.origin) * m.cf, m.scale)
	return o
end

-- ── what the server laid, dressed here ──
local function dressPart(p: BasePart)
	local L, S = g.lay, g.lay
	local name = p.Name
	if name == "CrustPlate" then
		local n = p:GetAttribute("Plate") or 1
		local b, k = L.plate(n)
		local o = place("LavaPlate", "plate" .. k, { b = b, mat = "Basalt", cf = F(g.origin):ToObjectSpace(p.CFrame), scale = p.Size }, 20)
		if o then
			p.LocalTransparencyModifier = 1
			g.plates[p] = { o = o, cf = p.CFrame, size = p.Size, k = 0, state = nil, n = n }
			g.made[p] = { o }
		end
	elseif name == "LavaFall" or name == "GlassTrunk" then
		g.count[name] = (g.count[name] or 0) + 1
		local n = g.count[name]
		local q = { cf = p.CFrame, size = p.Size, tree = p:GetAttribute("Tree") }
		local list = if name == "LavaFall" then S.fall(q, n) else S.tree(q, q.tree or n)
		local made = {}
		for i, m in list do
			local key = if name == "LavaFall" then "fall" .. n .. "_" .. i else "tree" .. m.variant .. "_" .. i
			m.cf = F(g.origin):ToObjectSpace(m.cf)
			local o = place(name, key, m, if name == "LavaFall" then nil else 44)
			if o then
				if name == "GlassTrunk" and m.mat == "Glass" then
					o.part.Transparency = 0.18
				end
				table.insert(made, o)
			end
		end
		if #made > 0 then
			p.LocalTransparencyModifier = 1
			g.made[p] = made
			if name == "LavaFall" then
				table.insert(g.falls, { part = p, at = p.CFrame, w = p.Size.X, h = p.Size.Y, gobs = {}, next = 0 })
			end
		end
	elseif name == "HeldStone" then
		-- (the wave's own skin lies over the server's blocks, once it is there)
		p.LocalTransparencyModifier = if g.wave then 1 else 0
		g.made[p] = {}
	elseif name == "KettleHex" then
		local k = p:GetAttribute("Hex") or 0
		local h = g.hexes[k]
		if not h then
			h = { parts = {}, k = k }
			g.hexes[k] = h
			for _, m in g.lay.hexes(g.rules) do
				if m.hex == k then
					h.o = place("KettlePillar", "hex" .. m.v, m)
					h.turn = m.cf.Rotation
				end
			end
		end
		h.parts[p], h.y = p.CFrame, nil
		p.LocalTransparencyModifier = if h.o then 1 else 0
		g.made[p] = {}
	elseif name == "LavaSheet" then
		g.sheets[p] = { f = g.rules.BY[p:GetAttribute("Field") or ""], rest = p:GetAttribute("Rest") or 0, cf = p.CFrame, color = p.Color }
		g.made[p] = {}
	elseif name == "FrozenLava" then
		local b, k = L.plate(math.random(1, 6))
		local r = p.Size.Y
		local flat = F(p.CFrame.Position) * A(0, math.random() * 6, 0)
		local o = place("Frost", "plate" .. k, { b = b, mat = "Basalt", cf = F(g.origin):ToObjectSpace(flat), scale = V(r * 1.06, 3.4, r * 1.06) }, 20)
		if o then
			p.LocalTransparencyModifier = 1
			o.part.Color = FROST
		end
		g.made[p] = if o then { o } else {}
		g.frozen[p] = { o = o, t0 = os.clock(), turn = flat.Rotation, r = r }
		World.hiss(p.CFrame.Position + V(0, 2, 0), r * 0.5)
	end
end
local WANTED = { CrustPlate = true, LavaFall = true, GlassTrunk = true, LavaSheet = true, FrozenLava = true, HeldStone = true, KettleHex = true }
-- (what of the server's own gets a shape here)
function World.wanted(root: any): { any }
	local out = {}
	for _, model in root:GetChildren() do
		for _, p in if model:IsA("BasePart") then { model } else model:GetChildren() do
			if WANTED[p.Name] and p:IsA("BasePart") then
				table.insert(out, p)
			end
		end
	end
	return out
end
local function look(root: any)
	for _, p in World.wanted(root) do
		if not g.made[p] then
			g.made[p] = {}
			table.insert(g.queue, p)
		end
	end
	-- (streamed out, or gone for good)
	for p, list in g.made do
		if not p.Parent then
			for _, o in list do
				o.part:Destroy()
			end
			g.made[p], g.plates[p], g.sheets[p], g.frozen[p] = nil, nil, nil, nil
			for k, h in g.hexes do
				h.parts[p] = nil
				if next(h.parts) == nil then
					if h.o then
						h.o.part:Destroy()
					end
					g.hexes[k] = nil
				end
			end
		end
	end
end

-- ── the great pieces: crust on the lava, veins down the mountain, the plume ──
local function build()
	local R, L = g.rules, g.lay
	for _, m in L.crust(R) do
		local o = place("LavaCrust", "crust_" .. m.field .. m.layer, m)
		if o then
			table.insert(g.crusts, { o = o, f = R.BY[m.field], k = m.layer })
		end
		if not g then
			return
		end
	end
	-- the Boilover: seen from anywhere on the south shore, and the first thing seen here at all
	local waves = 0
	local list = L.wave(g.low)
	for _, m in list do
		local o = place(m.name, m.name, m)
		if o then
			waves += 1
			o.part.CastShadow = not g.low
			o.part.Reflectance = m.shine or 0
		end
		if not g then
			return
		end
	end
	if waves == #list then
		g.wave = true
		for p in g.made do
			if p.Name == "HeldStone" then
				p.LocalTransparencyModifier = 1
			end
		end
	end
	-- (round the lake in the crater: torn hoops, and pillars that its light climbs)
	for _, m in L.round(R) do
		local o = place(if m.kind == "hoop" then "KettleHoop" else "KettleOrgan", m.kind .. m.v, m, if m.kind == "organ" then m.scale.Y else nil)
		if o then
			o.part.CastShadow = not g.low
		end
		if not g then
			return
		end
	end
	local Land = lib("Hunter", "LandSkin")
	local skin = client("IslandSkin")
	local land = nil
	pcall(function()
		-- (what the ground's own skin has read of this island: the veins lie on that)
		local st = skin and skin.running and skin.running()
		land = st and st.root == g.root and st.land
	end)
	g.land = land
	if land and Land then
		for i, m in L.veins(R, land) do
			local o = place("LavaVein", "vein" .. i, m)
			if o and m.mat == "Neon" then
				table.insert(g.veins, { o = o, hot = m.color == HOT })
			end
			if not g then
				return
			end
		end
		g.veined = true
	end
	local n = if g.low then 13 else L.PLUME.n
	for k = 1, n do
		local b, v = L.puff(k)
		local o = place("Plume", "puff" .. v, { b = b, mat = "SmoothPlastic", cf = F(0, -900, 0), scale = V(1, 1, 1) }, 220)
		if o then
			table.insert(g.puffs, { o = o, k = k, of = n, color = o.part.Color })
		end
		if not g then
			return
		end
	end
	-- the ash clouds of the Glasswood
	for k, q in R.CLOUDS do
		local c = { k = k, at = g.origin + V(q[1], 0, q[2]), puffs = {}, clear = 1 }
		local ground = 26
		if land and Land then
			pcall(function()
				ground = Land.over(land, q[1], q[2])
			end)
		end
		c.at += V(0, ground, 0)
		for i = 1, if g.low then 5 else 9 do
			local b, v = L.puff(i + k)
			local a = i * 2.4
			local far = R.ASH.r * (0.2 + 0.6 * ((i * 0.37) % 1))
			local s = R.ASH.r * (0.74 + 0.4 * ((i * 0.61) % 1))
			local o = place("AshCloud", "puff" .. v, { b = b, mat = "SmoothPlastic", cf = F(0, -900, 0), scale = V(s, s * 0.62, s) }, 220)
			if o then
				o.part.Color, o.part.Transparency = ASH, 1
				table.insert(c.puffs, { o = o, off = V(cos(a) * far, 5 + (i % 3) * 4, sin(a) * far), a = a, s = V(s, s * 0.62, s) })
			end
		end
		table.insert(g.clouds, c)
	end
end

-- ── each frame ──
local function swellOf(f: any): number?
	if not f.own then
		return nil
	end
	local m = g.rules.word(g.root:GetAttribute("Moved_" .. f.id))
	return if m then g.rules.moved(m, clock()) else f.idle or -1
end
-- how high a pillar of the crater stands now, from the sea
function World.hexTop(k: number): number
	return g.rules.hexTop(k, g.root:GetAttribute("Hex_" .. k), clock()) + World.jump(k)
end
-- one of his blows goes through the floor (the island's "Wave", "x z when how high"): every stone jumps as it passes,
-- the farther off the less. The stones are where they are drawn, so whoever stands on one goes up with it
World.WAVE = { pace = 85, far = 170, long = 0.5, toss = 3.5 }
function World.jump(k: number): number
	local word = g.root:GetAttribute("Wave")
	if word ~= g.shockWord then
		g.shockWord = word
		local x, z, at, s = string.match(if type(word) == "string" then word else "", "^(%S+) (%S+) (%S+) (%S+)$")
		g.shock = if x then { x = tonumber(x) or 0, z = tonumber(z) or 0, at = tonumber(at) or 0, s = tonumber(s) or 0 } else nil
	end
	local w = g.shock
	if not w or clock() - w.at > 3 or g.quiet then
		return 0
	end
	local q, O = g.rules.HEXES[k], World.WAVE
	local far = math.sqrt((q.x - w.x) ^ 2 + (q.z - w.z) ^ 2)
	local u = (clock() - w.at - far / O.pace) / O.long
	return if u <= 0 or u >= 1 or far > O.far then 0 else w.s * (1 - far / O.far) * sin(u * math.pi) * (1 - 0.35 * u)
end
-- (the biggest of them take you off your feet for a moment: his roar, both his fists)
local function tossed()
	local w = g.shock
	local r = if w and w.s >= World.WAVE.toss and not w.tossed then me() else nil
	if not r then
		return
	end
	local at = r.CFrame.Position - g.origin
	local k = g.rules.hexAt(at.X, at.Z)
	if not k then
		return
	end
	local q = g.rules.HEXES[k]
	local far = math.sqrt((q.x - w.x) ^ 2 + (q.z - w.z) ^ 2)
	if clock() - w.at < far / World.WAVE.pace then
		return
	end
	w.tossed = true
	local v = r.AssemblyLinearVelocity
	if clock() - w.at < 2 and far < World.WAVE.far and v.Y < 12 and at.Y - 3 - World.hexTop(k) < 2 then
		pcall(function()
			r.AssemblyLinearVelocity = V(v.X, (26 + 4 * w.s) * (1 - 0.6 * far / World.WAVE.far), v.Z)
			client("CombatFx").shake(0.5)
		end)
	end
end
World.swellOf = swellOf
-- how high the crater's lake is drawn now, from the sea
function World.lakeY(): number
	local f = g.rules.BY.kettle
	return g.rules.level(f, World.time(), 0, -170, if g.quiet then f.idle or -1 else swellOf(f))
end
-- (a film on the crater's floor: the lake lies low and the stones stand as they do on a quiet day, as far as one sees.
-- Where they really are, up at the rim or on the way down, nothing changes: who stands on one goes on standing)
-- (off: once the lake has really come down, or after four seconds. Whoever skips the film isn't under it)
function World.quiet(on: boolean)
	if g then
		g.quiet = if on then true else g.quiet
		g.quietTill = if on then nil else clock() + 4
	end
end
local function drawn(f: any): number?
	return if g.quiet and f.own then f.idle or -1 else swellOf(f)
end
function World.time(): number
	return if g then g.rules.time(g.root, clock()) else clock()
end
-- the pillars of the crater that stand between the camera and whoever it looks at: { [their number]: true }
function World.before(eye: Vector3): { [number]: boolean }
	local out = {}
	local root = me()
	local at = root and root.CFrame.Position
	if not at or (at - eye).Magnitude > 70 then
		return out
	end
	local from = at + V(0, 1.5, 0)
	for i = 1, 12 do
		local p = from:Lerp(eye, i / 12) - g.origin
		local k = g.rules.hexAt(p.X, p.Z)
		if k and p.Y < World.hexTop(k) + 1.6 then
			out[k] = true
		end
	end
	return out
end
local function stepLava(eye: Vector3, t: number)
	local R = g.rules
	local time = World.time()
	local asleep = g.root:GetAttribute("Asleep") == true
	g.cool = math.clamp((g.cool or 0) + (if asleep then 1 else -1) * g.dt / 6, 0, 1)
	local s = R.swell(time) * (1 - g.cool)
	g.swell = s
	local glow = HOT:Lerp(WARM, 0.62 - 0.38 * s):Lerp(CRUST, g.cool * 0.92)
	if g.quiet and g.quietTill then
		local kettle = R.BY.kettle
		if clock() > g.quietTill or (swellOf(kettle) or 0) <= (kettle.idle or 0) + 0.02 then
			g.quiet, g.quietTill = nil, nil
		end
	end
	for p, q in g.sheets do
		if q.f then
			-- (all of a field at once, near or far: a sheet left behind would stand over its neighbor like a step)
			local up = R.offset(q.f, time, if q.f.own then drawn(q.f) else s) - q.f.rest
			if q.up ~= up then
				q.up = up
				p.CFrame = q.cf + V(0, up, 0)
			end
			p.Color = q.color:Lerp(glow, 0.5)
		end
	end
	for _, c in g.crusts do
		-- (two sheets of crust, against each other: it never lies still)
		local up = R.offset(c.f, time, if c.f.own then drawn(c.f) else s) + 0.02 * c.k
		local dir = if c.k % 2 == 0 then 1 else -1
		local a = t * 0.05 * dir + c.k * 2
		c.o.put(F(g.origin + V(sin(a) * 2.6, up + 0.12 * sin(t * 0.9 + c.k * 2), cos(a * 0.8) * 2.2)), V(1, 1, 1))
	end
	local vein = WARM:Lerp(HOT, math.clamp(0.4 + 0.5 * s + 0.12 * sin(t * 2.1), 0, 1)):Lerp(CRUST, g.cool)
	for _, v in g.veins do
		v.o.part.Color = if v.hot then vein:Lerp(HOT, 0.45 * (1 - g.cool)) else vein:Lerp(WARM, 0.4 * (1 - g.cool))
	end
	-- the pillars of the crater. The server says once where one goes and puts its own blocks there when it has arrived: on
	-- the way they go here, blocks and all, so that who stands on one is carried smoothly
	if (eye - g.origin - V(0, R.HEX.floor, R.HEX.z)).Magnitude < World.NEAR + 200 then
		local hot = g.hexHot or {}
		local before = World.before(eye)
		tossed()
		for k, h in g.hexes do
			-- (one that stands between you and the camera is seen through)
			local clear = math.clamp((h.clear or 0) + (if before[k] then 0.12 else -0.12), 0, 0.82)
			if h.o and clear ~= (h.clear or 0) then
				h.clear = clear
				h.o.part.LocalTransparencyModifier = clear
			end
			local y = World.hexTop(k)
			local shake = if hot[k] then 0.09 * sin(t * 41 + k) else 0
			if y ~= h.y or shake ~= 0 or h.shook or g.quiet ~= h.quiet then
				h.y, h.shook, h.quiet = y, shake ~= 0, g.quiet
				local q = R.HEXES[k]
				if h.o then
					h.o.put(F(g.origin + V(q.x + shake, if g.quiet then R.hexRest(k) else y, q.z - shake)) * h.turn, V(1, 1, 1))
					-- (the high ones are pale: that is where you want to be)
					local high = math.clamp((y - R.HEX.floor) / (R.HEX.up - R.HEX.floor), 0, 1)
					h.o.part.Color = rgb(206, 202, 208):Lerp(rgb(255, 255, 255), high) -- art: a pillar as it is, and one that stands high
				end
				for p, cf in h.parts do
					p.CFrame = F(cf.Position.X, g.origin.Y + y - R.HEX.deep / 2, cf.Position.Z) * cf.Rotation
				end
			end
		end
	end
end
local function stepPlates(eye: Vector3, t: number, dt: number)
	for p, q in g.plates do
		local state = p:GetAttribute("State")
		if state ~= q.state then
			q.state, q.t = state, t
			if (q.cf.Position - eye).Magnitude < 160 then
				if state == "cracks" then
					sound("earth.crack", q.cf.Position, 0.6, 1.1)
				elseif state == "gone" then
					sound("fire.sizzle", q.cf.Position, 0.5)
				elseif state == "frozen" then
					World.hiss(q.cf.Position + V(0, 2, 0), 8)
				end
			end
		end
		local want = if state == "gone" then 1 else 0
		if q.k ~= want then
			q.k = if want > q.k then math.min(1, q.k + dt / 0.55) else math.max(0, q.k - dt / 1.4)
			q.moves = true
		end
		if state == "cracks" or q.moves then
			q.moves = q.k ~= want
			local tilt = CFrame.identity
			if state == "cracks" then
				-- (it gives under you: a shiver, then one side goes)
				local u = math.clamp((t - q.t) / g.rules.CRUST.hold, 0, 1)
				tilt = A(0.02 * sin(t * 34) + 0.07 * u * sin(q.n), 0, 0.02 * cos(t * 29) + 0.07 * u * cos(q.n)) + V(0, -0.7 * u, 0)
				q.o.part.Color = Color3.new(1, 1, 1):Lerp(rgb(255, 150, 96), u * 0.7)
				q.moves = true
			else
				q.o.part.Color = if state == "frozen" then FROST else Color3.new(1, 1, 1)
			end
			q.o.put(q.cf * F(0, -7 * q.k * q.k, 0) * A(0.5 * q.k * sin(q.n * 3), 0, 0.5 * q.k * cos(q.n * 3)) * tilt, q.size)
		elseif state == "frozen" and q.o.part.Color ~= FROST then
			q.o.part.Color = FROST
		elseif state == nil and q.o.part.Color == FROST then
			q.o.part.Color = Color3.new(1, 1, 1)
		end
	end
	for p, q in g.frozen do
		local o = q.o
		if o and p.Parent then
			local left = (p:GetAttribute("Until") or 0) - clock()
			local at = p.CFrame.Position
			local grow = math.clamp((t - q.t0) / 0.35, 0.05, 1)
			local warn = left < g.rules.COLD.warn
			local shiver = if warn then 0.06 * sin(t * 30) else 0
			o.part.Color = if warn then FROST:Lerp(rgb(255, 132, 72), 0.4 + 0.4 * sin(t * 9)) else FROST
			o.put(F(at + V(0, -0.2 - (if warn then 0.5 * (1 - left / g.rules.COLD.warn) else 0), 0)) * q.turn * A(shiver, 0, -shiver), V(q.r * 1.06 * grow, 3.4, q.r * 1.06 * grow))
		end
	end
end
local function stepFalls(eye: Vector3, t: number)
	-- fresh lava comes over the edge in lumps, and goes under at the foot
	for _, f in g.falls do
		if f.part.Parent and (f.at.Position - eye).Magnitude < 420 and g.cool < 0.6 then
			if t > f.next and #f.gobs < (if g.low then 3 else 7) then
				f.next = t + 0.24 + math.random() * 0.3
				local w = 2.4 + math.random() * 3.4
				table.insert(f.gobs, { t0 = t, x = (math.random() - 0.5) * (f.w - 6), w = w, p = egg("LavaGob", V(w, w * 1.5, 1.8), F(0, -900, 0), HOT, M.Neon) })
			end
			for i = #f.gobs, 1, -1 do
				local q = f.gobs[i]
				local s = 5 * (t - q.t0) + 5.5 * (t - q.t0) ^ 2
				if s > f.h then
					q.p:Destroy()
					table.remove(f.gobs, i)
				else
					q.p.CFrame = f.at * F(q.x, f.h / 2 - s, -1.4)
					q.p.Color = HOT:Lerp(WARM, s / f.h)
				end
			end
		elseif #f.gobs > 0 then
			for _, q in f.gobs do
				q.p:Destroy()
			end
			f.gobs = {}
		end
	end
end
local function bolt(from: Vector3, to: Vector3)
	local parts, n = {}, 7
	local last = from
	for i = 1, n do
		local at = from:Lerp(to, i / n) + (if i < n then V(math.random(-30, 30), math.random(-16, 16), math.random(-30, 30)) else V(0, 0, 0))
		local long = (at - last).Magnitude
		-- (round, and thinner on the way down: too far off for client/CombatFx's own bolt)
		local w = 2.6 - i * 0.24
		local p = piece("Lightning", V(long + 1, w, w), CFrame.lookAt((at + last) / 2, at) * A(0, math.rad(90), 0), rgb(214, 222, 255), M.Neon, 0.05)
		p.Shape = Enum.PartType.Cylinder
		table.insert(parts, p)
		last = at
	end
	over(0.3, function(k)
		for _, p in parts do
			p.Transparency = if k < 0.3 then 0.05 elseif k < 0.45 then 0.8 else 0.2 + 0.8 * (k - 0.45) / 0.55
		end
	end, function()
		for _, p in parts do
			p:Destroy()
		end
	end)
end
local function stepPlume(t: number)
	local L = g.lay
	local erupted = g.root:GetAttribute("Erupted") == true
	local cool = g.cool
	-- (each frame moves a third of them: they are slow)
	g.turn = (g.turn + 1) % 3
	local flash = math.max(0, 1 - (t - (g.flashAt or -9)) / 0.34)
	for i, q in g.puffs do
		if i % 3 == g.turn or flash > 0 then
			local u = (t / (if erupted then 64 else 96) + (q.k - 0.5) / q.of) % 1
			local at, wide = L.plume(q.k, u)
			-- (asleep: one thin white line of it)
			if cool > 0 then
				local thin = L.PLUME.from + V(sin(u * 7) * 9, 300 * u, 0)
				at, wide = at:Lerp(thin, cool), wide + (26 + 30 * u - wide) * cool
			end
			local fade = math.min(1, u * 9, (1 - u) * 5)
			q.o.put(F(g.origin + at) * A(0.1 * sin(t * 0.1 + q.k), q.k * 1.3 + t * 0.02, 0), V(wide, wide * 0.84, wide) * math.max(0.05, fade))
			-- lit from below where it leaves the crater, dark further up
			local low1 = math.clamp(1 - u * 5, 0, 1) * (0.7 + 0.3 * sin(t * 1.7 + q.k)) * (1 - cool)
			local c = Color3.new(1, 1, 1):Lerp(rgb(255, 158, 104), low1 * 0.75):Lerp(rgb(238, 240, 246), cool)
			q.o.part.Color = c:Lerp(rgb(236, 238, 255), flash * 0.7 * (if (q.k + (g.flashN or 0)) % 3 == 0 then 1 else 0.3))
		end
	end
	-- lightning in the smoke
	if #g.puffs > 0 and cool < 0.1 and t > (g.boltAt or 0) then
		if g.boltAt then
			local k = math.random(1, #g.puffs)
			local a = L.plume(k, 0.12 + math.random() * 0.4)
			g.flashAt, g.flashN = t, k
			bolt(g.origin + a + V(0, 60, 0), g.origin + a + V(math.random(-150, 150), -170, math.random(-60, 150)))
			sound("earth.rumble", g.origin + a, 0.7, 1.3)
		end
		g.boltAt = t + (if erupted then 2.6 else 6) + math.random() * (if erupted then 5 else 9)
	end
end
-- ash comes down round your eye, a few flakes of it still red; and lava near you lights what is near it
local function stepAir(eye: Vector3, t: number, dt: number)
	local out = g.cool > 0.5
	if not g.flakes then
		g.flakes = {}
		for i = 1, if g.low then 12 else 34 do
			local hot = i % 6 == 0
			table.insert(g.flakes, { p = egg("AshFlake", V(0.34, 0.12, 0.3) * (0.7 + (i * 0.37) % 1), F(0, -900, 0), if hot then WARM else rgb(120, 112, 116), if hot then M.Neon else M.SmoothPlastic), at = nil, k = i, hot = hot })
		end
	end
	for _, q in g.flakes do
		if not q.at or (q.at - eye).Magnitude > 46 then
			q.at = if out then nil else eye + V(math.random(-34, 34), if q.at then math.random(8, 24) else math.random(-10, 22), math.random(-34, 34))
		end
		if q.at then
			q.at += V(sin(t * 0.7 + q.k) * 1.6 - 1.4, if q.hot then 0.8 * sin(t + q.k) - 1.6 else -2.6 - (q.k % 4) * 0.5, cos(t * 0.6 + q.k) * 1.3) * dt
			q.p.CFrame = F(q.at) * A(t * 1.3 + q.k, q.k, t)
		else
			q.p.CFrame = F(0, -900, 0)
		end
	end
	if not g.low then
		if not g.lamps then
			g.lamps = {}
			for i = 1, 2 do
				local n = nozzle(eye)
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = rgb(255, 128, 58), 44, 0, false, n
				g.lamps[i] = { p = n, l = l }
			end
		end
		if t > (g.lampAt or 0) then
			g.lampAt = t + 0.25
			local at = (me() and me().CFrame.Position or eye) - g.origin
			local best = {}
			for ring = 0, 2 do
				for a = 0, 7 do
					local x, z = at.X + cos(a * 0.785) * ring * 22, at.Z + sin(a * 0.785) * ring * 22
					local f = g.rules.field(x, z)
					if f then
						local y = g.rules.level(f, World.time(), x, z, swellOf(f))
						if y > f.bed and math.abs(y - at.Y) < 40 then
							table.insert(best, V(x, y + 5, z))
							break
						end
					end
				end
			end
			for i, q in g.lamps do
				q.to = best[i]
			end
		end
		for _, q in g.lamps do
			local want = if q.to then 1.5 + 0.7 * (g.swell or 0) + 0.2 * sin(t * 6) else 0
			q.l.Brightness += (want * (1 - g.cool) - q.l.Brightness) * math.min(1, dt * 5)
			if q.to then
				q.p.CFrame = F(q.p.CFrame.Position:Lerp(g.origin + q.to, math.min(1, dt * 6)))
			end
		end
	end
end
-- the jets: a white ring that never moves; a whistle; then a column
local function stepJets(eye: Vector3, t: number)
	local now = clock()
	for k, j in g.rules.JETS do
		local at = g.origin + V(j[1], 0, j[2])
		local q = g.jets[k]
		if (V(eye.X, 0, eye.Z) - V(at.X, 0, at.Z)).Magnitude > 420 or g.cool > 0.5 then
			if q then
				q.n:Destroy()
				g.jets[k] = nil
			end
			continue
		end
		if not q then
			local y = if g.land then (lib("Hunter", "LandSkin") :: any).over(g.land, j[1], j[2]) else 60
			q = { n = nozzle(at + V(0, y + 1, 0), V(6, 1, 6)) }
			q.steam = emitter(q.n, { color = STEAM, size = { 5, 16 }, life = { 0.9, 1.5 }, speed = { 58, 84 }, spread = 4, clear = 0.35, rate = 60, drag = 0.6 })
			q.wisp = emitter(q.n, { color = STEAM, size = { 1.6, 5 }, life = { 0.8, 1.6 }, speed = { 5, 10 }, spread = 16, clear = 0.55, rate = 8, on = true })
			g.jets[k] = q
		end
		local state = g.rules.jet(k, now)
		if state ~= q.state then
			q.state = state
			q.steam.Enabled = state == "blow"
			q.wisp.Rate = (if state == "whistle" then 34 else 8) * (if g.low then 0.4 else 1)
			if state == "whistle" then
				sound("move.whoosh", q.n.CFrame.Position, 0.5, 2.1)
			elseif state == "blow" then
				sound("fire.whoosh", q.n.CFrame.Position, 0.9, 1.5)
				shake(q.n.CFrame.Position, 0.18, 60)
			end
		end
	end
end
-- the ash clouds: soft and slow; who is in one isn't seen from outside it
local function stepClouds(eye: Vector3, t: number, dt: number)
	local folk = Workspace:FindFirstChild("LiveNPCs")
	local mine = me() and me().CFrame.Position or eye
	local shown = t > (g.huntAt or 0)
	if shown then
		g.huntAt = t + 0.3
	end
	local hide: { [any]: boolean } = {}
	for _, c in g.clouds do
		local gone = (g.root:GetAttribute("Cloud" .. c.k) or 0) > clock() or g.cool > 0.4
		c.clear = math.clamp(c.clear + (if gone then 1 else -1) * dt / 1.6, 0, 1)
		local far = (c.at - eye).Magnitude
		if far < 520 then
			c.away = nil
			for _, q in c.puffs do
				local a = q.a + t * 0.06
				local at = c.at + V(q.off.X * cos(t * 0.05) - q.off.Z * sin(t * 0.05), q.off.Y + 1.5 * sin(t * 0.4 + q.a), q.off.X * sin(t * 0.05) + q.off.Z * cos(t * 0.05)) * (1 + 0.8 * c.clear)
				q.o.put(F(at) * A(0, a, 0), q.s * (1 + 0.5 * c.clear))
				-- (never a wall before your own eye)
				local near = math.clamp(((at - eye).Magnitude - q.s.X * 0.5) / 26, 0, 1)
				q.o.part.Transparency = 1 - (1 - c.clear) * (0.24 + 0.44 * near)
			end
			if shown and folk and c.clear < 0.5 then
				for _, m in folk:GetChildren() do
					local r = m:GetAttribute("Kind") ~= nil and m:FindFirstChild("HumanoidRootPart")
					if r and (V(r.CFrame.Position.X, 0, r.CFrame.Position.Z) - V(c.at.X, 0, c.at.Z)).Magnitude < g.rules.ASH.r and (r.CFrame.Position - mine).Magnitude > g.rules.ASH.near then
						hide[m] = true
					end
				end
			end
		elseif not c.away then
			c.away = true
			for _, q in c.puffs do
				q.o.part.Transparency = 1
			end
		end
	end
	if shown then
		for m in g.hidden do
			if not hide[m] then
				g.hidden[m] = nil
				if m.Parent then
					for _, d in m:GetDescendants() do
						if d:IsA("BasePart") or d:IsA("Decal") then
							d.LocalTransparencyModifier = 0
						end
					end
				end
			end
		end
		for m in hide do
			g.hidden[m] = true
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					d.LocalTransparencyModifier = 0.94
				end
			end
		end
	end
end

function World.step(dt: number)
	if not g then
		return
	end
	if not g.root.Parent then
		World.stop()
		return
	end
	local cam = Workspace.CurrentCamera
	local eye = cam and cam.CFrame.Position or g.origin
	local t = os.clock()
	g.dt = dt
	if t > (g.lookAt or 0) then
		g.lookAt = t + (if #g.queue > 0 then 0.6 else 1.5)
		look(g.root)
	end
	-- (a few at a time: the island comes in over some seconds)
	local slice = os.clock()
	while #g.queue > 0 and os.clock() - slice < 0.0025 do
		local p = table.remove(g.queue)
		if p.Parent then
			dressPart(p)
		end
	end
	for i = #g.runs, 1, -1 do
		local r = g.runs[i]
		local k = math.min(1, (t - r.t0) / r.long)
		pcall(r.f, k)
		if k >= 1 then
			table.remove(g.runs, i)
			if r.done then
				pcall(r.done)
			end
		end
	end
	local far = (V(eye.X, 0, eye.Z) - V(g.origin.X, 0, g.origin.Z)).Magnitude > 3200
	if far then
		return
	end
	stepLava(eye, t)
	stepPlates(eye, t, dt)
	stepFalls(eye, t)
	stepPlume(t)
	stepAir(eye, t, dt)
	stepJets(eye, t)
	stepClouds(eye, t, dt)
	local Moments = client("LavaMoments")
	if Moments then
		Moments.step(g, eye, t)
		client("LavaKettle").step(g, eye, t, g.dt or 0.016)
	end
	local Gauge = client("LavaGauge")
	if Gauge then
		Gauge.step(g.root, g.rules, World.time(), g.cool > 0.5)
	end
end

-- ── the moment's own ──
function World.hiss(at: Vector3, r: number)
	if not g then
		return
	end
	local n = nozzle(at, V(r, 1, r))
	local e = emitter(n, { color = STEAM, size = { r * 0.5, r * 1.3 }, life = { 0.8, 1.7 }, speed = { 6, 15 }, spread = 40, clear = 0.4, rate = 0, drag = 1 })
	pcall(function()
		e:Emit(if g.low then 5 else 14)
	end)
	sound("fire.sizzle", at, 0.7)
	task.delay(2, function()
		n:Destroy()
	end)
end
-- a rock out of the crater: up, over, down on its mark, and what is left of it
local function bomb(d: any)
	local at = V(d.at[1], d.at[2], d.at[3])
	local from = g.origin + V(0, 372, -170)
	local long = math.max(0.6, tonumber(d.time) or 2)
	local b, v = g.lay.plate(tonumber(d.n) or 1)
	local rock = place("LavaBomb", "plate" .. v, { b = b, mat = "Basalt", cf = F(0, -900, 0), scale = V(6, 6, 6) }, 20)
	local core = egg("BombHeat", V(6.2, 5.6, 6.2), F(0, -900, 0), WARM, M.Neon, 0)
	local n = nozzle(from)
	emitter(n, { color = rgb(255, 150, 70), to = rgb(70, 60, 64), size = { 4, 9 }, life = { 0.5, 1 }, speed = { 0, 2 }, spread = 180, clear = 0.3, rate = 34, light = 0.4, on = true })
	-- (the last part of its way: it comes in steep, so that you see it over you)
	local start = at + V((from.X - at.X) * 0.34, 260, (from.Z - at.Z) * 0.34)
	local down = math.min(long, 1.5)
	over(long, function(k)
		local s = k * long - (long - down)
		if s < 0 then
			return
		end
		local u = s / down
		local p = start:Lerp(at, u) - V(0, (start.Y - at.Y) * 0.25 * (u * u - u), 0)
		if rock then
			rock.put(F(p) * A(s * 6, s * 4, 0), V(6, 6, 6))
		end
		core.CFrame = F(p)
		n.CFrame = F(p)
	end, function()
		if rock then
			rock.part:Destroy()
		end
		core:Destroy()
		n:Destroy()
		if g then
			World.burst(at, tonumber(d.r) or 9)
		end
	end)
end
function World.burst(at: Vector3, r: number)
	if not g then
		return
	end
	sound("fire.explode", at, 0.8)
	shake(at, 0.5, 90)
	local n = nozzle(at + V(0, 1, 0), V(r, 1, r))
	local smoke = emitter(n, { color = rgb(255, 146, 72), to = rgb(66, 58, 64), size = { r * 0.5, r * 1.3 }, life = { 0.7, 1.6 }, speed = { 12, 34 }, spread = 60, clear = 0.25, rate = 0, drag = 2.4, light = 0.25 })
	local sparks = emitter(n, { texture = World.SPARK, color = HOT, to = WARM, size = { 1.1, 0.2 }, life = { 0.5, 1.1 }, speed = { 34, 66 }, spread = 60, clear = 0, rate = 0, light = 1, pull = V(0, -90, 0) })
	pcall(function()
		smoke:Emit(if g.low then 6 else 16)
		sparks:Emit(if g.low then 8 else 24)
	end)
	-- lumps of it, thrown outwards; they go dark where they lie
	local lumps = {}
	for i = 1, if g.low then 4 else 8 do
		local a = i * 2.4 + at.X
		lumps[i] = { p = egg("BombLump", V(1.6, 1.2, 1.4) * (0.7 + (i * 0.41) % 0.7), F(at), HOT, M.Neon), d = V(cos(a), 0, sin(a)) * r * (0.6 + (i * 0.33) % 0.6), up = 5 + (i * 3) % 6 }
	end
	local scar = egg("BombScar", V(r * 1.7, 0.7, r * 1.7), F(at), WARM, M.CrackedLava, 0)
	over(3.4, function(k)
		local u = math.min(1, k * 4.4)
		for i, q in lumps do
			q.p.CFrame = F(at + q.d * u + V(0, 4 * q.up * u * (1 - u) + 0.3, 0)) * A(i + u * 5, i, 0)
			q.p.Color = HOT:Lerp(CRUST, math.clamp(k * 1.7 - 0.2, 0, 1))
			q.p.Transparency = math.clamp((k - 0.75) * 4, 0, 1)
		end
		scar.Color = WARM:Lerp(CRUST, k)
		scar.Transparency = math.clamp((k - 0.6) * 2.5, 0, 1)
	end, function()
		for _, q in lumps do
			q.p:Destroy()
		end
		scar:Destroy()
		n:Destroy()
	end)
end
-- it has you: up, burning, and gone again
local function thrown(v: Vector3, kind: string)
	local r = me()
	if not r then
		return
	end
	pcall(function()
		r.AssemblyLinearVelocity = v
	end)
	sound(if kind == "jet" then "move.whoosh" else "fire.burst", r.CFrame.Position, 0.9)
	pcall(function()
		client("CombatFx").shake(if kind == "jet" then 0.3 else 0.55)
	end)
	local n = nozzle(r.CFrame.Position)
	local e = if kind == "burn"
		then emitter(n, { color = HOT, to = rgb(120, 40, 24), size = { 2.4, 0.6 }, life = { 0.3, 0.7 }, speed = { 1, 5 }, spread = 60, clear = 0.15, rate = 50, light = 0.7, on = true })
		else emitter(n, { color = STEAM, size = { 2.6, 6 }, life = { 0.4, 0.9 }, speed = { 1, 5 }, spread = 60, clear = 0.45, rate = 50, on = true })
	over(1.1, function(k)
		local now = me()
		if now then
			n.CFrame = F(now.CFrame.Position - V(0, 2, 0))
		end
		if k > 0.7 then
			e.Enabled = false
		end
	end, function()
		task.delay(0.8, function()
			n:Destroy()
		end)
	end)
end
function World.fx(d: any)
	if not g then
		World.start()
		if not g then
			return
		end
	end
	if d.bomb then
		bomb(d.bomb)
	end
	if d.burn then
		local r = me()
		local v = if r then r.AssemblyLinearVelocity else V(0, 0, 0)
		thrown(V(v.X * 0.7, tonumber(d.burn.up) or 70, v.Z * 0.7), if d.burn.boils then "steam" else "burn")
	end
	if d.thrown then
		thrown(V(d.thrown[1], d.thrown[2], d.thrown[3]), "burn")
	end
	if d.jet then
		local r = me()
		if r then
			local to = d.jet.to
			thrown(g.rules.arc(r.CFrame.Position, V(to[1], to[2], to[3]), Workspace.Gravity), "jet")
		end
	end
	if d.cask then
		-- cold water runs out over the edge, and the first of it freezes
		local from, to = V(d.cask.from[1], d.cask.from[2], d.cask.from[3]), V(d.cask.to[1], d.cask.to[2], d.cask.to[3])
		local drops = {}
		for i = 1, if g.low then 5 else 10 do
			drops[i] = egg("ColdWater", V(2.4, 1.6, 2.4), F(from), rgb(120, 196, 220), M.Glass, 0.25)
		end
		over(0.7, function(k)
			for i, p in drops do
				local u = math.clamp(k * 1.5 - i * 0.04, 0, 1)
				p.CFrame = F(from:Lerp(to, u) + V(sin(i * 2) * 2.4 * u, 5 * u * (1 - u) + 0.5, cos(i * 3) * 2.4 * u)) * A(i, u * 6, 0)
				p.Transparency = 0.25 + 0.75 * math.clamp((k - 0.7) * 3.4, 0, 1)
			end
		end, function()
			for _, p in drops do
				p:Destroy()
			end
		end)
		sound("aquatic.water", from, 0.9)
	end
	-- (the drummer's four drums, the rocks down the way, whoever helps in the crater)
	if d.drum or d.roll or d.crack or d.help then
		local Moments = client("LavaMoments")
		if Moments then
			Moments.show(g, d)
		end
	end
end

function World.stop()
	local old = g
	g = nil
	if not old then
		return
	end
	if old.conn then
		old.conn:Disconnect()
	end
	for m in old.hidden do
		pcall(function()
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					d.LocalTransparencyModifier = 0
				end
			end
		end)
	end
	local Moments = client("LavaMoments")
	if Moments then
		Moments.clear(old)
		client("LavaKettle").clear(old)
	end
	old.folder:Destroy()
	for _, c in old.shapes do
		if c then
			c.part:Destroy()
		end
	end
	local Gauge = client("LavaGauge")
	if Gauge then
		Gauge.stop()
	end
end
function World.start(): boolean
	local root = island()
	if not root then
		World.stop()
		return false
	end
	if g and g.root == root then
		return true
	end
	World.stop()
	local rules, lay = lib("Games", "BitLeveling", "LavaRules"), lib("Hunter", "LavaLay")
	if not rules or not lay then
		return false
	end
	local folder = Instance.new("Folder")
	folder.Name = "LavaWorld"
	folder:SetAttribute("ClientScene", true)
	folder.Parent = Workspace
	local origin = root:GetAttribute("Origin")
	g = {
		root = root, origin = if typeof(origin) == "Vector3" then origin else V(0, 0, 0), rules = rules, lay = lay, folder = folder, low = low(), slow = true, dt = 0, turn = 0, cool = 0,
		shapes = {}, made = {}, queue = {}, plates = {}, sheets = {}, frozen = {}, falls = {}, crusts = {}, veins = {}, puffs = {}, clouds = {}, jets = {}, hidden = {}, runs = {}, count = {}, hexes = {},
	}
	local mine = g
	-- (what client/LavaMoments and the films build with: this island's pieces, its shapes, its fire)
	mine.lib, mine.place, mine.burst, mine.hiss = lib, place, World.burst, World.hiss
	mine.time = clock
	mine.kit = function(): any
		return {
			low = mine.low,
			part = function(size: Vector3, cf: CFrame, color: Color3, material: any?, clear: number?): BasePart
				return piece("Moment", size, cf, color, material or M.SmoothPlastic, clear)
			end,
			egg = function(size: Vector3, cf: CFrame, color: Color3, material: any?, clear: number?): BasePart
				return egg("Moment", size, cf, color, material or M.SmoothPlastic, clear)
			end,
		}
	end
	task.spawn(function()
		-- (the ground's skin is laid first: the veins lie on it)
		for _ = 1, 40 do
			local skin = client("IslandSkin")
			local st = skin and skin.running and skin.running()
			if g ~= mine or not skin or not skin.running or st and st.root == root and st.land then
				break
			end
			task.wait(0.25)
		end
		if g == mine then
			local ok, err = pcall(build)
			if not ok then
				warn("[LavaWorld] " .. tostring(err))
			end
			mine.built, mine.slow = true, false -- (from here on shapes are made inside a frame: nothing there may rest)
		end
	end)
	g.conn = RunService.Heartbeat:Connect(function(dt)
		if g == mine then
			local ok, err = pcall(World.step, dt)
			if not ok and not mine.warned then
				mine.warned = true
				warn("[LavaWorld] " .. tostring(err))
			end
		end
	end)
	return true
end
-- waits for the island (client/HunterLive starts it once)
function World.watch()
	task.spawn(function()
		while true do
			pcall(World.start)
			task.wait(if g then 6 else 3)
		end
	end)
end

return World
