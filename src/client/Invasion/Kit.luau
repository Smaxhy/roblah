--[[
	WHAT THE PARTS OF THE INVASION SHARE ON A SCREEN (client/Invasion): one folder for everything they draw
	(gone in one go), one clock for everything that moves, light without blocks, the game's own effects and
	sounds, and what you plugged into Hunter/Invasion/Hooks.

		kit.root() -> Folder                 everything drawn in the world hangs in here
		kit.hold(cf, name?) -> Part          an unseen part to hang light and smoke on
		kit.beam(hold, a, b, o) -> Beam      a band of light between two places (never a block)
		kit.emit(hold, o) -> ParticleEmitter smoke, sparks, light; o.burst = n: that many at once
		kit.ring(hold, o) -> { set(r, a?) }  a ring of light: flat on the ground, or a wall of it (o.wall = how tall)
		kit.arc(hold, o) -> { set(...) }     a piece of a ring (a great swing)
		kit.curtain(hold, a, b, o)           a wall of light along a line
		kit.piece(o) -> Part                 a splinter, a slab, a shard: a wedge, never a box
		kit.round(o) -> Part                 a round one: a drum, a ball
		kit.crystal, kit.slab, kit.spikes    ice, grass, torn pieces of street and wall: Broken.luau
		kit.run(f)                           f(age, dt) every frame until it returns true
		kit.later(t, f)                      in t seconds, unless it is over by then
		kit.tween(thing, t, props, style?, dir?)
		kit.fx(name, ...)                    client/CombatFx, safely
		kit.sound(key?, cue, at?, vol?, pitch?)     your own sound for `key`, or the game's
		kit.hum(key?, cue, at?, vol?, pitch?) -> stop(fade?)      one that goes on
		kit.own(name, hold) -> boolean       your own particles (ReplicatedStorage > InvasionFx)
		kit.low() -> boolean                 a weak device: draw half of it
		kit.far(at) -> studs                 from your eye
		kit.me() -> root?                    where you stand
	Nothing here collides, is found by a blow, or is left when the invasion is over.
]]
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local V, F = Vector3.new, CFrame.new

local Kit = {}

-- (the pictures every Roblox client carries: they always load)
local DIR = "rbxasset://textures/particles/"
Kit.TEX = {
	glow = DIR .. "explosion01_implosion_main.dds", ring = DIR .. "explosion01_shockwave_main.dds", core = DIR .. "explosion01_core_main.dds",
	smoke = DIR .. "smoke_main.dds", star = DIR .. "sparkles_main.dds", fire = DIR .. "fire_main.dds", sparks = DIR .. "fire_sparks_main.dds",
}

function Kit.new(env: any): any
	local kit: any = { TEX = Kit.TEX, gone = false }
	local folder: Folder? = nil
	local moving: { any } = {}
	local loops: { any } = {}
	local mods: { [string]: any } = {}
	local client = script.Parent.Parent
	local said: { [string]: boolean } = {}

	local function sibling(name: string): any
		if mods[name] == nil then
			local ok, m = pcall(function()
				return require(client:FindFirstChild(name) :: any)
			end)
			mods[name] = if ok and m then m else false
		end
		return mods[name] or nil
	end
	kit.mod = sibling

	function kit.root(): Folder
		if not folder or not folder.Parent then
			local f = Instance.new("Folder")
			f.Name = "MonarchFx"
			f.Parent = env.fxRoot or workspace
			folder = f
		end
		return folder :: Folder
	end
	function kit.low(): boolean
		local c = sibling("CombatFx")
		return c ~= nil and c.tier ~= nil and c.tier() == "low"
	end
	function kit.eye(): Vector3
		local cam = workspace.CurrentCamera
		return if cam then cam.CFrame.Position else Vector3.zero
	end
	function kit.far(at: Vector3): number
		return (kit.eye() - at).Magnitude
	end
	function kit.me(): any
		local p = Players.LocalPlayer
		local ch = p and p.Character
		return ch and ch:FindFirstChild("HumanoidRootPart")
	end

	-- ── things in the world ──
	function kit.hold(cf: any, name: string?): any
		local p = Instance.new("Part")
		p.Name = name or "Hold"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = Vector3.one * 0.2
		p.CFrame = if typeof(cf) == "Vector3" then F(cf) else cf
		p.Parent = kit.root()
		return p
	end
	local function fade(a: any): NumberSequence
		if type(a) == "number" then
			return NumberSequence.new(a)
		elseif type(a) == "table" then
			local keys = {}
			for i, k in a do
				keys[i] = NumberSequenceKeypoint.new(k[1], k[2])
			end
			return NumberSequence.new(keys)
		end
		return a
	end
	kit.fade = fade
	function kit.beam(hold: any, a: any, b: any, o: any): any
		local a0, a1, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a0.CFrame = if typeof(a) == "Vector3" then F(a) else a
		a1.CFrame = if typeof(b) == "Vector3" then F(b) else b
		beam.Name = o.name or "Light"
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.FaceCamera = o.face ~= false
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, o.glow or 1, o.bright or 1.6
		beam.Width0, beam.Width1 = o.w0 or o.w or 1, o.w1 or o.w or 1
		beam.Color = ColorSequence.new(o.color, o.color1 or o.color)
		beam.Transparency = fade(o.alpha or 0)
		beam.Segments = o.segs or 1
		beam.ZOffset = o.z or 0
		beam.CurveSize0, beam.CurveSize1 = o.c0 or 0, o.c1 or 0
		if o.tex then
			beam.Texture = o.tex
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.TextureSpeed = o.speed or 0
		end
		a0.Parent, a1.Parent, beam.Parent = hold, hold, hold
		return beam
	end
	-- (a beam that doesn't turn to the eye lies across its ends' own Z: flat on the ground when their Y is up,
	-- standing when their Y looks sideways)
	local UP = V(0, 1, 0)
	local function bent(hold: any, o: any, n: number, from: number, to: number): any
		local rows: { any } = {}
		-- (a wall is three bands, one behind the other: thick at the foot, thin at the top)
		local bands = if o.wall then (if kit.low() then { { 0.45, 0.3 } } else { { 0.2, 0.18 }, { 0.55, 0.5 }, { 1, 0.74 } }) else { { 1, 0 } }
		for _, b in bands do
			local row: any = { tall = b[1], clear = b[2], beams = {} }
			for i = 1, n do
				row.beams[i] = kit.beam(hold, Vector3.zero, Vector3.zero, { name = o.name or "Ring", color = o.color, color1 = o.color1, face = false, w = o.w or 1, bright = o.bright or 2.2, glow = o.glow, segs = o.segs or 4, z = o.z })
			end
			table.insert(rows, row)
		end
		local ring: any = { rows = rows }
		function ring.set(r: number, alpha: number?, tall: number?, w: number?)
			local step = (to - from) / n
			local reach = 4 / 3 * math.tan(step / 4) * r
			for _, row in rows do
				local high = (tall or o.wall or 0) * row.tall
				local clear = NumberSequence.new(math.clamp(1 - (1 - (alpha or 0)) * (1 - row.clear), 0, 1))
				for i, beam in row.beams do
					local a0, a1 = from + (i - 1) * step, from + i * step
					local o0, o1 = V(math.cos(a0), 0, math.sin(a0)), V(math.cos(a1), 0, math.sin(a1))
					local t0, t1 = V(-o0.Z, 0, o0.X), V(-o1.Z, 0, o1.X)
					local lift = V(0, high / 2 + (o.up or 0), 0)
					beam.Attachment0.CFrame = CFrame.fromMatrix(o0 * r + lift, t0, if o.wall then o0 else UP)
					beam.Attachment1.CFrame = CFrame.fromMatrix(o1 * r + lift, t1, if o.wall then o1 else UP)
					beam.CurveSize0, beam.CurveSize1 = reach, reach
					local width = if o.wall then high else w or o.w or 1
					beam.Width0, beam.Width1 = width, width
					beam.Transparency = clear
				end
			end
		end
		return ring
	end
	function kit.ring(hold: any, o: any): any
		return bent(hold, o, if kit.low() then 6 else o.n or 10, 0, math.pi * 2)
	end
	-- (o.angle degrees round the hold's own -Z)
	function kit.arc(hold: any, o: any): any
		local half = math.rad(o.angle) / 2
		return bent(hold, o, math.max(2, math.ceil(o.angle / 40)), -math.pi / 2 - half, -math.pi / 2 + half)
	end
	function kit.curtain(hold: any, a: Vector3, b: Vector3, o: any): any
		local along = b - a
		along = if along.Magnitude > 1e-3 then along.Unit else V(1, 0, 0)
		local side = V(-along.Z, 0, along.X)
		local rows = {}
		for _, band in if kit.low() then { { 0.5, 0.35 } } else { { 0.25, 0.15 }, { 0.6, 0.45 }, { 1, 0.72 } } do
			table.insert(rows, { tall = band[1], clear = band[2], beam = kit.beam(hold, a, b, { name = o.name or "Wall", color = o.color, face = false, w = 1, bright = o.bright or 1.8, glow = o.glow }) })
		end
		local wall: any = {}
		function wall.set(tall: number, alpha: number)
			for _, r in rows do
				local high = math.max(0.02, tall * r.tall)
				r.beam.Attachment0.CFrame = CFrame.fromMatrix(a + V(0, high / 2, 0), along, side)
				r.beam.Attachment1.CFrame = CFrame.fromMatrix(b + V(0, high / 2, 0), along, side)
				r.beam.Width0, r.beam.Width1 = high, high
				r.beam.Transparency = NumberSequence.new(math.clamp(1 - (1 - alpha) * (1 - r.clear), 0, 1))
			end
		end
		return wall
	end
	function kit.emit(hold: any, o: any): any
		local e = Instance.new("ParticleEmitter")
		e.Name = o.name or "Bits"
		e.Texture = o.tex or Kit.TEX.glow
		e.Color = if typeof(o.color) == "ColorSequence" then o.color else ColorSequence.new(o.color, o.color1 or o.color)
		e.Size = if type(o.size) == "table" then fade(o.size) elseif typeof(o.size) == "NumberSequence" then o.size else NumberSequence.new(o.size or 1)
		e.Transparency = fade(o.alpha or { { 0, 1 }, { 0.15, 0.3 }, { 1, 1 } })
		e.Lifetime = NumberRange.new(o.life and o.life[1] or 1, o.life and o.life[2] or (o.life and o.life[1] or 1))
		e.Speed = NumberRange.new(o.speed and o.speed[1] or 0, o.speed and o.speed[2] or (o.speed and o.speed[1] or 0))
		e.SpreadAngle = Vector2.new(o.spread or 0, o.spread or 0)
		e.EmissionDirection = o.dir or Enum.NormalId.Top
		e.Acceleration = o.accel or Vector3.zero
		e.Drag = o.drag or 0
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-(o.spin or 30), o.spin or 30)
		e.LightEmission, e.LightInfluence = o.glow or 1, o.lit or 0
		e.Brightness = o.bright or 1
		e.ZOffset = o.z or 0
		if o.flat then
			e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		elseif o.along then
			e.Orientation = Enum.ParticleOrientation.VelocityParallel
		end
		if o.squash then
			e.Squash = NumberSequence.new(o.squash)
		end
		local k = if kit.low() then 0.5 else 1
		e.Rate = (o.rate or 0) * k
		e.Parent = hold
		if o.burst then
			kit.burst(e, o.burst)
		end
		return e
	end
	function kit.burst(e: any, n: number)
		local W = sibling("FxWatch")
		local m = math.max(1, math.floor(n * (if kit.low() then 0.5 else 1) + 0.5))
		if W and W.emit then
			pcall(W.emit, e, m)
		else
			pcall(e.Emit, e, m)
		end
	end
	-- a splinter, a slab, a shard (o: size, cf, color, material?, alpha?, name?, flip?)
	function kit.piece(o: any): any
		local p: any = Instance.new(if o.corner then "CornerWedgePart" else "WedgePart")
		p.Name = o.name or "Shard"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, o.shadow == true
		p.Size, p.CFrame, p.Color = o.size, o.cf, o.color
		p.Material = o.material or Enum.Material.SmoothPlastic
		p.Transparency = o.alpha or 0
		p.Parent = o.parent or kit.root()
		return p
	end
	function kit.round(o: any): any
		local p = Instance.new("Part")
		p.Name = o.name or "Round"
		p.Shape = if o.ball then Enum.PartType.Ball else Enum.PartType.Cylinder
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, o.shadow == true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color = o.size, o.cf, o.color
		p.Material = o.material or Enum.Material.SmoothPlastic
		p.Transparency, p.Reflectance = o.alpha or 0, o.shine or 0
		p.Parent = o.parent or kit.root()
		return p
	end
	function kit.light(hold: any, color: Color3, range: number, bright: number): any
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = color, math.min(range, 60), bright
		l.Shadows = false
		l.Parent = hold
		return l
	end

	-- ── time ──
	function kit.run(f: (number, number) -> any, name: string?): any
		local row = { f = f, age = 0, name = name or "?" }
		table.insert(moving, row)
		return row
	end
	function kit.stop(row: any)
		if row then
			row.dead = true
		end
	end
	function kit.later(t: number, f: () -> ()): any
		return kit.run(function(age)
			if age >= t then
				f()
				return true
			end
			return nil
		end, "later")
	end
	function kit.tween(thing: any, t: number, props: any, style: any?, dir: any?): any
		local tw = TweenService:Create(thing, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
		tw:Play()
		return tw
	end
	-- (a thing that is only there for a moment)
	function kit.gone_in(thing: any, t: number)
		kit.later(t, function()
			thing:Destroy()
		end)
	end
	function kit.step(_self: any, dt: number)
		local n = #moving
		for i = 1, n do
			local row = moving[i]
			if row and not row.dead then
				row.age += dt
				local ok, done = pcall(row.f, row.age, dt)
				if not ok and not said[row.name] then
					said[row.name] = true
					warn("[Invasion] " .. row.name .. ": " .. tostring(done))
				end
				if not ok or done then
					row.dead = true
				end
			end
		end
		for i = #moving, 1, -1 do
			if moving[i].dead then
				table.remove(moving, i)
			end
		end
	end

	-- ── the game's own effects ──
	function kit.fx(name: string, ...)
		local c = sibling("CombatFx")
		local f = c and c[name]
		if f then
			local ok, err = pcall(f, ...)
			if not ok and not said[name] then
				said[name] = true
				warn("[Invasion] fx " .. name .. ": " .. tostring(err))
			end
		end
	end

	-- ── what you plugged in (Hunter/Invasion/Hooks) ──
	-- (asked for once: one that doesn't come is said once, and the game's own is used)
	local asked: { [string]: boolean } = {}
	local late: { [string]: { any } } = {}
	-- lost: called if it turns out only later that it doesn't come: put the game's own there after all
	function kit.id(group: string, name: string?, lost: (() -> ())?): string?
		local t = name and env.hooks[group]
		local id = t and t[name]
		if type(id) == "number" then
			id = "rbxassetid://" .. id
		end
		if type(id) ~= "string" or id == "" then
			return nil
		end
		if asked[id] == nil then
			asked[id] = true
			task.spawn(function()
				pcall(function()
					ContentProvider:PreloadAsync({ id } :: any, function(_, status)
						if status == Enum.AssetFetchStatus.Failure then
							asked[id] = false
							for _, f in late[id] or {} do
								pcall(f)
							end
							late[id] = nil
							warn(string.format("[Invasion] Hooks.%s.%s (%s) didn't load: the game's own is used", group, tostring(name), id))
						end
					end)
				end)
			end)
		end
		if asked[id] and lost then
			late[id] = late[id] or {}
			table.insert(late[id], lost)
		end
		return if asked[id] then id else nil
	end
	-- all of them, as the warning starts: a minute later, when they are needed, it is known which of them come
	function kit.ask()
		for _, group in { "sky", "sounds", "anims" } do
			for name in env.hooks[group] or {} do
				kit.id(group, name)
			end
		end
	end
	function kit.own(name: string, hold: any): boolean
		local want = env.hooks.particles and env.hooks.particles[name]
		if type(want) ~= "string" or want == "" then
			return false
		end
		local box = ReplicatedStorage:FindFirstChild("InvasionFx")
		local src = box and box:FindFirstChild(want)
		if not src then
			if not said["own" .. want] then
				said["own" .. want] = true
				warn(string.format("[Invasion] Hooks.particles.%s: no '%s' in ReplicatedStorage > InvasionFx: the game's own is used", name, want))
			end
			return false
		end
		local copy = src:Clone()
		copy.Parent = hold
		for _, d in { copy, unpack(copy:GetDescendants()) } do
			if d:IsA("ParticleEmitter") and d.Rate <= 0 then
				d:Emit(tonumber(d:GetAttribute("EmitCount")) or 12)
			end
		end
		return true
	end

	-- ── sound ──
	function kit.sound(key: string?, cue: string?, at: Vector3?, vol: number?, pitch: number?)
		local mine = kit.id("sounds", key)
		if mine then
			env.sound(mine, at or kit.eye(), vol or 0.8, 1)
		elseif cue then
			-- (never a chime: client/FilmBank says what a film plays there, or nothing)
			local W = sibling("WorldSfx")
			local to = if W and W.CAST then W.CAST[cue] else nil
			if to then
				env.sound(to[1], at, (vol or 1) * to[2], to[3])
			elseif to == nil then
				env.sound(cue, at, vol or 1, pitch or 1)
			end
			-- (what a film would lay under it: everywhere if it is, else where it happens)
			local M = sibling("MovieSfx")
			if M then
				pcall(M.with, cue, at, vol, nil, at ~= nil)
			end
		end
	end
	function kit.hum(key: string?, cue: string?, at: Vector3?, vol: number?, pitch: number?): (number?) -> ()
		local row: any, over = nil, false
		local function ours()
			local W = sibling("WorldSfx")
			if cue and W and W.loop then
				local ok, h = pcall(W.loop, cue, at, { volume = vol or 1, pitch = pitch or 1, fadeIn = 1.5 })
				row = if ok then h else nil
			end
		end
		local mine = kit.id("sounds", key, function()
			if not over then
				if row then
					row:stop(0)
				end
				row = nil
				ours()
			end
		end)
		if mine then
			local s = Instance.new("Sound")
			s.Name, s.SoundId, s.Looped, s.Volume = "Own", mine, true, vol or 0.6
			s.Parent = if at then kit.hold(at, "Sound") else kit.root()
			pcall(s.Play, s)
			row = { stop = function(_self: any, t: number?)
				if t and t > 0 then
					kit.tween(s, t, { Volume = 0 })
					task.delay(t, function()
						s:Destroy()
					end)
				else
					s:Destroy()
				end
			end }
		else
			ours()
		end
		local function stop(t: number?)
			over = true
			if row then
				local r = row
				row = nil
				pcall(function()
					r:stop(t or 0)
				end)
			end
		end
		table.insert(loops, stop)
		return stop
	end

	-- a number that is nearly random and always the same for the same key (a picture that doesn't jump about)
	function kit.noise(i: number, k: number): number
		local x = math.sin(i * 127.1 + k * 311.7) * 43758.5453
		return x - math.floor(x)
	end

	function kit.clear(_self: any)
		kit.clearBroken()
		kit.gone = true
		table.clear(moving)
		for _, stop in loops do
			stop(0.4)
		end
		table.clear(loops)
		if folder then
			folder:Destroy()
			folder = nil
		end
	end
	local broken: any = require(script.Parent:WaitForChild("Broken"))
	broken.add(kit)
	return kit
end

return Kit
