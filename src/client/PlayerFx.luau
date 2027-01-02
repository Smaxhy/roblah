--[[
	EFFECTS ON THE HUNTERS THEMSELVES (BitLeveling, client). client/CombatFx and client/SkillFx draw
	the blows, the spells and what they hit; this draws what happens to the body that does them:

	  charge     a glow gathering in both hands while a move or a heavy blow winds up
	             (fx "abilityCast", "windup")
	  runes      diamond runes circling the body, rising, as a move goes off (fx "ability")
	  afterimage ghosts of the body left along a dash or a dodge (fx "dodge"): copies of the
	             body's own meshes (the kit's, so it's the Hunter's shape, gear and all) in a pale
	             force-field, fading where it was
	  footsteps  dust kicked up at each step of a run; a splash on water or a wet street
	  flinch     a white-red flash over the body when a blow lands on it (fx "hit", "dmg")
	  lowHealth  your own body pulsing red under 30% Health
	  levelUp    a column of gold, a ring and sparks rising (the server's prog { levelUp })
	  guard      a shimmer of force round a Hunter who is blocking (attribute Blocking)
	  awaken     light pouring up and the aura flaring when a Hunter's rank rises (PresenceRank)
	  trails     mana trailing an A- or S-rank's feet as they run (PresenceRank, PresenceColor:
	             Hunter/R6Rig's presence)

	CHEAP. Everything is a few pooled parts (at most PART_CAP out), four Highlights at most, and
	Trails made once per Hunter; one step a frame drives it all. The "3D fight effects" setting
	(client/UI/Fx3D.quality) is honoured: Full draws everything; Lite draws less of each (fewer
	runes, ghosts and motes, one trail, no lights) and halves the rank's aura; Off draws none of
	it and turns the rank's aura off. Nothing collides, is touched or queried; nothing is sent.

		PlayerFx.start()           on the live client (client/HunterLive)
		PlayerFx.on(d)             every live message (fx, prog)
		PlayerFx.step(dt)          one frame (start connects it; tests call it)
		PlayerFx.charge / runes / afterimage / footstep / flinch / levelUp / guard / awaken
		PlayerFx.counts()          what's out (tests)
]]

local PlayerFx = {}
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any

local PART_CAP = 90
local HIGHLIGHT_CAP = 4
local NEAR = 90 -- (footsteps, trails and shimmer only for Hunters this near the camera)
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 214, 110)
local MANA = Color3.fromRGB(120, 190, 255)

-- ── the setting ──────────────────────────────────────────────────────────────
PlayerFx.forceQuality = nil :: string?
local fx3d: any = nil
function PlayerFx.quality(): string
	if PlayerFx.forceQuality then
		return PlayerFx.forceQuality :: string
	end
	if fx3d == nil then
		local ok, m = pcall(function()
			return require((script.Parent :: any).UI.Fx3D)
		end)
		fx3d = if ok and m then m else false
	end
	return if fx3d then (fx3d.quality or "full") else "full"
end
local function many(full: number, lite: number): number
	local q = PlayerFx.quality()
	return if q == "flat" then 0 elseif q == "lite" then lite else full
end

-- ── where effects go, and the pools ─────────────────────────────────────────
PlayerFx.root = nil :: Instance?
local function root(): Instance?
	if PlayerFx.root and PlayerFx.root.Parent then
		return PlayerFx.root
	end
	local ok, f = pcall(function()
		local ws = game:GetService("Workspace")
		local found = ws:FindFirstChild("PlayerFx")
		if not found then
			found = Instance.new("Folder")
			found.Name = "PlayerFx"
			found.Parent = ws
		end
		return found
	end)
	PlayerFx.root = if ok then f else nil
	return PlayerFx.root
end

local free: { BasePart } = {}
local out = 0
local function take(shape: Enum.PartType?, props: any): BasePart?
	local parent = root()
	if not parent or out >= PART_CAP then
		return nil
	end
	local p: BasePart? = nil
	for i = #free, 1, -1 do
		if (free[i] :: Part).Shape == (shape or Enum.PartType.Block) then
			p = table.remove(free, i)
			break
		end
	end
	if not p then
		local np = Instance.new("Part")
		np.Name = "PlayerFxPart"
		np.Shape = shape or Enum.PartType.Block
		np.Anchored = true
		np.CanCollide = false
		np.CanTouch = false
		np.CanQuery = false
		np.CastShadow = false
		np.TopSurface = Enum.SurfaceType.Smooth
		np.BottomSurface = Enum.SurfaceType.Smooth
		np.Parent = parent
		p = np
	end
	local part = p :: BasePart
	out += 1
	part.Material = props.Material or Enum.Material.Neon
	part.Color = props.Color or WHITE
	part.Size = props.Size or Vector3.one
	part.CFrame = props.CFrame or CFrame.new()
	part.Transparency = props.Transparency or 0
	return part
end
local function give(p: BasePart)
	out -= 1
	p.Transparency = 1
	for _, c in p:GetChildren() do
		c:Destroy()
	end
	if #free < PART_CAP then
		table.insert(free, p)
	else
		p:Destroy()
	end
end

local highlightsOut = 0
local function highlight(model: Model, props: any): Highlight?
	if highlightsOut >= HIGHLIGHT_CAP then
		return nil
	end
	local parent = root()
	if not parent then
		return nil
	end
	local h = Instance.new("Highlight")
	h.Adornee = model
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	for k, v in props do
		(h :: any)[k] = v
	end
	h.Parent = parent
	highlightsOut += 1
	return h
end
local function unhighlight(h: Highlight?)
	if h then
		highlightsOut -= 1
		h:Destroy()
	end
end

-- ── the effects in flight: each a few seconds of f(k), then done ───────────────
local live: { any } = {}
local clock = 0
local function run(dur: number, f: (number) -> (), done: (() -> ())?)
	table.insert(live, { t0 = clock, dur = math.max(dur, 1e-3), f = f, done = done })
end
local function ease(k: number): number
	return 1 - (1 - k) * (1 - k)
end

-- a part that does f(part, k) over dur and goes back to the pool
local function livePart(shape: Enum.PartType?, props: any, dur: number, f: ((BasePart, number) -> ())?): BasePart?
	-- (light is never a block: client/CombatFx.asLight)
	local okL, asLight = pcall(function()
		return (require(script.Parent:WaitForChild("CombatFx")) :: any).asLight
	end)
	if okL and asLight and (props.Material == nil or props.Material == Enum.Material.Neon) and not (shape == Enum.PartType.Ball and props.Size.X <= 0.4) then
		return asLight(shape, props, dur, f)
	end
	local p = take(shape, props)
	if not p then
		return nil
	end
	run(dur, function(k)
		if f then
			f(p, k)
		end
	end, function()
		give(p)
	end)
	return p
end

-- ── a body's points ─────────────────────────────────────────────────────────────
local function part(model: Model, name: string): BasePart?
	local p = model:FindFirstChild(name)
	return if p and p:IsA("BasePart") then p else nil
end
-- (the hands are the bottoms of the arms: R6 has no hands of its own)
local function hands(model: Model): { BasePart }
	local outList = {}
	for _, n in { "Right Arm", "Left Arm" } do
		local p = part(model, n)
		if p then
			table.insert(outList, p)
		end
	end
	return outList
end
local function handPos(p: BasePart): Vector3
	if p.Name == "Right Arm" or p.Name == "Left Arm" then
		return (p.CFrame * CFrame.new(0, -1.05, 0)).Position
	end
	return p.CFrame.Position
end
local function feetY(model: Model): number
	local r = part(model, "HumanoidRootPart")
	return if r then r.CFrame.Position.Y - 3 else 0
end
local function colorOf(model: Model, fallback: Color3?): Color3
	local c = model:GetAttribute("PresenceColor")
	return if typeof(c) == "Color3" then c else (fallback or MANA)
end

-- ── the effects ─────────────────────────────────────────────────────────────────
-- mana gathering in both hands for `time` seconds, then a flash as it goes
function PlayerFx.charge(model: Model, color: Color3?, time: number?): boolean
	if many(1, 1) == 0 then
		return false
	end
	local c = color or colorOf(model)
	local t = math.clamp(time or 0.5, 0.15, 2.5)
	local made = false
	for i, h in hands(model) do
		local orb = livePart(Enum.PartType.Ball, { Color = c, Size = Vector3.one * 0.5, CFrame = CFrame.new(handPos(h)), Transparency = 0.7 }, t + 0.15, function(p, k)
			local e = k * (t + 0.15) / t
			if e <= 1 then
				local s = 0.25 + 0.75 * ease(e) + 0.08 * math.sin(clock * 30)
				p.Size = Vector3.one * s
				p.Transparency = 0.75 - 0.45 * e
			else
				-- (the release: it swells and is gone)
				local f = (e - 1) / ((0.15) / t)
				p.Size = Vector3.one * (1.1 + 1.2 * f)
				p.Transparency = 0.3 + 0.7 * f
			end
			if h.Parent then
				p.CFrame = CFrame.new(handPos(h))
			end
		end)
		if orb then
			made = true
		end
		do
			-- (one light, in Full; it needs no beam to spare, so a hand never stays dark)
			if i == 1 and many(1, 0) > 0 then
				made = true
				local l = Instance.new("PointLight")
				l.Color = c
				l.Range = 8
				l.Brightness = 1.5
				l.Parent = h -- (the glow in the hand has no part of its own: client/FxShipped.bar)
				run(t + 0.15, function() end, function()
					l:Destroy()
				end)
			end
		end
	end
	-- motes drawn in toward the hands
	local r = part(model, "HumanoidRootPart")
	if r then
		for k = 1, many(6, 2) do
			local a = k / 6 * math.pi * 2
			local from = r.CFrame.Position + Vector3.new(math.cos(a) * 3, -1 + (k % 3), math.sin(a) * 3)
			livePart(Enum.PartType.Ball, { Color = c, Size = Vector3.one * 0.22, CFrame = CFrame.new(from), Transparency = 0.3 }, t * 0.9, function(p, kk)
				local to = r.CFrame.Position
				p.CFrame = CFrame.new(from:Lerp(to, ease(kk)))
				p.Transparency = 0.3 + 0.7 * kk
			end)
		end
	end
	return made
end

-- diamond runes circling the body and rising as a move goes off, a ring of light at the feet
function PlayerFx.runes(model: Model, color: Color3?, time: number?): boolean
	local n = many(6, 3)
	local r = part(model, "HumanoidRootPart")
	if n == 0 or not r then
		return false
	end
	local c = color or colorOf(model)
	local t = math.clamp(time or 0.9, 0.3, 3)
	local spin = math.random() * math.pi * 2
	for k = 1, n do
		local a0 = spin + k / n * math.pi * 2
		livePart(nil, { Color = c, Size = Vector3.new(0.55, 0.55, 0.06), Transparency = 0.15 }, t, function(p, kk)
			local at = r.CFrame.Position
			local a = a0 + kk * math.pi * 1.6
			local y = feetY(model) + 0.6 + 3.2 * ease(kk)
			local rad = 2.6 - 0.6 * kk
			local pos = Vector3.new(at.X + math.cos(a) * rad, y, at.Z + math.sin(a) * rad)
			p.CFrame = CFrame.new(pos) * CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(0, 0, math.rad(45))
			p.Transparency = 0.15 + 0.85 * kk * kk
		end)
	end
	local fy = feetY(model)
	livePart(Enum.PartType.Cylinder, { Color = c, Size = Vector3.new(0.06, 6, 6), CFrame = CFrame.new(r.CFrame.Position.X, fy + 0.1, r.CFrame.Position.Z) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.65 }, t * 0.8, function(p, kk)
		p.Size = Vector3.new(0.06, 6 + 2 * kk, 6 + 2 * kk)
		p.Transparency = 0.65 + 0.35 * kk
	end)
	return true
end

-- ghosts of the body's own meshes where it was (a dash, a dodge): the largest pieces it shows
local GHOST_SKIP = { HumanoidRootPart = true, FaceBit = true, FaceMove = true }
local function ghostPieces(model: Model, cap: number): { BasePart }
	local list = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.5 and not GHOST_SKIP[d.Name] and string.sub(d.Name, 1, 6) ~= "Weapon" and (d.Parent == model or d:GetAttribute("GarbLaid")) then
			table.insert(list, d)
		end
	end
	table.sort(list, function(a, b)
		local sa, sb = a.Size, b.Size
		return sa.X * sa.Y * sa.Z > sb.X * sb.Y * sb.Z
	end)
	local outList = {}
	for i = 1, math.min(cap, #list) do
		outList[i] = list[i]
	end
	return outList
end
local ghostsOut = 0
local GHOST_CAP = 48
function PlayerFx.afterimage(model: Model, color: Color3?, dir: Vector3?, count: number?): number
	local copies = if count then math.min(count, many(3, 1)) else many(3, 1)
	local pieces = ghostPieces(model, many(14, 7))
	local parent = root()
	if copies == 0 or #pieces == 0 or not parent then
		return 0
	end
	-- (light, with a breath of whose it is: a Fighter's own red left red men standing among the monsters)
	local c = Color3.fromRGB(170, 210, 255)
	if color then
		c = color:Lerp(c, 0.8)
	end
	local made = 0
	for n = 0, copies - 1 do
		-- (each copy a little further back along the way it came)
		local back = if dir and dir.Magnitude > 0.1 then -dir.Unit * (n * 1.4) else Vector3.zero
		for _, src in pieces do
			if ghostsOut >= GHOST_CAP then
				break
			end
			if src.ClassName ~= "MeshPart" or (src :: any).MeshId == "" then
				-- (a plain limb, where the outfit's own shapes aren't up yet: a limb of light, not a box)
				made += 1
				livePart(nil, { Color = c, Size = src.Size, CFrame = src.CFrame + back, Transparency = 0.35 + n * 0.2 }, 0.42 - n * 0.06, function(p, k)
					p.Transparency = 0.35 + n * 0.2 + (0.65 - n * 0.2) * k
				end)
				continue
			end
			local ok, g = pcall(function()
				local cl = src:Clone()
				cl:ClearAllChildren()
				return cl
			end)
			if ok and g then
				local ghost = g :: BasePart
				ghostsOut += 1
				made += 1
				ghost.Anchored = true
				ghost.CanCollide = false
				ghost.CanTouch = false
				ghost.CanQuery = false
				ghost.CastShadow = false
				ghost.Material = Enum.Material.ForceField
				ghost.Color = c
				ghost.Transparency = 0.1 + n * 0.2
				ghost.CFrame = src.CFrame + back
				ghost.Parent = parent
				local base = ghost.Transparency
				run(0.42 - n * 0.06, function(k)
					ghost.Transparency = base + (1 - base) * k
				end, function()
					ghostsOut -= 1
					ghost:Destroy()
				end)
			end
		end
	end
	return made
end

-- a step: dust kicked up at the foot, or a splash on water
function PlayerFx.footstep(model: Model, side: string?, splash: boolean?): boolean
	local leg = part(model, (side or "Right") .. " Leg")
	if not leg or many(1, 1) == 0 then
		return false
	end
	local foot = (leg.CFrame * CFrame.new(0, -1, 0)).Position
	foot = Vector3.new(foot.X, feetY(model) + 0.1, foot.Z)
	if splash then
		livePart(Enum.PartType.Cylinder, { Color = Color3.fromRGB(215, 235, 255), Material = Enum.Material.Neon, Size = Vector3.new(0.05, 0.6, 0.6), CFrame = CFrame.new(foot) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.45 }, 0.45, function(p, k)
			p.Size = Vector3.new(0.05, 0.6 + 2.4 * k, 0.6 + 2.4 * k)
			p.Transparency = 0.3 + 0.7 * k
		end)
		for i = 1, many(4, 2) do
			local a = i / 4 * math.pi * 2 + math.random()
			local v = Vector3.new(math.cos(a) * 3, 6 + math.random() * 3, math.sin(a) * 3)
			livePart(Enum.PartType.Ball, { Color = Color3.fromRGB(210, 232, 255), Material = Enum.Material.Glass, Size = Vector3.one * 0.22, CFrame = CFrame.new(foot), Transparency = 0.2 }, 0.5, function(p, k)
				local tt = k * 0.5
				p.CFrame = CFrame.new(foot + v * tt + Vector3.new(0, -24 * tt * tt, 0))
				p.Transparency = 0.2 + 0.8 * k
			end)
		end
		return true
	end
	pcall(function() -- (dust is smoke: client/CombatFx)
		(require(script.Parent:WaitForChild("CombatFx")) :: any).dust(foot, 0.4, many(3, 1))
	end)
	return true
end

-- a blow lands on the body: it flashes white, then red, and is itself again
function PlayerFx.flinch(model: Model, color: Color3?): boolean
	if many(1, 1) == 0 then
		return false
	end
	-- (its edge burns and the body shows through: painted red all over, you lost sight of your own blows in a crowd)
	local h = highlight(model, { FillColor = WHITE, FillTransparency = 0.5, OutlineColor = WHITE, OutlineTransparency = 0.1 })
	if not h then
		return false
	end
	local hit = color or Color3.fromRGB(255, 70, 70)
	run(0.22, function(k)
		h.FillColor = WHITE:Lerp(hit, math.min(1, k * 3))
		h.FillTransparency = 0.5 + 0.5 * math.min(1, k * 1.6)
		h.OutlineColor = WHITE:Lerp(hit, math.min(1, k * 3))
		h.OutlineTransparency = 0.1 + 0.9 * k
	end, function()
		unhighlight(h)
	end)
	return true
end

-- a level gained: a column of gold, a ring out along the ground, sparks rising
function PlayerFx.levelUp(model: Model, color: Color3?): boolean
	local r = part(model, "HumanoidRootPart")
	if not r or many(1, 1) == 0 then
		return false
	end
	local c = color or GOLD
	local at = r.CFrame.Position
	local fy = feetY(model)
	livePart(Enum.PartType.Cylinder, { Color = c, Size = Vector3.new(14, 3, 3), CFrame = CFrame.new(at.X, fy + 7, at.Z) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.3 }, 1.2, function(p, k)
		local w = 3 * (1 - k) + 0.4
		p.Size = Vector3.new(14 + 10 * k, w, w)
		p.CFrame = CFrame.new(r.CFrame.Position.X, fy + 7 + 5 * k, r.CFrame.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
		p.Transparency = 0.3 + 0.7 * k
	end)
	livePart(Enum.PartType.Cylinder, { Color = c, Size = Vector3.new(0.08, 2, 2), CFrame = CFrame.new(at.X, fy + 0.12, at.Z) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.4 }, 0.9, function(p, k)
		p.Size = Vector3.new(0.08, 2 + 20 * ease(k), 2 + 20 * ease(k))
		p.Transparency = 0.2 + 0.8 * k
	end)
	for i = 1, many(12, 5) do
		local a = i / 12 * math.pi * 2
		local start = Vector3.new(at.X + math.cos(a) * 1.6, fy + 0.5, at.Z + math.sin(a) * 1.6)
		livePart(Enum.PartType.Ball, { Color = c:Lerp(WHITE, 0.4), Size = Vector3.one * 0.3, CFrame = CFrame.new(start), Transparency = 0 }, 1.1, function(p, k)
			p.CFrame = CFrame.new(start + Vector3.new(math.cos(a + k * 3) * k, 7 * ease(k), math.sin(a + k * 3) * k))
			p.Transparency = k
		end)
	end
	local h = highlight(model, { FillColor = c, FillTransparency = 0.5, OutlineColor = c, OutlineTransparency = 0.2 })
	if h then
		run(1.0, function(k)
			h.FillTransparency = 0.5 + 0.5 * k
			h.OutlineTransparency = 0.2 + 0.8 * k
		end, function()
			unhighlight(h)
		end)
	end
	return true
end

-- the rank rising: light pours up round the body, the aura flares, a wave out along the ground
function PlayerFx.awaken(model: Model, color: Color3?): boolean
	local r = part(model, "HumanoidRootPart")
	if not r or many(1, 1) == 0 then
		return false
	end
	local c = color or colorOf(model)
	local at = r.CFrame.Position
	local fy = feetY(model)
	livePart(Enum.PartType.Cylinder, { Color = c:Lerp(WHITE, 0.3), Size = Vector3.new(40, 5, 5), CFrame = CFrame.new(at.X, fy + 20, at.Z) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.2 }, 2.2, function(p, k)
		local w = 5 * (1 - ease(k)) + 0.5
		p.Size = Vector3.new(40, w, w)
		p.CFrame = CFrame.new(r.CFrame.Position.X, fy + 20, r.CFrame.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
		p.Transparency = 0.2 + 0.8 * k
	end)
	for wave = 0, many(1, 0) do
		livePart(Enum.PartType.Cylinder, { Color = c, Size = Vector3.new(0.1, 2, 2), CFrame = CFrame.new(at.X, fy + 0.15, at.Z) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.35 }, 1.4 + wave * 0.4, function(p, k)
			local s = 2 + 34 * ease(k)
			p.Size = Vector3.new(0.1, s, s)
			p.Transparency = 0.35 + 0.65 * k
		end)
	end
	for i = 1, many(16, 6) do
		local a = i / 16 * math.pi * 2
		local start = Vector3.new(at.X + math.cos(a) * 2.4, fy + 0.4, at.Z + math.sin(a) * 2.4)
		livePart(Enum.PartType.Ball, { Color = c:Lerp(WHITE, 0.5), Size = Vector3.one * 0.35, CFrame = CFrame.new(start) }, 1.8, function(p, k)
			p.CFrame = CFrame.new(start + Vector3.new(0, 12 * ease(k), 0))
			p.Transparency = k
		end)
	end
	local h = highlight(model, { FillColor = c:Lerp(WHITE, 0.4), FillTransparency = 0.6, OutlineColor = c, OutlineTransparency = 0.3 })
	if h then
		run(2.0, function(k)
			h.FillColor = c:Lerp(WHITE, 0.4 * (1 - k))
			h.FillTransparency = 0.6 + 0.4 * k
			h.OutlineTransparency = 0.3 + 0.7 * k
		end, function()
			unhighlight(h)
		end)
	end
	return true
end

-- ── what each Hunter carries while it lasts: a guard's shimmer, mana trails, the low pulse ────
local watched: { [Model]: any } = {}
PlayerFx.watched = watched
local function state(model: Model): any
	local s = watched[model]
	if not s then
		s = { last = nil, dist = 0, step = 0, rank = model:GetAttribute("PresenceRank") or 0, trails = nil, shimmer = nil, pulse = nil, rates = nil, quality = nil }
		watched[model] = s
		-- (another rank, colour or aura on a body that walks on: its motes and trails are new ones)
		for _, name in { "PresenceRank", "PresenceColor", "Aura", "AuraRank" } do
			model:GetAttributeChangedSignal(name):Connect(function()
				s.quality = nil
				if name == "PresenceColor" then
					for _, t in s.trails or {} do
						t:Destroy()
					end
					s.trails = nil
				end
			end)
		end
	end
	return s
end
local localModel: Model? = nil
function PlayerFx.setLocal(model: Model?)
	localModel = model
end

-- the guard: a shimmer of force round the body while it blocks
function PlayerFx.guard(model: Model, on: boolean): boolean
	local s = state(model)
	if on and not s.shimmer and many(1, 1) > 0 then
		local torso = part(model, "Torso")
		local p = torso and take(Enum.PartType.Ball, { Color = colorOf(model, Color3.fromRGB(150, 205, 255)), Material = Enum.Material.ForceField, Size = Vector3.one * 6.5, CFrame = torso.CFrame, Transparency = 0.6 })
		s.shimmer = p
		return p ~= nil
	elseif not on and s.shimmer then
		give(s.shimmer)
		s.shimmer = nil
	end
	return false
end

-- mana trailing an A- or S-rank's feet while they run (Lite: one trail, from the waist)
local function makeTrails(model: Model, color: Color3): { Trail }
	local list = {}
	local spots = if PlayerFx.quality() == "lite" then { { "Torso", Vector3.new(0, -1, 0.5) } } else { { "Left Leg", Vector3.new(0, -0.85, 0) }, { "Right Leg", Vector3.new(0, -0.85, 0) } }
	for _, sp in spots do
		local host = part(model, sp[1])
		if host then
			local a0 = Instance.new("Attachment")
			a0.Name = "ManaTrail0"
			a0.Position = sp[2] + Vector3.new(0, 0.25, 0)
			a0.Parent = host
			local a1 = Instance.new("Attachment")
			a1.Name = "ManaTrail1"
			a1.Position = sp[2] - Vector3.new(0, 0.25, 0)
			a1.Parent = host
			local t = Instance.new("Trail")
			t.Name = "ManaTrail"
			t.Attachment0 = a0
			t.Attachment1 = a1
			t.Color = ColorSequence.new(color:Lerp(WHITE, 0.3), color)
			t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
			t.Lifetime = 0.35
			t.LightEmission = 1
			t.LightInfluence = 0
			t.FaceCamera = true
			t.Enabled = false
			t.Parent = host
			table.insert(list, t)
		end
	end
	return list
end

-- the rank's aura (Hunter/R6Rig presence) as the setting allows: off, halved, or as made
local AURA_NAMES = { RankAura = true, RankWisps = true, RankSparks = true, Aura = true }
local function fitAura(model: Model, s: any, q: string)
	if s.quality == q then
		return
	end
	s.quality = q
	for _, d in model:GetDescendants() do
		if d:IsA("ParticleEmitter") and AURA_NAMES[d.Name] then
			s.rates = s.rates or {}
			if s.rates[d] == nil then
				s.rates[d] = d.Rate
			end
			d.Enabled = q ~= "flat"
			d.Rate = s.rates[d] * (if q == "lite" then 0.5 else 1)
		end
	end
end

local function speedOf(model: Model): (number, boolean, Enum.Material?)
	local r = part(model, "HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not r then
		return 0, false, nil
	end
	local ok, v = pcall(function()
		return r.AssemblyLinearVelocity
	end)
	local speed = if ok and v then Vector3.new(v.X, 0, v.Z).Magnitude else 0
	local floor = nil
	pcall(function()
		floor = hum and hum.FloorMaterial
	end)
	return speed, floor ~= nil and floor ~= Enum.Material.Air, floor
end

-- one Hunter, this frame: its footsteps, its trails, its guard, its rank rising, its low pulse
local function watchOne(model: Model, dt: number, eye: Vector3?)
	local s = state(model)
	local r = part(model, "HumanoidRootPart")
	if not r then
		return
	end
	local q = PlayerFx.quality()
	fitAura(model, s, q)
	-- the rank rising (or awakening): the light pours up
	local rank = model:GetAttribute("PresenceRank") or 0
	if type(rank) == "number" and rank > (s.rank or 0) then
		PlayerFx.awaken(model)
		-- (new trails in the new colour)
		for _, t in s.trails or {} do
			t:Destroy()
		end
		s.trails = nil
	end
	s.rank = rank
	local near = not eye or (r.CFrame.Position - eye).Magnitude < NEAR
	local speed, grounded, floor = speedOf(model)
	-- the guard
	local blocking = model:GetAttribute("Blocking") == true and near
	PlayerFx.guard(model, blocking)
	if s.shimmer then
		local torso = part(model, "Torso")
		if torso then
			s.shimmer.CFrame = torso.CFrame
			s.shimmer.Transparency = 0.62 + 0.12 * math.sin(clock * 9)
		end
	end
	-- footsteps: a step every few studs of a run
	if near and grounded and speed > 7 and q ~= "flat" and not model:GetAttribute("Riding") then
		s.dist += speed * dt
		if s.dist >= 4.2 then
			s.dist = 0
			s.step += 1
			local wet = floor == Enum.Material.Water or model:GetAttribute("Wet") == true or select(2, pcall(function()
				return workspace:GetAttribute("Raining") == true
			end)) == true
			PlayerFx.footstep(model, if s.step % 2 == 0 then "Left" else "Right", wet)
		end
	else
		s.dist = 0
	end
	-- mana trails at A and S, while running
	if type(rank) == "number" and rank >= 5 and q ~= "flat" then
		if not s.trails then
			s.trails = makeTrails(model, colorOf(model))
		end
		for _, t in s.trails do
			t.Enabled = near and speed > 14
		end
	elseif s.trails then
		for _, t in s.trails do
			t.Enabled = false
		end
	end
	-- your own body pulsing red when Health is low
	if model == localModel then
		local hum = model:FindFirstChildOfClass("Humanoid")
		local frac = 1
		pcall(function()
			frac = if hum and hum.MaxHealth > 0 then hum.Health / hum.MaxHealth else 1
		end)
		if frac > 0 and frac < 0.3 and q ~= "flat" then
			if not s.pulse then
				s.pulse = highlight(model, { FillColor = Color3.fromRGB(255, 40, 40), FillTransparency = 1, OutlineColor = Color3.fromRGB(255, 60, 60), OutlineTransparency = 1 })
			end
			if s.pulse then
				local rate = 3 + (0.3 - frac) * 20
				local beat = math.max(0, math.sin(clock * rate)) ^ 3
				s.pulse.FillTransparency = 0.92 - 0.3 * beat
				s.pulse.OutlineTransparency = 0.6 - 0.5 * beat
			end
		elseif s.pulse then
			unhighlight(s.pulse)
			s.pulse = nil
		end
	end
end
PlayerFx.watchOne = watchOne

function PlayerFx.watch(model: Model)
	state(model)
end
function PlayerFx.forget(model: Model)
	local s = watched[model]
	if not s then
		return
	end
	if s.shimmer then
		give(s.shimmer)
	end
	if s.pulse then
		unhighlight(s.pulse)
	end
	for _, t in s.trails or {} do
		pcall(function()
			t:Destroy()
		end)
	end
	watched[model] = nil
end

function PlayerFx.step(dt: number)
	clock += dt
	-- the effects in flight
	local i = 1
	while i <= #live do
		local e = live[i]
		local k = (clock - e.t0) / e.dur
		if k >= 1 then
			table.remove(live, i)
			Watch.try("PlayerFx: f", e.f, 1)
			if e.done then
				Watch.try("PlayerFx: done", e.done)
			end
		else
			Watch.try("PlayerFx: f", e.f, k)
			i += 1
		end
	end
	-- the Hunters
	local eye = nil
	pcall(function()
		eye = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position
	end)
	for model in watched do
		if not model.Parent then
			PlayerFx.forget(model)
		else
			watchOne(model, dt, eye)
		end
	end
end

function PlayerFx.counts(): any
	return { live = #live, parts = out, free = #free, highlights = highlightsOut, ghosts = ghostsOut, watched = (function()
		local n = 0
		for _ in watched do
			n += 1
		end
		return n
	end)() }
end

-- ── what the server says ────────────────────────────────────────────────────────
local function characterOf(userId: any): Model?
	if type(userId) ~= "number" then
		return nil
	end
	local ok, who = pcall(function()
		return game:GetService("Players"):GetPlayerByUserId(userId)
	end)
	local ch = ok and who and who.Character
	return if ch and ch:IsA("Model") then ch else nil
end
local ELEMENT = {
	fire = Color3.fromRGB(255, 130, 50), frost = Color3.fromRGB(160, 225, 255), lightning = Color3.fromRGB(255, 236, 110),
	venom = Color3.fromRGB(120, 230, 90), void = Color3.fromRGB(160, 90, 245), holy = Color3.fromRGB(255, 236, 170),
	wind = Color3.fromRGB(150, 255, 200), earth = Color3.fromRGB(214, 160, 80), water = Color3.fromRGB(80, 170, 255),
	shadow = Color3.fromRGB(130, 80, 200), arcane = Color3.fromRGB(170, 130, 255), grave = Color3.fromRGB(62, 222, 176),
}
local function elementColor(model: Model, element: any): Color3
	return (type(element) == "string" and ELEMENT[element]) or colorOf(model)
end
local function v3(t: any): Vector3?
	return if type(t) == "table" then Vector3.new(tonumber(t[1] or t.x) or 0, tonumber(t[2] or t.y) or 0, tonumber(t[3] or t.z) or 0) else nil
end
function PlayerFx.on(d: any)
	if type(d) ~= "table" then
		return
	end
	local fx = d.fx
	if fx == "abilityCast" then
		local ch = characterOf(d.player)
		if ch then
			PlayerFx.charge(ch, elementColor(ch, d.element), tonumber(d.cast))
		end
	elseif fx == "ability" then
		local ch = characterOf(d.player or d.caster)
		if ch then
			PlayerFx.runes(ch, elementColor(ch, d.element))
		end
	elseif fx == "windup" then
		local ch = characterOf(d.player)
		if ch then
			PlayerFx.charge(ch, elementColor(ch, d.element), tonumber(d.time))
		end
	elseif fx == "dodge" then
		local ch = characterOf(d.player)
		if ch then
			local c = colorOf(ch, Color3.fromRGB(170, 210, 255))
			PlayerFx.afterimage(ch, c, v3(d.dir))
			-- (v-flash) and ghosts left along the roll itself, caught mid-turn
			for i = 1, 2 do
				run(i * 0.11, function() end, function()
					if ch.Parent then
						PlayerFx.afterimage(ch, c, nil, 1)
					end
				end)
			end
		end
	elseif fx == "hit" or (fx == "dmg" and d.kind == "player" and not d.saved) then
		local ch = characterOf(d.player)
		if ch then
			PlayerFx.flinch(ch)
		end
	end
	if type(d.prog) == "table" and d.prog.levelUp and localModel then
		PlayerFx.levelUp(localModel)
	end
	-- (the moves, the swings and the dodges are animated too: client/PlayerAnim)
	local ok, anim = pcall(function()
		return require((script.Parent :: any).PlayerAnim)
	end)
	if ok and anim then
		Watch.try("PlayerFx: on", anim.on, d)
	end
end

-- ── on the live client ──────────────────────────────────────────────────────────
local started = false
function PlayerFx.start()
	if started then
		return
	end
	started = true
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local me = Players.LocalPlayer
	local function watchPlayer(p: Player)
		local function onChar(ch: Model)
			task.defer(function()
				if ch:WaitForChild("HumanoidRootPart", 5) then
					PlayerFx.watch(ch)
					if p == me then
						localModel = ch
					end
				end
			end)
		end
		if p.Character then
			onChar(p.Character)
		end
		p.CharacterAdded:Connect(onChar)
		p.CharacterRemoving:Connect(function(ch)
			PlayerFx.forget(ch)
		end)
	end
	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	RunService.Heartbeat:Connect(function(dt)
		PlayerFx.step(math.min(dt, 0.1))
	end)
end

return PlayerFx
