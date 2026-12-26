--[[
	THE ULTIMATES ONLY THE FORM HAS, DRAWN (BitLeveling, ORIGINAL; Hunter/Forms says what they are,
	server/HunterLive/Reigns/FormUlts and each Monarch's `awake` do them). One function a beat, as the
	server says it: CLASS[form][ev](d, I), REIGN[form][ev](d, I). Big solid shapes first, then
	client/FxPieces' own pieces: nothing here is a second effects system.
		FormUltFx.join(ON, G, tools)      client/ReignFx, as client/PlayFx starts
]]
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local FormUltFx = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local STEEL, EDGE, GRIP = rgb(170, 184, 210), rgb(240, 246, 255), rgb(46, 50, 74)
local ICE, PALE = rgb(132, 196, 240), rgb(226, 244, 255)
local ROCK, SLATE = rgb(128, 116, 102), rgb(92, 84, 78)
local EMBER, COAL = rgb(255, 104, 34), rgb(96, 30, 18)
local GOLD, IVORY = rgb(255, 194, 92), rgb(255, 246, 220)
local QUILL, AZURE = rgb(236, 244, 250), rgb(120, 186, 226)
local G: any, X: any = nil, nil

-- one thing moving for `life` seconds: f(t, k)
local function run(life: number, f: (number, number) -> (), after: (() -> ())?)
	local t = 0
	local c: any
	c = RunService.RenderStepped:Connect(function(dt: number)
		t += dt
		local ok, err = pcall(f, math.min(t, life), math.min(1, t / life))
		if not ok or t >= life then
			c:Disconnect()
			if not ok then
				warn("[FormUltFx] " .. tostring(err))
			end
			if after then
				after()
			end
		end
	end)
end
local function ease(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function solid(as: string, s: Vector3, color: Color3, life: number, mat: Enum.Material?, tr: number?): BasePart
	return G.solid({ As = as, Size = s, Color = color, Material = mat or Enum.Material.SmoothPlastic, Transparency = tr or 0, CFrame = CF(0, -500, 0) }, life)
end
-- a sword of any size: its grip at the frame's middle, its point up its Y
local function sword(L: number, w: number, life: number, a: Color3?, b: Color3?): (CFrame, number?) -> ()
	local list = {
		{ solid("blade", V(w / 2, L * 0.86, w * 0.16), a or STEEL, life, Enum.Material.Metal), CF(-w / 4, L * 0.57, 0) },
		{ solid("edge", V(w / 2, L * 0.86, w * 0.16), b or EDGE, life), CF(w / 4, L * 0.57, 0) },
		{ solid("rod", V(w * 2, w * 0.3, w * 0.3), GRIP, life, Enum.Material.Metal), CF(0, L * 0.14, 0) },
		{ solid("rod", V(w * 0.26, L * 0.14, w * 0.26), GRIP, life), CF(0, L * 0.07, 0) },
	}
	return function(cf: CFrame, tr: number?)
		for _, x in list do
			if x[1].Parent then
				G.put(x[1], cf * x[2])
				if tr then
					x[1].Transparency = tr
				end
			end
		end
	end
end
local function fadeAll(parts: { BasePart }, k: number)
	for _, p in parts do
		if p.Parent then
			p.Transparency = k
		end
	end
end
local function shake(I: any, amount: number, deg: number)
	if I.me then
		pcall(function()
			local C = require(script.Parent:WaitForChild("CombatFx")) :: any
			C.shake(amount)
			C.punch(deg)
		end)
	end
end
local function under(I: any, p: Vector3): Vector3
	return V(p.X, I.floor, p.Z)
end
local function look(I: any, hue: Color3, accent: Color3?): any
	local P = G.look(I, hue)
	if accent then
		P.accent = accent
	end
	P.few = P.low or not I.me -- (somebody else's, or a small phone: the same shape out of fewer pieces)
	return P
end
local function body(I: any): Vector3
	return I.caster()
end
-- a blow as an ultimate lands, sized to its real reach. The camera is its caster's own
local function boom(P: any, I: any, at: Vector3, R: number, w: number, o: any?)
	local x = o or {}
	x.R, x.quiet = R * 0.62, true
	if I.me and x.black then
		x.frame = { I.model }
	end
	X.blow(P, at, w, x)
	X.shockwall(P, at, R, { t0 = 0.03 })
	shake(I, if w >= 6 then 0.75 else 0.45, if w >= 6 then -6 else -4)
end

local CLASS: { [string]: { [string]: (any, any) -> () } } = {}
local REIGN: { [string]: { [string]: (any, any) -> () } } = {}

-- ── FIGHTER: a blade three storeys long ──
local FIRE = rgb(232, 88, 52)
CLASS.skyline = {
	raise = function(d, I)
		local P = look(I, FIRE, IVORY)
		local at = I.at + V(0, 1, 0)
		if d.k == 1 then
			-- (it goes up behind you and comes down in front of you, as long as the street it opens)
			local L = math.min(90, (I.to - I.at).Magnitude)
			local set = sword(L, 4.6, 0.75)
			local face = CFrame.lookAt(at, at + I.dir)
			run(0.7, function(t)
				local k = math.clamp(t / 0.24, 0, 1)
				set(face * A(rad(-88 * k * k * k + 14 * (1 - k)), 0, 0) * CF(0, 1, 0), if t > 0.36 then ease((t - 0.36) / 0.34) else 0)
			end)
			X.gather(P, function(): Vector3
				return body(I) + V(0, 6, 0)
			end, 0.24, { R = 12 })
			G.sound("heavy.whoosh", at, 0.8, 0.7)
		else
			local R = I.radius
			local set = sword(R, 3.6, 0.7)
			run(0.62, function(t)
				local k = ease(t / 0.36)
				local c = body(I) + V(0, 0.6, 0)
				set(CFrame.lookAt(c, c + I.dir) * A(0, rad(-100 - 400 * k), 0) * A(rad(-90), 0, 0) * CF(0, 1, 0), if t > 0.34 then ease((t - 0.34) / 0.28) else 0)
			end)
			G.sound("heavy.whoosh", at, 0.8, 0.95)
		end
	end,
	fall = function(d, I)
		local P = look(I, FIRE, IVORY)
		local a, b = under(I, I.at), under(I, I.to)
		X.split(P, a + I.dir * 3, b, { w = math.min(9, I.radius * 0.7), speed = 420, life = 1.6 })
		local L = (b - a).Magnitude
		for i = 1, 3 do
			X.core(P, a + I.dir * L * i / 3.4 + V(0, 1, 0), 7, { t0 = i * 0.03 })
		end
		X.ring(P, a + I.dir * L * 0.55, 16, { t0 = 0.04 })
		X.sparks(P, a + I.dir * L * 0.4, 12, { n = 26 * P.q })
		X.mark(P, a + I.dir * L * 0.5, 9, 4)
		G.sound("ab.boom.big", I.at, 0.85, 1)
		shake(I, 0.6, -5)
	end,
	round = function(d, I)
		local P = look(I, FIRE, IVORY)
		local at = under(I, I.at)
		X.ring(P, at, I.radius * 1.1)
		X.ring(P, at + V(0, 3, 0), I.radius * 0.9, { t0 = 0.05 })
		X.shockwall(P, at, I.radius, { h = 1.35 })
		X.dust(P, at, I.radius * 0.8)
		X.sparks(P, at, I.radius * 0.6, { n = 20 * P.q })
		G.sound("blade.hit", I.at, 0.8, 0.7)
		shake(I, 0.4, -3)
	end,
	leap = function(d, I)
		local P = look(I, FIRE, IVORY)
		local time = d.time or 0.5
		local a, b = I.at, V(I.to.X, I.at.Y, I.to.Z)
		local L = I.radius * 1.5
		local set = sword(L, 5, time + 0.6)
		local face = CFrame.lookAt(Vector3.zero, I.dir)
		-- (over the top, point down, and into the floor to the guard)
		run(time + 0.55, function(t)
			local k = math.clamp(t / time, 0, 1)
			local at = a:Lerp(b, ease(k)) + V(0, 6 + sin(k * pi) * 16 + (1 - k * k * k * k) * 10, 0)
			set(CF(at + V(0, L * 0.72 - 6, 0)) * face * A(rad(180 * ease(k * 1.6)), 0, 0), if t > time + 0.1 then ease((t - time - 0.1) / 0.45) else 0)
		end)
		X.gather(P, function(): Vector3
			return body(I) + V(0, 5, 0)
		end, time, { R = 16, big = 1.5 })
		G.sound("heavy.whoosh", a, 0.8, 0.6)
	end,
	crash = function(d, I)
		local P = look(I, FIRE, IVORY)
		boom(P, I, under(I, I.at), I.radius, 6, { spikes = "blade", black = true })
		X.beam(P, under(I, I.at), under(I, I.at) + V(0, 60, 0), 3.4, { hold = 0.16, tap = true })
		G.sound("ab.boom.big", I.at, 1, 0.75)
	end,
}

-- ── MAGE: the sky comes down, and goes where you look ──
local VIOLET = rgb(140, 112, 255)
local pillars: { [string]: any } = {}
CLASS.skydown = {
	open = function(d, I)
		local P = look(I, VIOLET, rgb(255, 236, 190))
		local R, life = I.radius, (d.time or 4) + 1.2
		local h = { at = under(I, I.at), to = under(I, I.at), over = nil :: number? }
		pillars[tostring(d.player)] = h
		local parts = {
			{ solid("rod", V(R * 0.42, 90, R * 0.42), P.hot:Lerp(Color3.new(1, 1, 1), 0.5), life, Enum.Material.Neon), 0.42 },
			{ solid("rod", V(R * 0.9, 90, R * 0.9), P.hot, life, Enum.Material.Neon, 0.62), 0.9 },
			{ solid("rod", V(R * 1.5, 90, R * 1.5), P.hue, life, Enum.Material.Neon, 0.8), 1.5 },
		}
		-- (shards wheeling at its true edge: where it burns is never a guess)
		local n = if P.few then 5 else 10
		local shards = {}
		for i = 1, n do
			shards[i] = { solid("blade", V(0.5, 3.4, 0.24), P.hue, life), solid("edge", V(0.5, 3.4, 0.24), P.hot, life) }
		end
		local nextRing = 0
		run(life, function(t)
			h.at = h.at:Lerp(h.to, math.min(1, 0.16))
			local open_ = ease(t / 0.18)
			local shut = if h.over then ease((t - h.over) / 0.25) else 0
			for _, p in parts do
				local w = R * p[2] * open_ * (1 - shut) * (1 + sin(t * 40 + p[2]) * 0.03)
				G.size(p[1], V(math.max(0.05, w), 90, math.max(0.05, w)))
				G.put(p[1], CF(h.at + V(0, 45, 0)))
			end
			for i, s in shards do
				local a = i / n * pi * 2 + t * 2.6
				local cf = CF(h.at + V(cos(a) * R, 1.9 + sin(t * 5 + i) * 0.5, sin(a) * R)) * A(0, -a, 0) * A(0, 0, rad(-18))
				G.put(s[1], cf * CF(-0.25, 0, 0))
				G.put(s[2], cf * CF(0.25, 0, 0))
				fadeAll(s, shut)
			end
			if t >= nextRing and not h.over then
				nextRing = t + 0.5
				X.ring(P, h.at, R * 1.25)
			end
		end)
		X.core(P, h.at + V(0, 1, 0), R)
		G.sound("arcane.beam", I.at, 0.8, 0.8)
		shake(I, 0.35, -4)
	end,
	walk = function(d, I)
		local h = pillars[tostring(d.player)]
		if h then
			h.to = under(I, I.at)
		end
		local P = look(I, VIOLET)
		if (d.k or 1) % 2 == 0 then
			X.mark(P, under(I, I.at), I.radius * 0.5, 2.6)
			X.sparks(P, under(I, I.at), I.radius * 0.7, { n = 7 * P.q })
		end
	end,
	close = function(d, I)
		local h = pillars[tostring(d.player)]
		pillars[tostring(d.player)] = nil
		if h then
			h.over = d.time or 4
		end
		local P = look(I, VIOLET, rgb(255, 236, 190))
		boom(P, I, under(I, I.at), I.radius, 6, { spikes = "crystal", black = true })
		X.seal(P, under(I, I.at), I.radius * 0.8, 0.8)
		G.sound("arcane.blast", I.at, 1, 0.8)
	end,
}

-- ── ASSASSIN: nine cuts ──
local WINE = rgb(176, 84, 200)
CLASS.doors = {
	vanish = function(d, I)
		local P = look(I, WINE, rgb(255, 226, 240))
		X.clones(P, 3, { life = 0.5, every = 0.06 })
		X.smoke(P, I.at, 5, 0.8)
		X.dim(P, 0.45, (d.time or 1) + 0.1)
		G.sound("void.reverse", I.at, 0.7, 1.2)
	end,
	cut = function(d, I)
		local P = look(I, WINE, rgb(255, 226, 240))
		local k = d.k or 1
		local to = V(I.to.X, I.at.Y, I.to.Z)
		-- (a body crossing the room, then the cut it leaves, each on another slant)
		X.smear(P, I.at, to, { w = 0.9 })
		local a = k * 2.2
		local way = V(cos(a), 0.55 * (if k % 2 == 0 then 1 else -1), sin(a)).Unit
		X.cut(P, to + V(0, 0.8, 0), way, 6.5 + k * 0.5, 0.75, 0.4)
		X.core(P, to, 3, { rays = 0.7 })
		G.sound("blade.swish", to, 0.55, 0.95 + k * 0.05)
	end,
	ninth = function(d, I)
		local P = look(I, WINE, rgb(255, 226, 240))
		local at = I.at
		X.smear(P, at - I.dir * 10, I.to, { w = 1.6 })
		for i, tilt in { 0.7, -0.7 } do
			X.cut(P, at + V(0, 1, 0), (V(-I.dir.Z, 0, I.dir.X) + V(0, tilt, 0)).Unit, 17, 1.5, 0.6, { t0 = (i - 1) * 0.05 })
		end
		boom(P, I, under(I, at), math.max(14, I.radius), 5, { black = true, ground = false })
		X.petals(P, at, 12, 16 * P.q, { life = 1.2 })
		G.sound("blade.hit", at, 0.9, 0.7)
		G.sound("ab.boom.big", at, 0.6, 1.25)
	end,
}

-- ── TANKER: all of it back ──
local BRONZE = rgb(226, 172, 92)
local holds: { [string]: any } = {}
CLASS.stand = {
	plant = function(d, I)
		local P = look(I, BRONZE, IVORY)
		local life = (d.time or 5) + 0.5
		local at = under(I, I.at)
		X.ground(P, at, 9, { life = 2 })
		X.ring(P, at, I.radius)
		-- (four great shields walk round you, and swell with every blow they take)
		local n = 4
		local parts = {}
		for i = 1, n do
			parts[i] = {
				solid("fang", V(1.9, 6, 0.5), rgb(120, 112, 108), life, Enum.Material.Metal), solid("tooth", V(1.9, 6, 0.5), rgb(158, 146, 132), life, Enum.Material.Metal),
				solid("disc", V(1.7, 1.7, 0.7), BRONZE, life, Enum.Material.Metal),
			}
		end
		local h = { hot = 0, over = nil :: number? }
		holds[tostring(d.player)] = h
		run(life, function(t)
			local c = under(I, body(I))
			local up = ease(t / 0.25)
			local gone = if t > life - 0.5 then ease((t - life + 0.5) / 0.3) else 0
			h.hot = math.max(0, h.hot - 0.02)
			for i, s in parts do
				local a = i / n * pi * 2 + t * 0.9
				local r = 5.2 + h.hot * 1.2 + gone * 16
				local cf = CFrame.lookAt(c + V(cos(a) * r, -6 + 9.4 * up, sin(a) * r), c + V(cos(a) * (r + 1), -6 + 9.4 * up, sin(a) * (r + 1)))
				G.put(s[1], cf * CF(-0.95, 0, 0))
				G.put(s[2], cf * CF(0.95, 0, 0))
				G.put(s[3], cf * CF(0, 1, -0.3))
				s[3].Color = BRONZE:Lerp(IVORY, h.hot)
				fadeAll(s, gone)
			end
		end)
		G.sound("shield.bang", I.at, 0.9, 0.7)
	end,
	took = function(d, I)
		local P = look(I, BRONZE, IVORY)
		local h = holds[tostring(d.player)]
		if h then
			h.hot = 1
		end
		if d.to then
			local way = (I.to - I.at)
			local mid = I.at + (if way.Magnitude > 0.5 then way.Unit else I.dir) * 5
			X.core(P, mid, 3 + (d.k or 0) * 0.5, { rays = 0.6 })
			X.sparks(P, mid, 4, { n = 6 * P.q })
		end
	end,
	beat = function(d, I)
		local P = look(I, BRONZE)
		X.shockwall(P, under(I, I.at), I.radius, { h = 0.9 })
		X.ring(P, under(I, I.at), I.radius)
		G.sound("golem.smash", I.at, 0.5, 0.9)
	end,
	giveback = function(d, I)
		holds[tostring(d.player)] = nil
		local P = look(I, BRONZE, IVORY)
		boom(P, I, under(I, I.at), I.radius, 6, { spikes = "plate", black = true })
		X.beam(P, under(I, I.at), under(I, I.at) + V(0, 40 + 10 * (d.k or 1), 0), 2 + (d.k or 1), { hold = 0.25, tap = true })
		G.sound("ab.boom.big", I.at, 1, 0.7)
		G.sound("shield.bang", I.at, 0.8, 0.8)
	end,
}

-- ── RANGER: one long arrow ──
local LEAF = rgb(96, 206, 140)
local draws: { [string]: any } = {}
CLASS.arrow = {
	draw = function(d, I)
		local P = look(I, LEAF, IVORY)
		local time = d.time or 1.4
		local life = time + 0.7
		-- (a bow taller than a house, bent a little more every moment, and the arrow growing on it)
		local limbs = {}
		for i = 1, 8 do
			limbs[i] = solid(if i <= 4 then "blade" else "edge", V(1.1, 4.4, 0.6), if i % 2 == 0 then rgb(70, 116, 84) else rgb(104, 78, 54), life, Enum.Material.Wood)
		end
		local shaft = solid("rodZ", V(0.5, 0.5, 10), IVORY, life)
		local head = { solid("blade", V(0.9, 3.4, 0.4), P.hot, life), solid("edge", V(0.9, 3.4, 0.4), IVORY, life) }
		local h = { loose = false }
		draws[tostring(d.player)] = h
		run(life, function(t)
			local root = I.model and I.model:FindFirstChild("HumanoidRootPart")
			local dir = if root then root.CFrame.LookVector else I.dir
			dir = V(dir.X, 0, dir.Z).Unit
			local k = ease(t / time)
			local c = body(I) + dir * 3 + V(0, 2, 0)
			local face = CFrame.lookAt(c, c + dir)
			local gone = if h.loose then 1 else 0
			for i, p in limbs do
				local s = if i <= 4 then 1 else -1
				local j = (i - 1) % 4
				-- (each piece leans back a little more than the last)
				local bend = rad(10 + 16 * k) * (j + 0.5)
				local y = 1.6 + j * 3.4
				G.put(p, face * CF(0, s * y * cos(bend * 0.5), (j + 0.4) ^ 1.6 * (0.5 + 0.9 * k)) * A(s * bend, 0, 0) * (if s < 0 then A(0, 0, pi) else CFrame.identity))
			end
			local L = 6 + 20 * k
			G.size(shaft, V(0.35 + 0.35 * k, 0.35 + 0.35 * k, L))
			G.put(shaft, face * CF(0, 0, -L / 2 + 5 * k))
			for i, p in head do
				G.put(p, face * CF(0, 0, -L + 5 * k - 1.4) * A(rad(-90), 0, 0) * CF(if i == 1 then -0.45 else 0.45, 0, 0))
			end
			if h.loose then
				fadeAll(limbs, gone)
				fadeAll(head, gone)
				shaft.Transparency = 1
			end
		end)
		X.gather(P, function(): Vector3
			return body(I) + V(0, 2, 0)
		end, time, { R = 12, big = 1.4 })
		G.sound("bow.draw", I.at, 0.9, 0.7)
	end,
	loose = function(d, I)
		local h = draws[tostring(d.player)]
		if h then
			h.loose = true
			draws[tostring(d.player)] = nil
		end
		local P = look(I, LEAF, IVORY)
		local a, b = I.at + V(0, 1.5, 0), I.to + V(0, 1.5, 0)
		local stage = d.stage or 1
		X.beam(P, a, b, 1.6 + stage * 1.1, { hold = 0.18, tap = true, wind = 7 })
		-- (rings of parted air along its way, each standing across it)
		local L = (b - a).Magnitude
		for i = 1, 2 + stage do
			local c = a + I.dir * L * i / (3 + stage)
			X.airBlade(P, c - I.dir * 2, c + I.dir * 14, 9 + stage * 2, { t0 = i * 0.03, tilt = i * 60 })
			X.core(P, c, 5, { t0 = i * 0.03 })
		end
		X.split(P, under(I, a) + I.dir * 6, under(I, b), { w = 4 + stage, speed = 600, life = 1.2 })
		G.sound("bow.release", I.at, 1, 0.6)
		G.sound("wind.big", I.at, 0.7, 1.1)
		shake(I, 0.3 + stage * 0.12, -3 - stage)
	end,
	rain = function(d, I)
		local P = look(I, LEAF, IVORY)
		X.skyRain(P, under(I, I.at), I.radius, 7, { over = 0.12, len = 6, w = 0.24, high = 40 })
		X.ring(P, under(I, I.at), I.radius, { t0 = 0.16 })
		G.sound("arrow.hit", I.at, 0.6, 0.9)
	end,
}

-- ── HEALER: first light ──
CLASS.light = {
	dawn = function(d, I)
		local P = look(I, GOLD, IVORY)
		X.gather(P, function(): Vector3
			return body(I) + V(0, 3, 0)
		end, 0.35, { R = 16, big = 1.4 })
		-- (twelve rays open over the head, like a sun coming up behind them)
		local rays = {}
		for i = 1, 12 do
			rays[i] = { solid("blade", V(0.7, 7, 0.24), GOLD, 2.6), solid("edge", V(0.7, 7, 0.24), IVORY, 2.6) }
		end
		run(2.5, function(t)
			local root = I.model and I.model:FindFirstChild("HumanoidRootPart")
			local c = if root then root.CFrame * CF(0, 4, 2.6) else CF(I.at + V(0, 4, 0))
			local out = ease(t / 0.35)
			local gone = ease((t - 1.9) / 0.6)
			for i, s in rays do
				local cf = c * A(0, 0, i / 12 * pi * 2 + t * 0.25) * CF(0, 3 + 5.6 * out + gone * 6, 0)
				G.put(s[1], cf * CF(-0.35, 0, 0))
				G.put(s[2], cf * CF(0.35, 0, 0))
				fadeAll(s, math.max(1 - out, gone))
			end
		end)
		G.sound("holy.rise", I.at, 0.8, 0.9)
	end,
	ring = function(d, I)
		local P = look(I, GOLD, IVORY)
		local at = under(I, I.at)
		X.ring(P, at, I.radius)
		X.ring(P, at, I.radius * 0.8, { t0 = 0.06 })
		X.plumes(P, at, I.radius * 0.9)
		X.blessed(P, I.at)
		X.beam(P, at, at + V(0, 34 + (d.k or 1) * 12, 0), 2 + (d.k or 1), { hold = 0.16, tap = true })
		G.sound("holy.chime", I.at, 0.8, 0.8 + (d.k or 1) * 0.12)
		if d.k == 3 then
			X.shafts(P, I.at + V(0, 3, 0), I.radius * 0.5)
			X.shockwall(P, at, I.radius)
			G.sound("holy.choir", I.at, 0.6, 1)
			shake(I, 0.4, -4)
		end
	end,
}

-- ══ ONLY A MONARCH, ONLY HERE ════════════════════════════════════════════════
REIGN.edges = {
	-- (the blades that stood, and more, fly up and lie together: one sword as long as the street)
	one = function(d, I)
		local P = look(I, STEEL, IVORY)
		local time = d.time or 0.9
		local L = math.min(110, (I.to - I.at).Magnitude)
		local n = if P.few then 8 else 14
		local face = CFrame.lookAt(I.at, I.at + I.dir)
		local small = {}
		for i = 1, n do
			local a = i * 2.4
			local from = CF(I.at + V(cos(a) * (6 + i % 4 * 3), -4, sin(a) * (6 + i % 4 * 3)))
			-- (its place in the big one: rows up the blade, each a little nearer the point)
			local row = (i - 1) / n
			small[i] = { sword(L / n * 3.2, 1.9, time + 0.12), from, CF((if i % 2 == 0 then 1 else -1) * 1.5 * (1 - row), 6 + row * L * 0.82, 0), rad((i % 5 - 2) * 30) }
		end
		local set = sword(L, 7, time + 0.75, STEEL, EDGE)
		run(time + 0.7, function(t)
			local raise = face * CF(0, 2, 3) * A(rad(-16), 0, 0)
			local k = ease(t / (time * 0.62))
			for _, s in small do
				local cf = (s[2] * CF(0, k * 10, 0) * A(0, s[4] * (1 - k) * 6, 0)):Lerp(raise * s[3], k)
				s[1](cf, if t > time * 0.66 then ease((t - time * 0.66) / 0.1) else 0)
			end
			-- (whole for one breath, then it falls in a tenth of a second)
			local fall = math.clamp((t - time + 0.12) / 0.12, 0, 1)
			local tr = if t < time * 0.62 then 1 elseif t > time + 0.25 then ease((t - time - 0.25) / 0.42) else 1 - ease((t - time * 0.62) / 0.08)
			set(face * CF(0, 2, 3 * (1 - fall)) * A(rad(-16 - 72 * fall * fall), 0, 0), tr)
		end)
		X.gather(P, function(): Vector3
			return body(I) + V(0, 14, 0)
		end, time * 0.8, { R = 26, big = 2 })
		X.dim(P, 0.3, time)
		G.sound("blade.draw", I.at, 1, 0.6)
	end,
	fall = function(d, I)
		local P = look(I, STEEL, IVORY)
		local a, b = under(I, I.at), under(I, I.to)
		local L = (b - a).Magnitude
		X.split(P, a + I.dir * 4, b, { w = 10, speed = 700, life = 2.4 })
		X.wave(P, a + I.dir * 6, I.dir, L - 8, 9, { speed = 420, h = 4 })
		boom(P, I, a + I.dir * L * 0.6, 26, 6, { black = true, spikes = "blade" })
		for i = 1, 4 do
			X.core(P, a + I.dir * L * i / 4.4 + V(0, 1.4, 0), 9, { t0 = i * 0.025 })
			X.mark(P, a + I.dir * L * i / 4.4, 8, 5)
		end
		G.sound("ab.boom.big", I.to, 1, 0.8)
		G.sound("blade.hit", I.at, 1, 0.5)
	end,
}
local suns: { [string]: any } = {}
local function ball(size: number, color: Color3, life: number, tr: number?): BasePart
	return G.solid({ Shape = Enum.PartType.Ball, Size = V(size, size, size), Color = color, Material = Enum.Material.SmoothPlastic, Transparency = tr or 0, CFrame = CF(0, -500, 0) }, life)
end
-- a sun: a pale heart, two skins, and tongues that stand off it like petals. put(at, size, t, tr)
local function sunOf(P: any, life: number, hue: Color3, dark: Color3, n: number): (Vector3, number, number, number) -> ()
	local heart, skin, veil = ball(1, P.hot, life), ball(1, P.hot:Lerp(hue, 0.6), life, 0.35), ball(1, hue, life, 0.68)
	local petals = {}
	local nextGlow = 0
	for i = 1, n do
		petals[i] = { solid("blade", V(0.5, 1, 0.2), hue, life), solid("edge", V(0.5, 1, 0.2), dark, life) }
	end
	return function(at: Vector3, size: number, t: number, tr: number)
		if t >= nextGlow and tr < 0.5 then
			-- (its light: a soft burst out of the heart of it, over and over)
			nextGlow = t + 0.22
			X.core(P, at, size * 0.62, { rays = 0.5 })
		end
		for j, p in { heart, skin, veil } do
			local s = size * ({ 0.72, 1, 1.32 })[j] * (1 + sin(t * 9 + j) * 0.03)
			p.Size = V(s, s, s)
			p.CFrame = CF(at)
			p.Transparency = math.max(({ 0, 0.35, 0.68 })[j], tr)
		end
		for i, s in petals do
			-- (spread evenly over the ball, each licking at its own pace)
			local y = 1 - 2 * (i - 0.5) / n
			local a = i * 2.39996 + t * 0.7
			local r = math.sqrt(1 - y * y)
			local out = V(cos(a) * r, y, sin(a) * r)
			local h = size * (0.5 + 0.22 * sin(t * 7 + i * 1.7))
			local cf = CFrame.lookAt(at + out * (size * 0.5 + h * 0.42), at + out * size * 4, if math.abs(out.Y) > 0.95 then V(1, 0, 0) else V(0, 1, 0)) * A(rad(-90), 0, 0)
			for j, p in s do
				-- (slim, as a flame is: a broad one is a block)
				G.size(p, V(size * 0.11, h, size * 0.08))
				G.put(p, cf * CF(if j == 1 then -size * 0.055 else size * 0.055, 0, 0))
				p.Transparency = tr
			end
		end
	end
end
REIGN.furnace = {
	sunup = function(d, I)
		local P = look(I, EMBER, rgb(255, 226, 150))
		local life = (d.time or 6) + 1.4
		local put = sunOf(P, life, EMBER, COAL, if P.few then 8 else 18)
		local h: any = { thrown = nil }
		suns[tostring(d.player)] = h
		local R = I.radius
		local nextLick = 0.4
		run(life, function(t)
			local size = 7.5 * ease(t / 0.4)
			if h.thrown then
				local k = math.clamp((os.clock() - h.thrown.t0) / h.thrown.time, 0, 1)
				local at = h.thrown.from:Lerp(h.thrown.to, k) + V(0, sin(k * pi) * 9, 0)
				put(at, size * (1 + 0.3 * k), t * 2.4, if k >= 1 then 1 else 0)
				return
			end
			local c = body(I)
			h.at = c + V(0, 11 + sin(t * 2) * 0.5, 0)
			put(h.at, size, t, 0)
			if t >= nextLick and t < life - 1.4 then
				-- (what is near you burns: a tongue comes down to the edge of it, round and round)
				nextLick = t + 0.25
				local a = t * 5
				local to = under(I, c) + V(cos(a) * R * 0.85, 0.2, sin(a) * R * 0.85)
				X.line(P, h.at, to, 0.95, 0.3, 0.3, { bend = V(cos(a), 0.5, sin(a)) * 6, color = P.hot, color1 = P.hue, grow = true })
				X.mark(P, to, 2.4, 1.6)
				if t % 1 < 0.26 then
					X.ring(P, under(I, c), R)
				end
			end
		end)
		X.gather(P, function(): Vector3
			return body(I) + V(0, 11, 0)
		end, 0.4, { R = 18, big = 2 })
		G.sound("fire.whoosh", I.at, 0.9, 0.7)
	end,
	throw = function(d, I)
		local h = suns[tostring(d.player)]
		suns[tostring(d.player)] = nil
		local time = d.time or 0.4
		if h then
			h.thrown = { t0 = os.clock(), time = time, from = h.at or I.at + V(0, 11, 0), to = under(I, I.to) + V(0, 2, 0) }
		end
		local P = look(I, EMBER, rgb(255, 226, 150))
		local to = under(I, I.to)
		G.sound("fire.whoosh", I.at, 0.9, 0.9)
		task.delay(time, function()
			boom(P, I, to, I.radius, 6, { black = true, spikes = "stone" })
			X.smoke(P, to + V(0, 3, 0), I.radius * 0.6, 1.6)
			X.embers(P, to, I.radius * 0.8, 4)
			X.beam(P, to, to + V(0, 60, 0), 6, { hold = 0.24, tap = true })
			G.sound("fire.explode", to, 1, 0.75)
		end)
	end,
}
REIGN.winter = {
	hush = function(d, I)
		local P = look(I, ICE, PALE)
		local at, R, time = under(I, I.at), I.radius, d.time or 3.5
		X.dim(P, 0.25, time)
		X.ring(P, at, R)
		X.spikes(P, at, R * 0.9, "ice", { life = time, rings = { { 0.42, 7, 0.7 }, { 0.72, 11, 0.9 }, { 1, 14, 1.15 } } })
		-- (snow that was falling, and isn't: it hangs in the air till the ice breaks)
		local flakes = {}
		local n = if P.few then 10 else 34
		for i = 1, n do
			local a, r = i * 2.39996, R * math.sqrt(i / n) * 0.95
			flakes[i] = { solid("stone", V(0.34, 0.5, 0.34) * (0.7 + (i % 4) * 0.25), if i % 3 == 0 then PALE else ICE, time + 1.4, Enum.Material.Glass, 0.1), at + V(cos(a) * r, 2 + (i * 7 % 13), sin(a) * r) }
		end
		run(time + 1.3, function(t)
			local fall = math.max(0, t - time)
			for i, f in flakes do
				local p = f[2] - V(0, math.min(f[2].Y - at.Y, 30 * fall * fall), 0)
				f[1].CFrame = CF(p) * A(i, i * 2 + math.min(t, 0.3) * 2 + fall * 6, 0)
				f[1].Transparency = math.max(1 - ease(t / 0.25), 0.1, ease((fall - 0.5) / 0.5))
			end
		end)
		G.sound("frost.chill", I.at, 1, 0.7)
		G.sound("frost.crackle", I.at, 0.7, 0.8)
	end,
	crack = function(d, I)
		local P = look(I, ICE, PALE)
		local at = under(I, I.at)
		boom(P, I, at, I.radius, 6, { black = true, spikes = "ice" })
		X.litter(P, at, I.radius * 0.8, { life = 2.4 })
		X.ring(P, at, I.radius * 0.6, { t0 = 0.1 })
		G.sound("frost.shatter", I.at, 1, 0.7)
		G.sound("ab.boom.big", I.at, 0.8, 1)
	end,
}
REIGN.mountain = {
	ring = function(d, I)
		local P = look(I, rgb(206, 158, 100), IVORY)
		local at, R, time = under(I, I.at), I.radius, d.time or 1.8
		local n = if P.few then 7 else 11
		local life = time + 1.7
		local peaks = {}
		for i = 1, n do
			local h = 13 + (i * 5 % 8)
			peaks[i] = {
				{ solid("stone", V(8, h, 7), ROCK, life, Enum.Material.Slate), CF(0, h / 2, 0) },
				{ solid("stone", V(6, h * 0.66, 6), SLATE, life, Enum.Material.Slate), CF(4, h * 0.33, 1) * A(0, pi / 2, 0) },
				{ solid("stone", V(5, h * 0.5, 6), ROCK:Lerp(SLATE, 0.5), life, Enum.Material.Slate), CF(-4, h * 0.25, 0.6) * A(0, pi, 0) },
			}
		end
		local nextDust = 0
		run(life, function(t)
			local up = ease(t / 0.3)
			local walk = ease((t - 0.25) / (time - 0.4))
			-- (they come in to a stone's throw from you, and then they fall inward)
			local r = R * 0.95 - (R * 0.95 - 16) * walk
			local tip = math.clamp((t - time + 0.14) / 0.16, 0, 1)
			local sink = ease((t - time - 0.7) / 0.9)
			local cam = Workspace.CurrentCamera
			for i, p in peaks do
				local a = i / n * pi * 2
				local foot = at + V(cos(a) * r, -26 * (1 - up) - 24 * sink, sin(a) * r)
				local cf = CFrame.lookAt(foot, V(at.X, foot.Y, at.Z)) * A(rad(sin(t * 30 + i) * (if tip == 0 then 0.6 else 0)), 0, 0) * A(rad(-62 * tip * tip), 0, 0)
				-- (one that comes between your camera and you is seen through)
				local tr = 0
				if I.me and cam then
					local off = V(cam.CFrame.Position.X - at.X, 0, cam.CFrame.Position.Z - at.Z)
					if off.Magnitude > 1 and off.Unit:Dot(V(cos(a), 0, sin(a))) > 0.75 and r < off.Magnitude + 6 then
						tr = 0.82
					end
				end
				for _, x in p do
					x[1].CFrame = cf * x[2]
					x[1].Transparency = tr
				end
			end
			if t >= nextDust and t < time then
				nextDust = t + 0.3
				X.dust(P, at, r)
				if I.me then
					shake(I, 0.12, 0)
				end
			end
		end)
		G.sound("earth.rumble", I.at, 1, 0.8)
		G.sound("golem.grind", I.at, 0.7, 0.7)
	end,
	fall = function(d, I)
		local P = look(I, rgb(206, 158, 100), IVORY)
		boom(P, I, under(I, I.at), I.radius, 6, { black = true, spikes = "stone" })
		X.smoke(P, under(I, I.at) + V(0, 2, 0), I.radius * 0.6, 1.8)
		G.sound("boss.avalanche", I.at, 1, 0.9)
		G.sound("ab.boom.big", I.at, 1, 0.65)
	end,
}
local flights: { [string]: any } = {}
REIGN.sky = {
	up = function(d, I)
		local P = look(I, AZURE, QUILL)
		local time = d.time or 2.2
		local h = { over = false, at = under(I, I.to) }
		flights[tostring(d.player)] = h
		X.blow(P, under(I, I.at), 4, { quiet = true, R = 9 })
		for i = 1, if P.few then 3 else 8 do
			local a0 = i / 8 * pi * 2
			X.tail(P, function(t: number): Vector3
				local k = math.clamp(t / 0.5, 0, 1)
				return I.at + V(cos(a0 + k * 4) * 4 * (1 - k * 0.5), k * k * 46, sin(a0 + k * 4) * 4 * (1 - k * 0.5))
			end, 0.6, { w = 0.6, lag = 0.2, color = QUILL, color1 = AZURE })
		end
		-- (their own body goes up out of reach: moving it is its own client's job, as in client/PlayFx)
		local root = I.model and I.model:FindFirstChild("HumanoidRootPart")
		if I.me and root then
			root.AssemblyLinearVelocity = V(0, 105, 0)
			run(time + 0.3, function(t)
				if h.over then
					return
				end
				if t >= time then
					root.AssemblyLinearVelocity = V(0, -140, 0)
				elseif t > 0.3 then
					root.AssemblyLinearVelocity = V(0, 3, 0)
				end
			end)
		end
		-- (where you will land: eight feathers standing in a ring, turning)
		local marks = {}
		for i = 1, 8 do
			marks[i] = { solid("fang", V(0.6, 3.6, 0.2), AZURE, time + 0.5), solid("tooth", V(0.6, 3.6, 0.2), QUILL, time + 0.5) }
		end
		local R = I.radius
		local at = h.at
		run(time + 0.45, function(t)
			at = at:Lerp(h.at, 0.25)
			local gone = if h.over then 1 else 0
			for i, s in marks do
				local a = i / 8 * pi * 2 + t * 1.5
				local cf = CF(at + V(cos(a) * R, 2 + sin(t * 4 + i) * 0.4, sin(a) * R)) * A(0, -a, 0)
				G.put(s[1], cf * CF(-0.3, 0, 0))
				G.put(s[2], cf * CF(0.3, 0, 0))
				fadeAll(s, gone)
			end
		end)
		G.sound("wind.big", I.at, 1, 1.1)
	end,
	ring = function(d, I)
		local h = flights[tostring(d.player)]
		if h then
			h.at = under(I, I.at)
		end
	end,
	down = function(d, I)
		local h = flights[tostring(d.player)]
		if h then
			h.over = true
			flights[tostring(d.player)] = nil
		end
		local P = look(I, AZURE, QUILL)
		local at = under(I, I.at)
		-- (the clouds open: a ring of them thrown back, high up, and a line down through it)
		X.ring(P, at + V(0, 44, 0), 20, { t0 = 0 })
		X.beam(P, at, at + V(0, 80, 0), 4.4, { hold = 0.16, tap = true })
		boom(P, I, at, I.radius, 6, { black = true })
		G.sound("flier.screech", I.at, 0.8, 0.8)
		G.sound("ab.boom.big", I.at, 1, 0.9)
	end,
	storm = function(d, I)
		local P = look(I, AZURE, QUILL)
		local at = under(I, I.at)
		local k = d.k or 1
		for i = 1, 3 do
			local a = k * 1.1 + i * 2.1
			local from = at + V(cos(a) * I.radius * 0.8, 3, sin(a) * I.radius * 0.8)
			X.airBlade(P, from, from + V(-sin(a), 0, cos(a)) * I.radius * 0.9, 6, { tilt = 20 * i })
		end
		X.skyRain(P, at, I.radius * 0.9, 8, { over = 0.14, len = 4, w = 0.3, high = 26 })
		G.sound("wind.burst", I.at, 0.6, 1 + k * 0.06)
	end,
}
local noons: { [string]: any } = {}
REIGN.dawn = {
	noonup = function(d, I)
		local P = look(I, GOLD, IVORY)
		local time = d.left or 6
		local life = time + 0.8
		local put = sunOf(P, life, GOLD, IVORY, if P.few then 7 else 14)
		local R = I.radius
		local h = { over = false }
		noons[tostring(d.player)] = h
		-- (long rays standing off it, turning like the hand of a clock that has stopped)
		local rays = {}
		local n = if P.few then 6 else 10
		for i = 1, n do
			rays[i] = { solid("blade", V(0.8, 9, 0.3), GOLD, life), solid("edge", V(0.8, 9, 0.3), IVORY, life) }
		end
		local nextRing = 0.4
		run(life, function(t)
			local c = body(I) + V(0, 19, 0)
			local up = ease(t / 0.5)
			local gone = ease((t - time) / 0.6)
			put(c, 6.5 * up, t * 0.6, gone)
			-- (they stand across your view, wherever you look at it from)
			local cam = Workspace.CurrentCamera
			local eye = if cam then cam.CFrame.Position else c + V(0, 0, 40)
			for i, s in rays do
				local cf = CFrame.lookAt(c, eye) * A(0, 0, i / n * pi * 2 + t * 0.2) * CF(0, 5.4 + 5 * up, 0)
				G.put(s[1], cf * CF(-0.4, 0, 0))
				G.put(s[2], cf * CF(0.4, 0, 0))
				fadeAll(s, math.max(1 - up, gone))
			end
			if t >= nextRing and t < time then
				nextRing = t + 1
				X.ring(P, under(I, c), R)
				X.shafts(P, c - V(0, 6, 0), 6, { alpha = 0.35 })
				X.plumes(P, under(I, c), R * 0.8)
			end
		end)
		X.gather(P, function(): Vector3
			return body(I) + V(0, 19, 0)
		end, 0.5, { R = 26, big = 2.2 })
		G.sound("holy.choir", I.at, 0.9, 0.9)
	end,
	noonburn = function(d, I)
		local P = look(I, GOLD, IVORY)
		X.skyRain(P, under(I, I.at), I.radius * 0.9, 10, { over = 0.2, len = 8, w = 0.4, high = 30 })
		G.sound("holy.swell", I.at, 0.8, 1.2)
	end,
	noonend = function(d, I)
		local P = look(I, GOLD, IVORY)
		boom(P, I, under(I, I.at), I.radius, 6, { black = true, ground = false })
		X.beam(P, under(I, I.at), under(I, I.at) + V(0, 70, 0), 6, { hold = 0.3 })
		G.sound("holy.chime", I.at, 1, 0.7)
		G.sound("ab.boom.big", I.at, 0.8, 1.1)
	end,
}
FormUltFx.CLASS, FormUltFx.REIGN = CLASS, REIGN

function FormUltFx.join(ON: any, g: any, _tools: any)
	G, X = g, g.X
	-- (the other twelve crowns', out of the same tools)
	local more = (require(script.Parent:WaitForChild("FormCrownFx")) :: any)({ G = G, X = X, run = run, ease = ease, solid = solid, fadeAll = fadeAll, shake = shake, under = under, look = look, body = body, boom = boom })
	for id, set in more do
		REIGN[id] = set
	end
	for play, sets in { form_class = CLASS, form_reign = REIGN } do
		-- (two of them may say the same word: which one is meant is the move's own form)
		ON[play] = setmetatable({}, { __index = function(_, ev: any): any
			return function(d: any, I: any)
				local f = sets[d.form] and sets[d.form][ev]
				if f then
					f(d, I)
				end
			end
		end })
	end
end
return FormUltFx
