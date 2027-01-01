--!nocheck
--[[
	THE GATE BEHIND THE WALL (docs/DUNGEON_BENEATH.md): a Gate is won, its way out is gone, and behind the dead boss something
	that was never built there comes out of the stone. Only what you see and hear: the server says when, and holds the way in
	(server/HunterLive/Beneath/Way).

		cue "gate" { at = a CFrame's twelve numbers: its foot, looking at whoever came in; wide, high, secs }
		cue "still"                          it is stone again, and goes with the room
		GateScene.pose(t) -> out, wheels, lit, heave      how far out it is, how fast its wheels turn and how bright its
		                                     writing is at second t (no Roblox in it: tests/beneath_screen_check)
		GateScene.film(P, MOVES, o)          the four shots of it, for client/Cinematics (kind "beneathGate")

	What it is made of are the shapes of the great doors below (client/Beneath/Stone), at about half their size. Where a
	device can't make meshes, cut blocks stand for them.
]]
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Beneath")
local Config = require(Shared:WaitForChild("Config"))
local Stone = require(script.Parent:WaitForChild("Stone")) :: any

local GateScene = {}
local V, V2, CF, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, floor = math.sin, math.cos, math.pi, math.max, math.min, math.floor
local clamp = math.clamp
local L, h, hs = Stone.LOOK, Stone.h, Stone.hs

-- ═════ WHEN ═════ seconds of the scene
GateScene.HEAVES = { { 1.5, 0.36, 0.5 }, { 2.7, 0.7, 0.45 }, { 3.85, 1, 0.55 } } -- { begins, how far out it is then, takes }
GateScene.WHEELS, GateScene.LIT, GateScene.DONE = 4.6, 5.1, 6.7
GateScene.FAR = 420 -- (from here on nobody sees it: it is taken down)
local TALL = 128 -- its height in the shapes' own studs, arch and all
local DEEP = 17 -- how far back in the wall it begins

local function ease(k: number): number
	k = clamp(k, 0, 1)
	return 1 - (1 - k) ^ 3
end
function GateScene.pose(t: number): (number, number, number, number)
	local out, heave = 0, 0
	local was = 0
	for _, q in GateScene.HEAVES do
		if t >= q[1] then
			local k = (t - q[1]) / q[3]
			out = was + (q[2] - was) * ease(k)
			heave = if k < 1 then 1 - k else 0
		end
		was = q[2]
	end
	local wheels = ease((t - GateScene.WHEELS) / 0.9) * (if t > GateScene.DONE then 0.3 + 0.7 * max(0, 1 - (t - GateScene.DONE) / 1.5) else 1)
	local lit = clamp((t - GateScene.LIT) / (GateScene.DONE - GateScene.LIT), 0, 1)
	return out, wheels, lit, heave
end

-- ═════ WHAT IT IS MADE OF ═════
local st: any = nil
GateScene.state = { on = false, parts = 0, meshes = 0 }

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any).Parent:WaitForChild(name, 5))
	end)
	return if ok then m else nil
end
local function level(): string
	local ok, l = pcall(function()
		return (client("Graphics") :: any).applied
	end)
	return if ok and Config.DRAW[l] then l else "high"
end
local function sound(name: string, at: any, volume: number, pitch: number, later: number?)
	local function go()
		pcall(function()
			client("WorldSfx").play(name, at, { volume = volume, pitch = pitch, cast = true })
			client("MovieSfx").with(name, at, volume, nil, true)
		end)
	end
	if later then
		task.delay(later, go)
	else
		go()
	end
end
-- (and what a film would lay under it: client/MovieSfx)
local function film(name: string, at: Vector3, volume: number, later: number?, pitch: number?)
	pcall(function()
		client("MovieSfx").play(name, { at = at, volume = volume, delay = later, pitch = pitch })
	end)
end
local function shake(at: Vector3, amount: number)
	pcall(function()
		client("CombatFx").shakeAt(at, amount, 170)
	end)
end
local function plain(p: any, color: Color3?, mat: any?)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	if color then
		p.Color = color
	end
	if mat then
		p.Material = mat
	end
end

-- one shape as parts: { { part, mid, light? } }, its own size times `s`. rough: how blocks stand for it
local function shape(G: any, m: any, s: number, color: Color3, rough: { any }?): { any }
	local out = {}
	local function put(p: any, mid: Vector3, light: boolean)
		p.Parent = G.folder
		table.insert(out, { part = p, mid = mid, light = light })
		GateScene.state.parts += 1
	end
	local function one(mm: any, mat: any, c: Color3, light: boolean): boolean
		if not mm or #mm.t == 0 then
			return true
		end
		local p = (client("SteppeWorld") :: any).make({ pos = mm.v, col = mm.c, tri = mm.t, nrm = mm.n }, mat)
		if not p then
			return false
		end
		if st ~= G then
			p:Destroy()
			return true
		end
		plain(p, c, mat)
		local mid = p:GetAttribute("Mid") or Vector3.zero
		p.Size = p.Size * s
		put(p, mid * s, light)
		GateScene.state.meshes += 1
		return true
	end
	if not one(m, L.material, color, false) then
		for _, q in rough or {} do
			local p = Instance.new("Part")
			p.Size = q[1] * s
			plain(p, color:Lerp(Color3.new(0, 0, 0), 0.66), L.material)
			put(p, q[2] * s, false)
			out[#out].turn = q[3]
		end
	end
	one(m.light, L.light, L.crack, true)
	pcall(function()
		(client("SteppeWorld") :: any).rest()
	end)
	return out
end
local function place(list: { any }, cf: CFrame)
	for _, q in list do
		q.part.CFrame = cf * CF(q.mid) * (q.turn or CFrame.identity)
	end
end
local function glowOf(list: { any }, k: number)
	for _, q in list do
		if q.light then
			q.part.Transparency = 1 - 0.92 * clamp(k, 0, 1)
		end
	end
end

-- the lines that run over the wall before it gives: from its middle outward, in the plane of the wall
local function wallCracks(high: number, wide: number): any
	local m = Stone.new()
	local up = A(pi / 2, 0, 0)
	for k = 1, 9 do
		local a = k / 9 * pi * 2 + 0.5 * hs(k, 901)
		local r = 0.3 + 0.25 * h(k, 902)
		local p0 = V2(cos(a) * wide * 0.1, -high * 0.42 - sin(a) * high * 0.1)
		local p1 = V2(cos(a) * wide * r * 1.7, -high * 0.42 - sin(a) * high * r)
		p1 = V2(p1.X, min(-0.5, p1.Y))
		local line = Stone.jag(p0, p1, 7, k * 3, 0.16)
		Stone.glow(m, up, line, 0.22, 0.1)
		if k % 2 == 0 then
			Stone.glow(m, up, Stone.jag(line[4], line[4] + V2(hs(k, 903) * wide * 0.2, hs(k, 904) * high * 0.16), 4, k * 7, 0.2), 0.14, 0.1)
		end
	end
	return m.light
end

-- the light that runs over its leaves once its wheels have turned, and the seam between them (in the shapes' own studs)
local function veins(): any
	local m = Stone.new()
	local up = A(pi / 2, 0, 0)
	local D = Stone.DOOR
	local cy = D.high / 2
	for k = 1, 10 do
		local a = (k - 0.5) / 10 * pi * 2 + 0.16 * hs(k, 931)
		local d = V2(cos(a), sin(a))
		local r = min((D.wide / 2 - 2) / max(0.01, math.abs(d.X)), (cy - 3) / max(0.01, math.abs(d.Y))) * (0.72 + 0.26 * h(k, 932))
		local p0, p1 = d * 20.5, d * max(r, 23)
		local line = Stone.jag(V2(p0.X, -cy - p0.Y), V2(p1.X, -cy - p1.Y), 7, k * 5, 0.13)
		Stone.glow(m, up, line, 0.85, 0)
		if r > 30 then
			Stone.glow(m, up, Stone.jag(line[4], line[4] + V2(hs(k, 933) * 9, hs(k, 934) * 9), 4, k * 9, 0.2), 0.5, 0)
		end
	end
	Stone.glow(m, up, Stone.jag(V2(0, -1), V2(0, -cy + 20), 6, 77, 0.01), 0.7, 0)
	Stone.glow(m, up, Stone.jag(V2(0, -cy - 20), V2(0, -D.high + 1), 6, 78, 0.01), 0.7, 0)
	return m.light
end
-- and round its edge, from behind: the wall lets light through before it lets the gate through
local function outline(high: number, wide: number): any
	local m = Stone.new()
	local up = A(pi / 2, 0, 0)
	local W, foot = wide * 0.5, high * 0.6
	local pts = { V2(-W, -0.3), V2(-W, -foot * 0.5), V2(-W, -foot) }
	for k = 1, 11 do
		local a = pi - pi * k / 12
		table.insert(pts, V2(cos(a) * W, -foot - sin(a) * (high * 0.97 - foot)))
	end
	table.insert(pts, V2(W, -foot))
	table.insert(pts, V2(W, -foot * 0.5))
	table.insert(pts, V2(W, -0.3))
	for i = 1, #pts - 1 do
		Stone.glow(m, up, Stone.jag(pts[i], pts[i + 1], 3, i * 3, 0.07), 0.3, 0.1)
	end
	return m.light
end
-- what the room had standing where it comes through (nothing anybody walks on): broken by it, on this device
local function inTheWay(G: any): { any }
	local out = {}
	local all = Workspace:FindFirstChild("Dungeons")
	local back = G.foot:Inverse()
	local n = 0
	for _, p in if all then all:GetDescendants() else {} do
		n += 1
		if n % 500 == 0 then
			task.wait()
			if st ~= G then
				return out
			end
		end
		if p:IsA("BasePart") and not p.CanCollide and p.Transparency < 1 then
			local q = back * p.Position
			if math.abs(q.X) < G.high * 0.34 and q.Y > 1 and q.Y < G.high * 1.02 and q.Z > -4 and q.Z < 11 then
				local z = p.Size
				local a, b, c = max(z.X, z.Y, z.Z), min(z.X, z.Y, z.Z), z.X + z.Y + z.Z
				if a < G.high and c - a - b < G.high * 0.9 then
					table.insert(out, { p = p, was = p.Transparency })
				end
			end
		end
	end
	return out
end
-- the wall's own color and stone, for what falls out of it
local function wallLook(G: any): (Color3, any)
	local color, mat = Color3.fromRGB(150, 146, 158), L.material
	pcall(function()
		local from = (G.foot * CF(G.high * 0.3, G.high * 0.5, 14)).Position
		local hit = Workspace:Raycast(from, -G.foot.ZVector * 30)
		if hit and hit.Instance and hit.Instance:IsA("BasePart") then
			color, mat = hit.Instance.Color, hit.Instance.Material
		end
	end)
	return color, mat
end

local function dust(G: any, props: any, size: Vector3): any
	local p = Instance.new("Part")
	p.Name, p.Transparency, p.Size = "Dust", 1, size
	plain(p)
	local e = Instance.new("ParticleEmitter")
	pcall(function()
		for k, v in props do
			(e :: any)[k] = v
		end
	end)
	e.Parent = p
	p.Parent = G.folder
	return { part = p, e = e }
end

local function build(G: any, d: any)
	local n = d.at
	local foot = CFrame.new(n[1], n[2], n[3], n[4], n[5], n[6], n[7], n[8], n[9], n[10], n[11], n[12])
	-- (the shapes are seen from their +z; it looks at you along -z)
	G.foot = foot * A(0, pi, 0)
	local high, wide = tonumber(d.high) or 50, tonumber(d.wide) or 31
	G.high, G.s = high, high / TALL
	local s = G.s
	local folder = Instance.new("Folder")
	folder.Name = "BeneathGate"
	folder.Parent = Workspace
	G.folder = folder
	local D = Stone.DOOR
	local low = G.level == "low"
	local function add(m: any, at: CFrame, color: Color3, rough: any, more: any?)
		local list = shape(G, m, s, color, rough)
		local one = { list = list, at = CF(at.Position * s) * at.Rotation }
		for k, v in more or {} do
			one[k] = v
		end
		table.insert(G.pieces, one)
		glowOf(list, 0)
	end
	-- the wall's own stone goes first: it is there as the cracks run
	G.cracks = shape(G, { v = {}, c = {}, t = {}, light = wallCracks(high, high * 0.62) }, 1, L.black)
	place(G.cracks, G.foot * CF(0, 0, 0.4))
	glowOf(G.cracks, 0)
	G.edge = shape(G, { v = {}, c = {}, t = {}, light = outline(high, high * 0.62) }, 1, L.black)
	place(G.edge, G.foot * CF(0, 0, 0.3))
	glowOf(G.edge, 0)
	G.broken = inTheWay(G)
	local sm = "rbxasset://textures/particles/smoke_main.dds"
	local fade = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.55), NumberSequenceKeypoint.new(1, 1) })
	local grow = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 9) })
	G.fall = dust(G, { Texture = sm, Rate = if low then 10 else 24, Lifetime = NumberRange.new(1.6, 3), Speed = NumberRange.new(0.2, 1.5), SpreadAngle = V2(20, 20), Acceleration = V(0, -9, 0),
		Color = ColorSequence.new(Color3.fromRGB(120, 116, 130)), Transparency = fade, Size = grow, LightInfluence = 1, Rotation = NumberRange.new(0, 360) }, V(wide * 1.3, 1, 3))
	G.fall.part.CFrame = G.foot * CF(0, high * 0.96, 2)
	G.puff = dust(G, { Texture = sm, Rate = 0, Lifetime = NumberRange.new(1.2, 2.6), Speed = NumberRange.new(5, 17), SpreadAngle = V2(75, 30), Acceleration = V(0, 1, 0), Drag = 2.2,
		EmissionDirection = Enum.NormalId.Back, Color = ColorSequence.new(Color3.fromRGB(132, 128, 142)), Transparency = fade, Size = grow, LightInfluence = 1, Rotation = NumberRange.new(0, 360) }, V(wide * 1.4, high * 0.3, 2))
	G.puff.part.CFrame = G.foot * CF(0, high * 0.14, 3)

	for side = -1, 1, 2 do
		local W, H = D.wide / 2, D.high
		add(Stone.leaf(side), CF(), L.pillar, { { V(W - 0.3, H, 4), V(side * W / 2, H / 2, 0) }, { V(3.4, H, 6), V(side * (W - 1.7), H / 2, 0.6) }, { V(W - 1, 5, 6), V(side * W / 2, H - 2.5, 0.6) } })
		if st ~= G then
			return
		end
		local post = Stone.new()
		Stone.block(post, CF(), V(7, 96, 11), 0.7)
		Stone.write(post, CF(0, 20, 5.5) * A(pi / 2, 0, 0), 11 + side, V2(0, 0), 2.5, 0.62, true, 0.06)
		Stone.write(post, CF(0, 2, 5.5) * A(pi / 2, 0, 0), 23 + side, V2(0, 0), 2.1, 0.3, false, 0.06)
		Stone.write(post, CF(0, -16, 5.5) * A(pi / 2, 0, 0), 31 + side, V2(0, 0), 2.5, 0.62, true, 0.06)
		add(post, CF(side * 33.5, 47, 1), L.pillar, { { V(7, 96, 11), Vector3.zero } })
		if st ~= G then
			return
		end
	end
	add({ v = {}, c = {}, t = {}, light = veins() }, CF(0, 0, 2.85), L.black)
	local arch = {}
	for k = 1, 9 do
		local a = pi * (k - 0.5) / 9
		table.insert(arch, { V(13.4, 9, 10), V(cos(a) * 41.5, sin(a) * 41.5 * 1.15, 0), A(0, 0, a - pi / 2) })
	end
	add(Stone.arch(3, { span = 74, thick = 9, deep = 11, n = 13 }), CF(0, 74, -3), L.pillar, arch)
	-- what stands between the doors and the arch: a slab of the same stone, with a ring of writing on it
	add(Stone.ring(9, { R = 15, wide = 4, thick = 4, front = true }), CF(0, 97, -2), L.black, {}, { spin = -0.35 })
	local back = Stone.new()
	Stone.block(back, CF(), V(70, 34, 5), 0.6)
	add(back, CF(0, 98, -6), L.black, { { V(70, 34, 5), Vector3.zero } })
	for _, w in Stone.doorWorks() do
		if st ~= G then
			return
		end
		if not (low and w.shape == "bolt" and w.seed % 2 == 0) then
			local R = w.o.R or 0
			local rough = if w.shape == "gear" then { { V(w.o.thick, R * 1.9, R * 1.9), Vector3.zero, A(0, pi / 2, 0) } } else { { V(w.o.long, w.o.r * 2, w.o.r * 2), Vector3.zero } }
			add(Stone[w.shape](w.seed, w.o), w.at, if w.shape == "gear" then L.black else L.pillar, rough, { spin = w.spin, slide = w.slide })
		end
	end
	if st ~= G then
		return
	end
	-- the stones of the wall it breaks through: they stand in the wall round its edge, and fall as it comes
	local many = if low then 9 elseif G.level == "medium" then 16 else 24
	local kinds = {}
	local wallColor, wallMat = wallLook(G)
	for v = 1, 4 do
		-- (three of four are the wall it came through, the fourth is its own black stone)
		local own = v == 4
		kinds[v] = shape(G, Stone.rubble(v + 40, if own then nil else { shade = 0.72 }), 1, if own then L.black else wallColor:Lerp(Color3.new(1, 1, 1), 0.12), { { V(1.7, 1.5, 1.8), Vector3.zero } })
		for _, q in kinds[v] do
			q.part.Parent = nil
			if not own then
				q.part.Material = wallMat
			end
		end
	end
	for k = 1, many do
		local from = kinds[(k - 1) % 4 + 1]
		if #from > 0 then
			-- (round its outline: up one side, over, and down the other)
			local u = (k - 0.5) / many
			local a = pi * 1.24 * u - pi * 0.12
			local x, y = cos(a) * wide * 0.56, high * 0.4 + sin(a) * high * 0.55
			local size = high * (0.03 + 0.05 * h(k, 911) ^ 2)
			local p = from[1].part:Clone()
			p.Size = p.Size * V(size * 1.3, size, size * 0.6)
			p.Parent = folder
			GateScene.state.parts += 1
			local at = V(x, max(size, y), 0.5 + 1.2 * h(k, 912))
			local rot = A(h(k, 913) * 6, h(k, 914) * 6, h(k, 915) * 6)
			p.CFrame = G.foot * CF(at) * rot
			table.insert(G.stones, { part = p, at = at, rot = rot, size = size, gone = GateScene.HEAVES[k % 3 + 1][1] + 0.05 + 0.5 * h(k, 916), v = V(hs(k, 917) * 7, 3 + 5 * h(k, 918), 9 + 13 * h(k, 919)),
				w = V(hs(k, 920), hs(k, 921), hs(k, 922)) * 5 })
		end
	end
	for _, list in kinds do
		for _, q in list do
			q.part:Destroy()
		end
	end
	local lamp = Instance.new("Part")
	lamp.Name, lamp.Transparency, lamp.Size = "Lamp", 1, V(1, 1, 1)
	plain(lamp)
	lamp.CFrame = G.foot * CF(0, high * 0.36, high * 0.16)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(170, 206, 240), min(58, high * 1.05), 0, false
	light.Parent = lamp
	lamp.Parent = folder
	G.light = light
	G.built = true
end

-- ═════ EVERY FRAME ═════
local function step(G: any, dt: number)
	if not G.built and not G.cracks then
		return
	end
	-- (it is made over a few frames: the scene's clock doesn't wait, and nothing of it is missed)
	local t = os.clock() - G.t0
	local out, wheels, lit, heave = GateScene.pose(t)
	if G.still then
		local k = max(0, 1 - (os.clock() - G.still) / 1.2)
		wheels, lit = wheels * k, lit * k
	end
	local crack = clamp((t - 0.25) / 1.2, 0, 1) * (if t > 3.9 then max(0, 1 - (t - 3.9) / 0.8) else 1)
	if G.cracks then
		glowOf(G.cracks, crack * (0.75 + 0.25 * sin(t * 23)))
	end
	if G.edge then
		glowOf(G.edge, clamp((t - 1.1) / 0.5, 0, 1) * (if out < 1 then 0.55 + 0.45 * heave else max(0, 1 - (t - 4.4) / 0.8)))
	end
	if G.broken and t >= GateScene.HEAVES[1][1] + 0.1 and not G.swept then
		G.swept = true
		for _, q in G.broken do
			if q.p.Parent then
				q.p.Transparency = 1
			end
		end
	end
	G.turned += dt * wheels
	local jolt = heave * 0.16
	local base = G.foot * CF(hs(floor(t * 30), 1) * jolt, hs(floor(t * 30), 2) * jolt, (out - 1) * DEEP * G.s * 2.2)
	local breath = 0.72 + 0.28 * sin(t * 1.7)
	if t < GateScene.DONE + 2 or wheels > 0.01 or G.still then
		for _, q in G.pieces do
			local at = q.at
			if q.slide then
				at = at * CF(q.slide * G.s * 0.28 * ease((t - GateScene.WHEELS - 0.5) / 1), 0, 0)
			end
			if q.spin then
				at = at * A(0, 0, q.spin * G.turned)
			end
			place(q.list, base * at)
		end
	end
	for _, q in G.pieces do
		-- (its writing comes up from the floor to the crown)
		glowOf(q.list, clamp(lit * 1.7 - 0.7 * clamp(q.at.Position.Y / G.high, 0, 1), 0, 1) * breath)
	end
	if G.light then
		G.light.Brightness = 1.5 * max(lit * breath, crack * 0.5)
	end
	for _, q in G.stones do
		if not q.lies and t >= q.gone then
			local u = t - q.gone
			local p = q.at + q.v * u + V(0, -46 * u * u, 0)
			local rest = q.size * 0.5
			if p.Y <= rest then
				-- (where it comes down it stays)
				local fall = (q.v.Y + math.sqrt(q.v.Y ^ 2 + 184 * max(0, q.at.Y - rest))) / 92
				q.lies = true
				p = V(q.at.X + q.v.X * fall, rest, q.at.Z + q.v.Z * fall)
				u = fall
				if q.size > G.high * 0.07 then
					sound("earth.burst", q.part.Position, 0.3, 1.1)
				end
			end
			q.part.CFrame = G.foot * CF(p) * A(q.w.X * u, q.w.Y * u, q.w.Z * u) * q.rot
		end
	end
	-- ── what is heard and felt ──
	local mid = (G.foot * CF(0, G.high * 0.4, 0)).Position
	for i, q in GateScene.HEAVES do
		if t >= q[1] and G.heard < i then
			G.heard = i
			sound("earth.scrape", mid, 1, 0.5 + 0.06 * i)
			sound("earth.quake", mid, 0.8, 0.8)
			sound("ab.debris", mid, 0.7, 0.8, 0.2)
			film("film.rockfall", mid, 0.7 + 0.1 * i, 0.15, 1.02 - 0.04 * i)
			if i == 3 then
				sound("ab.boom.big", mid, 0.9, 0.5, 0.35)
				film("film.big.stone", mid, 1, 0.3)
			end
			shake(mid, 0.3 + 0.14 * i)
			if G.puff then
				pcall(function()
					G.puff.e:Emit((if G.level == "low" then 14 else 34) + i * 8)
				end)
			end
		end
	end
	local function once(key: string, at: number, f: () -> ())
		if t >= at and not G.said[key] then
			G.said[key] = true
			f()
		end
	end
	once("crack", 0.25, function()
		sound("earth.rumble", mid, 0.9, 0.7)
		sound("earth.crack", mid, 0.8, 0.8, 0.1)
		film("film.crackrun", mid, 1)
		film("film.horn", mid, 0.7, 0.5)
		shake(mid, 0.22)
	end)
	once("wheels", GateScene.WHEELS, function()
		sound("earth.scrape", mid, 0.8, 0.42)
		sound("ab.charge.big", mid, 0.35, 0.5)
		film("film.rock.tomb", mid, 1)
		film("film.groan", mid, 0.8, 0.4)
	end)
	once("lit", GateScene.LIT + 0.3, function()
		sound("holy.choir", mid, 0.3, 0.55)
		film("film.holy.choir", mid, 0.9)
		film("film.holy.bell", mid, 0.8)
	end)
	once("done", GateScene.DONE, function()
		sound("ab.bassdrop", mid, 0.9, 0.7)
		sound("gate.enter", mid, 0.4, 0.55)
		film("film.judge", mid, 1)
		pcall(function()
			-- (the film behind its doors is loaded while you walk there)
			(require(((script.Parent :: any).Parent :: any):WaitForChild("Films"):WaitForChild("Sound")) :: any).ready("system")
		end)
		shake(mid, 0.4)
		if G.fall then
			G.fall.e.Rate = 2
		end
	end)
end

function GateScene.close()
	local G = st
	st = nil
	if not G then
		return
	end
	if G.conn then
		G.conn:Disconnect()
	end
	for _, q in if G.swept then G.broken or {} else {} do
		if q.p.Parent then
			q.p.Transparency = q.was
		end
	end
	if G.folder then
		G.folder:Destroy()
	end
	GateScene.state.on, GateScene.state.parts, GateScene.state.meshes = false, 0, 0
end
function GateScene.open(d: any)
	GateScene.close()
	if type(d.at) ~= "table" or #d.at ~= 12 then
		return
	end
	local G: any = { t0 = os.clock(), pieces = {}, stones = {}, said = {}, heard = 0, turned = 0, level = GateScene.level or level(), seen = os.clock() }
	st = G
	GateScene.state.on = true
	task.spawn(function()
		local ok, err = pcall(build, G, d)
		if not ok then
			warn("[Beneath] the gate: " .. tostring(err))
		end
	end)
	G.conn = RunService.Heartbeat:Connect(function(dt: number)
		if st ~= G then
			return
		end
		local ok, err = pcall(step, G, dt)
		if not ok and not G.warned then
			G.warned = true
			warn("[Beneath] the gate: " .. tostring(err))
		end
		-- (left behind: nobody is there to see it)
		local now = os.clock()
		if now - G.seen > 1 then
			G.seen = now
			local cam = Workspace.CurrentCamera
			local away = G.foot and cam and (cam.CFrame.Position - G.foot.Position).Magnitude > GateScene.FAR
			G.away = if away then (G.away or 0) + 1 else 0
			if G.away > 4 then
				GateScene.close()
			end
		end
	end)
	-- (everybody in the hall looks at it once: the cutscene player's own rules for length, skipping and whoever turned them off)
	pcall(function()
		(client("Cinematics") :: any).play({ kind = "beneathGate", at = d.at, high = d.high })
	end)
end

-- ═════ THE SHOTS ═════ o: { at, high, me, facing, clearEye, ignore }
function GateScene.film(P: any, MOVES: any, o: any)
	local n = o.at
	local foot = CFrame.new(n[1], n[2], n[3], n[4], n[5], n[6], n[7], n[8], n[9], n[10], n[11], n[12])
	local H = tonumber(o.high) or 50
	local ahead, side = foot.LookVector, foot.RightVector
	local base = foot.Position
	local up = V(0, 1, 0)
	local mid = base + up * H * 0.4
	P.handBack = { face = mid }
	local function free(at: Vector3, eye: Vector3): Vector3
		return o.clearEye(at, eye, o.ignore)
	end
	-- over your own shoulder: a small Hunter, and a wall
	local to = V(mid.X - o.me.X, 0, mid.Z - o.me.Z)
	to = if to.Magnitude > 4 then to.Unit else -ahead
	local across = to:Cross(up)
	local e0 = free(o.me + up * 3, o.me - to * 13 + across * 5 + up * 6)
	P:shot(1.45, MOVES.dolly(e0, e0 + to * 2.5 + up * 0.5, mid - up * H * 0.1, mid), { ease = "smooth", fov = { 58, 52 }, collide = false })
	-- low by its foot, as it comes
	local e1 = free(base + ahead * 8 + up * 3, base + ahead * (H * 0.66) + side * (H * 0.36) + up * (H * 0.12))
	P:shot(2.95, MOVES.dolly(e1, e1 + ahead * (H * 0.07) + up * 0.6, mid - up * H * 0.04, mid + up * H * 0.08), { ease = "smooth", fov = { 62, 70 }, roll = { -3, 1 }, collide = false })
	-- its wheels
	local hub = base + up * (45 * H / TALL)
	local e2 = hub + ahead * (H * 0.34) - side * (H * 0.13) - up * (H * 0.06)
	P:shot(1.5, MOVES.dolly(e2, e2 - ahead * (H * 0.05), hub + up * 0.5, hub), { ease = "smooth", fov = { 46, 42 }, roll = { 3, 0 }, collide = false })
	-- all of it
	local e3 = free(base + ahead * 10 + up * 6, base + ahead * (H * 1.02) + up * (H * 0.1))
	P:shot(1.4, MOVES.dolly(e3 - ahead * (H * 0.14), e3, mid + up * H * 0.04, mid + up * H * 0.02), { ease = "out", fov = { 62, 66 }, collide = false })
end

function GateScene.on(d: any)
	if d.cue == "gate" then
		GateScene.open(d)
	elseif d.cue == "still" and st then
		st.still = st.still or os.clock()
	elseif (d.cue == "film" or d.cue == "doors") and st then
		GateScene.close() -- (you are down there)
	end
end
function GateScene.start()
	local me = Players.LocalPlayer
	if me then
		me.CharacterRemoving:Connect(function()
			if st then
				st.away = 3
			end
		end)
	end
end

return GateScene
