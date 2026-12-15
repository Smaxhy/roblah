--[[
	THE OPENING (BitLeveling): about fifty seconds, Skip ends it any time.

	A set is built far from everything, client-only, and the camera cuts between shots:
	   0- 6  SKY      the sky tears open over the city: a Gate in the clouds, lightning, mana
	                  falling like meteors
	   6-12  STREET   a Gate opens in a street at night: a shockwave, the asphalt cracks, people
	                  run past the camera
  12-15  ARRIVAL  Lightning splits across the street and reveals the party.
	  15-35  THE RAID six Hunters walk up, each a different class in that class's gear, and each
	                  gets a moment: the Tanker's shield slam, the Fighter's greatsword, the
	                  Mage's circle and fireball, the Assassin's vanish, the Ranger's arrow, the
	                  Healer's light (with a card: the class and what it does)
	  35-40  BREAK    the Gate heaves and a High Orc Warlord forces its way out; the party throws
	                  it back (a taunt, a fireball, a charge)
	  40-47  INSIDE   they walk in one by one; the camera follows the last one through the
	                  whirlpool's tunnel into white
	  47-52  TITLE    BITLEVELING, letter by letter
	The Hunters are the real R6 rigs in the game's outfit presets (with the Blender mesh kit and
	cloth physics if the place has them); the monster is the live city's own (Hunter/Monsters,
	animated by client/MonsterAnim). Every cue is guarded: if one fails, the rest still plays.

		OpeningCutscene.play()   -- yields until it's over or skipped
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local GateVfx = require(script.Parent:WaitForChild("GateVfx"))
-- (sound) the set's sounds come from client/WorldSfx (from where they happen on the set) and the
-- screen's from client/UiSounds (the class cards, the title). Without them it plays silent.
local okWorldSfx, WorldSfx = pcall(function()
	return require(script.Parent:WaitForChild("WorldSfx", 5))
end)
local okUiSounds, UiSounds = pcall(function()
	return require(script.Parent:WaitForChild("UiSounds", 5))
end)
if not okWorldSfx then
	WorldSfx = nil
end
if not okUiSounds then
	UiSounds = nil
end

local OpeningCutscene = {}

local SET = Vector3.new(0, 0, 3000)
local GATE_Z = 150
local LINE_Z = 118 -- the party's line, in front of the cordon

-- WHERE THE CARS STAND (the play-test: "cars crashing into NPCs"). Every car's footprint on the
-- street (x, z, its turn in degrees, half its width and half its length, wheels included), the
-- van's where it brakes and the lane it drives up. Nobody is placed in one, the people running
-- keep their own lanes (x within RUN_LANE of the middle), and a runner who would step into one
-- steps round it.
local POLICE_X, POLICE_Z, POLICE_TURN = 15.5, 104, 10
local VAN_X, VAN_FROM, VAN_TO = -15, 40, 85 -- (the van stops short of the police car behind it)
local RUN_LANE = 7
local CARS = {
	{ x = -POLICE_X, z = POLICE_Z, turn = POLICE_TURN, hw = 3.5, hl = 6.6 },
	{ x = POLICE_X, z = POLICE_Z, turn = -POLICE_TURN, hw = 3.5, hl = 6.6 },
	{ x = VAN_X, z = VAN_TO, turn = 0, hw = 3.7, hl = 8.1 },
}
local VAN_LANE = { x0 = VAN_X - 3.7, x1 = VAN_X + 3.7, z0 = VAN_FROM - 8.1, z1 = VAN_TO + 8.1 }
-- is a spot (x, z) at least r clear of every car and the van's lane?
local function clearOfCars(x: number, z: number, r: number): boolean
	for _, c in CARS do
		local a = math.rad(c.turn)
		local dx, dz = x - c.x, z - c.z
		local lx = math.cos(a) * dx - math.sin(a) * dz
		local lz = math.sin(a) * dx + math.cos(a) * dz
		if math.abs(lx) <= c.hw + r and math.abs(lz) <= c.hl + r then
			return false
		end
	end
	if x >= VAN_LANE.x0 - r and x <= VAN_LANE.x1 + r and z >= VAN_LANE.z0 - r and z <= VAN_LANE.z1 + r then
		return false
	end
	return true
end
local LENGTH = 52.5

local LINES = {
 {1,4.2,"Seoul   /   The night the first Gate opened"},
 {4.4,8.2,"While hunters fought, you were growing up."},
 {12.2,18.9,"Train your body for the front line, or study to grow your mana."},
 {20,27,"At twelve, the Hunter exam decides your rank."},
 {28,34.8,"Your licence opens the city. Choose a subclass at home."},
 {35.3,40,"Bring a friend. A fallen teammate can still be saved."},
 {41,46.6,"Your first goal   /   Pass the exam at twelve."},
}

-- the party: a class each, in that class's preset (Looks.PRESETS), with a weapon to match.
-- `look` is the fallback if a preset isn't there.
local PARTY = {
	{ class = "TANKER", line = "Holds the line.", preset = "tank_a", color = Color3.fromRGB(255, 170, 70), x = 0, z = 0, weapon = { base = "bulwark", stars = 3 }, look = { top = "tactical", topColor = "olive", armor = "heavy", armorColor = "slate", build = "broad" } },
	{ class = "FIGHTER", line = "Breaks what's in front of it.", preset = "fighter_a", color = Color3.fromRGB(255, 90, 80), x = -5, z = -2, weapon = { base = "ogre_greatsword", stars = 2 }, look = { top = "guild", topColor = "crimson", armor = "plate" } },
	{ class = "MAGE", line = "Bends mana into fire and frost.", preset = "mage_a", color = Color3.fromRGB(110, 170, 255), x = 5, z = -2, weapon = { base = "sage_staff", stars = 3 }, look = { top = "robe", topColor = "navy", trim = "gold" } },
	{ class = "ASSASSIN", line = "Strikes before you see it.", preset = "assassin_a", color = Color3.fromRGB(180, 110, 255), x = -9, z = -5, weapon = { base = "shadowglass", stars = 2, shiny = true }, look = { top = "hoodie", topColor = "black", build = "slim" } },
	{ class = "RANGER", line = "Never misses twice.", preset = "ranger_a", color = Color3.fromRGB(120, 220, 130), x = 9, z = -5, weapon = { base = "wyvern_longbow", stars = 3 }, look = { top = "trench", topColor = "forest" } },
	{ class = "HEALER", line = "Brings everyone home.", preset = "healer_a", color = Color3.fromRGB(140, 255, 210), x = -2.85, z = -4, weapon = { base = "mercy_lantern", stars = 2 }, look = { top = "medic", topColor = "white", trim = "teal" } },
}

-- ── little builders ─────────────────────────────────────────────────────────
local function part(props: any, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function at(x: number, y: number, z: number): Vector3
	return SET + Vector3.new(x, y, z)
end

local function tween(obj: Instance, t: number, goal: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

local function emitter(parent: Instance, props: any): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.LightEmission = 1
	pe.Rate = 0
	for k, v in props do
		(pe :: any)[k] = v
	end
	pe.Parent = parent
	return pe
end

-- ── effects (all anchored neon and particles, gone when they're done) ─────────
local Fx = {}

function Fx.ring(folder: Instance, pos: Vector3, color: Color3, radius: number, life: number, height: number?)
	local p = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(height or 0.3, 1, 1), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = Enum.Material.SmoothPlastic, Transparency = 0.1 }, folder)
	tween(p, life, { Size = Vector3.new(height or 0.3, radius * 2, radius * 2), Transparency = 1 })
	Debris:AddItem(p, life + 0.1)
end

function Fx.burst(folder: Instance, pos: Vector3, color: Color3, count: number, speed: number, life: number)
	local rng = Random.new()
	for _ = 1, count do
		local dir = rng:NextUnitVector()
		local s = rng:NextNumber(0.2, 0.6)
		local p = part({ Size = Vector3.new(s, s, s * 3), CFrame = CFrame.lookAt(pos, pos + dir), Color = color, Material = Enum.Material.SmoothPlastic }, folder)
		tween(p, life, { CFrame = CFrame.lookAt(pos + dir * speed * rng:NextNumber(0.5, 1), pos + dir * (speed + 1)), Transparency = 1, Size = Vector3.new(0.05, 0.05, s) })
		Debris:AddItem(p, life + 0.1)
	end
end

function Fx.flash(folder: Instance, pos: Vector3, color: Color3, size: number, life: number)
	local p = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * size * 0.3, Position = pos, Color = color, Material = Enum.Material.SmoothPlastic, Transparency = 0.05 }, folder)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = size * 3
 l.Brightness=.72
	l.Parent = p
	tween(p, life, { Size = Vector3.one * size, Transparency = 1 })
	tween(l, life, { Brightness = 0 })
	Debris:AddItem(p, life + 0.1)
end

function Fx.pillar(folder: Instance, pos: Vector3, color: Color3, height: number, life: number)
	local p = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, 0.5, 0.5), CFrame = CFrame.new(pos + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = Enum.Material.SmoothPlastic, Transparency = 0.2 }, folder)
	tween(p, 0.35, { Size = Vector3.new(height, 5, 5) }, Enum.EasingStyle.Back)
	task.delay(life - 0.6, function()
		tween(p, 0.6, { Size = Vector3.new(height, 0.2, 0.2), Transparency = 1 })
	end)
	local motes = emitter(p, { Color = ColorSequence.new(color, Color3.new(1, 1, 1)), Rate = 40, Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) }) })
	local _ = motes
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = 30
 l.Brightness=.65
	l.Parent = p
	Debris:AddItem(p, life + 0.1)
end

-- a magic circle on the ground: two rings and runes turning the other way
function Fx.circle(folder: Instance, pos: Vector3, color: Color3, radius: number, life: number): Model
	local m = Instance.new("Model")
	m.Name = "MagicCircle"
	m.Parent = folder
	local parts = {}
	for k, r in { radius, radius * 0.72 } do
		local segs = 28
		for i = 1, segs do
			local a = (i / segs) * math.pi * 2
			local p = part({ Size = Vector3.new(r * math.pi * 2 / segs + 0.05, 0.08, 0.16), CFrame = CFrame.new(pos) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.1, r), Color = color, Material = Enum.Material.SmoothPlastic, Transparency = 1 }, m)
			tween(p, 0.4 + i * 0.01, { Transparency = 0.05 })
			table.insert(parts, { p = p, r = r, a = a, dir = if k == 1 then 1 else -1 })
		end
	end
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local p = part({ Size = Vector3.new(0.6, 0.1, 0.6), CFrame = CFrame.new(pos) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.12, radius * 0.86) * CFrame.Angles(0, math.rad(45), 0), Color = Color3.new(1, 1, 1):Lerp(color, 0.4), Material = Enum.Material.SmoothPlastic, Transparency = 1 }, m)
		tween(p, 0.5, { Transparency = 0 })
		table.insert(parts, { p = p, r = radius * 0.86, a = a, dir = -1, rune = true })
	end
	local t = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		if not m.Parent then
			conn:Disconnect()
			return
		end
		for _, q in parts do
			local a = q.a + t * 0.9 * q.dir
			q.p.CFrame = CFrame.new(pos) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.1, q.r) * (if q.rune then CFrame.Angles(0, math.rad(45), 0) else CFrame.identity)
		end
	end)
	task.delay(life, function()
		for _, q in parts do
			tween(q.p, 0.4, { Transparency = 1 })
		end
		Debris:AddItem(m, 0.5)
	end)
	return m
end

-- something thrown: a glowing orb with a trail that flies to a point, then bursts
function Fx.projectile(folder: Instance, from: Vector3, to: Vector3, color: Color3, size: number, time: number, onHit: (() -> ())?)
	local p = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * size, Position = from, Color = color, Material = Enum.Material.SmoothPlastic }, folder)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, size * 0.4, 0)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -size * 0.4, 0)
	a1.Parent = p
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	trail.LightEmission = 1
	trail.Lifetime = 0.35
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = p
	emitter(p, { Texture = "rbxasset://textures/particles/fire_main.dds", Color = ColorSequence.new(color), Rate = 60, Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(1, 3), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.8), NumberSequenceKeypoint.new(1, 0) }) })
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = 18
 l.Brightness=.7
	l.Parent = p
	local tw = tween(p, time, { Position = to }, Enum.EasingStyle.Linear)
	tw.Completed:Connect(function()
		Fx.flash(folder, to, color, size * 7, 0.5)
		Fx.burst(folder, to, color, 18, 9, 0.6)
		Fx.ring(folder, to, color, size * 5, 0.5)
		p:Destroy()
		if onHit then
			onHit()
		end
	end)
end

-- a slash: a thin crescent of light swept through the air
function Fx.slash(folder: Instance, cf: CFrame, color: Color3, length: number)
	local segs = 9
	for i = 1, segs do
		local a = math.rad(-70 + 140 * (i - 1) / (segs - 1))
		local p = part({ Size = Vector3.new(0.12, 0.35, length / segs * 1.6), CFrame = cf * CFrame.Angles(a, 0, 0) * CFrame.new(0, 0, -length * 0.5), Color = color, Material = Enum.Material.SmoothPlastic, Transparency = 1 }, folder)
		task.delay(i * 0.015, function()
			p.Transparency = 0.05
			tween(p, 0.35, { Transparency = 1, Size = Vector3.new(0.05, 0.1, length / segs * 2) })
		end)
		Debris:AddItem(p, 0.6)
	end
end

function Fx.smoke(folder: Instance, pos: Vector3, color: Color3)
	local holder = part({ Size = Vector3.one, Position = pos, Transparency = 1 }, folder)
	local pe = emitter(holder, { Texture = "rbxasset://textures/particles/smoke_main.dds", LightEmission = 0, Color = ColorSequence.new(color), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }), Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180) })
	pe:Emit(40)
	Debris:AddItem(holder, 2)
end

-- lightning: a zig-zag of neon from a to b that flickers out
function Fx.bolt(folder: Instance, a: Vector3, b: Vector3, color: Color3)
	local rng = Random.new()
	local steps = 10
	local prev = a
	for i = 1, steps do
		local k = i / steps
		local nextP = a:Lerp(b, k) + (if i < steps then rng:NextUnitVector() * (b - a).Magnitude * 0.05 else Vector3.zero)
		local mid = (prev + nextP) / 2
		local p = part({ Size = Vector3.new(0.5, 0.5, (nextP - prev).Magnitude), CFrame = CFrame.lookAt(mid, nextP), Color = color, Material = Enum.Material.Neon }, folder)
		tween(p, 0.68, { Transparency = 1, Size = Vector3.new(0.1, 0.1, (nextP - prev).Magnitude) })
		Debris:AddItem(p, 0.72)
		prev = nextP
	end
end

-- ── the set ─────────────────────────────────────────────────────────────────
-- (the Blender world kit, Hunter/WorldKit: a set piece with a WorldRole wears its mesh once the kit
-- is here, built on this client: client/KitDresser; WorldTurn turns it to face the street, a
-- WorldCover part is drawn by the mesh around it. With no kit the parts are the set, as ever.)
local function role(p: BasePart, name: string, turn: number?): BasePart
 if name:find("^facade_") or name:find("^windows_") or name=="roof_parapet" then return p end
 p:SetAttribute("WorldRole", name)
	if turn and turn ~= 0 then
		p:SetAttribute("WorldTurn", turn)
	end
	return p
end
local function covered(p: BasePart): BasePart
	p:SetAttribute("WorldCover", true)
	return p
end
local function group(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local FACADES = { "apartment", "brick", "office", "shops", "apartment", "brick" }
local WINDOWS = { office = "windows_office", apartment = "windows_apartment", brick = "windows_brick", shops = "windows_apartment" }

local function buildSet(folder: Instance, R6Rig: any, Looks: any)
	local rng = Random.new(4242)
	-- (the kit's looks drawn from their own dice, so the street stands where it always has)
	local kitRng = Random.new(77)
	part({ Size = Vector3.new(260, 1, 460), Position = at(0, -0.5, 110), Color = Color3.fromRGB(34, 36, 40), Material = Enum.Material.Asphalt }, folder)
	for _, side in { -1, 1 } do
		part({ Size = Vector3.new(14, 1.2, 460), Position = at(side * 19, 0, 110), Color = Color3.fromRGB(110, 110, 108), Material = Enum.Material.Concrete }, folder)
		-- (the face each building shows the street: east on the left, west on the right)
		local turn = side * 90
		for k = 0, 11 do
			local h = rng:NextInteger(30, 120)
			local w = rng:NextInteger(18, 26)
			local z = -40 + k * 26
			local c = at(side * (38 + w / 2 - 8), 0, z)
			local look = FACADES[kitRng:NextInteger(1, #FACADES)]
			local b = group("Building", folder)
			local mass = role(part({ Name = "Mass", Size = Vector3.new(w, h, 22), Position = c + Vector3.new(0, h / 2, 0), Color = Color3.fromRGB(rng:NextInteger(40, 70), rng:NextInteger(44, 72), rng:NextInteger(52, 84)), Material = Enum.Material.Concrete }, b), "facade_" .. look)
   local function trim(name,x,y,dz,sx,sy,sz,col,mat)
    return part({Name=name,Position=c+Vector3.new(-side*(w/2+x),y,dz),Size=Vector3.new(sx,sy,sz),Material=mat or Enum.Material.Concrete,Color=col},b)
   end
   local frame=Color3.fromRGB(37,48,62)
   local trimColor=if k%2==0 then Color3.fromRGB(175,95,71) else Color3.fromRGB(45,103,109)
   for _,dz in {-10.6,-5.3,0,5.3,10.6} do trim("Pier",.32,h/2,dz,.8,h,.55,frame) end
   trim("Shop fascia",1,7,0,2.4,1.4,22,trimColor)
   trim("Canopy light",2.1,6.32,0,.12,.1,21,Color3.fromRGB(255,195,120),Enum.Material.Neon)
   for _,dz in {-8,-2.6,2.6,8} do
    trim("Storefront",.42,3,dz,.16,5.7,4.7,Color3.fromRGB(74,101,122),Enum.Material.Glass)
    trim("Door rail",.54,2,dz,.16,.12,4.7,frame)
   end
			-- a band of windows on every floor, lit or dark, looking out over the street
			for f = 1, math.floor(h / 8) do
				local lit = rng:NextNumber() < 0.7
				local col = if lit then (if rng:NextNumber() < 0.75 then Color3.fromRGB(255, 214, 150) else Color3.fromRGB(150, 200, 255)) else Color3.fromRGB(26, 32, 44)
				local kind = if f == 1 and look ~= "office" then "windows_shop" else WINDOWS[look]
    if f>1 then
     for j=1,4 do
      local dz=(j-2.5)*5.3
      local bright=lit and (k+j+f)%3~=0
      trim("Window",.17,f*8-3,dz,.18,3.8,4.45,if bright then col:Lerp(frame,.26) else Color3.fromRGB(39,55,72),if bright then Enum.Material.SmoothPlastic else Enum.Material.Glass)
      trim("Mullion",.29,f*8-3,dz,.12,3.85,.13,frame)
     end
     trim("Lintel",.48,f*8-5.1,0,1,.28,22,frame)
    end
			end
			role(part({ Name = "Roof", Size = Vector3.new(w + 1, 1, 23), Position = c + Vector3.new(0, h + 0.5, 0), Color = Color3.fromRGB(58, 58, 62), Material = Enum.Material.Slate }, b), "roof_parapet")
			if rng:NextNumber() < 0.45 then
				local sign = role(part({ Name = "Sign", Size = Vector3.new(0.6, rng:NextInteger(10, 20), 2.4), Position = c + Vector3.new(-side * (w / 2 + 1.5), h * 0.45, 0), Color = ({ Color3.fromRGB(255, 70, 110), Color3.fromRGB(70, 200, 255), Color3.fromRGB(255, 190, 60), Color3.fromRGB(150, 110, 255) })[rng:NextInteger(1, 4)], Material = Enum.Material.SmoothPlastic }, b), "sign_blade", turn)
				local l = Instance.new("PointLight")
				l.Color = sign.Color
				l.Range = 14
				l.Parent = sign
			end
		end
		-- street lamps, their arms reaching over the road
		for k = 0, 8 do
			local base = at(side * 13, 0, -30 + k * 26)
			local lamp = group("Lamp", folder)
			role(part({ Name = "Pole", Size = Vector3.new(0.5, 15, 0.5), Position = base + Vector3.new(0, 7.5, 0), Color = Color3.fromRGB(30, 30, 34), Material = Enum.Material.Metal }, lamp), "lamp_street", turn)
			covered(part({Name="LampArm",Size=Vector3.new(2,.25,.3),Position=base+Vector3.new(-side*.91,14.95,0),Color=Color3.fromRGB(34,40,47)},lamp))
   local head = covered(part({ Name = "Lamp", Size = Vector3.new(1.4, 0.4, 2), Position = base + Vector3.new(-side * 1.6, 15, 0), Color = Color3.fromRGB(255, 232, 190), Material = Enum.Material.SmoothPlastic }, lamp))
			local l = Instance.new("SpotLight")
			l.Face = Enum.NormalId.Bottom
			l.Range = 30
			l.Angle = 110
			l.Brightness = .48
			l.Color = Color3.fromRGB(255, 220, 170)
			l.Parent = head
		end
	end
	for z = -40, 260, 12 do
		part({ Size = Vector3.new(0.5, 0.05, 6), Position = at(0, 0.02, z), Color = Color3.fromRGB(220, 200, 110), Material = Enum.Material.SmoothPlastic, Transparency = 0.4 }, folder)
	end
	-- the cordon, the police cars and their light bars
	local bars = {}
	local cordon = group("Cordon", folder)
 for k=-5,5 do
  if math.abs(k)<4 then continue end
		role(part({ Name = "Barrier", Size = Vector3.new(3.4, 2, 0.4), Position = at(k * 3.6, 1.6, 126), Color = if k % 2 == 0 then Color3.fromRGB(240, 130, 30) else Color3.fromRGB(240, 240, 240) }, cordon), "barrier_panel")
	end
 -- Leave the central approach open for the party.
	for _, c in { CARS[1], CARS[2] } do
		local body = CFrame.new(at(c.x, 0, c.z)) * CFrame.Angles(0, math.rad(c.turn), 0)
		local car = group("PoliceCar", folder)
		role(part({ Name = "Body", Size = Vector3.new(6.4, 2.4, 13), CFrame = body * CFrame.new(0, 2, 0), Color = Color3.fromRGB(236, 236, 236) }, car), "car_police")
		covered(part({ Name = "Stripe", Size = Vector3.new(6.5, 0.8, 7), CFrame = body * CFrame.new(0, 2.2, 0), Color = Color3.fromRGB(20, 40, 110) }, car))
		covered(part({ Name = "Cabin", Size = Vector3.new(5.8, 2, 7), CFrame = body * CFrame.new(0, 4.1, 0.6), Color = Color3.fromRGB(30, 40, 50), Material = Enum.Material.Glass, Transparency = 0.2 }, car))
		for _, wx in { -2.9, 2.9 } do
			for _, wz in { -4, 4 } do
				role(part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.4, 2.4), CFrame = body * CFrame.new(wx, 1.2, wz), Color = Color3.fromRGB(20, 20, 22) }, car), "wheel")
			end
		end
		-- (the light bar flashes: it stays a part, over the mesh's own beacons)
		for j, col in { Color3.fromRGB(255, 40, 40), Color3.fromRGB(40, 90, 255) } do
			local b = part({ Name = "Beacon", Size = Vector3.new(1.6, 0.5, 0.9), CFrame = body * CFrame.new(j * 2 - 3, 5.3, 0.6), Color = col, Material = Enum.Material.SmoothPlastic }, car)
			local l = Instance.new("PointLight")
			l.Color = col
			l.Range = 22
   l.Brightness=.5
			l.Parent = b
			table.insert(bars, b)
		end
	end
	-- what the break threw up round the Gate: broken road, and jersey barriers pushed aside
	local debris = group("Rubble", folder)
	for k = 1, 8 do
		local x = (if k % 2 == 0 then 1 else -1) * kitRng:NextNumber(13, 20)
		local s = kitRng:NextNumber(2, 4.2)
		role(part({ Name = "Rubble", Size = Vector3.new(s * 1.3, s * 0.7, s), CFrame = CFrame.new(at(x, s * 0.3, GATE_Z + kitRng:NextNumber(-8, 8))) * CFrame.Angles(kitRng:NextNumber(-0.3, 0.3), kitRng:NextNumber(0, 6.28), kitRng:NextNumber(-0.3, 0.3)), Color = Color3.fromRGB(78, 78, 80), Material = Enum.Material.Concrete }, debris), "rubble_chunk")
	end
	for _, x in { -23, 23 } do
		role(part({ Name = "Jersey", Size = Vector3.new(8, 2.6, 2), CFrame = CFrame.new(at(x, 1.3, 124)) * CFrame.Angles(0, math.rad(if x < 0 then 12 else -12), 0), Color = Color3.fromRGB(196, 194, 188), Material = Enum.Material.Concrete }, cordon), "barrier_jersey")
	end
	-- the Association's van (it drives in: a Model so it moves as one). Its box stands for the van;
	-- with the kit, the van mesh is drawn from the body inside it (a car's proportions) and the
	-- box and its trim hide
	local van = Instance.new("Model")
	van.Name = "Van"
	local vroot = covered(part({ Name = "Box", Size = Vector3.new(7, 7, 16), CFrame = CFrame.new(at(0, 4, 0)), Color = Color3.fromRGB(240, 242, 246) }, van))
	role(part({ Name = "Body", Size = Vector3.new(6.9, 3.4, 15.9), CFrame = CFrame.new(at(0, 2.2, 0)), Color = Color3.fromRGB(240, 242, 246) }, van), "car_van")
	covered(part({ Name = "Stripe", Size = Vector3.new(7.1, 1.2, 16.1), CFrame = CFrame.new(at(0, 3.2, 0)), Color = Color3.fromRGB(28, 70, 160) }, van))
	covered(part({ Name = "Windscreen", Size = Vector3.new(6.6, 2.4, 0.2), CFrame = CFrame.new(at(0, 5.2, -8.05)), Color = Color3.fromRGB(30, 40, 50), Material = Enum.Material.Glass }, van))
	for _, x in { -2.6, 2.6 } do
		covered(part({ Name = "Headlight", Size = Vector3.new(1.2, 0.6, 0.2), CFrame = CFrame.new(at(x, 2.6, -8.05)), Color = Color3.fromRGB(255, 250, 220), Material = Enum.Material.SmoothPlastic }, van))
	end
	for _, wx in { -3.2, 3.2 } do
		for _, wz in { -5, 5 } do
			role(part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.4, 2.4), CFrame = CFrame.new(at(wx, 1.2, wz)), Color = Color3.fromRGB(20, 20, 22) }, van), "wheel")
		end
	end
	van.PrimaryPart = vroot
	van.Parent = folder
	-- people at the tape (and the ones who'll run past the camera)
	local function person(seed: number, still: boolean): Model
		local r = Random.new(seed)
		-- (a side character: their own face, the named people's clothes, mixed: Hunter/Wardrobe)
		local look = if Looks.forPerson
			then (Looks.forPerson("opening:" .. seed, nil, { civilian = true, crowd = true, mixed = true }))
			else Looks.random(function(a, b)
				return r:NextInteger(a, b)
			end, { civilian = true })
		local m = R6Rig.build(look, { name = "Civilian", npc = true, civilian = true })
		-- someone standing still is anchored whole; a runner only at the root (its limbs swing)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and (still or d.Name == "HumanoidRootPart") then
				d.Anchored = true
			end
		end
		return m
	end
	local crowd = {}
	local stood = {}
	for k = 1, 8 do
		local m = person(100 + k, true)
		-- (on the pavement: in front of the right-hand police car, behind the left-hand one, where
		-- no car stands or drives, clear of the runners' lanes and of each other)
		local x, z = 0, 0
		for _ = 1, 40 do
			if k % 2 == 0 then
				x, z = rng:NextNumber(12.5, 22), rng:NextNumber(84, 95)
			else
				x, z = -rng:NextNumber(12.5, 22), rng:NextNumber(113, 121)
			end
			local apart = true
			for _, o in stood do
				if (Vector2.new(x, z) - o).Magnitude < 2.6 then
					apart = false
				end
			end
			if apart and clearOfCars(x, z, 1.5) and math.abs(x) > RUN_LANE + 2.5 then
				break
			end
		end
		table.insert(stood, Vector2.new(x, z))
		m:PivotTo(CFrame.lookAt(at(x, 3, z), at(0, 3, GATE_Z)))
		local arm = m:FindFirstChild("Right Arm") :: BasePart?
		if arm and k % 3 ~= 0 then
			R6Rig.shell(m, arm, "Phone", Vector3.new(0.5, 0.9, 0.12), CFrame.new(0, -1.1, -0.4), Color3.fromRGB(20, 20, 24), Enum.Material.Glass)
		end
		m.Parent = folder
		table.insert(crowd, m)
	end
	local runners = {}
	for k = 1, 9 do
		local m = person(300 + k, false)
		m.Parent = folder
		-- (down the middle of the road, from in front of the cordon: never where a car is)
		table.insert(runners, { model = m, x = rng:NextNumber(-RUN_LANE, RUN_LANE), z0 = GATE_Z - 28 - rng:NextNumber() * 18, speed = rng:NextNumber(15, 21), delay = rng:NextNumber(0, 1.4) })
	end
	return bars, crowd, runners, van
end

local function loopAnim(model: Model, R6Rig: any, which: string, speed: number?): AnimationTrack?
	local hum = model:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = R6Rig.ANIMS[which] or R6Rig.ANIMS.idle
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	if ok and track then
		track.Looped = true
		track:Play(0.1)
		track:AdjustSpeed(speed or 1)
		return track
	end
	return nil
end

-- swing an arm: the shoulder's C0 turned forward and back (works with or without an animation)
local function swingArm(model: Model, side: string, up: number, hold: number, down: number?)
	local torso = model:FindFirstChild("Torso")
	local joint = torso and torso:FindFirstChild(side .. " Shoulder") :: Motor6D?
	if not joint then
		return
	end
	local base = joint.C0
	local sign = if side == "Right" then 1 else -1
	tween(joint, up, { C0 = base * CFrame.Angles(0, 0, math.rad(150) * sign) }, Enum.EasingStyle.Back)
	task.delay(up + hold, function()
		tween(joint, down or 0.18, { C0 = base * CFrame.Angles(0, 0, math.rad(-20) * sign) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay((down or 0.18) + 0.4, function()
			tween(joint, 0.4, { C0 = base })
		end)
	end)
end

local function letterbox(gui: ScreenGui): (Frame, Frame)
	local top = Instance.new("Frame")
	top.BackgroundColor3 = Color3.new(0, 0, 0)
	top.BorderSizePixel = 0
	top.Size = UDim2.fromScale(1, 0.11)
	top.ZIndex = 2
	top.Parent = gui
	local bottom = top:Clone()
	bottom.AnchorPoint = Vector2.new(0, 1)
	bottom.Position = UDim2.fromScale(0, 1)
	bottom.Parent = gui
	return top, bottom
end

local function ease(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

function OpeningCutscene.play(pref: string?, cancelled: (() -> boolean)?, reveal: (() -> ())?)
    local short=pref=="short"
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local shared = ReplicatedStorage:WaitForChild("LifeSim", 20)
	local hunter = shared and shared:WaitForChild("Hunter", 10)
	if not hunter then
		return
	end
	local R6Rig = require(hunter:WaitForChild("R6Rig"))
	local Looks = require(hunter:WaitForChild("Looks"))
	local okM, Monsters = pcall(require, hunter:WaitForChild("Monsters", 5))
	local okA, MonsterAnim = pcall(require, script.Parent:WaitForChild("MonsterAnim", 5))
	local hairCache = ReplicatedStorage:FindFirstChild("HunterHairCache")
	local camera = Workspace.CurrentCamera
	while not camera do
		task.wait()
		camera = Workspace.CurrentCamera
	end

	-- night, fog, bloom, and a grade that can flash red
	local oldView,oldType,oldFov=camera.CFrame,camera.CameraType,camera.FieldOfView
 local saved = { ExposureCompensation=Lighting.ExposureCompensation, ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart, FogColor = Lighting.FogColor }
 Lighting.ClockTime=18.65
 Lighting.ExposureCompensation=-.24
 Lighting.Brightness = 1.2
 Lighting.Ambient=Color3.fromRGB(84,91,113)
 Lighting.OutdoorAmbient=Color3.fromRGB(99,113,133)
	Lighting.FogStart = 140
	Lighting.FogEnd = 760
	Lighting.FogColor = Color3.fromRGB(14, 18, 34)
	local bloom = Instance.new("BloomEffect")
 bloom.Intensity=.10
 bloom.Name="OpeningBloom"
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "OpeningGrade"
 grade.Saturation=-.08
 grade.Contrast=.085
 grade.TintColor=Color3.fromRGB(209,231,255)
	grade.Parent = Lighting

	local folder = Instance.new("Folder")
	folder.Name = "OpeningCutscene"
	-- (built on this client: client/KitDresser dresses it the plain way, as the kit arrives)
	folder:SetAttribute("ClientScene", true)
	folder.Parent = Workspace
	local bars, _crowd, runners, van = buildSet(folder, R6Rig, Looks)
	local waiting = Instance.new("Folder")
	for _, model in _crowd do model.Parent = waiting end
	for _, r in runners do r.model.Parent = waiting end
	local gateC = at(0,11.5,GATE_Z)
local gate = GateVfx.new(folder,CFrame.new(gateC),11.5,{rank=4})
local skyC=gateC+Vector3.new(0,39,14)
 -- Only the street Gate exists.

	-- (sound) every sound cue is guarded like the rest; the loops it starts (hums, sirens, the
	-- crowd) are kept here and faded out when the opening ends or is skipped
	local loops = {}
	local function snd(fn: () -> any?): any?
		if not folder.Parent or not WorldSfx then
			return nil
		end
		local ok, h = pcall(fn)
		if ok and type(h) == "table" and h.stop then
			table.insert(loops, h)
			return h
		end
		return nil
	end
	local function ui(name: string, opts: any?)
		if UiSounds then
			local mix=table.clone(opts or {})
   mix.volume=.16
   pcall(UiSounds.play, name, mix)
		end
	end
	snd(function()
		WorldSfx.start()
		return nil
	end)
	-- the night over the city, and the Gate in the clouds humming far above
	local nightWind = snd(function()
		return WorldSfx.play("nightWind")
	end)
	local skyHum = snd(function()
		return WorldSfx.gate("hum", skyC, { rank = 6, near = 160, far = 1000, volume = 1.4 })
	end)
	local streetHum, sirens, crowdLoop, march = nil, {}, nil, nil
	-- (music) the opening's own track under everything (Config.music.places.opening), from the
	-- first frame; it fades out with the opening, and the title screen's own track takes over
	local music: Sound? = nil
	pcall(function()
		local okC, Cfg = pcall(require, shared:WaitForChild("Config", 5))
		local m = if okC and type(Cfg) == "table" then Cfg.music else nil
		if type(m) ~= "table" or m.enabled == false then
			return
		end
		local list = m.moods and m.moods[(m.places and m.places.opening) or "hero"]
		if type(list) ~= "table" or #list == 0 then
			return
		end
		local s = Instance.new("Sound")
		s.Name = "OpeningMusic"
		s.SoundId = "rbxassetid://" .. tostring(list[math.random(1, #list)])
		s.Volume = 0
		s.Looped = true
		s.Parent = game:GetService("SoundService")

		music = s
	end)

	-- the party, in their class presets, standing out of shot until they walk up
	local party = {}
	for i, p in PARTY do
		-- each in their class's A-rank outfit, with its accessories (the look is the fallback)
		local look = Looks.applyPreset(Looks.DEFAULT, p.preset)
		local def = Looks.find("PRESETS", p.preset)
		if def then
			look.accessories = def.acc
			look = Looks.clean(look)
		else
			for k, v in p.look do
				look[k] = v
			end
			look = Looks.clean(look)
		end
		local hair = nil
		if hairCache then
			local h = hairCache:FindFirstChild(tostring(look.hair))
			hair = h and h:Clone()
		end
		local ok, m = pcall(R6Rig.build, look, { name = p.class, hair = hair, weapon = p.weapon, rank = 4 + (i % 3) })
		if ok and m then
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
			root.Anchored = true
			m:PivotTo(CFrame.new(at(p.x, 3, LINE_Z + p.z - 40)))
			m.Parent = waiting
			table.insert(party, { def = p, model = m, root = root, inside = false, walk = nil, idle = nil })
		end
	end

	-- the monster that tries to get out
	local brute, bruteRig = nil, nil
	if okM and Monsters then
		local ok, m = pcall(Monsters.build, "warlord")
		if ok and m then
			-- the root is anchored; the limbs hang on their joints so MonsterAnim can move them
			(m.PrimaryPart :: BasePart).Anchored = true
			m:PivotTo(CFrame.new(at(0, -60, GATE_Z)))
			m.Parent = folder
			brute = m
			if okA and MonsterAnim then
				bruteRig = MonsterAnim.rig(m)
			end
		end
	end

	-- the screen
	local gui = Instance.new("ScreenGui")
	gui.Name = "OpeningCutsceneGui"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 100
	gui.ResetOnSpawn = false
	gui.Parent = playerGui
	local fade = Instance.new("Frame")
	fade.Size = UDim2.fromScale(1, 1)
	fade.BackgroundColor3 = Color3.new(0, 0, 0)
	fade.BorderSizePixel = 0
	fade.ZIndex = 8
	fade.Parent = gui
	letterbox(gui)
	local caption = Instance.new("TextLabel")
	caption.AnchorPoint = Vector2.new(0.5, 1)
 caption.Position=UDim2.fromScale(.5,.972)
 caption.Size=UDim2.fromScale(.86,.06)
	caption.BackgroundTransparency = 1
	caption.TextColor3 = Color3.fromRGB(230, 236, 255)
	caption.TextStrokeTransparency = 0.5
	caption.Font = Enum.Font.GothamMedium
	caption.TextScaled = true
	caption.Text = ""
	caption.TextTransparency = 1
	caption.ZIndex = 3
 caption.Parent=gui
 local cap=Instance.new("UITextSizeConstraint",caption)
 cap.MaxTextSize=24
	-- the class card (slides in from the left for each Hunter's moment)
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0, 0.5)
	card.Position = UDim2.new(-0.5, 0, 0.5, 0)
 card.Size=UDim2.fromScale(.245,.112)
	card.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
	card.BackgroundTransparency = 0.25
	card.BorderSizePixel = 0
	card.ZIndex = 4
	card.Parent = gui
	local cardBar = Instance.new("Frame")
	cardBar.Size = UDim2.new(0, 6, 1, 0)
	cardBar.BorderSizePixel = 0
	cardBar.ZIndex = 5
	cardBar.Parent = card
	local cardTitle = Instance.new("TextLabel")
	cardTitle.Position = UDim2.new(0, 22, 0.08, 0)
	cardTitle.Size = UDim2.new(1, -30, 0.5, 0)
	cardTitle.BackgroundTransparency = 1
	cardTitle.Font = Enum.Font.GothamBlack
	cardTitle.TextScaled = true
	cardTitle.TextXAlignment = Enum.TextXAlignment.Left
	cardTitle.TextColor3 = Color3.new(1, 1, 1)
	cardTitle.ZIndex = 5
	cardTitle.Parent = card
	local cardLine = cardTitle:Clone()
	cardLine.Position = UDim2.new(0, 22, 0.58, 0)
	cardLine.Size = UDim2.new(1, -30, 0.3, 0)
	cardLine.Font = Enum.Font.GothamMedium
	cardLine.TextColor3 = Color3.fromRGB(210, 216, 230)
	cardLine.Parent = card
	local function showCard(p: any)
		ui("card")
		cardBar.BackgroundColor3 = p.color
		cardTitle.Text = p.class
		cardTitle.TextColor3 = Color3.new(1, 1, 1):Lerp(p.color, 0.45)
		cardLine.Text = p.line
		card.Position = UDim2.new(-0.5, 0, 0.5, 0)
  tween(card,.24,{Position=UDim2.fromScale(.045,.72)},Enum.EasingStyle.Quart)
  local currentTitle=p.class
  task.delay(1.26,function()
   if not card.Parent or cardTitle.Text~=currentTitle then return end
			tween(card, 0.3, { Position = UDim2.new(-0.5, 0, 0.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
	end
	local skip = Instance.new("TextButton")
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.new(1, -16, 0, 16)
	skip.Size = UDim2.fromOffset(174, 48)
	skip.BackgroundColor3 = Color3.fromRGB(16, 86, 100)
	skip.BackgroundTransparency = 0
	skip.TextColor3 = Color3.fromRGB(220, 226, 240)
	skip.Font = Enum.Font.GothamBold
	skip.TextSize = 15
 skip.Text="SKIP INTRO  >"
	skip.ZIndex = 100
	skip:SetAttribute("UiSound", "close") -- (sound: client/UiSounds clicks every button)
	skip.Parent = gui
	Instance.new("UICorner").Parent = skip
	-- the title: one label a letter, so they can drop in one by one. Set like a word: each
	-- letter's box as wide as its glyph, one TextSize for all (the most the title's box takes),
	-- the same room between every two (not one letter per equal cell, where an I floated in
	-- space and a wide N or G came out smaller than the rest)
	local titleHolder = Instance.new("Frame")
	titleHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	titleHolder.Position = UDim2.fromScale(0.5, 0.45)
	titleHolder.Size = UDim2.fromScale(0.8, 0.16)
	titleHolder.BackgroundTransparency = 1
	titleHolder.ZIndex = 9
	titleHolder.Parent = gui
	local letters = {}
	local word = "BITLEVELING"
	local TITLE_TRACK = 0.06 -- the room between two letters, in ems
	-- each letter's advance in ems: TextService at one size, or (a stand-in that doesn't tell an
	-- I from an N, or none at all) the font's own proportions
	local GLYPH_EM = { B = 0.77, I = 0.35, T = 0.65, L = 0.62, E = 0.67, V = 0.79, N = 0.8, G = 0.77 }
	local advance = {}
	do
		local measured, got, lo, hi = {}, 0, math.huge, 0
		for i = 1, #word do
			local ok, size = pcall(function()
				return game:GetService("TextService"):GetTextSize(string.sub(word, i, i), 100, Enum.Font.GothamBlack, Vector2.new(10000, 10000))
			end)
			if ok and typeof(size) == "Vector2" and size.X > 0 then
				measured[i] = size.X / 100
				got += 1
				lo, hi = math.min(lo, measured[i]), math.max(hi, measured[i])
			end
		end
		local real = got == #word and hi > lo * 1.3
		for i = 1, #word do
			advance[i] = if real then measured[i] else (GLYPH_EM[string.sub(word, i, i)] or 0.7)
		end
	end
	-- where each letter sits across the title's box (a fraction of it), laid out for its size now
	local letterX = {}
	local function layoutTitle()
		local okBox, box = pcall(function()
			return titleHolder.AbsoluteSize
		end)
		if not okBox or typeof(box) ~= "Vector2" or box.X < 1 or box.Y < 1 then
			-- (not on a screen yet: the box a 1280 x 720 screen would give it)
			box = Vector2.new(1024, 115)
		end
		-- (AbsoluteSize is on screen, after any UIScale above; TextSize is before it)
		local k = 1
		pcall(function()
			local a: Instance? = titleHolder
			while a and a:IsA("GuiObject") do
				local u = a:FindFirstChildOfClass("UIScale")
				if u then
					k *= u.Scale
				end
				a = a.Parent
			end
		end)
		if k <= 0 then
			k = 1
		end
		local ems = TITLE_TRACK * (#word - 1)
		for _, a in advance do
			ems += a
		end
		local size = math.max(1, math.floor(math.min(box.Y, box.X / ems, 100 * k) / k))
		local em = size * k -- (an em on screen)
		local x = (box.X - ems * em) / 2
		for i, l in letters do
			letterX[i] = (x + advance[i] * em / 2) / box.X
			l.TextSize = size
			-- (each box is wider than its letter, centred on it: Roblox drops a label's text when the
			-- box is too narrow for the glyph, and a T or a V reaches past its own advance)
			l.Size = UDim2.fromScale((advance[i] + 0.9) * em / box.X, 1)
			l.Position = UDim2.fromScale(letterX[i], l.Position.Y.Scale)
			x += (advance[i] + TITLE_TRACK) * em
		end
	end
	for i = 1, #word do
		local l = Instance.new("TextLabel")
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Size = UDim2.fromScale(1 / #word, 1)
		l.Position = UDim2.fromScale((i - 0.5) / #word, -0.6)
		l.BackgroundTransparency = 1
		l.Text = string.sub(word, i, i)
		l.Font = Enum.Font.GothamBlack
		l.TextSize = 14
		l.TextColor3 = Color3.fromRGB(160, 210, 255)
		l.TextStrokeColor3 = Color3.fromRGB(40, 90, 200)
		l.TextStrokeTransparency = 0.3
		l.TextTransparency = 1
		l.ZIndex = 9
		l.Parent = titleHolder
		table.insert(letters, l)
	end
	layoutTitle()
	local sub = Instance.new("TextLabel")
	sub.AnchorPoint = Vector2.new(0.5, 0.5)
	sub.Position = UDim2.fromScale(0.5, 0.58)
	sub.Size = UDim2.fromScale(0.6, 0.05)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.GothamMedium
	sub.TextScaled = true
 sub.Text = ""
	sub.TextColor3 = Color3.fromRGB(200, 210, 230)
	sub.TextTransparency = 1
	sub.ZIndex = 9
	sub.Parent = gui

	local done = false
	skip.Activated:Connect(function()
		done = true
	end)
    local loaded=false
    camera.CameraType=Enum.CameraType.Scriptable
    camera.CFrame=CFrame.lookAt(at(-10,22,54),skyC:Lerp(gateC,.38))
    task.spawn(function()
        local dresser=require(script.Parent.KitDresser)
        local library=require(hunter:WaitForChild("TailoredMeshes"))
        library.start()
        local deadline=os.clock()+4
        repeat task.wait(.06) until library.ready.Drape or os.clock()>deadline or done
        for _,hero in party do
            if not folder.Parent then return end
            pcall(dresser.dress,hero.model,"model","scene")
            for _,light in hero.model:GetDescendants() do
                if light:IsA("Light") then light.Brightness=math.min(.13,light.Brightness) light.Range=math.min(7,light.Range) end
            end
        end
        local batch={}
        if music then table.insert(batch,music) end
        for _,root in {folder,waiting} do
            for _,v in root:GetDescendants() do
                if v:IsA("MeshPart") or v:IsA("Decal") or v:IsA("SpecialMesh") or v:IsA("SurfaceAppearance") or v:IsA("Animation") or v:IsA("Sound") or v:IsA("ParticleEmitter") or v:IsA("Beam") then
                    table.insert(batch,v)
                end
            end
        end
        pcall(function() game:GetService("ContentProvider"):PreloadAsync(batch) end)
        loaded=true
    end)
    local limit=os.clock()+9
    repeat task.wait() until done or loaded or (cancelled and cancelled()) or os.clock()>limit
    if not loaded or (cancelled and cancelled()) then done=true end
    if not done then
        for i=1,5 do RunService.RenderStepped:Wait() end
        if reveal then reveal() end
        if music and music.IsLoaded then
            music:Play()
            tween(music,1.8,{Volume=.075*(player:GetAttribute("IntroMusic") or .6)})
        end
        tween(fade,.74,{BackgroundTransparency=1})
    end

	-- models gliding somewhere over time (stepped by the main loop below)
	local movers = {}
	local tNow = 0
	local function move(model: Model, goal: CFrame, dur: number, style: string?)
		table.insert(movers, { model = model, from = model:GetPivot(), to = goal, t0 = tNow, dur = dur, style = style or "out" })
	end
	local function stepMovers()
		for i = #movers, 1, -1 do
			local mv = movers[i]
			local k = math.clamp((tNow - mv.t0) / mv.dur, 0, 1)
			local e = if mv.style == "in" then k * k * k elseif mv.style == "linear" then k else 1 - (1 - k) ^ 3
			if mv.model.Parent then
				mv.model:PivotTo(mv.from:Lerp(mv.to, e))
			end
			if k >= 1 then
				table.remove(movers, i)
			end
		end
	end

	-- ── the cues: things that happen once, at a time ──
    local shake=0
    local carry={
        RANGER={Left={26,-10,-14}}, FIGHTER={Right={36,-22,9}},
        MAGE={Right={10,0,9}}, TANKER={Left={17,-36,-12}},
        HEALER={Right={20,0,12}}, ASSASSIN={Left={9,0,-12},Right={9,0,12}}
    }
    local poseConn=RunService.PreSimulation:Connect(function()
        for _,hero in party do
            if hero.model.Parent~=folder then continue end
            local torso=hero.model:FindFirstChild("Torso")
            if not torso then continue end
            for side,angles in carry[hero.def.class] or {} do
                local joint=torso:FindFirstChild(side.." Shoulder")
                if not joint then continue end
                local elapsed=tNow-(hero.aimStart or -10)
                local aim=math.clamp(math.min(elapsed/.38,(1.48-elapsed)/.45),0,1)
                local weight=if tNow<19 or hero.entering then 1 else math.max(aim,math.clamp((19.35-tNow)/.35,0,1))
                if weight>0 then
                    local rot=joint.C0.Rotation
                    local pose=CFrame.fromOrientation(math.rad(angles[1]+aim*42),math.rad(angles[2]),math.rad(angles[3]))
                    joint.Transform=joint.Transform:Lerp(rot:Inverse()*pose*rot,weight)
                end
            end
        end
    end)
	local function cue(fn: () -> ())
		local ok, err = pcall(fn)
		if not ok then
			warn("[BitLeveling] opening cue failed: " .. tostring(err))
		end
	end
	local function heroAt(i: number): any
		return party[i]
	end
	local function handOf(m: any): Vector3
		local arm = m.model:FindFirstChild("Right Arm") :: BasePart?
		return if arm then (arm.CFrame * CFrame.new(0, -1.2, 0)).Position else m.root.CFrame.Position
	end
	local cues = {
		-- the sky splits: the high Gate opens with lightning and meteors
		{ 0.6, function()
			
			snd(function()
    -- distant rumble before the street opens
    return WorldSfx.gate("open", skyC, { rank = 6, near = 200, far = 1100, volume = 1.3 })
			end)
		end },
		{ 1.4, function()
			Fx.bolt(folder, skyC + Vector3.new(-40, 20, 0), skyC + Vector3.new(-10, -40, -20), Color3.fromRGB(180, 210, 255))
   Lighting.Brightness=1.95
			tween(Lighting, 0.4, { Brightness = 1.2 })
			snd(function()
				return WorldSfx.play("lightning", skyC + Vector3.new(-25, -10, -10), { far = 1500 })
			end)
			snd(function()
				return WorldSfx.play("thunder", skyC + Vector3.new(-25, -10, -10))
			end)
		end },
		{ 2.3, function()
			for k = 1, 5 do
				task.delay(k * 0.35, function()
					local from = skyC + Vector3.new(math.random(-60, 60), math.random(-10, 10), math.random(-20, 20))
					local to = at(math.random(-120, 120), 0, math.random(200, 400))
					snd(function()
						return WorldSfx.play("meteor", from, { pitch = 0.9 + k * 0.05 })
					end)
					Fx.projectile(folder, from, to, Color3.fromRGB(120, 180, 255), 2.4, 1.4, function()
						snd(function()
							return WorldSfx.play("meteorImpact", to)
						end)
					end)
				end)
			end
		end },
		{ 3.6, function()
			Fx.bolt(folder, skyC + Vector3.new(30, 25, 0), skyC + Vector3.new(60, -60, -10), Color3.fromRGB(200, 220, 255))
   Lighting.Brightness=1.95
			tween(Lighting, 0.4, { Brightness = 1.2 })
			shake = 0.5
			snd(function()
				return WorldSfx.play("lightning", skyC + Vector3.new(45, -20, -5), { far = 1500, pitch = 0.95 })
			end)
			snd(function()
				return WorldSfx.play("thunder", skyC + Vector3.new(45, -20, -5), { pitch = 0.92 })
			end)
		end },
		-- a Gate opens in the street
		{ 6.2, function()
			gate:open(1.4)
			Fx.ring(folder, at(0, 0.3, GATE_Z), Color3.fromRGB(120, 190, 255), 50, 1.2)
			Fx.flash(folder, gateC, Color3.fromRGB(190, 225, 255), 30, 0.8)
			shake = 1.2
			-- (sound) the cut to the street: the sky's sounds go, the street Gate tears open and hums
			for _, h in { skyHum, nightWind } do
				if h then
					pcall(h.stop, h, 0.6)
				end
			end
			snd(function()
				return WorldSfx.gate("open", gateC, { rank = 4, near = 40, far = 420, volume = 1.2 })
			end)
			snd(function()
				return WorldSfx.play("debris", at(0, 0.3, GATE_Z - 6), { volume = 1.2 })
			end)
			streetHum = snd(function()
				return WorldSfx.gate("hum", gateC, { rank = 4, near = 26, far = 320 })
			end)
			-- the asphalt cracks, glowing
			local rng = Random.new(7)
			for _ = 1, 16 do
				local a = rng:NextNumber(0, math.pi * 2)
				local len = rng:NextNumber(6, 18)
				local mid = at(math.cos(a) * len * 0.6, 0.06, GATE_Z + math.sin(a) * len * 0.6)
				local crack = part({ Size = Vector3.new(rng:NextNumber(0.3, 0.8), 0.06, len), CFrame = CFrame.lookAt(mid, at(0, 0.06, GATE_Z)), Color = Color3.fromRGB(110, 180, 255), Material = Enum.Material.SmoothPlastic, Transparency = 1 }, folder)
				tween(crack, 0.3, { Transparency = 0.15 })
			end
		end },
		{ 6.9, function()
            if short then return end
            for _, model in _crowd do model.Parent = folder end
			for _, r in runners do
				r.go = true
			end

		end },
        {12.15,function()
            for _,m in party do
                local foot=at(m.def.x,.12,LINE_Z-40+m.def.z)
                for j=1,7 do
                    local d=Vector3.new(math.cos(j*2.4),0,math.sin(j*2.4))
                    local spark=part({Size=Vector3.new(.07,.55,.07),Position=foot+d*2,Color=m.def.color,Material=Enum.Material.Neon},folder)
                    tween(spark,.91,{Position=foot+d*.65+Vector3.new(0,j*.57,0),Transparency=.75})
                    Debris:AddItem(spark,.96)
                end
            end
        end},
        {13.26,function()
            local ice=Color3.fromRGB(155,226,255)
            local hub=at(0,10,LINE_Z-41)
            Fx.bolt(folder,hub+Vector3.new(-5,40,1),hub,ice)
            for _,m in party do
                local foot=at(m.def.x,.12,LINE_Z-40+m.def.z)
                Fx.bolt(folder,hub,foot,ice)
                local column=part({Shape=Enum.PartType.Cylinder,Size=Vector3.new(11,4,4),CFrame=CFrame.new(foot+Vector3.new(0,5.5,0))*CFrame.Angles(0,0,math.pi/2),Material=Enum.Material.Neon,Color=ice,Transparency=.08},folder)
                tween(column,1.05,{Size=Vector3.new(14,.05,.05),Transparency=1})
                Debris:AddItem(column,1.1)
                Fx.ring(folder,foot,m.def.color,3.8,.65,.08)
                Fx.burst(folder,foot+Vector3.yAxis,m.def.color,6,4,.58)
                m.model:PivotTo(CFrame.lookAt(foot+Vector3.new(0,2.88,0),foot+Vector3.new(0,2.88,1)))
                m.model.Parent=folder
            end
            Fx.flash(folder,hub,ice,7,.54)
            shake=.32
            snd(function() return WorldSfx.play("thunder",hub,{volume=.38}) end)
        end},
		{ 14.8, function()
			for _, m in party do
				m.model.Parent = folder
				m.walk = loopAnim(m.model, R6Rig, "walk", 0.8)
				m.walking = true
			end
			-- (sound) six Hunters' footsteps, and the sirens step back for their moments
			for _,model in _crowd do model.Parent=waiting end
   for _,hero in party do
    for _,light in hero.model:GetDescendants() do
     if light:IsA("Light") then light.Brightness=math.min(.2,light.Brightness) end
    end
   end
   local lead = heroAt(1)
			march = snd(function()
				return WorldSfx.play("march", if lead then lead.root else at(0, 3, LINE_Z - 20))
			end)
			for _, h in sirens do
				pcall(h.setVolume,h,.18)
			end
		end },
		{ 19.0, function()
			for _, m in party do
				m.walking = false
				if m.walk then
					m.walk:Stop(0.3)
				end
				m.idle = loopAnim(m.model, R6Rig, "idle", 1)
			end
			if march then
				pcall(march.stop, march, 0.3)
			end
		end },
		-- the Tanker: a shield slam
		{ 19.3, function()
			local h = heroAt(1)
			if h then
				showCard(h.def)
				swingArm(h.model, "Left", 0.25, 0.25, 0.12)
				snd(function()
					return WorldSfx.weapon("shield", "draw", h.root)
				end)
				task.delay(0.6, function()
					Fx.ring(folder, h.root.CFrame.Position - Vector3.new(0, 2.8, 0), h.def.color, 18, 0.7, 0.5)
					Fx.burst(folder, h.root.CFrame.Position - Vector3.new(0, 2, -1), Color3.fromRGB(150, 140, 120), 16, 6, 0.6)
					Fx.smoke(folder, h.root.CFrame.Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(120, 110, 100))
					shake = 1.0
					-- (sound) the shield meets the street: a slam and the ground answering
					local p = h.root.CFrame.Position - Vector3.new(0, 2.8, 0)
					snd(function()
						return WorldSfx.weapon("shield", "hit", p, { power = 1 })
					end)
					snd(function()
						return WorldSfx.magic("earth", "nova", p)
					end)
				end)
			end
		end },
		-- the Fighter: a greatsword cleave
		{ 22.0, function()
			local h = heroAt(2)
			if h then
				showCard(h.def)
				swingArm(h.model, "Right", 0.3, 0.2, 0.12)
				snd(function()
					return WorldSfx.weapon("greatsword", "equip", h.root, { stars = 2 })
				end)
				task.delay(0.48, function()
					snd(function()
						return WorldSfx.weapon("greatsword", "swing", h.root, { stars = 2, power = 0.6 })
					end)
				end)
				task.delay(0.55, function()
					Fx.slash(folder, h.root.CFrame * CFrame.new(0, 0.5, 0), h.def.color, 10)
					Fx.burst(folder, h.root.CFrame.Position + Vector3.new(0, 0, 5), Color3.fromRGB(255, 220, 160), 14, 7, 0.5)
					shake = 0.6
					snd(function()
						return WorldSfx.weapon("greatsword", "crit", h.root.CFrame.Position + Vector3.new(0, 0, 5), { power = 0.7 })
					end)
				end)
			end
		end },
		-- the Mage: a circle, a rising sun of fire
		{ 24.7, function()
			local h = heroAt(3)
			if h then
				showCard(h.def)
				Fx.circle(folder, h.root.CFrame.Position - Vector3.new(0, 2.9, 0), h.def.color, 5, 2.4)
				swingArm(h.model, "Right", 0.5, 1.2, 0.3)
				-- (sound) the circle gathers mana; the fire answers the hand
				snd(function()
					return WorldSfx.magic("arcane", "charge", h.root.CFrame.Position - Vector3.new(0, 2.9, 0), { duration = 1.1 })
				end)
				task.delay(0.8, function()
					local hand = handOf(h) + Vector3.new(0, 3, 0)
					local up = hand + Vector3.new(0, 26, 30)
					Fx.flash(folder, hand, Color3.fromRGB(255, 160, 60), 6, 1.4)
					snd(function()
						return WorldSfx.magic("fire", "cast", hand)
					end)
					snd(function()
						return WorldSfx.magic("fire", "projectile", hand, { travel = 1.1 })
					end)
					Fx.projectile(folder, hand, up, Color3.fromRGB(255, 130, 50), 2, 1.1, function()
						snd(function()
							return WorldSfx.magic("fire", "explosion", up, { volume = 0.7 })
						end)
					end)
				end)
			end
		end },
		-- the Assassin: gone in smoke, back behind the line with afterimages
		{ 27.4, function()
			local h = heroAt(4)
			if h then
				showCard(h.def)
				Fx.smoke(folder, h.root.CFrame.Position, Color3.fromRGB(40, 30, 60))
				local start = h.root.CFrame
				snd(function()
					return WorldSfx.play("vanish", start.Position)
				end)
				for _, d in h.model:GetDescendants() do
					if d:IsA("BasePart") and d.Transparency < 1 then
						d:SetAttribute("BaseT", d.Transparency)
						d.Transparency = 1
					end
				end
				task.delay(0.6, function()
					if not folder.Parent then return end
     local target = start * CFrame.new(-2, 0, -6)
					for k = 1, 4 do
						local ghost = part({ Size = Vector3.new(2, 5, 1), CFrame = start:Lerp(target, k / 4), Color = h.def.color, Material = Enum.Material.SmoothPlastic, Transparency = 0.5 }, folder)
						tween(ghost, 0.5, { Transparency = 1 })
						Debris:AddItem(ghost, 0.6)
					end
					h.model:PivotTo(target)
					for _, d in h.model:GetDescendants() do
						if d:IsA("BasePart") and d:GetAttribute("BaseT") ~= nil then
							d.Transparency = d:GetAttribute("BaseT")
						end
					end
					Fx.flash(folder, target.Position, h.def.color, 7, 0.4)
					Fx.slash(folder, target * CFrame.Angles(0, math.rad(90), 0), h.def.color, 6)
					snd(function()
						return WorldSfx.play("blink", target.Position)
					end)
					snd(function()
						return WorldSfx.weapon("daggers", "swing", target.Position, { stars = 2, shiny = true })
					end)
				end)
			end
		end },
		-- the Ranger: an arrow into the sky
		{ 30.1, function()
			local h = heroAt(5)
			if h then
				showCard(h.def)
                h.aimStart=tNow
				snd(function()
					return WorldSfx.weapon("bow", "draw", h.root)
				end)
				task.delay(0.9, function()
                    local grip=h.model:FindFirstChild("WeaponGrip")
                    local from=if grip then grip.Position+Vector3.new(0,.15,.12) else h.model["Left Arm"].Position
					snd(function()
						return WorldSfx.weapon("bow", "swing", from, { stars = 3 })
					end)
					Fx.projectile(folder, from, from + Vector3.new(-4, 60, 40), h.def.color, 0.8, 0.7, function()
						Fx.ring(folder, from + Vector3.new(-4, 60, 40), h.def.color, 12, 0.6)
						snd(function()
							return WorldSfx.magic("wind", "impact", from + Vector3.new(-4, 60, 40), { volume = 0.7, far = 260 })
						end)
					end)
				end)
			end
		end },
		-- the Healer: a pillar of light, everyone's wounds closing
		{ 32.8, function()
			local h = heroAt(6)
			if h then
				showCard(h.def)
				Fx.pillar(folder, h.root.CFrame.Position - Vector3.new(0, 3, 0), h.def.color, 40, 2.4)
				-- (sound) a pillar of light that sings, and everyone's wounds closing
				snd(function()
					return WorldSfx.magic("holy", "beam", h.root.CFrame.Position, { duration = 2.4 })
				end)
				snd(function()
					return WorldSfx.magic("healing", "heal", h.root.CFrame.Position)
				end)
				for _, m in party do
					task.delay(math.random() * 0.6, function()
						Fx.flash(folder, m.root.CFrame.Position, h.def.color, 5, 0.8)
						snd(function()
							return WorldSfx.magic("healing", "buff", m.root.CFrame.Position, { volume = 0.5 })
						end)
					end)
				end
			end
		end },
		-- the break: the Gate heaves red, a Warlord forces its way out
		{ 35.6, function()
			gate:surge(1.2)
   grade.TintColor=Color3.fromRGB(255,215,205)
			tween(grade, 1.5, { TintColor = Color3.fromRGB(255, 225, 225) })
			shake = 1.4
			if brute then
				brute:PivotTo(CFrame.lookAt(at(0, 6, GATE_Z + 2), at(0, 6, LINE_Z)))
				move(brute, CFrame.lookAt(at(0, 6, GATE_Z - 12), at(0, 6, LINE_Z)), 1.6)
			end
			-- (sound) the Gate heaves, the street shakes, and something roars on its way out
			snd(function()
				return WorldSfx.gate("surge", gateC, { rank = 5, near = 30, far = 400, volume = 1.4 })
			end)
			snd(function()
				return WorldSfx.play("rumble", at(0, 0, GATE_Z - 6), { volume = 1.2 })
			end)
			if streetHum then
				pcall(streetHum.setVolume,streetHum,.55)
			end
			task.delay(0.45, function()
				snd(function()
return nil
				end)
			end)
		end },
		{ 37.0, function()
			if brute then
				Fx.ring(folder, at(0, 0.4, GATE_Z - 12), Color3.fromRGB(255, 80, 60), 26, 0.8)
				brute:SetAttribute("Attacking", 1)
				shake = 1.6
				snd(function()
return nil
				end)
				snd(function()
					return WorldSfx.magic("earth", "nova", at(0, 0.4, GATE_Z - 12), { volume = 0.9 })
				end)
			end
			local t1 = heroAt(1)
			if t1 then
				Fx.ring(folder, t1.root.CFrame.Position, Color3.fromRGB(255, 200, 80), 30, 0.7, 1) -- the taunt
				snd(function()
return nil
				end)
			end
		end },
		{ 38.0, function()
			local m = heroAt(3)
			if m and brute then
				local from = handOf(m) + Vector3.new(0, 1, 0)
				local target = at(0, 7, GATE_Z - 12)
				snd(function()
					return WorldSfx.magic("fire", "cast", from)
				end)
				snd(function()
					return WorldSfx.magic("fire", "projectile", from, { travel = 0.6 })
				end)
				Fx.projectile(folder, from, target, Color3.fromRGB(255, 120, 40), 2.2, 0.6, function()
					shake = 1.8
					snd(function()
						return WorldSfx.magic("fire", "impact", target, { volume = 1.2 })
					end)
					snd(function()
return nil
					end)
				end)
			end
			local f = heroAt(2)
			if f then
				move(f.model, CFrame.lookAt(at(-2, 3, GATE_Z - 18), at(0, 3, GATE_Z)), 0.5)
				snd(function()
					return WorldSfx.play("whoosh", f.root)
				end)
				task.delay(0.5, function()
					swingArm(f.model, "Right", 0.1, 0.05, 0.1)
					Fx.slash(folder, CFrame.new(at(-1, 4, GATE_Z - 16)), Color3.fromRGB(255, 90, 80), 12)
					snd(function()
						return WorldSfx.weapon("greatsword", "swing", f.root, { stars = 2, power = 1 })
					end)
					task.delay(0.06, function()
						snd(function()
							return WorldSfx.weapon("greatsword", "crit", at(-1, 4, GATE_Z - 16), { power = 1 })
						end)
					end)
				end)
			end
		end },
		{ 39.0, function()
			if brute then
				Fx.burst(folder, at(0, 6, GATE_Z - 12), Color3.fromRGB(140, 200, 255), 30, 10, 0.9)
				Fx.flash(folder, at(0, 6, GATE_Z - 12), Color3.fromRGB(200, 230, 255), 16, 0.6)
				move(brute, CFrame.lookAt(at(0, 6, GATE_Z + 4), at(0, 6, LINE_Z)), 0.8, "in")
				snd(function()
					return WorldSfx.magic("arcane", "explosion", at(0, 6, GATE_Z - 12))
				end)
				snd(function()
return nil
				end)
				task.delay(0.8, function()
					brute.Parent = nil
					gate:surge(0.8)
					snd(function()
						return WorldSfx.gate("enter", gateC, { rank = 5, volume = 1.6 })
					end)
					snd(function()
						return WorldSfx.gate("surge", gateC, { rank = 4 })
					end)
				end)
			end
		end },
		-- in, one by one
		{ 40.6, function()
			for i, m in party do
				if m.idle then
					m.idle:Stop(0.2)
				end
				task.delay((i - 1) * 0.55, function()
					m.walk = loopAnim(m.model, R6Rig, "walk", 1.1)
					m.entering = true
				end)
			end
			-- (sound) the sirens fade behind them; the Gate fills the ears
			for _, h in sirens do
				pcall(h.setVolume,h,.06)
			end
			if streetHum then
				pcall(streetHum.setVolume,streetHum,.68)
			end
		end },
		-- into the whirlpool: a rush that rises and rises
		{ 45.2, function()
			snd(function()
				return WorldSfx.play("tunnel", nil, { volume = 1.2 })
			end)
			for _, h in sirens do
				pcall(h.stop, h, 1.2)
			end
			if streetHum then
				pcall(streetHum.stop, streetHum, 2)
			end
		end },
	}
	table.sort(cues, function(a, b)
		return a[1] < b[1]
	end)
	local nextCue = 1

	-- ── the camera, shot by shot ──
	local function shot(t: number): (Vector3, Vector3, number)
        if t>=12 and (t<19 or (short and t<40.4)) then
            if t<14.8 then
                local k=ease((t-12)/2.8)
                return at(1+5*k,2.7-1.4*k,106-5*k),at(0,7-3.6*k,78),63-9*k
            end
            local k=math.clamp((t-14.8)/4.2,0,1)
            local z=LINE_Z-40*(1-k)
            return at(6-9*k,1.3+1.6*k,z+23-6*k),at(0,3.4,z),54-9*k
        elseif t < 6 then
			local k = ease(t / 6)
            return at(-10+15*k,22-18*k,54+38*k),skyC:Lerp(gateC,.38+.62*k),65-16*k
		elseif t < 12 then
			local k = ease((t - 6) / 6)
			return at(7 - 12*k, 1.8 + 4*k, GATE_Z - 49 + 13*k), gateC + Vector3.new(0,-5+4*k,0), 61-8*k
		elseif t < 15 then
			local k = ease((t - 12) / 3)
			return at(-4 + 2*k, 4.5, 94+3*k), at(VAN_X, 3.4, VAN_FROM+(VAN_TO-VAN_FROM)*math.min(1,1-(1-k)^4)), 60
		elseif t < 19 then
			-- they walk toward the camera (it stands between them and the Gate)
			local k = ease((t - 15) / 4)
			return at(0, 2.4 + k * 0.6, LINE_Z + 14 - 3 * k), at(0, 4.2, LINE_Z - 12 + 6 * k), 50
		elseif t < 35.2 then
			-- each Hunter's moment: the camera finds them, low, from the front
			local i = math.clamp(math.floor((t - 19) / 2.7) + 1, 1, #party)
			local h = party[i]
			local k = ((t - 19) % 2.7) / 2.7
			if h then
				local p = h.root.CFrame.Position
				local side = if h.def.x >= 0 then 1 else -1
				return p + Vector3.new(-side*(3.8-2.6*k), .35+1.2*k, 10.4-k), p+Vector3.new(0,.35,0), 49-4*k
			end
			return at(0, 4, LINE_Z + 12), at(0, 4, LINE_Z), 50
		elseif t < 40.4 then
			local k = ease((t - 35.2) / 5.2)
			return at(17-5*k, 8+4*k, LINE_Z-8+4*k), at(0,5.5,GATE_Z-17), 57-5*k
		elseif t < 47.4 then
			local k = ease((t - 40.4) / 7)
			local start = at(0, 6, LINE_Z - 18)
			local finish = gateC + Vector3.new(0, 0, 4)
			return start:Lerp(finish, k), gateC + Vector3.new(0, 0, 20), 70 - 30 * k + (if k > 0.85 then (k - 0.85) * 300 else 0)
		end
		return at(0, 6, GATE_Z + 40), at(0, 6, GATE_Z + 80), 70
	end

	camera.CameraType = Enum.CameraType.Scriptable
	local t = 0
	local flashed = false
	local tunnel = {}
	local conn = RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt,.1)*(if t>=19 and t<35.2 then 1.65 elseif t>=35.2 and t<40.4 then 1 else 1.31)
		t += dt
        if short and t>=8.25 and t<12 then
            t=12.01
            while nextCue<=#cues and cues[nextCue][1]<12 do nextCue+=1 end
        elseif short and t>=19.24 and t<40.4 then
            t=40.41
            while nextCue<=#cues and cues[nextCue][1]<40.4 do nextCue+=1 end
        end
        tNow=t
		stepMovers()
		gate:step(dt)
  if gate.light then gate.light.Brightness=math.min(1.15,gate.light.Brightness) end
		
		while nextCue <= #cues and t >= cues[nextCue][1] do
			cue(cues[nextCue][2])
			nextCue += 1
		end
		-- people running past the camera
		for _, r in runners do
			if r.go then
				r.t = (r.t or -r.delay) + dt
				if r.t > 0 then
					if not r.anim then
						r.model.Parent = folder
						r.anim = loopAnim(r.model, R6Rig, "run", 1.6)
					end
					local z = r.z0 - r.speed * r.t
     if z<32 then r.go=false r.model.Parent=waiting continue end
					-- (a car in the way: step round it, towards the middle of the road)
					local x = r.x
					for _ = 1, 8 do
						if clearOfCars(x, z, 1.3) then
							break
						end
						x -= math.sign(x + 1e-3) * 1.5
					end
					r.x = x
					r.model:PivotTo(CFrame.lookAt(at(x, 3, z), at(x, 3, z - 10)))
				end
			end
		end
		-- the party: walking up to their line, then into the Gate
		for i, m in party do
			if m.walking then
				local k = math.clamp((t - 14.8) / 4.2, 0, 1)
				local z = LINE_Z + m.def.z - 40 * (1 - k)
				m.root.CFrame = CFrame.lookAt(at(m.def.x, 3, z), at(m.def.x, 3, z + 10))
			elseif m.entering and not m.inside then
				m.enterT = (m.enterT or 0) + dt
				local p = m.root.CFrame.Position
				local goal = at(0, 3, GATE_Z)
				local step = (goal - p) * Vector3.new(1, 0, 1)
				if step.Magnitude < 2 then
					m.inside = true
					GateVfx.flash(folder, p + Vector3.new(0, 1, 2), Color3.fromRGB(190, 225, 255), 9, 0.5)
					gate:surge(0.7)
					snd(function()
						return WorldSfx.gate("enter", p, { pitch = 0.94 + i * 0.03 })
					end)
					m.model.Parent = waiting
				else
					local np = p + step.Unit * math.min(step.Magnitude, 9 * dt)
					m.model:PivotTo(CFrame.lookAt(np, np + step.Unit))
				end
			end
			local _ = i
		end
		-- the Warlord breathes and swings (its own procedural animation)
		if brute and bruteRig and okA then
			pcall(MonsterAnim.animate, bruteRig, dt, t)
		end
		for k, b in bars do
			b.Transparency = if (math.floor(t * 6) + k) % 2 == 0 then 0 else 0.85
		end
		-- the camera, with a shake that dies away
		local eye, target, fov = shot(t)
		if shake > 0.01 then
			eye += Vector3.new(math.noise(t*14,0),math.noise(0,t*16),0)*math.min(shake,.38)
			shake *= math.exp(-dt * 4)
		end
        local bank=if t<6 then -4*(1-ease(t/6)) elseif t>40.4 then 8*math.sin(math.pi*math.clamp((t-40.4)/7,0,1)) else 0
        camera.CFrame=CFrame.lookAt(eye,target)*CFrame.Angles(0,0,math.rad(bank))
		camera.FieldOfView = math.clamp(fov, 20, 120)
		-- through the whirlpool: rings of light rushing past
		if t > 45.4 and t < 47.8 then
			if #tunnel < 18 and math.random() < 0.6 then
				local ring = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 26, 26), CFrame = CFrame.new(eye + camera.CFrame.LookVector * 40) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(math.random(80, 160), math.random(150, 220), 255), Material = Enum.Material.ForceField, Transparency = 0.2 }, folder)
				table.insert(tunnel, ring)
			end
			for i = #tunnel, 1, -1 do
				local r = tunnel[i]
				r.CFrame = r.CFrame * CFrame.new(-dt * 60, 0, 0) * CFrame.Angles(dt * 3, 0, 0)
				if (r.CFrame.Position - eye):Dot(camera.CFrame.LookVector) < 0 then
					r:Destroy()
					table.remove(tunnel, i)
				end
			end
		end
		-- captions
		local text = ""
		for _, line in LINES do
			if t >= line[1] and t <= line[2] then
				text = line[3]
			end
		end
		if text ~= caption.Text then
			caption.Text = text
			caption.TextTransparency = 1
			tween(caption, 0.4, { TextTransparency = if text == "" then 1 else 0 })
		end
		-- into white, then the title, a letter at a time
        if short and t>=46.75 and not flashed then
            flashed=true
            fade.BackgroundColor3=Color3.fromRGB(5,12,24)
            tween(fade,.55,{BackgroundTransparency=0})
        end
        if short and t>=47.6 then done=true return end
        if t >= 47.6 and not flashed then
			flashed = true
			fade.BackgroundColor3 = Color3.new(1, 1, 1)
			fade.BackgroundTransparency = 1
			tween(fade, 0.25, { BackgroundTransparency = 0 })
			ui("slam") -- (sound) out the other side, into white
			task.delay(0.35, function()
				tween(fade, 0.6, { BackgroundColor3 = Color3.fromRGB(4, 6, 14) })
				layoutTitle() -- (for the screen as it is now)
				for i, l in letters do
					task.delay(i * 0.07, function()
						l.Position = UDim2.fromScale(letterX[i], -0.6)
						tween(l, 0.45, { Position = UDim2.fromScale(letterX[i], 0.5), TextTransparency = 0 }, Enum.EasingStyle.Back)
						-- each letter lands (a little higher each time)
						task.delay(0.3, function()
							ui("letter", { pitch = 0.92 + i * 0.035 })
						end)
					end)
				end
				task.delay(1.2, function()
					ui("shimmer")
					-- a shimmer runs across the title
					for i, l in letters do
						task.delay(i * 0.05, function()
							tween(l, 0.15, { TextColor3 = Color3.new(1, 1, 1) })
							task.delay(0.15, function()
								tween(l, 0.4, { TextColor3 = Color3.fromRGB(160, 210, 255) })
							end)
						end)
					end
					tween(sub, 1, { TextTransparency = 0 })
				end)
			end)
		end
		if t >= LENGTH then
			done = true
		end
	end)
	local deadline=os.clock()+62
 while not done and os.clock()<deadline do
		task.wait()
	end
    conn:Disconnect()
    poseConn:Disconnect()
	-- (sound) every loop the opening started fades out with it (skipped or not)
	for _, h in loops do
		pcall(h.stop, h, 0.6)
	end
	if music then
		local m = music
		tween(m, 1.4, { Volume = 0 })
		task.delay(1.5, function()
			m:Destroy()
		end)
	end
	for _, l in letters do
		tween(l, 0.4, { TextTransparency = 1 })
	end
	tween(sub, 0.4, { TextTransparency = 1 })
	tween(card, 0.2, { Position = UDim2.new(-0.5, 0, 0.5, 0) })
	fade.BackgroundColor3 = Color3.new(0, 0, 0)
	fade.BackgroundTransparency = 0
	task.wait(0.4)
	waiting:Destroy()
	folder:Destroy()
	bloom:Destroy()
	grade:Destroy()
	for k, v in saved do
		(Lighting :: any)[k] = v
	end
	camera.CFrame=oldView
 camera.CameraType=oldType
 camera.FieldOfView=oldFov
	tween(fade, 0.8, { BackgroundTransparency = 1 })
	task.delay(0.9, function()
		gui:Destroy()
	end)
end

OpeningCutscene.Fx = Fx -- (the title screen borrows them)
OpeningCutscene.PARTY = PARTY

return OpeningCutscene
