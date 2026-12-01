--[[
	RAID STAGE (BitLeveling): the 3D place a raid, a fight or a duel happens in, whole-screen
	behind the HUD. It opens a stage on UI/World3D (the camera, the grade, the shake), far from
	the live city, builds the place (UI/RaidChambers), stands the party and the enemy in it
	(UI/RaidActors), and keeps the camera low behind the party looking up at what they face.

		local stage = RaidStage.open(ctx, layer, { narrow = false })      -- nil: no 3D (Lite off)
		stage:setPlace({ theme, kind, variant, light, red, seed, height, dais, gate })
		stage:setParty({ { key, name, class, rank, look?, weapon?, me? }, ... })
		stage:setBoss({ kind, scale, hover, name })      -- one towering monster, key "boss"
		stage:setPack({ kind, count, scale? })            -- 3 to 6 of them, keys "pack1"...
		stage:setFoe(spec)                                -- a duel's other Hunter, key = spec.key
		stage:shot("behind" | "enemy" | "hero" | "impact" | "wide" | "doors" | "duel", { time, actor })
		stage:screen(key or Vector3, "head")              -> Vector2 (0..1 of the layer), in front?
		stage:ring(key, color?)   stage:noRings()         the warning ring under whoever is aimed at
		stage:shake(kind)  stage:punch(deg)  stage:tint(color, seconds)  stage:impactFrame(kind)
		stage:setLight(color)  stage:ignite(0..1)  stage:setDim(0..1)
		stage:close()

	Pure parts, usable without the engine (the tests, the Blender stills):
		RaidStage.marks(layout, n, narrow)       where the party stands
		RaidStage.packMarks(layout, n, radius, height)
		RaidStage.camera(layout, shot, opts)     -> CFrame (stage space), field of view
		RaidStage.project(cf, fov, aspect, pos)  -> x, y (0..1), in front
]]

local RaidStage = {}
RaidStage.__index = RaidStage

local RaidChambers = require(script.Parent.RaidChambers)
local RaidActors = require(script.Parent.RaidActors)

local V3 = Vector3.new

-- far from the live city (the origin), the opening's set (z 3000) and both backdrops
RaidStage.ORIGIN = CFrame.new(0, 400, -6000)

-- ── where everyone stands ───────────────────────────────────────────────────
-- the party: you nearest the camera and a little left, the others fanned out ahead
function RaidStage.marks(L: any, n: number, narrow: boolean?): { Vector3 }
	local z = L.partyZ
	local spots
	if L.kind == "small" then
		spots = { V3(0, 0, z), V3(-3.6, 0, z + 2.4), V3(3.6, 0, z + 2.8), V3(0, 0, z + 5) }
	elseif narrow then
		spots = { V3(-1.5, 0, z + 0.6), V3(2.1, 0, z - 1.2), V3(-3.4, 0, z - 4.4), V3(4.0, 0, z - 5.4) }
	else
		-- (a V that opens onto the enemy: you and the first of them either side of the middle, the
		-- others further out and a few steps ahead)
		spots = { V3(-3.4, 0, z + 0.8), V3(3.8, 0, z - 0.6), V3(-8.4, 0, z - 3.6), V3(9.0, 0, z - 4.4) }
	end
	local out = {}
	for i = 1, math.clamp(n, 1, 4) do
		out[i] = spots[i]
	end
	return out
end

-- a pack: a loose wedge facing the party, the first of them in the middle
function RaidStage.packMarks(L: any, n: number, radius: number?, height: number?, narrow: boolean?): { Vector3 }
	local r = math.max(1.2, radius or 2)
	local gap = math.clamp(7 + (height or 5) * 1.1, 10, 20)
	local z = L.partyZ - gap
	local space = math.clamp(r * 2.3, 3.4, if narrow then 4.6 else 9)
	local out = {}
	for i = 1, n do
		-- 0, +1, -1, +2, -2 ... outward from the middle, each pair a step further back
		local k = math.floor(i / 2) * (if i % 2 == 0 then 1 else -1)
		local row = math.floor(i / 2)
		out[i] = V3(k * space + (if row % 2 == 1 then 0.6 else 0), 0, z - row * math.max(2.4, r * 1.3))
	end
	return out, z
end

-- ── the camera ──────────────────────────────────────────────────────────────
-- where a point lands on a screen: x, y in 0..1 (y down), and whether it's in front
function RaidStage.project(cf: CFrame, fov: number, aspect: number, pos: Vector3): (number, number, boolean)
	local rel = cf:PointToObjectSpace(pos)
	if rel.Z >= -0.01 then
		return 0.5, 0.5, false
	end
	local tanY = math.tan(math.rad(fov) / 2)
	local x = (rel.X / -rel.Z) / (tanY * aspect)
	local y = (rel.Y / -rel.Z) / tanY
	return 0.5 + x / 2, 0.5 - y / 2, true
end

local function camAt(x: number, y: number, z: number, yaw: number, pitch: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
end

-- The shot the fight is watched from: low behind the party, the enemy over them. It is solved,
-- not placed: the party's feet land a little above the bottom HUD (feetY), the enemy's top a
-- little under the top one (topY), whatever the screen's shape and however tall the enemy is.
--   o = { aspect, narrow, feet (Vector3), top (Vector3), feetY?, topY?, fov?, side? }
local function behind(L: any, o: any): (CFrame, number)
	local narrow = o.narrow == true
	local fov = o.fov or (if narrow then 56 else 40)
	local T = 2 * math.tan(math.rad(fov) / 2)
	local feetY = o.feetY or (if narrow then 0.72 else 0.83)
	local topY = o.topY or (if narrow then 0.27 else 0.2)
	local feet: Vector3 = o.feet or V3(-3.4, 0, L.partyZ + 0.8)
	local top: Vector3 = o.top or V3(0, L.H + L.daisY, L.bossZ)
	local cx = feet.X + (o.side or (if narrow then 2.2 else 4.0))
	local cy = o.height or (if narrow then 3.0 else 2.5)
	local minD, maxD = o.minD or (if narrow then 24 else 21), o.maxD or (if narrow then 72 else 64)
	-- (it stays inside the room)
	maxD = math.max(minD, math.min(maxD, L.nearZ - 3 - feet.Z))
	local gap = feet.Z - top.Z
	local function topAt(D: number): (number, number)
		local pitch = math.atan(-cy / D) + math.atan((feetY - 0.5) * T)
		local thetaT = math.atan((top.Y - cy) / (D + gap))
		return 0.5 - math.tan(thetaT - pitch) / T, pitch
	end
	-- (further back, the enemy's top comes down the screen: find where it sits on topY)
	local lo, hi = minD, maxD
	local yLo = topAt(lo)
	local D
	if yLo >= topY then
		D = lo -- (as near as the camera goes, and it still doesn't reach: a small enemy)
	elseif topAt(hi) <= topY then
		D = hi
	else
		for _ = 1, 24 do
			local mid = (lo + hi) / 2
			if topAt(mid) < topY then
				lo = mid
			else
				hi = mid
			end
		end
		D = (lo + hi) / 2
	end
	local _, pitch = topAt(D)
	local cz = feet.Z + D
	-- turn so the enemy stands in the middle of the screen (the party falls left of it)
	local yaw = math.atan2(cx - top.X, cz - top.Z) + math.atan(((o.enemyX or 0.5) - 0.5) * T * (o.aspect or 1.6))
	return camAt(cx, cy, cz, yaw, pitch), fov
end

-- opts: { aspect, narrow, feet, top, actor = { pos, height, yaw }, enemy = { pos, height }, ... }
function RaidStage.camera(L: any, shot: string?, opts: any?): (CFrame, number)
	local o = opts or {}
	local narrow = o.narrow == true
	local enemy = o.enemy or { pos = V3(0, L.daisY, L.bossZ), height = L.H }
	local eh = math.max(4, enemy.height or L.H)
	if shot == "enemy" then
		-- low and close on the enemy, from the party's side: it fills the screen
		local d = eh * (if narrow then 1.9 else 1.25) + 6
		local from = enemy.pos + V3(eh * 0.42, math.max(1.6, eh * 0.14), d)
		return CFrame.lookAt(from, enemy.pos + V3(0, eh * 0.56, 0)), if narrow then 60 else 46
	elseif shot == "impact" then
		-- over the enemy's shoulder at the party it's about to hit
		local at = o.target or V3(0, 2.6, L.partyZ)
		local from = enemy.pos + V3(-eh * 0.45, eh * 0.8 + 2, -eh * 0.25 - 3)
		return CFrame.lookAt(from, at), if narrow then 62 else 48
	elseif shot == "hero" then
		-- one Hunter, from ahead and a little to the side, the hall behind them
		local a = o.actor or { pos = V3(-2.4, 0, L.partyZ), height = 5.4 }
		local side = if (a.pos.X or 0) > 0 then -1 else 1
		local from = a.pos + V3(side * 4.2, 3.0, -7.6)
		return CFrame.lookAt(from, a.pos + V3(0, a.height * 0.62, 0)), if narrow then 56 else 40
	elseif shot == "wide" then
		-- the whole room, from high by the doors
		local from = V3(L.halfW * 0.55, L.height * 0.5, L.nearZ - 6)
		return CFrame.lookAt(from, V3(0, eh * 0.4, (L.bossZ + L.partyZ) / 2 - 4)), if narrow then 72 else 58
	elseif shot == "doors" then
		-- inside, looking back at the doors the party comes through
		local from = V3(4.5, 2.4, L.nearZ - 26)
		return CFrame.lookAt(from, V3(0, 6.5, L.nearZ - 2)), if narrow then 66 else 50
	elseif shot == "fardoors" then
		-- the boss room's doors at the end of the hall
		local from = V3(-3.5, 3, L.farZ + 30)
		return CFrame.lookAt(from, V3(0, 8.5, L.farZ + 2)), if narrow then 66 else 48
	elseif shot == "gate" then
		-- the street: behind the party, the Gate standing over them
		return behind(L, { aspect = o.aspect, narrow = narrow, feet = o.feet, top = V3(0, 25, L.gateZ or -30), topY = if narrow then 0.25 else 0.17, feetY = o.feetY or (if narrow then 0.7 else 0.82), fov = if narrow then 60 else 46, side = if narrow then 5 else 8.5, height = if narrow then 9 else 7, minD = 17, maxD = 28 })
	elseif shot == "duel" then
		-- two people, from the side of the ring
		local mid = V3(0, 3, (L.partyZ + L.bossZ) / 2)
		local d = if narrow then 30 else 19
		return CFrame.lookAt(mid + V3(d, 1.4, d * 0.42), mid + V3(0, 0.4, -0.6)), if narrow then 58 else 44
	elseif shot == "skirmish" then
		-- an ordinary fight: from behind your shoulder, nearer and off to the side
		local a = o.actor or { pos = V3(0, 0, L.partyZ), height = 5.4 }
		local d = math.clamp(7 + eh * 1.1, 11, 30) * (if narrow then 1.5 else 1)
		local from = a.pos + V3(d * 0.62, 3.2 + eh * 0.08, d * 0.78)
		return CFrame.lookAt(from, (a.pos + enemy.pos) / 2 + V3(0, math.max(3, eh * 0.5), 0)), if narrow then 60 else 46
	end
	local top = o.top or (enemy.pos + V3(0, eh + (enemy.lift or 0), 0))
	if o.pack then
		-- a pack is no taller than the party: from higher and off to one side, so they're seen past it
		return behind(L, { aspect = o.aspect, narrow = narrow, feet = o.feet, top = top, feetY = o.feetY or (if narrow then 0.7 else 0.82), topY = o.topY, fov = o.fov or (if narrow then 58 else 44), side = if narrow then 5 else 8.5, height = if narrow then 10 else 8.5, minD = if narrow then 22 else 17 })
	end
	return behind(L, { aspect = o.aspect, narrow = narrow, feet = o.feet, top = top, feetY = o.feetY, topY = o.topY, fov = o.fov })
end

-- ── the stage ───────────────────────────────────────────────────────────────
local function aspectOf(layer: Instance?): (number, boolean)
	local ok, abs = pcall(function()
		return (layer :: any).AbsoluteSize
	end)
	if ok and typeof(abs) == "Vector2" and abs.X > 2 and abs.Y > 2 then
		return abs.X / abs.Y, abs.X < 700
	end
	return 1.6, false
end

-- the light a place wants, as a World3D mood of its own
local function moodFor(World3D: any, chamber: any): string
	local m = chamber.mood or {}
	local id = "raid_" .. tostring(chamber.theme) .. (if chamber.kind == "small" then "_s" else "")
	local amb = m.ambient or { 74, 70, 80 }
	World3D.MOODS[id] = {
		clock = 0.2,
		brightness = if m.outdoor then 1.4 else 1.1,
		ambient = amb,
		outdoor = { math.min(255, amb[1] + 14), math.min(255, amb[2] + 14), math.min(255, amb[3] + 18) },
		exposure = 0.42,
		tint = { 255, 246, 240 },
		contrast = 0.1,
		saturation = 0.04,
		bloom = { 1.0, 28, 0.9 },
		key = 0,
	}
	return id
end

-- the air: the Atmosphere's haze in the place's own colour while the stage is up
local ATMO = { "Density", "Offset", "Color", "Decay", "Glare", "Haze" }
local function setAir(self: any, chamber: any)
	local okL, Lighting = pcall(function()
		return game:GetService("Lighting")
	end)
	if not okL or not Lighting then
		return
	end
	pcall(function()
		local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
		if not self.air then
			self.air = { made = atmo == nil, saved = {} }
			if not atmo then
				atmo = Instance.new("Atmosphere")
				atmo.Name = "RaidAtmosphere"
				atmo.Parent = Lighting
			else
				for _, k in ATMO do
					self.air.saved[k] = (atmo :: any)[k]
				end
			end
			self.air.atmo = atmo
		end
		atmo = self.air.atmo
		local fog = (chamber.mood and chamber.mood.fog) or { 14, 14, 20 }
		local col = Color3.fromRGB(fog[1], fog[2], fog[3])
		atmo.Density = (chamber.mood and chamber.mood.density) or 0.32
		atmo.Offset = 0
		atmo.Color = col
		atmo.Decay = col
		atmo.Glare = 0
		atmo.Haze = 1.2
	end)
end
local function restoreAir(self: any)
	local air = self.air
	self.air = nil
	if not air then
		return
	end
	pcall(function()
		if air.made then
			air.atmo:Destroy()
		else
			for k, v in air.saved do
				(air.atmo :: any)[k] = v
			end
		end
	end)
end

-- the live city's own dock sits above the cinema layer: it steps aside while a stage is up
local function hideLiveGui(self: any, layer: Instance)
	self.hidden = {}
	pcall(function()
		local gui = if layer:IsA("ScreenGui") then layer else layer:FindFirstAncestorOfClass("ScreenGui")
		local playerGui = gui and gui.Parent
		local live = playerGui and playerGui:FindFirstChild("HunterLiveGui")
		if live and live:IsA("ScreenGui") and live.Enabled then
			live.Enabled = false
			table.insert(self.hidden, live)
		end
	end)
end

function RaidStage.available(ctx: any): boolean
	local ok, World3D = pcall(function()
		return require(script.Parent.World3D)
	end)
	return ok and World3D.available(ctx)
end

-- opts: { narrow?, quality? }
function RaidStage.open(ctx: any, layer: Instance, opts: any?): any
	opts = opts or {}
	local okW, World3D = pcall(function()
		return require(script.Parent.World3D)
	end)
	if not okW or not World3D.available(ctx) then
		return nil
	end
	local w = World3D.open(ctx, layer, { mood = "boss", fov = 50 })
	if not w then
		return nil
	end
	local self = setmetatable({}, RaidStage)
	self.ctx = ctx
	self.layer = layer
	self.World3D = World3D
	self.w = w
	self.origin = RaidStage.ORIGIN
	self.aspect, self.narrow = aspectOf(layer)
	if opts.narrow ~= nil then
		self.narrow = opts.narrow
	end
	local settings = ctx and ctx.state and ctx.state.meta and ctx.state.meta.settings
	self.lite = (settings and settings.vfx == "lite") or opts.lite == true
	self.actors = {}
	self.party = {}
	self.enemies = {}
	self.rings = {}
	self.clock = 0
	self.closed = false
	self.camCf = CFrame.new(0, 3, 30)
	self.camFov = 50
	self.shotName = "behind"
	local world = Instance.new("Model")
	world.Name = "RaidStage"
	world.Parent = w.folder
	self.world = world
	hideLiveGui(self, layer)
	local RunService = game:GetService("RunService")
	self.conn = RunService.Heartbeat:Connect(function(dt: number)
		if not self.closed then
			local ok, err = pcall(self.step, self, math.min(dt, 1 / 15))
			if not ok and not self.warned then
				self.warned = true
				warn("[RaidStage] " .. tostring(err))
			end
		end
	end)
	return self
end

-- a stage-space point or CFrame, in the world
function RaidStage:at(v: Vector3): Vector3
	return self.origin * v
end

-- ── the place ───────────────────────────────────────────────────────────────
-- spec: { theme, kind, variant, light (Color3), red, seed, height, dais, gate (true: the whirlpool) }
function RaidStage:setPlace(spec: any)
	if self.chamber then
		self.chamber:destroy()
		self.chamber = nil
	end
	self:noRings()
	local gate = nil
	if spec.gate then
		gate = function(parent: Instance, center: CFrame, radius: number): any
			local ok, handle = pcall(function()
				local GateVfx = require(script.Parent.Parent:FindFirstChild("GateVfx")) :: any
				local g = GateVfx.new(parent, center, radius, { red = spec.red == true, rank = spec.rank or 3, quality = "lite" })
				GateVfx.autoStep()
				return g
			end)
			return if ok then handle else nil
		end
	end
	local chamber = RaidChambers.build(self.world, self.origin, spec.theme, {
		kind = spec.kind,
		height = spec.height,
		deep = spec.deep,
		dais = spec.dais,
		light = spec.light,
		red = spec.red,
		seed = spec.seed,
		variant = spec.variant,
		lite = self.lite,
		gate = gate,
	})
	self.chamber = chamber
	self.L = chamber.layout
	self.place = spec
	self.w:setMood(moodFor(self.World3D, chamber))
	setAir(self, chamber)
	return chamber
end

-- ── who's on it ─────────────────────────────────────────────────────────────
function RaidStage:add(actor: any, key: string, pos: Vector3, yaw: number)
	actor.key = key
	actor.home = pos
	actor.homeYaw = yaw
	actor.stage = self
	-- (actors live in stage space; the stage puts them in the world)
	actor.model.Parent = self.world
	self.actors[key] = actor
	self:putActor(actor, pos, yaw)
	return actor
end
function RaidStage:putActor(actor: any, pos: Vector3, yaw: number?)
	actor:put(self.origin * pos, yaw)
	actor.spos = pos
end
function RaidStage:remove(key: string)
	local a = self.actors[key]
	if a then
		self.actors[key] = nil
		for i, p in self.party do
			if p == a then
				table.remove(self.party, i)
				break
			end
		end
		for i, p in self.enemies do
			if p == a then
				table.remove(self.enemies, i)
				break
			end
		end
		a:destroy()
	end
end

-- the party: anyone new steps onto their mark (the list's order is the marks' order, you first)
function RaidStage:setParty(list: { any })
	local marks = RaidStage.marks(self.L, math.max(1, #list), self.narrow)
	local i = 0
	for _, spec in list do
		i += 1
		local mark = marks[math.min(i, #marks)] or marks[1]
		local a = self.actors[spec.key]
		if not a then
			local ok, made = pcall(RaidActors.hunter, spec)
			if ok and made then
				a = self:add(made, spec.key, mark, 0)
				table.insert(self.party, a)
			elseif not ok then
				warn("[RaidStage] " .. tostring(made))
			end
		else
			a.home = mark
		end
	end
end

function RaidStage:clearEnemy()
	for i = #self.enemies, 1, -1 do
		local a = self.enemies[i]
		self.actors[a.key] = nil
		a:destroy()
	end
	self.enemies = {}
	self.boss = nil
end

-- one towering monster on the dais. spec: { kind, scale, hover, name }
function RaidStage:setBoss(spec: any): any
	self:clearEnemy()
	local ok, a = pcall(RaidActors.monster, spec.kind, { scale = spec.scale, tall = spec.tall, hover = spec.hover, name = spec.name })
	if not ok or not a then
		if not ok then
			warn("[RaidStage] " .. tostring(a))
		end
		return nil
	end
	local L = self.L
	self:add(a, "boss", V3(0, L.daisY, L.bossZ), math.pi)
	table.insert(self.enemies, a)
	self.boss = a
	return a
end

-- a pack of them. spec: { kind, count, scale?, kinds? (one per member) }
function RaidStage:setPack(spec: any): { any }
	self:clearEnemy()
	local n = math.clamp(spec.count or 4, 1, 6)
	local made = {}
	for i = 1, n do
		local kind = (spec.kinds and spec.kinds[i]) or spec.kind
		local ok, a = pcall(RaidActors.monster, kind, { scale = (spec.scale or 1) * (if i == 1 then 1.12 else 1), hover = spec.hover })
		if ok and a then
			table.insert(made, a)
		elseif not ok then
			warn("[RaidStage] " .. tostring(a))
		end
	end
	if #made == 0 then
		return made
	end
	local radius, height = 0, 0
	for _, a in made do
		radius = math.max(radius, a.wide or a.radius)
		height = math.max(height, a.height)
	end
	local marks, z = RaidStage.packMarks(self.L, #made, radius, height, self.narrow)
	self.packZ = z
	for i, a in made do
		self:add(a, "pack" .. tostring(i), marks[i], math.pi)
		table.insert(self.enemies, a)
	end
	self.boss = made[1]
	return made
end

-- a duel's other side (or a fight's foe who is a person): a Hunter facing the party
function RaidStage:setFoe(spec: any): any
	self:clearEnemy()
	local ok, a = pcall(RaidActors.hunter, spec)
	if not ok or not a then
		if not ok then
			warn("[RaidStage] " .. tostring(a))
		end
		return nil
	end
	local L = self.L
	self:add(a, spec.key or "foe", V3(0, 0, L.bossZ), math.pi)
	table.insert(self.enemies, a)
	self.boss = a
	return a
end

-- the enemy as the camera sees it: where its middle is and how tall it stands (stage space)
function RaidStage:enemyBox(): any
	local L = self.L
	if #self.enemies == 0 then
		return { pos = V3(0, L.daisY, L.bossZ), height = L.H, lift = 0 }
	end
	if #self.enemies == 1 then
		local a = self.enemies[1]
		return { pos = a.spos or V3(0, L.daisY, L.bossZ), height = a.height, lift = a.hover or 0 }
	end
	local sum, top = V3(0, 0, 0), 0
	for _, a in self.enemies do
		sum += a.spos
		top = math.max(top, a.height + (a.hover or 0))
	end
	return { pos = sum / #self.enemies, height = top, lift = 0 }
end

-- ── the camera ──────────────────────────────────────────────────────────────
function RaidStage:shotCf(name: string?, opts: any?): (CFrame, number)
	local o = table.clone(opts or {})
	o.aspect = self.aspect
	o.narrow = self.narrow
	o.enemy = o.enemy or self:enemyBox()
	local me = self.party[1]
	if me and not o.feet then
		o.feet = me.home or me.spos
	end
	if o.actor and o.actor.spos then
		o.actor = { pos = o.actor.spos, height = o.actor.height }
	elseif not o.actor and me then
		o.actor = { pos = me.spos, height = me.height }
	end
	if o.target and typeof(o.target) ~= "Vector3" and o.target.spos then
		o.target = o.target.spos + V3(0, o.target.height * 0.5, 0)
	end
	return RaidStage.camera(self.L, name, o)
end

-- cut (time 0) or move to a shot; it drifts a little once it's there
function RaidStage:shot(name: string?, opts: any?)
	local cf, fov = self:shotCf(name, opts)
	local time = (opts and opts.time) or 0
	self.shotName = name or "behind"
	self.shotOpts = opts
	if time <= 0 then
		self.camCf, self.camFov = cf, fov
		self.blend = nil
	else
		self.blend = { from = self.camCf, fromFov = self.camFov, to = cf, toFov = fov, t = 0, dur = time }
	end
	self.drift = 0
	self:applyCamera(0)
end
-- the shot again, as things stand now (someone joined, the enemy changed)
function RaidStage:reframe(time: number?)
	local o = table.clone(self.shotOpts or {})
	o.time = time or 0.6
	self:shot(self.shotName, o)
end

function RaidStage:applyCamera(dt: number)
	local cf, fov = self.camCf, self.camFov
	local b = self.blend
	if b then
		b.t += dt
		local k = math.clamp(b.t / b.dur, 0, 1)
		local e = k * k * (3 - 2 * k)
		cf = b.from:Lerp(b.to, e)
		fov = b.fromFov + (b.toFov - b.fromFov) * e
		if k >= 1 then
			self.camCf, self.camFov = b.to, b.toFov
			self.blend = nil
		end
	else
		-- a slow drift: it breathes, and leans in a little the longer it holds
		self.drift = math.min(1, (self.drift or 0) + dt / 9)
		local t = self.clock
		cf = cf * CFrame.new(math.sin(t * 0.27) * 0.35, math.sin(t * 0.19) * 0.16, -self.drift * 1.2) * CFrame.Angles(0, math.sin(t * 0.21) * 0.008, 0)
	end
	self.liveCf, self.liveFov = cf, fov
	self.w:setCamera(self.origin * cf, fov)
	local box = self:enemyBox()
	self.w:focus((cf.Position - box.pos).Magnitude, 40)
end

-- where something is on the screen: a fraction of the layer, and whether it's in front
function RaidStage:screen(what: any, part: string?): (Vector2, boolean)
	local pos: Vector3
	if typeof(what) == "Vector3" then
		pos = what
	else
		local a = if type(what) == "string" then self.actors[what] else what
		if not a or not a.model then
			return Vector2.new(0.5, 0.5), false
		end
		pos = a:point(part)
	end
	return self.w:project(pos)
end

-- ── marks on the floor ──────────────────────────────────────────────────────
-- the warning ring under whoever the next blow is aimed at
function RaidStage:ring(key: string, color: Color3?)
	local a = self.actors[key]
	if not a or self.rings[key] or not self.chamber then
		return
	end
	local col = color or Color3.fromRGB(255, 70, 70)
	local d = math.max(5.5, a.radius * 2.6)
	local function disc(dia: number, y: number, c: Color3, t: number): BasePart
		local p = Instance.new("Part")
		p.Name = "WarningRing"
		p.Shape = Enum.PartType.Cylinder
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = c
		p.Transparency = t
		p.Size = V3(0.06, dia, dia)
		p.CFrame = CFrame.new(a.pos + V3(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90))
		p.Parent = self.world
		return p
	end
	self.rings[key] = { actor = a, rim = disc(d, 0.06, col, 0.2), core = disc(d - 0.8, 0.1, col:Lerp(Color3.new(0, 0, 0), 0.75), 0.35), d = d }
end
function RaidStage:noRings()
	for key, r in self.rings do
		r.rim:Destroy()
		r.core:Destroy()
		self.rings[key] = nil
	end
end

-- ── passing through to the camera's effects ─────────────────────────────────
function RaidStage:shake(kind: any)
	self.w:shake(kind)
end
function RaidStage:punch(deg: number?)
	self.w:punch(deg)
end
function RaidStage:tint(color: Color3, seconds: number?)
	self.w:tint(color, seconds)
end
function RaidStage:impactFrame(kind: string?)
	self.w:impactFrame(kind)
end
function RaidStage:setLight(color: Color3)
	if self.chamber then
		self.chamber:setLight(color)
	end
end
function RaidStage:ignite(k: number)
	if self.chamber then
		self.chamber:ignite(k)
	end
end
function RaidStage:setDim(d: number)
	if self.chamber then
		self.chamber:setDim(d)
	end
end

function RaidStage:step(dt: number)
	self.clock += dt
	local t = self.clock
	for _, a in self.actors do
		if a.model then
			a:update(dt, t)
		end
	end
	if self.chamber then
		self.chamber:step(dt, t)
	end
	for _, r in self.rings do
		local a = r.actor
		if a.model then
			local pulse = 0.5 + 0.5 * math.sin(t * 7)
			local at = V3(a.pos.X, (self.origin.Position.Y) + (a.spos and a.spos.Y or 0), a.pos.Z)
			r.rim.CFrame = CFrame.new(at + V3(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90))
			r.core.CFrame = CFrame.new(at + V3(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
			r.rim.Transparency = 0.1 + 0.35 * pulse
			local d = r.d * (1 + 0.04 * pulse)
			r.rim.Size = V3(0.06, d, d)
		end
	end
	self:applyCamera(dt)
end

-- how many parts are standing on it (the place and everyone in it)
function RaidStage:partCount(): number
	local n = 0
	for _, d in self.world:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

function RaidStage:close()
	if self.closed then
		return
	end
	self.closed = true
	if self.conn then
		self.conn:Disconnect()
		self.conn = nil
	end
	self:noRings()
	for key, a in self.actors do
		self.actors[key] = nil
		pcall(a.destroy, a)
	end
	self.party, self.enemies = {}, {}
	if self.chamber then
		pcall(self.chamber.destroy, self.chamber)
		self.chamber = nil
	end
	restoreAir(self)
	for _, gui in self.hidden or {} do
		pcall(function()
			gui.Enabled = true
		end)
	end
	self.hidden = {}
	pcall(function()
		self.world:Destroy()
	end)
	self.w:close()
end

return RaidStage
