--[[
	WHAT THE GATE ARMS AND THE GATE CLOTHES LOOK LIKE AT WORK (BitLeveling, client; server/HunterLive/GateGear).
	The server says { fx = "gear", how, player, at | from, to, ... }; each `how` is one of ON below.

		GearFx.play(d)        one of them
		GearFx.step(now)      what stays with a Hunter: the flames, the moon, the stars over a head (their
		                      character's GearFlames, GearMoon, GearStars)
		GearFx.HOW            every name there is (tests/gate_gear_fx_check reads it)

	What a thing does is done by the thing itself: the tin bird that flies out is the one on the shoulder, the
	jellyfish is the lamp's own bell, the mushrooms are the parasol's (copies of the very parts the character
	wears, so a place that builds no meshes shows its own shapes). The light round them is client/FxPieces, so
	quality, the part budget and other people's share are the same as everywhere.
]]
local Players = game:GetService("Players")

local GearFx = {}
local V = Vector3.new
local UP = V(0, 1, 0)
local F, A = CFrame.new, CFrame.Angles
local X: any, Fx: any = nil, nil
local function load(): boolean
	if not X then
		X = require(script.Parent:WaitForChild("FxPieces"))
		Fx = require(script.Parent:WaitForChild("CombatFx"))
		GearFx.bind(X, Fx)
	end
	return X ~= nil and Fx ~= nil
end
local EL: { [string]: string } = {
	bees = "earth", post = "wind", storm = "lightning", peck = "holy", hop = "water", swoop = "wind", dart = "fire", snail = "life", wind = "lightning", bolts = "lightning",
	light = "holy", lightTaken = "holy", rush = "life", door = "void", anchor = "water", snip = "sound", page = "holy",
	sting = "lightning", flame = "fire", warm = "holy", ring = "venom", jelly = "water",
}

local function v3(t: any): Vector3
	return if type(t) == "table" then V(t.x or t[1] or 0, t.y or t[2] or 0, t.z or t[3] or 0) else V(0, 0, 0)
end
local function bodyOf(id: any): (any, any)
	local p = Players:GetPlayerByUserId(tonumber(id) or 0)
	local ch = p and p.Character
	return ch, ch and ch:FindFirstChild("HumanoidRootPart")
end
local function flat(a: Vector3): Vector3
	local f = V(a.X, 0, a.Z)
	return if f.Magnitude > 0.01 then f.Unit else V(0, 0, -1)
end
local function ring(i: number, n: number, turn: number?): Vector3
	local a = i / n * math.pi * 2 + (turn or 0)
	return V(math.cos(a), 0, math.sin(a))
end
local function ease(k: number): number
	return k * k * (3 - 2 * k)
end

-- ── copies of what they wear or hold ──
GearFx.COPIES = { low = 36, base = 90, high = 160 } -- (parts out at once, everybody's)
local out = 0
GearFx.out = function(): number
	return out
end
-- the parts that match, round a frame: { { p, at (from the frame), size } }
local function wornPieces(ch: any, look: string): any
	local list, mid, n = {}, Vector3.zero, 0
	for _, d in ch and ch:GetDescendants() or {} do
		if d:IsA("BasePart") and string.find(d.Name, look, 1, true) then
			table.insert(list, d)
			mid += d.CFrame.Position
			n += 1
		end
	end
	if n == 0 then
		return nil
	end
	local head = ch:FindFirstChild("Head") or ch:FindFirstChild("Torso")
	local turn = if head then head.CFrame - head.CFrame.Position else CFrame.identity
	return { list = list, frame = turn + mid / n }
end
-- what is on the weapon between two heights along it, out from the hand
-- (pivot: only what hangs from it, upright as it hangs)
local function heldPieces(ch: any, from: number, to: number, pivot: string?): any
	local grip = ch and if pivot then ch:FindFirstChild(pivot, true) else (ch:FindFirstChild("WeaponKitGrip", true) or ch:FindFirstChild("WeaponKitBlade", true))
	if not grip then
		return nil
	end
	local frame = grip.CFrame
	local list = {}
	for _, d in ch:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.95 and (string.sub(d.Name, 1, 9) == "WeaponKit" or string.sub(d.Name, 1, 11) == "WeaponBlock") then
			local rel = frame:PointToObjectSpace(d.CFrame.Position)
			if rel.Y >= from and rel.Y <= to and rel.Magnitude < (if pivot then 2.2 else 9) and d.Size.Y < 3.4 then
				table.insert(list, d)
			end
		end
	end
	if #list == 0 then
		return nil
	end
	-- (the middle of them stands where the copy is said to be)
	local mid = Vector3.zero
	for _, d in list do
		mid += frame:PointToObjectSpace(d.CFrame.Position)
	end
	return { list = list, frame = frame * F(mid / #list) }
end
local AWAY = { WeldConstraint = true, Weld = true, Motor6D = true, Attachment = true, Trail = true, ParticleEmitter = true, PointLight = true, Beam = true, SurfaceLight = true, SpotLight = true }
-- a copy: move(cf, scale, see-through 0 to 1), gone()
local function copy(from: any, most: number?): any
	if not from then
		return nil
	end
	local cap = (GearFx.COPIES :: any)[Fx.tier()] or GearFx.COPIES.base
	local made: { any } = {}
	table.sort(from.list, function(a, b)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	for i, d in from.list do
		if out >= cap or i > (most or 14) then
			break
		end
		local ok, p = pcall(function()
			local c = d:Clone()
			for _, x in c:GetChildren() do
				if AWAY[x.ClassName] then
					x:Destroy()
				end
			end
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
			c.Name = "GearCopy"
			c.LocalTransparencyModifier = 0
			return c
		end)
		if ok and p then
			out += 1
			local size = d.Size
			table.insert(made, { p = p, at = from.frame:ToObjectSpace(d.CFrame), size = size, tr = d.Transparency })
		end
	end
	if #made == 0 then
		return nil
	end
	local me: any = {}
	local home = Fx.poolFolder()
	function me.move(cf: CFrame, scale: number?, clear: number?)
		local s = scale or 1
		for _, m in made do
			m.p.Size = m.size * s
			m.p.CFrame = cf * (m.at.Rotation + m.at.Position * s)
			m.p.Transparency = m.tr + (1 - m.tr) * math.clamp(clear or 0, 0, 1)
			if m.p.Parent == nil then
				m.p.Parent = home
			end
		end
	end
	function me.gone()
		for _, m in made do
			out -= 1
			pcall(m.p.Destroy, m.p)
		end
		table.clear(made)
	end
	return me
end
-- moved for `life` seconds by f(t) -> cf, scale, clear; then gone. (nothing to copy: only what is drawn round it)
local function act(from: any, life: number, f: (number) -> (CFrame, number?, number?), most: number?, done: (() -> ())?): any
	local c = copy(from, most)
	if not c then
		return nil
	end
	local over = false
	Fx.animate(life, function(k)
		if not over then
			c.move(f(k * life))
		end
	end, function()
		if not over then
			over = true
			c.gone()
		end
		if done then
			done()
		end
	end)
	return {
		stop = function()
			if not over then
				over = true
				c.gone()
			end
		end,
	}
end
-- while it is out there, it isn't on them
local function lend(ch: any, look: string, seconds: number)
	local list = {}
	for _, d in ch and ch:GetDescendants() or {} do
		if d:IsA("BasePart") and string.find(d.Name, look, 1, true) then
			table.insert(list, d)
			d.LocalTransparencyModifier = 1
		end
	end
	Fx.later(seconds, function()
		for _, d in list do
			if d.Parent then
				d.LocalTransparencyModifier = 0
			end
		end
	end)
end
-- a folded paper bird along f(t): two wings that beat, and a body between them
local PAPER, INK = Color3.fromRGB(216, 208, 190), Color3.fromRGB(150, 164, 196)
local function paperBird(P: any, f: (number) -> Vector3, life: number, size: number)
	for _, k in { -1, 1 } do
		X.part(P, Enum.PartType.Wedge, { Name = "PaperWing", Size = V(0.06, 0.9, 1.1) * size, CFrame = F(f(0)), Color = if k == 1 then PAPER else INK, Material = Enum.Material.SmoothPlastic }, life, function(p, u)
			local t = u * life
			local at, was = f(t), f(math.max(0, t - 0.03))
			local way = if (at - was).Magnitude > 1e-3 then (at - was).Unit else P.dir
			local cf = CFrame.lookAt(at, at + way, if math.abs(way.Y) > 0.97 then V(1, 0, 0) else UP)
			local beat = math.rad(38 + 34 * math.sin(t * 34))
			p.CFrame = cf * A(0, 0, k * (math.rad(90) - beat)) * F(0, 0.45 * size, 0) * A(0, if k == 1 then 0 else math.pi, 0)
		end)
	end
end

local ON: { [string]: (any, any, Vector3) -> () } = {}
GearFx.ON = ON

-- ── the clothes ──
-- bees: a handful of them, each its own way there
ON.bees = function(d, P, from)
	local to = v3(d.to)
	local n = if P.low then 3 else 7
	local life = 0.62
	for i = 1, n do
		local side = V(math.sin(i * 2.4), math.cos(i * 1.7) * 0.7 + 0.5, math.cos(i * 2.9))
		local function f(t: number): Vector3
			local k = math.clamp(t / 0.42, 0, 1)
			local at = from:Lerp(to, ease(k)) + side * math.sin(k * math.pi) * 2.4
			if k >= 1 then
				at = to + side * (1.6 + (t - 0.42) * 6)
			end
			return at + V(math.sin(t * 46 + i), math.cos(t * 53 + i * 2), math.sin(t * 41 + i * 3)) * 0.18
		end
		for j, b in { { 0.36, Color3.fromRGB(246, 190, 60), 0 }, { 0.27, Color3.fromRGB(52, 38, 30), 0.2 } } do
			X.part(P, Enum.PartType.Ball, { Name = "Bee", Size = V(1, 1, 1) * b[1], CFrame = F(from), Color = b[2], Material = Enum.Material.SmoothPlastic }, life, function(p, k)
				local at, was = f(k * life), f(math.max(0, k * life - 0.03))
				local way = if (at - was).Magnitude > 1e-3 then (at - was).Unit else P.dir
				p.CFrame = F(at - way * (b[3] :: number))
			end)
			if P.low and j == 1 then
				break
			end
		end
		X.tail(P, f, life, { w = 0.3, lag = 0.12, color = Color3.fromRGB(255, 214, 110), color1 = Color3.fromRGB(236, 150, 40), bright = 3 })
	end
	X.later(0.42, function()
		X.sparks(P, to, 2.2, { n = 7 })
	end)
end
-- the Night Post: a paper bird, and the letter bursts open where it lands
ON.post = function(d, P, from)
	local to = v3(d.to)
	local over = V(0, 4.6, 0) + flat(to - from):Cross(UP) * 1.6
	local function f(t: number): Vector3
		local k = math.clamp(t / 0.45, 0, 1)
		return from:Lerp(to, k * (0.6 + 0.4 * k)) + over * math.sin(k * math.pi)
	end
	paperBird(P, f, 0.45, 1.5)
	X.tail(P, function(t)
		return f(math.max(0, t - 0.05))
	end, 0.45, { w = 0.2, lag = 0.2, color = Color3.fromRGB(196, 214, 255), color1 = P.hue, tr = 0.3, bright = 2 })
	X.later(0.45, function()
		X.core(P, to, 1.4, { rays = 0.6 })
		X.ring(P, to, 4, {})
		for i = 1, if P.low then 2 else 5 do
			local w = ring(i, 5, 0.4)
			paperBird(P, function(t)
				return to + (w * 4.4 + UP * 3.4) * (1 - (1 - math.min(1, t / 0.6)) ^ 2) - UP * t * t * 5
			end, 0.6, 0.42)
		end
	end)
end
-- a storm of your own
ON.storm = function(d, P, from)
	local ch, root = bodyOf(d.player)
	local to = v3(d.to)
	local function over(): Vector3
		return if root and root.Parent then root.Position + V(0, 8.2, 0) else from
	end
	local c = act(wornPieces(ch, "x_rain_cloud"), 1.5, function(t)
		local k = math.min(1, t / 0.18)
		return F(over()) * A(0, t * 0.5, 0), 1.2 + 4.2 * ease(k), math.clamp((t - 1.1) / 0.4, 0, 1)
	end)
	if not c then
		X.smoke(P, over(), 3.4, 1.2)
	else
		lend(ch, "x_rain_cloud", 1.5)
	end
	X.later(0.2, function()
		local top = over() - UP * 1.2
		X.bolt(P, top, to, { w = 0.8, life = 0.22 })
		X.bolt(P, top + V(0.8, 0, 0.5), to, { w = 0.35, life = 0.3, t0 = 0.03, color = P.hot })
		X.core(P, to, 1.9, { rays = 0.8 })
		X.ring(P, to, 4.6, {})
		X.sparks(P, to, 3, { n = 10 })
		Fx.light(to, P.hue, 5, 8, 20, 0.25)
	end)
	-- (its rain)
	if not P.low then
		for i = 1, 9 do
			local w = ring(i, 9, 0.7) * (0.8 + (i % 3) * 0.9)
			X.line(P, over() + w - UP * 1.4, over() + w - UP * 4.4, 0.09, 0.05, 0.3, { t0 = 0.1 + i * 0.09, grow = true, color = Color3.fromRGB(150, 206, 255), color1 = Color3.fromRGB(196, 230, 255), tr = 0.3, bright = 2 })
		end
	end
end
-- the tin bird goes and comes back
ON.peck = function(d, P, from)
	local ch, root = bodyOf(d.player)
	local to = v3(d.to)
	local mine = wornPieces(ch, "x_tin_bird")
	local home = if mine then mine.frame.Position else from
	local life = 0.95
	local function f(t: number): Vector3
		local back = if root and root.Parent then root.Position + V(1.1, 1.9, 0) else home
		if t < 0.42 then
			local k = t / 0.42
			return home:Lerp(to, k * k * 0.7 + k * 0.3) + UP * math.sin(k * math.pi) * 2.6
		end
		local k = ease((t - 0.42) / (life - 0.42))
		return to:Lerp(back, k) + UP * math.sin(k * math.pi) * 3.4
	end
	local c = act(mine, life, function(t)
		local at, was = f(t), f(math.max(0, t - 0.03))
		local way = if (at - was).Magnitude > 1e-3 then (at - was).Unit else P.dir
		return CFrame.lookAt(at, at + way, if math.abs(way.Y) > 0.97 then V(1, 0, 0) else UP) * A(0, 0, math.sin(t * 30) * 0.25), 1 + 0.5 * math.sin(t / life * math.pi)
	end)
	if c then
		lend(ch, "x_tin_bird", life)
	end
	X.tail(P, f, life, { w = 0.42, lag = 0.15, color = P.hot, color1 = P.hue, bright = 4 })
	X.later(0.42, function()
		X.core(P, to, 1.1, { rays = 0.7 })
		X.sparks(P, to, 2.4, { n = 9 })
	end)
end
-- the frog: two long hops there, lands on it with a slap of water, two hops home
ON.hop = function(d, P, from)
	local ch, root = bodyOf(d.player)
	local to = v3(d.to)
	local mine = wornPieces(ch, "x_frog")
	local home = if mine then mine.frame.Position else from
	local way = flat(to - home)
	local g = V(home.X, P.floor + 0.35, home.Z)
	local mid = g:Lerp(V(to.X, g.Y, to.Z), 0.5)
	local life = 1.15
	local function leap(a: Vector3, b: Vector3, k: number, high: number): Vector3
		return a:Lerp(b, k) + UP * math.sin(k * math.pi) * high
	end
	local function f(t: number): Vector3
		if t < 0.2 then
			return leap(home, mid, t / 0.2, 1.2)
		elseif t < 0.42 then
			return leap(mid, to + UP * 0.8, (t - 0.2) / 0.22, 2.6)
		elseif t < 0.8 then
			return leap(to + UP * 0.8, mid, (t - 0.42) / 0.38, 2.2)
		end
		local back = if root and root.Parent then root.Position + V(-1.1, 1.7, 0) else home
		return leap(mid, back, math.min(1, (t - 0.8) / 0.35), 1.4)
	end
	local c = act(mine, life, function(t)
		-- (long while it flies, flat when it lands; it turns round for the way home)
		local near = math.min(math.abs(t - 0.2), math.abs(t - 0.42), math.abs(t - 0.8))
		return CFrame.lookAt(f(t), f(t) + (if t < 0.42 then way else -way)) * A(if near > 0.07 then 0.35 else -0.1, 0, 0), 1.5 + 0.3 * math.min(1, near / 0.1)
	end)
	if c then
		lend(ch, "x_frog", life)
	end
	X.tail(P, f, 0.42, { w = 0.5, lag = 0.12, color = P.hot, color1 = P.hue, bright = 2.6 })
	for _, w in { { 0.2, mid }, { 0.8, mid } } do
		X.later(w[1], function()
			X.sparks(P, w[2], 1.3, { n = 5 })
		end)
	end
	X.later(0.42, function()
		local at = V(to.X, P.floor + 0.1, to.Z)
		-- (a crown of water stands up round it)
		local n = if P.low then 6 else 11
		for i = 1, n do
			local w = ring(i, n)
			X.line(P, at + w * 0.9, at + w * 2.3 + UP * (1.7 + (i % 3) * 0.5), 0.42, 0.05, 0.42, { grow = true, bend = UP * 0.7, color = P.hot, color1 = P.hue, bright = 2.4 })
		end
		X.core(P, to, 1, { rays = 0.4 })
	end)
end
-- the owl: up without a sound, round once over its head, and straight down
ON.swoop = function(d, P, from)
	local ch, root = bodyOf(d.player)
	local to = v3(d.to)
	local mine = wornPieces(ch, "x_owl")
	local home = if mine then mine.frame.Position else from
	local way = flat(to - home)
	local top = to - way * 5 + UP * 8
	local life = 1.25
	local function f(t: number): Vector3
		if t < 0.24 then
			return home:Lerp(top, ease(t / 0.24)) + UP * math.sin(t / 0.24 * math.pi) * 1.2
		elseif t < 0.42 then
			local k = (t - 0.24) / 0.18
			return top:Lerp(to, k * k)
		end
		local k = ease((t - 0.42) / (life - 0.42))
		local back = if root and root.Parent then root.Position + V(1.1, 1.9, 0) else home
		local side = V(-way.Z, 0, way.X)
		return to:Lerp(back, k) + (UP * 4.5 + side * 5) * math.sin(k * math.pi)
	end
	local function face(t: number): CFrame
		local at, was = f(t), f(math.max(0, t - 0.03))
		local go = if (at - was).Magnitude > 1e-3 then (at - was).Unit else way
		return CFrame.lookAt(at, at + go, if math.abs(go.Y) > 0.97 then way else UP)
	end
	local c = act(mine, life, function(t)
		return face(t) * A(0, 0, math.sin(t * 9) * 0.2), 1.3 + 0.7 * math.sin(math.min(1, t / 0.5) * math.pi / 2) * (1 - t / life * 0.6)
	end)
	if c then
		lend(ch, "x_owl", life)
	end
	-- (its open wings: three long feathers to a side, folded flat for the dive)
	for _, s in { -1, 1 } do
		for i = 1, if P.low then 2 else 3 do
			X.part(P, Enum.PartType.Wedge, { Name = "OwlWing", Size = V(0.07, 0.62, 2.1 - i * 0.3), CFrame = F(home), Color = if i == 2 then Color3.fromRGB(236, 220, 192) else Color3.fromRGB(111, 80, 56), Material = Enum.Material.SmoothPlastic }, life, function(p, u)
				local t = u * life
				local dive = if t > 0.26 and t < 0.44 then 1 else 0
				local beat = math.sin(t * 22) * 0.55 * (1 - dive)
				p.CFrame = face(t) * A(0, 0, -s * beat) * F(s * (0.75 + i * 0.18), 0.15, 0.1 + i * 0.3) * A(0, s * (math.pi / 2 + 0.25 * i + dive * 0.9), 0) * A(0, 0, math.pi / 2)
			end)
		end
	end
	X.tail(P, f, 0.44, { w = 0.6, lag = 0.14, color = P.hot, color1 = P.hue, bright = 3 })
	X.later(0.42, function()
		-- (three claw lines, and the air it brought down with it)
		local side = V(-way.Z, 0, way.X)
		for i = -1, 1 do
			local o = side * i * 0.55
			X.line(P, to + o + UP * 1.5 - way * 0.5, to + o * 1.5 - UP * 1.2 + way * 0.4, 0.3, 0.05, 0.34, { grow = true, bend = way * 0.5, color = P.hot, color1 = P.hue, bright = 4 })
		end
		X.core(P, to, 1.2, { rays = 0.6 })
		X.seal(P, V(to.X, P.floor, to.Z), 2.6, 0.4)
	end)
end
-- the newt: down your leg, along the floor in a wriggle that burns, up over it and back
ON.dart = function(d, P, from)
	local ch, root = bodyOf(d.player)
	local to = v3(d.to)
	local mine = wornPieces(ch, "x_ember_newt")
	local home = if mine then mine.frame.Position else from
	local way = flat(to - home)
	local side = V(-way.Z, 0, way.X)
	local g = V(home.X, P.floor + 0.22, home.Z) + way * 0.8
	local foot = V(to.X, P.floor + 0.22, to.Z)
	local far = foot + way * 2.4
	local life = 1.2
	local function f(t: number): Vector3
		if t < 0.1 then
			return home:Lerp(g, t / 0.1)
		elseif t < 0.36 then
			local k = (t - 0.1) / 0.26
			return g:Lerp(foot, k) + side * math.sin(k * math.pi * 4) * 0.9 * (1 - k * 0.6)
		elseif t < 0.52 then
			local k = (t - 0.36) / 0.16
			return foot:Lerp(far, k) + UP * math.sin(k * math.pi) * (to.Y - P.floor + 1.6)
		end
		local k = ease((t - 0.52) / (life - 0.52))
		local back = if root and root.Parent then root.Position + V(0, 1.6, 0.5) else home
		return far:Lerp(back, k) + side * math.sin(k * math.pi) * 4 + UP * (math.sin(k * math.pi) * 0.4)
	end
	local c = act(mine, life, function(t)
		local at, q = f(t), f(math.min(life, t + 0.03))
		local go = if (q - at).Magnitude > 1e-3 then (q - at).Unit else way
		-- (it lies along its way: the piece itself runs from shoulder to shoulder)
		return CFrame.lookAt(at, at + go, if math.abs(go.Y) > 0.97 then way else UP) * A(0, math.pi / 2 + math.sin(t * 40) * 0.25, 0), 1.35
	end)
	if c then
		lend(ch, "x_ember_newt", life)
	end
	X.tail(P, f, life, { w = 0.5, lag = 0.16, color = P.hot, color1 = P.hue, bright = 4 })
	-- (where it ran, the floor burns a moment)
	local n = if P.low then 6 else 12
	for i = 1, n do
		local t = 0.1 + 0.26 * i / n
		local at = f(t)
		X.line(P, at, at + UP * (0.9 + (i % 3) * 0.35), 0.5, 0.04, 0.7, { t0 = t, grow = true, bend = side * (if i % 2 == 0 then 0.3 else -0.3), color = P.hot, color1 = P.hue, bright = 3.4 })
	end
	X.later(0.42, function()
		X.core(P, to, 1.2, { rays = 0.5 })
		X.sparks(P, to, 2.8, { n = 12 })
	end)
end
-- the snail takes its walk
ON.snail = function(d, P, at)
	local ch = bodyOf(d.player)
	local r = (tonumber(d.radius) or 8) * 0.62
	local g = V(at.X, P.floor + 0.05, at.Z)
	local life = 4.2
	local function f(t: number): Vector3
		return g + ring(t, life, 0.6) * r
	end
	local c = act(wornPieces(ch, "x_snail"), life, function(t)
		local p, q = f(t), f(t + 0.05)
		local k = math.min(1, t / 0.3, (life - t) / 0.3)
		return CFrame.lookAt(p + UP * (0.72 + 0.08 * math.sin(t * 9)), q + UP * 0.72), 1.9 * math.max(0.3, k)
	end)
	if c then
		lend(ch, "x_snail", life)
	end
	-- (its trail, still wet behind it)
	local n = if P.low then 12 else 22
	for i = 0, n - 1 do
		X.line(P, f(i / n * life), f((i + 1.05) / n * life), 0.75, 0.75, 1.5, { t0 = i / n * life, grow = true, linger = true, color = Color3.fromRGB(196, 240, 214), color1 = Color3.fromRGB(150, 220, 200), tr = 0.35, bright = 1.6 })
	end
end

-- ── the arms ──
-- one turn of the spring
ON.wind = function(d, P, at)
	local _, root = bodyOf(d.player)
	local n = tonumber(d.n) or 1
	local c = (if root then root.CFrame else F(at)) * F(0, 0.4, -1.6)
	local teeth = if P.low then 6 else 10
	for i = 1, teeth do
		local a, b = i / teeth * math.pi * 2, (i + 0.55) / teeth * math.pi * 2
		local r = 0.9 + n * 0.32
		X.line(P, (c * F(math.cos(a) * r, math.sin(a) * r, 0)).Position, (c * F(math.cos(b) * r, math.sin(b) * r, 0)).Position, 0.2, 0.2, 0.34, { t0 = i * 0.012, grow = true, color = P.accent, color1 = P.hot, bright = 4 })
	end
end
ON.bolts = function(d, P, from)
	local to = v3(d.to)
	local n = tonumber(d.n) or 1
	local side = flat(to - from):Cross(UP)
	X.missile(P, from + side * (n - 2) * 0.6, to, 0.13, "arrow", { size = 1.05, arc = side * (n - 2) * 1.6 + UP * 0.5 })
	X.later(0.13, function()
		X.core(P, to, 0.9, { rays = 0.6 })
		X.sparks(P, to, 1.8, { n = 5 })
	end)
end
-- a light a foe left behind
local lights: { [string]: any } = {}
ON.light = function(d, P, at)
	local ch = bodyOf(d.player)
	local key = tostring(d.player) .. ":" .. tostring(d.id)
	local life = tonumber(d.left) or 10
	local g = V(at.X, P.floor + 2.1, at.Z)
	local from = heldPieces(ch, -9, 9, "WeaponPivotWeight")
	local rec: any = { on = true, at = g }
	lights[key] = rec
	rec.c = act(from, life, function(t)
		return F(g + UP * math.sin(t * 2.2) * 0.22) * A(0, t * 0.8, 0), 0.95 * math.min(1, t / 0.25, (life - t) / 0.5 + 0.05)
	end, 8)
	X.ring(P, V(g.X, P.floor, g.Z), 3.2, {})
	X.core(P, g, 1, { rays = 0.4 })
	-- (a small flame that breathes, one breath at a time, for as long as it is there)
	local breath = 0.8
	for i = 0, math.floor(life / breath) - 1 do
		X.later(i * breath, function()
			if rec.on then
				X.line(P, g - UP * 0.42, g + UP * 0.72 + ring(i, 5) * 0.1, 0.7, 0.03, breath + 0.12, { grow = true, linger = true, color = P.hue, color1 = P.hot, bright = 4 })
				X.line(P, V(g.X, P.floor + 0.1, g.Z), g - UP * 0.7, 0.34, 0.05, breath + 0.12, { linger = true, color = P.hue, tr = 0.62, bright = 2 })
			end
		end)
	end
	X.later(life, function()
		rec.on = false
		if lights[key] == rec then
			lights[key] = nil
		end
	end)
end
ON.lightTaken = function(d, P, at)
	local key = tostring(d.player) .. ":" .. tostring(d.id)
	local rec = lights[key]
	if rec then
		rec.on = false
		lights[key] = nil
		if rec.c then
			rec.c.stop()
		end
	end
	local g = V(at.X, P.floor + 2.1, at.Z)
	if d.out then
		X.smoke(P, g, 0.8, 0.5)
		return
	end
	local _, root = bodyOf(d.player)
	X.core(P, g, 1.5, { rays = 0.6 })
	for i = 1, 3 do
		X.tail(P, function(t)
			local k = math.clamp(t / 0.4, 0, 1)
			local to = if root and root.Parent then root.Position else g
			return g:Lerp(to, ease(k)) + ring(i, 3, k * 5) * (1 - k) * 2
		end, 0.4, { w = 0.55, lag = 0.16, color = P.hot, color1 = P.hue, bright = 5 })
	end
end
-- two great antlers, and the wind of what carries them
ON.rush = function(d, P, from)
	local to = v3(d.to)
	local way = flat(to - from)
	local side = way:Cross(UP)
	local life = 0.5
	local head = heldPieces(bodyOf(d.player), 1.5, 9)
	for _, k in { -1, 1 } do
		act(head, life, function(t)
			local u = 1 - (1 - t / life) ^ 2
			local at = from:Lerp(to, u) + side * k * 2.1 + UP * 1.5
			return CFrame.lookAt(at, at + way) * A(math.rad(-24), 0, math.rad(-18 * k)) * A(0, if k == 1 then 0 else math.pi, 0), 2.5, math.clamp((t - 0.3) / 0.2, 0, 1)
		end, 6)
	end
	for i = 1, if P.low then 4 else 8 do
		local s = side * ((i % 4) - 1.5) * 1.5 + UP * (0.2 + (i % 3) * 0.9)
		X.line(P, from + s, to + s * 1.25 + way * 2, 0.95, 0.04, 0.34, { t0 = i * 0.022, grow = true, bend = UP * 0.6, color = P.hue, color1 = P.hot, bright = 3 })
	end
	-- (the brow of it: a bow of light that opens as it goes)
	for i = 0, if P.low then 0 else 1 do
		local c = to - way * (1 + i * 3)
		for _, k in { -1, 1 } do
			X.line(P, c + side * k * 4.6 - way * 2.6 + UP * 1, c + UP * 1, 0.03, 1.5, 0.3, { t0 = 0.12 + i * 0.05, grow = true, bend = way * 1.6 + side * k, color = P.hue, color1 = P.hot, bright = 4 })
		end
	end
	X.dust(P, from:Lerp(to, 0.4), 5, { n = 8 })
	X.petals(P, from:Lerp(to, 0.6) + UP, 4, if P.low then 5 else 12, { rise = 2.4, life = 0.9 })
end
-- a door opens behind it and the key comes through
ON.door = function(d, P, at)
	local _, root = bodyOf(d.player)
	local from = v3(d.from)
	local size = tonumber(d.size) or 3
	local way = flat(at - from)
	local side = way:Cross(UP)
	local c = at + way * (size * 0.6 + 3.4) + UP * 0.8
	local n = if P.low then 9 else 16
	local h, w = 3.1, 1.9
	local function rim(a: number, k: number): Vector3
		return c + side * math.cos(a) * w * k + UP * math.sin(a) * h * k
	end
	for i = 1, n do
		local a, b = i / n * math.pi * 2, (i + 1.1) / n * math.pi * 2
		X.line(P, rim(a, 1), rim(b, 1), 0.5, 0.5, 0.5, { t0 = (i % 4) * 0.012, grow = true, linger = true, color = P.hue, color1 = P.hot, bright = 5 })
	end
	-- (its inside: dark, turning in)
	for i = 1, if P.low then 5 else 10 do
		local a = i / 10 * math.pi * 2
		X.line(P, rim(a, 0.95), rim(a + 1.9, 0.12), 0.95, 0.2, 0.46, { t0 = 0.02, linger = true, bend = side * 0.2, color = P.deep, color1 = P.hue, tr = 0.15, bright = 1.4 })
	end
	local key = heldPieces(bodyOf(d.player), -4, 9)
	act(key, 0.34, function(t)
		local k = math.clamp((t - 0.06) / 0.14, 0, 1)
		local p = c:Lerp(at - way * 1.5, k)
		return CFrame.lookAt(p, p - way) * A(math.rad(-90), 0, 0), 1.15 * math.min(1, t / 0.06 + 0.1), math.clamp((t - 0.24) / 0.1, 0, 1)
	end)
	X.later(0.16, function()
		X.smear(P, c, at - way * 2.4, { w = 1.9, life = 0.2 })
		X.core(P, at, 1.8, { rays = 0.8 })
		X.sparks(P, at, 3, { n = 10 })
	end)
	-- (and the small one it left by, at the hand)
	if root and not P.low then
		local hand = (root.CFrame * F(1.5, 0.2, -2.6)).Position
		for i = 1, 8 do
			local a, b = i / 8 * math.pi * 2, (i + 1.1) / 8 * math.pi * 2
			X.line(P, hand + side * math.cos(a) * 0.75 + UP * math.sin(a) * 1.2, hand + side * math.cos(b) * 0.75 + UP * math.sin(b) * 1.2, 0.26, 0.26, 0.3, { grow = true, color = P.hue, color1 = P.hot, bright = 4 })
		end
	end
end
-- the anchor comes down on it, and stays
ON.anchor = function(d, P, at)
	local ch, root = bodyOf(d.player)
	local g = V(at.X, P.floor, at.Z)
	local life = math.clamp(tonumber(d.left) or 2, 0.8, 5)
	local fall = 0.16
	local turn = math.atan2(-P.dir.X, -P.dir.Z)
	act(heldPieces(ch, 1.7, 9), life, function(t)
		local k = math.clamp(t / fall, 0, 1)
		return F(g + UP * (0.9 + 15 * (1 - k * k))) * A(math.pi + math.rad(8), turn + math.pi / 2, 0) , 2.5, math.clamp((t - life + 0.35) / 0.35, 0, 1)
	end)
	X.later(fall, function()
		X.blow(P, g, 2, { R = 6 })
		X.ground(P, g, 3.4, { life = math.min(2.4, life) })
		X.dust(P, g, 5, { n = 8 })
		-- (the water it brings: rings that come in to it, for as long as it holds)
		for i = 0, math.floor(life / 0.7) - 1 do
			X.later(i * 0.7, function()
				for j = 1, if P.low then 5 else 9 do
					local w = ring(j, 9, i * 0.5)
					X.line(P, g + w * 9 + UP * 0.2, g + w * 2 + UP * 0.2, 0.5, 0.05, 0.6, { grow = true, bend = ring(j + 2, 9) * 1.6, color = P.hue, color1 = P.hot, tr = 0.2, bright = 2 })
				end
			end)
		end
	end)
	-- (the chain, link by link, from the hand)
	if root then
		local a, b = root.Position + UP * 0.6, g + UP * 3.4
		local n = if P.low then 6 else 11
		for i = 0, n - 1 do
			local u, v = i / n, (i + 0.62) / n
			local sag = UP * -1.4
			X.line(P, a:Lerp(b, u) + sag * math.sin(u * math.pi), a:Lerp(b, v) + sag * math.sin(v * math.pi), 0.3, 0.3, 0.75, { t0 = 0.04 + i * 0.01, linger = true, color = Color3.fromRGB(150, 172, 190), color1 = P.hue, bright = 2 })
		end
	end
end
-- the shears meet
ON.snip = function(d, P, at)
	local from = v3(d.from)
	local way = flat(at - from)
	local side = way:Cross(UP)
	local L = if d.big then 13 else 9
	for _, k in { -1, 1 } do
		-- (each blade: a long bright line that swings in to the other)
		for i = 0, if P.low then 1 else 3 do
			local a = math.rad((34 - i * 11) * k)
			local dir = way * math.cos(a) + side * math.sin(a)
			X.line(P, at - way * L * 0.42 + UP * k * 0.15, at - way * L * 0.42 + dir * L + UP * k * 0.15, 0.7, 0.03, 0.16 + (if i == 3 then 0.12 else 0), { t0 = i * 0.028, color = if i == 3 then P.hot else P.hue, color1 = P.hot, bright = 3 + i })
		end
	end
	X.later(0.1, function()
		X.cut(P, at, way, L * 0.95, 1.1, 0.34, {})
		X.cut(P, at, UP, L * 0.5, 0.7, 0.3, { t0 = 0.02 })
		X.core(P, at, if d.big then 2.3 else 1.5, { rays = 1 })
		X.sparks(P, at, 3, { n = if d.big then 14 else 8 })
		-- (threads, cut)
		for i = 1, if P.low then 3 else 7 do
			local w = (ring(i, 7) + UP * 0.6).Unit
			X.line(P, at + w * 0.8, at + w * 4.4, 0.14, 0.02, 0.55, { grow = true, bend = ring(i + 2, 7) * 2, color = Color3.fromRGB(255, 150, 190), color1 = P.hue, bright = 3 })
		end
	end)
end
-- a page written: it comes in to the book
ON.page = function(d, P, at)
	local _, root = bodyOf(d.player)
	local n = tonumber(d.n) or 1
	local from = at + P.dir * 7 + UP * 2
	local function hand(): Vector3
		return if root and root.Parent then (root.CFrame * F(-1.5, 0.3, -0.9)).Position else at
	end
	for i = 1, if P.low then 1 else 3 do
		local s = ring(i, 3, n) * 2.4 + UP * 1.6
		local function f(t: number): Vector3
			local k = math.clamp(t / 0.6, 0, 1)
			return from:Lerp(hand(), ease(k)) + s * math.sin(k * math.pi)
		end
		paperBird(P, f, 0.6, 0.62)
		X.tail(P, f, 0.6, { w = 0.3, lag = 0.14, color = P.hot, color1 = P.hue, bright = 3 })
	end
	X.later(0.6, function()
		local h = hand()
		X.core(P, h, 1.1 + n * 0.1, { rays = 0.6 })
		for i = 1, n do
			local w = ring(i, 6, 0.5)
			X.line(P, h + w * 0.6, h + w * 1.7 + UP * 0.5, 0.26, 0.03, 0.5, { t0 = i * 0.03, grow = true, color = P.hue, color1 = P.hot, bright = 4 })
		end
	end)
end
-- the jellyfish beside whoever was healed
local jellies: { [number]: any } = {}
local function jellyAt(root: any, t: number): Vector3
	return root.Position + V(math.sin(t * 0.9) * 0.5 + 2.1, 2.3 + math.sin(t * 1.7) * 0.35, math.cos(t * 0.8) * 0.6 + 0.8)
end
ON.jelly = function(d, P, at)
	local ch = bodyOf(d.player)
	local on = tonumber(d.on) or 0
	local _, root = bodyOf(on)
	local life = tonumber(d.left) or 8
	if jellies[on] then
		jellies[on].stop()
	end
	local rec: any = { on = true, t0 = os.clock() }
	jellies[on] = rec
	local c = act(heldPieces(ch, 0.72, 9), life, function(t)
		local p = if root and root.Parent then jellyAt(root, t) else at + V(2, 2.3, 0)
		local beat = 1 + 0.09 * math.sin(t * 5.2)
		return F(p) * A(math.pi, t * 0.5, 0) * A(math.sin(t * 1.3) * 0.16, 0, 0), 1.05 * beat * math.min(1, t / 0.35, (life - t) / 0.4 + 0.05)
	end)
	rec.stop = function()
		rec.on = false
		if c then
			c.stop()
		end
		if jellies[on] == rec then
			jellies[on] = nil
		end
	end
	X.later(life, function()
		if rec.on then
			rec.stop()
		end
	end)
	-- (it swims up out of the light of the heal)
	X.ring(P, V(at.X, P.floor, at.Z), 3.4, {})
	for i = 1, if P.low then 3 else 6 do
		local w = ring(i, 6)
		X.line(P, at + w * 1.6 - UP * 2.4, at + w * 1.2 + V(1, 2, 0), 0.3, 0.03, 0.6, { t0 = i * 0.05, grow = true, bend = ring(i + 1, 6), color = P.hue, color1 = P.hot, bright = 3 })
	end
	-- (three threads of light that trail from it, a piece at a time)
	local lap = 0.5
	for i = 0, math.floor(life / lap) - 1 do
		X.later(i * lap, function()
			if rec.on and root and root.Parent and not P.low then
				X.tail(P, function(t)
					return jellyAt(root, i * lap + t) - UP * (1.1 + 0.2 * math.sin((i * lap + t) * 6))
				end, lap + 0.05, { w = 0.4, lag = 0.3, color = P.hot, color1 = P.hue, tr = 0.25, bright = 3 })
			end
		end)
	end
end
ON.sting = function(d, P, from)
	local to = v3(d.to)
	for i = 1, if P.low then 1 else 3 do
		X.bolt(P, from - UP * 0.8 + ring(i, 3) * 0.3, to, { w = 0.34, life = 0.24, t0 = i * 0.03, color = if i == 1 then P.hot else Color3.fromRGB(240, 170, 220) })
	end
	X.core(P, to, 1.2, { rays = 0.6 })
	X.sparks(P, to, 2.4, { n = 7 })
end
-- one of the three flames, on its way
ON.flame = function(d, P, from)
	local to = v3(d.to)
	local n = tonumber(d.n) or 1
	local side = flat(to - from):Cross(UP) * (n - 2) * 3.4
	local function f(t: number): Vector3
		local k = math.clamp(t / 0.35, 0, 1)
		return from:Lerp(to, k * (0.5 + 0.5 * k)) + (side + UP * 2.2) * math.sin(k * math.pi)
	end
	X.tail(P, f, 0.35, { w = 1.25, lag = 0.2, color = P.hue, color1 = P.hue, bright = 4 })
	X.tail(P, f, 0.35, { w = 0.6, lag = 0.1, color = P.hot, color1 = P.accent, bright = 8 })
	X.later(0.35, function()
		X.core(P, to, 1.7, { rays = 0.7 })
		for i = 1, if P.low then 3 else 6 do
			local w = ring(i, 6)
			X.line(P, to + w * 0.5, to + w * 1.7 + UP * 2.6, 0.95, 0.03, 0.42, { t0 = i * 0.02, grow = true, bend = ring(i + 1, 6) * 0.8, color = P.hue, color1 = P.hot, bright = 4 })
		end
	end)
end
ON.warm = function(d, P, at)
	local r = tonumber(d.radius) or 24
	X.ring(P, at, r * 0.7, { up = false })
	X.ring(P, at, r * 0.4, { t0 = 0.08 })
	for i = 1, if P.low then 4 else 9 do
		local w = ring(i, 9, 0.2)
		X.line(P, V(at.X, P.floor, at.Z) + w * 2, V(at.X, P.floor, at.Z) + w * r * 0.5 + UP * 1.2, 0.6, 0.04, 0.6, { t0 = i * 0.02, grow = true, bend = ring(i + 2, 9) * 2, color = P.hue, color1 = P.hot, tr = 0.1, bright = 3 })
	end
	X.petals(P, at + UP, 5, if P.low then 5 else 12, { rise = 4, life = 1.1 })
end
-- a ring of mushrooms
ON.ring = function(d, P, at)
	local ch = bodyOf(d.player)
	local r = tonumber(d.radius) or 9
	local life = tonumber(d.left) or 6
	local g = V(at.X, P.floor, at.Z)
	local n = if P.low then 5 else 9
	local cap = heldPieces(ch, 1.2, 9)
	for i = 1, n do
		local w = ring(i, n, 0.3)
		local big = 0.42 + ((i * 7) % 5) * 0.075
		act(cap, life, function(t)
			local k = math.clamp((t - i * 0.05) / 0.3, 0, 1)
			local pop = if k < 1 then ease(k) * 1.12 else 1 + 0.03 * math.sin(t * 4 + i)
			return F(g + w * r * 0.92 + UP * (big * 1.5 * pop)) * A(0.1 * math.sin(i * 3), i, 0.1 * math.cos(i * 5)), math.max(0.02, big * pop), math.clamp((t - life + 0.4) / 0.4, 0, 1)
		end, if P.low then 2 else 4)
		-- (a stem of its own, from the floor to the cap)
		X.line(P, g + w * r * 0.92 - UP * 0.1, g + w * r * 0.92 + UP * big * 1.7, 0.42 * big * 2, 0.3 * big * 2, life - 0.2, { t0 = i * 0.05, grow = true, linger = true, color = Color3.fromRGB(222, 206, 178), color1 = Color3.fromRGB(240, 230, 208), bright = 1 })
	end
	X.seal(P, g, r * 0.6, math.min(life, 1.2))
	-- (spores, a breath of them each second)
	for s = 0, math.floor(life) - 1 do
		X.later(0.6 + s, function()
			for i = 1, if P.low then 4 else 9 do
				local w = ring(i, 9, s)
				X.line(P, g + w * r * 0.85 + UP * 0.8, g + w * r * 0.4 + UP * 2.6, 0.28, 0.03, 0.8, { t0 = i * 0.03, grow = true, bend = ring(i + 2, 9) * 1.4, color = P.hue, color1 = P.hot, tr = 0.15, bright = 3 })
			end
		end)
	end
end

-- what each of them sounds like (client/WorldSfx): { recording, loudness, pitch, seconds after }
local SOUND: { [string]: { any } } = {
	bees = { { "ab.whoosh", 0.3, 1.5 }, { "thrust.hit", 0.3, 1.3, 0.42 } },
	post = { { "ab.whoosh", 0.32, 1.35 }, { "blade.hit", 0.3, 1.4, 0.45 } },
	storm = { { "ab.proc.chain", 0.45, 0.95, 0.2 } },
	peck = { { "ab.whoosh", 0.28, 1.45 }, { "thrust.hit", 0.35, 1.5, 0.42 } },
	hop = { { "ab.whoosh", 0.2, 1.7 }, { "heal.sparkle", 0.3, 1.5, 0.42 } },
	swoop = { { "ab.whoosh", 0.3, 0.85 }, { "blade.hit", 0.38, 1.1, 0.42 } },
	dart = { { "fire.whoosh", 0.28, 1.35 }, { "thrust.hit", 0.35, 1.35, 0.42 } },
	snail = { { "heal.sparkle", 0.22, 0.8 } },
	wind = { { "bell.chime", 0.16, 1.8 } },
	bolts = { { "ab.whoosh", 0.3, 1.25 }, { "thrust.hit", 0.35, 1.15, 0.12 } },
	light = { { "holy.chime", 0.3, 0.9 } },
	lightTaken = { { "heal.sparkle", 0.4, 1.05 } },
	rush = { { "ab.whoosh.big", 0.5, 0.95 }, { "ab.hit.heavy", 0.4, 1, 0.1 } },
	door = { { "void.reverse", 0.35, 1.2 }, { "thrust.hit", 0.45, 0.95, 0.16 } },
	anchor = { { "heavy.whoosh", 0.45, 0.8 }, { "ab.boom", 0.5, 0.9, 0.16 } },
	snip = { { "blade.hit", 0.55, 1.25, 0.09 }, { "ab.dash", 0.35, 1.2 } },
	page = { { "holy.chime", 0.35, 1.2, 0.55 }, { "ab.whoosh", 0.2, 1.6 } },
	jelly = { { "heal.aura", 0.3, 1.2 } },
	sting = { { "ab.proc.chain", 0.32, 1.3 } },
	flame = { { "fire.whoosh", 0.3, 1.15 } },
	warm = { { "heal.aura", 0.4, 1 } },
	ring = { { "plant.snap", 0.35, 0.9 }, { "heal.sparkle", 0.25, 0.9, 0.2 } },
}
GearFx.SOUND = SOUND
local heardAt: { [string]: number } = {}
GearFx.GAP = 0.09
local function voice(how: string, at: Vector3, mine: boolean)
	local W = require(script.Parent:WaitForChild("WorldSfx")) :: any
	local t = os.clock()
	if not W or t - (heardAt[how] or -9) < GearFx.GAP then
		return
	end
	heardAt[how] = t
	for _, l in SOUND[how] or {} do
		pcall(W.play, l[1], at, { volume = l[2] * (if mine then 1 else 0.6), pitch = l[3], delay = l[4] or 0 })
	end
end

-- (the second lot of them: client/GearFxMore)
local More: any = { v3 = v3, bodyOf = bodyOf, flat = flat, ring = ring, ease = ease, act = act, lend = lend, held = heldPieces, worn = wornPieces, paperBird = paperBird }
require(script.Parent:WaitForChild("GearFxMore"))(ON, EL, SOUND, More)
require(script.Parent:WaitForChild("CarnivalGearFx"))(ON, EL, SOUND, More) -- (the Night Carnival's)

GearFx.bind = More.bind
GearFx.HOW = {}
for how in ON do
	table.insert(GearFx.HOW, how)
end
table.sort(GearFx.HOW)

local function lookOf(d: any, how: string, at: Vector3): any
	local ch, root = bodyOf(d.player)
	local mine = Players.LocalPlayer ~= nil and tonumber(d.player) == Players.LocalPlayer.UserId
	return X.look({ at = at, floor = tonumber(d.floor), element = EL[how] or "physical", tier = 3, me = mine, model = ch, dir = root and root.CFrame.LookVector or nil })
end
function GearFx.play(d: any)
	local how = tostring(d.how)
	local fn = ON[how]
	if not fn or not load() then
		return
	end
	local at = v3(d.at or d.from)
	voice(how, at, Players.LocalPlayer ~= nil and tonumber(d.player) == Players.LocalPlayer.UserId)
	local ok, err = pcall(function()
		fn(d, lookOf(d, how, at), at)
	end)
	if not ok then
		warn("[GearFx] " .. how .. ": " .. tostring(err))
	end
end

-- ── the flames over a head ──
local round: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local LAP = 0.36
-- a moon that fills (their GearMoon, 0 to 8), and the stars of the coat found so far (GearStars, 0 to 7)
local PLOUGH = { V(-1.9, 0.1, 0), V(-1.25, 0.35, 0), V(-0.7, 0.1, 0), V(0, -0.05, 0), V(0.2, -0.75, 0), V(1.2, -0.66, 0), V(1.25, 0, 0) }
local over: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local function overHead(ch: any, player: any, t: number)
	local moon, stars = tonumber(ch:GetAttribute("GearMoon")) or 0, tonumber(ch:GetAttribute("GearStars")) or 0
	if moon <= 0 and stars <= 0 then
		return
	end
	local st = over[ch] or {}
	if t < (st.at or 0) then
		return
	end
	local head = ch:FindFirstChild("Head")
	if not head or not load() then
		return
	end
	over[ch] = st
	st.at = t + LAP - 0.05
	if not st.look or t > (st.lookAt or 0) then
		st.look, st.lookAt = lookOf({ player = player.UserId }, "moonfall", head.Position), t + 2
	end
	local P = st.look
	local pale, blue = Color3.fromRGB(224, 234, 255), Color3.fromRGB(150, 184, 255) -- art: the moon and the stars
	local side, up = head.CFrame.RightVector, UP
	if moon > 0 then
		-- (its lit edge first; then the dark side draws back until it is a ring all round)
		local c = head.Position + up * 3.1
		local k = math.clamp(moon / 8, 0, 1)
		local r = 1.25
		local n = if P.low then 4 else 7
		for i = 1, n do
			local a, b = math.rad(-90 + (i - 1) / n * 180), math.rad(-90 + i / n * 180)
			local function rim(x: number): Vector3
				return c + side * math.cos(x) * r + up * math.sin(x) * r
			end
			local function shade(x: number): Vector3
				return c + side * math.cos(x) * r * (0.72 - 1.72 * k) + up * math.sin(x) * r * 0.98
			end
			X.line(P, rim(a), rim(b), 0.2, 0.2, LAP, { linger = true, color = pale, bright = 4 })
			X.line(P, shade(a), shade(b), 0.1, 0.1, LAP, { linger = true, color = blue, bright = 3 })
			local m = (a + b) / 2
			X.line(P, rim(m), shade(m), 0.42, 0.42, LAP, { linger = true, color = pale, tr = 0.45, bright = 2 })
		end
	else
		local from
		for i = 1, math.min(7, stars) do
			local p = head.Position + up * 3.5 + side * PLOUGH[i].X * 1.6 + up * PLOUGH[i].Y * 1.6
			local big = 0.42 + 0.08 * math.sin(t * 5 + i * 2)
			X.line(P, p - up * big, p + up * big, 0.2, 0.2, LAP, { linger = true, color = pale, bright = 5 })
			X.line(P, p - side * big, p + side * big, 0.2, 0.2, LAP, { linger = true, color = pale, bright = 5 })
			if from then
				X.line(P, from, p, 0.08, 0.08, LAP, { linger = true, color = blue, tr = 0.2, bright = 2 })
			end
			from = p
		end
	end
end
function GearFx.step(now: number?)
	local t = now or os.clock()
	for _, player in Players:GetPlayers() do
		local ch = player.Character
		if ch then
			overHead(ch, player, t)
		end
		local n = ch and tonumber(ch:GetAttribute("GearFlames")) or 0
		if n <= 0 then
			continue
		end
		local st = round[ch]
		if st and t < st.at then
			continue
		end
		local head = ch:FindFirstChild("Head")
		if not head or not load() then
			continue
		end
		st = st or {}
		round[ch] = st
		st.at = t + LAP - 0.05
		if not st.look or t > (st.lookAt or 0) then
			st.look, st.lookAt = lookOf({ player = player.UserId }, "flame", head.Position), t + 2
		end
		local P = st.look
		for i = 1, math.min(3, n) do
			local w = head.CFrame.RightVector * (i - 2) * 1.05 + UP * (if i == 2 then 2.35 else 2.05)
			local function f(s: number): Vector3
				return head.Position + w + UP * (s / LAP) * 0.75 + V(math.sin((t + s) * 11 + i) * 0.07, 0, 0)
			end
			X.tail(P, f, LAP, { w = 0.62, lag = 0.26, color = P.hue, color1 = P.hue, bright = 4 })
			X.tail(P, f, LAP, { w = 0.3, lag = 0.14, color = P.hot, color1 = P.accent, bright = 8 })
		end
	end
end

return GearFx
