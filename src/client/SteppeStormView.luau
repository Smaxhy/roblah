--[[
	THE STORM WALL (BitLeveling, client): server/HunterLive/SteppeStorm says when one comes, Hunter/SteppeRules.STORM
	how fast, how thick, how wide; where it stands now follows from the clock, so nobody has to be told again.

	Outside you see it for what it is: a wall of cloud over the whole land, lightning in it, dust at its foot. Inside it
	is close and loud: the light goes, dust flies past, the grass lies flat. Glass that lightning left glows on the
	ground, and in the middle a hollow sun goes along with the storm: its heart.

		View.fx(d)                    the server's word (client/SteppeWorld.fx: { fx = "steppe", storm = d })
		View.step(now, dt, eye, me)   each picture, while you are on the steppe
		View.front() -> x?            where its front is now
		View.marks(me) -> list        what the line at the top shows of it (client/SteppeHud)
		View.away()                   all of it gone
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(Shared:WaitForChild("SteppeLand")) :: any
local D = (require(Shared:WaitForChild("SteppeRules")) :: any).STORM

local View: any = { state = {} }
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local LIGHT, DUST = rgb(150, 206, 255), rgb(178, 160, 150) -- art: lightning, and the dust in the air
local pi = math.pi

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function sound(name: string, at: any, o: any?)
	pcall(function()
		client("WorldSfx").play(name, at, o or {})
	end)
end
local function fx(f: (any) -> ())
	pcall(function()
		f(client("CombatFx"))
	end)
end
local function low(): boolean
	local ok, poor = pcall(function()
		return client("SteppeWorld").low()
	end)
	return ok and poor == true
end
local function clock(): number
	local ok, t = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return if ok and type(t) == "number" then t else os.clock()
end

local s: any = nil
local glass: { [number]: any } = {}
local function part(kind: string, name: string, clear: number?): any
	local World = client("SteppeWorld")
	local from = World and World.shape(kind)
	if not from then
		return nil
	end
	local p = from:Clone()
	p.Name = name
	p.CastShadow = false
	if clear then
		p.Transparency = clear
	end
	return p
end

function View.front(): number?
	return if s then D.from + (clock() - s.t0) * D.speed else nil
end
local function within(x: number, z: number, f: number): boolean
	return x < f and x > f - D.deep and math.abs(z) < D.half and math.sqrt((x - Land.CAMP.x) ^ 2 + (z - Land.CAMP.z) ^ 2) > Land.CAMP.r + D.shelter
end
View.within = within

-- ── the light: this player's own, while they are in it ──
local function light(on: boolean)
	local f = ReplicatedStorage:FindFirstChild("BitLevelingCity")
	if not f then
		return
	end
	local key = "LightStage_" .. Land.ID
	if on then
		local is = f:GetAttribute(key)
		if is ~= "storm" then
			View.state.was = is
			f:SetAttribute(key, "storm")
		end
	elseif View.state.was ~= nil and f:GetAttribute(key) == "storm" then
		f:SetAttribute(key, View.state.was)
		View.state.was = nil
	end
end

-- ── the air in it: dust that flies past, low and fast ──
local function air(on: boolean)
	if on and not s.air then
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = "StormAir", true, false, false, false, 1, V(2, 46, 130)
		local poor = low()
		local function emitter(name: string, texture: string, rate: number, o: any)
			local e = Instance.new("ParticleEmitter")
			e.Name, e.Texture, e.Rate = name, texture, rate
			e.EmissionDirection = Enum.NormalId.Right
			for k, v in o do
				(e :: any)[k] = v
			end
			e.Parent = p
		end
		emitter("Dust", "rbxasset://textures/particles/smoke_main.dds", if poor then 9 else 22, {
			Lifetime = NumberRange.new(1.1, 1.7), Speed = NumberRange.new(76, 118), SpreadAngle = Vector2.new(5, 7), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-50, 50),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 9), NumberSequenceKeypoint.new(1, 26) }), Color = ColorSequence.new(DUST, rgb(120, 126, 158)),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.8), NumberSequenceKeypoint.new(0.7, 0.84), NumberSequenceKeypoint.new(1, 1) }), LightInfluence = 0.8,
		})
		emitter("Streaks", "rbxasset://textures/particles/sparkles_main.dds", if poor then 40 else 130, {
			Lifetime = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(130, 190), SpreadAngle = Vector2.new(3, 5), Size = NumberSequence.new(0.2), Squash = NumberSequence.new(-3),
			Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(rgb(206, 208, 226)), Transparency = NumberSequence.new(0.45), LightInfluence = 1,
		})
		p.Parent = Workspace.CurrentCamera or Workspace
		s.air = p
		pcall(function()
			s.howl = client("WorldSfx").bed("amb.wind.cold", { volume = 2.4, fadeIn = 1 })
			s.roll = client("WorldSfx").bed("amb.thunder", { volume = 1.5, fadeIn = 1 })
		end)
		sound("wind.big", nil, { volume = 1 })
	elseif not on and s.air then
		local p = s.air
		s.air = nil
		for _, e in p:GetChildren() do
			if e:IsA("ParticleEmitter") then
				e.Enabled = false
			end
		end
		task.delay(2, function()
			p:Destroy()
		end)
		for _, k in { "howl", "roll" } do
			local h = s[k]
			s[k] = nil
			pcall(function()
				if h then
					h:stop(2)
				end
			end)
		end
	end
end

-- ── what it carries ──
local function laid(id: number, at: any, secs: number)
	if glass[id] then
		return
	end
	local p = part("stormglass", "StormGlass")
	local where = Land.at(at[1], at[2], 0.3)
	glass[id] = { part = p, at = where, till = os.clock() + secs, from = os.clock(), size = p and p.Size }
	if p then
		p.CFrame = F(where) * A(0, id * 1.7, 0)
		local e = Instance.new("ParticleEmitter")
		e.Name, e.Texture, e.Rate, e.Lifetime, e.Speed = "Glow", "rbxasset://textures/particles/sparkles_main.dds", 7, NumberRange.new(0.9, 1.6), NumberRange.new(2, 6)
		e.EmissionDirection, e.Size, e.Color, e.LightEmission = Enum.NormalId.Top, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) }), ColorSequence.new(LIGHT), 1
		e.Transparency = NumberSequence.new(0.2)
		e.Parent = p
		if not low() then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = LIGHT, 22, 1.6, false
			l.Parent = p
		end
		p.Parent = s and s.folder or Workspace
	end
end
local function took(id: number)
	local q = glass[id]
	glass[id] = nil
	if q then
		sound("frost.shatter", q.at, { volume = 0.9, pitch = 1.25 })
		sound("bell.chime", q.at, { volume = 1, pitch = 1.2 })
		fx(function(C)
			C.shards(q.at + V(0, 3, 0), 9, LIGHT, 9)
			C.flash(q.at + V(0, 3, 0), LIGHT, 6)
		end)
		if q.part then
			q.part:Destroy()
		end
	end
end

function View.fx(d: any)
	if type(d) ~= "table" then
		return
	end
	if d.over then
		View.away()
	elseif tonumber(d.t0) then
		if s then
			s.t0, s.z = d.t0, tonumber(d.z) or s.z
			return
		end
		local folder = Instance.new("Folder")
		folder.Name = "SteppeStorm"
		folder.Parent = Workspace
		s = { t0 = d.t0, z = tonumber(d.z) or 0, folder = folder, walls = {}, flash = 0, k = 0 }
		View.state.on = true
		sound("thunder", nil, { volume = 0.5 })
	elseif not s then
		return
	elseif tonumber(d.glass) and type(d.at) == "table" then
		laid(d.glass, d.at, tonumber(d.secs) or 30)
	elseif tonumber(d.took) then
		took(d.took)
	elseif type(d.bolt) == "table" then
		local at = Land.at(d.bolt[1], d.bolt[2], 0.4)
		sound("thunder", at, { volume = 1.2, pitch = 1.1 })
		sound("volt.crack", at, { volume = 1.1 })
		fx(function(C)
			local up = at + V(math.random(-26, 26), 190, math.random(-26, 26))
			C.bolt(up, at, { color = LIGHT, width = 2.6, life = 0.42, jitter = 0.07 })
			C.bolt(up, at, { color = rgb(255, 255, 255), width = 1.1, life = 0.3, jitter = 0.09 })
			C.flash(at + V(0, 3, 0), LIGHT, 20)
			C.groundRing(at, LIGHT, D.bolt.r)
			C.shards(at, 10, LIGHT, 12)
			C.shakeAt(at, 0.5, 90)
		end)
	elseif tonumber(d.beat) then
		s.beat = d.beat
		s.hot = 0.4
		local at = s.sun and s.sun.CFrame.Position
		if at then
			sound("heart", at, { volume = 0.9 + d.beat * 0.6, pitch = 0.9 + d.beat * 0.5 })
			fx(function(C)
				C.groundRing(V(at.X, at.Y - 22, at.Z), LIGHT, 16 + 20 * d.beat)
			end)
		end
	elseif type(d.broke) == "table" then
		local at = Land.at(d.broke[1], d.broke[2], 24)
		s.broken = true
		if s.sun then
			s.sun:Destroy()
			s.sun = nil
		end
		sound("ab.boom", at, { volume = 1.4 })
		sound("frost.shatter", at, { volume = 1.4, pitch = 0.8 })
		fx(function(C)
			C.flash(at, rgb(255, 255, 255), 46)
			C.shards(at, 26, LIGHT, 34)
			C.groundRing(at - V(0, 23, 0), LIGHT, 60)
			C.groundRing(at - V(0, 23, 0), rgb(255, 255, 255), 34)
			for k = 1, 5 do
				C.bolt(at, at + V(math.cos(k * 1.26) * 46, 26 + 8 * (k % 2), math.sin(k * 1.26) * 46), { color = LIGHT, width = 1.4, life = 0.5, jitter = 0.1 })
			end
			C.shakeAt(at, 0.9, 160)
		end)
	end
end

-- the wall, a stretch at a time as its shapes are ready: a front that looks east, a back that looks west
local function raise()
	local W = (require(Shared:WaitForChild("SteppeCraft")) :: any).WALL
	local n = math.ceil(D.half * 2 / W)
	if #s.walls >= n * 2 or (s.no or 0) > 3 then
		return
	end
	local i = #s.walls
	local back = i >= n
	local k = i % n
	local p = part(if (k + (if back then 1 else 0)) % 2 == 0 then "stormwall1" else "stormwall2", "StormWall")
	if not p then
		s.no = (s.no or 0) + 1 -- (no meshes on this device: the dark, the dust and the light tell of it)
		return
	end
	p.CFrame = F(0, -6000, 0)
	p.Parent = s.folder
	table.insert(s.walls, { part = p, back = back, z = (k - (n - 1) / 2) * W, mid = p:GetAttribute("Mid") or V(0, D.high / 2, 0), k = k })
end
local function far(eye: Vector3, x: number, y: number, z: number): number
	return (Land.ORIGIN + V(x, y, z) - eye).Magnitude
end
function View.step(now: number, dt: number, eye: Vector3, me: Vector3?)
	for id, q in glass do
		if now > q.till or not s then
			glass[id] = nil
			if q.part then
				q.part:Destroy()
			end
		elseif q.part and now - q.from < 0.5 then
			-- (it shoots up out of the ground)
			local k = math.clamp((now - q.from) / 0.3, 0.05, 1)
			q.part.CFrame = F(q.at + V(0, q.size.Y * (k - 0.5) - 0.6, 0)) * A(0, id * 1.7, 0)
		end
	end
	if not s then
		return
	end
	local f = View.front() :: number
	raise()
	-- (it breathes: each stretch leans and swells a little by itself)
	for _, w in s.walls do
		local t = now * 0.21 + w.k * 1.7 + (if w.back then 2 else 0)
		local x = f - (if w.back then D.deep else 0) + math.sin(t) * 7
		w.part.CFrame = F(Land.ORIGIN + V(x, -26 + math.sin(t * 0.8) * 5, w.z)) * A(0, if w.back then pi / 2 else -pi / 2, 0) * F(w.mid)
	end
	local spot = me or eye
	local x, z = Land.of(spot)
	local inside = within(x, z, f)
	s.inside = inside
	light(inside)
	air(inside)
	if s.air then
		s.air.CFrame = F(eye + V(-62, 4, 0))
	end
	local G = client("SteppeWorld")
	G = G and G.parts()
	if G and G.grass then
		s.k += ((if inside then 1 else 0) - s.k) * math.min(1, dt * 1.2)
		G.grass.wind = 1 + s.k * 2.4
	end
	-- lightning in it, seen from outside, and over you
	if now >= s.flash then
		s.flash = now + 0.5 + math.random() * 1.9
		local lz = math.clamp(z + (math.random() - 0.5) * 2600, -D.half, D.half)
		local lx = if inside then x + (math.random() - 0.5) * 700 else (if x > f then f + 60 else f - D.deep - 60)
		local d = far(eye, lx, 200, lz)
		if d < 3600 then
			fx(function(C)
				local top = Land.ORIGIN + V(lx, 330 + math.random() * 170, lz)
				local foot = top + V((math.random() - 0.5) * 60, -190 - math.random() * 150, (math.random() - 0.5) * 220)
				C.bolt(top, foot, { color = LIGHT, width = math.clamp(d / 260, 2, 8), life = 0.36, jitter = 0.1 })
				C.flash(top:Lerp(foot, 0.4), LIGHT, math.clamp(d / 14, 30, 130))
			end)
			-- (the thunder comes after the light)
			task.delay(math.clamp(d / 1100, 0.05, 2.6), function()
				if s then
					sound("thunder", nil, { volume = math.clamp(1.1 - d / 3600, 0.12, 0.8), pitch = 0.8 + math.random() * 0.2 })
				end
			end)
		end
	end
	-- its heart
	if not s.broken then
		if not s.sun and #s.walls > 0 and (s.sunTry or 0) < 3 then
			s.sun = part("stormheart", "StormHeart")
			s.sunTry = (s.sunTry or 0) + (if s.sun then 0 else 1)
			if s.sun then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Shadows = LIGHT, 60, 4, false
				l.Parent = s.sun
				local e = Instance.new("ParticleEmitter")
				e.Name, e.Texture, e.Rate, e.Lifetime, e.Speed = "Glow", "rbxasset://textures/particles/sparkles_main.dds", 26, NumberRange.new(0.8, 1.6), NumberRange.new(5, 14)
				e.SpreadAngle, e.Size, e.Color, e.LightEmission = Vector2.new(180, 180), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) }), ColorSequence.new(LIGHT), 1
				e.Parent = s.sun
				s.sun.Color = rgb(214, 236, 255)
				s.sunSize = s.sun.Size
				s.sun.Parent = s.folder
			end
		end
		if s.sun then
			local hx, hz = f - D.deep * 0.5, s.z + math.sin((clock() - s.t0) / 9) * D.heart.wave
			s.hot = math.max(0, (s.hot or 0) - dt)
			local k = 1 + 0.12 * math.sin(now * 3.4) + (s.hot or 0) * 0.6 + (s.beat or 0) * 0.25
			local ground = if Land.solid(hx, hz) then (Land.y(hx, hz)) else 0
			s.sun.Size = s.sunSize * k
			s.sun.CFrame = F(Land.ORIGIN + V(hx, ground + 24 + math.sin(now * 1.3) * 2.4, hz)) * A(0, now * 0.7, 0) * A(0, 0, now * 1.4)
			s.heart = s.sun.CFrame.Position
		end
	end
end
-- what the line at the top shows of it
function View.marks(me: Vector3?): { any }
	if not s or not me then
		return {}
	end
	local f = View.front() :: number
	local x, z = Land.of(me)
	if s.inside then
		return if s.heart and not s.broken then { { at = s.heart, name = "The storm's heart", kind = "storm" } } else {}
	elseif x > f then
		return { { at = Land.ORIGIN + V(f, 0, z), name = "The storm wall", kind = "storm" } }
	end
	return {}
end
function View.away()
	View.state.on = nil
	local q = s
	if q then
		air(false)
	end
	light(false)
	s = nil
	for id, g in glass do
		glass[id] = nil
		if g.part then
			g.part:Destroy()
		end
	end
	if q then
		q.folder:Destroy()
	end
	local G = client("SteppeWorld")
	G = G and G.parts()
	if G and G.grass then
		G.grass.wind = 1
	end
end
function View.on(): boolean
	return s ~= nil
end

return View
