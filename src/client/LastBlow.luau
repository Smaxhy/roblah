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
		return require((ReplicatedStorage :: any).LifeSim.Hunter:FindFirstChild(name))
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
	local top = K.near + UP * math.min(K.H * 0.55, 16)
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
	C:at(HIT, function()
		a:show()
		a:place(CFrame.lookAt(behind, behind + K.way))
		a:blow(2, "to", 60)
		K.hit(4, { ground = false })
	end)
	C:at(HIT + 0.35, function()
		a:stance(4)
		a:look(nil)
	end)
end
-- a circle over it, as wide as it is tall. then the light comes down through the circle
S.mage = function(K)
	local C, a = K.C, K.a
	local sky = K.foot + UP * (K.H * 1.35)
	a:pose({ root = { -8, 0, 0 }, neck = { -20, 0, 0 }, ra = { 168, 10, 0 }, la = { 40, 16, 0 }, rl = { -10, 5 }, ll = { 12, 5 } }, 9)
	C:at(0.1, function()
		K.fx("gather", K.start + UP * 5.4 + K.way, 0.75, { R = 4 })
		K.fx("seal", K.foot, math.max(C.R * 1.3, 6), 1.2, { figure = "mage" })
		C:sound("holy.swell", K.start)
	end)
	C:at(0.45, function()
		K.fx("ring", sky, math.max(C.R, 5), {})
	end)
	C:at(HIT - 0.06, function()
		a:pose({ root = { 12, 0, 0 }, ra = { 62, 6, 0 }, la = { 30, 22, 0 }, rl = { 14, 6 }, ll = { -14, 6 } }, 30)
		K.fx("beam", sky, K.foot, math.clamp(C.R * 0.55, 1.6, 5), { hold = 0.4 })
	end)
	C:at(HIT, function()
		K.hit(5, {})
	end)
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
-- one breath in, one arrow
S.ranger = function(K)
	local C, a = K.C, K.a
	a:pose({ root = { -3, -62, 0 }, neck = { 0, 60, 0 }, ra = { 88, 34, 0 }, la = { 92, -64, 0 }, rl = { 16, 12 }, ll = { -16, 12 } }, 9)
	local from = K.start + UP * 4 + K.way * 1.5
	C:at(0.15, function()
		K.fx("gather", from, 0.65, { R = 3 })
	end)
	C:at(HIT - 0.07, function()
		K.fx("line", from, K.heart + K.way * (K.H * 1.4), 0.5, 0.12, 0.4, {})
		K.fx("smear", from, K.heart)
		a:pose({ root = { -8, -62, 0 }, neck = { 0, 60, 0 }, ra = { 70, 74, 0 }, la = { 92, -64, 0 }, rl = { 16, 12 }, ll = { -16, 12 } }, 40)
		C:sound("heavy.whoosh", from)
	end)
	C:at(HIT, function()
		K.hit(4, { ground = false, dir = K.way })
		K.fx("sparks", K.heart + K.way * C.R, K.H * 0.5, { dir = K.way, spread = 24 })
		K.fx("pins", K.foot, C.R * 1.2, 6, {})
	end)
end
-- it is allowed to stop
S.healer = function(K)
	local C, a = K.C, K.a
	a:pose({ root = { -4, 0, 0 }, neck = { 8, 0, 0 }, ra = { 84, -28, 0 }, la = { 84, -28, 0 }, rl = { 3, 3 }, ll = { -3, 3 } }, 8)
	C:at(0.15, function()
		K.fx("dome", K.foot, math.max(C.R * 1.35, K.H * 0.55), 1.3, {})
		K.fx("seal", K.start, 4, 1.4, { figure = "healer" })
		C:sound("holy.swell", K.foot)
	end)
	C:at(0.6, function()
		a:pose({ root = { -10, 0, 0 }, neck = { -16, 0, 0 }, ra = { 150, 34, 0 }, la = { 150, 34, 0 }, rl = { 3, 3 }, ll = { -3, 3 } }, 7)
	end)
	C:at(HIT, function()
		K.hit(4, { ground = false })
		K.fx("shafts", K.foot, K.H * 0.8)
		K.fx("petals", K.heart, K.H * 0.5, 16, {})
		C:sound("holy.chime", K.heart)
	end)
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
	local pool = C:round(V(1, 0.3, 1), F(C.foot + UP * 0.08), if C.info.kind and string.find(C.info.kind, "slime") then C.hue else rgb(26, 62, 80), M.Glass, 0.12)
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
}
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
	local reach = math.min(C.R + 15, C:room(foot + UP * 4, dir, C.R + 17) - 2)
	reach = math.max(reach, C.R + 4)
	local start, near = foot + dir * reach, foot + dir * (C.R * 0.75 + 2.6)
	local way = -dir
	local side = way:Cross(UP).Unit
	local heart = foot + UP * (H * 0.55)
	local P = Pieces and Pieces.look({
		at = heart, dir = way, hue = entry and c3(entry.color.core) or nil, hot = entry and c3(entry.color.glow) or nil, deep = entry and c3(entry.color.dark) or nil,
		element = CLASS_LOOK[class] or "physical", me = true, tier = if crown then 6 else 5, ult = true, class = class, floor = C.floor,
	})
	local a = nil
	if Actors and body then
		local ok, r = pcall(Actors.double, C.S.folder, body)
		a = ok and r or nil
	end
	local still = { walk = true, pose = true, blow = true, stance = true, place = true, look = true, face = true, hide = true, show = true, step = true, destroy = true }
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
	-- it is beaten and knows it: held up by nothing much
	C:pose(0, 0.12, { Torso = rx(-22), Head = rx(-16), Body = rx(-6), ArmR = rx(14) * rz(10), ArmL = rx(14) * rz(-10), Jaw = rx(14) }, "out")
	C:pose(0.12, HIT, { Torso = rx(-12), Head = rx(4), Body = rx(-3), ArmR = rx(18) * rz(16), ArmL = rx(18) * rz(-16), Jaw = rx(20) }, "smooth")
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
		for _, q in body:GetDescendants() do
			if q:IsA("BasePart") then
				local ok, was = pcall(function()
					return q.LocalTransparencyModifier
				end)
				hidden[q] = if ok then was or 0 else 0
				q.LocalTransparencyModifier = 1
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
		C:at(LastBlow.LEN - 0.73, back)
		table.insert(C.P.cleanup, back)
	end

	-- 1. them, small, from low behind; and what is in front of them
	local eye = start - way * 7.5 + side * 3.4 + UP * 2.2
	C:shot(0.62, eye, eye + way * 0.9 + UP * 0.2, start:Lerp(heart, 0.5) + UP * (H * 0.12), start:Lerp(heart, 0.5) + UP * (H * 0.1), { ease = "out", fov = { 58, 54 }, roll = { -3, 0 } })
	-- 2. the blow: from their side of it, far enough round that its whole front and all of them are in it
	local best, least = side, math.huge
	for _, s in { side, -side } do
		local at = foot + dir * (C.R + H * 0.62) + s * (H * 0.78) + UP * (H * 0.2)
		local n = C:between(at, near + UP * 3, 3) + C:between(at, heart, H * 0.3)
		if n < least then
			best, least = s, n
		end
	end
	-- (one that hangs in the air is that much taller to the lens)
	local T = H + (C.info.hover or 0)
	local wide = foot + dir * (C.R + T * 0.66) + best * (T * 0.8) + UP * math.max(1.4, T * 0.14)
	local mid = near:Lerp(foot, 0.55) * V(1, 0, 1) + UP * (foot.Y + T * 0.5)
	if class == "ranger" or class == "mage" or class == "healer" then
		-- (from where they stand: past their shoulder, them on one side and it on the other)
		local eye = start + dir * 6.5 + best * 4.6 + UP * 2.4
		local aim = eye + (way * 0.95 - best * 0.31) * 20
		aim = V(aim.X, foot.Y + math.max(4, T * 0.4), aim.Z)
		C:shot(0.8, eye, eye + way * 0.8, aim, aim, { ease = "out", fov = { 64, 58 }, roll = { 3, 0 } })
	else
		C:shot(0.8, wide, wide - dir * (T * 0.08) - best * (T * 0.1), mid + UP * (T * 0.03), mid - UP * (T * 0.02), { ease = "out", fov = { 62, 56 }, roll = { 4, 1 } })
	end
	-- 3. and they turn round, and walk; it comes down behind them, wherever it falls
	local out = near + dir * 2.4
	local lens = out + dir * 8.5 - best * 3 + UP * 2.1
	C:shot(1.6, lens, lens + dir * 1.4, out + UP * 3.2, out + UP * 3.6, { ease = "out", fov = { 50, 47 } })
	do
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
