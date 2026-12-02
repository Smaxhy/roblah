--[[
	THE FIGHT, DRAWN IN THE WORLD (BitLeveling): what is about a place is shown at that place,
	built from parts (docs/GUI_RESEARCH.md, decisions 13 to 16).

	  telegraphs   a blow that is coming, on the floor where it will land: an outline that says
	               where, and a fill that grows from the source and meets the outline when the
	               blow lands. Circle, cone, line, ring. A boss's are heavier than a monster's.
	  numbers      what a blow did, where it landed: yours float up white (or the element's
	               colour), a crit larger and gold; what hits you is red with a minus; healing
	               green with a plus. A word ("PARRY", "BLOCK") the same way.
	  the marker   what your next blow goes at: a faint ring on the floor under it; locked on,
	               a bright closed one and a mark over its head.

		CombatWorld.init({ root = Folder })              where its parts go
		CombatWorld.telegraph(d)      { id, shape = "circle" | "cone" | "line" | "ring", at, dir?,
		                                radius?, inner?, length?, width?, angle? (degrees), time, source }
		CombatWorld.telegraphEnd(d)   { id, hit }
		CombatWorld.damage(d)         { at, amount, crit?, kind = "monster" | "player" | "heal", color? }
		CombatWorld.word(at, text, color)
		CombatWorld.mark(model | nil, locked)             the target (a Model with a root part)
		CombatWorld.step(dt)                              every frame
		CombatWorld.clear()

	Positions are { x, y, z } tables as the server sends them, or Vector3s. Nothing here collides,
	casts a shadow or can be touched.
]]

local CombatWorld = {}

local WARN = Color3.fromRGB(255, 160, 60)
local DANGER = Color3.fromRGB(255, 64, 76)
local GOLD = Color3.fromRGB(255, 206, 110)
local HEAL = Color3.fromRGB(104, 222, 150)
local WHITE = Color3.new(1, 1, 1)

local root: Instance? = nil
local telegraphs: { [any]: any } = {}
local numbers: { any } = {}
local marker: any = nil
local MAX_NUMBERS = 40

local function v3(t: any): Vector3
	if typeof(t) == "Vector3" then
		return t
	end
	if type(t) == "table" then
		return Vector3.new(tonumber(t[1]) or 0, tonumber(t[2]) or 0, tonumber(t[3]) or 0)
	end
	return Vector3.zero
end

local function part(props: any, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Neon
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

function CombatWorld.init(opts: any)
	root = opts and opts.root
end

local function folder(name: string): Instance
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = root
	return f
end

-- a flat direction, and a frame at a point that faces along one (its -Z is the direction)
local function flat(dir: Vector3): Vector3
	local d = Vector3.new(dir.X, 0, dir.Z)
	if d.Magnitude < 0.001 then
		return Vector3.new(0, 0, -1)
	end
	return d.Unit
end
local function facing(at: Vector3, dir: Vector3): CFrame
	return CFrame.new(at) * CFrame.Angles(0, math.atan2(-dir.X, -dir.Z), 0)
end
-- a camera's frame: at `from`, looking at `to` (built from its axes)
local function lookFrom(from: Vector3, to: Vector3): CFrame
	local look = (to - from).Unit
	local right = look:Cross(Vector3.new(0, 1, 0)).Unit
	local up = right:Cross(look)
	return CFrame.new(from.X, from.Y, from.Z, right.X, up.X, -look.X, right.Y, up.Y, -look.Y, right.Z, up.Z, -look.Z)
end

-- ── telegraphs ──────────────────────────────────────────────────────────────
-- Each shape is an outline (drawn once, faint) and a fill (redrawn as it grows). `grow(p)`
-- sets the fill for progress p in 0..1.
local LIFT = 0.14 -- (just above the floor, never under it)
local THICK = 0.12

local SHAPES: { [string]: (any, Instance, Color3, boolean) -> (number) -> () } = {}

function SHAPES.circle(d: any, f: Instance, color: Color3, heavy: boolean)
	local at = v3(d.at) + Vector3.new(0, LIFT, 0)
	local r = math.max(1, tonumber(d.radius) or 6)
	local lay = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)) -- (a cylinder lies along its X)
	part({ Name = "Outline", Shape = Enum.PartType.Cylinder, Size = Vector3.new(THICK, r * 2, r * 2), CFrame = lay, Color = color, Transparency = if heavy then 0.62 else 0.74 }, f)
	-- the rim: blocks round the edge, so where it ends is a line, not a guess
	local n = if heavy then 28 else 16
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		part({ Name = "Rim", Size = Vector3.new(r * 2 * math.pi / n * (if heavy then 0.98 else 0.6), THICK * 1.4, if heavy then 0.5 else 0.3), CFrame = CFrame.new(at + Vector3.new(math.cos(a) * r, 0.02, math.sin(a) * r)) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = color:Lerp(WHITE, 0.25), Transparency = 0.1 }, f)
	end
	local fill = part({ Name = "Fill", Shape = Enum.PartType.Cylinder, Size = Vector3.new(THICK, 0.2, 0.2), CFrame = lay * CFrame.new(THICK, 0, 0), Color = color, Transparency = 0.42 }, f)
	return function(p: number)
		local s = math.max(0.2, r * 2 * p)
		fill.Size = Vector3.new(THICK, s, s)
	end
end

function SHAPES.line(d: any, f: Instance, color: Color3, heavy: boolean)
	local at = v3(d.at) + Vector3.new(0, LIFT, 0)
	local dir = flat(v3(d.dir))
	local len = math.max(1, tonumber(d.length) or 20)
	local w = math.max(0.5, tonumber(d.width) or 4)
	local look = facing(at, dir)
	part({ Name = "Outline", Size = Vector3.new(w, THICK, len), CFrame = look * CFrame.new(0, 0, -len / 2), Color = color, Transparency = if heavy then 0.62 else 0.74 }, f)
	for _, side in { -1, 1 } do
		part({ Name = "Rim", Size = Vector3.new(if heavy then 0.5 else 0.3, THICK * 1.4, len), CFrame = look * CFrame.new(side * w / 2, 0.02, -len / 2), Color = color:Lerp(WHITE, 0.25), Transparency = 0.1 }, f)
	end
	part({ Name = "Rim", Size = Vector3.new(w, THICK * 1.4, if heavy then 0.5 else 0.3), CFrame = look * CFrame.new(0, 0.02, -len), Color = color:Lerp(WHITE, 0.25), Transparency = 0.1 }, f)
	local fill = part({ Name = "Fill", Size = Vector3.new(w, THICK, 0.1), CFrame = look, Color = color, Transparency = 0.42 }, f)
	return function(p: number)
		local l = math.max(0.1, len * p)
		fill.Size = Vector3.new(w, THICK, l)
		fill.CFrame = look * CFrame.new(0, THICK, -l / 2)
	end
end

function SHAPES.cone(d: any, f: Instance, color: Color3, heavy: boolean)
	local at = v3(d.at) + Vector3.new(0, LIFT, 0)
	local dir = flat(v3(d.dir))
	local len = math.max(1, tonumber(d.length) or tonumber(d.radius) or 12)
	local angle = math.rad(math.clamp(tonumber(d.angle) or 60, 10, 340))
	local yaw = math.atan2(-dir.X, -dir.Z)
	-- a fan of slices from the point: each as wide at its far end as its share of the arc
	local n = math.max(3, math.ceil(math.deg(angle) / 12))
	local step = angle / n
	local slices = {}
	for i = 0, n - 1 do
		local a = yaw - angle / 2 + step * (i + 0.5)
		local turn = CFrame.new(at) * CFrame.Angles(0, a, 0)
		local wide = 2 * len * math.tan(step / 2) * 1.04
		part({ Name = "Outline", Size = Vector3.new(wide, THICK, len), CFrame = turn * CFrame.new(0, 0, -len / 2), Color = color, Transparency = if heavy then 0.72 else 0.82 }, f)
		-- the far edge
		part({ Name = "Rim", Size = Vector3.new(wide, THICK * 1.4, if heavy then 0.5 else 0.3), CFrame = turn * CFrame.new(0, 0.02, -len), Color = color:Lerp(WHITE, 0.25), Transparency = 0.1 }, f)
		table.insert(slices, { turn = turn, fill = part({ Name = "Fill", Size = Vector3.new(0.1, THICK, 0.1), CFrame = turn, Color = color, Transparency = 0.55 }, f) })
	end
	-- its two sides
	for _, side in { -1, 1 } do
		local turn = CFrame.new(at) * CFrame.Angles(0, yaw + side * angle / 2, 0)
		part({ Name = "Rim", Size = Vector3.new(if heavy then 0.5 else 0.3, THICK * 1.4, len), CFrame = turn * CFrame.new(0, 0.02, -len / 2), Color = color:Lerp(WHITE, 0.25), Transparency = 0.1 }, f)
	end
	return function(p: number)
		local l = math.max(0.1, len * p)
		local wide = 2 * l * math.tan(step / 2) * 1.04
		for _, s in slices do
			s.fill.Size = Vector3.new(wide, THICK, l)
			s.fill.CFrame = s.turn * CFrame.new(0, THICK, -l / 2)
		end
	end
end

function SHAPES.ring(d: any, f: Instance, color: Color3, heavy: boolean)
	local at = v3(d.at) + Vector3.new(0, LIFT, 0)
	local outer = math.max(2, tonumber(d.radius) or 14)
	-- (the server gives the hole in the middle; an older feed gave the band's width)
	local hole = tonumber(d.inner)
	local band = math.clamp(if hole then outer - hole else tonumber(d.width) or outer * 0.4, 0.5, outer)
	local inner = outer - band
	local n = math.clamp(math.ceil(outer * 1.4), 14, 30)
	local pieces = {}
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		local turn = CFrame.new(at) * CFrame.Angles(0, a, 0)
		local midR = inner + band / 2
		part({ Name = "Outline", Size = Vector3.new(midR * 2 * math.pi / n * 1.12, THICK, band), CFrame = turn * CFrame.new(0, 0, -midR), Color = color, Transparency = if heavy then 0.66 else 0.78 }, f)
		part({ Name = "Rim", Size = Vector3.new(outer * 2 * math.pi / n * 1.02, THICK * 1.4, if heavy then 0.5 else 0.3), CFrame = turn * CFrame.new(0, 0.02, -outer), Color = color:Lerp(WHITE, 0.25), Transparency = 0.1 }, f)
		part({ Name = "Rim", Size = Vector3.new(inner * 2 * math.pi / n * 1.02, THICK * 1.4, 0.3), CFrame = turn * CFrame.new(0, 0.02, -inner), Color = color:Lerp(WHITE, 0.25), Transparency = 0.3 }, f)
		table.insert(pieces, { turn = turn, fill = part({ Name = "Fill", Size = Vector3.new(0.1, THICK, 0.1), CFrame = turn, Color = color, Transparency = 0.45 }, f) })
	end
	return function(p: number)
		-- the band fills from its inner edge outward
		local w = math.max(0.1, band * p)
		local r = inner + w / 2
		for _, s in pieces do
			s.fill.Size = Vector3.new(r * 2 * math.pi / n * 1.12, THICK, w)
			s.fill.CFrame = s.turn * CFrame.new(0, THICK, -r)
		end
	end
end

function CombatWorld.telegraph(d: any): any
	if not root or type(d) ~= "table" then
		return nil
	end
	local build = SHAPES[d.shape or "circle"] or SHAPES.circle
	local heavy = d.source == "boss"
	local color = if heavy or d.unblockable then DANGER else WARN
	local id = d.id or (#numbers + 1) * 1000 + math.random(1, 999)
	if telegraphs[id] then
		telegraphs[id].folder:Destroy()
	end
	local f = folder("Telegraph")
	local ok, grow = pcall(build, d, f, color, heavy)
	if not ok then
		f:Destroy()
		return nil
	end
	local t = { id = id, folder = f, grow = grow, age = 0, time = math.max(0.05, tonumber(d.time) or 1), done = nil, color = color }
	telegraphs[id] = t
	grow(0)
	return t
end

-- the blow landed (or the telegraph was called off): it flashes and goes
function CombatWorld.telegraphEnd(d: any)
	local t = type(d) == "table" and telegraphs[d.id]
	if not t then
		return
	end
	t.grow(1)
	t.done = 0
	for _, p in t.folder:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Fill" then
			p.Color = if d.hit then WHITE else t.color:Lerp(WHITE, 0.5)
			p.Transparency = 0.15
		end
	end
end

-- ── numbers and words ──────────────────────────────────────────────────────────
local function floater(at: Vector3, text: string, color: Color3, size: number, life: number, drift: number)
	if not root then
		return
	end
	if #numbers >= MAX_NUMBERS then
		local old = table.remove(numbers, 1)
		old.anchor:Destroy()
	end
	local anchor = part({ Name = "Number", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(at) }, root :: Instance)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Float"
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Size = UDim2.fromOffset(160, 44)
	gui.StudsOffset = Vector3.new(drift, 0, 0)
	gui.MaxDistance = 220
	gui.Adornee = anchor
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = text
	label.Font = Enum.Font.GothamBlack
	label.TextSize = size
	label.TextColor3 = color
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0.25
	label.Parent = gui
	table.insert(numbers, { anchor = anchor, gui = gui, label = label, age = 0, life = life, drift = drift })
end

function CombatWorld.damage(d: any)
	if type(d) ~= "table" then
		return
	end
	local amount = math.floor(math.abs(tonumber(d.amount) or 0) + 0.5)
	local at = v3(d.at)
	-- (never two exactly on each other)
	local drift = (math.random() - 0.5) * 2.4
	if d.kind == "heal" then
		floater(at, "+" .. amount, HEAL, 22, 0.9, drift)
	elseif d.kind == "player" then
		floater(at, "-" .. amount, DANGER, 26, 0.9, drift)
	else
		local color = if d.crit then GOLD elseif typeof(d.color) == "Color3" then (d.color :: Color3):Lerp(WHITE, 0.45) else WHITE
		floater(at, if d.crit then amount .. "!" else tostring(amount), color, if d.crit then 30 else 20, if d.crit then 1 else 0.75, drift)
	end
end

function CombatWorld.word(at: any, text: string, color: Color3?)
	floater(v3(at) + Vector3.new(0, 1.5, 0), text, color or WHITE, 22, 0.9, 0)
end

-- ── the target's marker ──────────────────────────────────────────────────────
local function rootOf(model: any): BasePart?
	if not model then
		return nil
	end
	local ok, p = pcall(function()
		return model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	end)
	return if ok and p then p else nil
end

function CombatWorld.mark(model: any, locked: boolean?)
	if marker and (marker.model ~= model or marker.locked ~= (locked == true)) then
		marker.folder:Destroy()
		marker = nil
	end
	if not model or not root or marker then
		return
	end
	local hrp = rootOf(model)
	if not hrp then
		return
	end
	local size = tonumber(model:GetAttribute("Size")) or 1
	local r = 2.2 + size * 1.6
	local f = folder("TargetMark")
	local color = if locked then WARN else Color3.fromRGB(160, 200, 255)
	local pieces = {}
	-- a ring of blocks on the floor under it: broken when it is only where your next blow
	-- goes, closed when you are locked on
	local n = 12
	for i = 0, n - 1 do
		if locked or i % 2 == 0 then
			table.insert(pieces, { a = i / n * math.pi * 2, p = part({ Name = "Mark", Size = Vector3.new(r * 2 * math.pi / n * (if locked then 0.9 else 0.5), 0.14, if locked then 0.45 else 0.3), Color = color, Transparency = if locked then 0.05 else 0.45 }, f) })
		end
	end
	local over = nil
	if locked then
		-- and a mark over its head
		over = part({ Name = "Over", Size = Vector3.new(0.9, 0.9, 0.9), Color = color, Transparency = 0.1 }, f)
	end
	marker = { model = model, locked = locked == true, folder = f, pieces = pieces, over = over, r = r, turn = 0, height = (tonumber(model:GetAttribute("Size")) or 1) * 5 + 3 }
end

-- ── every frame ───────────────────────────────────────────────────────────────
function CombatWorld.step(dt: number)
	for id, t in telegraphs do
		if t.done then
			t.done += dt
			for _, p in t.folder:GetChildren() do
				if p:IsA("BasePart") then
					p.Transparency = math.min(1, p.Transparency + dt * 5)
				end
			end
			if t.done > 0.25 then
				t.folder:Destroy()
				telegraphs[id] = nil
			end
		else
			t.age += dt
			t.grow(math.clamp(t.age / t.time, 0, 1))
			-- (a blow nobody called off still ends)
			if t.age > t.time + 0.6 then
				CombatWorld.telegraphEnd({ id = id, hit = false })
			end
		end
	end
	for i = #numbers, 1, -1 do
		local n = numbers[i]
		n.age += dt
		local u = n.age / n.life
		if u >= 1 then
			n.anchor:Destroy()
			table.remove(numbers, i)
		else
			-- up fast, then slower; gone at the end
			n.gui.StudsOffset = Vector3.new(n.drift, 3.2 * (1 - (1 - u) * (1 - u)), 0)
			local fade = math.clamp((u - 0.6) / 0.4, 0, 1)
			n.label.TextTransparency = fade
			n.label.TextStrokeTransparency = 0.25 + 0.75 * fade
		end
	end
	local m = marker
	if m then
		local hrp = rootOf(m.model)
		if not hrp or not m.model.Parent then
			m.folder:Destroy()
			marker = nil
		else
			m.turn += dt * (if m.locked then 1.4 else 0.5)
			local base = Vector3.new(hrp.Position.X, hrp.Position.Y - hrp.Size.Y / 2 - (tonumber(m.model:GetAttribute("Hip")) or 0), hrp.Position.Z)
			-- (the floor under it: its feet, as near as the root says)
			local hum = m.model:FindFirstChildOfClass("Humanoid")
			local feet = if hum then hrp.Position.Y - hrp.Size.Y / 2 - hum.HipHeight else base.Y
			for _, piece in m.pieces do
				local a = piece.a + m.turn
				piece.p.CFrame = CFrame.new(hrp.Position.X + math.cos(a) * m.r, feet + 0.16, hrp.Position.Z + math.sin(a) * m.r) * CFrame.Angles(0, -a + math.pi / 2, 0)
			end
			if m.over then
				m.over.CFrame = CFrame.new(hrp.Position.X, feet + m.height + math.sin(m.turn * 2) * 0.25, hrp.Position.Z) * CFrame.Angles(math.rad(45), m.turn, math.rad(45))
			end
		end
	end
end

function CombatWorld.clear()
	for id, t in telegraphs do
		t.folder:Destroy()
		telegraphs[id] = nil
	end
	for _, n in numbers do
		n.anchor:Destroy()
	end
	table.clear(numbers)
	if marker then
		marker.folder:Destroy()
		marker = nil
	end
end

-- how many of each it is showing (tests)
function CombatWorld.count(): (number, number, boolean)
	local t = 0
	for _ in telegraphs do
		t += 1
	end
	return t, #numbers, marker ~= nil
end

-- ── a small room to show it in (the screen rig's pictures: tools/ui) ────────────
-- Builds a dungeon hall of parts with a few monsters standing in it, the telegraphs a scene
-- would have part-way through, and where the camera stands. `make` is Instance (the rig hands
-- its own), `scene` one of client/CombatDemo's.
function CombatWorld.demoRoom(make: any, unwrap: any, scene: string, dev: any): any
	local world = make.new("Folder")
	world.Name = "DemoRoom"
	local real = unwrap(world)
	local function block(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?, alpha: number?)
		local p = make.new("Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or Enum.Material.Slate
		if shape then
			p.Shape = shape
		end
		p.Transparency = alpha or 0
		p.Parent = world
		return p
	end
	local city = scene == "city" or scene == "civilian" or scene == "duel"
	local stone = if city then Color3.fromRGB(52, 56, 70) else Color3.fromRGB(38, 40, 58)
	-- the floor, its flagstones, the far wall, pillars with crystals in them
	block(Vector3.new(160, 1, 120), CFrame.new(0, -0.5, -20), stone)
	for i = -5, 5 do
		block(Vector3.new(0.3, 0.06, 120), CFrame.new(i * 12, 0.02, -20), stone:Lerp(Color3.new(0, 0, 0), 0.35))
		block(Vector3.new(160, 0.06, 0.3), CFrame.new(0, 0.02, -20 + i * 10), stone:Lerp(Color3.new(0, 0, 0), 0.35))
	end
	if city then
		for i = -3, 3 do
			local h = 30 + ((i * 37) % 5) * 9
			block(Vector3.new(20, h, 16), CFrame.new(i * 24, h / 2, -78), Color3.fromRGB(26, 30, 48), Enum.Material.Concrete)
			block(Vector3.new(14, 1.2, 0.3), CFrame.new(i * 24, h * 0.6, -69.8), Color3.fromRGB(255, 214, 150), Enum.Material.Neon)
		end
	else
		block(Vector3.new(160, 46, 4), CFrame.new(0, 23, -80), Color3.fromRGB(24, 26, 40))
		for i = -3, 3 do
			if i ~= 0 then
				block(Vector3.new(5, 40, 5), CFrame.new(i * 20, 20, -62), Color3.fromRGB(46, 48, 68))
				block(Vector3.new(2.4, 5, 2.4), CFrame.new(i * 20, 9, -59), Color3.fromRGB(90, 190, 255), Enum.Material.Neon)
			end
		end
		-- the boss room's doors
		block(Vector3.new(22, 30, 2), CFrame.new(0, 15, -77), Color3.fromRGB(58, 44, 66))
		block(Vector3.new(0.6, 30, 2.2), CFrame.new(0, 15, -76.8), Color3.fromRGB(255, 96, 110), Enum.Material.Neon)
	end
	-- a stand-in figure: a body, a head, lit eyes (the game's own monsters are built by Hunter/Monsters)
	local function figure(at: Vector3, s: number, color: Color3, eyes: Color3?)
		block(Vector3.new(2.2 * s, 2.6 * s, 1.3 * s), CFrame.new(at + Vector3.new(0, 3.3 * s, 0)), color, Enum.Material.SmoothPlastic)
		block(Vector3.new(1.4 * s, 1.4 * s, 1.4 * s), CFrame.new(at + Vector3.new(0, 5.4 * s, 0)), color:Lerp(Color3.new(1, 1, 1), 0.08), Enum.Material.SmoothPlastic)
		for _, side in { -1, 1 } do
			block(Vector3.new(0.9 * s, 2 * s, 0.9 * s), CFrame.new(at + Vector3.new(side * 0.6 * s, 1 * s, 0)), color:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.SmoothPlastic)
			block(Vector3.new(0.8 * s, 2.4 * s, 0.8 * s), CFrame.new(at + Vector3.new(side * 1.55 * s, 3.3 * s, 0)), color:Lerp(Color3.new(0, 0, 0), 0.1), Enum.Material.SmoothPlastic)
			if eyes then
				block(Vector3.new(0.3 * s, 0.22 * s, 0.1), CFrame.new(at + Vector3.new(side * 0.34 * s, 5.5 * s, 0.72 * s)), eyes, Enum.Material.Neon)
			end
		end
	end
	local saved = root
	root = real
	local boss = scene == "boss" or scene == "red"
	-- you, with your back to us
	figure(Vector3.new(0, 0, 8), 1, Color3.fromRGB(70, 96, 150), nil)
	block(Vector3.new(0.3, 4.4, 0.5), CFrame.new(1.9, 3.6, 7) * CFrame.Angles(math.rad(-50), 0, 0), Color3.fromRGB(170, 220, 255), Enum.Material.Neon)
	if scene == "city" or scene == "civilian" then
		-- a Gate down the street: a ring of light on its edge
		for i = 0, 23 do
			local a = i / 24 * math.pi * 2
			block(Vector3.new(3.4, 1.2, 1), CFrame.new(math.cos(a) * 11, 14 + math.sin(a) * 12, -46) * CFrame.Angles(0, 0, a + math.pi / 2), Color3.fromRGB(120, 190, 255), Enum.Material.Neon)
		end
		block(Vector3.new(0.6, 20, 20), CFrame.new(0, 14, -46.5) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(10, 20, 60), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		figure(Vector3.new(-9, 0, -30), 1.6, Color3.fromRGB(58, 40, 44), Color3.fromRGB(255, 120, 60))
		figure(Vector3.new(12, 0, -22), 1.1, Color3.fromRGB(52, 60, 44), Color3.fromRGB(255, 120, 60))
	elseif scene == "duel" then
		figure(Vector3.new(0, 0, -12), 1, Color3.fromRGB(120, 60, 150), nil)
	elseif boss then
		figure(Vector3.new(0, 0, -22), 2.8, if scene == "red" then Color3.fromRGB(64, 70, 96) else Color3.fromRGB(66, 84, 52), Color3.fromRGB(255, 80, 60))
		-- (a boss's heavy blows, as the server marks them: a cone in front of it, a circle where
		-- someone stood, a ring further out)
		CombatWorld.telegraph({ id = "demo1", shape = "cone", at = { 0, 0, -18 }, dir = { 0.2, 0, 1 }, radius = 30, angle = 66, time = 1, source = "boss" }).grow(0.6)
		CombatWorld.telegraph({ id = "demo2", shape = "circle", at = { -24, 0, 0 }, radius = 8, time = 1, source = "boss" }).grow(0.3)
		if scene == "red" then
			CombatWorld.telegraph({ id = "demo3", shape = "ring", at = { 0, 0, -18 }, radius = 44, inner = 34, time = 1, source = "boss" }).grow(0.2)
		end
	else
		figure(Vector3.new(-4, 0, -12), 1.5, Color3.fromRGB(66, 84, 52), Color3.fromRGB(255, 150, 60))
		figure(Vector3.new(16, 0, -20), 1.3, Color3.fromRGB(70, 80, 50), Color3.fromRGB(255, 150, 60))
		figure(Vector3.new(-22, 0, -26), 1.3, Color3.fromRGB(60, 78, 56), Color3.fromRGB(255, 150, 60))
		-- the locked target's marker (the halls' monsters don't mark the floor: only a boss does)
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			block(Vector3.new(2.1, 0.14, 0.45), CFrame.new(-4 + math.cos(a) * 4.6, 0.16, -12 + math.sin(a) * 4.6) * CFrame.Angles(0, -a + math.pi / 2, 0), WARN, Enum.Material.Neon)
		end
		block(Vector3.new(0.9, 0.9, 0.9), CFrame.new(-4, 11.5, -12) * CFrame.Angles(math.rad(45), 0.6, math.rad(45)), WARN, Enum.Material.Neon)
	end
	telegraphs = {}
	root = saved
	local portrait = dev.height > dev.width
	return {
		root = real,
		camera = if portrait then lookFrom(Vector3.new(0, 19, 34), Vector3.new(0, 4, -12)) else lookFrom(Vector3.new(0, 15, 30), Vector3.new(0, 4, -14)),
		fov = if portrait then 86 else 62,
		clock = if city then 18 else 23,
	}
end

return CombatWorld
