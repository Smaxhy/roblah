--[[
	THE LAST BLOW (BitLeveling, client): how a Gate's boss is brought down, filmed. Three seconds: one
	quiet look at whoever did it, the blow, the boss going its own way, their name. Everybody in the
	room sees the same thing, whoever landed it. client/Cinematics plays it on client/BossSet's kit;
	the server (HunterLive/Dungeon) says who.

		LastBlow.film(C, d)     d: killer (a UserId), who (their name), kind (the boss's), boss, theme
		LastBlow.STRIKES        one for each class: the way they end a fight
		LastBlow.CROWNS         one for each of the game's own Monarchs, on top of it
		LastBlow.FALLS          the boss's own way of dying, by its body and what it is made of

	Nobody is moved: the one you see striking is a double of them, built for the scene (client/Actors),
	and the real one is only not drawn while it runs. The damage was done and counted before it began.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LastBlow = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE = Color3.new(1, 1, 1)
local IDENT = CFrame.identity
local function rx(d: number): CFrame
	return A(rad(d), 0, 0)
end
local function ry(d: number): CFrame
	return A(0, rad(d), 0)
end
local function rz(d: number): CFrame
	return A(0, 0, rad(d))
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function c3(t: any): Color3
	return rgb(t[1], t[2], t[3])
end
local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function hunter(name: string): any
	local ok, m = pcall(function()
		return require((ReplicatedStorage:WaitForChild("LifeSim") :: any).Hunter:FindFirstChild(name))
	end)
	return if ok then m else nil
end

-- the times every one keeps: the blow lands at HIT, it is over at FALL's end, the camera is home at LEN
LastBlow.HIT, LastBlow.LEN = 0.95, 3.75
local HIT = LastBlow.HIT
-- (the reach of a crown's own piece on the floor)
local function C_R(K: any): number
	return math.clamp(K.C.R * 1.4, 5, 18)
end

-- ══ THE CLASSES ══════════════════════════════════════════════════════════════════════════
-- K: C (the set), a (the double), P (its colours, client/FxPieces), fx(name, ...), heart (the middle
-- of the boss), start (where it stands), near (in reach of the boss), H (the boss's height)
local S: { [string]: (any) -> () } = {}
LastBlow.STRIKES = S

-- one long run, one leap, everything in one blow from above
S.fighter = function(K)
	local C, a = K.C, K.a
	local top = K.near + UP * math.min(K.T - K.H * 0.45, 24)
	a:blow(4, "from", 14)
	C:at(0.3, function()
		a:walk(K.start:Lerp(K.near, 0.55), 0.28, { run = true, ease = "in" })
	end)
	K.fly(0.58, 0.8, K.start:Lerp(K.near, 0.55), top, "out")
	K.fly(0.86, HIT, top, K.near, "in")
	C:at(0.6, function()
		a:blow(4, "from", 24)
		C:sound("heavy.whoosh", K.near)
	end)
	C:at(0.88, function()
		a:blow(4, "to", 40)
		K.fx("smear", top, K.near)
	end)
	C:at(HIT, function()
		K.hit(5, { dir = K.way, along = true })
		K.fx("cut", K.heart, UP, K.H * 1.1, 0.5, 0.5)
		K.fx("split", K.near, K.heart + K.way * (K.H * 0.7), {})
	end)
end
-- not there. three lines through it. behind it, putting the blade away
S.assassin = function(K)
	local C, a = K.C, K.a
	local behind = V(K.foot.X, C.floor, K.foot.Z) + K.way * (C.R + 5)
	a:stance(12)
	C:at(0.42, function()
		K.fx("clones", 3, {})
		a:hide()
		C:sound("wind.suck", K.start)
	end)
	for i = 1, 3 do
		C:at(0.5 + i * 0.13, function()
			local ang = i * 2.1
			local d = V(cos(ang), 0, sin(ang)) * (C.R + 7)
			K.fx("smear", K.heart + d + UP * (i - 2) * 1.5, K.heart - d - UP * (i - 2) * 1.5)
			K.fx("cut", K.heart, d.Unit + UP * (i - 2) * 0.4, K.H * 0.8, 0.28, 0.4)
			C:sound("metal.clang", K.heart, { rank = 1, volume = 0.5 })
		end)
	end
	-- (with room behind it, that is where the lens waits for them: their face, the blade, and then it bursts)
	local room = C:room(behind + UP * 3, K.way, 14)
	if room > 8.5 then
		K.shots = function(G: any)
			K.opening(0.5)
			C:shot(0.36, G.wide, G.wide + K.way * (G.T * 0.1), G.mid, G.mid, { ease = "linear", fov = { 66, 58 }, roll = { 8, -3 } })
			local eye = behind + K.way * math.min(room - 1.5, 8) + G.best * 2.6 + UP * 1.5
			C:shot(0.56, eye, eye - K.way * 1.1 + UP * 0.2, behind + UP * 3.9, behind + UP * 4.4, { ease = "out", fov = { 62, 54 }, roll = { -4, 0 } })
		end
	end
	C:at(if K.shots then 0.86 else HIT, function()
		a:show()
		a:place(CFrame.lookAt(behind, behind + K.way))
		a:blow(2, "to", 60)
	end)
	C:at(HIT, function()
		K.hit(4, { ground = false })
	end)
	C:at(HIT + 0.35, function()
		a:stance(4)
		a:look(nil)
	end)
end
-- three circles turn over it, one under the other. then what is behind them comes down through all three
S.mage = function(K)
	local C, a = K.C, K.a
	-- (as high as the room lets it: under a low roof they lie close on its head)
	local high = math.clamp(C:room(K.foot + UP * 3, UP, K.T * 2) + 1, K.T * 1.12 + 2, K.T * 1.9)
	local wide = math.max(C.R * 1.1, K.T * 0.34, 5)
	a:pose({ root = { -8, 0, 0 }, neck = { -20, 0, 0 }, ra = { 168, 10, 0 }, la = { 40, 16, 0 }, rl = { -10, 5 }, ll = { 12, 5 } }, 9)
	C:at(0.02, function()
		K.fx("seal", K.start, 5, 0.6, { figure = "mage", draw = 0.16 })
		K.fx("gather", K.start + UP * 6.6 + K.way, 0.5, { R = 3 })
		C:sound("holy.swell", K.start)
	end)
	for i = 0, 2 do
		C:at(0.4 + i * 0.13, function()
			local at = K.foot + UP * (high - (high - K.T * 1.06) * i / 2)
			K.fx("seal", at, wide * (1.3 - i * 0.24), 1.05 - i * 0.1, { figure = "mage", air = true, draw = 0.14, turn = i * 0.5, thick = math.clamp(wide * 0.62, 4, 9) })
			K.fx("ring", at, wide * 1.2, { up = true, normal = UP, lift = 0 })
			C:sound("holy.chime", at, { rank = 1, volume = 0.5 + i * 0.2 })
		end)
	end
	C:at(HIT - 0.07, function()
		a:pose({ root = { 12, 0, 0 }, ra = { 62, 6, 0 }, la = { 30, 22, 0 }, rl = { 14, 6 }, ll = { -14, 6 } }, 30)
		K.fx("beam", K.foot + UP * high, K.foot, math.clamp(wide * 1.25, 4, 15), { hold = 0.42, wind = 9 })
	end)
	C:at(HIT, function()
		K.hit(5, { R = math.clamp(K.H * 0.6, 7, 20) })
		K.fx("shockwall", K.foot, math.clamp(K.H * 0.7, 6, 16), {})
		K.fx("embers", K.foot, K.H * 0.6, 1.2)
	end)
	K.shots = function(G: any)
		-- their face, from the floor before them; then up past it, at what is turning over its head
		local near = C:room(K.start + UP * 2, K.way, 8)
		local eye = K.start + K.way * math.min(near - 1, 6.4) + G.best * 2.8 + UP * 1.2
		if near > 5 and K.reach - C.R > 8 then
			C:shot(0.46, eye, eye - K.way * 0.7 + UP * 0.25, K.start + UP * 4.4, K.start + UP * 5.6, { ease = "out", fov = { 60, 52 }, roll = { -5, 0 } })
		else
			K.opening(0.46)
		end
		local low = K.foot + K.dir * (C.R + 3.5) + G.best * (C.R * 0.4 + 2) + UP * 1.1
		C:shot(0.45, low, low - K.dir * 1.2, K.foot + UP * (K.T * 0.8), K.foot + UP * (K.T * 0.98), { ease = "smooth", fov = { 74, 84 }, roll = { 12, -6 } })
		local out = G.wide + K.dir * (G.T * 0.26) + UP * 0.6
		C:shot(0.51, out, out + K.dir * (G.T * 0.07), G.mid + UP * (G.T * 0.1), G.mid + UP * (G.T * 0.02), { ease = "out", fov = { 66, 60 }, roll = { 2, 0 } })
	end
end
-- it has been trying to move them all fight. it is moved
S.tanker = function(K)
	local C, a = K.C, K.a
	a:pose({ root = { 16, 0, 0, 0.4 }, neck = { -12, 0, 0 }, ra = { 74, -20, 0 }, la = { 86, -30, 0 }, rl = { 30, 8 }, ll = { -30, 8 } }, 10)
	C:at(0.15, function()
		K.fx("plates", K.start + K.way * 3 + UP * 3, K.way, 5, { life = 0.8 })
		C:sound("earth.scrape", K.start)
	end)
	K.fly(0.5, HIT, K.start, K.near + K.way * 1.5, "in")
	C:at(0.5, function()
		K.fx("dust", K.start, 5)
		C:sound("earth.rumble", K.start)
	end)
	C:at(HIT, function()
		K.hit(5, { dir = K.way, along = true, spikes = "plate" })
		K.fx("shockwall", K.near, math.min(K.H * 0.6, 12), {})
		C:sound("boss.boom", K.heart)
	end)
end
-- one breath in, one arrow; and you fly with it
S.ranger = function(K)
	local C, a = K.C, K.a
	-- (drawn as their own weapon is drawn: a bow, a crossbow, a javelin)
	a:blow(1, "from", 12)
	local LET = 0.5
	local from = K.start + UP * 4.1 + K.way * 2.2
	local dirTo = (K.heart - from).Unit
	-- where its head is at t: held back a moment by the air, then it is there
	local function tip(t: number): Vector3
		local k = clamp01((t - LET) / (HIT - LET))
		return from:Lerp(K.heart, k * (0.35 + 0.65 * k * k))
	end
	C:at(0.06, function()
		K.fx("gather", from, LET - 0.1, { R = 3.4 })
	end)
	local wood = C:block(V(0.24, 0.24, 6), F(from), rgb(58, 42, 34), M.Wood, nil, 1)
	if wood then
		wood.Name = "Shaft"
	end
	local tip1 = C:block(V(0.2, 0.55, 1.9), F(from), rgb(226, 234, 240), M.Metal, "WedgePart", 1)
	local tip2 = C:block(V(0.2, 0.55, 1.9), F(from), rgb(226, 234, 240), M.Metal, "WedgePart", 1)
	local vane1 = C:block(V(0.1, 0.8, 1.7), F(from), K.P.hue, M.SmoothPlastic, "WedgePart", 1)
	local vane2 = C:block(V(0.1, 0.8, 1.7), F(from), K.P.hue, M.SmoothPlastic, "WedgePart", 1)
	local vane3 = C:block(V(0.1, 0.8, 1.7), F(from), K.P.hot, M.SmoothPlastic, "WedgePart", 1)
	K.every(function(t)
		local on = t >= LET and t < HIT + 0.03
		local p = tip(t)
		local cf = CFrame.lookAt(p, p + dirTo) * rz(t * 900)
		for _, q in {
			{ wood, F(0, 0, 3.6) }, { tip1, F(0, 0.27, 0.9) }, { tip2, rz(180) * F(0, 0.27, 0.9) },
			{ vane1, F(0, 0.5, 5.8) }, { vane2, rz(120) * F(0, 0.5, 5.8) }, { vane3, rz(240) * F(0, 0.5, 5.8) },
		} do
			if q[1] then
				q[1].CFrame, q[1].Transparency = cf * q[2], if on then 0 else 1
			end
		end
	end)
	C:at(LET, function()
		a:blow(1, "to", 40)
		C:sound("heavy.whoosh", from)
		-- (the lens goes where they stand: they aren't drawn till it's through)
		a:hide()
		K.fx("tail", function(s: number)
			return tip(LET + s) - dirTo * 6.6
		end, HIT - LET, { w = 0.6, lag = 0.2 })
		K.fx("ring", from, 3, { up = true, normal = -K.way, lift = 0 })
	end)
	for i = 1, 3 do
		local t = LET + (HIT - LET) * (0.36 + i * 0.19)
		C:at(t, function()
			K.fx("ring", tip(t), 1.6 + i * 0.7, { up = true, normal = -K.way, lift = 0 })
		end)
	end
	C:at(HIT, function()
		a:show()
		K.hit(4, { ground = false, dir = K.way })
		K.fx("line", K.heart - K.way * 3, K.heart + K.way * (K.H * 1.7), 1.6, 0.2, 0.5, {})
		K.fx("sparks", K.heart + K.way * C.R, K.H * 0.8, { dir = K.way, spread = 22 })
		K.fx("ring", K.heart + K.way * (C.R * 0.8), K.H * 0.42, { up = true, normal = -K.way, lift = 0 })
		C:shards(K.heart + K.way * C.R, 14, K.H * 0.035, K.P.hot, M.Neon, K.way * 46, C.R * 0.3)
		K.fx("pins", K.foot, C.R * 1.2, 6, {})
	end)
	K.shots = function(G: any)
		-- the string at their cheek; the arrow, from just behind it; and out of its back, at you
		local eye = K.start + K.way * 6.8 + G.best * 2.6 + UP * 3.9
		C:shot(LET, eye, eye - K.way * 0.6, K.start + UP * 4.1 + K.way * 0.8, K.start + UP * 4.2 + K.way * 0.8, { ease = "smooth", fov = { 50, 43 }, roll = { -4, 0 } })
		C:shot(HIT - LET, from - K.way * 4, K.heart, K.heart, K.heart, { keep = true, ease = "linear", fov = { 58, 92 }, roll = { 0, 14 } })
		do
			local shot = C.P.shots[#C.P.shots]
			shot.move = function(k: number)
				local p = tip(LET + k * (HIT - LET))
				local e = p - dirTo * (10.5 - 2 * k) + G.best * 2.2 + UP * 1.7
				-- (shot steeply up at a tall one, the lens behind it would be in the floor)
				return V(e.X, math.max(e.Y, K.start.Y + 0.8), e.Z), p + dirTo * 5
			end
		end
		local back = C:room(K.foot + UP * 4, K.way, C.R + G.T * 0.8)
		if back > C.R + math.max(6, G.T * 0.34) then
			local b = K.foot + K.way * math.min(back - 1.5, C.R + G.T * 0.62) + G.best * (G.T * 0.3) + UP * math.max(1.4, G.T * 0.16)
			C:shot(0.47, b, b + K.way * 0.9, K.foot + UP * (G.T * 0.52), K.foot + UP * (G.T * 0.46), { ease = "out", fov = { 74, 66 }, roll = { 6, 1 } })
		else
			C:shot(0.47, G.wide, G.wide - K.dir * (G.T * 0.08), G.mid, G.mid, { ease = "out", fov = { 62, 56 }, roll = { 5, 1 } })
		end
	end
end
-- it is allowed to stop: two wings open behind them, wider than the room, and close round it
S.healer = function(K)
	local C, a = K.C, K.a
	a:pose({ root = { -4, 0, 0 }, neck = { 8, 0, 0 }, ra = { 84, -28, 0 }, la = { 84, -28, 0 }, rl = { 3, 3 }, ll = { -3, 3 } }, 8)
	local n = if C.low then 5 else 9
	local span = math.clamp(K.T * 0.62, 9, 22)
	local root = K.start + UP * 4.2 - K.way * 0.9
	local light = K.P.hot:Lerp(WHITE, 0.35)
	local wing = {}
	for s = -1, 1, 2 do
		for i = 1, n do
			local u = (i - 1) / (n - 1)
			-- (the long ones on top; two rows, so it is a wing and not a rake)
			local L = span * (0.4 + 0.42 * sin(0.35 + u * 2.1))
			table.insert(wing, { s = s, u = u, L = L, b = C:block(V(0.14, L, L * 0.2), F(root), if i % 2 == 0 then rgb(255, 248, 232) else rgb(244, 230, 204), M.SmoothPlastic, "WedgePart", 1) })
			table.insert(wing, { s = s, u = u, L = L * 0.5, short = true, b = C:block(V(0.2, L * 0.5, L * 0.2), F(root), light, M.Neon, "WedgePart", 1) })
		end
	end
	K.every(function(t)
		local open = 1 - (1 - clamp01((t - 0.36) / 0.4)) ^ 3
		local shut = clamp01((t - HIT + 0.17) / 0.17)
		shut *= shut
		local gone = clamp01((t - HIT - 0.24) / 0.5)
		for _, q in wing do
			if q.b then
				-- (a wing: its arm goes up and out from the shoulder, and the feathers hang from it, the
				-- outer ones longer and more and more level. folded: all of it down their back)
				local arm = root + (K.side * q.s * (0.12 + 0.62 * q.u) + UP * (0.06 + 0.5 * sin(q.u * 2))) * span * (0.12 + 0.88 * open)
				local ang = rad(174 - (8 + 96 * q.u ^ 1.3) * open) * q.s
				local up = UP * cos(ang) + K.side * sin(ang)
				local at = arm + up * (q.L * 0.46) - K.way * (if q.short then 0.1 else 0.35 + q.u * 0.5)
				local spread = CFrame.lookAt(at, at + K.way, up) * ry(90 * q.s) -- (a wedge is thin across: its broad side to the front)
				-- (round it: each stands where a palm would be)
				local th = pi * (0.1 + 0.8 * q.u) * q.s
				local ring = V(0, 0, 0) + K.dir * cos(th) + K.side * sin(th)
				local h = K.foot + UP * (K.T * 0.5 + gone * K.H * 0.5) + ring * (C.R * 0.85 + 1.5 + gone * K.H * 0.5 + (if q.short then 0.7 else 0))
				local round = CFrame.lookAt(h, h - ring, (UP + ring * -0.4).Unit) * ry(90 * q.s)
				q.b.CFrame = spread:Lerp(round, shut)
				q.b.Size = V(0.14, q.L + shut * (K.H * 0.95 - q.L), q.L * (if q.short then 0.4 else 0.2) + shut * C.R * 0.34)
				q.b.Transparency = math.max(1 - open * 0.92, gone)
			end
		end
	end)
	C:at(0.05, function()
		K.fx("seal", K.start, 5, 1.2, { figure = "healer" })
		C:sound("holy.swell", K.foot)
	end)
	C:at(0.36, function()
		a:pose({ root = { -10, 0, 0 }, neck = { -16, 0, 0 }, ra = { 150, 34, 0 }, la = { 150, 34, 0 }, rl = { 3, 3 }, ll = { -3, 3 } }, 9)
		K.fx("petals", root, 6, 12, {})
		C:sound("wind.suck", root)
	end)
	C:at(HIT - 0.17, function()
		a:pose({ root = { 6, 0, 0 }, neck = { 4, 0, 0 }, ra = { 88, -34, 0 }, la = { 88, -34, 0 }, rl = { 10, 4 }, ll = { -8, 4 } }, 16)
	end)
	C:at(HIT, function()
		K.hit(4, { ground = false })
		K.fx("shafts", K.foot, K.H * 0.8)
		K.fx("petals", K.heart, K.H * 0.5, 16, {})
		C:sound("holy.chime", K.heart)
	end)
	K.shots = function(G: any)
		-- their hands and their face; the wings; and what they close on
		local eye = K.start + K.way * 4.6 - G.best * 1.7 + UP * 3.6
		C:shot(0.36, eye, eye - K.way * 0.3, K.start + UP * 4.2, K.start + UP * 4.3, { ease = "smooth", fov = { 44, 40 } })
		local low = K.start + K.way * math.clamp(K.reach - C.R - 1, 5, 9.5) + G.best * 1.6 + UP * 1.5
		C:shot(0.44, low, low + K.way * 0.6 + UP * 0.2, K.start + UP * 4.6, K.start + UP * (5 + span * 0.2), { ease = "out", fov = { 62, 86 }, roll = { 4, 0 } })
		C:shot(0.62, G.wide, G.wide - K.dir * (G.T * 0.06), G.mid, G.mid + UP * (G.T * 0.03), { ease = "out", fov = { 64, 58 }, roll = { -3, 0 } })
	end
end

-- ══ THE MONARCHS ═════════════════════════════════════════════════════════════════════════
-- what a crowned Hunter adds: the sky of their crown over the same moment
local X: { [string]: (any) -> () } = {}
LastBlow.CROWNS = X

X.edges = function(K) -- every blade in the room turns to look at it
	local C = K.C
	local list = {}
	for i = 1, if C.low then 5 else 11 do
		local ang = (i / 11 - 0.5) * pi * 1.3
		local at = K.heart - K.way * (cos(ang) * K.H * 0.8) + K.side * (sin(ang) * K.H * 0.9) + UP * (K.H * (0.45 + 0.12 * (i % 3)))
		list[i] = { at = at, b = C:block(V(0.35, 0.12, 5), CFrame.lookAt(at, at + UP), K.P.hot, M.Neon, "WedgePart", 1) }
	end
	K.every(function(t)
		for i, q in list do
			if q.b then
				local turn = clamp01((t - 0.2 - i * 0.02) / 0.3)
				local go = clamp01((t - HIT + 0.12) / 0.12)
				local p = q.at:Lerp(K.heart, go * go)
				q.b.CFrame = CFrame.lookAt(q.at, q.at + UP):Lerp(CFrame.lookAt(q.at, K.heart), turn).Rotation + p
				q.b.Transparency = if t > HIT + 0.05 then 1 else 1 - turn
			end
		end
	end)
	C:at(HIT, function()
		K.fx("cut", K.heart, K.side, K.H * 2, 0.6, 0.7)
	end)
end
X.anvil = function(K) -- the hammer the world was made with
	local C = K.C
	local steel = rgb(92, 88, 96)
	local head = C:block(V(K.H * 0.34, K.H * 0.34, K.H * 0.6), F(K.heart), steel, M.Metal, nil, 1)
	local band = C:block(V(K.H * 0.37, K.H * 0.37, K.H * 0.1), F(K.heart), K.P.hue, M.Neon, nil, 1)
	K.every(function(t)
		local k = clamp01((t - 0.35) / 0.35)
		local d = clamp01((t - HIT + 0.14) / 0.14)
		local cf = F(K.foot + UP * (K.H * (1.6 - 0.75 * d * d))) * CFrame.lookAt(V(0, 0, 0), K.side) * rx(0)
		for _, q in { head, band } do
			if q then
				q.CFrame = cf
				q.Transparency = if t > HIT + 0.35 then clamp01((t - HIT - 0.35) / 0.3) else 1 - k
			end
		end
	end)
	C:at(HIT, function()
		K.fx("ground", K.foot, K.H * 0.7)
		C:sound("metal.clang", K.heart)
	end)
end
X.wilds = function(K) -- something with more teeth than the boss
	local C = K.C
	local teeth = {}
	local n = if C.low then 4 else 7
	for s = -1, 1, 2 do
		for i = 1, n do
			local u = (i - (n + 1) / 2) / n
			table.insert(teeth, { s = s, u = u, b = C:block(V(K.H * 0.07, K.H * (0.24 - 0.2 * u * u), K.H * 0.09), F(K.heart), K.P.hot, M.Neon, "WedgePart", 1) })
		end
	end
	K.every(function(t)
		local k = clamp01((t - 0.35) / 0.3)
		local shut = clamp01((t - HIT + 0.12) / 0.12)
		for _, q in teeth do
			if q.b then
				local open = K.H * (0.62 - 0.5 * shut * shut)
				q.b.CFrame = F(K.heart + K.side * (q.u * K.H * 0.9) - K.way * (C.R * (1 - q.u * q.u) * 0.7) + UP * (q.s * open)) * rz(if q.s > 0 then 180 else 0)
				q.b.Transparency = if t > HIT + 0.2 then clamp01((t - HIT) / 0.4) else 1 - 0.85 * k
			end
		end
	end)
	C:at(0.4, function()
		C:sound("boss.growl", K.start)
	end)
end
X.codex = function(K) -- a spell with more than one page
	for i = 0, 3 do
		K.C:at(0.15 + i * 0.16, function()
			K.fx("ring", K.foot + UP * (K.H * (0.3 + i * 0.34)), K.H * (0.62 - i * 0.09), {})
			K.C:sound("holy.chime", K.heart)
		end)
	end
	K.C:at(HIT, function()
		K.fx("skyRain", K.foot, C_R(K), 9, {})
	end)
end
X.storm = function(K) -- nine
	for i = 1, 9 do
		K.C:at(0.35 + i * 0.068, function()
			local ang = i * 2.4
			local d = V(cos(ang), 0, sin(ang)) * (K.H * 0.7 * (1 - i / 9))
			K.fx("bolt", K.foot + d + UP * (K.H * 2.2), K.foot + d, { width = 0.35 + i * 0.05, life = 0.22 })
			if i % 3 == 0 then
				K.C:sound("earth.crack", K.foot)
			end
		end)
	end
end
X.furnace = function(K) -- the floor under it opens like an oven door
	K.C:at(0.3, function()
		K.fx("cool", K.foot, K.H * 0.6, 1.8)
		K.C:sound("fire.sizzle", K.foot)
	end)
	K.C:at(HIT, function()
		K.fx("beam", K.foot, K.foot + UP * (K.H * 1.7), math.clamp(K.C.R * 0.7, 2, 6), { hold = 0.5 })
		K.C:shards(K.foot + UP * 2, 16, K.H * 0.04, K.P.hot, M.Neon, UP * 46, K.C.R)
		K.C:sound("fire.explode", K.foot)
	end)
end
X.grave = function(K) -- what is under the floor has been waiting for it
	local C = K.C
	local Bones = client("BoneKit")
	if not Bones then
		return
	end
	local kit = Bones.new(function(props: any)
		local p = C:block(V(1, 1, 1), F(K.foot - UP * 400), Bones.BONE, M.Limestone)
		if p then
			for k, v in props do
				p[k] = v
			end
		end
		return p
	end, C.low)
	-- (a cage: ribs all round it, one after another, bent over it; at HIT they shut like a hand)
	local n = if C.low then 6 else 9
	local wide = K.C.R + math.clamp(K.H * 0.22, 2.5, 9)
	local ribs = {}
	for i = 1, n do
		local ang = (i - 0.5) / n * pi * 2
		local d = K.way * cos(ang) + K.side * sin(ang)
		ribs[i] = { s = kit.rib(LastBlow.LEN, K.H * (1.02 + 0.16 * (i % 3)), 0.62), d = d, t = 0.22 + ((i * 4) % n) / n * 0.36 }
	end
	K.every(function(t)
		local shut = clamp01((t - HIT + 0.1) / 0.1)
		local down = clamp01((t - HIT - 0.35) / 0.55)
		for _, q in ribs do
			local up = clamp01((t - q.t) / 0.22)
			up = 1 - (1 - up) ^ 3
			local at = K.foot + q.d * (wide * (1 - 0.24 * shut * shut))
			q.s.set(CFrame.lookAt(at, at - q.d) * rx(-12 * shut * shut), up * (1 - down * down))
		end
	end)
	for i, q in ribs do
		C:at(q.t, function()
			K.fx("dust", K.foot + q.d * wide, K.H * 0.16)
			if i % 2 == 1 then
				C:sound("earth.crack", K.foot, { rank = 1, volume = 0.5 })
			end
		end)
	end
	C:at(0.22, function()
		C:sound("earth.rumble", K.foot)
		C:shake(0.25)
	end)
	C:at(HIT - 0.02, function()
		C:sound("bell.ring", K.heart)
	end)
end
X.veil = function(K) -- the lights go out, and there is one line
	K.C:at(0.4, function()
		K.dark(0.42, HIT + 0.1)
	end)
	K.C:at(HIT, function()
		K.fx("cut", K.heart, (K.side + UP * 0.35).Unit, K.H * 2.4, 0.4, 0.8)
	end)
end
X.venoms = function(K) -- it was over a while ago; it hadn't been told
	K.C:at(0.3, function()
		K.fx("spikes", K.foot, C_R(K), "thorn", {})
		K.C:sound("water.bubble", K.foot)
	end)
	for i = 1, if K.C.low then 3 else 8 do
		local b = K.C:round(V(1, 1, 1), F(K.foot), K.P.hue, M.Glass, 0.35)
		local ang, r = i * 2.4, K.C.R * (0.5 + 0.06 * i)
		K.every(function(t)
			local u = clamp01((t - 0.3 - i * 0.05) / 1.1)
			if b then
				local s = K.H * 0.07 * sin(u * pi)
				b.Size = V(s, s, s)
				b.CFrame = F(K.foot + V(cos(ang) * r, u * K.H * 0.9, sin(ang) * r))
			end
		end)
	end
end
X.winter = function(K) -- it stops. all of it
	K.frozen = true
	K.C:at(0.3, function()
		K.fx("spikes", K.foot, C_R(K) * 1.2, "ice", {})
		K.C:sound("frost.cracks", K.foot)
	end)
	K.C:at(0.55, function()
		K.C:stone(rgb(186, 220, 244), M.Ice)
		K.C:still(0, 9)
	end)
	K.C:at(HIT, function()
		K.C:sound("frost.shatter", K.heart)
	end)
end
X.mountain = function(K) -- two cliffs, and it between them
	local C = K.C
	local slabs = {}
	for s = -1, 1, 2 do
		for r = 0, 2 do
			table.insert(slabs, { s = s, r = r, b = C:block(V(K.H * 0.5, K.H * 0.44, K.H * 0.9), F(K.foot - UP * K.H), rgb(112, 96, 84):Lerp(rgb(70, 62, 60), r * 0.3), M.Slate, if r == 2 then "WedgePart" else "Part") })
		end
	end
	K.every(function(t)
		local up = clamp01((t - 0.25) / 0.4)
		local shut = clamp01((t - HIT + 0.13) / 0.13)
		local down = clamp01((t - HIT - 0.3) / 0.5)
		for _, q in slabs do
			if q.b then
				local off = K.H * (1.15 - 0.75 * shut * shut) - q.r * K.H * 0.04
				q.b.CFrame = CFrame.lookAt(K.foot, K.foot + K.way) + K.side * (q.s * off) + UP * (K.H * (0.22 + q.r * 0.42) - K.H * 1.5 * (1 - (1 - (1 - up) ^ 3)) - K.H * 1.6 * down * down)
			end
		end
	end)
	C:at(0.25, function()
		C:sound("earth.rumble", K.foot)
		C:shake(0.25)
	end)
end
X.bastion = function(K) -- a wall on every side of it. then no room between them
	K.C:at(0.25, function()
		for i = 0, 3 do
			local ang = i * pi / 2
			local d = V(cos(ang), 0, sin(ang))
			K.fx("plates", K.foot + d * (K.C.R + 3) + UP * (K.H * 0.4), -d, 4, { life = 0.75 })
		end
	end)
	K.C:at(HIT, function()
		K.fx("shockwall", K.foot, C_R(K) * 1.3, {})
	end)
end
X.tide = function(K) -- the sea comes in for it
	local C = K.C
	local drops = {}
	for i = 1, if C.low then 6 else 14 do
		drops[i] = { u = (i - 0.5) / 14 * (if C.low then 14 / 6 else 1) - 0.5, b = C:round(V(1, 1, 1), F(K.start - UP * 20), K.P.hue:Lerp(WHITE, (i % 3) * 0.2), M.Glass, 0.2) }
	end
	K.every(function(t)
		local k = clamp01((t - 0.35) / 0.95)
		for i, q in drops do
			if q.b then
				local h = K.H * 0.85 * sin(clamp01(k * 1.1) * pi) * (1 - 0.5 * math.abs(q.u))
				local p = K.start:Lerp(K.foot + K.way * (K.H * 0.8), k) + K.side * (q.u * K.H * 1.7)
				q.b.CFrame = F(p.X, C.floor + h * 0.42, p.Z) * ry(i * 40) * rx(-20)
				q.b.Size = V(K.H * 0.36, math.max(0.1, h), K.H * 0.3)
				q.b.Transparency = 0.2 + 0.8 * clamp01((k - 0.75) * 4)
			end
		end
	end)
	C:at(0.4, function()
		C:sound("water.boom", K.start)
	end)
	C:at(HIT, function()
		C:sound("water.burst", K.foot)
	end)
end
X.horizon = function(K) -- it was loosed before you came in
	K.C:at(HIT - 0.1, function()
		local far = K.heart - K.way * 120 + UP * 60
		K.fx("line", far, K.heart + K.way * (K.H * 0.6), 1.1, 0.2, 0.7, {})
	end)
	K.C:at(HIT, function()
		K.fx("ring", K.heart, K.H * 0.9, { up = true })
	end)
end
X.sky = function(K) -- up, and the wind does the rest
	K.C:at(0.3, function()
		K.fx("shafts", K.foot, K.H)
		K.fx("dust", K.foot, K.H * 0.7)
		K.C:sound("wind.big", K.foot)
	end)
	for i = 1, 5 do
		K.C:at(0.5 + i * 0.09, function()
			local ang = i * 1.26
			local d = V(cos(ang), 0, sin(ang)) * (K.H * 1.1)
			K.fx("airBlade", K.heart + d + UP * K.H * 0.4, K.heart - d, 4, { tilt = i * 35 })
		end)
	end
end
X.host = function(K) -- they are not alone
	local C = K.C
	local list = {}
	local n = if C.low then 3 else 7
	for i = 1, n do
		local u = (i - (n + 1) / 2)
		local p = K.start - K.way * (2 + math.abs(u) * 1.2) + K.side * (u * 5)
		local cf = CFrame.lookAt(p, p + K.way)
		local g = K.P.hue:Lerp(rgb(20, 20, 30), 0.35)
		table.insert(list, { at = p, b = {
			{ C:block(V(2, 2, 1), cf, g, M.Neon, nil, 1), F(0, 3, 0) },
			{ C:block(V(1.1, 1.1, 1.1), cf, K.P.hot, M.Neon, nil, 1), F(0, 4.6, 0) },
			{ C:block(V(1.8, 2, 1), cf, g, M.Neon, nil, 1), F(0, 1, 0) },
			{ C:block(V(0.2, 0.2, 7), cf, K.P.hot, M.Neon, nil, 1), F(1.4, 3.2, -2) },
		} })
	end
	K.every(function(t)
		for i, q in list do
			local seen = clamp01((t - 0.15 - i * 0.03) / 0.25) * (1 - clamp01((t - HIT - 0.1) / 0.35))
			local run = clamp01((t - 0.6) / 0.35)
			local p = q.at:Lerp(K.near + K.side * ((i - (n + 1) / 2) * 2.2), run * run)
			for _, b in q.b do
				if b[1] then
					b[1].CFrame = CFrame.lookAt(p, p + K.way) * b[2]
					b[1].Transparency = 1 - 0.6 * seen
				end
			end
		end
	end)
	C:at(0.6, function()
		C:sound("earth.rumble", K.start)
	end)
end
X.bloom = function(K) -- something grows where it stood
	K.bloom = true
	K.C:at(0.3, function()
		K.fx("spikes", K.foot, C_R(K), "thorn", {})
	end)
	K.C:at(HIT, function()
		K.fx("spikes", K.foot, C_R(K) * 1.2, "petal", {})
		K.fx("petals", K.heart, K.H * 0.7, 24, {})
	end)
end
X.dawn = function(K) -- morning, through a ceiling
	K.C:at(0.25, function()
		K.dark(0.25, HIT)
	end)
	K.C:at(HIT - 0.04, function()
		K.fx("beam", K.foot + UP * (K.H * 2.4) - K.way * 8, K.foot, math.clamp(K.C.R, 3, 8), { hold = 0.7 })
		K.fx("shafts", K.foot, K.H * 1.1)
		K.C:sound("holy.swell", K.foot)
	end)
end
X.choir = function(K) -- the last note is held
	for i = 1, 5 do
		K.C:at(0.2 + i * 0.15, function()
			K.fx("ring", K.start:Lerp(K.heart, i / 5) + UP * 2, 2 + i * K.H * 0.09, { up = true })
			K.C:sound("holy.chime", K.heart, { rank = 1, volume = 0.2 + i * 0.1 })
		end)
	end
end

-- ══ THE FALLS ════════════════════════════════════════════════════════════════════════════
-- t: when the blow lands. Each has till LEN - 0.75; then the camera is on its way home.
local D: { [string]: (any, any, number) -> () } = {}
LastBlow.FALLS = D

-- (it goes out as light, all of it at once, from wherever it has come to lie: client/BossSet burn)
local function rise(C: any, t0: number, t1: number, _up: boolean?)
	C:burn(t0 + 0.15, t1 + 0.5)
end

-- to its knees, then down past them
D.kneel = function(C, K, t)
	C:pose(t, t + 0.12, { Torso = rx(16), Head = rx(22), ArmR = rx(-20) * rz(40), ArmL = rx(-20) * rz(-40) }, "out")
	C:pose(t + 0.3, t + 0.72, { Torso = rx(-20), Head = rx(-30), LegR = rx(76), LegL = rx(76), ArmR = rx(20), ArmL = rx(20) }, "in")
	C:move(t + 0.3, t + 0.72, C:feet(V(0, -C.H * 0.24, 0)), "in")
	C:pose(t + 0.85, t + 1.3, { Torso = rx(-46), Head = rx(-34), LegR = rx(76), LegL = rx(76), ArmR = rx(58) * rz(8), ArmL = rx(58) * rz(-8) }, "in")
	C:at(t + 0.72, function()
		C:sound("heavy.hit", C.foot)
		C:shake(0.3)
		C:fx("dust", C.foot, C.H * 0.4)
	end)
	rise(C, t + 0.85, t + 1.4)
end
-- backwards, all of it at once, like a tree
D.topple = function(C, K, t)
	C:pose(t, t + 0.4, { Torso = rx(10), Head = rx(20), ArmR = rx(30) * rz(70), ArmL = rx(30) * rz(-70) }, "out")
	C:move(t + 0.2, t + 0.95, C:feet(V(0, C.R * 0.6, 0), rx(88)), "in")
	C:at(t + 0.95, function()
		C:sound("boss.quake", C.foot)
		C:shake(0.9)
		C:fx("ground", C.foot - C.front * (C.H * 0.5), C.H * 0.55)
		C:fx("dust", C.foot - C.front * (C.H * 0.5), C.H * 0.7)
	end)
	rise(C, t + 1.0, t + 1.42)
end
-- cracks, then only the pieces of it
D.shatter = function(C, K, t)
	local ice = K.frozen
	local color, mat = if ice then rgb(196, 226, 246) else rgb(104, 100, 108), if ice then M.Ice else M.Slate
	C:still(t, 9)
	C:pose(t, t + 0.1, { Torso = rx(6) * ry(8), Head = rx(10) }, "out")
	C:at(t + 0.12, function()
		C:sound("earth.crack", C.foot)
	end)
	-- (in its own pieces: its arms, its legs, its head, each where it lands)
	local heap = C:apart(-K.way)
	if ice then
		C:at(t + 0.02, function()
			C:stone(color, mat)
		end)
	end
	if heap then
		C:pose(t + 0.44, t + 0.92, heap, "in")
	end
	C:at(t + 0.42, function()
		if not heap then
			C:hide(function()
				return 0
			end)
		end
		C:sound(if ice then "frost.shatter" else "boss.debris", C.foot)
		C:shards(C:p(0, 0, 0.5), if heap then 16 else 40, C.H * (if heap then 0.06 else 0.12), color, mat, UP * (C.H * 0.5), C.R * 0.5, { wild = C.H * 0.7 })
	end)
	C:at(t + 0.9, function()
		C:sound("boss.boom", C.foot)
		C:shake(0.6)
		C:fx("ground", C.foot, C.H * 0.45)
		C:fx("dust", C.foot, C.H * 0.6)
		C:eyes(0)
	end)
	if heap then
		rise(C, t + 1.0, t + 1.5)
	end
end
-- it burns down to where it started: one ember
D.burnout = function(C, K, t)
	C:pose(t, t + 0.2, { Torso = rx(18), Head = rx(26), ArmR = rx(150) * rz(20), ArmL = rx(150) * rz(-20), WingR = rz(40), WingL = rz(-40) }, "out")
	C:pose(t + 0.45, t + 1.1, { Torso = rx(-50), Head = rx(-30), ArmR = rx(40), ArmL = rx(40), LegR = rx(50), LegL = rx(50) }, "in")
	C:move(t + 0.45, t + 1.1, C:feet(V(0, -C.H * 0.3, 0)), "in")
	C:at(t + 0.4, function()
		C:stone(rgb(36, 32, 34), M.Basalt)
		C:sound("fire.sizzle", C.foot)
	end)
	rise(C, t + 0.75, t + 1.38)
	C:at(t + 1.1, function()
		C:fx("cool", C.foot, C.R, 1.6)
	end)
end
-- the floor takes it back
D.sink = function(C, K, t)
	C:pose(t, t + 0.25, { Torso = rx(16) * ry(-20), Head = rx(24), ArmR = rx(170) * rz(16), ArmL = rx(120) * rz(-30), Body = rx(-8) }, "out")
	C:move(t + 0.25, t + 1.35, C:feet(V(0, -C.H * 1.2, 0), ry(70)), "in")
	local pool = C:round(V(1, 0.3, 1), F(C.foot + UP * 0.08), if C.info.kind and string.find(C.info.kind, "slime") then C.hue else rgb(26, 62, 80), M.Glass, 0.12, "pool")
	local prev = C.each
	C.each = function(q: number, dt: number)
		if prev then
			prev(q, dt)
		end
		if pool then
			local w = C.R * 2.6 * clamp01((q - t) / 0.35) * (1 - 0.6 * clamp01((q - t - 1.1) / 0.5))
			pool.Size = V(w, 0.3, w)
		end
	end
	for i = 0, 3 do
		C:at(t + 0.35 + i * 0.25, function()
			C:sound("water.bubble", C.foot)
			C:shards(C.foot + UP, 4, C.H * 0.04, C.hue, M.Glass, UP * 18, C.R * 0.5)
		end)
	end
	C:at(t + 1.3, function()
		C:hide(function()
			return 0
		end)
		C:sound("water.splash", C.foot)
	end)
end
-- on its back, its legs folding in over it one by one
D.curl = function(C, K, t)
	C:move(t, t + 0.35, C:feet(V(0, C.H * 0.75, 0), rx(90)), "out")
	C:move(t + 0.35, t + 0.62, C:feet(V(0, C.H * 1.02, 0), rx(180)), "in")
	C:at(t + 0.62, function()
		C:sound("heavy.hit", C.foot)
		C:shake(0.3)
		C:fx("dust", C.foot, C.H * 0.5)
	end)
	local a, b = {}, {}
	for i = 1, 4 do
		a["LegR" .. i], a["LegL" .. i] = rz(24), rz(-24)
		b["LegR" .. i], b["LegL" .. i] = rz(-68), rz(68)
	end
	a.Abdomen, b.Abdomen = rx(14), rx(8)
	b.ArmR, b.ArmL, b.LegR, b.LegL = rx(110) * rz(-30), rx(110) * rz(30), rx(90), rx(90)
	C:pose(t, t + 0.3, a, "out")
	C:pose(t + 0.7, t + 1.05, b, "inOut")
	rise(C, t + 1.0, t + 1.42)
end
-- it was in the air. it isn't now
D.crash = function(C, K, t)
	local air = C.info.hover or 0
	C:pose(t, t + 0.2, { WingR = rz(-50), WingL = rz(-10), Head = rx(30), Body = rx(20), Jaw = rx(30), Torso = rx(14), ArmR = rz(60), ArmL = rz(-60) }, "out")
	C:move(t, t + 0.25, C:feet(V(0, C.H * 0.18, 0), rz(-20)), "out")
	C:move(t + 0.25, t + 0.7, C:feet(V(0, -air, 0) - V(0, C.H * 0.1, 0), rz(64)), "in")
	C:pose(t + 0.7, t + 0.85, { WingR = rz(30), WingL = rz(-60), Head = rx(-24), Body = rx(-6), Jaw = rx(4) }, "out")
	C:at(t + 0.7, function()
		C:sound("boss.crash", C.foot)
		C:shake(0.6)
		C:fx("ground", C.foot, C.H * 0.6)
		C:fx("dust", C.foot, C.H * 0.7)
	end)
	rise(C, t + 0.9, t + 1.4)
end
-- let go: up, and out
D.release = function(C, K, t)
	C:pose(t, t + 0.5, { Torso = rx(20), Head = rx(34), ArmR = rx(-10) * rz(70), ArmL = rx(-10) * rz(-70), WingR = rz(40), WingL = rz(-40) }, "out")
	C:move(t + 0.2, t + 1.35, C:feet(V(0, C.H * 0.35, 0)), "smooth")
	C:at(t + 0.4, function()
		C:sound("wind.night", C.foot)
	end)
	rise(C, t + 0.35, t + 1.3, true)
end
-- on its feet. only there is nobody in the armour any more
D.stand = function(C, K, t)
	C:pose(t, t + 0.15, { Torso = rx(8), Head = rx(8) }, "out")
	C:pose(t + 0.3, t + 0.7, { Torso = rx(-14), Head = rx(-34), ArmR = rx(34) * rz(-10), ArmL = rx(34) * rz(10) }, "inOut")
	C:still(t + 0.3, 9)
	C:at(t + 0.7, function()
		C:eyes(0)
		C:stone(rgb(92, 92, 100), M.Slate)
		C:sound("metal.clang", C.foot)
	end)
	rise(C, t + 0.95, t + 1.42)
end
-- it stays: a stump, a few flowers
D.root = function(C, K, t)
	C:pose(t, t + 0.6, { Torso = rx(-16) * rz(10), Head = rx(-20), ArmR = rx(20) * rz(70), ArmL = rx(20) * rz(-50) }, "inOut")
	C:still(t + 0.6, 9)
	C:at(t + 0.35, function()
		C:stone(rgb(84, 66, 48), M.Wood)
		C:sound("earth.scrape", C.foot)
	end)
	C:at(t + 0.8, function()
		C:fx("petals", C:p(0, 0, 0.7), C.H * 0.6, 18, {})
	end)
	rise(C, t + 0.9, t + 1.42)
end

-- which way a kind goes (nobody listed: its knees)
local FALL_OF: { [string]: string } = {
	rune_sentinel = "shatter", crystal_golem = "shatter", stone_golem = "shatter", mud_golem = "sink", magma_golem = "burnout", inferno_elemental = "burnout", dragonkin_flamecaller = "burnout",
	frost_elemental = "shatter", colossus = "topple", hill_giant = "topple", giant_youngling = "topple", frost_giant_jarl = "topple", frost_troll = "topple", troll = "topple",
	crowned_slime = "sink", kraken_spawn = "sink", bog_toad = "sink", merfolk_tidecaller = "sink", naga_siren = "sink", naga_tidecaller = "sink",
	phase_spider = "curl", weaver_spider = "curl", blade_mantis = "curl", ironback_centipede = "curl", winged_ant = "crash", ant_royal_guard = "curl",
	wyvern = "crash", storm_wyvern = "crash", thunderbird = "crash", harpy_shrieker = "crash", shriek_bat = "crash",
	wraith = "release", lich = "release", demon_warlock = "release", dark_elf_sorceress = "release",
	grave_knight = "stand", demon_knight = "stand", hollow_king = "stand", warlord = "stand", skeleton = "shatter",
	elder_treant = "root", treant = "root", forest_elf_druid = "root", spore_shambler = "root",
	measure_weigher = "numbers", measure_auditor = "pages", measure_plumb = "point",
	measure_long = "shatter", measure_short = "shatter", measure_crown = "stand", measure_gatewright = "unbuilt", measure_end = "uncounted",
	last_guest = "encore", last_drover = "herd",
}
do
	local measure = client("MeasureScenes")
	if measure then
		measure.falls(D)
	end
	local debt = client("DebtScenes") -- (and act 2's)
	if debt then
		debt.falls(D)
	end
	local kings = client("KingScenes") -- (and act 3's)
	if kings then
		kings.falls(D)
	end
	local climb = client("ClimbScenes") -- (act 4's)
	if climb then
		climb.falls(D)
	end
	local last = client("EndScenes") -- (act 5's)
	if last then
		last.falls(D)
	end
	local carnival = client("CarnivalScenes") -- (the Night Carnival's host)
	if carnival then
		carnival.falls(D)
	end
	local edge = client("SteppeEdgeScenes") -- (the Hollow Steppe's last)
	if edge then
		edge.falls(D)
	end
end
function LastBlow.fallOf(kind: string?): string
	return FALL_OF[kind or ""] or "kneel"
end

-- ══ THE FILM ═════════════════════════════════════════════════════════════════════════════
local CLASS_LOOK = { fighter = "physical", mage = "mana", assassin = "void", tanker = "earth", ranger = "wind", healer = "holy" }

function LastBlow.film(C: any, d: any)
	local H, foot = C.H, C.foot
	local killer: any = nil
	for _, p in Players:GetPlayers() do
		if p.UserId == d.killer then
			killer = p
		end
	end
	local body = killer and killer.Character
	local mine = killer == Players.LocalPlayer
	local class = tostring(body and body:GetAttribute("Class") or d.class or "fighter")
	local strike = S[class] or S.fighter
	-- (their colours: their class's, or their own path's; a Monarch's crown)
	local Sub = hunter("Subclasses")
	local path = body and body:GetAttribute("Subclass") or d.subclass
	local crown = body and body:GetAttribute("CrownPath") or d.crown
	local entry: any = nil
	for _, s in (Sub and Sub.list) or {} do
		if s.id == (crown or path) then
			entry = s
		end
	end
	local Pieces, Actors = client("FxPieces"), client("Actors")
	-- where they stand: in front of it, on the side they really are if that's open
	local from = body and body:FindFirstChild("HumanoidRootPart")
	local to = if from then from.CFrame.Position - foot else C.front
	local flat = V(to.X, 0, to.Z)
	local dir = if flat.Magnitude > 1 and flat.Unit:Dot(C.front) > 0.35 then flat.Unit else C.front
	-- (a worm, a centipede: far longer than it is tall. It ends where they meet, at the end of it that is before them;
	-- counted from its middle, they stood in its neck)
	local past = C:span(dir) - C.R
	if past > 2 then
		foot += dir * past
	end
	local reach = math.min(C.R + 15, C:room(foot + UP * 4, dir, C.R + 17) - 2)
	reach = math.max(reach, C.R + 4)
	local start, near = foot + dir * reach, foot + dir * (C.R * 0.75 + 2.6)
	local way = -dir
	local side = way:Cross(UP).Unit
	-- (one that hangs in the air is that much higher: it is struck where it is)
	local T = H + (C.info.hover or 0)
	local heart = foot + UP * (T - H * 0.4)
	local P = Pieces and Pieces.look({
		at = heart, dir = way, hue = entry and c3(entry.color.core) or nil, hot = entry and c3(entry.color.glow) or nil, deep = entry and c3(entry.color.dark) or nil,
		element = CLASS_LOOK[class] or "physical", me = true, tier = if crown then 6 else 5, ult = true, class = class, floor = C.floor,
	})
	local a = nil
	if Actors and body then
		local ok, r = pcall(Actors.double, C.S.folder, body)
		a = ok and r or nil
	end
	local still = { walk = true, pose = true, blow = true, stance = true, place = true, look = true, face = true, hide = true, show = true, step = true, destroy = true, mood = true }
	-- (their body isn't here to copy: the blow is seen without them)
	a = a or setmetatable({ none = true, model = nil }, { __index = function(_, k)
		return if still[k] then function(q)
			return q
		end else nil
	end })
	if P and a.model then
		P.model = a.model
	end
	local ticks: { any } = {}
	local K: any = { C = C, a = a, P = P or { hue = C.hue, hot = C.hue:Lerp(WHITE, 0.6) }, way = way, side = side, heart = heart, foot = foot, start = start, near = near, H = H }
	K.fx = function(name: string, ...)
		C.api.call("SceneSfx", "fx", name, ...)
		if P then
			local ok, why = pcall(Pieces[name], P, ...)
			if not ok then
				warn("[LastBlow] " .. name .. ": " .. tostring(why))
			end
		end
	end
	K.every = function(f)
		table.insert(ticks, f)
	end
	K.fly = function(t0: number, t1: number, p0: Vector3, p1: Vector3, how: string)
		K.every(function(t)
			if t >= t0 and t < t1 + 0.05 then
				local k = clamp01((t - t0) / (t1 - t0))
				k = if how == "in" then k * k else 1 - (1 - k) ^ 2
				local p = p0:Lerp(p1, k)
				a:place(CFrame.lookAt(p, p + way))
			end
		end)
	end
	local night = { 9, 9 }
	K.dark = function(t0: number, t1: number)
		night = { t0, t1 }
	end
	K.hit = function(weight: number, o: any)
		o.R = o.R or math.clamp(H * 0.45, 5, 16)
		o.quiet = true
		K.fx("impactFrame", heart, { C.model })
		K.fx("blow", if o.ground == false then heart else foot, weight, o)
		C:shake(0.7)
		C:sound("boss.boom", heart)
	end

	a:place(CFrame.lookAt(start, start + way))
	a:look(heart)
	a:mood("fierce")
	-- it is beaten and knows it: held up by nothing much
	C:pose(0, 0.12, { Torso = rx(-22), Head = rx(-16), Body = rx(-6), ArmR = rx(14) * rz(10), ArmL = rx(14) * rz(-10), Jaw = rx(14) }, "out")
	C:pose(0.12, HIT, { Torso = rx(-12), Head = rx(4), Body = rx(-3), ArmR = rx(18) * rz(16), ArmL = rx(18) * rz(-16), Jaw = rx(20) }, "smooth")
	K.T, K.dir, K.reach = T, dir, reach
	-- (the first look, for whoever has shots of their own: them, small, from low behind, and what is before them)
	K.opening = function(dur: number)
		local eye = start - way * 7.5 + side * 3.4 + UP * 2.2
		C:shot(dur, eye, eye + way * 0.9 + UP * 0.2, start:Lerp(heart, 0.5) + UP * (H * 0.12), start:Lerp(heart, 0.5) + UP * (H * 0.1), { ease = "out", fov = { 58, 54 }, roll = { -2, 0 } })
	end
	strike(K)
	local own = entry and entry.monarch and crown and X[entry.monarch.id]
	if own then
		own(K)
	end
	local fall = if K.frozen then "shatter" elseif K.bloom then "root" else LastBlow.fallOf(d.monster)
	D[fall](C, K, HIT)
	K.fall = fall
	local inner = C.each
	C.each = function(t: number, dt: number)
		if not a.none and not a.dead then
			a:step(dt)
		end
		for _, f in ticks do
			f(t, dt)
		end
		if inner then
			inner(t, dt)
		end
		C:lights(if t >= night[1] and t < night[2] then 0.02 elseif t < HIT then 0.55 else 0.55 + 0.45 * clamp01((t - HIT) / 0.5))
	end
	-- the real one isn't drawn while the double is; at the cut to behind them it's them again
	if not a.none and body then
		local hidden = {}
		local function hide(all: any)
			for _, q in all:GetDescendants() do
				if q:IsA("BasePart") then
					local ok, was = pcall(function()
						return q.LocalTransparencyModifier
					end)
					hidden[q] = if ok then was or 0 else 0
					q.LocalTransparencyModifier = 1
				end
			end
		end
		hide(body)
		-- (and what they ride: the double stands on its own feet, and a beast right before the lens hid all of it)
		local rides = game:GetService("Workspace"):FindFirstChild("RideModels") -- (client/RideModels)
		for _, m in if rides then rides:GetChildren() else {} do
			local own = m:IsA("Model") and m.PrimaryPart
			local weld = own and own:FindFirstChild("RideWeld")
			if weld and from and weld.Part0 == from then
				hide(m)
			end
		end
		local shown = false
		local function back()
			if shown then
				return
			end
			shown = true
			for q, was in hidden do
				pcall(function()
					q.LocalTransparencyModifier = was
				end)
			end
			pcall(a.destroy, a)
		end
		-- (the game's own camera may show them again while a lens is near: asked for every frame)
		local function unseen(q: any)
			q.LocalTransparencyModifier = 1
		end
		ticks[#ticks + 1] = function()
			if not shown then
				for q in hidden do
					pcall(unseen, q)
				end
			end
		end
		C:at(LastBlow.LEN - 0.73, back)
		table.insert(C.P.cleanup, back)
	end

	-- the blow: from their side of it, far enough round that its whole front and all of them are in it
	local best, least = side, math.huge
	for _, s in { side, -side } do
		local at = foot + dir * (C.R + H * 0.62) + s * (H * 0.78) + UP * (H * 0.2)
		local n = C:between(at, near + UP * 3, 3) + C:between(at, heart, H * 0.3)
		if n < least then
			best, least = s, n
		end
	end
	local wide = foot + dir * (C.R + T * 0.66) + best * (T * 0.8) + UP * math.max(1.4, T * 0.14)
	local mid = near:Lerp(foot, 0.55) * V(1, 0, 1) + UP * (foot.Y + T * 0.5)
	if K.shots then
		-- (their own: together as long as these two)
		K.shots({ best = best, wide = wide, mid = mid, T = T })
	else
		-- 1. them, and what is in front of them. 2. the blow; the lens swings round it as it lands
		K.opening(0.62)
		C:shot(0.8, wide, wide - dir * (T * 0.08) - best * (T * 0.1), mid, mid, { ease = "linear", fov = { 62, 55 }, roll = { 5, 0 } })
		local shot = C.P.shots[#C.P.shots]
		local e0, e1 = wide - mid, C.api.clearEye(mid, mid + CFrame.fromAxisAngle(UP, rad(26) * (if best == side then 1 else -1)):VectorToWorldSpace(wide - mid) * 0.9, C.P.ignore) - mid
		shot.move = function(k: number)
			-- (slow till it lands, then round in one go)
			local t = 0.62 + k * 0.8
			local q = if t < HIT then 0.12 * (t - 0.62) / (HIT - 0.62) else 0.12 + 0.88 * (1 - (1 - clamp01((t - HIT) / 0.44)) ^ 3)
			local e = e0:Lerp(e1, q)
			return mid + e.Unit * (e0.Magnitude + (e1.Magnitude - e0.Magnitude) * q), mid + UP * (T * (0.03 - 0.05 * q))
		end
	end
	-- 3. and they turn round, and walk; it comes down behind them, wherever it falls
	local out = near + dir * 2.4
	local lens = out + dir * 8.5 - best * 3 + UP * 2.1
	C:shot(1.6, lens, lens + dir * 1.4, out + UP * 3.2, out + UP * 3.6, { ease = "out", fov = { 50, 47 } })
	if K.after then
		-- (a fall with a picture of its own for this: it moves this shot itself)
		K.after(C.P.shots[#C.P.shots], { near = near, dir = dir, side = best, foot = foot, heart = heart, T = T })
	else
		local shot = C.P.shots[#C.P.shots]
		local t0 = shot.t0
		local seen: Vector3?, high = nil, 6
		shot.move = function(k: number)
			local body = C:where("Torso") * V(1, 0, 1)
			local was = seen or body
			local at = was:Lerp(body, 0.06)
			seen = at
			local walked = clamp01((k * 1.6 - (1.8 - t0)) / 1.3)
			local them = V(near.X, foot.Y, near.Z) + dir * (4.2 * (1 - (1 - walked) ^ 2))
			local back = them * V(1, 0, 1) - at
			local line = if back.Magnitude > 2 then back.Unit else dir
			line = (line + dir * 0.35).Unit
			local over = line:Cross(UP)
			-- (one that is still standing there: from farther off, looking up, so its head is in it too)
			local tall = math.clamp(C:where("Head").Y - foot.Y - 6, 0, 22)
			high += (tall - high) * 0.12
			local eye = them + line * (8.6 - 0.9 * k + high * 0.3) + over * (5.2 + high * 0.22) + UP * 1.9
			return eye, them - line * 6 - over * 0.4 + UP * (3.5 + 0.5 * k + high * 0.24)
		end
	end
	-- (none of them from inside it: six wings and a shield like a door are wider than any number here)
	for _, shot in C.P.shots do
		C:outside(shot)
	end
	C:at(1.42, function()
		if not a.none then
			-- (up, their back to it)
			a:show()
			a:look(nil)
			a:place(CFrame.lookAt(near, near + dir))
			a:snap("land")
			a:pose("proud", 5)
		end
	end)
	C:at(1.8, function()
		if not a.none then
			a:walk(near + dir * 4.2, 1.3, { ease = "out" })
		end
	end)
	local grade = { { 0, -0.05, -0.35, 0.16 }, { HIT - 0.05, -0.08, -0.45, 0.22 }, { HIT + 0.35, 0.02, 0.05, 0.12 }, { LastBlow.LEN, 0, 0, 0.05 } }
	C.P.grade = function(t: number)
		t /= (C.P.scaled or 1)
		local g = grade[1]
		for _, n in grade do
			if t < n[1] then
				local k = clamp01((t - g[1]) / math.max(1e-3, n[1] - g[1]))
				return { bri = g[2] + (n[2] - g[2]) * k, sat = g[3] + (n[3] - g[3]) * k, con = g[4] + (n[4] - g[4]) * k, tint = WHITE }
			end
			g = n
		end
		return { bri = g[2], sat = g[3], con = g[4], tint = WHITE }
	end
	-- what was in it goes to whoever ended it: a dozen lights, each its own way round
	C.onBurst = function(at: Vector3)
		local last = start + UP * 3
		local function find(): Vector3?
			if a.model and not a.dead and a.model.Parent and a.model.PrimaryPart then
				return a.model.PrimaryPart.CFrame.Position + UP * 0.4
			end
			return if from and from.Parent then from.CFrame.Position + UP * 0.4 else nil
		end
		local function you(): Vector3
			local ok, p = pcall(find) -- (they may have left the room, or the game)
			last = if ok and p then p else last
			return last
		end
		local r = C.rng
		for i = 1, if C.low then 5 else 14 do
			local p0 = at + V(r:NextNumber(-1, 1), r:NextNumber(-0.3, 0.8), r:NextNumber(-1, 1)) * (C.R * 0.8)
			local bow = p0 + (V(r:NextNumber(-1, 1), r:NextNumber(0.2, 1), r:NextNumber(-1, 1))) * (H * 0.5)
			local time = 0.42 + i * 0.022
			K.fx("tail", function(s: number)
				local k = clamp01(s / time)
				k = k * k * (3 - 2 * k)
				local to = you()
				return p0:Lerp(bow, k):Lerp(bow:Lerp(to, k), k)
			end, time, { w = 0.5, lag = 0.13, bright = 6, color = WHITE:Lerp(K.P.hot, 0.4), color1 = (C.info.glow or C.hue) })
		end
	end
	-- (gone for good: its body doesn't come back when the set is put away)
	C:at(LastBlow.LEN - 0.72, function()
		pcall(function()
			C.model:SetAttribute("Fallen", true)
		end)
	end)
	C:finish(HIT + 0.75, { plain = true, cut = true, back = 0.73 })
	return K, mine
end

return LastBlow
