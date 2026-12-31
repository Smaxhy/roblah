--[[
	THE EXAM HALL (BitLeveling, client): where everybody lays a hand on the orb at twelve, filmed. UI/RankDay
	plays it and has the words, the ladder and SKIP; this is the place, the people in it and the lens.

		local H = ExamHall.new({
			parent = Instance,            where it stands: client/UI/World3D's folder, or a picture's WorldModel
			view = boolean?,              it is a picture (a ViewportFrame): no lamps, no particles there
			kind = "rankday" | "leveler" | "reassess", rank = 1 .. 6 (E .. S),
			color = function(rank) -> Color3, gold = Color3,
			you = { look, scale?, opts? }, kin = { { look, scale? } }?,   (your mother and father, two at most)
			lite = boolean?, calm = boolean? (reduced motion), aspect = number? (the screen, wide / tall),
			on = { touch = f(), lit = f(rank), beyond = f(k), hush = f(), reveal = f(), react = f() }?,
			shake = f("light" | "medium" | "heavy")?,
		}) -> H, or nil when nobody can be built here
		H.plan                   the seconds of it: touch, lit = { E's, D's .. }, beyond, hush, reveal, crowd, react, out
		H:step(t, dt)            the hall as it is `t` seconds in (t only goes on)
		H:jump(t)                straight to `t`: everything before it has happened, silently
		H:lens(t) -> CFrame, number   where the camera is then, and its field of view
		H:whole() -> boolean     everybody who is seen from near stands there dressed
		H:destroy()

	THE LIGHT CLIMBS THROUGH THE WHOLE ROOM. Behind the orb hangs a dead ring of six arcs, one for a rank;
	each that is reached lights in its own colour, and with it the next pair of pillars, from the orb out to
	the door. So an E-rank's hall stays dark but for one arc, and an S-rank's is lit to the last corner. The
	letter comes to stand inside of the ring. What the people do says the rest: an E-rank looks at their
	hand and their mother comes up to the steps; at an S everybody is on their feet.
]]
local ExamHall = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi, max, min = math.rad, math.sin, math.cos, math.pi, math.max, math.min
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function hunter(name: string): any
	local ok, m = pcall(function()
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("LifeSim")
		return require((shared :: any).Hunter:FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function smooth(x: number): number
	x = clamp01(x)
	return x * x * (3 - 2 * x)
end

-- ── where things are (studs; the door is toward +Z, the orb toward -Z) ─────────────────────────
local DAIS = 1 -- (the floor the orb stands on, two steps up)
local ORB, BALL = V(0, DAIS + 1.85, -22), 1.35
local BACK = -46 -- the wall behind it
local RING, RADIUS = V(0, 13.4, BACK + 1.6), 9
local ROWS = { -40, -28, -16, -4, 8 } -- the pillars, from the orb's end to the door's
ExamHall.ORB, ExamHall.BALL, ExamHall.DAIS = ORB, BALL, DAIS

local FLOOR, STONE, PALE, WALLS = rgb(32, 42, 66), rgb(62, 76, 108), rgb(104, 122, 160), rgb(42, 54, 84)
local STEEL, CLOTH, WOOD, GOLD = rgb(70, 80, 104), rgb(30, 56, 116), rgb(74, 60, 54), rgb(214, 178, 104)
local DEAD = rgb(62, 72, 100)

-- the question mark a Leveler's reading ends in, in the letters' own box (client/RiseScene.LETTERS)
local UNREAD = {
	{ -1, 0.85, -0.55, 1.5 }, { -0.55, 1.5, 0.55, 1.5 }, { 0.55, 1.5, 1, 0.95 }, { 1, 0.95, 1, 0.5 }, { 1, 0.5, 0, -0.2 }, { 0, -0.2, 0, -0.75 },
	{ 0, -1.35, 0, -1.6 },
}
local NAMES = { "E", "D", "C", "B", "A", "S" }

-- ── how people stand here (client/Actors' own form: degrees on the body's terms) ────────────────
local POSES = {
	hand = { root = { 14, 0, 0 }, neck = { 30, -10, 4 }, ra = { 62, -22, 0 }, la = { 6, 5, 0 }, rl = { 4, 4 }, ll = { -5, 4 } }, -- looks at the hand
	fist = { root = { -6, 10, 0 }, neck = { -12, -8, 0 }, ra = { 150, 6, 0 }, la = { -8, 14, 0 }, rl = { 8, 7 }, ll = { -8, 7 } },
	cheer = { root = { -7, 0, 0 }, neck = { -14, 0, 0 }, ra = { 168, 16, 0 }, la = { 162, 18, 0 }, rl = { 4, 8 }, ll = { -4, 8 } },
	gasp = { root = { -8, 0, 0 }, neck = { -4, 0, 3 }, ra = { 118, -52, 0 }, la = { 114, -54, 0 }, rl = { 6, 3 }, ll = { -6, 3 } }, -- both hands to the mouth
	open = { root = { 10, 0, 0 }, neck = { 4, 0, -5 }, ra = { 46, 14, 0 }, la = { 46, 14, 0 }, rl = { 8, 5 }, ll = { -8, 5 } }, -- come here
	slate = { root = { 4, 0, 0 }, neck = { 14, 0, 0 }, ra = { 46, -14, 0 }, la = { 50, -20, 0 }, rl = { 3, 5 }, ll = { -3, 5 } }, -- reads the slate in their hands
}
local function clap(t: number): any
	local k = math.abs(sin(t * 11))
	return { root = { -2, 0, 0 }, neck = { -8, 0, 0 }, ra = { 88, -18 - 20 * k, 0 }, la = { 88, -18 - 20 * k, 0 }, rl = { 3, 5 }, ll = { -3, 5 } }
end
-- THE PALM ON THE ORB, whatever their size: { size, the body's turn, the arm's lift, how far in it goes, how
-- far from the orb's middle they stand }, measured on the rig itself (tests/rank_scene_check: the palm lies
-- flat on the near side of it)
local REACH = { { 0.6, -28, 97, -14, 2.62 }, { 0.75, -26, 84, -16, 2.66 }, { 0.88, -26, 78, -16, 2.69 }, { 1, -20, 66, -32, 2.58 } }
local function reach(scale: number): (any, number)
	local a, b = REACH[1], REACH[#REACH]
	for i = 1, #REACH - 1 do
		if scale >= REACH[i][1] then
			a, b = REACH[i], REACH[i + 1]
		end
	end
	local k = clamp01((scale - a[1]) / (b[1] - a[1]))
	local function at(i: number): number
		return a[i] + (b[i] - a[i]) * k
	end
	return {
		root = { 3, at(2), 0 }, neck = { 2, -at(2), 0 }, ra = { at(3), at(4), 0 }, la = { -4, 7, 0 }, rl = { 8, 3 }, ll = { -8, 4 },
	}, ORB.Z + at(5)
end
ExamHall.reach = reach

-- ── the seconds of it ────────────────────────────────────────────
function ExamHall.timing(kind: string, rank: number): any
	local top = if kind == "leveler" then 6 else rank
	local p: any = { up = 1.5, stand = 2.25, touch = 2.75, lit = {}, beyond = {} }
	local t = p.touch + 0.6
	local each = if top >= 5 then 0.44 else 0.55
	for i = 1, top do
		p.lit[i] = t
		t += each
	end
	if kind == "leveler" then
		for k = 1, 3 do
			t += 0.1
			p.beyond[k] = t
			t += 0.4
		end
	end
	local great = top >= 5
	p.hush = t
	p.reveal = t + (if top >= 4 then 0.55 else 0.35)
	p.crowd = p.reveal + (if great then 1.75 else 2)
	p.react = p.crowd + (if great then 1.25 else 0)
	p.out = p.react + (if great then 2.4 else 2.1)
	return p
end

local Hall = {}
Hall.__index = Hall

function Hall:part(size: Vector3, cf: CFrame, color: Color3, material: any?, o: any?): BasePart
	local q = o or {}
	local p = Instance.new((if q.wedge then "WedgePart" else "Part") :: any) :: any
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CastShadow = q.shadow == true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if q.shape then
		p.Shape = q.shape
	end
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material or M.SmoothPlastic
	p.Transparency, p.Reflectance = q.clear or 0, q.shine or 0
	p.Name = q.name or "Set"
	p.Parent = self.folder
	self.parts += 1
	return p
end
-- a round piece standing upright
function Hall:round(across: number, tall: number, at: Vector3, color: Color3, material: any?, o: any?): BasePart
	local q = table.clone(o or {})
	q.shape = Enum.PartType.Cylinder
	return self:part(V(tall, across, across), F(at) * A(0, 0, pi / 2), color, material, q)
end
-- (what's lit is drawn as light, client/FxShipped, never as a lit block)
function Hall:glow(p: any, color: Color3)
	p.Material, p.Color = M.Neon, color
	if self.Shipped and not self.view then
		pcall(self.Shipped.wear, p)
	end
end
function Hall:lamp(at: Vector3, color: Color3, bright: number, range: number): any
	if self.view then
		return { Color = color, Brightness = bright, Range = range } -- (a picture has its own light)
	end
	local holder = self:part(V(0.2, 0.2, 0.2), F(at), color, nil, { clear = 1, name = "Lamp" })
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = color, bright, range, false
	l.Parent = holder
	return l
end

-- ── the room ───────────────────────────────────────────────────
function Hall:build()
	local lite = self.lite
	local wood, slate = M.WoodPlanks, M.Slate
	-- floor, walls, roof
	self:part(V(44, 1, 76), F(0, -0.5, -10), FLOOR, M.Marble, { shine = 0.08, name = "Floor", shadow = true })
	self:part(V(44, 34, 1.4), F(0, 16, BACK - 0.7), WALLS, M.Concrete, { name = "Wall" })
	self:part(V(44, 34, 1.4), F(0, 16, 27.2), WALLS, M.Concrete, { name = "Wall" })
	for _, s in { -1, 1 } do
		self:part(V(1.4, 34, 76), F(s * 21.4, 16, -10), WALLS, M.Concrete, { name = "Wall" })
		-- (a skirting, a pale line at the height of a hand, a dark one under the roof)
		self:part(V(0.5, 1.4, 74), F(s * 20.6, 0.7, -10), STONE, slate)
		self:part(V(0.4, 0.3, 74), F(s * 20.6, 4.6, -10), PALE)
		self:part(V(1.2, 1.2, 74), F(s * 20.2, 26, -10), STONE, slate)
	end
	self:part(V(44, 1.4, 76), F(0, 32.4, -10), rgb(22, 28, 44), M.Concrete, { name = "Roof", shadow = true })
	for _, z in ROWS do
		self:part(V(42, 1.6, 1.8), F(0, 29.4, z), STONE, slate, { name = "Beam" })
	end

	-- the pillars, each with a line of light in its face, dead until the light has come that far
	self.lines = {}
	for i, z in ROWS do
		self.lines[i] = {}
		for _, s in { -1, 1 } do
			local x = s * 15.4
			self:part(V(3.6, 1.5, 3.6), F(x, 0.75, z), STONE, slate)
			self:part(V(2.5, 27, 2.5), F(x, 14, z), PALE:Lerp(STONE, 0.4), M.Concrete, { name = "Pillar" })
			self:part(V(3.5, 1.3, 3.5), F(x, 27.6, z), STONE, slate)
			table.insert(self.lines[i], self:part(V(0.22, 20, 0.5), F(x - s * 1.32, 14, z), DEAD, nil, { name = "Line" }))
			if not lite then
				self:part(V(0.26, 20.8, 0.95), F(x - s * 1.2, 14, z), STEEL, M.Metal)
			end
		end
	end
	-- between them tall windows, a cold morning behind them
	for i = 1, #ROWS - 1 do
		local z = (ROWS[i] + ROWS[i + 1]) / 2
		for _, s in { -1, 1 } do
			local x = s * 20.6
			self:part(V(0.3, 16, 6), F(x, 14.4, z), rgb(150, 182, 232), M.Glass, { clear = 0.12, name = "Pane" })
			self:part(V(0.5, 0.6, 7), F(x - s * 0.1, 6.2, z), STONE, slate)
			self:part(V(0.5, 0.6, 7), F(x - s * 0.1, 22.6, z), STONE, slate)
			for k = -1, 1 do
				self:part(V(0.45, 16, 0.3), F(x - s * 0.1, 14.4, z + k * 3.1), STEEL, M.Metal)
			end
			for k = 1, (if lite then 1 else 3) do
				self:part(V(0.4, 0.24, 6.2), F(x - s * 0.1, 6.4 + k * 4, z), STEEL, M.Metal)
			end
		end
	end

	-- the way to it: blue cloth with a pale edge, ropes on gold posts either side
	self:part(V(4.6, 0.12, 33), F(0, 0.06, 1), CLOTH, M.Fabric, { name = "Cloth" })
	self.edges = {}
	for _, s in { -1, 1 } do
		table.insert(self.edges, self:part(V(0.22, 0.14, 33), F(s * 2.3, 0.07, 1), PALE, nil, { name = "Edge" }))
		local zs = if lite then { -3, 4, 11 } else { -3, 2, 7, 12 }
		for i, z in zs do
			local x = s * 3.4
			self:round(0.9, 0.16, V(x, 0.08, z), GOLD, M.Metal)
			self:round(0.2, 2.6, V(x, 1.3, z), GOLD, M.Metal)
			self:part(V(0.42, 0.42, 0.42), F(x, 2.7, z), GOLD, M.Metal, { shape = Enum.PartType.Ball })
			local far = zs[i + 1]
			if far then
				-- (a rope hangs: four lengths of it)
				local n, prev = 4, V(x, 2.4, z)
				for k = 1, n do
					local u = k / n
					local at = V(x, 2.4 - 0.62 * (1 - (2 * u - 1) ^ 2), z + (far - z) * u)
					self:part(V(0.16, 0.16, (at - prev).Magnitude + 0.06), CFrame.lookAt((at + prev) / 2, at), rgb(56, 84, 160), M.Fabric)
					prev = at
				end
			end
		end
	end
	-- benches along both sides
	for _, s in { -1, 1 } do
		for _, z in (if lite then { -8 } else { -12.5, -5.5, 1.5 }) do
			local x = s * 9.4
			self:part(V(2, 0.3, 5.6), F(x, 1.35, z), WOOD, wood)
			self:part(V(0.3, 1.5, 5.6), F(x + s * 1.05, 2.4, z) * A(0, 0, -s * 0.12), WOOD, wood)
			for _, k in { -2.2, 2.2 } do
				self:part(V(1.7, 1.2, 0.35), F(x, 0.6, z + k), STEEL, M.Metal)
			end
		end
	end

	-- two round steps, the stand, and the orb in its claws
	self:round(15, 0.5, V(0, 0.25, ORB.Z), STONE, M.Marble, { shadow = true })
	self:round(11.6, 0.5, V(0, 0.75, ORB.Z), PALE:Lerp(STONE, 0.25), M.Marble, { shadow = true, shine = 0.05 })
	self:round(3, 0.26, V(0, DAIS + 0.13, ORB.Z), STEEL, M.Metal)
	self:round(2, 0.3, V(0, DAIS + 0.4, ORB.Z), GOLD, M.Metal)
	for k = 0, 3 do
		-- (four claws, low enough to leave the glass free)
		local turn = A(0, pi / 4 + k * pi / 2, 0)
		self:part(V(0.3, 1, 0.24), F(0, DAIS + 0.86, ORB.Z) * turn * F(0, 0, 1.12) * A(rad(28), 0, 0), GOLD, M.Metal)
	end
	self.core = self:part(V(0.6, 0.6, 0.6), F(ORB), rgb(206, 226, 255), nil, { shape = Enum.PartType.Ball, name = "Core" })
	self:glow(self.core, rgb(206, 226, 255))
	self.orb = self:part(V(1, 1, 1) * BALL * 2, F(ORB), rgb(188, 212, 250), M.Glass, { shape = Enum.PartType.Ball, clear = 0.52, shine = 0.12, name = "Orb" })
	self.motes = {}
	if not lite then
		for i = 1, 6 do
			local m = self:part(V(0.13, 0.13, 0.13), F(ORB), WHITE, nil, { shape = Enum.PartType.Ball, name = "Mote" })
			self:glow(m, rgb(226, 238, 255))
			self.motes[i] = m
		end
	end
	-- the slate the reading goes to, beside it
	self:part(V(0.5, 2.6, 0.5), F(-4.6, DAIS + 1.3, -23.8), STEEL, M.Metal)
	self.slate = self:part(V(2.2, 1.4, 0.14), F(-4.6, DAIS + 2.9, -23.7) * A(rad(-24), rad(24), 0), rgb(120, 168, 240), nil, { name = "Slate" })

	-- the ring on the wall behind: dead metal, six arcs in it
	self:part(V(0.5, RADIUS * 1.92, RADIUS * 1.92), F(RING.X, RING.Y, RING.Z - 0.7) * A(0, pi / 2, 0), rgb(16, 21, 36), nil, { shape = Enum.PartType.Cylinder, name = "Disc" })
	local n = if lite then 24 else 40
	for i = 1, n do
		local a = i / n * 2 * pi
		self:part(V(1.5, RADIUS * 2 * pi / n * 1.1, 0.9), F(RING.X, RING.Y, RING.Z) * A(0, 0, a) * F(RADIUS, 0, 0), STEEL, M.Metal, { name = "RingMetal" })
	end
	self.arcs = {}
	local each = if lite then 5 else 7
	for i = 1, 6 do
		self.arcs[i] = {}
		for k = 1, each do
			-- (from the bottom round by the left: E is the first sixth, S closes it)
			local a = -pi / 2 - ((i - 1) + (k - 0.5) / each * 0.94 + 0.03) * pi / 3
			local r = RADIUS * 0.86
			table.insert(self.arcs[i], self:part(V(0.62, r * pi / 3 / each * 1.02, 0.3), F(RING.X, RING.Y, RING.Z + 0.2) * A(0, 0, a) * F(r, 0, 0), DEAD, nil, { name = "Arc" }))
		end
	end
	-- the Association's cloth either side of it
	for _, s in { -1, 1 } do
		local x = s * 12.2
		self:part(V(4.4, 19, 0.2), F(x, 14, BACK + 0.6), CLOTH, M.Fabric, { name = "Banner" })
		self:part(V(4.4, 0.5, 0.26), F(x, 5, BACK + 0.6), GOLD, M.Fabric)
		self:part(V(5, 0.4, 0.4), F(x, 23.6, BACK + 0.7), GOLD, M.Metal)
		for _, e in { -1.9, 1.9 } do
			self:part(V(0.24, 18.4, 0.26), F(x + e, 14, BACK + 0.6), PALE, M.Fabric)
		end
		if not lite then
			for k = 1, 10 do
				local a = k / 10 * 2 * pi
				self:part(V(0.3, 0.86, 0.28), F(x, 16.5, BACK + 0.6) * A(0, 0, a) * F(1.25, 0, 0), PALE, M.Fabric)
			end
		end
	end
	-- lamps over the way: rings of light on long rods, the only light before the orb's
	self.rings = {}
	for _, z in (if lite then { -8 } else { 4, -10 }) do
		self:part(V(0.14, 9, 0.14), F(0, 24.6, z), STEEL, M.Metal)
		for k = 1, 12 do
			local a = k / 12 * 2 * pi
			table.insert(self.rings, self:part(V(0.4, 0.3, 1.5), F(0, 20, z) * A(0, a, 0) * F(2.7, 0, 0), rgb(214, 226, 250), nil, { name = "LampRing" }))
		end
	end
	-- the door behind everybody, and its frame
	self:part(V(9, 12.6, 0.8), F(0, 6.3, 26.3), STONE, slate)
	for _, s in { -1, 1 } do
		self:part(V(3.9, 11, 0.5), F(s * 2, 5.5, 25.9), rgb(50, 66, 108), wood)
		self:part(V(0.2, 1.4, 0.3), F(s * 0.45, 5.2, 25.5), GOLD, M.Metal)
	end

	-- light: the lamps over the way, one on whoever stands at the orb, and the orb's own
	self.over = self:lamp(V(0, 19, -4), rgb(206, 220, 250), 1.1, 44)
	self.back = self:lamp(V(0, 16, -36), rgb(120, 156, 230), 1, 34)
	self.face = self:lamp(ORB + V(1.4, 4, 5.4), rgb(255, 238, 220), 1, 13)
	self.shine = self:lamp(ORB + V(0, 0.4, 0), rgb(206, 226, 255), 1.4, 16)
end

-- ── the people ─────────────────────────────────────────────────
function Hall:person(name: string, at: Vector3, toward: Vector3, o: any): any
	local Actors = self.Actors
	local ask = table.clone(o)
	ask.name = name
	local ok, a = pcall(Actors.person, self.folder, ask)
	if not ok or not a then
		return nil
	end
	a:place(F(at))
	a:face(toward)
	a:snap("relax")
	table.insert(self.cast, a)
	return a
end
function Hall:people(o: any): boolean
	local Looks = hunter("Looks")
	local you = table.clone(o.you.opts or { civilian = true })
	you.look, you.scale, you.npc = o.you.look, o.you.scale or 1, true
	self.scale = you.scale
	self.reach, self.standZ = reach(self.scale)
	self.you = self:person("You", V(0, 0, -2.6), ORB, you)
	if not self.you then
		return false
	end
	if not Looks then
		return true
	end
	local function dealt(id: string, opts: any, base: any?): any
		local ok, look = pcall(Looks.forPerson, id, base, opts)
		return if ok then look else nil
	end
	local function add(list: any, id: string, at: Vector3, toward: Vector3, scale: number, opts: any, base: any?)
		local look = dealt(id, opts, base)
		local a = look and self:person(id, at, toward, { look = look, civilian = opts.civilian == true, scale = scale })
		if a then
			table.insert(list, a)
		end
		return a
	end
	self.line, self.seated, self.kin = {}, {}, {}
	self.examiner = add({}, "exam_officer", V(-3.6, DAIS, -20.7), V(0, 0, -20.4), 1, { uniform = true }, "assoc_officer")
	if self.examiner then
		self.examiner:snap(POSES.slate)
	end
	-- (whoever is next: children on Rank Day, grown Hunters at a second reading)
	local grown = self.kind == "reassess"
	for i = 1, (if self.lite then 2 else 4) do
		local s = if grown then 1 else 0.78 + (i * 7 % 4) * 0.035
		local a = add(self.line, "exam_next_" .. i .. (if grown then "_grown" else ""), V(if i % 2 == 0 then 0.55 else -0.45, 0, 2.4 + i * 2.7), ORB, s, { civilian = true, mixed = true })
		if a then
			a:snap(if i % 3 == 0 then "ease" elseif i % 2 == 0 then "huddle" else "relax")
		end
	end
	-- (your friend, read the same day: just behind you, where you see each other. And at the back, beside a pillar, whoever
	-- carried you out of the siren: Games/BitLeveling/Childhood.guests)
	if o.friend and type(o.friend.look) == "table" then
		self.friend = self:person("Friend", V(-5.6, 0, -9.4), ORB, { look = o.friend.look, civilian = true, scale = o.friend.scale or self.scale })
		if self.friend then
			self.friend:snap("huddle")
			self.friend:look(V(0, DAIS + 4, self.standZ))
		end
	end
	if o.guest and type(o.guest.look) == "table" then
		self.guest = self:person("Guest", V(4, 0, -0.8), ORB, { look = o.guest.look, scale = 1 })
		if self.guest then
			self.guest:snap("ease")
		end
	end
	for i, k in o.kin or {} do
		if i <= 2 and type(k.look) == "table" then
			local a = self:person("Kin" .. i, V(5.1 + i * 1.7, 0, -15.9 - i), ORB, { look = k.look, civilian = true, scale = k.scale or 1 })
			if a then
				a:snap(if i == 1 then "huddle" else "ease")
				table.insert(self.kin, a)
			end
		end
	end
	for i = 1, (if self.lite then 1 else 3) do
		local s = if i == 2 then 1 else -1
		local a = add(self.seated, "exam_bench_" .. i, V(s * 9.4, 0.05, (if self.lite then -8 else ({ -12.5, -5.5, -5.5 })[i]) + (if i == 3 then 1.4 else -0.6)), V(0, 0, -12), 1, { civilian = true, mixed = true })
		if a then
			a:snap("sit")
		end
	end
	return true
end
function Hall:whole(): boolean
	local Ready = client("FigureReady")
	if not (Ready and Ready.standing) then
		return true
	end
	for i, a in { self.you, self.examiner, self.kin and self.kin[1] } do
		if a then
			local ok, there = pcall(Ready.standing, a.model)
			if ok and not there then
				return false
			end
		end
		if i == 1 and self.lite then
			return true
		end
	end
	return true
end

-- ── what happens ──────────────────────────────────────────────────
function Hall:light(i: number)
	local c = self.color(i)
	for _, p in self.arcs[i] or {} do
		self:glow(p, c)
	end
	for _, p in self.lines[i] or {} do
		self:glow(p, c:Lerp(WHITE, 0.15))
	end
	if i == 6 then
		for _, p in self.edges do
			self:glow(p, c)
		end
	end
	self.lit, self.tint, self.pulse = i, c, 1
end
-- the letter, in strokes, inside of the ring
function Hall:write(color: Color3)
	local Rise = client("RiseScene")
	local strokes = if self.kind == "leveler" then UNREAD else Rise and Rise.LETTERS and Rise.LETTERS[NAMES[self.rank]]
	self.letter = {}
	for _, s in strokes or {} do
		local a, b = V(s[1], s[2], 0), V(s[3], s[4], 0)
		local p = self:part(V(1, 1, 1), F(RING), color, nil, { clear = 1, name = "Stroke" })
		p.Material = M.Neon
		if self.Shipped and not self.view then
			pcall(self.Shipped.wear, p)
		end
		table.insert(self.letter, { part = p, a = a, b = b })
	end
	self:letterAt(0)
end
local TALL = 3.1 -- (studs for one of the letter's own units: 3.2 of them high)
function Hall:letterAt(k: number)
	local big = 1 + 0.9 * (1 - k) ^ 3
	for _, s in self.letter or {} do
		local a, b = s.a * TALL * big, s.b * TALL * big
		local mid, along = (a + b) / 2, b - a
		local turn = math.atan2(along.Y, along.X)
		s.part.Size = V(along.Magnitude + 0.7 * big, 0.95 * big, 0.5)
		s.part.CFrame = F(RING + mid + V(0, 0, 0.9)) * A(0, 0, turn)
		s.part.Transparency = 1 - k
	end
end
function Hall:crack(color: Color3)
	for i = 1, 9 do
		local turn = A(0, i * 2.4, 0) * A(rad(-50 + (i * 37) % 100), 0, rad(i * 53 % 180))
		self:glow(self:part(V(0.05, 0.5 + (i % 3) * 0.35, 0.05), F(ORB) * turn * F(0, 0, BALL * 0.99), color, nil, { name = "Crack" }), WHITE:Lerp(color, 0.3))
	end
end

function Hall:cues()
	local p, on, you = self.plan, self.on, self.you
	local list: { any } = {}
	local function at(t: number, f: () -> ())
		table.insert(list, { t = t, f = f })
	end
	local function told(name: string, ...)
		if on[name] and not self.silent then
			pcall(on[name], ...)
		end
	end
	local function fx(name: string, ...)
		if self.fx and not self.silent then
			pcall(self.fx[name], self.fx, ...)
		end
	end
	local function jolt(kind: string)
		if self.shake and not self.silent and not self.calm then
			pcall(self.shake, kind)
		end
	end
	local final = if self.kind == "leveler" then self.gold else self.color(self.rank)
	local top = if self.kind == "leveler" then 6 else self.rank
	local wild, warm = top >= 5, top == 3 or top == 4
	at(0, function()
		you:walk(V(0, 0, -14.7), p.up, { ease = "in" })
	end)
	at(p.up, function()
		you:walk(V(0, DAIS, self.standZ), p.stand - p.up, { ease = "out" })
	end)
	at(p.stand - 0.05, function()
		you:face(ORB)
		you:pose(self.reach, 8)
		you:mood("resolute")
	end)
	at(p.touch, function()
		self.held = true
		self.pulse = 0.7
		fx("ring", V(0, DAIS + 0.12, ORB.Z), rgb(190, 216, 255), 7, 0.6)
		fx("charge", ORB, rgb(200, 224, 255), 0.55)
		jolt("light")
		told("touch")
	end)
	for i, t in p.lit do
		at(t, function()
			self:light(i)
			fx("ring", V(0, DAIS + 0.12, ORB.Z), self.color(i), 5 + i * 1.6, 0.55)
			if i >= 4 then
				fx("sparks", ORB, self.color(i), 6, 14, 0.5, V(0, 1, 0))
				jolt("light")
			end
			told("lit", i)
		end)
	end
	-- (past S: every arc goes out and comes back wrong, three times, each time brighter)
	for k, t in p.beyond do
		at(t, function()
			for i = 1, 6 do
				for _, q in self.arcs[i] do
					self:glow(q, if (i + k) % 2 == 0 then self.gold else WHITE)
				end
			end
			self.tint, self.pulse = self.gold, 1.4
			if k == 2 then
				self:crack(self.gold)
			end
			fx("ring", V(0, DAIS + 0.12, ORB.Z), self.gold, 12 + k * 3, 0.5)
			jolt("medium")
			told("beyond", k)
		end)
	end
	at(p.hush, function()
		self.hushed = true
		told("hush")
	end)
	at(p.reveal, function()
		self.hushed, self.shown = false, true
		self.tint, self.pulse = final, 1.6
		self:write(final)
		if self.kind ~= "leveler" and self.rank == 6 then
			self:crack(final)
		end
		fx("flash", ORB, final, if wild then 11 else 6, 0.4)
		fx("ring", V(0, DAIS + 0.12, ORB.Z), final, if wild then 26 else 14, 0.8)
		if top >= 3 then
			fx("arrive", V(0, DAIS, ORB.Z), final)
			fx("sparks", ORB, final, if wild then 34 else 14, if wild then 34 else 20, 0.9, V(0, 0.8, 0.4))
		end
		jolt(if wild then "heavy" elseif warm then "medium" else "light")
		-- what everybody does
		if wild then
			you:pose("recoil", 12)
			you:look(RING)
			you:mood("curious")
		elseif warm then
			you:pose("wonder", 7)
			you:look(RING)
			you:mood("smile")
		else
			you:pose("wonder", 5)
			you:look(RING)
		end
		if self.examiner then
			self.examiner:pose(if wild then "recoil" elseif warm then "proud" else POSES.slate, 9)
			if wild then
				self.examiner:look(RING)
			end
		end
		for i, a in self.line or {} do
			a:pose(if wild then ({ "flinch", POSES.cheer, "wonder", POSES.gasp })[(i - 1) % 4 + 1] elseif warm and i % 2 == 1 then clap else "wonder", 8)
			a:look(RING)
		end
		for i, a in self.kin or {} do
			a:pose(if wild then POSES.gasp elseif warm then (if i == 1 then POSES.cheer else clap) else "relax", 7)
			a:look(RING)
			a:mood(if wild then "curious" elseif warm then "joy" else "soft")
		end
		if self.friend then
			self.friend:pose(if wild or warm then POSES.cheer else "wonder", 8)
			self.friend:look(RING)
			self.friend:mood(if wild then "curious" elseif warm then "joy" else "smile")
		end
		if self.guest then
			-- (they've seen you run. It doesn't surprise them)
			self.guest:pose("proud", 4)
			self.guest:mood("smile")
		end
		for i, a in self.seated or {} do
			if wild then
				-- (nobody stays on a bench for that)
				a:walk(a.ground.Position + V(if a.ground.Position.X > 0 then -1.9 else 1.9, -0.05, 0), 0.45, { ease = "out", after = function()
					a:pose(if i % 2 == 0 then POSES.cheer else "point", 9)
				end })
			elseif warm then
				a:pose({ root = { -4, 0, 0, 0 }, neck = { -6, 0, 0 }, ra = { 88, -30, 0 }, la = { 88, -30, 0 }, rl = { 86, 6 }, ll = { 86, 6 } }, 8)
			end
			a:look(RING)
		end
		told("reveal")
	end)
	if wild and not self.calm then
		-- (the phones and cameras along both sides)
		for k = 1, 9 do
			at(p.reveal + 0.5 + k * 0.19, function()
				local s = if k % 2 == 0 then 1 else -1
				fx("flash", V(s * (7.6 + (k * 5 % 4) * 0.7), 3.6 + (k * 3 % 3) * 0.5, -14 + (k * 7 % 16)), WHITE, 2.6, 0.16)
			end)
		end
	end
	at(p.react - 0.12, function()
		local kin = self.kin and self.kin[1]
		you:look(nil)
		-- (you turn round to the hall: the ring and your letter stand behind you)
		you:face(V(1, 0, -6), if wild then 5 else 6)
		if wild then
			you:pose(if self.kind == "leveler" then "wonder" else POSES.fist, 6)
			you:mood(if self.kind == "leveler" then "curious" else "grin")
		elseif warm then
			you:pose(POSES.fist, 8)
			you:mood("grin")
		else
			you:pose(POSES.hand, 6)
			you:mood("soft")
		end
		if kin then
			-- (up the steps to you: an E-rank is somebody's child too)
			kin:walk(V(2.8, DAIS, self.standZ - 0.7), 0.9, { ease = "out", after = function()
				kin:face(V(0, 0, self.standZ + 0.6), 8)
				kin:pose(if wild or warm then POSES.cheer else POSES.open, 7)
			end })
			kin:look(V(0, DAIS + 4 * self.scale, self.standZ))
			kin:mood(if wild or warm then "joy" else "smile")
			local other = self.kin[2]
			if other then
				other:walk(V(4.6, DAIS, self.standZ - 1.7), 1.1, { ease = "out", after = function()
					other:face(V(0, 0, self.standZ + 1.5), 8)
					other:pose(if wild or warm then clap else "ease", 6)
				end })
				other:look(V(0, DAIS + 4 * self.scale, self.standZ))
				other:mood(if wild or warm then "joy" else "smile")
			end
		end
		local friend = self.friend
		if friend then
			-- (and up the steps two at a time: whatever it said, it's you)
			friend:walk(V(-2.7, DAIS, self.standZ + 0.15), 0.8, { ease = "out", after = function()
				friend:face(V(0.6, 0, self.standZ + 3.4), 9)
				friend:pose(if wild or warm then POSES.fist else "relax", 8)
			end })
			friend:look(V(0, DAIS + 4 * self.scale, self.standZ))
			friend:mood("joy")
		end
		for i, a in self.line or {} do
			a:look(V(0, DAIS + 4, self.standZ))
			if not (wild or warm) then
				a:pose(if i == 1 then "huddle" else "relax", 5)
			end
		end
		told("react")
	end)
	table.sort(list, function(a, b)
		return a.t < b.t
	end)
	self.list, self.next = list, 1
end

-- ── the lens ───────────────────────────────────────────────────
-- (each shot: from, to, the eye's two ends, what it looks at, the field of view)
function Hall:film()
	local p = self.plan
	local top = if self.kind == "leveler" then 6 else self.rank
	local headY = DAIS + 4.3 * self.scale
	local shots: { any } = {}
	local function shot(t0: number, t1: number, e0: Vector3, e1: Vector3, a0: Vector3, a1: Vector3, f0: number, f1: number, ease: string?)
		table.insert(shots, { t0 = t0, t1 = t1, e0 = e0, e1 = e1, a0 = a0, a1 = a1, f0 = f0, f1 = f1, ease = ease })
	end
	-- 1. over the heads of those who wait: you, the way, the orb, the dead ring
	shot(0, 1.42, V(-5.4, 8.8, 19), V(-3.6, 6.9, 13.5), V(0, 5.4, -24), V(0, 5, -24), 56, 52)
	-- 2. beside the steps: up them, and the hand
	shot(1.42, p.touch + 0.42, V(6.4, 2.7, -14.4), V(4.5, DAIS + 2.7, -17.4), V(0.2, DAIS + 1.9, -16.4), V(0.1, ORB.Y + 0.55, ORB.Z + 1.1), 50, 42)
	-- 3. over the orb, on your face, while the light climbs
	local cut = if top >= 4 then p.lit[4] - 0.06 else p.reveal
	shot(p.touch + 0.42, cut, V(1.6, headY + 0.9, ORB.Z - 4.4), V(0.7, headY + 0.5, ORB.Z - 3.6), V(0.1, headY - 0.55, self.standZ), V(0, headY - 0.4, self.standZ), 43, 37)
	-- 4. from B up it doesn't stop: you, small, before the wall that lights
	if top >= 4 then
		shot(cut, p.reveal, V(3.7, 1.7, -14.9), V(2.9, 1.9, -15.8), V(-1.6, 8.6, -38), V(-1.2, 9, -38), 68, 62)
	end
	-- 5. the letter, and you before it
	shot(p.reveal, p.crowd, V(3.4, 2.1, -9.4), V(4.8, 2.9, -3.6), V(-0.4, 9.4, -42), V(-0.4, 9.8, -42), 56, 45, "out")
	-- 6. an A or an S: the whole hall is on its feet
	if p.react > p.crowd then
		shot(p.crowd, p.react, V(0.9, headY + 2.1, ORB.Z - 5.2), V(-0.5, headY + 2.7, ORB.Z - 6.2), V(0, headY - 1.2, -12), V(0, headY - 1.2, -12), 58, 54)
	end
	-- 7. you turn round, and who comes up to you
	shot(p.react, p.out + 1, V(0.2, headY - 0.7, self.standZ + 8.8), V(0.3, headY - 0.5, self.standZ + 7.4), V(1, headY + 0.35, self.standZ), V(1, headY + 0.35, self.standZ), 50, 46)
	self.shots = shots
end
function Hall:lens(t: number): (CFrame, number)
	local s = self.shots[#self.shots]
	for _, q in self.shots do
		if t < q.t1 then
			s = q
			break
		end
	end
	local k = clamp01((t - s.t0) / max(0.01, s.t1 - s.t0))
	k = if s.ease == "out" then 1 - (1 - k) ^ 3 else smooth(k)
	if self.calm then
		k = k * 0.4 + 0.3
	end
	local fov = s.f0 + (s.f1 - s.f0) * k
	local aspect = self.aspect or 1.6
	if aspect < 1.3 then
		-- (a phone held upright sees a slice of it: a wider lens)
		fov = min(96, math.deg(2 * math.atan(math.tan(rad(fov / 2)) * min(1.9, 1.3 / aspect))))
	end
	return CFrame.lookAt(s.e0:Lerp(s.e1, k), s.a0:Lerp(s.a1, k)), fov
end

-- ── time passes ─────────────────────────────────────────────────
function Hall:step(t: number, dt: number)
	if self.gone then
		return
	end
	self.t = t
	while self.list[self.next] and self.list[self.next].t <= t do
		local c = self.list[self.next]
		self.next += 1
		c.f()
	end
	for _, a in self.cast do
		a:step(dt)
	end
	-- the orb, and what it does to the room
	self.pulse = max(0, self.pulse - dt * 2.4)
	local p = self.plan
	local climbed = self.lit / 6
	local want = if self.shown then 1 elseif self.hushed then 0.28 elseif self.held then 0.22 + 0.6 * climbed else 0.1 + 0.05 * sin(t * 2.1)
	self.level += (want - self.level) * (1 - math.exp(-dt * (if self.hushed then 9 else 7)))
	self.hue = self.hue:Lerp(self.tint, 1 - math.exp(-dt * 9))
	local core = BALL * 2 * (0.24 + 0.52 * self.level) * (1 + 0.16 * self.pulse)
	self.core.Size = V(core, core, core)
	self.core.Color = self.hue:Lerp(WHITE, 0.45)
	self.orb.Color = rgb(188, 212, 250):Lerp(self.hue, 0.55 * self.level)
	for i, m in self.motes do
		local a = t * (1.1 + i * 0.13) * (1 + self.level) + i * 1.05
		m.CFrame = F(ORB + V(cos(a) * 0.86, sin(a * 0.7 + i) * 0.72, sin(a) * 0.86))
	end
	self.shine.Color = self.hue:Lerp(WHITE, 0.25)
	self.shine.Brightness = 1 + 3.4 * self.level + 3 * self.pulse
	self.shine.Range = 13 + 22 * self.level + 10 * self.pulse
	-- (the lamps over the way go down for it, and come back when somebody has a rank)
	local lamps = if self.held and t < p.react then 0.32 else 1
	self.dim += (lamps - self.dim) * (1 - math.exp(-dt * 5))
	self.over.Brightness = 1.1 * self.dim
	self.back.Color = rgb(120, 156, 230):Lerp(self.hue, self.level)
	self.back.Brightness = 0.7 + 2.2 * self.level * climbed + self.pulse
	for _, r in self.rings do
		r.Color = rgb(214, 226, 250):Lerp(rgb(70, 82, 116), 1 - self.dim)
	end
	if self.letter then
		self:letterAt(clamp01((t - p.reveal) / 0.2))
	end
end
function Hall:jump(t: number)
	self.silent = true
	if self.next <= #self.list then
		while self.list[self.next] and self.list[self.next].t <= t do
			local c = self.list[self.next]
			self.next += 1
			c.f()
		end
		if t >= self.plan.stand and t < self.plan.react then
			self.you:place(F(0, DAIS, self.standZ))
			self.you:face(ORB)
			self.you:snap(self.reach)
		end
	end
	self.silent = false
	self.level = 0.22 + 0.6 * self.lit / 6
	self.hue = self.tint
end
function Hall:destroy()
	self.gone = true
	for _, a in self.cast do
		pcall(a.destroy, a)
	end
	self.folder:Destroy()
end

function ExamHall.new(o: any): any
	local Actors = client("Actors")
	if not (Actors and o and o.parent and o.you and o.you.look) then
		return nil
	end
	local self: any = setmetatable({}, Hall)
	self.Actors, self.Shipped = Actors, client("FxShipped")
	self.view, self.lite, self.calm = o.view == true, o.lite == true, o.calm == true
	self.kind, self.rank = o.kind or "rankday", math.clamp(tonumber(o.rank) or 1, 1, 6)
	self.color, self.gold = o.color, o.gold or rgb(255, 206, 110)
	self.on, self.shake, self.aspect = o.on or {}, o.shake, o.aspect
	self.parts, self.cast = 0, {}
	self.lit, self.level, self.pulse, self.dim = 0, 0.1, 0, 1
	self.tint = rgb(206, 226, 255)
	self.hue = self.tint
	self.folder = Instance.new("Folder")
	self.folder.Name = "ExamHall"
	self.folder:SetAttribute("ClientScene", true)
	self.plan = ExamHall.timing(self.kind, self.rank)
	local ok, err = pcall(function()
		self.folder.Parent = o.parent
		if not self:people(o) then
			error("nobody can be built here", 0)
		end
		self:build()
		if not self.view then
			local StageFx = client("StageFx")
			self.fx = StageFx and StageFx.new(self.folder, { lite = self.lite }) or nil
		end
		self:cues()
		self:film()
		self:step(0, 0)
	end)
	if not ok then
		self:destroy()
		return nil, err
	end
	return self
end

return ExamHall
