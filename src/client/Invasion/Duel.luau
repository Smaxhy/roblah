--[[
	THE SCENE EVERYBODY SEES AT ONCE (the Monarch Invasion, client): ten seconds at half its Health. The
	Monarch, and the Hunter who hurt it the most until then. client/Cinematics films it (black bars, the
	camera, any key leaves it); the server only says who and when (server/HunterLive/Invasion/Scene).

	    0.00  regard   its feet, and up it, until it looks down at you
	    1.35  draw     over the Hunter's shoulder: how small they are, and their name
	    2.50  walk     their face as they walk at it; the ground jumps with its steps
	    3.25  wide     both of them in one picture, walking at each other
	    4.12  gone     both vanish in one step. The street is empty, and it is quiet
	    4.55  meet     high over the street: the first blow (white)
	    5.25  second   behind its shoulder: their face over the blades (black)
	    5.95  lock     it comes down on them with all it has. The street breaks. They hold it
	    7.20  thrown   they push it away, and are thrown back, and land on their feet
	    8.40  rise     it folds into itself and breaks out: the second form, and its name
	   10.20  over

	Nobody real is in it: the Hunter is a copy (of their body if it is near, else built from how they look), the
	Monarch too. Both are made a second before, out of the picture, so they are whole in the first frame. If
	the Hunter leaves the game in the middle of it nothing happens to the scene. Under fifteen: seen from
	further away, and they only guard. With nobody to star in it: the Monarch alone, and its second form.
	Your own animations, sounds and light: Hunter/Invasion/Hooks (anims, sounds, particles, on.sceneShot).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local rad = math.rad

local Duel = {}
Duel.LONG = 10.2
local T = { draw = 1.35, walk = 2.5, wide = 3.25, gone = 4.12, meet = 4.55, second = 5.25, lock = 5.95, thrown = 7.2, rise = 8.4 }
Duel.T = T
local STEPS = { 2.75, 3.38, 4.0 } -- when its feet come down
local HUNTER = Color3.fromRGB(132, 192, 255) -- art: the light of whoever stands against it

-- where its weapon is in each blow, as parts of its height: how far before it, how high, how far to its right
local REACH = {
	corrow = { smash = { 0.42, 0.13 }, acrossLeft = { 0.36, 0.5 }, acrossRight = { 0.36, 0.5 } },
	isaura = { smash = { 0.46, 0.13 }, acrossLeft = { 0.4, 0.5 }, acrossRight = { 0.4, 0.5 } },
	marrowen = { smash = { 0.42, 0.13 }, acrossLeft = { 0.36, 0.5 }, acrossRight = { 0.36, 0.5 } },
	saverne = { smash = { 0.42, 0.13 }, acrossLeft = { 0.36, 0.5 }, acrossRight = { 0.36, 0.5 } },
}
Duel.REACH = REACH

-- the Hunter's own poses here (client/PlayerAnim's numbers: root = lean, twist, roll, drop; ra, la = forward, out)
local HOLD = { root = { 6, 0, 0, 0.55 }, neck = { -26, 0, 0 }, ra = { 156, -8, 0 }, la = { 150, -14, 0 }, rl = { -34, 10 }, ll = { 30, 10 } }
local THROWN = { root = { -34, 0, 6 }, neck = { 18, 0, 0 }, ra = { 60, 34, 0 }, la = { 74, 38, 0 }, rl = { 44, 8 }, ll = { 20, 10 } }
local LEAP = { root = { 18, 18, 0 }, neck = { -14, -10, 0 }, ra = { 150, 20, 0 }, la = { 30, 40, 0 }, rl = { 48, 6 }, ll = { -38, 8 } }
local PLAIN = { root = { 0, 0, 0 } }

local current: any = nil -- the invasion that is on: its env, and whoever waits in the wings

local function shared(...: string): any
	local at: any = ReplicatedStorage:FindFirstChild("LifeSim")
	for _, name in { ... } do
		at = at and at:FindFirstChild(name)
	end
	local ok, m = pcall(require, at)
	return if ok then m else nil
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function smooth(k: number): number
	local c = clamp01(k)
	return c * c * (3 - 2 * c)
end

-- ════════════════════════════ WHO IS IN IT ════════════════════════════
-- made before it starts, and kept where nobody sees them (client/Actors, the wings)
local function monarch(env: any, s: any, parent: any): any
	local Actors, Looks = env.kit.mod("Actors"), shared("Hunter", "BossLooks")
	if not (Actors and Looks) then
		return nil
	end
	local M = Actors.monster(parent, "demon_noble", {
		scale = 2.4,
		dress = function(model: any)
			Looks.apply(model, "inv_" .. s.lord, { rank = s.rank or 3 })
			model:SetAttribute("Phase", 1)
		end,
	})
	if M then
		M.rise = tonumber(s.up) or M.rise
	end
	return M
end
local function hunter(env: any, lead: any, parent: any): any
	local Actors = env.kit.mod("Actors")
	if not (Actors and lead) then
		return nil
	end
	for _, p in Players:GetPlayers() do
		if p.UserId == lead.uid then
			local ch = p.Character
			if ch and ch:FindFirstChild("HumanoidRootPart") and ch:FindFirstChild("Head") and ch:FindFirstChild("Torso") then
				local ok, a = pcall(Actors.double, parent, ch)
				if ok and a and a.root and (a.whole == nil or a:whole()) then
					return a
				elseif ok and a then
					a:destroy()
				end
			end
		end
	end
	-- (too far away to have a body here: built again from how they look)
	local One, Looks = shared("Hunter", "OneLook"), shared("Hunter", "Looks")
	if not (One and Looks) then
		return nil
	end
	local o = if type(lead.worn) == "table" then table.clone(lead.worn) else One.opts({ rank = lead.rank, class = lead.class })
	o.name = lead.name
	if type(lead.look) == "table" then
		o.look = Looks.clean(table.clone(lead.look))
	else
		o.preset = "commander"
	end
	local ok, a = pcall(Actors.person, parent, o)
	return if ok and a and a.root then a else nil
end

-- ════════════════════════════ THE FILM ════════════════════════════
function Duel.film(P: any, S: any, d: any, api: any): boolean
	local own = current
	local cast = own and own.cast
	if not cast or not cast.M then
		return false
	end
	local env = own.env
	local kit, TEX = env.kit, env.kit.TEX
	local City, Mix, Poses = kit.mod("CityScenes"), (require(script.Parent.Body) :: any).mix, (require(script.Parent.Poses) :: any).P
	local lord = env.lords.byId[d.lord] or env.lords.LIST[1]
	local lead = d.lead or {}
	local young = lead.young == true
	local K = City and City.kit(P, S, api, lord.color, lord.element)
	if not K then
		return false
	end
	P.cleanup = P.cleanup or {}
	P.linger = 0
	P.followsMe = false
	P.staging = "monarchDuel"
	local at0 = env.v3(d.at)
	local floor = d.floor or at0.Y
	local at = V(at0.X, floor, at0.Z)
	local tall = d.tall or 42
	K.look(at + UP * tall * 0.5, floor)

	-- everybody real who stands here isn't drawn while it runs
	do
		local bodies, seen = {}, {}
		local function add(m: any)
			if m and not seen[m] and not m:IsDescendantOf(S.folder) then
				seen[m] = true
				table.insert(bodies, m)
			end
		end
		for _, p in Players:GetPlayers() do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if r and (r.CFrame.Position - at).Magnitude < 260 then
				add(p.Character)
			end
		end
		add(env.Body and env.Body:body())
		pcall(function()
			for _, q in workspace:GetPartBoundsInRadius(at, 150) do
				local m = q:FindFirstAncestorOfClass("Model")
				while m and not m:FindFirstChildOfClass("Humanoid") do
					m = m:FindFirstAncestorOfClass("Model")
				end
				add(m)
			end
		end)
		K.unseen(bodies)
	end

	-- THE GROUND IT IS PLAYED ON: the longest free way out from the Monarch, and the side with more room
	local yaw = d.yaw or 0
	-- (the server chose a street for it; only when something stands in that: the freest way there is)
	local W = V(-math.sin(yaw), 0, -math.cos(yaw))
	local free = K.room(at + UP * 5, W, 96)
	if free < 58 then
		W, free = K.way(at + UP * 5, W, 96)
	end
	local X = W:Cross(UP).Unit
	local gap = math.clamp(free - 18, 34, 66)
	local mid = at + W * gap * 0.5
	local r1, r2 = K.room(mid + UP * 7, X, 86), K.room(mid + UP * 7, -X, 86)
	if r2 > r1 then
		X, r1 = -X, r2
	end
	local side = math.clamp(r1 - 3, 15, 74)
	local start = at + W * gap -- where the Hunter stands
	local back = if young then 1.9 else 1 -- how much further away the near shots are
	local cam = workspace.CurrentCamera
	local aspect = if cam then math.max(0.5, cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y)) else 1.7

	local M, L = cast.M, cast.L
	cast.used = true
	for _, a in { M, L } do
		a.home = S.folder
		a:show()
		if a.model.Parent ~= S.folder then
			a.model.Parent = S.folder
		end
		table.insert(K.cast, a)
	end
	table.insert(P.cleanup, function()
		for _, a in { M, L } do
			pcall(a.destroy, a)
		end
		own.cast = nil
		if env.Hud then
			env.Hud:veil(false)
		end
		if env.Body then
			env.Body:hide(false)
		end
	end)
	if env.Hud then
		env.Hud:veil(true)
	end
	if env.Body then
		env.Body:hide(true)
	end
	if env.Blows and env.Blows.off then
		env.Blows:off()
	end

	-- ── small tools ──
	local function call(name: string, ...)
		api.call("CombatFx", name, ...)
	end
	local function hold(cf: any, name: string): any
		local h = kit.hold(cf, name)
		h.Parent = S.folder
		return h
	end
	local ends = if L then Duel.LONG else 5
	local rise = if L then T.rise else 2.3
	local broke = false -- (your own function made a mistake: said once, and left alone for the rest of the scene)
	local function shotOf(name: string, seconds: number, t: number)
		local f = env.hooks.on and env.hooks.on.sceneShot
		if type(f) == "function" then
			P:at(t, function()
				if broke then
					return
				end
				local ok, why = pcall(f, name, seconds, { lead = L and L.model, monarch = M.model })
				if not ok then
					broke = true
					warn("[Invasion] your function on.sceneShot in Hooks.luau broke: " .. tostring(why))
				end
			end)
		end
	end
	-- your own animation for a moment of it (Hooks.anims), over a plain standing body; false: ours
	local function mine(name: string): boolean
		local id = L and kit.id("anims", name)
		if not id then
			return false
		end
		return (pcall(function()
			local ctrl = L.model:FindFirstChildOfClass("AnimationController") or Instance.new("AnimationController")
			ctrl.Parent = L.model
			local animator = ctrl:FindFirstChildOfClass("Animator") or Instance.new("Animator")
			animator.Parent = ctrl
			local a = Instance.new("Animation")
			a.AnimationId = id
			for _, t in animator:GetPlayingAnimationTracks() do
				t:Stop(0.05)
			end
			animator:LoadAnimation(a):Play(0.05)
			L:pose(PLAIN, 30)
		end))
	end

	-- WHERE A LENS CAN SEE IT FROM: round `foot`, `far` out and `high` up, as near to `way` as the street lets it
	-- (a wall, a roof or a tree in between: another way round). points: what has to be in the picture
	local function lens(foot: Vector3, way: Vector3, far: number, high: number, points: { Vector3 }): Vector3
		local best, most = nil, -math.huge
		for _, turn in { 0, 18, -18, 36, -36, 56, -56, 80, -80, 110, -110 } do
			local w = A(0, rad(turn), 0):VectorToWorldSpace(way)
			for _, q in { 1, 0.75 } do
				local eye = foot + w * far * q + UP * high
				local mark = -math.abs(turn) * 0.008 - (1 - q) * 0.6
				for _, p in points do
					local d = p - eye
					if K.room(eye, d.Unit, d.Magnitude) >= d.Magnitude - 6 then
						mark += 1
					end
				end
				if mark > most then
					best, most = eye, mark
				end
			end
		end
		return best
	end
	-- pieces of the street thrown up: splinters, never a box, and none of them into the lens
	local function chunks(p: Vector3, n: number, from: Vector3?, big: number)
		for i = 1, if K.low then math.ceil(n / 2) else n do
			local a = i * 2.399 + 0.7
			local w = V(math.cos(a), 0, math.sin(a))
			if from and w:Dot(V(from.X - p.X, 0, from.Z - p.Z).Unit) > 0.35 then
				w = -w
			end
			local out, up, s = 7 + 13 * kit.noise(i, 101), 15 + 20 * kit.noise(i, 102), (0.5 + 1.1 * kit.noise(i, 103)) * big
			local c = kit.slab({ s = s * 1.15, color = Color3.fromRGB(82, 84, 90), detail = if K.low then 3 else 2, parent = S.folder }) -- art: broken street
			local born: number? = nil
			K.every(function(t: number)
				born = born or t
				local g = t - (born :: number)
				if g < 1.8 then
					local y = math.max(0.2, 0.6 + up * g - 32 * g * g)
					c.set(F(p + w * (2 + out * math.min(g, 1.1)) + UP * y) * A(g * 7 + i, g * 5, i))
				end
			end)
		end
	end

	-- ── the Monarch: a pose, and where the whole of it stands ──
	local body, bodyWant, bodyRate = CFrame.identity, CFrame.identity, 8
	local function pose(p: any, rate: number)
		local joints, whole = Mix(nil, if type(p) == "string" then Poses[p] else p, 1)
		M:hold(joints, rate)
		bodyWant, bodyRate = whole, rate
	end
	local mAt, mWay = at, W
	local function stand(p: Vector3, way: Vector3)
		mAt, mWay = p, way
		M:place(CFrame.lookAt(p, p + way))
	end
	local lift, tremble = 0, 0
	K.every(function(t: number, dt: number)
		body = body:Lerp(bodyWant, 1 - math.exp(-dt * bodyRate))
		if M.held then
			local shake = if tremble > 0 then V(math.noise(t * 31, 1), 0, math.noise(t * 29, 2)) * tremble else Vector3.zero
			M.held.body, M.held.still = F(shake + UP * lift) * body, 1
		end
	end)
	-- where its weapon is in a blow, from where it stands
	local function blade(blow: string): (number, number)
		local r = (REACH[lord.id] or REACH.corrow)[blow]
		return r[1] * tall, r[2] * tall
	end
	stand(at, W)
	pose({ Torso = { 4, 0, 0 }, Head = { 6, 0, 0 }, ArmR = { 16, 0, -14 }, ForeR = { 10, 0, 0 }, ArmL = { 10, 0, 16 }, LegR = { 6, 0, -4 }, LegL = { -6, 0, 4 } }, 30)

	-- ── WHAT IS LEFT OF SOMEBODY WHO IS GONE IN A STEP: lines ──
	local function gone(t: number, p: Vector3, high: number, wide: number, color: Color3, glow: Color3)
		local h = hold(F(p), "Gone")
		local n = if K.low then 6 else 15
		local lines = {}
		for i = 1, n do
			local a, r = i * 2.399, wide * math.sqrt(i / n)
			local y0, long = high * (0.05 + 0.6 * kit.noise(i, 61)), high * (0.16 + 0.34 * kit.noise(i, 62))
			local b = kit.beam(h, V(math.cos(a) * r, y0, math.sin(a) * r), V(math.cos(a) * r, y0 + long, math.sin(a) * r), { name = "Line", color = if i % 3 == 0 then WHITE elseif i % 3 == 1 then glow else color, w0 = wide * 0.05, w1 = 0, bright = 3.4 })
			lines[i] = { b = b, at = V(math.cos(a) * r, y0, math.sin(a) * r), long = long, up = high * (0.1 + 0.5 * kit.noise(i, 63)) }
		end
		kit.emit(h, { tex = TEX.smoke, color = color:Lerp(BLACK, 0.45), size = { { 0, wide * 0.5 }, { 1, wide * 1.3 } }, alpha = { { 0, 0.55 }, { 1, 1 } }, life = { 0.4, 0.8 }, speed = { wide * 0.6, wide * 1.8 }, spread = 90, drag = 3, glow = 0.3, burst = 9 })
		K.over(t, t + 0.42, function(k)
			for _, l in lines do
				local s = l.long * (1 - k)
				local y = V(l.at.X * (1 + 0.3 * k), l.at.Y + l.up * k, l.at.Z * (1 + 0.3 * k))
				l.b.Attachment0.Position, l.b.Attachment1.Position = y, y + UP * s
				l.b.Transparency = NumberSequence.new(k * k)
			end
			if k >= 1 then
				h:Destroy()
			end
		end)
	end
	-- the way they went: one line across the picture
	local function streak(t: number, a: Vector3, b: Vector3, color: Color3, w: number)
		local h = hold(F(a), "Streak")
		local b0 = kit.beam(h, Vector3.zero, b - a, { name = "Way", color = color, w0 = w * 0.3, w1 = w, bright = 4, alpha = { { 0, 0.9 }, { 1, 0 } } })
		local b1 = kit.beam(h, Vector3.zero, b - a, { name = "Heart", color = WHITE, w0 = 0, w1 = w * 0.35, bright = 5, alpha = { { 0, 1 }, { 1, 0 } }, z = 1 })
		K.over(t, t + 0.3, function(k)
			b0.Width1, b0.Width0, b1.Width1 = w * (1 - k), w * 0.3 * (1 - k), w * 0.35 * (1 - k)
			b0.Attachment0.Position = (b - a) * math.min(0.95, k * 1.1)
			if k >= 1 then
				h:Destroy()
			end
		end)
	end

	-- ── THE WEAPONS MEET ──
	local SIZE = { 1, 0.28, 0.72 }
	local function meet(t: number, c: Vector3, n: number)
		P:at(t, function()
			call("impactFrame", if n == 2 then "black" else "white")
			call("shake", 0.7 + 0.25 * n)
			call("punch", -7 - 2 * n)
			kit.sound("clash", "metal.clang", c, 1, 1.05 - 0.14 * n)
			kit.sound(nil, "cine.impact", c, 0.9, 1.1 - 0.12 * n)
			kit.sound(nil, "ab.crack", c, 0.7, 0.8)
			if env.SkyTear then
				env.SkyTear:glitch(0.18)
			end
			-- (its Y looks across the street: what lies flat on it stands upright to the lens)
			local h = hold(CFrame.fromMatrix(c, W, X), "Meet")
			local size = SIZE[n]
			if not kit.own("clash", h) then
				kit.emit(h, { tex = TEX.star, color = WHITE, color1 = lord.glow, size = { { 0, 2.2 * size }, { 1, 0 } }, alpha = { { 0, 0 }, { 1, 0.4 } }, life = { 0.35, 0.95 }, speed = { 34, 120 }, spread = 180, drag = 1.6, accel = V(0, -70, 0), burst = 80, bright = 4 })
				kit.emit(h, { tex = TEX.sparks, color = lord.glow, color1 = HUNTER, size = { { 0, 5 * size }, { 1, 1 } }, alpha = { { 0, 0 }, { 1, 1 } }, life = { 0.2, 0.5 }, speed = { 20, 70 }, spread = 180, burst = 26, bright = 3 })
			end
			local flare = {}
			for i = 1, 4 do
				local a = rad(i * 90 + 24)
				local way = V(math.cos(a), 0, math.sin(a))
				flare[i] = { way = way, long = (if i % 2 == 0 then 30 else 17) * size, b = kit.beam(h, Vector3.zero, way, { name = "Flare", color = if i % 2 == 0 then WHITE else lord.glow, w0 = 3 * size, w1 = 0, bright = 4 }) }
			end
			local ring = kit.ring(h, { color = WHITE, w = 1, n = 12, bright = 4 })
			local wide = kit.ring(h, { color = lord.color, w = 2, n = 12, bright = 2.6 })
			local flat = kit.ring(hold(V(c.X, floor + 0.4, c.Z), "Under"), { color = lord.glow, w = 2, n = 12, bright = 2 })
			local lamp = kit.light(h, lord.glow, 60, 3)
			K.over(t, t + 0.6, function(k)
				local e = 1 - (1 - k) ^ 3
				for _, f in flare do
					f.b.Attachment1.Position = f.way * f.long * (0.5 + 0.5 * e)
					f.b.Width0 = 3 * size * (1 - e)
				end
				ring.set(2 + 26 * size * e, k ^ 1.3, nil, 1.6 * (1 - k) + 0.1)
				wide.set(1 + 17 * size * e, 0.2 + 0.8 * k, nil, 4 * (1 - k) + 0.1)
				flat.set(3 + 40 * size * e, 0.3 + 0.7 * k, nil, 3 * (1 - k) + 0.2)
				lamp.Brightness = 3 * (1 - k)
			end)
			if n ~= 2 then
				K.fx("shockwall", V(c.X, floor, c.Z), 15, {})
				K.fx("dust", V(c.X, floor, c.Z), 9)
			end
		end)
	end

	-- ════════════ 0.00  REGARD: up it, from its feet ════════════
	local first = if L then T.draw else rise
	local low = lens(at, (W + X * 0.32).Unit, 32, 1.8, { at + UP * tall * 0.25, at + UP * tall * 0.6, at + UP * tall * 0.95 })
	P:shot(first, function(k)
		return low:Lerp(at + UP * 4, 0.14 * k), at + UP * tall * (0.32 + 0.44 * k)
	end, { ease = "smooth", fov = { 66, 57 }, roll = { -5, -1 }, collide = false })
	shotOf("regard", first, 0)
	P:at(0.02, function()
		kit.sound(nil, "cine.boom", nil, 0.9, 0.7)
		kit.sound(nil, "wind.suck", nil, 0.5, 0.5)
		K.fx("dust", at + W * 8, 12)
	end)
	P:at(0.55, function()
		-- (it looks down at them)
		pose({ Torso = { -6, 0, 0 }, Head = { -30, 0, 0 }, ArmR = { 20, 0, -14 }, ForeR = { 14, 0, 0 }, ArmL = { 12, 0, 16 }, LegR = { 6, 0, -4 }, LegL = { -6, 0, 4 } }, 5)
		kit.sound(nil, "boss.growl", at + UP * tall, 0.9, 0.7)
	end)

	-- (the light round them in it: the Monarch's own, and the Hunter's once they draw)
	local mGlow = hold(F(0, -600, 0), "MonarchLight")
	mGlow.Size = V(15, tall * 0.7, 12)
	if not kit.own("aura1", mGlow) then
		kit.emit(mGlow, { tex = TEX.glow, color = lord.glow, color1 = lord.color, size = { { 0, 1.2 }, { 1, 0 } }, alpha = { { 0, 0.3 }, { 1, 1 } }, life = { 1, 2 }, speed = { 5, 14 }, spread = 24, rate = 30, bright = 2.4 })
	end
	local mLamp = kit.light(mGlow, lord.color, 60, 2)
	K.every(function()
		mGlow.CFrame = F(mAt + UP * (tall * 0.45 + lift))
	end)

	if L then
		-- where the Hunter is: a place, a way to look, seconds to get there
		local function put(p: Vector3, way: Vector3)
			L:place(CFrame.lookAt(p, p + way))
		end
		put(start, -W)
		L:snap("ease")
		pcall(L.mood, L, "resolute")
		L:look(at + UP * tall * 0.8)
		local glow = hold(F(start), "HunterLight")
		glow.Size = V(3, 5, 3)
		local aura: any, lamp = nil, kit.light(glow, HUNTER, 26, 0)
		if not kit.own("playerAura", glow) then
			aura = kit.emit(glow, { tex = TEX.glow, color = WHITE, color1 = HUNTER, size = { { 0, 0.7 }, { 1, 0 } }, alpha = { { 0, 0.2 }, { 1, 1 } }, life = { 0.4, 0.9 }, speed = { 5, 12 }, spread = 16, rate = 34, bright = 2.6 })
			aura.Enabled = false
		end
		local lit = 0
		K.every(function(_t: number, dt: number)
			glow.CFrame = F(L.ground.Position + UP * 2.6)
			lamp.Brightness += (lit - lamp.Brightness) * math.min(1, dt * 8)
		end)
		local function burn(k: number)
			lit = 0.9 * k
			if aura then
				aura.Enabled = k > 0
				aura.Rate = (if K.low then 16 else 34) * k
			end
		end

		-- ════════════ 1.35  DRAW: over their shoulder ════════════
		P:shot(T.walk - T.draw, function(k)
			return start + W * (9 - 2.6 * k) * back + X * (3.6 - 0.9 * k) * back + UP * (2.6 + 0.9 * k), at + UP * tall * (0.44 + 0.08 * k) - X * 5 * (1 - k)
		end, { ease = "smooth", fov = { 52, 45 }, roll = { 3, 0 }, collide = false })
		shotOf("draw", T.walk - T.draw, T.draw)
		P:at(T.draw + 0.12, function()
			L:stance(9)
			burn(0.7)
			kit.sound(nil, "blade.swish", start, 0.8, 0.9)
			kit.sound(nil, "ab.ui.ready", start, 0.5, 0.8)
			K.fx("ring", start, 7, {})
			local n = tonumber(lead.dealt)
			local Format = shared("Shared", "Format") or shared("Format")
			local much = if n and n > 0 then (if Format and Format.commas then Format.commas(n) else tostring(math.floor(n))) .. " damage so far" else nil
			api.card({ style = "banner", rank = lead.rank, color = HUNTER, kicker = "THE ONE WHO HURT IT MOST", title = lead.name or "A HUNTER", sub = much, hold = 1.15 })
		end)

		-- ════════════ 2.50  WALK: their face ════════════
		local far = 11 * math.clamp(gap / 60, 0.6, 1)
		local function walked(t: number): Vector3
			return start - W * far * clamp01((t - T.walk) / (T.gone - T.walk))
		end
		P:shot(T.wide - T.walk, function(k)
			local p = walked(T.walk + k * (T.wide - T.walk))
			return p - W * (7.4 - 0.8 * k) * back + X * 2.1 * back + UP * (1.3 + 0.5 * k), p + UP * 3.5
		end, { ease = "linear", fov = { 46, 42 }, roll = { -3, -1 }, collide = false, dof = { radius = 5, far = 0.5 } })
		shotOf("walk", T.wide - T.walk, T.walk)
		P:at(T.walk, function()
			mine("walkIn")
			L:look(nil)
			L:walk(start - W * far, T.gone - T.walk, { ease = nil })
		end)
		-- its own walk: slow, and the street jumps under each step
		local function legs(t: number): any
			local u = (t - STEPS[1]) / (STEPS[2] - STEPS[1])
			local c, s = math.cos(math.pi * u), math.sin(math.pi * u)
			return { Torso = { -9, 9 * c, 0 }, Head = { -16, -7 * c, 0 }, LegR = { 30 * c, 0, -3 }, ShinR = { -44 * math.max(0, -s), 0, 0 }, LegL = { -30 * c, 0, 3 }, ShinL = { -44 * math.max(0, s), 0, 0 }, ArmR = { 12 - 16 * c, 0, -14 }, ForeR = { 16, 0, 0 }, ArmL = { 8 + 20 * c, 0, 14 }, ForeL = { 16, 0, 0 }, up = -1.4 * math.abs(c) }
		end
		K.every(function(t: number)
			if t >= T.walk and t < T.gone then
				local k = (t - T.walk) / (T.gone - T.walk)
				stand(at + W * 9 * k, W)
				pose(legs(t), 16)
			end
		end)
		for i, t in STEPS do
			P:at(t, function()
				local foot = mAt + X * (if i % 2 == 0 then 5 else -5) + W * 6
				call("shake", if t > T.wide then 0.55 else 0.35)
				kit.sound("walk", "step.giant", foot, 1, 0.8)
				K.fx("dust", foot, 8)
				call("decal", foot + UP * 0.1, "earth", 8, 7)
				chunks(foot, 7, nil, 1)
			end)
		end

		-- ════════════ 3.25  WIDE, and 4.12  GONE: the same picture, and then nobody is in it ════════════
		local line = mid - W * 3
		local far3 = lens(line, X, side, 2.2, { at + UP * tall * 0.3, at + UP * tall * 0.85, start - W * 8 + UP * 3 })
		-- (as wide as it has to be for both of them, and for the top of its head)
		local off = (far3 - line).Magnitude
		local see = math.clamp(math.max(math.deg(2 * math.atan((gap * 0.5 + 17) / off / aspect)), math.deg(math.atan(tall * 1.06 / (off * 0.86))) * 1.18), 40, 86)
		P:shot(T.meet - T.wide, function(k)
			return far3:Lerp(line + UP * 6, 0.07 * k), line + UP * tall * 0.41
		end, { ease = "smooth", fov = { see, see - 4 }, roll = { 1, -1 }, collide = false })
		shotOf("wide", T.meet - T.wide, T.wide)
		local c1 = mid + UP * tall * 0.52
		P:at(T.gone, function()
			mine("blitz")
			kit.sound("vanish", "ab.teleport", nil, 1, 0.8)
			kit.sound(nil, "air.pound", nil, 0.8, 0.7)
			local p = L.ground.Position
			gone(T.gone, p, 6, 2.4, HUNTER, WHITE)
			streak(T.gone, p + UP * 3, c1 + W * 14, HUNTER, 1.4)
			K.fx("ring", p, 8, {})
			L:hide()
		end)
		P:at(T.gone + 0.12, function()
			gone(T.gone + 0.12, mAt, tall, 11, lord.color, lord.glow)
			K.fx("dust", mAt, 15)
			call("shake", 0.3)
			lift = -900
		end)

		-- ════════════ 4.55  MEET: over the street ════════════
		local f1 = blade("acrossLeft")
		meet(T.meet, c1, 1)
		P:at(T.meet - 0.03, function()
			lift = 0
			stand(mid - W * f1, W)
			pose("acrossLeft", 90)
			body = bodyWant
			L:show()
			put(c1 + W * 2 - UP * 3, -W)
			L:look(nil)
			if not mine("clash1") then
				if young then
					L:snap("brace")
				else
					L:blow(1, "to", 90)
				end
			end
			burn(1)
		end)
		if young then
			for _, t in { T.meet, T.second, T.lock } do
				P:at(t, function()
					K.fx("dome", L.ground.Position, 5, 0.6)
				end)
			end
		end
		local e1 = lens(mid, (X + W * 0.25).Unit, math.min(side * 0.9, 34), 2.4, { c1, c1 - W * 9, c1 - UP * tall * 0.3 })
		P:shot(T.second - T.meet, function(k)
			return e1:Lerp(c1, 0.1 * k), c1 - UP * (1.5 - k) - W * 2
		end, { ease = "outExpo", fov = { 76, 62 }, roll = { 9, 2 }, collide = false })
		shotOf("meet", T.second - T.meet, T.meet)
		-- (they push off each other, and are gone again)
		K.over(T.meet + 0.06, T.second - 0.12, function(k)
			local e = k * k
			L:place(CFrame.lookAt(c1 + W * (2 + 5 * e) - UP * (3 - 1.5 * e), c1 - W * 20))
			tremble = 0.5 * (1 - k)
		end)
		P:at(T.second - 0.11, function()
			gone(T.second - 0.11, L.ground.Position, 6, 2.2, HUNTER, WHITE)
			gone(T.second - 0.11, mAt, tall, 10, lord.color, lord.glow)
			L:hide()
			lift = -900
			kit.sound("vanish", "ab.teleport", nil, 0.8, 1)
		end)

		-- ════════════ 5.25  SECOND: from behind them, up at all of it ════════════
		local out2 = blade("acrossRight")
		local m2 = mid - W * 3 - X * 4
		local c2 = m2 + X * (out2 + 5) + UP * tall * 0.6
		meet(T.second, c2, 2)
		P:at(T.second - 0.03, function()
			lift = 0
			stand(m2, X)
			pose("acrossRight", 90)
			body = bodyWant
			L:show()
			put(c2 + X * 2.2 - UP * 3, -X)
			pcall(L.mood, L, "fierce")
			if not mine("clash2") then
				if young then
					L:snap("brace")
				else
					L:blow(2, "to", 90)
				end
			end
		end)
		P:shot(T.lock - T.second, function(k)
			return c2 + X * (13 - 2 * k) * back + W * (5.6 - 1.4 * k) * back + UP * (0.8 + 0.6 * k), c2 - X * 6 + UP * (2 + 1.6 * k)
		end, { ease = "outExpo", fov = { 70, 60 }, roll = { -10, -3 }, collide = false })
		shotOf("second", T.lock - T.second, T.second)
		K.over(T.second + 0.06, T.lock - 0.1, function(k)
			L:place(CFrame.lookAt(c2 + X * (2.2 + 3 * k * k) - UP * 3, c2 - X * 20 - UP * 3))
			tremble = 0.5 * (1 - k)
		end)
		P:at(T.lock - 0.1, function()
			gone(T.lock - 0.1, L.ground.Position, 6, 2.2, HUNTER, WHITE)
			gone(T.lock - 0.1, mAt, tall, 10, lord.color, lord.glow)
			L:hide()
			lift = -900
		end)

		-- ════════════ 5.95  LOCK: it comes down on them, and they hold it ════════════
		local f3, h3 = blade("smash")
		local g3 = mid + W * 2
		local c3 = g3 + UP * math.max(6.4, h3)
		local m3 = g3 - W * f3
		meet(T.lock, c3, 3)
		P:at(T.lock - 0.03, function()
			lift = 0
			stand(m3, W)
			pose("smash", 90)
			body = bodyWant
			L:show()
			put(g3, -W)
			if not mine("clash3") then
				L:snap(HOLD)
			end
			burn(1.6)
		end)
		local e3 = lens(g3, (X + W * 0.35).Unit, math.min(side * 0.9, 33), 2.4, { g3 + UP * 3, c3, c3 - W * 10 + UP * 12, m3 + UP * tall * 0.85 })
		local slabs = {}
		P:at(T.lock, function()
			kit.sound(nil, "boss.quake", g3, 1, 0.8)
			call("decal", g3 + UP * 0.1, "earth", 15, 8)
			chunks(g3, 16, e3, 1.1)
			-- the street under them breaks: slabs of it stand up all round
			for i = 1, if K.low then 7 else 15 do
				local a = i * 2.399
				local w = V(math.cos(a), 0, math.sin(a))
				local r = 5.5 + 6 * kit.noise(i, 71)
				local s = 2.2 + 3 * kit.noise(i, 72)
				-- (low and small on the lens' side: it looks over them)
				local near = w:Dot(V(e3.X - g3.X, 0, e3.Z - g3.Z).Unit)
				if near > 0.2 then
					s *= 0.42
					r = 4.5 + 2 * kit.noise(i, 71)
				end
				local p = kit.slab({ s = s * 1.25, color = Color3.fromRGB(80, 82, 88), detail = if K.low then 3 else 1, parent = S.folder }) -- art: broken street
				slabs[i] = { p = p, cf = CFrame.lookAt(g3 + w * r, g3 + w * (r + 4)), t = 0.02 * i }
			end
			K.over(T.lock, T.lock + 0.5, function(k)
				for i, s in slabs do
					local e = 1 - (1 - clamp01(k * 1.5 - s.t)) ^ 3
					s.p.set(s.cf * F(0, -1.6 + 2 * e, 0) * A(rad(-34 * e), kit.noise(i, 73) * 6, 0))
				end
			end)
		end)
		-- what flies off the edge while it goes on
		local stream = hold(CFrame.fromMatrix(c3, W, X), "Lock")
		local fly: any = nil
		if not kit.own("clash", stream) then
			fly = kit.emit(stream, { tex = TEX.star, color = WHITE, color1 = lord.glow, size = { { 0, 1.3 }, { 1, 0 } }, alpha = { { 0, 0 }, { 1, 0.3 } }, life = { 0.3, 0.7 }, speed = { 26, 74 }, spread = 150, accel = V(0, -80, 0), rate = 130, bright = 4 })
			fly.Enabled = false
		end
		local star = {}
		for i = 1, 4 do
			local a = rad(i * 90 + 40)
			star[i] = { way = V(math.cos(a), 0, math.sin(a)), b = kit.beam(stream, Vector3.zero, V(1, 0, 0), { name = "Star", color = if i % 2 == 0 then WHITE else lord.glow, w0 = 0, w1 = 0, bright = 5 }) }
		end
		local sLamp = kit.light(stream, lord.glow, 50, 0)
		K.every(function(t: number)
			local on = t >= T.lock and t < T.thrown
			if fly then
				fly.Enabled = on
			end
			local k = if on then 0.7 + 0.3 * math.noise(t * 17, 4) + 0.7 * smooth((t - 6.6) / 0.6) else 0
			for i, s in star do
				s.b.Width0 = 0.8 * k
				s.b.Attachment1.Position = s.way * (if i % 2 == 0 then 6.5 else 4) * k
			end
			sLamp.Brightness = 1.1 * k
			if on then
				tremble = 0.35 + 0.5 * smooth((t - 6.4) / 0.7)
			end
		end)
		for i, t in { 6.35, 6.78 } do
			P:at(t, function()
				call("shake", 0.45 + 0.15 * i)
				kit.sound(nil, "ab.crack", g3, 0.8, 0.8)
				kit.sound("clash", "metal.clang", c3, 0.5, 0.6)
				K.fx("ring", g3, 13 + 6 * i, {})
				L:pose({ root = { 10, 0, 0, 0.55 + 0.22 * i }, neck = { -26, 0, 0 }, ra = { 150, -8, 0 }, la = { 144, -14, 0 }, rl = { -40, 12 }, ll = { 38, 12 } }, 14)
			end)
		end
		P:at(6.9, function()
			if not mine("roar") then
				L:pose({ root = { -4, 0, 0, 0.2 }, neck = { -30, 0, 0 }, ra = { 168, -6, 0 }, la = { 164, -12, 0 }, rl = { -26, 10 }, ll = { 24, 10 } }, 12)
			end
			burn(3)
			kit.sound(nil, "ab.charge.big", g3, 0.8, 1.2)
			K.fx("shockwall", g3, 8, {})
		end)
		P:shot(T.thrown - T.lock, function(k)
			-- (all of it over the one small Hunter; then round them and in, to whoever holds it)
			local o = A(0, 0.34 * k, 0):VectorToWorldSpace(e3 - g3) * (1 - (if young then 0.28 else 0.56) * k)
			return g3 + V(o.X, math.max(1.5, o.Y), o.Z), g3 + UP * (tall * 0.36 * (1 - k) + 5 * k) - W * (6 * (1 - k) + 1)
		end, { ease = "inOut", fov = { 70, 56 }, roll = { 6, -4 }, collide = false })
		shotOf("lock", T.thrown - T.lock, T.lock)

		-- ════════════ 7.20  THROWN: they push it away, and land on their feet ════════════
		local fly1 = math.clamp(free - (g3 - at).Magnitude - 15, 12, 27)
		local land = g3 + W * fly1
		local AIR = 0.58
		P:at(T.thrown, function()
			call("impactFrame", "white")
			call("shake", 1)
			tremble = 0
			pose("struck", 26)
			kit.sound("clash", "metal.clang", c3, 1, 0.7)
			kit.sound(nil, "boss.boom", c3, 1, 0.9)
			K.fx("shockwall", g3, 20, {})
			if not young and not mine("thrown") then
				L:snap(THROWN)
			elseif young then
				L:pose("brace", 20)
			end
			streak(T.thrown, c3, land + UP * 3, HUNTER, 1)
		end)
		K.over(T.thrown, T.thrown + AIR, function(k)
			local high = if young then 0 else 9 * 4 * k * (1 - k)
			put(g3 + W * fly1 * 0.82 * (1 - (1 - k) ^ 1.5) + UP * high, -W)
		end)
		P:at(T.thrown + AIR, function()
			if not young then
				L:pose("land", 34)
			end
			call("shake", 0.4)
			kit.sound(nil, "air.pound", land, 0.9, 0.9)
			kit.sound(nil, "earth.crack", land, 0.7, 1.1)
			K.fx("dust", L.ground.Position, 7)
			K.fx("ring", L.ground.Position, 9, {})
		end)
		-- (they slide on, and stand up out of it)
		local trail = hold(F(land), "Slide")
		local dust = kit.emit(trail, { tex = TEX.smoke, color = Color3.fromRGB(168, 162, 152), size = { { 0, 1.4 }, { 1, 5 } }, alpha = { { 0, 0.45 }, { 1, 1 } }, life = { 0.5, 1 }, speed = { 3, 9 }, spread = 60, rate = 46, glow = 0, lit = 1 }) -- art: the dust of a street
		dust.Enabled = false
		K.over(T.thrown + AIR, rise, function(k)
			local p = g3 + W * fly1 * (0.82 + 0.18 * (1 - (1 - k) ^ 2))
			put(p, -W)
			trail.CFrame = F(p + UP * 0.4 - W)
			dust.Enabled = k > 0 and k < 0.8
		end)
		P:at(rise - 0.12, function()
			L:stance(7)
			burn(1)
		end)
		P:shot(rise - T.thrown, function(k)
			return land + W * (10.5 + 1.5 * k) * back + X * 4 * back + UP * (1.7 + 0.5 * k), mid:Lerp(m3, 0.5) + UP * (10 + 6 * k)
		end, { ease = "out", fov = { 62, 58 }, roll = { -5, 0 }, collide = false })
		shotOf("thrown", rise - T.thrown, T.thrown)
	end

	-- ════════════ 8.40  RISE: what was under the armor ════════════
	local mEnd = if L then mid + W * 2 - W * (blade("smash")) else at
	local fold = rise - (if L then 0.85 else 1.1)
	local suck = hold(F(mEnd + UP * tall * 0.5), "Gather")
	P:at(fold, function()
		pose("fold", 7)
		tremble = 0.5
		kit.sound(nil, "wind.suck", nil, 1, 0.8)
		kit.sound(nil, "ab.charge.big", nil, 0.9, 0.7)
		if env.SkyTear then
			env.SkyTear:tearOpen(1.7)
		end
		-- light and dust go into it from everywhere
		local rays = {}
		for i = 1, if K.low then 8 else 20 do
			local a, b = i * 2.399, (kit.noise(i, 81) - 0.35) * 1.7
			rays[i] = { way = V(math.cos(a) * math.cos(b), math.sin(b), math.sin(a) * math.cos(b)), r = 22 + 20 * kit.noise(i, 82), t = kit.noise(i, 83), b = kit.beam(suck, Vector3.zero, UP, { name = "In", color = if i % 2 == 0 then lord.glow else lord.color, w0 = 0, w1 = 0, bright = 3 }) }
		end
		K.over(fold, rise, function(k)
			for _, r in rays do
				local u = (k * 1.6 + r.t) % 1
				local far = r.r * (1 - u)
				r.b.Attachment0.Position, r.b.Attachment1.Position = r.way * far, r.way * (far + 7 * (1 - u * 0.5))
				r.b.Width0 = if k < 1 then 0.9 * math.sin(math.pi * u) else 0
			end
			lift = 8 * smooth(k)
			mLamp.Brightness = 2 + 7 * k
		end)
	end)
	P:at(rise, function()
		M.model:SetAttribute("Phase", 2)
		call("impactFrame", "white")
		call("shake", 1.3)
		call("punch", 10)
		tremble = 0
		lift = 0
		pose("burst", 40)
		kit.sound("secondForm", "cine.impact", nil, 1, 0.6)
		kit.sound(nil, "boss.roar", nil, 1, 0.65)
		kit.sound(nil, "glassbreak.wav", nil, 0.6, 0.7)
		if env.SkyTear then
			env.SkyTear:glitch(0.5)
		end
		local h = hold(F(mEnd + UP * 0.4), "Rise")
		-- a pillar of it up to the crack
		local pillar = kit.beam(h, Vector3.zero, UP * 260, { name = "Pillar", color = lord.color, tex = TEX.glow, w0 = 30, w1 = 22, alpha = { { 0, 0.15 }, { 1, 0.75 } }, bright = 2.2 })
		local heart = kit.beam(h, Vector3.zero, UP * 240, { name = "Heart", color = lord.glow, w0 = 9, w1 = 5, alpha = { { 0, 0 }, { 1, 0.8 } }, bright = 5 })
		local walls = {}
		for i = 1, if K.low then 1 else 3 do
			walls[i] = kit.ring(h, { color = if i == 2 then lord.glow else lord.color, wall = 16, n = 14, bright = 1.8 })
		end
		kit.emit(h, { tex = TEX.star, color = lord.glow, color1 = lord.color, size = { { 0, 3.4 }, { 1, 0 } }, alpha = { { 0, 0 }, { 1, 0.4 } }, life = { 0.7, 1.5 }, speed = { 50, 120 }, spread = 80, accel = V(0, -60, 0), drag = 1, burst = 60, bright = 3.5 })
		K.over(rise, rise + 1.3, function(k)
			local e = 1 - (1 - k) ^ 2.2
			pillar.Width0, pillar.Width1 = 30 * (1 - k), 22 * (1 - k)
			heart.Width0, heart.Width1 = 9 * (1 - k), 5 * (1 - k)
			for i, w in walls do
				local q = clamp01(k * 1.25 - (i - 1) * 0.12)
				w.set(6 + 90 * (1 - (1 - q) ^ 2.4), if q <= 0 then 1 else 0.3 + 0.7 * q, 18 * (1 - 0.7 * q))
			end
			mLamp.Brightness = 9 - 5 * e
		end)
		-- the armor it wore flies off it
		for i = 1, if K.low then 6 else 16 do
			local a = i * 2.399
			local way = V(math.cos(a), 0.35 + 0.6 * kit.noise(i, 91), math.sin(a)) * (26 + 26 * kit.noise(i, 92))
			local s = 2 + 3.4 * kit.noise(i, 93)
			local from = mEnd + UP * tall * (0.3 + 0.5 * kit.noise(i, 94))
			local p = kit.slab({ s = s * 1.3, bare = true, rim = lord.glow, color = lord.deep:Lerp(lord.color, if i % 2 == 0 then 0.6 else 0.2), material = if lord.id == "isaura" then Enum.Material.Glass else Enum.Material.Metal, detail = if K.low then 3 else 1, parent = S.folder })
			K.over(rise, rise + 1.7, function(k)
				local g = k * 1.7
				p.set(F(from + way * g - UP * 24 * g * g) * A(g * (4 + i % 3), i + g * 5, 0))
				if k > 0.5 then
					p.fade(k * 2 - 1)
				end
			end)
		end
	end)
	P:at(rise + 0.22, function()
		api.card({ style = "slam", rank = d.rank, color = lord.color, kicker = "SECOND FORM", title = lord.second.name, sub = lord.second.line, hold = ends - rise - 0.7 })
	end)
	P:at(rise + 0.62, function()
		pose("roar", 6)
		call("shake", 0.6)
	end)
	local all = { mEnd + UP * tall * 0.2, mEnd + UP * tall * 0.55, mEnd + UP * tall * 0.95 }
	local e4 = lens(mEnd, (W - X * 0.3).Unit, 41, 3.4, all)
	P:shot(ends - rise, function(k)
		return e4:Lerp(mEnd + UP * 2, 0.34 * (1 - k)), mEnd + UP * tall * (0.5 + 0.02 * k)
	end, { ease = "outExpo", fov = { 60, 66 }, roll = { -7, 1 }, collide = false })
	shotOf("rise", ends - rise, rise)

	P.vignette = function(t: number)
		return 0.22 + 0.2 * smooth((t - fold) / 0.8) * (1 - smooth((t - rise) / 0.3))
	end
	P.handBack = { face = at }
	return true
end

-- ════════════════════════════ WHEN ════════════════════════════
function Duel.new(env: any): any
	local kit = env.kit
	local it: any = { env = env, cast = nil }
	current = it

	local function drop()
		local c = it.cast
		if c and not c.used then
			for _, a in { c.M, c.L } do
				pcall(a.destroy, a)
			end
			it.cast = nil
		end
	end
	-- the second form without the film (scenes off, or on Short): the real one does it where it stands
	local function plain(s: any)
		local lord = env.lords.byId[s.lord] or env.lords.LIST[1]
		kit.later(math.max(0, s.startsAt + T.rise - 1 - env.now()), function()
			env.Body:pose("fold", 0.8)
			kit.sound(nil, "wind.suck", nil, 1, 0.8)
		end)
		kit.later(math.max(0, s.startsAt + T.rise - env.now()), function()
			env.Body:pose("burst", 0.1)
			kit.fx("impactFrame", "white")
			kit.fx("shake", 1)
			kit.sound("secondForm", "boss.roar", nil, 1, 0.65)
			if env.Hud then
				env.Hud:title("SECOND FORM", string.upper(lord.second.name), lord.second.line, 2.5, lord.glow)
			end
		end)
		kit.later(math.max(0, s.startsAt + T.rise + 1.6 - env.now()), function()
			env.Body:pose(nil)
		end)
	end

	function it.on_scene(_self: any, s: any)
		drop()
		local wait = s.startsAt - env.now()
		if wait < -1.2 then
			return -- (you came in while it ran: the fight goes on in a moment)
		end
		local Cine = kit.mod("Cinematics")
		if not Cine or Cine.mode() ~= "full" then
			plain(s)
			return
		end
		it.cast = {}
		local home = kit.root()
		local ok, why = pcall(function()
			it.cast.M = monarch(env, s, home)
			it.cast.L = hunter(env, s.lead, home)
		end)
		if not ok then
			warn("[Invasion] the scene's people: " .. tostring(why))
		end
		for _, a in { it.cast.M, it.cast.L } do
			a:hide()
		end
		kit.later(math.max(0, s.startsAt - env.now()), function()
			local lord = env.lords.byId[s.lord] or env.lords.LIST[1]
			local played = it.cast ~= nil and it.cast.M ~= nil and (Cine.play({
				kind = "monarchDuel", lord = s.lord, lead = s.lead, at = s.at, floor = s.floor or s.at[2], yaw = s.yaw, tall = s.tall, rank = s.rank,
				title = lord.second.name, sub = lord.second.line, kicker = "SECOND FORM",
			}))
			if not played then
				drop()
				plain(s)
			end
		end)
	end
	function it.state(_self: any, d: any)
		if d.name ~= "scene" then
			drop()
		end
	end
	function it.clear()
		drop()
		if current == it then
			current = nil
		end
	end
	return it
end

return Duel
