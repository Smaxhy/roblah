--[[
	THE OPENING'S PLACE (BitLeveling, ORIGINAL): a great red bridge over a wide black river. By
	night, in rain, it's broken in the middle: a Gate taller than its towers stands in the water
	behind it, the west half hangs, a bus is half over the edge. Twelve years on, at first light,
	it stands again: banners, a wall with names and flowers, people behind a rope.

	Built for client/OpeningCutscene alone, on this client, far from everything else, from parts
	(the cars, the bus and the rubble carry the world kit's roles, so client/KitDresser lays the
	models on them; without the kit they are still cars). It brings its own light and gives the
	game's back.

		local set = OpeningSet.build(parent, { lite, only = "dawn"?, stop = () -> bool })     yields
		set:look("night" | "dawn")          which of the two stands there, with its light and sky
		set:point(x, y, z) / set:at(x, y, z, yaw?)      places in its own studs: x along the bridge
		                                    (east +), y over the water, z toward the camera's side
		set:deck(x, z) -> CFrame            the road there, as it hangs now (somebody stands on this)
		set:tilt(degrees)                   the west end's hang (OpeningSet.HANG at rest)
		set:slide(studs)                    the bus, further out
		set:tip(degrees)                    and its nose down over the edge
		set:step(dt, eye)                   every frame: cables, water, flags, rain round the lens
		set:sky(name)                       "night" | "dawn" light only
		set.gate, set.skyGate               the two Gates (client/GateVfx)
		set:destroy()                       the light as it was, and everything gone
]]

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local OpeningSet = {}
OpeningSet.__index = OpeningSet

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB -- art: the opening film's own set (stone, sky, fire)
local M = Enum.Material
local CYL, BALL, WEDGE = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Wedge
local rad = math.rad

OpeningSet.ORIGIN = V(9000, 0, -9000) -- (nothing else of the game's is out here)
-- how it's laid out: the road's height, half its width, the towers, the break, the hinge it hangs from
local D, W, TX, TOP = 44, 17, 130, 176
local WEST, EAST, HINGE, FAR = -26, 34, -80, 330
OpeningSet.ROAD, OpeningSet.HALF, OpeningSet.TOWER, OpeningSet.TOP = D, W, TX, TOP
OpeningSet.WEST, OpeningSet.EAST, OpeningSet.HINGE = WEST, EAST, HINGE
OpeningSet.HANG = 13
OpeningSet.GATE = { x = 4, y = 96, z = -78, r = 118 }
OpeningSet.DAWN_GATE = { x = 40, y = 74, z = 0, r = 26 }

local RED = rgb(132, 44, 38)
local RED_DARK = rgb(94, 32, 32)
local CONCRETE = rgb(122, 124, 130)
local ROAD = rgb(42, 44, 50)
local STEEL = rgb(70, 74, 84)
local WARM = rgb(255, 208, 140)
local GLOW = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- (a soft round light: client/GateVfx's)
local BLUE = rgb(120, 190, 255)
local DARK_GLASS = rgb(44, 50, 64)
-- the morning's sun: low, a little to the right of the far tower as you walk out (from the bridge's
-- line, and up from the water). Lighting.ClockTime and GeographicLatitude in SKIES.dawn put it there
local SUN_ASIDE, SUN_UP = 12.5, 6.5
local SUN = V(math.cos(rad(SUN_UP)) * math.cos(rad(SUN_ASIDE)), math.sin(rad(SUN_UP)), math.cos(rad(SUN_UP)) * math.sin(rad(SUN_ASIDE)))
OpeningSet.SUN = SUN

local function optional(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end

-- ── making things ───────────────────────────────────────────────────────────
function OpeningSet:part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, props: any?): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = size
	p.Color = color
	p.Material = material or M.SmoothPlastic
	for k, v in props or {} do
		(p :: any)[k] = v
	end
	p.CFrame = self.base * cf
	p.Parent = parent
	self.made += 1
	-- (a few hundred a frame at most: the loading screen keeps moving)
	if self.made % self.chunk == 0 then
		task.wait()
		if self.stop and self.stop() then
			error("stopped", 0)
		end
	end
	return p
end
-- a round bar from a to b
local function between(a: Vector3, b: Vector3): CFrame
	local up = if math.abs((b - a).Unit.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0)
	return CFrame.lookAt((a + b) / 2, b, up) * A(0, rad(90), 0)
end
function OpeningSet:rod(parent: Instance, a: Vector3, b: Vector3, d: number, color: Color3, material: Enum.Material?, props: any?): BasePart
	local p = self:part(parent, V((b - a).Magnitude, d, d), between(a, b), color, material, props);
	(p :: any).Shape = CYL
	return p
end
-- (a disc or a drum standing on its flat side)
function OpeningSet:drum(parent: Instance, at: Vector3, d: number, h: number, color: Color3, material: Enum.Material?, props: any?): BasePart
	local p = self:part(parent, V(h, d, d), F(at) * A(0, 0, rad(90)), color, material, props);
	(p :: any).Shape = CYL
	return p
end
function OpeningSet:wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, props: any?): BasePart
	local p = self:part(parent, size, cf, color, material, props);
	(p :: any).Shape = WEDGE
	return p
end
function OpeningSet:ball(parent: Instance, at: Vector3, d: number, color: Color3, material: Enum.Material?, props: any?): BasePart
	local p = self:part(parent, V(d, d, d), F(at), color, material, props);
	(p :: any).Shape = BALL
	return p
end
-- (a long low round thing: whatever the size, no corner on it)
function OpeningSet:egg(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, props: any?): BasePart
	local p = self:part(parent, size, cf, color, material, props)
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Parent = p
	return p
end
-- a soft round light, drawn out from a to b (FaceCamera: it has no edge from anywhere)
function OpeningSet:soft(host: BasePart, a: CFrame, b: CFrame, w0: number, w1: number, color: Color3, alpha: number, bright: number?): Beam
	local p, q, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	p.CFrame, q.CFrame = a, b
	beam.Attachment0, beam.Attachment1 = p, q
	beam.FaceCamera, beam.Segments = true, 1
	beam.Texture, beam.TextureMode, beam.TextureSpeed = GLOW, Enum.TextureMode.Stretch, 0
	beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 1, bright or 1.5
	beam.Color, beam.Transparency = ColorSequence.new(color), NumberSequence.new(1 - alpha)
	beam.Width0, beam.Width1 = w0, w1
	p.Parent, q.Parent, beam.Parent = host, host, host
	return beam
end
-- (what the world kit has a model for, and what is only there without it)
local function role(p: BasePart, name: string, turn: number?): BasePart
	p:SetAttribute("WorldRole", name)
	if turn then
		p:SetAttribute("WorldTurn", turn)
	end
	return p
end
local function covered(p: BasePart): BasePart
	p:SetAttribute("WorldCover", true)
	return p
end
local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local function lamp(p: BasePart, color: Color3, range: number, bright: number): PointLight
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
	l.Parent = p
	return l
end

-- ── the bridge ──────────────────────────────────────────────────────────────
-- a stretch of deck, its middle at x (in `cf`'s own studs, the road's top at y 0)
function OpeningSet:stretch(f: Instance, cf: CFrame, x0: number, x1: number, detail: number)
	local L, x = x1 - x0, (x0 + x1) / 2
	local function at(dx: number, y: number, z: number): CFrame
		return cf * F(x + dx, y, z)
	end
	table.insert(self.roads, self:part(f, V(L, 1.6, 26.4), at(0, -0.8, 0), ROAD, M.Asphalt, { Name = "Road", Reflectance = 0.06 }))
	for _, s in { -1, 1 } do
		-- the walkway, its kerb, and the red edge of the deck
		self:part(f, V(L, 1.8, 4), at(0, -0.35, s * 15), CONCRETE, M.Concrete, { Name = "Walk" })
		self:part(f, V(L, 0.7, 0.5), at(0, 0.25, s * 13), rgb(196, 198, 200), M.Concrete, { Name = "Kerb" })
		self:part(f, V(L, 3, 0.9), at(0, -1.1, s * 17.4), RED, M.Metal, { Name = "Edge" })
		-- the truss under it: two chords, posts, and the slanted bars between
		local a, b = (cf * F(x0, -10, s * 15)).Position, (cf * F(x1, -10, s * 15)).Position
		self:rod(f, a, b, 1.3, RED_DARK, M.Metal, { Name = "Chord" })
		-- (far off on a small device: only the chord's line)
		local n = if detail >= 2 then 2 elseif detail < 1 and self.lite then 0 else 1
		for i = 0, n - 1 do
			local p0, p1 = x0 + L * i / n, x0 + L * (i + 1) / n
			local mid = (p0 + p1) / 2
			self:rod(f, (cf * F(p0, -1.6, s * 15)).Position, (cf * F(mid, -10, s * 15)).Position, 0.8, RED_DARK, M.Metal, { Name = "Bar" })
			self:rod(f, (cf * F(mid, -10, s * 15)).Position, (cf * F(p1, -1.6, s * 15)).Position, 0.8, RED_DARK, M.Metal, { Name = "Bar" })
		end
		-- the rail
		if detail >= 1 then
			for _, y in if detail >= 2 then { 1.9, 3.5 } else { 3.3 } do
				self:rod(f, (cf * F(x0, y, s * 16.6)).Position, (cf * F(x1, y, s * 16.6)).Position, if y > 3 then 0.42 else 0.24, RED, M.Metal, { Name = "Rail" })
			end
			local posts = if detail >= 2 then 4 else 2
			for i = 0, posts - 1 do
				local px = x0 + L * (i + 0.5) / posts
				self:rod(f, (cf * F(px, 0.4, s * 16.6)).Position, (cf * F(px, 3.6, s * 16.6)).Position, 0.36, RED_DARK, M.Metal, { Name = "Post" })
			end
		end
	end
	if detail >= 2 then
		self:rod(f, (cf * F(x0, -10, -15)).Position, (cf * F(x0, -10, 15)).Position, 0.9, RED_DARK, M.Metal, { Name = "Bar" })
	end
	-- the lines on the road
	if detail >= 1 then
		for _, z in { -12, 12 } do
			self:part(f, V(L, 0.06, 0.35), at(0, 0.03, z), rgb(206, 206, 200), M.SmoothPlastic, { Name = "Line" })
		end
		self:part(f, V(L, 0.06, 0.4), at(0, 0.03, 0), rgb(228, 176, 56), M.SmoothPlastic, { Name = "Line" })
		for i = 0, 1 do
			for _, z in { -6.2, 6.2 } do
				self:part(f, V(L * 0.24, 0.06, 0.35), at(L * (i * 0.5 - 0.25), 0.03, z), rgb(206, 206, 200), M.SmoothPlastic, { Name = "Line" })
			end
		end
	end
end

function OpeningSet:tower(f: Instance, x: number)
	local stages = { { -10, 40, 10.5, 8 }, { 40, 108, 8.8, 6.8 }, { 108, TOP, 7.2, 5.6 } }
	for _, s in { -1, 1 } do
		local z = s * 21.5
		for i, st in stages do
			local y0, y1, w, d = st[1], st[2], st[3], st[4]
			self:part(f, V(w, y1 - y0, d), F(x, (y0 + y1) / 2, z), RED, M.Metal, { Name = "Leg", CastShadow = true })
			-- ribs up its faces and a collar where it narrows: it reads as plates, not as a post
			if not self.lite then
				for _, k in { -1, 1 } do
					self:part(f, V(1, y1 - y0, d + 0.9), F(x + k * w * 0.32, (y0 + y1) / 2, z), RED_DARK, M.Metal, { Name = "Rib" })
				end
			end
			self:part(f, V(w + 1.8, 1.8, d + 1.8), F(x, y1 - 0.9, z), RED_DARK, M.Metal, { Name = "Collar" })
			if i < 3 then
				-- (its shoulders: the wide stage slopes into the next)
				for _, k in { -1, 1 } do
					self:wedge(f, V(d, 5, 1), F(x + k * (stages[i + 1][3] / 2 + 0.5), y1 + 2.5, z) * A(0, rad(-90 * k), 0), RED, M.Metal, { Name = "Shoulder" })
				end
			end
		end
		-- the pier it stands on, round at both ends, and the foam at its foot
		for _, k in { -1, 1 } do
			self:drum(f, V(x, -2, z + k * 5), 20, 20, CONCRETE, M.Concrete, { Name = "Pier" })
		end
		self:part(f, V(20, 20, 10), F(x, -2, z), CONCRETE, M.Concrete, { Name = "Pier" })
		for _, k in { -1, 1 } do
			self:drum(f, V(x, 0.35, z + k * 5), 23, 0.3, rgb(150, 172, 190), M.SmoothPlastic, { Name = "Foam", Transparency = 0.45 })
		end
		-- a cap and its light
		self:drum(f, V(x, TOP + 1, z), 6, 2.4, RED_DARK, M.Metal, { Name = "Cap" })
		self:rod(f, V(x, TOP + 2, z), V(x, TOP + 9, z), 0.5, STEEL, M.Metal, { Name = "Mast" })
		local b = self:ball(f, V(x, TOP + 9.4, z), 1.7, rgb(255, 60, 50), M.Neon, { Name = "Beacon" })
		table.insert(self.beacons, b)
	end
	-- the beams across, each on two haunches, and the great crosses between them
	for _, y in { D - 5, 110, TOP - 6 } do
		local h = if y > 160 then 12 else 7
		self:part(f, V(6.4, h, 37), F(x, y, 0), RED, M.Metal, { Name = "Beam", CastShadow = true })
		self:part(f, V(7.4, 1.2, 37), F(x, y + h / 2, 0), RED_DARK, M.Metal, { Name = "Beam" })
		self:part(f, V(7.4, 1.2, 37), F(x, y - h / 2, 0), RED_DARK, M.Metal, { Name = "Beam" })
		for _, s in { -1, 1 } do
			self:wedge(f, V(5.6, 9, 8), F(x, y - h / 2 - 4.5, s * 14.2) * A(0, if s > 0 then 0 else rad(180), rad(180)) * A(0, rad(180), 0), RED, M.Metal, { Name = "Haunch" })
		end
	end
	for _, q in { { 60, 104 }, { 115, TOP - 14 } } do
		for _, k in { -2, 2 } do
			self:rod(f, V(x + k, q[1], -18), V(x + k, q[2], 18), 1.7, RED, M.Metal, { Name = "Cross" })
			self:rod(f, V(x + k, q[1], 18), V(x + k, q[2], -18), 1.7, RED, M.Metal, { Name = "Cross" })
		end
	end
end

-- how high the great cable hangs over x
local function cable(x: number): number
	local a = math.abs(x)
	if a <= TX then
		return D + 13 + (TOP - 1 - D - 13) * (a / TX) ^ 2
	end
	local k = (a - TX) / (FAR - TX)
	return (TOP - 1) + (D + 2 - TOP + 1) * k - math.sin(k * math.pi) * 9
end
OpeningSet.cable = cable

function OpeningSet:cables(f: Instance, x0: number, x1: number, z: number, hangers: boolean?)
	local step = if self.lite then 26 else 13
	local n = math.max(1, math.floor(math.abs(x1 - x0) / step + 0.5))
	local prev = V(x0, cable(x0), z)
	for i = 1, n do
		local x = x0 + (x1 - x0) * i / n
		local p = V(x, cable(x), z)
		self:rod(f, prev, p, 1.5, RED_DARK, M.Metal, { Name = "Cable" })
		prev = p
		if hangers and math.abs(math.abs(x) - TX) > 4 and cable(x) - D > 6 then
			self:rod(f, p, V(x, D + 0.5, z), 0.36, STEEL, M.Metal, { Name = "Hanger" })
		end
	end
end

-- a torn cable: hung from one end, swinging (set:step moves it)
function OpeningSet:torn(f: Instance, from: Vector3, long: number, thick: number, lean: number, swing: number, color: Color3?): any
	local n = if self.lite then (if thick < 0.5 then 2 else 4) else 7
	local s: any = { from = from, seg = long / n, parts = {}, lean = lean, swing = swing, w = 0.55 + self.rng:NextNumber() * 0.5, o = self.rng:NextNumber() * 6 }
	for i = 1, n do
		local d = thick * (1 - 0.35 * (i - 1) / n)
		table.insert(s.parts, self:rod(f, from - V(0, (i - 1) * s.seg, 0), from - V(0, i * s.seg, 0), d, color or RED_DARK, M.Metal, { Name = "Torn" }))
	end
	table.insert(self.swings, s)
	return s
end

function OpeningSet:lampPost(f: Instance, cf: CFrame, side: number, o: any?): BasePart
	local q = o or {}
	local function p(x: number, y: number, z: number): Vector3
		return (cf * F(x, y, z)).Position
	end
	self:rod(f, p(0, 0, 0), p(0, 2, 0), 1.1, STEEL, M.Metal, { Name = "Lamp" })
	self:rod(f, p(0, 1.6, 0), p(0, 15, 0), 0.5, STEEL, M.Metal, { Name = "Lamp" })
	self:rod(f, p(0, 14.8, 0), p(0, 17, -side * 1.8), 0.4, STEEL, M.Metal, { Name = "Lamp" })
	self:rod(f, p(0, 17, -side * 1.6), p(0, 17.2, -side * 5), 0.4, STEEL, M.Metal, { Name = "Lamp" })
	-- (a steel hood, and the glass under it)
	local at = cf * F(0, 17.1, -side * 5.6)
	self:egg(f, V(1.8, 1.1, 4.6), at, STEEL, M.Metal, { Name = "LampHood" })
	local head = self:egg(f, V(1.2, 0.7, 3.2), at * F(0, -0.36, 0), if q.dark then DARK_GLASS else WARM, if q.dark then M.Glass else M.Neon, { Name = "LampHead" })
	local l = nil
	if q.light then
		l = lamp(head, WARM, 34, 1.5)
		if q.flicker then
			table.insert(self.flickers, { p = head, l = l, o = self.rng:NextNumber() * 9 })
		end
	end
	if q.both then
		table.insert(self.lampHeads, { p = head, l = l }) -- (out by day)
	end
	return head
end

-- ── what was driving over it ────────────────────────────────────────────────
-- (their own front is -Z; without the kit's model: a bonnet, glass all round, wheels, lights)
function OpeningSet:car(f: Instance, cf: CFrame, color: Color3, kind: string?, o: any?): Model
	local q = o or {}
	local m = Instance.new("Model")
	m.Name = "Car"
	m.Parent = f
	role(self:part(m, V(6.4, 2.4, 13), cf * F(0, 2, 0), color, M.SmoothPlastic, { Name = "Body" }), kind or "car_sedan")
	local glass = rgb(26, 32, 42)
	covered(self:part(m, V(5.4, 1.9, 4), cf * F(0, 4.1, 0.8), glass, M.Glass, { Name = "Cabin" }))
	covered(self:wedge(m, V(5.4, 1.9, 2.4), cf * F(0, 4.1, -2.4), glass, M.Glass, { Name = "Cabin" }))
	covered(self:wedge(m, V(5.4, 1.9, 2), cf * F(0, 4.1, 3.8) * A(0, math.pi, 0), glass, M.Glass, { Name = "Cabin" }))
	covered(self:part(m, V(4.9, 0.25, 4), cf * F(0, 5.12, 0.8), color, M.SmoothPlastic, { Name = "Roof" }))
	for _, z in { -6.4, 6.4 } do
		local b = covered(self:part(m, V(6.5, 0.9, 0.9), cf * F(0, 1.3, z), rgb(40, 42, 48), M.SmoothPlastic, { Name = "Bumper" }));
		(b :: any).Shape = CYL
	end
	for _, sx in { -2.9, 2.9 } do
		for _, sz in { -4.2, 4.2 } do
			local w = role(self:part(m, V(1, 2.4, 2.4), cf * F(sx, 1.2, sz), rgb(20, 20, 22), M.SmoothPlastic, { Name = "Wheel" }), "wheel");
			(w :: any).Shape = CYL
		end
		local on = q.lights ~= false
		local h = self:part(m, V(0.3, 0.8, 0.8), cf * F(sx * 0.78, 2.3, -6.5) * A(0, rad(90), 0), if on then rgb(255, 244, 214) else rgb(120, 124, 130), if on then M.Neon else M.Glass, { Name = "Head" });
		(h :: any).Shape = CYL
		local t = self:part(m, V(1.3, 0.45, 0.2), cf * F(sx * 0.75, 2.5, 6.55), rgb(230, 30, 30), if on then M.Neon else M.Glass, { Name = "Tail" })
		if q.hazard then
			table.insert(self.hazards, t)
			table.insert(self.hazards, h)
		end
	end
	return m
end

function OpeningSet:makeBus(f: Instance, cf: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "Bus"
	m.Parent = f
	local c = rgb(34, 132, 104)
	-- (it runs along its own Z, its nose at -Z)
	role(self:part(m, V(7, 6.6, 30), cf * F(0, 4.7, 0), c, M.SmoothPlastic, { Name = "Body", CastShadow = true }), "bus")
	covered(self:part(m, V(7.2, 2.6, 27.4), cf * F(0, 5.7, 0.6), rgb(24, 30, 40), M.Glass, { Name = "Windows" }))
	covered(self:part(m, V(6.2, 3, 0.4), cf * F(0, 5.4, -14.95), rgb(24, 30, 40), M.Glass, { Name = "Windscreen" }))
	covered(self:part(m, V(7.3, 0.6, 30.1), cf * F(0, 3.1, 0), rgb(236, 238, 240), M.SmoothPlastic, { Name = "Stripe" }))
	for _, s in { -1, 1 } do
		covered(self:rod(m, (cf * F(s * 2.7, 7.6, -14.8)).Position, (cf * F(s * 2.7, 7.6, 14.8)).Position, 1.7, c, M.SmoothPlastic, { Name = "Roof" }))
		for _, z in { -9.4, 7.6, 10.4 } do
			local w = role(self:part(m, V(1.1, 3, 3), cf * F(s * 3.1, 1.5, z), rgb(18, 18, 20), M.SmoothPlastic, { Name = "Wheel" }), "wheel");
			(w :: any).Shape = CYL
		end
		local h = self:part(m, V(0.3, 1, 1), cf * F(s * 2.5, 2.4, -15.1) * A(0, rad(90), 0), rgb(255, 244, 214), M.Neon, { Name = "Head" });
		(h :: any).Shape = CYL
		table.insert(self.hazards, self:part(m, V(1, 0.7, 0.2), cf * F(s * 2.7, 2.6, 15.1), rgb(255, 60, 36), M.Neon, { Name = "Tail" }))
	end
	-- its lights are still on inside, all but two; and there are people at the windows
	local glow = self:part(m, V(1, 1, 1), cf * F(0, 6, 4), WARM, M.SmoothPlastic, { Name = "Glow", Transparency = 1 })
	local light = lamp(glow, rgb(255, 214, 160), 18, 1.4)
	local shade = rgb(44, 30, 26)
	for i = 0, 5 do
		local z = -10.6 + i * 4.2
		for _, s in { -1, 1 } do
			if i ~= 1 and i ~= 4 then
				local p = self:part(m, V(0.06, 2.3, 3.4), cf * F(s * 3.64, 6.2, z), rgb(255, 208, 140), M.Neon, { Name = "Lit", Transparency = 0.22 })
				if i == 3 then
					table.insert(self.flickers, { p = p, l = if s < 0 then light else nil, clear = 0.22, o = 4 })
				end
			end
			-- (each a shape against the light: head and shoulders, one with a hand on the glass, one small)
			for _, q in { { 0, -0.8, 1 }, { 0, 0.9, 0.9 }, { 2, 0.2, 1, true }, { 3, -0.7, 0.66 }, { 5, 0.5, 0.95 } } do
				if q[1] == i and (s < 0 or not self.lite) then
					local k = q[3]
					self:part(m, V(0.05, 0.75 * k, 1.5 * k), cf * F(s * 3.69, 5.05 + 0.375 * k, z + q[2]), shade, M.SmoothPlastic, { Name = "Rider" })
					self:part(m, V(0.05, 0.95 * k, 0.95 * k), cf * F(s * 3.69, 5.05 + 1.2 * k, z + q[2]), shade, M.SmoothPlastic, { Name = "Rider", Shape = CYL })
					if q[4] then
						self:part(m, V(0.05, 1.1, 0.4), cf * F(s * 3.69, 6.3, z + q[2] + s * 1) * A(rad(-s * 18), 0, 0), shade, M.SmoothPlastic, { Name = "Rider" })
						self:part(m, V(0.05, 0.5, 0.5), cf * F(s * 3.69, 6.95, z + q[2] + s * 1.2), shade, M.SmoothPlastic, { Name = "Rider", Shape = CYL })
					end
				end
			end
		end
	end
	return m
end

-- ── the water ───────────────────────────────────────────────────────────────
function OpeningSet:river(f: Instance)
	-- (it runs on into the haze: two sheets, for the longest a part can be)
	for _, x in { -1000, 1000 } do
		for _, z in { -1000, 1000 } do
			local p = self:part(f, V(2000, 4, 2000), F(x, -2, z), rgb(13, 24, 40), M.SmoothPlastic, { Name = "Water", Reflectance = 0.18 })
			table.insert(self.water, p)
		end
	end
	-- the swell: long round backs just out of it, always on their way
	local n = if self.lite then 20 else 78
	for i = 1, n do
		local z = 26 + (i / n) ^ 1.2 * 300
		local x = self.rng:NextNumber(-230, 230)
		local d = self.rng:NextNumber(3, 6)
		local p = self:part(f, V(self.rng:NextNumber(30, 96), d, self.rng:NextNumber(12, 30)), F(x, -d, z), rgb(17, 32, 52), M.SmoothPlastic, { Name = "Swell", Reflectance = 0.2 })
		local round = Instance.new("SpecialMesh") -- (a long low back, not a plank)
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = p
		table.insert(self.swells, { p = p, x = x, z = z, d = d, yaw = rad(self.rng:NextNumber(-13, 13)), o = self.rng:NextNumber() * 6, w = self.rng:NextNumber(0.5, 1), up = self.rng:NextNumber(0.35, 1.1) })
	end
	-- and long thin lines on it, three rafts of them, each going its own slow way
	for i = 1, 3 do
		local host = self:part(f, V(0.2, 0.2, 0.2), F(0, 0.5, 0), BLUE, M.SmoothPlastic, { Name = "Lines", Transparency = 1 })
		local raft: any = { host = host, beams = {}, o = i * 2.1, way = if i == 2 then -1 else 1 }
		local many = if self.lite then 6 else 13
		for k = 1, many do
			local z = 24 + ((k + i / 3 - 1) / many) ^ 1.3 * 320
			local half, x, lean = self.rng:NextNumber(34, 84), self.rng:NextNumber(-170, 170), self.rng:NextNumber(-7, 7)
			local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
			a.CFrame, b.CFrame = F(x - half, 0, z - lean), F(x + half, 0, z + lean)
			beam.Attachment0, beam.Attachment1 = a, b
			beam.FaceCamera, beam.Segments = true, 1
			beam.Texture, beam.TextureMode, beam.TextureSpeed = GLOW, Enum.TextureMode.Stretch, 0
			beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 1, 1.4
			beam.Transparency = NumberSequence.new(self.rng:NextNumber(0.5, 0.72))
			local w = self.rng:NextNumber(0.9, 2)
			beam.Width0, beam.Width1 = w, w
			a.Parent, b.Parent, beam.Parent = host, host, host
			table.insert(raft.beams, beam)
		end
		table.insert(self.rafts, raft)
	end
end

-- a light lies on the water as short broken strokes, nearer the lens each longer and further apart
function OpeningSet:shine(f: Instance, x: number, z0: number, z1: number, wide: number, n: number, color: Color3, bright: number?)
	local host = self:part(f, V(0.2, 0.2, 0.2), F(x, 0, z0), color, M.SmoothPlastic, { Name = "Shine", Transparency = 1 })
	for i = 1, n do
		local k = ((i - 0.5) / n) ^ 1.7
		local z = z0 + (z1 - z0) * k
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		local half = math.min(wide * 0.4, self.rng:NextNumber(5, 15) * (1.3 - k * 0.6))
		local dx = self.rng:NextNumber(-0.5, 0.5) * wide * (1 - k * 0.35)
		a.CFrame, b.CFrame = F(dx - half, 0.7, z - z0), F(dx + half, 0.7, z - z0)
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.Segments = 1
		beam.Texture, beam.TextureMode, beam.TextureSpeed = GLOW, Enum.TextureMode.Stretch, 0
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 1, 2
		beam.Color = ColorSequence.new(color)
		local alpha = math.clamp((bright or 0.5) * self.rng:NextNumber(0.6, 1.25), 0, 0.95)
		beam.Transparency = NumberSequence.new(1 - alpha)
		local w = self.rng:NextNumber(1, 2.4) * (0.7 + k * 0.7)
		beam.Width0, beam.Width1 = w, w
		a.Parent, b.Parent, beam.Parent = host, host, host
		table.insert(self.shines, { b = beam, w = w, o = self.rng:NextNumber() * 6, s = self.rng:NextNumber(1.2, 3) })
	end
end

function OpeningSet:ship(f: Instance)
	local m = Instance.new("Model")
	m.Name = "Ship"
	m.Parent = f
	local cf = F(104, -1, 118) * A(rad(2), rad(64), rad(-4))
	local hull, white = rgb(30, 40, 58), rgb(214, 218, 222)
	self:part(m, V(18, 9, 60), cf * F(0, 3, 0), hull, M.Metal, { Name = "Hull" })
	-- a bow that cuts, a stern that's round
	for _, s in { -1, 1 } do
		self:wedge(m, V(9, 24, 9), cf * F(s * 4.5, 3, -42) * A(0, 0, rad(s * 90)) * A(0, 0, 0), hull, M.Metal, { Name = "Bow" }).CFrame = self.base * cf * F(s * 4.5, 3, -42) * CFrame.fromMatrix(V(0, 0, 0), V(0, s, 0), V(-s, 0, 0)) * A(0, 0, 0)
	end
	self:drum(m, (cf * F(0, 3, 29)).Position, 18, 8.8, hull, M.Metal, { Name = "Stern" })
	self:part(m, V(18.4, 0.8, 60), cf * F(0, 7.2, 0), rgb(180, 46, 40), M.Metal, { Name = "Band" })
	-- three decks, each its row of lit windows
	for i, q in { { 14, 5, 38, 6 }, { 12, 4.6, 28, 8 }, { 9, 4.2, 14, 4 } } do
		local y = 7.6 + (if i == 1 then 2.5 elseif i == 2 then 7.3 else 11.7)
		self:part(m, V(q[1], q[2], q[3]), cf * F(0, y, q[4]), white, M.SmoothPlastic, { Name = "Deck" })
		self:part(m, V(q[1] + 1, 0.4, q[3] + 1), cf * F(0, y + q[2] / 2, q[4]), rgb(120, 126, 136), M.Metal, { Name = "Deck" })
		for k = 0, math.floor(q[3] / 4.6) - 1 do
			local z = q[4] - q[3] / 2 + 2.6 + k * 4.6
			for _, s in { -1, 1 } do
				if s == 1 or not self.lite then
					local w = self:part(m, V(0.2, 1.7, 1.7), cf * F(s * (q[1] / 2 + 0.05), y + 0.2, z), rgb(255, 214, 150), M.Neon, { Name = "Window" });
					(w :: any).Shape = CYL
				end
			end
		end
	end
	local function at(x: number, y: number, z: number): Vector3
		return (cf * F(x, y, z)).Position
	end
	self:rod(m, at(0, 20, 12), at(0, 29, 14), 4.4, rgb(180, 46, 40), M.Metal, { Name = "Funnel" })
	self:rod(m, at(0, 21, 0), at(0, 38, 0), 0.6, white, M.Metal, { Name = "Mast" })
	self:rod(m, at(-4, 32, 0), at(4, 32, 0), 0.4, white, M.Metal, { Name = "Mast" })
	self:rod(m, at(0, 36, 0), at(0, 8, -38), 0.16, STEEL, M.Metal, { Name = "Stay" })
	table.insert(self.beacons, self:ball(m, at(0, 38.4, 0), 1.3, rgb(255, 60, 50), M.Neon, { Name = "Beacon" }))
	self:ball(m, at(-9, 12, -22), 1.1, rgb(80, 255, 150), M.Neon, { Name = "Side" })
	-- its searchlight: a long pale cone that goes over the water and the bridge
	local head = self:part(m, V(2.4, 2.4, 2.4), cf * F(0, 21.6, -4), rgb(236, 242, 255), M.Neon, { Name = "Searchlight" });
	(head :: any).Shape = BALL
	self.search = self:searchlight(f, at(0, 21.6, -4), 210, rgb(200, 220, 255))
end

-- (a soft light drawn out along a beam: the picture is a round glow, so it has no edge anywhere. A wide
-- pale one with a bright one in it, both starting a little behind the lamp, where the glow is still thin)
function OpeningSet:searchlight(f: Instance, from: Vector3, long: number, color: Color3): any
	local host = self:part(f, V(0.2, 0.2, 0.2), F(from), color, M.SmoothPlastic, { Name = "Beam", Transparency = 1 })
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.CFrame, b.CFrame = F(0, 0, long * 0.12), F(0, 0, -long * 1.1)
	a.Parent, b.Parent = host, host
	local beams = {}
	for _, q in { { 3, 0.34, 0.5 }, { 2, 0.13, 0.15 } } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera, beam.Segments = true, 1
		beam.Texture, beam.TextureMode, beam.TextureSpeed = GLOW, Enum.TextureMode.Stretch, 0
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 1, 1.6
		beam.Color = ColorSequence.new(color)
		beam.Width0, beam.Width1 = q[1], long * q[2]
		beam.Parent = host
		table.insert(beams, { beam, 1 - q[3] })
	end
	local light: any = {
		aim = function(to: Vector3)
			host.CFrame = self.base * CFrame.lookAt(from, to)
		end,
		-- (how strong: 1 is all of it)
		dim = function(k: number)
			for _, e in beams do
				local b = e[2] * k
				e[1].Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 1 - b), NumberSequenceKeypoint.new(0.5, 1 - b * 0.5), NumberSequenceKeypoint.new(1, 1) })
			end
		end,
	}
	light.dim(1)
	return light
end

-- something for the lens to go past: a channel buoy, its lamp turning over
function OpeningSet:buoy(f: Instance, x: number, z: number)
	local m = Instance.new("Model")
	m.Name = "Buoy"
	m.Parent = f
	local cf = F(x, 0, z) * A(rad(9), 0, rad(-13))
	local function at(px: number, y: number, pz: number): Vector3
		return (cf * F(px, y, pz)).Position
	end
	local p = self:part(m, V(2.4, 8, 8), cf * F(0, 0.6, 0) * A(0, 0, rad(90)), rgb(150, 40, 34), M.Metal, { Name = "Float" });
	(p :: any).Shape = CYL
	for i = 0, 3 do
		local a = rad(45 + i * 90)
		self:rod(m, at(math.cos(a) * 3, 1.6, math.sin(a) * 3), at(math.cos(a) * 0.9, 10, math.sin(a) * 0.9), 0.36, rgb(150, 40, 34), M.Metal, { Name = "Frame" })
	end
	self:rod(m, at(-1.6, 6, -1.6), at(1.6, 6, 1.6), 0.24, STEEL, M.Metal, { Name = "Frame" })
	local l = self:part(m, V(1.4, 1.5, 1.5), cf * F(0, 10.8, 0) * A(0, 0, rad(90)), rgb(255, 70, 50), M.Neon, { Name = "Beacon" });
	(l :: any).Shape = CYL
	lamp(l, rgb(255, 70, 50), 20, 2)
	table.insert(self.beacons, l)
	table.insert(self.floats, { m = m, at = V(x, 0, z), o = 1 })
end

-- ── far off: a city that is only its lights, and the hills it stands between ─
function OpeningSet:city(f: Instance)
	local n = if self.lite then 46 else 170
	local colors = { rgb(255, 206, 140), rgb(255, 224, 178), rgb(176, 206, 255), rgb(255, 178, 110), rgb(140, 200, 255) }
	for i = 1, n do
		-- (both ends of the bridge and the bank behind the Gate; high ones in clusters: towers)
		local r = self.rng
		local side = i % 3
		local x, z
		if side == 0 then
			x, z = r:NextNumber(-900, 900), r:NextNumber(-860, -760)
		else
			local s = if side == 1 then -1 else 1
			x, z = s * r:NextNumber(430, 700), r:NextNumber(-560, 60)
		end
		local group = math.floor(x / 90)
		local high = 26 + 90 * ((math.sin(group * 12.9898) * 43758.5453) % 1) ^ 2
		x = group * 90 + ((x % 90) / 90) ^ 1 * 46
		local s = r:NextNumber(1.5, 3.4)
		self:ball(f, V(x, 6 + r:NextNumber() ^ 1.3 * high, z), s, colors[r:NextInteger(1, #colors)], M.Neon, { Name = "CityLight" })
	end
end
function OpeningSet:hills(f: Instance)
	local n = if self.lite then 9 else 16
	for i = 1, n do
		local r = self.rng
		local a = i / n
		local x, z, h
		if i % 2 == 0 then
			x, z, h = -1300 + 2600 * a, -1020, r:NextNumber(90, 220)
		else
			x, z, h = (if i % 4 == 1 then -1 else 1) * r:NextNumber(780, 960), -700 + 1000 * a, r:NextNumber(70, 160)
		end
		local w = h * r:NextNumber(1.6, 2.4)
		for _, s in { -1, 1 } do
			-- (two slopes back to back, seen from the river)
			local p = self:wedge(f, V(220, h, w), F(x + (if i % 2 == 0 then s * w / 2 else 0), h / 2 - 12, z + (if i % 2 == 0 then 0 else s * w / 2)) * A(0, (if i % 2 == 0 then rad(90) else rad(180)) * 1 + (if s > 0 then math.pi else 0), 0), rgb(70, 74, 96), M.SmoothPlastic, { Name = "Hill" })
			table.insert(self.hillParts, p)
		end
	end
end

-- ── the night ───────────────────────────────────────────────────────────────
-- broken concrete, bent bars and hanging road at one end of the break
function OpeningSet:brokenEnd(f: Instance, cf: CFrame, dir: number)
	local r = self.rng
	local n = if self.lite then 6 else 11
	for i = 1, n do
		local z = -16 + 32 * (i - 0.5) / n
		local out = r:NextNumber(0.5, 6)
		-- teeth of the road: uneven slabs, wedge-ended
		local w = 32 / n + 0.7
		self:part(f, V(out, 1.5, w), cf * F(dir * out / 2, -0.8, z) * A(0, rad(r:NextNumber(-6, 6)), rad(-dir * r:NextNumber(0, 9))), ROAD:Lerp(CONCRETE, 0.25), M.Asphalt, { Name = "Tooth" })
		self:wedge(f, V(w, 1.4, r:NextNumber(1.4, 3.4)), cf * F(dir * (out + 1), -0.9, z) * A(0, rad(-90 * dir), 0) * A(0, 0, rad(r:NextNumber(-12, 12))), CONCRETE, M.Slate, { Name = "Tooth" })
		-- its steel
		if not self.lite or i % 2 == 0 then
			for _ = 1, 2 do
				local a = (cf * F(dir * out, -1, z + r:NextNumber(-1, 1))).Position
				local b = a + (cf * F(dir * r:NextNumber(3, 6.5), r:NextNumber(-3.4, 0.8), r:NextNumber(-0.8, 0.8))).Position - cf.Position
				self:rod(f, a, b, 0.22, rgb(110, 66, 48), M.CorrodedMetal, { Name = "Rebar" })
			end
		end
	end
	-- a piece of the road hanging by its bars
	local hang = cf * F(dir * 5, -7, 7) * A(0, 0, rad(-dir * 68))
	self:part(f, V(11, 1.5, 9), hang, ROAD, M.Asphalt, { Name = "Hanging" })
	self:part(f, V(11, 0.1, 0.4), hang * F(0, 0.78, -1), rgb(206, 206, 200), M.SmoothPlastic, { Name = "Hanging" })
	-- the truss, bent
	for _, z in { -15, 15 } do
		local a = (cf * F(0, -10, z)).Position
		self:rod(f, a, (cf * F(dir * 8, -13, z * 0.9)).Position, 1.3, RED_DARK, M.Metal, { Name = "Chord" })
		self:rod(f, (cf * F(0, -2, z)).Position, (cf * F(dir * 7, -8, z * 1.04)).Position, 0.8, RED_DARK, M.Metal, { Name = "Bar" })
		-- and the rail, curled out over nothing
		self:rod(f, (cf * F(0, 3.4, z * 1.1)).Position, (cf * F(dir * 5, 2.6, z * 1.16)).Position, 0.42, RED, M.Metal, { Name = "Rail" })
		self:rod(f, (cf * F(dir * 5, 2.6, z * 1.16)).Position, (cf * F(dir * 9, -1.6, z * 1.2)).Position, 0.4, RED, M.Metal, { Name = "Rail" })
	end
end

-- broken pieces lying about
function OpeningSet:rubble(f: Instance, on: (number, number) -> CFrame, x0: number, x1: number, z0: number, z1: number, n: number)
	local r = self.rng
	for _ = 1, if self.lite then math.ceil(n / 2) else n do
		local x, z = r:NextNumber(x0, x1), r:NextNumber(z0, z1)
		local s = r:NextNumber(0.6, 2.2)
		self:wedge(f, V(s * r:NextNumber(0.7, 1.5), s * 0.7, s * r:NextNumber(0.7, 1.4)), on(x, z) * F(0, s * 0.2, 0) * A(r:NextNumber(-0.5, 0.5), r:NextNumber(0, 6), r:NextNumber(-0.5, 0.5)), CONCRETE:Lerp(ROAD, r:NextNumber(0, 0.6)), M.Slate, { Name = "Rubble" })
	end
end

function OpeningSet:nightFolder()
	local f = self.night
	local G = OpeningSet.GATE
	-- the west end hangs from its hinge: everything on it goes with it (set:tilt)
	local leaf = folder("Leaf", f)
	self.leaf = leaf
	self.angle = OpeningSet.HANG
	local H = self:hang(self.angle)
	local L0 = WEST - HINGE
	self:stretch(leaf, H, 0, L0 / 2, 2)
	self:stretch(leaf, H, L0 / 2, L0, 2)
	self:brokenEnd(leaf, H * F(L0, 0, 0), 1)
	local function on(x: number, z: number): CFrame
		return H * F(x - HINGE, 0, z)
	end
	self:rubble(leaf, on, HINGE + 6, WEST - 1, -14, 14, 26)
	-- a gap in the road where it broke from the rest
	for i = 0, 5 do
		self:wedge(leaf, V(5.4, 0.5, 1.6), H * F(0.6, 0.1, -13 + i * 5.2) * A(0, rad(90 + (i % 2) * 14), 0), rgb(16, 17, 20), M.Slate, { Name = "Crack" })
	end
	self:lampPost(leaf, on(-61, -15.5) * A(0, 0, rad(-9)), -1, { light = true, flicker = true })
	self:lampPost(leaf, on(-66, 15.5) * A(rad(24), 0, rad(16)), 1, { dark = true })
	self:car(leaf, on(-67, -7) * A(0, rad(-90 + 24), 0), rgb(196, 52, 46), "car_hatch", { hazard = true })
	-- (on its side, against the rail)
	self:car(leaf, on(-46, 13.2) * F(0, 3.1, 0) * A(0, rad(-76), 0) * A(0, 0, rad(88)), rgb(214, 216, 220), "car_sedan", { lights = false })
	-- the bus, its nose over nothing
	self.busAt = F(L0 - 5, 0, 4.4) * A(0, rad(-90 - 5), 0)
	self.bus = self:makeBus(f, H * self.busAt)
	self.slid = 0

	-- the east end, a little sunk, and what stopped there
	local E = F(66, D, 0) * A(0, 0, rad(4.5))
	self:stretch(f, E, EAST - 66, 0, 2)
	self:brokenEnd(f, E * F(EAST - 66, 0, 0), -1)
	local function east(x: number, z: number): CFrame
		return if x < 66 then E * F(x - 66, 0, z) else F(x, D, z)
	end
	self:rubble(f, east, EAST + 1, 74, -14, 14, 16)
	self:car(f, east(56, -6) * A(0, rad(90 + 14), 0), rgb(46, 66, 120), "car_suv", {})
	if not self.lite then
		self:car(f, east(84, 7) * A(0, rad(90 - 20), 0), rgb(232, 180, 40), "car_sedan", { hazard = true })
		self:car(f, east(108, -4) * A(0, rad(90 + 6), 0), rgb(226, 228, 232), "car_van", {})
	end
	self:car(f, F(-102, D, 9.4) * A(0, rad(-90 - 9), 0), rgb(60, 66, 78), "car_suv", {})
	self:car(f, F(-138, D, -6) * A(0, rad(-90 + 5), 0), rgb(236, 238, 242), "car_sedan", { hazard = true })
	if not self.lite then
		self:car(f, F(-170, D, 5) * A(0, rad(-90), 0), rgb(120, 34, 40), "car_hatch", {})
	end

	-- the cable on the near side has parted; both ends swing. The far one still holds
	self:cables(f, -TX, -52, 17.4, true)
	self:cables(f, TX, 74, 17.4, true)
	local mid = folder("FarMiddle", f)
	self.farMiddle = mid
	self:cables(f, -TX, -72, -17.4, false)
	self:cables(mid, -72, 40, -17.4, false)
	self:cables(f, 40, TX, -17.4, false)
	self.farEnds = { self:torn(f, V(-72, cable(-72), -17.4), 38, 1.5, -14, 9), self:torn(f, V(40, cable(40), -17.4), 44, 1.5, 12, 9) }
	self.snapped = true
	self:snap(false)
	for x = -117, 117, 13 do
		-- (the last two of the hanging end have gone as well: that is why it hangs)
		if x < WEST - 30 or x > EAST + 4 then
			if not self.lite or x % 2 == 0 then
				local y = if x > HINGE and x < WEST then self:deckAt(x, -17.4).Position.Y else D
				self:rod(if x > -72 and x < 40 then mid else f, V(x, cable(x), -17.4), V(x, y + 0.4, -17.4), 0.36, STEEL, M.Metal, { Name = "Hanger" })
			end
		else
			self:torn(if x < 40 then mid else f, V(x, cable(x), -17.4), self.rng:NextNumber(7, 26), 0.36, 0, 9, STEEL)
		end
	end
	self:torn(f, V(-52, cable(-52), 17.4), 58, 1.5, -9, 8)
	self:torn(f, V(74, cable(74), 17.4), 46, 1.5, 12, 10)
	self:torn(f, V(-39, cable(-39) + 20, 17.4), 0.1, 0.1, 0, 0) -- (nothing: keeps the count even on Low)
	-- torn hangers over the road, near where the lens goes
	for _, q in { { -65, 30 }, { -91, 44 }, { 87, 34 } } do
		self:torn(f, V(q[1], cable(q[1]), 17.4), q[2], 0.4, self.rng:NextNumber(-6, 6), 12, STEEL)
	end

	-- the Gate, standing in the river, taller than the bridge
	local GV = optional("GateVfx")
	if GV then
		local ok, gate = pcall(GV.new, f, self.base * F(G.x, G.y, G.z), G.r, { rank = 6, quality = if self.lite then "lite" else "full", fine = true, thick = 12 })
		if ok and gate then
			self.gate = gate
			gate:open(0.1)
		end
	end
	-- (its light on the bridge: from behind it, and up from the water)
	for i, q in { { -70, 70, -44, 9, 60 }, { 74, 74, -44, 9, 60 }, { 4, 40, -50, 7, 60 }, { -118, 110, -46, 6, 60 }, { 122, 110, -46, 6, 60 } } do
		if not self.lite or i <= 3 then
			local h = self:part(f, V(0.2, 0.2, 0.2), F(q[1], q[2], q[3]), BLUE, M.SmoothPlastic, { Name = "GateLight", Transparency = 1 })
			table.insert(self.gateLights, { l = lamp(h, rgb(90, 160, 255), q[5], q[4]), b = q[4] })
		end
	end
	-- what it lays on the water
	local k = if self.lite then 0.45 else 1
	self:shine(f, G.x, -60, 40, 200, math.floor(26 * k), rgb(70, 140, 255), 0.6)
	self:shine(f, G.x, 40, 330, 190, math.floor(62 * k), rgb(96, 170, 255), 0.62)
	self:shine(f, G.x, 30, 330, 60, math.floor(34 * k), rgb(210, 236, 255), 0.75)
	self:shine(f, 96, 140, 300, 34, math.floor(14 * k), WARM, 0.6)
	self:shine(f, -40, 40, 200, 16, math.floor(10 * k), rgb(255, 176, 100), 0.5)
	-- spray where it stands in the river
	local mist = self:part(f, V(210, 1, 16), F(G.x, 2, G.z + 6), BLUE, M.SmoothPlastic, { Name = "Spray", Transparency = 1 })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(rgb(150, 190, 235))
	pe.LightEmission, pe.LightInfluence = 0.25, 0.4
	pe.Rate = if self.lite then 6 else 16
	pe.Lifetime = NumberRange.new(4, 6)
	pe.Speed = NumberRange.new(3, 7)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.SpreadAngle = Vector2.new(30, 30)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 12), NumberSequenceKeypoint.new(1, 34) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.82), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = mist

	self:ship(f)
	self:buoy(f, -34, 214)
	-- what came down: a piece of the road in the water, and a car's roof beside it
	local fall = F(8, 1, 34) * A(rad(18), rad(30), rad(24))
	self:part(f, V(26, 2, 20), fall, ROAD, M.Asphalt, { Name = "Fallen" })
	self:part(f, V(26, 0.2, 0.4), fall * F(0, 1.1, 0), rgb(228, 176, 56), M.SmoothPlastic, { Name = "Line" })
	self:rod(f, V(20, -4, 28), V(31, 15, 36), 1.3, RED_DARK, M.Metal, { Name = "Fallen" })
	self:rod(f, V(-6, -4, 30), V(-13, 11, 42), 0.9, RED_DARK, M.Metal, { Name = "Fallen" })
	self:city(folder("CityLights", f))

	-- the rain, round the lens
	local host = self:part(f, V(90, 1, 90), F(0, 400, 0), BLUE, M.SmoothPlastic, { Name = "Rain", Transparency = 1 })
	local rain = Instance.new("ParticleEmitter")
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Rate = if self.lite then 240 else 620
	rain.Lifetime = NumberRange.new(0.5, 0.7)
	rain.Speed = NumberRange.new(95, 120)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.SpreadAngle = Vector2.new(3, 3)
	rain.Size = NumberSequence.new(0.24)
	rain.Squash = NumberSequence.new(-3)
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Color = ColorSequence.new(rgb(176, 206, 244))
	rain.Transparency = NumberSequence.new(0.4)
	rain.LightInfluence, rain.LightEmission = 0.3, 0.3
	rain.Parent = host
	self.rain = host
	self:helicopter(f)
end

-- the far cable, whole, or parted where the giant's head came up through it: two ends swinging
function OpeningSet:snap(on: boolean)
	if self.snapped == on or not self.farMiddle then
		return
	end
	self.snapped = on
	self.farMiddle.Parent = if on then nil else self.night
	for _, s in self.farEnds do
		s.off = not on
		for _, p in s.parts do
			p.CFrame = F(0, -500, 0)
		end
	end
end

-- the helicopter they jump from (its own model, moved by the film)
function OpeningSet:helicopter(f: Instance)
	local m = Instance.new("Model")
	m.Name = "Helicopter"
	m.Parent = f
	local dark, edge = rgb(38, 44, 56), rgb(64, 72, 88)
	local cf = F(0, 0, 0) -- (its nose at -Z, the open door on +X)
	local function rod(a: Vector3, b: Vector3, d: number, c: Color3?, n: string?)
		return self:rod(m, a, b, d, c or edge, M.Metal, { Name = n or "Frame" })
	end
	local body = self:part(m, V(16, 8, 8), cf * F(0, 0, 0) * A(0, rad(90), 0), dark, M.Metal, { Name = "Cabin" });
	(body :: any).Shape = CYL
	self:ball(m, V(0, -0.2, -8), 7.8, rgb(24, 32, 44), M.Glass, { Name = "Nose" })
	self:ball(m, V(0, 0.4, 8), 7.4, dark, M.Metal, { Name = "Tail" })
	rod(V(0, 1.4, 9), V(0, 3, 30), 2, dark, "Boom")
	self:wedge(m, V(0.6, 7, 5), F(0, 6, 31), dark, M.Metal, { Name = "Fin" })
	rod(V(0, 4, 0), V(0, 6.4, 0), 1.4)
	for _, s in { -1, 1 } do
		rod(V(s * 4.6, -6.4, -9), V(s * 4.6, -6.4, 8), 0.5, edge, "Skid")
		rod(V(s * 4.6, -6.4, -9), V(s * 4.2, -5.4, -11.4), 0.5, edge, "Skid")
		for _, z in { -4.5, 4.5 } do
			rod(V(s * 4.6, -6.4, z), V(s * 2.6, -3, z), 0.4, edge, "Strut")
		end
	end
	-- (the door's sill and its light)
	self:part(m, V(0.8, 0.5, 8), F(4.1, -2.4, 0), edge, M.Metal, { Name = "Sill" })
	self:part(m, V(0.2, 0.3, 7), F(3.7, 3, 0), rgb(255, 90, 70), M.Neon, { Name = "DoorLight" })
	local blades = {}
	for i = 0, 1 do
		local b = self:part(m, V(46, 0.24, 1.5), F(0, 6.6, 0) * A(0, i * math.pi / 2, 0), rgb(24, 26, 32), M.Metal, { Name = "Blade", Transparency = 0.35 })
		table.insert(blades, b)
	end
	local disc = self:part(m, V(0.1, 46, 46), F(0, 6.6, 0) * A(0, 0, rad(90)), rgb(150, 170, 200), M.SmoothPlastic, { Name = "Disc", Transparency = 0.9 });
	(disc :: any).Shape = CYL
	table.insert(self.beacons, self:ball(m, V(0, -4.4, 2), 1, rgb(255, 60, 50), M.Neon, { Name = "Beacon" }))
	-- from inside (heli.inside): no cabin, only what the lens would have of it: the door's two posts with
	-- their grips, the beam over it and the red light under that
	local black = rgb(20, 23, 30)
	for _, s in { -1, 1 } do
		self:part(m, V(1.1, 12, 1.5), F(-1, -2.4, s * 5.5), black, M.Metal, { Name = "Inside" })
		rod(V(-1.7, -1.4, s * 4.6), V(-1.7, -3.8, s * 4.6), 0.24, rgb(120, 104, 40), "Inside")
		for _, y in { -1.4, -3.8 } do
			rod(V(-1.7, y, s * 4.6), V(-1.2, y, s * 5.1), 0.2, rgb(120, 104, 40), "Inside")
		end
	end
	self:part(m, V(1.1, 1.6, 12), F(-1, 0.75, 0), black, M.Metal, { Name = "Inside" })
	rod(V(-1.6, 0.2, -3.6), V(-1.6, 0.2, 3.6), 0.26, rgb(255, 84, 60), "InsideLight").Material = M.Neon
	local parts, off = {}, {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			table.insert(off, self.base:ToObjectSpace(p.CFrame))
		end
	end
	local HULL = { Cabin = true, Nose = true, Tail = true, Sill = true, DoorLight = true, Beacon = true, Strut = true }
	local spin = 0
	self.heli = {
		model = m,
		at = F(0, 500, 0),
		place = function(h: any, to: CFrame, dt: number?)
			h.at = to
			spin += (dt or 0) * 31
			local cfs = table.create(#parts)
			for i, p in parts do
				local o = off[i]
				if p.Name == "Blade" then
					o = F(0, 6.6, 0) * A(0, spin, 0) * F(0, -6.6, 0) * o
				end
				local inner = string.sub(p.Name, 1, 6) == "Inside"
				cfs[i] = if inner ~= (h.inside == true) and (inner or HULL[p.Name]) then F(0, -500, 0) else self.base * to * o
			end
			Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end,
	}
	self.heli:place(F(-70, 190, 60) * A(0, rad(30), 0))
end

-- ── the morning ─────────────────────────────────────────────────────────────
function OpeningSet:flag(f: Instance, top: CFrame, w: number, h: number, color: Color3, mark: Color3?)
	-- (cloth in strips, each behind the one above it: set:step lets the wind through them)
	local n = if self.lite then 3 else 5
	local rec: any = { top = top, h = h / n, parts = {}, o = self.rng:NextNumber() * 6 }
	for i = 1, n do
		local last = i == n
		local list = {}
		if last then
			-- a swallow's tail
			for _, s in { -1, 1 } do
				table.insert(list, { self:wedge(f, V(0.12, h / n * 1.2, w / 2), top, color, M.Fabric, { Name = "Flag" }), F(0, -h / n * 0.6, s * w / 4) * (if s > 0 then A(rad(180), 0, 0) else A(0, 0, rad(180))) })
			end
		else
			table.insert(list, { self:part(f, V(0.12, h / n * 1.04, w), top, color, M.Fabric, { Name = "Flag" }), F(0, -h / n / 2, 0) })
		end
		if mark and i == 2 then
			-- the mark on it: a Gate's ring round a point
			for q, d in { w * 0.62, w * 0.44, w * 0.16 } do
				local r = self:part(f, V(0.16 + q * 0.04, d, d), top, if q == 2 then color else mark, M.Fabric, { Name = "Mark" });
				(r :: any).Shape = CYL
				table.insert(list, { r, F(0, -h / n / 2, 0) })
			end
		end
		table.insert(rec.parts, list)
	end
	table.insert(self.flags, rec)
end

local NAMES = { "HAN DOYUN", "SEO MIRAE", "OH JISEOK", "BAEK HANA", "MIN TAEHO", "RYU SORA", "CHO INHO", "KANG YURI", "NOH GEON", "LIM ARA", "PYO SEJIN", "WOO DAMI", "JANG WOOK", "EUN BYEOL", "GIL SANGHO", "MA NARI", "SONG IAN", "TAK MINJU", "YANG HEO", "DO RINA" }
function OpeningSet:wall(f: Instance, x: number, z: number)
	local L = 34
	local stone = rgb(66, 72, 92)
	self:part(f, V(L + 3, 0.9, 5), F(x, D + 0.75, z), rgb(150, 152, 158), M.Concrete, { Name = "Step" })
	local w = self:part(f, V(L, 8.4, 1.2), F(x, D + 5.2, z) * A(rad(4), 0, 0), stone, M.Marble, { Name = "NameWall", Reflectance = 0.12 })
	self:part(f, V(L + 1, 0.6, 1.9), F(x, D + 9.5, z - 0.3), rgb(150, 152, 158), M.Concrete, { Name = "Cap" })
	for _, s in { -1, 1 } do
		self:drum(f, V(x + s * (L / 2 + 0.6), D + 4.9, z), 2.2, 9, rgb(150, 152, 158), M.Concrete, { Name = "Post" })
		self:ball(f, V(x + s * (L / 2 + 0.6), D + 10.3, z), 1.8, WARM, M.Neon, { Name = "Lantern" })
	end
	local g = Instance.new("SurfaceGui")
	g.Name = "Names"
	g.Face = Enum.NormalId.Back
	g.CanvasSize = Vector2.new(1360, 336)
	g.LightInfluence = 0.6
	g.Parent = w
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextColor3 = rgb(226, 214, 180)
	t.Font = Enum.Font.Garamond
	t.TextSize = 46
	local rows = {}
	for i = 1, #NAMES, 5 do
		table.insert(rows, table.concat({ NAMES[i], NAMES[i + 1], NAMES[i + 2], NAMES[i + 3], NAMES[i + 4] }, "     "))
	end
	t.Text = table.concat(rows, "\n")
	t.Parent = g
	-- flowers along its foot, and small flames between them
	local r = self.rng
	local hues = { rgb(255, 255, 250), rgb(250, 214, 90), rgb(236, 90, 110), rgb(250, 170, 190), rgb(190, 160, 240) }
	for i = 1, if self.lite then 7 else 15 do
		local fx = x - L / 2 + (i - 0.5) * L / (if self.lite then 7 else 15) + r:NextNumber(-0.5, 0.5)
		local fz = z + 1.7 + r:NextNumber(0, 0.9)
		local c = hues[r:NextInteger(1, #hues)]
		-- (a bunch in paper: a cone of it, and the heads out of the top)
		self:wedge(f, V(0.9, 1.5, 0.9), F(fx, D + 1.9, fz) * A(rad(-24), r:NextNumber(-0.5, 0.5), 0), rgb(236, 232, 220), M.Fabric, { Name = "Paper" })
		for k = 0, if self.lite then 2 else 4 do
			local a = k * 1.26
			self:ball(f, V(fx + math.cos(a) * 0.45, D + 2.7 + (k % 2) * 0.3, fz - 0.3 + math.sin(a) * 0.35), 0.55, c, M.Fabric, { Name = "Flower" })
		end
		if i % 3 == 0 then
			self:drum(f, V(fx + 1, D + 1.6, fz + 0.4), 0.5, 0.9, rgb(240, 236, 226), M.SmoothPlastic, { Name = "Candle" })
			self:ball(f, V(fx + 1, D + 2.25, fz + 0.4), 0.3, rgb(255, 196, 90), M.Neon, { Name = "Flame" })
		end
	end
end

function OpeningSet:dawnFolder()
	local f = self.dawn
	-- the deck whole again out to a clean edge, where Hunters leave from
	local L0 = WEST - HINGE
	local B = F(HINGE, D, 0)
	self:stretch(f, B, 0, L0 / 2, 2)
	self:stretch(f, B, L0 / 2, L0, 2)
	self:stretch(f, F(66, D, 0), EAST - 66, 0, 2)
	for _, q in { { WEST, 1 }, { EAST, -1 } } do
		self:part(f, V(1.4, 3.4, 35.6), F(q[1] + q[2] * 0.4, D - 1.5, 0), RED, M.Metal, { Name = "Lip" })
		self:rod(f, V(q[1] + q[2] * 0.2, D + 0.3, -16), V(q[1] + q[2] * 0.2, D + 0.3, 16), 0.34, rgb(255, 240, 214), M.Neon, { Name = "EdgeLight" })
	end
	-- the line they run for: broad strokes across the road, closer and closer
	for i = 0, 4 do
		self:part(f, V(1 + i * 0.3, 0.07, 22), F(-52 + i * 5, D + 0.05, 0), rgb(236, 238, 240), M.SmoothPlastic, { Name = "Line" })
	end
	for _, z in { -17.4, 17.4 } do
		self:cables(f, -TX, TX, z, true)
	end
	for _, q in { { -122, 1 }, { -92, -1 }, { -62, 1 } } do
		for _, s in { -1, 1 } do
			local cf = F(q[1], D, s * 15.5)
			-- (out by now, all but the last two)
			self:lampPost(f, cf, s, { light = q[1] == -62, dark = q[1] ~= -62 })
			self:shade(f, q[1], s * 15.5, 66, 0.9)
			if s * q[2] > 0 or not self.lite then
				self:rod(f, V(q[1], D + 12.6, s * 15.4), V(q[1], D + 12.6, s * 11), 0.24, STEEL, M.Metal, { Name = "Arm" })
				self:flag(f, F(q[1], D + 12.5, s * 13.1), 3.8, 8, if s * q[2] > 0 then rgb(176, 34, 40) else rgb(34, 58, 118), rgb(240, 236, 226))
			end
		end
	end
	-- the great ones hang from the cables, pair behind pair: between them you see where the Gate opens
	for i, q in if self.lite then { { -70, 8, 26 } } else { { -97, 9.5, 40 }, { -69, 7.6, 25 } } do
		for _, s in { -1, 1 } do
			local y = cable(q[1]) - 2
			self:rod(f, V(q[1], y, s * 17.4 - q[2] / 2 - 0.6), V(q[1], y, s * 17.4 + q[2] / 2 + 0.6), 0.4, rgb(214, 180, 96), M.Metal, { Name = "Arm" })
			self:flag(f, F(q[1] - 0.3, y, s * 17.4), q[2], q[3], if (s > 0) == (i == 1) then rgb(176, 34, 40) else rgb(34, 58, 118), rgb(240, 236, 226))
		end
	end
	self:wall(f, -98, -13.6)
	-- the rope the people stand behind
	for _, s in { -1, 1 } do
		local prev = nil
		for x = -128, -62, if self.lite then 13 else 8 do
			local z = s * 6.6
			self:drum(f, V(x, D + 0.12, z), 1.3, 0.2, rgb(214, 180, 96), M.Metal, { Name = "RopeFoot" })
			self:rod(f, V(x, D + 0.1, z), V(x, D + 3.1, z), 0.26, rgb(214, 180, 96), M.Metal, { Name = "RopePost" })
			self:ball(f, V(x, D + 3.2, z), 0.5, rgb(214, 180, 96), M.Metal, { Name = "RopePost" })
			if prev then
				local a, c = V(prev, D + 2.9, z), V(x, D + 2.9, z)
				local mid = (a + c) / 2 - V(0, 0.6, 0)
				self:rod(f, a, mid, 0.24, rgb(166, 28, 38), M.Fabric, { Name = "Rope" })
				self:rod(f, mid, c, 0.24, rgb(166, 28, 38), M.Fabric, { Name = "Rope" })
			end
			prev = x
		end
	end
	-- a few boats, a long way down
	for _, q in { { -210, 150, 20 }, { 70, 210, -30 }, { 190, -190, 60 } } do
		local cf = F(q[1], 0, q[2]) * A(0, rad(q[3]), 0)
		self:part(f, V(5, 2.6, 14), cf * F(0, 0.8, 0), rgb(226, 228, 230), M.SmoothPlastic, { Name = "Boat" })
		self:wedge(f, V(5, 2.6, 5), cf * F(0, 0.8, -9.5) * A(rad(180), rad(180), 0) * A(0, rad(180), 0), rgb(226, 228, 230), M.SmoothPlastic, { Name = "Boat" })
		self:part(f, V(3.4, 2.4, 5), cf * F(0, 3, 1.5), rgb(60, 84, 110), M.Glass, { Name = "Boat" })
	end
	self:shine(f, 60, -300, 300, 520, if self.lite then 16 else 40, rgb(255, 206, 150), 0.3)
	self:sunrise(f)
	self:skyline(folder("City", f))
	-- petals on the wind, past the lens
	local host = self:part(f, V(50, 26, 40), F(-104, D + 16, 0), WARM, M.SmoothPlastic, { Name = "Petals", Transparency = 1 })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(rgb(255, 206, 214))
	pe.LightInfluence = 0.7
	pe.Rate = if self.lite then 10 else 26
	pe.Lifetime = NumberRange.new(4, 6)
	pe.Speed = NumberRange.new(1, 3)
	pe.Acceleration = V(2.4, -1.4, 1)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rotation, pe.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-120, 120)
	pe.Size = NumberSequence.new(0.34)
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = host
	-- the Gate that opens for them, between the two ends
	local G = OpeningSet.DAWN_GATE
	local GV = optional("GateVfx")
	if GV then
		local ok, gate = pcall(GV.new, f, self.base * F(G.x, G.y, G.z) * A(0, rad(90), 0), G.r, { rank = 6, quality = if self.lite then "lite" else "full", fine = true, thick = 2 })
		if ok and gate then
			self.skyGate = gate
		end
	end
	self.dawnLight = lamp(self:part(f, V(0.2, 0.2, 0.2), F(G.x - 30, G.y - 8, 0), BLUE, M.SmoothPlastic, { Name = "GateLight", Transparency = 1 }), rgb(110, 180, 255), 60, 0)
end

-- THE SUN, low over the water: its own round light, its road on the river, its beams through the
-- cables, and on the deck long warm lanes with the blue shade between them
function OpeningSet:sunrise(f: Instance)
	local r = self.rng
	local host = self:part(f, V(0.2, 0.2, 0.2), F(V(-40, 48, 0) + SUN * 900), WARM, M.SmoothPlastic, { Name = "Sun", Transparency = 1 })
	for _, q in { { 700, 0.3, rgb(255, 150, 92), 1 }, { 270, 0.5, rgb(255, 188, 116), 1.4 }, { 96, 1, rgb(255, 236, 196), 3 }, { 74, 1, rgb(255, 250, 232), 3 } } do
		self:soft(host, F(0, -q[1] / 2, 0), F(0, q[1] / 2, 0), q[1], q[1], q[3], q[2], q[4])
	end
	-- (its road on the water, from under it to us, on the right of the bridge)
	local road = self:part(f, V(0.2, 0.2, 0.2), F(0, 0.8, 0), WARM, M.SmoothPlastic, { Name = "SunRoad", Transparency = 1 })
	for i = 1, if self.lite then 16 else 38 do
		local k = (i / (if self.lite then 16 else 38)) ^ 1.5
		local x = 20 + k * 780
		local z = 34 + (x + 40) * 0.2 + r:NextNumber(-1, 1) * (12 + k * 26)
		local half = r:NextNumber(5, 13) * (0.6 + k * 1.6)
		local b = self:soft(road, F(x, 0, z - half), F(x, 0, z + half), 1.4 + k * 5, 1.4 + k * 5, rgb(255, 206, 140), r:NextNumber(0.5, 0.95), 2)
		table.insert(self.shines, { b = b, w = 1.4 + k * 5, o = r:NextNumber() * 6, s = r:NextNumber(1.2, 3) })
	end
	-- (beams of it between the cables)
	for i = 1, if self.lite then 3 else 8 do
		local n = if self.lite then 3 else 8
		local at = V(-116 + 74 * i / n + r:NextNumber(-3, 3), D + r:NextNumber(1, 9), r:NextNumber(-13, 15))
		local h = self:part(f, V(0.2, 0.2, 0.2), F(at), WARM, M.SmoothPlastic, { Name = "SunBeam", Transparency = 1 })
		self:soft(h, F(SUN * 170), F(SUN * -26), 15, 5, rgb(255, 206, 142), r:NextNumber(0.09, 0.17), 1)
	end
	-- (on the deck: soft long lanes of it, one beside the other)
	local lanes = self:part(f, V(0.2, 0.2, 0.2), F(0, D + 0.3, 0), WARM, M.SmoothPlastic, { Name = "SunLanes", Transparency = 1 })
	local n = if self.lite then 8 else 18
	local way = V(math.cos(rad(SUN_ASIDE)), 0, math.sin(rad(SUN_ASIDE)))
	for i = 1, n do
		local mid = V(-132 + 104 * (i / n) + r:NextNumber(-6, 6), 0, -13 + (i * 0.618 % 1) * 27)
		local half = way * r:NextNumber(18, 38)
		local w = r:NextNumber(2.2, 6)
		self:soft(lanes, F(mid - half), F(mid + half), w, w, rgb(255, 184, 104), r:NextNumber(0.3, 0.55), 1)
	end
end
-- a long shadow away from the sun, from the foot of what stands at x, z
function OpeningSet:shade(f: Instance, x: number, z: number, long: number, wide: number, y: number?): BasePart
	local a = rad(SUN_ASIDE)
	return self:egg(f, V(long, 0.06, wide), F(x - math.cos(a) * long * 0.47, (y or D) + 0.065, z - math.sin(a) * long * 0.47) * A(0, -a, 0), rgb(24, 28, 58), M.SmoothPlastic, { Name = "Shade", Transparency = 0.42 })
end

-- THE CITY ACROSS THE WATER, by day: towers blue in their own shade against the sun, one edge of each
-- lit, the furthest the palest; and behind you, across from it, some with the sun full on them
function OpeningSet:skyline(f: Instance)
	local r = self.rng
	local function tower(x: number, z: number, w: number, h: number, kind: number, far: number, lit: boolean)
		local face = if lit then rgb(226, 176, 150):Lerp(rgb(206, 176, 178), far) else rgb(74, 82, 128):Lerp(rgb(146, 142, 184), far)
		local rib = face:Lerp(if lit then rgb(120, 96, 120) else rgb(44, 50, 92), 0.34)
		local gold = rgb(255, 206, 148)
		local d = w * r:NextNumber(0.7, 1)
		local near = if lit then 1 else -1 -- (the side of it that looks at the bridge)
		local function box(q: CFrame, size: Vector3, c: Color3?)
			return self:part(f, size, F(x, 0, z) * q, c or face, M.SmoothPlastic, { Name = "Tower" })
		end
		local function edge(y: number, high: number, wide: number, deep: number)
			if not lit then
				self:part(f, V(1, high, math.max(1.2, wide * 0.06)), F(x + near * (deep / 2 + 0.4), y, z + wide * 0.47), gold, M.SmoothPlastic, { Name = "Tower" })
			end
		end
		local ribs = if self.lite then 0 elseif far < 0.55 then 2 else 0
		local function front(y: number, high: number, wide: number, deep: number)
			for i = 1, ribs do
				self:part(f, V(0.8, high * 0.94, wide * 0.09), F(x + near * (deep / 2 + 0.2), y, z + wide * (i / (ribs + 1) - 0.5) * 1.1), rib, M.SmoothPlastic, { Name = "Tower" })
			end
			edge(y, high, wide, deep)
		end
		if kind == 1 then
			-- in steps, a mast on top
			box(F(0, h * 0.34, 0), V(d, h * 0.68, w))
			front(h * 0.34, h * 0.68, w, d)
			box(F(0, h * 0.79, 0), V(d * 0.72, h * 0.22, w * 0.7))
			edge(h * 0.79, h * 0.22, w * 0.7, d * 0.72)
			box(F(0, h * 0.95, 0), V(d * 0.42, h * 0.1, w * 0.4))
			self:rod(f, V(x, h, z), V(x, h * 1.22, z), math.max(0.8, w * 0.045), rib, M.SmoothPlastic, { Name = "Tower" })
		elseif kind == 2 then
			-- round, under a dome
			self:drum(f, V(x, h * 0.46, z), w, h * 0.92, face, M.SmoothPlastic, { Name = "Tower" })
			self:drum(f, V(x, h * 0.93, z), w * 1.08, h * 0.03, rib, M.SmoothPlastic, { Name = "Tower" })
			self:ball(f, V(x, h * 0.93, z), w * 0.82, face, M.SmoothPlastic, { Name = "Tower" })
			self:rod(f, V(x, h, z), V(x, h * 1.14, z), math.max(0.7, w * 0.04), rib, M.SmoothPlastic, { Name = "Tower" })
		elseif kind == 3 then
			-- its roof one slope, down to the water
			box(F(0, h * 0.41, 0), V(d, h * 0.82, w))
			front(h * 0.41, h * 0.82, w, d)
			self:wedge(f, V(d, h * 0.18, w), F(x, h * 0.91, z) * A(0, if r:NextInteger(0, 1) == 1 then 0 else math.pi, 0), face, M.SmoothPlastic, { Name = "Tower" })
		elseif kind == 4 then
			-- drawn up to a point
			box(F(0, h * 0.36, 0), V(d, h * 0.72, w))
			front(h * 0.36, h * 0.72, w, d)
			for _, k in { 0, math.pi } do
				self:wedge(f, V(d * 0.94, h * 0.28, w * 0.47), F(x, h * 0.86, z) * A(0, k, 0) * F(0, 0, w * 0.235) * A(0, math.pi, 0), face, M.SmoothPlastic, { Name = "Tower" })
			end
			self:rod(f, V(x, h * 0.98, z), V(x, h * 1.2, z), math.max(0.8, w * 0.05), rib, M.SmoothPlastic, { Name = "Tower" })
		else
			-- two thin ones and the bridge between them
			for _, k in { -1, 1 } do
				local q = if k > 0 then 1 else 0.86
				self:part(f, V(d * 0.7, h * q, w * 0.36), F(x, h * q / 2, z + k * w * 0.36), face, M.SmoothPlastic, { Name = "Tower" })
				self:wedge(f, V(d * 0.7, h * 0.06, w * 0.36), F(x, h * q + h * 0.03, z + k * w * 0.36) * A(0, if k > 0 then 0 else math.pi, 0), face, M.SmoothPlastic, { Name = "Tower" })
				if k > 0 then
					edge(h / 2, h, w * 1.06, d * 0.7)
				end
			end
			self:part(f, V(d * 0.4, h * 0.05, w * 0.5), F(x, h * 0.62, z), rib, M.SmoothPlastic, { Name = "Tower" })
		end
	end
	-- the far bank: high round its middle, left of the bridge; lower to the right, a gap where the sun is
	local n = if self.lite then 15 else 32
	for i = 1, n do
		local far = (i * 0.618) % 1
		local x = 430 + far * 420
		local z = (-0.62 + 1.24 * (i - 0.5) / n) * (x + 110) + r:NextNumber(-12, 12)
		local w = r:NextNumber(22, 44) * (1 + far * 0.3)
		local a = z / (x + 110) -- (which way it lies from the walk)
		local h = (34 + 210 * math.exp(-((a + 0.27) / 0.15) ^ 2) + 100 * math.exp(-((a - 0.46) / 0.12) ^ 2)) * r:NextNumber(0.7, 1.12) * (1 + far * 0.35)
		if math.abs(a - 0.2) < 0.075 then
			h = r:NextNumber(18, 30)
		end
		tower(x, z, w, h, 1 + (i * 3 + r:NextInteger(0, 1)) % 5, far, false)
	end
	for i = 1, if self.lite then 5 else 11 do
		local m = if self.lite then 5 else 11
		local far = (i * 0.618) % 1
		tower(-470 - far * 330, (-0.7 + 1.4 * (i - 0.5) / m) * 460, r:NextNumber(24, 46), r:NextNumber(50, 170), 1 + (i * 2) % 5, far, true)
	end
	-- the quay under them, and its trees
	for _, q in { { 408, -1 }, { -440, 1 } } do
		self:part(f, V(16, 9, 1300), F(q[1], 2, 0), if q[2] < 0 then rgb(66, 70, 108) else rgb(170, 138, 128), M.SmoothPlastic, { Name = "Quay" })
		for i = 1, if self.lite then 8 else 20 do
			local m = if self.lite then 8 else 20
			local z = -560 + 1120 * (i - 0.5) / m + r:NextNumber(-12, 12)
			local w = r:NextNumber(30, 62)
			self:egg(f, V(22, r:NextNumber(16, 30), w), F(q[1] + q[2] * -6, 9, z), if q[2] < 0 then rgb(60, 72, 104) else rgb(158, 128, 96), M.SmoothPlastic, { Name = "Trees" })
		end
	end
end

-- ── putting it up ───────────────────────────────────────────────────────────
function OpeningSet.build(parent: Instance, o: any?): any
	local q = o or {}
	local self: any = setmetatable({
		base = F(OpeningSet.ORIGIN),
		lite = q.lite == true, stop = q.stop, chunk = if q.lite then 60 else 110, made = 0,
		rng = Random.new(1206), t = 0,
		beacons = {}, swings = {}, flickers = {}, hazards = {}, water = {}, swells = {}, rafts = {}, shines = {}, floats = {}, flags = {}, gateLights = {}, hillParts = {}, lampHeads = {}, roads = {},
		angle = 0, slid = 0, tipped = 0,
	}, OpeningSet)
	local f = Instance.new("Folder")
	f.Name = "OpeningSet"
	f:SetAttribute("ClientScene", true)
	f.Parent = parent
	self.folder = f
	self.both, self.night, self.dawn = folder("Both", f), folder("Night", f), folder("Dawn", f)
	local ok, err = pcall(function()
		local b = self.both
		-- (what stands through both: the towers, the road beyond the break, the water, the hills)
		-- (on a small device in longer pieces, and plain sooner: where nobody goes near)
		local x = -FAR
		while x < HINGE - 1 do
			local to = if self.lite and x < -190 then x + 50 else math.min(HINGE, x + 25)
			self:stretch(b, F(0, D, 0), x, to, if x > (if self.lite then -140 else -190) then 2 elseif x > (if self.lite then -190 else -260) then 1 else 0)
			x = to
		end
		x = 66
		while x < FAR - 1 do
			local to = math.min(FAR, x + (if self.lite and x > 110 then 52.8 else 26.4))
			self:stretch(b, F(0, D, 0), x, to, if x < 140 and not self.lite then 2 elseif x < (if self.lite then 110 else 220) then 1 else 0)
			x = to
		end
		self:tower(b, -TX)
		self:tower(b, TX)
		for _, z in { -17.4, 17.4 } do
			self:cables(b, -TX, -FAR, z, true)
			self:cables(b, TX, FAR, z, true)
		end
		for _, p in { { -150, 1 }, { -186, -1 }, { 100, 1 }, { 136, -1 }, { -230, 1 } } do
			self:lampPost(b, F(p[1], D, p[2] * 15.5), p[2], { light = math.abs(p[1]) < 160, both = true })
		end
		self:river(b)
		self:hills(b)
		if q.only ~= "dawn" then
			self:nightFolder()
		end
		self:dawnFolder()
	end)
	if not ok then
		self:destroy()
		error(err, 0)
	end
	return self
end

-- ── where things are ────────────────────────────────────────────────────────
function OpeningSet:point(x: number, y: number, z: number): Vector3
	return (self.base * F(x, y, z)).Position
end
function OpeningSet:at(x: number, y: number, z: number, yaw: number?): CFrame
	return self.base * F(x, y, z) * A(0, yaw or 0, 0)
end
-- (the hinge as it hangs, in the set's own studs)
function OpeningSet:hang(deg: number): CFrame
	return F(HINGE, D, 0) * A(0, 0, rad(-deg))
end
function OpeningSet:deckAt(x: number, z: number): CFrame
	if self.now ~= "dawn" and x > HINGE and x < 4 then
		return self:hang(self.angle) * F((x - HINGE) / math.cos(rad(self.angle)), 0, z)
	end
	return F(x, D, z)
end
-- the road under somebody: upright, whatever the slope
function OpeningSet:deck(x: number, z: number): CFrame
	return self.base * F(self:deckAt(x, z).Position)
end

-- ── moving pieces that may be wearing the kit's models by now ───────────────
local function held(model: Instance, pivot: CFrame): any
	local parts, off = {}, {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			table.insert(off, pivot:ToObjectSpace(p.CFrame))
		end
	end
	return { parts = parts, off = off }
end
local function carry(h: any, pivot: CFrame)
	local cfs = table.create(#h.parts)
	for i, o in h.off do
		cfs[i] = pivot * o
	end
	Workspace:BulkMoveTo(h.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
-- (it tips over the road's broken edge)
local LIP = F(WEST - HINGE, 0, 0)
function OpeningSet:busPivot(): CFrame
	return self.base * self:hang(self.angle) * LIP * A(0, 0, rad(-self.tipped)) * LIP:Inverse() * self.busAt * F(0, 0, -self.slid)
end
-- (taken hold of once, when the film begins: the models are on by then)
function OpeningSet:grip()
	-- (the kit's hubs are bright chrome, white under these lights: here they are dark steel)
	for _, p in self.folder:GetDescendants() do
		if p.Name == "wheel__rim" and p:IsA("BasePart") then
			p.Color = rgb(58, 62, 72)
		end
	end
	if self.leaf then
		self.leafHeld = held(self.leaf, self.base * self:hang(self.angle))
		self.busHeld = held(self.bus, self:busPivot())
	end
end
function OpeningSet:tilt(deg: number)
	if not self.leaf or deg == self.angle then
		return
	end
	if not self.leafHeld then
		self:grip()
	end
	self.angle = deg
	carry(self.leafHeld, self.base * self:hang(deg))
	carry(self.busHeld, self:busPivot())
end
function OpeningSet:slide(studs: number)
	if not self.bus or studs == self.slid then
		return
	end
	if not self.busHeld then
		self:grip()
	end
	self.slid = studs
	carry(self.busHeld, self:busPivot())
end

function OpeningSet:tip(deg: number)
	if not self.bus or deg == self.tipped then
		return
	end
	if not self.busHeld then
		self:grip()
	end
	self.tipped = deg
	carry(self.busHeld, self:busPivot())
end

-- ── its light ───────────────────────────────────────────────────────────────
OpeningSet.SKIES = {
	night = {
		light = { ClockTime = 0.4, Brightness = 1.1, Ambient = rgb(30, 38, 62), OutdoorAmbient = rgb(52, 66, 104), ExposureCompensation = 0.32, EnvironmentDiffuseScale = 0.4, EnvironmentSpecularScale = 0.9, FogEnd = 100000 },
		air = { Density = 0.33, Offset = 0.12, Color = rgb(52, 78, 132), Decay = rgb(18, 26, 56), Glare = 0, Haze = 2.1 },
		grade = { TintColor = rgb(214, 226, 255), Brightness = 0, Contrast = 0.16, Saturation = 0.08 },
		clouds = { Cover = 0.94, Density = 0.8, Color = rgb(44, 56, 86) },
		rays = 0,
	},
	dawn = {
		-- (blue in the shade, gold where the sun is)
		light = { ClockTime = 6.938, GeographicLatitude = 62.2, Brightness = 3.2, Ambient = rgb(72, 80, 118), OutdoorAmbient = rgb(108, 118, 164), ColorShift_Top = rgb(70, 34, 0), ExposureCompensation = 0.1, EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.8, FogEnd = 100000 },
		air = { Density = 0.2, Offset = 0.1, Color = rgb(226, 188, 176), Decay = rgb(112, 130, 196), Glare = 0.7, Haze = 0.7 },
		grade = { TintColor = rgb(255, 246, 238), Brightness = 0.01, Contrast = 0.12, Saturation = 0.14 },
		clouds = { Cover = 0.5, Density = 0.36, Color = rgb(255, 208, 184) },
		rays = 0.12,
	},
}
function OpeningSet:keep(inst: any, props: any)
	-- (as it was before we touched it, once)
	self.kept = self.kept or {}
	local was = self.kept[inst]
	if not was then
		was = {}
		self.kept[inst] = was
	end
	for k, v in props do
		if was[k] == nil then
			local ok, now = pcall(function()
				return inst[k]
			end)
			if ok then
				was[k] = now
			end
		end
		pcall(function()
			inst[k] = v
		end)
	end
end
function OpeningSet:sky(name: string)
	local s = OpeningSet.SKIES[name]
	self:keep(Lighting, s.light)
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if not air then
		air = Instance.new("Atmosphere")
		air.Name = "OpeningAir"
		air.Parent = Lighting
		self.air = air
	end
	self:keep(air, s.air)
	if not self.grade then
		self.grade = Instance.new("ColorCorrectionEffect")
		self.grade.Name = "OpeningGrade"
		self.grade.Parent = Lighting
	end
	for k, v in s.grade do
		self.grade[k] = v
	end
	local clouds = Workspace:FindFirstChildOfClass("Terrain") and (Workspace:FindFirstChildOfClass("Terrain") :: any):FindFirstChildOfClass("Clouds")
	if clouds then
		self:keep(clouds, { Enabled = true, Cover = s.clouds.Cover, Density = s.clouds.Density, Color = s.clouds.Color })
	end
	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if rays then
		self:keep(rays, { Enabled = s.rays > 0, Intensity = s.rays, Spread = 0.6 })
	end
end
function OpeningSet:look(name: string)
	self.now = name
	self:sky(name)
	self.night.Parent = if name == "night" then self.folder else nil
	self.dawn.Parent = if name == "dawn" then self.folder else nil
	local dawn = name == "dawn"
	for _, p in self.water do
		p.Color = if dawn then rgb(82, 104, 146) else rgb(34, 62, 106)
		p.Reflectance = if dawn then 0.32 else 0.18
	end
	for _, s in self.swells do
		s.p.Color = if dawn then rgb(92, 116, 158) else rgb(46, 82, 132)
	end
	for _, r in self.rafts do
		for _, b in r.beams do
			b.Color = ColorSequence.new(if dawn then rgb(255, 216, 180) else rgb(66, 118, 206))
		end
	end
	for _, p in self.hillParts do
		p.Color = if dawn then rgb(138, 132, 176) else rgb(30, 40, 66)
	end
	for _, p in self.roads do
		-- (black with rain; dry and pale in the morning)
		p.Color, p.Reflectance = if dawn then rgb(98, 98, 112) else ROAD, if dawn then 0 else 0.06
	end
	for _, e in self.lampHeads do
		e.p.Color, e.p.Material = if dawn then DARK_GLASS else WARM, if dawn then M.Glass else M.Neon
		if e.l then
			e.l.Enabled = not dawn
		end
	end
end
function OpeningSet:restore()
	for inst, was in self.kept or {} do
		for k, v in was do
			pcall(function()
				inst[k] = v
			end)
		end
	end
	self.kept = nil
	if self.air then
		self.air:Destroy()
		self.air = nil
	end
	if self.grade then
		self.grade:Destroy()
		self.grade = nil
	end
end

-- ── every frame ─────────────────────────────────────────────────────────────
function OpeningSet:step(dt: number, eye: Vector3?)
	self.t += dt
	local t = self.t
	local parts, cfs = {}, {}
	local function put(p: BasePart, cf: CFrame)
		table.insert(parts, p)
		table.insert(cfs, self.base * cf)
	end
	if self.now == "night" then
		for _, s in self.swings do
			if s.off then
				continue
			end
			local at = s.from
			local lean = s.lean + math.sin(t * s.w + s.o) * s.swing
			for i, p in s.parts do
				-- (the end is late after the top)
				local a = rad(lean * (0.35 + 0.65 * i / #s.parts) + math.sin(t * s.w - i * 0.42 + s.o) * s.swing * 0.55)
				local b = rad(math.sin(t * s.w * 0.7 + s.o * 2 - i * 0.3) * s.swing * 0.3)
				local dir = V(math.sin(a), -math.cos(a) * math.cos(b), math.sin(b)).Unit
				local to = at + dir * s.seg
				put(p, between(at, to))
				at = to
			end
		end
		if self.rain and eye then
			local e = self.base:PointToObjectSpace(eye)
			put(self.rain, F(e.X, e.Y + 34, e.Z))
		end
	else
		for _, r in self.flags do
			local at = r.top
			for i, list in r.parts do
				local k = i / #r.parts
				local bend = A(0, 0, rad(4 + 9 * k + math.sin(t * 2.3 - i * 0.8 + r.o) * 9 * k)) * A(0, math.sin(t * 1.7 - i * 0.6 + r.o) * 0.12 * k, 0)
				local cf = at * bend
				for _, e in list do
					put(e[1], cf * e[2])
				end
				at = F((cf * F(0, -r.h, 0)).Position) * r.top.Rotation
			end
		end
	end
	for _, w in self.swells do
		-- (each back goes its way toward the lens, sinks and comes up again)
		local k = (t * 0.11 * w.w + w.o / 6) % 1
		local rise = math.sin(k * math.pi)
		put(w.p, F(w.x, -w.d / 2 - 0.4 + w.up * rise * 1.9, w.z + (k - 0.5) * 22) * A(0, w.yaw, 0))
	end
	for _, r in self.rafts do
		put(r.host, F(math.sin(t * 0.21 + r.o) * 14 * r.way, 0.55 + math.sin(t * 0.9 + r.o) * 0.12, math.sin(t * 0.13 * r.way + r.o) * 26))
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- lights that wink, lamps that fail, the water's glints (a few of them each frame)
	local on = t % 1.4 < 0.7
	if on ~= self.wink then
		self.wink = on
		for _, p in self.beacons do
			p.Transparency = if on then 0 else 0.8
		end
	end
	local blink = t % 0.8 < 0.42
	if blink ~= self.blink then
		self.blink = blink
		for _, p in self.hazards do
			p.Transparency = if blink then 0 else 0.85
		end
	end
	for _, f in self.flickers do
		local lit = math.noise(t * 7 + f.o, f.o) > -0.12
		if lit ~= f.on then
			f.on = lit
			if f.l then
				f.l.Enabled = lit
			end
			f.p.Transparency = if lit then (f.clear or 0) else 0.6
		end
	end
	local n = #self.shines
	if n > 0 then
		self.shineAt = ((self.shineAt or 0) % n) + 1
		for _ = 1, math.min(n, if self.lite then 12 else 34) do
			local s = self.shines[self.shineAt]
			self.shineAt = self.shineAt % n + 1
			local w = s.w * math.max(0.12, 0.7 + 0.5 * math.sin(t * s.s + s.o))
			s.b.Width0, s.b.Width1 = w, w
		end
	end
	if self.search and self.now == "night" and not self.aimed then
		local a = t * 0.5
		self.search.aim(V(-30 + math.sin(a) * 120, 60 + math.cos(a * 0.7) * 40, -20))
	end
	if self.gate and self.now == "night" then
		pcall(self.gate.step, self.gate, dt)
	elseif self.skyGate and self.now == "dawn" then
		pcall(self.skyGate.step, self.skyGate, dt)
	end
end

function OpeningSet:destroy()
	if self.dead then
		return
	end
	self.dead = true
	self:restore()
	for _, g in { self.gate or false, self.skyGate or false } do
		if g then
			pcall(g.destroy, g)
		end
	end
	for _, f in { self.night, self.dawn, self.both, self.folder } do
		if f then
			f:Destroy()
		end
	end
end

return OpeningSet
