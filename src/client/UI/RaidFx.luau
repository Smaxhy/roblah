--[[
	RAID FX (BitLeveling): what a raid's blows look like on the stage (UI/RaidStage).

	Everything a Hunter does with a weapon goes through the game's own weapon effects
	(client/WeaponFx: the family's swing, the element's impact), a spell through the game's own
	skill shapes (client/SkillFx) when it is up; around them, and when they aren't there, the
	shapes drawn here: arcs, rings, bolts, beams, shards, pillars, cracks in the floor. A boss's
	moves are drawn by style (Games/BitLeveling/BossScenes: strike, slam, sweep, breath, nova,
	rain, summon, wave, web, gaze, collapse, storm, shot, dive, phantoms, roar), a pack's by what
	the pack does. A beaten enemy comes apart into motes of mana: nothing here is gore.

		local fx = RaidFx.new(stage)
		fx:strike(actor, enemy, { approach, won, heavy, onHit })     a Hunter's blow
		fx:heal(actor, target)   fx:guard(actor)   fx:drink(actor)   fx:down(actor)
		fx:enemyMove(enemy, style, { targets, all, heavy, element, pack, onHit })
		fx:hurt(actor, heavy)    fx:flash(actor, color)
		fx:phase(enemy, color)   fx:dissolve(actor, color, seconds)   fx:reveal(enemy, entrance)
		fx:destroy()

	All of it is anchored, non-colliding parts under the stage's own model (gone with it), faded
	by TweenService and removed on a timer. "3D effects: Lite" draws about half as much and no
	lights. An effect is 3 to 16 parts.
]]

local RaidFx = {}
RaidFx.__index = RaidFx

local RaidActors = require(script.Parent.RaidActors)

local V3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon

local ELEMENT = {
	none = Color3.fromRGB(255, 236, 200),
	fire = Color3.fromRGB(255, 132, 48),
	frost = Color3.fromRGB(150, 220, 255),
	ice = Color3.fromRGB(150, 220, 255),
	water = Color3.fromRGB(80, 170, 255),
	lightning = Color3.fromRGB(255, 240, 120),
	venom = Color3.fromRGB(150, 230, 90),
	void = Color3.fromRGB(170, 100, 255),
	holy = Color3.fromRGB(255, 244, 190),
	wind = Color3.fromRGB(190, 255, 230),
	earth = Color3.fromRGB(196, 150, 96),
	sound = Color3.fromRGB(230, 230, 255),
	arcane = Color3.fromRGB(120, 190, 255),
}
RaidFx.ELEMENT = ELEMENT
local DANGER = Color3.fromRGB(255, 72, 64)

local function colorOf(element: string?): Color3
	return ELEMENT[element or "none"] or ELEMENT.none
end

-- the game's own effect and sound modules, when they're there (never in the way when not)
local function sibling(name: string): any
	local ok, mod = pcall(function()
		local m = script.Parent.Parent:FindFirstChild(name)
		return m and require(m)
	end)
	return if ok then mod else nil
end

function RaidFx.new(stage: any): any
	local self = setmetatable({}, RaidFx)
	self.stage = stage
	self.lite = stage.lite == true
	self.closed = false
	local folder = Instance.new("Folder")
	folder.Name = "RaidFx"
	folder.Parent = stage.world
	self.folder = folder
	self.WeaponFx = sibling("WeaponFx")
	self.WorldSfx = sibling("WorldSfx")
	self.Fx3D = (function()
		local ok, mod = pcall(function()
			return require(script.Parent.Fx3D)
		end)
		return if ok then mod else nil
	end)()
	-- the skill shapes draw into the live city's own effect folder when it is up (they clean up
	-- after themselves); otherwise into this stage
	if not self.lite then
		local SkillFx = sibling("SkillFx")
		if SkillFx then
			local okW, live = pcall(function()
				return game:GetService("Workspace"):FindFirstChild("HunterLiveFx")
			end)
			if not (okW and live) then
				pcall(SkillFx.init, { root = folder })
				self.ownSkillRoot = true
			end
			self.SkillFx = SkillFx
		end
	end
	self.TweenService = game:GetService("TweenService")
	return self
end

-- ── small things everything is made of ──────────────────────────────────────
function RaidFx:n(count: number): number
	return if self.lite then math.max(1, math.ceil(count / 2)) else count
end

function RaidFx:later(seconds: number, fn: () -> ())
	task.delay(seconds, function()
		if not self.closed then
			local ok, err = pcall(fn)
			if not ok and not self.warned then
				self.warned = true
				warn("[RaidFx] " .. tostring(err))
			end
		end
	end)
end

function RaidFx:part(size: Vector3, cf: CFrame, color: Color3, life: number, opts: any?): BasePart
	local p = Instance.new("Part")
	p.Name = "Fx"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = (opts and opts.material) or NEON
	p.Color = color
	p.Transparency = (opts and opts.transparency) or 0
	p.Size = size
	p.CFrame = cf
	if opts and opts.shape then
		p.Shape = opts.shape
	end
	p.Parent = self.folder
	task.delay(life, function()
		pcall(p.Destroy, p)
	end)
	return p
end

function RaidFx:tween(inst: Instance, seconds: number, props: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local ok, tw = pcall(function()
		return self.TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	end)
	if ok and tw then
		tw:Play()
	else
		for k, v in props do
			pcall(function()
				(inst :: any)[k] = v
			end)
		end
	end
end

function RaidFx:sound(kind: string, a: any, b: any, at: any, opts: any?)
	local W = self.WorldSfx
	if not W then
		return
	end
	pcall(function()
		if kind == "weapon" then
			W.weapon(a, b, at, opts)
		elseif kind == "magic" then
			W.magic(a, b, at, opts)
		elseif kind == "monster" then
			W.monsterOf(a, b, opts)
		elseif kind == "gate" then
			W.gate(a, at, opts)
		else
			W.play(a, at, opts)
		end
	end)
end

function RaidFx:light(p: BasePart, color: Color3, range: number, brightness: number?)
	if self.lite then
		return
	end
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness or 2
	l.Shadows = false
	l.Parent = p
	self:tween(l, 0.35, { Brightness = 0 })
end

-- ── the shapes ──────────────────────────────────────────────────────────────
-- a ring on the floor (or in the air, flat) that widens and goes
function RaidFx:ring(at: Vector3, from: number, to: number, color: Color3, seconds: number?, thick: number?)
	local t = seconds or 0.45
	local p = self:part(V3(thick or 0.25, from, from), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), color, t + 0.1, { shape = Enum.PartType.Cylinder, transparency = 0.25 })
	self:tween(p, t, { Size = V3(thick or 0.25, to, to), Transparency = 1 })
	return p
end

-- a ball that swells and goes (a guard, a nova's heart, a flash)
function RaidFx:dome(at: Vector3, from: number, to: number, color: Color3, seconds: number?, transparency: number?)
	local t = seconds or 0.4
	local p = self:part(V3(from, from, from), CFrame.new(at), color, t + 0.1, { shape = Enum.PartType.Ball, transparency = transparency or 0.45 })
	self:tween(p, t, { Size = V3(to, to, to), Transparency = 1 })
	return p
end

-- a streak from one point to another
function RaidFx:beam(from: Vector3, to: Vector3, color: Color3, width: number?, seconds: number?)
	local d = to - from
	local len = d.Magnitude
	if len < 0.05 then
		return nil
	end
	local w = width or 0.4
	local t = seconds or 0.3
	local p = self:part(V3(w, w, len), CFrame.lookAt((from + to) / 2, to), color, t + 0.1, { transparency = 0.1 })
	self:tween(p, t, { Size = V3(w * 0.15, w * 0.15, len), Transparency = 1 })
	return p
end

-- shards thrown out from a point
function RaidFx:burst(at: Vector3, color: Color3, count: number, spread: number, size: number?, up: number?)
	local s = size or 0.4
	for i = 1, self:n(count) do
		local a = i / count * math.pi * 2 + (i * 1.7)
		local dir = V3(math.cos(a), (up or 0.5) + (i % 3) * 0.25, math.sin(a)).Unit
		local k = s * (0.6 + (i % 4) * 0.2)
		local p = self:part(V3(k, k, k), CFrame.new(at) * CFrame.Angles(a, a * 2, 0), color:Lerp(WHITE, (i % 3) * 0.2), 0.6)
		self:tween(p, 0.5, { CFrame = CFrame.new(at + dir * spread * (0.6 + (i % 5) * 0.12)) * CFrame.Angles(a * 3, a, a * 2), Size = V3(0.05, 0.05, 0.05), Transparency = 1 })
	end
end

-- a crescent in front of someone: the cut a blade makes
function RaidFx:arc(center: Vector3, look: Vector3, radius: number, color: Color3, tilt: number?, sweep: number?)
	local base = CFrame.lookAt(center, center + look) * CFrame.Angles(0, 0, tilt or 0.5)
	local n = self:n(7)
	local span = sweep or 2.2
	for i = 1, n do
		local a = (i - (n + 1) / 2) / n * span
		local cf = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -radius)
		local w = radius * span / n * 1.25
		local thick = 0.5 * (1 - math.abs(a) / span * 1.4)
		local p = self:part(V3(w, math.max(0.08, thick), 0.18), cf, color, 0.36, { transparency = 0.05 })
		self:tween(p, 0.3, { Transparency = 1, Size = V3(w, 0.04, 0.6), CFrame = cf * CFrame.new(0, 0, -radius * 0.25) })
	end
end

-- something that flies to a point, and what happens when it gets there
function RaidFx:bolt(from: Vector3, to: Vector3, color: Color3, seconds: number, size: number?, onArrive: (() -> ())?)
	local s = size or 0.9
	local head = self:part(V3(s, s, s), CFrame.new(from), color, seconds + 0.15, { shape = Enum.PartType.Ball })
	self:light(head, color, 14, 2.5)
	self:tween(head, seconds, { CFrame = CFrame.new(to) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	local d = to - from
	if d.Magnitude > 1 then
		local tail = self:part(V3(s * 0.4, s * 0.4, 0.2), CFrame.lookAt(from, to), color:Lerp(WHITE, 0.3), seconds + 0.2, { transparency = 0.3 })
		self:tween(tail, seconds, { Size = V3(s * 0.2, s * 0.2, d.Magnitude), CFrame = CFrame.lookAt((from + to) / 2, to), Transparency = 0.85 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	end
	if onArrive then
		self:later(seconds, onArrive)
	end
end

-- a column of light
function RaidFx:pillar(at: Vector3, color: Color3, height: number, width: number, seconds: number?)
	local t = seconds or 0.6
	local p = self:part(V3(width, height, width), CFrame.new(at + V3(0, height / 2, 0)), color, t + 0.1, { transparency = 0.35 })
	self:tween(p, t, { Size = V3(width * 0.1, height * 1.15, width * 0.1), Transparency = 1 })
	return p
end

-- the floor breaking under a blow
function RaidFx:crack(at: Vector3, radius: number, color: Color3)
	local n = self:n(6)
	for i = 1, n do
		local a = i / n * math.pi * 2 + 0.4
		local len = radius * (0.6 + (i % 3) * 0.2)
		local dir = V3(math.cos(a), 0, math.sin(a))
		local p = self:part(V3(0.35, 0.12, len), CFrame.lookAt(at + dir * len / 2 + V3(0, 0.08, 0), at + dir * len + V3(0, 0.08, 0)), color, 1.5, { transparency = 0.1 })
		self:tween(p, 1.3, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	self:ring(at + V3(0, 0.15, 0), 1, radius * 2.2, color, 0.5, 0.2)
end

-- something coming down on a point
function RaidFx:fall(at: Vector3, color: Color3, height: number, size: number, seconds: number, onLand: (() -> ())?, material: Enum.Material?)
	local p = self:part(V3(size, size * 1.6, size), CFrame.new(at + V3(0, height, 0)) * CFrame.Angles(0.3, 0.5, 0.2), color, seconds + 0.1, { material = material or NEON })
	self:tween(p, seconds, { CFrame = CFrame.new(at + V3(0, size * 0.5, 0)) * CFrame.Angles(0.6, 1.2, 0.4) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	self:later(seconds, function()
		self:burst(at + V3(0, 0.6, 0), color, 6, 4, 0.5)
		self:ring(at + V3(0, 0.15, 0), 1, size * 4, color, 0.4)
		if onLand then
			onLand()
		end
	end)
end

-- a blow landing: a flash, shards, a ring; the element's own burst where the game has one
function RaidFx:impact(at: Vector3, opts: any?)
	local o = opts or {}
	local color = o.color or colorOf(o.element)
	local k = if o.heavy then 1.6 else 1
	self:dome(at, 0.6 * k, 3.4 * k, color:Lerp(WHITE, 0.5), 0.22, 0.2)
	self:burst(at, color, if o.heavy then 10 else 6, 3.2 * k, 0.4 * k)
	local done = false
	if self.WeaponFx and not self.lite and o.weapon ~= false then
		done = pcall(self.WeaponFx.hit, at, o.element or "none", o.power or 20, { parent = self.folder, family = o.family, sound = o.sound })
	end
	if not done and o.sound ~= false then
		self:sound("weapon", o.family, if o.heavy then "crit" else "hit", at, { element = o.element })
	end
	if self.Fx3D and not self.lite then
		pcall(self.Fx3D.impact, self.stage.w, at, { heavy = o.heavy == true, color = color })
	end
end

-- the blow that didn't get through: sparks off a guard, no burst
function RaidFx:deflect(at: Vector3, color: Color3?)
	local c = color or Color3.fromRGB(200, 214, 240)
	self:dome(at, 0.4, 2.2, c, 0.18, 0.5)
	self:burst(at, c, 4, 2.2, 0.25, 1)
	self:sound("weapon", nil, "hit", at, { volume = 0.5, pitch = 1.3 })
end

-- ── people ──────────────────────────────────────────────────────────────────
function RaidFx:flash(actor: any, color: Color3?)
	if actor and actor.model and self.Fx3D then
		pcall(self.Fx3D.flashModel, actor.model, color or WHITE)
	end
end

-- taking a blow: a flinch, a flash
function RaidFx:hurt(actor: any, heavy: boolean?)
	if not actor or not actor.model then
		return
	end
	actor:play("hurt")
	self:flash(actor, if actor.kind == "monster" then WHITE else DANGER)
	if actor.kind == "monster" then
		self:sound("monster", actor.model, "hurt", nil, nil)
	end
	local _ = heavy
end

-- where a Hunter's blow goes: the nearest of the enemy that still stands, at chest height
local function aimAt(enemy: any, from: Vector3): Vector3
	local p = enemy:point("chest")
	local d = from - p
	local flat = V3(d.X, 0, d.Z)
	if flat.Magnitude > 0.1 then
		p += flat.Unit * math.min(enemy.radius or 2, 4) * 0.7
	end
	-- (a towering boss is struck where a Hunter can reach)
	local reach = (enemy.pos.Y + (enemy.lift or 0)) + math.min(enemy.height * 0.5, 7)
	return V3(p.X, math.min(p.Y, reach), p.Z)
end
RaidFx.aimAt = aimAt

-- A Hunter's blow. approach: "power" (their weapon's own swing, up close), "speed" (a dash
-- through), "wits" (a spell from where they stand), "talk" (a shout that opens it up, then the
-- blow). opts: { approach, won (it landed clean; false: turned aside), heavy, onHit, home }
local MELEE = { slash = true, smash = true, thrust = true, bash = true, punch = true, lash = true, none = true }
function RaidFx:strike(actor: any, enemy: any, opts: any?): number
	local o = opts or {}
	if not actor or not actor.model or not enemy or not enemy.model then
		if o.onHit then
			self:later(0.3, o.onHit)
		end
		return 0.5
	end
	local stage = self.stage
	local approach = o.approach or "power"
	local style = actor.style or "none"
	local element = actor.element or "none"
	local color = colorOf(element)
	local home = actor.pos
	local homeYaw = actor.yaw
	local target = aimAt(enemy, actor.pos)
	local landed = o.won ~= false
	local function land()
		if landed then
			self:impact(target, { element = element, family = actor.family, heavy = o.heavy, color = if element == "none" then nil else color })
			self:hurt(enemy, o.heavy)
			if o.heavy then
				stage:shake("hit")
			end
		else
			self:deflect(target)
		end
		if o.onHit then
			o.onHit()
		end
	end
	local function back(after: number)
		self:later(after, function()
			if actor.model and not actor.down then
				actor:go(home, 0.3, function()
					actor.wantYaw = homeYaw
				end, { keepFacing = true })
			end
		end)
	end
	actor:face(enemy.pos)

	if approach == "wits" or (approach ~= "speed" and not MELEE[style]) then
		-- from where they stand: a circle at the feet, then the weapon's own shot or a bolt
		local clip = if style == "shot" or style == "throw" or style == "heal" or style == "gust" then style else "cast"
		local from = actor:point("hand")
		self:ring(actor.pos + V3(0, 0.15, 0), 1.5, 6, color, 0.5, 0.12)
		actor:play(clip, { onHit = function()
			local drew = false
			if approach ~= "wits" and self.WeaponFx and not self.lite then
				drew = pcall(self.WeaponFx.swing, actor.model, { direction = (target - from).Unit, origin = from, target = target, parent = self.folder })
			elseif self.SkillFx then
				local d = (target - from).Unit
				drew = pcall(self.SkillFx.play, { ability = "raid_bolt", shape = "projectile", element = if element == "none" then "arcane" else element, at = { from.X, from.Y, from.Z }, to = { target.X, target.Y, target.Z }, dir = { d.X, d.Y, d.Z }, tier = 2 })
			end
			local _ = drew
			if approach == "wits" then
				self:sound("magic", if element == "none" then "arcane" else element, "projectile", from, nil)
			end
			self:bolt(from, target, if element == "none" then ELEMENT.arcane else color, 0.24, 0.8, land)
		end })
		return 0.95
	end

	-- up close: to the enemy's feet first
	local d = enemy.pos - actor.pos
	local flat = V3(d.X, 0, d.Z)
	local dist = flat.Magnitude
	local dir = if dist > 0.1 then flat.Unit else V3(0, 0, -1)
	local reach = (enemy.radius or 2) * 0.75 + 2.6
	local spot = V3(enemy.pos.X, actor.pos.Y, enemy.pos.Z) - dir * reach
	if approach == "speed" then
		-- a dash through it: past its flank, a cut on the way, a streak where they were
		local side = if (actor.home and actor.home.X or 0) < 0 then -1 else 1
		local right = V3(-dir.Z, 0, dir.X)
		local through = V3(enemy.pos.X, actor.pos.Y, enemy.pos.Z) + right * side * ((enemy.radius or 2) + 2.4) - dir * 0.5
		self:beam(actor:point("chest"), through + V3(0, 2.6, 0), color:Lerp(WHITE, 0.4), 0.5, 0.32)
		self:sound("other", "whoosh", nil, actor.pos, { volume = 0.7 })
		actor:go(through, 0.16, function()
			actor:face(enemy.pos, true)
			actor:play("slash2", { onHit = function()
				self:arc(actor:point("chest"), (enemy.pos - actor.pos).Unit, 3.4, color, -0.3, 2.6)
				if self.WeaponFx and not self.lite then
					pcall(self.WeaponFx.swing, actor.model, { direction = (enemy.pos - actor.pos).Unit, target = target, parent = self.folder })
				end
				land()
			end })
		end)
		back(0.72)
		return 1.05
	end
	if approach == "talk" then
		-- a shout first: it turns its head, and the blow comes from where it isn't looking
		actor:play("cheer")
		self:ring(actor:point("head"), 1, 9, Color3.fromRGB(255, 226, 150), 0.4, 0.1)
		self:sound("other", "taunt", nil, actor.pos, { volume = 0.6 })
	end
	local lead = if approach == "talk" then 0.3 else 0
	self:later(lead, function()
		if not actor.model then
			return
		end
		actor:go(spot, 0.22, function()
			actor:play(if MELEE[style] and style ~= "none" then style else "punch", { onHit = function()
				local drew = false
				if self.WeaponFx and not self.lite and style ~= "none" then
					drew = pcall(self.WeaponFx.swing, actor.model, { direction = dir, target = target, parent = self.folder })
				end
				if not drew then
					self:sound("weapon", actor.family, "swing", actor.pos, nil)
				end
				if style == "smash" or style == "bash" then
					self:crack(V3(target.X, actor.pos.Y, target.Z), 4.5, color)
				elseif style == "thrust" then
					self:beam(actor:point("hand"), target, color, 0.5, 0.25)
				else
					self:arc(actor:point("chest"), dir, 3.2, color, if o.heavy then 0.9 else 0.45)
				end
				land()
			end })
		end)
	end)
	back(lead + 0.78)
	return lead + 1.1
end

-- a Healer's work: light from their hands to someone, a column over them
function RaidFx:heal(actor: any, target: any?, onHit: (() -> ())?): number
	local gold = Color3.fromRGB(150, 255, 190)
	local to = target or actor
	if actor and actor.model then
		if to ~= actor then
			actor:face(to.pos)
		end
		actor:play("heal", { onHit = function()
			if to and to.model then
				if to ~= actor then
					self:beam(actor:point("hand"), to:point("chest"), gold, 0.3, 0.4)
				end
				self:pillar(to.pos, gold, 9, 2.6, 0.7)
				self:ring(to.pos + V3(0, 0.15, 0), 1, 6, gold, 0.6, 0.12)
				if self.Fx3D and not self.lite then
					pcall(self.Fx3D.heal, self.stage.w, to:point("chest"), {})
				end
				self:sound("magic", "holy", "renew", to.pos, { volume = 0.7 })
			end
			if onHit then
				onHit()
			end
		end })
	elseif onHit then
		self:later(0.3, onHit)
	end
	return 0.9
end

-- a potion, drunk where you stand
function RaidFx:drink(actor: any)
	if actor and actor.model then
		actor:play("drink", { onHit = function()
			local green = Color3.fromRGB(120, 255, 170)
			self:pillar(actor.pos, green, 7, 2.2, 0.6)
			self:ring(actor.pos + V3(0, 0.15, 0), 1, 5, green, 0.5, 0.12)
		end })
	end
end

-- a Tanker sets their feet: a wall of light in front of them
function RaidFx:guard(actor: any)
	if not actor or not actor.model then
		return
	end
	actor:play("guard")
	local blue = Color3.fromRGB(120, 190, 255)
	local at = actor:point("chest") + actor:look() * 1.6
	local p = self:part(V3(4.4, 4.8, 0.2), CFrame.lookAt(at, at + actor:look()), blue, 0.9, { transparency = 0.45 })
	self:tween(p, 0.8, { Transparency = 1, Size = V3(5.4, 5.6, 0.1) })
	if self.Fx3D and not self.lite then
		pcall(self.Fx3D.guard, self.stage.w, at, blue)
	end
end

function RaidFx:down(actor: any)
	if actor and actor.model and not actor.down then
		actor:setDown(true)
		self:ring(actor.pos + V3(0, 0.15, 0), 1, 5, DANGER, 0.5, 0.1)
	end
end

-- ── the enemy's moves ───────────────────────────────────────────────────────
-- everyone a move lands on gets its blow at the same moment: onHit(targetActor) for each
local function eachTarget(o: any, fn: (any, number) -> ())
	for i, t in o.targets or {} do
		if t and t.model then
			fn(t, i)
		end
	end
end

-- opts: { targets = { actor }, heavy, element, pack = { actors }, minion, onHit = fn(), color }
-- Returns how long until the blow lands.
function RaidFx:enemyMove(enemy: any, style: string?, opts: any?): number
	local o = opts or {}
	local stage = self.stage
	if not enemy or not enemy.model then
		if o.onHit then
			self:later(0.4, o.onHit)
		end
		return 0.4
	end
	local color = o.color or (if o.element then colorOf(o.element) else DANGER)
	local mouth = enemy:point("head")
	local first = (o.targets and o.targets[1]) or nil
	local mid = V3(0, 0, 0)
	local count = 0
	eachTarget(o, function(t)
		mid += t.pos
		count += 1
	end)
	mid = if count > 0 then mid / count else (first and first.pos or enemy.pos + enemy:look() * 12)
	enemy:face(mid)
	local function landed(heavy: boolean?)
		eachTarget(o, function(t)
			self:hurt(t, heavy)
		end)
		stage:shake(if o.heavy or heavy then "hit" else "light")
		if o.onHit then
			o.onHit()
		end
	end
	local s = style or "strike"
	local wind = if o.heavy then 0.75 else 0.5

	if s == "roar" or s == "gaze" then
		enemy:play("roar", { hold = 0.9 })
		self:sound("monster", enemy.model, "aggro", nil, nil)
		for k = 0, 2 do
			self:later(0.15 + k * 0.16, function()
				self:ring(mouth, 2, 26 + k * 8, color, 0.6, 0.15)
			end)
		end
		if s == "gaze" then
			stage:setDim(0.25)
			self:later(1.1, function()
				stage:setDim(1)
			end)
		end
		self:later(0.55, function()
			eachTarget(o, function(t)
				self:dome(t:point("chest"), 1, 5, color, 0.3, 0.5)
			end)
			landed(false)
		end)
		return 0.55
	elseif s == "breath" or s == "wave" then
		enemy:play("cast", { hold = 0.8 })
		self:sound("magic", o.element or "fire", if s == "wave" then "wave" else "cone", mouth, nil)
		local from = if s == "wave" then V3(enemy.pos.X, mid.Y + 1.5, enemy.pos.Z) else mouth
		local d = (mid + V3(0, 2, 0)) - from
		local n = self:n(7)
		for i = 1, n do
			self:later(0.3 + i * 0.05, function()
				local at = from + d * (i / n)
				local size = if s == "wave" then 3 + i * 0.8 else 1.5 + i * 0.9
				local p = self:part(V3(size, size, size), CFrame.new(at), color, 0.6, { shape = Enum.PartType.Ball, transparency = 0.25 })
				self:tween(p, 0.5, { Size = V3(size * 1.9, size * 1.5, size * 1.9), Transparency = 1 })
			end)
		end
		self:later(0.68, function()
			landed(true)
		end)
		return 0.68
	elseif s == "nova" or s == "storm" then
		enemy:play("cast", { hold = 0.7 })
		self:sound("magic", o.element or "arcane", "nova", enemy.pos, nil)
		self:later(0.45, function()
			local at = V3(enemy.pos.X, mid.Y + 0.2, enemy.pos.Z)
			self:ring(at, 4, 70, color, 0.7, 0.3)
			self:ring(at + V3(0, 2.5, 0), 3, 56, color:Lerp(WHITE, 0.4), 0.6, 0.15)
			self:dome(enemy:point("chest"), 3, enemy.height * 1.6, color, 0.4, 0.5)
			if s == "storm" then
				eachTarget(o, function(t, i)
					self:bolt(enemy:point("chest"), t:point("chest"), color, 0.18 + i * 0.03, 1.1)
				end)
			end
		end)
		self:later(0.7, function()
			landed(true)
		end)
		return 0.7
	elseif s == "rain" or s == "collapse" then
		enemy:play("cast", { hold = 0.8 })
		self:sound("other", if s == "collapse" then "rumble" else "whoosh", nil, mid, nil)
		local rock = s == "collapse"
		local done = false
		eachTarget(o, function(t, i)
			self:later(0.25 + i * 0.07, function()
				self:fall(t.pos, if rock then Color3.fromRGB(96, 90, 88) else color, 26, if rock then 2.6 else 1.6, 0.42, nil, if rock then Enum.Material.Slate else nil)
			end)
		end)
		for i = 1, self:n(4) do
			self:later(0.2 + i * 0.09, function()
				local a = i * 2.4
				self:fall(mid + V3(math.cos(a) * 7, 0, math.sin(a) * 5), if rock then Color3.fromRGB(96, 90, 88) else color, 24, if rock then 2 else 1.2, 0.4, nil, if rock then Enum.Material.Slate else nil)
			end)
		end
		self:later(0.25 + 0.07 + 0.42, function()
			if not done then
				done = true
				if rock then
					stage:shake("quake")
				end
				landed(true)
			end
		end)
		return 0.74
	elseif s == "shot" or s == "web" then
		enemy:play("cast", { hold = 0.6 })
		self:sound("magic", o.element or "arcane", "projectile", mouth, nil)
		self:later(0.4, function()
			local from = enemy:point("chest") + enemy:look() * (enemy.radius or 2)
			eachTarget(o, function(t)
				local to = t:point("chest")
				self:bolt(from, to, color, 0.26, if o.heavy then 1.6 else 1.1)
				if s == "web" then
					for k = -1, 1 do
						self:beam(from, to + V3(k * 2.4, 1.5 - math.abs(k), 0), Color3.fromRGB(232, 236, 240), 0.14, 0.7)
					end
				end
			end)
		end)
		self:later(0.66, function()
			eachTarget(o, function(t)
				self:impact(t:point("chest"), { color = color, heavy = o.heavy, weapon = false })
			end)
			landed(o.heavy)
		end)
		return 0.66
	elseif s == "summon" or s == "phantoms" then
		-- its kin (or its shadows of mana) rush the party and are gone
		enemy:play("roar", { hold = 0.7 })
		self:sound("monster", enemy.model, "aggro", nil, nil)
		local ghost = s == "phantoms"
		eachTarget(o, function(t, i)
			local side = if i % 2 == 0 then 1 else -1
			local from = V3(enemy.pos.X + side * (6 + i * 2), t.pos.Y, enemy.pos.Z + 2)
			if ghost then
				from = t.pos + V3(side * 9, 0, -4 + i * 2)
			end
			self:later(0.3 + i * 0.05, function()
				local body = self:part(V3(1.8, 3.4, 1.8), CFrame.lookAt(from + V3(0, 1.8, 0), t.pos + V3(0, 1.8, 0)), color:Lerp(Color3.new(0, 0, 0), if ghost then 0.2 else 0.55), 0.5, { transparency = if ghost then 0.45 else 0.15 })
				self:tween(body, 0.34, { CFrame = CFrame.lookAt(t.pos + V3(0, 1.8, 0) - (t.pos - from).Unit * 1.6, t.pos + V3(0, 1.8, 0)), Transparency = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				self:beam(from + V3(0, 1.8, 0), t.pos + V3(0, 1.8, 0), color, 0.3, 0.4)
			end)
		end)
		self:later(0.72, function()
			eachTarget(o, function(t)
				self:impact(t:point("chest"), { color = color, weapon = false })
			end)
			landed(false)
		end)
		return 0.72
	elseif s == "dive" then
		-- from the air (or a leap): onto whoever it wants, and back
		local home = enemy.pos
		local target = first or nil
		enemy:play("charge", { hold = 0.35 })
		self:sound("monster", enemy.model, "attack", nil, nil)
		if target then
			local at = target.pos + (home - target.pos).Unit * ((enemy.radius or 2) + 1.5)
			self:later(0.3, function()
				if enemy.model then
					enemy:go(V3(at.X, home.Y, at.Z), 0.3, nil, { arc = if (enemy.hover or 0) > 0 then -math.min(enemy.hover, 6) else 4, keepFacing = true })
				end
			end)
			self:later(0.62, function()
				self:ring(target.pos + V3(0, 0.15, 0), 2, 16, color, 0.45, 0.2)
				self:impact(target:point("chest"), { color = color, heavy = true, weapon = false })
				landed(true)
				if enemy.model then
					enemy:go(home, 0.5, nil, { keepFacing = true, arc = 2 })
				end
			end)
		else
			self:later(0.62, function()
				landed(true)
			end)
		end
		return 0.62
	elseif s == "sweep" then
		enemy:play("attack")
		self:sound("monster", enemy.model, "attack", nil, nil)
		self:later(wind * 0.6, function()
			local c = V3(enemy.pos.X, mid.Y + 2.4, enemy.pos.Z)
			local look = V3(mid.X - c.X, 0, mid.Z - c.Z)
			local reach = math.max(8, look.Magnitude + 2)
			self:arc(c, if look.Magnitude > 0.1 then look.Unit else V3(0, 0, 1), reach, color, 0.08, 2.4)
			self:arc(c + V3(0, 1.4, 0), if look.Magnitude > 0.1 then look.Unit else V3(0, 0, 1), reach * 0.8, color:Lerp(WHITE, 0.4), -0.06, 2.0)
		end)
		self:later(wind * 0.6 + 0.12, function()
			landed(o.heavy)
		end)
		return wind * 0.6 + 0.12
	elseif s == "pack" then
		-- the Gate's monsters: each of them at whoever is nearest, and back to its place
		local pack = o.pack or { enemy }
		local n = 0
		for i, m in pack do
			if m.model and not m.down then
				n += 1
				local t = (o.targets and #o.targets > 0) and o.targets[(i - 1) % #o.targets + 1] or nil
				if t and t.model then
					local home = m.pos
					local at = t.pos + (home - t.pos).Unit * ((m.radius or 1.5) + 1.8)
					self:later(0.05 * i, function()
						if m.model then
							m:face(t.pos)
							m:go(V3(at.X, home.Y, at.Z), 0.3, function()
								m:play("attack")
								self:arc(m:point("chest"), (t.pos - m.pos).Unit, (m.radius or 1.5) + 1.6, color, 0.5, 1.6)
							end)
						end
					end)
					self:later(0.95 + 0.05 * i, function()
						if m.model and not m.down then
							m:go(home, 0.4, function()
								m:face(mid)
							end, { keepFacing = true })
						end
					end)
				end
			end
		end
		self:sound("monster", enemy.model, "attack", nil, nil)
		self:later(0.62, function()
			eachTarget(o, function(t)
				self:impact(t:point("chest"), { color = color, weapon = false, heavy = o.heavy })
			end)
			landed(o.heavy)
		end)
		return 0.62
	end
	-- "strike" and "slam": its own blow, at one of you (a slam breaks the floor under them)
	enemy:play("attack")
	self:sound("monster", enemy.model, "attack", nil, nil)
	local hitAt = wind
	self:later(hitAt - 0.12, function()
		local from = enemy:point("chest") + enemy:look() * (enemy.radius or 2)
		eachTarget(o, function(t)
			local to = t:point("chest")
			self:beam(from + V3(0, enemy.height * 0.25, 0), to, color, if s == "slam" then 1.4 else 0.8, 0.22)
		end)
	end)
	self:later(hitAt, function()
		eachTarget(o, function(t)
			self:impact(t:point("chest"), { color = color, heavy = s == "slam" or o.heavy, weapon = false })
			if s == "slam" then
				self:crack(t.pos, 6, color)
			end
		end)
		if s == "slam" then
			stage:shake("quake")
			self:sound("other", "debris", nil, mid, { volume = 0.7 })
		end
		landed(s == "slam" or o.heavy)
	end)
	return hitAt
end

-- ── the big moments ─────────────────────────────────────────────────────────
-- a boss past a threshold: it roars, rings go out, the room's light turns
function RaidFx:phase(enemy: any, color: Color3)
	if not enemy or not enemy.model then
		return
	end
	enemy:play("roar", { hold = 1.2 })
	RaidActors.enrage(enemy, true)
	self:sound("monster", enemy.model, "aggro", nil, { volume = 1.2 })
	local at = V3(enemy.pos.X, enemy.pos.Y + 0.2, enemy.pos.Z)
	for k = 0, 2 do
		self:later(k * 0.18, function()
			self:ring(at, 3, 60 + k * 16, color, 0.8, 0.3)
		end)
	end
	self:pillar(enemy.pos, color, enemy.height * 2 + 10, math.max(4, (enemy.radius or 3) * 2), 1.0)
	if self.Fx3D and not self.lite then
		pcall(self.Fx3D.phase, self.stage.w, enemy:point("chest"), color, {})
	end
	self.stage:shake("quake")
end

-- how it is first seen. entrance: "stand" | "stride" | "drop" | "rise" | "wake"
function RaidFx:reveal(enemy: any, entrance: string?, color: Color3): number
	if not enemy or not enemy.model then
		return 0
	end
	local home = enemy.pos
	local yaw = enemy.yaw
	if entrance == "stride" then
		enemy:put(home + V3(0, 0, -16), yaw)
		enemy:go(home, 1.5, nil, { keepFacing = true })
		for k = 1, 3 do
			self:later(k * 0.42, function()
				self.stage:shake("light")
				self:sound("other", "march", nil, enemy.pos, { volume = 0.6 })
			end)
		end
		return 1.6
	elseif entrance == "drop" then
		enemy:put(home + V3(0, 46, 0), yaw)
		enemy:go(home, 0.55, function()
			self:ring(V3(home.X, home.Y + 0.2, home.Z), 3, 50, color, 0.7, 0.3)
			self:crack(home, 9, color)
			self.stage:shake("quake")
			self:sound("other", "debris", nil, home, nil)
		end, { keepFacing = true })
		return 0.9
	elseif entrance == "rise" then
		enemy:put(home - V3(0, enemy.height + 2, 0), yaw)
		self:ring(V3(home.X, home.Y + 0.2, home.Z), 2, 30, color, 1.4, 0.2)
		enemy:go(home, 1.5, nil, { keepFacing = true })
		self:sound("other", "rumble", nil, home, { volume = 0.7 })
		return 1.6
	end
	-- "stand" and "wake": it was there all along; the light finds it (the stage's own doing)
	if entrance == "wake" then
		self:later(0.9, function()
			if enemy.model then
				self:dome(enemy:point("head"), 0.5, 4, color, 0.5, 0.3)
			end
		end)
		return 1.2
	end
	return 0.6
end

-- the end of an enemy: it comes apart into motes of mana, from the top down, and is gone
function RaidFx:dissolve(actor: any, color: Color3, seconds: number?, done: (() -> ())?): number
	local dur = seconds or 2.2
	if not actor or not actor.model then
		if done then
			self:later(0.1, done)
		end
		return 0.1
	end
	actor.frozen = true
	local parts = RaidActors.partsOf(actor)
	local lo, hi = math.huge, -math.huge
	for _, p in parts do
		local y = p.CFrame.Position.Y
		lo, hi = math.min(lo, y), math.max(hi, y)
	end
	local span = math.max(0.5, hi - lo)
	local stepMotes = math.max(1, math.floor(#parts / (if self.lite then 16 else 44)))
	self:sound("magic", "arcane", "motes", actor.pos, { volume = 0.9 })
	for i, p in parts do
		pcall(function()
			p.Anchored = true
		end)
		local at = p.CFrame
		local k = 1 - (at.Position.Y - lo) / span -- (0 at the top: it goes first)
		local wait = k * dur * 0.62 + (i % 5) * 0.02
		self:later(wait, function()
			if not p.Parent then
				return
			end
			pcall(function()
				p.Material = NEON
				p.Color = color:Lerp(WHITE, 0.35)
			end)
			local drift = V3(((i * 37) % 11 - 5) * 0.35, 2.5 + (i % 4), ((i * 53) % 9 - 4) * 0.35)
			self:tween(p, 0.8, { Transparency = 1, Size = p.Size * 0.25, CFrame = at + drift }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			if i % stepMotes == 0 then
				for m = 1, 2 do
					local s = 0.28 + ((i + m) % 3) * 0.14
					local mote = self:part(V3(s, s, s), CFrame.new(at.Position), color:Lerp(WHITE, 0.2 * m), 1.9)
					self:tween(mote, 1.6 + m * 0.15, { CFrame = CFrame.new(at.Position + drift * (1.8 + m) + V3(0, 6 + m * 2, 0)), Transparency = 1, Size = V3(0.06, 0.06, 0.06) }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
				end
			end
		end)
	end
	self:later(dur * 0.62 + 0.9, function()
		if actor.model then
			pcall(function()
				for _, p in parts do
					p.Transparency = 1
				end
			end)
		end
		if done then
			done()
		end
	end)
	return dur * 0.62 + 0.9
end

function RaidFx:destroy()
	if self.closed then
		return
	end
	self.closed = true
	if self.ownSkillRoot and self.SkillFx then
		pcall(self.SkillFx.init, { root = false })
	end
	if self.folder then
		pcall(function()
			self.folder:Destroy()
		end)
		self.folder = nil
	end
end

return RaidFx
