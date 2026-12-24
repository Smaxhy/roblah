--[[
	THE BOSS'S SET (BitLeveling, client): what a filmed boss scene is built with. client/Cinematics
	plays the plan; the ideas themselves are in client/BossStagings, one function each. This file
	is the kit they share:

		local C = BossSet.new(d, S, P, api, model, info)
	C.H, C.R           how tall and how wide the boss is, in studs
	C:p(f, s, u)       a point: f toward you, s to the side, u up, all in heights of the boss
	C:spot(name)       a named spot of its room (server/HunterLive: Landmarks.stage), or nil
	C:shot(seconds, from, to, at, at2, o)         the camera, in order (o: ease, fov, roll, blur, dof, keep)
	C:move(t0, t1, CFrame, ease)                  its whole body goes there (from where it stands; feet down)
	C:pose(t0, t1, { Torso = CFrame, ... }, ease) its limbs go there, over its own idling
	C:still(t0, t1)                               its own idling stops (a statue, a sleeper)
	C:at(t, f)                                    something happens
	C:fx(name, ...)                               client/FxPieces, in this boss's colours
	C:block(size, cf, color, material, class)     a piece of the set; gone after the scene
	C:throw(part, velocity, spin, seconds)        a piece flies, falls and lies there
	C:lights(k)                                   the room's own lights, 0 out to 1 as they were
	C:eyes(k)                                     its eyes, 0 shut to 1 open
	C:stone(color, material) / C:unstone(k)       it is made of stone; and is itself again up to there (0 to 1)
	C:finish(t, o)                                its name; then the camera goes back to you, without a cut

	The boss's root is the server's and never moves here: only its joints do, on this client, and they
	are let go of the moment the scene ends or is skipped. Whatever is changed is put back in one place
	(P.cleanup). Low devices get a third of the pieces (C.few) and none of the haze.
]]
local Workspace = game:GetService("Workspace")

local BossSet = {}
local Stage = {}
Stage.__index = Stage

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local IDENT = CFrame.identity
local BLACK = Color3.new(0, 0, 0)

local function optional(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end
local Dance: any = nil
local Pieces: any = nil
local Shipped: any = nil

local function flat(v: Vector3): Vector3?
	local f = V(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else nil
end

function BossSet.new(d: any, S: any, P: any, api: any, model: Model, info: any): any
	Dance = Dance or optional("BossDance")
	if Pieces == nil then
		Pieces = optional("FxPieces") or false
		Shipped = optional("FxShipped") or false
	end
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") :: any
	if not root then
		return nil
	end
	local self: any = setmetatable({ d = d, S = S, P = P, api = api, model = model, root = root, info = info }, Stage)
	local B = api.bounds(model)
	if not B then
		return nil
	end
	local here = root.CFrame.Position
	local floor = api.groundY(V(here.X, B.bottom + 1, here.Z), P.ignore)
	-- (one that hovers is measured from the floor under it)
	floor = if math.abs(floor - B.bottom) < math.max(8, (info.hover or 0) + 6) then floor else B.bottom
	-- (a loose piece far under it isn't its foot: then the floor is what its own middle stands over)
	local tall = info.tall or (B.top - B.bottom)
	if B.bottom < here.Y - tall * 1.05 - (info.hover or 0) then
		floor = api.groundY(here, P.ignore)
		if here.Y - floor > tall * 1.1 + (info.hover or 0) then
			floor = here.Y - tall * 0.5 -- (over a pit: not the bottom of it)
		end
	end
	self.floor = floor
	self.H = math.clamp(info.tall or (B.top - B.bottom), 5, 60)
	self.R = math.clamp(math.max(B.size.X, B.size.Z) * 0.5, 1.5, self.H * 1.1)
	self.foot = V(here.X, floor, here.Z)
	self.rise = here.Y - floor
	-- (which way it faces: its own front, unless you came from its side; in a fight, always its own)
	local toYou = flat(S.me - here) or V(0, 0, 1)
	local own = flat(root.CFrame.LookVector) or toYou
	self.front = if info.live or own:Dot(toYou) > 0.55 then own else toYou
	self.toYou = toYou
	self.side = self.front:Cross(UP).Unit * (info.hand or 1)
	self.hue = info.hue
	self.low = false
	pcall(function()
		-- (client/Graphics writes the level in force on you)
		self.low = ((game:GetService("Players") :: any).LocalPlayer :: any):GetAttribute("Graphics") == "low"
	end)
	pcall(function()
		self.low = self.low or (optional("CombatFx") :: any).quality().low == true
	end)
	self.few = if self.low then 0.34 else 1
	self.t = 0
	self.moves, self.poses, self.stills = {}, {}, {}
	self.flying = {}
	self.rng = Random.new(math.floor(math.abs(here.X * 7 + here.Z * 13)) % 100000 + 1)
	if Pieces then
		pcall(function()
			self.look = Pieces.look({ at = self.foot, dir = self.front, hue = info.hue, accent = info.accent, me = true, tier = if info.rank >= 6 then 6 else 5, floor = floor })
		end)
	end
	-- the one state the joints are read from (client/MonsterAnim asks BossDance.staged each frame)
	self.state = { joints = {}, body = nil, still = 0 }
	if Dance then
		Dance.stage(model, self.state)
	end
	-- (the boss went, killed or cleared away: false, and Cinematics ends it)
	P.tick = function(t: number, dt: number): boolean
		if not model.Parent then
			return false
		end
		self:tick(t, dt)
		return true
	end
	P.cleanup = P.cleanup or {}
	table.insert(P.cleanup, function()
		self:over()
	end)
	return self
end

-- ── where ───────────────────────────────────────────────────────────────────────────────
function Stage:p(f: number, s: number, u: number): Vector3
	return self.foot + (self.front * f + self.side * s + UP * u) * self.H
end
-- (the same, from the outside of its body: no lens inside a wide boss)
function Stage:out(f: number, s: number, u: number): Vector3
	local wide = math.max(0, self.R - self.H * 0.35)
	local d = self.front * f + self.side * s
	local way = if d.Magnitude > 1e-3 then d.Unit else self.front
	return self.foot + (d + UP * u) * self.H + way * wide
end
-- how far it is that way before a wall (or `most`)
function Stage:room(from: Vector3, way: Vector3, most: number): number
	return self.api.probe(from, way, most, self.P.ignore)
end
-- a named spot of the room -> its CFrame and its holder (Attributes: Seat, Clear, Open...), or nil:
-- it may not have streamed in, and the islands' places have none
function Stage:spot(name: string): (CFrame?, Instance?)
	if self.spots == nil then
		self.spots = false
		pcall(function()
			local near = math.huge
			for _, q in Workspace:GetDescendants() do
				if q.Name == "BossStage" and q:IsA("BasePart") then
					local b = q:FindFirstChild("Boss")
					local far = b and (b.WorldCFrame.Position - self.foot).Magnitude or math.huge
					if far < 40 and far < near then
						self.spots, near = q, far
					end
				end
			end
		end)
	end
	local a = self.spots and self.spots:FindFirstChild(name)
	return a and a.WorldCFrame, a
end

-- ── the camera ──────────────────────────────────────────────────────────────────────────
function Stage:above(eye: Vector3): Vector3
	local y = self.api.groundY(eye + UP * 5, self.P.ignore)
	return if y > eye.Y - 0.3 and y < eye.Y + 8.5 then V(eye.X, y + 0.8, eye.Z) else eye
end
function Stage:shot(dur: number, from: Vector3, to: Vector3, at: Vector3, at2: Vector3?, o: any?)
	o = o or {}
	local eye0, eye1 = from, to
	if not o.keep then
		-- (a wall behind the lens: the shot moves in, each end on its own line, so it still glides)
		eye0 = self.api.clearEye(at, from, self.P.ignore)
		eye1 = self.api.clearEye(at2 or at, to, self.P.ignore)
	end
	-- (a step up in the floor: a low lens stands on it, never in it)
	eye0, eye1 = self:above(eye0), self:above(eye1)
	self.P:shot(dur, self.api.MOVES.dolly(eye0, eye1, at, at2 or at), { ease = o.ease or "smooth", fov = o.fov, roll = o.roll, blur = o.blur, dof = o.dof, collide = false })
	self.t += dur
	self.lastEye, self.lastAt, self.lastFov = eye1, at2 or at, o.fov and (o.fov[2] or o.fov[1]) or 60
	return self
end
function Stage:at(t: number, f: () -> ())
	self.P:at(t, f)
	return self
end

-- ── the body ────────────────────────────────────────────────────────────────────────────
-- (keys in time: each goes from the one before it to its own by t1)
local function key(list: { any }, t0: number, t1: number, v: any, ease: string?)
	table.insert(list, { t0 = t0, t1 = math.max(t0 + 1e-3, t1), v = v, ease = ease or "smooth" })
end
function Stage:move(t0: number, t1: number, cf: CFrame, ease: string?)
	key(self.moves, t0, t1, cf, ease)
	return self
end
function Stage:pose(t0: number, t1: number, joints: { [string]: CFrame }, ease: string?)
	key(self.poses, t0, t1, joints, ease)
	return self
end
function Stage:still(t0: number, t1: number)
	table.insert(self.stills, { t0, t1 })
	return self
end
-- turned about its own feet, then set down somewhere: right, up and back of where it stands (studs)
function Stage:feet(offset: Vector3, turn: CFrame?): CFrame
	return F(offset) * F(0, -self.rise, 0) * (turn or IDENT) * F(0, self.rise, 0)
end
-- a place in the room, as a move for the body: its feet at `at`, facing `way`
function Stage:stand(at: Vector3, way: Vector3?, turn: CFrame?): CFrame
	local w = flat(way or self.front) or self.front
	local world = CFrame.fromMatrix(at + UP * self.rise, w:Cross(UP), UP, -w)
	return self.root.CFrame:Inverse() * world * F(0, -self.rise, 0) * (turn or IDENT) * F(0, self.rise, 0)
end

local function value(list: { any }, t: number, blend: (any, any, number) -> any, zero: any, ease: any): any
	local v = zero
	for _, k in list do
		if t >= k.t1 then
			v = k.v
		elseif t >= k.t0 then
			return blend(v, k.v, ease(k.ease, (t - k.t0) / (k.t1 - k.t0)))
		else
			break
		end
	end
	return v
end
local function mix(a: CFrame, b: CFrame, k: number): CFrame
	return a:Lerp(b, k)
end
local function mixAll(a: any, b: any, k: number): any
	local out = {}
	for n, cf in a do
		out[n] = cf:Lerp(b[n] or IDENT, k)
	end
	for n, cf in b do
		if not a[n] then
			out[n] = IDENT:Lerp(cf, k)
		end
	end
	return out
end

-- what circles a boss (Hunter/BossLooks: orbs, books, candles) is not drawn while it is between the
-- lens and the boss: a shot is never of the back of an orb
function Stage:clearLens()
	if self.hidden then
		return
	end
	if not self.orbits then
		self.orbits = {}
		for _, q in self.model:GetDescendants() do
			if q:IsA("BasePart") and (q.Name == "LookOrbit" or q.Name == "LookVoidRing" or q.Name == "LookFlame") then
				table.insert(self.orbits, q)
			end
		end
	end
	if #self.orbits == 0 then
		return
	end
	local eye = Workspace.CurrentCamera.CFrame.Position
	local far = math.max(1, (self:where("Head") - eye).Magnitude)
	for _, q in self.orbits do
		local d = (q.CFrame.Position - eye).Magnitude
		q.LocalTransparencyModifier = 1 - math.clamp((d / far - 0.72) / 0.14, 0, 1)
	end
end
function Stage:tick(t: number, dt: number)
	if self.done then
		return
	end
	self:clearLens()
	local st = self.state
	local ease = self.api.ease
	st.body = if #self.moves > 0 then value(self.moves, t, mix, IDENT, ease) else nil
	st.joints = if #self.poses > 0 then value(self.poses, t, mixAll, {}, ease) else {}
	local still = 0
	for _, s in self.stills do
		if t >= s[1] and t < s[2] then
			still = 1
		elseif t >= s[2] and t < s[2] + 0.35 then
			still = math.max(still, 1 - (t - s[2]) / 0.35)
		end
	end
	st.still = still
	if self.each then
		self.each(t, dt)
	end
	-- the pieces in the air (one that comes at the lens is gone before it fills the picture)
	local eye = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame.Position
	for i = #self.flying, 1, -1 do
		local q = self.flying[i]
		q.t += dt
		q.v += V(0, -q.g, 0) * dt
		q.at += q.v * dt
		q.turn = q.turn * A(q.spin.X * dt, q.spin.Y * dt, q.spin.Z * dt)
		local lie = self.floor + q.half
		local down = false
		if q.at.Y < lie and q.v.Y < 0 then
			q.at = V(q.at.X, lie, q.at.Z)
			if q.v.Magnitude > 14 and q.hops < 2 then
				q.hops += 1
				q.v = V(q.v.X * 0.45, -q.v.Y * 0.28, q.v.Z * 0.45)
				q.spin *= 0.5
			else
				down = true
			end
		end
		q.part.CFrame = F(q.at) * q.turn
		if eye and (q.at - eye).Magnitude < q.part.Size.Magnitude * 1.1 + 2 then
			q.part.Transparency = 1
		end
		if down or q.t > q.life then
			table.remove(self.flying, i)
		end
	end
end

-- ── the set ─────────────────────────────────────────────────────────────────────────────
function Stage:block(size: Vector3, cf: CFrame, color: Color3, material: any?, class: string?, tr: number?, round: boolean?): any
	local ok, p = pcall(function()
		local q = Instance.new(class or "Part") :: any
		q.Name = "Set"
		q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = true, false, false, false
		q.CastShadow = not self.low and size.Magnitude > 3
		q.TopSurface, q.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		q.Size, q.CFrame, q.Color, q.Material = size, cf, color, material or Enum.Material.Slate
		q.Transparency = tr or 0
		q.Parent = self.S.folder
		return q
	end)
	-- (a piece that is light is drawn as light, not as a lit block: a Beam on it, or it stays as it is)
	if ok and Shipped and not round and p.Material == Enum.Material.Neon then
		pcall(Shipped.wear, p)
	end
	return if ok then p else nil
end
-- (the same, round: an egg, a drop, a heap of snow)
function Stage:round(size: Vector3, cf: CFrame, color: Color3, material: any?, tr: number?): any
	local p = self:block(size, cf, color, material, nil, tr, true)
	if p then
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = p
	end
	return p
end
function Stage:throw(p: any, vel: Vector3, spin: number?, life: number?, gravity: number?)
	if not p then
		return
	end
	local r = self.rng
	local s = spin or 6
	table.insert(self.flying, { part = p, at = p.CFrame.Position, turn = p.CFrame - p.CFrame.Position, v = vel, spin = V(r:NextNumber(-s, s), r:NextNumber(-s, s), r:NextNumber(-s, s)), t = 0, life = life or 4, g = gravity or 60, half = math.min(p.Size.X, p.Size.Y, p.Size.Z) * 0.5, hops = 0 })
end
-- a handful of rough pieces: n of them, near `at` (spread studs), thrown `way` (studs a second)
function Stage:shards(at: Vector3, n: number, size: number, color: Color3, material: any, way: Vector3, spread: number?, o: any?)
	o = o or {}
	local r = self.rng
	for _ = 1, math.max(1, math.floor(n * self.few + 0.5)) do
		local s = size * r:NextNumber(0.35, 1.1)
		local off = V(r:NextNumber(-1, 1), r:NextNumber(-0.6, 1), r:NextNumber(-1, 1)) * (spread or 1)
		local p = self:block(V(s * r:NextNumber(0.4, 1), s * r:NextNumber(0.25, 0.6), s * r:NextNumber(0.8, 1.6)), F(at + off) * A(r:NextNumber(0, 6), r:NextNumber(0, 6), r:NextNumber(0, 6)), color:Lerp(BLACK, r:NextNumber(0, 0.28)), material, if r:NextNumber() < 0.8 then "WedgePart" else "Part")
		local v = way * r:NextNumber(0.5, 1.15) + (if off.Magnitude > 0.05 then off.Unit else UP) * (o.wild or way.Magnitude * 0.45)
		self:throw(p, v, 9, 3.5, o.g)
	end
end
function Stage:lamp(at: Vector3, color: Color3, range: number, bright: number): any
	local p = self:block(V(0.2, 0.2, 0.2), F(at), color, Enum.Material.SmoothPlastic, nil, 1)
	if not p then
		return nil
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, math.min(60, range), bright
	l.Shadows = not self.low
	-- (on Low two lamps light the scene; the rest are there for whoever holds them, and dark)
	self.lamps = (self.lamps or 0) + 1
	l.Enabled = not self.low or self.lamps <= 2
	l.Parent = p
	return l
end
-- (a blow's broken floor and its spikes stay round its feet: at a skill's full reach they stood up
-- between a low camera and the boss, big dark blocks and nothing else)
function Stage:fx(name: string, ...: any): any
	if Pieces and self.look then
		if name == "blow" then
			local at, weight, o = ...
			local own = table.clone(o or {})
			local R, t0 = own.R or self.H * 0.7, (own.t0 or 0) + (if own.frame then Pieces.FRAME or 0 else 0)
			local breaks, spikes = own.ground ~= false, own.spikes
			own.ground, own.spikes = false, nil
			local ok, why = pcall(function()
				Pieces.blow(self.look, at, weight, own)
				if breaks then
					Pieces.ground(self.look, at, math.min(R * 0.8, self.H * 0.36), { t0 = t0 })
				end
				if spikes then
					Pieces.spikes(self.look, at, math.min(R, self.H * 0.42), spikes, { t0 = t0 + 0.05 })
				end
			end)
			if not ok then
				warn("[BossSet] blow: " .. tostring(why))
			end
			return nil
		end
		local ok, r = pcall(Pieces[name], self.look, ...)
		if not ok then
			warn("[BossSet] " .. name .. ": " .. tostring(r))
		end
		return if ok then r else nil
	end
	return nil
end
function Stage:sound(name: string, at: Vector3?, o: any?)
	self.api.sound(name, at or self.foot, o or { rank = self.info.rank })
end
function Stage:shake(k: number)
	self.api.call("CombatFx", "shake", k)
end
function Stage:roar(k: number?)
	local m = self.model
	self.roared = { was = m:GetAttribute("Casting") }
	pcall(function()
		m:SetAttribute("Casting", "roar")
	end)
	self.api.call("MonsterAnim", "voice", m, "roar", { volume = k or 1.4 })
	task.delay(1.1, function()
		self:hush()
	end)
end
function Stage:hush()
	local r = self.roared
	self.roared = nil
	if r then
		pcall(function()
			if self.model:GetAttribute("Casting") == "roar" then
				self.model:SetAttribute("Casting", r.was)
			end
		end)
	end
end

-- ── the room's own lights ───────────────────────────────────────────────────────────────
local function theirs(self: any): { any }
	if self.lit then
		return self.lit
	end
	local list = {}
	pcall(function()
		for _, l in Workspace:GetDescendants() do
			if l:IsA("PointLight") or l:IsA("SpotLight") or l:IsA("SurfaceLight") then
				local p = l.Parent
				local at = p and (if p:IsA("BasePart") then p.CFrame.Position elseif p:IsA("Attachment") then p.WorldPosition else nil)
				if at and (at - self.foot).Magnitude < 130 and not l:IsDescendantOf(self.model) and not (self.S.folder and l:IsDescendantOf(self.S.folder)) and not (self.S.char and l:IsDescendantOf(self.S.char)) then
					table.insert(list, { l = l, b = l.Brightness, far = (at - self.foot).Magnitude, at = at })
				end
			end
		end
	end)
	table.sort(list, function(a, b)
		return a.far < b.far
	end)
	self.lit = list
	return list
end
-- k for all of them; or f(light: { at, far }, i, n) -> k for each
function Stage:lights(k: any)
	local list = theirs(self)
	for i, e in list do
		local x = if type(k) == "function" then k(e, i, #list) else k
		pcall(function()
			e.l.Brightness = e.b * x
		end)
	end
end

-- ── its eyes, its skin ──────────────────────────────────────────────────────────────────
function Stage:joint(name: string): any
	self.jointOf = self.jointOf or {}
	if self.jointOf[name] == nil then
		local j = self.model:FindFirstChild(name .. "Joint", true)
		self.jointOf[name] = if j and j:IsA("Motor6D") then j else false
	end
	return self.jointOf[name] or nil
end
-- where its head (or a hand) is right now
function Stage:where(name: string): Vector3
	local j = self:joint(name) or self:joint("Head") or self:joint("Body") or self:joint("Torso")
	local p = j and j.Part1
	return if p then p.CFrame.Position else self:p(0, 0, 0.85)
end
local function eyesOf(self: any): { any }
	if self.eyeParts then
		return self.eyeParts
	end
	local out = {}
	pcall(function()
		local head = self:joint("Head") or self:joint("Body") or self:joint("Torso")
		local hp = head and head.Part1
		for _, q in self.model:GetDescendants() do
			if q:IsA("BasePart") and q.Material == Enum.Material.Neon and q.Size.Magnitude < self.H * 0.2 then
				if string.find(string.lower(q.Name), "eye") or (hp and (q.CFrame.Position - hp.CFrame.Position).Magnitude < math.max(1.5, hp.Size.Magnitude * 0.8)) then
					table.insert(out, q)
				end
			end
		end
	end)
	self.eyeParts = out
	return out
end
function Stage:eyes(k: number)
	for _, q in eyesOf(self) do
		q.LocalTransparencyModifier = 1 - k
	end
	if not self.eyeLight and k > 0 then
		self.eyeLight = self:lamp(self:where("Head"), self.info.glow or self.hue, self.H * 0.7, 0)
	end
	if self.eyeLight then
		self.eyeLight.Brightness = 2.2 * k;
		(self.eyeLight.Parent :: any).CFrame = F(self:where("Head") + self.front * (self.H * 0.09))
	end
end
function Stage:skin(): { BasePart }
	if not self.skinParts then
		self.skinParts = {}
		for _, q in self.model:GetDescendants() do
			if q:IsA("BasePart") and q.Transparency < 0.98 then
				table.insert(self.skinParts, q)
			end
		end
	end
	return self.skinParts
end
-- (f gives each part how much of it is there, 0 to 1; nil shows it all again)
function Stage:hide(f: ((BasePart) -> number)?)
	self.hidden = f ~= nil
	for _, q in self:skin() do
		q.LocalTransparencyModifier = if f then 1 - math.clamp(f(q), 0, 1) else 0
	end
end
function Stage:stone(color: Color3, material: any)
	self.was = {}
	for _, q in self:skin() do
		local e: any = { q = q, c = q.Color, m = q.Material, u = math.clamp((q.CFrame.Position.Y - self.floor) / self.H, 0, 1.2) }
		pcall(function()
			e.tex = (q :: any).TextureID
		end)
		table.insert(self.was, e)
		pcall(function()
			q.Color = color:Lerp(BLACK, self.rng:NextNumber(0, 0.16))
			q.Material = material
			if e.tex and e.tex ~= "" then
				(q :: any).TextureID = ""
			end
		end)
	end
end
-- (its skin comes back from the top of its head down as k goes 0 to 1; each: what falls off there)
function Stage:unstone(k: number, each: ((Vector3, number) -> ())?)
	local left = {}
	for _, e in self.was or {} do
		if 1.2 - e.u <= k * 1.25 then
			pcall(function()
				e.q.Color, e.q.Material = e.c, e.m
				if e.tex and e.tex ~= "" then
					(e.q :: any).TextureID = e.tex
				end
			end)
			if each and k < 1 then
				each(e.q.CFrame.Position, e.q.Size.Magnitude)
			end
		else
			table.insert(left, e)
		end
	end
	self.was = left
end

-- ── the end ─────────────────────────────────────────────────────────────────────────────
-- everything put back, at once (also when it is skipped, or you fell, or the boss is gone)
function Stage:over()
	if self.done then
		return
	end
	self.done = true
	pcall(function()
		self:unstone(9)
	end)
	pcall(function()
		if self.hidden then
			self:hide(nil)
		end
	end)
	for _, q in self.orbits or {} do
		pcall(function()
			q.LocalTransparencyModifier = 0
		end)
	end
	for _, q in self.eyeParts or {} do
		pcall(function()
			q.LocalTransparencyModifier = 0
		end)
	end
	if self.lit then
		self:lights(1)
	end
	self:hush()
	-- (what was still in the air when it was skipped goes with it)
	for _, q in self.flying do
		pcall(function()
			q.part:Destroy()
		end)
	end
	self.flying = {}
	if self.stop then
		pcall(self.stop)
	end
	if Dance then
		Dance.unstage(self.model, self.state)
	end
end
-- ITS NAME, AND THE CAMERA GOES HOME. The last look at it is up with its name from `t`; when the
-- shots are done the lens flies back over your shoulder to where your own camera stands, still on
-- the boss: when it's yours again nothing has jumped (client/Cinematics handBack).
function Stage:finish(t: number, o: any?)
	local S, api = self.S, self.api
	self.P:at(t, function()
		api.card(self.info.card)
		api.call("UiSounds", "play", "bossStart")
	end)
	local focus = S.me + UP * 1.5
	local dir = flat(self.foot - S.me) or -self.front
	local dist = math.clamp((S.cam.Position - focus).Magnitude, 6, 40)
	local yours = focus - dir * dist + UP * (dist * 0.32)
	local from, at0, fov0 = self.lastEye, self.lastAt, self.lastFov
	local back = (o and o.back) or 0.95
	local way = yours - from
	local free = api.probe(from, way, way.Magnitude, self.P.ignore) >= way.Magnitude - 0.5
	if free then
		-- (a low arc, so it never goes through you)
		local bow = UP * math.min(5, way.Magnitude * 0.1) + dir:Cross(UP) * math.min(4, way.Magnitude * 0.08)
		self.P:shot(back, function(k: number)
			return from:Lerp(yours, k) + bow * math.sin(math.pi * k), at0:Lerp(focus, k * k)
		end, { ease = "inOut", fov = { fov0, S.camFov }, collide = false })
	else
		local shoulder = focus - dir * math.min(5, dist * 0.6) + dir:Cross(UP) * 1.4 + UP * 1.3
		self.P:shot(back, api.MOVES.dolly(shoulder, yours, at0, focus), { ease = "inOut", fov = { 58, S.camFov }, focus = focus })
	end
	self.t += back
	self.P.handBack = { face = self.foot }
	self.P.linger = 3
end

return BossSet
