--[[
	THE AURA OF A FORM (BitLeveling, ORIGINAL; client/FormFx): what burns round somebody while it is on.

		FormAura.on(ch, look, tier, o)    o = { mine, low }   -> it rises over a third of a second
		FormAura.surge(ch, k, seconds)    k times as much of it for a moment (the burst, a last blow)
		FormAura.off(ch)                  it thins out and is gone
		FormAura.step(now)                (client/FormFx's own clock) the arcs, streaks and rings of each kind

	A SHEATH, NEVER A SHELL: tall soft flames in the form's own color rise off the feet BEHIND the body
	(ParticleEmitter.ZOffset, away from the camera whichever way you look), a hot thin line of them right at
	its edge, and nothing before the face or the fight. Then what each kind breathes (KIND): sparks and
	cinders, stars, snow, petals, motes of stone, arcs from the ground to the shoulders. One light, your own.
	Roblox's own pictures only (client/FxShipped), so it is there in every place. On a weak device: your own
	sheath, thinner, and nobody else's. "Auras" off in the settings (Kit.auras): none at all.
]]
local FormAura = {}
local V, CF = Vector3.new, CFrame.new
local cos, sin, pi, clamp = math.cos, math.sin, math.pi, math.clamp
local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new

local Shipped: any = nil
local function pics(): any
	if not Shipped then
		Shipped = require(script.Parent:WaitForChild("FxShipped")) :: any
	end
	return Shipped
end
local function wanted(): boolean
	local ok, is = pcall(function()
		return (require(script.Parent:WaitForChild("UI"):WaitForChild("Kit")) :: any).auras ~= false
	end)
	return not ok or is
end

-- the sheath: tex, how tall its flames are drawn out, how fast they climb, how wide; edge: the hot line of
-- it; mote: what flies in it { tex, size, up, wide, n, fall }; beat: what comes now and then, and how often
local KIND: { [string]: any } = {
	fire = { tex = "fire", tall = 0.9, up = 9, size = 2.9, n = 1.15, mote = { tex = "sparks", size = 0.5, up = 11, wide = 26, n = 16 }, beat = "tongue", every = 0.5 },
	light = { tex = "glow", tall = 1.7, up = 7, size = 2.6, n = 1, mote = { tex = "star", size = 0.42, up = 4.5, wide = 20, n = 12 }, beat = "ring", every = 1.3 },
	wind = { tex = "smoke", tall = 0.7, up = 7.5, size = 3.1, n = 1.1, mote = { tex = "glow", size = 0.3, up = 7, wide = 40, n = 9 }, beat = "wisp", every = 0.45 },
	bolt = { tex = "glow", tall = 2.1, up = 13, size = 2.1, n = 1.15, mote = { tex = "star", size = 0.34, up = 9, wide = 60, n = 14 }, beat = "arc", every = 0.22 },
	ice = { tex = "smoke", tall = 0.5, up = 4.2, size = 3.1, n = 1, mote = { tex = "star", size = 0.32, up = -2.4, wide = 50, n = 14, high = true }, beat = "ring", every = 1.5 },
	stone = { tex = "smoke", tall = 0.4, up = 4.6, size = 3, n = 1, mote = { tex = "sparks", size = 0.42, up = 5, wide = 30, n = 12 }, beat = "ring", every = 1.2 },
	blades = { tex = "glow", tall = 2.4, up = 10, size = 2.1, n = 1.15, mote = { tex = "star", size = 0.36, up = 8, wide = 14, n = 10 }, beat = "streak", every = 0.3 },
}
FormAura.KIND = KIND

local live: { [any]: any } = {}
local function ramp(p: any, k: number)
	for _, e in p.emitters do
		e.pe.Rate = e.rate * k
	end
end
local function emitter(host: BasePart, name: string, props: any): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	pe.Name = name
	for k, v in props do
		(pe :: any)[k] = v
	end
	pe.LightInfluence = 0
	pe.Rate = 0
	pe.Parent = host
	return pe
end

function FormAura.on(ch: Model, look: any, tier: number, o: any?)
	local opt = o or {}
	local root = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	FormAura.off(ch, true)
	if not root or not wanted() or (opt.low and not opt.mine) then
		return
	end
	local S = pics()
	local K = KIND[look.rise] or KIND.light
	local hue: Color3, hot: Color3 = look.hue, look.accent
	local deep = hue:Lerp(Color3.new(), 0.35)
	-- (it is born round the feet and up to the waist: a flat box there, and nothing of it to see)
	local host = Instance.new("Part")
	host.Name = "FormAura"
	host.Size = V(3.9, 2.2, 2.6)
	host.Transparency = 1
	host.CanCollide, host.CanTouch, host.CanQuery, host.Massless, host.CastShadow, host.Anchored = false, false, false, true, false, false
	local at = CF(0, -1.9, 0)
	host.CFrame = root.CFrame * at
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = root, host, at
	w.Parent = host
	local more = (0.8 + 0.18 * tier) * (if opt.low then 0.4 elseif opt.mine then 1 else 0.6)
	local big = 1 + 0.1 * tier
	local list = {}
	local function add(name: string, rate: number, props: any)
		table.insert(list, { pe = emitter(host, name, props), rate = rate * more })
	end
	add("Sheath", 34 * K.n, {
		Texture = S.shown(S.TEX[K.tex]), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hot:Lerp(hue, 0.55)), ColorSequenceKeypoint.new(0.3, hue), ColorSequenceKeypoint.new(1, deep) }),
		Size = NS({ NK(0, K.size * 0.6 * big), NK(0.25, K.size * 1.15 * big), NK(1, K.size * 0.25 * big) }),
		Squash = NS({ NK(0, K.tall * 0.4), NK(1, K.tall) }),
		Transparency = NS({ NK(0, 1), NK(0.12, 0.2), NK(0.5, 0.46), NK(1, 1) }),
		Lifetime = NumberRange.new(0.55, 0.95), Speed = NumberRange.new(K.up * 0.75 * big, K.up * 1.2 * big), SpreadAngle = Vector2.new(7, 7),
		Acceleration = V(0, 5, 0), EmissionDirection = Enum.NormalId.Top, Rotation = NumberRange.new(-8, 8), LightEmission = 0.8, Brightness = 2, ZOffset = -1.7,
		VelocityInheritance = 0.25, LockedToPart = false,
	})
	add("Edge", 20 * K.n, {
		Texture = S.shown(S.TEX.glow), Color = ColorSequence.new(hot, hue),
		Size = NS({ NK(0, 1 * big), NK(0.3, 1.5 * big), NK(1, 0.1) }), Squash = NS(2.6),
		Transparency = NS({ NK(0, 1), NK(0.15, 0.35), NK(1, 1) }),
		Lifetime = NumberRange.new(0.28, 0.5), Speed = NumberRange.new(K.up, K.up * 1.7), SpreadAngle = Vector2.new(4, 4), EmissionDirection = Enum.NormalId.Top,
		LightEmission = 1, Brightness = 2.4, ZOffset = -1.1, VelocityInheritance = 0.35, LockedToPart = false,
	})
	local M = K.mote
	add("Motes", M.n, {
		Texture = S.shown(S.TEX[M.tex]), Color = ColorSequence.new(hot, hue),
		Size = NS({ NK(0, M.size * 0.5), NK(0.2, M.size * big), NK(1, 0.02) }), Transparency = NS({ NK(0, 0.05), NK(0.7, 0.2), NK(1, 1) }),
		Lifetime = NumberRange.new(0.7, 1.5), Speed = NumberRange.new(math.abs(M.up) * 0.5, math.abs(M.up) * 1.2), SpreadAngle = Vector2.new(M.wide, M.wide), Drag = 0.8,
		Acceleration = V(0, if M.up < 0 then -3 else 2.5, 0), EmissionDirection = Enum.NormalId.Top, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120),
		LightEmission = 1, Brightness = 2.6, ZOffset = 0.2, VelocityInheritance = 0.2, LockedToPart = false,
	})
	local light: PointLight? = nil
	if opt.mine or (tier >= 3 and not opt.low) then
		light = Instance.new("PointLight")
		local l = light :: PointLight
		l.Name, l.Color, l.Range, l.Brightness, l.Shadows = "FormAuraLight", hue, 13 + tier * 2, 0, false
		l.Parent = host
	end
	host.Parent = workspace.CurrentCamera or workspace
	live[ch] = { host = host, root = root, emitters = list, light = light, look = look, kind = K, tier = tier, mine = opt.mine, low = opt.low, up = 0, k = 1, nextT = 0, n = 0 }
end
function FormAura.surge(ch: any, k: number, seconds: number)
	local a = live[ch]
	if a then
		a.k, a.kFor, a.kAll = k, seconds, seconds
	end
end
function FormAura.off(ch: any, now: boolean?)
	local a = live[ch]
	if not a then
		return
	end
	live[ch] = nil
	if now then
		a.host:Destroy()
		return
	end
	for _, e in a.emitters do
		e.pe.Rate = 0
		e.pe.Enabled = false
	end
	if a.light then
		a.light:Destroy()
	end
	task.delay(1.6, function()
		a.host:Destroy()
	end)
end
function FormAura.of(ch: any): any
	return live[ch]
end

-- what comes now and then: strokes of light, client/FxPieces'. (P: its look, floor: under the feet)
local BEAT: { [string]: (any, any, Vector3, Vector3, number, any) -> () } = {}
function BEAT.tongue(X, P, floor, _root, a, look)
	-- (one long flame that breaks away behind)
	local from = floor + V(cos(a) * 1.3, 0.6, sin(a) * 1.3)
	X.line(P, from, from + V(cos(a) * 0.7, 6.4, sin(a) * 0.7), 0.7, 0.04, 0.45, { bend = V(-sin(a), 0, cos(a)) * 1.4, color = look.accent, color1 = look.hue })
end
function BEAT.ring(X, P, floor, _root, _a, _look)
	X.ring(P, floor, 5)
end
function BEAT.wisp(X, P, floor, _root, a, look)
	X.tail(P, function(t: number): Vector3
		local b = a + t * 8
		return floor + V(cos(b) * (2.3 - t * 0.8), 0.4 + t * 7.4, sin(b) * (2.3 - t * 0.8))
	end, 0.75, { w = 0.34, lag = 0.22, color = look.accent, color1 = look.hue })
end
function BEAT.arc(X, P, floor, root, a, _look)
	local b = a * 1.7
	X.bolt(P, floor + V(cos(a) * 2.6, 0.05, sin(a) * 2.6), root + V(cos(b) * 1.3, sin(a * 3) * 1.6 + 0.6, sin(b) * 1.1), { w = 0.26, life = 0.14 })
end
function BEAT.streak(X, P, _floor, root, a, look)
	local from = root + V(cos(a) * 1.9, -2.4, sin(a) * 1.9)
	X.line(P, from, from + V(0, 5.6 + sin(a * 5) * 1.4, 0), 0.05, 0.22, 0.26, { grow = true, color = look.accent, color1 = look.hue })
end

function FormAura.step(dt: number, now: number, look: (any, any) -> any, X: any)
	local cam = workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else nil
	for ch, a in live do
		if not a.host.Parent or not a.root.Parent then
			live[ch] = nil
			a.host:Destroy()
			continue
		end
		-- (it rises, and a surge of it falls back to what it is)
		local was = a.up * a.k
		a.up = clamp(a.up + dt / 0.35, 0, 1)
		if a.kFor then
			a.kFor -= dt
			if a.kFor <= 0 then
				a.k, a.kFor = 1, nil
			else
				a.k = 1 + (a.k - 1) * clamp(a.kFor / a.kAll, 0, 1) ^ 0.1
			end
		end
		local far = if eye then (eye - a.root.CFrame.Position).Magnitude else 0
		local k = if far > 160 then 0 else a.up * a.k * (if far > 80 then 0.5 else 1)
		if k ~= a.was or was ~= a.up * a.k then
			a.was = k
			ramp(a, k)
			if a.light then
				a.light.Brightness = 1.3 * math.min(k, 2)
			end
		end
		if now >= a.nextT and a.up >= 1 and far < 70 then
			a.nextT = now + a.kind.every * (if a.mine then 1 else 1.8) * (if a.low then 2.5 else 1) * (1.2 - 0.12 * a.tier)
			a.n += 1
			local P = look(ch, a)
			if P then
				pcall(BEAT[a.kind.beat], X, P, V(a.root.CFrame.Position.X, P.floor + 0.1, a.root.CFrame.Position.Z), a.root.CFrame.Position, a.n * 2.4 % (pi * 2), a.look)
			end
		end
	end
end
function FormAura.count(): number
	local n = 0
	for _ in live do
		n += 1
	end
	return n
end
return FormAura
