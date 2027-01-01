--[[
	THE FIGHT, DRAWN IN THE WORLD (BitLeveling): what is about a place is shown at that place,
	in light and see-through ground, never blocks (docs/GUI_RESEARCH.md, decisions 13 to 16).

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
		CombatWorld.damage(d)         { at, amount, crit?, kind = "monster" | "player" | "heal", color?,
		                                element?, mine? (false: another Hunter's: small, pale) }
		CombatWorld.word(at, text, color)
		CombatWorld.mine(at, text, color)              what your own Hunter did: small, at their shoulder
		CombatWorld.mark(model | nil, locked)             the target (a Model with a root part)
		CombatWorld.step(dt)                              every frame
		CombatWorld.clear()

	Positions are { x, y, z } tables as the server sends them, or Vector3s. Nothing here collides,
	casts a shadow or can be touched.
]]

local CombatWorld = {}
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any

-- (v-fx) the layers where a marked blow lands, and the pooled light under a boss's mark
local CombatFx: any = nil
local function fx(): any
	if CombatFx == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("CombatFx") :: any)
		end)
		CombatFx = if ok and m then m else false
	end
	return CombatFx or nil
end

-- (a film has the camera: "8!" hung beside the boss's face while it turned into what it is)
local Cin: any = nil
local function filming(): boolean
	if Cin == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("Cinematics") :: any)
		end)
		Cin = if ok and m then m else false
	end
	return Cin and Cin.active() == true
end

local FloorMarks = require(script.Parent:WaitForChild("FloorMarks")) :: any
local WARN = Color3.fromRGB(255, 160, 60)
local DANGER = Color3.fromRGB(255, 64, 76)
local GOLD = Color3.fromRGB(255, 206, 110)
local HEAL = Color3.fromRGB(104, 222, 150)
local WHITE = Color3.new(1, 1, 1)
local TRAP = Color3.fromRGB(255, 186, 90)
local ELITE = Color3.fromRGB(255, 130, 40)
local STATUS_DMG = {
	burn = Color3.fromRGB(255, 140, 50), poison = Color3.fromRGB(150, 235, 80), bleed = Color3.fromRGB(220, 50, 70),
	chill = Color3.fromRGB(160, 215, 255), weaken = Color3.fromRGB(180, 120, 240),
}

local root: Instance? = nil
local telegraphs: { [any]: any } = {}
local numbers: { any } = {}
local marker: any = nil
local MAX_NUMBERS = 26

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

-- a flat direction
local function flat(dir: Vector3): Vector3
	local d = Vector3.new(dir.X, 0, dir.Z)
	if d.Magnitude < 0.001 then
		return Vector3.new(0, 0, -1)
	end
	return d.Unit
end
-- a camera's frame: at `from`, looking at `to` (built from its axes)
local function lookFrom(from: Vector3, to: Vector3): CFrame
	local look = (to - from).Unit
	local right = look:Cross(Vector3.new(0, 1, 0)).Unit
	local up = right:Cross(look)
	return CFrame.new(from.X, from.Y, from.Z, right.X, up.X, -look.X, right.Y, up.Y, -look.Y, right.Z, up.Z, -look.Z)
end

-- ── telegraphs ──────────────────────────────────────────────────────────────
-- (drawn by client/FloorMarks: an edge of light exactly where it lands, and strokes on the ground
-- inside that light up as the blow comes)
local LIFT = 0.14 -- (just above the floor, never under it)
local function spec(d: any): (string, any)
	local at, dir = v3(d.at) + Vector3.new(0, LIFT, 0), flat(v3(d.dir))
	local shape = d.shape or "circle"
	if shape == "line" then
		return "lane", { at = at, dir = dir, length = math.max(1, tonumber(d.length) or 20), width = math.max(0.5, tonumber(d.width) or 4) }
	elseif shape == "cone" then
		return "cone", { at = at, dir = dir, length = math.max(1, tonumber(d.length) or tonumber(d.radius) or 12), angle = tonumber(d.angle) or 60 }
	elseif shape == "ring" then
		-- (the server gives the hole in the middle; an older feed gave the band's width)
		local outer = math.max(2, tonumber(d.radius) or 14)
		local hole = tonumber(d.inner)
		local band = math.clamp(if hole then outer - hole else tonumber(d.width) or outer * 0.4, 0.5, outer)
		return "ring", { at = at, radius = outer, inner = outer - band }
	end
	return "circle", { at = at, radius = math.max(1, tonumber(d.radius) or 6) }
end

-- the middle of a mark and how far it reaches (where it lands, and how big)
local function extent(d: any): (Vector3, number)
	local at = v3(d.at)
	local shape = d.shape or "circle"
	if shape == "line" then
		local len = math.max(1, tonumber(d.length) or 20)
		return at + flat(v3(d.dir)) * len / 2, math.max(len / 2, (tonumber(d.width) or 4) / 2)
	elseif shape == "cone" then
		local len = math.max(1, tonumber(d.length) or tonumber(d.radius) or 12)
		return at + flat(v3(d.dir)) * len * 0.45, len * 0.55
	end
	return at, math.max(1, tonumber(d.radius) or 6)
end
function CombatWorld.telegraph(d: any): any
	if not root or type(d) ~= "table" then
		return nil
	end
	-- (up on a ledge, the floor's marks were hidden under your own feet: they're drawn at the height you
	-- stand at, on your screen only)
	pcall(function()
		local ch = game:GetService("Players").LocalPlayer.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		local y = r and r.Position.Y - 3
		local at = v3(d.at)
		if y and y - at.Y > 3 and y - at.Y < 13 and (r.Position - at).Magnitude < 160 then
			local rp = RaycastParams.new()
			rp.FilterDescendantsInstances = { ch }
			local hit = workspace:Raycast(r.Position, Vector3.new(0, -5, 0), rp)
			if hit and hit.Instance.Name == "Ledge" then
				d = table.clone(d)
				d.at = { at.X, hit.Position.Y, at.Z }
			end
		end
	end)
	local source = d.source or "monster"
	local heavy = source == "boss" or source == "elite"
	local color = if source == "trap" then TRAP elseif source == "elite" then ELITE elseif heavy or d.unblockable then DANGER else WARN
	local id = d.id or (#numbers + 1) * 1000 + math.random(1, 999)
	if telegraphs[id] then
		telegraphs[id].folder:Destroy()
	end
	local ok, mark = pcall(function()
		local kind, how = spec(d)
		return FloorMarks.new(kind, how, root, { color = color, heavy = heavy })
	end)
	if not ok then
		warn("[CombatWorld] a floor mark: " .. tostring(mark))
		return nil
	end
	local f, grow = mark.folder, mark.grow
	local center, reach = extent(d)
	local t = { id = id, folder = f, grow = grow, age = 0, time = math.max(0.05, tonumber(d.time) or 1), done = nil, color = color, mark = mark, source = source, center = center, reach = reach, heavy = heavy, hole = if d.shape == "ring" then mark.hole else nil }
	-- embers rising off a heavy mark, and a light swelling under it
	if (heavy or source == "trap") and not d.calm then -- (calm: there can be nine at once)
		pcall(function()
			local holder = part({ Name = "Embers", Size = Vector3.new(reach * 1.6, 0.2, reach * 1.6), CFrame = CFrame.new(center + Vector3.new(0, 0.3, 0)), Transparency = 1 }, f)
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/fire_sparks_main.dds"
			pe.Color = ColorSequence.new(color:Lerp(WHITE, 0.4), color)
			pe.LightEmission = 1
			pe.Brightness = 3
			pe.Size = NumberSequence.new(0.3, 0)
			pe.Lifetime = NumberRange.new(0.6, 1.1)
			pe.Speed = NumberRange.new(2, 5)
			pe.SpreadAngle = Vector2.new(15, 15)
			pe.Acceleration = Vector3.new(0, 3, 0)
			pe.Rate = math.clamp(reach * reach * 0.12, 6, if heavy then 40 else 14)
			pe.Parent = holder
			t.embers = pe
			if heavy then
				local light = Instance.new("PointLight")
				light.Color = color
				light.Brightness = 0
				light.Range = reach * 1.4 + 6
				light.Shadows = false
				light.Parent = holder
				t.light = light
			end
		end)
	end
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
	t.mark.land(d.hit)
	t.done = 0
	if t.embers then
		t.embers.Enabled = false
	end
	-- (v-fx) it lands as what it was
	local F = fx()
	if F then
		local ground = t.center + Vector3.new(0, 0.1, 0)
		if t.source == "trap" then
			Watch.try("CombatWorld: trapSpikes", F.trapSpikes, ground, t.reach, d.hit)
		elseif d.beat or d.own then
            -- The directed impact already follows the damaging shape.
            return
        elseif t.source == "elite" then
			Watch.try("CombatWorld: volatileBurst", F.volatileBurst, ground, t.reach)
		else
			Watch.try("CombatWorld: slam", F.slam, ground, t.reach, t.color, d.hit, t.hole)
		end
	end
end

-- ── numbers and words ──────────────────────────────────────────────────────────
local spare: { any } = {}
-- NO NUMBER LIES ON ANOTHER: each one looks at where those still up stand on the screen, and at how wide it is
-- itself, and takes the first free place: beside the blow on one side, on the other, a row higher.
-- (what a point is on the screen, in pixels from its middle, and how many pixels a stud is there)
local function onScreen(at: Vector3): (number, number, number)
	local cam = game:GetService("Workspace").CurrentCamera
	local tall, fov = 720, 70
	pcall(function()
		tall, fov = math.max(200, cam.ViewportSize.Y), cam.FieldOfView
	end)
	local p = if cam then cam.CFrame:PointToObjectSpace(at) else Vector3.new(0, 0, -18)
	local k = tall / 2 / math.tan(math.rad(fov) / 2) / math.max(2, -p.Z)
	return p.X * k, p.Y * k, k
end
-- (where a number is, `age` seconds old, from its place: studs across and up)
local function way(n: any, age: number): (number, number)
	local u = math.clamp(age / n.life, 0, 1)
	if n.arc then
		return n.drift + n.vx * u * 1.6, n.lift + n.vy * u - n.g * u * u
	end
	local rise = 1 - (1 - u) * (1 - u)
	return n.drift + n.swing * rise, n.lift + n.climb * rise
end
local lastSide = 1
-- (what is written across the screen just now: { x, y, w, h } from the middle of the picture, y up. A number
-- finds its place beside it. client/UI/CombatHud titles)
CombatWorld.titles = nil :: (() -> { any })?
-- (the rows a number tries, in its own heights: over the blow first, then under it)
local ROWS = { 0, 1, 2, 3, -1, -2, -3, 4, -4, 5, -5, -6 }
-- YOU FIGHT AT ITS FEET, and what towers over you is struck where the picture no longer goes: its numbers hung half
-- over the top edge, or on its own bar. They come down its body to just under what is written up there.
local function lower(at: Vector3, w: number, h: number): Vector3
	local cam = game:GetService("Workspace").CurrentCamera
	if not cam or cam.CFrame:PointToObjectSpace(at).Z > -2 then
		return at
	end
	local x, y, k = onScreen(at)
	local top = 360
	pcall(function()
		top = math.max(100, cam.ViewportSize.Y / 2)
	end)
	local free = top - 6
	local ok, titles = pcall(CombatWorld.titles or function()
		return nil
	end)
	for _, t in if ok and type(titles) == "table" then titles else {} do
		if t.y > top * 0.3 and math.abs(x - t.x) < (w + t.w) / 2 then
			free = math.min(free, t.y - t.h / 2)
		end
	end
	-- (and it rises by about its own height)
	local down = y - (free - h * 1.6)
	return if down > 0 then at - cam.CFrame.UpVector * (down / k) else at
end
-- `middle`: words, which stand over the blow and only climb
local function place(n: any, at: Vector3, middle: boolean?)
	local x, y, k = onScreen(at)
	local others = {}
	for _, o in numbers do
		local ox, oy, ok = onScreen(o.at)
		table.insert(others, { n = o, x = ox, y = oy, k = ok })
	end
	local okT, titles = pcall(CombatWorld.titles or function()
		return nil
	end)
	-- (the top of the picture: a big boss is struck high up, and its numbers went over the edge)
	local edge = 360
	pcall(function()
		edge = math.max(100, game:GetService("Workspace").CurrentCamera.ViewportSize.Y / 2) - 6
	end)
	local best, least = nil, math.huge
	for i = 0, #ROWS * (if middle then 1 else 2) - 1 do
		local row = ROWS[(if middle then i else i // 2) + 1]
		local side = if middle then 0 else (if i % 2 == 0 then -lastSide else lastSide)
		n.drift, n.lift = side * (n.w / 2 + 12) / k, row * n.h * 0.9 / k + (if middle then 0 else -0.6)
		n.vx = (if side == 0 then 0 else side) * math.abs(n.vx)
		local over = math.abs(row) * 0.01 -- (as near the blow as there's room)
		local _, high = way(n, 0.35)
		over += math.max(0, y + high * k + n.h / 2 - edge) * n.w
		for _, o in others do
			for _, t in { 0.05, 0.25, 0.5 } do
				if o.n.age + t < o.n.life then
					local ax, ay = way(n, t)
					local bx, by = way(o.n, o.n.age + t)
					local w = (n.w + o.n.w) / 2 - math.abs(x + ax * k - o.x - bx * o.k)
					local h = (n.h + o.n.h) / 2 * 0.86 - math.abs(y + ay * k - o.y - by * o.k)
					if w > 0 and h > 0 then
						over += w * h
					end
				end
			end
		end
		for _, t in (if okT and type(titles) == "table" then titles else {}) do
			for _, after in { 0.1, 0.35, 0.6 } do -- (and it rises: not into them either)
				local ax, ay = way(n, after)
				local w = (n.w + t.w) / 2 - math.abs(x + ax * k - t.x)
				local h = (n.h + t.h) / 2 - math.abs(y + ay * k - t.y)
				if w > 0 and h > 0 then
					over += w * h
				end
			end
		end
		if over < least then
			best, least = { n.drift, n.lift, n.vx, side }, over
		end
		if over < 1 then
			break
		end
	end
	n.drift, n.lift, n.vx = best[1], best[2], best[3]
	if best[4] ~= 0 then
		lastSide = best[4]
	end
	n.tilt = -best[4] * math.abs(n.tilt)
end
local function floater(at: Vector3, text: string, color: Color3, size: number, life: number, pop: number?, o: any?)
	if not root then
		return
	end
	if #numbers >= MAX_NUMBERS then
		local old = table.remove(numbers, 1)
		old.gui.Enabled = false
		table.insert(spare, old)
	end
	-- (a billboard from the pool, or a new one)
	local n = table.remove(spare)
	if not n or not n.anchor.Parent then
		local anchor = part({ Name = "Number", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(at) }, root :: Instance)
		local gui = Instance.new("BillboardGui")
		gui.Name = "Float"
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.Size = UDim2.fromOffset(180, 50)
		gui.MaxDistance = 220
		gui.Adornee = anchor
		gui.Parent = anchor
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBlack
		label.TextStrokeColor3 = Color3.new(0, 0, 0)
		label.Parent = gui
		local scale = Instance.new("UIScale")
		scale.Parent = label
		n = { anchor = anchor, gui = gui, label = label, scale = scale }
	end
	at = lower(at, math.max(1, #text) * size * 0.66, size * 1.15)
	n.anchor.CFrame = CFrame.new(at)
	n.gui.Enabled = not filming()
	n.label.Text = text
	n.label.TextSize = size
	n.label.TextColor3 = color
	n.label.TextTransparency = 0
	n.label.TextStrokeTransparency = 0.15
	n.label.TextStrokeColor3 = (o and o.stroke) or Color3.new(0, 0, 0)
	n.scale.Scale = pop or 1.7
	n.age, n.life, n.pop, n.at = 0, life, pop or 1.7, at
	n.swing = (math.random() - 0.5) * 1.2
	-- (v-flash) thrown in an arc: up and out to its side, then dropping a little as it fades
	n.vx = (0.5 + math.random() * 0.9) * ((o and o.spread) or 1)
	n.vy = (o and o.up) or 4.2
	n.g = (o and o.fall) or 2.8
	n.tilt = (o and o.tilt) or 8
	-- (how wide and tall it is on the screen: a heavy figure is about two thirds as wide as it's tall)
	n.w, n.h = math.max(1, #text) * size * 0.66, size * 1.15
	n.gui.Size = UDim2.fromOffset(math.max(180, math.ceil(n.w) + 24), 50)
	n.arc = not (o and o.arc == false)
	n.climb = (o and o.climb) or 3.2
	-- (Reduced motion: a plain rise, a small pop)
	local F = fx()
	local okQ, q = pcall(function()
		return F and F.quality()
	end)
	if okQ and q and q.reduced then
		n.arc = false
		n.pop = math.min(n.pop, 1.25)
		n.scale.Scale = n.pop
	end
	place(n, at, o ~= nil and o.middle)
	n.gui.StudsOffset = Vector3.new(n.drift, n.lift, 0)
	table.insert(numbers, n)
end

-- A NUMBER READS BY ITS SIZE: against what your blows have been doing lately, so a big one is big
-- and a tick is small, whatever rank you are. They rise beside what was struck, not over it, the next one
-- on the other side or a row up, so a fast chain stacks into columns you can read. Another Hunter's are
-- small and pale, and few.
local usual = 0 -- (your blows' running middle, in powers of ten)
local function short(n: number): string
	if n >= 1e6 then
		return string.format("%.2fM", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(n)
end
CombatWorld.short = short
CombatWorld.nameless = false
local UNCOUNTED = Color3.fromRGB(176, 180, 190)
function CombatWorld.damage(d: any)
	if type(d) ~= "table" then
		return
	end
	local amount = math.floor(math.abs(tonumber(d.amount) or 0) + 0.5)
	local at = v3(d.at)
	if CombatWorld.nameless then
		-- (the Measure's last stage, client/EndLook: it can't count you, and nothing else in there can)
		local theirs = d.mine == false
		if not theirs or #numbers <= 8 then
			local color = if d.kind == "player" then DANGER:Lerp(UNCOUNTED, 0.35) elseif d.kind == "heal" then HEAL:Lerp(UNCOUNTED, 0.35) else UNCOUNTED
			floater(at, "?", color, if theirs then 14 elseif d.crit then 30 else 21, if theirs then 0.5 else 0.7, if d.crit then 2.2 else 1.45, { up = 2.7, fall = 1.7, spread = 0.6, tilt = 5 })
		end
		return
	end
	if d.kind == "heal" then
		floater(at, "+" .. short(amount), HEAL, 20, 0.85, 1.4)
		return
	elseif d.kind == "player" then
		local sc = d.status and STATUS_DMG[d.status]
		floater(at, "-" .. short(amount), sc or DANGER, if sc then 17 else 25, 0.85, if sc then 1.25 else 1.8)
		return
	end
	local theirs = d.mine == false
	if theirs and (#numbers > 12 or d.tick) then
		return
	end
	-- (it can't be hurt just now: a row of zeros said it was broken. One word for all of them)
	if amount == 0 then
		if not theirs and os.clock() - (CombatWorld.zeroAt or -9) > 1.4 then
			CombatWorld.zeroAt = os.clock()
			floater(at, "NO DAMAGE", UNCOUNTED, 17, 0.9, 1.45, { arc = false, climb = 1 })
		end
		return
	end
	local big = math.log10(math.max(1, amount))
	if usual == 0 then
		usual = big
	end
	local over = math.clamp((big - usual) / 0.5, -1, 1.6) -- (three times the usual: about 1)
	if not theirs then
		usual += (big - usual) * 0.12
	end
	-- in the colour of the element that struck there (client/CombatFx keeps where the last blows
	-- landed, and in what); a crit gold, bigger, thrown higher, with a cut of light behind it
	local F = fx()
	local el = if typeof(d.color) ~= "Color3" and F and F.elementNear then F.elementNear(at, 9) else nil
	if type(d.element) == "string" then
		el = d.element
	end
	local elColor = if el and F and F.palette then F.palette(el).core else nil
	local color = if d.crit then GOLD elseif typeof(d.color) == "Color3" then (d.color :: Color3):Lerp(WHITE, 0.45) elseif elColor then (elColor :: Color3):Lerp(WHITE, 0.3) else WHITE
	local size = 19 + over * 5
	if d.crit then
		size = 29 + math.max(0, over) * 7
	end
	if theirs then
		size = if d.crit then 18 else 13
		color = color:Lerp(Color3.fromRGB(150, 156, 170), 0.45)
	end
	floater(at, if d.crit then short(amount) .. "!" else short(amount), color, math.floor(math.clamp(size, 13, 42) + 0.5), if theirs then 0.5 elseif d.crit then 1 else 0.62 + math.max(0, over) * 0.12,
		if d.crit then 2.4 elseif over > 0.5 then 1.9 else 1.45,
		if d.crit then { stroke = Color3.fromRGB(110, 36, 0), up = 3.4, fall = 1.8, tilt = 10, spread = 0.4 } else { up = 2.7, fall = 1.7, spread = 0.6, tilt = 5, stroke = if elColor then (elColor :: Color3):Lerp(Color3.new(0, 0, 0), 0.78) else nil })
end

-- (the same word again over the same one while the first still hangs there is a smear of two: STAGGERED under
-- STAGGERED. One is enough)
CombatWorld.AGAIN, CombatWorld.BESIDE = 1, 12
CombatWorld.worded = {} :: { [string]: { t: number, at: Vector3 } }
function CombatWorld.word(at: any, text: string, color: Color3?)
	local now, last = os.clock(), CombatWorld.worded[text]
	if last and now - last.t < CombatWorld.AGAIN and (last.at - v3(at)).Magnitude < CombatWorld.BESIDE then
		return
	end
	CombatWorld.worded[text] = { t = now, at = v3(at) }
	floater(v3(at) + Vector3.new(0, 1.5, 0), text, color or WHITE, 23, 1, 1.9, { arc = false, middle = true })
end
-- what your own Hunter just did (a dodge, a block): small, at their shoulder, gone in under a second. Over their
-- head it stood across the belly of whatever they fight
-- (one roll through a shower of arrows was four times DODGED: the same word once in SAME seconds)
CombatWorld.SAME = 0.9
CombatWorld.said = {} :: { [string]: number }
function CombatWorld.mine(at: any, text: string, color: Color3?)
	local now = os.clock()
	if now - (CombatWorld.said[text] or -9) < CombatWorld.SAME then
		return
	end
	CombatWorld.said[text] = now
	floater(v3(at), text, color or WHITE, 17, 0.7, 1.35, { arc = false, climb = 1 })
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

-- (the one a hall is about has its name over it, to find it by. While it is your target its plate says it, up there
-- without the numbers across it)
function CombatWorld.named(model: any)
	if CombatWorld.unnamed == model then
		return
	end
	for m, on in { [CombatWorld.unnamed or false] = true, [model or false] = false } :: any do
		local hrp = m and rootOf(m)
		local g = hrp and hrp:FindFirstChild("GoalLabel")
		if g then
			g.Enabled = on
		end
	end
	CombatWorld.unnamed = model
end
-- two of them one behind the other were one word written over another: the nearer one keeps its name, the other's comes
-- back as soon as they stand apart
-- (see: a place in the world -> where it is on the screen, and is it on it)
function CombatWorld.apart(names: { any }, see: ((Vector3) -> (Vector3, boolean))?)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local look = see or function(at: Vector3)
		return cam:WorldToViewportPoint(at)
	end
	local own = CombatWorld.unnamed and rootOf(CombatWorld.unnamed)
	local shown = {}
	for _, g in names do
		local on = g.Parent
		if on and on:IsA("BasePart") and on ~= own then
			local words = g:FindFirstChildOfClass("TextLabel")
			local at, seen = look(on.CFrame.Position + g.StudsOffsetWorldSpace)
			local high = g.Size.Y.Offset
			table.insert(shown, { g = g, x = at.X, y = at.Y, z = if seen then at.Z else math.huge, high = high, half = math.min(g.Size.X.Offset, #(if words then words.Text else "") * high * 0.56) / 2 })
		end
	end
	table.sort(shown, function(p: any, q: any)
		return p.z < q.z
	end)
	for i, p in shown do
		local free = true
		for k = 1, i - 1 do
			local q = shown[k]
			free = free and not (q.free and p.z < math.huge and math.abs(p.x - q.x) < p.half + q.half and math.abs(p.y - q.y) < (p.high + q.high) / 2)
		end
		p.free = free
		if p.g.Enabled ~= free then
			p.g.Enabled = free
		end
	end
end
local apartIn = 0
function CombatWorld.mark(model: any, locked: boolean?)
	CombatWorld.named(model)
	if marker and (marker.model ~= model or marker.locked ~= (locked == true)) then
		marker.folder:Destroy()
		marker = nil
	end
	-- (away: a cutscene has the camera, and nobody aims in it)
	if not model or not root or marker or CombatWorld.away then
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
	-- a ring of light on the floor under it: broken when it is only where your next blow goes, closed
	-- when you are locked on
	local anchor = part({ Name = "Mark", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }, f)
	local n = if locked then 4 else 6
	local span = math.pi * 2 / n * (if locked then 1 else 0.5)
	for i = 0, n - 1 do
		local ends = {}
		for k = 0, 1 do
			local a = i / n * math.pi * 2 + span * k
			ends[k + 1] = Instance.new("Attachment")
			ends[k + 1].CFrame = CFrame.fromMatrix(Vector3.new(math.cos(a), 0, math.sin(a)) * r, Vector3.new(-math.sin(a), 0, math.cos(a)), Vector3.yAxis)
			ends[k + 1].Parent = anchor
		end
		local beam = Instance.new("Beam")
		beam.Name = "Mark"
		beam.Attachment0, beam.Attachment1 = ends[1], ends[2]
		beam.FaceCamera = true
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 1, 2
		beam.Segments = if locked then 12 else 6
		beam.CurveSize0, beam.CurveSize1 = 4 / 3 * math.tan(span / 4) * r, 4 / 3 * math.tan(span / 4) * r
		beam.Width0, beam.Width1 = if locked then 0.4 else 0.26, if locked then 0.4 else 0.26
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new(if locked then 0.05 else 0.45)
		beam.Parent = anchor
		table.insert(pieces, beam)
	end
	local over = nil
	if locked then
		-- and a dart of light over its head, pointing down at it
		over = part({ Name = "Over", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }, f)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(0, 0.9, 0), Vector3.new(0, -0.6, 0)
		a.Parent, b.Parent = over, over
		local beam = Instance.new("Beam")
		beam.Name = "Over"
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 1, 2
		beam.Segments = 1
		beam.Width0, beam.Width1 = 1.1, 0
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new(0.1)
		beam.Parent = over
	end
	marker = { model = model, locked = locked == true, folder = f, pieces = pieces, anchor = anchor, over = over, r = r, turn = 0, height = (tonumber(model:GetAttribute("Size")) or 1) * 5 + 3 }
end

-- ── every frame ───────────────────────────────────────────────────────────────
function CombatWorld.step(dt: number)
	apartIn -= dt
	if apartIn <= 0 then
		apartIn = 0.12
		local names = game:GetService("CollectionService"):GetTagged("OverName")
		if #names > 1 then
			CombatWorld.apart(names)
		end
	end
	for id, t in telegraphs do
		if t.done then
			t.done += dt
			t.mark.fade(t.done * 5)
			if t.done > 0.25 then
				t.folder:Destroy()
				telegraphs[id] = nil
			end
		else
			t.age += dt
			local p = math.clamp(t.age / t.time, 0, 1)
			t.grow(p)
			-- (the rim beats, faster and whiter as the blow nears)
			local beat = 0.5 + 0.5 * math.sin(t.age * (7 + 26 * p * p))
			t.mark.beat(1 - beat * 0.35 * (1 - p * 0.6), 0.2 + 0.5 * p * beat)
			if t.light then
				t.light.Brightness = 0.4 + 3 * p * p
			end
			-- (a blow nobody called off still ends)
			if t.age > t.time + 0.6 then
				CombatWorld.telegraphEnd({ id = id, hit = false })
			end
		end
	end
	local film = #numbers > 0 and filming()
	for i = #numbers, 1, -1 do
		local n = numbers[i]
		n.age += dt
		if n.gui.Enabled == film then
			n.gui.Enabled = not film
		end
		local u = n.age / n.life
		if u >= 1 then
			n.gui.Enabled = false
			table.remove(numbers, i)
			if #spare < MAX_NUMBERS then
				table.insert(spare, n)
			else
				n.anchor:Destroy()
			end
		else
			-- pops in big and settles; up fast, then slower, leaning off to a side; gone at the end
			local inK = math.clamp(n.age / 0.12, 0, 1)
			n.scale.Scale = 1 + (n.pop - 1) * (1 - inK) * (1 - inK)
			-- (v-flash) its arc: out to the side, up and over
			local x, y = way(n, n.age)
			n.gui.StudsOffset = Vector3.new(x, y, 0)
			n.label.Rotation = if n.arc then n.tilt * (1 - inK) * 0.6 + n.tilt * 0.4 * u else 0
			local fade = math.clamp((u - 0.6) / 0.4, 0, 1)
			n.label.TextTransparency = fade
			n.label.TextStrokeTransparency = 0.15 + 0.85 * fade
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
			m.anchor.CFrame = CFrame.new(hrp.Position.X, feet + 0.16, hrp.Position.Z) * CFrame.Angles(0, -m.turn, 0)
			if m.over then
				m.over.CFrame = CFrame.new(hrp.Position.X, feet + m.height + math.sin(m.turn * 2) * 0.25, hrp.Position.Z)
			end
		end
	end
end

function CombatWorld.clear()
	table.clear(CombatWorld.said)
	for id, t in telegraphs do
		t.folder:Destroy()
		telegraphs[id] = nil
	end
	for _, n in numbers do
		n.anchor:Destroy()
	end
	table.clear(numbers)
	for _, n in spare do
		n.anchor:Destroy()
	end
	table.clear(spare)
	if marker then
		marker.folder:Destroy()
		marker = nil
	end
end

-- is a blow marked on the floor where you stand, or a few steps from it? (UI/FirstTips: said while there is one to see)
function CombatWorld.markNear(at: Vector3, steps: number?): boolean
	for _, t in telegraphs do
		if not t.done and t.source ~= "ally" and (Vector3.new(t.center.X, at.Y, t.center.Z) - at).Magnitude < t.reach + (steps or 6) then
			return true
		end
	end
	return false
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
